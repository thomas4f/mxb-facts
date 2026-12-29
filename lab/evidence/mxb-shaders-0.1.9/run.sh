#!/usr/bin/env bash
# MXB Shaders 0.1.9 by snca (no licence found; closed source: commands on the release files). The folder holds
# 1798420067-mxb-shaders-0.1.9.zip, the download on its mxb-mods.com page (https://mxb-mods.com/mxb-shaders/, the file
# https://mxb-mods.com/wp-content/uploads/2026/12/1798420067-mxb-shaders-0.1.9.zip). Its two program files for the game,
# and its installer, are native 64-bit code (MSVC) without function names, so their own functions go by their address
# (FUN_1801269b0 in opengl32.dll); Ghidra 11.4.2 decompiles them (../DecompileAll.java; set GHIDRA to its
# support/analyzeHeadless; opengl32.dll takes some 15 minutes). Needs GNU binutils, file, unzip, curl, python3 and Java 21
# for Ghidra. For what changed since 0.1.6, the folder also holds 1798238681-mxb-shaders-0.1.6.zip, the download of that
# release. The card goes by its reading of 0.1.6's functions (../mxb-shaders-0.1.6/run.sh): the same ones were found again
# here, most of them with the same code at a new address. New here is the installer, whose functions go by their address
# too (FUN_140011c40).
. "$(dirname "$0")/../ev.sh"
GHIDRA="${GHIDRA:-analyzeHeadless}"; EV="$(cd "$OUT/.." && pwd)"; export GHIDRA EV
Z=1798420067-mxb-shaders-0.1.9.zip
(cd "$R" && rm -rf rel && mkdir rel && unzip -q -o "$Z" -d rel)
# What changed since 0.1.6: which files, the README, the settings and names in opengl32.dll's text, and its imports.
O=1798238681-mxb-shaders-0.1.6.zip; (cd "$R" && rm -rf old && mkdir old && unzip -q -o "$O" -d old)
ev since-0.1.6 "sha256sum $O; diff -rq old rel; echo '== README.txt'; diff --strip-trailing-cr old/README.txt rel/README.txt; echo '== documentation.md'; diff --strip-trailing-cr old/documentation.md rel/documentation.md; echo '== imports of opengl32.dll'; diff <(iat.py 'old/game folder/opengl32.dll' | cut -d' ' -f2- | sort) <(iat.py 'rel/game folder/opengl32.dll' | cut -d' ' -f2- | sort) && echo same; for e in s l; do echo \"== text of opengl32.dll (strings -e\$e)\"; diff <(strings -e\$e -n 8 'old/game folder/opengl32.dll' | grep ' \|\.\|_' | sort -u) <(strings -e\$e -n 8 'rel/game folder/opengl32.dll' | grep ' \|\.\|_' | sort -u) | cut -c1-200; done"
cd "$R/rel"; R="$R/rel"
# The program files are linked at the top of the folder, so the outputs are named after them.
ln -sf "game folder/opengl32.dll" opengl32.dll; ln -sf "game folder/plugins/mxbshaders.dlo" mxbshaders.dlo; ln -sf tools/packcheck.exe packcheck.exe
G=opengl32.dll; D=mxbshaders.dlo; K=packcheck.exe; S=mxb-shaders-0.1.9-setup.exe
ev files "sha256sum ../$Z; find . -type f | sort | xargs -d '\n' sha256sum"
ev file "file -L $G $D $K $S"
pe "$G"; pe "$D"; pe "$K"; pe "$S"
ev signature "for f in $G $D $K $S; do echo \"\$f\"; objdump -p \$f | grep -E 'file format|Time/Date|Security Directory'; done"
ev privileges "privileges.py ../$Z"
# Imports a program would need to listen, open other processes, write the registry, hook or send input for others.
ev imports-absent "for f in $G $D $K $S; do echo \"== \$f\"; { iat.py \$f; objdump -p \$f | grep 'DLL Name'; } | grep -iE 'ws2_32|wsock|wininet|urlmon|dnsapi|SendInput|keybd_event|mouse_event|SetWindowsHookEx|WriteProcessMemory|ReadProcessMemory|OpenProcess|CreateRemoteThread|RegSetValue|RegCreateKey|RegDeleteKey|RegOpenKey|AddVectoredExceptionHandler|OpenSCManager|CreateService'; done"
ev strings-urls "for f in $G $D $K $S; do echo \"== \$f\"; { strings -n 6 \$f; strings -el -n 6 \$f; } | grep -nE 'https?://|modrinth\\.com|snca|mxb-shaders/'; done"
# The installer: the files it holds (the same as the zip's, by SHA-256), and its texts and switches.
ev resources-setup "rsrc.py $S"
ev strings-setup "strings -n 5 $S | grep -nE '^--|before_mxbshaders|mxbnew|[Uu]ninstall|[Rr]eplace|[Ww]indows needs|opengl32|mxbshaders|shaderpacks|Steam|administrator|download|Recycle|gpbikes|kart' | cut -c1-240; strings -el -n 5 $S | grep -nE '^--|before_mxbshaders|mxbnew|runas|opengl32|mxbshaders|shaderpacks|Steam|gpbikes|kart' | cut -c1-240"
ev strings-modrinth "strings -n 6 $G | grep -nE '^modrinth|hash|sha1|algorithm|loaders|game_versions|checksum'"
ev strings-report "strings -n 4 $G | grep -nE -A46 '^mxb-shaders reports'"
ev strings-online "for f in $G $D; do echo \"== \$f\"; { strings -n 6 \$f; strings -el -n 6 \$f; } | grep -niE 'online|multiplayer|dedicated|servertype|guid|steam_api|cheat|anti'; done"
ev strings-files "strings -n 5 $G | grep -niE '\\.(pkz|edf|map|trh|cfg|ini|zip|txt|log|wav|tga|bin|part)' | cut -c1-200; strings -el -n 5 $G | grep -niE '\\.(pkz|edf|map|trh|cfg|ini|zip|txt|log|wav|tga|bin|part|exe|dll)|mxbcache|shaderpacks' | cut -c1-200"
# Third-party code and sounds: names in its text, and the resources it holds.
ev strings-thirdparty "for f in $G $S; do echo \"== \$f\"; strings -n 6 \$f | grep -iE 'imgui |stb_|proggy|copyright|glslang|spirv|zlib|minhook|by Tristan' | cut -c1-160 | sort | uniq -c; done; echo '== texts'; grep -niE 'licen[cs]e|credit|copyright|imgui|sound' README.txt documentation.md mods/shaderpacks/mxb_example/README.md | cut -c1-200; echo '(end of list)'"
ev resources "rsrc.py $G"
ev docs "tr -d '\\r' < README.txt"
ev free-camera "grep -n -A7 'the free camera\\.' documentation.md; grep -n -A14 '^### Other riders' documentation.md"
money "$G" "$D" "$K" "$S" README.txt documentation.md
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/wp-json/wp/v2/posts/202092 | python3 -I -c \"import html,json,re,sys;p=json.load(sys.stdin);print(p['link']);print('published',p['date_gmt'],'modified',p['modified_gmt']);print(html.unescape(p['title']['rendered']));print(html.unescape(re.sub(r'<[^>]+>','',p['content']['rendered'])).strip())\"; curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mxb-shaders/ | grep -oE 'https://[^\\\"<> ]+\\.zip' | sort -u"
# Decompiled with Ghidra: how many functions, then each function a card line reads, as Ghidra writes it.
dec() { ev "decompile.$1" "mkdir -p \$W/gp-$1; \"\$GHIDRA\" \$W/gp-$1 p -import \"\$PWD/$2\" -scriptPath \$EV -postScript DecompileAll.java \$W/$1.c -deleteProject > \$W/$1.log 2>&1; echo \"analyzeHeadless exit \$?\"; grep -c '^// ==== ' \$W/$1.c"; }
dec dll "game folder/opengl32.dll" & dec dlo "game folder/plugins/mxbshaders.dlo" & dec setup "$S" & wait
fn() { local n=$1 c=$2; shift 2; ev "dec.$n" "for f in $*; do awk -v n=\"\$f\" '/^\\/\\/ ==== /{p=(\$3==n)} p' \$W/$c.c; done"; }
# Which functions call each import that connects, starts programs, changes memory protection, reads keys, uses the clipboard,
# deletes or moves files, and the helpers named below.
ev callers "for i in WinHttpOpen WinHttpConnect WinHttpSendRequest ShellExecuteW CreateProcessW VirtualProtect SetUnhandledExceptionFilter GetAsyncKeyState GetForegroundWindow SetWindowLongPtrA SetWindowLongPtrW SetCursorPos GetClipboardData SetClipboardData DeleteFileW MoveFileExW RemoveDirectoryW OpenFileMappingA FUN_1800125a0 FUN_180010390 FUN_1802a4db0 FUN_1800fb760 FUN_180006d40 FUN_180023c00 FUN_180024dc0; do echo \"== \$i\"; awk -v i=\"\$i\" '/^\\/\\/ ==== /{f=\$3; next} f != i && match(\$0, \"(^|[^A-Za-z0-9_])\" i \"\\\\(\") {print f}' \$W/dll.c | sort | uniq -c; done"
# Start-up: the log, the crash log, and the swaps in the game's import table: gdi32!SwapBuffers, then every CreateFileA and
# fopen (FUN_180145610 and FUN_180146780 read the name of the file the game opens, for the track's name).
fn startup dll FUN_1801269b0 FUN_180145610
# The game's keyboard and mouse: DirectInput8Create in its import table, then the device's functions (GetDeviceState,
# GetDeviceData) in DirectInput's own table; and the game window's procedure, for typing in the settings window.
fn input-hooks dll FUN_180006bb0 FUN_180007b50 FUN_1800077c0 FUN_180007c40 FUN_180007fa0 FUN_1800069e0 FUN_180006d40
# The frame: keys and the free camera only while the window in front belongs to the game.
ev frame-focus "awk '/^\\/\\/ ==== /{p=(\$3==\"FUN_18012df00\")} p' \$W/dll.c | grep -nE -B2 -A22 'GetForegroundWindow'"
fn free-camera dll FUN_1800fb760
# Its connections: the Modrinth client, the list of hosts it accepts, the download with its SHA-512 check, and the reports.
fn modrinth dll FUN_1800125a0 FUN_180010390
fn download dll FUN_180010d30
fn report dll FUN_1802a4db0 FUN_1802a35c0 FUN_1802a5ec0
# The settings with their defaults (check_updates, downloads_accepted, the report switch).
ev defaults "awk '/^\\/\\/ ==== /{p=(\$3==\"FUN_1800e3310\")} p' \$W/dll.c | grep -nE '\"[a-z_]+\",'"
# The crash handler, and the list of programs loaded into the game that the log gets.
fn crash dll FUN_1800ef660 FUN_1800ef520 FUN_1800ef6a0
fn unpack dll FUN_1802b5660
fn telemetry-reader dll FUN_1801ed460
# The game plugin: the shared memory and what it puts there.
fn plugin dlo Startup EventInit RaceAddEntry RaceTrackPosition RaceSession FUN_180001000 Shutdown
# The installer: finding the games, putting the files in (another mod's opengl32.dll is renamed first), taking them out again,
# writing a file, the example pack, its switches, whether an opengl32.dll is its own, and when it asks for administrator rights.
fn setup-install setup FUN_140011c40 FUN_140015360 FUN_14000c7b0
fn setup-uninstall setup FUN_140012c60
fn setup-example-pack setup FUN_1400112a0
fn setup-find-games setup FUN_140009760
fn setup-switches setup FUN_1400169f0
fn setup-admin setup FUN_14000b530 FUN_14000b7b0
