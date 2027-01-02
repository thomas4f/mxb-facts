#!/bin/bash
# usage: run-test.sh <folder holding Patifaria-MX-Instalador.exe>   (lab/plugin-test-host/setup.sh first; needs 7z and ImageMagick)
# Runs the release offline in lab/sandbox.sh under Wine: its installer without windows (/S), then the program for 60 s beside a
# stand-in Steam library with the test host's mxbikes.exe, then its uninstaller. /etc/resolv.conf points at dnslog.py, which
# notes each host name looked up and refuses it. Writes run-test.txt (files and registry after each step, host names), window.png.
set -euo pipefail
H=$(cd "$(dirname "$0")" && pwd); L=$(cd "$H/../.." && pwd); PT=$L/plugin-test-host/build; X=$(cd "$1" && pwd)/Patifaria-MX-Instalador.exe
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT; cp -a "$PT/wpfx" "$D/wpfx"; cp "$X" "$D/wpfx/drive_c/setup.exe"; echo 'nameserver 127.0.0.1' > "$D/resolv.conf"
S="$D/wpfx/drive_c/Program Files (x86)/Steam"; G="$S/steamapps/common/MX Bikes"; mkdir -p "$G/plugins"; cp "$PT/mxbikes.exe" "$G/"
printf '"libraryfolders"\n{\n"0"\n{\n"path" "C:\\\\Program Files (x86)\\\\Steam"\n"apps"\n{\n"655500" "1"\n}\n}\n}\n' > "$S/steamapps/libraryfolders.vdf"
U="$D/wpfx/drive_c/users/root"; mkdir -p "$U/Documents/PiBoSo/MX Bikes/mods/tracks" "$U/Documents/PiBoSo/MX Bikes/profiles/rider"; echo own > "$U/Documents/PiBoSo/MX Bikes/mods/tracks/own.pkz"
cat > "$D/in.sh" <<'S'
export WINEPREFIX="$1/wpfx" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml=" DISPLAY=:79; cd "$WINEPREFIX/drive_c"
python3 -I "$2/dnslog.py" "$1/dns.log" & Xvfb :79 -screen 0 1280x800x24 -nolisten tcp >/dev/null 2>&1 & sleep 2
wine reg add 'HKCU\Software\Valve\Steam' /v SteamPath /d 'c:/program files (x86)/steam' /f >/dev/null 2>&1; wineserver -w
l() { find . -type f ! -path './windows/*' ! -name '*.reg' | sort | xargs -d '\n' sha256sum | cut -c1-12,65-; }
k() { wineserver -w; grep -hiE '^\[.*(patifaria|CurrentVersion\\\\Run)|^"?(@|[^=]*)"?="?.*patifaria' user.reg system.reg 2>/dev/null | sort -u | cut -c1-220; }
cd "$WINEPREFIX/drive_c"; l > "$1/0"; echo '== installer, /S'; timeout 100 wine setup.exe /S; echo "(exit $?)"; sleep 3; wine taskkill /f /im "Patifaria MX.exe" >/dev/null 2>&1; wineserver -w
l > "$1/1"; diff "$1/0" "$1/1" | grep '^[<>]' | grep -vE 'locales/|\.pak$'; echo '== registry'; (cd .. && grep -iE 'patifaria' user.reg system.reg | cut -c1-240)
A=$(find users -iname 'Patifaria MX.exe' | head -1); echo "== the program for 60 s: $A"; (cd "$(dirname "$A")" && exec wine "Patifaria MX.exe" --no-sandbox) >/dev/null 2>&1 & sleep 60; import -window root "$1/window.png"; wine taskkill /f /im "Patifaria MX.exe" >/dev/null 2>&1; wineserver -w
l > "$1/2"; diff "$1/1" "$1/2" | grep '^[<>]' | grep -vE 'Cache|Dawn|blob_storage|Network/|Session Storage|Local Storage'; echo '== registry: entries that start it with Windows'; (cd .. && grep -iE -A6 'CurrentVersion\\\\Run\]' user.reg | grep -i patif || echo none)
echo '== host names looked up'; cut -d' ' -f2 "$1/dns.log" | sort | uniq -c
Q=$(find users -iname 'Uninstall*.exe' | head -1); echo "== uninstaller, /S: $Q"; wine "$Q" /S >/dev/null 2>&1; sleep 8; wineserver -w; l > "$1/3"; echo '== files left that were not there before'; diff "$1/0" "$1/3" | grep '^[<>]' | grep -vE 'Cache|Dawn|blob_storage|Network/|Session Storage|Local Storage' ; (cd .. && grep -iE 'patifaria' user.reg system.reg | cut -c1-240)
kill %1 %2
S
timeout 400 "$L/sandbox.sh" --rw "$D" --ro "$L/plugin-test-host/src" --file "$D/resolv.conf" /etc/resolv.conf -- bash "$D/in.sh" "$D" "$L/plugin-test-host/src" > "$D/out.txt" 2>&1 || true
"$L/copy-out-check.sh" "$D" out.txt window.png; tr -d '\r' < "$D/out.txt" > "$H/run-test.txt"; cp "$D/window.png" "$H/window.png"
