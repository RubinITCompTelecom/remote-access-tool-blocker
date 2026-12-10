
# vibe coded use at your own risk
# Remote Access Tool Blocker (Windows App Control)

> Designed by [pupontech](https://github.com/pupontech) in collaboration with Rubin IT. A read-only mirror of this repository is kept at [RubinITCompTelecom/remote-access-tool-blocker](https://github.com/RubinITCompTelecom/remote-access-tool-blocker). Make changes in [pupontech/remote-access-tool-blocker](https://github.com/pupontech/remote-access-tool-blocker).

Blocks the **legitimate remote-support tools that tech-support scammers abuse**: AnyDesk, TeamViewer,
ScreenConnect, RustDesk, UltraViewer, Supremo, AeroAdmin and around fifty more, on ordinary Windows 10/11 PCs.

Most home and small-business PCs run consumer antivirus, so this is built to work on a stock PC with nothing but
Windows on it. The blocking is done by **Windows App Control** (WDAC) deny rules built from each vendor's
**code-signing certificate**, so it catches the program *wherever it is*: renamed, saved from an email attachment,
sitting in Downloads, or run from a USB stick.

**Related tools**

- **Cleaning up a PC that was already hit?** Run [SC-VirusCleaner](https://github.com/pupontech/SC-VirusCleaner)
  first. It finds the ScreenConnect the scammer installed, shows which relay server each copy calls home to, removes
  the ones you choose (moved to quarantine, never deleted), checks what else starts with Windows and writes a report.
  Then apply this blocker so remote-access tools cannot come back.
- **PC runs ESET?** [remote-access-tool-blocker-eset](https://github.com/pupontech/remote-access-tool-blocker-eset)
  builds a list of the same tools' **websites** (download pages and web consoles) for ESET's web filter. It is
  optional and separate; this tool needs no antivirus.

![The Block the Remote-Access Programs window](docs/images/window.png)

---

## Quick start

1. Download `remote-tools-block-windows-<version>.zip` from the latest release.
2. Extract it anywhere on the PC. Keep the files together: the window finds the scripts and the `policy` folder
   next to itself.
3. Double-click **`START-HERE.bat`** and accept the administrator prompt (it asks once).
4. Choose **Block the programs** and press **Start**.
5. Tick the tools to block. **TeamViewer, AnyDesk and RustDesk start ticked (blocked); Splashtop starts unticked
   (allowed).** Untick a tool the customer really uses for their own IT support. Press **Block**: that one click
   installs it.

The last step shows the state: **PROTECTED**, **TEST MODE** or **NOT protected**, and which tools are blocked.
Copies already running keep running until they are closed; new starts are blocked.

### Block / Unblock shortcuts on the desktop

Blocking also puts two shortcuts on the desktop, for every user of the PC:

| Shortcut | What it does |
|---|---|
| **Block Remote Access** (padlock) | Puts the block back, with the same tick-box choices. No question: blocking is the safe side. |
| **Unblock Remote Access** (yellow shield) | Warns that a caller asking for this is a scam, asks `[y/N]`, then removes the block through the undo tool (which backs it up first). Restart the PC to finish. |

Both ask for administrator rights (they are marked *Run as administrator*). They run
`C:\RemoteAccessToolBlocker\Remote-Access-Toggle.ps1`; that folder is locked so only Administrators and SYSTEM can
change it, because an administrator runs these shortcuts elevated. The choices they put back are in
`C:\RemoteAccessToolBlocker\choices.txt`. If the shortcuts cannot be created, the block is still installed and the
last step says why; run Block again to retry. Undo in the window removes the block but leaves the shortcuts, so
**Block Remote Access** can put it back. Test mode does not create them.

The window's other choices:

| Choice | What it does |
|---|---|
| **Show status and recent blocks** | Changes nothing. Shows the installed block, its choices and events from the last 14 days: `[3077]` = blocked, `[3076]` = would have been blocked (test mode). |
| **Test mode** | Installs the same rules in audit mode: nothing is blocked, Windows only logs. Replaces the block if it is installed. |
| **Undo** | Removes the block after you confirm. Restart the PC to finish. |

**How to use this tool** in the window's header opens a short help page (`How to use.html`).

When the block is applied it also copies a **standalone undo tool** to `C:\RemoteAccessToolBlocker` on that PC.
See [Undoing it later](#undoing-it-later).

### The window

The window is built on the [Script-Gui-Architecture](https://github.com/pupontech/Script-Gui-Architecture) kit
(PowerShell 5.1 + WPF, kit revision 2026-12-10.1): a step list, a live console, dialogs for the script's own
questions, light and dark themes, a small-screen layout and a warning when a laptop is not on power. The window
holds none of the blocking logic. It runs one console engine, `Block-The-Programs.ps1`, with arguments named in
`gui\steps.json`:

```powershell
# the same engine works without the window, in an elevated PowerShell
.\Block-The-Programs.ps1 -Action Status
.\Block-The-Programs.ps1 -Action Block -BlockTeamViewer -BlockAnyDesk -BlockRustDesk   # blocks at once
.\Block-The-Programs.ps1 -Action Test  -BlockTeamViewer -BlockAnyDesk -BlockRustDesk
.\Block-The-Programs.ps1 -Action Undo                                                   # asks [y/N], restart after
```

Block and Test mode are one click: pressing **Block** (or **Install test mode**) in the tick-box dialog installs
it, and Cancel or closing the dialog changes nothing. Undo is confirmed by the engine itself (`[y/N]`); the window
shows that question as a dialog, and closing it always answers **no**. Exit codes: 0 done, 2 needs administrator
rights, 10 declined (nothing changed), 4 the policy is missing and this PC cannot build it, 11 parts of the kit
not found; anything else comes from `Install-RmmAppControl`. `Run-RmmAppControl.bat` remains as a console
fallback.

### Undoing it later

Applying the block installs the undo tool to `C:\RemoteAccessToolBlocker`, so the block can be removed later
without the original kit, the network, or this repository. The desktop shortcuts use the same folder:

```
C:\RemoteAccessToolBlocker\
  Run-Revert.bat                          <- the undo tool (Unblock Remote Access on the desktop runs it too)
  Revert-RemoteAccessBlock-WinOnly.ps1    (App Control removal only)
  Remote-Access-Toggle.ps1                (what the Block / Unblock desktop shortcuts run)
  Install-RmmAppControl.v*.ps1, choices.txt   (used by Block Remote Access to put the block back)
  README.txt
  policy\                                 (the built policies, so it can put the block back)
  backups\                                (created by the first revert)
```

| Command | What it does |
|---|---|
| `Run-Revert.bat` | Undo the block. Backs up first, then removes the policy. |
| `Run-Revert.bat -WhatIf` | **Dry run**: shows every step and changes nothing. |
| `Run-Revert.bat -Restore` | Put a previously backed-up block back, with its original toggles. |
| `Run-Revert.bat -NoPause` | Don't wait for a key press at the end (remote/unattended use). |
| `Run-Revert.bat -RemoveFolder` | After reverting, also delete the folder and its backups. |

**Revert never destroys the ability to restore.** Before it removes anything it copies the installed policy, its
toggles and mode and a machine summary into `backups\<timestamp>\`, one dated folder per revert, never
overwritten. `-Restore` reads those back.

That folder lets anyone with local administrator rights undo the block. That is deliberate: the alternative is a
PC you cannot un-block without hunting down the original kit.

If the ESET website list was also used on the PC, its own undo tool replaces this one with a variant that also
walks you through taking the list out of ESET.

## Test before you enforce

Choose **Test mode** first. It installs the same policy in **audit** mode: nothing is blocked, but Windows logs
what would have been. Start the program you expect to be blocked, then run **Show status and recent blocks** and
confirm you see a `[3076]` line for it. Only then choose **Block the programs**.

---

## What gets blocked

**Always on**: around 55 tools from 52 vendors, including ScreenConnect (ConnectWise Control), UltraViewer,
Supremo, AeroAdmin, Remote Utilities, Remote Manipulator System, Lite Manager, DW Service, Tactical RMM, Atera,
NinjaRMM, Action1, Syncro, SuperOps, MeshCentral, HopToDesk, Getscreen, SimpleHelp, ISL Online and more. The full
list of rules is in [`policy/signers.csv`](policy/signers.csv).

**Switchable per PC**: four tools are tick boxes, because a customer may legitimately use one:

| Toggle | Tool | Default |
|---|---|---|
| `T` | TeamViewer | **blocked** |
| `A` | AnyDesk | **blocked** |
| `S` | Splashtop | **allowed** |
| `R` | RustDesk | **blocked** |

> **Splashtop is allowed by default** because IT shops commonly use it as their own support tool. Blocking it cuts
> off that shop's access to the PC, so its tick box carries the warning. **Change this default** for your own
> deployment: see [Configuration](#configuration).

All 16 toggle combinations are pre-built as `.cip` files in `policy/variants/` (enforce and audit, 32 files), so a
PC that cannot build policies (a Windows Home PC, or any PC without the ConfigCI tooling) can still switch between
them.

**Optional vendors, not blocked by default**: the vendor list is deliberately hand-checked. Several remote-access
vendors also sign software that people use on purpose (NetSupport School, Impero/Netop and Veyon in schools; GoTo,
Zoho, AOMEI, RealVNC, Famatech/Advanced IP Scanner, Kaseya, N-able, Ivanti), so they are excluded unless you ask
for them with `-IncludeOptional` when rebuilding.

**Never blocked**: a hard guard rejects well-known publishers regardless of the lists: Microsoft, Google, ESET,
Adobe and similar. This exists because the upstream catalogue attaches unrelated certificates to some tools; an
unattended rebuild against it would otherwise block ordinary software.

---

## How it works

The policy starts from Microsoft's own `AllowAll.xml` template (allow everything) and adds **deny rules for
specific code-signing certificates** in the user-mode signing scenario only. Script enforcement is left **off**, so
PowerShell is not forced into Constrained Language Mode and normal administration keeps working.

For each vendor certificate there are two rules:

- a **leaf** rule: the TBS hash of the vendor's own certificate; and
- a **publisher** rule: the TBS hash of the certificate authority one level below the root, plus the vendor's
  common name.

The publisher rule is what makes this survive certificate renewal: when a vendor reissues its signing certificate
under the same CA, the publisher rule still matches.

This is why renaming the file does not help an attacker, why saving it to Downloads does not help, and why running
it from a USB stick does not help: none of those change the signature.

The policy carries a **fixed policy ID** (`{2D13BFB7-4304-4847-9CDD-37820D3EE9B7}`), so installing a newer build
**replaces** the previous policy instead of stacking a second one.

Full technical detail: [`docs/how-it-works.md`](docs/how-it-works.md).

---

## Testing it

1. Install the policy in **audit** mode (**Test mode** in the window, or `Run-RmmAppControl.bat -Mode Audit`).
2. Close the remote tool if it is already running: App Control blocks new process starts and does not kill
   running ones.
3. Start the tool.
4. Open **Event Viewer > Applications and Services Logs > Microsoft > Windows > CodeIntegrity > Operational** and
   look for event **3076**.
5. Choose **Block the programs**, close the tool, start it again: you should get event **3077** and the program
   should not run.

These events carry the **policy ID, not the policy name**, which is why the status view filters on the GUID. More
detail, including a safe way to trigger a policy check without running a tool, is in
[`docs/testing.md`](docs/testing.md).

The repository's own tests need no administrator rights and change nothing on the PC:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File kit\tests\gui\Test-Gui.ps1        # the window kit: house rules, catalog, prompts, window load
powershell -NoProfile -ExecutionPolicy Bypass -File tests\Test-GuiCallParity.ps1      # every mode against a stub engine: exact calls and answers
powershell -NoProfile -ExecutionPolicy Bypass -File tests\Test-DesktopShortcuts.ps1   # Run-as-admin bit, folder lock check, Block/Unblock toggle on stubs
```

---

## Limits: read this before you rely on it

- **Unsigned tools are not covered.** App Control here works by certificate, so an unsigned or self-signed remote
  tool gets through. On PCs with ESET, its "potentially unsafe applications" setting is a backstop (see the ESET
  tool).
- **Windows Home is untested.** App Control on Home editions is claimed by third parties but this project has not
  verified it. On a Home PC, run **Test mode** first and confirm events appear.
- **The RustDesk block has not been observed on a PC yet.** The rules were verified against the real RustDesk
  installer's certificate by inspection, and all 32 compiled policies were validated, but no live RustDesk block
  has been recorded. Test it in audit mode.
- **The window's destructive steps were tested against a stub engine, not on a live PC.** The tests drive every
  mode through the real catalog and check the exact calls and answers; the engine calls the same
  `Install-RmmAppControl` that was verified on a PC. A run through the window on a disposable PC (Block, Test,
  Undo) is still to be recorded.
- **Vendor certificates rotate.** Rebuilding periodically from the upstream catalogue keeps the list current; the
  publisher rules cover most renewals.

The upstream data source is **LOLRMM** (https://lolrmm.io, repo
[magicsword-io/LOLRMM](https://github.com/magicsword-io/LOLRMM), Apache-2.0), a catalogue of around 358 RMM and
remote-access tools including each one's code-signing certificates.

---

## Configuration

Two deployment-specific values are named constants, near the top of their scripts. Change these (and nothing else)
to brand the tool for your own shop:

| Constant | File | Purpose |
|---|---|---|
| `$PolicyName` | `src/appcontrol/Build-RmmAppControl.v2026-10-11.3.ps1` | Friendly name written into every generated policy |
| `$LogDirName` | `src/appcontrol/Install-RmmAppControl.v2026-12-10.1.ps1` | Folder created under `%ProgramData%` for the log file |

**Do not change the policy GUID.** PCs that already carry this policy are keyed to it; a different GUID would
install a second policy alongside the first instead of replacing it.

To change the default toggles (for example to block Splashtop out of the box), change `$DefaultVariant` in
`Build-RmmAppControl` and the `Checked` values of the `Choose` question in `kit/gui/steps.json` together (see the
table below), or simply tick Splashtop in the window before you confirm.

---

## Customizing what gets blocked (with an AI agent)

You can ask a coding agent (Claude Code, Codex, Copilot and similar) to change what is blocked and what is
allowed. This section has the prompts and the file map it needs. **Point the agent at this section** ("read the
README section *Customizing what gets blocked* first").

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

This tool blocks **programs** by their code-signing certificate. Its output, `policy/`, is committed and has to be
rebuilt. Website blocking is the separate ESET repository.

Script filenames under `src/` and `revert/` carry a version (`Name.vYYYY-MM-DD.N.ps1`). Glob for them
(`src/appcontrol/Build-RmmAppControl.v*.ps1`) and do not rename them for a list-only edit. The window's files in
`kit/` have fixed names.

#### Where each setting lives

| Goal | File | What to change |
|---|---|---|
| **Block a vendor's programs** | `src/appcontrol/Build-RmmAppControl.v*.ps1` | Add the signer name to `$MainSigners` |
| Block only with `-IncludeOptional` (vendor also signs software customers need) | same | Add it to `$OptionalSigners` |
| **Stop blocking a vendor's programs** | same | Remove it from `$MainSigners` (or move it to `$OptionalSigners`) |
| Never block a publisher, whatever the lists say | same | Add part of its certificate CN to `$NeverBlock`, in lower case with spaces and punctuation removed (for example `simontatham`) |
| Default toggle state for a policy **build** | same | `$DefaultVariant` (`T1A1S0R1` = TeamViewer, AnyDesk, RustDesk blocked; Splashtop allowed) |
| **Default tick boxes** in the window | `kit/gui/steps.json` | `"Checked"` of each entry under `Asks.Choose.Checks` (`true` = ticked = blocked). Keep them equal to `$DefaultVariant`; `tests/Test-GuiCallParity.ps1` asserts the defaults. |
| Wording of a question, button or mode | `kit/gui/steps.json` | `Modes`, `Asks`, `Prompts`. A prompt's `Needles` must equal the text `kit/Block-The-Programs.ps1` prints; `kit/tests/gui/Test-Gui.ps1` checks it. |

A new per-PC tick box (a fifth toggle like `T`/`A`/`S`/`R`) is **not** a quick edit. It changes `$ToggleGroups`,
the engine's switches, `steps.json`, the variant naming and the 32 prebuilt variants in `policy/variants/`. Ask for
a plan first.

#### Looking up the exact names

Signer names must match the certificate. The comparison ignores case and punctuation, but not wording.

| You need | Look in | Column |
|---|---|---|
| Signers already blocked | `policy/signers.csv` | `Publisher` (`Tools` shows the tools they cover) |
| Signers in the catalogue but not blocked, and why | `data/lolrmm-baseline/skipped-signers.csv` | `Signer`, `Reason` |
| Every tool name in the catalogue | `data/lolrmm-baseline/tools.txt` | one name per line |

What the `Reason` values in `skipped-signers.csv` mean:

- `not on the hand-checked vendor list`: adding the signer to `$MainSigners` will block it.
- `optional vendor (use -IncludeOptional)`: it is already in `$OptionalSigners`.
- `catalogue has no certificate bytes`: **adding it does nothing.** No rule can be built until LOLRMM publishes
  the certificate. The only option is its websites (the ESET tool).
- `never-block safety list (...)`: `$NeverBlock` stopped it. Do not work around this without asking.
- `certificate CN does not match the listed vendor`: the catalogue attached someone else's certificate to the
  tool. Leave it alone.

#### Rebuild and verify: one command

After editing any of the lists above, run this from the repo root in Windows PowerShell 5.1. It needs Windows
10/11 Pro or Enterprise, or Windows Server, because of the ConfigCI module.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\build\Update-LolrmmBaseline.ps1 -Force -ReportPath .\lolrmm-report.md
```

The command runs the policy builder against the live catalogue, rebuilds `policy/` only when the deny rules
changed, refreshes `data/lolrmm-baseline/`, and writes a report of exactly what the edit added and removed: rules
and unreviewed signers. **Read the report.** If a change you expected is missing, the name did not match. Do not
commit `lolrmm-report.md`.

#### Before you commit

- `.ps1` files must be **pure ASCII with no BOM**. Windows PowerShell 5.1 misreads anything else. `.bat` files must
  be ASCII with CRLF line endings. CI enforces both.
- Commit the script edit together with `data/lolrmm-baseline/`, plus `policy/` when it was rebuilt.
- If `policy/` changed, add a `docs/CHANGELOG.md` entry, bump `VERSION`, and test on a PC in **Test mode** before
  enforcing.
- Never change `$PolicyGuid` (see [Configuration](#configuration)).

The weekly `lolrmm-watch` workflow runs the same script without `-Force`. It opens a pull request when LOLRMM
itself changes, and its "Vendors that need a decision" list is the usual starting point for the last prompt above.

---

## Rebuilding the policy and the release ZIP

The pre-built policies in `policy/` are committed, so ordinary use needs nothing else. Rebuild when you want to
pick up new tools or refreshed certificates.

To rebuild the **release ZIP** (its layout is asserted on the result, and CI checks every file against the
committed source):

```bash
./build/build-release.sh          # writes dist/remote-tools-block-windows-<version>.zip + .sha256
```

To rebuild the **policies** (Windows 10/11 Pro or Enterprise for the ConfigCI module, PowerShell 5.1):

```powershell
# from the repo root, in an elevated PowerShell. Without -OutDir it writes to src\appcontrol\policy, not policy\
.\src\appcontrol\Build-RmmAppControl.v2026-10-11.3.ps1 -OutDir .\policy
.\src\appcontrol\Build-RmmAppControl.v2026-10-11.3.ps1 -OutDir .\policy -IncludeOptional        # add school/enterprise vendors
.\src\appcontrol\Build-RmmAppControl.v2026-10-11.3.ps1 -OutDir .\policy -ExcludeSigner "Vendor Name"
```

Then install the result from the console fallback:

```powershell
.\src\appcontrol\Run-RmmAppControl.bat -Mode Enforce -Variant T1A1S0R1
.\src\appcontrol\Run-RmmAppControl.bat -Mode Audit
.\src\appcontrol\Run-RmmAppControl.bat            # status (default)
```

Vendor names for `-ExcludeSigner` are the `Publisher` column in `policy/signers.csv`. PCs that cannot rebuild
(a Home PC) just need the rebuilt `policy/` folder copied next to them.

---

## Safety

What this deliberately does **not** touch:

- the kernel/driver signing scenario: only user-mode code is restricted;
- script enforcement: PowerShell is not put into Constrained Language Mode;
- any other App Control policy on the machine.

It is reversible: **Undo** in the window, or

```powershell
.\src\appcontrol\Run-RmmAppControl.bat -Mode Remove
```

then restart. That removes the policy this project installed and nothing else.

---

## Repository layout

```
kit/               START-HERE.bat, the window (gui/), its engine Block-The-Programs.ps1, How to use.html,
                   the desktop Block / Unblock toggle (desktop/) and the window kit's own tests (tests/gui/)
src/appcontrol/    Build- / Install- / Run-RmmAppControl (the App Control core)
revert/            Run-Revert.bat + Revert-RemoteAccessBlock-WinOnly (the undo tool copied to the PC)
policy/            the prebuilt policies: 32 toggle combinations + signers.csv (generated output)
data/              lolrmm-baseline: the catalogue state the policy was last reviewed against
build/             build-release.sh (the release ZIP) and Update-LolrmmBaseline.ps1 (the weekly watch)
tests/             Test-GuiCallParity.ps1, Test-DesktopShortcuts.ps1, verify-release-source.py
docs/              how-it-works, testing, CHANGELOG, images
```

The scripts resolve the folders relative to themselves, so the repo layout works in place and the release ZIP
(which lays the files out side by side with `gui\` and `policy\`) works standalone. Once installed on a PC, the
undo tool resolves everything from `C:\RemoteAccessToolBlocker\` alone.

**`policy/` is generated output.** It is committed because Windows Home PCs cannot build it themselves; it is
rebuilt by `Build-RmmAppControl`.

---

## Credits

- **[LOLRMM](https://lolrmm.io)** ([magicsword-io/LOLRMM](https://github.com/magicsword-io/LOLRMM), Apache-2.0):
  the catalogue of remote-access tools and their code-signing certificates. The policies and the signer list in
  this repository are derived from its data. See [`NOTICE`](NOTICE).
- **Microsoft**: the `AllowAll.xml` example policy and the documented recommended-block-rules layout this policy
  is built on.
- The **RustDesk** signing certificate is not in LOLRMM. It was taken from the official RustDesk Windows build
  and is embedded in the builder. See [`NOTICE`](NOTICE).
- The window: [Script-Gui-Architecture](https://github.com/pupontech/Script-Gui-Architecture).

---

## Disclaimer

Provided as-is, without warranty of any kind. **Test in audit mode first** and confirm the events before you
enforce, particularly on Windows Home and with RustDesk. Blocking a remote-access tool may cut off your own
support access to that PC: check every tick box before you confirm.

This project is not affiliated with, endorsed by, or supported by Microsoft or any of the vendors named. All
trademarks belong to their respective owners.

Licensed under the **Apache License 2.0**; see [`LICENSE`](LICENSE).
