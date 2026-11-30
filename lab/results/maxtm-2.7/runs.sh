#!/bin/bash
# The real-game runs of this card, under Wine 9 (not Windows), offline: for each game, the bare demo as baseline and a
# 60 s ride with the plugin (its .dlo and its MaXTM_data folder from MaxTM-v2.7.zip > MaxTM_Plugin-v2.7) in plugins.
# Each run's evidence goes to lab/results/maxtm-2.7/<game>-<case>/; after each ride this keeps the plugin's MaxTM.ini,
# MaxTM.log and the list of telemetry files it wrote, from the run's Wine prefix (lab/real-game/build/ride-wine/wpfx).
# usage: runs.sh <folder holding MaxTM.MXB64.dlo, MaxTM.GPB64.dlo and MaXTM_data>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="$(cd "$OUT/../.." && pwd)"; P="$(cd "$1" && pwd)"
keep() {  # <game folder name in Documents\PiBoSo> <result folder>
  local D="$LAB/real-game/build/ride-wine/wpfx/drive_c/users/root/Documents/PiBoSo/$1"
  cp "$D/MaxTM.ini" "$D/MaxTM.log" "$2/"
  (cd "$D/MaxTM" && find . -type f -printf '%s bytes  %P\n' | sort -k3) > "$2/telemetry-files.txt"
}
for g in mxbikes:mxb:MX\ Bikes:MXB64 gpbikes:gpb:GP\ Bikes:GPB64; do
  IFS=: read -r game short folder dlo <<< "$g"
  bash "$LAB/real-game/run.sh" "$game" baseline-wine "maxtm-$short" --ride 60
  bash "$LAB/real-game/run.sh" "$game" ride-wine "maxtm-$short" --ride 60 "$P/MaxTM.$dlo.dlo" "$P/MaXTM_data"
  keep "$folder" "$LAB/results/maxtm-$short/ride-wine"
  for c in baseline-wine ride-wine; do rm -rf "$OUT/$short-$c"; mv "$LAB/results/maxtm-$short/$c" "$OUT/$short-$c"; done
  rmdir "$LAB/results/maxtm-$short"
done
