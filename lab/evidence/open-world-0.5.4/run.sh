#!/usr/bin/env bash
# Open World 0.5.4 by SpartanKid (no licence for the tool found; closed source: commands on the release files). The folder holds
# OpenWorld-0.5.4.zip, the Google Drive file its mxb-mods.com page (https://mxb-mods.com/open-world/) links. The plugin is
# native 64-bit code (Microsoft C++, with a voice codec in Rust); Ghidra 11.4.2 decompiles it (../DecompileAll.java; set
# GHIDRA to its support/analyzeHeadless). It has no function names, so each dec.* file names what its functions do and lists
# them by address. Needs GNU binutils, file, unzip, curl, python3 and Java 21 for Ghidra.
. "$(dirname "$0")/../ev.sh"
GHIDRA="${GHIDRA:-analyzeHeadless}"; EV="$(cd "$OUT/.." && pwd)"; export GHIDRA EV
Z=OpenWorld-0.5.4.zip
(cd "$R" && rm -rf rel && mkdir rel && unzip -q -o "$Z" -d rel)
cd "$R/rel"; R="$R/rel"
P=plugins/openworld64.dlo; export P
ev files "sha256sum ../$Z; unzip -l ../$Z; find . -type f | sort | xargs -d '\n' sha256sum"
ev file "find . -type f | sort | xargs -d '\n' file"
ln -sf "$P" openworld64.dlo; pe openworld64.dlo; rm openworld64.dlo
ev signature "objdump -p $P | grep -E 'file format|Time/Date|Security Directory'"
# Imports a program would need to start programs, write the registry or another process, hook input system-wide, send key
# presses, share memory, listen for connections (WS2_32 ordinals 1 accept, 2 bind, 13 listen) or use HTTP.
ev imports-absent "{ iat.py $P; objdump -p $P | grep 'DLL Name'; } | grep -iE 'wininet|winhttp|urlmon|SendInput|keybd_event|mouse_event|SetWindowsHookEx|WriteProcessMemory|ReadProcessMemory|OpenProcess|CreateRemoteThread|CreateProcess|WinExec|ShellExecute|RegSetValue|RegCreateKey|RegDeleteKey|RegOpenKey|advapi32|CreateFileMapping|OpenFileMapping|Clipboard'; objdump -p $P | sed -n '/WS2_32/,/^\$/p' | awk '\$2 ~ /^0*(1|2|d)\$/ && \$3 ~ /none/'"
ev imports-used "{ iat.py $P; objdump -p $P | grep 'DLL Name'; } | grep -iE 'DLL Name|VirtualProtect|VirtualQuery|SetWindowLong|GetAsyncKeyState|GetForegroundWindow|PostMessage|ClipCursor|CreateMutex|CoCreateInstance|MoveFile|DeleteFile|CreateFile|PrivateProfile|SetUnhandledExceptionFilter|GetAddrInfo|SetTimer'; objdump -p $P | sed -n '/WS2_32/,/^\$/p'"
ev strings-online "{ strings -n 5 $P; strings -el -n 5 $P; } | grep -nE 'https?://|fly\\.dev|joining|You left|newer version|server|microphone|Nothing is sent|no Open World' | cut -c1-240"
ev strings-files "{ strings -n 4 $P; strings -el -n 4 $P; } | grep -nE '\\.(ini|txt|pkz|edf|new|dll|dlo|exe)\\b|locked package' | cut -c1-200"
ev strings-game "{ strings -n 5 $P; strings -el -n 5 $P; } | grep -nE 'new to me|does not let me|travelling|glFrustum|glLoadMatrixf|glClear|glCullFace|DirectInput|dinput' | cut -c1-240"
ev strings-thirdparty "strings -n 6 $P | grep -iE 'opus|rustc|cargo|copyright|imgui|stb_|zlib|json' | sed -E 's/^.{200}.*/&/' | cut -c1-160 | sort | uniq -c | sort -rn | head -30"
ev docs "tr -d '\\r' < 'Read me.txt'; echo; echo '==== worlds.ini'; tr -d '\\r' < plugins/openworld/worlds.ini; echo; echo '==== licences.txt (its headings)'; tr -d '\\r' < plugins/openworld/licences.txt | grep -nE '^The plugin|^Copyright|^Opus|^Parts|^Permission|^Chakra|^This Font Software|^=='"
ev privileges "privileges.py ../$Z"
ev assets "assets.py ."
money "$P" "'Read me.txt'" plugins/openworld/worlds.ini
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/wp-json/wp/v2/posts/203538 | python3 -I -c \"import html,json,re,sys;p=json.load(sys.stdin);print(p['link']);print('published',p['date_gmt'],'modified',p['modified_gmt']);print(html.unescape(p['title']['rendered']));print(html.unescape(re.sub(r'<[^>]+>','',p['content']['rendered'])).strip());print(sorted(set(re.findall(r'href=.(https?://[^\\\"\\']+)',p['content']['rendered']))))\""
# Its web page, a live map anyone can open: its text, the list of worlds, and the lines of its scripts (read as text) that say
# what a join holds, what a rider's entry the server passes on holds, and that the page joins as a watcher.
ev site "S=https://open-world-96a36b40.fly.dev; for f in / /api/worlds /net.mjs /shared/protocol.mjs; do echo \"==== \$f\"; curl -sSL -A mxb-facts-fetch/1.0 \$S\$f | case \$f in /) grep -oE '<(title|h1|h2|p|li)[^>]*>[^<]+';; /api/*) cat;; *) grep -nE 'NOBODY_SEES|new WebSocket|str8\\(j\\.|const look|const readLook|MAX_CHAT';; esac; echo; done"
# Decompiled with Ghidra, then the functions the card lines read, by address.
# The decompile takes about a quarter of an hour: DEC=<file> reuses the dec.c an earlier run of this same command wrote.
export DEC="${DEC:-}"
ev decompile "if [ -n \"\$DEC\" ]; then cp \"\$DEC\" \$W/dec.c; echo 'dec.c of an earlier run of the command after else'; else mkdir -p \$W/gp; \"\$GHIDRA\" \$W/gp p -import \$PWD/$P -scriptPath \$EV -postScript DecompileAll.java \$W/dec.c -deleteProject > \$W/ghidra.log 2>&1; echo \"analyzeHeadless exit \$?\"; fi; grep -c '^// ==== ' \$W/dec.c; sha256sum < \$W/dec.c"
fn() { local n=$1; shift; ev "dec.$n" "for f in $*; do awk -v n=\"FUN_\$f\" '/^\\/\\/ ==== /{p=(\$3==n)} p' \$W/dec.c; done"; }
# Only in Testing: the EventInit code sets its flag when the event type (offset 0x288 of the game's struct) is 1.
fn event-init 1800c9480
# F6: join (starts the network thread, puts in the hooks) and leave.
fn join 1800e94d0
fn leave 1800ec380
# The network thread and its socket: WS2_32 ordinals 23 socket, 4 connect, 16 recv, 19 send, 3 closesocket.
fn network 18010b6d0 18011f420
# The game's OpenGL import entries (in, out again), its DirectInput device's functions, its window procedure (in, out), Shutdown.
fn hooks 1801356c0 1801359b0 180106610 180118820 180107d90 1800ca150
# Finding the game's own data: by build stamp or by searching its code, with cross-checks.
fn find 1800c3a00 18010caa0 1800f5970 18011ca00
# Writing it: the place you respawn, and the speed of the bike's bodies after a jump.
fn travel 180104460 1801040a0 1800e1f60
# join.ini: read, deleted, and the click on the game's To Track button that goes with it.
fn joinini 1800f5ce0 18011cfe0 1801039b0
# Files it writes: settings.ini (through settings.ini.new), known.ini, log.txt.
fn files 1801213a0 180107e50 1800fa6f0 1800f52e0
# What it reads: the game's mxbikes.ini and global.ini, the track packages, and the bike model built into it.
fn reads 18011bf90 1800f4e60 180105dc0
ev resources "objdump -p $P | grep -aA14 'The .rsrc Resource Directory section' | head -30; strings -n 4 $P | grep -n 'OWB1' | head -3"
# Keys (read with GetAsyncKeyState, dropped unless the game is in front) and the microphone.
fn keys 1800e9290 180103ca0 1801193e0 1800c0270
fn microphone 1800e2380 1800fb930
# Which of its functions call each import that touches memory protection, windows, keys, files or crashes.
ev callers "python3 -I - \$W/dec.c <<'PY'
import re,sys
t=re.split(r'(?m)^// ==== (\\S+) @ (\\S+)\\n',open(sys.argv[1]).read())
for i in 'VirtualProtect SetWindowLongPtrW GetAsyncKeyState GetKeyState GetForegroundWindow PostMessageW ClipCursor CreateMutexW CoCreateInstance MoveFileExW DeleteFileW CreateFileW WritePrivateProfileStringW LoadLibraryExW LoadLibraryW SetUnhandledExceptionFilter TerminateProcess GetAddrInfoExW'.split():
    print(i, *[t[n] for n in range(1,len(t),3) if i+'(' in t[n+2]])
PY"
