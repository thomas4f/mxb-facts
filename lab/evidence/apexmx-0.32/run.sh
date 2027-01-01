#!/usr/bin/env bash
# ApexMX 0.32 by avare795 (no licence found; the source is public). The folder holds the unpacked release,
# ApexMX-0.32-Public-Beta.zip from https://github.com/avare795/ApexMX/releases/tag/v0.32, and the zip itself. Second argument:
# a checkout of https://github.com/avare795/ApexMX at 8a2220b6c19d60b2ce254393c73311bef152085e.
. "$(dirname "$0")/../ev.sh"
ev files "find . -type f | sort | xargs -d '\n' sha256sum"
pe() { ev "$1.imports" "iat.py 'plugins/$1'; echo '== exports'; objdump -p 'plugins/$1' | awk '/Ordinal.Name Pointer/{p=1;next} p && !/DIR64|pad/ && /\\[/{print \$NF}'"; }
pe ApexMX.dlo
ev signature "osslsigncode verify -in plugins/ApexMX.dlo 2>&1 | grep -iE 'signature|Succeeded|Failed'"
ev urls "{ strings -n 6 plugins/ApexMX.dlo; strings -el -n 6 plugins/ApexMX.dlo; } | grep -iE 'https?://|www\\.|patreon|paypal|ko-?fi|donat|premium'; echo '== in the source'; cd \$SRC && grep -rnoE 'https?://[A-Za-z0-9./_-]+' --include='*.c' --include='*.h' --include='*.md' ."
# Every place in the plugin's source (its tests and MXB-UI's header left out) that opens or writes files, reads keys or a
# controller, loads a library, starts a program or changes code.
ev calls "cd \$SRC && grep -nE 'fopen|CreateFile|CopyFile|DeleteFile|MoveFile|WritePrivate|GetPrivate|GetAsyncKeyState|GetForegroundWindow|XInputGetState|joyGetPosEx|LoadLibrary|MXBUI_Load|CreateProcess|ShellExecute|VirtualProtect|WriteProcessMemory|SetUnhandledExceptionFilter|AddVectored|SetWindowsHookEx|SendInput|socket|WinHttp' hud.c \$(git ls-files '*.h' | grep -v mxbui_plugin_api.h) | cut -c1-200; echo '== MXB-UI header'; grep -nE 'LoadLibrary|GetModuleHandle' mxbui_plugin_api.h"
ev history "cd \$SRC && git log --format='%ad %s' --date=short; git ls-files | grep -iE 'licen[cs]e|workflows|sln|vcxproj'; echo '== build.cmd'; cat build.cmd"
# The text of the source in the released plugin: each settings name and message in quotes, looked up in the plugin.
ev source-compare "cd \$SRC && cat hud.c *.h | grep -oE 'L?\"[A-Za-z][A-Za-z0-9 =%._-]{7,60}\"' | sed -E 's/^L?\"//;s/\"\$//' | sort -u > \$W/src.txt; cd - >/dev/null; { strings -n 6 plugins/ApexMX.dlo; strings -el -n 6 plugins/ApexMX.dlo; } > \$W/bin.txt; echo \"texts in the source: \$(wc -l < \$W/src.txt), found in the plugin: \$(while IFS= read -r l; do grep -qF -- \"\$l\" \$W/bin.txt && echo x; done < \$W/src.txt | wc -l)\"; echo '== not found'; while IFS= read -r l; do grep -qF -- \"\$l\" \$W/bin.txt || echo \"\$l\"; done < \$W/src.txt"
