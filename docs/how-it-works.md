# How it works

Technical detail behind the Windows App Control block. Read the
[README](../README.md) first for the user-facing description.


## What gets blocked

About 55 tools from 52 vendors are always blocked, including ScreenConnect (ConnectWise Control), UltraViewer,
Supremo, AeroAdmin, Remote Utilities, Remote Manipulator System, LiteManager, DW Service, Tactical RMM, Atera,
NinjaRMM, Action1, Syncro, SuperOps, MeshCentral, HopToDesk, Getscreen, SimpleHelp and ISL Online. Every rule is
listed in [`policy/signers.csv`](../policy/signers.csv).

Four tools are tick boxes, because a customer's own IT support may use one:

| Toggle | Tool | Default |
|---|---|---|
| `T` | TeamViewer | blocked |
| `A` | AnyDesk | blocked |
| `S` | Splashtop | allowed |
| `R` | RustDesk | blocked |

Splashtop starts allowed because a lot of IT shops support their customers with it, and blocking it cuts the shop
off from the PC. Its tick box says so. To change the default for your own deployment, see
[Configuration](maintaining.md#configuration).

All 16 combinations are prebuilt in `policy/variants/` (enforce and audit, 32 files), so a PC that can't build a
policy itself, such as Windows Home, can still switch between them.

Some vendors aren't blocked by default because they also sign software people use on purpose: NetSupport School,
Impero/Netop and Veyon in schools, and GoTo, Zoho, AOMEI, RealVNC, Famatech (Advanced IP Scanner), Kaseya, N-able
and Ivanti. The vendor list is checked by hand; add these with `-IncludeOptional` when you rebuild.

Some publishers are never blocked, whatever the lists say: Microsoft, Google, ESET, Adobe and similar. The upstream
catalogue attaches unrelated certificates to a few tools, and without this guard an unattended rebuild would block
ordinary software.

## The problem this solves

ESET HIPS rules match **file paths**, so they miss a portable copy in Downloads, a renamed copy, or an email
attachment. The App Control layer blocks by the vendor's **code-signing certificate** instead, so none of those
evasions work. No installers need to be downloaded for it to work — the certificates come from the upstream
catalogue.

## Where the certificate data comes from

[LOLRMM](https://lolrmm.io) (`/api/rmm_tools.json`, ~358 tools, Apache-2.0) publishes each tool's domains,
install paths, PE metadata and — crucially — its code-signing certificates in
`CodeSigning.certificates[].certificate_der_base64`.

`Build-RmmAppControl` downloads that file, extracts the certificates for the vendors on its hand-checked list,
and turns each one into App Control signer rules.

### Why the vendor list is hand-checked

The catalogue attaches unrelated certificates to some tools — WinRAR, PuTTY / Simon Tatham, Unity, Oculus,
OpenVPN, Symantec, Microsoft / .NET, Power Software and others appear against entries that have nothing to do
with them. An automatic rebuild against every certificate in the catalogue would block ordinary software.

So the vendor lists (`$MainSigners`, `$OptionalSigners`) are maintained by hand, and on top of them `$NeverBlock`
is a hard guard on well-known publisher common names (microsoft, google, eset, adobe and similar) that applies
regardless of what the lists say.

Optional vendors are **not** blocked by default because their certificate also signs software that clients use on
purpose — NetSupport School, Impero/Netop and Veyon (schools), GoTo, Zoho, AOMEI, RealVNC, Famatech
(Advanced IP Scanner), Kaseya, N-able, Ivanti. Pass `-IncludeOptional` to add them.

### Keeping up with catalogue changes

The `lolrmm-watch` workflow runs every Monday (or by hand from the Actions tab) and runs
`build/Update-LolrmmBaseline.ps1` against the live catalogue. `data/lolrmm-baseline/` records the catalogue the
repo was last reviewed against: its SHA256, every tool name and the
skipped signers. When the hash changes, the workflow does the rest without a person:

1. It refreshes the baseline and rebuilds `policy/`, but only when the set of deny rules changed (every rebuild gets
   a new version number and timestamp, which would show up as changes even when the rules are the same). When the
   rules changed it also bumps `VERSION` and adds a CHANGELOG entry.
2. It opens or refreshes one pull request from `bot/lolrmm-update`. The description lists tools added or removed,
   deny rules added or removed, and new vendors that are on neither signer list.
3. It runs `powershell-ci` on that pull request and waits. If CI fails, it stops, leaves the pull request open and
   the run fails, so GitHub emails the owner.
4. If CI passes, it merges the pull request.
5. If the deny rules changed, it builds the release ZIP from `main`, checks every file against the source, and
   publishes it as the Latest release, with the report as the release notes.
6. It starts the mirror to RubinITCompTelecom.

Two things it never does: it never adds a new vendor to the block list (that stays a hand-checked decision, from the
"Vendors that need a decision" list), and it never tests the new policy on a real PC. The release notes say to use
Test mode first.

## The policy layout

The base is Microsoft's `%windir%\schemas\CodeIntegrity\ExamplePolicies\AllowAll.xml` — allow-all, with **user-mode
code integrity on** and **script enforcement off** — plus `DeniedSigners` in the user-mode signing scenario (12)
only.

That is the same layout Microsoft documents for its recommended block rules as safe to deploy standalone. Two
consequences worth knowing:

- **Script enforcement off** means PowerShell is *not* put into Constrained Language Mode, so normal administration
  and scripts keep working.
- **Scenario 12 only** means kernel-mode and driver signing are untouched.

### Leaf and publisher rules

Each vendor certificate produces two rules:

| Rule | `CertRoot` | Extra | Purpose |
|---|---|---|---|
| **leaf** | TBS hash of the vendor's own certificate | — | Matches that exact certificate |
| **publisher** | TBS hash of the CA one level below the root | `CertPublisher` = vendor CN | Survives certificate renewal |

The publisher rule is built by walking the certificate chain with `X509Chain`, which fetches missing intermediates
over AIA. When a vendor renews its certificate under the same CA, the publisher rule keeps matching — the AnyDesk
and ScreenConnect files on the original test PC already demonstrate this.

### The TBS hash

The TBS hash is the hash of the DER `tbsCertificate`, using **the hash of the certificate's own signature
algorithm** — `sha256RSA` → SHA-256, `sha384RSA` → SHA-384, and so on. Getting this wrong is the single easiest
way to build a policy that silently matches nothing.

It was cross-checked two ways:

- against ConfigCI's own `New-CIPolicy -Level LeafCertificate` / `Publisher` output on a real signed file; and
- against the `tbs_*` fields the catalogue itself publishes — **37 matched exactly**, and 4 differed only because
  those certificates are SHA-384 while the catalogue publishes SHA-1/SHA-256 hashes for them (the underlying TBS
  bytes were identical).

### The fixed policy ID

The policy carries a fixed ID, `{2D13BFB7-4304-4847-9CDD-37820D3EE9B7}`, and uses the multiple-policy format. Every
install therefore **replaces** the previous policy rather than stacking a second one, and both kits share the ID so
either kit replaces the other's install.

**Do not change this GUID.** Installed PCs are keyed to it. Changing it without a migration step that removes the
old policy leaves two policies active.

### Toggles and variants

Four tools are switchable per PC, because a client may legitimately use one:

| Toggle | Tool | Default |
|---|---|---|
| `T` | TeamViewer | blocked |
| `A` | AnyDesk | blocked |
| `S` | Splashtop | allowed |
| `R` | RustDesk | blocked |

The variant code (`T1A1S0R1`) is written into the policy's friendly name —
`Remote Access Tool Blocker (lolrmm) - Enforce [T1A1S0R1]` — and the window reads it back to tick its checkboxes.
Older installs carry three-letter codes with no `R`; the installer and the window treat those as "RustDesk
allowed", which is what they actually did.

`Build-RmmAppControl` pre-builds **all 16 combinations** in both modes (32 files) under `policy/variants/`, so a PC
that cannot run ConfigCI — a Windows Home PC, for example — can still switch between them.

Splashtop is allowed by default because it is commonly the IT shop's own support tool; the window warns before
blocking it, since that cuts off the shop's own access to that PC.

### RustDesk

RustDesk is the one vendor whose certificate is **not** from the catalogue — LOLRMM has no certificate data for it.
Its certificate (CN=PURSLANE, Sectigo EV R36, thumbprint `4230334F8A7DD84E50D0273EF379E8B4A82F5DA5`, valid to
2028-02-23) was taken from the official `rustdesk-1.5.0-x86_64.exe` / `-x86-sciter.exe` Windows builds and is
**embedded in the builder**, so a rebuild needs no download.

There is also an `OriginalFileName` deny rule for `rustdesk.exe`, covering versions 0.0.0.0 through
65535.65535.65535.65535. That catches self-built "custom client" copies, which would not carry the official
signature.

**A live RustDesk block has not been observed on a PC yet.** The rules were verified against the real installer's
certificate by inspection and all 32 compiled policies were validated, but that is build/inspection evidence, not
a live block. Test it in audit mode first.

## Coverage

Roughly **55 tools across 52 vendors**, plus 126 always-on signer rules. The complete list is in
`policy/signers.csv` (every rule) and `policy/skipped-signers.csv` (everything deliberately dropped, with a
reason). `policy/summary.txt` carries the catalogue hash the build was made from.

Not covered: unsigned tools in general, and the catalogue entries that publish no certificate bytes. ScreenConnect is
the exception, see below.

### Expired, revoked, unsigned and renamed copies

A common way around a publisher block is an **old build**: one signed with a certificate that has since expired or
been revoked (ConnectWise revoked a ScreenConnect signing certificate, and scammers kept using builds
signed with it). Two things close that:

- **Expired or revoked signatures still match.** Microsoft's AllowAll template switches on
  `Enabled:Revoked Expired As Unsigned`, which makes Windows treat such a file as *unsigned*. A deny-signer rule
  then no longer matches it, and an allow-all policy lets it run. The build removes that option. The policy has no
  allow rules, so this can only block more of the denied vendors' files, never anything else.
- **ScreenConnect by file name.** An unsigned or altered copy (its signature broken) matches no signer rule, so
  ScreenConnect's client files are also denied by `OriginalFileName`, which Windows reads from the file's own
  version information; renaming the file on disk does not change it. Always on, in every variant:
  `ScreenConnect.ClientService.exe`, `ScreenConnect.WindowsClient.exe`, `ScreenConnect.WindowsBackstageShell.exe`,
  `ScreenConnect.WindowsFileManager.exe`, and the .NET assemblies the client service loads
  (`ScreenConnect.ClientService.dll`, `ScreenConnect.Client.dll`, `ScreenConnect.Core.dll`,
  `ScreenConnect.Windows.dll`; from version 25 the service `.exe` itself carries no OriginalFileName). Names read
  from the ScreenConnect 25.4.20.9295 client MSI.

What is still open: a copy whose version information was also edited, and unsigned copies of other vendors' tools.
`tests/Test-PolicyHardening.ps1` checks every committed policy for both rules.

**Not yet seen on a real PC:** a revoked-certificate ScreenConnect build and an unsigned renamed copy being refused
(event 3077). The rules are checked in the XML and compiled; use Test mode first and look for event 3076.

## Installing

`Install-RmmAppControl` has four modes: `Enforce`, `Audit`, `Remove`, `Status` (the default).

- On **Windows 11 22H2 and later** it uses `CiTool.exe --update-policy`, which takes effect immediately.
- On older builds it copies the `.cip` into `%windir%\System32\CodeIntegrity\CiPolicies\Active` and asks for a
  restart.

The log is written to `%ProgramData%\<LogDirName>\RmmAppControl.log`.

Two behaviours worth remembering:

- **App Control blocks new process starts; it does not kill running ones.** Close a tool before testing Enforce.
- `CiTool --list-policies` needs administrator rights. Without them it returns `{"OperationResult":-2147024891}`,
  which the status view reports as "unknown — needs administrator rights" rather than as "not installed".

## The ESET layers (separate tool)

The optional ESET website list, the experimental HIPS path list and the "potentially unsafe applications"
toggle are documented in their own repository: [remote-access-tool-blocker-eset](https://github.com/pupontech/remote-access-tool-blocker-eset).
