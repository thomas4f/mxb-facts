#!/usr/bin/env bash
# MaxTM v2.7 by HornetMaX (no licence found; closed source: commands on the release files only). The folder holds
# MaxTM-v2.7.zip, the file in the MEGA folder its gpb-mods.com page links to (https://gpb-mods.com/maxtm-v2-5/;
# megadl from megatools downloads and decrypts it: https://mega.nz/folder/UB91VRIS#xmltgTQ7AnbUsLcZ6exa7A/file/FZVUQZwa).
# This script unpacks the zip into the same folder, flat (every file name the commands use is unique). The card covers the
# MX Bikes and GP Bikes plugins and the viewer app; the Kart Racing Pro and WRS plugins ship too but aren't covered.
. "$(dirname "$0")/../ev.sh"
(cd "$R" && unzip -o -q -j MaxTM-v2.7.zip)
ev files "sha256sum MaxTM-v2.7.zip MaxTM.MXB64.dlo MaxTM.GPB64.dlo MaxTM.KRP64.dlo MaxTM.WRS64.dlo MaxTM_Viewer.exe main.fnt on_sound.wav Qt5Core.dll Qt5Gui.dll Qt5Widgets.dll"
ev file "file MaxTM.MXB64.dlo MaxTM.GPB64.dlo MaxTM_Viewer.exe main.fnt on_sound.wav; unzip -l MaxTM-v2.7.zip"
pe MaxTM.MXB64.dlo
pe MaxTM.GPB64.dlo
pe MaxTM_Viewer.exe
# The two plugins import the same functions at the same addresses, so the call sites below are read in both.
ev same-imports "diff <(iat.py MaxTM.MXB64.dlo) <(iat.py MaxTM.GPB64.dlo) && echo 'same imports at the same addresses'"
# Code signing: the Security (certificate) directory of every program file the card covers.
ev signature "for f in MaxTM.MXB64.dlo MaxTM.GPB64.dlo MaxTM_Viewer.exe; do objdump -p \$f | grep -E 'file format|Security Directory'; done"
# Imports a plugin would need to go online, press keys, hook input, start other programs, write the registry or another
# process, read another process, change memory protection or share memory: none of them, in the plugins or the viewer.
ev imports-absent "iat.py MaxTM.MXB64.dlo MaxTM.GPB64.dlo MaxTM_Viewer.exe | grep -iE 'ws2_32|wsock|wininet|winhttp|urlmon|Qt5Network|QTcp|QUdp|QNetwork|SendInput|keybd_event|mouse_event|SetWindowsHookEx|CreateProcess|ShellExecute|WinExec|QProcess|openUrl|RegSetValue|RegCreateKey|RegDeleteKey|WriteProcessMemory|ReadProcessMemory|OpenProcess|CreateRemoteThread|VirtualProtect|VirtualAlloc|CreateFileMapping|AddVectoredExceptionHandler|CreateThread'"
ev plugin-imports "iat.py MaxTM.MXB64.dlo | grep -viE 'api-ms-win-crt|VCRUNTIME|MSVCP'"
# Web addresses (only links shown in the viewer's About box), and the plugin's file names and settings.
ev strings-urls "{ strings -n 5 MaxTM.MXB64.dlo MaxTM.GPB64.dlo MaxTM_Viewer.exe; strings -el -n 5 MaxTM.MXB64.dlo MaxTM.GPB64.dlo MaxTM_Viewer.exe; } | grep -noiE 'https?://[^\"<> ]+' | sort -u"
ev strings-files "strings -n 4 MaxTM.MXB64.dlo | grep -nE 'MaxTM|\\.ini|\\.bin|\\.csv|\\.log|\\.fnt|\\.wav|_version|active|sample_rate|log_|data_output|write_log|%Y|mxbikes|telemetry'"
ev strings-files-gpb "strings -n 4 MaxTM.GPB64.dlo | grep -nE 'MaxTM|\\.ini|\\.bin|\\.csv|\\.log|\\.fnt|\\.wav|gpbikes|telemetry'"
# What a telemetry file records: the format lines the plugin writes (version, game, event, session, laps, splits, data).
ev strings-format "strings -n 4 MaxTM.MXB64.dlo | grep -nE '^(MaxTM version|File version|GameID|Event|Session|CL |Num Splits|Lap,|Split,)'"
# The plugin's keys: every GetAsyncKeyState (0x18000b0e8) call site. The log key you set (log_key in MaxTM.ini) on its own
# and with Ctrl (0x11) or Alt (0x12) switches recording on and off; nothing else is read.
ev keys-callsites "objdump -d MaxTM.MXB64.dlo | grep -E '# 0x18000b0e8'"
dis MaxTM.MXB64.dlo 1800076b0 180007750
# Files: the only rename (0x18000b160) call site, in the settings function that also writes MaxTM.ini (WritePrivateProfileStringA
# 0x18000b010) and formats a date (strftime 0x18000b250, format "%Y%m%d-%H%M%S" at 0x18000b968): it renames MaxTM.ini to a
# dated name. The plugin imports no remove or DeleteFile; CreateDirectoryA (0x18000b020) makes its data folder.
ev file-ops "objdump -d MaxTM.MXB64.dlo | grep -E '# 0x18000b160|# 0x18000b010|# 0x18000b020|# 0x18000b250|# 0x18000b210'"
ev file-names "objdump -s --start-address=0x18000b8d8 --stop-address=0x18000b978 MaxTM.MXB64.dlo"
# Crash handler: both SetUnhandledExceptionFilter (0x18000b070) calls pass 0 (the compiler's own fail-fast code).
ev crash-filter "objdump -d MaxTM.MXB64.dlo | grep -B3 -A3 '# 0x18000b070'"
# The viewer: what it deletes and writes. QFile::remove (0x4610c0, 0x4610e4) is called three times: twice to delete a Run's
# .maxtm.data.bin and .maxtm.info.bin after "Do you want to permanently delete ...", and once to replace a layout file
# you save over ("Unable to save the layout file"). Its settings are MaxTM_Viewer.ini (QSettings, INI format).
ev viewer-remove "objdump -d MaxTM_Viewer.exe | grep -nE 'call +\\*0x4610e4|call +\\*0x4610c0'; objdump -d MaxTM_Viewer.exe | grep -nE 'call +0x44b350\$'"
ev viewer-strings "{ strings -n 5 MaxTM_Viewer.exe; strings -el -n 5 MaxTM_Viewer.exe; } | grep -nE 'Delete|delet|Deleting|MaxTM_Viewer.ini|\\.maxtm\\.|layout file|QCustomPlot|QDarkStyleSheet|HornetMaX|licen'"
ev viewer-settings "iat.py MaxTM_Viewer.exe | grep -E 'QSettings@@QAE@|writableLocation|applicationDirPath|getOpenFileNames|setDefaultSuffix'"
money MaxTM.MXB64.dlo MaxTM.GPB64.dlo MaxTM_Viewer.exe
# P10: each program's manifest, service and driver calls, and every place a file asks for administrator rights.
ev privileges "privileges.py MaxTM-v2.7.zip"
# C4: the fonts, images, sounds and the third-party code it ships, and what credits or licenses them.
ev assets "assets.py MaxTM-v2.7.zip"
ev thirdparty "unzip -l MaxTM-v2.7.zip | grep -iE 'Qt5|qwindows|libEGL|libGLES|D3Dcompiler|opengl32sw|licen|copying|readme|credit'; { strings -n 5 MaxTM_Viewer.exe; strings -el -n 5 MaxTM_Viewer.exe; } | grep -iE 'QCustomPlot is|QDarkStyleSheet|MIT license|aboutQt'"
# Its gpb-mods.com page, as it read on the day (the claims checked against the code).
ev gpb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://gpb-mods.com/maxtm-v2-5/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^MaxTM – v2.7\$/,/^MaxTM Mega link\$/p'"
# Its PiBoSo forum topic's first post (the author's), as it read on the day: the release it names, how it says the plugin
# and viewer work, and its donation link.
ev forum "curl -sSL -A 'mxb-facts-fetch/1.0' 'https://forum.piboso.com/index.php?topic=1151.0' | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^Last Edit: August 18, 2023/,/^MaX\\.\$/p'; curl -sSL -A 'mxb-facts-fetch/1.0' 'https://forum.piboso.com/index.php?topic=1151.0' | grep -oE 'https://mega\\.nz/[^\\\"<> ]+|paypal\\.me/[A-Za-z0-9]+' | sort -u"
