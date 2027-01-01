#!/bin/bash
# usage: install-test.sh <the unpacked release>   (lab/plugin-test-host/setup.sh first)
# Runs frostreplay.exe offline in lab/sandbox.sh under Wine: --install, then --uninstall, against a stand-in Steam library that
# holds the test host's own mxbikes.exe. Writes install-test.txt: what it printed and the files it added or removed.
set -euo pipefail
H=$(cd "$(dirname "$0")" && pwd); L=$(cd "$H/../.." && pwd); X=$(cd "$1" && pwd); PT=$L/plugin-test-host/build
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT; cp -a "$PT/wpfx" "$D/wpfx"
S="$D/wpfx/drive_c/Program Files (x86)/Steam"; G="$S/steamapps/common/MX Bikes"; mkdir -p "$G/plugins" "$D/wpfx/drive_c/rp"; cp "$PT/mxbikes.exe" "$G/"; echo own > "$G/plugins/proxy64.dlo"
printf '"libraryfolders"\n{\n"0"\n{\n"path" "C:\\\\Program Files (x86)\\\\Steam"\n"apps"\n{\n"655500" "1"\n}\n}\n}\n' > "$S/steamapps/libraryfolders.vdf"
cp "$X"/frostreplay.* "$D/wpfx/drive_c/rp/"
cat > "$D/in.sh" <<'S'
export WINEPREFIX="$1/wpfx" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="; cd "$WINEPREFIX/drive_c"
wine reg add 'HKCU\Software\Valve\Steam' /v SteamPath /d 'c:/program files (x86)/steam' /f >/dev/null 2>&1; wineserver -w
l() { (cd "$WINEPREFIX/drive_c" && find . -type f ! -path './windows/*' ! -name '*.reg' | sort | xargs -d '\n' sha256sum); }
cd rp; l > "$1/0"
for a in --install --uninstall; do echo "== frostreplay.exe $a"; wine frostreplay.exe $a </dev/null 2>&1; echo "(exit $?)"; wineserver -w; l > "$1/1"; echo '== files against the start (> added, < gone)'; diff "$1/0" "$1/1" | grep '^[<>]' || echo none; done
S
timeout 200 "$L/sandbox.sh" --rw "$D" -- bash "$D/in.sh" "$D" 2>&1 | tr -d '\r' > "$H/install-test.txt"
