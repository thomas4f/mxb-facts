#!/usr/bin/env bash
# MX Shift+ 0.0.7 by jcm.jay14 (its README: MXB New Wave; no licence found; closed source: commands on the release files).
# The folder holds 1797934247-mx-shift-0.0.7.zip, the download on its mxb-mods.com page (https://mxb-mods.com/mx-shift/, the
# file https://mxb-mods.com/wp-content/uploads/2026/12/1797934247-mx-shift-0.0.7.zip). The plugin is native 64-bit code
# (MinGW-w64) that keeps its function names in its symbol table; Ghidra 11.4.2 decompiles it (../DecompileAll.java; set GHIDRA
# to its support/analyzeHeadless). Needs GNU binutils, file, unzip, curl, python3 and Java 21 for Ghidra.
. "$(dirname "$0")/../ev.sh"
GHIDRA="${GHIDRA:-analyzeHeadless}"; EV="$(cd "$OUT/.." && pwd)"; export GHIDRA EV
Z=1797934247-mx-shift-0.0.7.zip
(cd "$R" && rm -rf x rel && mkdir x && unzip -q -o "$Z" -d x && cp -r "x/MX Shift+ 0.0.7 Customer" rel)
cd "$R/rel"; R="$R/rel"
ln -sf plugins/MXShiftPlus64.dlo MXShiftPlus64.dlo
P=MXShiftPlus64.dlo; export P
ev files "sha256sum ../$Z; unzip -l ../$Z; find . -type f | sort | xargs -d '\n' sha256sum"
ev file "find . -type f | sort | xargs -d '\n' file"
pe "$P"
ev signature "objdump -p $P | grep -E 'file format|Time/Date|Security Directory'"
# The plugin's own functions (after Dear ImGui's and before the compiler's runtime), in address order.
ev symbols "objdump -t $P | awk '/\\(sec  1\\)/ {print \$(NF-1), \$NF}' | sort -u | awk '\$1 >= \"0x0000000000078990\" && \$1 < \"0x00000000000804d0\" && \$2 !~ /^\\./'"
# Imports a program would need to connect, listen, write the registry or another process, change memory protection, hook
# input system-wide, send input or catch the game's crashes; and the DLL names in its text.
ev imports-absent "{ iat.py $P; objdump -p $P | grep 'DLL Name'; } | grep -iE 'ws2_32|wsock|wininet|winhttp|urlmon|dnsapi|SendInput|keybd_event|SetWindowsHookEx|SetWindowLong|WriteProcessMemory|ReadProcessMemory|CreateRemoteThread|CreateProcess|WinExec|RegSetValue|RegCreateKey|RegDeleteKey|RegOpenKey|advapi32|CreateFileMapping'"
ev strings-dlls "strings -n 4 $P | grep -iE '\\.(dll|dlo|exe)\$' | sort -u"
ev strings-urls "{ strings -n 6 $P; strings -el -n 6 $P; cat README.txt plugins/MXShiftPlus.ini *.cmd; } | grep -nE 'https?://|www\\.' | sort -u -t: -k2"
ev strings-online "{ strings -n 6 $P; strings -el -n 6 $P; } | grep -niE 'online|server|multiplayer|offline|testing'"
ev strings-thirdparty "strings -n 6 $P | grep -iE 'GCC: |mingw|clang|copyright|licen[cs]e|zlib|stb_|imgui.*[0-9]\\.[0-9]|Liberation|miniz|lodepng' | sort | uniq -c | sort -rn | cut -c1-200 | head -40; echo '(end of list)'"
ev docs "for f in README.txt plugins/MXShiftPlus.ini; do echo \"==== \$f\"; tr -d '\\r' < \"\$f\"; done"
ev installer "for f in *.cmd; do echo \"==== \$f\"; tr -d '\\r' < \"\$f\"; done"
ev licences "head -12 Licenses/*.txt | tr -d '\\r'"
ev privileges "privileges.py ../$Z"
ev assets "assets.py ."
money "$P" README.txt plugins/MXShiftPlus.ini Install-MXShiftPlus.cmd
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/wp-json/wp/v2/posts/201842 | python3 -I -c \"import html,json,re,sys;p=json.load(sys.stdin);print(p['link']);print('published',p['date_gmt'],'modified',p['modified_gmt']);print(html.unescape(p['title']['rendered']));print(html.unescape(re.sub(r'<[^>]+>','',p['content']['rendered'])).strip())\"; curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mx-shift/ | grep -oE 'https://mxb-mods.com/wp-content/uploads/[^\" ]+\\.zip' | sort -u"
# Decompiled with Ghidra: how many functions, then each function a card line reads, as Ghidra writes it.
ev decompile "mkdir -p \$W/gp; \"\$GHIDRA\" \$W/gp p -import \$PWD/plugins/$P -scriptPath \$EV -postScript DecompileAll.java \$W/dec.c -deleteProject > \$W/ghidra.log 2>&1; echo \"analyzeHeadless exit \$?\"; grep -c '^// ==== ' \$W/dec.c"
# Its own functions lie from 2bbfd9990 on; Dear ImGui has functions of the same names (Draw, Shutdown) before that.
fn() { local n=$1; shift; ev "dec.$n" "for f in $*; do awk -v n=\"\$f\" '/^\\/\\/ ==== /{p=(\$3==n && \$5>=\"2bbfd9990\")} p' \$W/dec.c; done"; }
# Which functions call each import that loads a DLL, opens files or devices, reads keys, starts a program or a thread, or
# touches another process or thread (the last four: Dear ImGui's link opener and the winpthreads runtime).
ev callers "for i in LoadLibraryA CreateFileA _wfopen WriteFile WritePrivateProfileStringA GetTempPathA CreateThread GetAsyncKeyState GetForegroundWindow VirtualProtect ShellExecuteW TextLinkOpenURL OpenProcess SuspendThread SetThreadContext SetUnhandledExceptionFilter AddVectoredExceptionHandler; do echo \"== \$i\"; awk -v i=\"\$i\" '/^\\/\\/ ==== /{f=\$3; next} f != i && match(\$0, \"(^|[^A-Za-z0-9_])\" i \"\\\\(\") {print f}' \$W/dec.c | sort | uniq -c; done"
# Start-up: its two logs, its settings, then XInput and hid.dll from the system folder.
fn startup Startup EventInit Shutdown
fn files output writeSetting MXMenuSave
# The controller: the DualSense (Sony, 054C:0CE6 or 0DF2) opened by its HID path, and the vibration report written to it.
fn dualsense dsCandidate dsOpen.constprop.0 dsWrite
fn worker hWorker hBaseSafe hSafe hQueue scanControllers
# The plugin interface: RunTelemetry reads the bike's data and its test keys, only while the game's window is in front.
fn telemetry RunTelemetry
# The F3 menu, drawn with Dear ImGui inside the game's own Draw call.
fn menu Draw DrawInit MXMenuDraw
