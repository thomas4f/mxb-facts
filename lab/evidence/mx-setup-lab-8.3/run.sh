#!/usr/bin/env bash
# SetupPilot MX 8.3 (formerly MX Setup Lab) by cross6200. From this release on, its LICENCE.txt forbids modifying and
# decompiling it, so this covers public facts only (rule 6): the download's SHA-256 and the list of files in it with
# theirs, the installer's type and code-signing entry, its LICENCE.txt and READMEs (the docs any player reads), and its
# mxb-mods.com page. Nothing is run, installed, unpacked or disassembled.
# Run it with the folder that holds 1796198384-setuppilot-mx-8.3-1.zip from
# https://mxb-mods.com/wp-content/uploads/2026/11/1796198384-setuppilot-mx-8.3-1.zip (the file attached to its mxb-mods.com
# page). The page command fetches the page as it is when run; the committed output is from the card's date.
. "$(dirname "$0")/../ev.sh"
Z=1796198384-setuppilot-mx-8.3-1.zip
ev files "sha256sum $Z; unzip -q -o $Z -d \$W && cd \$W && find . -type f | sort | xargs sha256sum"
ev file "unzip -q -o $Z -d \$W && cd \$W && find . -type f | sort | xargs file"
# Code signing: the Security (certificate) directory entry of the installer (0 = not signed).
ev signature "unzip -q -o $Z -d \$W && cd \$W && objdump -p Installer_SetupPilot_MX.exe | grep -E 'file format|Security Directory'"
# The docs that come with it: the licence and the English README (the lines the card quotes are among them); the French
# README's hash is in files.txt.
ev licence "unzip -p $Z LICENCE.txt | sha256sum | cut -c1-64; unzip -p $Z LICENCE.txt"
ev readme "unzip -p $Z README_EN.txt | cat -n"
ev mxb-mods "curl -sSL -A 'Mozilla/5.0' https://mxb-mods.com/mx-setup-2/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^Description\$/,/^Mod Rating/p'"
