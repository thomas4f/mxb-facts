#!/bin/bash
# CoreMX 1.0.66 under Wine 11.23 (not Windows; lab/plugin-test-host/setup.sh pins it), in the bubblewrap sandbox
# (lab/sandbox.sh: no network, nothing of the session visible), in a fresh Wine prefix. The app is copied from the
# installer's own archive ($PLUGINSDIR\app-64.7z, unpacked with 7-Zip) into the folder its installer uses for one user,
# AppData\Local\Programs\CoreMX, as the 1.0.60, 1.0.64 and 1.0.65 runs did. No Steam and no game are installed. The app is started for 150 s
# under strace (network and file calls) with nothing clicked and Chromium's --no-sandbox (without it, Chromium's GPU
# process fails inside its own sandbox under Wine; the flag changes only Chromium's process sandbox), with a screenshot
# at 60 s and 120 s; then the files it wrote and the registry keys it added are listed. Inside the sandbox,
# /etc/resolv.conf points at 127.0.0.1, where lab/plugin-test-host/src/dnslog.py writes each host name looked up to
# dns.txt and refuses it, so nothing resolves. Each stage ends with wineserver -k.
# usage: run.sh <CoreMX-Setup-1.0.66-x64.exe> <scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="$(cd "$OUT/../../.." && pwd)"
EXE="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "$S/run" "$S/in" && mkdir -p "$S/run" "$S/in" && 7z x -y -o"$S/in/nsis" "$EXE" >/dev/null && 7z x -y -o"$S/in/app" "$S/in/nsis/\$PLUGINSDIR/app-64.7z" >/dev/null
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="
wineboot -i > boot.out 2>&1; wineserver -w
P="wpfx/drive_c/users/$(whoami)/AppData/Local/Programs/CoreMX"; mkdir -p "$P" && cp -a "$2/app/." "$P/"
find wpfx/drive_c -type f | sort > files-0.txt; cp wpfx/user.reg user-0.reg
xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(strace -f -tt -e trace=network,openat,unlinkat,renameat2,mkdirat,execve -o strace-app.log timeout 150 wine "$0/CoreMX.exe" --no-sandbox > app.out 2>&1; echo "exit $?" >> app.out) & sleep 60; import -window root shot-60.png; sleep 60; import -window root shot.png; xdotool search --name "." getwindowname %@ > windows.txt 2>&1; wait; wineserver -k' "$P"
find wpfx/drive_c -type f | sort > files-1.txt
IN
echo "nameserver 127.0.0.1" > "$S/in/resolv.conf"
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" --ro "$LAB/plugin-test-host/src" --file "$S/in/resolv.conf" /etc/resolv.conf -- \
  bash -c 'python3 -I "$0/dnslog.py" "$1/dns.log" & sleep 1; bash "$2/inside.sh" "$1" "$2"' "$LAB/plugin-test-host/src" "$S/run" "$S/in"
R="$S/run"
# What it wrote outside its own program folder, what it looked up, and its connections (each connect() with its address).
comm -13 "$R/files-0.txt" "$R/files-1.txt" | sed "s|^wpfx/drive_c/users/[^/]*/|users/USER/|" | grep -v '/AppData/Local/Programs/CoreMX/' > "$OUT/app-files.txt" || true
diff <(grep -E '^\[' "$R/user-0.reg" | sort) <(grep -E '^\[' "$R/wpfx/user.reg" | sort) | grep '^>' > "$OUT/app-registry.txt" || true
cp "$R/dns.log" "$OUT/dns.txt" 2>/dev/null || : > "$OUT/dns.txt"
grep -E 'connect\(|sendto\(' "$R/strace-app.log" | grep -vE 'AF_UNIX|AF_NETLINK|sun_family' | sed -E 's/^[0-9]+ [0-9:.]+ //' | sort | uniq -c > "$OUT/network.txt" || true
{ echo "windows:"; cat "$R/windows.txt"; echo; echo "app.out (last 40 lines):"; tail -40 "$R/app.out"; } > "$OUT/log.txt"
cp "$R/shot.png" "$OUT/shot.png"; cp "$R/shot-60.png" "$OUT/shot-60.png"
