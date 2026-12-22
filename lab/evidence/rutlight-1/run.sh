#!/usr/bin/env bash
# RutLight V1 by Czib (no licence for the tool found; closed source: commands on the release files). The folder holds
# 1797920974-rutlight-v1.zip, the download on its two mxb-mods.com pages (https://mxb-mods.com/rutlightv1-0/ and
# https://mxb-mods.com/rutlightv1-0-2/, the file https://mxb-mods.com/wp-content/uploads/2026/12/1797920974-rutlight-v1.zip).
# The plugin is native 64-bit code (MSVC) without function names, so its own functions go by their address; Ghidra 11.4.2
# decompiles it (../DecompileAll.java; set GHIDRA to its support/analyzeHeadless). The shaders it ships are plain text.
# Needs GNU binutils, file, unzip, curl, python3 and Java 21 for Ghidra.
. "$(dirname "$0")/../ev.sh"
GHIDRA="${GHIDRA:-analyzeHeadless}"; EV="$(cd "$OUT/.." && pwd)"; export GHIDRA EV
Z=1797920974-rutlight-v1.zip
(cd "$R" && rm -rf x rel && mkdir x && unzip -q -o "$Z" -d x && cp -r "x/RutLight v1" rel)
cd "$R/rel"; R="$R/rel"
ln -sf files/my_graphics_mod.dlo my_graphics_mod.dlo
P=my_graphics_mod.dlo; export P
ev files "sha256sum ../$Z; unzip -l ../$Z; find . -type f | sort | xargs -d '\n' sha256sum"
ev file "find . -type f ! -name '*.glsl' | sort | xargs -d '\n' file"
pe "$P"
ev signature "objdump -p $P | grep -E 'file format|Time/Date|Security Directory'"
# Imports a program would need to connect, listen, start programs, write the registry or another process, or send input.
ev imports-absent "{ iat.py $P; objdump -p $P | grep 'DLL Name'; } | grep -iE 'ws2_32|wsock|wininet|winhttp|urlmon|dnsapi|SendInput|keybd_event|SetWindowsHookEx|SetWindowLong|WriteProcessMemory|ReadProcessMemory|OpenProcess|CreateRemoteThread|CreateProcess|WinExec|ShellExecute|RegSetValue|RegCreateKey|RegDeleteKey|RegOpenKey|advapi32|CreateFileMapping|AddVectoredExceptionHandler|DeleteFile'"
ev strings-dlls "{ strings -n 4 $P; strings -el -n 4 $P; } | grep -iE '\\.(dll|dlo|exe)\$' | sort -u"
ev strings-urls "{ strings -n 6 $P; strings -el -n 6 $P; cat *.txt *.bat files/*.txt; } | grep -nE 'https?://|www\\.'"
ev strings-online "{ strings -n 6 $P; strings -el -n 6 $P; } | grep -niE 'online|server|multiplayer|offline|testing'"
ev strings-log "strings -n 8 $P | grep -E 'MinHook|hook|Override|override|dump|Effects|Shader|Pictures|frames per second'"
ev strings-files "{ strings -n 4 $P; strings -el -n 4 $P; } | grep -E '\\\\\\\\|\\.(bmp|log|ini|glsl)|^(dump|override|post)\$'"
ev strings-thirdparty "strings -n 6 $P | grep -iE 'GCC: |mingw|clang|copyright|licen[cs]e|zlib|stb_|imgui|MH_|miniz|lodepng' | sort | uniq -c; echo '(end of list)'"
ev docs "for f in 'READ ME FIRST.txt' files/my_mod/settings.ini 'files/MinHook license.txt'; do echo \"==== \$f\"; tr -d '\\r' < \"\$f\"; done"
ev installer "for f in INSTALL.bat UNINSTALL.bat; do echo \"==== \$f\"; tr -d '\\r' < \"\$f\"; done"
# The shaders it ships: how many replace one of the game's (named by the game's shader's hash) and what each of those opens with.
ev shaders "ls files/my_mod/override | wc -l; ls files/my_mod/post; grep -c '' files/my_mod/override/*.glsl; grep -l -- '--- my_graphics_mod' files/my_mod/override/*.glsl | wc -l; grep -liE 'include|image2D|buffer ' files/my_mod/override/*.glsl; echo '(end of list)'"
ev privileges "privileges.py ../$Z"
ev assets "assets.py ."
money "$P" "'READ ME FIRST.txt'" INSTALL.bat UNINSTALL.bat
ev mxb-mods "for i in 201807 201809; do curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/wp-json/wp/v2/posts/\$i | python3 -I -c \"import html,json,re,sys;p=json.load(sys.stdin);print(p.get('link'), p.get('message',''));print('published',p.get('date_gmt'),'modified',p.get('modified_gmt'));c=p.get('content',{}).get('rendered','');print(html.unescape(re.sub(r'<[^>]+>','',c)).strip())\"; done; for u in rutlightv1-0 rutlightv1-0-2; do echo \"== \$u\"; curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/\$u/ | grep -oE 'https://mxb-mods.com/wp-content/uploads/[^\" ]+\\.zip|This is a ReShade preset[^<]*' | sort -u; done"
# Decompiled with Ghidra: how many functions, then each function a card line reads, as Ghidra writes it.
ev decompile "mkdir -p \$W/gp; \"\$GHIDRA\" \$W/gp p -import \$PWD/files/$P -scriptPath \$EV -postScript DecompileAll.java \$W/dec.c -deleteProject > \$W/ghidra.log 2>&1; echo \"analyzeHeadless exit \$?\"; grep -c '^// ==== ' \$W/dec.c; grep '^// ==== [A-Z][a-z]' \$W/dec.c | cut -c9-"
fn() { local n=$1; shift; ev "dec.$n" "for f in $*; do awk -v n=\"\$f\" '/^\\/\\/ ==== /{p=(\$3==n)} p' \$W/dec.c; done"; }
# Which functions call MinHook's MH_CreateHook (FUN_18001a040), and each import that changes memory, threads, files or keys.
ev callers "for i in FUN_18001a040 FUN_180010600 VirtualProtect SuspendThread SetThreadContext ResumeThread CreateFileW CreateDirectoryW GetAsyncKeyState GetForegroundWindow SetUnhandledExceptionFilter LoadLibraryW LoadLibraryExW; do echo \"== \$i\"; awk -v i=\"\$i\" '/^\\/\\/ ==== /{f=\$3; next} f != i && match(\$0, \"(^|[^A-Za-z0-9_])\" i \"\\\\(\") {print f}' \$W/dec.c | sort | uniq -c; done"
# Start-up and Shutdown: its folders and log (FUN_1800108e0), then the first two hooks, wglMakeCurrent and wglSwapBuffers.
fn startup Startup FUN_180008590 Shutdown FUN_180007dd0
fn files FUN_1800108e0 FUN_180010600 FUN_180012250
# The names of the OpenGL functions it hooks.
ev hooks "awk '/^\\/\\/ ==== /{p=(\$3==\"FUN_18000e160\" || \$3==\"FUN_180015350\")} p' \$W/dec.c | grep -oE '\"(gl|wgl)[A-Za-z0-9]+\"|FUN_18001a040' | sort -u; strings -n 5 $P | grep -xE '(gl|wgl)[A-Z][A-Za-z0-9]+' | sort -u | wc -l"
# How MinHook puts a hook in: a jump written over the start of the function (FUN_180019b10).
fn minhook FUN_180019b10 FUN_18001a040
# Each frame: the F8 key (only while the game's window is in front), the settings file read again.
ev frame "awk '/^\\/\\/ ==== /{p=(\$3==\"FUN_180014aa0\")} p' \$W/dec.c | grep -nE -A14 'GetAsyncKeyState'"
