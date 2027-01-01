#!/usr/bin/env bash
# MXBTT 1.0.0 by DankMaps (closed source, no licence found: commands on the release files). mxbtt.com's terms forbid reverse
# engineering only of MXB A-Kit Studio (clause 6.3, which names MXB_AKit_Studio.dlo), and neither the installer nor the
# GitHub repository carries a licence, so the plugin was examined. The folder holds:
#   MXBTT_Plugin_Setup.exe  the installer from mxbtt.com's plugin download (https://mxbtt.com/api/download/plugin),
#   mxbtt.dlo + mxbtt_data/ the files it installs (SHA-256s in lab/results/mxbtt-1.0.0/install-uninstall-wine11/install-files.txt,
#                           because innoextract 1.9 can't read Inno Setup 6.7; the installer was run instead),
#   mxbtt-github.dlo        the older build committed in the GitHub repository at tag V1.0.0 (for the github-diff).
# The plugin is native 64-bit code (MinGW-w64) that keeps its function names: its headers, imports, exports and text were
# listed (objdump, strings), and it was decompiled with Ghidra 11.4.2 (../DecompileAll.java; set GHIDRA to its
# support/analyzeHeadless). The installer's setup header was read with ../innosetup.py (privileges, P10). Needs GNU binutils,
# file, python3, curl and Java 21 for Ghidra.
SCRIPTS="$(cd "$(dirname "$0")/.." && pwd)"; export SCRIPTS   # holds DecompileAll.java and ev.sh
. "$SCRIPTS/ev.sh"
SITE=mxbtt.dlo; GH=mxbtt-github.dlo; SETUP=MXBTT_Plugin_Setup.exe; export SITE GH

ev files "find . -type f | sort | xargs -d '\n' sha256sum"
ev file "find . -type f | sort | xargs -d '\n' file"
ev signature "for f in $SITE $GH $SETUP; do echo \"== \$f\"; objdump -p \$f | grep -E 'file format|Time/Date|Security Directory'; done"
pe "$SITE"

# Exports (the plugin API functions the game calls) and the DLLs it imports.
ev exports "objdump -p $SITE | awk '/\\[Ordinal\\/Name Pointer\\] Table/{p=1;next} /^\$/{p=0} p'"
ev plugin-imports "objdump -p $SITE | grep 'DLL Name'"
# Functions a program would need to listen, start programs, reach another process, write the registry system-wide, hook
# input, send input, delete/move files, or map shared memory: none is imported.
ev imports-absent "{ iat.py $SITE; objdump -p $SITE | grep 'DLL Name'; } | grep -iE 'ws2_32|wsock|bind\\(|listen|accept|SendInput|SetWindowsHookEx|WriteProcessMemory|ReadProcessMemory|CreateRemoteThread|CreateProcess|WinExec|RegSetValue|RegCreateKey|RegDeleteKey|DeleteFile|MoveFile|CreateFileMapping|MapViewOfFile|OpenProcess' || echo '(none imported)'"
# What it does import to go online, read the registry, read keys, and change memory protection.
ev imports-network "iat.py $SITE | grep -iE 'wininet|Internet|Http|ShellExecute|LoadLibrary|GetProcAddress|VirtualProtect|SetUnhandledExceptionFilter|GetAsyncKeyState|GetForegroundWindow|GetCursorPos|Reg(Open|Query|Close)'"

# Every web address, api route, and the text it builds its requests, dashboard and log from.
ev strings-net "{ strings -n 4 $SITE; } | grep -nE 'mxbtt\\.com|/api/|MXBTT/1\\.0|guid=|gameGuid|trainerBase64|riderName|topSpeedKmh|isActiveTrack|hasProPass|entryTier|Content-Type'"
ev strings-files "strings -n 4 $SITE | grep -nE '\\\\\\\\|\\.ini\$|\\.trn|\\.vdf|mxbtt_data|mxb_regionals_log|trainers|profiles'"
ev strings-ui "strings -n 4 $SITE | grep -nE 'Dashboard|COMPETITION|CASUAL|CHALLENGE|Pass Needed|Entry Required|SYNCED|Pro Board|Free Board|mxbtt\\.com|\\[F1\\]|\\[Esc\\]'"
money "$SITE"
ev strings-thirdparty "strings -n 6 $SITE | grep -iE 'GCC: |mingw|libgcc|libstdc|winpthreads|RobotoMono|Roboto|Apache|copyright|licen[cs]e' | sort | uniq -c | head -40; echo '(end of list)'"
ev strings-dlls "strings -n 4 $SITE | grep -iE '\\.(dll|dlo|exe)\$' | sort -u"

# The three online call sites (InternetConnect/HttpOpenRequest), each on its own WinINet thread: the event check, the lap
# upload, and the ghost upload. And the host it connects to (mxbtt.com:443).
ev net-callsites "for i in InternetOpenA InternetConnectA HttpOpenRequestA HttpSendRequestA; do echo \"== \$i\"; objdump -d $SITE | grep -B12 \"# 0x\$(iat.py $SITE | grep \"\$i\\\$\" | grep -oE '[0-9a-f]{9}' | head -1)\" | grep -E 'lea .*# 0x|call' | tail -4; done 2>/dev/null; echo; echo '== host'; strings -n 5 $SITE | grep -n 'mxbtt.com'"
# The Steam read at start-up: Steam's install path from the registry, then loginusers.vdf, keeping the first PersonaName.
ev steam "iat.py $SITE | grep -iE 'Reg(Open|Query|Close)'; strings -n 5 $SITE | grep -nE 'Software.Valve.Steam|SteamPath|loginusers\\.vdf|PersonaName|Program Files.*Steam'"
# Where it takes memory protection: only the C runtime's own .fptable section (VirtualProtect callers).
ev memory "echo '== VirtualProtect call sites (objdump -d)'; objdump -d $SITE | grep -B10 \"# 0x\$(iat.py $SITE | grep 'VirtualProtect\\$' | grep -oE '[0-9a-f]{9}' | head -1)\" | grep -E 'lea|fptable|call' | tail -6; echo '== SetUnhandledExceptionFilter argument'; objdump -d $SITE | grep -B3 \"# 0x\$(iat.py $SITE | grep 'SetUnhandledExceptionFilter\\$' | grep -oE '[0-9a-f]{9}' | head -1)\" | tail -4"

# The installer: Inno Setup 6.7, the rights it asks for (PrivilegesRequired lowest, P10), its licence/info pages (none).
ev installer "innosetup.py $SETUP"
# The Windows rights each .exe in the release asks for, read straight from the embedded manifest
# (innoextract 1.9 can't unpack Inno Setup 6.7, so the manifest is read from the PE itself).
ev privileges "for f in \$(find . -name '*.exe' | sort); do echo \"== \$f\"; python3 -I -c \"import re,sys;d=open(sys.argv[1],'rb').read();m=re.search(rb'requestedExecutionLevel[^>]*level=.(asInvoker|highestAvailable|requireAdministrator)',d);print('requestedExecutionLevel:',m.group(1).decode() if m else 'none')\" \$f; done"
ev assets "assets.py ."
ev file-installer "file $SETUP"

# Decompiled with Ghidra: the list of its own (named) functions, then each function a card line reads.
ev decompile "mkdir -p \$W/gp; \"\$GHIDRA\" \$W/gp p -import \$PWD/$SITE -scriptPath \$SCRIPTS -postScript DecompileAll.java \$W/dec.c -deleteProject > \$W/ghidra.log 2>&1; echo \"analyzeHeadless exit \$?\"; grep -c '^// ==== ' \$W/dec.c; grep '^// ==== ' \$W/dec.c | cut -c9- | grep -E '^(Startup|RunInit|RunLap|RunTelemetry|EventInit|DrawInit|Draw|Shutdown|GetInterfaceVersion|GetModID|GetModDataVersion) '"
fn() { local n=$1; shift; ev "dec.$n" "for f in $*; do awk -v n=\"\$f\" '/^\\/\\/ ==== /{p=(\$3==n)} p' \$W/dec.c; done"; }
# Start-up: reads DocumentsPath, then Steam (FUN_18000f760 reads the registry + loginusers.vdf), then profile.ini.
fn startup Startup
# At each track load (EventInit, RunInit), the event handshake FUN_18000a4a0 reads the server's answer
# (isActiveTrack, hasEntered, hasProPass, tier); the request itself is FUN_18000b940.
fn event-handshake EventInit RunInit
fn events-check FUN_18000b940 FUN_18000a4a0
# RunLap gates on an "official" (challenge) track: the lap's class/track and the "Entry Required (mxbtt.com)" /
# "UNKNOWN_GUID" texts; RunTelemetry keeps the top speed.
fn runlap RunLap RunTelemetry
# The ghost scan FUN_1800089d0 (profile's \trainers, *.trn) and the ghost upload FUN_180011420 (/api/ghost, PATCH).
fn ghost FUN_1800089d0 FUN_180011420
# Steam read and profile.ini read.
fn steam FUN_18000f760
fn profile FUN_18000c430
# Draw: reads F1 (0x70), Esc (0x1b) and the left mouse button (0x01), only while the game window is in front
# (GetActiveWindow / GetForegroundWindow / FindWindow "MX Bikes"), then the cursor for its buttons.
fn draw Draw

# The two builds differ only in text (the installer build drops the F2/auto-hide, renames boards, reworks the dashboard):
# the strings that differ, leaving single-character noise out.
ev github-diff "diff <(strings -n 5 $GH | sort -u) <(strings -n 5 $SITE | sort -u) | grep -vE '^[<>] .{0,7}\$' | head -200"
ev versions "echo 'installer build (mxbtt.com), plugin:'; objdump -p $SITE | grep -i 'Time/Date'; sha256sum $SITE; echo 'GitHub build (tag V1.0.0):'; objdump -p $GH | grep -i 'Time/Date'; sha256sum $GH"

# The public site and its terms: the A-Kit Studio anti-RE clause (6.3), the money model, the leaderboards, and the mods page.
ev terms-6.3 "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxbtt.com/terms | sed -E 's/<[^>]+>/ /g' | tr -s ' ' | grep -oE 'Reverse engineering[^.]*MXB_AKit_Studio\\.dlo[^.]*\\.|\\\$1\\.00[^.]*\\.|Pro License[^.]*\\.' | head"
ev leaderboards "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxbtt.com/leaderboards | grep -oE 'Sign in with Steam|1-Month Pro License|OMNIUM|Wins|Best lap|Tracks Completed' | sort | uniq -c"
# The site now advertises Season 2 as free to enter (prizes = MXB A-Kit Studio Pro licences), while mxbtt.com/terms
# (terms-6.3.txt) still lists the older \$1.00 weekly entry fee and the plugin still carries its Pro-board machinery.
ev site-season "for u in '' /rules; do echo \"== mxbtt.com\$u\"; curl -sSL -A 'mxb-facts-fetch/1.0' https://mxbtt.com\$u | sed -E 's/<[^>]+>/ /g' | tr -s ' \\n' ' \\n' | grep -oiE 'No entry fees[^.\\\"]{0,40}|100% Free Competition[^.\\\"]{0,40}|No Purse [^.\\\"]{0,30}|SEASON 2 OPENS[^.\\\"]{0,40}|Pro License[^.\\\"]{0,30}' | sort -u; done"
# The mxb-mods.com post that the older analysis cited is gone: its WordPress record answers 401 (not public) and the page
# itself answers 404. MXBTT is now published only on mxbtt.com and on GitHub. (registry/mxb-mods.json records gone=2026-12-29.)
ev mxb-mods "echo '== wp-json post 189853'; curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/wp-json/wp/v2/posts/189853 | head -c 200; echo; echo '== page'; curl -sSL -o /dev/null -w 'http=%{http_code}\\n' -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mxbtt-com-the-weekly-time-trial-prize-money-racing-platform/"
# The GitHub release is still downloadable (HTTP 200, byte size and SHA-256 of the file it returns) and the tag V1.0.0 is
# still live (the session's GitHub API scope doesn't cover this repository, so the file and tag are read directly).
ev github-repo "mkdir -p \$W; echo '== release asset mxbtt.dlo'; curl -sSL -A 'mxb-facts-fetch/1.0' -o \$W/gh.dlo -w 'http=%{http_code} size=%{size_download}\\n' https://github.com/DankMaps/MXBTT.com-Releases/releases/download/V1.0.0/mxbtt.dlo; sha256sum \$W/gh.dlo | sed 's#\$W/##'; echo '== tag V1.0.0'; git ls-remote --tags https://github.com/DankMaps/MXBTT.com-Releases.git 2>&1 | grep -iE 'v1\\.0\\.0'"
