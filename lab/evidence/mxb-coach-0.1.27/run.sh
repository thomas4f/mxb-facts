#!/usr/bin/env bash
# MXB Coach 0.1.27. Its End User License Agreement (version 2026-10-20, section 2, from the template every app of its author shares:
# legal/EULA.template.txt and legal/apps.json in Frostn1/mxb-app) forbids reverse engineering, decompiling and
# disassembling it, and using AI models or AI-assisted tools to do so, so this covers public facts only (rule 6): the
# release files' hashes and types, the code signatures, the update feed, and the repositories' tags, licence files and
# READMEs. Nothing is run, unpacked or disassembled, and no source is read.
# Run it with the folder that holds MXB-Coach-0.1.27-x64.exe, MXB-Coach-0.1.27-x64.exe.sig and latest.json from
# https://github.com/Frostn1/mxb-coach/releases/tag/v0.1.27, and a clone of https://github.com/Frostn1/mxb-app (git only; the release
# repository's README is read from https://github.com/Frostn1/mxb-coach at the commit named below). The commands that fetch pages
# fetch them as they are when run; the committed output is from the card's date. Needs osslsigncode.
. "$(dirname "$0")/../ev.sh"
T=32b7c20b7a715924820177f475466799ffc8ca91; export T
E='MXB-Coach-0.1.27-x64.exe'; export E
ev files "sha256sum \"\$E\" \"\$E.sig\" latest.json"
ev file "file \"\$E\" \"\$E.sig\" latest.json"
# Code signing: the Security (certificate) directory entry of each program's header, then an Authenticode check against
# Microsoft's "Identity Verification Root Certificate Authority 2020" (Windows trusts it; Linux's CA bundle doesn't hold
# it), fetched from Microsoft's PKI page. Only the common name of each certificate subject is kept (rule 10).
ev signature "curl -sSL -o \$W/root.crt 'http://www.microsoft.com/pkiops/certs/Microsoft%20Identity%20Verification%20Root%20Certificate%20Authority%202020.crt' && openssl x509 -inform DER -in \$W/root.crt -out \$W/root.pem && openssl x509 -in \$W/root.pem -noout -subject -fingerprint -sha256; for f in \"\$E\"; do echo \"== \$f\"; objdump -p \"\$f\" | grep -E 'file format|Security Directory'; osslsigncode verify -CAfile \$W/root.pem -TSA-CAfile \$W/root.pem -in \"\$f\" 2>&1 | sed -E 's/^(\\s*Subject: ).*(CN=[^,]*).*/\\1\\2/' | grep -vE '^\\s*$'; done"
# The update feed published with the release (latest.json): version, date, file links, the trusted comment of each update
# signature, and the release notes' headings. The signature isn't checked: its public key is in the app.
ev feed "python3 -I -c 'import base64,json,sys;d=json.load(open(sys.argv[1]));print(d[\"version\"],d[\"pub_date\"]);[print(k,v[\"url\"],[l for l in base64.b64decode(v[\"signature\"]).decode().splitlines() if l.startswith(\"trusted comment\")]) for k,v in d[\"platforms\"].items()];print(d.get(\"notes\",\"\"))' latest.json; printf '.sig: '; base64 -d \"\$E.sig\" | grep '^trusted comment'"
# The source repository: the tags for this app and the commit each points to, and which folders under apps/ the tagged
# commit and the newest public commit hold (git metadata only; no source is read).
ev repo "git -C \$SRC ls-remote --tags origin 'coach-v*' | tail -5; echo; git -C \$SRC fetch -q origin tag coach-v0.1.27 && echo '== apps/ at the tag coach-v0.1.27' && git -C \$SRC ls-tree --name-only coach-v0.1.27 apps/ && git -C \$SRC log --format='%H %cs %s' -1 coach-v0.1.27; echo; git -C \$SRC log --format='%H %cs %s' -1 \$T; echo '== apps/ at the newest public commit'; git -C \$SRC ls-tree --name-only \$T apps/"
# The licence: its End User License Agreement at the newest public commit, with its SHA-256, and the lines the card quotes.
ev licence "cd \$SRC && printf '%s %s\n' \$(git show \$T:apps/coach/src-tauri/legal/EULA.txt | sha256sum | cut -c1-64) apps/coach/src-tauri/legal/EULA.txt; git show \$T:apps/coach/src-tauri/legal/EULA.txt | grep -nE 'END USER|^Version|prohibits|It covers|^1\\.|free of charge|^2\\.|reverse engineer|AI models'; echo '== the repository code licence'; git show \$T:LICENSE | head -5"
# The release repository's README, and the lines of the source repository's README about this app.
ev readme "curl -sSL https://raw.githubusercontent.com/Frostn1/mxb-coach/859453ad69a0addb066d79356f45d4eaa97c3fa9/README.md | cat -n; echo '== Frostn1/mxb-app README'; git -C \$SRC show \$T:README.md | grep -nE 'MXB Coach|coach'"
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mxb-coach/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^Quick jump/,/^Mod Rating/p'"
