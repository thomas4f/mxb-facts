#!/usr/bin/env bash
# MX Bikes Mod Manager 1.0.0 (its package.json names the MIT licence; no public repository: commands on the release file).
# The folder holds the release's one download, from its mxb-mods.com page (Google Drive):
# `MX Bikes Mod Manager-Setup-1.0.0.exe`. This script unpacks, without running anything: the NSIS installer with 7-Zip into
# nsis/, the app archive inside it (app-64.7z) into app/, and the app's own code (app/resources/app.asar, an Electron
# archive) with asar.py into asar/. The app's code is five plain files (main.js, preload.js, renderer.js, index.html,
# package.json), not built or minified, and one package (adm-zip), so the searches read them directly; line numbers are
# those of the unpacked files. Needs 7-Zip (7z), GNU binutils (objdump, strings) and file. The page command fetches the
# page as it is when run; the committed output is from the card's date.
. "$(dirname "$0")/../ev.sh"
I='MX Bikes Mod Manager-Setup-1.0.0.exe'; export I
(cd "$R" && rm -rf nsis app asar && 7z x -y -onsis "$I" >/dev/null && 7z x -y -oapp 'nsis/$PLUGINSDIR/app-64.7z' >/dev/null \
  && python3 -I "$OUT/../asar.py" app/resources/app.asar asar)
ev files "sha256sum \"\$I\" 'nsis/\$PLUGINSDIR/app-64.7z' 'nsis/\$R0/Uninstall MX Bikes Mod Manager.exe' 'app/MX Bikes Mod Manager.exe' app/resources/app.asar app/resources/elevate.exe asar/main.js asar/preload.js asar/renderer.js asar/index.html asar/package.json"
ev file "file \"\$I\" 'nsis/\$R0/Uninstall MX Bikes Mod Manager.exe' 'app/MX Bikes Mod Manager.exe' app/resources/elevate.exe; 7z l \"\$I\" | grep -E 'SubType|app-64|Uninstall'; echo '== app.asar'; find asar -path asar/node_modules -prune -o -type f -print | sort | xargs wc -l; ls app"
# Every program file in the release: SHA-256 and type, and the native modules (.node) in the app archive (none).
ev bundled "find nsis app -type f \\( -iname '*.dll' -o -iname '*.exe' -o -iname '*.node' \\) | sort | while read f; do sha256sum \"\$f\"; file -b \"\$f\"; done; echo '.node files in app.asar:'; find asar -name '*.node' | wc -l"
ev signature "for f in \"\$I\" 'nsis/\$R0/Uninstall MX Bikes Mod Manager.exe' 'app/MX Bikes Mod Manager.exe' app/resources/elevate.exe; do echo \"\$f\"; objdump -p \"\$f\" | grep -E 'file format|Security Directory'; done"
# What is packed: the Electron and Chromium versions, the app's package.json (licence field, dependency range), the
# version of adm-zip it ships, and whether a lockfile ships.
ev versions "strings 'app/MX Bikes Mod Manager.exe' | grep -m1 -oE 'Chrome/[0-9.]+ Electron/[0-9.]+'; cat asar/package.json; echo; ls asar/node_modules; grep -m1 -E '\"version\"' asar/node_modules/adm-zip/package.json; echo '== lockfile'; ls asar | grep -iE 'lock' || echo none"
# The whole of its main process, preload and window code, as shipped.
ev main "cat -n asar/main.js"
ev window "cat -n asar/preload.js; echo '== renderer.js'; cat -n asar/renderer.js; echo '== index.html: the drop zones and scripts'; grep -nE 'dropzone|<script|<h[1-3]|<button|https?://' asar/index.html"
# Network: no network module, fetch, socket or server in its code; the window loads only its own index.html.
ev network "grep -nE 'require\\(.(http|https|net|dgram|tls).\\)|net\\.(fetch|request)|fetch\\(|XMLHttpRequest|WebSocket|createServer|listen\\(|https?://|openExternal|loadURL' asar/main.js asar/preload.js asar/renderer.js asar/index.html; echo '== the window loads'; grep -n 'loadFile' asar/main.js; echo '== web addresses in adm-zip'; grep -rhoE 'https?://[^\" )]+' asar/node_modules/adm-zip --include=*.js | sort -u"
# Where it writes: its config.json, the mods folder you pick (destination folders made, files copied or extracted into
# them with copyFileSync/writeFileSync, which replace a file of the same name), and its own temp folder for .rar files.
ev file-writes "grep -nE 'writeFileSync|copyFileSync|mkdirSync|rmSync|unlink|rename|getPath|destination =|outputPath =|tempDir =|basename' asar/main.js"
# .rar files: it runs WinRAR from a fixed path to extract into its temp folder, then copies the .pkz/.edf/.pnt files at the
# top of that folder only.
ev rar "sed -n '167,206p' asar/main.js"
# Things not in its code: Windows start-up, shortcuts, the registry, other processes, updates, crash reporting, code from
# the internet; the one program it starts is WinRAR.
ev absent "grep -nE 'globalShortcut|setLoginItemSettings|openAtLogin|autoUpdater|electron-updater|crashReporter|reg add|reg query|HKEY|Registry|WriteProcessMemory|OpenProcess|sendInputEvent|eval\\(|new Function\\(|\\.node|decrypt|crypto' asar/main.js asar/preload.js asar/renderer.js; echo '== programs started'; grep -nE 'exec\\(|execSync|spawn|execFile|shell\\.' asar/main.js asar/preload.js asar/renderer.js"
ev money "grep -oiE '.{0,30}(donat|ko-?fi|patreon|paypal|buymeacoffee|premium|purchase|subscription|shop|licen[cs]e key).{0,30}' asar/main.js asar/preload.js asar/renderer.js asar/index.html"
ev thirdparty "ls app | grep -iE 'licen'; echo '== licence files in app.asar'; find asar -iname 'licen[cs]e*'; echo '== licence field'; grep -n license asar/package.json asar/node_modules/adm-zip/package.json"
ev privileges "privileges.py \"\$I\""
ev assets "assets.py \"\$I\""
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mx-bike-mod-manager/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/MX Bikes Mod Manager – Beta/,/^Mod Rating/p'"
