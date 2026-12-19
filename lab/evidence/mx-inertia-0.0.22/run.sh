#!/usr/bin/env bash
# MX Inertia 0.0.22 (closed source: commands on the release files only).
# The folder holds 1796768479-mx-inertia.zip, the download of https://mxb-mods.com/mx-inertia-2/ (from
# https://mxb-mods.com/wp-content/uploads/2026/12/1796768479-mx-inertia.zip). This script unpacks it into the same folder.
# The plugin has no function names, so code is cut from the disassembly by address (dis).
. "$(dirname "$0")/../ev.sh"
(cd "$R" && unzip -o -q 1796768479-mx-inertia.zip)
P=MXInertia.dlo
ev files "sha256sum 1796768479-mx-inertia.zip; unzip -Z1 1796768479-mx-inertia.zip | LC_ALL=C sort | xargs -d '\n' sha256sum"
ev file "unzip -l 1796768479-mx-inertia.zip; unzip -Z1 1796768479-mx-inertia.zip | LC_ALL=C sort | xargs -d '\n' file"
pe $P
# Code signing: the Security (certificate) directory.
ev signature "objdump -p $P | grep -E 'file format|Security Directory'"
# Every web address in the plugin and the text files.
ev strings-urls "for f in $P README.txt CREDITS.txt AUDIO-CREDITS.txt Install-MXInertia.ps1 Install-MXInertia.cmd; do echo \"== \$f\"; { strings -n 6 \$f; strings -el -n 6 \$f; } | grep -nE 'https?://|www\\.'; done"
# Imports a program would need to connect, listen, start programs, write the registry, open files, read or write another
# process, hook input system-wide, send input or catch every crash: none of them is there.
ev imports-absent "{ iat.py $P; objdump -p $P | grep 'DLL Name'; } | grep -iE 'ws2_32|wsock|wininet|winhttp|urlmon|dnsapi|SendInput|keybd_event|SetWindowsHookEx|WriteProcessMemory|ReadProcessMemory|OpenProcess|CreateRemoteThread|CreateProcess|WinExec|ShellExecute|RegSetValue|RegCreateKey|RegOpenKey|advapi32|CreateFile|DeleteFile|MoveFile|CopyFile|AddVectoredExceptionHandler|SetUnhandledExceptionFilter|CreateFileMapping|LoadLibrary'"
# Text about servers, online or files.
ev strings-online "{ strings -n 5 $P; strings -el -n 5 $P; } | grep -niE 'online|server|multiplayer|offline|\\.log|\\.csv|\\.txt'"
# The settings file: Startup builds <the save folder the game hands it>\\MXInertia.ini from constants (the bytes of
# 'MXInerti' and 'a.ini' in the movabs/movl/movw lines).
dis $P 180001630 180001660
# The settings it reads, with their defaults (GetPrivateProfileIntA(section, key, default, file); Startup loads its address
# into rbx at 0x18000166a):
# DynamicFov=1 and HeadInertia=1 (on), MotionBlur=0 (off).
ev ini-defaults "inicalls.py $P 180001170 180001bf0 rbx"
# The hooks. Startup calls the routine at 0x180001c00 (the call at 0x180001bc4), and Draw calls it again until it has
# succeeded (0x180008481). It takes the game's own module (GetModuleHandleA(NULL)), walks its import table, and for its
# imports from opengl32.dll and kernel32.dll (the names at 0x1802c2eee and 0x1802c2efb) passes each slot to 0x18000e010.
dis $P 180001bb0 180001bd0
dis $P 180008467 180008490
dis $P 180001c00 180001e5d
dis $P 180001e6e 180002000
ev hook-names "python3 -I -c \"
d=open('$P','rb').read()
for va in (0x1802c2eee,0x1802c2efb,0x1802c2bf9,0x1802c2bf6,0x1802c3130,0x1802c3049,0x1802c303b,0x1802c2a76,0x1802c2ea2,0x1802c2e39,0x1802c2ae3,0x1802c2faf,0x1802c2b4c):
    o=va-0x180013000+0x11e00; print(hex(va), d[o:o+40].split(b'\\\\0')[0].decode())
\""
# 0x18000e010 matches the slot's function name (glMatrixMode, glLoadMatrixf, glMultMatrixf, ...) and jumps to 0x18000eb77,
# which records the slot and swaps it for its own function only when the slot still holds the real function's address
# (cmp %rsi,%rbx at 0x18000ec03; a different address is recorded as status 3 and left alone).
dis $P 18000ed52 18000eda0
dis $P 18000eb77 18000ec40
# Shutdown (export at 0x180005b70) puts every swapped slot back: VirtualProtect, then lock cmpxchg of the original address,
# only where the slot still holds its own.
dis $P 180005cff 180005dad
# Keys: Draw reads F10 (0x79) and the left and right mouse buttons with GetAsyncKeyState, and acts on them only when the
# window in front belongs to the game's process (GetForegroundWindow, GetWindowThreadProcessId, GetCurrentProcessId; bpl
# set when it doesn't, tested at 0x180008842).
dis $P 180008790 180008850
ev keys-callsites "objdump -d $P | grep -nE '# 0x1802c3640|# 0x1802c3658|# 0x1802c3660|# 0x1802c35f0'"
# Third-party code and its credits: the toolchain markers, the credit files.
ev strings-thirdparty "strings -n 6 $P | grep -iE 'GCC: |mingw|zig|clang|rustc|copyright|licen[cs]e|stb_|imgui|miniz|dr_wav|miniaudio' | sort | uniq -c; echo '== credits'; cat CREDITS.txt; grep -nE '^(NPC|Young|Breathing|Inhale|Resting|Creative|https)' AUDIO-CREDITS.txt; head -8 FONT-NOTICES.txt"
money $P README.txt CREDITS.txt
# The installer: how it starts PowerShell, what it reads to find the game, what it writes and where it puts backups.
ev installer "cat Install-MXInertia.cmd; grep -nE 'HKCU|HKLM|libraryfolders|Read-Host|Copy-Item|Remove-Item|Replace\\(|Move\\(|CreateDirectory|MXInertia-backups|gamefx64|Get-FileHash|expected =|Invoke-WebRequest|Start-Process|RunAs|Verb' Install-MXInertia.ps1"
# P10: each program's manifest, the service and driver calls, and anything that asks for administrator rights.
ev privileges "privileges.py 1796768479-mx-inertia.zip"
# C4: the fonts, images, sounds and models the release ships and what credits them.
ev assets "assets.py 1796768479-mx-inertia.zip"
# The real-game runs (lab/results/mx-inertia-0.0.22/): the bare demo and the ride.
export RES="$OUT/../../results/mx-inertia-0.0.22"
ev runs "cd \"\$RES\" && for r in baseline ride; do echo \"== \$r: steps\"; grep -E 'to-track|key-|ride|exit' \"\$r/host.log\"; done; echo '== files the ride added, against the baseline'; diff <(sed -E 's/textures\/[0-9a-z]{8}$/textures\/<id>/' baseline/files.diff | sort -u) <(sed -E 's/textures\/[0-9a-z]{8}$/textures\/<id>/' ride/files.diff | sort -u) | grep '^[<>]'; echo '== network'; for r in baseline ride; do echo \"-- \$r\"; cat \"\$r/network.txt\"; done; echo '== the plugin loaded'; grep -i inertia ride/loaded.txt | head -3"
# Its mxb-mods.com page: the post's text and the files its download buttons offer.
ev mxb-mods "curl -sS -A 'mxb-facts-fetch/1.0' 'https://mxb-mods.com/wp-json/wp/v2/posts/200022?_fields=link,date,modified,title,content' | python3 -I -c 'import json,sys,re,html;d=json.load(sys.stdin);print(d[\"link\"],d[\"date\"],d[\"modified\"],d[\"title\"][\"rendered\"]);t=html.unescape(re.sub(\"<[^>]+>\",\"\\n\",d[\"content\"][\"rendered\"]));print(\"\\n\".join(l.strip() for l in t.splitlines() if l.strip()))'; curl -sS -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mx-inertia-2/ | grep -oE 'href=\"[^\"]+\\.zip\"' | sort -u"
# The re-check of 19 Dec 2026, in the game's testing mode (lab/real-game/run.sh): the bare demo (baseline-testing) and the
# plugin (ride-testing), both with the same F10 presses and with Wine's relay log of the OpenGL functions the plugin swaps
# (--relay), which counts each call by the module it returns to; and the plugin again without the relay log (ride-keys). With
# the plugin and the relay log the game saved no screenshot for the F10 presses; without the log it saved both, as the bare
# demo did.
ev runs-testing "cd \"\$RES\" && for r in baseline-testing ride-testing ride-keys; do echo \"== \$r: steps\"; grep -E 'relay:|to-track|key-|ride' \"\$r/host.log\"; done; for r in ride-testing ride-keys; do echo \"== files \$r added, against the baseline\"; diff <(sed -E 's/textures\/[0-9a-z]{8}$/textures\/<id>/' baseline-testing/files.diff | sort -u) <(sed -E 's/textures\/[0-9a-z]{8}$/textures\/<id>/' \$r/files.diff | sort -u) | grep '^[<>]'; done; echo '== internet sockets, with the thread numbers left out: the same in all three'; for r in baseline-testing ride-testing ride-keys; do echo \"-- \$r\"; sed -E 's/^[0-9]+ +//' \$r/network.txt | sort | uniq -c; done; echo '== OpenGL calls by the module they return to'; for r in baseline-testing ride-testing; do echo \"-- \$r\"; cat \$r/relay.txt; done; echo '== the plugin loaded'; grep -i inertia ride-testing/loaded.txt ride-keys/loaded.txt"
