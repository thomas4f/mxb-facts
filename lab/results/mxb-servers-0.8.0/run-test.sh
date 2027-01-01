#!/bin/bash
# usage: run-test.sh <folder holding MXB-Servers-0.8.0-x64.exe>   (lab/plugin-test-host/setup.sh first; needs Xvfb)
# Runs the installer offline in lab/sandbox.sh under Wine without windows (/S), then its uninstaller. The prefix holds no WebView2, which
# the installer would download: a registry entry says it is there. So the program itself, which needs it, is not started.
# Writes run-test.txt: files and registry after each step, and the host names looked up.
set -euo pipefail
H=$(cd "$(dirname "$0")" && pwd); L=$(cd "$H/../.." && pwd); PT=$L/plugin-test-host/build; X=$(cd "$1" && pwd)/MXB-Servers-0.8.0-x64.exe
D=$(mktemp -d); trap 'rm -rf "$D"' EXIT; cp -a "$PT/wpfx" "$D/wpfx"; cp "$X" "$D/wpfx/drive_c/setup.exe"; echo 'nameserver 127.0.0.1' > "$D/resolv.conf"
cat > "$D/in.sh" <<'S'
export WINEPREFIX="$1/wpfx" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml=" DISPLAY=:79; cd "$WINEPREFIX/drive_c"
python3 -I "$2/dnslog.py" "$1/dns.log" & Xvfb :79 -screen 0 1280x800x24 -nolisten tcp >/dev/null 2>&1 & sleep 1
wine reg add 'HKLM\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}' /v pv /d 130.0.0.0 /f >/dev/null 2>&1; wineserver -w
l() { find . -type f ! -path './windows/*' ! -name '*.reg' | sort | xargs -d '\n' sha256sum | cut -c1-12,65-; }
k() { wineserver -w; grep -hiE '^\[.*(mxb.?servers|CurrentVersion\\\\Run)|^"?(@|[^=]*)"?="?.*mxb.?servers' user.reg system.reg 2>/dev/null | sort -u | cut -c1-220; }
cd "$WINEPREFIX/drive_c"; l > "$1/0"; echo '== installer, /S'; timeout 100 wine setup.exe /S; echo "(exit $?)"; sleep 3; wine taskkill /f /im "MXB Servers.exe" >/dev/null 2>&1; wineserver -w
l > "$1/1"; diff "$1/0" "$1/1" | grep '^[<>]' | grep -vE 'locales/|\.pak$'; echo '== registry'; (cd .. && grep -iE 'mxb.?servers' user.reg system.reg | cut -c1-240)
echo '== host names looked up'; cut -d' ' -f2 "$1/dns.log" | sort | uniq -c
Q=$(find users -iname 'uninstall*.exe' | head -1); echo "== uninstaller, /S: $Q"; wine "$Q" /S >/dev/null 2>&1; sleep 8; wineserver -w; l > "$1/3"; echo '== files left that were not there before'; diff "$1/0" "$1/3" | grep '^[<>]' | grep -vE 'Cache|Dawn|blob_storage|Network/|Session Storage|Local Storage' ; (cd .. && grep -iE 'mxb.?servers' user.reg system.reg | cut -c1-240)
kill %1 %2
S
timeout 400 "$L/sandbox.sh" --rw "$D" --ro "$L/plugin-test-host/src" --file "$D/resolv.conf" /etc/resolv.conf -- bash "$D/in.sh" "$D" "$L/plugin-test-host/src" > "$D/out.txt" 2>&1 || true
"$L/copy-out-check.sh" "$D" out.txt; tr -d '\r' < "$D/out.txt" > "$H/run-test.txt"
