#!/bin/bash
# Runs spectra-setup.exe from Spectra-alpha-0.3.3.zip offline, in the sandbox (lab/sandbox.sh) under Wine, against a stand-in
# game folder that holds the test host's own mxbikes.exe: first the install as it comes (--yes takes each question's default),
# then its updater (--update) five times, with SPECTRA_UPDATE_SOURCE pointing at a copy of the zip's modules folder that a web
# server on 127.0.0.1 inside the sandbox serves, its core module raised to 0.3.9:
#   same      the zip's own files
#   badhash   one preset file changed, its line in modules.tsv left as it was
#   preset    one preset file changed, and its SHA-256 in modules.tsv changed to match
#   tampered  one byte added to spectra.dlo, and its SHA-256 in modules.tsv changed to match
#   unsigned  spectra.dlo replaced with an unsigned plugin of the test host, and its SHA-256 changed to match
# usage: setup-test.sh <folder holding Spectra-alpha-0.3.3.zip>   (lab/plugin-test-host/setup.sh first)
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="$(cd "$OUT/../.." && pwd)"; PT="$LAB/plugin-test-host/build"; Z="$(cd "$1" && pwd)/Spectra-alpha-0.3.3.zip"
R="$(mktemp -d)"; trap 'rm -rf "$R"' EXIT
cp -a "$PT/wpfx" "$R/wpfx"; C="$R/wpfx/drive_c"; mkdir -p "$C/MX Bikes/plugins" "$R/src"
cp "$PT/mxbikes.exe" "$C/MX Bikes/"; python3 -I -m zipfile -e "$Z" "$C/spectra"
make_case() { cp -r "$C/spectra/modules" "$R/src/$1"; mv "$R/src/$1/core/0.3.3" "$R/src/$1/core/0.3.9"; sed -i 's/^module\tcore\t0\.3\.3/module\tcore\t0.3.9/' "$R/src/$1/modules.tsv"; }
new_hash() {  # <case> <file> <its old SHA-256>
  sed -i "s/$3/$(sha256sum "$R/src/$1/core/0.3.9/$2" | cut -d' ' -f1)/" "$R/src/$1/modules.tsv"; }
for c in same badhash preset tampered unsigned; do make_case $c; done
S=5ee43b59fef87b4299a6d5b9a461eb46abfbcf2c8e5fdc8d5d25c40be5e6698f; D=3e2d304cb56d2aac342c9cd6a54e74e438fda3e8ca8eee4cace18883c30deece
echo '; changed' >> "$R/src/badhash/core/0.3.9/spectra_menu/stock.preset"
echo '; changed' >> "$R/src/preset/core/0.3.9/spectra_menu/stock.preset"; new_hash preset spectra_menu/stock.preset $S
printf x >> "$R/src/tampered/core/0.3.9/spectra.dlo"; new_hash tampered spectra.dlo $D
cp "$PT/victim.dlo" "$R/src/unsigned/core/0.3.9/spectra.dlo"; new_hash unsigned spectra.dlo $D
cat > "$R/run.sh" <<'EOF'
export WINEPREFIX="$1/wpfx" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml="
G="$WINEPREFIX/drive_c/MX Bikes"; cd "$WINEPREFIX/drive_c/spectra"
echo "== install: spectra-setup.exe --game \"C:\\MX Bikes\" --yes"
wine spectra-setup.exe --game 'C:\MX Bikes' --yes 2>&1; echo "exit $?"
(cd "$G" && find . -type f | sort | xargs -d '\n' sha256sum); echo '-- spectra_modules.ini'; cat "$G/plugins/spectra_modules.ini"
cp -r "$G" "$1/orig"
(cd "$1/src" && exec python3 -I -m http.server 8111 --bind 127.0.0.1) > "$1/http.log" 2>&1 & sleep 1
for c in same badhash preset tampered unsigned; do
  echo; echo "== update: $c"; rm -rf "$G"; cp -r "$1/orig" "$G"; : > "$1/http.log"; cd "$G/plugins"
  SPECTRA_UPDATE_SOURCE=http://127.0.0.1:8111/$c wine spectra-setup.exe --update 2>&1; echo "exit $?"
  echo "installed core: $(grep -A1 '^.core' spectra_modules.ini | tail -1)"; sha256sum spectra.dlo spectra_menu/stock.preset
  echo "files fetched: $(grep -c GET "$1/http.log")"
done
EOF
timeout 110 "$LAB/sandbox.sh" --rw "$R" -- bash "$R/run.sh" "$R" 2>&1 | tr -d '\r' > "$OUT/setup-test.txt"
