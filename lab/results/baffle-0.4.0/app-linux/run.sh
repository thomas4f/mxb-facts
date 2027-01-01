#!/bin/bash
# Baffle 0.4.0's Linux app (Baffle_0.4.0_amd64.AppImage, unpacked: a sandbox has no FUSE) on Ubuntu 24.04 in the
# bubblewrap sandbox (lab/sandbox.sh: no network but loopback, nothing of the session visible), on a virtual screen, under
# strace (network, file and program-start calls). A made-up home folder is laid out first: a Steam library with a stand-in
# MX Bikes (a small text file named mxbikes.exe, no game file), its Proton Documents folder with one installed track, and
# three downloads in ~/Downloads: a track (.zip), a second version of the installed track (.zip) and a made-up plugin
# (.zip with a .dlo that is only text). Stage 1: the first start, nothing clicked for 45 s. Stage 2: started again, nothing
# clicked for 20 s. Files in the home folder are listed after each stage.
# Host names it looks up are logged and refused by lab/plugin-test-host/src/dnslog.py.
# APPIMAGE is set to the AppImage's path, as the AppImage's own start does, because its menu entry depends on it.
# Needs strace, squashfs-tools, libEGL, Xvfb, openbox, xdotool, ImageMagick and bsdtar (libarchive-tools), which SteamOS has.
# usage: run.sh <Baffle_0.4.0_amd64.AppImage> <scratch folder>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="${LAB:-$(cd "$OUT/../../.." && pwd)}"
APP="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"; S="$(mkdir -p "$2" && cd "$2" && pwd)"
rm -rf "${S:?}/run" "${S:?}/in"; mkdir -p "$S/run" "$S/in"
# unpacked without running it: the AppImage is a small loader with a squashfs behind it
off=$(python3 -I -c "
import struct,sys; b=open(sys.argv[1],'rb').read(64)
print(struct.unpack_from('<Q',b,40)[0]+struct.unpack_from('<H',b,58)[0]*struct.unpack_from('<H',b,60)[0])" "$APP")
unsquashfs -q -n -no-xattrs -o "$off" -d "$S/in/app" "$APP" > /dev/null
cat > "$S/in/inside.sh" <<'IN'
set -u
R=$1; IN=$2; cd "$R"; export HOME=$R/home APPDIR=$IN/app APPIMAGE=$R/home/Applications/Baffle_0.4.0_amd64.AppImage
export WEBKIT_DISABLE_COMPOSITING_MODE=1 LIBGL_ALWAYS_SOFTWARE=1 NO_AT_BRIDGE=1
SL=$HOME/.local/share/Steam/steamapps; DOC="$SL/compatdata/655500/pfx/drive_c/users/steamuser/Documents/PiBoSo/MX Bikes"
mkdir -p "$SL/common/MX Bikes/plugins" "$DOC/mods/tracks/motocross" "$DOC/profiles" "$HOME/Downloads" "$HOME/Desktop" "$HOME/Applications"
mkdir -p "$HOME/.config"; printf 'XDG_DESKTOP_DIR="$HOME/Desktop"\nXDG_DOWNLOAD_DIR="$HOME/Downloads"\n' > "$HOME/.config/user-dirs.dirs"
echo "stand-in, not the AppImage" > "$APPIMAGE"
echo "stand-in, not the game" > "$SL/common/MX Bikes/mxbikes.exe"
printf '"AppState"\n{\n\t"appid"\t\t"655500"\n\t"installdir"\t\t"MX Bikes"\n}\n' > "$SL/appmanifest_655500.acf"
python3 -I - "$HOME" "$DOC" <<'PY'
import sys, zipfile, io
home, doc = sys.argv[1:]
def pkz(name, v):
    b = io.BytesIO()
    with zipfile.ZipFile(b, 'w') as z:
        z.writestr(f'{name}/{name}.ini', f'[info]\nname={name}\nversion={v}\n'); z.writestr(f'{name}/{name}.map', 'made-up map ' * 50)
        z.writestr(f'{name}/{name}.trp', 'made-up ' + v)
    return b.getvalue()
open(doc + '/mods/tracks/motocross/LabTrackOld.pkz', 'wb').write(pkz('LabTrackOld', '1'))
with zipfile.ZipFile(home + '/Downloads/LabTrackNew.zip', 'w') as z: z.writestr('LabTrackNew.pkz', pkz('LabTrackNew', '1'))
with zipfile.ZipFile(home + '/Downloads/LabTrackOld-v2.zip', 'w') as z: z.writestr('LabTrackOld.pkz', pkz('LabTrackOld', '2'))
with zipfile.ZipFile(home + '/Downloads/LabPlugin.zip', 'w') as z: z.writestr('LabPlugin.dlo', 'made-up plugin, only text')
PY
snap() { (cd "$HOME" && find . \( -type f -o -type l \) -printf '%p\t%s\t%m\n' | sort) > "files-$1.txt"; }
start() { # <stage> <seconds>
  export STAGE=$1 SECS=$2
  xvfb-run -a -s "-screen 0 1280x800x24" dbus-run-session -- bash -c '
    openbox > /dev/null 2>&1 & sleep 1; 
    strace -f -tt -s 300 -e trace=network,openat,unlink,unlinkat,rename,renameat,renameat2,mkdir,mkdirat,execve,fchmod,chmod -o strace-$STAGE.log "$APPDIR/AppRun" > app-$STAGE.out 2>&1 &
    for i in $(seq 60); do xdotool search --onlyvisible --name Baffle > /dev/null 2>&1 && break; sleep 1; done
    sleep $SECS; import -window root "shot-$STAGE.png"
    { ss -lntup; } > listening-$STAGE.txt 2>&1
    xdotool search --onlyvisible --name Baffle windowquit 2> /dev/null; sleep 4; pkill baffle; sleep 1'
  snap $1; }
snap 0
start 1 45
start 2 20
IN
echo "nameserver 127.0.0.1" > "$S/in/resolv.conf"
"$LAB/sandbox.sh" --rw "$S/run" --ro "$S/in" --ro "$LAB/plugin-test-host/src" --file "$S/in/resolv.conf" /etc/resolv.conf -- \
  bash -c 'python3 -I "$0/dnslog.py" "$1/dns.log" & sleep 1; bash "$2/inside.sh" "$1" "$2"' "$LAB/plugin-test-host/src" "$S/run" "$S/in"
R="$S/run"
"$LAB/copy-out-check.sh" "$R" 'dns.log' 'files-*.txt' 'strace-*.log' 'app-*.out' 'listening-*.txt' 'shot-*.png'
t() { sed -E "s#$R/##g; s#$S/in/##g"; }
{ for p in "0 1" "1 2"; do set -- $p; echo "# stage $2: files added or changed (path, size, mode)"; comm -13 "$R/files-$1.txt" "$R/files-$2.txt" | grep -vE '\./\.cache/' || true; echo; echo "# stage $2: files gone or changed"; comm -23 "$R/files-$1.txt" "$R/files-$2.txt" | grep -vE '\./\.cache/' || true; echo; done; } > "$OUT/files.txt"
{ for n in 1 2; do echo "# stage $n: internet network calls (local sockets and interface queries left out)"; grep -hE 'connect\(|sendto\(|bind\(|listen\(' "$R/strace-$n.log" | grep -E 'AF_INET|listen\(' | sed -E 's/^[0-9]+ +[0-9:.]+ //' | sort | uniq -c | sort -rn || true; echo "# stage $n: ports the app was listening on, after the wait"; cat "$R/listening-$n.txt"; echo; done; echo "# host names looked up, both starts (none resolved)"; cut -d" " -f2- "$R/dns.log" | sort | uniq -c; } > "$OUT/network.txt"
{ for n in 1 2; do echo "# stage $n: programs started"; grep -ohE 'execve\("[^"]+", \[[^]]*\].*= 0$' "$R/strace-$n.log" | sed -E 's/, 0x[0-9a-f]+ .*//' | t | sort | uniq -c || true; echo "# stage $n: the app's output"; t < "$R/app-$n.out" | head -40; echo; done; } > "$OUT/log.txt"
{ for n in 1 2; do echo "# stage $n: files opened to read in the home folder (first time each), its own settings and cache left out"; grep -hE "openat\(.*\"$R/home/" "$R/strace-$n.log" | grep -vE 'O_WRONLY|O_RDWR|O_CREAT|ENOENT|/\.cache/|\.fontconfig|/\.drirc|/\.Xdefaults|io.github|/home/\.config' | grep -oE "\"$R/home/[^\"]*\"" | t | awk '!s[$0]++' || true; echo; echo "# stage $n: files removed, renamed and folders made, as the app asked"; grep -hE '(unlink|unlinkat|rename|renameat|renameat2|mkdir|mkdirat)\(.*= 0$' "$R/strace-$n.log" | grep "$R/home" | grep -vE '/\.cache/|localstorage' | sed -E 's/^[0-9]+ +[0-9:.]+ //' | t | awk '!s[$0]++' || true; echo; done; } > "$OUT/file-calls.txt"
for f in "$R"/shot-*.png; do convert "$f" -strip "$OUT/$(basename "$f")"; done
