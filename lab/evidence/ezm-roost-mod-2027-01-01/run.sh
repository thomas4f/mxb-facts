#!/usr/bin/env bash
# EZM Roost Mod, beta, as offered on 1 Jan 2027 (no licence for the mod itself; its C++ source ships in the download). The folder holds
# "roost mod", the Google Drive folder its mxb-mods.com page links (https://mxb-mods.com/realistic-roost-mod/,
# https://drive.google.com/drive/folders/1RLZhF8fadxnRuIVPs5AZpPm5yH_e0y8X), with every file and subfolder in it.
# The plugin is native 64-bit code; Ghidra 11.4.2 decompiles it (../DecompileAll.java; set GHIDRA to its support/analyzeHeadless).
# The installer test needs PWSH, the unpacked PowerShell 7.4.6 for Linux (powershell-7.4.6-linux-x64.tar.gz from its GitHub release,
# SHA-256 6f6015203c47806c5cc444c19d8ed019695e610fbd948154264bf9ca8e157561).
. "$(dirname "$0")/../ev.sh"
GHIDRA="${GHIDRA:-analyzeHeadless}"; EV="$(cd "$OUT/.." && pwd)"; HERE="$OUT"; SANDBOX="$EV/../sandbox.sh"; export GHIDRA EV HERE SANDBOX PWSH
R="$R/roost mod"; P=pack/plugins/ezm_roost.dlo; export P
ev files "find . -type f | sort | xargs -d '\n' sha256sum"
ev file "find . -type f | sort | xargs -d '\n' file"
ev ezm_roost.dlo.objdump-p "objdump -p $P | awk '/^The Function Table|^PE File Base Relocations/{exit} 1'"
ev ezm_roost.dlo.iat "iat.py $P"
ev signature "objdump -p $P | grep -E 'file format|Time/Date|Security Directory'"
# Imports a program would need to connect, listen, start programs, write the registry or another process, hook input, send input
# or share memory.
ev imports-absent "{ iat.py $P; objdump -p $P | grep 'DLL Name'; } | grep -iE 'ws2_32|wsock|wininet|winhttp|urlmon|dnsapi|SendInput|keybd_event|SetWindowsHookEx|SetWindowLong|WriteProcessMemory|ReadProcessMemory|OpenProcess|CreateRemoteThread|CreateThread|CreateProcess|WinExec|ShellExecute|RegSetValue|RegCreateKey|RegDeleteKey|RegOpenKey|advapi32|CreateFileMapping|AddVectoredExceptionHandler|opengl32|DeleteFile|MoveFile'"
# The source that ships with it, and its docs and scripts.
ev source "cat -n src/ezm_roost.cpp"
ev docs "for f in README.md NOTICE.md pack/roost/settings.ini .install/manifest.txt; do echo \"==== \$f\"; tr -d '\\r' < \"\$f\"; done"
ev installer "for f in Setup.cmd Uninstall.cmd roost.ps1; do echo \"==== \$f\"; cat -n \"\$f\"; done"
ev installer-test "bash \$HERE/installer-test.sh . \$PWSH 2>&1 | sed 's|/tmp/tmp\\.[A-Za-z0-9]*|<run>|g'"
# Where the source reads each dirt setting: only to show or change it in the menu.
ev settings-use "grep -nE 'reach_m|lookahead_m|wheel_spread_m|use_track_material|splat_size|clear_rate|\"amount\"|dirt_color|chunk_count|chunk_size_m|launch_speed|stickiness|\"dust\"|g_rearMat' src/ezm_roost.cpp"
ev drag-search "grep -niE 'VK_RBUTTON|VK_LBUTTON|GetCursorPos|mouse|drag' src/ezm_roost.cpp"
ev focus-search "grep -nE 'GetForegroundWindow|GetFocus|GetActiveWindow|GetAsyncKeyState' src/ezm_roost.cpp"
# The plugin against the source: the source's texts in it, and its decompiled code.
ev literals "python3 -I \$HERE/literals.py src/ezm_roost.cpp $P"
ev decompile "mkdir -p \$W/gp; cp $P \$W/; \"\$GHIDRA\" \$W/gp p -import \$W/ezm_roost.dlo -scriptPath \$EV -postScript DecompileAll.java \$W/dec.c -deleteProject > \$W/ghidra.log 2>&1; echo \"analyzeHeadless exit \$?\"; grep -c '^// ==== ' \$W/dec.c"
ev dec.exports "for f in Startup Shutdown DrawInit Draw RunDeinit RunTelemetry GetModID GetModDataVersion GetInterfaceVersion; do awk -v n=\$f '/^\\/\\/ ==== /{p=(\$3==n)} p' \$W/dec.c; done"
ev callers "for i in GetAsyncKeyState GetTickCount CreateDirectoryA FindFirstFileA GetLocalTime GetModuleFileNameA GetModuleHandleExA VirtualProtect SetUnhandledExceptionFilter LoadLibraryExW GetProcAddress CreateFileW WriteFile; do echo \"== \$i\"; awk -v i=\"\$i\" '/^\\/\\/ ==== /{f=\$3\" @ \"\$5} \$0 ~ (\"(^|[^A-Za-z_])\" i \" *\\\\(\") && f!=l {print \"  \" f; l=f}' \$W/dec.c; done"
ev privileges "privileges.py $P Setup.cmd Uninstall.cmd roost.ps1"
ev assets "assets.py ."
ev fonts-same "sha256sum src/font/roost.fnt pack/plugins/ezm_roost_data/roost.fnt"
money "$P" README.md NOTICE.md roost.ps1 src/ezm_roost.cpp
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' 'https://mxb-mods.com/wp-json/wp/v2/posts?slug=realistic-roost-mod' | python3 -I -c \"import html,json,re,sys;p=json.load(sys.stdin)[0];print(p['link']);print('published',p['date_gmt'],'modified',p['modified_gmt']);print(html.unescape(p['title']['rendered']));print(html.unescape(re.sub(r'<[^>]+>','',p['content']['rendered'])).strip())\"; curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/realistic-roost-mod/ | grep -oE 'https://drive.google.com/[^\" ]+' | sort -u"
