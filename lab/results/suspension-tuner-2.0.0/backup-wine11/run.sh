#!/bin/bash
# Suspension Tuner 2.0.0: what its proxy_udp.ini.bak keeps when the player changes the file after the tool did (P4).
# Under Wine 11.23 (not Windows) in the bubblewrap sandbox (lab/sandbox.sh: no network, nothing of the session
# visible), in a fresh Wine prefix with a made-up MX Bikes install in C:\MX Bikes (a stand-in mxbikes.exe and the game's
# stock proxy_udp.ini) and a saved setup in the default profile's setups\common folder. The app runs from the release
# zip. Run 1: start the app, click "Start listening" (the default "Configure MX Bikes automatically" is on), close it.
# Then the file is edited by hand as a player might (plugin turned off, delay = 2). Run 2: the same again. The two .ini
# files are printed before and after each run.
# usage: run.sh <SuspensionTuner.zip> <scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="${LAB:-$(cd "$OUT/../../.." && pwd)}"
ZIP="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "$S/run" "$S/in" && mkdir -p "$S/run" "$S/in" && cp "$ZIP" "$S/in/SuspensionTuner.zip"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all
wineboot -i > boot.out 2>&1; wineserver -w
unzip -q "$2/SuspensionTuner.zip" -d z
G="wpfx/drive_c/MX Bikes"; mkdir -p "$G"; echo stub > "$G/mxbikes.exe"
printf '[params]\r\nenable = 0\r\nport = 30000\r\nip = 127.0.0.1:30001\r\ndelay = 1\r\n' > "$G/proxy_udp.ini"
DOC=$(find wpfx/drive_c/users -maxdepth 2 -name Documents -type d | grep -vE "/(Public|Default)/" | head -1)
SET="$DOC/PiBoSo/MX Bikes/profiles/unnamedProfile/setups/common"; mkdir -p "$SET"; printf '[setup]\r\n' > "$SET/mine.stp"
cat > s.sh <<'S'
G="wpfx/drive_c/MX Bikes"
show() { echo "== $1"; for f in proxy_udp.ini proxy_udp.ini.bak; do [ -e "$G/$f" ] && { echo "-- $f ($(sha256sum "$G/$f" | cut -c1-64))"; tr -d '\r' < "$G/$f"; } || echo "-- $f: none"; done; }
go() { (cd z/SuspensionTuner/app && wine SuspensionTuner.exe > /dev/null 2>&1) & sleep 35
  xdotool mousemove 157 480; sleep 1; xdotool mousemove 159 480; sleep 1; xdotool click 1; sleep 15
  import -window root "shot-$1.png"; wineserver -k; sleep 3; }
show "stock file"; go 1; show "after run 1"
printf '[params]\r\nenable = 0\r\nport = 30000\r\nip = 127.0.0.1:30001\r\ndelay = 2\r\ninfo = 1\r\n' > "$G/proxy_udp.ini"
show "the player turned the plugin off by hand and set delay = 2"
go 2; show "after run 2"
S
xvfb-run -a -s "-screen 0 1280x800x24" bash s.sh > log.txt 2>&1
IN
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" -- bash "$S/in/inside.sh" "$S/run" "$S/in"
{ echo "== zip"; sha256sum "$ZIP" | sed "s#  .*/#  #"; cat "$S/run/log.txt"; } > "$OUT/log.txt"
cp "$S/run"/shot-*.png "$OUT/"
