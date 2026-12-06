#!/usr/bin/env bash
# MXB App 0.20.35. Its End User License Agreement (apps/manager/src-tauri/legal/EULA.txt in its repository, section 2)
# forbids reverse engineering, decompiling and disassembling it, and using AI models or AI-assisted tools to do so, so this
# covers public facts only (rule 6): the release files' hashes and types, the installer's code signature, the update feed,
# the repository's tags, history, licence, README and changelog. Nothing is run, unpacked or disassembled, and the source
# in the repository isn't read.
# Run it with the folder that holds MXB-App-0.20.35-x64.exe, MXB-App-0.20.35-x64.exe.sig, latest.json, mxbsecure.dll and SHA256SUMS from
# https://github.com/Frostn1/mxb-app/releases/tag/v0.20.35, and a clone of https://github.com/Frostn1/mxb-app (git only, at
# any commit after the tag). The commands that fetch pages fetch them as they are when run; the committed output is from
# the card's date. Needs osslsigncode (apt install osslsigncode).
. "$(dirname "$0")/../ev.sh"
T=32b7c20b7a715924820177f475466799ffc8ca91
ev files "sha256sum MXB-App-0.20.35-x64.exe MXB-App-0.20.35-x64.exe.sig latest.json mxbsecure.dll SHA256SUMS; echo; cat SHA256SUMS; echo; sha256sum -c SHA256SUMS"
ev file "file MXB-App-0.20.35-x64.exe MXB-App-0.20.35-x64.exe.sig latest.json mxbsecure.dll SHA256SUMS"
# Code signing: the Security (certificate) directory entry of the installer's header, then an Authenticode check of it
# against Microsoft's "Identity Verification Root Certificate Authority 2020" (Windows trusts it; Linux's CA bundle doesn't
# hold it), fetched from Microsoft's PKI page. Only the common name of each certificate subject is kept (rule 10).
ev signature "for f in MXB-App-0.20.35-x64.exe mxbsecure.dll; do objdump -p \$f | grep -E 'file format|Security Directory'; done; curl -sSL -o \$W/root.crt 'http://www.microsoft.com/pkiops/certs/Microsoft%20Identity%20Verification%20Root%20Certificate%20Authority%202020.crt' && openssl x509 -inform DER -in \$W/root.crt -out \$W/root.pem && openssl x509 -in \$W/root.pem -noout -subject -fingerprint -sha256; for f in MXB-App-0.20.35-x64.exe mxbsecure.dll; do echo \"== \$f\"; osslsigncode verify -CAfile \$W/root.pem -TSA-CAfile \$W/root.pem -in \$f 2>&1 | sed -E 's/^(\\s*Subject: ).*(CN=[^,]*).*/\\1\\2/' | grep -vE '^\\s*$'; done"
# The update feed (latest.json, published with the release): the one the latest-release link serves now, compared with
# the release's own copy, then its version, date and file links, and the trusted comment of each update signature (the
# signature text is base64; its comment lines say which file was signed and when). The signature isn't checked: its public
# key is in the app.
# The release notes the update feed carries for this release, which the card quotes.
ev notes "python3 -I -c 'import json,sys;print(json.load(open(sys.argv[1]))[\"notes\"])' latest.json"
ev feed "curl -sSL -o \$W/latest.json https://github.com/Frostn1/mxb-app/releases/latest/download/latest.json && sha256sum \$W/latest.json latest.json | cut -c1-64; python3 -I -c 'import base64,json,sys;d=json.load(open(sys.argv[1]));print(d[\"version\"],d[\"pub_date\"]);[print(k,v[\"url\"],[l for l in base64.b64decode(v[\"signature\"]).decode().splitlines() if l.startswith(\"trusted comment\")]) for k,v in d[\"platforms\"].items()]' latest.json; printf '.sig: '; base64 -d MXB-App-0.20.35-x64.exe.sig | grep '^trusted comment'"
# Where the download links on the README and the tool's site lead.
ev download "curl -sS -I https://get.mxbsecure.com/app/windows | grep -iE '^(HTTP/2|location)'"
# The repository: the release tags and the commit each points to, the history since the code licence changed, and the
# commit count before it (git metadata only).
ev repo "git -C \$SRC ls-remote --tags origin 'v0.20.*'; echo; git -C \$SRC log --format='%H %cs %s' 67ada637d85c0d672e4c667b2fe831bf186b540c^..$T; echo; printf 'commits up to 67ada637: '; git -C \$SRC rev-list --count 67ada637d85c0d672e4c667b2fe831bf186b540c"
# The licence files at the tag, with their SHA-256: the repository's code licence, its notice, and the app's End User
# License Agreement and the notice shown with it.
ev licence "cd \$SRC && for f in LICENSE NOTICE apps/manager/src-tauri/legal/EULA.txt apps/manager/src-tauri/legal/NOTICE.txt; do printf '%s %s\n' \$(git show $T:\$f | sha256sum | cut -c1-64) \$f; done; echo; git show $T:LICENSE | head -5; echo; git show $T:NOTICE; echo; git show $T:apps/manager/src-tauri/legal/EULA.txt | grep -nE 'END USER|^Version|^NOTICE|prohibits|covers MXB App|^2\\.|reverse engineer|AI models|free of charge'"
# The README lines the card quotes, and the release headings of the changelog at the tag.
ev readme "git -C \$SRC show $T:README.md | grep -nE 'Builds are unsigned|first launch|checks for new releases|Self-update|signature-verified|Paint sync\\.|Off by default|anonymous|usage counters|install id|Paid add-ons|buying the licence|paid storefronts|buying still|Buy Me a Coffee|fetched at runtime|reads the server|FrostMod to|injects|Plugins\\.'"
ev changelog "git -C \$SRC show $T:CHANGELOG.md | grep -nE '^## ' | head -8; printf 'v0.20.11 to v0.20.22 named: '; git -C \$SRC show $T:CHANGELOG.md | grep -cE 'v0\\.20\\.(1[1-9]|2[0-2])'"
# Donation and shop links in the README and the supporters file the README names (M2, M3).
ev money "git -C \$SRC show $T:README.md | grep -niE 'donat|ko-?fi|patreon|paypal|buymeacoffee|buy me a coffee|paid|shop'; git -C \$SRC show $T:supporters.json | grep -nE 'supportUrl'"
