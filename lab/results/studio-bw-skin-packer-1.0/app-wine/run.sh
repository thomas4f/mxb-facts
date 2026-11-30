#!/bin/bash
# Starts Studio BW Skin Packer 1.0 once under Wine 9 (not Windows), in the bubblewrap sandbox (lab/sandbox.sh: no network,
# nothing of the session visible), with nothing clicked, under strace (network, file and process calls). A screenshot and
# the list of its files are taken at 60 s, then it is asked to close the way the window's close button does
# (`wine taskkill` without /f, a WM_CLOSE), and what it left is kept. It is a .NET Framework 4.8 Windows Forms program; the
# fresh Wine prefix gets Wine Mono 8.1.0 (the version Wine 9.0 asks for) installed first from its MSI, given as the third
# argument: https://dl.winehq.org/wine/wine-mono/8.1.0/wine-mono-8.1.0-x86.msi, SHA-256
# 0ed3ec533aef79b2f312155931cf7b1080009ac0c5b4c2bcfeb678ac948e0810 (checked below).
# usage: run.sh <StudioBW-SkinPacker.zip> <scratch folder> <wine-mono-8.1.0-x86.msi>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="$(cd "$OUT/../../.." && pwd)"
ZIP="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "$S/run" "$S/in" && mkdir -p "$S/run" "$S/in" && unzip -o -q "$ZIP" -d "$S/in"
echo "0ed3ec533aef79b2f312155931cf7b1080009ac0c5b4c2bcfeb678ac948e0810  $3" | sha256sum -c --quiet && cp "$3" "$S/in/wine-mono.msi"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all
wineboot -i > boot.out 2>&1; wineserver -w
wine msiexec /i "$2/wine-mono.msi" /qn > mono.out 2>&1; wineserver -w
mkdir -p app && cp "$2/StudioBW-SkinPacker.exe" "$2/License.txt" app/
find wpfx/drive_c -type f | sort > files-0.txt; cp wpfx/user.reg user-0.reg; cp wpfx/system.reg system-0.reg
touch start.stamp
xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(strace -f -tt -e trace=network,openat,unlinkat,renameat2,mkdirat,execve -o strace-app.log timeout 180 wine app/StudioBW-SkinPacker.exe > app.out 2>&1; echo "exit $?" >> app.out) & sleep 60; import -window root shot.png; xdotool search --name "." getwindowname %@ > windows.txt 2>&1; ls -la app > app-folder-open.txt; wine taskkill /im StudioBW-SkinPacker.exe > close.out 2>&1; wait; wineserver -w'
ls -la app > app-folder-closed.txt
find wpfx/drive_c -type f -newer start.stamp | sort > files-1.txt; cp wpfx/user.reg user-1.reg; cp wpfx/system.reg system-1.reg
IN
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" -- bash "$S/in/inside.sh" "$S/run" "$S/in"
R="$S/run"
{ echo "# app (nothing clicked; asked to close at 60 s)"; grep -vE '^[0-9a-f]{4}:(fixme|warn|err)' "$R/app.out"; echo; echo "# windows open at 60 s"; cat "$R/windows.txt"; echo "# close (wine taskkill, no /f)"; cat "$R/close.out"; } > "$OUT/log.txt"
{ echo "# the program's folder while it ran (60 s)"; sed -E 's/^.* [0-9]{2}:[0-9]{2} //' "$R/app-folder-open.txt" | grep -vE '^\.\.?$|^total'; echo "# the program's folder after it closed"; sed -E 's/^.* [0-9]{2}:[0-9]{2} //' "$R/app-folder-closed.txt" | grep -vE '^\.\.?$|^total'; } > "$OUT/app-folder.txt"
{ echo "# files it wrote outside its folder (drive C:, Wine's own and Wine Mono's files left out)"; sed 's|^wpfx/drive_c/||' "$R/files-1.txt" | grep -vE '^windows/|^ProgramData/|AppData/Local/Temp/|^users/[^/]+/Temp/|^app/' || true; } > "$OUT/files.txt"
{ for h in user system; do echo "# $h.reg: lines added while it ran"; diff "$R/$h-0.reg" "$R/$h-1.reg" | grep '^>' | grep -vE '^> #time|^> \[.*\] [0-9]+$' || true; done; } > "$OUT/registry.txt"
{ echo "# the app's network calls (strace: socket, connect, sendto, bind), Wine's own local sockets left out"; grep -E 'connect\(|sendto\(|bind\(|socket\(AF_INET' "$R/strace-app.log" | grep -v 'AF_UNIX' | sed -E 's/^[0-9]+ +[0-9:.]+ //' | sort | uniq -c | sort -rn || true; } > "$OUT/network.txt"
{ echo "# programs started (strace execve), Wine's own left out"; grep -E 'execve\(' "$R/strace-app.log" | grep -vE 'ENOENT' | grep -oE 'execve\("[^"]+"' | sort | uniq -c || true; } > "$OUT/processes.txt"
cp "$R/shot.png" "$OUT/shot.png"
