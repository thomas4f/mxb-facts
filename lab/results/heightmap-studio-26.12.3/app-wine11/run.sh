#!/bin/bash
# Heightmap Studio 26.12.3 under Wine 11.23 (not Windows; lab/plugin-test-host/setup.sh pins it), in the bubblewrap sandbox
# (lab/sandbox.sh: no network, nothing of the session visible), in a fresh Wine prefix. Its Terms of Use forbid "reverse
# engineer, decompile, disassemble, decrypt or otherwise try to get the source code", and name neither running it nor AI
# or automated tools, so this is rule 6's run-only check: its own installer is run once, silently (/S, the Nullsoft
# installer's own switch), then the installed app is started once, and both are watched from outside only. strace logs the
# calls that open files, start programs and use the network; the program's own bytes, memory and traffic are not read,
# nothing is unpacked beyond what its installer does, and no account, licence or trial is touched. A screenshot and the
# names of its windows show what it puts on screen. Offline, its installer stops before installing anything (log.txt).
# usage: run.sh <Heightmap-Studio-setup.exe> <scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="${LAB:-$(cd "$OUT/../../.." && pwd)}"
EXE="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "$S/run" "$S/in" && mkdir -p "$S/run" "$S/in" && cp "$EXE" "$S/in/Heightmap-Studio-setup.exe"
cat > "$S/in/inside.sh" <<'IN'
set -u
cd "$1"; export WINEPREFIX=$PWD/wpfx WINEDEBUG=-all WINEDLLOVERRIDES=mscoree,mshtml=
wineboot -i > boot.out 2>&1; wineserver -w
snap() { find wpfx/drive_c -type f | sort > "files-$1.txt"; cp wpfx/user.reg "user-$1.reg"; cp wpfx/system.reg "system-$1.reg"; }
snap 0
# Stage 1: the installer, silently (at most 240 s).
xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(strace -f -tt -e trace=network,openat,unlinkat,renameat2,mkdirat,execve -o strace-1.log timeout 240 wine "$0/Heightmap-Studio-setup.exe" /S > app-1.out 2>&1; echo "exit $?" >> app-1.out) & sleep 60; import -window root shot-1.png; xdotool search --name "." getwindowname %@ > windows-1.txt 2>&1; wait; wineserver -k || true' "$2"
snap 1
# Stage 2: the program the installer put in place, started once (90 s), screenshot at 60 s.
APP=$(grep -iE '/[^/]*heightmap[^/]*\.exe$' files-1.txt | grep -viE 'uninstall' | head -1)
echo "app: $APP" > app-2.out
if [ -n "$APP" ]; then
  xvfb-run -a -s "-screen 0 1280x800x24" bash -c '(strace -f -tt -s 200 -e trace=network,openat,unlinkat,renameat2,mkdirat,execve -o strace-2.log timeout 90 wine "$0" >> app-2.out 2>&1; echo "exit $?" >> app-2.out) & sleep 60; import -window root shot-2.png; xdotool search --name "." getwindowname %@ > windows-2.txt 2>&1; wineserver -k; wait' "$APP"
fi
snap 2
IN
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" -- bash "$S/in/inside.sh" "$S/run" "$S/in"
R="$S/run"
f() { comm -13 "$R/files-$1.txt" "$R/files-$2.txt" | sed 's|^wpfx/drive_c/||' | grep -vE '^windows/(Temp|Installer)/|AppData/Local/Temp/' || true; }
reg() { for h in user system; do echo "## $h.reg: lines added"; diff "$R/$h-$1.reg" "$R/$h-$2.reg" | grep '^>' | grep -vE '^> #time|^> \[.*\] [0-9]+$' || true; done; }
net() { grep -hE 'connect\(|sendto\(|bind\(|socket\(AF_INET' "$@" | grep -vE 'AF_UNIX|AF_NETLINK' | sed -E 's/^[0-9]+ +[0-9:.]+ //; s/= [0-9-]+.*$//' | sort | uniq -c | sort -rn || true; }
progs() { grep -ohE 'execve\("[^"]+"' "$1" | sort | uniq -c; }
{ echo "# stage 1: its installer, silently (/S)"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/app-1.out"; echo "## windows open at 60 s"; cat "$R/windows-1.txt" 2>/dev/null; echo "## programs started"; progs "$R/strace-1.log"
  echo "## files it opened in its temporary folder (names only)"; grep -ohE 'openat\([^"]*"[^"]*AppData/Local/Temp/[^"]+"' "$R/strace-1.log" | sed -E 's|.*AppData/Local/Temp/||; s|"$||' | sort -u
  echo; echo "# stage 2: the installed program, started once (90 s)"; grep -vE '^[0-9a-f]{4}:(fixme|warn)' "$R/app-2.out"; echo "## windows open at 60 s"; cat "$R/windows-2.txt" 2>/dev/null || true; echo "## programs started"; [ -f "$R/strace-2.log" ] && progs "$R/strace-2.log"
} | sed -E 's|users/[^/]+/|users/<you>/|g' > "$OUT/log.txt"
{ echo "# stage 1: files written by the installer (drive C:, temporary files left out)"; f 0 1; echo; echo "# stage 2: files written by the program"; f 1 2; } | sed -E 's|^users/[^/]+/|users/<you>/|' > "$OUT/files.txt"
{ echo "# stage 1"; reg 0 1; echo; echo "# stage 2"; reg 1 2; } > "$OUT/registry.txt"
{ echo "# network calls (strace), local sockets (AF_UNIX) and Wine's own interface queries (AF_NETLINK) left out"; echo "## stage 1"; net "$R"/strace-1.log; echo "## stage 2"; [ -f "$R/strace-2.log" ] && net "$R"/strace-2.log; true; } > "$OUT/network.txt"
cp "$R/shot-1.png" "$OUT/shot-install.png" 2>/dev/null || true; cp "$R/shot-2.png" "$OUT/shot.png" 2>/dev/null || true
true
