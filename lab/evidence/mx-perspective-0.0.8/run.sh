#!/usr/bin/env bash
# MX Perspective 0.0.8 (closed source: commands on the release files only).
# The folder holds 1796783361-mx-perspective.zip, the download of https://mxb-mods.com/mx-perspective/ (from
# https://mxb-mods.com/wp-content/uploads/2026/12/1796783361-mx-perspective.zip). This script unpacks it into the same folder
# and links the plugin at the top of the folder, so the outputs are named after it. The plugin has no function names, so
# code is cut from the disassembly by address (dis).
. "$(dirname "$0")/../ev.sh"
(cd "$R" && unzip -o -q 1796783361-mx-perspective.zip && ln -sf plugins/MXPerspective.dlo MXPerspective.dlo)
P=MXPerspective.dlo
ev files "sha256sum 1796783361-mx-perspective.zip; unzip -Z1 1796783361-mx-perspective.zip | grep -v '/\$' | LC_ALL=C sort | xargs -d '\n' sha256sum"
ev file "unzip -l 1796783361-mx-perspective.zip; file plugins/MXPerspective.dlo"
# The installer's list of the 20 files and their SHA-256 (checksums.json), against the files in the zip.
ev checksums "python3 -I -c \"
import json, hashlib
for e in json.load(open('checksums.json')):
    h = hashlib.sha256(open('plugins/' + e['path'], 'rb').read()).hexdigest().upper()
    print('match' if h == e['sha256'] else 'DIFFERENT', e['path'])
\""
pe $P
# Code signing: the Security (certificate) directory.
ev signature "objdump -p $P | grep -E 'file format|Security Directory'"
# Every web address in the plugin and the text files.
ev strings-urls "for f in $P README.txt CREDITS.txt Install-MXPerspective.ps1 Install-MXPerspective.cmd; do echo \"== \$f\"; { strings -n 6 \$f; strings -el -n 6 \$f; } | grep -nE 'https?://|www\\.'; done"
# All the plugin's text: its exports, its 8 imports, the game name it checks and the 19 textures it hands the game. There is
# no file name of its own: it opens no file (no file function is imported) and keeps its settings only while the game runs.
ev strings-all "strings -n 5 $P | grep -vE '^[^A-Za-z]|^.{0,5}\$' | grep -E '^[A-Za-z_]+(\\.dlo|\\.dll)?\$|MXPerspective_data|mxbikes'"
ev imports-absent "{ iat.py $P; objdump -p $P | grep 'DLL Name'; } | grep -iE 'ws2_32|wsock|wininet|winhttp|urlmon|SendInput|keybd_event|SetWindowsHookEx|WriteProcessMemory|ReadProcessMemory|OpenProcess|VirtualProtect|CreateProcess|ShellExecute|RegSetValue|RegCreateKey|RegOpenKey|RegDeleteKey|advapi32|CreateFile|WriteFile|DeleteFile|MoveFile|CopyFile|GetPrivateProfile|WritePrivateProfile|AddVectoredExceptionHandler|SetUnhandledExceptionFilter|CreateFileMapping|LoadLibrary|GetProcAddress'"
# Keys: Draw reads 14 keys with GetAsyncKeyState (the table at 0x180004020: mouse button, Backspace, Tab, Enter, Shift, Esc,
# the arrows, H, T, F8, F9), checks whether the window in front belongs to the game's process (the id Startup saved at
# 0x180005254), and skips every key action when it doesn't (cmpb 0x40(%rsp) at 0x1800015f3).
dis $P 180001372 180001430
dis $P 1800015f3 1800015f8
ev key-table "python3 -I -c \"
import struct
d = open('$P', 'rb').read()
o = 0x4020 - 0x4000 + 0x2a00
print([hex(x) for x in struct.unpack('<14I', d[o:o + 56])])
\""
ev keys-callsites "objdump -d $P | grep -nE '# 0x180004470|# 0x180004488|# 0x180004490|# 0x1800044a8'"
# Third-party code and its credits.
ev strings-thirdparty "strings -n 6 $P | grep -iE 'GCC: |mingw|zig|clang|rustc|copyright|licen[cs]e|stb_|imgui' | sort | uniq -c; echo '== credits'; cat CREDITS.txt"
money $P README.txt CREDITS.txt
# The installer: how it starts PowerShell, what it reads to find the game, what it writes and where it puts backups.
ev installer "cat Install-MXPerspective.cmd; grep -nE 'HKCU|HKLM|libraryfolders|Read-Host|Copy-Item|Remove-Item|New-Item|MXPerspective-backups|Get-FileHash|checksums.json|Invoke-WebRequest|Start-Process|RunAs|Verb' Install-MXPerspective.ps1"
ev privileges "privileges.py 1796783361-mx-perspective.zip"
ev assets "assets.py 1796783361-mx-perspective.zip"
# The real-game runs (lab/results/mx-perspective-0.0.8/): the bare demo and the ride.
export RES="$OUT/../../results/mx-perspective-0.0.8"
ev runs "cd \"\$RES\" && for r in baseline ride; do echo \"== \$r: steps\"; grep -E 'to-track|key-|ride|exit' \"\$r/host.log\"; done; echo '== files the ride added, against the baseline'; diff <(sed -E 's/textures\/[0-9a-z]{8}$/textures\/<id>/' baseline/files.diff | sort -u) <(sed -E 's/textures\/[0-9a-z]{8}$/textures\/<id>/' ride/files.diff | sort -u) | grep '^[<>]'; echo '== network'; for r in baseline ride; do echo \"-- \$r\"; cat \"\$r/network.txt\"; done; echo '== the plugin loaded'; grep -i perspective ride/loaded.txt | head -3"
# Its mxb-mods.com page: the post's text and the files its download buttons offer.
ev mxb-mods "curl -sS -A 'mxb-facts-fetch/1.0' 'https://mxb-mods.com/wp-json/wp/v2/posts/200060?_fields=link,date,modified,title,content' | python3 -I -c 'import json,sys,re,html;d=json.load(sys.stdin);print(d[\"link\"],d[\"date\"],d[\"modified\"],d[\"title\"][\"rendered\"]);t=html.unescape(re.sub(\"<[^>]+>\",\"\\n\",d[\"content\"][\"rendered\"]));print(\"\\n\".join(l.strip() for l in t.splitlines() if l.strip()))'; curl -sS -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mx-perspective/ | grep -oE 'href=\"[^\"]+\\.zip\"' | sort -u"
