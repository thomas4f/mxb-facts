#!/bin/bash
# iNsane's 3D Model Converter v0.1 under Wine 11.23 with Wine Mono 11.3 (not Windows, and not Microsoft's .NET Framework;
# lab/plugin-test-host/setup.sh pins both), in the bubblewrap sandbox (lab/sandbox.sh: no network, nothing of the session
# visible), in a fresh Wine prefix. The zip's one program is started from its own folder for 60 s under strace (network,
# file and program calls) with nothing clicked, with a screenshot at 45 s and the open windows listed. Inside the sandbox,
# /etc/resolv.conf points at 127.0.0.1, where lab/plugin-test-host/src/dnslog.py writes each host name looked up to dns.txt
# and refuses it, so nothing resolves. The stage ends with wineserver -k.
# usage: run.sh <dmkrtz3DModelConverter_v0.1.zip> <scratch folder>   (LAB=<lab folder with plugin-test-host/build> to use another)
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="${LAB:-$(cd "$OUT/../../.." && pwd)}"
ZIP="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "$S/run" "$S/in" && mkdir -p "$S/run" "$S/in" && unzip -q -o "$ZIP" -d "$S/in/app"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all
WINEDLLOVERRIDES=mshtml= wineboot -i > boot.out 2>&1; wineserver -w
snap() { find wpfx/drive_c -type f | sort > "files-$1.txt"; cp wpfx/user.reg "user-$1.reg"; cp wpfx/system.reg "system-$1.reg"; }
A="wpfx/drive_c/converter"; mkdir -p "$A" && cp -a "$2/app/." "$A/"
snap 1
xvfb-run -a -s "-screen 0 1280x800x24" bash -c 'cd "$0" && (strace -f -tt -e trace=network,openat,unlinkat,renameat2,mkdirat,execve -o "$1/strace-app.log" timeout 60 wine dmkrtz3DModelConverter.exe > "$1/app.out" 2>&1; echo "exit $?" >> "$1/app.out") & sleep 45; import -window root "$1/shot.png"; xdotool search --name "." getwindowname %@ > "$1/windows.txt" 2>&1; sleep 16; wineserver -k; wait' "$A" "$PWD"
snap 2
IN
echo "nameserver 127.0.0.1" > "$S/in/resolv.conf"
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" --ro "$LAB/plugin-test-host/src" --file "$S/in/resolv.conf" /etc/resolv.conf -- \
  bash -c 'python3 -I "$0/dnslog.py" "$1/dns.log" & sleep 1; bash "$2/inside.sh" "$1" "$2"' "$LAB/plugin-test-host/src" "$S/run" "$S/in"
R="$S/run"
f() { comm -13 "$R/files-$1.txt" "$R/files-$2.txt" | sed 's|^wpfx/drive_c/||' | grep -vE '^windows/(Temp|Installer)/|AppData/Local/Temp/' || true; }
net() { grep -E 'connect\(|sendto\(|bind\(|listen\(|socket\(AF_INET' "$1" | grep -v 'AF_UNIX' | sed -E 's/^[0-9]+ +([0-9:.]+ )?//' | sort | uniq -c | sort -rn || true; }
{ echo "# app (Wine's fixme/warn lines left out)"; grep -vE '^[0-9a-f]{4}:(fixme|warn)|^ALSA lib' "$R/app.out" | head -80
  echo "# windows open at 45 s"; cat "$R/windows.txt"
  echo "# programs started"; grep -oE 'execve\("[^"]+"' "$R/strace-app.log" | sort | uniq -c; } > "$OUT/log.txt"
{ echo "# files written while it ran (drive C:, temporary files left out)"; f 1 2; } > "$OUT/app-files.txt"
{ for h in user system; do echo "## $h.reg: keys added or changed while it ran (values left out)"; diff "$R/$h-1.reg" "$R/$h-2.reg" | grep '^> \[' | sed -E 's/ [0-9]+$//' | sort -u || true; done; } > "$OUT/app-registry.txt"
{ echo "# network calls (strace), local (AF_UNIX) sockets left out"; net "$R/strace-app.log"; } > "$OUT/network.txt"
{ echo "# host names looked up (dnslog.py; none resolved)"; cut -d" " -f2- "$R/dns.log" 2>/dev/null | sort | uniq -c; } > "$OUT/dns.txt"
[ -f "$R/shot.png" ] && cp "$R/shot.png" "$OUT/shot.png"
true
