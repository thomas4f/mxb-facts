#!/bin/bash
# usage: installer.sh <run folder> <Installer_SetupPilot_MX.exe>
# Rule 6 run-only check (its LICENCE.txt forbids modifying and decompiling, and names neither running it nor AI or automated
# tools): runs SetupPilot MX 8.4's installer once under Wine, offline, in the sandbox (lab/sandbox.sh), with a copy of the test
# host's Wine prefix in the run folder, to install (OK on each dialog), watched only from outside; nothing of it is read inside.
# The plugin files it installs are copied to installed/ for the one ride in the real game (lab/real-game/).
# The prefix holds a stand-in game folder where the installer looks first ("C:\Program Files (x86)\Steam\steamapps\common\MX
# Bikes", an empty mxbikes.exe; no game file) with the files of MXB Garage, another tool by the same author that the installer
# offers to remove (plugins\mxb_garage.dlo, .dli, mxb_garage_data\, a parked xinput64.dli.off), MXB Garage's folder in
# Documents and its page on the desktop: each a few bytes of marker text. Before and after each run, every file in the
# game folder, Documents\PiBoSo and the desktop is listed with its SHA-256 (files-*.txt); a screenshot is taken before
# each key press, once the installer's dialog is on screen. Copy nothing out of the run folder if it is a symbolic link (lab/copy-out-check.sh).
set -euo pipefail
D=$(mkdir -p "$1" && cd "$1" && pwd); EXE=$(cd "$(dirname "$2")" && pwd)/$(basename "$2")
H="$(cd "$(dirname "$0")/../../plugin-test-host" && pwd)"
rm -rf "$D/pfx"; cp -a "$H/build/wpfx" "$D/pfx"; cp "$EXE" "$D/Installer_SetupPilot_MX.exe"
C="$D/pfx/drive_c"; G="$C/Program Files (x86)/Steam/steamapps/common/MX Bikes"; U="$C/users/root"
mkdir -p "$G/plugins/mxb_garage_data" "$U/Documents/PiBoSo/MX Bikes/mxb_garage" "$U/Desktop"
: > "$G/mxbikes.exe"
echo marker > "$G/plugins/mxb_garage.dlo"; echo marker > "$G/plugins/mxb_garage.dli"
echo marker > "$G/plugins/mxb_garage_data/font.fnt"; echo "parked game controller plugin" > "$G/plugins/xinput64.dli.off"
echo "date;moto" > "$U/Documents/PiBoSo/MX Bikes/mxb_garage/historique.csv"
echo marker > "$U/Desktop/MXB Garage - Analyseur.html"
list() { (cd "$C" && find "Program Files (x86)/Steam" "users/root/Documents/PiBoSo" "users/root/Desktop" -type f -print0 | sort -z | xargs -0 sha256sum) > "$D/files-$1.txt"; }
list before
# run <case> <keys...>: starts the installer and, each time its dialog is on screen, takes a screenshot and presses the next key in it.
run() {
  local c=$1; shift
  timeout 240 "$H/../sandbox.sh" --rw "$D" --env WINEPREFIX="$D/pfx" -- bash -c '
    D=$1; c=$2; shift 2
    xvfb-run -a -s "-screen 0 1280x720x24" bash -c "
      strace -f -qq -o \"$D/strace-$c.log\" -e trace=socket,connect,openat,unlinkat,renameat,renameat2,execve wine \"$D/Installer_SetupPilot_MX.exe\" > \"$D/wine-$c.log\" 2>&1 &
      i=0; for k in $*; do i=\$((i+1))
        for t in \$(seq 60); do w=\$(xdotool search --onlyvisible --name \"SetupPilot MX - Installation\" | head -1); [ -n \"\$w\" ] && break; sleep 1; done
        sleep 2; import -window root \"$D/$c-\$i.png\"; xdotool windowfocus \$w key \$k; sleep 3; done
      sleep 3; import -window root \"$D/$c-end.png\"; wineserver -k || true"' _ "$D" "$c" "$@"
}
run install Return Return Return
list installed
mkdir -p "$D/installed" && cp -a "$G/plugins/." "$D/installed/"
rm -rf "$D/pfx" "$D/Installer_SetupPilot_MX.exe"
for s in installed uninstalled; do echo "== before -> $s"; diff "$D/files-before.txt" "$D/files-$s.txt" || true; done > "$D/files.diff"
grep -hE 'AF_INET' "$D"/strace-*.log > "$D/network.txt" || true
gzip -f "$D"/strace-*.log
