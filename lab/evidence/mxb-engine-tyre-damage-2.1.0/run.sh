#!/usr/bin/env bash
# MXB Engine & Tyre Damage 2.1.0 (cross6200), which includes SetupPilot MX. The folder holds
# 1796659504-mxb-engine-tyre-damage-2.1.0-en.zip, the newest file its mxb-mods.com page offers:
# https://mxb-mods.com/wp-content/uploads/2026/11/1796659504-mxb-engine-tyre-damage-2.1.0-en.zip. This script unpacks it into the
# same folder. Its LICENCE.txt (new in 2.1.0) allows a security review: "inspect, disassemble or decompile it, and publish the
# results of that review", but not publishing its code; so the outputs below quote what the review needs (calls, texts, short
# runs of instructions), never whole functions. No source is public. Both plugins keep their symbol table, so objdump names
# their functions; funcrefs.py lists, for a named function, the calls it makes and the texts it loads, in order.
. "$(dirname "$0")/../ev.sh"
Z=1796659504-mxb-engine-tyre-damage-2.1.0-en.zip; V=MXB_Engine_Tyre_Damage_2.1.0
(cd "$R" && unzip -o -q "$Z" && ln -sf "$V/plugins/mxb_engine_damage.dlo" dlo && ln -sf "$V/plugins/mxb_engine_damage.dli" dli)
ev files "sha256sum $Z; cd $V && find . -type f | LC_ALL=C sort | xargs -d '\\n' sha256sum"
ev file "unzip -l $Z; cd $V && find . -type f | LC_ALL=C sort | xargs -d '\\n' file"
# Its own SHA256SUMS.txt, checked against the files (its paths use backslashes).
ev sha256sums "cd $V && tr '\\\\' / < SHA256SUMS.txt | grep -v '^#' | grep . | sha256sum -c -"
pe dlo
pe dli
ev signature "for f in dlo dli; do objdump -p \$f | grep -E 'file format|Security Directory'; done"
ev privileges "privileges.py $Z"
ev assets "assets.py $Z"
# The scripts and texts, whole, with line numbers.
ev install-bat "cat -n $V/INSTALL.bat"
ev uninstall-bat "cat -n $V/UNINSTALL.bat"
ev find-game "cat -n $V/tools/find_game.ps1"
ev licence "cat -n $V/LICENCE.txt"
ev readme "cat -n $V/README_EN.txt"
ev security-doc "sed -n '/--- ENGLISH/,\$p' $V/SECURITE_SECURITY.txt | cat -n"
ev changelog "cat -n $V/CHANGELOG.txt"
ev third-party "cat -n $V/plugins/mxb_engine_damage_data/THIRD_PARTY_LICENCES.txt"
# Imports either plugin would need to go online, write the registry, start programs, press keys or hook input, or read or
# write another process.
ev imports-absent "iat.py dlo dli | grep -iE 'ws2_32|wsock|wininet|winhttp|urlmon|advapi32|Reg[A-Z]|CreateProcess|ShellExecute|WinExec|SendInput|keybd_event|mouse_event|SetWindowsHookEx|WriteProcessMemory|ReadProcessMemory|CreateRemoteThread|SetUnhandledExceptionFilter'; echo '(end of list)'"
ev strings-urls "{ strings -n 5 dlo dli; strings -el -n 5 dlo dli; } | grep -niE 'https?://|www\\.|\\.(com|net|org|io)\\b'; echo '(end of list)'"
# Which function calls each import that can change files, open another process, change memory protection, catch every
# crash, load a library or reach another module: the game plugin's own functions (Startup, Lab_Startup, finish_test) for the
# file calls; the rest only from the MinGW-w64 runtime it is linked with (sched_*, pthread_cancel, mark_section_writable,
# init_rand_s, the thread library's exception handler).
ev import-callers "for f in dlo dli; do echo \"== \$f\"; objdump -d --no-show-raw-insn \$f | awk '/^[0-9a-f]+ <.*>:\$/{fn=\$2} /__imp_(CopyFileA|MoveFileA|DeleteFileA|CreateDirectoryA|OpenProcess|SetThreadContext|SuspendThread|VirtualProtect|AddVectoredExceptionHandler|LoadLibraryA|LoadLibraryW|GetProcAddress|GetModuleHandleA|GetAsyncKeyState|SHGetFolderPathA|WritePrivateProfileStringA)>/{match(\$0,/<__imp_[^>]+>/); print fn, substr(\$0,RSTART,RLENGTH)}' | grep -vE '^<(CopyFileA|MoveFileA|DeleteFileA|CreateDirectoryA|OpenProcess|SetThreadContext|SuspendThread|VirtualProtect|AddVectoredExceptionHandler|LoadLibraryA|LoadLibraryW|GetProcAddress|GetModuleHandleA|GetAsyncKeyState|SHGetFolderPathA|WritePrivateProfileStringA)>' | sort | uniq -c; done"
# The game plugin's Startup: where its settings and logs go, and the one file it copies: its earlier name's settings,
# mxb_casse.ini, to mxb_engine_damage.ini, only when that file is missing (CopyFileA with bFailIfExists = 1).
ev dlo-startup "funcrefs.py dlo Startup | grep -E 'text .%s|CopyFileA|GetModuleHandleA|mxb_engine_damage.dlo|Lab_Startup'"
dis dlo 373633218 373633249
# SetupPilot MX inside it: Lab_Startup renames MXB Garage's folder (Documents\PiBoSo\MX Bikes\mxb_garage) to suspension_lab
# when that one doesn't exist yet: GetFileAttributesA on "%ssuspension_lab" (rbx) is -1 and on "%smxb_garage" (rdi) isn't,
# then MoveFileA(rdi, rbx).
ev dlo-lab-startup "funcrefs.py dlo Lab_Startup | grep -E 'text |MoveFileA|CreateDirectoryA'"
dis dlo 373640b04 373640b41
dis dlo 373640f50 373640f6a
# finish_test, after each test: its report and history in its own folder (historique.csv kept once as historique_ancien.csv:
# DeleteFileA then MoveFileA), and, with reglage_auto on (its default), a new setup <setup>_autoN.stp beside yours: N counts
# up to 100 until GetFileAttributesA finds the name free, then fopen "wb".
ev dlo-finish-test "funcrefs.py dlo finish_test | grep -E \"historique|DeleteFileA|MoveFileA|_auto|\\\\.stp|'wb'|rapports\""
dis dlo 37363edc3 37363eea8
ev dlo-defaults "strings -n 6 dlo | grep -nE '^(reglage_auto|telemetrie_brute|fiche_apres_test)=|^; 1 = cree un reglage _auto'"
# Its own setups are read from the game's profiles (find_setup), to show their values.
ev dlo-setups-read "funcrefs.py dlo find_setup.constprop.0 | grep -E 'text|FindFirstFileA|fopen'"
# Keys and mouse: read only when the window in front belongs to the game's own process: GetForegroundWindow,
# GetWindowThreadProcessId, GetCurrentProcessId, and when they differ every key reads as up, with no GetAsyncKeyState call.
dis dlo 373633590 373633641
# SetupPilot MX's part (Lab_Draw) reads its keys the same way: the 256 keys are read with GetAsyncKeyState only while the
# foreground window's process (r13d) is its own (edi); otherwise each reads as up.
dis dlo 373642330 373642352
dis dlo 373642468 37364248a
# Draw checks whether mxbmrp3.dlo is loaded (GetModuleHandleA), for where it draws.
ev dlo-draw "funcrefs.py dlo Draw Lab_Draw | grep -B2 -A2 'GetModuleHandleA'"
# The controller plugin: it loads XInput by name, and in GetControllerData finds the damage state through a function that
# mxb_engine_damage.dlo (or a loaded mxbmrp3.dlo) exports, MxbCasse_LireEtat2 or MxbCasse_LireEtat, then applies the effects
# (appliquerEffets) to the controller data it hands the game. Its log file is in Documents\PiBoSo\MX Bikes.
ev dli-functions "funcrefs.py dli Startup GetControllerData _Z15appliquerEffetsPsRK9EtatCasse Update _ZN12_GLOBAL__N_113ouvrirJournalEv"
# appliquerEffets, the effects on the controller data it hands the game (two short runs, not the whole function): the
# power factor is capped at 1.0 (minss with the constant 1.0 at 333a9c3c0) and multiplies the throttle or brake value, which
# is then held between 0 and 255 or 32767; and the steering value at offset 0 gets a value added from the float at offset 4
# of the damage state (read and compared with -0.3 and 0.3 at 333a98ce4): -9830 or +9830 (the constants at 333a9c3d4 and 333a9c3d0, 30 % of the stick's range) past
# -0.3 or 0.3, else that state times 32767 (333a9c3cc), held between -32768 and 32767. The constants: the .rdata dump.
dis dli 333a98c37 333a98ca0
dis dli 333a98ce4 333a98d10
dis dli 333a98d60 333a98d9e
dis dli 333a98e89 333a98e95
ev dli-constants "objdump -s --start-address=0x333a9c3c0 --stop-address=0x333a9c3e4 dli"
ev dlo-exports "objdump -p dlo | sed -n '/\\[Ordinal\\/Name Pointer\\] Table/,/^\$/p'; objdump -p dli | sed -n '/\\[Ordinal\\/Name Pointer\\] Table/,/^\$/p'"
# New in 2.1, the bridge: at Startup the game plugin creates a shared memory block of 0x140 bytes,
# "Local\\MXB_Engine_Damage_Bridge_v1" (CreateFileMappingA with the paging file, no security attributes, PAGE_READWRITE),
# maps it for writing (FILE_MAP_WRITE) and fills its header; only ecrirePont writes it after that, and Shutdown unmaps it.
# The release's own header describes the block's fields.
ev bridge-calls "objdump -d --no-show-raw-insn dlo | awk '/^[0-9a-f]+ <.*>:\$/{fn=\$2} /g_pont(E|FichierE)>|__imp_(CreateFileMappingA|MapViewOfFile|UnmapViewOfFile)>/{print fn}' | sort | uniq -c"
dis dlo 373632d41 373632d9a
ev bridge-name "objdump -s --start-address=0x373674cd8 --stop-address=0x373674cfa dlo"
ev bridge-header "grep -v '^\\s*\$' $V/pont_bridge/mxb_engine_damage_bridge.h | cat -n"
ev bridge-readme "cat -n $V/pont_bridge/LISEZMOI_PONT_BRIDGE.txt"
# Words about online play or servers in either plugin: none decides anything by them.
ev online-words "strings -n 5 dlo dli | grep -niE 'online|en ligne|serveur|server|multijoueur|multiplayer'; echo '(end of list)'"
# The analyser page put on the Desktop: web addresses and ways a page can reach the network or keep data.
ev analyser-page "grep -noE 'https?://[^\"'\\'' )<>]+|fetch\\(|XMLHttpRequest|WebSocket|sendBeacon|localStorage\\.[a-zA-Z]+\\([^)]*\\)|indexedDB|document\\.cookie|eval\\(|new Function|<iframe|<form|window\\.open|<script src' '$V/SetupPilot MX - Analyseur.html'; echo '(end of list)'"
ev mxb-mods "for p in 199033; do curl -sS -A 'mxb-facts-fetch/1.0' \"https://mxb-mods.com/wp-json/wp/v2/posts/\$p?_fields=link,date,modified,title,content\" | python3 -I -c 'import json,sys,re,html;d=json.load(sys.stdin);print(d[\"link\"],d[\"date\"],d[\"modified\"],d[\"title\"][\"rendered\"]);t=html.unescape(re.sub(\"<[^>]+>\",\"\\n\",d[\"content\"][\"rendered\"]));print(\"\\n\".join(l.strip() for l in t.splitlines() if l.strip()))'; done; for u in https://mxb-mods.com/mxb-engine-tyre-damage-2/; do echo \"== buttons on \$u\"; curl -sS -A 'mxb-facts-fetch/1.0' \$u | grep -oE 'href=\"[^\"]+\\.zip\"' | sort -u; done"
money dlo dli $V/README_EN.txt $V/LICENCE.txt
