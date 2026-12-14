# Remote Access Tool Blocker

Remote Access Tool Blocker stops the remote-control programs that phone scammers use from running on a Windows PC.

![The Block the Remote-Access Programs window](docs/images/window.png)

## Use it when

- You want to stop a "tech support" caller from taking over this PC, now or later.
- Scammers talk people into installing programs like AnyDesk or TeamViewer. This stops more than 50 of them from starting.
- If a scammer already got in, clean the PC first with [SC-VirusCleaner](https://github.com/pupontech/SC-VirusCleaner), then come back here.

## What you need

- A Windows 10 or Windows 11 PC.
- The administrator password for that PC.
- A list of the programs your own IT person uses to help you, so you don't block them.

## Download

Get the zip file from the [Releases page](https://github.com/pupontech/remote-access-tool-blocker/releases/latest).

## Steps

### 1. Unzip the download

Click the zip file once, then click **Extract all** at the top of the window. In the window that opens, click
**Extract**.

<!-- PICTURE NEEDED: step-1.png, File Explorer with the downloaded zip file selected and Extract all marked -->

### 2. Open START-HERE

In the new folder, double-click **START-HERE**. When Windows asks for permission, click **Yes**. The
**Block the Remote-Access Programs** window opens.

<!-- PICTURE NEEDED: step-2.png, the unzipped folder with the START-HERE file marked -->

### 3. Choose Block the programs

Click **Block the programs**, then click **Start**.

<!-- PICTURE NEEDED: step-3.png, the window with Block the programs picked and the Start button marked -->

### 4. Pick what to block

A list opens. A tick means that program will be blocked. Untick any program your own IT person uses to help you.
Then click **Block**.

<!-- PICTURE NEEDED: step-4.png, the Block the programs list with TeamViewer, AnyDesk and RustDesk ticked and the Block button marked -->

### 5. Wait for it to finish

Leave the window open until it says **Finished.** Then close any remote-control program that is still open.

<!-- PICTURE NEEDED: step-5.png, the window at the end with Finished. and the status line marked -->

## You are done when

The window says **Finished.** and the status says **PROTECTED - remote-access programs are blocked**. Two new
shortcuts, **Block Remote Access** and **Unblock Remote Access**, are on the desktop.

![The Block Remote Access and Unblock Remote Access shortcuts](docs/images/desktop-shortcuts.png)

If the status says **installed - restart the PC to activate**, restart the PC.

## The Unblock button on the desktop

Nobody honest will ever ask you to click **Unblock Remote Access**. If someone on the phone or a message on
screen tells you to, it is a scam. Hang up and call your IT person on a number you already know.

## If something goes wrong

- If the window says **The block was not installed. Read the lines above.**, take a photo of the window and send it to your IT person.
- If a program your own IT person uses stops opening, ask them to run the tool again with it unticked.
- If a remote-control program is still open after the block, close it. Copies already running keep running until closed.
- This is a young tool. Try it on one PC first. Still stuck? Ask your IT person, or open an issue on the Issues tab of this page.

## How to undo it

Open the tool again, choose **Undo - remove the block**, click **Start**, then click **Remove**. Restart the PC.
The PC also keeps its own copy of the undo tool, so your IT person can undo the block without the download. It
saves a copy of the block first, so the block can be put back later.

---

## For technicians

This is a young tool, provided as is. Try it on one PC first, with Test mode if you are unsure.

Tech-support scammers get in by talking people into installing a real remote-support program: AnyDesk,
TeamViewer, ScreenConnect, RustDesk and about fifty others. This stops those programs from starting on a Windows 10
or 11 PC, even renamed, run from Downloads or a USB stick, or an old copy signed with an expired or revoked
certificate. It needs no antivirus.

Already hit? Clean up first with [SC-VirusCleaner](https://github.com/pupontech/SC-VirusCleaner), then block here.
PC runs ESET? [remote-access-tool-blocker-eset](https://github.com/pupontech/remote-access-tool-blocker-eset) can
also block the tools' websites.

### Use it

1. Download `remote-tools-block-windows-<version>.zip` from the
   [latest release](https://github.com/pupontech/remote-access-tool-blocker/releases/latest) and extract it.
2. Double-click `START-HERE.bat` and accept the administrator prompt.
3. Choose **Block the programs**, press **Start**, tick the tools to block and press **Block**.

TeamViewer, AnyDesk and RustDesk start ticked. Splashtop starts unticked, because many IT shops support customers
with it. Untick anything the customer's own IT support uses. Programs already running keep running until they're
closed.

Not sure? Choose **Test mode** first. It blocks nothing and only logs what it would have blocked; **Show status and
recent blocks** lists those as `[3076]` lines.

### Block and Unblock on the desktop

Blocking also puts two shortcuts on the desktop for every user:

![The Block Remote Access and Unblock Remote Access shortcuts](docs/images/desktop-shortcuts.png)

- **Block Remote Access** puts the block back with the same choices.
- **Unblock Remote Access** warns about scam callers, asks to confirm, then removes the block. Restart to finish.

Both ask for an administrator password. Tell the customer: nobody legitimate will ever ask them to press Unblock.

### Undo

Choose **Undo** in the window and restart the PC. Without the kit, use Unblock Remote Access on the desktop, or run
`C:\RemoteAccessToolBlocker\Run-Revert.bat` (it backs up first; `-Restore` puts the block back).

### Limits

- Unsigned remote tools get through: the block works by code-signing certificate.
- Windows Home and the RustDesk rule haven't been checked on a real PC yet. Use Test mode first there.
- The window and the desktop shortcuts have been tested against stubs, not yet on a live PC.

### More

- [How it works](docs/how-it-works.md): the App Control policy, what is blocked and why.
- [Maintaining](docs/maintaining.md): running it without the window, tests, configuration, changing what is
  blocked (with prompts for an AI agent), rebuilding the policy and the release.
- [Testing on a PC](docs/testing.md) and the [CHANGELOG](docs/CHANGELOG.md).

The block list comes from [LOLRMM](https://lolrmm.io) (Apache-2.0). Every Monday a GitHub Action checks it and, when
the block rules change, rebuilds them, runs CI, merges and publishes a new release on its own. See [`NOTICE`](NOTICE). The window is built on
[Script-Gui-Architecture](https://github.com/pupontech/Script-Gui-Architecture).

## License

Provided as is, without warranty. Not affiliated with Microsoft or any vendor named. Licensed under the Apache
License 2.0; see [`LICENSE`](LICENSE).

Designed by [pupontech](https://github.com/pupontech) in collaboration with Rubin IT. A read-only mirror is kept at [RubinITCompTelecom/remote-access-tool-blocker](https://github.com/RubinITCompTelecom/remote-access-tool-blocker). Make changes in [pupontech/remote-access-tool-blocker](https://github.com/pupontech/remote-access-tool-blocker).
