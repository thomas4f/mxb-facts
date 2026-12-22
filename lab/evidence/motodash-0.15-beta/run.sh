#!/usr/bin/env bash
# MotoDash HUD 0.15 BETA by Lucii (no licence found; closed source: commands on the release files). The folder holds
# 1797936021-motodash.zip, the download on its mxb-mods.com page (https://mxb-mods.com/motodash-hud-live-pit-board/, the file
# https://mxb-mods.com/wp-content/uploads/2026/12/1797936021-motodash.zip). The plugin is native 64-bit code (MSVC) without
# function names, so its own functions go by their address (FUN_18000e740); Ghidra 11.4.2 decompiles it (../DecompileAll.java;
# set GHIDRA to its support/analyzeHeadless). Needs GNU binutils, file, unzip, curl, python3 and Java 21 for Ghidra.
. "$(dirname "$0")/../ev.sh"
GHIDRA="${GHIDRA:-analyzeHeadless}"; EV="$(cd "$OUT/.." && pwd)"; export GHIDRA EV
Z=1797936021-motodash.zip
(cd "$R" && rm -rf rel && mkdir rel && { unzip -q -o "$Z" -d rel || [ $? = 1 ]; })
cd "$R/rel"; R="$R/rel"
# The plugin is linked at the top of the folder, so the outputs are named after it.
ln -sf plugins/MotoDash.dlo MotoDash.dlo
P=MotoDash.dlo; export P
ev files "sha256sum ../$Z; unzip -l ../$Z; find . -type f | sort | xargs -d '\n' sha256sum"
ev file "find . -type f ! -name '*.fnt' | sort | xargs -d '\n' file"
pe "$P"
ev signature "objdump -p $P | grep -E 'file format|Time/Date|Security Directory'"
# Imports a program would need to listen, start programs, write the registry or another process, change memory protection,
# hook or send input; the ones it does have that connect (WinHTTP) are in MotoDash.dlo.iat.txt.
ev imports-absent "{ iat.py $P; objdump -p $P | grep 'DLL Name'; } | grep -iE 'ws2_32|wsock|wininet|urlmon|dnsapi|SendInput|keybd_event|SetWindowsHookEx|SetWindowLong|WriteProcessMemory|ReadProcessMemory|OpenProcess|CreateRemoteThread|CreateProcess|WinExec|ShellExecute|RegSetValue|RegCreateKey|RegDeleteKey|RegOpenKey|advapi32|CreateFileMapping|AddVectoredExceptionHandler|DeleteFile|MoveFile'"
ev strings-urls "{ strings -n 6 $P; strings -el -n 4 $P; } | grep -nE 'https?://|www\\.|\\.com|/api/|MotoDash/'"
# The names of what it sends (sync, at &%s=), as they lie in its text.
ev strings-net "strings -t x -n 1 $P | sed -n '/ key=%s\$/,/ OFF\$/p'"
ev strings-files "strings -n 6 $P | grep -nE 'MotoDash|Gitta|\\.(ini|txt|fnt|tga)'"
ev strings-pitboard "strings -n 3 $P | grep -nE 'mechanic|Mechanic|etopaddock|CODE|code'"
ev strings-online "{ strings -n 6 $P; strings -el -n 6 $P; } | grep -niE 'online|server|multiplayer|offline|testing'"
# Third-party code: compiler and runtime names, licences and library names.
ev strings-thirdparty "strings -n 6 $P | grep -iE 'GCC: |mingw|clang|copyright|licen[cs]e|zlib|stb_|imgui|miniz|lodepng|Microsoft' | sort | uniq -c; echo '(end of list)'"
ev docs "for f in README.txt; do echo \"==== \$f\"; tr -d '\\r' < \"\$f\"; done; head -5 plugins/MotoDash_data/OFL.txt"
ev privileges "privileges.py ../$Z"
ev assets "assets.py ."
money "$P" README.txt
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/wp-json/wp/v2/posts/201854 | python3 -I -c \"import html,json,re,sys;p=json.load(sys.stdin);print(p['link']);print('published',p['date_gmt'],'modified',p['modified_gmt']);print(html.unescape(p['title']['rendered']));print(html.unescape(re.sub(r'<[^>]+>','',p['content']['rendered'])).strip())\"; curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/motodash-hud-live-pit-board/ | grep -oE 'https://mxb-mods.com/wp-content/uploads/[^\" ]+\\.zip' | sort -u"
# Decompiled with Ghidra: how many functions, then each function a card line reads, as Ghidra writes it.
ev decompile "mkdir -p \$W/gp; \"\$GHIDRA\" \$W/gp p -import \$PWD/plugins/$P -scriptPath \$EV -postScript DecompileAll.java \$W/dec.c -deleteProject > \$W/ghidra.log 2>&1; echo \"analyzeHeadless exit \$?\"; grep -c '^// ==== ' \$W/dec.c; grep '^// ==== [A-Z][a-z]' \$W/dec.c | cut -c9-"
fn() { local n=$1; shift; ev "dec.$n" "for f in $*; do awk -v n=\"\$f\" '/^\\/\\/ ==== /{p=(\$3==n)} p' \$W/dec.c; done"; }
# Which of its functions call each import that connects, starts a thread, reads keys, changes memory protection, uses the
# clipboard or sets an exception filter. (FUN_1800153a4 and up are the C runtime's.)
ev callers "for i in WinHttpOpen WinHttpConnect WinHttpOpenRequest WinHttpSendRequest CreateThread GetAsyncKeyState GetForegroundWindow OpenClipboard SetClipboardData VirtualProtect SetUnhandledExceptionFilter LoadLibraryExW CreateFileW FUN_18001709c FUN_18000e740 FUN_18000e9f0; do echo \"== \$i\"; awk -v i=\"\$i\" '/^\\/\\/ ==== /{f=\$3; next} f != i && match(\$0, \"(^|[^A-Za-z0-9_])\" i \"\\\\(\") {print f}' \$W/dec.c | sort | uniq -c; done"
# The mechanic link: FUN_18000e740 switches it on or off (reads MotoDash_server.txt, else https://etopaddock.com, and starts
# the worker); FUN_18000e9f0 fills in what is sent, only while the link is on; FUN_18000fa10 is the worker (start, sync, stop).
fn link FUN_18000e740
fn sent FUN_18000e9f0
fn worker FUN_18000fa10
# The menu's clicks: case 0x25 switches the link, 0x26 copies its code to the clipboard, 0x27 asks for a new code.
fn menu FUN_180002840
ev menu-link "grep -nE -A3 'case 0x2[4-7]:|SetClipboardData|FUN_18000e740\\(' \$W/dec.c | head -60"
# Keys and the mouse: read only while the window in front belongs to the game.
fn keys FUN_18000be50 FUN_18000c6a0
# Its settings, in the folder the game gives plugins to save in, and start-up (the older GittaV3HUD.ini is read once).
fn files FUN_1800117c0 Startup Shutdown
# The plugin interface calls it takes.
fn plugin-api EventInit RaceAddEntry RaceEvent RaceRemoveEntry RunInit
