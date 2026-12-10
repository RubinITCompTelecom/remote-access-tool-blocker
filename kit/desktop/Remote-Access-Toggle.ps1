<#
.SYNOPSIS
  The desktop Block / Unblock shortcuts. Installed to C:\RemoteAccessToolBlocker by Block-The-Programs.ps1
  when the block is applied, and run from there by "Block Remote Access.bat" / "Unblock Remote Access.bat"
  (both elevate first).

.DESCRIPTION
  -Action Block    puts the program block back, with the choices saved when it was last applied
                   (choices.txt next to this file; T1A1S0R1 if missing). No question: blocking is the safe side.
  -Action Unblock  removes the program block after a warning and a y/N question, through the standalone
                   undo tool in this folder (it backs up first). Restart the PC to finish.

  Exit codes: 0 done, 2 needs administrator rights, 10 declined, 11 a part is missing from this folder,
  other = the exit code of Install-RmmAppControl or the undo tool.
#>
[CmdletBinding()]
param([Parameter(Mandatory = $true)][ValidateSet('Block', 'Unblock')][string]$Action)

$ErrorActionPreference = 'Stop'
$Here = $PSScriptRoot

function Find-Newest([string]$Pattern) {
    Get-ChildItem -LiteralPath $Here -Filter $Pattern -File -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending | Select-Object -First 1 -ExpandProperty FullName
}
function Wait-Close {
    Write-Host ''
    Write-Host 'Press Enter to close this window.' -NoNewline
    [void](Read-Host)
}
function Exit-With([int]$Code) { Wait-Close; exit $Code }

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) { Write-Host 'This needs administrator rights. Use the desktop shortcut, which asks for them.'; Exit-With 2 }

if ($Action -eq 'Block') {
    Write-Host 'BLOCK REMOTE ACCESS' -ForegroundColor Cyan
    Write-Host ''
    $installer = Find-Newest 'Install-RmmAppControl.v*.ps1'
    if (-not $installer) { Write-Host "Install-RmmAppControl is missing from $Here. Run the kit's START-HERE.bat again."; Exit-With 11 }
    $variant = 'T1A1S0R1'
    $saved = Join-Path $Here 'choices.txt'
    if (Test-Path -LiteralPath $saved) {
        $v = ([IO.File]::ReadAllText($saved)).Trim()
        if ($v -match '^T[01]A[01]S[01]R[01]$') { $variant = $v }
    }
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $installer -Mode Enforce -Variant $variant | Out-Host
    $rc = $LASTEXITCODE
    Write-Host ''
    if ($rc -eq 0) {
        Write-Host 'Remote-access programs are BLOCKED again.' -ForegroundColor Green
        Write-Host 'Copies that are already running keep running until they are closed.'
    } else { Write-Host 'The block was NOT applied - read the lines above.' -ForegroundColor Red }
    Exit-With $rc
}

# Unblock
Write-Host 'UNBLOCK REMOTE ACCESS' -ForegroundColor Yellow
Write-Host ''
Write-Host 'This lets AnyDesk, TeamViewer, ScreenConnect and other remote-access programs run on this PC again.'
Write-Host ''
Write-Host 'Only do this for your own, known IT support.' -ForegroundColor Yellow
Write-Host 'If someone phoned you or a message on screen told you to do this, it is a SCAM:' -ForegroundColor Red
Write-Host 'close this window, hang up, and call your IT support on a number you already know.' -ForegroundColor Red
Write-Host ''
$revert = Find-Newest 'Revert-RemoteAccessBlock*.v*.ps1'
if (-not $revert) { Write-Host "The undo tool is missing from $Here."; Exit-With 11 }
Write-Host 'Unblock remote access on this PC? [y/N] ' -NoNewline
$answer = [string](Read-Host)
if ($answer.Trim() -ne 'y') { Write-Host 'Not unblocked. Nothing was changed.'; Exit-With 10 }
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File $revert -NoPause | Out-Host
$rc = $LASTEXITCODE
Write-Host ''
if ($rc -eq 0) {
    Write-Host 'Unblocked. RESTART the PC to finish.' -ForegroundColor Green
    Write-Host 'Use "Block Remote Access" on the desktop to block again when support is done.'
} else { Write-Host 'The block may not have been removed - read the lines above.' -ForegroundColor Red }
Exit-With $rc
