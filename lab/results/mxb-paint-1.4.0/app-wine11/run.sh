#!/bin/bash
# MXB Paint 1.4.0 under Wine 11.23 (not Windows; lab/plugin-test-host/setup.sh pins it), in the bubblewrap sandbox
# (lab/sandbox.sh: no network but loopback, nothing of the session visible), in a fresh Wine prefix, under strace
# (network, file and program-start calls). "MXB Paint Setup.exe" is a Go program that installs itself and is also the
# app: it serves its page on 127.0.0.1:47821 and opens it in an Edge app window. Edge and PowerShell don't exist under
# Wine, so stand-ins (stub.c, built here with MinGW) are put where Edge installs and in C:\windows\system32; each only
# writes the command line it was started with, and what it is given on its input, to C:\stub-<name>.txt and stops.
# Three stages, each answering every message box with Enter (its default button): 1. the setup (its "Continue?" and
# "Open MXB Paint now?"), which then starts the app; while the app runs, the run asks its web server from inside the
# sandbox with curl what the page would ask and what a page on another site might (as for Beta v0.1), and loads the page
# in Playwright's Chromium (Linux, headless; not Edge on Windows). 2. The uninstall, started with the UninstallString the
# setup wrote to the registry. A made-up MX Bikes folder is made under Documents first, as for Beta v0.1.
# Between them, stage 1b tries its update (after removing the "lastcheck" file stage 1's quiet check wrote): the installed app is started again with MXB_UPDATE_URL (a name in the program)
# pointing at a server inside the sandbox (python3 -m http.server on 127.0.0.1:8765) that offers a page marked
# <!--MXBVER:9.9.9--> (its own page with the mark raised) with a line of its own, the run asks /api/update, then asks the app's own page again to see which page
# it serves; then the app is started once more without MXB_UPDATE_URL and its page asked again. The sandbox has no network,
# so its default update source (a Google Drive file) can't be reached.
# Kept per stage: files written and removed, registry lines added and removed, programs started, the stand-ins' lines.
# usage: run.sh <"MXB Paint Setup.exe"> <scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="${LAB:-$(cd "$OUT/../../.." && pwd)}"
EXE="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "$S/run" "$S/in" && mkdir -p "$S/run" "$S/in" && cp "$EXE" "$S/in/setup.exe" && cp "$OUT/page.js" "$S/in/page.js"
cat > "$S/in/stub.c" <<'C'
#include <windows.h>
int WINAPI wWinMain(HINSTANCE a, HINSTANCE b, PWSTR c, int d) {
  WCHAR me[MAX_PATH], out[MAX_PATH + 32]; GetModuleFileNameW(NULL, me, MAX_PATH);
  LPWSTR base = me + lstrlenW(me); while (base > me && base[-1] != L'\\') base--;
  wsprintfW(out, L"C:\\stub-%s.txt", base);
  HANDLE h = CreateFileW(out, FILE_APPEND_DATA, 0, NULL, OPEN_ALWAYS, 0, NULL);
  LPWSTR l = GetCommandLineW(); DWORD n; char buf[65536];
  WriteFile(h, l, lstrlenW(l) * 2, &n, NULL); WriteFile(h, L"\r\n", 4, &n, NULL);
  int argc; LPWSTR *argv = CommandLineToArgvW(l, &argc);  // a script given with -File: keep its text (UTF-16 here, as read)
  for (int i = 1; i + 1 < argc; i++) if (!lstrcmpiW(argv[i], L"-File")) {
    HANDLE f = CreateFileW(argv[i + 1], GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_DELETE, NULL, OPEN_EXISTING, 0, NULL);
    if (f != INVALID_HANDLE_VALUE) { WriteFile(h, L"--- script:\r\n", 26, &n, NULL);
      while (ReadFile(f, buf, sizeof buf, &n, NULL) && n) { WCHAR w[65536]; int k = MultiByteToWideChar(CP_UTF8, 0, buf, n, w, 65536); DWORD m; WriteFile(h, w, k * 2, &m, NULL); }
      CloseHandle(f); WriteFile(h, L"\r\n--- end of script\r\n", 42, &n, NULL); }
  }
  CloseHandle(h);
  if (!lstrcmpiW(base, L"msedge.exe")) Sleep(100000);  // the app may wait on its browser window, so the stand-in stays a while
  return 0;
}
C
x86_64-w64-mingw32-gcc -municode -mwindows -O2 -o "$S/in/msedge.exe" "$S/in/stub.c" -lshell32
cp "$S/in/msedge.exe" "$S/in/powershell.exe"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all WINEDLLOVERRIDES="powershell.exe=n"  # Wine has a built-in powershell.exe: use the stand-in
wineboot -i > boot.out 2>&1; wineserver -w
mkdir -p app && cp "$2/setup.exe" "app/MXB Paint Setup.exe"
D="wpfx/drive_c/Program Files (x86)/Microsoft/Edge/Application"; mkdir -p "$D"; cp "$2/msedge.exe" "$D/msedge.exe"
cp "$2/powershell.exe" wpfx/drive_c/windows/system32/powershell.exe
mkdir -p wpfx/drive_c/windows/system32/WindowsPowerShell/v1.0 && cp "$2/powershell.exe" wpfx/drive_c/windows/system32/WindowsPowerShell/v1.0/powershell.exe
DOC=$(find wpfx/drive_c/users -maxdepth 2 -name Documents -type d | grep -vE "/(Public|Default)/" | head -1)
P="$DOC/PiBoSo/MX Bikes/mods/bikes"; mkdir -p "$P/TestBike/paints" "$P/OtherBike"
printf 'not a real paint, a test file\n' > "$P/TestBike/paints/test.pnt"; printf 'canary: outside the MX Bikes folder\n' > "$DOC/canary.txt"
snap() { find wpfx/drive_c -type f | sort > "files-$1.txt"; cp wpfx/user.reg "user-$1.reg"; cp wpfx/system.reg "system-$1.reg"; }
# enter <seconds>: presses Enter in every window for that long, every 2 s, and logs each window's title once.
enter() { local end=$((SECONDS + $1)); while [ $SECONDS -lt $end ]; do for w in $(xdotool search --onlyvisible --name '.' 2>/dev/null); do t=$(xdotool getwindowname $w 2>/dev/null); grep -qxF "$t" windows.txt 2>/dev/null || echo "$t" >> windows.txt; xdotool windowfocus $w 2>/dev/null; xdotool key --window $w Return 2>/dev/null; done; sleep 2; done; }
snap 0
U=http://127.0.0.1:47821
q() { echo "### $1"; shift; curl -s -m 10 -i "$@" 2>&1 | tr -d '\r' | sed -E 's/^(Date): .*/\1: (date)/'; echo; }
cat > stage.sh <<'ST'
set -u
. ./fns.sh
echo '# stage 1: setup' >> windows.txt
(strace -f -tt -e trace=network,openat,unlinkat,renameat2,mkdirat,execve -o strace-setup.log timeout 300 wine "app/MXB Paint Setup.exe" > setup.out 2>&1; echo "exit $?" >> setup.out) &
enter 150 &  # answers the setup's questions while the app is asked
for i in $(seq 100); do curl -s -m 2 -o /dev/null $U/api/ping && break; sleep 2; done  # the app starts after "Open MXB Paint now?"
{ q "GET /api/ping" $U/api/ping
  q "GET /api/info" $U/api/info
  q "GET /api/paints (bike, TestBike)" "$U/api/paints?kind=bike&model=TestBike"
  q "GET /api/read (bike, TestBike, test.pnt)" "$U/api/read?kind=bike&model=TestBike&file=test.pnt"
  { printf 'PNT\0'; head -c 104 /dev/zero; } > pnt.bin
  q "POST /api/save (bike, OtherBike, lab.pnt), body a 108-byte paint header" -X POST --data-binary @pnt.bin "$U/api/save?kind=bike&model=OtherBike&file=lab.pnt&overwrite=0"
  q "POST /api/save, the same file again without overwrite" -X POST --data-binary @pnt.bin "$U/api/save?kind=bike&model=OtherBike&file=lab.pnt&overwrite=0"
  q "GET /api/read, file name leaving the folder (../../../../../canary.txt)" "$U/api/read?kind=bike&model=TestBike&file=..%2F..%2F..%2F..%2F..%2Fcanary.txt"
  q "POST /api/save, file name leaving the folder" -X POST --data-binary @pnt.bin "$U/api/save?kind=bike&model=OtherBike&file=..%2F..%2F..%2F..%2F..%2Flab-escape.pnt&overwrite=1"
  q "GET /api/info with Origin: http://example.com" -H 'Origin: http://example.com' $U/api/info
  q "POST /api/save with Origin: http://example.com" -H 'Origin: http://example.com' -X POST --data-binary @pnt.bin "$U/api/save?kind=bike&model=OtherBike&file=cross.pnt&overwrite=1"
  q "GET /api/info with Host: example.com:47821" -H 'Host: example.com:47821' $U/api/info
} > api.txt
NODE_PATH="$PW" "$NODE/bin/node" "$IN/page.js" "$PWD" > page.out 2>&1
q "GET /api/update (asked as its Check for updates button does)" $U/api/update >> api.txt
wineserver -k; sleep 2
ST
cat > stage1b.sh <<'ST'
set -u
. ./fns.sh
echo '# stage 1b: update from a server in the sandbox' >> windows.txt
# The page offered: the app's own 1.4.0 page, cut from the setup, with its version mark raised to 9.9.9 and a line of the
# run's own after it (a made-up page is refused: the app takes only a file over 50,000 bytes with the version mark and
# its canvas, lab/evidence/mxb-paint-1.4.0/looks-like-app.txt).
mkdir -p upd && python3 -I -c "
import sys; b = open(sys.argv[1], 'rb').read(); s = b.index(b'<!DOCTYPE html>'); e = b.index(b'</html>', s) + 7
open('upd/update.html', 'wb').write(b[s:e].replace(b'<!--MXBVER:1.4.0-->', b'<!--MXBVER:9.9.9-->\\n<!-- LAB-UPDATE-PAGE: not the real app -->', 1))" "$IN/setup.exe"
sha256sum upd/update.html > update-offered.txt
(cd upd && exec python3 -m http.server 8765 --bind 127.0.0.1 > ../httpd.log 2>&1) &
sleep 2
APP=$(find wpfx/drive_c/users -path '*/AppData/Local/Programs/MXB Paint/MXB Paint.exe' | head -1)
# The page's quiet check in stage 1 wrote the app's "lastcheck" file, after which a quiet check skips the download for a
# while; remove it, so the quiet check below is the one a player gets on a fresh start.
find wpfx/drive_c/users -path '*/AppData/Local/MXB Paint/lastcheck' -print -delete > lastcheck-removed.txt
(MXB_UPDATE_URL=http://127.0.0.1:8765/update.html strace -f -tt -e trace=network,openat,unlinkat,renameat2,mkdirat,execve -o strace-update.log timeout 120 wine "$APP" > update.out 2>&1; echo "exit $?" >> update.out) &
for i in $(seq 60); do curl -s -m 2 -o /dev/null $U/api/ping && break; sleep 2; done
{ q "GET / before the update (its title and version marker)" $U/ | grep -E '^###|^HTTP|MXBVER|LAB-UPDATE-PAGE' 
  q "GET /api/update?auto=1 (as the page asks 2.5 s after it opens)" "$U/api/update?auto=1"
  sleep 3
  q "GET / after the update (its title and version marker)" $U/ | grep -E '^###|^HTTP|MXBVER|LAB-UPDATE-PAGE'
  q "GET /api/update (asked again, as its Check for updates button does)" "$U/api/update"
} > api-update.txt
wineserver -k; sleep 2
kill %1 2>/dev/null
# Then the app started once more, as a player would, without MXB_UPDATE_URL: which page does it serve now?
(strace -f -tt -e trace=network,openat -o strace-restart.log timeout 120 wine "$APP" > restart.out 2>&1; echo "exit $?" >> restart.out) &
for i in $(seq 60); do curl -s -m 2 -o /dev/null $U/api/ping && break; sleep 2; done
{ q "GET / after a restart without MXB_UPDATE_URL (its title and version marker)" $U/ | grep -E '^###|^HTTP|MXBVER|LAB-UPDATE-PAGE'
  q "GET /api/update?auto=1 after the restart (default source, no network in the sandbox)" "$U/api/update?auto=1"
} >> api-update.txt
wineserver -k; sleep 2
ST
cat > fns.sh <<FN
U=$U; PW="$3"; NODE="$4"; IN="$2"
$(declare -f enter q)
FN
export PW="$3" NODE="$4" IN="$2"
xvfb-run -a -s "-screen 0 1280x800x24" bash stage.sh
snap 1
xvfb-run -a -s "-screen 0 1280x800x24" bash stage1b.sh
snap 1b
(cd wpfx/drive_c/users && for d in */AppData/Local/Programs/"MXB Paint"; do (cd "$d" && sha256sum *); done) > installed.txt
UN=$(python3 -I -c "
t = open('wpfx/user.reg', encoding='utf-8', errors='replace').read()
sec = t.split('Uninstall\\\\\\\\MXB Paint]', 1)[1].split('\\n[', 1)[0] if 'Uninstall\\\\\\\\MXB Paint]' in t else ''
line = next((l for l in sec.splitlines() if l.startswith('\"UninstallString\"=')), '')
v = line.split('=', 1)[1][1:-1] if line else ''
print(v.replace('\\\\\\\\', '\\x00').replace('\\\\\"', '\"').replace('\\x00', '\\\\'))")
echo "$UN" > uninstall-string.txt
cat > stage2.sh <<'ST'
set -u
. ./fns.sh
echo '# stage 2: uninstall' >> windows.txt
UN=$(cat uninstall-string.txt)
if [ -n "$UN" ]; then
  X=$(printf '%s' "$UN" | sed -E 's/^"([^"]+)".*/\1/'); A=$(printf '%s' "$UN" | sed -E 's/^"[^"]+" ?//')
  (strace -f -tt -s 400 -e trace=network,openat,unlinkat,renameat2,mkdirat,execve -o strace-uninstall.log timeout 90 wine "$X" $A > uninstall.out 2>&1; echo "exit $?" >> uninstall.out) &
  enter 40; wait
fi
wineserver -k
ST
xvfb-run -a -s "-screen 0 1280x800x24" bash stage2.sh
snap 2
IN
NODE=$(dirname "$(dirname "$(command -v node)")"); PW=$(dirname "$(dirname "$(node -e "console.log(require.resolve('playwright'))")")")
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" --ro "$NODE" --ro "$PW" --ro /opt/pw-browsers --env PLAYWRIGHT_BROWSERS_PATH=/opt/pw-browsers \
  -- bash "$S/in/inside.sh" "$S/run" "$S/in" "$PW" "$NODE"
R="$S/run"
f() { comm -$3 "$R/files-$1.txt" "$R/files-$2.txt" | sed 's|^wpfx/drive_c/||' | grep -vE '^windows/(Temp|Installer)/|AppData/Local/Temp/' || true; }
reg() { for h in user system; do echo "## $h.reg: lines added"; diff "$R/$h-$1.reg" "$R/$h-$2.reg" | grep '^>' | grep -vE '^> #time|^> \[.*\] [0-9]+$' || true; echo "## $h.reg: lines removed"; diff "$R/$h-$1.reg" "$R/$h-$2.reg" | grep '^<' | grep -vE '^< #time|^< \[.*\] [0-9]+$' || true; done; }
you() { sed -E 's#users([\\/]+)[^\\/]+([\\/])#users\1<you>\2#g'; }
stub() { for x in "$R"/wpfx/drive_c/stub-*.txt; do [ -f "$x" ] && { echo "## $(basename "$x")"; iconv -f UTF-16LE -t UTF-8 "$x" 2>/dev/null | tr -d '\r' || cat "$x"; }; done; }
{ echo "# message boxes and windows seen, by stage"; cat "$R/windows.txt"
  echo; echo "# setup output"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/setup.out"
  echo; echo "# uninstall: the UninstallString the setup registered, and its output"; cat "$R/uninstall-string.txt"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/uninstall.out" 2>/dev/null
  echo; echo "# programs started (setup and app)"; grep -ohE 'execve\("[^"]+"' "$R/strace-setup.log" | sort | uniq -c
  echo "# programs started (uninstall)"; grep -ohE 'execve\("[^"]+"' "$R/strace-uninstall.log" 2>/dev/null | sort | uniq -c
  echo "# Windows command lines the uninstall started (Wine passes them to its preloader)"; grep -oE '"cmd", "/c", "[^]]*' "$R/strace-uninstall.log" 2>/dev/null | sort -u || true
  echo; echo "# the stand-ins (Edge, PowerShell): command lines and input"; stub
  echo; echo "# page run (Chromium)"; cat "$R/page-log.txt" 2>/dev/null; cat "$R/page.out"
  echo; echo "# stage 1b: the page offered (SHA-256), the server's log, the app's output"; echo "lastcheck removed:"; sed "s#/users/[^/]*/#/users/<you>/#" "$R/lastcheck-removed.txt"; cat "$R/update-offered.txt"; cat "$R/httpd.log"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/update.out"
  echo; echo "# stage 1b, the restart without MXB_UPDATE_URL: the app's output"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/restart.out"; } | you > "$OUT/log.txt"
you < "$R/api.txt" > "$OUT/api.txt"
you < "$R/api-update.txt" > "$OUT/api-update.txt"
{ echo "# files written by the setup and the app (drive C:, temporary files left out)"; f 0 1 13; echo; echo "# files written in stage 1b (the update)"; f 1 1b 13; echo; echo "# SHA-256 of the files the setup installed"; cat "$R/installed.txt"; echo; echo "# files removed by the uninstall"; f 1b 2 23; echo; echo "# files left after the uninstall that weren't there before the setup"; f 0 2 13; } | you > "$OUT/files.txt"
{ echo "# setup and app"; reg 0 1; echo; echo "# uninstall"; reg 1 2; } | you > "$OUT/registry.txt"
{ echo "# network calls (strace), local sockets (AF_UNIX) and Wine's interface queries (AF_NETLINK) left out"; cat "$R"/strace-*.log | grep -hE 'connect\(|sendto\(|bind\(|listen\(' | grep -vE 'AF_UNIX|AF_NETLINK' | sed -E 's/^[0-9]+ +[0-9:.]+ //; s/= [0-9]+$//' | sort | uniq -c | sort -rn; } > "$OUT/network.txt"
{ echo "# every request the page made in Chromium, in order"; cat "$R/requests.txt" 2>/dev/null; } > "$OUT/requests.txt"
cp "$R/shot.png" "$OUT/shot.png" 2>/dev/null || true
