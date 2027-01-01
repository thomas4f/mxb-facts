#!/bin/bash
# Runs the release's roost.ps1 (what Setup.cmd and Uninstall.cmd start) in the sandbox, against a stand-in game folder that holds only a
# file named mxbikes.exe. PowerShell 7.4.6 for Linux: PowerShell for Windows doesn't start under the lab's Wine.
# usage: installer-test.sh <release folder "roost mod"> <unpacked PowerShell 7.4.6 linux-x64>
set -euo pipefail
H="$(cd "$(dirname "$0")" && pwd)"; REL="$(cd "$1" && pwd)"; PW="$(cd "$2" && pwd)"; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
cp -r "$REL" "$T/roost mod"; mkdir -p "$T/roost mod/.install/backup" "$T/MX Bikes/plugins"; echo stand-in > "$T/MX Bikes/mxbikes.exe"
cat > "$T/go.sh" <<'X'
cd "$1"; PW=$2; T=$1; export POWERSHELL_TELEMETRY_OPTOUT=1 NO_COLOR=1 TERM=dumb
ps() { echo; echo "> roost.ps1 $*"; "$PW/pwsh" -NoProfile -File "$T/roost mod/roost.ps1" "$@" 2>&1 | sed "s|$T|<run>|g"; }
show() { echo "  game folder:"; (cd "$T/MX Bikes"; find . -mindepth 1 | sort | sed 's/^/    /'); echo "  release's .install folder:"; (cd "$T/roost mod"; find .install 2>/dev/null | sort | sed 's/^/    /'); }
echo "1. Setup on the release as downloaded (it holds .install/manifest.txt)"
ps -Action Install -GamePath "$T/MX Bikes"; show
echo; echo "2. Setup once .install is gone"
rm -r "$T/roost mod/.install"; ps -Action Install -GamePath "$T/MX Bikes"; show
echo; echo "3. Uninstall, after the plugin wrote its log and you saved a preset (both files added by hand here)"
echo log > "$T/MX Bikes/roost/ezm_roost.log"; echo preset > "$T/MX Bikes/roost/presets/Custom1.ini"
ps -Action Uninstall; show
X
"${SANDBOX:?set SANDBOX to lab/sandbox.sh}" --rw "$T" --ro "$PW" -- bash "$T/go.sh" "$T" "$PW"
