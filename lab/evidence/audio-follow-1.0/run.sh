#!/usr/bin/env bash
# Audio Follow 1.0 (Aidyn), mxb-mods.com post 203682: 1798592837-mxb-audiofollow-setup.zip from
# https://mxb-mods.com/wp-content/uploads/2026/12/1798592837-mxb-audiofollow-setup.zip, which holds MXB-AudioFollow-Setup.exe.
# Setup carries five files as resources (101 to 105); 7-Zip can't list them by itself, so resources.py beside this script
# writes them out as AudioFollow.dlo, soft_oal.dll, COPYING.txt, openal-soft-1.25.2.tar.gz and follow.c, the names Setup gives them.
# Put these in the folder too: openal-soft-1.25.2-bin.zip (https://openal-soft.org/openal-binaries/openal-soft-1.25.2-bin.zip),
# openal-soft-1.25.2-tag.tar.gz (https://github.com/kcat/openal-soft/archive/refs/tags/1.25.2.tar.gz), and the MX Bikes demo's own
# soft_oal.dll as game-soft_oal.dll (lab/real-game downloads the demo). For the rebuild, Zig 0.13.0 as `zig13` on the PATH
# (pip install ziglang==0.13.0; its ziglang/zig).
. "$(dirname "$0")/../ev.sh"
PATH="$OUT:$PATH"
Z=1798592837-mxb-audiofollow-setup.zip
(cd "$R" && unzip -o -q "$Z" && ln -sf MXB-AudioFollow-Setup.exe setup && "$OUT/resources.py" setup . >/dev/null && ln -sf AudioFollow.dlo dlo)
ev files "sha256sum $Z MXB-AudioFollow-Setup.exe; unzip -l $Z; rsrc.py setup; sha256sum AudioFollow.dlo soft_oal.dll COPYING.txt openal-soft-1.25.2.tar.gz follow.c; file MXB-AudioFollow-Setup.exe AudioFollow.dlo soft_oal.dll COPYING.txt openal-soft-1.25.2.tar.gz follow.c"
pe setup
pe dlo
ev soft_oal.imports "objdump -p soft_oal.dll | grep 'DLL Name'"
ev signature "for f in setup dlo soft_oal.dll; do objdump -p \$f | grep -E 'file format|Security Directory'; done"
ev privileges "privileges.py $Z"
ev assets "assets.py $Z"
# The OpenAL Soft parts against the project's own 1.25.2 downloads: the 64-bit DLL, the licence and the source archive.
ev openal-official "unzip -o -q openal-soft-1.25.2-bin.zip -d \$W; cd \$W/openal-soft-1.25.2-bin && sha256sum bin/Win64/soft_oal.dll COPYING; cd - >/dev/null; sha256sum openal-soft-1.25.2-tag.tar.gz; cmp soft_oal.dll \$W/openal-soft-1.25.2-bin/bin/Win64/soft_oal.dll && cmp COPYING.txt \$W/openal-soft-1.25.2-bin/COPYING && cmp openal-soft-1.25.2.tar.gz openal-soft-1.25.2-tag.tar.gz && echo 'all three are the same, byte for byte'"
# The game's own soft_oal.dll and the one Setup puts in its place: the version each names.
ev game-soft_oal "for f in game-soft_oal.dll soft_oal.dll; do sha256sum \$f; strings -el \$f | grep -A1 ProductVersion; done"
# The plugin's source, as Setup leaves it in the AudioFollow folder, and the plugin built from it.
ev follow.c "cat -n follow.c"
ev rebuild "zig13 version; HOME=\$W zig13 cc -target x86_64-windows-gnu -shared -Os -s follow.c -o \$W/AudioFollow.dlo -lole32 -luser32; pe_cmp.py AudioFollow.dlo \$W/AudioFollow.dlo"
# Calls the plugin or Setup would need to go online, start programs, press keys, hook input, or read or write another process or
# the registry. The plugin's source names every call it makes; Setup has no source, so its imports count, and that it loads none by name.
ev imports-absent "for f in dlo setup; do echo \"== \$f\"; iat.py \$f | grep -iE 'ws2_32|wsock|wininet|winhttp|urlmon|CreateProcess|ShellExecute|WinExec|SendInput|keybd_event|mouse_event|SetWindowsHookEx|WriteProcessMemory|ReadProcessMemory|OpenProcess|CreateRemoteThread|Reg[A-Z][a-zA-Z]+(W|A)\$|LoadLibrary|GetProcAddress|UnhandledException'; done; echo '(end of list)'"
ev setup-texts "strings -el -n 5 setup | sed -n '/mxbikes.exe)/,/AudioFollow.log/p'"
# Setup's code: write or compare one packed file (4027cc), take the staged files away again, only those that still hold what Setup
# wrote (40295b), and the whole of its main function: pick the game, ask, check that mxbikes.exe isn't running, restore or install.
dis setup 4027cc 4029c5
dis setup 402a75 402ed9
ev mxb-mods "curl -sS -A 'mxb-facts-fetch/1.0' 'https://mxb-mods.com/wp-json/wp/v2/posts/203682?_fields=link,date,modified,title,content' | python3 -I -c 'import json,sys,re,html;d=json.load(sys.stdin);print(d[\"link\"],d[\"date\"],d[\"modified\"],d[\"title\"][\"rendered\"]);t=html.unescape(re.sub(\"<[^>]+>\",\"\\n\",d[\"content\"][\"rendered\"]));print(\"\\n\".join(l.strip() for l in t.splitlines() if l.strip()))'"
money setup dlo follow.c
