# Maintaining Remote Access Tool Blocker

For people changing the tool, not using it. The [README](../README.md) covers using it, and
[how-it-works.md](how-it-works.md) explains the policy in detail.

## Running it without the window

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

## Testing it

1. Install the policy in audit mode: Test mode in the window, or `Run-RmmAppControl.bat -Mode Audit`.
2. Close the remote tool if it's running. App Control blocks new starts; it doesn't kill running processes.
3. Start the tool.
4. In Event Viewer, open Applications and Services Logs > Microsoft > Windows > CodeIntegrity > Operational and
   look for event 3076.
5. Choose Block the programs, close the tool and start it again. You should get event 3077, and the program
   shouldn't run.

The events carry the policy ID, not its name, which is why the status view filters on the GUID.
[`testing.md`](testing.md) has more, including a way to trigger a policy check without running a tool.

The repository's own tests need no administrator rights and change nothing on the PC:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File kit\tests\gui\Test-Gui.ps1        # the window kit: house rules, catalog, prompts, window load
powershell -NoProfile -ExecutionPolicy Bypass -File tests\Test-GuiCallParity.ps1      # every mode against a stub engine: exact calls and answers
powershell -NoProfile -ExecutionPolicy Bypass -File tests\Test-DesktopShortcuts.ps1   # Run-as-admin bit, folder lock check, Block/Unblock on stubs
powershell -NoProfile -ExecutionPolicy Bypass -File tests\Test-PolicyHardening.ps1    # every policy XML: revoked/expired option off, ScreenConnect file-name denies
```

## Configuration

Two values are specific to a deployment. They're named constants near the top of their scripts; change these and
nothing else to brand the tool for your shop:

| Constant | File | Purpose |
|---|---|---|
| `$PolicyName` | `src/appcontrol/Build-RmmAppControl.v2026-12-10.1.ps1` | Name written into every generated policy |
| `$LogDirName` | `src/appcontrol/Install-RmmAppControl.v2026-12-10.1.ps1` | Folder under `%ProgramData%` for the log |

Don't change the policy GUID. PCs that already have the policy are keyed to it, and a new GUID would install a
second policy next to the first instead of replacing it.

To change the default toggles, for example to block Splashtop out of the box, change `$DefaultVariant` in
`Build-RmmAppControl` and the `Checked` values of the `ChooseBlock` and `ChooseTest` dialogs in
`kit/gui/steps.json` together. Or just tick Splashtop in the window.

## Customizing what gets blocked (with an AI agent)

A coding agent (Claude Code, Codex, Copilot and similar) can change what is blocked and allowed. This section gives
it the prompts and the file map, so point it here first ("read docs/maintaining.md, section *Customizing what gets blocked*, first").

### Prompts you can copy

Replace the parts in `<angle brackets>`.

```text
Read docs/maintaining.md "Customizing what gets blocked" first. Then:
Stop blocking <ScreenConnect> programs everywhere. Rebuild policy/ and show me the report.
```

```text
Read docs/maintaining.md "Customizing what gets blocked" first. Then:
Also block <Ping32>. Tell me if the catalogue has no certificate for it.
```

```text
Read docs/maintaining.md "Customizing what gets blocked" first. Then:
Make <Splashtop> blocked by default (it stays a per-PC tick box).
```

```text
Read docs/maintaining.md "Customizing what gets blocked" first. Then:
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
pull request, runs CI on it and merges it; when the deny rules changed it also releases (see
[how-it-works.md](how-it-works.md#keeping-up-with-catalogue-changes)). New vendors are never added to the block list
automatically: the report's "Vendors that need a decision" list is where the last prompt above usually starts.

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
.\src\appcontrol\Build-RmmAppControl.v2026-12-10.1.ps1 -OutDir .\policy
.\src\appcontrol\Build-RmmAppControl.v2026-12-10.1.ps1 -OutDir .\policy -IncludeOptional        # add school/enterprise vendors
.\src\appcontrol\Build-RmmAppControl.v2026-12-10.1.ps1 -OutDir .\policy -ExcludeSigner "Vendor Name"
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
