#!/bin/bash
# After lab/real-game/run.sh's baseline-wine, ride-wine and menu-wine runs of this card: keeps each ride's MaxHUD.log and
# diffs the Wine prefix's registry against the baseline's (run.sh records no registry). Reads lab/real-game/build/<case>/wpfx.
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; B="$OUT/../../real-game/build"
for c in ride-wine menu-wine; do
  cp "$B/$c/wpfx/drive_c/users/root/Documents/PiBoSo/GP Bikes/MaxHUD.log" "$OUT/$c/MaxHUD.log"
  { echo "# registry values the run added or changed, against baseline-wine (diff of the Wine prefix's user.reg and system.reg after each run; timestamps and the DriverDateData time stamp Wine writes for its devices left out)"
    for h in user system; do echo "== $h.reg"
      diff <(grep -vE '^#time|^\[.*\] [0-9]+$|DriverDateData' "$B/baseline-wine/wpfx/$h.reg") <(grep -vE '^#time|^\[.*\] [0-9]+$|DriverDateData' "$B/$c/wpfx/$h.reg") | grep '^[<>]' || true
    done; } > "$OUT/$c/registry.txt"
done
