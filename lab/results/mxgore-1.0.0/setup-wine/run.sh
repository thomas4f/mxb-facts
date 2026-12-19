#!/bin/bash
# MXGore 1.0.0's MXGore-Setup.exe, run under Wine 11.23 (the test host's, lab/plugin-test-host/setup.sh, not Windows) in the
# bubblewrap sandbox (lab/sandbox.sh: no network, nothing of the session visible), in a fresh Wine prefix with the Wine Mono
# the test host pinned (it is a .NET Framework program). The prefix gets a made-up Steam install for Setup to find: the
# SteamPath value, steamapps\libraryfolders.vdf, steamapps\appmanifest_655500.acf and an empty steamapps\common\MX Bikes
# folder (no game file). Two runs, each in its own copy of that prefix:
#   default: Next, then Install with the "Also install the MXB Server Manager" box left as Setup shows it, then Finish;
#   manager: the same, with that box ticked first, so Setup tries to download the manager (there is no network, so it fails).
# The window opens at 800x540 with no frame, centred on the screen; a click names a place in its client area: Next at
# (615, 511), the "Also install the MXB Server Manager" box at (236, 209). Each runs under strace (network and file calls), with a screenshot after each click; what each wrote on drive C: and in
# the registry is kept.
# usage: run.sh <MXGore_1.0.0_release.zip> <scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="$(cd "$OUT/../../.." && pwd)"
ZIP="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "$S/in" && mkdir -p "$S/in" && unzip -q -o "$ZIP" -d "$S/in/zip"
cp "$LAB/plugin-test-host/build/wine"/wine-mono-*.msi "$S/in/wine-mono.msi"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all WINEDLLOVERRIDES=mshtml=
wineboot -i > boot.out 2>&1; wineserver -w
wine msiexec /i "$2/wine-mono.msi" /qn > mono.out 2>&1; wineserver -w
st=wpfx/drive_c/Steam; mkdir -p "$st/steamapps/common/MX Bikes"
printf '"libraryfolders"\n{\n\t"0"\n\t{\n\t\t"path"\t\t"C:\\\\Steam"\n\t}\n}\n' > "$st/steamapps/libraryfolders.vdf"
printf '"AppState"\n{\n\t"appid"\t\t"655500"\n\t"installdir"\t\t"MX Bikes"\n}\n' > "$st/steamapps/appmanifest_655500.acf"
wine reg add 'HKCU\Software\Valve\Steam' /v SteamPath /t REG_SZ /d 'c:/steam' /f > reg.out 2>&1; wineserver -w
cp -r "$2/zip/MXGore" wpfx/drive_c/MXGore
snap() { find wpfx/drive_c -type f | sort > "files-$1.txt"; cp wpfx/user.reg "user-$1.reg"; cp wpfx/system.reg "system-$1.reg"; }
snap 0
xvfb-run -a -s "-screen 0 1280x800x24" bash -c '
  cd wpfx/drive_c/MXGore
  (strace -f -tt -e trace=network,openat,unlinkat,renameat2,mkdirat -o "$0/strace-app.log" timeout 150 wine MXGore-Setup.exe > "$0/app.out" 2>&1; echo "exit $?" >> "$0/app.out") &
  sleep 40; W=$(xdotool search --name "MXGore Setup" | head -1); eval $(xdotool getwindowgeometry --shell $W); sleep 2
  xdotool getwindowgeometry $W > "$0/geometry.txt"; import -window root "$0/shot_1-welcome.png"
  click() { set -- $(( X + $1 )) $(( Y + $2 )) $3; xdotool mousemove $1 $2; sleep 0.5; xdotool mousemove $(( $1 + 1 )) $2; sleep 0.5; xdotool mousedown 1; sleep 0.2; xdotool mouseup 1; sleep ${3:-4}; }
  click $NEXT; import -window root "$0/shot_2-install-page.png"
  if [ "$TICK" = 1 ]; then click $BOX; import -window root "$0/shot_3-box-ticked.png"; fi
  click $NEXT 25; import -window root "$0/shot_4-after-install.png"
  xdotool search --name "." getwindowname %@ > "$0/windows.txt" 2>&1
  click $NEXT 6; import -window root "$0/shot_5-after-finish.png"
  sleep 5; wineserver -k; wait' "$1"
snap 1
IN
f() { comm -13 "$R/files-$1.txt" "$R/files-$2.txt" | sed 's|^wpfx/drive_c/||' | grep -vE '^windows/(Temp|Installer)/|AppData/Local/Temp/|^users/[^/]+/AppData/Local/Microsoft/' || true; }
reg() { for h in user system; do echo "## $h.reg: lines added"; diff "$R/$h-$1.reg" "$R/$h-$2.reg" | grep '^>' | grep -vE '^> #time|^> \[.*\] [0-9]+$' || true; done; }
for case in default manager; do
  R="$S/run-$case"; rm -rf "$R"; mkdir -p "$R"; D="$OUT/$case"; mkdir -p "$D"
  TICK=0; [ $case = manager ] && TICK=1
  "$LAB/sandbox.sh" --rw "$R" --ro "$S/in" --env NEXT="${NEXT:-615 511}" --env BOX="${BOX:-236 209}" --env TICK=$TICK -- bash "$S/in/inside.sh" "$R" "$S/in"
  { echo "# MXGore-Setup.exe ($case run)"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/app.out"; echo; echo "# window"; cat "$R/geometry.txt"; echo "# windows open after Install"; cat "$R/windows.txt"; } > "$D/log.txt"
  { echo "# files written on drive C: while Setup ran (temporary files and Wine's own caches left out)"; f 0 1; } > "$D/files.txt"
  reg 0 1 > "$D/registry.txt"
  { echo "# Setup's network calls (strace: socket, connect, sendto, bind), local (AF_UNIX, AF_NETLINK) sockets left out"; grep -E 'connect\(|sendto\(|bind\(|socket\(AF_INET' "$R/strace-app.log" | grep -vE 'AF_UNIX|AF_NETLINK' | sed -E 's/^[0-9]+ +[0-9:.]+ //; s/= [0-9]+$/= <fd>/' | sort | uniq -c | sort -rn || true; } > "$D/network.txt"
  # The sidebar shows the author's address (rule 10): it is painted over in every screenshot kept.
  read -r X Y < <(sed -nE 's/^ *Position: ([0-9]+),([0-9]+).*/\1 \2/p' "$R/geometry.txt")
  for p in "$R"/shot_*.png; do convert "$p" -fill '#1c1416' -draw "rectangle $((X + 15)),$((Y + 470)) $((X + 199)),$((Y + 495))" "$D/$(basename "$p")"; done
done
