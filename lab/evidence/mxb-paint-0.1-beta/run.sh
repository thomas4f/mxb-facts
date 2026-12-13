#!/usr/bin/env bash
# MXB Paint Beta v0.1 (no licence found; closed source: commands on the release files only).
# The folder holds "MXB Paint.zip", the file its mxb-mods.com page offers (https://mxb-mods.com/mxb-paint-beta-v0-1/, a Google
# Drive link). This script unpacks it into the same folder, links the one program file in it as paint.exe, and cuts the web page
# the program serves (an HTML file stored inside it, from "<!DOCTYPE html>" to "</html>") out to paint.html, so the outputs
# are named after them. The program's behaviour while it runs is in lab/results/mxb-paint-0.1-beta/app-wine11/.
. "$(dirname "$0")/../ev.sh"
Z='MXB Paint.zip'
(cd "$R" && unzip -o -q "$Z" && ln -sf 'MXB Paint.exe' paint.exe && python3 -I -c "
import sys; b = open('paint.exe', 'rb').read(); s = b.index(b'<!DOCTYPE html>'); e = b.index(b'</html>', s) + 7
open('paint.html', 'wb').write(b[s:e]); print(s, e - s)" > page-offset.txt)
ev files "sha256sum '$Z'; unzip -Z1 '$Z' | xargs -d '\n' sha256sum; echo 'paint.html (cut from paint.exe at byte offset, length):'; cat page-offset.txt; sha256sum paint.html"
ev file "unzip -l '$Z'; file 'MXB Paint.exe'"
pe paint.exe
ev signature "objdump -p paint.exe | grep -E 'file format|Security Directory'"
ev privileges "privileges.py paint.exe"
# A Go program: the Go version it was built with, the program's own functions (package main) and the libraries in it.
ev go-build "strings -n 6 paint.exe | grep -oE '^go1\\.[0-9.]+' | sort -u; echo '-- functions of package main:'; strings -n 4 paint.exe | grep -oE 'main\\.[A-Za-z_]+' | sort -u; echo '-- libraries other than the Go standard library:'; strings -n 6 paint.exe | grep -oE '(github\\.com|golang\\.org/x|gopkg\\.in)/[A-Za-z0-9_./-]+' | sed -E 's#^((github\\.com|golang\\.org/x|gopkg\\.in)/[^/]+(/[^/.]+)?).*#\\1#' | sort -u; echo '(end of list)'"
# The texts behind what the program does: the folders it looks in (MXB_ROOT, Documents through SHGetKnownFolderPath,
# OneDrive, PiBoSo/MX Bikes and the mods folders), the browsers it starts (Edge or Chrome with --app, else rundll32),
# the address it listens on, its routes, its answers, and the check on the Origin header ("forbidden").
ev strings-app "strings -n 5 paint.exe | grep -oE 'MXB_ROOT|OneDrive|SHGetKnownFolderPath|LOCALAPPDATA|ProgramFiles(\\(x86\\))?|PiBoSo[/\\\\]MX Bikes|mods/[a-z/]+|Documents/|Microsoft\\\\Edge\\\\Application\\\\msedge\\.exe|Google\\\\Chrome\\\\Application\\\\chrome\\.exe|rundll32|--app=|--user-data-dir=|MXBPaintEditor|https?://127\\.0\\.0\\.1:[0-9]+/?|127\\.0\\.0\\.1:47821|/api/[a-z]+|not a paint file|bad folder or file name|forbidden|POST only|overwrite' | sort | uniq -c"
# The Documents folder GUID FOLDERID_Documents ({FDD39AD0-238F-46AF-ADB4-6C85480369C7}) in the code, as the two 8-byte
# halves it writes before it calls SHGetKnownFolderPath (file offsets).
ev documents-guid "python3 -I -c \"import uuid; b=open('paint.exe','rb').read(); g=uuid.UUID('FDD39AD0-238F-46AF-ADB4-6C85480369C7').bytes_le; print(g.hex()); [print(h.hex(), [hex(i) for i in range(len(b)) if b.startswith(h, i)]) for h in (g[:8], g[8:])]\""
# The page: every web address in it, and every way a page can reach the network, run code from text, or keep data.
ev page-urls "grep -noE 'https?://[^\"'\\'' )<>\`]+' paint.html; echo '(end of list)'"
ev page-network "grep -noE 'fetch\\([^)]{0,60}|sendBeacon\\([^)]{0,30}|XMLHttpRequest|WebSocket|EventSource|RTCPeerConnection|<iframe|<form|window\\.open|import\\(|eval\\(|new Function' paint.html; echo '(end of list)'"
ev page-storage "grep -noE \"localStorage[.a-zA-Z]*\\('[^']*'|store\\.set\\('[^']*'|indexedDB\\.open\\([^)]*\\)|createObjectStore\\('[^']*'|sessionStorage|document\\.cookie|navigator\\.(geolocation|mediaDevices|clipboard)\" paint.html | sort -t: -k2 -u; grep -nE 'Library of the viewer|small storage helpers' paint.html; echo '(end of list)'"
# The two pictures the page carries: masks for the blank gear set, shapes of the jersey and pants pieces on the 4096 x 4096
# rider texture (PNG, grey with transparency), with the page's own comment on them.
ev page-masks "grep -nE 'blank gear set \\(made by the app\\)|Masks of the jersey' paint.html; python3 -I -c \"import re,base64,hashlib; t=open('paint.html').read(); [print(m.group(1), len(base64.b64decode(m.group(2))), 'bytes', base64.b64decode(m.group(2))[16:24].hex(), hashlib.sha256(base64.b64decode(m.group(2))).hexdigest()) for m in re.finditer(r'(\\w+): .data:image/png;base64,([A-Za-z0-9+/=]+)', t)]\"; echo '(the hex is the PNG width and height)'"
# Locked (encrypted) paints: anything not starting with the plain header "PNT\\0" is refused as locked, with a message.
ev page-locked "grep -nE \"e\\.locked = true|err\\.locked|This paint is locked\" paint.html | cut -c1-300"
# Saving into MX Bikes: the page sends the paint to /api/save and asks before it replaces a paint of the same name.
ev page-save "grep -nE 'async function doSave|/api/save|r\\.exists|Replace the existing paint' paint.html | cut -c1-260"
# M2, M3: shop, payment and donation words and web addresses (each match with a little text around it, since a Go program
# stores its texts run together).
ev strings-money "grep -aonE '.{0,30}(https?://|www\\.|[Ss]hop|[Bb]uy |[Pp]rice|[Pp]remium|[Pp]atreon|[Pp]ay[Pp]al|[Kk]o-?fi|[Dd]onat).{0,40}' paint.exe paint.html | cut -c1-160; echo '(end of list)'"
ev assets "assets.py '$Z'"
ev thirdparty "grep -noiE 'licen[cs]e[^<]{0,60}|copyright[^<]{0,60}|github\\.com[^\"<]{0,60}' paint.html; echo '(end of list)'"
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mxb-paint-beta-v0-1/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);L=[l.strip() for l in html.unescape(t).splitlines() if l.strip()];i=[n for n,l in enumerate(L) if l.startswith('MXB Paint (Beta')][-1];j=[n for n,l in enumerate(L) if n>i and l.startswith('Mod Rating')][0];print('\\\\n'.join(L[i:j]))\""
