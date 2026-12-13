#!/usr/bin/env bash
# MXB Engine & Tyre Damage 1.2.3 by cross6200. Its LICENCE.txt forbids modifying and decompiling it, so this covers public
# facts only (rule 6): the download's SHA-256 and the list of files in it with theirs, the program files' type and
# code-signing entry, its LICENCE.txt and READMEs (the docs any player reads), and its mxb-mods.com page. Nothing is run,
# installed or disassembled, and the scripts and plugins aren't read.
# Run it with the folder that holds 1796039426-mxb-engine-tyre-damage-1.2.3-1.zip from
# https://mxb-mods.com/wp-content/uploads/2026/11/1796039426-mxb-engine-tyre-damage-1.2.3-1.zip (the file attached to its
# mxb-mods.com page). The page command fetches the page as it is when run; the committed output is from the card's date.
. "$(dirname "$0")/../ev.sh"
Z=1796039426-mxb-engine-tyre-damage-1.2.3-1.zip
ev files "sha256sum $Z; unzip -q -o $Z -d \$W && cd \$W && find . -type f | sort | xargs sha256sum"
ev file "unzip -q -o $Z -d \$W && cd \$W && find . -name '*.dl?' | sort | xargs file"
# Code signing: the Security (certificate) directory entry of each program file (0 = not signed).
ev signature "unzip -q -o $Z -d \$W && cd \$W && for f in \$(find . -name '*.dl?' | sort); do echo \"== \$f\"; objdump -p \"\$f\" | grep -E 'file format|Security Directory'; done"
# The docs that come with it: the licence and the English README (the lines the card quotes are among them), the French
# README and the third-party notice.
ev licence "unzip -p $Z '*LICENCE.txt' | sha256sum | cut -c1-64; unzip -p $Z '*LICENCE.txt'"
ev readme "unzip -p $Z '*README_EN.txt'"
ev third-party "unzip -p $Z '*THIRD_PARTY_LICENCES.txt'"
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mxb-engine-tyre-damage-2/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^Description\$/,/^Mod Rating/p'"
