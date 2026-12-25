#!/usr/bin/env bash
# Frost Converter 0.6.16. Its End User License Agreement (version 2026-10-20, section 2, from the template every app of its author shares:
# legal/EULA.template.txt and legal/apps.json in Frostn1/mxb-app) forbids reverse engineering, decompiling and
# disassembling it, and using AI models or AI-assisted tools to do so, so this covers public facts only (rule 6): the
# release files' hashes and types, the code signatures, the update feed, and the repositories' tags, licence files and
# READMEs. Nothing is run, unpacked or disassembled, and no source is read.
# Run it with the folder that holds Frost-Converter-0.6.16-x64.exe Frost-Converter-0.6.16-portable.exe, Frost-Converter-0.6.16-x64.exe.sig and latest.json from
# https://github.com/Frostn1/frost-converter/releases/tag/v0.6.16, and a clone of https://github.com/Frostn1/mxb-app (git only; the release
# repository's README is read from https://github.com/Frostn1/frost-converter at the commit named below). The commands that fetch pages
# fetch them as they are when run; the committed output is from the card's date. Needs osslsigncode.
. "$(dirname "$0")/../ev.sh"
T=55ad5697f545e800059231358928a0017853b282; export T
E='Frost-Converter-0.6.16-x64.exe'; export E
ev files "sha256sum \"\$E\" Frost-Converter-0.6.16-portable.exe \"\$E.sig\" latest.json"
ev file "file \"\$E\" Frost-Converter-0.6.16-portable.exe \"\$E.sig\" latest.json"
# Code signing: the Security (certificate) directory entry of each program's header, then an Authenticode check against
# Microsoft's "Identity Verification Root Certificate Authority 2020" (Windows trusts it; Linux's CA bundle doesn't hold
# it), fetched from Microsoft's PKI page. Only the common name of each certificate subject is kept (rule 10).
ev signature "curl -A mxb-facts-fetch/1.0 -sSL -o \$W/root.crt 'http://www.microsoft.com/pkiops/certs/Microsoft%20Identity%20Verification%20Root%20Certificate%20Authority%202020.crt' && openssl x509 -inform DER -in \$W/root.crt -out \$W/root.pem && openssl x509 -in \$W/root.pem -noout -subject -fingerprint -sha256; for f in \"\$E\" Frost-Converter-0.6.16-portable.exe; do echo \"== \$f\"; objdump -p \"\$f\" | grep -E 'file format|Security Directory'; osslsigncode verify -CAfile \$W/root.pem -TSA-CAfile \$W/root.pem -in \"\$f\" 2>&1 | sed -E 's/^(\\s*Subject: ).*(CN=[^,]*).*/\\1\\2/' | grep -vE '^\\s*$'; done"
# The update feed published with the release (latest.json): version, date, file links, the trusted comment of each update
# signature, and the release notes' headings. The signature isn't checked: its public key is in the app.
ev feed "python3 -I -c 'import base64,json,sys;d=json.load(open(sys.argv[1]));print(d[\"version\"],d[\"pub_date\"]);[print(k,v[\"url\"],[l for l in base64.b64decode(v[\"signature\"]).decode().splitlines() if l.startswith(\"trusted comment\")]) for k,v in d[\"platforms\"].items()];print(d.get(\"notes\",\"\"))' latest.json; printf '.sig: '; base64 -d \"\$E.sig\" | grep '^trusted comment'"
# The source repository: the tags for this app and the commit each points to, and which folders under apps/ the tagged
# commit and the newest public commit hold (git metadata only; no source is read).
ev repo "git -C \$SRC ls-remote --tags origin 'converter-v*' | tail -5; echo; git -C \$SRC log --format='%H %cs %s' -1 \$T; echo '== apps/ at the newest public commit'; git -C \$SRC ls-tree --name-only \$T apps/"
# The licence: the converter's source isn't public (legal/apps.json marks it private), so its End User License Agreement
# is read from the template every app's agreement is written from (legal/EULA.template.txt, with legal/apps.json's entry
# for apps/converter, product "fbx3edf"), at the newest public commit, with their SHA-256.
ev licence "cd \$SRC && for f in legal/EULA.template.txt legal/apps.json; do printf '%s %s\n' \$(git show \$T:\$f | sha256sum | cut -c1-64) \$f; done; git show \$T:legal/EULA.template.txt | grep -nE 'END USER|^Version|prohibits|It covers|^1\\.|^2\\.|reverse engineer|AI models'; git show \$T:legal/apps.json | python3 -I -c 'import json,sys;d=json.load(sys.stdin);print(\"version\",d[\"version\"]);a=[x for x in d[\"apps\"] if x[\"dir\"]==\"apps/converter\"][0];print(json.dumps(a,indent=1));print(\"model one_time:\",json.dumps(d[\"models\"][a[\"model\"]],indent=1))'; echo '== apps/converter at that commit'; git show \$T:apps/converter >/dev/null 2>&1 && echo present || echo absent"
ev readme "curl -A mxb-facts-fetch/1.0 -sSL https://raw.githubusercontent.com/Frostn1/frost-converter/918036e52e64e1dc5e8b5e010b9d411f1b286e42/README.md | cat -n; echo '== Frostn1/mxb-app README'; git -C \$SRC show \$T:README.md | grep -niE 'fbx3edf|converter'"
ev mxb-mods "curl -A mxb-facts-fetch/1.0 -sSL https://mxb-mods.com/fbx3edf/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^Quick jump/,/^Mod Rating/p'"
