#!/usr/bin/env bash
# usage: rig.sh <the release's MXB_Launch folder>: builds rig.c and pad.c with MinGW and runs them with the release's own
# plugins under Wine in lab/sandbox.sh (no network, only its scratch folder in view).
set -eu
H="$(cd "$(dirname "$0")" && pwd)"; L="$H/../.."; B="$L/plugin-test-host/build"; T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
mkdir -p "$T/run/plugins"; cp "$1"/mxb_launch.dlo "$1"/mxb_launch.dli "$1"/mxb_launch.ini "$T/run/plugins/"
# The bike data struct alone, from the header the plugin test host fetched (it is C++).
tac "$B/mxb_api.h" | tr -d "\r" | sed -n "/^} SPluginsBikeData_t;/,/^typedef struct/p" | tac > "$T/bike.h"
x86_64-w64-mingw32-gcc -O1 -static -I"$T" -o "$T/run/rig.exe" "$H/rig.c"
x86_64-w64-mingw32-gcc -O1 -static -shared -o "$T/run/xinput1_4.dll" "$H/pad.c"
cp -a "$B/wpfx" "$T/wpfx"
"$L/sandbox.sh" --rw "$T" --env WINEPREFIX="$T/wpfx" --env WINEDEBUG=-all --env "WINEDLLOVERRIDES=mscoree,mshtml=;xinput1_4=n" -- \
  bash -c 'cd "$0/run" && xvfb-run -a timeout 100 wine rig.exe' "$T" | tr -d '\r'
