; Process handling for the Planio Storage installer.
;
; Based on bin/Packager/Nsis/process.nsh of KDE Craft,
; Copyright Hannah von Reth <vonreth@kde.org>
;
; Redistribution and use in source and binary forms, with or without
; modification, are permitted provided that the following conditions
; are met:
; 1. Redistributions of source code must retain the above copyright
;    notice, this list of conditions and the following disclaimer.
; 2. Redistributions in binary form must reproduce the above copyright
;    notice, this list of conditions and the following disclaimer in the
;    documentation and/or other materials provided with the distribution.
;
; THIS SOFTWARE IS PROVIDED BY THE REGENTS AND CONTRIBUTORS ``AS IS'' AND
; ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
; IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
; ARE DISCLAIMED.  IN NO EVENT SHALL THE REGENTS OR CONTRIBUTORS BE LIABLE
; FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL
; DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS
; OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION)
; HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT
; LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY
; OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF
; SUCH DAMAGE.
;
; Differences to Craft's process.nsh:
; - Stop-Process runs with -Force. Without it PowerShell asks before it stops
;   a process of another user, and nobody can answer that question here.
; - The loop gives up after PLANIO_STOP_ATTEMPTS attempts. Craft's loop has no
;   limit and never ends in silent mode when a process survives.

!define PowerShell "$WINDIR\sysnative\WindowsPowerShell\v1.0\powershell.exe -NoProfile -ExecutionPolicy ByPass -Command"
!define PLANIO_STOP_ATTEMPTS 5

Var ProcessList
Var ProcessStopAttempts

!macro PlanioStopProcess root
    nsExec::ExecToLog '${PowerShell} "&{ Write-Host \"Stopping processes in\" (Join-Path \"${root}\" *); Get-Process * | Where-Object { $$_.Path -Like (Join-Path \"${root}\" *) } |  %{ Write-Host \"stopping\", $$_.Path; Stop-Process -Force $$_ } }"'
    Pop $0
!macroend

!macro PlanioListProcess root
    nsExec::ExecToStack '${PowerShell} "&{ Get-Process * | Where-Object { $$_.Path -Like (Join-Path \"${root}\" *) } |  %{ Write-Host $$_.Path } }"'
    Pop $0
    Pop $1
    StrCpy $ProcessList $1
!macroend

; Stops every process whose executable lies below root. Asks once in an
; interactive run. Aborts when a process is still there after the last attempt.
!macro PlanioEndProcess root
    ${If} ${FileExists} "${root}\*.*"
        StrCpy $ProcessStopAttempts 0
        ${Do}
            !insertmacro PlanioListProcess "${root}"
            ${If} $ProcessList == ""
                ${ExitDo}
            ${EndIf}
            ${If} $ProcessStopAttempts >= ${PLANIO_STOP_ATTEMPTS}
                MessageBox MB_OK|MB_ICONSTOP "Setup could not stop these programs:$\n$ProcessList$\nClose them and start setup again." /SD IDOK
                Abort "Setup could not stop the programs running in ${root}."
            ${EndIf}
            ${If} $ProcessStopAttempts == 0
                MessageBox MB_OKCANCEL "These programs are running in ${root}:$\n$ProcessList$\nSelect $\"OK$\" to close them or $\"Cancel$\" to quit." /SD IDOK IDOK +2
                Quit
            ${EndIf}
            !insertmacro PlanioStopProcess "${root}"
            Sleep 1000
            IntOp $ProcessStopAttempts $ProcessStopAttempts + 1
        ${Loop}
    ${EndIf}
!macroend
