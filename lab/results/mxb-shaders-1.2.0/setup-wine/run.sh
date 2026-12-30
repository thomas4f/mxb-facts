#!/bin/bash
# MXB Shaders 1.2.0's installer (mxb-shaders-1.2.0-setup.exe, inside the release zip) under Wine 11.23 (not Windows;
# lab/plugin-test-host/setup.sh pins it), in the bubblewrap sandbox (lab/sandbox.sh: no network, nothing of the session
# visible), in a fresh Wine prefix. The game folders are made for the test: C:\MXBikes (an empty mxbikes.exe, core.ini and
# plugins) and C:\MXBikes2, the same with an opengl32.dll of "another mod" (a line of text) in it. In order:
#   window      opened without a switch but the game's folder, looked at, closed without a click
#   install     --install into C:\MXBikes (the switches are the installer's own, in its text)
#   changed     a file of the example pack edited by hand, then --install again (changed.png is the screen after 30
#               seconds: the installer sends the old pack to the Recycle Bin, and Wine, which has none here, asks
#               whether to delete it instead; nobody answers, so the step is stopped after 90, exit 124; replace
#               and kart end the same way, with the pack still edited)
#   uninstall   --uninstall from C:\MXBikes
#   other       --install into C:\MXBikes2, which has another mod's opengl32.dll
#   replace     the same with --replace, the switch for the window's "Replace it"
#   restore     --uninstall from C:\MXBikes2
#   kart        --install into C:\Kart, a made folder with an empty kart.exe (Kart Racing Pro, whose plugin is new here)
#   unkart      --uninstall from C:\Kart
# After each, the files of drive C: are listed with their SHA-256; steps.txt says what each step added, changed and removed.
# usage: run.sh <mxb-shaders-1.2.0-setup.exe> <new, empty scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="${LAB:-$(cd "$OUT/../../.." && pwd)}"
EXE="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
[ -z "$(ls -A "$S")" ] || { echo "$S isn't empty" >&2; exit 1; }
mkdir -p "$S/run" "$S/in" && cp "$EXE" "$S/in/setup.exe"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; IN=$2; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml=" DISPLAY=:78
Xvfb :78 -screen 0 1280x720x24 -nolisten tcp >/dev/null 2>&1 & sleep 2
wineboot -i > boot.out 2>&1; wineserver -w
C=wpfx/drive_c
for g in MXBikes MXBikes2; do mkdir -p $C/$g/plugins; : > $C/$g/mxbikes.exe; : > $C/$g/core.ini; done
mkdir -p $C/Kart/plugins; : > $C/Kart/kart.exe; : > $C/Kart/core.ini
echo "another mod's opengl32.dll" > $C/MXBikes2/opengl32.dll
snap() { (cd $C; find . -type f ! -path './windows/*' ! -path '*/Temp/*' -print0 | sort -z | xargs -0 sha256sum) > "snap-$1.txt"; cp wpfx/user.reg "user-$1.reg"; cp wpfx/system.reg "system-$1.reg"; }
M='C:\mods'; mkdir -p $C/mods
run() { n=$1; shift; strace -f -qq -e trace=network,execve -o "strace-$n.log" timeout 90 wine "Z:$IN/setup.exe" "$@" > "$n.out" 2>&1; echo "$n exit $?" >> exits.txt; timeout 20 wineserver -w || wineserver -k; snap "$n"; }
snap start
strace -f -qq -e trace=network,execve -o strace-window.log wine "Z:$IN/setup.exe" --game 'C:\MXBikes' --mods "$M" > window.out 2>&1 & sleep 20
import -window root window.png; wineserver -k; sleep 3; echo "window closed without a click" >> exits.txt; snap window
run install --install --game 'C:\MXBikes' --mods "$M"
echo "// edited by hand" >> $C/mods/shaderpacks/mxb_example/mxb/world/world.glsl; snap edited
(sleep 30; import -window root changed.png) &
run changed --install --game 'C:\MXBikes' --mods "$M"
run uninstall --uninstall --game 'C:\MXBikes' --mods "$M"
run other --install --game 'C:\MXBikes2' --mods "$M"
run replace --install --replace --game 'C:\MXBikes2' --mods "$M"
run restore --uninstall --game 'C:\MXBikes2' --mods "$M"
run kart --install --game 'C:\Kart' --mods "$M"
run unkart --uninstall --game 'C:\Kart' --mods "$M"
wineserver -k; true
IN
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" -- bash "$S/in/inside.sh" "$S/run" "$S/in" || true
R="$S/run"; "$LAB/copy-out-check.sh" "$R" window.png changed.png exits.txt "snap-*.txt" "strace-*.log" "*.reg"
cp "$R/window.png" "$R/changed.png" "$OUT/"
{ cat "$R/exits.txt"; p=start
  for n in window install edited changed uninstall other replace restore kart unkart; do
    echo; echo "== $n (against $p; + added or changed, - removed or as it was)"
    diff "$R/snap-$p.txt" "$R/snap-$n.txt" | grep '^[<>]' | sed 's/^>/+/; s/^</-/' | sed -E 's/^([+-]) ([0-9a-f]{12})[0-9a-f]*/\1 \2/' | grep -vE 'AppData/Local/(Microsoft|Temp)' || echo "nothing"; p=$n; done; } > "$OUT/steps.txt"
{ echo "# registry lines added over all steps"; for h in user system; do echo "## $h.reg"; diff "$R/$h-start.reg" "$R/$h-unkart.reg" | grep '^>' | grep -vE '^> #time|^> \[.*\] [0-9]+$' || true; done
  echo "# internet sockets tried (AF_INET, AF_INET6), all steps"; cat "$R"/strace-*.log | grep -E 'AF_INET6?' | sed -E 's/^[0-9]+ +//' | sort | uniq -c || true
  echo "# programs started, all steps"; cat "$R"/strace-*.log | grep -oE 'execve\("[^"]+"' | sort | uniq -c; } > "$OUT/log.txt"
