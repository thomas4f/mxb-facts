#!/bin/bash
# The real-game runs of this card, under Wine (not Windows; lab/plugin-test-host/setup.sh pins the version), offline: the bare
# MX Bikes demo as baseline; `ride` with the parts spectra-setup.exe installs by default (core, Weather, Tellus), laid out as it
# lays them out (setup-test.sh shows that), opening and closing the F11 menu and pressing F7; and `all-modules`
# with Animate and Ray tracing too. With Spectra on, a frame takes too long here to leave the pits, so `on-track` starts with
# enabled=0 in spectra.ini and turns it on with F7 once on the track, then opens the menu. After each run it keeps the logs the plugins wrote; the lines of spectra.log that say how a
# track file was opened are left out (rule 9).
# usage: runs.sh <folder holding Spectra-alpha-0.3.2.zip>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="$(cd "$OUT/../.." && pwd)"; Z="$(cd "$1" && pwd)/Spectra-alpha-0.3.2.zip"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
python3 -I -m zipfile -e "$Z" "$T/x"; M="$T/x/modules"; mkdir -p "$T/default" "$T/all" "$T/off"
cp -r "$M/core/0.3.2/." "$M/weather/0.4.0/." "$M/tellus/0.2.3/." "$T/default/"
printf '[core]\nversion=0.3.2\n[weather]\nversion=0.4.0\n[tellus]\nversion=0.2.3\n' > "$T/default/spectra_modules.ini"
cp -r "$T/default/." "$M/animate/0.65.0/." "$M/rtx/0.2.1/." "$T/all/"
printf '[animate]\nversion=0.65.0\n[rtx]\nversion=0.2.1\n' >> "$T/all/spectra_modules.ini"
keep() {  # <case>: the plugins' own logs, skipping any symbolic link
  G="$LAB/real-game/build/$1/game/plugins"
  for f in spectra.log tellus.log animate.log rtx.log spectra_update.log spectra_menu/spectra_menu.log spectra_menu/spectra_menu.ini; do
    if [ -f "$G/$f" ] && [ ! -L "$G/$f" ] && [ ! -L "$G/spectra_menu" ]; then grep -vE '^[0-9:.]+ \[trh\] .* samples over ' "$G/$f" > "$OUT/$1/$(basename "$f")" || true; fi; done
}
bash "$LAB/real-game/run.sh" mxbikes baseline spectra-0.3.2 --ride 60
bash "$LAB/real-game/run.sh" mxbikes ride spectra-0.3.2 --ride 75 --key 20 F11 --key 35 F11 --key 50 F7 "$T/default/"*; keep ride
bash "$LAB/real-game/run.sh" mxbikes all-modules spectra-0.3.2 --ride 60 --key 25 F11 "$T/all/"*; keep all-modules
cp -r "$T/default/." "$T/off/"; sed -i 's/^enabled=1/enabled=0/' "$T/off/spectra.ini"
bash "$LAB/real-game/run.sh" mxbikes on-track spectra-0.3.2 --ride 150 --key 10 F7 --key 100 F11 "$T/off/"*; keep on-track
