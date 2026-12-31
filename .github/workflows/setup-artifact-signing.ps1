# Installs the tools which sign-windows.ps1 needs to sign with Azure Artifact
# Signing, and passes their locations to the next steps of the job.
#
# Expects AZURE_SIGNING_ENDPOINT, AZURE_SIGNING_ACCOUNT and
# AZURE_SIGNING_CERTIFICATE_PROFILE in the environment. The credential comes
# from azure/login, right before the signing.
$ErrorActionPreference = "Stop"

$tools = "${env:RUNNER_TEMP}/artifact-signing"
# fixed versions: these two packages sign the release
nuget install Microsoft.Windows.SDK.BuildTools -Version 10.0.28000.3231 -ExcludeVersion -OutputDirectory $tools
if ($LASTEXITCODE -ne 0) { throw "could not install Microsoft.Windows.SDK.BuildTools" }
nuget install Microsoft.ArtifactSigning.Client -Version 1.0.151 -ExcludeVersion -OutputDirectory $tools
if ($LASTEXITCODE -ne 0) { throw "could not install Microsoft.ArtifactSigning.Client" }
$signtool = Get-ChildItem "$tools/Microsoft.Windows.SDK.BuildTools/bin/*/x64/signtool.exe" |
    Sort-Object { [version]$_.Directory.Parent.Name } -Descending | Select-Object -First 1
$dlib = Get-ChildItem "$tools/Microsoft.ArtifactSigning.Client/bin/x64/Azure.CodeSigning.Dlib.dll"
if (-not $signtool -or -not $dlib) { throw "signtool or the Artifact Signing dlib was not found under $tools" }
$metadata = "$tools/metadata.json"
@{
    Endpoint = $env:AZURE_SIGNING_ENDPOINT
    CodeSigningAccountName = $env:AZURE_SIGNING_ACCOUNT
    CertificateProfileName = $env:AZURE_SIGNING_CERTIFICATE_PROFILE
    CorrelationId = "$env:GITHUB_REPOSITORY/$env:GITHUB_RUN_ID"
    # azure/login provides the Azure CLI credential; skip the rest
    ExcludeCredentials = @(
        "EnvironmentCredential", "ManagedIdentityCredential", "WorkloadIdentityCredential",
        "SharedTokenCacheCredential", "VisualStudioCredential", "VisualStudioCodeCredential",
        "AzurePowerShellCredential", "AzureDeveloperCliCredential", "InteractiveBrowserCredential"
    )
} | ConvertTo-Json | Set-Content $metadata
Add-Content $env:GITHUB_ENV "WINDOWS_SIGNTOOL=$($signtool.FullName)"
Add-Content $env:GITHUB_ENV "WINDOWS_SIGN_DLIB=$($dlib.FullName)"
Add-Content $env:GITHUB_ENV "WINDOWS_SIGN_METADATA=$metadata"
Add-Content $env:GITHUB_ENV "WINDOWS_SIGN_LOG=$tools/signed-files.log"
