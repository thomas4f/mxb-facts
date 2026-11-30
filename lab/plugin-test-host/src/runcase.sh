#!/bin/bash
# usage: [GAME=gpbikes] runcase.sh <case> <host args...>
# Runs mxbikes.exe (or gpbikes.exe with GAME=gpbikes, for GP Bikes plugins) in $S/run/<case>/ (put the plugins under test there first, in plugins/ as in the game;
# the host and victim.dlo are copied in when missing)
# in the sandbox (../../sandbox.sh: no network, an empty environment), on a virtual screen (Xvfb), traced by strace and WINEDEBUG=+loaddll.
# $S is the build folder from setup.sh (it holds the Wine prefix wpfx/).
S="${S:-$(cd "$(dirname "$0")/.." && pwd)/build}"
SB="$(cd "$(dirname "$0")/../.." && pwd)/sandbox.sh"
c=$1; shift
G="${GAME:-mxbikes}.exe"
cd "$S/run/$c" || exit 1
[ -f "$G" ] || cp "$S/$G" .
[ -f victim.dlo ] || cp "$S/victim.dlo" .
mkdir -p "/run/user/$(id -u)" 2>/dev/null; chmod 700 "/run/user/$(id -u)" 2>/dev/null
# The program under test gets none of the runner's keys (the analysis workflow's API key, GitHub tokens).
unset ANTHROPIC_API_KEY GH_TOKEN GITHUB_TOKEN
# Each case gets its own copy of the Wine prefix, beside its folder, so nothing a tool leaves there reaches the next case.
# It stays after the run, for reading its registry; delete build/run/<case>.wpfx when done (each is a few hundred MB).
P="$S/run/$c.wpfx"; rm -rf "$P"; cp -a "$S/wpfx" "$P"
export WINEPREFIX=$P WINEDEBUG=+loaddll,err+all${WINEDEBUG_EXTRA:+,$WINEDEBUG_EXTRA} WINEDLLOVERRIDES="mscoree,mshtml="
find . -type f | sort > before.lst
# The sandbox (../../sandbox.sh): no network, an empty environment, and only this case's folder and prefix in view.
timeout 600 "$SB" --rw "$S/run/$c" --rw "$P" \
  --env WINEPREFIX="$WINEPREFIX" --env WINEDEBUG="$WINEDEBUG" --env WINEDLLOVERRIDES="$WINEDLLOVERRIDES" -- xvfb-run -a -s "-screen 0 1280x720x24" \
  strace -f -qq -o strace.log -e trace=socket,connect,sendto,bind,openat,unlinkat,renameat,renameat2,mkdirat,execve \
  wine "$G" "$@" > host.log 2> wine.log
echo "exit=$?" >> host.log
find . -type f | sort > after.lst
