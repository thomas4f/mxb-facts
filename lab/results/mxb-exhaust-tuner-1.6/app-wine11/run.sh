#!/bin/bash
# MXB Exhaust Tuner 1.6 under Wine 11.23 (not Windows; lab/plugin-test-host/setup.sh pins it), in the bubblewrap sandbox
# (lab/sandbox.sh: no network, nothing of the session visible), in a fresh Wine prefix, under strace (network, file and
# program-start calls). "MXB Exhaust Tuner.exe" is a small launcher: it unpacks a web page and opens it in Edge or Chrome.
# Neither browser exists under Wine, so the run has two stages:
#  1. no browser: the launcher is started once for 60 s, with a screenshot at 40 s, to see what it does without one;
#  2. a stand-in browser: stub.c below, built here with MinGW, is put where Edge installs
#     (C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe). It only writes the command line it was started
#     with to C:\stub-args.txt and stops, so the run shows exactly how the launcher starts the browser. A bikes folder
#     with one empty bike folder is made under Documents first. The launcher is started twice, 30 s each, to see what
#     a second start rewrites.
# Each stage ends with wineserver -k. What it wrote and added to the registry is kept for each stage.
# usage: run.sh <"MXB Exhaust Tuner.exe"> <scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="${LAB:-$(cd "$OUT/../../.." && pwd)}"
EXE="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "$S/run" "$S/in" && mkdir -p "$S/run" "$S/in" && cp "$EXE" "$S/in/tuner.exe"
cat > "$S/in/stub.c" <<'C'
#include <windows.h>
int WINAPI wWinMain(HINSTANCE a, HINSTANCE b, PWSTR c, int d) {
  HANDLE h = CreateFileW(L"C:\\stub-args.txt", FILE_APPEND_DATA, 0, NULL, OPEN_ALWAYS, 0, NULL);
  LPWSTR l = GetCommandLineW(); DWORD n;
  WriteFile(h, l, lstrlenW(l) * 2, &n, NULL); WriteFile(h, L"\r\n", 4, &n, NULL); CloseHandle(h); return 0;
}
C
x86_64-w64-mingw32-gcc -municode -mwindows -O2 -o "$S/in/msedge.exe" "$S/in/stub.c"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all
wineboot -i > boot.out 2>&1; wineserver -w
mkdir -p app && cp "$2/tuner.exe" "app/MXB Exhaust Tuner.exe"
snap() { find wpfx/drive_c -type f | sort > "files-$1.txt"; cp wpfx/user.reg "user-$1.reg"; cp wpfx/system.reg "system-$1.reg"; }
snap 0
xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(strace -f -tt -e trace=network,openat,unlinkat,renameat2,mkdirat,execve -o strace-1.log timeout 60 wine "app/MXB Exhaust Tuner.exe" > app-1.out 2>&1; echo "exit $?" >> app-1.out) & sleep 40; import -window root shot-1.png; xdotool search --name "." getwindowname %@ > windows-1.txt 2>&1; wineserver -k; wait'
snap 1
D="wpfx/drive_c/Program Files (x86)/Microsoft/Edge/Application"; mkdir -p "$D"; cp "$2/msedge.exe" "$D/msedge.exe"
DOC=$(find wpfx/drive_c/users -maxdepth 2 -name Documents -type d | grep -v Public | head -1); mkdir -p "$DOC/PiBoSo/MX Bikes/mods/bikes/TestBike"
snap 2
for k in 1 2; do
  xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(strace -f -tt -e trace=network,openat,unlinkat,renameat2,mkdirat,execve -o strace-2-$0.log timeout 30 wine "app/MXB Exhaust Tuner.exe" > app-2-$0.out 2>&1; echo "exit $?" >> app-2-$0.out) & sleep 20; xdotool search --name "." getwindowname %@ > windows-2-$0.txt 2>&1; wineserver -k; wait' $k
  find "wpfx/drive_c/users" -path "*MXB Exhaust Tuner*" -type f -exec sha256sum {} \; | sed 's|wpfx/drive_c/||' | sort -k2 > "appfolder-2-$k.txt"
done
snap 3
IN
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" -- bash "$S/in/inside.sh" "$S/run" "$S/in"
R="$S/run"
f() { comm -13 "$R/files-$1.txt" "$R/files-$2.txt" | sed 's|^wpfx/drive_c/||' | grep -vE '^windows/(Temp|Installer)/|AppData/Local/Temp/' || true; }
reg() { for h in user system; do echo "## $h.reg: lines added"; diff "$R/$h-$1.reg" "$R/$h-$2.reg" | grep '^>' | grep -vE '^> #time|^> \[.*\] [0-9]+$' || true; done; }
net() { grep -hE 'connect\(|sendto\(|bind\(|socket\(AF_INET' "$@" | grep -vE 'AF_UNIX|AF_NETLINK' | sed -E 's/^[0-9]+ +[0-9:.]+ //; s/= [0-9]+$//' | sort | uniq -c | sort -rn || true; }
progs() { grep -ohE 'execve\("[^"]+"' "$@" | sort | uniq -c; }
{ echo "# stage 1: no browser (60 s)"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/app-1.out"; echo "## windows open at 40 s"; cat "$R/windows-1.txt"; echo "## programs started"; progs "$R/strace-1.log"
  for k in 1 2; do echo; echo "# stage 2, start $k: stand-in msedge.exe (30 s)"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/app-2-$k.out"; echo "## programs started"; progs "$R/strace-2-$k.log"; done
  echo; echo "# C:\\stub-args.txt: the command line the stand-in browser was started with, once per start"; iconv -f UTF-16LE -t UTF-8 "$R/wpfx/drive_c/stub-args.txt" | tr -d '\r' | sed -E 's|C:\\users\\[^\\]+\\|C:\\users\\<you>\\|g; s|C:/users/[^/]+/|C:/users/<you>/|g'; } > "$OUT/log.txt"
{ echo "# stage 1 (no browser): files written (drive C:, temporary files left out)"; f 0 1; echo; echo "# stage 2 (two starts with the stand-in browser): files written"; f 2 3; } | sed -E 's|^users/[^/]+/|users/<you>/|' > "$OUT/files.txt"
{ echo "# its folder after start 1 and after start 2 (SHA-256)"; for k in 1 2; do echo "## after start $k"; sed -E 's|users/[^/]+/|users/<you>/|' "$R/appfolder-2-$k.txt"; done; echo "## mxb_env.js"; cat "$R"/wpfx/drive_c/users/*/AppData/Local/"MXB Exhaust Tuner"/mxb_env.js | sed -E 's|users\\\\[^\\]+\\\\|users\\\\<you>\\\\|'; } > "$OUT/app-folder.txt"
{ echo "# stage 1"; reg 0 1; echo "# stage 2"; reg 2 3; } > "$OUT/registry.txt"
{ echo "# network calls (strace, both stages), local sockets (AF_UNIX) and Wine's own interface queries (AF_NETLINK) left out"; net "$R"/strace-*.log; } > "$OUT/network.txt"
cp "$R/shot-1.png" "$OUT/shot-no-browser.png"
true
