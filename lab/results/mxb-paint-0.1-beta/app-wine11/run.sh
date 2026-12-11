#!/bin/bash
# MXB Paint Beta v0.1 under Wine 11.23 (not Windows; lab/plugin-test-host/setup.sh pins it), in the bubblewrap sandbox
# (lab/sandbox.sh: no network but loopback, nothing of the session visible), in a fresh Wine prefix, under strace
# (network, file and program-start calls). "MXB Paint.exe" is a Go program: it serves its page on 127.0.0.1:47821 and
# opens it in an Edge app window. Edge doesn't exist under Wine, so a stand-in (stub.c, built here with MinGW) is put
# where Edge installs; it only writes the command line it was started with to C:\stub-args.txt and stops.
# A made-up MX Bikes folder is made under Documents first: mods/bikes/TestBike/paints/test.pnt and a bike folder with no
# paints, plus Documents/canary.txt outside it. While the app runs (90 s), the run asks its web server, from inside the
# sandbox with curl, what the page would ask (info, the paint list, a read, a save), what a page on another site might
# (the same requests with another Origin or Host header) and names that leave the paints folder, then loads the page in
# Playwright's Chromium (Linux, headless; not Edge on Windows), logging every request the page makes, and takes a
# screenshot. Kept: the API answers, the stand-in's command line, files written, registry lines added, network calls.
# usage: run.sh <"MXB Paint.exe"> <scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="${LAB:-$(cd "$OUT/../../.." && pwd)}"
EXE="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "$S/run" "$S/in" && mkdir -p "$S/run" "$S/in" && cp "$EXE" "$S/in/paint.exe" && cp "$OUT/page.js" "$S/in/page.js"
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
mkdir -p app && cp "$2/paint.exe" "app/MXB Paint.exe"
D="wpfx/drive_c/Program Files (x86)/Microsoft/Edge/Application"; mkdir -p "$D"; cp "$2/msedge.exe" "$D/msedge.exe"
DOC=$(find wpfx/drive_c/users -maxdepth 2 -name Documents -type d | grep -vE "/(Public|Default)/" | head -1)
P="$DOC/PiBoSo/MX Bikes/mods/bikes"; mkdir -p "$P/TestBike/paints" "$P/OtherBike"
printf 'not a real paint, a test file\n' > "$P/TestBike/paints/test.pnt"; printf 'canary: outside the MX Bikes folder\n' > "$DOC/canary.txt"
snap() { find wpfx/drive_c -type f | sort > "files-$1.txt"; cp wpfx/user.reg "user-$1.reg"; cp wpfx/system.reg "system-$1.reg"; }
snap 0
U=http://127.0.0.1:47821
q() { echo "### $1"; shift; curl -s -m 10 -i "$@" 2>&1 | tr -d '\r' | sed -E 's/^(Date): .*/\1: (date)/'; echo; }
xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(strace -f -tt -e trace=network,openat,unlinkat,renameat2,mkdirat,execve -o strace.log timeout 120 wine "app/MXB Paint.exe" > app.out 2>&1; echo "exit $?" >> app.out) & sleep 25; xdotool search --name "." getwindowname %@ > windows.txt 2>&1; sleep 95; wait' &
sleep 30
{ q "GET /api/ping" $U/api/ping
  q "GET /api/info" $U/api/info
  q "GET /api/paints (bike, TestBike)" "$U/api/paints?kind=bike&model=TestBike"
  q "GET /api/read (bike, TestBike, test.pnt)" "$U/api/read?kind=bike&model=TestBike&file=test.pnt"
  q "POST /api/save (bike, OtherBike, lab.pnt), body not a paint" -X POST --data-binary 'lab save test' "$U/api/save?kind=bike&model=OtherBike&file=lab.pnt&overwrite=0"
  { printf 'PNT\0'; head -c 104 /dev/zero; } > pnt.bin
  q "POST /api/save (bike, OtherBike, lab.pnt), body a 108-byte paint header (PNT, no images)" -X POST --data-binary @pnt.bin "$U/api/save?kind=bike&model=OtherBike&file=lab.pnt&overwrite=0"
  q "POST /api/save, the same file again without overwrite" -X POST --data-binary @pnt.bin "$U/api/save?kind=bike&model=OtherBike&file=lab.pnt&overwrite=0"
  q "POST /api/save, the same file again with overwrite=1" -X POST --data-binary @pnt.bin "$U/api/save?kind=bike&model=OtherBike&file=lab.pnt&overwrite=1"
  q "POST /api/save, file name not ending in .pnt (lab.txt)" -X POST --data-binary @pnt.bin "$U/api/save?kind=bike&model=OtherBike&file=lab.txt&overwrite=1"
  q "GET /api/read, file name leaving the folder (../../../../../canary.txt)" "$U/api/read?kind=bike&model=TestBike&file=..%2F..%2F..%2F..%2F..%2Fcanary.txt"
  q "GET /api/read, folder name leaving the folder (model ../../../..)" "$U/api/read?kind=bike&model=..%2F..%2F..%2F..&file=canary.txt"
  q "GET /api/read, backslashes (..\\..\\..)" "$U/api/read?kind=bike&model=TestBike&file=..%5C..%5C..%5C..%5C..%5Ccanary.txt"
  q "POST /api/save, file name leaving the folder (../../../../../lab-escape.pnt)" -X POST --data-binary @pnt.bin "$U/api/save?kind=bike&model=OtherBike&file=..%2F..%2F..%2F..%2F..%2Flab-escape.pnt&overwrite=1"
  q "GET /api/info with Origin: http://example.com (a page on another site)" -H 'Origin: http://example.com' $U/api/info
  q "GET /api/read with Origin: http://example.com" -H 'Origin: http://example.com' "$U/api/read?kind=bike&model=TestBike&file=test.pnt"
  q "POST /api/save with Origin: http://example.com" -H 'Origin: http://example.com' -X POST --data-binary @pnt.bin "$U/api/save?kind=bike&model=OtherBike&file=cross.pnt&overwrite=1"
  q "GET /api/info with Host: example.com:47821 (DNS rebinding)" -H 'Host: example.com:47821' $U/api/info
  q "POST /api/save with Content-Type text/plain and no Origin" -H 'Content-Type: text/plain' -X POST --data-binary @pnt.bin "$U/api/save?kind=bike&model=OtherBike&file=plain.pnt&overwrite=1"
} > api.txt
cd "$1" && NODE_PATH="$3" "$4/bin/node" "$2/page.js" "$1" > page.out 2>&1
wait; wineserver -k
snap 1
IN
NODE=$(dirname "$(dirname "$(command -v node)")"); PW=$(dirname "$(dirname "$(node -e "console.log(require.resolve('playwright'))")")")
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" --ro "$NODE" --ro "$PW" --ro /opt/pw-browsers --env PLAYWRIGHT_BROWSERS_PATH=/opt/pw-browsers \
  -- bash "$S/in/inside.sh" "$S/run" "$S/in" "$PW" "$NODE"
R="$S/run"
f() { comm -13 "$R/files-$1.txt" "$R/files-$2.txt" | sed 's|^wpfx/drive_c/||' | grep -vE '^windows/(Temp|Installer)/|AppData/Local/Temp/' || true; }
reg() { for h in user system; do echo "## $h.reg: lines added"; diff "$R/$h-$1.reg" "$R/$h-$2.reg" | grep '^>' | grep -vE '^> #time|^> \[.*\] [0-9]+$' || true; done; }
you() { sed -E 's#users([\\/]+)[^\\/]+([\\/])#users\1<you>\2#g'; }
{ echo "# app output"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/app.out"; echo "## windows open at 25 s"; cat "$R/windows.txt"; echo "## programs started"; grep -ohE 'execve\("[^"]+"' "$R/strace.log" | sort | uniq -c
  echo; echo "# C:\\stub-args.txt: the command line the stand-in Edge was started with"; iconv -f UTF-16LE -t UTF-8 "$R/wpfx/drive_c/stub-args.txt" 2>/dev/null | tr -d '\r'
  echo; echo "# page run (Chromium)"; cat "$R/page-log.txt" 2>/dev/null; cat "$R/page.out"; } | you > "$OUT/log.txt"
you < "$R/api.txt" > "$OUT/api.txt"
{ echo "# files written while it ran (drive C:, temporary files left out)"; f 0 1; } | you > "$OUT/files.txt"
{ reg 0 1; } > "$OUT/registry.txt"
{ echo "# network calls (strace), local sockets (AF_UNIX) and Wine's interface queries (AF_NETLINK) left out"; grep -hE 'connect\(|sendto\(|bind\(|listen\(' "$R/strace.log" | grep -vE 'AF_UNIX|AF_NETLINK' | sed -E 's/^[0-9]+ +[0-9:.]+ //; s/= [0-9]+$//' | sort | uniq -c | sort -rn; } > "$OUT/network.txt"
{ echo "# every request the page made in Chromium, in order"; cat "$R/requests.txt" 2>/dev/null; } > "$OUT/requests.txt"
cp "$R/shot.png" "$OUT/shot.png" 2>/dev/null || true
true
