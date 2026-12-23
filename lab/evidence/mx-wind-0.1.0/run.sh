#!/usr/bin/env bash
# MX Wind 0.1 by jcm.jay14 (no licence found; closed source: commands on the release files). The folder holds
# 1797976113-mx-wind-0.1.0.zip, the download on its mxb-mods.com page (https://mxb-mods.com/mx-wind/, the file
# https://mxb-mods.com/wp-content/uploads/2026/12/1797976113-mx-wind-0.1.0.zip). The plugin is native 64-bit code that keeps
# its function names in its symbol table; Ghidra 11.4.2 decompiles it (../DecompileAll.java; set GHIDRA to its
# support/analyzeHeadless). Needs GNU binutils, file, unzip, curl, python3 and Java 21 for Ghidra.
. "$(dirname "$0")/../ev.sh"
GHIDRA="${GHIDRA:-analyzeHeadless}"; EV="$(cd "$OUT/.." && pwd)"; export GHIDRA EV
Z=1797976113-mx-wind-0.1.0.zip
(cd "$R" && rm -rf x rel && mkdir x && unzip -q -o "$Z" -d x && cp -r "x/MX Wind 0.1 Customer" rel)
cd "$R/rel"; R="$R/rel"
# The plugin is linked at the top of the folder, so the outputs are named after it.
ln -sf plugins/MXWind64.dlo MXWind64.dlo
P=MXWind64.dlo; export P
ev files "sha256sum ../$Z; unzip -l ../$Z; find . -type f | sort | xargs -d '\n' sha256sum"
ev file "find . -type f | sort | xargs -d '\n' file"
pe "$P"
ev signature "objdump -p $P | grep -E 'file format|Time/Date|Security Directory'"
# Its own function names (the symbol table keeps them), in address order.
ev symbols "objdump -t $P | awk '/\\(sec  1\\)/ && \$NF !~ /^\\./ {print \$NF}'"
# Imports a program would need to connect, listen, start programs, load other DLLs, write the registry or another
# process, hook input system-wide, send input or catch the game's crashes; and the DLL names in its text.
ev imports-absent "{ iat.py $P; objdump -p $P | grep 'DLL Name'; } | grep -iE 'ws2_32|wsock|wininet|winhttp|urlmon|dnsapi|LoadLibrary|SendInput|keybd_event|SetWindowsHookEx|SetWindowLong|WriteProcessMemory|ReadProcessMemory|OpenProcess|CreateRemoteThread|CreateThread|CreateProcess|WinExec|ShellExecute|RegSetValue|RegCreateKey|RegDeleteKey|RegOpenKey|advapi32|CreateFileMapping|AddVectoredExceptionHandler|SetUnhandledExceptionFilter'"
ev strings-dlls "strings -n 4 $P | grep -iE '\\.(dll|dlo|exe)\$'"
# Every web address, and any text about servers, online or multiplayer, in the plugin and its docs.
ev strings-urls "{ strings -n 6 $P; strings -el -n 6 $P; cat README.txt TUTORIAL.txt CHANGELOG.txt plugins/MXWind.ini 'Install MX Wind.cmd'; } | grep -nE 'https?://|www\\.'"
ev strings-online "{ strings -n 6 $P; strings -el -n 6 $P; } | grep -niE 'online|server|multiplayer|offline|testing'"
# Which of its functions call each import that touches memory, files, keys or modules.
ev callers "for i in VirtualProtect VirtualQuery CreateFileA WriteFile GetPrivateProfileIntA WritePrivateProfileStringA GetTempPathA GetAsyncKeyState GetForegroundWindow GetCursorPos GetModuleHandleA GetModuleHandleExA GetModuleFileNameA GetProcAddress wglGetProcAddress glVertexPointer glGetPointerv; do echo \"== \$i\"; objdump -d $P | awk -v i=\"<\$i>\" '/^[0-9a-f]+ <.*>:\$/{fn=\$2} index(\$0, \"call\") && index(\$0, i){print fn}' | sort | uniq -c; done"
# The files it names (all beside itself in plugins\, or its log in the temporary folder).
ev strings-files "strings -n 6 $P | grep -nE '^MXWind[./_A-Za-z0-9]*\$'"
# Third-party code: compiler and runtime names, licences and library names.
ev strings-thirdparty "strings -n 6 $P | grep -iE 'GCC: |mingw|clang|libgcc|winpthreads|copyright|licen[cs]e|zlib|stb_|imgui|miniz|lodepng' | sort | uniq -c; echo '(end of list)'"
# Its docs and installer, as shipped.
ev docs "for f in README.txt TUTORIAL.txt CHANGELOG.txt plugins/MXWind.ini; do echo \"==== \$f\"; tr -d '\\r' < \"\$f\"; done"
ev installer "tr -d '\\r' < 'Install MX Wind.cmd'"
ev privileges "privileges.py ../$Z"
ev assets "assets.py ."
money "$P" README.txt TUTORIAL.txt CHANGELOG.txt plugins/MXWind.ini "'Install MX Wind.cmd'"
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' 'https://mxb-mods.com/wp-json/wp/v2/posts?slug=mx-wind' | python3 -I -c \"import html,json,re,sys;p=json.load(sys.stdin)[0];print(p['link']);print('published',p['date_gmt'],'modified',p['modified_gmt']);print(html.unescape(p['title']['rendered']));print(html.unescape(re.sub(r'<[^>]+>','',p['content']['rendered'])).strip())\"; curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mx-wind/ | grep -oE 'https://mxb-mods.com/wp-content/uploads/[^\" ]+\\.zip' | sort -u"
# Decompiled with Ghidra: the list of functions, then each function a card line reads, as Ghidra writes it.
ev decompile "mkdir -p \$W/gp; \"\$GHIDRA\" \$W/gp p -import \$PWD/plugins/$P -scriptPath \$EV -postScript DecompileAll.java \$W/dec.c -deleteProject > \$W/ghidra.log 2>&1; echo \"analyzeHeadless exit \$?\"; grep -c '^// ==== ' \$W/dec.c; grep '^// ==== ' \$W/dec.c | cut -c9-"
fn() { local n=$1; shift; ev "dec.$n" "for f in $*; do awk -v n=\"\$f\" '/^\\/\\/ ==== /{p=(\$3==n)} p' \$W/dec.c; done"; }
# Start-up: the log, its settings, Graphics Overhaul and MX Flex only logged, then the hooks (install, scanGame).
fn startup Startup openLog
# The hooks: install looks up the real OpenGL and present functions; scanGame looks in mxbikes.exe only (its import table
# for opengl32.dll, gdi32.dll and gdi32full.dll, then its readable sections without code) for slots that hold exactly one of
# those addresses (probeSlot); on the one game build it knows (time stamp 0x6b09c7ba, size 0x10fd000) it also tries two
# fixed slots, each only if it holds the real function's address, and it can find slots near code that loads a draw
# function's name; those go through hookNamed, which needs an address in the system's OpenGL or a known graphics driver
# (driverAddress). externalProc: a slot that points into another plugin (.dlo) is left alone.
fn hooks install scanGame probeSlot hookNamed driverAddress externalProc executableAddress peDataSlot
# The swap itself: addHook keeps the slot, the old and the new value; swapSlot writes with a compare-and-swap, so the
# slot changes only if it still holds the value it was checked for; Shutdown puts each slot back the same way.
fn swap addHook swapSlot Shutdown
# In its instructions: the compare-and-swap; and hookedDraw, which calls observe, then the real function unless observe
# returns 1 (a preview's hidden mesh), then points the game's buffer back if observe had moved it.
ev swap-asm "objdump -d --no-show-raw-insn --disassemble=swapSlot $P | grep -nE 'cmpxchg|VirtualProtect|peDataSlot'"
ev hooked-draw "objdump -d --no-show-raw-insn --disassemble=hookedDraw $P | sed -n '6,\$p'"
# The plugin interface: event and run callbacks, telemetry (the player's own bike), and Draw with the F6 menu.
fn plugin-api EventInit EventDeinit RunInit RunDeinit RunTelemetry sampleBike DrawInit Draw
# The clock behind it all: the capture 3 s into a run, the Ctrl+Shift keys (only with the game in front), stop on lost focus.
fn tick tick presentTick
# The nine keys Draw reads on each frame: F6 (75), Esc (1b), Up (26), Down (28), Left (25), Right (27), Enter (0d), Tab (09)
# and the left mouse button (01).
ev menu-keys "objdump -s --start-address=0x18001c010 --stop-address=0x18001c030 $P | tail -2"
# What each menu row does; Save writes six values into MXWind.ini.
fn menu uiAction uiAdjust
# Capture, preview (hides the picked mesh for 1.2 s) and the armed effect (startProof: only after a confirmed preview).
fn proof captureStart choosePreview.part.0 startProof cancelVisual matchesSelected
# Every place observe checks which of these is on: nothing is drawn differently while visualMode is 0.
ev observe-modes "awk '/^\\/\\/ ==== /{p=(\$3==\"observe\")} p' \$W/dec.c | grep -nE 'visualMode|return [012];|previewColorHits|redirectProof|capturing'"
# The moved clothing: readSpan reads the game's buffer into its own memory; redirectProof uploads the moved copy into a buffer
# it made (scratchVbo) and points that one draw at it; restoreDrawPointers points the game's buffer back.
fn cloth readSpan redirectProof restoreDrawPointers
