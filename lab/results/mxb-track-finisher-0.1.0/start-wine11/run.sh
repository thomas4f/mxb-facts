#!/bin/bash
# MXB Track Finisher 0.1.0 under Wine 11.23 (not Windows; lab/plugin-test-host/setup.sh pins it), in the bubblewrap
# sandbox (lab/sandbox.sh: no network, nothing of the session visible), in a fresh Wine prefix. The release's one file,
# `MXB.Track.Finisher.0.1.0.exe`, is electron-builder's portable stub (NSIS): it unpacks the app into a temporary folder and
# starts it, with nothing to install. It is started twice for 150 s each, as a player would double-click it, under strace
# (network calls, programs started), with nothing clicked, and a screenshot at 120 s; after the second start's screenshot its
# window is closed (xdotool windowclose, as its close button does) and 20 s later what is left is listed; Chromium's --no-sandbox is passed on
# (without it Chromium's GPU process fails inside its own sandbox under Wine; the flag changes only Chromium's process
# sandbox). The files it wrote on drive C: and the registry keys it added are listed after each start; the temporary folder
# is listed too. Inside the sandbox, /etc/resolv.conf points at 127.0.0.1, where lab/plugin-test-host/src/dnslog.py writes
# each host name looked up to dns.txt and refuses it, so nothing resolves. No Steam, no game and no PiBoSo tools are
# installed. Each start ends with wineserver -k.
# usage: run.sh <MXB.Track.Finisher.0.1.0.exe> <scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="$(cd "$OUT/../../.." && pwd)"
EXE="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "$S/run" "$S/in" && mkdir -p "$S/run" "$S/in" && cp "$EXE" "$S/in/MXB.Track.Finisher.0.1.0.exe"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all WINEDLLOVERRIDES=mscoree,mshtml=
wineboot -i > boot.out 2>&1; wineserver -w
D="wpfx/drive_c/users/$(whoami)/Downloads"; mkdir -p "$D"; cp "$2/MXB.Track.Finisher.0.1.0.exe" "$D/"
snap() { find wpfx/drive_c -type f | sort > "files-$1.txt"; cp wpfx/user.reg "user-$1.reg"; cp wpfx/system.reg "system-$1.reg"; }
snap 0
for n in 1 2; do echo "# start $n" >> app.out
xvfb-run -a -s "-screen 0 1280x900x24" bash -c '(cd "$(dirname "$0")" && strace -f -tt -e trace=network,execve -o "$2/strace-app-$1.log" timeout 150 wine "$0" --no-sandbox >> "$2/app.out" 2>&1; echo "exit $?" >> "$2/app.out") & sleep 120; import -window root "$2/shot-$1.png"; xdotool search --name "." getwindowname %@ > "$2/windows-$1.txt" 2>&1; if [ "$1" = 2 ]; then for w in $(xdotool search --name "^MXB Track Finisher$"); do xdotool windowclose $w; done; sleep 20; fi; wineserver -k; wait' "$PWD/$D/MXB.Track.Finisher.0.1.0.exe" $n "$PWD"
snap $n; done
cat strace-app-*.log > strace-app.log
IN
echo "nameserver 127.0.0.1" > "$S/in/resolv.conf"
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" --ro "$LAB/plugin-test-host/src" --file "$S/in/resolv.conf" /etc/resolv.conf -- \
  bash -c 'python3 -I "$0/dnslog.py" "$1/dns.log" & sleep 1; bash "$2/inside.sh" "$1" "$2"' "$LAB/plugin-test-host/src" "$S/run" "$S/in"
R="$S/run"
f() { comm -13 "$R/files-$1.txt" "$R/files-$2.txt" | sed 's|^wpfx/drive_c/||' || true; }
net() { grep -E 'connect\(|sendto\(|bind\(|listen\(|socket\(AF_INET' "$1" | grep -v 'AF_UNIX' | sed -E 's/^[0-9]+ +([0-9:.]+ )?//' | sort | uniq -c | sort -rn || true; }
{ echo "# app output (Wine and Chromium error lines left out)"; grep -vE '^[0-9a-f]{4}:(fixme|warn|err)|^\[[0-9]+:[0-9/.]+:(ERROR|FATAL|WARNING)|^ALSA lib' "$R/app.out" | head -80
  for n in 1 2; do echo "# windows open at 120 s, start $n"; cat "$R/windows-$n.txt"; done
  echo "# programs started (both starts)"; grep -oE 'execve\("[^"]+"' "$R/strace-app.log" | sed 's|/[^"]*/run/wpfx|<prefix>|' | sort | uniq -c; } > "$OUT/log.txt"
short() { sed -E 's|^users/[^/]+/|users/<user>/|; s|(AppData/Local/Temp/)[^/]+/.*|\1<random folder>/|; s|(AppData/Roaming/mxb-track-finisher/[^/]+)/.*|\1/|' | sort | uniq -c; }
{ echo "# files added on drive C: by the first start (count, path; a folder ending in / stands for the files in it)"; f 0 1 | short
  echo; echo "# files added on drive C: by the second start, whose window was closed before it ended"; f 1 2 | short
  echo; echo "# files the two starts left on drive C: compared with the fresh prefix (the copy in Downloads left out)"; f 0 2 | grep -v '/Downloads/' | short; } > "$OUT/files.txt"
{ for h in user system; do echo "## $h.reg: keys added or changed by the two starts (values left out; Wine fills its certificate store on first use)"; diff "$R/$h-0.reg" "$R/$h-2.reg" | grep '^> \[' | sed -E 's/ [0-9]+$//' | sort -u || true; done; } > "$OUT/registry.txt"
{ echo "# network calls (strace, both starts), local (AF_UNIX) sockets left out"; net "$R/strace-app.log"; } > "$OUT/network.txt"
{ echo "# host names looked up (dnslog.py; none resolved)"; cut -d" " -f2- "$R/dns.log" 2>/dev/null | sort | uniq -c; } > "$OUT/dns.txt"
S1="$(find "$R/wpfx/drive_c/users" -path '*AppData/Roaming/mxb-track-finisher/settings.json' | head -1)"; { echo "# AppData/Roaming/mxb-track-finisher/settings.json after both starts"; [ -n "$S1" ] && cat "$S1"; echo; } > "$OUT/settings.txt"
for n in 1 2; do [ -f "$R/shot-$n.png" ] && cp "$R/shot-$n.png" "$OUT/shot-$n.png"; done
true
