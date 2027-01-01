#!/usr/bin/env bash
# Rebuilds the program with the release workflow's command and compares every file with those in the release's AppImage. The .NET
# SDK is 11.0.100, the one the release's files name (runtime 10.0.15), and the source stands at the workflow's own path, as the
# compiler writes that path into the program.
# usage: rebuild.sh <source checkout> <unpacked AppImage> <folder with the .NET SDK>
set -eu
P=/home/runner/work/MX-Bikes-Mod-manager-for-linux/MX-Bikes-Mod-manager-for-linux; O="$(mktemp -d)"; trap 'rm -rf "$O"' EXIT
mkdir -p "$(dirname $P)"; rm -rf "$P"; git -c advice.detachedHead=false clone -q "$1" "$P"; git -C "$P" -c advice.detachedHead=false checkout -q "$(git -C "$1" rev-parse HEAD)"
export DOTNET_ROOT="$3" PATH="$3:$PATH" DOTNET_NOLOGO=1 DOTNET_CLI_TELEMETRY_OPTOUT=1
git -C "$P" remote set-url origin https://github.com/ViliHun609/MX-Bikes-Mod-manager-for-linux; echo "dotnet $(dotnet --version)"; git -C "$P" rev-parse HEAD
(cd "$P" && dotnet publish src/MXBikesModManager/MXBikesModManager.csproj -c Release -r linux-x64 --self-contained true -p:DebugType=None -p:DebugSymbols=false -o "$O/publish" 2>&1 | grep -E 'error|Warn|->' | sed "s|$O||" || true)
A="$2/usr/bin"; (cd "$A" && find . -type f | sort) > "$O/a"; (cd "$O/publish" && find . -type f | sort) > "$O/b"
echo "files in the release: $(wc -l < "$O/a"), in the rebuild: $(wc -l < "$O/b")"; echo "only in one:"; diff "$O/a" "$O/b" || true
n=0; d=0; while read -r f; do [ -f "$O/publish/$f" ] || continue; if cmp -s "$A/$f" "$O/publish/$f"; then n=$((n+1)); else d=$((d+1)); echo "differs: $f"; fi; done < "$O/a"; echo "the same byte for byte: $n, different: $d"
