#!/bin/bash
# Performance Lab 3.0.0 under Wine 11.23 (not Windows; lab/plugin-test-host/setup.sh pins it), in the bubblewrap sandbox
# (lab/sandbox.sh: no network, nothing of the session visible), in a fresh Wine prefix, the same steps as
# ../install-start-uninstall-wine (the Wine 9.0 run, where the app's window stayed black): runs Performance.Lab.v3.0.0.exe
# (its own installer, written in Go; it has no silent option: it asks "Install Performance Lab by LMG x JCD v3.0.0?"
# (Yes / No). Every 15 s each window titled "Performance Lab Setup" is shot (shot-install-<n>-<k>.png) and clicked: the
# first on Yes, any later one on the middle of its bottom row, where its one button sits; each click is in
# clicks-install.txt) for up to 240 s (it starts the app itself when it is done; under strace and without Chromium's flags
# below, that start crashes under Wine), keeps what it wrote and added to the registry; then starts the installed app for
# 90 s under strace (network and file calls), with a screenshot at 60 s, with Chromium's --no-sandbox --disable-gpu (under
# Wine, Chromium's GPU process fails inside its own sandbox; the flags change only Chromium's process sandbox and drawing);
# then runs the uninstaller it installed for up to 120 s, its dialogs clicked the same way (clicks-uninstall.txt,
# shot-uninstall-<n>-<k>.png), and keeps what is left. Under Wine 11.23 the app's window shows its first screen.
# Each stage ends with wineserver -k, which stops every Wine program still running (Wine's crash dialog included).
# Wine's PowerShell is a stub, so anything the installer does through PowerShell doesn't happen here.
# usage: run.sh <Performance.Lab.v3.0.0.exe> <scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="$(cd "$OUT/../../.." && pwd)"
EXE="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "$S/run" "$S/in" && mkdir -p "$S/run" "$S/in" && cp "$EXE" "$S/in/setup.exe"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all
wineboot -i > boot.out 2>&1; wineserver -w
snap() { find wpfx/drive_c -type f | sort > "files-$1.txt"; cp wpfx/user.reg "user-$1.reg"; cp wpfx/system.reg "system-$1.reg"; }
snap 0
xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(strace -f -e trace=network,execve -o strace-install.log timeout 240 wine "$0/setup.exe" > install.out 2>&1; echo "exit $?" >> install.out) & for i in $(seq 1 13); do sleep 15; n=0; for w in $(xdotool search --name "^Performance Lab Setup$" 2>/dev/null); do eval $(xdotool getwindowgeometry --shell $w); [ $WIDTH -gt 150 ] || continue; n=$((n+1)); import -window root shot-install-$i-$n.png; if [ ! -f asked ]; then cx=$((X+WIDTH/2-34)); touch asked; else cx=$((X+WIDTH/2)); fi; cy=$((Y+HEIGHT-21)); echo "$((i*15)) s: $(xdotool getwindowname $w) (${WIDTH}x${HEIGHT} at $X,$Y): click at $cx,$cy" >> clicks-install.txt; xdotool mousemove $cx $cy click 1; done; done; import -window root shot-install.png; xdotool search --name "." getwindowname %@ > windows-install.txt 2>&1; wineserver -k; wait' "$2"
snap 1
APP=$(find wpfx/drive_c -name "Performance Lab by LMG x JCD.exe" | head -1); echo "$APP" > app-path.txt
RT=$(find wpfx/drive_c -name "PerformanceLabRuntime.exe" | head -1); echo "$RT" > runtime-path.txt
xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(strace -f -tt -e trace=network,openat,unlinkat,renameat2,mkdirat,execve -o strace-app.log timeout 90 wine "$0" --no-sandbox --disable-gpu > app.out 2>&1; echo "exit $?" >> app.out) & sleep 60; import -window root shot.png; xdotool search --name "." getwindowname %@ > windows.txt 2>&1; wineserver -k; wait' "$RT"
snap 2
UN=$(find wpfx/drive_c -name "Uninstall Performance Lab by LMG x JCD.exe" | head -1); echo "$UN" > uninstall-path.txt
xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(timeout 120 wine "$0" > uninstall.out 2>&1; echo "exit $?" >> uninstall.out) & for i in $(seq 1 6); do sleep 15; n=0; for w in $(xdotool search --name "Performance Lab|Uninstall" 2>/dev/null); do eval $(xdotool getwindowgeometry --shell $w); [ $WIDTH -gt 150 ] && [ $WIDTH -lt 700 ] || continue; n=$((n+1)); import -window root shot-uninstall-$i-$n.png; if [ ! -f asked-un ]; then cx=$((X+WIDTH/2-34)); touch asked-un; else cx=$((X+WIDTH/2)); fi; cy=$((Y+HEIGHT-21)); echo "$((i*15)) s: $(xdotool getwindowname $w) (${WIDTH}x${HEIGHT} at $X,$Y): click at $cx,$cy" >> clicks-uninstall.txt; xdotool mousemove $cx $cy click 1; done; done; import -window root shot-uninstall.png; xdotool search --name "." getwindowname %@ > windows-uninstall.txt 2>&1; wineserver -k; wait' "$UN"
snap 3
IN
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" -- bash "$S/in/inside.sh" "$S/run" "$S/in"
R="$S/run"
f() { comm -13 "$R/files-$1.txt" "$R/files-$2.txt" | sed 's|^wpfx/drive_c/||' | grep -vE '^windows/(Temp|Installer)/|AppData/Local/Temp/' || true; }
reg() { for h in user system; do echo "## $h.reg: lines added"; diff "$R/$h-$1.reg" "$R/$h-$2.reg" | grep '^>' | grep -vE '^> #time|^> \[.*\] [0-9]+$' || true; done; }
net() { grep -E 'connect\(|sendto\(|bind\(|listen\(|socket\(AF_INET' "$1" | grep -v 'AF_UNIX' | sed -E 's/^[0-9]+ +([0-9:.]+ )?//' | sort | uniq -c | sort -rn || true; }
{ echo "# installer (no options; its windows clicked every 15 s, see clicks-install.txt)"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/install.out" | head -40; echo "# windows open at 200 s"; cat "$R/windows-install.txt";
  echo "# programs the installer started"; grep -oE 'execve\("[^"]+"' "$R/strace-install.log" | sort | uniq -c;
  echo "# app: $(cat "$R/runtime-path.txt")"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/app.out" | head -60; echo "# windows open at 60 s"; cat "$R/windows.txt";
  echo "# programs the app started"; grep -oE 'execve\("[^"]+"' "$R/strace-app.log" | sort | uniq -c;
  echo "# uninstaller: $(cat "$R/uninstall-path.txt")"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/uninstall.out" | head -20; echo "# windows open at 90 s"; cat "$R/windows-uninstall.txt"; } > "$OUT/log.txt"
{ echo "# files the installer wrote (drive C:, temporary files left out)"; f 0 1 | sed -E 's|^(.*/locales/)[^/]+$|\1*.pak|' | uniq -c; } > "$OUT/install-files.txt"
reg 0 1 > "$OUT/install-registry.txt"
{ echo "# installer network calls"; net "$R/strace-install.log"; } > "$OUT/install-network.txt"
{ echo "# files the app wrote while it ran (drive C:, temporary files left out)"; f 1 2; } > "$OUT/app-files.txt"
reg 1 2 > "$OUT/app-registry.txt"
{ echo "# the app's network calls (strace), local (AF_UNIX) sockets left out"; net "$R/strace-app.log"; } > "$OUT/network.txt"
{ echo "# files still there after uninstalling that weren't there before installing (drive C:, temporary files left out)"; f 0 3 | sed -E 's|^(.*/locales/)[^/]+$|\1*.pak|' | uniq -c; echo; reg 0 3 | sed 's/^## /## after uninstalling, /'; } > "$OUT/after-uninstall.txt"
cp "$R"/clicks-*.txt "$OUT/" 2>/dev/null || true
cp "$R"/shot-install-*-*.png "$R"/shot-uninstall-*-*.png "$OUT/" 2>/dev/null || true
for x in shot-install shot shot-uninstall; do [ -f "$R/$x.png" ] && cp "$R/$x.png" "$OUT/$x.png"; done
true
