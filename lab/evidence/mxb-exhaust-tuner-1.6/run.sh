#!/usr/bin/env bash
# MXB Exhaust Tuner 1.6 (no licence found; closed source: commands on the release files only).
# The folder holds 1796502978-mxb-exhaust-tuner-app-v1.6.zip, the file its mxb-mods.com page offers
# (https://mxb-mods.com/mxb-exhaust-tuner-v1-5-tune-bike-engine-sound-2/). This script unpacks it into the same folder and
# links the two program files under short names at the top of the folder, so the outputs are named after them:
# tuner.exe is "MXB Exhaust Tuner.exe" (a small launcher) and tuner.html is "If the app will not start/MXB_Exhaust_Tuner.html",
# the web page that is the tuner itself, which the launcher also carries inside it (resource 10/100, below).
. "$(dirname "$0")/../ev.sh"
Z=1796502978-mxb-exhaust-tuner-app-v1.6.zip; V='MXB Exhaust Tuner v1.6'
(cd "$R" && unzip -o -q "$Z" && ln -sf "$V/MXB Exhaust Tuner.exe" tuner.exe && ln -sf "$V/If the app will not start/MXB_Exhaust_Tuner.html" tuner.html)
ev files "sha256sum $Z; cd '$V' && find . -type f | LC_ALL=C sort | xargs -d '\n' sha256sum"
ev file "unzip -l $Z; cd '$V' && find . -type f | LC_ALL=C sort | xargs -d '\n' file"
pe tuner.exe
ev signature "objdump -p tuner.exe | grep -E 'file format|Security Directory'"
ev privileges "privileges.py tuner.exe"
# Its resources: icons, the version text, and one data resource (type 10, RT_RCDATA, name 100) whose SHA-256 is the same
# as the page in "If the app will not start".
ev resources "rsrc.py tuner.exe; sha256sum tuner.html"
# Every text the launcher holds (UTF-16): the folder it unpacks to, the browsers it looks for, the command line it starts
# them with, its messages.
ev strings-launcher "strings -el -n 4 tuner.exe | grep -vE '^(VS_VERSION_INFO|StringFileInfo|VarFileInfo|Translation|040904b0)\$'; strings -n 8 tuner.exe | grep -E 'MXB_ENV|file:///'"
# The calls that matter, in the order the launcher makes them (iat.py names each call *...(%rip)):
# App Paths lookups of msedge.exe and chrome.exe (RegOpenKeyExW, RegQueryValueExW: reads only),
dis tuner.exe 1400014c0 140001535
# then it makes %LOCALAPPDATA%\MXB Exhaust Tuner (or the same under the temporary folder), and writes the page there from
# its resource (CreateDirectoryW, FindResourceW, CreateFileW with CREATE_ALWAYS, WriteFileW),
dis tuner.exe 1400016a0 14000184b
# then deletes and rewrites its own mxb_env.js in that folder with the path of your Documents folder (DeleteFileW,
# SHGetFolderPathW with CSIDL_PERSONAL = 5),
dis tuner.exe 140001905 140001955
# then starts the browser (CreateProcessW), or, when none is found, opens the page with ShellExecuteW "open".
dis tuner.exe 140001b80 140001c05
dis tuner.exe 140001e90 140001ed4
# Imports a program would need to connect, listen, press keys, write the registry, or open or write another process: none.
ev imports-absent "{ iat.py tuner.exe; objdump -p tuner.exe | grep 'DLL Name'; } | grep -iE 'ws2_32|wsock|wininet|winhttp|urlmon|SendInput|keybd_event|SetWindowsHookEx|OpenProcess|WriteProcessMemory|CreateRemoteThread|ReadProcessMemory|RegSetValue|RegCreateKey|RegDeleteKey|MoveFile|RemoveDirectory'; echo '(end of list)'"
# The page: every web address in it, and every way a page can reach the network, run code from text, or keep data.
ev page-urls "grep -noE 'https?://[^\"'\\'' )<>]+' tuner.html; echo '(end of list)'"
ev page-absent "grep -noE 'fetch\\(|WebSocket|sendBeacon|EventSource|RTCPeerConnection|navigator\\.(sendBeacon|geolocation|mediaDevices)|getUserMedia|localStorage|sessionStorage|indexedDB|document\\.cookie|eval\\(|new Function|import\\(|<iframe|<form|window\\.open' tuner.html; echo '(end of list)'"
# What the page reads: XMLHttpRequest on file: addresses only (getLocal), the bikes folder under the Documents path the
# launcher gives it (scanBikes), engine.scl and sfx.cfg of each bike folder, and the audio files engine.scl names
# (fetchNeeded), or the folder or files you pick yourself (useTree); and every place it sets HTML (no file text goes there).
ev page-reads "grep -nE 'XMLHttpRequest|function (getLocal|scanBikes|useTree|treeNeeded|fetchNeeded|loadBike|localUrl|relUrl)|engine\\.scl.,.text|sfx\\.cfg.,.text|webkitdirectory|type=\"file\"' tuner.html | cut -c1-240; echo '-- HTML set from code:'; grep -noE '(innerHTML|insertAdjacentHTML|outerHTML|document\\.write)[^;]{0,60}' tuner.html"
# Bike packs (.pkz) you add yourself: it reads only the .cfg text of a plain zip, to find the rev limiter; an encrypted
# entry, or a pack that isn't a plain zip (a locked pack), is skipped with a message.
ev page-pkz "grep -nE 'readZipText|locked|flags&1' tuner.html | cut -c1-300"
# What the page writes: only downloads you start (the export zip and the settings file), through the browser.
ev page-writes "grep -nE 'function download|download\\(|createObjectURL|\\.download=' tuner.html | cut -c1-240"
# What the export holds and its install steps (buildExport).
ev page-export "sed -n '/^async function buildExport/,/^}/p' tuner.html | cut -c1-400"
ev page-claims "grep -nE 'uploaded|never changed|Everything runs|not uploaded' tuner.html '$V/README.txt' | cut -c1-240"
money tuner.exe tuner.html "'$V/README.txt'"
ev assets "assets.py $Z"
ev thirdparty "grep -nwiE 'licen[cs]e|copyright|MIT|apache|github|credits' tuner.html '$V/README.txt' | cut -c1-200; strings -el tuner.exe | grep -iE 'copyright'; strings -n 8 tuner.exe | grep -E 'GCC|mingw' | sort | uniq -c; echo '(end of list)'"
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mxb-exhaust-tuner-v1-5-tune-bike-engine-sound-2/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^MXB Exhaust Tuner v1.6 – Tune/,/^Mod Rating/p'"
