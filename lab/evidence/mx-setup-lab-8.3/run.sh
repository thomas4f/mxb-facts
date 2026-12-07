#!/usr/bin/env bash
# SetupPilot MX 8.3 (formerly MX Setup Lab) by cross6200. Its LICENCE.txt forbids modifying and decompiling it "without written
# permission from cross6200"; on 7 Dec 2026 that permission was given in issue #170 of this repository (permission.txt): a full
# audit, disassembly and decompiling included, and publishing the results, while the source stays private. So the outputs below
# quote what the review needs (calls, texts, short runs of instructions), never whole functions.
# Run it with the folder that holds 1796198384-setuppilot-mx-8.3-1.zip from
# https://mxb-mods.com/wp-content/uploads/2026/11/1796198384-setuppilot-mx-8.3-1.zip (the file attached to its mxb-mods.com
# page until 7 Dec 2026) and 1796671983-setuppilot-mx-8.3-dossier-audit.zip, the author's audit file its page offers since, from
# https://mxb-mods.com/wp-content/uploads/2026/11/1796671983-setuppilot-mx-8.3-dossier-audit.zip; it unpacks the first zip into the
# same folder. The installer carries the plugin as plain bytes: payload.py (7.2's) cuts it out.
# Both programs are stripped (no symbol table), so stripfuncs.py names their functions by address, from the exception table,
# and lists, per function, the imports and functions it calls and the texts it loads, in order. The page and issue commands
# fetch them as they are when run; the committed output is from the card's date.
. "$(dirname "$0")/../ev.sh"
HERE="$(cd "$(dirname "$0")" && pwd)"; export HERE
Z=1796198384-setuppilot-mx-8.3-1.zip; I=Installer_SetupPilot_MX.exe; P=suspension_lab.dlo
(cd "$R" && unzip -o -q "$Z")
ev files "sha256sum $Z; unzip -q -o $Z -d \$W && cd \$W && find . -type f | sort | xargs sha256sum"
ev file "unzip -q -o $Z -d \$W && cd \$W && find . -type f | sort | xargs file"
# The plugin and its data files inside the installer: the second program file is the plugin; the font and its licence sit in
# the installer byte for byte, the same files as 7.2's (their SHA-256 in lab/evidence/mx-setup-lab-7.2/files.txt).
ev payload "\$HERE/../mx-setup-lab-7.2/payload.py $I \$W && file \$W/$P && python3 -I -c 'import sys,hashlib;d=open(sys.argv[1],\"rb\").read();[print(n, hashlib.sha256(d[o:o+l]).hexdigest(), \"at byte\", o) for n,o,l in ((\"RobotoMono-Regular.fnt\",113200,134522),(\"OFL_RobotoMono.txt\",247808,4368))]' $I"
python3 -I "$HERE/../mx-setup-lab-7.2/payload.py" "$R/$I" "$R" > /dev/null
pe $P
pe $I
ev signature "for f in $I $P; do objdump -p \$f | grep -E 'file format|Security Directory|Time/Date'; done"
ev privileges "privileges.py $Z"
ev assets "assets.py $Z"
ev licence "unzip -p $Z LICENCE.txt | sha256sum | cut -c1-64; unzip -p $Z LICENCE.txt"
ev readme "unzip -p $Z README_EN.txt | cat -n"
# The author's written permission, as the licence asks for it (issue #170, its date and text).
ev permission "curl -sS -A 'mxb-facts-fetch/1.0' https://api.github.com/repos/thomas4f/mxb-facts/issues/170 | python3 -I -c 'import json,sys;d=json.load(sys.stdin);print(\"#%d\" % d[\"number\"], d[\"created_at\"], d[\"html_url\"]);print(d[\"body\"])'"
# The author's audit file on the mxb-mods.com page: text only, the permission in English and French as published there.
ev dossier "D=1796671983-setuppilot-mx-8.3-dossier-audit.zip; sha256sum \$D; unzip -l \$D; for f in AUTORISATION_AUDIT_FR_EN.txt SHA256SUMS.txt A_LIRE_AVANT_PUBLICATION.txt DEMANDE_MXB_FACTS.md; do echo \"== \$f\"; unzip -p \$D \$f; echo; done"
ev mxb-mods "curl -sS -A 'mxb-facts-fetch/1.0' 'https://mxb-mods.com/wp-json/wp/v2/posts/199182?_fields=link,date,modified,title,content' | python3 -I -c 'import json,sys,re,html;d=json.load(sys.stdin);print(d[\"link\"],d[\"date\"],d[\"modified\"],d[\"title\"][\"rendered\"]);t=html.unescape(re.sub(\"<[^>]+>\",\"\\n\",d[\"content\"][\"rendered\"]));print(\"\\n\".join(l.strip() for l in t.splitlines() if l.strip()))'; curl -sS -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mx-setup-2/ | grep -oE 'href=\"[^\"]+\\.zip\"' | sort -u"
# Imports either program would need to go online, press keys, hook input, start other programs, write the registry, or read
# or write another process. The installer's ShellExecuteExW is its "runas" relaunch (installer-flow), its RegGetValueW reads
# Steam's path, and its process list (CreateToolhelp32Snapshot) looks for a running mxbikes.exe; both programs' VirtualProtect
# and the installer's SetUnhandledExceptionFilter are the MinGW-w64 C runtime's own start-up code (import-callers).
ev imports-absent "iat.py $P $I | grep -iE 'ws2_32|wsock|wininet|winhttp|urlmon|SendInput|keybd_event|mouse_event|SetWindowsHookEx|CreateProcess|ShellExecute|WinExec|RegSetValue|RegCreateKey|RegDeleteKey|RegGetValue|WriteProcessMemory|ReadProcessMemory|OpenProcess|CreateRemoteThread|VirtualProtect|VirtualAlloc|CreateToolhelp32Snapshot|SetUnhandledExceptionFilter|CreateThread|LoadLibrary|GetProcAddress'; echo '(end of list)'"
ev import-callers "for f in $P $I; do echo \"== \$f\"; stripfuncs.py \$f calls VirtualProtect SetUnhandledExceptionFilter CreateToolhelp32Snapshot Process32NextW | grep -E '^==|call (VirtualProtect|SetUnhandledExceptionFilter|CreateToolhelp32Snapshot|Process32NextW|VirtualQuery)|text .*(mxbikes|Mingw|pseudo|VirtualProtect)'; done"
ev strings-urls "{ strings -n 5 $P $I; strings -el -n 5 $P $I; } | grep -niE 'https?://|www\\.|\\.(com|net|org|io)\\b'; echo '(end of list)'"
ev online-words "{ strings -n 5 $P; strings -el -n 5 $I; } | grep -niE 'online|en ligne|serveur|server|multijoueur|multiplayer'; echo '(end of list)'"
# The plugin's start-up (fn_180001030): it renames MXB Garage's folder (Documents\PiBoSo\MX Bikes\mxb_garage) to
# suspension_lab when that one doesn't exist yet: GetFileAttributesA on "%ssuspension_lab" (rdi) is -1 and on "%smxb_garage"
# isn't, then MoveFileA. Then its folders and config.ini.
ev plugin-startup "stripfuncs.py $P fn 180001030 | grep -E \"^==|mxb_garage|suspension_lab|MoveFileA|CreateDirectoryA|rapports|telemetrie|config.ini|fopen|GetFileAttributesA|reglage_auto|telemetrie_brute|fiche_apres_test|touche_menu|langue\""
dis $P 1800010cc 180001133
ev plugin-defaults "strings -n 6 $P | grep -nE '^(reglage_auto|telemetrie_brute|fiche_apres_test|langue|touche_menu)=|^; 1 = |^; touche|^; langue|^; raccourcis'"
# After each test (fn_1800017a0): its report, history and raw telemetry in its own folder (historique.csv kept once as
# historique_ancien.csv: DeleteFileA then MoveFileA), and, with reglage_auto on, a new setup <setup>_autoN.stp beside yours.
ev plugin-finish-test "stripfuncs.py $P fn 1800017a0 | grep -E \"historique|DeleteFileA|MoveFileA|_auto|stp'|'wb'|'rb'|rapports|telemetrie|fopen|GetFileAttributesA\""
# The _auto setup's name: N counts up from 1 to 99 until GetFileAttributesA finds no file of that name (-1), then it is
# written ("wb", at 180002ff6): a new file, never one that exists.
dis $P 180003109 18000317a
# Its setups are read from the game's profiles folder, to show their values (fn_18000acc0).
ev plugin-setups-read "stripfuncs.py $P fn 18000acc0 | grep -E \"text|FindFirstFileA|fopen\""
# Keys: read only when the window in front belongs to the game's own process: GetForegroundWindow, GetWindowThreadProcessId,
# GetCurrentProcessId (ebx), and while they differ (r12d) every key reads as up (movb $0) without a GetAsyncKeyState call.
ev plugin-keys "stripfuncs.py $P calls GetAsyncKeyState GetForegroundWindow GetCursorPos | grep -E '^==|call (GetAsyncKeyState|GetForegroundWindow|GetWindowThreadProcessId|GetCurrentProcessId|GetCursorPos)'; iat.py $P | grep -E 'GetAsyncKeyState|GetForegroundWindow|GetWindowThreadProcessId|GetCurrentProcessId'"
dis $P 180006882 180006912
# Draw checks whether mxbmrp3.dlo is loaded (GetModuleHandleA), for where it draws its panel.
ev plugin-mxbmrp3 "stripfuncs.py $P calls GetModuleHandleA | grep -B1 -A1 -E 'mxbmrp3|GetModuleHandleA'"
# The installer: which game folder it uses, its dialogs, what it writes and removes, and the "runas" relaunch.
ev installer-flow "stripfuncs.py $I calls DeleteFileW MoveFileW SHFileOperationW ShellExecuteExW CreateFileW RegGetValueW MessageBoxW SHBrowseForFolderW | grep -vE \"text '%s'\""
# Removing MXB Garage (fn_140002280, run only after OK on the dialog that names it, installer-dialogs): its .dlo and .dli
# (DeleteFileW) and mxb_garage_data (SHFileOperationW, FO_DELETE = 3, flags 0x414: no confirmation, no progress, no error
# box); then, unless MXB Engine & Tyre Damage's controller plugin (mxb_engine_damage.dli) is there, a parked
# xinput64.dli.off is renamed back to xinput64.dli when no xinput64.dli exists.
dis $I 140002280 14000240b
dis $I 1400017e3 14000184b
dis $I 140001bde 140001be6
ev installer-dialogs "strings -el -n 8 $I | grep -nE 'SetupPilot MX|MXB Garage|mxb_garage|suspension_lab|xinput64|mxb_engine_damage|Analyseur|runas|/install|/uninstall|steamapps|SteamPath|YES|NO:|OK:|CANCEL|mettre|installer'"
money $P $I README_EN.txt LICENCE.txt
