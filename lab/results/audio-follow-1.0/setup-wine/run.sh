#!/bin/bash
# Audio Follow 1.0's MXB-AudioFollow-Setup.exe, run under Wine 11.23 (the test host's, lab/plugin-test-host/setup.sh, not Windows)
# in the bubblewrap sandbox (lab/sandbox.sh: no network, nothing of the session visible), against a copy of the MX Bikes demo's
# mxbikes.exe, soft_oal.dll and plugins folder (lab/real-game downloads the demo; no game file is kept here). Five runs in a row in
# one prefix, each picking mxbikes.exe in Setup's file window and answering Yes:
#   1-install         on the demo's own files
#   2-restore         again: Setup puts the kept file back
#   3-install-edited  after the demo's soft_oal.dll was edited by hand (one byte added): does the kept copy hold the edited file?
#   4-changed         after the soft_oal.dll now in use was edited by hand (as a game update would): does Setup overwrite it?
#   5-restore-edited  after Setup's own soft_oal.dll was put back by hand: does it restore the edited file?
# After each run the SHA-256 of every file in the game folder is written down, with a screenshot of each window.
# usage: run.sh <MXB-AudioFollow-Setup.exe> <the demo's unpacked folder> <scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="$(cd "$OUT/../../.." && pwd)"
EXE="$(realpath "$1")"; GAME="$(realpath "$2")"; rm -rf "$3"; mkdir -p "$3"; R="$(cd "$3" && pwd)"
cp -a "$LAB/plugin-test-host/build/wpfx" "$R/wpfx"
G="$R/wpfx/drive_c/game"; mkdir -p "$G"; cp -r "$GAME/mxbikes.exe" "$GAME/soft_oal.dll" "$GAME/plugins" "$G/"; cp "$EXE" "$R/wpfx/drive_c/setup.exe"
cat > "$R/inside.sh" <<'IN'
set -u
cd "$1"; R=$PWD; export WINEPREFIX=$R/wpfx WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="
G=wpfx/drive_c/game
snap() { (cd $G; find . -type f | LC_ALL=C sort | xargs -d '\n' sha256sum) > "sha-$1.txt"; }
users() { find wpfx/drive_c -type f -not -path 'wpfx/drive_c/game/*' | sort; }
Xvfb :78 -screen 0 800x600x24 -nolisten tcp >/dev/null 2>&1 & export DISPLAY=:78; sleep 1
wine reg export HKCU\\Software 'C:\u0.reg' /y >/dev/null 2>&1; users > users-0.txt
snap 0-before
# There is no window manager, so a message box gets the keyboard only when told to.
front() { xdotool search --onlyvisible --name 'AudioFollow 1.0' windowfocus 2>/dev/null; sleep 0.5; }
go() { # one run of Setup: the file window, the question, the last message
  (cd wpfx/drive_c; strace -f -qq -e trace=socket,connect,sendto,bind,execve -o "$R/strace-$1.log" timeout 30 wine setup.exe >/dev/null 2>&1) &
  local p=$!; sleep 5; import -window root "shot_$1-a-pick.png"
  xdotool mousemove 200 219 click 1; sleep 0.5; xdotool type --delay 40 'C:\game\mxbikes.exe'; sleep 0.5; xdotool key Return; sleep 3; front; import -window root "shot_$1-b-ask.png"
  xdotool key Return; sleep 3; front; import -window root "shot_$1-c-done.png"
  xdotool key Return; wait $p; snap "$1"
}
go 1-install; cp $G/soft_oal.dll own.dll
go 2-restore
printf 'x' >> $G/soft_oal.dll; snap 3-edited-by-hand
go 3-install-edited
printf 'y' >> $G/soft_oal.dll; snap 4-edited-by-hand
go 4-changed
cp own.dll $G/soft_oal.dll
go 5-restore-edited
users > users-1.txt; wine reg export HKCU\\Software 'C:\u1.reg' /y >/dev/null 2>&1
wineserver -k; sleep 1
IN
timeout 400 "$LAB/sandbox.sh" --rw "$R" -- bash "$R/inside.sh" "$R" || true
"$LAB/copy-out-check.sh" "$R" "sha-*.txt" "strace-*.log" "shot_*.png" "users-*.txt"
rm -f "$OUT"/shot_*.png; cp "$R"/shot_*.png "$OUT/"
{ echo "# SHA-256 of every file in the game folder, before and after each run"; for s in 0-before 1-install 2-restore 3-edited-by-hand 3-install-edited 4-edited-by-hand 4-changed 5-restore-edited; do echo; echo "## $s"; cat "$R/sha-$s.txt"; done; } > "$OUT/files.txt"
{ echo "# files on drive C: outside the game folder, before and after all runs"; diff "$R/users-0.txt" "$R/users-1.txt" | grep '^[<>]' || true; echo "# HKCU\\Software, before and after all runs (RegEdit export)"; diff <(iconv -f utf-16 -t utf-8 "$R/wpfx/drive_c/u0.reg") <(iconv -f utf-16 -t utf-8 "$R/wpfx/drive_c/u1.reg") | tr -d '\r' || true; } > "$OUT/outside.txt"
{ echo "# internet sockets (AF_INET, AF_INET6) in the traces of the five runs"; grep -hE 'AF_INET6?' "$R"/strace-*.log || echo "none"; echo "# programs started by the runs"; grep -hoE 'execve\("[^"]*", \[[^]]*' "$R"/strace-*.log | sort | uniq -c; } > "$OUT/network.txt"
