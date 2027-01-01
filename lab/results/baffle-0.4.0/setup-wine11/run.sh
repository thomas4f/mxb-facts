#!/bin/bash
# Baffle 0.4.0's Windows installer under Wine 11.23 (not Windows; lab/plugin-test-host/setup.sh pins it), in the bubblewrap
# sandbox (lab/sandbox.sh: no network, nothing of the session visible), in a fresh Wine prefix, silently (/S, the Nullsoft
# installer's own switch), under strace. Host names looked up are logged and refused by lab/plugin-test-host/src/dnslog.py.
# Stage 1: the installer as it is. Wine has no WebView2, the Microsoft part that shows the app's window, and without a
# network the installer can't fetch it. Stage 2: the registry value by which the installer recognises an installed WebView2 is
# set by this script (a stand-in; WebView2 itself isn't there), and the installer runs again. Stage 3: the installed app is
# started once; without WebView2 it can't show its window. Stage 4: its uninstaller, silently. Files on drive C: and registry
# lines are compared after each stage. Stage 0, before them in a prefix of its own: the installer once more, with every host
# name answered with 127.0.0.1, where this script listens on ports 80 and 443 and answers a plain web request with a
# stand-in program (built here with MinGW; it only writes C:\standin-ran.txt), to see how the installer fetches WebView2's
# setup and whether it checks it before running it (webview2.txt).
# usage: run.sh <Baffle_0.4.0_x64-setup.exe> <scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="${LAB:-$(cd "$OUT/../../.." && pwd)}"
EXE="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "${S:?}/run" "${S:?}/in" && mkdir -p "$S/run" "$S/in" && cp "$EXE" "$S/in/setup.exe"
printf '#include <windows.h>\nint WINAPI WinMain(HINSTANCE a,HINSTANCE b,LPSTR c,int d){HANDLE h=CreateFileA("C:\\\\standin-ran.txt",GENERIC_WRITE,0,0,CREATE_ALWAYS,0,0);DWORD n;LPSTR l=GetCommandLineA();WriteFile(h,l,lstrlenA(l),&n,0);CloseHandle(h);return 0;}\n' > "$S/in/standin.c"
x86_64-w64-mingw32-gcc -mwindows -O2 -o "$S/in/standin.exe" "$S/in/standin.c"
cat > "$S/in/serve.py" <<'PY'
# answers every host name with 127.0.0.1, and logs what connects to ports 80 and 443; port 80 answers with standin.exe
import socket, sys, threading
log = open(sys.argv[1], 'a', buffering=1); body = open(sys.argv[2], 'rb').read()
def dns():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.bind(('127.0.0.1', 53))
    while True:
        d, a = s.recvfrom(2048); i = 12; name = []
        while d[i]: name.append(d[i+1:i+1+d[i]].decode('ascii', 'replace')); i += 1 + d[i]
        q = d[12:i+5]; v4 = d[i+1:i+3] == b'\0\1'; log.write('host name looked up: ' + '.'.join(name) + '\n')
        s.sendto(d[:2] + b'\x81\x80\0\1' + (b'\0\1' if v4 else b'\0\0') + b'\0\0\0\0' + q + (b'\xc0\x0c\0\1\0\1\0\0\0\x3c\0\4\x7f\0\0\1' if v4 else b''), a)
def tcp(port):
    s = socket.socket(); s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1); s.bind(('127.0.0.1', port)); s.listen()
    while True:
        c, _ = s.accept(); c.settimeout(10)
        try: d = c.recv(4096)
        except OSError: d = b''
        log.write(f'connection to port {port}, first bytes: {d!r}\n')
        if port == 80: c.sendall(b'HTTP/1.0 200 OK\r\nContent-Length: %d\r\n\r\n' % len(body) + body)
        c.close()
threading.Thread(target=dns, daemon=True).start(); threading.Thread(target=tcp, args=(80,), daemon=True).start(); tcp(443)
PY
cat > "$S/in/inside0.sh" <<'IN'
cd "$1"; export WINEPREFIX=$PWD/wpfx0 WINEDEBUG=-all WINEDLLOVERRIDES=mscoree,mshtml=
python3 -I "$2/serve.py" webview2.log "$2/standin.exe" & sleep 1
wineboot -i > /dev/null 2>&1; wineserver -w
xvfb-run -a -s "-screen 0 1280x800x24" timeout 60 wine "$2/setup.exe" /S > /dev/null 2>&1; echo "the installer's exit code: $?" >> webview2.log
if [ -f wpfx0/drive_c/standin-ran.txt ]; then echo "the stand-in ran, started as: $(cat wpfx0/drive_c/standin-ran.txt)"; else echo "the stand-in did not run"; fi >> webview2.log
wineserver -k; kill %1
IN
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all WINEDLLOVERRIDES=mscoree,mshtml= IN=$2
wineboot -i > boot.out 2>&1; wineserver -w
snap() { wineserver -k; wineserver -w; find wpfx/drive_c -type f | sort > "files-$1.txt"; cp wpfx/user.reg "user-$1.reg"; cp wpfx/system.reg "system-$1.reg"; }
# stage <n> <seconds before the picture> <program> [args]
stage() { export N=$1 T=$2; shift 2
  xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(strace -f -tt -s 200 -e trace=network,openat,unlinkat,renameat2,mkdirat,execve -o strace-$N.log timeout 60 wine "$@" > app-$N.out 2>&1; echo "exit $?" >> app-$N.out) & sleep $T; import -window root shot-$N.png; xdotool search --name "." getwindowname %@ > windows-$N.txt 2>&1; wineserver -k; wait' _ "$@"; snap $N; }
snap 0
stage 1 25 "$IN/setup.exe" /S
wine reg add 'HKCU\Software\Microsoft\EdgeUpdate\Clients\{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}' /v pv /t REG_SZ /d 999.0.0.0 /f > /dev/null 2>&1; snap 1
stage 2 25 "$IN/setup.exe" /S
A=$(find wpfx/drive_c/users -path '*/AppData/Local/*' -iname baffle.exe | head -1); echo "$A" > installed.txt; (cd "$(dirname "$A")" && sha256sum *) >> installed.txt
stage 3 20 "$A"
stage 4 20 "$(dirname "$A")/uninstall.exe" /S
IN
echo "nameserver 127.0.0.1" > "$S/in/resolv.conf"
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" --file "$S/in/resolv.conf" /etc/resolv.conf -- bash "$S/in/inside0.sh" "$S/run" "$S/in" &
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" --ro "$LAB/plugin-test-host/src" --file "$S/in/resolv.conf" /etc/resolv.conf -- \
  bash -c 'python3 -I "$0/dnslog.py" "$1/dns.log" & sleep 1; bash "$2/inside.sh" "$1" "$2"' "$LAB/plugin-test-host/src" "$S/run" "$S/in"
wait
R="$S/run"
"$LAB/copy-out-check.sh" "$R" webview2.log 'dns.log' 'files-*.txt' '*.reg' 'strace-*.log' 'app-*.out' 'windows-*.txt' 'shot-*.png' installed.txt
you() { sed -E 's#(users[\\/]+)[^\\/]+([\\/])#\1<you>\2#g'; }
f() { comm -$3 "$R/files-$1.txt" "$R/files-$2.txt" | sed 's|^[[:space:]]*wpfx/drive_c/||' || true; }
reg() { for h in user system; do echo "## $h.reg: lines added"; diff "$R/$h-$1.reg" "$R/$h-$2.reg" | grep '^>' | grep -vE '^> #time|^> \[.*\] [0-9]+$' || true; echo "## $h.reg: lines removed"; diff "$R/$h-$1.reg" "$R/$h-$2.reg" | grep '^<' | grep -vE '^< #time|^< \[.*\] [0-9]+$' || true; done; }
cp "$R/webview2.log" "$OUT/webview2.txt"
W=("" "the installer (/S), no WebView2, no network" "the installer (/S) again, WebView2's registry value set by this script" "the installed app, started once" "the uninstaller (/S)")
{ for n in 1 2 3 4; do echo "# stage $n: ${W[$n]}"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/app-$n.out" | head -30; echo "## windows at the picture"; cat "$R/windows-$n.txt"; echo "## programs started"; grep -ohE 'execve\("[^"]+"' "$R/strace-$n.log" | sed "s#$R/##; s#$S/in/##" | sort | uniq -c; echo; done; echo "# the installed files (SHA-256)"; cat "$R/installed.txt"; } | you > "$OUT/log.txt"
{ for n in 1 2 3 4; do echo "# stage $n: ${W[$n]}: files added"; f $((n-1)) $n 13; echo "# files gone"; f $((n-1)) $n 23; echo; done; echo "# there after the uninstaller and not before the first stage"; f 0 4 13; } | you > "$OUT/files.txt"
{ for n in 1 2 3 4; do echo "# stage $n: ${W[$n]}"; reg $((n-1)) $n; echo; done; } | you > "$OUT/registry.txt"
{ echo "# network calls (strace), local sockets and Wine's interface queries left out"; for n in 1 2 3 4; do echo "## stage $n"; grep -hE 'connect\(|sendto\(|bind\(|listen\(' "$R/strace-$n.log" | grep -E 'AF_INET|listen\(' | sed -E 's/^[0-9]+ +[0-9:.]+ //' | sort | uniq -c | sort -rn || true; done; echo "# host names looked up, all stages (none resolved)"; cut -d" " -f2- "$R/dns.log" | sort | uniq -c; } > "$OUT/network.txt"
n=3; convert "$R/shot-$n.png" -strip "$OUT/shot-$n.png"
