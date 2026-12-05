#!/bin/bash
# GP Bikes Content Manager (GPBCM) V1.0.0.8 under Wine 11.23 (not Windows; lab/plugin-test-host/setup.sh pins it), in the
# bubblewrap sandbox (lab/sandbox.sh: no network, nothing of the session visible), in a fresh Wine prefix with Wine Mono
# 11.3 (setup.sh keeps its MSI in lab/plugin-test-host/build/wine): unzips the release (GPBCM V1.0.0.8.zip, the Mega
# download on its gpb-mods.com page), runs its Inno Setup installer silently (/VERYSILENT /SUPPRESSMSGBOXES /NORESTART
# /SP-, with its log) under strace (network calls and the programs it starts), starts the installed program with nothing
# clicked for up to 150 s under strace (network and file calls), with a screenshot at 120 s, then runs its uninstaller
# silently for up to 120 s, and keeps what each step left on drive C: and in the registry. Every host name looked up in
# the sandbox goes to ../../../plugin-test-host/src/dnslog.py, which logs it (dns.txt) and refuses it, so nothing resolves. Under Wine the user is an
# administrator, so the installer's request for administrator rights raises no prompt here. The installed program folder
# is copied to <scratch folder>/installed, for lab/evidence/gpb-content-manager-1.0.0.8/run.sh (innoextract 1.9 can't read
# Inno Setup 6.4 installers).
# usage: run.sh <GPBCM V1.0.0.8.zip> <scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="$(cd "$OUT/../../.." && pwd)"
ZIP="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
echo "15b3da2e6e6c3a2733fad80f08bfbbfcec88c9f22755d066382b8b4465b52a4b  $ZIP" | sha256sum -c --quiet
rm -rf "$S/run" "$S/in" && mkdir -p "$S/run" "$S/in" && unzip -q -o "$ZIP" GPBCM-Setup.exe -d "$S/in" && mv "$S/in/GPBCM-Setup.exe" "$S/in/setup.exe"
cp "$LAB/plugin-test-host/build/wine/wine-mono-11.3.0-x86.msi" "$S/in/wine-mono.msi"; echo "nameserver 127.0.0.1" > "$S/in/resolv.conf"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all
python3 -I "$3/dnslog.py" "$1/dns.log" & sleep 1
WINEDLLOVERRIDES="mscoree,mshtml=" wineboot -i > boot.out 2>&1; wineserver -w
wine msiexec /i "$2/wine-mono.msi" /qn > mono.out 2>&1; wineserver -w
snap() { find wpfx/drive_c -type f | sort > "files-$1.txt"; cp wpfx/user.reg "user-$1.reg"; cp wpfx/system.reg "system-$1.reg"; }
snap 0
xvfb-run -a -s "-screen 0 1280x800x24" bash -c 'strace -f -e trace=network,execve -o strace-install.log timeout 400 wine "$0/setup.exe" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP- /LOG=C:\\setup-log.txt > install.out 2>&1; echo "exit $?" >> install.out; import -window root shot-install.png; xdotool search --name "." getwindowname %@ > windows-install.txt 2>&1; wineserver -k' "$2"
snap 1
APP=$(find wpfx/drive_c -iname "GPBCM.exe" | head -1); echo "$APP" > app-path.txt
[ -n "$APP" ] || { echo "GPBCM.exe wasn't installed" >&2; exit 1; }
rm -rf installed && cp -a "$(dirname "$APP")" installed
xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(strace -f -tt -e trace=network,openat,unlinkat,renameat2,mkdirat,execve -o strace-app.log timeout 150 wine "$0" > app.out 2>&1; echo "exit $?" >> app.out) & sleep 120; import -window root shot.png; xdotool search --name "." getwindowname %@ > windows.txt 2>&1; wineserver -k; wait' "$APP"
snap 2
UN=$(find wpfx/drive_c -iname "unins000.exe" | head -1); echo "$UN" > uninstall-path.txt
xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(timeout 120 wine "$0" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART > uninstall.out 2>&1; echo "exit $?" >> uninstall.out) & sleep 90; import -window root shot-uninstall.png; xdotool search --name "." getwindowname %@ > windows-uninstall.txt 2>&1; sleep 30; wineserver -k; wait' "$UN"
snap 3
IN
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" --ro "$LAB/plugin-test-host/src" --file "$S/in/resolv.conf" /etc/resolv.conf \
  -- bash "$S/in/inside.sh" "$S/run" "$S/in" "$LAB/plugin-test-host/src"
R="$S/run"
"$LAB/copy-out-check.sh" "$R" '*.out' '*.txt' '*.log' '*.png' '*.reg' wpfx/drive_c/setup-log.txt installed dns.log
f() { comm -13 "$R/files-$1.txt" "$R/files-$2.txt" | sed 's|^wpfx/drive_c/||' | grep -vE '^windows/(Temp|Installer)/|AppData/Local/Temp/' || true; }
reg() { for h in user system; do echo "## $h.reg: lines added"; diff "$R/$h-$1.reg" "$R/$h-$2.reg" | grep '^>' | grep -vE '^> #time|^> \[.*\] [0-9]+$' || true; done; }
net() { grep -E 'connect\(|sendto\(|bind\(|listen\(|socket\(AF_INET' "$1" | grep -v 'AF_UNIX' | sed -E 's/^[0-9]+ +([0-9:.]+ )?//' | sort | uniq -c | sort -rn || true; }
{ echo "# installer (/VERYSILENT)"; grep -vE '^[0-9a-f]{4}:(fixme|warn|err)' "$R/install.out" | head -40; echo "# windows open when it ended"; cat "$R/windows-install.txt";
  echo "# programs the installer started"; grep -oE 'execve\("[^"]+"' "$R/strace-install.log" | sort | uniq -c;
  echo "# app: $(cat "$R/app-path.txt")"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/app.out" | head -60; echo "# windows open at 120 s"; cat "$R/windows.txt";
  echo "# programs the app started"; grep -oE 'execve\("[^"]+"' "$R/strace-app.log" | sort | uniq -c;
  echo "# uninstaller (/VERYSILENT): $(cat "$R/uninstall-path.txt")"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/uninstall.out" | head -20; echo "# windows open at 90 s of the uninstaller"; cat "$R/windows-uninstall.txt"; } > "$OUT/log.txt"
{ echo "# files the installer wrote (drive C:, temporary files left out)"; f 0 1; } > "$OUT/install-files.txt"
reg 0 1 > "$OUT/install-registry.txt"
{ echo "# installer network calls (strace), local (AF_UNIX) sockets left out"; net "$R/strace-install.log"; } > "$OUT/install-network.txt"
{ echo "# files the app wrote while it ran (drive C:, temporary files left out)"; f 1 2; } > "$OUT/app-files.txt"
reg 1 2 > "$OUT/app-registry.txt"
{ echo "# the app's network calls (strace), local (AF_UNIX) sockets left out"; net "$R/strace-app.log"; } > "$OUT/network.txt"
{ echo "# files still there after uninstalling that weren't there before installing (drive C:, temporary files left out)"; f 0 3; echo; reg 0 3 | sed 's/^## /## after uninstalling, /'; } > "$OUT/after-uninstall.txt"
cp "$R/wpfx/drive_c/setup-log.txt" "$OUT/setup-log.txt" 2>/dev/null || true
{ echo "# host names looked up during the whole run (installer, app, uninstaller), each refused"; cut -d" " -f2- "$R/dns.log" 2>/dev/null | sort | uniq -c; } > "$OUT/dns.txt"
for x in shot-install shot shot-uninstall; do [ -f "$R/$x.png" ] && cp "$R/$x.png" "$OUT/$x.png"; done
rm -rf "$S/installed" && cp -a "$R/installed" "$S/installed"
