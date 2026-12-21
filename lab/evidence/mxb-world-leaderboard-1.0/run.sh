#!/usr/bin/env bash
# MXB World Leaderboard v1.0 by Shane (no licence found; closed source: commands on the release files). The folder holds
# mxb_leaderboard.zip, the download its mxb-mods.com page (https://mxb-mods.com/world-leaderboard/) links on mediafire.com
# (https://www.mediafire.com/file/3nib0ix6kfu5to4/mxb_leaderboard.zip/file). The plugin is native 64-bit code (MinGW-w64)
# that keeps its function names in its symbol table; Ghidra 11.4.2 decompiles it (../DecompileAll.java; set GHIDRA to its
# support/analyzeHeadless). Needs GNU binutils, file, unzip, curl, python3 and Java 21 for Ghidra.
# The zip also holds mxb_leaderboard\log.txt, a log from someone's play sessions that names other riders: its hash is listed,
# and only the lines without names are quoted (log-shipped.txt).
. "$(dirname "$0")/../ev.sh"
GHIDRA="${GHIDRA:-analyzeHeadless}"; EV="$(cd "$OUT/.." && pwd)"; export GHIDRA EV
Z=mxb_leaderboard.zip
(cd "$R" && rm -rf rel && mkdir rel && unzip -q -o "$Z" -d rel)
cd "$R/rel"; R="$R/rel"
P=mxb_leaderboard.dlo; export P
ev files "sha256sum ../$Z; unzip -l ../$Z; find . -type f | sort | xargs -d '\n' sha256sum"
ev file "find . -type f | sort | xargs -d '\n' file"
pe "$P"
ev signature "objdump -p $P | grep -E 'file format|Time/Date|Security Directory'"
# Imports a program would need to listen, start programs, write the registry or another process, hook input system-wide,
# send input or catch the game's crashes; and the DLL names in its text.
ev imports-absent "{ iat.py $P; objdump -p $P | grep 'DLL Name'; } | grep -iE 'ws2_32|wsock|wininet|urlmon|dnsapi|bind|listen|accept|SendInput|SetWindowsHookEx|WriteProcessMemory|ReadProcessMemory|CreateRemoteThread|CreateProcess|WinExec|RegSetValue|RegCreateKey|RegDeleteKey|RegOpenKey|advapi32|CreateFileMapping|SetUnhandledExceptionFilter'"
ev imports-network "{ iat.py $P; objdump -p $P | grep 'DLL Name'; } | grep -iE 'winhttp|ShellExecute|LoadLibrary|OpenProcess|VirtualProtect|AddVectoredExceptionHandler|GetAsyncKeyState|GetForegroundWindow'"
ev strings-dlls "strings -n 4 $P | grep -iE '\\.(dll|dlo|exe)\$'"
# Every web address, and the text the plugin builds its requests and its log from.
ev strings-online "{ strings -n 3 $P; strings -el -n 6 $P; } | grep -nE 'https?://|/report|/players|\\?player=|^\\{\"|^,\"|^&track|reporter|MXB-Leaderboard|Content-Type|HTTP %s|Reporting race|Event: rider|Opened leaderboard|Race %d|started\\. Server'"
ev strings-files "strings -n 4 $P | grep -nE '\\\\\\\\|\\.ini\$|\\.txt\$|\\.fnt\$|mxb_leaderboard'"
ev strings-thirdparty "strings -n 6 $P | grep -iE 'GCC: |mingw|clang|libgcc|libstdc|winpthreads|copyright|licen[cs]e|zlib|json|stb_|imgui' | sort | uniq -c | head -40; echo '(end of list)'"
ev docs "tr -d '\\r' < mxb_leaderboard/config.ini; echo; echo '==== FONTS-OFL.txt (first lines)'; tr -d '\\r' < mxb_leaderboard/FONTS-OFL.txt | head -12"
ev log-shipped "grep -cE '.' mxb_leaderboard/log.txt; grep -vE \"rider '|winner \" mxb_leaderboard/log.txt | sed -E 's/\\{\"raceId\":\"[0-9a-f]+-/{\"raceId\":\"<id>-/' | sort -k2 | uniq -c -f1 | sort -rn | head -12"
ev privileges "privileges.py ../$Z"
ev assets "assets.py ."
money "$P" mxb_leaderboard/config.ini
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/wp-json/wp/v2/posts/201595 | python3 -I -c \"import html,json,re,sys;p=json.load(sys.stdin);print(p['link']);print('published',p['date_gmt'],'modified',p['modified_gmt']);print(html.unescape(p['title']['rendered']));print(html.unescape(re.sub(r'<[^>]+>','',p['content']['rendered'])).strip());print(sorted(set(re.findall(r'href=.(https?://[^\\\"\\']+)',p['content']['rendered']))))\""
# Its leaderboard site, the server config.ini names: what the page fetches and shows, and how many riders its list holds
# (names are not copied here).
ev site "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-leaderboard.shane-mxb.workers.dev/ | grep -oE '<title>[^<]*</title>|fetch\\([^)]{0,60}|Top 1,000|[Ww]ins|[Bb]est lap' | sort | uniq -c; curl -sSL -A 'mxb-facts-fetch/1.0' 'https://mxb-leaderboard.shane-mxb.workers.dev/top?limit=1000' | python3 -I -c \"import json,sys;d=json.load(sys.stdin);print('keys',sorted(d));print('riders listed',len(d.get('riders',[])))\""
# Decompiled with Ghidra: the list of its own functions, then each function a card line reads, as Ghidra writes it.
ev decompile "mkdir -p \$W/gp; \"\$GHIDRA\" \$W/gp p -import \$PWD/$P -scriptPath \$EV -postScript DecompileAll.java \$W/dec.c -deleteProject > \$W/ghidra.log 2>&1; echo \"analyzeHeadless exit \$?\"; grep -c '^// ==== ' \$W/dec.c; grep '^// ==== ' \$W/dec.c | cut -c9- | grep -vE '^(FUN_|_|std|~|operator|string|wstring|basic|what|find|rfind|compare|append|assign|insert|replace|erase|reserve|resize|swap|at |end |begin|back|front|data|size|length|copy|c_str|empty|substr|rend|rbegin|cend|cbegin|crend|crbegin|capacity|max_size|shrink|get_allocator|push_back|pop_back|clear|[a-z_]+_error|bad_|domain|length_error|out_of_range|invalid|overflow|underflow|range_error|logic_error|runtime_error)'"
fn() { local n=$1; shift; ev "dec.$n" "for f in $*; do awk -v n=\"\$f\" '/^\\/\\/ ==== /{p=(\$3==n)} p' \$W/dec.c; done"; }
# Start-up: its folder beside the plugin, config.ini (server, panel, keys), the log, the worker thread.
fn startup Startup Log
# The plugin calls: your name and the server's name (EventInit), riders (RaceAddEntry), track and race state
# (RaceEvent, RaceSession, OnSessionState).
fn plugin-api EventInit RaceEvent RaceAddEntry RaceSession RaceSessionState OnSessionState
# What it sends: race results (RaceClassification), every rider's lap times (RaceLap, FlushLaps), the riders' names for
# the panel (QueueStatsFetch), all through one queue (Enqueue, WorkerLoop) to WinHTTP (HttpRequest).
fn report RaceClassification
fn laps RaceLap FlushLaps
fn stats QueueStatsFetch
fn http Enqueue WorkerLoop HttpRequest
# Keys and the browser: Draw reads its keys only while the game's window is in front; OpenLeaderboard opens the site.
fn keys Draw OpenLeaderboard
fn shutdown Shutdown
# Which functions call each import that touches other processes, modules, memory protection, crashes, keys, the browser
# or files: the runtime's own (winpthreads, pseudo-relocation) and the plugin's.
ev callers "for i in OpenProcess LoadLibraryW GetProcAddress VirtualProtect AddVectoredExceptionHandler GetAsyncKeyState GetForegroundWindow ShellExecuteW WinHttpSendRequest WinHttpOpen CreateDirectoryA GetPrivateProfileStringA fopen; do echo \"== \$i\"; objdump -d $P | awk -v i=\"<\$i>\" '/^[0-9a-f]+ <.*>:\$/{fn=\$2} index(\$0, \"call\") && (index(\$0, i) || index(\$0, \"<__imp_\" substr(i, 2))){print fn}' | sort | uniq -c; done"
