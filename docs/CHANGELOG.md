## 2026.12.21.1 - LOLRMM catalogue update (0754D6A1)

- Built, checked by CI, merged and released automatically by the lolrmm-watch workflow. The App Control deny
  rules changed; the release notes list which ones. Catalogue SHA256 0754D6A189FD3F5F4F4873E248E49973EC1BE8BB26062D9F60AB817E6BBEB33D.

Not tested on a PC before release. Use Test mode first.

## 2026.12.10.5 - Old, revoked and unsigned ScreenConnect copies are blocked too

- A file signed with an expired or revoked certificate was NOT blocked. Microsoft's AllowAll template, which the
  policy is built on, has `Enabled:Revoked Expired As Unsigned` switched on: Windows then treats such a file as
  unsigned, the deny-signer rule no longer matches, and the allow-all base lets it run. Old ScreenConnect builds
  signed with ConnectWise's revoked certificate are a common scam tool. The build now removes that option from every
  policy. There are no allow rules, so this can only block more of the denied vendors' files.
- ScreenConnect is also blocked by file name (`OriginalFileName`, read from inside the file, so renaming it on disk
  does not help), which catches an unsigned or altered copy that no signer rule matches: the three client `.exe`
  files and the .NET assemblies the client service loads (8 names, from the 25.4.20.9295 client MSI). Always on, in
  all 32 variants.
- `Build-RmmAppControl` is now `v2026-12-10.1`. Rule set otherwise unchanged (same 140 signer rules, same
  catalogue SHA256 499E6152...); rebuilt locally from that catalogue, with the UltraViewer and Xeox publisher rules
  kept on the intermediate CA the CI runner chose.
- New test `tests/Test-PolicyHardening.ps1` (in CI): every committed policy has the option off and all ScreenConnect
  file-name denies referenced from the user-mode scenario.

Not yet checked: a revoked-certificate ScreenConnect build and an unsigned renamed copy refused on a real PC. Use
Test mode first (event 3076), then Block (event 3077).

## 2026.12.10.4 - LOLRMM catalogue update; shorter README

- The block rules are rebuilt from the current LOLRMM catalogue (SHA256 499E6152..., was 87D366BB...), merged from
  the first lolrmm-watch pull request. Two of the 140 rules changed: the publisher rules for UltraViewer and Xeox
  now pin Sectigo's intermediate CA instead of its root. Both tools stay blocked by their leaf rules too.
- LOLRMM added Ping32 (no certificate published, so no rule is possible), RdViewer, StifleR and VS Code Remote
  Tunnels (not on the vendor list), and removed Level.io and Microsoft Quick Assist (never blocked). No other rule
  changed. Most of the file churn is certificate dates moving by a day, because the runner builds in UTC.
- The README now covers only using the tool. Running it without the window, the tests, configuration, changing
  what is blocked and rebuilding moved to `docs/maintaining.md`; the "What gets blocked" section moved to
  `docs/how-it-works.md`.

- The weekly lolrmm-watch workflow now finishes the job itself: after opening its pull request it runs CI, merges
  when CI passes, and when the deny rules changed it bumps VERSION, adds a CHANGELOG entry, builds and checks the ZIP,
  publishes the release and starts the mirror. New vendors still need a person to add them.

Not yet checked: the rebuilt policy in Test mode on a PC.

## 2026.12.10.3 - Block is one click

- Block and Test mode no longer ask a second question. Pressing Block (or Install test mode) in the tick-box dialog
  installs it, and Cancel or closing the dialog changes nothing. Before this, the dialog said Continue and the
  script then asked "Apply the block now? [y/N]", so Block took two clicks.
- Undo still asks `[y/N]`, and the desktop Unblock shortcut still warns and asks.

## 2026.12.10.2 - Block / Unblock shortcuts on the desktop

- Blocking now puts two shortcuts on the shared desktop. Block Remote Access puts the block back with the same
  choices and doesn't ask. Unblock Remote Access warns about scam callers, asks `[y/N]`, then runs the undo tool,
  which backs up first. Both are marked Run as administrator and run
  `C:\RemoteAccessToolBlocker\Remote-Access-Toggle.ps1`. The choices are kept in `choices.txt` in that folder.
- `C:\RemoteAccessToolBlocker` is now locked to Administrators and SYSTEM (Users can only read), and the lock is
  checked after it's set. It used to inherit C:\'s default permissions, so any signed-in user could change the undo
  tool that an administrator runs. The lock and the Run-as-administrator bit reuse the tested code from
  remote-access-tool-blocker-script.
- If the shortcuts can't be created, the block stays installed. The last step says why, and running Block again
  retries.
- `Install-RmmAppControl` 2026-12-10.1 no longer tries to copy the undo tool onto itself when it's run from
  `C:\RemoteAccessToolBlocker` (which is what the Block shortcut does).
- New test, `tests/Test-DesktopShortcuts.ps1`: 16 checks without admin rights. On CI, which runs as admin, it also
  installs the folder lock and both shortcuts against a stand-in folder.

Not yet checked: double-clicking the shortcuts on a live PC (the UAC prompt, a real block and unblock).

## 2026.12.10.1 - New window; ESET list moved to its own repository

- The window is rebuilt on the [Script-Gui-Architecture](https://github.com/pupontech/Script-Gui-Architecture) kit
  (revision 2026-12-10.1). It has a step list, a live console, dialogs, light and dark themes, a small-screen
  layout, a not-on-power warning, a How to use this tool page and the Rubinit.net / pupontech.com credit line. The
  old WinForms window is gone.
- The window holds no blocking logic. Its four choices (Block, Show status and recent blocks, Test mode, Undo) run
  one console script, `kit/Block-The-Programs.ps1`, with `-Action Status|Block|Test|Undo` and the switches
  `-BlockTeamViewer`, `-BlockAnyDesk`, `-BlockSplashtop` and `-BlockRustDesk`, as listed in `kit/gui/steps.json`.
- In this release every change asked first, in the script: Block and Test printed what would be installed and what
  it replaced, then asked `[y/N]`, and Undo asked too. Closing a confirmation dialog always meant no, and declining
  exited 10 with nothing changed. (2026.12.10.3 dropped the question for Block and Test.)
- The tick boxes now start at the defaults (TeamViewer, AnyDesk and RustDesk blocked, Splashtop allowed), not at the
  choices already installed. Block and Test print the installed choices and say when the new ones replace them.
- The ESET website list, which was program 2, moved to its own repository,
  [remote-access-tool-blocker-eset](https://github.com/pupontech/remote-access-tool-blocker-eset), with its window,
  generators, ESET-aware undo tool, import guide and the HIPS prototype. This repository is now the Windows App
  Control block only, with no ESET in it.
- The release is one ZIP, `remote-tools-block-windows-<version>.zip`, holding the window, its script, the App
  Control scripts, the policies and the Windows-only undo tool. `full-kit-eset-*.zip` and the `kits/windows-only`
  copy of the window are retired, and `kits/1` is now `kit/`.
- The weekly LOLRMM watch covers the App Control rules only. The ESET website baseline files were removed from
  `data/lolrmm-baseline/`.
- Tests: `kit/tests/gui/Test-Gui.ps1` (the kit's own checks) and `tests/Test-GuiCallParity.ps1`, which drives every
  mode through the real catalog against a stub script and checks the exact arguments, answers, declines and
  failures. CI runs both and checks the release ZIP byte for byte against the source.

Not yet checked: Block, Test and Undo through the window were run against a stub script, not on a live PC. The UAC
relaunch and a 125-150% scaled screen still need a real PC.

## Unreleased - LOLRMM catalogue watch; block by default

- **Default change: TeamViewer, AnyDesk and RustDesk now start ticked (blocked) in programs 1 and 2; Splashtop
  still starts unticked (allowed).** This reverses the "allow four tools by default" part of 2026-10-14 for those
  three. All three windows, `$DefaultVariant` (T1A1S0R1) and the README now agree. Before, the full kit allowed all
  four while the Windows-only kit, the command-line default and the README's "What gets blocked" table blocked
  three. A PC with a policy already installed still loads its installed choices. `Test-ImportWorkflow` asserts the
  defaults in all three windows.

- Add the `lolrmm-watch` workflow: a weekly check of the LOLRMM catalogue that opens one rolling pull request when it changes, with a report of tool, website-list, deny-rule and unreviewed-vendor changes. `policy/` is rebuilt only when the deny rules change.
- README: "Customizing what gets blocked (with an AI agent)" - copy-paste prompts, a map of every block/allow setting, name lookups and a one-command rebuild (`Update-LolrmmBaseline.ps1 -Force`). Rebuild commands now pass `-OutDir .\policy` (the default writes to `src\appcontrol\policy`).
- Add `data/lolrmm-baseline/`, seeded from the catalogue the committed policy was built from (SHA256 87D366BB...).

## 2026.10.20.1 - ESET handoff failure recovery

- Keep opening the import guide when ESET discovery or startup fails; report the ESET error separately.
- Handle a missing guide without passing a null path to Test-Path, and report Notepad failures without aborting the handoff.
- Always restore program 2's buttons after BUILD, including when refreshing list status fails.
- Add failure-injection regressions using the actual production function and BUILD handler on PowerShell 5.1 and pwsh.
- Preserve committed file bytes on Windows checkout, and verify every full-kit ZIP member against Git source so line-ending conversion cannot silently change the deliverable.

Validation limits: process-start failures are injected; visible windows and importing the list into a real ESET installation remain owner live checks. Program 1 and the refresh-button alpha are unchanged.

## 2026.10.14.3 - Open list button

- Add a third button, Open list, to program 2. It opens the existing import file in Notepad without rebuilding or changing the clipboard.
- Keep BUILD and Open the list folder alongside it; disable all three while building.
- If no list exists, show BUILD-first guidance without starting Notepad.
- Windows regression tests exercise the real click handler, check the exact quoted path, unchanged file bytes, missing-file handling and busy state.

Validation limits: Windows CI verifies control and launch behavior with intercepted process starts; visible Notepad and manual ESET import remain owner live checks.

## 2026.10.14.2 - open the website list in Notepad

- BUILD in program 2 now opens the generated eset-blocked-urls.txt in Notepad as well as opening the import instructions.
- Preserve Explorer selection, verified clipboard file path, combined list and unticked tool defaults.
- Keep Notepad launch failure non-blocking and open the list before optional undo-tool installation.
- Regression coverage invokes the actual build handler on Windows PowerShell 5.1 and pwsh and checks the exact quoted Notepad path.

Validation limits: Windows CI verifies launch arguments; visible Notepad and manual ESET import require owner live testing. Windows-only behavior is unchanged.

## 2026.10.14.1 - import workflow fixes

- Fix the program 1/2 log control: coloured output requires RichTextBox; cosmetic colour errors cannot abort the run.
- Program 2 copies and verifies the import file path, opens Explorer before optional undo-tool installation, and keeps the list usable if that installer fails.
- Produce one combined ESET import list; remove a stale optional list on rebuild. Retain optional-tier review metadata and warn about legitimate AV/SaaS/VPN services.
- All four tool checkboxes start unticked in programs 1 and 2. Preserve installed-policy choices in program 1.
- Add Windows PowerShell 5.1 and pwsh regression coverage for the real window, clipboard, Explorer arguments and combined generator.

Validation: Windows-runner regression tests pass; visible Explorer behavior and manual ESET import still require owner live testing. The Windows-only kit remains unchanged in behavior.

# Changelog

All notable changes to this project. Dates are the versioning dates carried in the script filenames.

## Unreleased

### Changed: every launcher a person double-clicks is now `START-HERE.bat`

Each program's entry point was named after what it did (`Block-The-Programs.bat`,
`Block-The-Websites.bat`, `Remote-Tools-Block-Windows.bat`), which left the operator to work out which file to
open. All three are now **`START-HERE.bat`**, so the answer is the same in every folder:

| Folder | Double-click this |
|---|---|
| `1\` | `START-HERE.bat` |
| `2\` | `START-HERE.bat` |
| the Windows-only kit | `START-HERE.bat` |

The name is unambiguous because the programs live in separate folders, and the elevation relaunch uses `%~f0`, so
the launchers were already rename-safe. The helper launchers that code calls by name (`Run-RmmAppControl.bat`,
`Run-Revert.bat`, `Run-LolrmmUrlList.bat`) are unchanged, because renaming them would break the scripts that invoke
them. The scripts and docs that named the old launchers were updated, and the CI launcher contract now asserts
`kits/*/START-HERE.bat`.

### Fixed: program 1 no longer hands out ESET removal steps

The split exposed a real defect. Program 1 shipped the *shared* revert tool, and `Install-RmmAppControl` installs
the ESET-aware variant whenever it is present. So a PC with no antivirus at all still got
`docs\eset-remove-guide.txt` copied into `C:\RemoteAccessToolBlocker`. That is precisely the bug already fixed once
for the Windows-only kit ("a Windows-only deployment was told to go un-block something it had never blocked"), on
a new path.

The undo tool is now split along the same line as the programs:

- **Program 1** ships and installs the **ESET-free** variant (`…-WinOnly`). No ESET guide, no ESET steps.
- **Program 2** ships `revert/Install-ESET-Revert.v*.ps1`, which installs the **ESET-aware** variant and the guide
  when it builds a list, which is the only moment an ESET layer exists. It removes the ESET-free copy at the same
  time, so exactly one variant is ever present.

Verified by running it, not reading it: program 1's installer resolves to the WinOnly variant (winOnly=1, full=0)
and program 2's to the full one (winOnly=0, full=1) against the **extracted release ZIP**; installing program 2
over a folder holding the WinOnly variant removes that copy and leaves the full one plus `docs\eset-remove-guide.txt`.
The switch-over was run for real against a synthetic install directory.

Two defects were found that way. `Install-ESET-Revert` crashed writing its `README.txt`: `$readme = @()` is a
fixed-size array, so `.Add()` threw *"Collection was of a fixed size"*; it now uses a generic `List[string]`, the
same pattern the other installer already used. And the whole layout is now produced by
`build/build-release.sh`, which CI runs and asserts on the real ZIP, so the mapping cannot drift from the docs.

### Changed: the full kit is now two separate programs, in folders `1` and `2`

The full kit was one window doing two unrelated jobs, Windows App Control (the program blocker) and the ESET
website list. That forced the ESET steps, the ESET guide and the ESET wording onto every deployment, including
the ones with no ESET at all.

It is now two independent programs:

| Folder | Program | What it does | Needs |
|---|---|---|---|
| **`1\`** | `START-HERE.bat` | Blocks the remote-access **programs** with Windows App Control | Administrator. No antivirus. |
| **`2\`** | `START-HERE.bat` | Builds the **website** list, copies it, opens ESET + the paste guide | **ESET installed.** No admin. |

- **Neither program needs the other.** Program 1 never mentions ESET; program 2 never touches App Control, needs no
  administrator rights and cannot alter the machine's protection.
- Program 1's UNDO no longer walks through ESET removal steps. Program 2 reports the list's entry count in its own
  status line instead.
- Each program has its own ticks, so the tools you leave out are left out of that program's job.
- The Windows-only kit (`remote-tools-block-windows`) is unchanged. It was already App Control only.
- `kits/full/` is gone; the combined `START-HERE.bat` window no longer exists.

Enforced by a new CI contract: it fails the build if program 1 gains any ESET behaviour, if program 2 gains any App
Control reference, if either program loses its core, or if program 2's launcher starts requiring elevation.

### Added: an "Open the list folder" button (program 2)

The ESET paste is the one step that cannot be automated, and the program only showed the import file's path as text,
which the operator had to read and then navigate to by hand. Program 2 now carries **Open the list folder**,
which opens Explorer at `%USERPROFILE%\LOLRMM-UrlList\latest` with `eset-blocked-urls.txt` already selected, so it is
one click from ESET's **Import** dialog. Pressed before a list exists it says so and names the path it *will* write,
instead of opening nothing.

**BUILD** also opens the folder for you on the clipboard-failure path, since the file is the route that always works.

Verified by running the real generator the way the program invokes it (`-OutDir` at that exact path): 406 entries,
no BOM, `anydesk.com` present, Splashtop excluded. So the file the button selects is the one ESET imports.

### Fixed: the ESET list did not appear to arrive

Two independent defects, either of which alone makes the list look like it vanished.

**1. The window could die before it ever appeared.** The output-folder line ran at script scope with
`$ErrorActionPreference = 'Stop'`:

```powershell
$UrlOut = Join-Path $env:USERPROFILE 'LOLRMM-UrlList\latest'
```

If `USERPROFILE` is unset (service accounts, some elevated/RDP contexts) that throws, and it sits before the
form is constructed and before BLOCK is wired, so the window never opens and BLOCK appears to do nothing. The
launcher starts the window hidden, so there is no visible error either. The folder is now resolved defensively and
falls back to a folder beside the script.

**2. The list was written somewhere nobody was told about, and the clipboard was assumed to work.** The window
printed "list copied to the clipboard" without checking, and never disclosed where the file was. `Set-Clipboard`
returns nothing and can fail or write to a *different* session's clipboard when the process runs as administrator. So the
success message could be false while `eset-blocked-urls.txt` sat in an unmentioned folder. Now it:

- **always prints the import file path** and the entry count in the window,
- **reads the clipboard back** and only claims success when the contents actually match,
- when the clipboard fails, says so and points at the file: *"in ESET choose Import and pick that
  eset-blocked-urls.txt file"*,
- and reports each failure mode distinctly instead of collapsing them: generator not found (with the folder it
  searched), generator failed, generator ran but produced no file.

**Also guarded `$env:USERPROFILE` in both ESET generators** (`Get-LolrmmUrlList`, `Get-LolrmmHipsList`), which threw
on a default run without it; they now fall back to a folder beside the script.

Verified by running the real generator the way the window invokes it: 406 entries at the announced path, no BOM,
`anydesk.com` present, an excluded tool genuinely absent, `-OutDir` honoured on repeat runs, and a default run
without `USERPROFILE` falling back instead of crashing.

## 2026.10.11

### Windows-only kit: its removal tool no longer has the ESET part

The Windows-only kit installs no ESET layer, but the shared revert tool unconditionally opened ESET, printed ESET
removal steps and shipped the ESET guide, so a Windows-only deployment was told to go un-block something it had
never blocked. Fixed by generating two variants from one source:

| Kit | Variant installed | Behaviour |
|---|---|---|
| Windows-only | `Revert-RemoteAccessBlock-WinOnly.v*.ps1` | App Control removal only. No ESET window, no ESET steps, no guide, and it does not read the `LOLRMM-UrlList` folder at all. |
| Full (ESET) | `Revert-RemoteAccessBlock.v*.ps1` | Removes the policy and walks through taking the website list back out of ESET. |

- The installer picks the variant the kit ships, and **removes the other variant** if a previous install used it,
  so a PC moved to Windows-only can never keep an ESET-capable script.
- The ESET guide is not installed on the Windows-only path; its `docs\` folder is not created at all.
- Each variant writes a matching `README.txt`, so the instructions on the PC match what that script does.
- Both variants are generated from one marked-up source (never hand-edited), so they cannot drift.

Verified by running the installed copies: the Windows-only copy completes a full revert with **zero** ESET
actions (no ESET line in the output, no ESET-named file anywhere in the install, no `docs\`, no `eset-lists\`
backup), while the full copy still presents the ESET guide and steps. Switching kits in both directions leaves
exactly one variant installed.

### Fixed the dry run: `-WhatIf` did not work

`-WhatIf` was documented in the README, the release notes, the script's own help and the launcher comments, but it
wasn't a parameter at all. `[CmdletBinding()]` alone does not add it to a script, so the switch failed to
bind with *"A parameter cannot be found that matches parameter name 'WhatIf'"*. The one guardrail that shows what a
revert would do without changing anything was unusable.

Making it exist via `SupportsShouldProcess` was tried and rejected: that works, but makes PowerShell intercept every
`ShouldProcess`-aware cmdlet the script calls (`New-Item`, `Add-Content`, `Set-Content`, …) and emit its own
framework chatter, burying the dry run the operator is meant to read. `-WhatIf` is now an explicit switch driving
the same guard. Nothing is written when it is set, with readable output.

Three further defects surfaced only once the dry run actually ran:

- A crash on the dry-run path. `Say '[dry run] would write a log line to ' $LogFile` does not concatenate: the
  path bound to `-ForegroundColor` and died with *"Cannot convert value '…\Revert.log' to type System.ConsoleColor"*.
  Fixed at all three sites by parenthesising the expression.
- **`$env:USERPROFILE` unguarded** in the ESET-only backup loop, so a host without it died with a bare null-`Path`
  error. Only the full variant hit it, which is why the Windows-only copy ran clean.
- **`$env:windir` unguarded**, so the tool died at startup on any host lacking it. It now refuses with a specific
  message and exit code 9 ("This tool needs Windows") instead of an error naming no useful line.

## 2026.10.11

### Standalone revert / restore tool (`C:\RemoteAccessToolBlocker`)

- `revert/` is a self-contained undo tool (`Run-Revert.bat` + `Revert-RemoteAccessBlock`). Applying a block now
  installs a copy of it to `C:\RemoteAccessToolBlocker` on the PC, so the block can be removed later without the
  original kit, the network, or the repository.
- Revert backs up the installed policy, its toggles and mode, the generated ESET lists and a machine summary
  into `backups\<timestamp>\` (one dated folder per revert, never overwritten), then removes the App Control policy
  and opens ESET with a removal guide. The repository path is untouched.
- Restore (`-Restore`) lists the dated backups and re-installs the policy with its original toggles, so the block
  can be put back without the kit.
- **`-WhatIf`** dry-runs the whole thing and reaches neither removal call.
- **`-NoPause`** for remote/unattended use; **`-RemoveFolder`** to delete the folder and backups afterwards,
  refusing unless the folder is actually named `RemoteAccessToolBlocker`.
- Shipped inside both kit ZIPs and wired into `Install-RmmAppControl`, which copies it after a successful
  Enforce/Audit install and takes a dated backup of any previous install first.
- The ESET website list remains a manual removal, because ESET exposes no interface a script can use. The tool backs
  up the generated list, opens ESET and prints the exact clicks, including a warning for the case where the entries
  went into ESET's own built-in list rather than a list you created.

Verified by execution, not inspection: both the repo layout and an extracted release ZIP install the tool
correctly; policies land at `policy\variants\` with all 32 variants; a repeat install backs up the previous
backups instead of clobbering them. Three defects were found and fixed that way: the release-ZIP layout was never
detected, the ESET guide never copied, and the policies landed double-nested because `-LiteralPath` does not expand
a `*` glob.

## 2026.10.11

First public release. The work below was done as a single continuous effort on 2026-10-07, 2026-10-08 and
2026-10-11, so the history is recorded by date rather than by release tag.

### 2026-10-11: App Control layer, ESET website list, front end (v3)

- **Windows App Control layer added.** `Build-RmmAppControl` turns the LOLRMM code-signing certificates into a
  deny policy on top of Microsoft's `AllowAll.xml` template. Leaf and publisher rules per vendor, so renewal under
  the same CA keeps blocking. Fixed policy ID, multiple-policy format, so a rebuild replaces the installed policy
  rather than stacking.
- **Status-filter fix.** CodeIntegrity 3076/3077 events carry the *policy ID*, not its name; the status view now
  filters on the GUID.
- **ESET website list** (`Get-LolrmmUrlList`, v1). Catalogue domains to an ESET import file (~406 masks) with
  shared-platform safety filtering, tiered optional entries, and review CSVs. Read-only.
- **Unified front end** (`RmmBlocker` window). BLOCK / UNDO / Test mode / Refresh status, with checkbox toggles.
- **Toggle support, v2.** TeamViewer, AnyDesk and Splashtop switchable per PC, with all eight combinations
  pre-built so Windows Home PCs can switch without ConfigCI. The installed combination is written into the policy
  name and read back by the window.
- **RustDesk toggle and file-name rule, v3.** RustDesk is not in the catalogue; its certificate was taken from the
  official 1.5.0 Windows build and embedded in the builder, alongside an `rustdesk.exe` `OriginalFileName` deny
  that catches self-built "custom client" copies. All 16 combinations × 2 modes = 32 policies pre-built.
  Default is `T1A1S0R1`.
- **Windows-only kit** (`remote-tools-block-windows`), the same window without the ESET steps, sharing the policy
  ID so either kit replaces the other's install.

### 2026-10-08: ESET HIPS path list

- Prototype (`Get-LolrmmHipsList`) turning the catalogue into ESET HIPS path lists, with disk scanning,
  confidence ratings and a skipped-items report. Read-only. Superseded by the App Control layer, because path
  rules miss portable and renamed copies. Kept in `src/eset/` as experimental.

### 2026-10-07: HIPS prototype

- First prototype (`archive/eset-hips-poc`), automating the evidence-gathering steps of a manual ESET HIPS rule
  test: hash verification, private evidence folders, `ecmd /getcfg` exports before and after a hand-made rule,
  running a known test executable unelevated via a one-shot scheduled task, XML diffs, and a sanitized result
  file. The rule creation and removal stayed manual by design. Kept in `archive/` for history; superseded.

## Verified status at this release

Read [`docs/testing.md`](docs/testing.md) for the full picture. In short:

- Checked on a real PC: the policy loads, audit mode logged AnyDesk, TeamViewer and ScreenConnect (3076),
  enforcement blocked AnyDesk (3077), and the ESET URL import worked.
- Not yet seen on a PC: a RustDesk block, the window buttons clicked by an automated test, and Windows Home.