#!/bin/bash
# Dirt Town Heightmap Converter v3.1 beta (DirtTown_HM_Installer.exe, a Go program for the game Dirt Town) under Wine 11.23
# (not Windows; lab/plugin-test-host/setup.sh pins it), in the bubblewrap sandbox (lab/sandbox.sh: no network, nothing of
# the session visible), in a fresh Wine prefix, under strace (network, file and program-start calls).
# Dirt Town isn't installed: a made-up player profile stands in for it, %APPDATA%\Dirt Town\76561190000000001\sites, with
# one site already in it ("existing", a one-line existing.toml), and a canary file beside the sites folder. The heightmap is
# a 64 x 64 16-bit grayscale PNG made here (C:\lab\labtrack.png). The window is driven with xdotool at fixed points of a
# 1280 x 800 screen (the window opens at the top left; shot-1-open.png shows it):
#   stage 1: heightmap box <- C:\lab\labtrack.png, sites folder box <- the profile's sites folder, site name <- "labtrack",
#            then "Convert and install site"; any message box is answered with Enter.
#   stage 2: the same with site name "existing", the folder that already holds a site ("Occupied folders are protected").
#   stage 3: the app started again and closed, to see whether it kept anything from the first two.
# Kept per stage: files written and removed (with the SHA-256 of the existing site's file), registry lines added and
# removed, programs started, network calls, the windows and message boxes seen, and a screenshot.
# usage: run.sh <DirtTown_HM_Installer.exe> <scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="${LAB:-$(cd "$OUT/../../.." && pwd)}"
EXE="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "$S/run" "$S/in" && mkdir -p "$S/run" "$S/in" && cp "$EXE" "$S/in/app.exe"
python3 -I -c "
from PIL import Image
im = Image.new('I;16', (64, 64)); im.putdata([(x * 1000 + y * 20) % 65535 for y in range(64) for x in range(64)]); im.save('$S/in/labtrack.png')"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="
wineboot -i > boot.out 2>&1; wineserver -w
U=$(ls -d wpfx/drive_c/users/*/ | grep -vE '/(Public|Default)/$' | head -1); P="$U/AppData/Roaming/Dirt Town/76561190000000001"
mkdir -p "$P/sites/existing" wpfx/drive_c/lab app && cp "$2/labtrack.png" wpfx/drive_c/lab/ && cp "$2/app.exe" app/DirtTown_HM_Installer.exe
printf 'name = "existing"\n' > "$P/sites/existing/existing.toml"; printf 'canary: beside the sites folder\n' > "$P/canary.txt"
SITES='C:\users\'"$(basename "$U")"'\AppData\Roaming\Dirt Town\76561190000000001\sites'
snap() { find wpfx/drive_c -type f | sort > "files-$1.txt"; cp wpfx/user.reg "user-$1.reg"; cp wpfx/system.reg "system-$1.reg"; (cd "$P" && find . -type f | sort | xargs -d '\n' sha256sum) > "profile-$1.txt"; }
cat > stage.sh <<ST
set -u
MAIN='Dirt Town Heightmap Converter'
seen() { for w in \$(xdotool search --onlyvisible --name '.' 2>/dev/null); do t=\$(xdotool getwindowname \$w 2>/dev/null); grep -qxF "\$t" windows.txt 2>/dev/null || echo "\$t" >> windows.txt; done; }
answer() { for w in \$(xdotool search --onlyvisible --name '.' 2>/dev/null); do t=\$(xdotool getwindowname \$w 2>/dev/null); case "\$t" in *"\$MAIN"*) ;; *) xdotool windowfocus \$w 2>/dev/null; xdotool key --window \$w Return 2>/dev/null;; esac; done; }
# box <x> <y> <text>: clicks the box, empties it (End, then Shift+Home and Delete) and types the text.
box() { xdotool mousemove \$1 \$2 sleep 0.3 click 1 sleep 0.3 key End sleep 0.2 key shift+Home sleep 0.2 key Delete sleep 0.2 type --delay 30 "\$3"; sleep 0.5; }
start() { (strace -f -tt -s 300 -e trace=network,openat,unlinkat,rename,renameat,renameat2,mkdirat,execve -o strace-\$1.log timeout 120 wine app/DirtTown_HM_Installer.exe > app-\$1.out 2>&1; echo "exit \$?" >> app-\$1.out) & sleep 15; seen; }
n=\$1; echo "# stage \$n: \${2:-started again}" >> windows.txt; start \$n; import -window root shot-\$n-open.png
if [ -n "\${2:-}" ]; then
  box 300 217 'C:\\lab\\labtrack.png'; box 300 297 '$SITES'; box 134 400 "\$2"; import -window root shot-\$n-filled.png
  xdotool mousemove 383 498 sleep 0.3 click 1; sleep 10; seen; import -window root shot-\$n-done.png; answer; sleep 3; seen
fi
wineserver -k; sleep 2
ST
snap 0
xvfb-run -a -s "-screen 0 1280x800x24" bash stage.sh 1 labtrack; snap 1
xvfb-run -a -s "-screen 0 1280x800x24" bash stage.sh 2 existing; snap 2
xvfb-run -a -s "-screen 0 1280x800x24" bash stage.sh 3; snap 3
IN
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" -- bash "$S/in/inside.sh" "$S/run" "$S/in"
R="$S/run"
f() { comm -$3 "$R/files-$1.txt" "$R/files-$2.txt" | sed 's|^wpfx/drive_c/||' | grep -vE '^windows/(Temp|Installer)/|AppData/Local/Temp/' || true; }
reg() { for h in user system; do echo "## $h.reg: lines added"; diff "$R/$h-$1.reg" "$R/$h-$2.reg" | grep '^>' | grep -vE '^> #time|^> \[.*\] [0-9]+$' || true; echo "## $h.reg: lines removed"; diff "$R/$h-$1.reg" "$R/$h-$2.reg" | grep '^<' | grep -vE '^< #time|^< \[.*\] [0-9]+$' || true; done; }
you() { sed -E 's#users([\\/]+)[^\\/]+([\\/])#users\1<you>\2#g'; }
{ echo "# windows and message boxes seen, by stage"; cat "$R/windows.txt"
  for n in 1 2 3; do echo; echo "# app output, stage $n"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/app-$n.out"; done
  echo; echo "# programs started"; grep -ohE 'execve\("[^"]+"' "$R"/strace-*.log | sort | uniq -c; } | you > "$OUT/log.txt"
{ for n in 1 2 3; do echo "# files written in stage $n (drive C:, temporary files left out)"; f $((n - 1)) $n 13; echo "# files removed in stage $n"; f $((n - 1)) $n 23; echo; done
  for n in 0 1 2 3; do echo "# the profile folder after stage $n (SHA-256, path)"; cat "$R/profile-$n.txt"; echo; done
  echo "# the site file written in stage 1"; find "$R/wpfx/drive_c/users" -path '*sites/labtrack/*' -type f -exec sh -c 'for x; do echo "## $x"; head -c 1500 "$x"; echo; done' _ {} + ; } | sed "s#$R/wpfx/drive_c/#C:/#" | you > "$OUT/files.txt"
{ echo "# every file and folder call (open, make, delete, rename) under the Dirt Town folder and C:\\lab, with its result (fd = opened)"; grep -hoE '(openat|mkdirat|unlinkat|rename|renameat|renameat2)\([^"]*"[^"]*(Dirt Town|c:/lab)[^"]*"[^)]*\)( = -?[0-9]+)?' "$R"/strace-*.log | sed -E 's#"[^"]*/(drive_c|dosdevices/c:)/#"C:/#g; s#= [0-9]+$#= fd#' | you | sort | uniq -c; echo '(end of list)'; } > "$OUT/file-calls.txt"
{ for n in 1 2 3; do echo "# stage $n"; reg $((n - 1)) $n; echo; done; } | you > "$OUT/registry.txt"
{ echo "# network calls (strace), local sockets (AF_UNIX) and Wine's interface queries (AF_NETLINK) left out"; cat "$R"/strace-*.log | grep -hE 'connect\(|sendto\(|bind\(|listen\(' | grep -vE 'AF_UNIX|AF_NETLINK' | sed -E 's/^[0-9]+ +[0-9:.]+ //; s/= [0-9]+$//' | sort | uniq -c | sort -rn; echo '(end of list)'; } > "$OUT/network.txt"
for s in shot-1-open shot-1-filled shot-1-done shot-2-done shot-3-open; do cp "$R/$s.png" "$OUT/$s.png" 2>/dev/null || true; done
