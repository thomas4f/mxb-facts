#!/usr/bin/env bash
# MX Flex 0.1.7 by jcm.jay14 (no licence found; closed source: commands on the release files). The folder holds
# 1797651329-mx-flex-0.1.7.zip, the download on its mxb-mods.com page (https://mxb-mods.com/mx-flex/, the file
# https://mxb-mods.com/wp-content/uploads/2026/12/1797651329-mx-flex-0.1.7.zip). The plugin is native 64-bit code that keeps
# its function names in its symbol table; Ghidra 11.4.2 decompiles it (../DecompileAll.java; set GHIDRA to its
# support/analyzeHeadless). Needs GNU binutils, file, unzip, curl, python3 and Java 21 for Ghidra.
. "$(dirname "$0")/../ev.sh"
GHIDRA="${GHIDRA:-analyzeHeadless}"; EV="$(cd "$OUT/.." && pwd)"; export GHIDRA EV
Z=1797651329-mx-flex-0.1.7.zip
(cd "$R" && rm -rf x rel && mkdir x && unzip -q -o "$Z" -d x && cp -r "x/MX Flex 0.1.7" rel)
cd "$R/rel"; R="$R/rel"
# The plugin is linked at the top of the folder, so the outputs are named after it.
ln -sf plugins/MXFlex64.dlo MXFlex64.dlo
P=MXFlex64.dlo; export P
ev files "sha256sum ../$Z; unzip -l ../$Z; find . -type f | sort | xargs -d '\n' sha256sum"
ev file "find . -type f | sort | xargs -d '\n' file"
pe "$P"
ev signature "objdump -p $P | grep -E 'file format|Time/Date|Security Directory'"
# Its own function names (the symbol table keeps them), in address order.
ev symbols "objdump -t $P | awk '/\\(sec  1\\)/ && \$NF !~ /^\\./ {print \$NF}'"
# Imports a program would need to connect, listen, start programs, load other DLLs, write the registry or another
# process, hook input system-wide, send input or catch the game's crashes; and the DLL names in its text.
ev imports-absent "{ iat.py $P; objdump -p $P | grep 'DLL Name'; } | grep -iE 'ws2_32|wsock|wininet|winhttp|urlmon|dnsapi|LoadLibrary|SendInput|SetWindowsHookEx|WriteProcessMemory|ReadProcessMemory|OpenProcess|CreateRemoteThread|CreateProcess|WinExec|ShellExecute|RegSetValue|RegCreateKey|RegDeleteKey|RegOpenKey|advapi32|CreateFileMapping|AddVectoredExceptionHandler|SetUnhandledExceptionFilter'"
ev strings-dlls "strings -n 4 $P | grep -iE '\\.(dll|dlo|exe)\$'"
# Every web address, and any text about servers, online or multiplayer, in the plugin and its docs.
ev strings-urls "{ strings -n 6 $P; strings -el -n 6 $P; cat README.txt plugins/MXFlex.ini 'Install MX Flex.cmd'; } | grep -nE 'https?://|www\\.'"
ev strings-online "{ strings -n 6 $P; strings -el -n 6 $P; } | grep -niE 'online|server|multiplayer|offline|testing'"
# Which of its functions call each import that touches memory, files, keys or modules.
ev callers "for i in VirtualProtect VirtualQuery CreateFileA WriteFile ReadFile GetAsyncKeyState GetForegroundWindow GetModuleHandleA GetModuleHandleExA GetModuleFileNameA GetProcAddress wglGetProcAddress glVertexPointer glGetPointerv; do echo \"== \$i\"; objdump -d $P | awk -v i=\"<\$i>\" '/^[0-9a-f]+ <.*>:\$/{fn=\$2} index(\$0, \"call\") && index(\$0, i){print fn}' | sort | uniq -c; done"
# The files it names (all beside itself in plugins\\).
ev strings-files "strings -n 6 $P | grep -nE '^MXFlex[._A-Za-z0-9]*\$'"
# Third-party code: compiler and runtime names, licences and library names.
ev strings-thirdparty "strings -n 6 $P | grep -iE 'GCC: |mingw|clang|libgcc|winpthreads|copyright|licen[cs]e|zlib|stb_|imgui|miniz|lodepng' | sort | uniq -c; echo '(end of list)'"
# Its docs and installer, as shipped.
ev docs "for f in README.txt plugins/MXFlex.ini; do echo \"==== \$f\"; tr -d '\\r' < \"\$f\"; done"
ev installer "tr -d '\\r' < 'Install MX Flex.cmd'"
ev privileges "privileges.py ../$Z"
ev assets "assets.py ."
money "$P" README.txt plugins/MXFlex.ini "'Install MX Flex.cmd'"
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/wp-json/wp/v2/posts/201317 | python3 -I -c \"import html,json,re,sys;p=json.load(sys.stdin);print(p['link']);print('published',p['date_gmt'],'modified',p['modified_gmt']);print(html.unescape(p['title']['rendered']));print(html.unescape(re.sub(r'<[^>]+>','',p['content']['rendered'])).strip())\"; curl -sSL -A 'mxb-facts-fetch/1.0' 'https://mxb-mods.com/wp-json/wp/v2/media?parent=201317' | python3 -I -c \"import json,sys;[print(m['source_url']) for m in json.load(sys.stdin)]\""
# Decompiled with Ghidra: the list of functions, then each function a card line reads, as Ghidra writes it.
ev decompile "mkdir -p \$W/gp; \"\$GHIDRA\" \$W/gp p -import \$PWD/plugins/$P -scriptPath \$EV -postScript DecompileAll.java \$W/dec.c -deleteProject > \$W/ghidra.log 2>&1; echo \"analyzeHeadless exit \$?\"; grep -c '^// ==== ' \$W/dec.c; grep '^// ==== ' \$W/dec.c | cut -c9-"
fn() { local n=$1; shift; ev "dec.$n" "for f in $*; do awk -v n=\"\$f\" '/^\\/\\/ ==== /{p=(\$3==n)} p' \$W/dec.c; done"; }
# Start-up: the log, its settings, Graphics Overhaul only logged, then the hooks (install, scanGame).
fn startup Startup openLog
# The hooks: install looks up the real OpenGL and present functions; scanGame looks in mxbikes.exe only (its import table
# for opengl32.dll, gdi32.dll and gdi32full.dll, then its writable sections) for pointer slots that hold exactly one of
# those addresses (probeSlot); on the one game build it knows (time stamp 0x6a21e814, size 0x10c2000) it also tries two
# fixed slots, and it can find slots near code that loads a draw function's name; those go through hookNamed, which
# needs the slot to hold an address in the system's OpenGL or a known graphics driver (driverAddress).
fn hooks install scanGame probeSlot hookNamed.isra.0 driverAddress executableAddress
# The swap itself: addHook keeps the slot, the old and the new value; swapSlot writes with a compare-and-swap, so the
# slot changes only if it still holds the value it was checked for; Shutdown puts each slot back the same way.
fn swap addHook swapSlot Shutdown
dis "$P" 1800056d0 1800057a1
# The plugin interface: EventInit (bike ID hashed for its saved part file), RunInit, RunTelemetry, Draw.
fn plugin-api EventInit RunInit RunDeinit EventDeinit RunTelemetry Draw DrawInit
# Keys: read only with EnableHotkeys=1 and only while the window in front belongs to the game.
fn keys handleKeys
# Commands from MXFlex.command (read only) and the files it writes (writeLocal: the saved part, the gallery picture).
fn files readCommand.constprop.0 writeLocal loadPin applyAction
# The fender: prepareCopy reads the fender's vertices back from the game's buffer and writes the moved copy into memory of
# its own; beforeDraw uploads it into a buffer it made (scratch) and points that one draw at it; afterDraw points the game's
# buffer back. Every buffer call in beforeDraw and afterDraw, by line.
fn flex prepareCopy discardScratch
ev flex-buffers "awk '/^\\/\\/ ==== /{p=(\$3==\"beforeDraw.constprop.0\" || \$3==\"afterDraw\")} p' \$W/dec.c | grep -nE '^// ====|bindBuffer|bufferData|readBuffer|genBuffers|deleteBuffers|glVertexPointer|vertexAttribPointer|bindVertexBuffer|scratch'"
# The same in its instructions: in beforeDraw, each bufferData (the upload of moved vertices) follows a bindBuffer of its
# own buffer, scratch; the other bindBuffer calls put back the buffer the game had bound (read before, from glGetIntegerv).
ev flex-binds "objdump -d --no-show-raw-insn --disassemble=beforeDraw.constprop.0 $P | grep -E '<(bindBuffer|bufferData|scratch)>' | sed 's/^ *//'"
