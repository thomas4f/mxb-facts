#!/bin/bash
# Starts MX Bikes Server Configurator v0.9a once under Wine 9 (not Windows), in the bubblewrap sandbox (lab/sandbox.sh: no
# network, nothing of the session visible), in a fresh Wine prefix with Wine Mono 8.1.0 (it is a .NET Framework program; the
# MSI is the third argument: https://dl.winehq.org/wine/wine-mono/8.1.0/wine-mono-8.1.0-x86.msi, SHA-256
# 0ed3ec533aef79b2f312155931cf7b1080009ac0c5b4c2bcfeb678ac948e0810), from the unpacked release with nothing clicked, for up
# to 150 s, under strace (network and file calls), with a screenshot at 120 s, and keeps what it touched.
# usage: run.sh <MXBSC_0.9a.zip> <scratch folder> <wine-mono-8.1.0-x86.msi>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="$(cd "$OUT/../../.." && pwd)"
ZIP="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "$S/run" "$S/in" && mkdir -p "$S/run" "$S/in/app" && unzip -q -o "$ZIP" -d "$S/in/app"
echo "0ed3ec533aef79b2f312155931cf7b1080009ac0c5b4c2bcfeb678ac948e0810  $3" | sha256sum -c --quiet && cp "$3" "$S/in/wine-mono.msi"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all
wineboot -i > boot.out 2>&1; wineserver -w
wine msiexec /i "$2/wine-mono.msi" /qn > mono.out 2>&1; wineserver -w
cp -r "$2/app" app
find wpfx/drive_c -type f | sort > files-0.txt; cp wpfx/user.reg user-0.reg; cp wpfx/system.reg system-0.reg
find app -type f | sort > app-0.txt; touch start.stamp
xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(cd app && strace -f -tt -e trace=network,openat,unlinkat,renameat2,mkdirat -o ../strace-app.log timeout 150 wine "MX Bikes Server Configurator.exe" > ../app.out 2>&1 < /dev/null; echo "exit $?" >> ../app.out) & sleep 120; import -window root shot.png; xdotool search --name "." getwindowname %@ > windows.txt 2>&1; wineserver -k; wait'
find wpfx/drive_c -type f -newer start.stamp | sort > files-1.txt; cp wpfx/user.reg user-1.reg; cp wpfx/system.reg system-1.reg
find app -type f -newer start.stamp | sort > app-1.txt
IN
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" -- bash "$S/in/inside.sh" "$S/run" "$S/in"
R="$S/run"
{ echo "# app (nothing clicked, 150 s)"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/app.out" | head -40; echo; echo "# windows open at 120 s"; cat "$R/windows.txt"; } > "$OUT/log.txt"
{ echo "# files the app wrote while it ran: on drive C: (Wine's own temporary files left out), then in its own folder"; sed 's|^wpfx/drive_c/||' "$R/files-1.txt" | grep -vE '^windows/(Temp|Installer)/|AppData/Local/Temp/|^users/[^/]+/Temp/' || true; cat "$R/app-1.txt"; } > "$OUT/files.txt"
{ for h in user system; do echo "# $h.reg: lines added while it ran"; diff "$R/$h-0.reg" "$R/$h-1.reg" | grep '^>' | grep -vE '^> #time|^> \[.*\] [0-9]+$|DriverDateData' || true; done; } > "$OUT/registry.txt"
{ echo "# the app's network calls (strace: socket, connect, sendto, bind), local (AF_UNIX) sockets left out"; grep -E 'connect\(|sendto\(|bind\(|socket\(AF_INET' "$R/strace-app.log" | grep -v 'AF_UNIX' | sed -E 's/^[0-9]+ +[0-9:.]+ //' | sort | uniq -c | sort -rn || true; } > "$OUT/network.txt"
cp "$R/shot.png" "$OUT/shot.png"
