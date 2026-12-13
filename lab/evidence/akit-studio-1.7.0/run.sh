#!/usr/bin/env bash
# MXB A-Kit Studio 1.7.0 by DankMaps. mxbtt.com's terms (clause 6.3) forbid reverse engineering and decompiling its plugin,
# MXB_AKit_Studio.dlo, so this covers public facts only (rule 6): the download's SHA-256 and the list of files in it with
# theirs, the program files' type and code-signing entry, its README and release notes (the docs any player reads), the
# releases repository's update file, tags and history, mxbtt.com's terms and A-Kit Studio page, and its mxb-mods.com page.
# Nothing is run, installed or disassembled, and the plugin, the installer and the batch file aren't read.
# Run it with the folder that holds MXB_AKit_Studio_ReleaseV1.7.0.zip from
# https://github.com/DankMaps/MXB-AKit-Studio-Releases/releases/download/V1.7.0/MXB_AKit_Studio_ReleaseV1.7.0.zip, and a
# clone of https://github.com/DankMaps/MXB-AKit-Studio-Releases (git only). The commands that fetch pages fetch them as they
# are when run; the committed output is from the card's date.
. "$(dirname "$0")/../ev.sh"
Z=MXB_AKit_Studio_ReleaseV1.7.0.zip
ev files "sha256sum $Z; { unzip -q -o $Z -d \$W 2>/dev/null; true; } && cd \$W && find . -type f | sort | xargs -d '\n' sha256sum"
ev file "unzip -l $Z; { unzip -q -o $Z -d \$W 2>/dev/null; true; } && cd \$W && find . -name '*.dlo' -o -name '*.exe' | sort | xargs -d '\n' file"
# Code signing: the Security (certificate) directory entry of each program file (0 = not signed).
ev signature "{ unzip -q -o $Z -d \$W 2>/dev/null; true; } && cd \$W && find . -name '*.dlo' -o -name '*.exe' | sort | while read -r f; do echo \"== \$f\"; objdump -p \"\$f\" | grep -E 'file format|Security Directory'; done"
# The docs that come with it: the README and the release notes.
ev readme "unzip -p $Z README_INSTALLATION.txt"
ev release-notes "unzip -p $Z RELEASE_NOTES_V1.7.0.md"
# The releases repository: its update file (version.json), the release tags, and its history (git metadata only).
ev repo "git -C \$SRC ls-remote --tags origin; echo; git -C \$SRC log --format='%H %cs %s' origin/HEAD; echo; git -C \$SRC show origin/HEAD:version.json; echo; git -C \$SRC ls-tree --name-only origin/HEAD"
# mxbtt.com: clause 6.3 of its terms (the licence clause) and the A-Kit Studio page's prices and editions.
ev terms "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxbtt.com/terms | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=html.unescape(re.sub(r'<[^>]+>',' ',t));t=re.sub(r'\\\\s+',' ',t);[print(m.group(0)) for m in re.finditer(r'6\\\\.3 Anti-Tamper[^.]*\\\\([^)]*\\\\)[^.]*\\\\.',t)];[print('..',m.group(0)) for m in re.finditer(r'6 [^.]{0,40}Licensing[^.]*\\\\.',t)]\""
ev money "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxbtt.com/akit-studio | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=html.unescape(re.sub(r'<[^>]+>',' ',t));t=re.sub(r'\\\\s+',' ',t);[print('..',t[max(0,m.start()-80):m.end()+80]) for m in re.finditer(r'Get A-Kit Studio Pro|Download Free Edition|donat|ko-?fi|patreon|buymeacoffee',t,re.I)]\"; echo '== README and release notes'; unzip -p $Z README_INSTALLATION.txt RELEASE_NOTES_V1.7.0.md | grep -niE 'price|\\\$|pro|paid|licen|donat|ko-?fi|patreon|paypal' || true"
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mxb-a-kit-studio/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^Description\$/,/^Mod Rating/p'"
