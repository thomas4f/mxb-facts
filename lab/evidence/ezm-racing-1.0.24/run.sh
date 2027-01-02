#!/usr/bin/env bash
# EZM Racing 1.0.24 (no licence in the release; no public source: the GitHub repository EnvyOfficial/ezmracingapp holds only a
# README; commands on the release files). The folder holds EZM-Racing-Setup-1.0.24.exe and latest.yml from the GitHub release
# v1.0.24 (https://github.com/EnvyOfficial/ezmracingapp/releases/tag/v1.0.24) and, in old/, EZM-Racing-Setup-1.0.14.exe from
# release v1.0.14 (the file of the earlier card), to compare; the second argument is a clone of that repository.
# It also fetches the website the app shows (below). This script unpacks, without running anything: the NSIS installer with 7-Zip into nsis/, the app archive inside it
# (app-64.7z) into app/, and the app's own code (app/resources/app.asar, an Electron archive) with asar.py into asar/. That
# code is plain JavaScript, not minified: desktop/main.cjs (177 lines) and desktop/preload.cjs (182 lines). Needs 7-Zip (7z),
# GNU binutils (objdump, strings), file and openssl. The public-page commands fetch the pages as they are when run; the
# committed output is from the card's date.
. "$(dirname "$0")/../ev.sh"
I=EZM-Racing-Setup-1.0.24.exe; export I
(cd "$R" && rm -rf nsis app asar && 7z x -y -onsis "$I" >/dev/null && 7z x -y -oapp 'nsis/$PLUGINSDIR/app-64.7z' >/dev/null \
  && python3 -I "$OUT/../asar.py" app/resources/app.asar asar)
(cd "$R/old" && rm -rf nsis app asar && 7z x -y -onsis EZM-Racing-Setup-1.0.14.exe >/dev/null && 7z x -y -oapp 'nsis/$PLUGINSDIR/app-64.7z' >/dev/null \
  && python3 -I "$OUT/../asar.py" app/resources/app.asar asar)
M=asar/desktop/main.cjs; P=asar/desktop/preload.cjs; export M P OUT
ev files "sha256sum \"\$I\" latest.yml 'nsis/\$PLUGINSDIR/app-64.7z' 'nsis/\$R0/Uninstall EZM Racing.exe' 'app/EZM Racing.exe' app/resources/app.asar app/resources/elevate.exe app/resources/app-update.yml; echo '== the app'\"'\"'s own code'; cd asar && find . -path ./node_modules -prune -o -type f -print | sort | xargs -d '\\n' sha256sum"
# What differs from 1.0.14: the version number, the icon, and the programs that carry them.
ev compare "sha256sum old/EZM-Racing-Setup-1.0.14.exe; echo '== the app'; diff -rq old/app app; echo '== the app'\"'\"'s own code and packages'; diff -r old/asar asar"
ev file "file \"\$I\" 'nsis/\$R0/Uninstall EZM Racing.exe' 'app/EZM Racing.exe' app/resources/elevate.exe; 7z l \"\$I\" | grep -E '^Type|SubType|app-64|Uninstall|\\.dll\$'"
# Every program file in the release: SHA-256 and type, and native modules (.node) in the app archive (none).
ev bundled "find nsis app -type f \\( -iname '*.dll' -o -iname '*.exe' -o -iname '*.node' \\) | sort | while read f; do sha256sum \"\$f\"; file -b \"\$f\"; done; echo '.node files in app.asar:'; find asar -name '*.node' | wc -l"
ev signature "for f in \"\$I\" 'nsis/\$R0/Uninstall EZM Racing.exe' 'app/EZM Racing.exe' app/resources/elevate.exe; do echo \"\$f\"; objdump -p \"\$f\" | grep -E 'file format|Security Directory'; done"
ev privileges "privileges.py \"\$I\""
# What is packed: Electron and Chromium versions, the app's package.json, the versions of the packages it ships, lockfile.
ev versions "strings 'app/EZM Racing.exe' | grep -m1 -oE 'Chrome/[0-9.]+ Electron/[0-9.]+'; cat asar/package.json; echo; for p in asar/node_modules/*/package.json; do printf '%s ' \"\${p#asar/node_modules/}\"; grep -m1 -oE '\"version\": *\"[^\"]+\"' \"\$p\"; done; echo '== lockfile'; ls asar | grep -i lock || echo none"
# The app's own code, whole, with line numbers.
ev main "cat -n $M"
ev preload "cat -n $P"
# The updater: its feed, the update file's hash in that feed against the installer from Google Drive, the signature check
# (only with a publisherName, which app-update.yml doesn't set) and the install ID it sends.
ev update "cat app/resources/app-update.yml; echo; echo '== latest.yml'; cat latest.yml; echo '== SHA-512 of the installer (base64)'; openssl dgst -sha512 -binary \"\$I\" | base64 -w0; echo; echo '== electron-updater: NsisUpdater.js (signature check only with a publisherName)'; sed -n '84,100p' asar/node_modules/electron-updater/out/NsisUpdater.js; echo '== electron-updater: AppUpdater.js (install ID header, .updaterId)'; sed -n '386,387p;501,519p' asar/node_modules/electron-updater/out/AppUpdater.js"
# Every web address and network call in its own code.
ev network "grep -noE 'https?://[A-Za-z0-9./?=_%:+-]+' $M $P; echo '== calls'; grep -nE 'fetch\\(|net\\.request|XMLHttpRequest|WebSocket|createServer|\\.listen\\(|require\\(.(node:)?(http|https|net|dgram).\\)|sendBeacon|loadURL|openExternal' $M $P"
# Things not in its own code: file access, Windows start-up, global shortcuts, the registry, other processes, crash
# reporting, code from text, decryption, reading or changing pages and cookies, a permission handler, a service worker.
ev absent "grep -nE 'node:fs|require\\(.fs.\\)|writeFile|readFile|globalShortcut|setLoginItemSettings|openAtLogin|crashReporter|reg(\\.exe)? add|HKEY|child_process|spawn\\(|exec\\(|OpenProcess|WriteProcessMemory|SetWindowsHookEx|sendInputEvent|eval\\(|new Function\\(|createDecipher|decrypt|webRequest|executeJavaScript|cookies|setPermissionRequestHandler|setPermissionCheckHandler|will-download' $M $P"
ev money "grep -niE 'paypal|ko-?fi|patreon|donat|stripe|buymeacoffee|price|purchase|premium|shop' $M $P asar/desktop/README.md"
ev thirdparty "ls app | grep -iE 'licen|notice'; echo '== packages in app.asar, each with its licence file'; for d in asar/node_modules/*; do printf '%s: ' \"\${d##*/}\"; (ls \"\$d\" | grep -iE '^licen' || echo 'no file; package.json says '\"\$(grep -oE '\"license\": *\"[^\"]+\"' \"\$d/package.json\")\") | head -1; done"
ev assets "assets.py \"\$I\""
ev docs "echo '==== asar/desktop/README.md'; cat asar/desktop/README.md"
ev repo "cd \"\$SRC\" && echo \"tag v1.0.24 -> \$(git rev-parse 'v1.0.24^{commit}')\" && git ls-tree -r --name-only v1.0.24 && git log --format='%H %cs %s' && git tag -l | sort -V && git show v1.0.24:README.md"
# The website the app's window shows (https://ezmracing.vercel.app), as it was on the card's date: it isn't part of the release
# and can change at any time, so site-files.txt gives every page's and script's SHA-256 and the lines below are from those files.
# Fetched once, half a second apart, into site/; its code is plain JavaScript, not minified, but for Supabase's own library.
B=https://ezmracing.vercel.app; UA=mxb-facts-fetch/1.0
(cd "$R" && rm -rf site && mkdir -p site/vendor && cd site && curl -sSL -A $UA -o index.html $B/
for p in account championship championships community discover login mods notifications pictures profile racing roster sponsors studio updates videos; do curl -sSL -A $UA -o $p.html $B/$p; sleep 0.5; done
grep -ohE 'src="[^":]+\.js[^"]*"' *.html | sed -E 's/^src="//; s/"$//; s/\?.*//' | sort -u | while read f; do curl -sSL -A $UA -o "$f" "$B/$f"; sleep 0.5; done)
ev site-files "cd site && find . -type f | sort | xargs wc -c; find . -type f | sort | xargs sha256sum; echo '== pages that mention terms, a licence or a privacy page'; grep -liE 'privacy|terms of|licen[cs]e' *.html"
# Every web address in the site's pages and own scripts, every call that reaches a server, tracking tools (none named).
ev site-network "cd site && grep -ohE 'https?://[A-Za-z0-9./_-]+' *.html *.js | sort | uniq -c; echo '== calls outside Supabase'; grep -nE 'fetch\\(|XMLHttpRequest|WebSocket|sendBeacon|serviceWorker|importScripts' *.js *.html; echo '== Supabase calls that write or send something'; grep -nE 'insert\\(|update\\(|upsert\\(|delete\\(|upload\\(|remove\\(|rpc\\(|functions\\.invoke|signIn|linkIdentity' *.js | grep -v 'imageViewer\\|localStorage\\|\\.remove()' | cut -c1-190; echo '== tracking or analytics'; grep -niE 'analytics|gtag|posthog|plausible|sentry|insights' *.html *.js | cut -c1-160"
# Signing in: Discord through Supabase, opened in the same window; where the session is kept.
ev site-sign-in "cd site && cat -n login.js; echo '== the login page'; sed 's/<[^>]*>/\\n/g' login.html | grep -iE 'discord|username'; echo '== remember.js: where the session is kept'; sed -n '1,/^}/p;' remember.js | grep -n '' | sed -n '9,24p'; grep -n 'provider_token' *.js; echo '== every sign-in field in the pages'; grep -oE '<input[^>]*type=.(password|email).[^>]*>' *.html"
# What a signed-in player's profile and posts hold and who sees them; what can be uploaded (pictures up to 25 MB).
ev site-profile "cd site && sed -n '/const res = await db.from(.profiles.).update({\$/,/eq(.id., id)/p' account.js; grep -n 'is_private' account.js profile.js discover.js | cut -c1-200; echo '== uploads (community.js)'; grep -nE 'acceptedImageTypes|25 \\* 1024|\\.upload\\(' *.js | cut -c1-220; echo '== where posts are read without signing in (index.js)'; grep -nA3 \"db.from('posts')\" index.js"
# EZM Studio (studio.js, studio-core.js, studio-viewer.js, studio-paintkit.js): no server call of any kind; how it opens the mods folder
# (read only, a folder you pick) and files, what it saves, and how it reads .pnt, .edf and .pkz: plain, no decryption.
ev site-studio "cd site && echo '== anything that reaches a server (none)'; grep -nE 'fetch\\(|XMLHttpRequest|WebSocket|sendBeacon|db\\.|supabase|upload\\(|postMessage|new Worker' studio.js studio-core.js studio-viewer.js studio-paintkit.js; echo '== folder and file access'; grep -nE 'showDirectoryPicker|showSaveFilePicker|createWritable|removeEntry|webkitdirectory|requestPermission' studio.js | cut -c1-160; echo '== what it saves (each from a button)'; sed -n '46,54p' studio.js; grep -nE 'downloadBytes\\(' studio.js studio-paintkit.js | cut -c1-190; echo '== decryption, keys, locks (none)'; grep -niE 'decrypt|encrypt|cipher|subtle|passw|aes|locked|guid|steam' studio.js studio-core.js studio-viewer.js studio-paintkit.js | cut -c1-160; echo '== what its page says'; sed 's/<[^>]*>/\\n/g' studio.html | grep -E 'Everything runs|unpacks every|flattened picture|downloads to your PC'"
ev site-money "cd site && grep -noiE '.{0,40}(paypal|ko-?fi|patreon|donat|stripe[^E]|buymeacoffee|price|purchase|premium|shop[^_]).{0,40}' *.html account.js championship*.js community.js index.js mods.js sponsors.js | sort -u"
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/wp-json/wp/v2/posts/204040 | python3 -I -c \"import html,json,re,sys;p=json.load(sys.stdin);print(p['link']);print('published',p['date_gmt'],'modified',p['modified_gmt']);print(html.unescape(p['title']['rendered']));print(html.unescape(re.sub(r'<[^>]+>','',p['content']['rendered'])).strip())\"; curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/ezm-studio/ | grep -oE 'https://drive.google.com/[^\\\"]+' | sort -u; curl -sSL -A 'mxb-facts-fetch/1.0' 'https://drive.google.com/embeddedfolderview?id=1_zbJLJx5cwlenatFoBG4hndlajGPeU8J' | grep -oE 'file/d/[^/\\\"]+|flip-entry-title\\\">[^<]+'"
# Whether the site's own scripts use what the app's window allows without asking (they don't).
ev site-permissions "cd site && grep -nE 'getUserMedia|geolocation|Notification\\(|requestPermission|clipboard|mediaDevices' *.js *.html; echo '(end of list)'"
