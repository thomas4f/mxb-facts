#!/usr/bin/env bash
# Dirt Town Heightmap Converter v3.1 beta (no licence found; closed source: commands on the release files only).
# The folder holds "1797168038-smoksta-dirttown-hm-installer.zip", the file the mxb-mods.com page offers
# (https://mxb-mods.com/dirt-town-hm-installer/). This script unpacks it into the same folder (Smoksta_Windows_v3_1/, a program
# and a text file) and links the program as app.exe, so the outputs are named after it. What the program did when it ran is
# in lab/results/dirt-town-heightmap-converter-3.1-beta/app-wine11/.
. "$(dirname "$0")/../ev.sh"
Z='1797168038-smoksta-dirttown-hm-installer.zip'
(cd "$R" && unzip -o -q "$Z" && ln -sf Smoksta_Windows_v3_1/DirtTown_HM_Installer.exe app.exe)
ev files "sha256sum '$Z'; unzip -Z1 '$Z' | grep -v '/\$' | xargs -d '\n' sha256sum"
ev file "unzip -l '$Z'; file Smoksta_Windows_v3_1/*"
ev quickstart "cat Smoksta_Windows_v3_1/QuickStart.txt"
pe app.exe
ev signature "objdump -p app.exe | grep -E 'file format|Security Directory'"
ev privileges "privileges.py app.exe"
# A Go program: the Go version it was built with, the program's own functions (package main and the packages smoksta/...),
# and every Go package compiled into it (the names Go keeps for its stack traces). The networking packages (net, net/http,
# crypto/tls) and the package that starts other programs (os/exec) aren't among them.
ev go-build "strings -n 6 app.exe | grep -oE '^go1\\.[0-9.]+' | sort -u; echo '-- functions of the program itself (package main and smoksta/...):'; strings -n 4 app.exe | grep -E '^(main|smoksta/[a-z_]+)\\.[A-Za-z_.]+\$' | grep -v 'go\\.shape' | sort -u; echo '-- libraries other than the Go standard library:'; strings -n 6 app.exe | grep -oE '(github\\.com|golang\\.org/x|gopkg\\.in)/[A-Za-z0-9_./-]+' | sort -u; echo '(end of list)'"
ev go-packages "strings -n 4 app.exe | grep -oE '^[a-z][a-z0-9_/]*\\.(\\(\\*?[A-Za-z_]+\\)\\.)?[A-Za-z_][A-Za-z0-9_]*\$' | grep -E '^(runtime|internal|main|smoksta|[a-z]+/?)' | sed -E 's/\\.(\\(|[A-Za-z_]).*//' | grep -vE '^(runtime|internal)/|/[a-z0-9_]+_(windows|amd64|generic|posix|native)\$' | sort -u | tr '\\n' ' '; echo; echo '-- searched for: net, net/http, crypto/tls, os/exec, archive/zip'; strings -n 4 app.exe | grep -cE '^(net|net/http|crypto/tls|os/exec|archive/zip)\\.'"
# The Windows libraries a Go program loads by name while it runs (its import table names only kernel32.dll).
ev dlls "strings -n 5 app.exe | grep -oiE '[a-z0-9_]+\\.dll' | sort -u"
# The texts behind what it does: the Dirt Town folder it looks in (%APPDATA%\\Dirt Town\\<player ID>\\sites), the site file it
# writes (<name>\\<name>.toml), and its messages about folders and names.
ev strings-app "strings -n 5 app.exe | grep -oE 'APPDATA|Dirt Town[^\\x00]{0,40}|sites|\\.toml|\\.tmp|Profile detected[^.]*\\.|Multiple profiles found[^.]*\\.|Choose the sites folder inside[^.]*\\.|is occupied or inaccessible[^.]*\\.|Close Dirt Town before installing|Existing tracks stay untouched|Installed [^.]{0,10}|\\^\\(con\\|prn[^\$]*\\\$' | sort | uniq -c"
money app.exe Smoksta_Windows_v3_1/QuickStart.txt
ev assets "assets.py '$Z'"
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/wp-json/wp/v2/posts/200477 | python3 -I -c \"import html,json,re,sys;d=json.load(sys.stdin);print(d['id'],d['date'],d['link']);print(re.sub(r'\\\\s+',' ',html.unescape(re.sub(r'<[^>]+>',' ',d['content']['rendered']))).strip())\""
# C4: what the program carries besides code: each PNG picture in it (where it starts, its width and height from the PNG
# header, the program named in its Software text), and the font it asks Windows for. The first two matches of the PNG
# signature fall inside Go's own tables (their "sizes" aren't sizes); the third is the window's artwork.
ev images "python3 -I -c \"
import re; b = open('app.exe', 'rb').read()
for m in re.finditer(rb'\\x89PNG\\r\\n\\x1a\\n', b):
    i = m.start(); print('PNG signature at', i, 'width x height', int.from_bytes(b[i+16:i+20], 'big'), 'x', int.from_bytes(b[i+20:i+24], 'big'), b[i+40:i+160].split(b'IDAT')[0][-40:])
for k in (b'Segoe UI', b'Copyright', b'icense'): print(k.decode(), [m.start() for m in re.finditer(k, b)])\""
