# Installs, updates, upgrades and uninstalls the MSI package on a throwaway
# Windows machine. Called by .github/workflows/planio.yml.
#
# A failed check does not stop the script. It ends with an error after the last
# case, so that one run shows all problems.
#
# Expects in the current directory:
#   client/          the files of the package
#   out/*.msi        the package
#   test/rebuilt.msi the same version, built again
#   test/newer.msi   the same package with version a.99.0
#   test/legacy.exe  the 2.6.3 installer
$ErrorActionPreference = 'Stop'

$msi = (Get-Item out/*.msi).FullName
$rebuilt = (Get-Item test/rebuilt.msi).FullName
$newer = (Get-Item test/newer.msi).FullName
if ((Split-Path -Leaf $msi) -notmatch '^PlanioStorage-((\d+)\.\d+\.\d+)') { throw "no version a.b.c in $msi" }
$versions = @{ $msi = $Matches[1]; $rebuilt = $Matches[1]; $newer = "$($Matches[2]).99.0" }
$target = "$env:ProgramFiles\Planio Storage"
$startMenu = "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\Planio Storage.lnk"
$desktop = "$env:PUBLIC\Desktop\Planio Storage.lnk"
$uninstall64 = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall'
$uninstall32 = 'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall'
# only the Explorer extensions for the architecture of this machine, x64, are installed
$expected = @(Get-ChildItem client -Recurse -File).Count - 2
$overlayKey = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Explorer\ShellIconOverlayIdentifiers'
$menuKey = 'HKLM:\Software\Classes\AllFileSystemObjects\shellex\ContextMenuHandlers'
$classKey = 'HKLM:\Software\Classes\CLSID'
$script:step = 0
$script:failed = @()

function Assert($condition, $text) {
    if ($condition) {
        Write-Host "  ok: $text"
    } else {
        Write-Host "  FAILED: $text"
        $script:failed += "$($script:case): $text"
    }
}

function Invoke-Msi($mode, $file, $ui = '/qn', $exitCode = 0) {
    $script:step++
    $log = "$PWD\out\{0:d2}.log" -f $script:step
    Write-Host "msiexec $mode $(Split-Path -Leaf $file) $ui"
    $p = Start-Process msiexec -Wait -PassThru -ArgumentList $mode, "`"$file`"", $ui, '/norestart', '/L*v', "`"$log`""
    Assert ($p.ExitCode -in $exitCode) "msiexec returns $($exitCode -join ' or ') (got $($p.ExitCode), log $(Split-Path -Leaf $log))"
}

function Invoke-Setup($file) {
    Write-Host "$(Split-Path -Leaf $file) /S"
    $p = Start-Process $file -Wait -PassThru -ArgumentList '/S'
    Assert ($p.ExitCode -eq 0) "the installer returns 0 (got $($p.ExitCode))"
}

function Get-Entry {
    @(Get-ItemProperty "$uninstall64\*", "$uninstall32\*" |
        Where-Object { $_.PSObject.Properties['DisplayName'] -and $_.DisplayName -like 'Planio Storage*' })
}

function Assert-Installed($file) {
    $version = $versions[$file]
    $entry = Get-Entry
    Assert ($entry.Count -eq 1) "one entry in the list of programs (found $($entry.Count))"
    Assert ($entry[0].DisplayVersion -eq $version) "version $version (found $($entry[0].DisplayVersion))"
    Assert ($entry[0].NoRepair -eq 1) 'setup offers no repair'
    # A plain count finds missing files and leftovers of another version.
    $found = @(Get-ChildItem $target -Recurse -File -ErrorAction SilentlyContinue).Count
    Assert ($found -eq $expected) "$expected files (found $found)"
    Assert (Test-Path "$target\bin\PlanioStorage.exe") 'the client is there'
    Assert (Test-Path $startMenu) 'shortcut in the start menu'
}

function Assert-Removed {
    Assert (-not (Test-Path $target)) 'the folder is gone'
    Assert ((Get-Entry).Count -eq 0) 'no entry in the list of programs'
    Assert (-not (Test-Path $startMenu)) 'no shortcut in the start menu'
    Assert (-not (Test-Path $desktop)) 'no shortcut on the desktop'
}

# The class ids of our Explorer extensions, as registered.
function Get-Extension {
    $keys = @(Get-ChildItem $overlayKey -ErrorAction SilentlyContinue | Where-Object PSChildName -Like '  Planio*')
    $keys += @(Get-ChildItem $menuKey -ErrorAction SilentlyContinue | Where-Object PSChildName -EQ 'PlanioStorageContextMenu')
    foreach ($key in $keys) { $key.GetValue('') }
}

function Get-ExtensionFile {
    foreach ($id in Get-Extension) { (Get-Item -LiteralPath "$classKey\$id\InprocServer32").GetValue('') }
}

# Starts a case on a clean machine, whatever the case before left behind.
function Start-Case($name) {
    Get-Process PlanioStorage -ErrorAction SilentlyContinue | Stop-Process -Force
    foreach ($entry in Get-Entry | Where-Object PSChildName -Like '{*}') {
        Start-Process msiexec -Wait -ArgumentList '/x', $entry.PSChildName, '/qn', '/norestart'
    }
    Remove-Item -Recurse -Force $target, "$uninstall32\Planio Storage", $startMenu, $desktop, `
        'HKLM:\Software\WOW6432Node\Planio GmbH' -ErrorAction SilentlyContinue
    $script:case = $name
    Write-Host "--- $name"
}

# Lists what is registered below the folder of the client, such as Explorer
# extensions.
function Show-Classes($when) {
    Write-Host "  registered classes $when"
    reg query HKLM\Software\Classes /s /f 'Planio' 2>&1 | Out-String -Width 200 | Write-Host
    # reg returns 1 if it finds nothing
    $global:LASTEXITCODE = 0
}

# Clients of other vendors must survive everything below.
foreach ($name in 'ownCloud', 'Nextcloud') {
    New-Item "$uninstall32\$name" -Force | Out-Null
    New-ItemProperty "$uninstall32\$name" -Name UninstallString -Value "`"C:\Program Files\$name\Uninstall.exe`"" | Out-Null
    New-Item -ItemType Directory -Force "$env:ProgramFiles\$name" | Out-Null
    Set-Content "$env:ProgramFiles\$name\Uninstall.exe" 'not ours'
}

foreach ($arch in @{ x64 = 0x8664; arm64 = 0xAA64 }.GetEnumerator()) {
    foreach ($name in 'OCOverlays.dll', 'OCContextMenu.dll') {
        $file = if ($arch.Key -eq 'x64') { "client/bin/$name" } else { "client/bin/$($arch.Key)/$name" }
        $bytes = [IO.File]::ReadAllBytes("$PWD/$file")
        $machine = [BitConverter]::ToUInt16($bytes, [BitConverter]::ToInt32($bytes, 0x3C) + 4)
        Assert ($machine -eq $arch.Value) "$file is for $($arch.Key)"
    }
}

Start-Case 'new installation'
Invoke-Msi '/i' $msi
Assert-Installed $msi
Assert (Test-Path $desktop) 'shortcut on the desktop'

Start-Case 'Explorer extensions'
# The extensions of ownCloud, with its class ids. 2.6.3 has the same
# ids and overwrites them, so this case checks them before 2.6.3 is installed.
$ownCloudExtensions = @{ '  OCOK' = '{0960F092-F328-48A3-B746-276B1E3C3722}'; '  OCSync' = '{0960F094-F328-48A3-B746-276B1E3C3722}' }
foreach ($name in $ownCloudExtensions.Keys) {
    $id = $ownCloudExtensions[$name]
    New-Item "$overlayKey\$name" -Value $id -Force | Out-Null
    New-Item "$classKey\$id\InprocServer32" -Value 'C:\Program Files\ownCloud\OCOverlays.dll' -Force | Out-Null
}
Invoke-Msi '/i' $msi
$ids = @(Get-Extension)
Assert ($ids.Count -eq 6) "five sync icons and the menu are registered (found $($ids.Count))"
Assert (-not ($ids | Where-Object { $_ -in $ownCloudExtensions.Values })) 'they have class ids of their own'
foreach ($id in $ids) {
    # Another process loads the extension. It would stay open in this one.
    pwsh -NoProfile -Command "[Activator]::CreateInstance([type]::GetTypeFromCLSID('$id')) | Out-Null"
    Assert ($LASTEXITCODE -eq 0) "Windows can load $id"
}
# An update while a program uses the extensions, as Explorer does.
$old = @(Get-ExtensionFile | Sort-Object -Unique)
Assert ($old.Count -eq 2) "two files are registered (found $($old.Count))"
$load = ($old | ForEach-Object { "[Runtime.InteropServices.NativeLibrary]::Load('$_') | Out-Null" }) -join '; '
$user = Start-Process pwsh -PassThru -ArgumentList '-NoProfile', '-Command', "`"$load; Start-Sleep 600`""
Start-Sleep 10
Assert (@($user.Modules | Where-Object FileName -In $old).Count -eq 2) 'a program uses the extensions'
Invoke-Msi '/i' $newer -exitCode 0, 3010
$new = @(Get-ExtensionFile | Sort-Object -Unique)
Assert ($new.Count -eq 2 -and -not ($new | Where-Object { $_ -in $old })) 'the new files are registered'
Assert (-not ($new | Where-Object { -not (Test-Path $_) })) 'the new files are there'
Assert (-not $user.HasExited) 'the update does not close the program'
Assert-Installed $newer
$user | Stop-Process -Force -ErrorAction SilentlyContinue
Invoke-Msi '/x' $newer -exitCode 0, 3010
Assert-Removed
Assert (@(Get-Extension).Count -eq 0) 'the extensions are not registered any more'
Assert (-not ($ids | Where-Object { Test-Path "$classKey\$_" })) 'their classes are gone'
foreach ($name in $ownCloudExtensions.Keys) {
    $id = $ownCloudExtensions[$name]
    Assert ((Get-Item "$overlayKey\$name").GetValue('') -eq $id) "the sync icon$name of ownCloud is untouched"
    Assert (Test-Path "$classKey\$id\InprocServer32") "the class of$name is untouched"
    Remove-Item -Recurse "$overlayKey\$name", "$classKey\$id"
}

Start-Case 'second build of the same version'
Invoke-Msi '/i' $msi
Invoke-Msi '/i' $rebuilt
Assert-Installed $rebuilt
Invoke-Msi '/x' $rebuilt
Assert-Removed

Start-Case 'update, shortcut on the desktop is kept'
Invoke-Msi '/i' $msi
Invoke-Msi '/i' $newer
Assert-Installed $newer
Assert (Test-Path $desktop) 'shortcut on the desktop'
Invoke-Msi '/i' $msi -exitCode 1603
Assert-Installed $newer
Invoke-Msi '/x' $newer
Assert-Removed

Start-Case 'update, deleted shortcut on the desktop does not come back'
Invoke-Msi '/i' $msi
Remove-Item $desktop -ErrorAction SilentlyContinue
Invoke-Msi '/i' $newer
Assert-Installed $newer
Assert (-not (Test-Path $desktop)) 'no shortcut on the desktop'
Invoke-Msi '/x' $newer
Assert-Removed

# Shows what the uninstaller of 2.6.3 does on its own, to compare it with the
# upgrade below. Its exit code is only reported.
Start-Case 'uninstaller of 2.6.3 without the package'
Invoke-Setup "$PWD\test\legacy.exe"
Show-Classes 'by 2.6.3'
$p = Start-Process "$target\Uninstall.exe" -Wait -PassThru -ArgumentList '/S', "_?=$target"
Write-Host "  exit code $($p.ExitCode)"
Assert (-not (Test-Path "$uninstall32\Planio Storage")) 'no entry in the list of programs'
Assert (-not (Test-Path "$target\PlanioStorage.exe")) 'the client is gone'
Write-Host "  left in the folder: $(@(Get-ChildItem $target -Recurse -File -ErrorAction SilentlyContinue).Name -join ', ')"
Show-Classes 'after the uninstaller'

Start-Case 'upgrade from 2.6.3 with a running client, as its updater does it'
Invoke-Setup "$PWD\test\legacy.exe"
Get-ItemProperty "$uninstall32\Planio Storage" |
    Format-List DisplayVersion, UninstallString, InstallLocation, Publisher, MementoSection_SEC_DESKTOP | Out-String | Write-Host
Assert (Test-Path "$target\PlanioStorage.exe") '2.6.3 is installed'
Get-ChildItem $target -Recurse -File | ForEach-Object { $_.FullName.Substring($target.Length + 1) } | Out-String | Write-Host
Start-Process "$target\PlanioStorage.exe"
Start-Sleep 5
Assert (@(Get-Process PlanioStorage -ErrorAction SilentlyContinue).Count -gt 0) 'the 2.6.3 client runs'
Invoke-Msi '/i' $msi '/passive'
Assert-Installed $msi
Assert (Test-Path $desktop) 'shortcut on the desktop'
Assert (-not (Test-Path "$uninstall32\Planio Storage")) 'the registry key of 2.6.3 is gone'
Start-Sleep 5
Show-Classes 'after the upgrade'
$dead = reg query HKLM\Software\Classes /s /f 'Planio Storage\shellext' 2>&1 | Select-String 'shellext\\'
$global:LASTEXITCODE = 0
Assert (-not $dead) 'no Explorer extension of 2.6.3 is registered'
# Needs Explorer, which may not run on this machine: only report it.
$running = @(Get-Process PlanioStorage -ErrorAction SilentlyContinue)
Write-Host "  explorer runs: $(@(Get-Process explorer -ErrorAction SilentlyContinue).Count -gt 0)"
Write-Host "  client started after the upgrade: $($running.Count -gt 0) $($running.Path)"
Invoke-Msi '/x' $msi
Assert-Removed

# The client writes such entries for the user, one for each synced folder.
Start-Case 'entries in the navigation pane of Explorer'
$nameSpace = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Desktop\NameSpace'
$classes = 'HKCU:\Software\Classes\CLSID'
$ours = '{11111111-2222-3333-4444-555555555555}'
$other = '{11111111-2222-3333-4444-666666666666}'
function Add-PaneEntry($id, $application) {
    New-Item "$nameSpace\$id", "$classes\$id\DefaultIcon" -Force | Out-Null
    New-ItemProperty "$nameSpace\$id" -Name ApplicationName -Value $application | Out-Null
}
Add-PaneEntry $ours 'Planio Storage'
Add-PaneEntry $other 'ownCloud'
Invoke-Msi '/i' $msi
Invoke-Msi '/i' $newer
Assert (Test-Path "$nameSpace\$ours") 'an update keeps the entry'
# The client has no account on this machine, so it removes the entry as unused.
Start-Process "$target\bin\PlanioStorage.exe"
foreach ($i in 1..30) { if (Test-Path "$nameSpace\$ours") { Start-Sleep 1 } }
Assert (-not (Test-Path "$nameSpace\$ours")) 'the client removes an entry without a folder'
Assert (Test-Path "$nameSpace\$other") 'the client keeps the entry of ownCloud'
Get-Process PlanioStorage -ErrorAction SilentlyContinue | Stop-Process -Force
Add-PaneEntry $ours 'Planio Storage'
Invoke-Msi '/x' $newer
Assert-Removed
Assert (-not (Test-Path "$nameSpace\$ours")) 'the uninstaller removes the entry'
Assert (-not (Test-Path "$classes\$ours")) 'the uninstaller removes the class of the entry'
Assert ((Test-Path "$nameSpace\$other") -and (Test-Path "$classes\$other")) 'the uninstaller keeps the entry of ownCloud'
Remove-Item -Recurse "$nameSpace\$other", "$classes\$other"

Start-Case '2.6.3 with deleted files'
Invoke-Setup "$PWD\test\legacy.exe"
Get-Process PlanioStorage -ErrorAction SilentlyContinue | Stop-Process -Force
Remove-Item -Recurse -Force $target
Invoke-Msi '/i' $msi
Assert-Installed $msi
Invoke-Msi '/x' $msi
Assert-Removed

Start-Case 'same name, other publisher'
$key = "$uninstall32\Planio Storage"
New-Item $key -Force | Out-Null
New-ItemProperty $key -Name UninstallString -Value "`"$target\Uninstall.exe`"" | Out-Null
New-ItemProperty $key -Name Publisher -Value 'Somebody else' | Out-Null
Invoke-Msi '/i' $msi -exitCode 1603
Assert (Test-Path $key) 'the key is untouched'
Assert (-not (Test-Path $target)) 'nothing is installed'
Remove-Item $key

foreach ($name in 'ownCloud', 'Nextcloud') {
    Assert (Test-Path "$uninstall32\$name") "the registry key of $name is untouched"
    Assert (Test-Path "$env:ProgramFiles\$name\Uninstall.exe") "the files of $name are untouched"
}
if ($script:failed) {
    throw "$($script:failed.Count) checks failed:`n$($script:failed -join "`n")"
}
Write-Host 'all tests passed'
