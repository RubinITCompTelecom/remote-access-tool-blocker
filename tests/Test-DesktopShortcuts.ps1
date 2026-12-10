<#
  Test-DesktopShortcuts.ps1 - the desktop Block / Unblock shortcuts.

  Without administrator rights (any PC):
    - Set-ShortcutRunAs (from kit/Block-The-Programs.ps1) sets only the Run-as-administrator bit of a real
      shortcut, and refuses a file that is not a shortcut;
    - Get-FolderWeakness reports a user-writable folder;
    - kit/desktop/Remote-Access-Toggle.ps1, run from a temp copy whose administrator check is removed, against
      STUB copies of the installer and the undo tool: Unblock asks and does nothing on "n", runs the undo tool
      with -NoPause on "y"; Block re-applies the saved choices from choices.txt; a missing part = exit 11.
  With administrator rights AND $env:CI set (the GitHub runner, a throwaway VM): Install-DesktopShortcuts end to
  end against a stand-in C:\RemoteAccessToolBlocker - folder locked, both shortcuts on the shared desktop,
  pointing at the toggle, Run-as-administrator bit set. Nothing here installs a policy.

      powershell -NoProfile -ExecutionPolicy Bypass -File tests\Test-DesktopShortcuts.ps1
#>
param([string]$RepoRoot = (Split-Path $PSScriptRoot -Parent))
$ErrorActionPreference = 'Stop'
$script:Fail = 0; $script:Pass = 0
function Check([bool]$Ok, [string]$Msg) {
    if ($Ok) { $script:Pass++; Write-Host "  [pass] $Msg" -ForegroundColor Green } else { $script:Fail++; Write-Host "  [FAIL] $Msg" -ForegroundColor Red }
}
$engine = Join-Path $RepoRoot 'kit\Block-The-Programs.ps1'
$toggleSrc = Join-Path $RepoRoot 'kit\desktop\Remote-Access-Toggle.ps1'
$work = Join-Path $env:TEMP ('rat-desktop-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $work | Out-Null
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

# the engine's functions, loaded without running the engine
$tokens = $null; $errors = $null
$ast = [Management.Automation.Language.Parser]::ParseFile($engine, [ref]$tokens, [ref]$errors)
foreach ($name in 'Get-FolderWeakness', 'Protect-Folder', 'Set-ShortcutRunAs', 'Install-DesktopShortcuts') {
    $fn = $ast.Find({ param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $name }, $true)
    Check ($null -ne $fn) "the engine defines $name"
    . ([scriptblock]::Create($fn.Extent.Text))
}
$TrustedSids = @('S-1-5-32-544', 'S-1-5-18', 'S-1-5-80-956008885-3418522649-1831038044-1853292631-2271478464')

try {
    Write-Host 'Run-as-administrator bit'
    $lnk = Join-Path $work 'test.lnk'
    $sh = New-Object -ComObject WScript.Shell
    $sc = $sh.CreateShortcut($lnk); $sc.TargetPath = (Join-Path $env:SystemRoot 'System32\notepad.exe'); $sc.Save()
    $before = [IO.File]::ReadAllBytes($lnk)
    Set-ShortcutRunAs $lnk
    $after = [IO.File]::ReadAllBytes($lnk)
    Check (([BitConverter]::ToUInt32($after, 20) -band 0x2000) -ne 0) 'the RunAsUser flag (0x2000) is set'
    $diff = @(0..($before.Length - 1) | Where-Object { $before[$_] -ne $after[$_] })
    Check ($before.Length -eq $after.Length -and $diff.Count -le 1 -and ($diff.Count -eq 0 -or $diff[0] -eq 21)) 'nothing but that one byte changed'
    $notLnk = Join-Path $work 'not-a-shortcut.lnk'
    [IO.File]::WriteAllBytes($notLnk, [byte[]](1..100))
    $refused = $false; try { Set-ShortcutRunAs $notLnk } catch { $refused = $true }
    Check $refused 'a file that is not a shortcut is refused'

    Write-Host 'Folder lock check'
    $open = Join-Path $work 'open'; New-Item -ItemType Directory -Path $open | Out-Null
    & icacls $open /grant '*S-1-5-32-545:(OI)(CI)M' /Q | Out-Null
    Check ($null -ne (Get-FolderWeakness $open)) 'a folder ordinary users can change is reported as weak'

    Write-Host 'Toggle (stub installer and undo tool)'
    $tdir = Join-Path $work 'install dir'; New-Item -ItemType Directory -Path $tdir | Out-Null
    $toggleText = [IO.File]::ReadAllText($toggleSrc)
    $adminLine = "if (-not `$isAdmin) { Write-Host 'This needs administrator rights. Use the desktop shortcut, which asks for them.'; Exit-With 2 }"
    Check ($toggleText.Contains($adminLine)) 'the toggle refuses to run without administrator rights'
    [IO.File]::WriteAllText((Join-Path $tdir 'Remote-Access-Toggle.ps1'), $toggleText.Replace($adminLine, '# (admin check removed by the test)'))
    $rec = Join-Path $work 'calls.txt'
    $stub = "Add-Content -LiteralPath '$rec' -Value ((Split-Path `$PSCommandPath -Leaf) + '|' + (`$args -join ' '))`r`nexit 0`r`n"
    $toggle = Join-Path $tdir 'Remote-Access-Toggle.ps1'
    function Invoke-Toggle([string]$Action, [string]$Typed) {
        $out = ($Typed + "`r`n`r`n") | & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $toggle -Action $Action 2>&1 | Out-String
        return [pscustomobject]@{ Rc = $LASTEXITCODE; Out = $out }
    }
    $r = Invoke-Toggle 'Block' ''
    Check ($r.Rc -eq 11) 'Block with no installer in the folder: exit 11'
    $r = Invoke-Toggle 'Unblock' 'y'
    Check ($r.Rc -eq 11) 'Unblock with no undo tool in the folder: exit 11, before asking'
    [IO.File]::WriteAllText((Join-Path $tdir 'Install-RmmAppControl.v2000-01-01.1.ps1'), $stub)
    [IO.File]::WriteAllText((Join-Path $tdir 'Revert-RemoteAccessBlock-WinOnly.v2000-01-01.1.ps1'), $stub)
    [IO.File]::WriteAllText((Join-Path $tdir 'choices.txt'), "T0A1S0R1`r`n")
    $r = Invoke-Toggle 'Unblock' 'n'
    Check ($r.Rc -eq 10 -and -not (Test-Path -LiteralPath $rec)) 'Unblock, answered n: exit 10, the undo tool is not run'
    Check ($r.Out -match 'SCAM') 'Unblock warns about scam callers before asking'
    $r = Invoke-Toggle 'Unblock' 'y'
    $calls = @(Get-Content -LiteralPath $rec -ErrorAction SilentlyContinue)
    Check ($r.Rc -eq 0 -and $calls.Count -eq 1 -and $calls[0] -eq 'Revert-RemoteAccessBlock-WinOnly.v2000-01-01.1.ps1|-NoPause') 'Unblock, answered y: the undo tool runs with -NoPause'
    Remove-Item -LiteralPath $rec
    $r = Invoke-Toggle 'Block' ''
    $calls = @(Get-Content -LiteralPath $rec -ErrorAction SilentlyContinue)
    Check ($r.Rc -eq 0 -and $calls.Count -eq 1 -and $calls[0] -eq 'Install-RmmAppControl.v2000-01-01.1.ps1|-Mode Enforce -Variant T0A1S0R1') 'Block re-applies the saved choices (choices.txt) without asking'
    Remove-Item -LiteralPath $rec
    [IO.File]::WriteAllText((Join-Path $tdir 'choices.txt'), "garbage`r`n")
    $r = Invoke-Toggle 'Block' ''
    $calls = @(Get-Content -LiteralPath $rec -ErrorAction SilentlyContinue)
    Check ($calls.Count -eq 1 -and $calls[0].EndsWith('-Variant T1A1S0R1')) 'an unreadable choices.txt falls back to the default T1A1S0R1'

    if ($isAdmin -and $env:CI) {
        Write-Host 'Install-DesktopShortcuts end to end (admin, CI runner)'
        $dir = Join-Path $env:SystemDrive 'RemoteAccessToolBlocker'
        New-Item -ItemType Directory -Force -Path (Join-Path $dir 'policy\variants') | Out-Null
        Set-Content -LiteralPath (Join-Path $dir 'policy\variants\RmmBlock-Enforce-T1A1S0R1.cip') -Value 'stand-in'
        $Here = Join-Path $RepoRoot 'kit'
        $inst = Join-Path $work 'Install-RmmAppControl.v2000-01-01.1.ps1'
        [IO.File]::WriteAllText($inst, $stub)
        $desk = Install-DesktopShortcuts 'T1A1S0R1' $inst
        Check ($null -eq (Get-FolderWeakness $dir)) 'the undo folder is locked to Administrators and SYSTEM'
        Check ((Get-Content -LiteralPath (Join-Path $dir 'choices.txt')).Trim() -eq 'T1A1S0R1') 'the choices are saved for the Block shortcut'
        foreach ($n in 'Block Remote Access', 'Unblock Remote Access') {
            $p = Join-Path $desk ($n + '.lnk')
            Check (Test-Path -LiteralPath $p) "$n is on the shared desktop"
            if (Test-Path -LiteralPath $p) {
                $s = $sh.CreateShortcut($p)
                Check ($s.Arguments -like ('*' + (Join-Path $dir 'Remote-Access-Toggle.ps1') + '*')) "$n runs the toggle in the locked folder"
                Check (([BitConverter]::ToUInt32([IO.File]::ReadAllBytes($p), 20) -band 0x2000) -ne 0) "$n is marked Run as administrator"
            }
        }
    } else { Write-Host '  (Install-DesktopShortcuts end to end runs only as administrator on CI)' }
} finally {
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
}
Write-Host ''
if ($script:Fail -eq 0) { Write-Host "ALL PASSED: $($script:Pass) checks" -ForegroundColor Green; exit 0 }
Write-Host "$($script:Fail) FAILED of $($script:Pass + $script:Fail)" -ForegroundColor Red
exit 1
