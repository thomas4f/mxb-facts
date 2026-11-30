#!/bin/bash
# Starts the MaxTM Viewer 2.7 once under Wine 9 (not Windows), in the bubblewrap sandbox (lab/sandbox.sh: no network,
# nothing of the session visible), from the release's MaxTM_Viewer-v2.7 folder, with the release's MX Bikes sample run
# (SampleTelemetryData/MXB/...maxtm.data.bin) named on its command line, with nothing clicked, for up to 150 s, under
# strace (network and file calls), with a screenshot at 120 s, and keeps what it touched and the settings file it wrote.
# usage: run.sh <MaxTM-v2.7.zip> <scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="$(cd "$OUT/../../.." && pwd)"
ZIP="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "$S/run" "$S/in" && mkdir -p "$S/run" "$S/in" && unzip -q -o "$ZIP" -d "$S/in"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all
wineboot -i > boot.out 2>&1; wineserver -w
cp -r "$2/MaxTM-v2.7" app
find wpfx/drive_c -type f | sort > files-0.txt; cp wpfx/user.reg user-0.reg; cp wpfx/system.reg system-0.reg
find app -type f | sort > app-0.txt
touch start.stamp
xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(cd app/MaxTM_Viewer-v2.7 && strace -f -tt -e trace=network,openat,unlinkat,renameat2,mkdirat -o ../../strace-app.log timeout 150 wine MaxTM_Viewer.exe "..\\SampleTelemetryData\\MXB\\2017-06-19_22-18-03_practice-practice_short.maxtm.data.bin" > ../../app.out 2>&1 < /dev/null; echo "exit $?" >> ../../app.out) & sleep 120; import -window root shot.png; xdotool search --name "." getwindowname %@ > windows.txt 2>&1; wineserver -k; wait'
find wpfx/drive_c -type f -newer start.stamp | sort > files-1.txt; cp wpfx/user.reg user-1.reg; cp wpfx/system.reg system-1.reg
find app -type f -newer start.stamp | sort > app-1.txt; find app -type f | sort > app-2.txt
IN
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" -- bash "$S/in/inside.sh" "$S/run" "$S/in"
R="$S/run"
{ echo "# viewer (nothing clicked, 150 s)"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/app.out"; echo; echo "# windows open at 120 s"; cat "$R/windows.txt"; } > "$OUT/log.txt"
{ echo "# files the viewer wrote or changed while it ran: on drive C: (Wine's own temporary files left out), then in the release folder"
  sed 's|^wpfx/drive_c/||' "$R/files-1.txt" | grep -vE '^windows/(Temp|Installer)/|AppData/Local/Temp/|^users/[^/]+/Temp/' || true
  cat "$R/app-1.txt"; echo "# files deleted from the release folder"; comm -23 "$R/app-0.txt" "$R/app-2.txt"; } > "$OUT/files.txt"
{ for h in user system; do echo "# $h.reg: lines added while it ran"; diff "$R/$h-0.reg" "$R/$h-1.reg" | grep '^>' | grep -vE '^> #time|^> \[.*\] [0-9]+$' || true; done; } > "$OUT/registry.txt"
{ echo "# the viewer's network calls (strace: socket, connect, sendto, bind), local (AF_UNIX) sockets left out"; grep -E 'connect\(|sendto\(|bind\(|socket\(AF_INET' "$R/strace-app.log" | grep -v 'AF_UNIX' | sed -E 's/^[0-9]+ +[0-9:.]+ //' | sort | uniq -c | sort -rn || true; } > "$OUT/network.txt"
cp "$R/shot.png" "$OUT/shot.png"
cp "$R/app/MaxTM_Viewer-v2.7/MaxTM_Viewer.ini" "$OUT/MaxTM_Viewer.ini"
