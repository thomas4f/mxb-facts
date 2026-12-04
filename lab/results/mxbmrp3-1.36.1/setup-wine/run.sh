#!/bin/bash
# MXBMRP3 1.36.1's Setup.exe under Wine 11.23 (not Windows; lab/plugin-test-host/setup.sh pins it), in the bubblewrap
# sandbox (lab/sandbox.sh: no network, nothing of the session visible), in a fresh Wine prefix: installs into a game
# folder made for the test (C:\MXBikes, with an empty plugins folder; no game in it), the way the project's own installer
# test drives Setup (packaging tests: /ELEVATED /S "/MXB=<plugins folder>", which skips Setup's pages and its rights
# check, since Wine has no elevation); then puts a stand-in for what an in-plugin update leaves
# (plugins\mxbmrp3_update_backup with a file in it) and a settings folder in Documents, as the plugin would; then runs the
# uninstaller it wrote, silently, keeping the settings (/UDATA=0). Each stage snapshots drive C: and the registry, and
# the logs list what each stage added and what is left after uninstalling.
# usage: run.sh <mxbmrp3-Setup.exe> <scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="${LAB:-$(cd "$OUT/../../.." && pwd)}"
EXE="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "$S/run" "$S/in" && mkdir -p "$S/run" "$S/in" && cp "$EXE" "$S/in/setup.exe"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="
wineboot -i > boot.out 2>&1; wineserver -w
mkdir -p wpfx/drive_c/MXBikes/plugins
snap() { find wpfx/drive_c -type f | sort > "files-$1.txt"; cp wpfx/user.reg "user-$1.reg"; cp wpfx/system.reg "system-$1.reg"; }
snap 0
xvfb-run -a strace -f -e trace=network,execve -o strace-install.log timeout 180 wine "$2/setup.exe" /ELEVATED /S '/MXB=C:\MXBikes\plugins' > install.out 2>&1; echo "exit $?" >> install.out
wineserver -w; snap 1
D=wpfx/drive_c/MXBikes/plugins/mxbmrp3_update_backup; mkdir -p "$D/mxbmrp3_data" && echo old > "$D/mxbmrp3.dlo" && echo old > "$D/mxbmrp3_data/old.txt"
U=$(ls -d wpfx/drive_c/users/*/Documents 2>/dev/null | grep -vE "/(Default|Public)/" | head -1); mkdir -p "$U/PiBoSo/MX Bikes/mxbmrp3" && echo "[General]" > "$U/PiBoSo/MX Bikes/mxbmrp3/mxbmrp3_settings.ini"
snap 2
xvfb-run -a timeout 180 wine 'C:\MXBikes\plugins\mxbmrp3_uninstall.exe' /ELEVATED /S '/UMXB=C:\MXBikes\plugins' /UDATA=0 > uninstall.out 2>&1; echo "exit $?" >> uninstall.out
sleep 10; wineserver -w; snap 3
IN
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" -- bash "$S/in/inside.sh" "$S/run" "$S/in"
R="$S/run"
f() { comm -13 "$R/files-$1.txt" "$R/files-$2.txt" | sed 's|^wpfx/drive_c/||' | grep -vE '^windows/(Temp|Installer)/|AppData/Local/Temp/' || true; }
gone() { comm -23 "$R/files-$1.txt" "$R/files-$2.txt" | sed 's|^wpfx/drive_c/||' | grep -vE '^windows/(Temp|Installer)/|AppData/Local/Temp/' || true; }
reg() { for h in user system; do echo "## $h.reg: lines added"; diff "$R/$h-$1.reg" "$R/$h-$2.reg" | grep '^>' | grep -vE '^> #time|^> \[.*\] [0-9]+$' || true; done; }
{ echo "# install: $(tail -1 "$R/install.out"), uninstall: $(tail -1 "$R/uninstall.out")"; echo "# programs started"; grep -oE 'execve\("[^"]+"' "$R/strace-install.log" | sort | uniq -c;
  echo "# installer network calls (local AF_UNIX left out)"; grep -E 'connect\(|sendto\(|socket\(AF_INET' "$R/strace-install.log" | sed -E 's/^[0-9]+ +//' | sort | uniq -c || true; } > "$OUT/log.txt"
{ echo "# files Setup wrote (drive C:, temporary files left out), by folder"; f 0 1 | sed -E 's|/[^/]+$|/|' | sort | uniq -c; echo; echo "# outside MXBikes\\plugins"; f 0 1 | grep -v '^MXBikes/plugins/' || echo none; } > "$OUT/install-files.txt"
reg 0 1 > "$OUT/install-registry.txt"
{ echo "# what the uninstaller removed of the files present before it ran, by folder"; gone 2 3 | sed -E 's|/[^/]+$|/|' | sort | uniq -c; echo; echo "# files left after uninstalling that weren't there before installing (drive C:, temporary files left out)"; f 0 3; echo; reg 0 3 | sed 's/^## /## after uninstalling, /'; } > "$OUT/after-uninstall.txt"
true
