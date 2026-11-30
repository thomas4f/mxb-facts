#!/bin/bash
# MX/GP Bikes Server Manager 2.4.36 under Wine 9 (not Windows), in the bubblewrap sandbox (lab/sandbox.sh: no network,
# nothing of the session visible), in a fresh Wine prefix with Wine Mono 8.1.0 (it is a .NET Framework program; the MSI is the
# third argument: https://dl.winehq.org/wine/wine-mono/8.1.0/wine-mono-8.1.0-x86.msi, SHA-256
# 0ed3ec533aef79b2f312155931cf7b1080009ac0c5b4c2bcfeb678ac948e0810): unzips the release, runs its Inno Setup installer
# silently (/VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP-, with its log), starts the installed program with nothing clicked
# for up to 240 s under strace (network and file calls), with a screenshot at 200 s, then runs its uninstaller silently, and
# keeps what each step left on drive C: and in the registry. The silent uninstaller stops at a question of its own (whether
# to keep the manager's data), which /SUPPRESSMSGBOXES doesn't answer: it is shown at 120 s (uninstall-shot.png) and the
# uninstaller is stopped at 160 s, so after-uninstall.txt shows what it had removed by then. Under Wine the user is an administrator, so its
# requireAdministrator manifest raises no prompt here. The installed program folder is copied to <scratch folder>/installed,
# for lab/evidence/dazteamracing-server-manager-2.4.36/run.sh (innoextract 1.9 can't read Inno Setup 7.0 installers).
# usage: run.sh <MXGPBikesServerManager-Setup-v2.4.36.zip> <scratch folder> <wine-mono-8.1.0-x86.msi>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="$(cd "$OUT/../../.." && pwd)"
ZIP="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "$S/run" "$S/in" && mkdir -p "$S/run" "$S/in" && unzip -q -o "$ZIP" -d "$S/in" && mv "$S/in"/*.exe "$S/in/setup.exe"
echo "0ed3ec533aef79b2f312155931cf7b1080009ac0c5b4c2bcfeb678ac948e0810  $3" | sha256sum -c --quiet && cp "$3" "$S/in/wine-mono.msi"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all
wineboot -i > boot.out 2>&1; wineserver -w
wine msiexec /i "$2/wine-mono.msi" /qn > mono.out 2>&1; wineserver -w
snap() { find wpfx/drive_c -type f | sort > "files-$1.txt"; cp wpfx/user.reg "user-$1.reg"; cp wpfx/system.reg "system-$1.reg"; }
snap 0
xvfb-run -a -s "-screen 0 1280x800x24" bash -c 'timeout 300 wine "$0/setup.exe" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP- /LOG=C:\\setup-log.txt > install.out 2>&1; echo "exit $?" >> install.out; wineserver -w' "$2"
snap 1
APP=$(find wpfx/drive_c -iname MXGPBikesServerManager.exe | head -1); echo "$APP" > app-path.txt
rm -rf installed && cp -a "$(dirname "$APP")" installed
xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(strace -f -tt -e trace=network,openat,unlinkat,renameat2,mkdirat -o strace-app.log timeout 240 wine "$0" > app.out 2>&1; echo "exit $?" >> app.out) & sleep 200; import -window root shot.png; xdotool search --name "." getwindowname %@ > windows.txt 2>&1; wineserver -k; wait' "$APP"
snap 2
UN=$(find wpfx/drive_c -iname "unins000.exe" | head -1); echo "$UN" > uninstall-path.txt
xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(timeout 150 wine "$0" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART > uninstall.out 2>&1; echo "exit $?" >> uninstall.out) & sleep 120; import -window root uninstall-shot.png; xdotool search --name "." getwindowname %@ > uninstall-windows.txt 2>&1; sleep 40; wineserver -k; wait' "$UN"
snap 3
IN
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" -- bash "$S/in/inside.sh" "$S/run" "$S/in"
R="$S/run"
f() { comm -13 "$R/files-$1.txt" "$R/files-$2.txt" | sed 's|^wpfx/drive_c/||' | grep -vE '^windows/(Temp|Installer)/|AppData/Local/Temp/' || true; }
reg() { for h in user system; do echo "## $h.reg: lines added"; diff "$R/$h-$1.reg" "$R/$h-$2.reg" | grep '^>' | grep -vE '^> #time|^> \[.*\] [0-9]+$' || true; done; }
{ echo "# installer (/VERYSILENT)"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/install.out"; echo "# app: $(cat "$R/app-path.txt")"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/app.out" | head -60; echo; echo "# windows open at 200 s"; cat "$R/windows.txt"; echo "# uninstaller (/VERYSILENT): $(cat "$R/uninstall-path.txt")"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/uninstall.out"; echo "# windows open at 120 s of the uninstaller"; cat "$R/uninstall-windows.txt"; } > "$OUT/log.txt"
{ echo "# files the installer wrote (drive C:, temporary files left out)"; f 0 1; } > "$OUT/install-files.txt"
reg 0 1 > "$OUT/install-registry.txt"
{ echo "# files the app wrote while it ran (drive C:, temporary files left out)"; f 1 2; } > "$OUT/app-files.txt"
reg 1 2 > "$OUT/app-registry.txt"
{ echo "# the app's network calls (strace: socket, connect, sendto, bind), local (AF_UNIX) sockets left out"; grep -E 'connect\(|sendto\(|bind\(|socket\(AF_INET' "$R/strace-app.log" | grep -v 'AF_UNIX' | sed -E 's/^[0-9]+ +[0-9:.]+ //' | sort | uniq -c | sort -rn || true; } > "$OUT/network.txt"
{ echo "# files still there after uninstalling that weren't there before installing (drive C:, temporary files left out)"; f 0 3; echo; reg 0 3 | sed 's/^## /## after uninstalling, /'; } > "$OUT/after-uninstall.txt"
cp "$R/shot.png" "$OUT/shot.png"; cp "$R/uninstall-shot.png" "$OUT/uninstall-shot.png"
cp "$R/wpfx/drive_c/setup-log.txt" "$OUT/setup-log.txt" 2>/dev/null || true
rm -rf "$S/installed" && cp -a "$R/installed" "$S/installed"
