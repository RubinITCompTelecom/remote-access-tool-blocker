
# vibe coded use at your own risk
# Remote Access Tool Blocker (Windows App Control)

> Designed by [pupontech](https://github.com/pupontech) in collaboration with Rubin IT. A read-only mirror of this repository is kept at [RubinITCompTelecom/remote-access-tool-blocker](https://github.com/RubinITCompTelecom/remote-access-tool-blocker). Make changes in [pupontech/remote-access-tool-blocker](https://github.com/pupontech/remote-access-tool-blocker).

Tech-support scammers don't write their own malware. They talk the victim into installing a real remote-support
program: AnyDesk, TeamViewer, ScreenConnect, RustDesk, UltraViewer, Supremo, AeroAdmin or one of about fifty
others. This tool stops those programs from starting on an ordinary Windows 10 or 11 PC.

It needs no antivirus. The block is a Windows App Control (WDAC) policy that denies each vendor's code-signing
certificate, so it doesn't matter where the program is or what it's called. A renamed copy, an email attachment, a
download in the Downloads folder and a copy on a USB stick are all signed by the same certificate, and all blocked.

Two related tools:

- If the PC was already hit, run [SC-VirusCleaner](https://github.com/pupontech/SC-VirusCleaner) first. It finds
  the ScreenConnect the scammer installed, shows which relay server each copy calls home to, removes the copies you
  choose (to quarantine, never deleted), checks what else starts with Windows and writes a report. Then block here
  so it can't come back.
- If the PC runs ESET, [remote-access-tool-blocker-eset](https://github.com/pupontech/remote-access-tool-blocker-eset)
  builds a list of the same tools' websites for ESET's web filter. It's optional and separate.

![The Block the Remote-Access Programs window](docs/images/window.png)

## Quick start

1. Download `remote-tools-block-windows-<version>.zip` from the latest release.
2. Extract it anywhere on the PC and keep the files together. The window looks for its scripts and the `policy`
   folder next to itself.
3. Double-click `START-HERE.bat` and accept the administrator prompt. It asks once.
4. Choose **Block the programs** and press **Start**.
5. Tick the tools to block and press **Block**. TeamViewer, AnyDesk and RustDesk start ticked, Splashtop starts
   unticked. Untick anything the customer's own IT support uses.

That's it. The last step shows the state (PROTECTED, TEST MODE or NOT protected) and which tools are blocked.
Programs that are already running keep running until they're closed. New starts are blocked.

The window has three other choices:

| Choice | What it does |
|---|---|
| Show status and recent blocks | Changes nothing. Shows the installed block, its choices and the last 14 days of events: `[3077]` is a block, `[3076]` is a would-be block in test mode. |
| Test mode | Installs the same rules in audit mode. Nothing is blocked; Windows only logs. It replaces the block if one is installed. |
| Undo | Removes the block after you confirm. Restart the PC to finish. |

The button in the window's header, How to use this tool, opens a one-page guide (`How to use.html`).

### Block and Unblock on the desktop

Blocking also puts two shortcuts on the desktop, for every user of the PC:

![The Block Remote Access and Unblock Remote Access shortcuts](docs/images/desktop-shortcuts.png)

Block Remote Access puts the block back with the same choices. It doesn't ask, because blocking is the safe
direction.

Unblock Remote Access tells the person that anyone who phoned and asked for this is a scammer, asks `[y/N]`, and
only then removes the block through the undo tool, which backs it up first. Restart the PC to finish. Tell the
customer the same thing out loud: nobody legitimate will ever ask them to press it.

Both shortcuts are marked Run as administrator, so Windows asks for an admin password. They run
`C:\RemoteAccessToolBlocker\Remote-Access-Toggle.ps1`. Because it runs with administrator rights, the
folder is locked so only Administrators and SYSTEM can change it, and the lock is checked after it's set. The
choices Block puts back are in `choices.txt` in the same folder.

If the shortcuts can't be created, the block is still installed and the last step says why; run Block again to
retry. Undo in the window leaves the shortcuts in place so the block can be put back. Test mode doesn't create them.

### Undoing it later

When the block is applied, the undo tool is copied to `C:\RemoteAccessToolBlocker`, so the block can be removed
later without the kit, the network or this repository. The desktop shortcuts use the same folder:

```
C:\RemoteAccessToolBlocker\
  Run-Revert.bat                          <- the undo tool (Unblock Remote Access runs it too)
  Revert-RemoteAccessBlock-WinOnly.ps1    (removes the App Control block only)
  Remote-Access-Toggle.ps1                (what the desktop shortcuts run)
  Install-RmmAppControl.v*.ps1, choices.txt   (used by Block Remote Access)
  README.txt
  policy\                                 (the built policies, to put the block back)
  backups\                                (created by the first revert)
```

| Command | What it does |
|---|---|
| `Run-Revert.bat` | Backs up, then removes the policy. |
| `Run-Revert.bat -WhatIf` | Shows every step and changes nothing. |
| `Run-Revert.bat -Restore` | Puts a backed-up block back, with its original choices. |
| `Run-Revert.bat -NoPause` | Doesn't wait for a key press at the end, for remote or unattended use. |
| `Run-Revert.bat -RemoveFolder` | Also deletes the folder and its backups after reverting. |

A revert never loses the way back. Before it removes anything it copies the installed policy, its choices and
mode and a machine summary into `backups\<timestamp>\`, one folder per revert, and `-Restore` reads them back.

Anyone with local administrator rights can use this folder to undo the block. That's deliberate. The alternative
is a PC nobody can un-block without hunting down the original kit.

If the ESET website list was also used on the PC, its own undo tool replaces this one with a version that also
walks you through taking the list out of ESET.

### Running it without the window

The window is built on the [Script-Gui-Architecture](https://github.com/pupontech/Script-Gui-Architecture) kit
(PowerShell 5.1 and WPF, kit revision 2026-12-10.1). It holds none of the blocking logic. Every choice runs one
console script, `Block-The-Programs.ps1`, with the arguments listed in `gui\steps.json`, and the script works the
same way on its own in an elevated PowerShell:

```powershell
.\Block-The-Programs.ps1 -Action Status
.\Block-The-Programs.ps1 -Action Block -BlockTeamViewer -BlockAnyDesk -BlockRustDesk   # blocks at once
.\Block-The-Programs.ps1 -Action Test  -BlockTeamViewer -BlockAnyDesk -BlockRustDesk
.\Block-The-Programs.ps1 -Action Undo                                                   # asks [y/N], restart after
```

In the window, Block and Test mode take one click: the button in the tick-box dialog installs it, and Cancel or
closing the dialog changes nothing. Undo asks `[y/N]` in the script itself; the window shows that as a dialog, and
closing it counts as no.

Exit codes: 0 done, 2 needs administrator rights, 4 the policy is missing and this PC can't build it, 10 you
declined and nothing changed, 11 part of the kit is missing. Anything else comes from `Install-RmmAppControl`.
`Run-RmmAppControl.bat` is still there as a console fallback.

## Test before you enforce

Choose Test mode first. It installs the same rules in audit mode, so nothing is blocked but Windows logs what would
have been. Start the program you expect to be blocked, run Show status and recent blocks, and look for a `[3076]`
line for it. Then choose Block the programs.

## What gets blocked

About 55 tools from 52 vendors are always blocked, including ScreenConnect (ConnectWise Control), UltraViewer,
Supremo, AeroAdmin, Remote Utilities, Remote Manipulator System, LiteManager, DW Service, Tactical RMM, Atera,
NinjaRMM, Action1, Syncro, SuperOps, MeshCentral, HopToDesk, Getscreen, SimpleHelp and ISL Online. Every rule is
listed in [`policy/signers.csv`](policy/signers.csv).

Four tools are tick boxes, because a customer's own IT support may use one:

| Toggle | Tool | Default |
|---|---|---|
| `T` | TeamViewer | blocked |
| `A` | AnyDesk | blocked |
| `S` | Splashtop | allowed |
| `R` | RustDesk | blocked |

Splashtop starts allowed because a lot of IT shops support their customers with it, and blocking it cuts the shop
off from the PC. Its tick box says so. To change the default for your own deployment, see
[Configuration](#configuration).

All 16 combinations are prebuilt in `policy/variants/` (enforce and audit, 32 files), so a PC that can't build a
policy itself, such as Windows Home, can still switch between them.

Some vendors aren't blocked by default because they also sign software people use on purpose: NetSupport School,
Impero/Netop and Veyon in schools, and GoTo, Zoho, AOMEI, RealVNC, Famatech (Advanced IP Scanner), Kaseya, N-able
and Ivanti. The vendor list is checked by hand; add these with `-IncludeOptional` when you rebuild.

Some publishers are never blocked, whatever the lists say: Microsoft, Google, ESET, Adobe and similar. The upstream
catalogue attaches unrelated certificates to a few tools, and without this guard an unattended rebuild would block
ordinary software.

## How it works

The policy starts from Microsoft's `AllowAll.xml` template, which allows everything, and adds deny rules for
specific code-signing certificates in the user-mode scenario only. Script enforcement stays off, so PowerShell
isn't forced into Constrained Language Mode and normal administration keeps working.

Each vendor certificate gets two rules. The leaf rule matches the TBS hash of the vendor's own certificate. The
publisher rule matches the certificate authority one level below the root plus the vendor's common name, and it's
the one that survives renewal: when the vendor reissues its certificate under the same CA, the rule still matches.

Renaming the file, saving it somewhere else or running it from a USB stick doesn't change the signature, so none of
those get past it.

The policy has a fixed ID, `{2D13BFB7-4304-4847-9CDD-37820D3EE9B7}`, so installing a newer build replaces the old
one instead of adding a second policy.

More detail is in [`docs/how-it-works.md`](docs/how-it-works.md).

## Testing it

1. Install the policy in audit mode: Test mode in the window, or `Run-RmmAppControl.bat -Mode Audit`.
2. Close the remote tool if it's running. App Control blocks new starts; it doesn't kill running processes.
3. Start the tool.
4. In Event Viewer, open Applications and Services Logs > Microsoft > Windows > CodeIntegrity > Operational and
   look for event 3076.
5. Choose Block the programs, close the tool and start it again. You should get event 3077, and the program
   shouldn't run.

The events carry the policy ID, not its name, which is why the status view filters on the GUID.
[`docs/testing.md`](docs/testing.md) has more, including a way to trigger a policy check without running a tool.

The repository's own tests need no administrator rights and change nothing on the PC:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File kit\tests\gui\Test-Gui.ps1        # the window kit: house rules, catalog, prompts, window load
powershell -NoProfile -ExecutionPolicy Bypass -File tests\Test-GuiCallParity.ps1      # every mode against a stub engine: exact calls and answers
powershell -NoProfile -ExecutionPolicy Bypass -File tests\Test-DesktopShortcuts.ps1   # Run-as-admin bit, folder lock check, Block/Unblock on stubs
```

## Limits

Read these before you rely on it.

- It doesn't cover unsigned tools. The rules match certificates, so an unsigned or self-signed remote tool gets
  through. On a PC with ESET, its "potentially unsafe applications" setting catches some of those (see the ESET
  tool).
- Windows Home is untested. Others say App Control works on Home editions, but this project hasn't confirmed it.
  On a Home PC, run Test mode first and check that events appear.
- Nobody has seen the RustDesk rule block RustDesk on a real PC yet. The rule was checked against the real
  installer's certificate and all 32 policies were validated, but test it in audit mode before you count on it.
- The window's Block, Test, Undo and the desktop shortcuts have been tested against stubs, not on a live PC. The
  tests check every call and answer, and the script calls the same `Install-RmmAppControl` that was verified on a
  PC, but a full run on a spare PC hasn't been recorded yet.
- Vendor certificates change. Rebuilding from the upstream catalogue now and then keeps the list current, and the
  publisher rules cover most renewals in between.

The data comes from [LOLRMM](https://lolrmm.io) ([magicsword-io/LOLRMM](https://github.com/magicsword-io/LOLRMM),
Apache-2.0), a catalogue of about 358 RMM and remote-access tools that includes their code-signing certificates.

## Configuration

Two values are specific to a deployment. They're named constants near the top of their scripts; change these and
nothing else to brand the tool for your shop:

| Constant | File | Purpose |
|---|---|---|
| `$PolicyName` | `src/appcontrol/Build-RmmAppControl.v2026-10-11.3.ps1` | Name written into every generated policy |
| `$LogDirName` | `src/appcontrol/Install-RmmAppControl.v2026-12-10.1.ps1` | Folder under `%ProgramData%` for the log |

Don't change the policy GUID. PCs that already have the policy are keyed to it, and a new GUID would install a
second policy next to the first instead of replacing it.

To change the default toggles, for example to block Splashtop out of the box, change `$DefaultVariant` in
`Build-RmmAppControl` and the `Checked` values of the `ChooseBlock` and `ChooseTest` dialogs in
`kit/gui/steps.json` together. Or just tick Splashtop in the window.

## Customizing what gets blocked (with an AI agent)

A coding agent (Claude Code, Codex, Copilot and similar) can change what is blocked and allowed. This section gives
it the prompts and the file map, so point it here first ("read the README section *Customizing what gets blocked*
first").

### Prompts you can copy

Replace the parts in `<angle brackets>`.

```text
Read README.md "Customizing what gets blocked" first. Then:
Stop blocking <ScreenConnect> programs everywhere. Rebuild policy/ and show me the report.
```

```text
Read README.md "Customizing what gets blocked" first. Then:
Also block <Ping32>. Tell me if the catalogue has no certificate for it.
```

```text
Read README.md "Customizing what gets blocked" first. Then:
Make <Splashtop> blocked by default (it stays a per-PC tick box).
```

```text
Read README.md "Customizing what gets blocked" first. Then:
Go through the "Vendors that need a decision" in the latest lolrmm-watch PR / report and propose
main, optional or leave-alone for each one, with a one-line reason. Don't change anything until I answer.
```

### Agent reference

This tool blocks programs by their code-signing certificate. Its output, `policy/`, is committed and has to be
rebuilt after a change. Website blocking lives in the separate ESET repository.

Script filenames under `src/` and `revert/` carry a version (`Name.vYYYY-MM-DD.N.ps1`). Glob for them, for example
`src/appcontrol/Build-RmmAppControl.v*.ps1`, and don't rename them for a list-only edit. The files in `kit/` have
fixed names.

#### Where each setting lives

| Goal | File | What to change |
|---|---|---|
| Block a vendor's programs | `src/appcontrol/Build-RmmAppControl.v*.ps1` | Add the signer name to `$MainSigners` |
| Block only with `-IncludeOptional` (the vendor also signs software customers need) | same | Add it to `$OptionalSigners` |
| Stop blocking a vendor's programs | same | Remove it from `$MainSigners`, or move it to `$OptionalSigners` |
| Never block a publisher, whatever the lists say | same | Add part of its certificate CN to `$NeverBlock`, lower case with spaces and punctuation removed (for example `simontatham`) |
| Default toggles for a policy build | same | `$DefaultVariant` (`T1A1S0R1` = TeamViewer, AnyDesk, RustDesk blocked; Splashtop allowed) |
| Default tick boxes in the window | `kit/gui/steps.json` | `"Checked"` under `Asks.ChooseBlock.Checks` and `Asks.ChooseTest.Checks` (`true` = ticked = blocked). Keep them equal to `$DefaultVariant`; `tests/Test-GuiCallParity.ps1` checks the defaults. |
| Wording of a question, button or mode | `kit/gui/steps.json` | `Modes`, `Asks`, `Prompts`. A prompt's `Needles` must equal the text `kit/Block-The-Programs.ps1` prints; `kit/tests/gui/Test-Gui.ps1` checks it. |

A fifth per-PC tick box, like `T`, `A`, `S` and `R`, isn't a quick edit. It touches `$ToggleGroups`, the script's
switches, `steps.json`, the variant naming and the 32 prebuilt variants in `policy/variants/`. Ask for a plan first.

#### Looking up the exact names

Signer names must match the certificate. The comparison ignores case and punctuation, but not wording.

| You need | Look in | Column |
|---|---|---|
| Signers already blocked | `policy/signers.csv` | `Publisher` (`Tools` shows which tools they cover) |
| Signers in the catalogue but not blocked, and why | `data/lolrmm-baseline/skipped-signers.csv` | `Signer`, `Reason` |
| Every tool name in the catalogue | `data/lolrmm-baseline/tools.txt` | one name per line |

The `Reason` values in `skipped-signers.csv` mean:

- `not on the hand-checked vendor list`: adding the signer to `$MainSigners` blocks it.
- `optional vendor (use -IncludeOptional)`: it's already in `$OptionalSigners`.
- `catalogue has no certificate bytes`: adding it does nothing. No rule can be built until LOLRMM publishes the
  certificate; the only option is blocking its websites with the ESET tool.
- `never-block safety list (...)`: `$NeverBlock` stopped it. Don't work around this without asking.
- `certificate CN does not match the listed vendor`: the catalogue attached someone else's certificate to the tool.
  Leave it alone.

#### Rebuild and verify in one command

After editing any of the lists, run this from the repo root in Windows PowerShell 5.1. It needs Windows 10/11 Pro
or Enterprise, or Windows Server, for the ConfigCI module.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\build\Update-LolrmmBaseline.ps1 -Force -ReportPath .\lolrmm-report.md
```

It runs the policy builder against the live catalogue, rebuilds `policy/` only if the deny rules changed,
refreshes `data/lolrmm-baseline/`, and writes a report of exactly which rules and unreviewed signers the edit added
or removed. Read the report: if a change you expected is missing, the name didn't match. Don't commit
`lolrmm-report.md`.

#### Before you commit

- `.ps1` files must be pure ASCII with no BOM, because Windows PowerShell 5.1 misreads anything else. `.bat` files
  must be ASCII with CRLF line endings. CI checks both.
- Commit the script edit together with `data/lolrmm-baseline/`, and `policy/` if it was rebuilt.
- If `policy/` changed, add a `docs/CHANGELOG.md` entry, bump `VERSION`, and try it on a PC in Test mode before
  enforcing.
- Never change `$PolicyGuid` (see [Configuration](#configuration)).

The weekly `lolrmm-watch` workflow runs the same script without `-Force`. When LOLRMM itself changes, it opens a
pull request, and that pull request's "Vendors that need a decision" list is where the last prompt above usually
starts.

## Rebuilding the policy and the release ZIP

The prebuilt policies in `policy/` are committed, so ordinary use needs nothing else. Rebuild when you want new
tools or refreshed certificates.

To rebuild the release ZIP (the script checks the layout of the result, and CI checks every file in it against the
committed source):

```bash
./build/build-release.sh          # writes dist/remote-tools-block-windows-<version>.zip + .sha256
```

To rebuild the policies (Windows 10/11 Pro or Enterprise for the ConfigCI module, PowerShell 5.1):

```powershell
# from the repo root, in an elevated PowerShell. Without -OutDir it writes to src\appcontrol\policy, not policy\
.\src\appcontrol\Build-RmmAppControl.v2026-10-11.3.ps1 -OutDir .\policy
.\src\appcontrol\Build-RmmAppControl.v2026-10-11.3.ps1 -OutDir .\policy -IncludeOptional        # add school/enterprise vendors
.\src\appcontrol\Build-RmmAppControl.v2026-10-11.3.ps1 -OutDir .\policy -ExcludeSigner "Vendor Name"
```

Then install the result with the console fallback:

```powershell
.\src\appcontrol\Run-RmmAppControl.bat -Mode Enforce -Variant T1A1S0R1
.\src\appcontrol\Run-RmmAppControl.bat -Mode Audit
.\src\appcontrol\Run-RmmAppControl.bat            # status (default)
```

Vendor names for `-ExcludeSigner` are the `Publisher` column in `policy/signers.csv`. A PC that can't rebuild,
such as a Home PC, only needs the rebuilt `policy/` folder copied next to it.

## Safety

The policy leaves three things alone: the kernel and driver signing scenario (only user-mode code is restricted),
script enforcement (PowerShell isn't put into Constrained Language Mode), and any other App Control policy on the
PC.

It's reversible. Use Undo in the window, or run

```powershell
.\src\appcontrol\Run-RmmAppControl.bat -Mode Remove
```

and restart. That removes this project's policy and nothing else.

## Repository layout

```
kit/               START-HERE.bat, the window (gui/), its script Block-The-Programs.ps1, How to use.html,
                   the desktop Block / Unblock toggle (desktop/) and the window kit's own tests (tests/gui/)
src/appcontrol/    Build- / Install- / Run-RmmAppControl (the App Control core)
revert/            Run-Revert.bat + Revert-RemoteAccessBlock-WinOnly (the undo tool copied to the PC)
policy/            the prebuilt policies: 32 toggle combinations + signers.csv (generated output)
data/              lolrmm-baseline: the catalogue the policy was last reviewed against
build/             build-release.sh (the release ZIP) and Update-LolrmmBaseline.ps1 (the weekly watch)
tests/             Test-GuiCallParity.ps1, Test-DesktopShortcuts.ps1, verify-release-source.py
docs/              how-it-works, testing, CHANGELOG, images
```

The scripts find their folders relative to themselves, so the repo works in place and the release ZIP, which lays
the files out side by side with `gui\`, `desktop\` and `policy\`, works on its own. Once installed on a PC, the
undo tool needs nothing outside `C:\RemoteAccessToolBlocker\`.

`policy/` is generated output. It's committed because Windows Home PCs can't build it, and `Build-RmmAppControl`
rebuilds it.

## Credits

- [LOLRMM](https://lolrmm.io) ([magicsword-io/LOLRMM](https://github.com/magicsword-io/LOLRMM), Apache-2.0)
  catalogues remote-access tools and their code-signing certificates. The policies and the signer list here are
  derived from its data. See [`NOTICE`](NOTICE).
- Microsoft's `AllowAll.xml` example policy and its documented recommended-block-rules layout are the base of the
  policy.
- The RustDesk signing certificate isn't in LOLRMM. It was taken from the official RustDesk Windows build and is
  embedded in the builder. See [`NOTICE`](NOTICE).
- The window is [Script-Gui-Architecture](https://github.com/pupontech/Script-Gui-Architecture).

## Disclaimer

Provided as is, without warranty of any kind. Test in audit mode and check the events before you enforce,
especially on Windows Home and with RustDesk. Blocking a remote-access tool can cut off your own support access to
the PC, so check every tick box before you press Block.

This project isn't affiliated with, endorsed by or supported by Microsoft or any of the vendors named. All
trademarks belong to their owners.

Licensed under the Apache License 2.0; see [`LICENSE`](LICENSE).
