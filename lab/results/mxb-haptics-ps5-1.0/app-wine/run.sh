#!/bin/bash
# Runs MXB_Haptics_PS5 1.0 (mxb_dualsense.exe) under Wine 9 (not Windows), in the bubblewrap sandbox (lab/sandbox.sh: no
# network, nothing of the session visible), with no controller connected, and keeps what it touched:
# 1. its window, with nothing clicked, for up to 240 s under strace (network and file calls), screenshot at 200 s. It is
#    started through Wine's "start /unix" with no standard input or output of its own: a windowed PyInstaller program with
#    Python 3.11 or newer that inherits a redirected output stops at start under Wine 9 ("can't initialize sys standard
#    streams"), which a player starting it from Explorer never sees.
# 2. its "--setup <folder>" (the same write_proxy_ini as the Setup tab's "Set up telemetry" button), answered y, twice on a
#    stand-in game folder C:\mxb whose proxy_udp.ini reads "original"; between the two, that file is changed to "edited by
#    another tool", to show which versions are kept. No game file is used.
# usage: run.sh <mxb_dualsense.exe> <scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="$(cd "$OUT/../../.." && pwd)"
EXE="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "$S/run" "$S/in" && mkdir -p "$S/run" "$S/in" && cp "$EXE" "$S/in/mxb_dualsense.exe"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all
wineboot -i > boot.out 2>&1; wineserver -w
mkdir -p app && cp "$2/mxb_dualsense.exe" app/
find wpfx/drive_c -type f | sort > files-0.txt; cp wpfx/user.reg user-0.reg; cp wpfx/system.reg system-0.reg
touch start.stamp
xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(strace -f -tt -e trace=network,openat,unlinkat,renameat2,mkdirat -o strace-app.log timeout 240 wine start /wait /unix app/mxb_dualsense.exe > app.out 2>&1 < /dev/null; echo "exit $?" >> app.out) & sleep 200; import -window root shot.png; xdotool search --name "." getwindowname %@ > windows.txt 2>&1; ls -la app > app-folder.txt; for f in app/*.txt app/*.ini; do [ -f "$f" ] && { echo "== $f"; cat "$f"; }; done > app-files.txt; wineserver -k; wait'
find wpfx/drive_c -type f -newer start.stamp | sort > files-1.txt; cp wpfx/user.reg user-1.reg; cp wpfx/system.reg system-1.reg
mkdir -p wpfx/drive_c/mxb && printf 'original\n' > wpfx/drive_c/mxb/proxy_udp.ini
show() { for f in wpfx/drive_c/mxb/*; do echo "== ${f##*/}"; cat "$f"; done; }
{ echo "# before"; show
  xvfb-run -a bash -c 'printf "y\n" | timeout 120 wine app/mxb_dualsense.exe --setup "C:\\mxb" 2>&1 | grep -v fixme; wineserver -w'
  echo "# after the first --setup"; show
  printf 'edited by another tool\n' > wpfx/drive_c/mxb/proxy_udp.ini; echo "# proxy_udp.ini changed by hand"; show
  xvfb-run -a bash -c 'printf "y\n" | timeout 120 wine app/mxb_dualsense.exe --setup "C:\\mxb" 2>&1 | grep -v fixme; wineserver -w'
  echo "# after the second --setup"; show; } > setup.out 2>&1
IN
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" -- bash "$S/in/inside.sh" "$S/run" "$S/in"
R="$S/run"
{ echo "# app (nothing clicked, 240 s)"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/app.out"; echo; echo "# windows open at 200 s"; cat "$R/windows.txt"; } > "$OUT/log.txt"
{ echo "# files the app wrote while it ran (drive C:, Wine's own temporary files left out)"; sed 's|^wpfx/drive_c/||' "$R/files-1.txt" | grep -vE '^windows/(Temp|Installer)/|AppData/Local/Temp/|^users/[^/]+/Temp/' || true; } > "$OUT/files.txt"
{ for h in user system; do echo "# $h.reg: lines added while it ran"; diff "$R/$h-0.reg" "$R/$h-1.reg" | grep '^>' | grep -vE '^> #time|^> \[.*\] [0-9]+$' || true; done; } > "$OUT/registry.txt"
{ echo "# the app's network calls (strace: socket, connect, sendto, bind), Wine's own local sockets left out"; grep -E 'connect\(|sendto\(|bind\(|socket\(AF_INET' "$R/strace-app.log" | grep -v 'AF_UNIX' | sed -E 's/^[0-9]+ +[0-9:.]+ //' | sort | uniq -c | sort -rn || true; } > "$OUT/network.txt"
cp "$R/shot.png" "$OUT/shot.png"
{ echo "# the program's folder at 200 s"; sed -E 's/^.* [0-9]{2}:[0-9]{2} //' "$R/app-folder.txt" | grep -vE '^\.\.?$|^total'; echo; echo "# the text files in it"; cat "$R/app-files.txt"; } > "$OUT/app-folder.txt"
cp "$R/setup.out" "$OUT/setup.txt"
