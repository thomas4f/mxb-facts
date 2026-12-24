#!/bin/bash
# After lab/real-game/run.sh's baseline and ride runs of this card: keeps the plugins' own logs from the ride's
# game folder (plugins\mx_dirt_render.log, and plugins\mx_dirt.jsonl if one was written) and diffs the Wine prefix's
# registry against the baseline's (run.sh records no registry), and keeps the SHA-256 of the demo's mxbikes.exe. Reads lab/real-game/build/<case>/.
# The ride's plugins folder was laid out as install\Install.ps1 does it: mx_dirt.dlo, mx_dirt_render.dlo, mx_dirt.ini,
# mx_dirt_render.ini, and the launcher folder (MXDirtLauncher.ps1, "MX Dirt Mod.cmd") as plugins\mx_dirt_launcher.
set -eu
OUT="$(cd "$(dirname "$0")" && pwd)"; B="$OUT/../../real-game/build"
for c in ride; do
  (cd "$B/$c/game" && sha256sum mxbikes.exe) > "$OUT/$c/exe.sha256"
  { for f in mx_dirt_render.log mx_dirt.jsonl; do
      if [ -f "$B/$c/game/plugins/$f" ]; then echo "== plugins\\$f"; cat "$B/$c/game/plugins/$f"; else echo "== plugins\\$f: not written"; fi
    done; } > "$OUT/$c/plugin-logs.txt"
  { echo "# registry values the run added or changed, against baseline (diff of the Wine prefix's user.reg and system.reg after each run; timestamps and the DriverDateData time stamp Wine writes for its devices left out)"
    for h in user system; do echo "== $h.reg"
      diff <(grep -vE '^#time|^\[.*\] [0-9]+$|DriverDateData' "$B/baseline/wpfx/$h.reg") <(grep -vE '^#time|^\[.*\] [0-9]+$|DriverDateData' "$B/$c/wpfx/$h.reg") | grep '^[<>]' || true
    done; } > "$OUT/$c/registry.txt"
done
