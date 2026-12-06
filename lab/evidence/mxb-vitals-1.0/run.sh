#!/usr/bin/env bash
# MXB Vitals 1.0 (UNWILLN). The folder holds 1796534652-mxb-vitals-v1.0.zip, the file its mxb-mods.com page offers
# (https://mxb-mods.com/mxb-vitals-v1-0-heart-rate-arm-pump-stamina-and-impact-for-your-rider/). This script unpacks it into the
# same folder. The zip holds the plugin, its C source (one file, source/vitals.c) and a README; neither the zip nor its page has
# a licence.
. "$(dirname "$0")/../ev.sh"
Z=1796534652-mxb-vitals-v1.0.zip; V=MXB_Vitals_v1.0
(cd "$R" && unzip -o -q "$Z")
ev files "sha256sum $Z; cd $V && find . -type f | LC_ALL=C sort | xargs sha256sum"
ev file "unzip -l $Z; cd $V && find . -type f | LC_ALL=C sort | xargs file"
(cd "$R" && ln -sf "$V/mxb_vitals.dlo" mxb_vitals.dlo)
pe mxb_vitals.dlo
ev signature "objdump -p mxb_vitals.dlo | grep -E 'file format|Security Directory'"
ev privileges "privileges.py $Z"
ev assets "assets.py $Z"
# Imports the plugin would need to go online, press keys or hook input, start programs, write the registry, open or write another
# process or change memory protection. Its VirtualProtect is the MinGW-w64 C runtime's own start-up code (pseudo-relocations), not
# called from the source (source-absent).
ev imports-absent "iat.py mxb_vitals.dlo | grep -iE 'ws2_32|wsock|wininet|winhttp|urlmon|SendInput|keybd_event|mouse_event|SetWindowsHookEx|CreateProcess|ShellExecute|WinExec|RegSetValue|RegCreateKey|RegDeleteKey|WriteProcessMemory|ReadProcessMemory|OpenProcess|CreateRemoteThread|VirtualProtect|VirtualAlloc|AddVectoredExceptionHandler|SetUnhandledExceptionFilter|LoadLibrary|GetProcAddress|GetAsyncKeyState|CreateThread'"
ev strings-urls "{ strings -n 5 mxb_vitals.dlo; strings -el -n 5 mxb_vitals.dlo; } | grep -niE 'https?://|www\\.|\\.(com|net|org|io)\\b'"
# The source, with line numbers: its exports; every file it opens and where (the game's save folder, Documents\PiBoSo\MX Bikes);
# the settings file it writes once and the display position it rewrites there; the sound thread; the controller rumble (XInput
# loaded by name); the right-mouse drag, read only while the game's own window is in front; other riders' positions, from the
# plugin interface, for the "battle" heart rate.
ev source-exports "grep -n 'EXPORT ' $V/source/vitals.c | cut -c1-160"
ev source-files "grep -nE 'fopen|remove\\(|rename\\(|DeleteFile|MoveFile|CreateDirectory|g_(log|ini|trace)Path,' $V/source/vitals.c | cut -c1-260"
ev source-startup "cat -n $V/source/vitals.c | sed -n '466,474p' | cut -c1-420"
ev source-settings "cat -n $V/source/vitals.c | sed -n '54,59p;80,104p' | cut -c1-300"
ev source-audio "cat -n $V/source/vitals.c | sed -n '311,334p' | cut -c1-300"
ev source-rumble "cat -n $V/source/vitals.c | sed -n '336,362p' | cut -c1-300"
ev source-mouse "cat -n $V/source/vitals.c | sed -n '414,429p' | cut -c1-320"
ev source-riders "cat -n $V/source/vitals.c | sed -n '509,516p' | cut -c1-320"
ev source-draw "cat -n $V/source/vitals.c | sed -n '517,532p;430,438p' | cut -c1-260"
# What the source doesn't use: sockets or web calls, other programs, the registry, memory outside the plugin interface, hooks,
# key presses, crash handlers.
ev source-absent "grep -nE 'socket|connect\\(|Internet|WinHttp|URLDownload|http|CreateProcess|ShellExecute|system\\(|Reg[A-Z][a-zA-Z]+|ReadProcessMemory|WriteProcessMemory|VirtualProtect|VirtualAlloc|SetWindowsHookEx|SendInput|keybd_event|mouse_event|SetUnhandledExceptionFilter|AddVectoredExceptionHandler' $V/source/vitals.c; echo '(end of list)'"
# T4: the plugin rebuilt from source/vitals.c with Ubuntu 24.04's MinGW-w64 GCC 13 (the "GCC: (GNU) 13-win32" and linker 2.41 the
# release's headers name), -O2, stripped, linked as mxb_vitals.dlo with winmm. Its image base and link time are taken from the
# release's own header (ld picks an image base from the build, and stamps the time of the link).
ev rebuild "x86_64-w64-mingw32-gcc --version | head -1; x86_64-w64-mingw32-ld --version | head -1; objdump -p mxb_vitals.dlo | grep -E '^(ImageBase|Time/Date)'; cp $V/source/vitals.c \$W/ && cd \$W && SOURCE_DATE_EPOCH=\$(date -d '2026-12-06 05:14:35 UTC' +%s) x86_64-w64-mingw32-gcc -O2 -s -shared -o mxb_vitals.dlo vitals.c -lwinmm -lm -Wl,--image-base,0x2afd90000 && sha256sum mxb_vitals.dlo \"$R/$V/mxb_vitals.dlo\" && cmp mxb_vitals.dlo \"$R/$V/mxb_vitals.dlo\" && echo 'byte for byte the same'"
ev readme "cat -n $V/README.txt"
ev mxb-mods "curl -sS -A 'mxb-facts-fetch/1.0' 'https://mxb-mods.com/wp-json/wp/v2/posts/199672?_fields=link,date,modified,title,content' | python3 -I -c 'import json,sys,re,html;d=json.load(sys.stdin);print(d[\"link\"],d[\"date\"],d[\"modified\"],d[\"title\"][\"rendered\"]);t=html.unescape(re.sub(\"<[^>]+>\",\"\\n\",d[\"content\"][\"rendered\"]));print(\"\\n\".join(l.strip() for l in t.splitlines() if l.strip()))'; curl -sS -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mxb-vitals-v1-0-heart-rate-arm-pump-stamina-and-impact-for-your-rider/ | grep -oE 'href=\"[^\"]+\\.zip\"' | sort -u"
money mxb_vitals.dlo $V/README.txt $V/source/vitals.c
