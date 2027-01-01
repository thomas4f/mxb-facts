#!/bin/bash
# usage: install-test.sh <folder holding pitboardz.exe>   (lab/plugin-test-host/setup.sh and lab/real-game/setup.sh first)
# Runs pitboardz.exe (the 0.0.3 installer) offline in lab/sandbox.sh under Wine, started as by a double-click, against a stand-in
# Steam library that holds the test host's own mxbikes.exe and the demo's soft_oal.dll. Writes install-test.txt: what it
# printed, the game folder's files before and after with their SHA-256, and files it left elsewhere.
set -euo pipefail
H=$(cd "$(dirname "$0")" && pwd); L=$(cd "$H/../.." && pwd); X=$(cd "$1" && pwd)/pitboardz.exe; PT=$L/plugin-test-host/build
OAL=$(find "$L/real-game/build" -name soft_oal.dll -exec sh -c 'sha256sum "$1" | grep -q ^396f88738ce20905 && echo "$1"' _ {} \; | head -1)
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT; cp -a "$PT/wpfx" "$D/wpfx"
S="$D/wpfx/drive_c/Program Files (x86)/Steam"; G="$S/steamapps/common/MX Bikes"; mkdir -p "$G/plugins"
cp "$PT/mxbikes.exe" "$G/"; cp "$OAL" "$G/soft_oal.dll"; echo own > "$G/plugins/proxy64.dlo"
printf '"libraryfolders"\n{\n"0"\n{\n"path" "C:\\\\Program Files (x86)\\\\Steam"\n"apps"\n{\n"655500" "1"\n}\n}\n}\n' > "$S/steamapps/libraryfolders.vdf"
printf '"AppState"\n{\n"appid" "655500"\n"installdir" "MX Bikes"\n}\n' > "$S/steamapps/appmanifest_655500.acf"
cp "$X" "$D/wpfx/drive_c/pitboardz.exe"
cat > "$D/in.sh" <<'S'
export WINEPREFIX="$1/wpfx" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="; cd "$WINEPREFIX/drive_c"
wine reg add 'HKCU\Software\Valve\Steam' /v SteamPath /d 'c:/program files (x86)/steam' /f >/dev/null 2>&1; wineserver -w
l() { find . -type f ! -path './windows/*' ! -name '*.reg' | sort | xargs -d '\n' sha256sum; }
echo '== the game folder before'; (cd "$WINEPREFIX/drive_c/Program Files (x86)/Steam/steamapps/common/MX Bikes" && l); l > "$1/before"
echo '== pitboardz.exe, no arguments'; wine pitboardz.exe </dev/null 2>&1; echo "(exit $?)"
echo '== the game folder after'; (cd "$WINEPREFIX/drive_c/Program Files (x86)/Steam/steamapps/common/MX Bikes" && l); l > "$1/after"
echo '== files added (>) or changed or removed (<) on drive C: outside Windows'; diff "$1/before" "$1/after" | grep '^[<>]'
echo '== pitboardz.exe -help'; wine pitboardz.exe -help </dev/null 2>&1; echo "(exit $?)"; wineserver -w
S
timeout 200 "$L/sandbox.sh" --rw "$D" -- bash "$D/in.sh" "$D" 2>&1 | tr -d '\r' > "$H/install-test.txt"
