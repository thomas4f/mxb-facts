#!/bin/bash
# The runs of this card, under Wine 9 (not Windows), offline, in the sandbox (lab/sandbox.sh). In the real game (the MX Bikes
# demo, lab/real-game/run.sh): the bare demo as baseline, and a 60 s ride with the release's plugins folder in the game,
# pressing F4 (its menu) at 20 s and again at 25 s. In the plugin test host (lab/plugin-test-host): 400 frames with the
# bystander plugin (victim.dlo), pressing F4 at frame 100 and again at 140. The plugin writes its settings and gamefx.log in
# plugins\overhaul\; this keeps what it wrote there, its log and its settings file from each run.
# usage: runs.sh <folder holding 1794860691-gamefx-plus.zip>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="$(cd "$OUT/../.." && pwd)"; P="$(cd "$1" && pwd)"
Z=1794860691-gamefx-plus.zip; D=gamefx64.dlo; L=gamefx.log; K=F4; VK=0x73; C=gamefx-plus-2.4.0
echo "be8d47440409b902acac3d1304609271ac89276e7d687b443bb441fd5bcea339  $P/$Z" | sha256sum -c --quiet
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
unzip -q "$P/$Z" -d "$T"
bash "$LAB/real-game/run.sh" mxbikes baseline-wine $C --ride 60
bash "$LAB/real-game/run.sh" mxbikes ride-wine $C --ride 60 --key 20 $K --key 25 $K "$T/plugins/"*
G="$LAB/real-game/build/ride-wine/game"
(cd "$G" && find plugins/overhaul plugins/presets effects -type f 2>/dev/null | sort) > "$OUT/ride-wine/written.txt" || true
cp "$G/plugins/overhaul/$L" "$OUT/ride-wine/" 2>/dev/null || echo "no $L" > "$OUT/ride-wine/$L"
cp "$G/plugins/overhaul/overhaul.ini" "$OUT/ride-wine/" 2>/dev/null || true
S="$LAB/plugin-test-host/build"; H="$S/run/hotkeys-wine"
[ ! -d "$H" ] || rm -r "$H"
mkdir -p "$H"; cp -r "$T/plugins" "$H/"
S="$S" bash "$LAB/plugin-test-host/src/runcase.sh" hotkeys-wine --frames 400 --key 100 $VK --key 140 $VK plugins/$D victim.dlo
S="$S" bash "$LAB/plugin-test-host/src/collect.sh" hotkeys-wine $C
cp "$H/plugins/overhaul/$L" "$OUT/hotkeys-wine/" 2>/dev/null || echo "no $L" > "$OUT/hotkeys-wine/$L"
