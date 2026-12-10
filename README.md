
# vibe coded use at your own risk
# Remote Access Tool Blocker

Tech-support scammers get in by talking people into installing a real remote-support program: AnyDesk,
TeamViewer, ScreenConnect, RustDesk and about fifty others. This stops those programs from starting on a Windows 10
or 11 PC, even renamed, run from Downloads or a USB stick, or an old copy signed with an expired or revoked
certificate. It needs no antivirus.

Already hit? Clean up first with [SC-VirusCleaner](https://github.com/pupontech/SC-VirusCleaner), then block here.
PC runs ESET? [remote-access-tool-blocker-eset](https://github.com/pupontech/remote-access-tool-blocker-eset) can
also block the tools' websites.

![The Block the Remote-Access Programs window](docs/images/window.png)

## Use it

1. Download `remote-tools-block-windows-<version>.zip` from the
   [latest release](https://github.com/pupontech/remote-access-tool-blocker/releases/latest) and extract it.
2. Double-click `START-HERE.bat` and accept the administrator prompt.
3. Choose **Block the programs**, press **Start**, tick the tools to block and press **Block**.

TeamViewer, AnyDesk and RustDesk start ticked. Splashtop starts unticked, because many IT shops support customers
with it. Untick anything the customer's own IT support uses. Programs already running keep running until they're
closed.

Not sure? Choose **Test mode** first. It blocks nothing and only logs what it would have blocked; **Show status and
recent blocks** lists those as `[3076]` lines.

## Block and Unblock on the desktop

Blocking also puts two shortcuts on the desktop for every user:

![The Block Remote Access and Unblock Remote Access shortcuts](docs/images/desktop-shortcuts.png)

- **Block Remote Access** puts the block back with the same choices.
- **Unblock Remote Access** warns about scam callers, asks to confirm, then removes the block. Restart to finish.

Both ask for an administrator password. Tell the customer: nobody legitimate will ever ask them to press Unblock.

## Undo

Choose **Undo** in the window and restart the PC. Without the kit, use Unblock Remote Access on the desktop, or run
`C:\RemoteAccessToolBlocker\Run-Revert.bat` (it backs up first; `-Restore` puts the block back).

## Limits

- Unsigned remote tools get through: the block works by code-signing certificate.
- Windows Home and the RustDesk rule haven't been checked on a real PC yet. Use Test mode first there.
- The window and the desktop shortcuts have been tested against stubs, not yet on a live PC.

## More

- [How it works](docs/how-it-works.md): the App Control policy, what is blocked and why.
- [Maintaining](docs/maintaining.md): running it without the window, tests, configuration, changing what is
  blocked (with prompts for an AI agent), rebuilding the policy and the release.
- [Testing on a PC](docs/testing.md) and the [CHANGELOG](docs/CHANGELOG.md).

The block list comes from [LOLRMM](https://lolrmm.io) (Apache-2.0). Every Monday a GitHub Action checks it and, when
the block rules change, rebuilds them, runs CI, merges and publishes a new release on its own. See [`NOTICE`](NOTICE). The window is built on
[Script-Gui-Architecture](https://github.com/pupontech/Script-Gui-Architecture).

Provided as is, without warranty. Not affiliated with Microsoft or any vendor named. Licensed under the Apache
License 2.0; see [`LICENSE`](LICENSE).

Designed by [pupontech](https://github.com/pupontech) in collaboration with Rubin IT. A read-only mirror is kept at [RubinITCompTelecom/remote-access-tool-blocker](https://github.com/RubinITCompTelecom/remote-access-tool-blocker). Make changes in [pupontech/remote-access-tool-blocker](https://github.com/pupontech/remote-access-tool-blocker).
