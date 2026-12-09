#!/usr/bin/env bash
# MXB Engine & Tyre Damage 3.0 RC4 (cross6200), which includes SetupPilot MX. The folder holds
# 1796819613-mxb-engine-tyre-damage-3.0-rc4.zip, the newest file its mxb-mods.com page offers:
# https://mxb-mods.com/wp-content/uploads/2026/11/1796819613-mxb-engine-tyre-damage-3.0-rc4.zip. This script unpacks it into the
# same folder. Its LICENCE.txt (new in 2.1.0) allows a security review: "inspect, disassemble or decompile it, and publish the
# results of that review", but not publishing its code; so the outputs below quote what the review needs (calls, texts, short
# runs of instructions), never whole functions. No source is public. Both plugins keep their symbol table, so objdump names
# their functions; funcrefs.py lists, for a named function, the calls it makes and the texts it loads, in order.
. "$(dirname "$0")/../ev.sh"
Z=1796819613-mxb-engine-tyre-damage-3.0-rc4.zip; V=MXB_Engine_Tyre_Damage_3.0_RC4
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
dis dlo 373654bb8 373654bd7
# SetupPilot MX inside it: Lab_Startup no longer renames anything (no MoveFileA). When suspension_lab doesn't exist yet
# (GetFileAttributesA is -1) and MXB Garage's folder mxb_garage does, it copies mxb_garage into suspension_lab
# (copier_dossier: CreateDirectoryA and CopyFileA), leaving the original.
ev dlo-lab-startup "funcrefs.py dlo Lab_Startup | grep -E 'text |MoveFileA|CreateDirectoryA|copier_dossier'"
dis dlo 37366249f 3736624e0
ev dlo-copy "funcrefs.py dlo copier_dossier | grep -E 'call|text'"
# finish_test, after each test: its report and history in its own folder (historique.csv kept once as historique_ancien.csv),
# and with reglage_auto on, which is no longer its default (reglage_auto=0 in the settings it writes the first time), a new
# setup <setup>_autoN.stp beside yours, written by write_auto_file.
ev dlo-finish-test "funcrefs.py dlo finish_test | grep -E \"historique|DeleteFileA|MoveFileA|_auto|\\\\.stp|'wb'|rapports\""
ev dlo-auto-file "funcrefs.py dlo write_auto_file | grep -E \"_auto|\\\\.stp|GetFileAttributesA|fopen|'wb'\""
# The name: N counts up while GetFileAttributesA finds a file of that name, and past 99 it writes nothing; then fopen "wb".
dis dlo 37365d529 37365d5a9
ev dlo-defaults "strings -n 6 dlo | grep -nE '^(reglage_auto|telemetrie_brute|fiche_apres_test)=|^; 1 = cree un reglage _auto'"
# Its own setups are read from the game's profiles (find_setup), to show their values.
ev dlo-setups-read "funcrefs.py dlo find_setup | grep -E 'text|FindFirstFileA|fopen'"
# Keys and mouse: read only when the window in front belongs to the game's own process: Draw compares the process of the
# foreground window (GetForegroundWindow, GetWindowThreadProcessId) with its own (GetCurrentProcessId) before its key loop;
# SetupPilot MX's part asks fg_game, which does the same comparison.
dis dlo 37365513f 37365516c
dis dlo 3736653b4 373665406
ev dlo-fg-callers "objdump -d --no-show-raw-insn dlo | awk '/^[0-9a-f]+ <.*>:\$/{fn=\$2} /<fg_game>\$/{print fn}' | sort | uniq -c"
# Draw checks whether mxbmrp3.dlo is loaded (GetModuleHandleA), for where it draws.
ev dlo-draw "funcrefs.py dlo Draw Lab_Draw | grep -B2 -A2 'GetModuleHandleA'"
# The controller plugin: it loads XInput by name, and in GetControllerData finds the damage state through a function that
# mxb_engine_damage.dlo exports, MxbCasse_LireEtat2 or MxbCasse_LireEtat (no longer one in mxbmrp3.dlo), then applies the
# effects (appliquerEffets) to the controller data it hands the game. Its log file is in Documents\PiBoSo\MX Bikes.
ev dli-functions "funcrefs.py dli Startup GetControllerData _Z15appliquerEffetsPsRK9EtatCasse Update _ZN12_GLOBAL__N_113ouvrirJournalEv"
# appliquerEffets, the effects on the controller data it hands the game (short runs, not the whole function): nothing is
# changed when the state's field at offset 0xc is 0; the power factor is capped at 1.0 (minss with the constant 1.0 at
# 333a9c3c0) and multiplies the throttle or brake value; the float at offset 4 of the state is compared with -0.3 and 0.3,
# and the steering value at offset 0 gets -9830 or +9830 added past them (333a9c3d4, 333a9c3d0: 30 % of the stick's range),
# else that state times 32767 (333a9c3cc), held between -32768 and 32767. The constants: the .rdata dump.
dis dli 333a98bc0 333a98bf3
dis dli 333a98c84 333a98cb6
dis dli 333a98d00 333a98d58
ev dli-constants "objdump -s --start-address=0x333a9c3c0 --stop-address=0x333a9c3e4 dli"
ev dlo-exports "objdump -p dlo | sed -n '/\\[Ordinal\\/Name Pointer\\] Table/,/^\$/p'; objdump -p dli | sed -n '/\\[Ordinal\\/Name Pointer\\] Table/,/^\$/p'"
# New in 3.0, online: EventInit sets g_surServeur when the game hands it the full event (more than 0x333 bytes) and the
# server name in it (offset 0x28c, m_szServerName in the API header) isn't empty; RaceAddEntry, RaceEvent, RaceDeinit and
# autresPilotes keep the count of other riders (g_nbAutresPilotes).
dis dlo 373649682 3736496a2
ev dlo-online-refs "objdump -d --no-show-raw-insn dlo | awk '/^[0-9a-f]+ <.*>:\$/{fn=\$2} /g_surServeurE>|g_nbAutresPilotesE>|g_cfgE\\+0x6>/{print fn}' | sort | uniq -c"
# effetsActifs: the effects on the controls are on only when damage on the controls is on (g_cfg+4) and either "Online:
# damage on controls" is on (g_cfg+6) or there is no server name and no other rider.
dis dlo 373622b20 373622b56
# publierEff, which hands the state to the controller plugin: when effetsActifs is false it publishes a power factor of 1.0,
# no steering push and 1.0 at offset 0x10, so the controller data goes through unchanged.
dis dlo 373622baf 373622bb6
dis dlo 373622c28 373622c41
# MxbCasse_Boutons, the controller buttons hidden from the game (the tear-off button): none when effetsActifs is false.
dis dlo 373645350 3736453a9
# The settings it reads at Startup with GetPrivateProfileIntA: effets_commandes (default from the .data below),
# effets_en_ligne (default 0) and pont, the bridge (default 0); g_cfg's first bytes as the plugin ships.
dis dlo 373653032 373653078
ev dlo-cfg-defaults "objdump -s --start-address=0x37372b320 --stop-address=0x37372b330 dlo; objdump -s --start-address=0x37373216a --stop-address=0x3737321ba dlo"
# The bridge (since 2.1): ouvrirPont does nothing unless the pont setting is on (g_cfg+5). It then builds a security
# descriptor from the text at 37372e270 (ConvertStringSecurityDescriptorToSecurityDescriptorA: "D:P(A;;0x00020005;;;WD)
# (A;;0x00020005;;;RC)(A;;0x00020005;;;AC)": read and query only, for everyone, restricted code and app containers), and
# without it creates nothing; it creates "Local\\MXB_Engine_Damage_Bridge_v1" (0x140 bytes) with it, and when the name exists
# already (error 0xb7) closes it again; it maps it for writing (FILE_MAP_WRITE) for itself.
ev bridge-calls "objdump -d --no-show-raw-insn dlo | awk '/^[0-9a-f]+ <.*>:\$/{fn=\$2} /g_pont(E|FichierE)>|__imp_(CreateFileMappingA|MapViewOfFile|UnmapViewOfFile|ConvertStringSecurityDescriptorToSecurityDescriptorA)>|__IAT_start__>/{print fn}' | sort | uniq -c"
dis dlo 3736258c0 3736259b5
dis dlo 373625a20 373625a57
ev bridge-name "objdump -s --start-address=0x37372e270 --stop-address=0x37372e360 dlo"
ev bridge-header "grep -v '^\\s*\$' $V/pont_bridge/mxb_engine_damage_bridge.h | cat -n"
ev bridge-readme "cat -n $V/pont_bridge/LISEZMOI_PONT_BRIDGE.txt"
# Words about online play or servers in either plugin.
ev online-words "strings -n 5 dlo dli | grep -niE 'online|en ligne|serveur|server|multijoueur|multiplayer'; echo '(end of list)'"
# The analyser page put on the Desktop: web addresses and ways a page can reach the network or keep data.
ev analyser-page "grep -noE 'https?://[^\"'\\'' )<>]+|fetch\\(|XMLHttpRequest|WebSocket|sendBeacon|localStorage\\.[a-zA-Z]+\\([^)]*\\)|indexedDB|document\\.cookie|eval\\(|new Function|<iframe|<form|window\\.open|<script src' '$V/SetupPilot MX - Analyseur.html'; echo '(end of list)'"
ev mxb-mods "for p in 199033; do curl -sS -A 'mxb-facts-fetch/1.0' \"https://mxb-mods.com/wp-json/wp/v2/posts/\$p?_fields=link,date,modified,title,content\" | python3 -I -c 'import json,sys,re,html;d=json.load(sys.stdin);print(d[\"link\"],d[\"date\"],d[\"modified\"],d[\"title\"][\"rendered\"]);t=html.unescape(re.sub(\"<[^>]+>\",\"\\n\",d[\"content\"][\"rendered\"]));print(\"\\n\".join(l.strip() for l in t.splitlines() if l.strip()))'; done; for u in https://mxb-mods.com/mxb-engine-tyre-damage-2/; do echo \"== buttons on \$u\"; curl -sS -A 'mxb-facts-fetch/1.0' \$u | grep -oE 'href=\"[^\"]+\\.zip\"' | sort -u; done"
money dlo dli $V/README_EN.txt $V/LICENCE.txt
