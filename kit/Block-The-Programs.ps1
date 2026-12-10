<#
.SYNOPSIS
  Program 1 - block the remote-access scam PROGRAMS on this PC with Windows App Control.
  The engine behind the program-1 window (gui\steps.json). It can also be run on its own in a console.

.DESCRIPTION
  -Action Status   show whether the block is installed, which tools it blocks, and recent block events.
  -Action Block    install the block (enforce): AnyDesk, TeamViewer, ScreenConnect ... cannot start,
                   even renamed / from an email attachment / Downloads / USB. Asks first.
  -Action Test     install the same policy in audit mode (logs what WOULD be blocked, blocks nothing). Asks first.
  -Action Undo     remove the block (restart the PC to finish). Asks first.

  -BlockTeamViewer / -BlockAnyDesk / -BlockSplashtop / -BlockRustDesk choose which of the four optional tools
  are blocked. Leave a switch out to allow that tool. The usual choice is TeamViewer, AnyDesk and RustDesk
  blocked, Splashtop allowed (Splashtop is often the shop's own support tool).

  Every question is printed by this script and read with a bare Read-Host, so the window can show it as a
  dialog and answer it. Answer y to go ahead; anything else declines.

  Exit codes: 0 done, 2 needs administrator rights, 10 declined (nothing changed), 4 the policy is missing
  and this PC cannot build it, 11 the parts of the kit were not found, other = the exit code of
  Install-RmmAppControl (see that script).

  This tool is ESET-free by design. The optional ESET website list is a separate tool:
  https://github.com/pupontech/remote-access-tool-blocker-eset
#>
[CmdletBinding()]
param(
    [ValidateSet('Status', 'Block', 'Test', 'Undo')][string]$Action = 'Status',
    [switch]$BlockTeamViewer,
    [switch]$BlockAnyDesk,
    [switch]$BlockSplashtop,
    [switch]$BlockRustDesk
)

$ErrorActionPreference = 'Stop'
$PolicyGuid = '{2D13BFB7-4304-4847-9CDD-37820D3EE9B7}'   # must match Build-/Install-RmmAppControl
$bare = $PolicyGuid.Trim('{}').ToLowerInvariant()
$LogFile = Join-Path $env:ProgramData 'RemoteAccessToolBlocker\RmmAppControl.log'

# ------------------------------------------------------------------ parts
# Repo layout: this file is kit/, the shared App Control scripts are in src/appcontrol/ and the
# prebuilt policies in <repo>/policy. A release ZIP copies the scripts side by side with a policy\
# folder, so the folder beside this file is the fallback.
# $PSScriptRoot inside a function is the CALLER's script root, so capture it once here.
$Here = $PSScriptRoot
$Parts = @{ AppControl = $Here; Policy = (Join-Path $Here 'policy') }
$RepoRoot = Split-Path $Here -Parent
if (Test-Path -LiteralPath (Join-Path $RepoRoot 'src\appcontrol')) { $Parts.AppControl = Join-Path $RepoRoot 'src\appcontrol' }
if (Test-Path -LiteralPath (Join-Path $RepoRoot 'policy')) { $Parts.Policy = Join-Path $RepoRoot 'policy' }

function Find-Newest([string]$Pattern, [string]$Dir) {
    Get-ChildItem -LiteralPath $Dir -Filter $Pattern -File -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending | Select-Object -First 1 -ExpandProperty FullName
}
function Test-Admin {
    ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)
}
function Invoke-Part([string]$Path, [string[]]$PartArgs) {
    # A child process, so a part's own 'exit' and error settings cannot end this script.
    # Its output goes straight to this console (and so to the window).
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $Path @PartArgs | Out-Host
    return $LASTEXITCODE
}
function Format-Variant([string]$Code) {
    # older builds wrote 3-letter codes (no R) - RustDesk was not blocked by them
    $names = [ordered]@{ T = 'TeamViewer'; A = 'AnyDesk'; S = 'Splashtop'; R = 'RustDesk' }
    $out = @(); $i = 0
    foreach ($k in $names.Keys) {
        $on = ($Code.Length -gt $i * 2 + 1 -and $Code[$i * 2 + 1] -eq [char]'1')
        $out += '{0} {1}' -f $names[$k], $(if ($on) { 'BLOCKED' } else { 'allowed' }); $i++
    }
    $out -join ', '
}
function Get-PolicyState {
    # returns @{ State = on|test|on-restart|off|unknown; Variant = 'T1A1S0R1' or '' }
    $r = @{ State = 'off'; Variant = '' }
    $ci = Join-Path $env:windir 'System32\CiTool.exe'
    if (Test-Path -LiteralPath $ci) {
        try {
            $j = (& $ci --list-policies -json 2>$null | Out-String) | ConvertFrom-Json
            if ($j.OperationResult -and $j.OperationResult -ne 0) { $r.State = 'unknown'; return $r }
            $p = @($j.Policies) | Where-Object { ([string]$_.PolicyID).Trim('{}').ToLowerInvariant() -eq $bare } | Select-Object -First 1
            if (-not $p) { return $r }
            if ([string]$p.FriendlyName -match '\[(T[01]A[01]S[01](R[01])?)\]') { $r.Variant = $Matches[1] } else { $r.Variant = 'T1A1S0' }
            $r.State = $(if ([string]$p.FriendlyName -match 'Audit') { 'test' } else { 'on' })
            return $r
        } catch { $r.State = 'unknown'; return $r }
    }
    if (Test-Path -LiteralPath (Join-Path $env:windir "System32\CodeIntegrity\CiPolicies\Active\$PolicyGuid.cip")) { $r.State = 'on-restart' }
    return $r
}
function Write-State {
    $s = Get-PolicyState
    switch ($s.State) {
        'on' { Write-Host 'STATE: PROTECTED - remote-access programs are blocked' }
        'test' { Write-Host 'STATE: TEST MODE - logging only, nothing is blocked' }
        'on-restart' { Write-Host 'STATE: installed - restart the PC to activate' }
        'off' { Write-Host 'STATE: NOT protected' }
        default { Write-Host 'STATE: unknown (needs administrator rights)' }
    }
    if ($s.Variant -and $s.State -in 'on', 'test') { Write-Host ('Installed choices: ' + (Format-Variant $s.Variant)) }
    return $s
}
function Read-Answer {
    # The question is printed by the caller with Write-Host '<text>' -NoNewline, then this bare Read-Host
    # reads the answer: the window recognises that unfinished line and answers over stdin.
    # Read-Host 'text' would show nothing when the window runs this script.
    $answer = Read-Host
    return ([string]$answer).Trim() -eq 'y'
}
function Initialize-Policy([string]$Mode, [string]$Variant) {
    $cip = Join-Path $Parts.Policy "variants\RmmBlock-$Mode-$Variant.cip"
    if (Test-Path -LiteralPath $cip) { return $true }
    $build = Find-Newest 'Build-RmmAppControl.v*.ps1' $Parts.AppControl
    if (-not $build -or -not (Get-Command ConvertFrom-CIPolicy -ErrorAction SilentlyContinue)) {
        Write-Host 'The block policy is not in the policy folder and this PC cannot build it (needs Windows Pro).'
        Write-Host 'Build it on a Pro PC (Build-RmmAppControl -IncludeOptional) and copy the policy folder next to this file.'
        return $false
    }
    Write-Host 'Building the block policy from lolrmm.io (first time only, about a minute) ...'
    [void](Invoke-Part $build @())
    return (Test-Path -LiteralPath $cip)
}

# ---------------------------------------------------------------- desktop shortcuts
# After a successful Block: "Block Remote Access" and "Unblock Remote Access" on the shared desktop. They run
# Remote-Access-Toggle.ps1 from the undo folder (C:\RemoteAccessToolBlocker, made by Install-RmmAppControl),
# marked "Run as administrator". That folder is locked to Administrators + SYSTEM first: a shortcut an
# admin runs elevated must not point at a script an ordinary user could change.
# Folder lock and the Run-as-administrator bit follow remote-access-tool-blocker-script's tested
# RemoteAccessProtection.psm1.
$TrustedSids = @('S-1-5-32-544', 'S-1-5-18', 'S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464')
function Get-FolderWeakness([string]$Path) {
    # First file/folder under $Path that someone other than Administrators, SYSTEM or TrustedInstaller can
    # change or owns; $null when the tree is locked.
    $writeRights = [System.Security.AccessControl.FileSystemRights]'WriteData, AppendData, WriteExtendedAttributes, WriteAttributes, Delete, DeleteSubdirectoriesAndFiles, ChangePermissions, TakeOwnership'
    $items = @(Get-Item -LiteralPath $Path -Force) + @(Get-ChildItem -LiteralPath $Path -Recurse -Force -ErrorAction Stop)
    foreach ($item in $items) {
        $acl = Get-Acl -LiteralPath $item.FullName
        if ($TrustedSids -notcontains $acl.GetOwner([System.Security.Principal.SecurityIdentifier]).Value) { return "$($item.FullName) (owner $($acl.Owner))" }
        foreach ($rule in $acl.GetAccessRules($true, $true, [System.Security.Principal.SecurityIdentifier])) {
            if ($rule.AccessControlType -ne [System.Security.AccessControl.AccessControlType]::Allow) { continue }
            if ($TrustedSids -contains $rule.IdentityReference.Value) { continue }
            if (($rule.FileSystemRights -band $writeRights) -ne 0) { return "$($item.FullName) ($($rule.IdentityReference.Value) can write)" }
        }
    }
    return $null
}
function Protect-Folder([string]$Path) {
    # Administrators + SYSTEM full control, Users read/execute, nothing inherited from C:\ (whose default ACL
    # lets every signed-in user modify new subfolders).
    $icacls = Join-Path $env:SystemRoot 'System32\icacls.exe'
    & $icacls $Path /setowner '*S-1-5-32-544' /T /C /Q | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "could not set the owner of $Path (icacls exit $LASTEXITCODE)" }
    & $icacls $Path /inheritance:r /grant:r '*S-1-5-32-544:(OI)(CI)F' '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-545:(OI)(CI)RX' /Q | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "could not lock $Path (icacls exit $LASTEXITCODE)" }
    if (@(Get-ChildItem -LiteralPath $Path -Force).Count -gt 0) {
        & $icacls (Join-Path $Path '*') /reset /T /C /Q | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "could not reset permissions under $Path (icacls exit $LASTEXITCODE)" }
    }
    $weak = Get-FolderWeakness $Path
    if ($weak) { throw "the folder is still writable by non-administrators: $weak" }
}
function Set-ShortcutRunAs([string]$Path) {
    # MS-SHLLINK ShellLinkHeader: LinkFlags at 0x14; RunAsUser = 0x2000. Only that bit changes, after the
    # header size and the Shell Link CLSID are checked; the file is read back.
    $bytes = [IO.File]::ReadAllBytes($Path)
    if ($bytes.Length -lt 76 -or [BitConverter]::ToUInt32($bytes, 0) -ne 76) { throw "not a shortcut file: $Path" }
    $expected = ([guid]'00021401-0000-0000-C000-000000000046').ToByteArray()
    if ([Convert]::ToBase64String([byte[]]$bytes[4..19]) -cne [Convert]::ToBase64String($expected)) { throw "not a Shell Link: $Path" }
    $flags = [BitConverter]::ToUInt32($bytes, 20) -bor [uint32]0x2000
    [Array]::Copy([BitConverter]::GetBytes([uint32]$flags), 0, $bytes, 20, 4)
    [IO.File]::WriteAllBytes($Path, $bytes)
    if ([Convert]::ToBase64String([IO.File]::ReadAllBytes($Path)) -cne [Convert]::ToBase64String($bytes)) { throw "could not verify $Path" }
}
function Install-DesktopShortcuts([string]$Variant, [string]$Installer) {
    $dir = Join-Path $env:SystemDrive 'RemoteAccessToolBlocker'
    $toggle = Join-Path $Here 'desktop\Remote-Access-Toggle.ps1'
    if (-not (Test-Path -LiteralPath $toggle)) { throw "desktop\Remote-Access-Toggle.ps1 is missing next to this file" }
    if (-not (Test-Path -LiteralPath $dir)) { throw "the undo folder $dir was not created by the install" }
    Copy-Item -LiteralPath $toggle -Destination $dir -Force
    # the toggle's Block re-installs the policy: the same installer and the policy folder (copied by the install)
    foreach ($old in @(Get-ChildItem -LiteralPath $dir -Filter 'Install-RmmAppControl.v*.ps1' -File -ErrorAction SilentlyContinue)) {
        if ($old.Name -ne (Split-Path $Installer -Leaf)) { Remove-Item -LiteralPath $old.FullName -Force }
    }
    Copy-Item -LiteralPath $Installer -Destination $dir -Force
    [IO.File]::WriteAllText((Join-Path $dir 'choices.txt'), $Variant + "`r`n", [Text.Encoding]::ASCII)
    if (-not (Test-Path -LiteralPath (Join-Path $dir "policy\variants\RmmBlock-Enforce-$Variant.cip"))) {
        throw "the policy for $Variant was not copied into $dir\policy"
    }
    Protect-Folder $dir

    $desktop = [Environment]::GetFolderPath([Environment+SpecialFolder]::CommonDesktopDirectory)
    if (-not $desktop -or -not (Test-Path -LiteralPath $desktop)) { throw 'the shared desktop folder could not be found' }
    $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $shell = New-Object -ComObject WScript.Shell
    foreach ($s in @(
            @{ Name = 'Block Remote Access'; Action = 'Block'; Icon = 'shell32.dll,47'; Text = 'Block AnyDesk, TeamViewer, ScreenConnect and other remote-access programs again.' },
            @{ Name = 'Unblock Remote Access'; Action = 'Unblock'; Icon = 'imageres.dll,102'; Text = 'Allow remote-access programs again - only for your own IT support. Asks first.' })) {
        $lnk = Join-Path $desktop ($s.Name + '.lnk')
        if (Test-Path -LiteralPath $lnk) { Remove-Item -LiteralPath $lnk -Force }
        $sc = $shell.CreateShortcut($lnk)
        $sc.TargetPath = $ps
        $sc.Arguments = '-NoProfile -ExecutionPolicy Bypass -File "{0}" -Action {1}' -f (Join-Path $dir 'Remote-Access-Toggle.ps1'), $s.Action
        $sc.WorkingDirectory = $dir
        $sc.Description = $s.Text
        $sc.IconLocation = Join-Path $env:SystemRoot ('System32\' + $s.Icon)
        $sc.Save()
        Set-ShortcutRunAs $lnk
    }
    return $desktop
}

# ---------------------------------------------------------------- run
Write-Host "Block the remote-access programs - $Action"
Write-Host "LOG: $LogFile"
$installer = Find-Newest 'Install-RmmAppControl.v*.ps1' $Parts.AppControl
if (-not $installer) { Write-Host "Install-RmmAppControl.v*.ps1 was not found in $($Parts.AppControl)."; exit 11 }

if ($Action -eq 'Status') {
    $rc = Invoke-Part $installer @('-Mode', 'Status')
    Write-Host ''
    Write-Host '[3077] = blocked   [3076] = would be blocked (test mode)'
    [void](Write-State)
    exit $rc
}

if (-not (Test-Admin)) { Write-Host 'This needs administrator rights. Start it from START-HERE.bat.'; exit 2 }

if ($Action -eq 'Undo') {
    $now = Write-State
    if ($now.State -eq 'off') { Write-Host 'The program block is not installed on this PC. Removing anyway clears any leftover copy.' }
    Write-Host ''
    Write-Host 'Remove the program block from this PC? [y/N]' -NoNewline
    if (-not (Read-Answer)) { Write-Host 'Not removed - you declined. Nothing was changed.'; exit 10 }
    Write-Host 'Removing the program block (Windows App Control) ...'
    $rc = Invoke-Part $installer @('-Mode', 'Remove')
    Write-Host ''
    Write-Host 'RESTART the PC to finish removing the program block.'
    Write-Host 'This removes only the program block. If the ESET website list was also used on this PC,'
    Write-Host 'remove that list in ESET separately.'
    exit $rc
}

# Block or Test
$mode = $(if ($Action -eq 'Block') { 'Enforce' } else { 'Audit' })
$variant = 'T{0}A{1}S{2}R{3}' -f [int][bool]$BlockTeamViewer, [int][bool]$BlockAnyDesk, [int][bool]$BlockSplashtop, [int][bool]$BlockRustDesk
$now = Write-State
Write-Host ''
Write-Host ('Will install: ' + $(if ($mode -eq 'Enforce') { 'the BLOCK (programs cannot start)' } else { 'TEST MODE (logs only, blocks nothing)' }))
Write-Host ('Choices:      ' + (Format-Variant $variant))
Write-Host '              ScreenConnect and about 50 other remote-access tools are always blocked.'
if ($now.Variant -and $now.State -in 'on', 'test' -and $now.Variant -ne $variant) {
    Write-Host ('This REPLACES the installed choices: ' + (Format-Variant $now.Variant))
}
if ($BlockSplashtop) {
    Write-Host 'WARNING: Splashtop will be blocked on this PC, including the Splashtop used for support.'
    Write-Host '         If you are connected through Splashtop now, you lose this PC after it restarts.'
}
Write-Host ''
if ($mode -eq 'Enforce') { Write-Host 'Apply the block now? [y/N]' -NoNewline } else { Write-Host 'Install test mode now? [y/N]' -NoNewline }
if (-not (Read-Answer)) { Write-Host 'Not installed - you declined. Nothing was changed.'; exit 10 }

if (-not (Initialize-Policy $mode $variant)) { exit 4 }
$rc = Invoke-Part $installer @('-Mode', $mode, '-Variant', $variant)
Write-Host ''
if ($rc -ne 0) { Write-Host 'FAILED - see the lines above.'; exit $rc }
if ($mode -eq 'Enforce') {
    Write-Host 'Programs blocked. Copies that are already running keep running - close them. New starts are blocked.'
    # The block is in place either way; a shortcut failure is reported, never undoes it.
    try {
        $desk = Install-DesktopShortcuts $variant $installer
        Write-Host ''
        Write-Host "DESKTOP: Block Remote Access and Unblock Remote Access are on the desktop for every user ($desk)."
        Write-Host '         Unblock asks first and warns about scam callers; Block puts these same choices back.'
    } catch {
        Write-Host ''
        Write-Host ('DESKTOP: shortcuts NOT created - ' + $_.Exception.Message)
        Write-Host '         The block itself is installed. Run Block again to retry the shortcuts.'
    }
} else {
    Write-Host 'Test mode installed. Start AnyDesk or TeamViewer, then run "Show status and recent blocks":'
    Write-Host 'it should list a [3076] line for it.'
}
exit 0
