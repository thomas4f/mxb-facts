#!/bin/bash
# MX Launch 1.1's installer, MX_Launch_1.1_Setup.exe, started once with nothing clicked, under Wine 11.23 (the test host's,
# lab/plugin-test-host/setup.sh, not Windows) in the bubblewrap sandbox (lab/sandbox.sh: no network, nothing of the session
# visible), in a fresh Wine prefix with the Wine Mono the test host pinned (it is a .NET Framework program). There is no game
# and no rider profile in the prefix, so this shows what Setup does before you click anything: it runs for 60 s under strace
# (network and file calls), with a screenshot and the window titles at 45 s, and keeps what it wrote on drive C: and in the
# registry. The installer's own install step (Install MX Launch) isn't clicked: what it does comes from its code
# (lab/evidence/mx-launch-1.1/install.txt).
# usage: run.sh <1797570775-mx-launch-1.1.zip> <scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="$(cd "$OUT/../../.." && pwd)"
ZIP="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "$S/run" "$S/in" && mkdir -p "$S/run" "$S/in" && unzip -q -o "$ZIP" -d "$S/in/zip"
cp "$S/in/zip/MX Launch 1.1/MX_Launch_1.1_Setup.exe" "$S/in/setup.exe"
cp "$LAB/plugin-test-host/build/wine"/wine-mono-*.msi "$S/in/wine-mono.msi"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all WINEDLLOVERRIDES=mshtml=
wineboot -i > boot.out 2>&1; wineserver -w
wine msiexec /i "$2/wine-mono.msi" /qn > mono.out 2>&1; wineserver -w
snap() { find wpfx/drive_c -type f | sort > "files-$1.txt"; cp wpfx/user.reg "user-$1.reg"; cp wpfx/system.reg "system-$1.reg"; }
snap 0
xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(strace -f -tt -e trace=network,openat,unlinkat,renameat2,mkdirat -o strace-app.log timeout 60 wine "$0/setup.exe" > app.out 2>&1; echo "exit $?" >> app.out) & sleep 45; import -window root shot.png; xdotool search --name "." getwindowname %@ > windows.txt 2>&1; sleep 20; wineserver -k; wait' "$2"
snap 1
IN
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" -- bash "$S/in/inside.sh" "$S/run" "$S/in"
R="$S/run"
f() { comm -13 "$R/files-$1.txt" "$R/files-$2.txt" | sed 's|^wpfx/drive_c/||' | grep -vE '^windows/(Temp|Installer)/|AppData/Local/Temp/' || true; }
reg() { for h in user system; do echo "## $h.reg: lines added"; diff "$R/$h-$1.reg" "$R/$h-$2.reg" | grep '^>' | grep -vE '^> #time|^> \[.*\] [0-9]+$' || true; done; }
{ echo "# setup.exe, started with nothing clicked"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/app.out"; echo; echo "# windows open at 45 s"; cat "$R/windows.txt"; } > "$OUT/log.txt"
{ echo "# files Setup wrote while it ran (drive C:, temporary files left out)"; f 0 1; } > "$OUT/files.txt"
reg 0 1 > "$OUT/registry.txt"
{ echo "# Setup's network calls (strace: socket, connect, sendto, bind), local (AF_UNIX) sockets left out"; grep -E 'connect\(|sendto\(|bind\(|socket\(AF_INET' "$R/strace-app.log" | grep -v 'AF_UNIX' | sed -E 's/^[0-9]+ +[0-9:.]+ //' | sort | uniq -c | sort -rn || true; } > "$OUT/network.txt"
cp "$R/shot.png" "$OUT/shot.png"
