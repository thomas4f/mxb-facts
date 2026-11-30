#!/bin/bash
# MX Bikes Mod Manager 1.0.0 under Wine 9 (not Windows), in the bubblewrap sandbox (lab/sandbox.sh: no network, nothing
# of the session visible), in a fresh Wine prefix: runs the installer silently (/S), starts the installed app with
# nothing clicked for 60 s under strace (network and file calls), with a screenshot at 40 s, then runs the uninstaller
# silently (/S), and keeps what each step left on drive C: and in the registry.
# Wine's PowerShell is a stub that answers every command with exit 0, so the installer would read "the app is running"
# and give up (exit 2); both NSIS steps run with PowerShell turned off (WINEDLLOVERRIDES), so they fall back to tasklist,
# as they do on a Windows without PowerShell. Under Wine, Chromium's GPU process fails inside its own sandbox and the app
# stops ("GPU process isn't usable"), so the app is started with Chromium's --no-sandbox --disable-gpu, which change
# Chromium's process sandbox and drawing only; the app's own code reads no command-line option.
# usage: run.sh <"MX Bikes Mod Manager-Setup-1.0.0.exe"> <scratch folder>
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
xvfb-run -a -s "-screen 0 1280x800x24" bash -c 'WINEDLLOVERRIDES=powershell.exe=d timeout 300 wine "$0/setup.exe" /S > install.out 2>&1; echo "exit $?" >> install.out; wineserver -w' "$2"
snap 1
APP=$(find wpfx/drive_c -name "MX Bikes Mod Manager.exe" | head -1); echo "$APP" > app-path.txt
xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(strace -f -tt -e trace=network,openat,unlinkat,renameat2,mkdirat -o strace-app.log timeout 60 wine "$0" --no-sandbox --disable-gpu > app.out 2>&1; echo "exit $?" >> app.out) & sleep 40; import -window root shot.png; xdotool search --name "." getwindowname %@ > windows.txt 2>&1; wineserver -k; wait' "$APP"
snap 2
UN=$(find wpfx/drive_c -name "Uninstall MX Bikes Mod Manager.exe" | head -1); echo "$UN" > uninstall-path.txt
xvfb-run -a -s "-screen 0 1280x800x24" bash -c 'WINEDLLOVERRIDES=powershell.exe=d timeout 300 wine "$0" /S > uninstall.out 2>&1; echo "exit $?" >> uninstall.out; wineserver -w' "$UN"
snap 3
IN
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" -- bash "$S/in/inside.sh" "$S/run" "$S/in"
R="$S/run"
f() { comm -13 "$R/files-$1.txt" "$R/files-$2.txt" | sed 's|^wpfx/drive_c/||' | grep -vE '^windows/(Temp|Installer)/|AppData/Local/Temp/' || true; }
reg() { for h in user system; do echo "## $h.reg: lines added"; diff "$R/$h-$1.reg" "$R/$h-$2.reg" | grep '^>' | grep -vE '^> #time|^> \[.*\] [0-9]+$' || true; done; }
{ echo "# installer (/S)"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/install.out"; echo "# app: $(cat "$R/app-path.txt")"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/app.out" | head -60; echo; echo "# windows open at 40 s"; cat "$R/windows.txt"; echo "# uninstaller (/S): $(cat "$R/uninstall-path.txt")"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/uninstall.out"; } > "$OUT/log.txt"
{ echo "# files the installer wrote (drive C:, temporary files left out)"; f 0 1 | sed -E 's|^(.*/locales/)[^/]+$|\1*.pak|' | uniq -c; } > "$OUT/install-files.txt"
reg 0 1 > "$OUT/install-registry.txt"
{ echo "# files the app wrote while it ran (drive C:, temporary files left out)"; f 1 2; } > "$OUT/app-files.txt"
reg 1 2 > "$OUT/app-registry.txt"
{ echo "# the app's network calls (strace: socket, connect, sendto, bind), local (AF_UNIX) sockets left out"; grep -E 'connect\(|sendto\(|bind\(|socket\(AF_INET' "$R/strace-app.log" | grep -v 'AF_UNIX' | sed -E 's/^[0-9]+ +[0-9:.]+ //' | sort | uniq -c | sort -rn || true; } > "$OUT/network.txt"
{ echo "# files still there after uninstalling that weren't there before installing (drive C:, temporary files left out)"; f 0 3; echo; reg 0 3 | sed 's/^## /## after uninstalling, /'; } > "$OUT/after-uninstall.txt"
cp "$R/shot.png" "$OUT/shot.png"
