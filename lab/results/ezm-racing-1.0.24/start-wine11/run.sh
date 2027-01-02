#!/bin/bash
# EZM Racing 1.0.24 under Wine 11.23 (not Windows; lab/plugin-test-host/setup.sh pins it), in the bubblewrap sandbox
# (lab/sandbox.sh: no network, nothing of the session visible), in a fresh Wine prefix. The installer (electron-builder's
# one-click NSIS installer) is run silently (/S), then the installed app is started twice for 45 s each under strace
# (network calls, programs started), with nothing clicked and a screenshot at 35 s, then the uninstaller is run silently.
# Wine's stand-in powershell.exe, which does nothing and answers "yes" to every command, is taken out of the prefix first:
# with it, the installer's check for a running copy finds one that isn't there and it stops with exit code 2; without it, the
# installer falls back to tasklist, as it does on a PC without PowerShell. Files on drive C: and registry keys are listed after each stage. Chromium's --no-sandbox is passed on (without it its
# GPU process fails inside its own sandbox under Wine; the flag changes only Chromium's process sandbox). /etc/resolv.conf
# points at 127.0.0.1, where lab/plugin-test-host/src/dnslog.py writes each host name looked up to dns.txt and refuses it,
# so nothing resolves and the app never gets its website. No Steam and no game are installed.
# usage: run.sh <EZM-Racing-Setup-1.0.24.exe> <scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="$(cd "$OUT/../../.." && pwd)"
EXE="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "$S/run" "$S/in" && mkdir -p "$S/run" "$S/in" && cp "$EXE" "$S/in/setup.exe"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all WINEDLLOVERRIDES=mscoree,mshtml=
wineboot -i > boot.out 2>&1; wineserver -w
find wpfx/drive_c/windows -iname powershell.exe -delete
snap() { find wpfx/drive_c \( -type f -o -type l \) | sort > "files-$1.txt"; cp wpfx/user.reg "user-$1.reg"; cp wpfx/system.reg "system-$1.reg"; }
snap 0
xvfb-run -a -s "-screen 0 1280x900x24" bash -c '(timeout 150 wine "$0/setup.exe" /S > install.out 2>&1; echo "exit $?" >> install.out); sleep 3; wineserver -k; true' "$2"
sleep 2; snap 1
APP="$(find wpfx/drive_c/users wpfx/drive_c/Program* -name 'EZM Racing.exe' | head -1)"; echo "$APP" > app-path.txt
for n in 1 2; do echo "# start $n" >> app.out; [ -n "$APP" ] || break
xvfb-run -a -s "-screen 0 1280x900x24" bash -c '(strace -f -tt -e trace=network,execve -o strace-app-$1.log timeout 45 wine "$0" --no-sandbox >> app.out 2>&1; echo "exit $?" >> app.out) & sleep 35; import -window root shot-$1.png; xdotool search --name "." getwindowname %@ > windows-$1.txt 2>&1; sleep 12; wineserver -k; wait' "$APP" $n; done
cat strace-app-*.log > strace-app.log 2>/dev/null
sleep 2; snap 2
cat wpfx/drive_c/users/*/AppData/Roaming/ezm-racing-desktop/.updaterId > updaterid.txt 2>/dev/null
U="$(find wpfx/drive_c -name 'Uninstall EZM Racing.exe' | head -1)"
[ -n "$U" ] && { xvfb-run -a -s "-screen 0 1280x900x24" bash -c '(timeout 60 wine "$0" /S > uninstall.out 2>&1; echo "exit $?" >> uninstall.out); sleep 12; wineserver -k; true' "$U"; }
sleep 2; snap 3
IN
echo "nameserver 127.0.0.1" > "$S/in/resolv.conf"
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" --ro "$LAB/plugin-test-host/src" --file "$S/in/resolv.conf" /etc/resolv.conf -- \
  bash -c 'python3 -I "$0/dnslog.py" "$1/dns.log" & sleep 1; bash "$2/inside.sh" "$1" "$2"' "$LAB/plugin-test-host/src" "$S/run" "$S/in"
R="$S/run"
f() { comm -13 "$R/files-$1.txt" "$R/files-$2.txt" | sed -E 's#^wpfx/drive_c/##; s#^users/[^/]+/#users/<user>/#; s#(AppData/Local/Programs/[^/]+/locales)/.*#\1/#; s#(AppData/Roaming/ezm-racing-desktop/[^/]+)/.*#\1/#' | sort | uniq -c || true; }
reg() { for h in user system; do echo "## $h.reg"; diff "$R/$h-$1.reg" "$R/$h-$2.reg" | grep '^> \[' | sed -E 's/ [0-9]+$//' | grep -vE 'SystemCertificates|ControlSet001|Fonts' | sort -u || true; done; }
net() { grep -E 'connect\(|sendto\(|bind\(|listen\(|socket\(AF_INET' "$1" | grep -v 'AF_UNIX' | grep -v NETLINK | sed -E 's/^[0-9]+ +([0-9:.]+ )?//' | sort | uniq -c | sort -rn || true; }
{ echo "# installer, silently (/S)"; grep -vE '^[0-9a-f]{4}:(fixme|warn|err)' "$R/install.out"
  echo "# the installed app: $(sed -E 's#users/[^/]+/#users/<user>/#' "$R/app-path.txt")"
  echo "# app output (Wine and Chromium error lines left out)"; grep -vE '^[0-9a-f]{4}:(fixme|warn|err)|^\[[0-9]+:[0-9/.]+:(ERROR|FATAL|WARNING)|^ALSA lib|^  [a-z_A-Z]+(\(.*\))?[=:.]' "$R/app.out" | sed -E 's/(staging user ID: ).*/\1<random UUID>/' | head -80
  for n in 1 2; do echo "# windows open at 35 s, start $n"; cat "$R/windows-$n.txt" || true; done
  echo "# programs started (both starts)"; grep -oE 'execve\("[^"]+"' "$R/strace-app.log" | sed 's|/[^"]*/run/wpfx|<prefix>|; s|users/[^/]*/|users/<user>/|' | sort | uniq -c
  echo "# uninstaller, silently (/S)"; grep -vE '^[0-9a-f]{4}:(fixme|warn|err)' "$R/uninstall.out" 2>/dev/null; } > "$OUT/log.txt"
{ echo "# files the installer added on drive C: (count, path; a folder ending in / stands for the files in it)"; f 0 1
  echo; echo "# files the two starts added"; f 1 2
  echo; echo "# files left after the uninstaller, compared with the fresh prefix"; f 0 3; } > "$OUT/files.txt"
{ echo "# keys added or changed (values left out, and Wine's own certificate store, font and device keys)"; echo "# by the installer"; reg 0 1; echo "# by the two starts"; reg 1 2; echo "# left after the uninstaller, compared with the fresh prefix"; reg 0 3; } > "$OUT/registry.txt"
{ echo "# network calls (strace, both starts), local (AF_UNIX) sockets left out"; net "$R/strace-app.log"
  echo; echo "# each listen() call above, with the bind() before it in the same thread"
  awk '$3 ~ /^bind\(/ {b[$1]=$0} $3 ~ /^listen\(/ {print b[$1]; print $0}' "$R/strace-app.log" | sed -E 's/^[0-9]+ +[0-9:.]+ //' | sort | uniq -c; } > "$OUT/network.txt"
{ echo "# host names looked up (dnslog.py; none resolved)"; cut -d" " -f2- "$R/dns.log" 2>/dev/null | sort | uniq -c; } > "$OUT/dns.txt"
[ -s "$R/updaterid.txt" ] && echo "AppData/Roaming/ezm-racing-desktop/.updaterId exists after the starts, $(wc -c < "$R/updaterid.txt") characters (its value, made at random, left out)" > "$OUT/updater-id.txt"
for n in 1 2; do [ -f "$R/shot-$n.png" ] && cp "$R/shot-$n.png" "$OUT/shot-$n.png"; done
true
