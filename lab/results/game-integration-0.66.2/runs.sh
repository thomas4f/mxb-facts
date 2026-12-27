#!/bin/bash
# The real-game runs of this card, under Wine (not Windows; lab/plugin-test-host/setup.sh pins the version), offline: the bare
# MX Bikes demo as baseline, then rides with gi.dlo from GameIntegration.zip: `ride` as it installs, with its menu key F8 pressed
# on the track; `menu` pauses the game with Esc first, opens the F8 menu, presses r and closes the menu again.
# After each run it keeps the files the plugin wrote in the game's plugins folder.
# usage: runs.sh <folder holding GameIntegration.zip>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="$(cd "$OUT/../.." && pwd)"; P="$(cd "$1" && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
unzip -q "$P/GameIntegration.zip" -d "$T"
keep() {  # <case>: the plugin's own files, skipping any symbolic link
  G="$LAB/real-game/build/$1/game/plugins"
  (cd "$G" && find . -type f | sort | xargs -d '\n' sha256sum) > "$OUT/$1/plugins-files.txt"
  for f in gi.ini gi/gi.log gi/serverfilter.yaml; do
    if [ -f "$G/$f" ] && [ ! -L "$G/$f" ] && [ ! -L "$G/gi" ]; then cp "$G/$f" "$OUT/$1/"; fi; done
}
bash "$LAB/real-game/run.sh" mxbikes baseline game-integration-0.66.2 --ride 60
bash "$LAB/real-game/run.sh" mxbikes ride game-integration-0.66.2 --ride 60 --key 20 F8 "$T/gi.dlo"; keep ride
bash "$LAB/real-game/run.sh" mxbikes menu game-integration-0.66.2 --ride 70 --key 15 Escape --key 22 F8 --key 32 r --key 50 F8 "$T/gi.dlo"; keep menu
