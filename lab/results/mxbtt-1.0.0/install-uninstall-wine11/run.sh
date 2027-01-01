#!/bin/bash
# MXBTT's installer (MXBTT_Plugin_Setup.exe, Inno Setup 6.7) under Wine 11.23 (not Windows; lab/plugin-test-host/setup.sh
# pins it), in the bubblewrap sandbox (lab/sandbox.sh: no network, nothing of the session visible), in a fresh Wine prefix:
# installs silently (/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP-, with its log) into a made-up game folder that holds only
# an empty mxbikes.exe and a plugins folder, then runs its uninstaller silently, and keeps what each step left on drive C:
# and in the registry. The installed plugins folder is copied to <scratch folder>/installed, for
# lab/evidence/mxbtt-1.0.0/run.sh and the ride (innoextract 1.9 can't read Inno Setup 6.7 installers).
# usage: run.sh <MXBTT_Plugin_Setup.exe> <new scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="${LAB:-$(cd "$OUT/../../.." && pwd)}"
EXE="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; mkdir "$2"; S="$(cd "$2" && pwd)"
mkdir "$S/run" "$S/in"; cp "$EXE" "$S/in/setup.exe"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="
wineboot -i > boot.out 2>&1; wineserver -w
G="wpfx/drive_c/MX Bikes"; mkdir -p "$G/plugins"; : > "$G/mxbikes.exe"
snap() { find wpfx/drive_c -type f | sort > "files-$1.txt"; cp wpfx/user.reg "user-$1.reg"; cp wpfx/system.reg "system-$1.reg"; }
snap 0
xvfb-run -a -s "-screen 0 1280x800x24" bash -c 'strace -f -e trace=network,execve -o strace-install.log timeout 120 wine "$0/setup.exe" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP- "/DIR=C:\\MX Bikes" /LOG=C:\\setup-log.txt > install.out 2>&1; echo "exit $?" >> install.out; timeout 20 wineserver -w' "$2"
snap 1
DLO=$(find wpfx/drive_c -iname mxbtt.dlo | head -1); cp -a "$(dirname "$DLO")" installed
UN=$(find wpfx/drive_c -iname unins000.exe | head -1); echo "$UN" > uninstall-path.txt
xvfb-run -a -s "-screen 0 1280x800x24" bash -c 'timeout 60 wine "$0" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART > uninstall.out 2>&1; echo "exit $?" >> uninstall.out; sleep 5; wineserver -k' "$UN"
snap 2
IN
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" -- bash "$S/in/inside.sh" "$S/run" "$S/in"
R="$S/run"
"$LAB/copy-out-check.sh" "$R" '*.out' '*.txt' '*.log' '*.reg' wpfx/drive_c/setup-log.txt installed
f() { comm -13 "$R/files-$1.txt" "$R/files-$2.txt" | sed 's|^wpfx/drive_c/||' | grep -vE '^windows/(Temp|Installer)/|AppData/Local/Temp/' || true; }
reg() { for h in user system; do echo "## $h.reg: lines added"; diff "$R/$h-$1.reg" "$R/$h-$2.reg" | grep '^>' | grep -vE '^> #time|^> \[.*\] [0-9]+$' || true; done; }
{ echo "# files the installer wrote (drive C:, temporary files left out)"; f 0 1; echo; echo "# SHA-256 of the installed files"; (cd "$R/installed" && find . -type f | sort | xargs -d '\n' sha256sum); } > "$OUT/install-files.txt"
reg 0 1 > "$OUT/install-registry.txt"
{ echo "# exit codes: installer, uninstaller"; tail -n 1 "$R/install.out"; tail -n 1 "$R/uninstall.out"; echo "# programs the installer started"; grep -oE 'execve\("[^"]+"' "$R/strace-install.log" | sort | uniq -c;
  echo "# its internet connections (strace), count"; grep -cE 'connect\(.*AF_INET' "$R/strace-install.log" || true; } > "$OUT/log.txt"
{ echo "# files still there after uninstalling that weren't there before installing (drive C:, temporary files left out)"; f 0 2; echo; reg 0 2 | sed 's/^## /## after uninstalling, /'; } > "$OUT/after-uninstall.txt"
tr -d '\r' < "$R/wpfx/drive_c/setup-log.txt" > "$OUT/setup-log.txt"
cp -a "$R/installed" "$S/installed"
