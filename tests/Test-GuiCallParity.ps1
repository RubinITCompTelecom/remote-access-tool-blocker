<#
  Test-GuiCallParity.ps1 - drives the REAL gui\steps.json of program 1 (kits\1) and program 2 (kits\2)
  through each kit's headless core (gui\Gui.Core.psm1) against a STUB engine, and checks that the window
  makes exactly the calls the old buttons made: which script, which arguments, which answers.

  The stub stands in for Block-The-Programs.ps1 / Block-The-Websites.ps1. It records "arguments|answer"
  to a file, prints the same confirmation question the real engine prints (taken from the catalog's own
  Needles, so wording drift between engine and catalog is caught by Test-Gui.ps1 part B), and exits with
  the code the test asks for. The real engines are never run here: they change the PC.

  Needs no admin and touches nothing outside a temp folder. Windows PowerShell 5.1.

      powershell -NoProfile -ExecutionPolicy Bypass -File tests\Test-GuiCallParity.ps1

  Exit 0 = all checks passed.
#>
param([string]$RepoRoot = (Split-Path $PSScriptRoot -Parent))
Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

$script:Failures = New-Object System.Collections.ArrayList
$script:Passes = 0
function Check([bool]$Condition, [string]$Message) {
    if ($Condition) { $script:Passes++; Write-Host ('  [pass] ' + $Message) -ForegroundColor Green }
    else { [void]$script:Failures.Add($Message); Write-Host ('  [FAIL] ' + $Message) -ForegroundColor Red }
}
$work = Join-Path $env:TEMP ('rat-gui-parity-' + [guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $work -Force

# The stub engine. $args keeps switches as plain strings, so the record shows exactly what was passed.
$stub = @'
$log = $env:RAT_STUB_LOG
$line = ($args -join ' ')
$answer = ''
$question = ''
$i = [array]::IndexOf($args, '-Action')
$action = $(if ($i -ge 0 -and $i + 1 -lt $args.Count) { $args[$i + 1] } else { '' })
if ($action -eq 'Block') { $question = 'Apply the block now? [y/N]' }
if ($action -eq 'Test') { $question = 'Install test mode now? [y/N]' }
if ($action -eq 'Undo') { $question = 'Remove the program block from this PC? [y/N]' }
Write-Host 'LOG: C:\stub\RmmAppControl.log'
Write-Host 'STATE: stub state'
if ($action -eq 'Build') { Write-Host ('LISTFILE: ' + $env:RAT_STUB_LIST); Write-Host 'ENTRIES: 42'; Write-Host 'CLIPBOARD: copied' }
if ($question) {
    Write-Host $question -NoNewline
    $answer = [string](Read-Host)
}
Add-Content -LiteralPath $log -Value ($line + '|' + $answer.Trim())
if ($question -and $answer.Trim() -ne 'y') { exit 10 }
$rc = $env:RAT_STUB_RC
if ($rc -and ($env:RAT_STUB_RC_ACTION -eq $action)) { exit ([int]$rc) }
exit 0
'@

function New-StubTool([string]$Kit, [string]$Engine) {
    $root = Join-Path $work ($Kit + ' tool (1)')
    $null = New-Item -ItemType Directory -Path $root -Force
    Copy-Item -LiteralPath (Join-Path $RepoRoot ('kits\' + $Kit + '\gui')) -Destination $root -Recurse
    [IO.File]::WriteAllText((Join-Path $root $Engine), $stub, [Text.Encoding]::ASCII)
    return $root
}

function Invoke-Run {
    # One run of a mode, as the window would make it. $Ask = values the operator ticked (or $null = refused);
    # $Button = index of the button clicked on a confirmation ($null = the dialog was closed).
    param([string]$Root, [string]$Mode, $Ask, $Button, [int]$Rc = 0, [string]$RcAction = '')
    $log = Join-Path $work ([guid]::NewGuid().ToString('N') + '.log')
    $env:RAT_STUB_LOG = $log
    $env:RAT_STUB_RC = $(if ($Rc) { [string]$Rc } else { '' })
    $env:RAT_STUB_RC_ACTION = $RcAction
    $env:RAT_STUB_LIST = Join-Path $work 'eset-blocked-urls.txt'
    [IO.File]::WriteAllText($env:RAT_STUB_LIST, "*.example`r`n")
    $sess = New-GuiSession -Mode $Mode -ToolRoot $Root -RunRootBase (Join-Path $work 'runs') -Interactive
    $sess.RunRoot = Initialize-GuiRunRoot -Session $sess
    $saved = Set-GuiConsoleEncoding
    try {
        while ($a = Get-GuiNextAction -Session $sess) {
            if ($a.Kind -eq 'Ask') {
                $def = Get-GuiAsk -Session $sess -Name $a.Ask
                $vals = @{}
                foreach ($c in @(ConvertTo-GuiItems (Get-GuiProp $def 'Checks' $null))) { $vals[[string]$c.Key] = $false }
                $sets = [string](Get-GuiProp $def 'Sets' '')
                if ($null -eq $Ask) { $vals[$sets] = $false }
                else { foreach ($k in $Ask.Keys) { $vals[$k] = $Ask[$k] }; $vals[$sets] = $true }
                Set-GuiAnswer -Session $sess -Ask $a.Ask -Values $vals
                continue
            }
            $deadline = (Get-Date).AddSeconds(30)
            $child = Start-GuiChild -ScriptPath $a.ScriptPath -ArgumentList $a.Args -WorkingDirectory $Root
            try {
                do {
                    $u = Update-GuiChild -Child $child
                    Update-GuiCapture -Session $sess -Action $a -Lines $u.Lines
                    if ($u.Exited) { break }
                    $prompt = Get-GuiPendingPrompt -Child $child -Catalog $sess.Catalog -Call $a.Call
                    if ($prompt -and $prompt.Kind -eq 'Known') {
                        $send = Resolve-GuiPromptSend -Row $prompt.Row -ButtonIndex $Button -Typed ''
                        Send-GuiAnswer -Child $child -Text $send.Send
                    }
                    Start-Sleep -Milliseconds 100
                } while ((Get-Date) -lt $deadline)
                if (-not $u.Exited) { throw ('Stub did not finish: ' + $a.Title) }
                [void](Complete-GuiAction -Session $sess -Action $a -ExitCode $u.ExitCode)
            } finally {
                if (-not $child.Finished) { Stop-GuiChild $child }
                $child.Process.Dispose()
            }
        }
    } finally { Restore-GuiConsoleEncoding $saved }
    $calls = @(); if (Test-Path -LiteralPath $log) { $calls = @(Get-Content -LiteralPath $log) }
    return [pscustomobject]@{ Session = $sess; Calls = $calls }
}
function Same([object[]]$Got, [string[]]$Want) { return (($Got -join "`n") -ceq ($Want -join "`n")) }

$defaults = @{ TeamViewer = $true; AnyDesk = $true; RustDesk = $true; Splashtop = $false }

# ---- program 1 --------------------------------------------------------------------------------------
Write-Host 'Program 1 (kits\1) - Block the remote-access programs'
Import-Module (Join-Path $RepoRoot 'kits\1\gui\Gui.Core.psm1') -Force
$root1 = New-StubTool '1' 'Block-The-Programs.ps1'

$cat = Get-GuiCatalog -Path (Join-Path $root1 'gui\steps.json')
$ask = @(ConvertTo-GuiItems $cat.Asks.Choose.Checks)
Check ((@($ask | Where-Object { $_.Checked } | ForEach-Object { $_.Key }) -join ',') -eq 'TeamViewer,AnyDesk,RustDesk') 'TeamViewer, AnyDesk and RustDesk start ticked (blocked)'
Check (@($ask | Where-Object { $_.Key -eq 'Splashtop' -and -not $_.Checked }).Count -eq 1) 'Splashtop starts unticked (allowed)'
Check ((@(Get-GuiModes -Catalog $cat | ForEach-Object { $_.Name }) -join ',') -eq 'Block,Status,Test,Undo') 'modes: Block, Status, Test, Undo'

$r = Invoke-Run -Root $root1 -Mode Status
Check (Same $r.Calls @('-Action Status|')) 'Status: one read-only call'
Check ($r.Session.Vars['State'] -eq 'stub state') 'Status: the state line is captured for the results panel'

$r = Invoke-Run -Root $root1 -Mode Block -Ask $defaults -Button 0
Check (Same $r.Calls @('-Action Block -BlockTeamViewer -BlockAnyDesk -BlockRustDesk|y', '-Action Status|')) 'Block, default ticks, Block clicked: T1A1S0R1 is applied, then the status is shown'
Check ((Get-GuiFinalStatus $r.Session) -eq 0 -and -not $r.Session.Stopped) 'Block: the run finishes cleanly'

$r = Invoke-Run -Root $root1 -Mode Block -Ask @{ TeamViewer = $false; AnyDesk = $true; RustDesk = $false; Splashtop = $true } -Button 0
Check (Same $r.Calls @('-Action Block -BlockAnyDesk -BlockSplashtop|y', '-Action Status|')) 'Block, custom ticks: only the ticked tools are passed'

$r = Invoke-Run -Root $root1 -Mode Block -Ask $defaults -Button 1
Check (Same $r.Calls @('-Action Block -BlockTeamViewer -BlockAnyDesk -BlockRustDesk|n', '-Action Status|')) 'Block, "Do not block" clicked: the engine gets n'
Check ((Get-GuiFinalStatus $r.Session) -eq 0) 'Block declined: counted as declined, not as a failure'
Check (@($r.Session.Results | Where-Object { $_.Message -like 'Not installed - you declined*' }).Count -eq 1) 'Block declined: recorded as declined'

$r = Invoke-Run -Root $root1 -Mode Block -Ask $defaults -Button $null
Check (Same $r.Calls @('-Action Block -BlockTeamViewer -BlockAnyDesk -BlockRustDesk|n', '-Action Status|')) 'Block, confirmation closed with X: the engine gets n, never y'

$r = Invoke-Run -Root $root1 -Mode Block -Ask $null
Check (Same $r.Calls @('-Action Status|')) 'Block, choices cancelled: the engine is not run, only the status'
Check (@($r.Session.Results | Where-Object { $_.Status -eq 'Skipped' }).Count -eq 1) 'Block cancelled: the step is recorded as skipped'

$r = Invoke-Run -Root $root1 -Mode Block -Ask $defaults -Button 0 -Rc 5 -RcAction Block
Check (Same $r.Calls @('-Action Block -BlockTeamViewer -BlockAnyDesk -BlockRustDesk|y')) 'Block fails (exit 5): the run stops, nothing else runs'
Check ($r.Session.Stopped -and (Get-GuiFinalStatus $r.Session) -eq 5) 'Block fails: the failure is the final status'

$r = Invoke-Run -Root $root1 -Mode Test -Ask $defaults -Button 0
Check (Same $r.Calls @('-Action Test -BlockTeamViewer -BlockAnyDesk -BlockRustDesk|y', '-Action Status|')) 'Test mode: audit with the same choices, then the status'

$r = Invoke-Run -Root $root1 -Mode Undo -Button 0
Check (Same $r.Calls @('-Action Undo|y', '-Action Status|')) 'Undo, Remove clicked: removed, then the status'
Check (@(Get-GuiResultItems -Session $r.Session | Where-Object { $_.Label -eq 'Restart' }).Count -eq 1) 'Undo: the finish panel says to restart'

$r = Invoke-Run -Root $root1 -Mode Undo -Button 1
Check (Same $r.Calls @('-Action Undo|n', '-Action Status|')) 'Undo, "Keep the block" clicked: the engine gets n'
Check ((Get-GuiFinalStatus $r.Session) -eq 0) 'Undo declined: not a failure'
Remove-Module Gui.Core -Force

# ---- program 2 --------------------------------------------------------------------------------------
Write-Host 'Program 2 (kits\2) - Block the remote-access websites (ESET)'
Import-Module (Join-Path $RepoRoot 'kits\2\gui\Gui.Core.psm1') -Force
$root2 = New-StubTool '2' 'Block-The-Websites.ps1'
$cat = Get-GuiCatalog -Path (Join-Path $root2 'gui\steps.json')
$ask = @(ConvertTo-GuiItems $cat.Asks.Choose.Checks)
Check ((@($ask | Where-Object { $_.Checked } | ForEach-Object { $_.Key }) -join ',') -eq 'TeamViewer,AnyDesk,RustDesk') 'website list: TeamViewer, AnyDesk and RustDesk start ticked'
Check ($cat.Tool.RequireAdmin -eq $false) 'program 2 needs no administrator rights'

$r = Invoke-Run -Root $root2 -Mode Build -Ask $defaults
Check (Same $r.Calls @('-Action Build -BlockTeamViewer -BlockAnyDesk -BlockRustDesk|')) 'Build, default ticks: one call with the ticked tools'
$items = @(Get-GuiResultItems -Session $r.Session)
Check (@($items | Where-Object { $_.Label -eq 'Import file' -and $_.Path -eq $env:RAT_STUB_LIST }).Count -eq 1) 'Build: the import file is offered on the finish panel'
Check (@($items | Where-Object { $_.Label -eq 'Entries' -and $_.Value -eq '42' }).Count -eq 1) 'Build: the entry count is shown'

$r = Invoke-Run -Root $root2 -Mode Build -Ask @{ TeamViewer = $false; AnyDesk = $false; RustDesk = $true; Splashtop = $true }
Check (Same $r.Calls @('-Action Build -BlockSplashtop -BlockRustDesk|')) 'Build, custom ticks: only the ticked tools are passed'

$r = Invoke-Run -Root $root2 -Mode Build -Ask $null
Check ($r.Calls.Count -eq 0) 'Build cancelled: nothing runs'

$r = Invoke-Run -Root $root2 -Mode Build -Ask $defaults -Rc 3 -RcAction Build
Check ($r.Session.Stopped -and (Get-GuiFinalStatus $r.Session) -eq 3) 'Build fails (exit 3): the run stops with that status'

$r = Invoke-Run -Root $root2 -Mode OpenFolder
Check (Same $r.Calls @('-Action OpenFolder|')) 'Open the list folder: one call'
$r = Invoke-Run -Root $root2 -Mode OpenList -Rc 2 -RcAction OpenList
Check (Same $r.Calls @('-Action OpenList|') -and (Get-GuiFinalStatus $r.Session) -eq 0) 'Open the list with no list built (exit 2): a warning, not a failure'
Remove-Module Gui.Core -Force

Remove-Item Env:RAT_STUB_LOG, Env:RAT_STUB_RC, Env:RAT_STUB_RC_ACTION, Env:RAT_STUB_LIST -ErrorAction SilentlyContinue
try { Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction Stop } catch { }
Write-Host ''
if ($script:Failures.Count -eq 0) { Write-Host ('ALL PASSED: ' + $script:Passes + ' checks') -ForegroundColor Green; exit 0 }
Write-Host ($script:Failures.Count.ToString() + ' FAILED of ' + ($script:Passes + $script:Failures.Count)) -ForegroundColor Red
exit 1
