#!/usr/bin/env bash
# MXB Leaderboard 0.8.1 by Vinke Swedish (no licence found; closed source: commands on the release files). The folder holds
# 1798817550-mxb-leaderboard-0.8.1.zip, the download its mxb-mods.com page (https://mxb-mods.com/mxb-leaderboard/) offers.
# The zip holds MXB-Leaderboard-Setup.exe (a native 64-bit GUI installer, MinGW-w64) and README.txt. The installer carries
# the plugin and its two font files as PE resources (type 10); pefile writes each resource out so its hash matches the
# "Files checked" table, and the plugin itself (mxbleaderboard.dlo) is the one the game loads from plugins\. The plugin is
# native 64-bit code (MinGW-w64) that keeps its function names; Ghidra 11.4.2 decompiles it (../DecompileAll.java; set
# GHIDRA to its support/analyzeHeadless). Needs GNU binutils, file, unzip, curl, python3 (with pefile) and Java 21 for Ghidra.
# Get and verify the download, then unpack it, before running this script with the folder that holds the files:
#   curl -sSL -A 'mxb-facts-fetch/1.0' -o 1798817550-mxb-leaderboard-0.8.1.zip \
#     "$(curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mxb-leaderboard/ | grep -oE 'https?://[^"]+1798817550-mxb-leaderboard-0.8.1.zip' | head -1)"
#   sha256sum 1798817550-mxb-leaderboard-0.8.1.zip   # expect e42df64521bcadd4cdd91cf721c53305bca1221377d9f4dcf11b9de250097a9c
. "$(dirname "$0")/../ev.sh"
GHIDRA="${GHIDRA:-analyzeHeadless}"; EV="$(cd "$OUT/.." && pwd)"; export GHIDRA EV
Z=1798817550-mxb-leaderboard-0.8.1.zip
(cd "$R" && rm -rf rel && mkdir rel && unzip -q -o "$Z" -d rel)
# Write the plugin and fonts out of the installer's resources (type 10): res_10_10 = the plugin, res_10_13/res_10_14 = fonts.
(cd "$R/rel" && python3 -I - MXB-Leaderboard-Setup.exe <<'PY'
import sys,pefile
pe=pefile.PE(sys.argv[1])
for e in pe.DIRECTORY_ENTRY_RESOURCE.entries:
    for n in e.directory.entries:
        for l in n.directory.entries:
            d=pe.get_data(l.data.struct.OffsetToData,l.data.struct.Size)
            open('res_%s_%s'%(e.struct.Id,n.struct.Id),'wb').write(d)
PY
cp rel/res_10_10 rel/mxbleaderboard.dlo 2>/dev/null || true)
cd "$R/rel"; R="$R/rel"
P=mxbleaderboard.dlo; I=MXB-Leaderboard-Setup.exe; export P I
# The files a player downloads, what they unpack to, and what the installer carries as resources.
ev files "sha256sum ../$Z; unzip -l ../$Z; sha256sum $I README.txt; echo '== installer resources (plugin, fonts)'; sha256sum res_10_10 res_10_13 res_10_14"
ev file "file $I README.txt res_10_10 res_10_13 res_10_14"
pe "$P"
pe "$I"
ev signature "objdump -p $I $P | grep -E 'file format|Time/Date|Security Directory'"
# Imports a program would need to listen, start programs, write the registry or another process, hook input system-wide,
# send input or catch the game's crashes (the plugin; callers.txt names the function behind each one it has).
ev imports-absent "echo '(functions using these imports in the plugin, listed in callers.txt)'"
ev plugin-imports "{ iat.py $P; objdump -p $P | grep 'DLL Name'; }"
ev installer-imports "{ iat.py $I; objdump -p $I | grep 'DLL Name'; }"
# The plugin's web addresses and the text it builds its requests from: the server, the endpoints, the identity headers it
# sends (x-token = the random install id, x-name = the rider name) and the user-agent.
ev strings-online "{ strings -n 3 $P; strings -el -n 6 $P; } | grep -nE '/api/(near|laps|ghost|version)|^track=|^&(cat|rider)=|server\\.txt|mxb-leaderboard\\.workers\\.dev|MXBLeaderboard/|x-token: |x-name: '"
ev strings-files "strings -n 4 $P | grep -nE 'mxbleaderboard|\\.fnt|Chakra Petch|__numpunct|__timepunct|__moneypunct'"
ev strings-thirdparty "{ strings -n 6 $P; strings -n 6 res_10_13 res_10_14; } | grep -iE 'GCC: |mingw|winpthreads|Chakra Petch|Copyright|SIL OPEN FONT|OFL|licensed under|generated from' | sort | uniq -c"
money "$P"
ev docs "echo '== README'; tr -d '\\r' < README.txt; echo; echo '== data files the plugin writes (from the ride), in Documents\\\\PiBoSo\\\\MX Bikes\\\\mxbleaderboard\\\\'; echo 'id.txt (64-char random id), log.txt, panel.txt'"
ev privileges "privileges.py ../$Z"
# Fonts the installer bundles into its own window (not installed into the game), credited.
ev assets "assets.py $I"
# Installer strings: the endpoint it checks, how it finds the game (Steam registry, libraryfolders.vdf, default paths), the
# files it writes into plugins\, its /install and /remove command line, and that it re-launches elevated (runas) only when it
# cannot write (manifest is asInvoker, see privileges.txt).
ev installer "strings -n 5 $I | grep -nE '/api/version|mxbikes\\.exe|steam://|workers\\.dev|\\\\plugins|libraryfolders\\.vdf|steamapps|Program Files|/install|/remove|runas|MX Bikes (was not found|is open)|Choose the MX Bikes|no mxbikes'"
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/wp-json/wp/v2/posts/204376 | python3 -I -c \"import html,json,re,sys;p=json.load(sys.stdin);print(p['link'],'(post',p['id'],'published',p['date_gmt'][:10]+')');print(sorted(set(re.findall(r'href=.(https?://[^\\\"\\' ]+\\.zip)',p['content']['rendered']))))\""
# Its leaderboard site, the server the plugin names: the title and what it shows, and the version endpoint.
ev site "echo '== https://www.mxb-leaderboard.workers.dev/ (title + what it shows)'; curl -sSL -A 'mxb-facts-fetch/1.0' https://www.mxb-leaderboard.workers.dev/ | grep -oiE '<title>[^<]*</title>|ghost|leaderboard|record|best lap' | sort -u; echo '== /api/version'; curl -sSL -A 'mxb-facts-fetch/1.0' -w ' [HTTP %{http_code}]\\n' https://www.mxb-leaderboard.workers.dev/api/version"
# Decompiled with Ghidra: the list of its own functions.
ev decompile "mkdir -p \$W/gp; \"\$GHIDRA\" \$W/gp p -import \$PWD/$P -scriptPath \$EV -postScript DecompileAll.java \$W/dec.c -deleteProject > \$W/ghidra.log 2>&1; echo \"analyzeHeadless exit \$?\"; grep -c '^// ==== ' \$W/dec.c; grep '^// ==== ' \$W/dec.c | cut -c9- | grep -vE '^(FUN_|_|std|~|operator|string|wstring|basic|what|find|rfind|compare|append|assign|insert|replace|erase|reserve|resize|swap|at |end |begin|back|front|data|size|length|copy|c_str|empty|substr|rend|rbegin|cend|cbegin|crend|crbegin|capacity|max_size|shrink|get_allocator|push_back|pop_back|clear|[a-z_]+_error|bad_|domain|length_error|out_of_range|invalid|overflow|underflow|range_error|logic_error|runtime_error)'"
# Which functions reach each import that touches files, input, the browser, the network, random or module handles: read from
# the decompiled code so the names are the plugin's own.
ev callers "for i in GetAsyncKeyState GetForegroundWindow WinHttpOpen WinHttpSendRequest CreateFileW DeleteFileW BCryptGenRandom RegGetValueW VirtualProtect GetModuleHandleW CreateDirectoryW ShellExecute; do echo -n \"== \$i: \"; awk -v i=\"\$i\" '/^\\/\\/ ==== /{split(substr(\$0,9),h,\" @ \");n=h[1]} index(\$0,i\"(\"){print n}' \$W/dec.c | sort -u | paste -sd, - | sed 's/^$/(not called)/'; done"
