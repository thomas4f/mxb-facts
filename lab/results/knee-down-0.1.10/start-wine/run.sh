#!/bin/bash
# Knee Down 0.1.10 under Wine 11.23 (not Windows; lab/plugin-test-host/setup.sh pins it), in the bubblewrap sandbox
# (lab/sandbox.sh: no network, nothing of the session visible), in a fresh Wine prefix. The installer KneeDown.exe
# (electron-builder's NSIS installer) stops under Wine: silently (/S) it ends with exit code 2 having written nothing, and
# with its dialogs it stops at "Knee Down is running. Click OK to close it." though nothing of it runs (its check for a
# running copy goes wrong under Wine; shot-installer.png). Its dialogs are answered with Enter every 20 s, which keeps
# what each offers first (shot-installer-1.png and -2.png: who it installs for, and where). So the app is copied from the installer's own archive
# ($PLUGINSDIR\app-64.7z, unpacked with 7-Zip) into the folder the installer offers, AppData\Local\Programs\KneeDown.
# Then a stand-in GP Bikes mods folder is made in Documents (the folders the app requires: bikes, misc, rider, tracks,
# tyres) holding one test track, tracks\kdtest, with a centre line kdtest.tcl written here (two 100 m straights and two
# 180-degree bends of 50 m radius) and a picture preview.png standing for one its maker shipped (a 64x64 red square). The
# app's settings file (AppData\Roaming\client\config.json, which its Settings page writes) is given that mods folder,
# as a player does when it finds no Steam: under Wine its window draws only its frame and a loading sign (Chromium's
# drawing fails), so its own search for the folders, which runs from the window, doesn't get that far. The app is started
# for 150 s under strace (network and file calls) with nothing clicked, and started again (up to five starts) until it has
# drawn the test track's outline: it does that once its window reports it is ready to show, which under Wine happens at
# some starts and not others (log.txt counts the starts) and with Chromium's --no-sandbox (without it,
# Chromium's GPU process fails inside its own sandbox under Wine and the window stays white; the flag changes only
# Chromium's process sandbox), with a screenshot at 120 s; what it
# wrote is kept, with the test track's folder after the run (each file's SHA-256, so the red square can be told from what
# replaced it). Inside the sandbox, /etc/resolv.conf points at 127.0.0.1, where lab/plugin-test-host/src/dnslog.py
# writes each host name looked up to dns.txt and refuses it, so nothing resolves. No Steam and no game are installed. Each stage ends with wineserver -k.
# usage: run.sh <KneeDown.exe> <scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="$(cd "$OUT/../../.." && pwd)"
EXE="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "$S/run" "$S/in" && mkdir -p "$S/run" "$S/in" && cp "$EXE" "$S/in/setup.exe" && 7z x -y -o"$S/in/nsis" "$EXE" >/dev/null && 7z x -y -o"$S/in/app" "$S/in/nsis/\$PLUGINSDIR/app-64.7z" >/dev/null
convert -size 64x64 xc:red -define png:exclude-chunks=date,time "$S/in/preview.png"
printf 'x = 0\nz = 0\nangle = 0\nnumsegment = 4\nsegment0 {\ntype = 0\nlength = 100\n}\nsegment1 {\ntype = 1\nlength = 157.0796\nradius = 50\nangle = 180\n}\nsegment2 {\ntype = 0\nlength = 100\n}\nsegment3 {\ntype = 1\nlength = 157.0796\nradius = 50\nangle = 180\n}\n' > "$S/in/kdtest.tcl"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all
wineboot -i > boot.out 2>&1; wineserver -w
snap() { find wpfx/drive_c -type f | sort > "files-$1.txt"; cp wpfx/user.reg "user-$1.reg"; cp wpfx/system.reg "system-$1.reg"; }
snap 0
xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(timeout 300 wine "$0/setup.exe" /S > install.out 2>&1; echo "exit $?" >> install.out); wineserver -w' "$2"
xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(timeout 200 wine "$0/setup.exe" > install-dialogs.out 2>&1) & for i in 1 2 3 4; do sleep 20; import -window root shot-installer-$i.png; w=$(xdotool search --name "Knee Down Setup" | head -1); [ -n "$w" ] && { xdotool windowfocus $w; xdotool key --window $w Return; }; done; sleep 20; import -window root shot-installer.png; wineserver -k; wait' "$2"
snap 1
P="wpfx/drive_c/users/$(whoami)/AppData/Local/Programs/KneeDown"; mkdir -p "$P" && cp -a "$2/app/." "$P/"
snap 1a
M="wpfx/drive_c/users/$(whoami)/Documents/PiBoSo/GP Bikes/mods"
mkdir -p "$M/bikes" "$M/misc" "$M/rider" "$M/tyres" "$M/tracks/kdtest"
cp "$2/kdtest.tcl" "$2/preview.png" "$M/tracks/kdtest/"
(cd "$M/tracks/kdtest" && sha256sum * > "$1/kdtest-before.txt")
C="wpfx/drive_c/users/$(whoami)/AppData/Roaming/client"; mkdir -p "$C"
printf '{"paths":{"steam":null,"game":null,"mods":"C:\\\\users\\\\%s\\\\Documents\\\\PiBoSo\\\\GP Bikes\\\\mods","profile":null}}\n' "$(whoami)" > "$C/config.json"; cp "$C/config.json" config-before.json
snap 1b
APP="$P/KneeDown.exe"; echo "$APP" > app-path.txt
for n in 1 2 3 4 5; do echo "# start $n" >> app.out
xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(strace -f -tt -e trace=network,openat,unlinkat,renameat2,mkdirat,execve -o strace-app-$1.log timeout 150 wine "$0" --no-sandbox >> app.out 2>&1; echo "exit $?" >> app.out) & sleep 120; import -window root shot.png; xdotool search --name "." getwindowname %@ > windows.txt 2>&1; wineserver -k; wait' "$APP" $n
[ -f "$M/tracks/kdtest/trace.meta.json" ] && break; done; cat strace-app-*.log > strace-app.log
snap 2
(cd "$M/tracks/kdtest" && find . -type f | sort | while read f; do sha256sum "$f"; done > "$1/kdtest-after.txt")
cp "$M/tracks/kdtest/preview.png" kdtest-preview-after.png 2>/dev/null || true
cp "$M/tracks/kdtest/preview.original.png" kdtest-preview-original-after.png 2>/dev/null || true
IN
echo "nameserver 127.0.0.1" > "$S/in/resolv.conf"
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" --ro "$LAB/plugin-test-host/src" --file "$S/in/resolv.conf" /etc/resolv.conf -- \
  bash -c 'python3 -I "$0/dnslog.py" "$1/dns.log" & sleep 1; bash "$2/inside.sh" "$1" "$2"' "$LAB/plugin-test-host/src" "$S/run" "$S/in"
R="$S/run"
f() { comm -13 "$R/files-$1.txt" "$R/files-$2.txt" | sed 's|^wpfx/drive_c/||' | grep -vE '^windows/(Temp|Installer)/|AppData/Local/Temp/' || true; }
reg() { for h in user system; do echo "## $h.reg: lines added"; diff "$R/$h-$1.reg" "$R/$h-$2.reg" | grep '^>' | grep -vE '^> #time|^> \[.*\] [0-9]+$' || true; done; }
net() { grep -E 'connect\(|sendto\(|bind\(|listen\(|socket\(AF_INET' "$1" | grep -v 'AF_UNIX' | sed -E 's/^[0-9]+ +([0-9:.]+ )?//' | sort | uniq -c | sort -rn || true; }
{ echo "# installer, silently (/S)"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/install.out" | head -40;
  echo "# files the two installer runs wrote (drive C:, temporary files left out)"; f 0 1;
  echo "# settings file given to the app"; cat "$R/config-before.json";
  echo "# app: $(cat "$R/app-path.txt") (Chromium's own error lines left out)"; grep -vE '^[0-9a-f]{4}:(fixme|warn)|^\[[0-9]+:[0-9/.]+:(ERROR|FATAL|WARNING)|^ERR: |^ALSA lib|^  [a-z_A-Z]+(\(.*\))?[=:]' "$R/app.out" | head -150; echo "# windows open at 120 s"; cat "$R/windows.txt";
  echo "# programs the app started"; grep -oE 'execve\("[^"]+"' "$R/strace-app.log" | sort | uniq -c; } > "$OUT/log.txt"
{ echo "# files the app wrote while it ran (drive C:, temporary files left out)"; f 1b 2; } > "$OUT/app-files.txt"
{ for h in user system; do echo "## $h.reg: keys added or changed while the app ran (values left out; Wine fills its certificate store on first use)"; diff "$R/$h-1b.reg" "$R/$h-2.reg" | grep '^> \[' | sed -E 's/ [0-9]+$//' | sort -u || true; done; } > "$OUT/app-registry.txt"
{ echo "# the app's network calls (strace), local (AF_UNIX) sockets left out"; net "$R/strace-app.log"; } > "$OUT/network.txt"
{ echo "# host names looked up (dnslog.py; none resolved)"; cut -d" " -f2- "$R/dns.log" 2>/dev/null | sort | uniq -c; } > "$OUT/dns.txt"
{ echo "# the test track's folder before the app started (SHA-256, name)"; cat "$R/kdtest-before.txt"; echo; echo "# and after the run"; cat "$R/kdtest-after.txt"; } > "$OUT/test-track.txt"
for x in shot shot-installer shot-installer-1 shot-installer-2 kdtest-preview-after kdtest-preview-original-after; do [ -f "$R/$x.png" ] && cp "$R/$x.png" "$OUT/$x.png"; done
true
