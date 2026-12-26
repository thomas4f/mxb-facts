#!/bin/bash
# EzFont (the file of 25 Dec 2026), run under Wine 11.23 (the test host's, lab/plugin-test-host/setup.sh, not Windows) in the
# bubblewrap sandbox (lab/sandbox.sh: no network, nothing of the session visible), in a fresh Wine prefix with the Wine Mono
# the test host pinned (it is a .NET Framework program). There is no game: the prefix gets a made-up
# steamapps\common\MX Bikes\misc\fonts folder where the program looks, with one font folder, Test_Font, that EzFont didn't
# make (plate.tga, gfx.cfg, Test_Font.ini and a readme, each saying so). The digits PNG is drawn here with ImageMagick.
# Two starts, both under strace (network, file and process calls):
#   start:  nothing clicked, closed after 20 s the way the window's close button does (WM_CLOSE);
#   export: started with Test_Font.png as its argument (as dropping the file on it does), then "Export to Bike" and its
#           message, then "Link .mxbfont files" and its message, then closed.
# The window's inside is 640x590; a click names a place in it: "Export to Bike" (110, 474), "Link .mxbfont files" (527, 554).
# usage: run.sh <1798194273-ezfont.zip> <scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="$(cd "$OUT/../../.." && pwd)"
ZIP="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "$S/in" "$S/run"; mkdir -p "$S/in" "$S/run"; unzip -q -o "$ZIP" -d "$S/in"
cp "$LAB/plugin-test-host/build/wine"/wine-mono-*.msi "$S/in/wine-mono.msi"
args=(); for i in 1 2 3 4 5 6 7 8 9 0; do args+=(-size 90x150 -background none -fill black -gravity center -pointsize 130 "label:$i"); done
convert "${args[@]}" +append "PNG32:$S/in/Test_Font.png"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all WINEDLLOVERRIDES=mshtml=
wineboot -i > boot.out 2>&1; wineserver -w
wine msiexec /i "$2/wine-mono.msi" /qn > mono.out 2>&1; wineserver -w
f="wpfx/drive_c/Program Files (x86)/Steam/steamapps/common/MX Bikes/misc/fonts/Test_Font"; mkdir -p "$f" wpfx/drive_c/app
echo "someone else's plate" > "$f/plate.tga"; echo "someone else's ini" > "$f/Test_Font.ini"; echo "someone else's readme" > "$f/readme.txt"
printf '; someone else'"'"'s cfg\r\nchassis_number\r\n{\r\n\tfont = plate.tga\r\n\tspacing = 99\r\n\tposx = 40\r\n}\r\n' > "$f/gfx.cfg"
cp "$2/EzFont.exe" "$2/Test_Font.png" wpfx/drive_c/app/
snap() { (cd wpfx/drive_c; find . -type f ! -path './windows/*' -exec sha256sum {} + | sort -k2) > "files-$1.txt"; cp wpfx/user.reg "user-$1.reg"; cp wpfx/system.reg "system-$1.reg"; }
show() { (cd "$f"; for x in plate.tga gfx.cfg Test_Font.ini readme.txt; do echo "== $x ($(stat -c %s "$x") bytes)"; if [ "$x" = plate.tga ]; then head -c 32 "$x" | od -A d -t x1z; else cat "$x"; fi; done; echo "== all files"; ls) > "font-$1.txt"; }
snap 0; show 0
xvfb-run -a -s "-screen 0 1280x800x24" bash -c '
  R=$PWD; cd wpfx/drive_c/app
  app() { strace -f -tt -e trace=network,openat,unlinkat,unlink,rename,renameat2,mkdirat,execve -o "$R/strace-$1.log" timeout 120 wine EzFont.exe ${2:+"$2"} > "$R/app-$1.out" 2>&1; echo "exit $?" >> "$R/app-$1.out"; }
  win() { for i in $(seq 60); do W=$(xdotool search --name "^EzFont$" 2>/dev/null | head -1); [ -n "$W" ] && break; sleep 1; done; sleep 6; eval $(xdotool getwindowgeometry --shell $W); }
  click() { xdotool mousemove $((X+$1)) $((Y+$2)); sleep .4; xdotool mousedown 1; sleep .2; xdotool mouseup 1; sleep 5; }
  app start & win; import -window root "$R/shot_1-start.png"; xdotool getwindowgeometry $W > "$R/geometry.txt"; wine taskkill /im EzFont.exe > "$R/close-start.out" 2>&1; wait; wineserver -w; (cd "$R"; touch s1)
  app export "C:\\app\\Test_Font.png" & win; import -window root "$R/shot_2-font.png"
  click 110 474; import -window root "$R/shot_3-exported.png"; xdotool key Return; sleep 4; import -window root "$R/shot_4-folder.png"
  wine taskkill /f /im explorer.exe > /dev/null 2>&1; xdotool windowraise $W; sleep 1; click 527 554; import -window root "$R/shot_5-linked.png"; xdotool key Return; sleep 2
  wine taskkill /im EzFont.exe > "$R/close-export.out" 2>&1; sleep 5; wineserver -k; wait'
snap 1; show 1
IN
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" -- bash "$S/in/inside.sh" "$S/run" "$S/in"
R="$S/run"; "$LAB/copy-out-check.sh" "$R" '*.txt' '*.png' '*.out' '*.log' '*.reg'
{ for c in start export; do echo "# $c"; grep -vE '^[0-9a-f]{4}:(fixme|warn|err)' "$R/app-$c.out"; cat "$R/close-$c.out"; done; echo "# window"; cat "$R/geometry.txt"; } > "$OUT/log.txt"
{ echo "# files new (>) or changed (< before, > after) on drive C: over both starts, Wine's windows folder left out"; diff "$R/files-0.txt" "$R/files-1.txt" | grep '^[<>]' | sed -E 's/^(.) ([0-9a-f]{12})[0-9a-f]*/\1 \2/' || true; } > "$OUT/files.txt"
{ echo "### before the export"; cat "$R/font-0.txt"; echo; echo "### after the export"; cat "$R/font-1.txt"; } > "$OUT/font-folder.txt"
{ for h in user system; do echo "# $h.reg: lines added over both starts"; diff "$R/$h-0.reg" "$R/$h-1.reg" | grep '^>' | grep -vE '^> #time|^> \[.*\] [0-9]+$' || true; done; echo "# the .mxbfont keys"; grep -A3 -iE '^\[Software.*(mxbfont|EzFont)' "$R/user-1.reg" || true; } > "$OUT/registry.txt"
for c in start export; do echo "# $c: network calls (strace: socket, connect, sendto, bind), local (AF_UNIX, AF_NETLINK) sockets left out"; grep -E 'connect\(|sendto\(|bind\(|socket\(AF_INET' "$R/strace-$c.log" | grep -vE 'AF_UNIX|AF_NETLINK' | sed -E 's/^[0-9]+ +[0-9:.]+ //; s/= [0-9]+$/= <fd>/' | sort | uniq -c || true; done > "$OUT/network.txt"
cp "$R"/shot_*.png "$OUT/"
