#!/bin/bash
# Starts MX Bikes Mods Cleaner 1.0.0.0 once under Wine 9 (not Windows), in the bubblewrap sandbox (lab/sandbox.sh: no network,
# nothing of the session visible), with nothing clicked, for 60 s, under strace (network and file calls), with a
# screenshot at 40 s, and keeps what it touched. The program is a PyInstaller one-file program (Python 3.11 and Qt
# unpack into a temporary folder at each start), so the fresh Wine prefix needs nothing of its own. Its default mods
# folder (Documents\Piboso\MX Bikes\mods) is made empty first, so it opens with that folder picked.
# It is started through Wine's "start /unix" with no standard input or output of its own: a windowed PyInstaller program
# with Python 3.11 or newer that inherits a redirected output stops at start under Wine 9 with "Failed to start embedded
# python interpreter: can't initialize sys standard streams", which a player starting it from Explorer never sees.
# Started that way, Python starts and the program's main.py stops at its Qt import: "DLL load failed while importing
# QtCore: Module not found" (shot.png): Wine 9 lacks what Qt 6.10's libraries need.
# usage: run.sh <MXBModsCleaner.zip> <scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="$(cd "$OUT/../../.." && pwd)"
ZIP="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "$S/run" "$S/in" && mkdir -p "$S/run" "$S/in" && unzip -o -q "$ZIP" -d "$S/in"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all
wineboot -i > boot.out 2>&1; wineserver -w
mkdir -p app && cp "$2/MXBModsCleaner.exe" app/; mkdir -p "wpfx/drive_c/users/$(ls wpfx/drive_c/users | grep -vx Public | head -1)/Documents/Piboso/MX Bikes/mods"
find wpfx/drive_c -type f | sort > files-0.txt; cp wpfx/user.reg user-0.reg; cp wpfx/system.reg system-0.reg
touch start.stamp
xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(strace -f -tt -e trace=network,openat,unlinkat,renameat2,mkdirat -o strace-app.log timeout 60 wine start /wait /unix app/MXBModsCleaner.exe > app.out 2>&1 < /dev/null; echo "exit $?" >> app.out) & sleep 40; import -window root shot.png; xdotool search --name "." getwindowname %@ > windows.txt 2>&1; wineserver -k; wait'
find wpfx/drive_c -type f -newer start.stamp | sort > files-1.txt; cp wpfx/user.reg user-1.reg; cp wpfx/system.reg system-1.reg
IN
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" -- bash "$S/in/inside.sh" "$S/run" "$S/in"
R="$S/run"
{ echo "# app (nothing clicked, 60 s)"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/app.out"; echo; echo "# windows open at 40 s"; cat "$R/windows.txt"; } > "$OUT/log.txt"
{ echo "# files the app wrote while it ran (drive C:, Wine's own temporary files left out)"; sed 's|^wpfx/drive_c/||' "$R/files-1.txt" | grep -vE '^windows/(Temp|Installer)/|AppData/Local/Temp/|^users/[^/]+/Temp/' || true; } > "$OUT/files.txt"
{ for h in user system; do echo "# $h.reg: lines added while it ran"; diff "$R/$h-0.reg" "$R/$h-1.reg" | grep '^>' | grep -vE '^> #time|^> \[.*\] [0-9]+$' || true; done; } > "$OUT/registry.txt"
{ echo "# the app's network calls (strace: socket, connect, sendto, bind), Wine's own local sockets left out"; grep -E 'connect\(|sendto\(|bind\(|socket\(AF_INET' "$R/strace-app.log" | grep -v 'AF_UNIX' | sed -E 's/^[0-9]+ +[0-9:.]+ //' | sort | uniq -c | sort -rn || true; } > "$OUT/network.txt"
cp "$R/shot.png" "$OUT/shot.png"
