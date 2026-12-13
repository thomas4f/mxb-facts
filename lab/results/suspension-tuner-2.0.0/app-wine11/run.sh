#!/bin/bash
# Suspension Tuner 2.0.0 under Wine 11.23 (not Windows; lab/plugin-test-host/setup.sh pins it), in the bubblewrap
# sandbox (lab/sandbox.sh: no network but loopback, nothing of the session visible), in a fresh Wine prefix, under
# strace (network, file and program-start calls). A made-up MX Bikes install is put in C:\MX Bikes (one of the folders
# the app looks in): a stand-in mxbikes.exe and the game's stock proxy_udp.ini; and the default profile's setups folders
# (setups\common, the app's default, and setups\TestBike) in Documents\PiBoSo\MX Bikes, each with one saved setup. Stages, each kept as files written and removed and registry lines added and removed:
#   1. the installer, silent (/VERYSILENT /SUPPRESSMSGBOXES /NORESTART), as a player's own user (its default);
#   2. (app1) proxy_udp.ini edited by hand to send to another program (enable = 1, ip = 127.0.0.1:40000), then the
#      installed app (app\SuspensionTuner.exe; the launcher beside it is a .NET program that only starts it) for 40 s
#      untouched, a screenshot, then a click on "Start listening", 20 s, a screenshot, then closed;
#   3. (app2) the stock proxy_udp.ini put back, and stage 2 again;
#   4. the uninstaller (unins000.exe /VERYSILENT), then the app's folder, the game folder and its settings folder listed.
# usage: run.sh <SuspensionTuner_Setup.exe> <scratch folder> [x y of "Start listening" in a 1280x800 screen]
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="${LAB:-$(cd "$OUT/../../.." && pwd)}"
EXE="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
BX="${3:-157}"; BY="${4:-480}"
rm -rf "$S/run" "$S/in" && mkdir -p "$S/run" "$S/in" && cp "$EXE" "$S/in/setup.exe"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all
wineboot -i > boot.out 2>&1; wineserver -w
G="wpfx/drive_c/MX Bikes"; mkdir -p "$G"; echo stub > "$G/mxbikes.exe"
stock() { printf '[params]\r\nenable = 0\r\nport = 30000\r\nip = 127.0.0.1:30001\r\ndelay = 1\r\n'; }
edited() { printf '[params]\r\nenable = 1\r\nport = 30000\r\nip = 127.0.0.1:40000\r\ndelay = 1\r\n'; }
stock > "$G/proxy_udp.ini"
DOC=$(find wpfx/drive_c/users -maxdepth 2 -name Documents -type d | grep -vE "/(Public|Default)/" | head -1)
SET="$DOC/PiBoSo/MX Bikes/profiles/unnamedProfile/setups"; mkdir -p "$SET/common" "$SET/TestBike"
printf '[setup]\r\nfront_spring = 4.6\r\nrear_spring = 52\r\n' > "$SET/TestBike/mine.stp"; cp "$SET/TestBike/mine.stp" "$SET/common/mine.stp"
snap() { find wpfx/drive_c -type f | sort > "files-$1.txt"; cp wpfx/user.reg "user-$1.reg"; cp wpfx/system.reg "system-$1.reg"; }
ini() { echo "## after $1"; (cd "$G" && for f in *; do echo "$(sha256sum "$f" | cut -c1-64)  $f"; done); for f in proxy_udp.ini proxy_udp.ini.bak; do [ -e "$G/$f" ] && { echo "-- $f"; tr -d '\r' < "$G/$f"; } || echo "-- $f: none"; done; echo; }
snap 0; ini "the setup of the test (stock file)" > ini.txt
cat > stage.sh <<'ST'
set -u
. ./fns.sh
st() { # st <name>: the app for 40 s, screenshot, click, 20 s, screenshot, close
  A=$(find wpfx/drive_c -path '*Suspension Tuner/app/SuspensionTuner.exe' | head -1)
  (cd "$(dirname "$A")" && strace -f -tt -s 300 -e trace=network,openat,unlinkat,renameat2,mkdirat,execve -o "$OLDPWD/strace-$1.log" timeout 100 wine SuspensionTuner.exe > "$OLDPWD/app-$1.out" 2>&1) &
  sleep 40; titles; import -window root "shot-$1-a.png"
  W=$(xdotool search --onlyvisible --name 'Suspension Tuner' | head -1); xdotool windowactivate --sync $W 2>/dev/null; xdotool windowfocus --sync $W 2>/dev/null
  xdotool mousemove $BX $BY; sleep 1; xdotool mousemove $((BX + 2)) $BY; sleep 1; xdotool mousedown 1; sleep 0.2; xdotool mouseup 1
  sleep 20; titles; import -window root "shot-$1-b.png"
  wineserver -k; sleep 3
}
titles() { for w in $(xdotool search --onlyvisible --name '.' 2>/dev/null); do t=$(xdotool getwindowname $w 2>/dev/null); grep -qxF "$t" windows.txt 2>/dev/null || echo "$t" >> windows.txt; done; }
case "$STAGE" in
setup) strace -f -tt -s 300 -e trace=network,openat,unlinkat,renameat2,mkdirat,execve -o strace-setup.log timeout 300 wine "$IN/setup.exe" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART > setup.out 2>&1; echo "exit $?" >> setup.out; sleep 5; titles; wineserver -k ;;
app1) st app1 ;;
app2) st app2 ;;
uninstall) U=$(find wpfx/drive_c -path '*Suspension Tuner/unins000.exe' | head -1)
  strace -f -tt -s 300 -e trace=network,openat,unlinkat,renameat2,mkdirat,execve -o strace-uninstall.log timeout 200 wine "$U" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART > uninstall.out 2>&1; echo "exit $?" >> uninstall.out; sleep 10; wineserver -k ;;
esac
ST
cat > fns.sh <<FN
IN="$2"; BX=$3; BY=$4
FN
for STAGE in setup app1 app2 uninstall; do
  [ $STAGE = app1 ] && { edited > "$G/proxy_udp.ini"; ini "the hand edit (enable = 1, ip = 127.0.0.1:40000, as for another program)" >> ini.txt; }
  [ $STAGE = app2 ] && { stock > "$G/proxy_udp.ini"; rm -f "$G/proxy_udp.ini.bak"; ini "putting the stock file back" >> ini.txt; }
  STAGE=$STAGE xvfb-run -a -s "-screen 0 1280x800x24" bash stage.sh
  snap $STAGE; ini "stage $STAGE" >> ini.txt
done
(cd wpfx/drive_c/users && find . -path '*AppData/Roaming/SuspensionTuner*' -type f | sort) > appdata.txt
IN
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" -- bash "$S/in/inside.sh" "$S/run" "$S/in" "$BX" "$BY"
R="$S/run"
f() { comm -$3 "$R/files-$1.txt" "$R/files-$2.txt" | sed 's|^wpfx/drive_c/||' | grep -vE '^windows/(Temp|Installer)/|AppData/Local/Temp/|^users/[^/]+/AppData/Local/Microsoft/' || true; }
reg() { for h in user system; do echo "## $h.reg: lines added"; diff "$R/$h-$1.reg" "$R/$h-$2.reg" | grep '^>' | grep -vE '^> #time|^> \[.*\] [0-9]+$' || true; echo "## $h.reg: lines removed"; diff "$R/$h-$1.reg" "$R/$h-$2.reg" | grep '^<' | grep -vE '^< #time|^< \[.*\] [0-9]+$' || true; done; }
you() { sed -E 's#users([\\/]+)[^\\/]+([\\/])#users\1<you>\2#g'; }
{ echo "# windows seen"; cat "$R/windows.txt" 2>/dev/null
  for s in setup uninstall; do echo; echo "# $s output"; grep -vE '^[0-9a-f]{4}:(fixme|warn|err)' "$R/$s.out"; done
  for s in setup app1 app2 uninstall; do echo; echo "# programs started ($s)"; grep -ohE 'execve\("[^"]+", \[[^]]{0,300}' "$R/strace-$s.log" 2>/dev/null | grep -vE 'wine-preloader|wineserver|dbus-launch|/bin/wine"|timeout' | sort | uniq -c
    echo "# Windows command lines ($s; Wine passes them to its preloader)"; grep -ohE 'wine-preloader", \["[^"]+", "[^]]{0,300}' "$R/strace-$s.log" 2>/dev/null | sed -E 's/^wine-preloader", \["[^"]+", //' | sort -u; done; } | you > "$OUT/log.txt"
you < "$R/ini.txt" > "$OUT/ini.txt"
{ for p in "0 setup" "setup app1" "app1 app2" "app2 uninstall"; do set -- $p; echo "# files written, stage $2"; f $1 $2 13; echo; echo "# files removed, stage $2"; f $1 $2 23; echo; done
  echo "# files left after the uninstall that weren't there before the setup"; f 0 uninstall 13; } | you > "$OUT/files.txt"
{ for p in "0 setup" "setup app1" "app1 app2" "app2 uninstall"; do set -- $p; echo "# stage $2"; reg $1 $2; echo; done; } | you > "$OUT/registry.txt"
{ echo "# network calls (strace), local sockets (AF_UNIX) and Wine's interface queries (AF_NETLINK) left out"; for s in setup app1 app2 uninstall; do echo "## $s"; grep -hE 'connect\(|sendto\(|bind\(|listen\(' "$R/strace-$s.log" 2>/dev/null | grep -vE 'AF_UNIX|AF_NETLINK' | sed -E 's/^[0-9]+ +[0-9:.]+ //; s/= [0-9]+$//' | sort | uniq -c | sort -rn; done; } > "$OUT/network.txt"
for x in "$R"/shot-*.png; do cp "$x" "$OUT/"; done
