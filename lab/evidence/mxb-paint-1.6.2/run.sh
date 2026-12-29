#!/usr/bin/env bash
# MXB Paint 1.6.2 (no licence found; closed source: commands on the release files only).
# The folder holds "MXB Paint Setup.zip", the file in the Google Drive folder its mxb-mods.com page offers
# (https://mxb-mods.com/mxb-paint-beta-v0-1/). This script unpacks it into the same folder, links the one program file in it
# ("MXB Paint Setup.exe", which installs itself and is also the app) as paint.exe, and cuts the web page
# the program serves (an HTML file stored inside it, from "<!DOCTYPE html>" to "</html>") out to paint.html, so the outputs
# are named after them. The program's behaviour while it installs, runs and uninstalls is in lab/results/mxb-paint-1.6.2/app-wine11/.
. "$(dirname "$0")/../ev.sh"
Z='MXB Paint Setup.zip'
(cd "$R" && unzip -o -q "$Z" && ln -sf 'MXB Paint Setup.exe' paint.exe && python3 -I -c "
import sys; b = open('paint.exe', 'rb').read(); s = b.index(b'<!DOCTYPE html>'); e = b.index(b'</html>', s) + 7
open('paint.html', 'wb').write(b[s:e]); print(s, e - s)" > page-offset.txt)
# The setup carries the app it installs as a second program inside it ("MXB Paint.exe" once installed): cut it out as
# app.exe, from the first PE header after the setup's own to the end of its last section.
(cd "$R" && python3 -I -c "
import struct; b = open('paint.exe', 'rb').read(); i = 1
while True:
    i = b.find(b'MZ', i)
    p = struct.unpack_from('<I', b, i + 60)[0]
    if b[i + p:i + p + 4] == b'PE\\0\\0': break
    i += 1
n = struct.unpack_from('<H', b, i + p + 6)[0]; o = struct.unpack_from('<H', b, i + p + 20)[0]; t = i + p + 24 + o
e = max(sum(struct.unpack_from('<II', b, t + 40 * k + 16)) for k in range(n))
open('app.exe', 'wb').write(b[i:i + e]); print(i, e)" > app-offset.txt)
ev app-exe "echo 'app.exe (cut from paint.exe at byte offset, length):'; cat app-offset.txt; sha256sum app.exe; file app.exe; objdump -p app.exe | grep -E 'Security Directory|DLL Name'; strings -n 6 app.exe | grep -oE '^go1\\.[0-9.]+' | sort -u; echo '-- functions of package main:'; strings -n 4 app.exe | grep -oE 'main\\.[A-Za-z_]+' | sort -u; echo '-- is paint.html inside it:'; python3 -I -c \"print(open('app.exe','rb').read().find(open('paint.html','rb').read()))\""
ev files "sha256sum '$Z'; unzip -Z1 '$Z' | xargs -d '\n' sha256sum; echo 'paint.html (cut from paint.exe at byte offset, length):'; cat page-offset.txt; sha256sum paint.html"
ev file "unzip -l '$Z'; file 'MXB Paint Setup.exe'"
pe paint.exe
ev signature "objdump -p paint.exe app.exe | grep -E 'file format|Security Directory'"
ev privileges "privileges.py paint.exe app.exe"
# A Go program: the Go version it was built with, the program's own functions (package main) and the libraries in it.
ev go-build "strings -n 6 paint.exe | grep -oE '^go1\\.[0-9.]+' | sort -u; echo '-- functions of package main:'; strings -n 4 paint.exe | grep -oE 'main\\.[A-Za-z_]+' | sort -u; echo '-- libraries other than the Go standard library:'; strings -n 6 paint.exe | grep -oE '(github\\.com|golang\\.org/x|gopkg\\.in)/[A-Za-z0-9_./-]+' | sed -E 's#^((github\\.com|golang\\.org/x|gopkg\\.in)/[^/]+(/[^/.]+)?).*#\\1#' | sort -u; echo '(end of list)'"
# The texts behind what the program does: the folders it looks in (MXB_ROOT, Documents through SHGetKnownFolderPath,
# OneDrive, PiBoSo/MX Bikes and the mods folders), the browsers it starts (Edge or Chrome with --app, else rundll32),
# the address it listens on, its routes, its answers, and the check on the Origin header ("forbidden").
ev strings-app "strings -n 5 paint.exe | grep -oE 'MXB_ROOT|OneDrive|SHGetKnownFolderPath|LOCALAPPDATA|ProgramFiles(\\(x86\\))?|PiBoSo[/\\\\]MX Bikes|mods/[a-z/]+|Documents/|Microsoft\\\\Edge\\\\Application\\\\msedge\\.exe|Google\\\\Chrome\\\\Application\\\\chrome\\.exe|rundll32|--app=|--user-data-dir=|MXBPaintEditor|https?://127\\.0\\.0\\.1:[0-9]+/?|127\\.0\\.0\\.1:47821|/api/[a-z]+|not a paint file|bad folder or file name|forbidden|POST only|overwrite' | sort | uniq -c"
# The Documents folder GUID FOLDERID_Documents ({FDD39AD0-238F-46AF-ADB4-6C85480369C7}) in the code, as the two 8-byte
# halves it writes before it calls SHGetKnownFolderPath (file offsets).
ev documents-guid "python3 -I -c \"import uuid; b=open('paint.exe','rb').read(); g=uuid.UUID('FDD39AD0-238F-46AF-ADB4-6C85480369C7').bytes_le; print(g.hex()); [print(h.hex(), [hex(i) for i in range(len(b)) if b.startswith(h, i)]) for h in (g[:8], g[8:])]\""
# The setup: what it shows, the shortcuts it makes and removes (PowerShell scripts it writes to the temporary folder and runs
# with -ExecutionPolicy Bypass), its uninstall entry (the values it writes under HKCU ...\Uninstall\MXB Paint), and how the
# uninstall deletes its folder (cmd: ping for 2 s, then rmdir /s /q).
ev strings-setup "python3 -I -c \"
import re; b = open('paint.exe', 'rb').read()
for p in [rb'Shortcuts will be added[^?]*[?]', rb'MXB Paint has been installed[^?]*[?]', rb'Remove MXB Paint and its shortcuts[?]', rb'MXB Paint has been removed[.]',
          rb'[$]ErrorActionPreference[^\\x00]*?[}](?=[$]|[\\x00])', rb'powershell-NoProfile', rb'-NonInteractive', rb'-ExecutionPolicy', rb'Bypass', rb'-File',
          rb'Software.{1,3}Microsoft.{1,3}Windows.{1,3}CurrentVersion.{1,3}Uninstall', rb'InstallLocation', rb'UninstallString', rb'QuietUninstallString', rb'DisplayVersion', rb'NoModify', rb'NoRepair',
          rb'Uninstall MXB Paint[.]exe', rb'/uninstall', rb'Programs', rb'-n 3 >nul & rmdir /s /q ']:
    for m in list(re.finditer(p, b))[:2]: print(m.start(), repr(b[m.start():m.end()][:900].decode('latin1')))
\""
ev setup-functions "strings -n 4 paint.exe | grep -oE 'main\\.(install|installDir|makeShortcuts|registerUninstall|uninstall|runPS|psQuote|reg|hidden|hasFlag|msg)\\b' | sort -u"
# Its page updater: the app's texts for it (the default address of the page it downloads, a Google Drive file;
# the MXB_UPDATE_URL setting that replaces it; the version mark it reads, "<!--MXBVER:x.y.z-->"; the route and the "lastcheck"
# file), each with a little text around it, from app.exe.
ev update-strings "python3 -I -c \"
import re; b = open('app.exe', 'rb').read()
for p in [rb'https://drive[.]usercontent[.]google[.]com/download[?]id=[A-Za-z0-9_-]+&export=download&confirm=t', rb'MXB_UPDATE_URL', rb'not configured', rb'MXBVER:[^0-9]{0,4}[(][^ ]{0,40}', rb'/api/update', rb'lastcheck', rb'<!--MXBVER:[0-9.]+-->']:
    for m in list(re.finditer(p, b))[:2]: print(m.start(), repr(b[m.start():m.end()].decode('latin1')))
\""
# What its default update address served on the day: the file's size, SHA-256 and version mark (the file is not kept).
ev update-source "curl -sSL -A 'mxb-facts-fetch/1.0' 'https://drive.usercontent.google.com/download?id=1qTjn0UKZfVZg59fbIwWXXX6uph4HGXhO&export=download&confirm=t' -o update-source.html; date -u +%F; wc -c < update-source.html; sha256sum update-source.html; grep -oE '<!--MXBVER:[0-9.]+-->' update-source.html | head -1"
# The check a downloaded page must pass before the app keeps it (main.looksLikeApp; the program has no symbols, so it is
# found by its texts): longer than 50,000 bytes (cmp $0xc350), a match of a pattern kept elsewhere, and the bytes
# '<canvas id="cv"' (two 8-byte immediates). Nothing else: no signature or hash.
ev looks-like-app "objdump -d --start-address=0x6a0060 --stop-address=0x6a013c app.exe | grep -vE '^\\s*$' | tail -n +3"
# What that page does differently from 1.6.2's (read, not run): its web addresses, every way it reaches the network or the
# app, the lines that open the Logo Library, its locked-paint refusal, and how many lines changed.
ev update-source-page "grep -noE 'https?://[^\"'\\'' )<>\\\`]+' update-source.html; grep -noE 'fetch\\([^)]{0,60}|sendBeacon\\([^)]{0,30}|XMLHttpRequest|WebSocket|EventSource|RTCPeerConnection|<iframe[^>]*>|window\\.open' update-source.html; grep -nE 'LIB_URL|libFrame' update-source.html | cut -c1-200; grep -nE 'This paint is locked|e\\.locked = true' update-source.html | cut -c1-160; echo 'api routes in 1.6.2:' \$(grep -oE '/api/[a-z]+' paint.html | sort -u); echo 'api routes in the update:' \$(grep -oE '/api/[a-z]+' update-source.html | sort -u); echo 'lines added or removed since 1.6.2:' \$(diff paint.html update-source.html | grep -cE '^[<>]')"
# The page's side: a quiet check 2.5 s after it opens (/api/update?auto=1), the "Check for updates" button, and what it shows.
ev page-update "grep -nE 'checkUpdate|/api/update|j[.]updated|Reload for v|not configured|update server' paint.html | cut -c1-240"
# New since 1.4.0: the Logo Library button (which site it opens, and how) and the Tutorial tab's video, a file the app carries
# and serves itself (its size and SHA-256 are taken from the run, lab/results/mxb-paint-1.6.2/app-wine11/).
ev page-new "grep -nE 'logoLib|LIB_URL' paint.html | cut -c1-240; grep -nE 'tutorial\\.mp4|tutErr' paint.html | cut -c1-240; echo '-- the video in the app:'; strings -n 6 app.exe | grep -oE 'tutorial\\.mp4|clipchamp\\.com' | sort | uniq -c"
# The page: every web address in it, and every way a page can reach the network, run code from text, or keep data.
ev page-urls "grep -noE 'https?://[^\"'\\'' )<>\`]+' paint.html; echo '(end of list)'"
ev page-network "grep -noE 'fetch\\([^)]{0,60}|sendBeacon\\([^)]{0,30}|XMLHttpRequest|WebSocket|EventSource|RTCPeerConnection|<iframe|<form|window\\.open|import\\(|eval\\(|new Function' paint.html; echo '(end of list)'"
ev page-storage "grep -noE \"localStorage[.a-zA-Z]*\\('[^']*'|store\\.set\\('[^']*'|indexedDB\\.open\\([^)]*\\)|createObjectStore\\('[^']*'|sessionStorage|document\\.cookie|navigator\\.(geolocation|mediaDevices|clipboard)\" paint.html | sort -t: -k2 -u; grep -nE 'Library of the viewer|small storage helpers' paint.html; echo '(end of list)'"
# The two pictures the page carries: masks for the blank gear set, shapes of the jersey and pants pieces on the 4096 x 4096
# rider texture (PNG, grey with transparency), with the page's own comment on them.
ev page-masks "grep -nE 'blank gear set \\(made by the app\\)|Masks of the jersey' paint.html; python3 -I -c \"import re,base64,hashlib; t=open('paint.html').read(); [print(m.group(1), len(base64.b64decode(m.group(2))), 'bytes', base64.b64decode(m.group(2))[16:24].hex(), hashlib.sha256(base64.b64decode(m.group(2))).hexdigest()) for m in re.finditer(r'(\\w+): .data:image/png;base64,([A-Za-z0-9+/=]+)', t)]\"; echo '(the hex is the PNG width and height)'"
# The nine gear designs the page carries: each one's name, and each picture's format, size and SHA-256, from the
# window.__PRESETS list in the page.
ev page-designs "python3 -I -c \"
import re, json, base64, hashlib; t = open('paint.html').read(); m = re.search(r'window[.]__PRESETS = (\\[.*?\\]);?\\s*</script>', t, re.S)
for p in json.loads(m.group(1)):
    for k, v in p.items():
        if str(v).startswith('data:'): h, d = v.split(',', 1); b = base64.b64decode(d); print(p['name'], k, h, len(b), 'bytes', hashlib.sha256(b).hexdigest())
\"; grep -noE 'Gear design|designGrid' paint.html | head -4"
# Locked (encrypted) paints: anything not starting with the plain header "PNT\\0" is refused as locked, with a message.
ev page-locked "grep -nE \"e\\.locked = true|err\\.locked|This paint is locked\" paint.html | cut -c1-300"
# Saving into MX Bikes: the page sends the paint to /api/save and asks before it replaces a paint of the same name.
ev page-save "grep -nE 'async function doSave|/api/save|r\\.exists|Replace the existing paint' paint.html | cut -c1-260"
# M2, M3: shop, payment and donation words and web addresses (each match with a little text around it, since a Go program
# stores its texts run together).
ev strings-money "grep -aonE '.{0,30}(https?://|www\\.|[Ss]hop|[Bb]uy |[Pp]rice|[Pp]remium|[Pp]atreon|[Pp]ay[Pp]al|[Kk]o-?fi|[Dd]onat).{0,40}' paint.exe paint.html | cut -c1-160; echo '(end of list)'"
ev assets "assets.py '$Z'"
ev thirdparty "grep -noiE 'licen[cs]e[^<]{0,60}|copyright[^<]{0,60}|github\\.com[^\"<]{0,60}' paint.html; echo '(end of list)'"
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mxb-paint-beta-v0-1/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);L=[l.strip() for l in html.unescape(t).splitlines() if l.strip()];i=[n for n,l in enumerate(L) if l.startswith('MXB Paint (')][-1];j=[n for n,l in enumerate(L) if n>i and l.startswith('Mod Rating')][0];print('\\\\n'.join(L[i:j]))\""
