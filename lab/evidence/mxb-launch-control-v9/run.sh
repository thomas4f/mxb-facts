#!/usr/bin/env bash
# MXB Launch Control, the build its mxb-mods.com page offers as "v9" (its two C source files are in the zip; no licence).
# The folder holds 1798516539-mxb-launch-v9.zip, the download of
# https://mxb-mods.com/launch-control-traction-control-26-kx450/ (from
# https://mxb-mods.com/wp-content/uploads/2026/12/1798516539-mxb-launch-v9.zip). This script unpacks it there.
# ZIG is Zig 0.17.1's program, from the Python package ziglang 0.17.1 (pip download ziglang==0.17.1, unpacked). The rig needs
# the plugin test host set up (lab/plugin-test-host/setup.sh).
. "$(dirname "$0")/../ev.sh"
export ZIG="${ZIG:?set ZIG to the zig program of ziglang 0.17.1}" RIG="$OUT/rig.sh"
Z=1798516539-mxb-launch-v9.zip
(cd "$R" && rm -rf x && mkdir x && unzip -q -o "$Z" -d x)
R="$R/x/MXB_Launch"
ev files "sha256sum ../../$Z; unzip -l ../../$Z; find . -type f | sort | xargs -d '\n' sha256sum"
ev file "find . -type f | sort | xargs -d '\n' file"
ev docs "for f in README.txt mxb_launch.ini; do echo \"==== \$f\"; tr -d '\r' < \$f; done"
pe mxb_launch.dlo
pe mxb_launch.dli
ev signature "for f in mxb_launch.dlo mxb_launch.dli; do objdump -p \$f | grep -E 'file format|Security Directory'; done"
# The rebuild: the zip's own source with Zig 0.17.1 at -O2 gives the release's two program files, but for the build ID.
ev rebuild "\$ZIG version; sha256sum \$ZIG; mkdir \$W/b && cp lc_*.[ch] \$W/b && cd \$W/b && \$ZIG cc -target x86_64-windows-gnu -shared -O2 -o mxb_launch.dlo lc_output.c -luser32 && \$ZIG cc -target x86_64-windows-gnu -shared -O2 -o mxb_launch.dli lc_input.c -lxinput1_4 -luser32 && for f in dlo dli; do pecmp.py \$OLDPWD/mxb_launch.\$f mxb_launch.\$f; done"
# The source, by part: the controller plugin's throttle and buttons; the game plugin's launch control and traction control;
# what clears them; the settings file; the log; the shared memory; the keys.
ev source-controller "grep -n '' lc_input.c | sed -n '/GetControllerData(int/,\$p'"
ev source-telemetry "grep -n '' lc_output.c | sed -n '/static void off/,/^[0-9]*:}\$/p'"
ev source-settings "grep -n '' lc_output.c | sed -n '/static void load/,/static void put/p'; grep -nE 'put\(|savedSoft|savedTc' lc_output.c"
ev source-log "grep -n '' lc_input.c | sed -n '/static void logit/,/^[0-9]*:}\$/p'; grep -n 'logit(' lc_input.c"
ev source-shared "cat lc_common.h"
ev source-keys "grep -nE 'GetAsyncKeyState|GetForegroundWindow|tap\(' lc_input.c lc_output.c"
# Online or offline: the game tells a plugin about the event, its server's name and its type through EventInit (PiBoSo's header).
# mxb_launch.dlo has no such function, and nothing in the source or the files' text names a server or online play.
ev online "echo '== the functions the game can call in mxb_launch.dlo'; objdump -p mxb_launch.dlo | sed -n '/Ordinal\/Name Pointer/,/^\$/p'; echo '== PiBoSo'\''s header: what EventInit hands a plugin'; curl -sS -A mxb-facts-fetch/1.0 https://raw.githubusercontent.com/LeadingTrendTechnologies/HoleshotHUD/3ffdbf366023c19e1741178e39b5704a91728819/src/vendor/piboso/mxb_api.h | tr -d '\r' | grep -nE 'EventInit|m_szServerName|m_iServerType|SPluginsBikeEvent_t;'; echo '== online, offline, server, network or multiplayer in the source and the program files'; grep -niE 'online|offline|server|network|multiplayer|EventInit|RaceEvent' lc_*.[ch]; strings -n 5 mxb_launch.dlo mxb_launch.dli | grep -iE 'online|offline|server|multiplayer'; echo '(end of list)'"
ev imports-absent "{ iat.py mxb_launch.dlo; iat.py mxb_launch.dli; objdump -p mxb_launch.dlo mxb_launch.dli | grep 'DLL Name'; } | grep -iE 'ws2_32|wsock|wininet|winhttp|urlmon|SendInput|keybd_event|SetWindowsHookEx|WriteProcessMemory|ReadProcessMemory|OpenProcess|CreateProcess|ShellExecute|Reg[A-Z][a-z]+(Key|Value)|advapi32|DeleteFile|MoveFile|CopyFile|AddVectoredExceptionHandler|SetUnhandledExceptionFilter|LoadLibrary|GetProcAddress'"
# VirtualProtect is imported by the MinGW runtime Zig links in (it fixes up its own image at load); the source never names it.
ev source-absent "grep -nE 'VirtualProtect|VirtualQuery|LoadLibrary|GetProcAddress|socket|http|Reg[A-Z]|SendInput|CreateFileA|DeleteFile|fopen|CreateProcess|#include' lc_*.[ch]"
# The release's own plugins with a pretend controller and bike data (rig.c, pad.c): what throttle the game gets.
ev rig "\$RIG ."
money mxb_launch.dlo mxb_launch.dli README.txt lc_common.h lc_input.c lc_output.c
ev privileges "privileges.py mxb_launch.dlo mxb_launch.dli"
ev assets "assets.py ."
export RES="$OUT/../../results/mxb-launch-control-v9"
ev runs "cd \"\$RES\" && for r in baseline ride tc2-probe; do echo \"== \$r: steps\"; grep -E 'to-track|key-|ride' \"\$r/host.log\"; done; for r in ride tc2-probe; do echo \"== files \$r added, against the baseline\"; diff <(sed -E 's/textures\/[0-9a-z]{8}\$/textures\/<id>/' baseline/files.diff | sort -u) <(sed -E 's/textures\/[0-9a-z]{8}\$/textures\/<id>/' \$r/files.diff | sort -u) | grep '^[<>]'; done; echo '== network: remote addresses'; for r in baseline ride tc2-probe; do echo \"-- \$r\"; grep -oE 'inet_addr\(\"[0-9.]+\"\)|inet_pton\([^)]*\)|No internet.*' \$r/network.txt | sort | uniq -c; done; echo '== loaded'; grep -iE 'mxb_launch|xinput' ride/loaded.txt"
ev mxb-mods "curl -sS -A 'mxb-facts-fetch/1.0' 'https://mxb-mods.com/wp-json/wp/v2/posts/203453?_fields=link,date,modified,title,content' | python3 -I -c 'import json,sys,re,html;d=json.load(sys.stdin);print(d[\"link\"],d[\"date\"],d[\"modified\"],d[\"title\"][\"rendered\"]);t=html.unescape(re.sub(\"<[^>]+>\",\"\n\",d[\"content\"][\"rendered\"]));print(\"\n\".join(l.strip() for l in t.splitlines() if l.strip()))'; curl -sS -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/launch-control-traction-control-26-kx450/ | grep -oE 'https?://[^\" ]+\.zip' | sort -u"
