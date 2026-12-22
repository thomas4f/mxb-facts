#!/bin/bash
# usage: setup-wine.sh <folder with WheelieSetup.exe> [<folder to keep the installed plugins in>]
# Runs the setup itself, by its own command line (/install and /uninstall with /game, see setup.txt), under Wine with the Wine
# Mono the test host's setup pinned, in the bubblewrap sandbox (lab/sandbox.sh: no network), on a scratch game folder holding the
# demo's exe and plugins. It lists the plugins folder with its hashes before, after the install and after the uninstall, into
# lab/results/autowheeliemod-2026-12-21/setup-wine/steps.txt. Run lab/real-game/run.sh once first: it downloads the demo.
set -euo pipefail
H="$(cd "$(dirname "$0")" && pwd)"; ROOT="$(cd "$H/../../.." && pwd)"; PT="$ROOT/lab/plugin-test-host"
IN="$(cd "$1" && pwd)"; KEEP="${2:-}"
R="$(mktemp -d)"; trap 'rm -rf "$R"' EXIT; mkdir -p "$R/game"
C="$ROOT/lab/real-game/cache/mxbikes/beta21g/game"; cp -r "$C/mxbikes.exe" "$C/plugins" "$R/game/"
cp "$IN/WheelieSetup.exe" "$R/"; cp -a "$PT/build/wpfx" "$R/wpfx"; cp "$PT/build/wine"/wine-mono-*.msi "$R/wine-mono.msi"
OUT="$ROOT/lab/results/autowheeliemod-2026-12-21/setup-wine"; mkdir -p "$OUT"
wine_run() { "$ROOT/lab/sandbox.sh" --rw "$R" -- bash -c 'cd "$0"; export WINEPREFIX="$0/wpfx" WINEDEBUG=-all WINEDLLOVERRIDES=mshtml=; "$@"; echo "exit $?"; wineserver -w' "$R" "$@"; }
list() { echo "== $1"; (cd "$R/game" && find . -type f ! -path '*/ui/*' | LC_ALL=C sort | xargs -d '\n' sha256sum; echo "files in plugins/wheelie_data/ui: $(find plugins/wheelie_data/ui -type f 2>/dev/null | wc -l)"); }
wine_run wine msiexec /i "$R/wine-mono.msi" /qn >/dev/null
{ list before
  echo '$ WheelieSetup.exe /install /game <game>'; wine_run wine "$R/WheelieSetup.exe" /install /game "Z:${R//\//\\}\\game"
  list 'after /install'
  if [ -n "$KEEP" ]; then rm -rf "$KEEP"; mkdir -p "$KEEP"; bash "$ROOT/lab/copy-out-check.sh" "$R" 'game/plugins/*' 'game/plugins/wheelie_data/*' 'game/plugins/wheelie_data/ui/*'; cp -r "$R/game/plugins/"{wheelie.dlo,xinput64.dli,wheelie_data} "$KEEP/"; fi
  echo '$ WheelieSetup.exe /uninstall /game <game>'; wine_run wine "$R/WheelieSetup.exe" /uninstall /game "Z:${R//\//\\}\\game"
  list 'after /uninstall'
} 2>&1 | sed "s#$R#\$R#g" | tee "$OUT/steps.txt"
