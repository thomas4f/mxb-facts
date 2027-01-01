#!/usr/bin/env bash
# usage: install-test.sh <vmxl-setup.exe>: runs the installer's own /install and /uninstall (what its buttons do) under Wine in
# lab/sandbox.sh (no network, only a scratch folder in view) on a made-up game folder whose dinput8.dll belongs to another mod, and lists the
# folder after each step: which copy of that other file is where. Then it opens the installer's window for a picture (setup.png).
set -eu
H="$(cd "$(dirname "$0")" && pwd)"; L="$H/../.."; B="$L/plugin-test-host/build"; T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
cp "$1" "$T/vmxl-setup.exe"; cp -a "$B/wpfx" "$T/wpfx"; G="$T/wpfx/drive_c/MX Bikes"; mkdir -p "$G/plugins"
echo "a made-up game" > "$G/mxbikes.exe"; echo "another mod's file, first version" > "$G/dinput8.dll"
cat > "$T/go.sh" <<'EOF'
export DISPLAY=:78; Xvfb :78 -screen 0 1280x720x24 -nolisten tcp >/dev/null 2>&1 & sleep 1
cd "$0"; G="$0/wpfx/drive_c/MX Bikes"
list() { echo "== $1"; (cd "$G" && find . -type f | sort | while read -r f; do s=$(head -c 2 "$f"); if [ "$s" = MZ ]; then echo "$f  (program, SHA-256 $(sha256sum "$f" | cut -c1-16)...)"; else echo "$f  ($(cat "$f"))"; fi; done; find . -type d -empty); }
run() { timeout 60 wine vmxl-setup.exe "$1" 'C:\MX Bikes'; echo "$1: answer $?"; }
list "before"
run /install; list "after installing"
run /install; list "after installing again"
echo "another mod's file, second version" > "$G/dinput8.dll"; list "the other mod puts its file back, a newer one"
run /install; list "after installing again"
run /uninstall; list "after uninstalling"
find "$0/wpfx/drive_c/users" -path '*vmx-lock*'
wine vmxl-setup.exe & sleep 12; import -window root "$0/setup.png"; wineserver -k
EOF
timeout 300 "$L/sandbox.sh" --rw "$T" --env WINEPREFIX="$T/wpfx" --env WINEDEBUG=-all --env "WINEDLLOVERRIDES=mscoree,mshtml=" -- bash -c '. "$0/go.sh"' "$T" 2>/dev/null | tr -d '\r' || true
[ ! -f "$T/setup.png" ] || [ -L "$T/setup.png" ] || cp "$T/setup.png" "$H/setup.png"
