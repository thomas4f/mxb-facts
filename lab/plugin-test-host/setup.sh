#!/bin/bash
# Sets up the plugin test host: installs Wine, MinGW, Xvfb and strace when missing, unpacks the pinned Wine that every
# sandboxed run uses (below), builds mxbikes.exe,
# gpbikes.exe and victim.dlo into build/ (src/build.sh), makes the
# Wine prefix, and runs a smoke test with the bystander plugin only. Safe to run again: it skips what is done.
# Run as root (cloud sessions are), or with sudo available.
set -euo pipefail
H="$(cd "$(dirname "$0")" && pwd)"
B="$H/build"
SUDO=""; [ "$(id -u)" = 0 ] || SUDO="sudo"

# 1. Packages, only those that are missing.
need=()
command -v wine >/dev/null || need+=(wine64 wine)
command -v x86_64-w64-mingw32-g++ >/dev/null || need+=(g++-mingw-w64-x86-64)
command -v xvfb-run >/dev/null || need+=(xvfb xauth)
command -v strace >/dev/null || need+=(strace)
command -v unshare >/dev/null || need+=(util-linux)
command -v bwrap >/dev/null || need+=(bubblewrap)
command -v xdotool >/dev/null || need+=(xdotool)
command -v import >/dev/null || need+=(imagemagick)
command -v 7z >/dev/null || need+=(p7zip-full)
# The pinned Wine below starts through its 32-bit loader even for 64-bit programs, so a fresh container needs the i386
# C library and the few i386 libraries its wineboot loads ("/lib/ld-linux.so.2: could not open" otherwise); without
# FreeType and Fontconfig an installer's window fails to read its text ("A call to an OS function failed").
if [ ! -e /lib/ld-linux.so.2 ] || ! dpkg -s libfreetype6:i386 >/dev/null 2>&1; then
  dpkg --print-foreign-architectures | grep -qx i386 || $SUDO dpkg --add-architecture i386
  need+=(libc6:i386 libfreetype6:i386 libfontconfig1:i386 libx11-6:i386 libxext6:i386 libxrender1:i386 libgl1:i386
    libgnutls30t64:i386)
fi
if [ ${#need[@]} -gt 0 ]; then
  $SUDO apt-get update -q
  DEBIAN_FRONTEND=noninteractive $SUDO apt-get install -y -q --no-install-recommends "${need[@]}"
fi
# 1b. The Wine every run uses: WineHQ's development build, pinned by SHA-256 and unpacked (not installed) into build/wine,
# with the Wine Mono it asks for. ../sandbox.sh puts it first on the PATH, so tools and the game run under it rather than
# Ubuntu's Wine 9.0, whose packages above stay for the libraries both need. Evaluated: Wine 9.0 lacks crealf in ucrtbase
# (NumPy stops), ICU (Qt 6 stops: its Qt6Core.dll needs icuuc.dll) and a working WebView/Chromium window (Electron apps
# showed black); Wine 11.0 stable has crealf but no ICU; 11.23 has both. To re-run evidence made under Wine 9.0, set
# LAB_WINE=system for that run.
WINE_VER=11.23~noble-1
WINE_DEBS=(
  "wine-devel_${WINE_VER}_amd64.deb 4e8a42efe0c31b9d5c755bf20fb52a490f40dc3035005e427c172b61ab5b9a24"
  "wine-devel-amd64_${WINE_VER}_amd64.deb 14edbe03dc79dd6f22a3464de0edb6cece98fe64f1624d796986a1606cefbeae"
  "wine-devel-i386_${WINE_VER}_i386.deb 65694e8990fd36252a49fd5f3cf02237d1b93ea2925db07c942098f947c219d9"
)
MONO="wine-mono-11.3.0-x86.msi df2dfc1665c2511882e7cabd56eafd0c0a3d94e5a7e86f969277f6c189d418d3"
W="$B/wine"
if [ ! -f "$W/.ok" ] || [ "$(cat "$W/.ok")" != "$WINE_VER" ]; then
  rm -rf "$W"; mkdir -p "$W/dl"
  for d in "${WINE_DEBS[@]}"; do
    set -- $d
    curl -fsSL --retry 3 -A mxb-facts-fetch/1.0 -o "$W/dl/$1" "https://dl.winehq.org/wine-builds/ubuntu/pool/main/w/wine/$1"
    echo "$2  $W/dl/$1" | sha256sum -c --status || { echo "setup: $1 doesn't match its SHA-256" >&2; exit 1; }
    dpkg -x "$W/dl/$1" "$W/root"
  done
  set -- $MONO
  curl -fsSL --retry 3 -A mxb-facts-fetch/1.0 -o "$W/$1" "https://dl.winehq.org/wine/wine-mono/11.3.0/$1"
  echo "$2  $W/$1" | sha256sum -c --status || { echo "setup: $1 doesn't match its SHA-256" >&2; exit 1; }
  rm -rf "$W/dl"; echo "$WINE_VER" > "$W/.ok"
fi
[ "${LAB_WINE:-}" = system ] || export PATH="$W/root/opt/wine-devel/bin:$PATH"

# Wine 9.0 (Ubuntu 24.04) aborts with "free(): invalid pointer" when the runtime dir is missing.
mkdir -p "/run/user/$(id -u)" 2>/dev/null || $SUDO mkdir -p "/run/user/$(id -u)"
chmod 700 "/run/user/$(id -u)" 2>/dev/null || true

# 2. Build, only when the sources or this script changed since the last good build.
mkdir -p "$B"
hashes="$B/.setup.sha256"
if ! sha256sum --check --status "$hashes" 2>/dev/null; then
  rm -f "$hashes"
  "$H/src/build.sh" "$B"
  rm -rf "$B/wpfx"
  # No Mono or Gecko in the shared prefix (a case that needs Mono installs the pinned one itself); without the override,
  # WineHQ's wineboot waits on a dialog offering to download them.
  WINEPREFIX="$B/wpfx" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree,mshtml=" timeout 300 xvfb-run -a wine wineboot -i >/dev/null 2>&1
  # Smoke test: the host with the bystander plugin only, offline. It must end cleanly.
  rm -rf "$B/run/smoke"; mkdir -p "$B/run/smoke"
  S="$B" bash "$H/src/runcase.sh" smoke --frames 60 victim.dlo
  grep -q '^host: clean exit' "$B/run/smoke/host.log" || { echo "plugin test host: smoke test failed, see $B/run/smoke/host.log" >&2; tail -n 20 "$B/run/smoke/host.log" "$B/run/smoke/wine.log" >&2; exit 1; }
  rm -rf "$B/run/smoke-gpb"; mkdir -p "$B/run/smoke-gpb"
  GAME=gpbikes S="$B" bash "$H/src/runcase.sh" smoke-gpb --frames 60 victim.dlo
  grep -q '^host: clean exit' "$B/run/smoke-gpb/host.log" || { echo "plugin test host: GP Bikes smoke test failed, see $B/run/smoke-gpb/host.log" >&2; exit 1; }
  sha256sum "$H/setup.sh" "$H/src/build.sh" "$H/src/host.cpp" "$H/src/victim.cpp" "$H/src/runcase.sh" "$H/../sandbox.sh" > "$hashes"
fi
echo "plugin test host ready: $B (run a case with: S=$B $H/src/runcase.sh <case> <host args>)"
