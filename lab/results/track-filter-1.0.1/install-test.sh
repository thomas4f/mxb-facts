#!/usr/bin/env bash
# Track Filter 1.0.1's install.ps1 on a stand-in game folder that holds the demo's own ui.pkz, then the restore line of its
# Uninstall.bat, with and without a game update in between. PowerShell 7.5.4 for Linux runs the script as it is, in
# lab/sandbox.sh (no network).
# usage: install-test.sh <unpacked PowerShell> <unpacked release> <the demo's ui.pkz> > install-test.txt
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"; PS="$(cd "$1" && pwd)"; W="$(mktemp -d)"; trap 'rm -rf "$W"' EXIT
mkdir -p "$W/game/plugins"; cp -r "$2" "$W/rel"; cp "$3" "$W/game/ui.pkz"; printf MZ > "$W/game/mxbikes.exe"
ps() { "$HERE/../../sandbox.sh" --rw "$W" --ro "$PS" --env DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1 --env POWERSHELL_TELEMETRY_OPTOUT=1 -- "$PS/pwsh" -NoProfile "$@" 2>&1 | sed "s|$W||g"; }
state() { echo "== $1"; (cd "$W/game" && find . -type f | sort | xargs sha256sum); }
inst() { echo '$ install.ps1 -GameDir /game'; ps -File "$W/rel/install.ps1" -GameDir "$W/game"; }
state "the game folder before"
inst; state "after installing"
python3 -I - "$W/game/ui.pkz" "$3" <<'P'
import sys,zipfile
a,b=(zipfile.ZipFile(p) for p in sys.argv[1:]);A={i.filename:a.read(i) for i in a.infolist()};B={i.filename:b.read(i) for i in b.infolist()}
print('entries in ui.pkz that differ from the game\'s:',sorted(n for n in A.keys()|B.keys() if A.get(n)!=B.get(n)))
P
# A later game version brings another ui.pkz: here the same archive with one more file in it.
cp "$3" "$W/game/ui.pkz"; python3 -I -c "import sys,zipfile;zipfile.ZipFile(sys.argv[1],'a').writestr('from-a-game-update.txt','new')" "$W/game/ui.pkz"
state "a game update replaced ui.pkz"
inst; state "after installing again: the copy is still the older ui.pkz"
echo '$ the restore in Uninstall.bat'; sed -n 's/.*"\(\$bak=Join-Path.*\)"$/\1/p' "$W/rel/Uninstall.bat" > "$W/r.ps1"; sed -i "1s|^|\$game='$W/game';|" "$W/r.ps1"; ps -File "$W/r.ps1"
state "after it"
python3 -I -c "import sys,zipfile;print('the file the update brought is there:','from-a-game-update.txt' in zipfile.ZipFile(sys.argv[1]).namelist())" "$W/game/ui.pkz"
