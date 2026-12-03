#!/usr/bin/env bash
# MXB A-Kit Studio Pro 1.1.6 by DankMaps. mxbtt.com's terms (clause 6.3) forbid reverse engineering and decompiling its plugin,
# MXB_AKit_Studio.dlo, in section 6, its "Software Licensing & Digital Goods Agreement", which the Pro edition is sold under,
# so this covers public facts only (rule 6): the download's SHA-256 and the list of files in it with theirs, the program
# files' type and code-signing entry, its README (the doc any player reads), the releases repository's tags and history, and
# its mxb-mods.com page. Nothing is run, installed or disassembled, and the plugins, the installer and the batch file aren't read.
# Run it with the folder that holds MXB_AKit_Studio_PRO_V1.1.6.zip from
# https://github.com/DankMaps/MXB-A-Kit-Pro-Release-files/releases/download/V1.1.6_pro/MXB_AKit_Studio_PRO_V1.1.6.zip, and a
# clone of https://github.com/DankMaps/MXB-A-Kit-Pro-Release-files (git only). The commands that fetch pages fetch them as
# they are when run; the committed output is from the card's date.
. "$(dirname "$0")/../ev.sh"
Z=MXB_AKit_Studio_PRO_V1.1.6.zip
# The zip names its entries with backslashes (plugins\MXB_AKit_Studio.dlo); unzip warns and writes them as folders.
ev files "sha256sum $Z; { unzip -q -o $Z -d \$W 2>/dev/null; true; } && cd \$W && find . -type f | sort | xargs -d '\n' sha256sum"
ev file "unzip -l $Z; { unzip -q -o $Z -d \$W 2>/dev/null; true; } && cd \$W && find . -name '*.dlo' -o -name '*.exe' | sort | xargs -d '\n' file"
# Code signing: the Security (certificate) directory entry of each program file (0 = not signed).
ev signature "{ unzip -q -o $Z -d \$W 2>/dev/null; true; } && cd \$W && find . -name '*.dlo' -o -name '*.exe' | sort | while read -r f; do echo \"== \$f\"; objdump -p \"\$f\" | grep -E 'file format|Security Directory'; done"
ev readme "unzip -p $Z README_INSTALLATION.txt"
# The releases repository: the release tags and its history (git metadata only), and its files.
ev repo "git -C \$SRC ls-remote --tags origin; echo; git -C \$SRC log --format='%H %cs %s' origin/HEAD; echo; git -C \$SRC ls-tree --name-only origin/HEAD"
# Shop, payment and donation words in its README.
ev money "unzip -p $Z README_INSTALLATION.txt | grep -niE 'price|\\\$|pro|paid|licen|subscri|donat|ko-?fi|patreon|paypal' || true"
# Its mxb-mods.com page's text and download buttons (the generic User-Agent the inventory uses).
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mxb-a-kit-studio/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();[print('button:',html.unescape(u)) for b in re.findall(r'class=.download-container[^>]*>(.*?)</a>',t,re.S) for u in re.findall(r'href=.([^\\\"]+).',b)];t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^button/p;/^Description\$/,/^Mod Rating/p'"
