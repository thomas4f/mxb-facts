#!/usr/bin/env bash
# Rebuilds trackfilter.dlo from the source with the README's command and compares it with the release's file. The release names
# its compiler: MinGW-Builds GCC 15.2.0 rev0, from
# https://github.com/niXman/mingw-builds-binaries/releases/download/15.2.0-rt_v13-rev0/x86_64-15.2.0-release-win32-seh-msvcrt-rt_v13-rev0.7z
# (or its ucrt build, whichever the folder holds). It is a Windows program, so it runs under Wine, in lab/sandbox.sh.
# usage: rebuild.sh <source checkout> <folder with mingw64> <release trackfilter.dlo>
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"; W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT; MGW="$(cd "$2" && pwd)"
cp -r "$1" "$W/src"; cp "$3" "$W/release.dlo"
cat > "$W/b.sh" <<'B'
set -e; export WINEPREFIX="$W/pfx" WINEDEBUG=-all WINEPATH="Z:${MGW//\//\\}\\mingw64\\bin"; cd "$W/src"
wine g++.exe --version | head -1
wine g++.exe -std=c++17 -O2 -Wall -Wextra '-Ithird_party\hde' -shared -static -static-libgcc -static-libstdc++ -o trackfilter.dlo 'src\plugin.cpp' 'src\categories.cpp' 'src\log.cpp' 'src\hook.cpp' 'third_party\hde\hde64.c' -lshell32 -lole32
wineserver -k || true
B
"$HERE/../../sandbox.sh" --rw "$W" --ro "$MGW" --env "W=$W" --env "MGW=$MGW" -- bash "$W/b.sh" 2>&1 | tr -d '\r' | grep -v '^$' | tail -n 5
cd "$W"; sha256sum src/trackfilter.dlo release.dlo; echo "bytes that differ: $(cmp -l src/trackfilter.dlo release.dlo | wc -l) of $(stat -c %s release.dlo)"
"$HERE/../pe_cmp.py" src/trackfilter.dlo release.dlo || true
# The link time stamp also stands in the export table, 4 bytes into it.
objdump -h release.dlo | awk '$2==".edata"{print "the export table starts at file offset 0x" $6 "; its time stamp is the 4 bytes from 0x..." substr($6,length($6)-1)+4 " on"}'
