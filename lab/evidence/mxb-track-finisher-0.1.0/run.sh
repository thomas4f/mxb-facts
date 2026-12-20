#!/usr/bin/env bash
# MXB Track Finisher 0.1.0 by zanderhalpin-lang (no licence found; no public source: the GitHub repository holds only a
# README; commands on the release files). The folder holds the three files of the GitHub release "mxbikes"
# (https://github.com/zanderhalpin-lang/mx-bikes-track-finishing-tool/releases/tag/mxbikes): MXB.Track.Finisher.0.1.0.exe,
# README.md and RELEASE-NOTES.md. The .exe is electron-builder's portable stub (NSIS 3.04), which unpacks the app into a
# temporary folder and starts it. This script unpacks, without running anything: the stub with 7-Zip into nsis/, the app
# archive inside it (app-64.7z) into app/, and the app's own code (app/resources/app.asar, an Electron archive) with
# asar.py into asar/. Its code is plain JavaScript (main.js, preload.js, renderer/index.html, renderer/src/viewport.js, and
# renderer/vendor/viewport.bundle.js, an esbuild bundle of viewport.js with three.js 0.187.0), not minified; line numbers
# are those of the unpacked files. Needs 7-Zip (7z), GNU binutils (objdump, strings) and file. The page command fetches the
# page as it is when run; the committed output is from the card's date.
. "$(dirname "$0")/../ev.sh"
I=MXB.Track.Finisher.0.1.0.exe; export I
(cd "$R" && rm -rf nsis app asar && 7z x -y -onsis "$I" >/dev/null && 7z x -y -oapp 'nsis/$PLUGINSDIR/app-64.7z' >/dev/null \
  && python3 -I "$OUT/../asar.py" app/resources/app.asar asar)
M=asar/main.js; H=asar/renderer/index.html; export M H OUT
ev files "sha256sum \"\$I\" README.md RELEASE-NOTES.md 'nsis/\$PLUGINSDIR/app-64.7z' 'app/MXB Track Finisher.exe' app/resources/app.asar app/resources/elevate.exe; echo '== the app'\"'\"'s own code'; cd asar && find . -path ./node_modules -prune -o -type f -print | sort | xargs -d '\\n' sha256sum; find . -path ./node_modules -prune -o -name '*.js' -print -o -name '*.html' -print | sort | xargs -d '\\n' wc -l"
ev file "file \"\$I\" 'app/MXB Track Finisher.exe' app/resources/elevate.exe; 7z l \"\$I\" | grep -E '^Type|SubType|app-64|\\.dll\$'"
# Every program file in the release: SHA-256 and type, and native modules (.node) in the app archive (none).
ev bundled "find nsis app -type f \\( -iname '*.dll' -o -iname '*.exe' -o -iname '*.node' \\) | sort | while read f; do sha256sum \"\$f\"; file -b \"\$f\"; done; echo '.node files in app.asar:'; find asar -name '*.node' | wc -l"
ev signature "for f in \"\$I\" 'app/MXB Track Finisher.exe' app/resources/elevate.exe; do echo \"\$f\"; objdump -p \"\$f\" | grep -E 'file format|Security Directory'; done"
ev privileges "privileges.py \"\$I\""
# What is packed: Electron and Chromium versions, package.json, three.js's version, lockfile, the log file it ships.
ev versions "strings 'app/MXB Track Finisher.exe' | grep -m1 -oE 'Chrome/[0-9.]+ Electron/[0-9.]+'; cat asar/package.json; echo; grep -m1 '\"version\"' asar/node_modules/three/package.json; head -3 asar/renderer/vendor/viewport.bundle.js; echo '== lockfile'; ls asar | grep -iE 'lock' || echo none; echo '== app/debug.log as shipped'; cat app/debug.log"
# The window: its settings (context isolation, sandbox, no Node), the page it loads, and the page's content policy
# (connect-src 'none': the page itself can make no web requests).
ev window "sed -n '313,319p' $M; sed -n '5p' $H; echo '== preload.js (everything the page can ask of the app)'; cat -n asar/preload.js"
# The update check: only for a GitHub repository typed into "Update settings" (none by default); it asks GitHub's API for
# that repository's latest release and, on a click, opens its page in your browser. It downloads nothing.
ev update "sed -n '264,278p;301,312p' $M; echo '== the window'; sed -n '75p;681,683p;691,693p;711,715p' $H | cut -c1-600"
# Every web address and network call in its own code.
ev network "grep -noE 'https?://[A-Za-z0-9./?=_%:+-]+' $M asar/preload.js $H asar/renderer/index.txt.html asar/renderer/src/viewport.js | sort -u; echo '== calls'; grep -nE 'fetch\\(|net\\.request|XMLHttpRequest|WebSocket|createServer|\\.listen\\(|require\\(.(node:)?(http|https|net|dgram).\\)|sendBeacon' $M asar/preload.js $H asar/renderer/src/viewport.js | cut -c1-200"
# The PiBoSo track tools panel: it lists a folder (C:\mxb\track tools unless you choose another) for four program names,
# and starts one only from its Launch button.
ev tools "sed -n '1,60p' $M; echo '== the window'; sed -n '633p' $H | cut -c1-1400"
# Where it writes: every write in its code; reset lines, generated files, heightmap and image exports, each after a dialog,
# with a timestamped .bak copy of a file it replaces.
ev writes "grep -nE 'writeFile(Sync)?\\(|copyFile(Sync)?\\(|rename(Sync)?\\(|unlink(Sync)?\\(|rmSync|\\.rm\\(|mkdir(Sync)?\\(' $M | cut -c1-220; echo '== saving'; sed -n '21,28p;61,143p' $M"
# Project sync: it rewrites project.json (and base.raw, when the terrain was edited) inside the .mxb you pick, after a
# timestamped .bak copy of the .mxb; it refuses a project whose TrackId doesn't match and any encrypted entry.
ev project-sync "sed -n '146,232p' $M"
# Packaging and Build & Install: it zips the compiled track folder you pick into <id>.pkz (and <id>_server.pkz with a
# README), into a folder you pick, or with "Build & Install to Active Sim" into Documents\PiBoSo\<game>\mods\tracks.
ev packaging "sed -n '233,263p;279,300p' $M; echo '== the window'; sed -n '94p;697,703p' $H | cut -c1-700"
# How it reads the files you open: .pkz/.zip/.mxb as plain ZIP (stored or deflate entries), .trh, .rdf and .tl.
ev reading "sed -n '236,241p;311,314p;420,447p;590,600p' $H | cut -c1-500; echo '== what the open dialog offers'; sed -n '97p' $H"
# The renderer's keys: only inside its own window (keydown on its page).
ev keys "sed -n '704,710p' $H | cut -c1-400"
# A bug: project sync with edited terrain reads "parsed", which replaceZipEntries doesn't define (it is a const of the
# handler at line 225), so it stops with an error before anything is written.
ev raw-sync-bug "grep -n 'parsed' $M | cut -c1-200"
# The same, run: rawsync.js (beside this script, written for this card) runs the release's own replaceZipEntries, cut from
# main.js, on a small .mxb it makes, without and with an edited heightmap. Needs Node.js.
ev raw-sync-test "node \"\$OUT/rawsync.js\" $M"
# Things not in its code: Windows start-up, global shortcuts, the registry, other processes, crash reporting, code from
# text, decryption; the programs it starts and the pages it opens.
ev absent "grep -nE 'globalShortcut|setLoginItemSettings|openAtLogin|crashReporter|reg(\\.exe)? add|HKEY|Registry|WriteProcessMemory|OpenProcess|SetWindowsHookEx|SendInput|eval\\(|new Function\\(|createDecipher|decrypt|webRequest|executeJavaScript|setWindowOpenHandler|will-navigate' $M asar/preload.js $H asar/renderer/src/viewport.js | cut -c1-200; echo '== programs started and pages opened'; grep -nE 'spawn\\(|execFile|exec\\(|fork\\(|shell\\.(openExternal|openPath)' $M | cut -c1-200"
ev money "grep -ohiE '.{0,40}(paypal|ko-?fi|patreon|donat|stripe|buymeacoffee|price|purchase|premium|shop).{0,40}' $M $H asar/renderer/index.txt.html asar/README.md README.md RELEASE-NOTES.md | sort -u; echo '(end of list)'"
ev thirdparty "ls app | grep -iE 'licen|notice'; head -3 app/LICENSE.electron.txt; echo '== three.js'; head -3 asar/node_modules/three/LICENSE; grep -n '@license' asar/renderer/vendor/viewport.bundle.js | head; echo '== fonts and pictures in the app'; find asar -path asar/node_modules -prune -o -type f \\( -iname '*.woff*' -o -iname '*.ttf' -o -iname '*.png' -o -iname '*.jpg' -o -iname '*.ico' -o -iname '*.svg' \\) -print | sort"
ev assets "assets.py \"\$I\""
# Its own docs as released.
ev docs "for f in README.md RELEASE-NOTES.md asar/README.md; do echo \"==== \$f\"; cat \"\$f\"; echo; done; echo '==== the page description in index.html'; sed -n '8p' $H"
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/wp-json/wp/v2/posts/201367 | python3 -I -c \"import html,json,re,sys;p=json.load(sys.stdin);print(p['link']);print('published',p['date_gmt'],'modified',p['modified_gmt']);print(html.unescape(p['title']['rendered']));print(html.unescape(re.sub(r'<[^>]+>','',p['content']['rendered'])).strip())\"; curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/all-in-one-track-building-tool/ | grep -oE 'class=.filename.>[^<]*</div><a href=\"[^\"]+\"' "
