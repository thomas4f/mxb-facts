#!/usr/bin/env bash
# MX Setup Lab 7.2 (cross6200). The folder holds 1796044374-mx-setup-lab-7.2.zip, the file attached to its mxb-mods.com page
# (https://mxb-mods.com/wp-content/uploads/2026/11/1796044374-mx-setup-lab-7.2.zip). This script unpacks the zip into the same
# folder. The zip carries the plugin's and the installer's C source; the plugin itself is only inside the installer, which
# payload.py cuts out (into the scratch folder $W). Neither the zip nor its page holds a licence.
. "$(dirname "$0")/../ev.sh"
HERE="$(cd "$(dirname "$0")" && pwd)"; export HERE
(cd "$R" && unzip -o -q 1796044374-mx-setup-lab-7.2.zip)
Z=1796044374-mx-setup-lab-7.2.zip
ev files "sha256sum $Z; find . -type f ! -name $Z | sort | xargs sha256sum"
ev file "unzip -l $Z; file Installer_MX_Setup_Lab.exe"
# The plugin and data files inside the installer: the second program file is the plugin; the font, its licence, the analyser
# page and the readme sit in the installer byte for byte.
ev payload "\$HERE/payload.py Installer_MX_Setup_Lab.exe \$W source/data/suspension_lab_data/RobotoMono-Regular.fnt source/data/suspension_lab_data/OFL_RobotoMono.txt source/data/Analyseur_MX_Setup_Lab.html LISEZMOI.txt && file \$W/suspension_lab.dlo"
cp "$W/suspension_lab.dlo" "$R/suspension_lab.dlo"
pe suspension_lab.dlo
pe Installer_MX_Setup_Lab.exe
ev signature "for f in Installer_MX_Setup_Lab.exe suspension_lab.dlo; do objdump -p \$f | grep -E 'file format|Security Directory'; done"
# Imports either program would need to go online, press keys, hook input, start other programs (the plugin), write the registry
# or another process, read another process or change memory protection. The installer's ShellExecuteExW is its "runas" relaunch
# (installer.c lines 104-116); the plugin's VirtualProtect is the MinGW-w64 C runtime's own start-up code (its pseudo-relocation
# messages are in the plugin's text), not called from the source (source-absent).
ev imports-absent "iat.py suspension_lab.dlo Installer_MX_Setup_Lab.exe | grep -iE 'ws2_32|wsock|wininet|winhttp|urlmon|SendInput|keybd_event|mouse_event|SetWindowsHookEx|CreateProcess|ShellExecute|WinExec|RegSetValue|RegCreateKey|RegDeleteKey|WriteProcessMemory|ReadProcessMemory|OpenProcess|CreateRemoteThread|VirtualProtect|VirtualAlloc|CreateFileMapping|AddVectoredExceptionHandler|SetUnhandledExceptionFilter|CreateThread'"
ev strings-urls "{ strings -n 5 suspension_lab.dlo Installer_MX_Setup_Lab.exe; strings -el -n 5 suspension_lab.dlo Installer_MX_Setup_Lab.exe; } | grep -niE 'https?://|www\\.|\\.(com|net|org|io)\\b'"
# The installer's text, to tie it to source/installer.c (its dialogs, the files it removes, the "runas" relaunch). The check
# for a changed MXBMRP3 (custom_mrp, installer.c line 158) is never called, and its search text isn't in the program.
ev installer-strings "strings -el -n 8 Installer_MX_Setup_Lab.exe | grep -nE 'MX Bikes|MXB Garage|mxb_garage|suspension_lab|xinput64|Analyseur|runas|/install|/uninstall|steamapps|SteamPath'; grep -n custom_mrp source/installer.c; strings -n 8 Installer_MX_Setup_Lab.exe | grep -c MxbCasse_LireEtat"
# The source, with line numbers: the installer whole, and the plugin's exports, every file call, its keys and its setups.
ev installer-source "cat -n source/installer.c"
ev source-exports "grep -n 'EXPORT ' source/src/lab.c"
ev source-files "grep -nE 'fopen|DeleteFile|MoveFile|CreateDirectory|WritePrivateProfile|GetPrivateProfile|FindFirstFile|GetFileAttributes' source/src/*.c"
ev source-startup "cat -n source/src/lab.c | sed -n '718,760p'"
ev source-config "cat -n source/src/lab.c | sed -n '120,170p'"
ev source-setups "cat -n source/src/lab.c | sed -n '360,522p'"
ev source-history "cat -n source/src/lab.c | sed -n '662,690p'"
ev source-keys "cat -n source/src/lab.c | sed -n '902,925p'"
# What the source doesn't use: sockets or web calls, other processes, the registry (the installer only reads Steam's path),
# memory outside the plugin interface, threads, hooks, crash handlers.
ev source-absent "grep -nE 'socket|connect\\(|Internet|WinHttp|URLDownload|http|CreateProcess|ShellExecute|system\\(|Reg[A-Z][a-zA-Z]+|ReadProcessMemory|WriteProcessMemory|VirtualProtect|CreateThread|_beginthread|SetWindowsHookEx|SendInput|keybd_event|SetUnhandledExceptionFilter' source/src/*.c source/installer.c"
# The texts in the plugin all come from the source: every string of 12 characters or more in the plugin's read-only data that
# isn't a C runtime message, searched for in the source. What's left over is the DOS stub, bytes of code, C runtime
# function names and "MX1OEM_2023_Suzu_Suzuki_RM-Z450" (stp.c line 8 run together with the bytes before it).
ev plugin-strings-in-source "objdump -s -j .rdata suspension_lab.dlo >/dev/null; strings -n 12 suspension_lab.dlo | grep -vE 'Mingw-w64|runtime|pseudo|Unknown pseudo|VirtualQuery|VirtualProtect|Address %p|unknown|_matherr|Argument|Overflow|Partial loss|Total loss|singularity|\\.(dll|DLL)\$|^api-ms|^[A-Z][a-zA-Z]+[A-Z][a-zA-Z]+\$' | sort -u | while IFS= read -r s; do grep -qF -- \"\$(printf '%s' \"\$s\" | sed 's/\\\\/\\\\\\\\/g')\" source/src/*.c source/src/*.h || grep -qF -- \"\$s\" source/src/*.c source/src/*.h || echo \"not in source: \$s\"; done; echo checked"
# Its readme and its mxb-mods.com page, on the points the card checks.
ev readme "cat -n LISEZMOI.txt"
ev mxb-mods "curl -sS -A 'mxb-facts-fetch/1.0' 'https://mxb-mods.com/wp-json/wp/v2/posts/199182?_fields=link,modified,title,content' | python3 -I -c 'import json,sys,re,html;d=json.load(sys.stdin);print(d[\"link\"],d[\"modified\"],d[\"title\"][\"rendered\"]);t=html.unescape(re.sub(\"<[^>]+>\",\"\\n\",d[\"content\"][\"rendered\"]));print(\"\\n\".join(l.strip() for l in t.splitlines() if l.strip()))'; curl -sS -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mx-setup-2/ | grep -oE 'href=\"[^\"]+\\.zip\"' | sort -u"
money suspension_lab.dlo Installer_MX_Setup_Lab.exe LISEZMOI.txt source/data/Analyseur_MX_Setup_Lab.html
ev privileges "privileges.py $Z"
ev assets "assets.py $Z"
# T4: rebuilding the plugin from the shipped source. The release names no compiler or options; its headers show an LLVM
# linker (a .buildid section, a reproducible-build stamp) and the Universal C Runtime. Two builds here, with clang 18 + lld and
# with GCC 13 (mingw-w64), give other bytes, so the release isn't matched.
ev rebuild "for c in 'clang --target=x86_64-w64-mingw32 -fuse-ld=lld -O2 -shared -s' 'x86_64-w64-mingw32-gcc -O2 -shared -s'; do \$c -o \$W/rebuilt.dlo source/src/lab.c source/src/analysis.c source/src/stp.c -Isource/src && echo \"\$c: \$(stat -c%s \$W/rebuilt.dlo) bytes, sha256 \$(sha256sum < \$W/rebuilt.dlo | cut -c1-64)\"; done; echo \"release: \$(stat -c%s suspension_lab.dlo) bytes, sha256 \$(sha256sum < suspension_lab.dlo | cut -c1-64)\"; objdump -h suspension_lab.dlo | grep -E 'buildid'; objdump -p suspension_lab.dlo | grep -E 'Time/Date'"
