#!/bin/bash
# AXTRON 0.3.0 under Wine 11.23 (not Windows; lab/plugin-test-host/setup.sh pins it), in the bubblewrap sandbox
# (lab/sandbox.sh: no network, nothing of the session visible), in a fresh Wine prefix. Its Terms of use forbid only
# "modifying, decompiling or reverse engineering", so this is rule 6's run-only check: the program is started once and
# watched from outside only. strace logs the calls that open files, start programs and use the network; the program's
# own bytes, memory and traffic are not read, nothing is converted (the one free trial conversion stays unused), and no
# licence is entered. A screenshot and the names of its windows show what it puts on screen.
# usage: BUY_X=553 BUY_Y=612 run.sh <AXTRON.exe> <scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="${LAB:-$(cd "$OUT/../../.." && pwd)}"
EXE="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "$S/run" "$S/in" && mkdir -p "$S/run" "$S/in" && cp "$EXE" "$S/in/AXTRON.exe"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all WINEDLLOVERRIDES=mscoree,mshtml=
wineboot -i > boot.out 2>&1; wineserver -w
mkdir -p app && cp "$2/AXTRON.exe" app/AXTRON.exe
snap() { find wpfx/drive_c -type f | sort > "files-$1.txt"; cp wpfx/user.reg "user-$1.reg"; cp wpfx/system.reg "system-$1.reg"; }
snap 0
xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(strace -f -tt -e trace=network,openat,unlinkat,renameat2,mkdirat,execve -o strace-1.log timeout 75 wine app/AXTRON.exe > app-1.out 2>&1; echo "exit $?" >> app-1.out) & sleep 45; import -window root shot-1.png; xdotool search --name "." getwindowname %@ > windows-1.txt 2>&1; wineserver -k; wait'
snap 1
# Stage 2: open its License page (menu item at 82,253), screenshot it, click its buy button there (BUY_X,BUY_Y, read off
# that screenshot), and watch what starts: Wine's winebrowser (the default browser) or a window of its own.
xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(strace -f -tt -s 200 -e trace=network,openat,execve -o strace-2.log timeout 90 wine app/AXTRON.exe > app-2.out 2>&1; echo "exit $?" >> app-2.out) & sleep 35; xdotool mousemove 82 253 click 1; sleep 5; import -window root shot-2.png; xdotool mousemove '"$BUY_X $BUY_Y"' click 1; sleep 20; import -window root shot-3.png; xdotool search --name "." getwindowname %@ > windows-2.txt 2>&1; wineserver -k; wait'
snap 2
IN
"$LAB/sandbox.sh" --env BUY_X=${BUY_X:-0} --env BUY_Y=${BUY_Y:-0} --rw "$S/run" --ro "$S/in" -- bash "$S/in/inside.sh" "$S/run" "$S/in"
R="$S/run"
f() { comm -13 "$R/files-$1.txt" "$R/files-$2.txt" | sed 's|^wpfx/drive_c/||' | grep -vE '^windows/(Temp|Installer)/|AppData/Local/Temp/' || true; }
reg() { for h in user system; do echo "## $h.reg: lines added"; diff "$R/$h-$1.reg" "$R/$h-$2.reg" | grep '^>' | grep -vE '^> #time|^> \[.*\] [0-9]+$' || true; done; }
net() { grep -hE 'connect\(|sendto\(|bind\(|socket\(AF_INET' "$@" | grep -vE 'AF_UNIX|AF_NETLINK' | sed -E 's/^[0-9]+ +[0-9:.]+ //; s/= [0-9]+$//' | sort | uniq -c | sort -rn || true; }
{ echo "# one start (75 s), screenshot at 45 s"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/app-1.out"; echo "## windows open at 45 s"; cat "$R/windows-1.txt"; echo "## programs started"; grep -ohE 'execve\("[^"]+"' "$R/strace-1.log" | sort | uniq -c
  echo "## DLLs and programs it opened from outside Wine's own system folders"; grep -ohE 'openat\([^"]*"[^"]+\.(dll|DLL|exe|EXE)"' "$R/strace-1.log" | sed -E 's/.*"(.*)"/\1/' | grep -vE '/wine-devel/|/system32/|/syswow64/|wpfx/drive_c/windows/' | sort -u;   echo; echo "# stage 2: License page, then its buy button (90 s)"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/app-2.out"; echo "## windows open 20 s after the click"; cat "$R/windows-2.txt"
  echo "## programs started with a web address (Wine's winebrowser tries the Linux desktop's browsers in turn)"; grep -ohE 'execve\("[^"]+", \["[^"]+", "https?://[^"]+"' "$R/strace-2.log" | sed -E 's/^execve\("([^"]+)", \["[^"]+", "(.*)"$/\1 \2/' | sort -u
  echo "## DLLs it loaded after the click that it hadn't loaded in stage 1"; d() { grep -ohE 'openat\([^"]*"[^"]+\.(dll|DLL)"' "$1" | sed -E 's/.*"(.*)"/\1/' | xargs -n1 basename | sort -u; }; comm -13 <(d "$R/strace-1.log") <(d "$R/strace-2.log")
} | sed -E 's|users/[^/]+/|users/<you>/|g' > "$OUT/log.txt"
{ echo "# files written (drive C:, temporary files left out)"; f 0 1; echo; echo "# stage 2: files written"; f 1 2; } | sed -E 's|^users/[^/]+/|users/<you>/|' > "$OUT/files.txt"
reg 0 1 > "$OUT/registry.txt"
{ echo "# network calls (strace), local sockets (AF_UNIX) and Wine's own interface queries (AF_NETLINK) left out"; net "$R"/strace-1.log; } > "$OUT/network.txt"
cp "$R/shot-1.png" "$OUT/shot.png"; cp "$R/shot-2.png" "$OUT/shot-license.png"; cp "$R/shot-3.png" "$OUT/shot-after-buy.png"
true
