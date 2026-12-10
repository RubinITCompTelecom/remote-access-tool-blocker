#!/usr/bin/env bash
# Build the release ZIP for Remote Access Tool Blocker (the Windows App Control program block).
#
# One program, ESET-free by design: the window (kit/), the App Control scripts it calls
# (src/appcontrol/), the prebuilt policies (policy/) and the Windows-only undo tool (revert/).
# The optional ESET website list is a separate repo (pupontech/remote-access-tool-blocker-eset); this
# ZIP must never carry ESET steps, because a PC with no antivirus would be told to un-block something
# it never blocked.
#
# This script is the single definition of the layout: CI runs it and asserts the result. Run from the
# repo root.
#
#     ./build/build-release.sh          # writes dist/*.zip + .sha256
#
set -euo pipefail

cd "$(dirname "$0")/.."
ROOT="$PWD"
DATE="${1:-$(tr -d '\r\n' < VERSION)}"
DIST="$ROOT/dist"
mkdir -p "$DIST"

ZIP="$DIST/remote-tools-block-windows-$DATE.zip"

# Read the ZIP back with Python, not unzip: unzip is missing on some Windows runner images.
PY=""
for c in python python3 py; do
    if command -v "$c" >/dev/null 2>&1 && "$c" -c 'import zipfile' >/dev/null 2>&1; then PY="$c"; break; fi
done
[ -n "$PY" ] || { echo "MISSING: python (needed to read the ZIP back)" >&2; exit 1; }
zlist() {   # member names, one per line, LF only
    "$PY" -c 'import sys,zipfile; sys.stdout.buffer.write("".join(n + "\n" for n in zipfile.ZipFile(sys.argv[1]).namelist()).encode())' "$1"
}
zread() {   # the bytes of the named members
    "$PY" -c 'import sys,zipfile; z = zipfile.ZipFile(sys.argv[1]); [sys.stdout.buffer.write(z.read(n)) for n in sys.argv[2:]]' "$@"
}

# newest file matching a glob, error if none
pick() {
    local pat="$1"; shift
    local hit
    hit=$(ls -1 "$@" 2>/dev/null | sort | tail -1 || true)
    if [ -z "$hit" ]; then echo "MISSING: no file matching $pat in $*" >&2; exit 1; fi
    printf '%s\n' "$hit"
}

APP_BUILD=$(pick 'Build-RmmAppControl.v*.ps1'   src/appcontrol/Build-RmmAppControl.v*.ps1)
APP_INST=$(pick  'Install-RmmAppControl.v*.ps1' src/appcontrol/Install-RmmAppControl.v*.ps1)
REV_WIN=$(pick   'Revert-RemoteAccessBlock-WinOnly.v*.ps1' revert/Revert-RemoteAccessBlock-WinOnly.v*.ps1)

STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
cp VERSION "$STAGE/VERSION"
# the window and its engine (the kit's own tests stay in the repo)
cp kit/START-HERE.bat kit/Run-BlockProgramsGui.bat kit/Block-The-Programs.ps1 "kit/How to use.html" "$STAGE/"
mkdir -p "$STAGE/gui" "$STAGE/policy" "$STAGE/desktop"
cp kit/desktop/Remote-Access-Toggle.ps1 "$STAGE/desktop/"
cp kit/gui/Gui.Core.psm1 kit/gui/MainWindow.xaml kit/gui/Start-Gui.ps1 kit/gui/steps.json "$STAGE/gui/"
# App Control: the shared core, its console launcher (the fallback) and the prebuilt policies
cp "$APP_BUILD" "$APP_INST" src/appcontrol/Run-RmmAppControl.bat "$STAGE/"
cp -r policy/. "$STAGE/policy/"
# the Windows-only undo tool (Install-RmmAppControl copies it to C:\RemoteAccessToolBlocker)
cp "$REV_WIN" revert/Run-Revert.bat "$STAGE/"

# deterministic zip: fixed order
rm -f "$ZIP"
( cd "$STAGE" && find . -type f | sed 's|^\./||' | LC_ALL=C sort | zip -q -X "$ZIP" -@ )

# ---------------------------------------------------------------- contracts on the REAL output
fail=0
list=$(zlist "$ZIP")
for f in START-HERE.bat Run-BlockProgramsGui.bat Block-The-Programs.ps1 gui/Start-Gui.ps1 gui/steps.json desktop/Remote-Access-Toggle.ps1 \
         Run-RmmAppControl.bat Run-Revert.bat policy/RmmBlock-Enforce.cip policy/RmmBlock-Audit.cip; do
    echo "$list" | grep -qx "$f" || { echo "ERROR: $f missing from the ZIP"; fail=1; }
done
echo "$list" | grep -qE '^Revert-RemoteAccessBlock-WinOnly\.v' || { echo "ERROR: no Windows-only revert variant"; fail=1; }
if echo "$list" | grep -qE '(^Revert-RemoteAccessBlock\.v|revert-docs/|Install-ESET-Revert|Get-Lolrmm|HOW-TO-IMPORT)'; then
    echo "ERROR: the ZIP contains ESET content (it belongs to remote-access-tool-blocker-eset)"; fail=1
fi
for p in egui.exe Get-LolrmmUrlList eset-blocked-urls LOLRMM-UrlList; do
    if zread "$ZIP" Block-The-Programs.ps1 gui/steps.json | grep -qi "$p"; then
        echo "ERROR: the window or its engine mentions $p - ESET leaked into the program blocker"; fail=1
    fi
done
[ "$fail" -eq 0 ] || exit 1

( cd "$DIST" && sha256sum "$(basename "$ZIP")" > "$(basename "$ZIP").sha256" )
echo '--- built ---'
( cd "$DIST" && sha256sum ./*.zip )
zlist "$ZIP" | grep -v '^policy/variants/' | sed 's|^|  |'
echo "  ... + $(zlist "$ZIP" | grep -c '^policy/variants/') policy/variants files"
