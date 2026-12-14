#!/bin/bash
# The runs of this card, under Wine 11.23 (not Windows), offline, in the sandbox (lab/sandbox.sh). In the real game (the MX Bikes
# demo, lab/real-game/run.sh, started in its testing mode): the bare demo as baseline, and a 60 s ride with the release's plugins
# folder in the game, pressing F6 (its menu) at 20 s and Escape at 30 s. In the plugin test host (lab/plugin-test-host): 400
# frames with the bystander plugin (victim.dlo), pressing F6 at frame 100 and again at 140. The plugin writes its settings and
# camera.log in plugins\overhaul\; this keeps what it wrote there, its log and its settings file from each run.
# usage: runs.sh <folder holding 1797233545-rider-pov-plus.zip>
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; LAB="$(cd "$OUT/../.." && pwd)"; P="$(cd "$1" && pwd)"
Z=1797233545-rider-pov-plus.zip; D=camera64.dlo; L=camera.log; K=F6; VK=0x75; C=rider-pov-plus-2.5.0
echo "c1920d762a4da912a6fca27c8b013db24f158d55ab5bef40139aadaf927fd9eb  $P/$Z" | sha256sum -c --quiet
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
unzip -q "$P/$Z" -d "$T"
bash "$LAB/real-game/run.sh" mxbikes baseline $C --ride 60
bash "$LAB/real-game/run.sh" mxbikes ride-keys-wine $C --ride 60 --key 20 $K --key 30 Escape "$T/plugins/"*
G="$LAB/real-game/build/ride-keys-wine/game"
(cd "$G" && find plugins/overhaul plugins/presets effects -type f 2>/dev/null | sort) > "$OUT/ride-keys-wine/written.txt" || true
cp "$G/plugins/overhaul/$L" "$OUT/ride-keys-wine/" 2>/dev/null || echo "no $L" > "$OUT/ride-keys-wine/$L"
cp "$G/plugins/overhaul/overhaul.ini" "$OUT/ride-keys-wine/" 2>/dev/null || true
S="$LAB/plugin-test-host/build"; H="$S/run/hotkeys-wine"
[ ! -d "$H" ] || rm -r "$H"
mkdir -p "$H"; cp -r "$T/plugins" "$H/"
S="$S" bash "$LAB/plugin-test-host/src/runcase.sh" hotkeys-wine --frames 400 --key 100 $VK --key 140 $VK plugins/$D victim.dlo
S="$S" bash "$LAB/plugin-test-host/src/collect.sh" hotkeys-wine $C
cp "$H/plugins/overhaul/$L" "$OUT/hotkeys-wine/" 2>/dev/null || echo "no $L" > "$OUT/hotkeys-wine/$L"
