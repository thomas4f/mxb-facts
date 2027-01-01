#!/bin/bash
# usage: run-test.sh <MXBikesModManager-0.2.6-linux-x86_64.tar.gz> [<output folder>]
# Runs the Linux release as its INSTALL.md says, offline in lab/sandbox.sh: a stand-in Steam library with two small mods and the
# game's folder, then install-desktop.sh, the headless commands, the window for 25 s (traced), and --uninstall.
# Writes run-test.txt (output and the files before and after), network.txt and window.png beside this script.
set -euo pipefail
T=$(realpath "$1"); H=$(cd "$(dirname "$0")" && pwd); O=$(realpath "${2:-$H}"); D=$(mktemp -d); trap 'rm -rf "$D"' EXIT
mkdir "$D/home" "$D/rel"; tar -xzf "$T" -C "$D/rel"
cat > "$D/in.sh" <<'S'
cd "$HOME"; export APPIMAGE_EXTRACT_AND_RUN=1 DISPLAY=:78
S="$HOME/.local/share/Steam/steamapps"; G="$S/common/MX Bikes"; M="$S/compatdata/655500/pfx/drive_c/users/steamuser/Documents/PiBoSo/MX Bikes"
mkdir -p "$G/plugins" "$M/mods/bikes" "$M/mods/tracks/motocross" "$M/profiles"; echo game > "$G/mxbikes.exe"; echo own > "$G/plugins/proxy64.dlo"
echo bike > "$M/mods/bikes/test-bike.pkz"; echo track > "$M/mods/tracks/motocross/test-track.pkz"
printf '"libraryfolders"\n{\n"0"\n{\n"path" "%s"\n"apps"\n{\n"655500" "1"\n}\n}\n}\n' "$HOME/.local/share/Steam" > "$S/libraryfolders.vdf"
printf '"AppState"\n{\n"appid" "655500"\n"installdir" "MX Bikes"\n}\n' > "$S/appmanifest_655500.acf"
l() { (cd "$HOME" && find . -type f ! -path './.cache/*' | sort | xargs -d '\n' sha256sum | cut -c1-12,65-); }
run() { echo "== $*"; "$@" </dev/null 2>&1 | head -60; echo "(exit ${PIPESTATUS[0]})"; }
l > "$D/before"; run "$D/rel/install-desktop.sh"; A="$HOME/.local/opt/mxbikes-mod-manager/MXBikesModManager-x86_64.AppImage"
run "$A" --scan; run "$A" --plugin-status; run "$A" --storage-report
Xvfb :78 -screen 0 1280x800x24 -nolisten tcp >/dev/null 2>&1 & sleep 1
strace -f -qq -o "$D/strace.log" -e trace=socket,connect,execve timeout -k 5 25 "$A" >"$D/gui.log" 2>&1 & sleep 20; import -window root "$D/window.png"; wait %2
l > "$D/after"; echo '== files added or changed by installing and running'; diff "$D/before" "$D/after" | grep '^[<>]' || true
run "$D/rel/install-desktop.sh" --uninstall
l > "$D/end"; echo '== files still there after --uninstall'; diff "$D/before" "$D/end" | grep '^[<>]' || true
S
timeout 200 "$H/../../sandbox.sh" --rw "$D" --env HOME="$D/home" --env D="$D" -- bash "$D/in.sh" > "$D/out.txt" 2>&1 || true
"$H/../../copy-out-check.sh" "$D" out.txt window.png strace.log
sed "s|$D|<run>|g" "$D/out.txt" > "$O/run-test.txt"; cp "$D/window.png" "$O/window.png"
{ echo '# internet sockets opened while the window was open (strace)'; grep -E 'AF_INET6?' "$D/strace.log" | sed -E 's/^[0-9]+ +//' | sort | uniq -c || true; echo '# programs started'; grep execve "$D/strace.log" | grep -v ENOENT | sed -E 's/^[0-9]+ +//' | sed "s|$D|<run>|g" | cut -c1-160 | sort | uniq -c; } > "$O/network.txt"
