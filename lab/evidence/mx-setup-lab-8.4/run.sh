#!/usr/bin/env bash
# SetupPilot MX 8.4 (formerly MX Setup Lab) by cross6200. Its LICENCE.txt forbids modifying and decompiling it "without written
# permission from cross6200". The permission given in issue #170 names "the publicly distributed version 8.3", so for 8.4 only
# public facts are covered here (rule 6): the release's hashes and file types, its code-signature entries, its licence and
# READMEs, its mxb-mods.com page, and the source of SetupPilot MX's built-in version that the author publishes under GPL-3.0 in
# the repository of MXB Engine & Tyre Damage. Nothing of 8.4 is read inside, unpacked beyond its own installer, or disassembled;
# its one offline run is lab/results/mx-setup-lab-8.4/ (installer.sh, then one ride in the real game).
# Run it with the folder that holds 1797400683-setuppilot-mx-8.4.zip from
# https://mxb-mods.com/wp-content/uploads/2026/12/1797400683-setuppilot-mx-8.4.zip (the file attached to its mxb-mods.com page
# on 16 Dec 2026), and a checkout of https://github.com/anthony-dupont02/mxb-engine-tyre-damage at the commit named below.
. "$(dirname "$0")/../ev.sh"
Z=1797400683-setuppilot-mx-8.4.zip
ev files "sha256sum $Z; unzip -q -o $Z -d \$W && cd \$W && find . -type f | sort | xargs sha256sum"
ev file "unzip -q -o $Z -d \$W && cd \$W && find . -type f | sort | xargs file"
# The code-signature entry of the installer (the PE header's Security Directory): no signature when it is 0.
ev signature "unzip -q -o $Z -d \$W && objdump -p \$W/Installer_SetupPilot_MX.exe | grep -E 'file format|Security Directory'"
ev licence "unzip -p $Z LICENCE.txt | sha256sum | cut -c1-64; unzip -p $Z LICENCE.txt"
ev readme "unzip -p $Z README_EN.txt | cat -n"
ev mxb-mods "curl -sS -A 'mxb-facts-fetch/1.0' 'https://mxb-mods.com/wp-json/wp/v2/posts/199182?_fields=link,date,modified,title,content' | python3 -I -c 'import json,sys,re,html;d=json.load(sys.stdin);print(d[\"link\"],d[\"date\"],d[\"modified\"]);print(html.unescape(d[\"title\"][\"rendered\"]));t=re.sub(r\"<[^>]+>\",\" \",d[\"content\"][\"rendered\"]);print(re.sub(r\"\\s+\",\" \",html.unescape(t))[:3000])'"
# The permission of issue #170 and the version it names.
ev permission "curl -sS -A 'mxb-facts-fetch/1.0' https://api.github.com/repos/thomas4f/mxb-facts/issues/170 | python3 -I -c 'import json,sys;d=json.load(sys.stdin);print(\"#%d\" % d[\"number\"], d[\"created_at\"], d[\"html_url\"]);print(d[\"body\"][:2500])'"
# SetupPilot MX's source as the author publishes it: built into MXB Engine & Tyre Damage, under GPL-3.0; no tag or version
# ties it to the standalone 8.4.
ev source "cd \"\$SRC\" && git rev-parse HEAD && git log -1 --format='%ad %s' --date=short && head -3 LICENSE && sed -n '1,13p' README.md && git ls-files src/setuppilot 'SetupPilot MX - Analyseur.html' && git log --format='%ad %h %s' --date=short -- src/setuppilot | head -8 && sed -n '1,5p;17,22p' src/setuppilot/lab.c && sed -n '17,34p' CMakeLists.txt && git tag"
