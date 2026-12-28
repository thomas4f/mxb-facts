#!/bin/bash
# MXBMRP3 1.39.0's mxbmrp3-Setup.msi, the release's only installer, under Wine 11.23 (not Windows;
# lab/plugin-test-host/setup.sh pins it), in the bubblewrap sandbox (lab/sandbox.sh: no network, nothing of the session
# visible), in a fresh Wine prefix: Wine's msiexec installs it silently (/qn, no pages, so the usage survey keeps
# Setup's default) into a game folder made for the test (C:\MXBikes, with an empty plugins folder; no game in it), named
# with the MXB_DIR property packaging/msi/README.md gives, the other two games switched off, with the feature lists its
# Games page sends then (packaging/msi/test_msi.ps1, case 10); then puts a stand-in for what an in-plugin update leaves
# (plugins\mxbmrp3_update_backup with files in it) and a settings folder in Documents, as the plugin would; then removes
# it silently (msiexec /x, which keeps the settings). Each stage snapshots drive C: and the registry, and the logs list
# what each stage added and what is left after uninstalling.
# usage: run.sh <mxbmrp3-Setup.msi> <new, empty scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="${LAB:-$(cd "$OUT/../../.." && pwd)}"
EXE="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
[ -z "$(ls -A "$S")" ] || { echo "$S isn't empty" >&2; exit 1; }
mkdir -p "$S/run" "$S/in" && cp "$EXE" "$S/in/setup.msi"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="
wineboot -i > boot.out 2>&1; wineserver -w
mkdir -p wpfx/drive_c/MXBikes/plugins
snap() { find wpfx/drive_c -type f | sort > "files-$1.txt"; cp wpfx/user.reg "user-$1.reg"; cp wpfx/system.reg "system-$1.reg"; }
snap 0
xvfb-run -a strace -f -e trace=network,execve -o strace-install.log timeout 120 wine msiexec /i "Z:$2/setup.msi" /qn /norestart /l*v 'C:\install.log' GPB_SEL=0 KRP_SEL=0 'MXB_DIR=C:\MXBikes\plugins\' PRIVACY_ASKED=1 ADDLOCAL=Common,NsisPartial,MXB REMOVE=GPB,KRP > install.out 2>&1; echo "exit $?" > install.exit
wineserver -w; snap 1; cp wpfx/drive_c/MXBikes/plugins/mxbmrp3_install.ini .
D=wpfx/drive_c/MXBikes/plugins/mxbmrp3_update_backup; mkdir -p "$D" && echo old > "$D/mxbmrp3.dlo" && echo old > "$D/mxbmrp3_data.pkz"
U=$(ls -d wpfx/drive_c/users/*/Documents 2>/dev/null | grep -vE "/(Default|Public)/" | head -1); mkdir -p "$U/PiBoSo/MX Bikes/mxbmrp3" && echo "[General]" > "$U/PiBoSo/MX Bikes/mxbmrp3/mxbmrp3_settings.ini"
snap 2
xvfb-run -a timeout 60 wine msiexec /x "Z:$2/setup.msi" /qn /norestart /l*v 'C:\uninstall.log' > uninstall.out 2>&1; echo "exit $?" > uninstall.exit
# Wine's msiexec can leave a process waiting after the uninstall has finished: 20 seconds, then the prefix is stopped.
timeout 20 wineserver -w || wineserver -k; sleep 2; snap 3
IN
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" -- bash "$S/in/inside.sh" "$S/run" "$S/in"
R="$S/run"
f() { comm -13 "$R/files-$1.txt" "$R/files-$2.txt" | sed 's|^wpfx/drive_c/||' | grep -vE '^windows/(Temp|Installer)/|AppData/Local/Temp/|^(un)?install.log$' || true; }
gone() { comm -23 "$R/files-$1.txt" "$R/files-$2.txt" | sed 's|^wpfx/drive_c/||' | grep -vE '^windows/(Temp|Installer)/|AppData/Local/Temp/|^(un)?install.log$' || true; }
reg() { for h in user system; do echo "## $h.reg: lines added"; diff "$R/$h-$1.reg" "$R/$h-$2.reg" | grep '^>' | grep -vE '^> #time|^> \[.*\] [0-9]+$' || true; done; }
{ echo "# install: $(cat "$R/install.exit"), uninstall: $(cat "$R/uninstall.exit"); the uninstall log ends: $(strings "$R/wpfx/drive_c/uninstall.log" | grep "Action ended.*INSTALL\." | tail -1 | tr -d "\r")"; echo "# programs started"; grep -oE 'execve\("[^"]+"' "$R/strace-install.log" | sort | uniq -c;
  echo "# installer network calls (local AF_UNIX left out)"; grep -E 'connect\(|sendto\(|socket\(AF_INET' "$R/strace-install.log" | grep -v AF_UNIX | sed -E 's/^[0-9]+ +//' | sort | uniq -c || true; } > "$OUT/log.txt"
{ echo "# mxbmrp3_install.ini, written by the install"; tr -d '\r' < "$R/mxbmrp3_install.ini"; echo "# the uninstall log on the update backup folder and the files to remove"; strings "$R/wpfx/drive_c/uninstall.log" | grep -E 'MXBBackupWipe|File: (Rfx|MXB)'; } >> "$OUT/log.txt"
{ echo "# files Setup wrote (drive C:, temporary files left out), by folder"; f 0 1 | sed -E 's|/[^/]+$|/|' | sort | uniq -c; echo; echo "# outside MXBikes\\plugins"; f 0 1 | grep -v '^MXBikes/plugins/' || echo none; } > "$OUT/install-files.txt"
reg 0 1 > "$OUT/install-registry.txt"
{ echo "# what the uninstaller removed of the files present before it ran, by folder"; gone 2 3 | sed -E 's|/[^/]+$|/|' | sort | uniq -c; echo; echo "# files left after uninstalling that weren't there before installing (drive C:, temporary files left out)"; f 0 3; echo; reg 0 3 | sed 's/^## /## after uninstalling, /'; } > "$OUT/after-uninstall.txt"
true
