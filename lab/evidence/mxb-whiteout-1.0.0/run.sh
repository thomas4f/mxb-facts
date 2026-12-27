#!/usr/bin/env bash
# MXB Whiteout 1.0.0 by FroxyMXB (no licence found; closed source: commands on the release files). The folder holds the files
# of the Google Drive folder its mxb-mods.com page (https://mxb-mods.com/mxb-whiteout/) links to
# (https://drive.google.com/drive/folders/18yD9yem4pge3Ot3OEZhsnqFPaeUTfU6Z), laid out as there: README.txt, whiteout64.dlo and
# whiteout/settings.ini. The plugin is native 64-bit code (MSVC) without function names, so its own functions go by their
# address (FUN_180044680); Ghidra 11.4.2 decompiles it (../DecompileAll.java; set GHIDRA to its support/analyzeHeadless; some 2
# minutes). Needs GNU binutils, file, curl, python3 and Java 21 for Ghidra.
. "$(dirname "$0")/../ev.sh"
GHIDRA="${GHIDRA:-analyzeHeadless}"; EV="$(cd "$OUT/.." && pwd)"; export GHIDRA EV
D=whiteout64.dlo
ev files "find README.txt whiteout64.dlo whiteout -type f | sort | xargs sha256sum"
ev file "file $D README.txt whiteout/settings.ini"
pe "$D"
ev signature "objdump -p $D | grep -E 'file format|Time/Date|Security Directory'"
ev privileges "privileges.py $D"
ev assets "assets.py $D"
# Imports a program would need to go online, start or open other processes, write the registry, or hook or send input.
ev imports-absent "{ iat.py $D; objdump -p $D | grep 'DLL Name'; } | grep -iE 'ws2_32|wsock|winhttp|wininet|urlmon|dnsapi|advapi32|shell32|CreateProcess|ShellExecute|WinExec|SendInput|keybd_event|mouse_event|SetWindowsHookEx|SetWindowLong|WriteProcessMemory|ReadProcessMemory|OpenProcess|CreateRemoteThread|RegSetValue|RegCreateKey|RegOpenKey|AddVectoredExceptionHandler|OpenSCManager|CreateService|CreateFileMapping|CreateNamedPipe'"
# The names it looks up as it runs (GetProcAddress, LoadLibrary) rather than imports: its text that names a DLL.
ev strings-dlls "{ strings -n 5 $D; strings -el -n 5 $D; } | grep -iE '\\.dll|ws2|winhttp|wininet' | sort | uniq -c"
ev strings-online "{ strings -n 6 $D; strings -el -n 6 $D; } | grep -niE 'https?://|www\\.|online|multiplayer|dedicated|servertype|guid|steam|cheat|update' | cut -c1-200"
ev strings-files "{ strings -n 5 $D; strings -el -n 5 $D; } | grep -niE '\\.(pkz|edf|map|trh|cfg|ini|zip|txt|log|csv|tga|jpg|png|bin|dl|dat)|\\\\\\\\[a-z]' | cut -c1-200"
ev strings-thirdparty "{ strings -n 6 $D; strings -el -n 6 $D; } | grep -iE 'imgui|stb_|minhook|copyright|licen[cs]e|zlib|freetype|credit' | cut -c1-160; grep -niE 'licen[cs]e|credit|copyright' README.txt whiteout/settings.ini; echo '(end of list)'"
ev strings-hooks "strings -n 6 $D | grep -nE '^hooks: '"
money "$D" README.txt whiteout/settings.ini
ev docs "tr -d '\\r' < README.txt; echo '==== whiteout/settings.ini'; tr -d '\\r' < whiteout/settings.ini"
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mxb-whiteout/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^Made with AI/,/^Mod Rating/p'; curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/wp-json/wp/v2/posts/202967 | python3 -I -c \"import json,sys;p=json.load(sys.stdin);print('published',p['date_gmt'],'modified',p['modified_gmt'])\""
# Decompiled with Ghidra: how many functions, then each function a card line reads, as Ghidra writes it.
ev decompile "mkdir -p \$W/gp; \"\$GHIDRA\" \$W/gp p -import \"\$PWD/$D\" -scriptPath \$EV -postScript DecompileAll.java \$W/d.c -deleteProject > \$W/g.log 2>&1; echo \"analyzeHeadless exit \$?\"; grep -c '^// ==== ' \$W/d.c"
fn() { local n=$1; shift; ev "dec.$n" "for f in $*; do awk -v n=\"\$f\" '/^\\/\\/ ==== /{p=(\$3==n)} p' \$W/d.c; done"; }
# Which functions call each import that changes memory protection, reads keys, deletes, makes or finds files, sets a crash
# handler (here only the C runtime's own), and each helper named below.
ev callers "for i in VirtualProtect VirtualQuery GetModuleHandleA GetProcAddress LoadLibraryExW GetAsyncKeyState GetForegroundWindow ShowCursor DeleteFileA RemoveDirectoryA CreateDirectoryA CreateFileA FindFirstFileA fopen_s WritePrivateProfileStringA SetUnhandledExceptionFilter CoCreateInstance FUN_1800402c0 FUN_18004a9e0 FUN_18005ad90 FUN_180046160 FUN_18003df80 FUN_18003e520 FUN_180049b10 FUN_18002b4f0 FUN_180057970 DAT_180155238; do echo \"== \$i\"; awk -v i=\"\$i\" '/^\\/\\/ ==== /{f=\$3; next} f != i && match(\$0, \"(^|[^A-Za-z0-9_])\" i \"([^A-Za-z0-9_]|\$)\") {print f}' \$W/d.c | sort | uniq -c; done"
# The redirect of the game's draw call: the search of mxbikes.exe's writable sections for the driver's address of
# glDrawRangeElementsEXT, its caller, the swap (in the frame function), the swap back, and the function put in its place.
fn hook-find FUN_1800402c0 FUN_18004a9e0
ev dec.hook-swap "awk '/^\\/\\/ ==== /{p=(\$3==\"FUN_180044680\")} p' \$W/d.c | sed -n '/DAT_1802d8288 == /,/installed on %d slot/p'"
fn hook-remove FUN_18005ad90 FUN_18003e520
fn hook-draw FUN_180046160 FUN_180053240
# When it starts and stops: every event the game opens, Testing or a race, with no question about a server.
ev dec.events "for f in EventInit RaceEvent EventDeinit RaceDeinit; do echo \"== \$f\"; awk -v n=\"\$f\" '/^\\/\\/ ==== /{p=(\$3==n)} p' \$W/d.c | grep -nE 'FUN_18003df80|FUN_18003e520|\\*param_1'; done"
# The keys: the plugin's Draw (F7 keys), the menu's keys and mouse, opening and closing the menu (the mouse pointer).
fn keys Draw FUN_180046c00 FUN_1800541d0 FUN_18002d170
# Its settings: every key it reads, with its default, and every key it writes.
ev dec.settings "grep -nE '(GetPrivateProfile(Int|String)A|FUN_18005bd50|WritePrivateProfileStringA)\\(' \$W/d.c | cut -c1-140"
# What it deletes: old logs of its own (whiteout_*.log), and old recordings.
fn delete FUN_18002b4f0 FUN_180057970
# The recorder (recording=1, or Ctrl+F7): the list of plugin files for its report, and the game's shaders it writes out.
fn recorder FUN_180049b10 FUN_180054b70
# The bike and scenery pieces it reads back from the graphics card, to lay snow on them.
fn read-back FUN_180039a30
