# Checks every committed policy XML (2 defaults + 32 variants) for the two hardening rules:
#  1. 'Enabled:Revoked Expired As Unsigned' is OFF. With it on, a file signed with a revoked or expired certificate
#     counts as unsigned, the deny-signer rules stop matching it, and the allow-all base lets it run. Old ScreenConnect
#     builds signed with ConnectWise's revoked certificate are a common scam tool.
#  2. The ScreenConnect OriginalFileName denies are in every variant (an unsigned or altered copy does not match a
#     signer rule, and renaming the file on disk does not change its OriginalFileName).
# Read-only, no administrator rights. Also checks the build script still carries both rules.
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$ns = @{ p = 'urn:schemas-microsoft-com:sipolicy' }
$expectNames = @(
    'ScreenConnect.ClientService.exe', 'ScreenConnect.WindowsClient.exe', 'ScreenConnect.WindowsBackstageShell.exe',
    'ScreenConnect.WindowsFileManager.exe', 'ScreenConnect.ClientService.dll', 'ScreenConnect.Client.dll',
    'ScreenConnect.Core.dll', 'ScreenConnect.Windows.dll'
)
$failures = 0
function Check([string]$Name, [bool]$Ok) {
    if ($Ok) { return }
    Write-Host "FAIL: $Name"; $script:failures++
}

$files = @(Get-ChildItem -LiteralPath (Join-Path $repo 'policy') -Filter '*.xml' -File) +
         @(Get-ChildItem -LiteralPath (Join-Path $repo 'policy\variants') -Filter '*.xml' -File)
Check 'expected 34 policy XML files' ($files.Count -eq 34)
foreach ($f in $files) {
    [xml]$x = Get-Content -Raw -LiteralPath $f.FullName
    $opts = @(Select-Xml -Xml $x -XPath '//p:Rules/p:Rule/p:Option' -Namespace $ns | ForEach-Object { $_.Node.InnerText })
    Check "$($f.Name): Revoked Expired As Unsigned is off" ($opts -notcontains 'Enabled:Revoked Expired As Unsigned')
    Check "$($f.Name): UMCI still on" ($opts -contains 'Enabled:UMCI')
    $denies = @(Select-Xml -Xml $x -XPath '//p:FileRules/p:Deny' -Namespace $ns | ForEach-Object { $_.Node })
    $names = @($denies | ForEach-Object { $_.GetAttribute('FileName') })
    foreach ($n in $expectNames) { Check "$($f.Name): denies $n" ($names -contains $n) }
    # every file-name deny must be referenced from the user-mode scenario, or it does nothing
    $refs = @(Select-Xml -Xml $x -XPath "//p:SigningScenario[@Value='12']/p:ProductSigners/p:FileRulesRef/p:FileRuleRef" -Namespace $ns | ForEach-Object { $_.Node.GetAttribute('RuleID') })
    foreach ($d in $denies) { Check "$($f.Name): $($d.GetAttribute('ID')) referenced in scenario 12" ($refs -contains $d.GetAttribute('ID')) }
    # RustDesk's file-name deny follows its toggle
    $rOn = ($f.BaseName -match 'R1$') -or ($f.BaseName -in 'RmmBlock-Enforce', 'RmmBlock-Audit')
    Check "$($f.Name): rustdesk.exe deny follows the R toggle" (($names -contains 'rustdesk.exe') -eq $rOn)
    Check "$($f.Name): no duplicate file-name denies" (@($names | Sort-Object -Unique).Count -eq $names.Count)
}

$build = @(Get-ChildItem -LiteralPath (Join-Path $repo 'src\appcontrol') -Filter 'Build-RmmAppControl.v*.ps1' -File | Sort-Object Name -Descending)[0]
$src = Get-Content -Raw -LiteralPath $build.FullName
Check 'build script removes Revoked Expired As Unsigned' ($src -match "RemoveOptions\s*=\s*@\('Enabled:Revoked Expired As Unsigned'\)")
foreach ($n in $expectNames) { Check "build script lists $n" ($src.Contains("'$n'")) }

if ($failures) { Write-Host "$failures policy hardening check(s) failed"; exit 1 }
Write-Host "PASS: policy hardening ($($files.Count) policy files)"
