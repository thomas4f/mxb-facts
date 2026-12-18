#!/usr/bin/env bash
# MXB Engine & Tyre Damage 3.1 beta 2 (cross6200), a test build, which includes SetupPilot MX and the rider model of
# MXB Rider Fatigue, and offers the separate MXB Garage Info plugin as an option. The folder holds
# 1797508497-mxb-engine-tyre-damage-3.1-beta-2.zip, the file its mxb-mods.com page offers:
# https://mxb-mods.com/wp-content/uploads/2026/11/1797508497-mxb-engine-tyre-damage-3.1-beta-2.zip (no GitHub release, no
# tag). This script unpacks it into the same folder. The source is public under the GPL-3.0:
# https://github.com/anthony-dupont02/mxb-engine-tyre-damage, branch dev-3.1. Give a full clone (with the branch
# origin/dev-3.1) checked out at commit 196a659c616a81eb6316b8725d4f56ad494627ff as the second argument:
# run.sh <folder> <checkout>. The rebuild below needs Ubuntu 24.04's MinGW-w64 packages at the versions
# rebuild.txt names, cmake, g++ and python3.
. "$(dirname "$0")/../ev.sh"
Z=1797508497-mxb-engine-tyre-damage-3.1-beta-2.zip; V=MXB_Engine_Tyre_Damage_3.1_beta_2
(cd "$R" && unzip -o -q "$Z" && ln -sf "$V/plugins/mxb_engine_damage.dlo" dlo && ln -sf "$V/plugins/mxb_engine_damage.dli" dli && ln -sf "$V/plugins/mxb_garage_info.dlo" garage)
ev files "sha256sum $Z; cd $V && find . -type f | LC_ALL=C sort | xargs -d '\\n' sha256sum"
ev file "unzip -l $Z; cd $V && find . -type f | LC_ALL=C sort | xargs -d '\\n' file"
# Its own SHA256SUMS.txt, checked against the files (its paths use backslashes).
ev sha256sums "cd $V && tr '\\\\' / < SHA256SUMS.txt | grep -v '^#' | grep . | sha256sum -c -"
pe dlo
pe dli
pe garage
ev signature "for f in dlo dli garage; do objdump -p \$f | grep -E 'file format|Security Directory'; done"
ev privileges "privileges.py $Z"
ev assets "assets.py $Z"
# The source: the commit, the branches that hold it, that no tag does, the public history up to it, and every program file
# in the repository.
ev source-commit "cd \$SRC && git rev-parse HEAD && git branch -r --contains HEAD && (git tag --contains HEAD | grep . || echo 'no tag holds this commit'); git tag; git log --format='%H %ad %s' --date=iso"
ev source-programs "cd \$SRC && git ls-files -z | xargs -0 file | grep -iE 'PE32|executable|ELF|Mach-O|archive|zip'; echo '(end of list)'"
# T4: the release rebuilt from the commit, offline (no network), with scripts/compiler.sh, its zip dated as the release's
# is (its files carry 17 Dec 2026 11:30:22 UTC, the time of the commit before, e7c0ee1: scripts/paquet.py dates them
# with SOURCE_DATE_EPOCH, which compiler.sh takes from the checkout's last commit); then the three plugins and every
# file in the zip compared with the release's, and the zip's entries (names, dates, sizes, CRC-32) listed side by side.
ev rebuild "dpkg -l | grep -E 'mingw-w64' | awk '{print \$2, \$3}'; cp -a \$SRC \$W/src && cd \$W/src && unshare -rn env -i PATH=/usr/bin:/bin HOME=\$W SOURCE_DATE_EPOCH=\$(git log -1 --format=%ct e7c0ee1) bash scripts/compiler.sh '3.1 beta 2' 2>&1 | tail -4; sha256sum dist/MXB_Engine_Tyre_Damage_3.1_beta_2.zip; cd \$OLDPWD && sha256sum $Z; for f in mxb_engine_damage.dlo mxb_engine_damage.dli mxb_garage_info.dlo; do cmp $V/plugins/\$f \$W/src/build-win/\$f && echo \"\$f: identical\"; done; mkdir \$W/rb && cd \$W/rb && unzip -q \$W/src/dist/MXB_Engine_Tyre_Damage_3.1_beta_2.zip && cd \$OLDPWD && diff -r $V \$W/rb/$V && echo 'every file in the zip: identical'; diff <(unzip -v $Z | awk '{print \$1, \$5, \$6, \$7, \$8, \$9}') <(unzip -v \$W/src/dist/MXB_Engine_Tyre_Damage_3.1_beta_2.zip | awk '{print \$1, \$5, \$6, \$7, \$8, \$9}') && echo 'zip entries: same names, sizes, dates and CRC-32'; cmp $Z \$W/src/dist/MXB_Engine_Tyre_Damage_3.1_beta_2.zip || echo 'zip bytes differ: only the compressed data (sizes after compression differ)'"
# T3, T6: the workflow at the tag (how the release asset is built, and which versions it installs).
ev workflow "cat -n \$SRC/.github/workflows/release.yml"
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
ev imports-absent "for f in dlo dli garage; do echo \"== \$f\"; iat.py \$f | grep -iE 'ws2_32|wsock|wininet|winhttp|urlmon|advapi32|Reg[A-Z]|CreateProcess|ShellExecute|WinExec|SendInput|keybd_event|mouse_event|SetWindowsHookEx|WriteProcessMemory|ReadProcessMemory|CreateRemoteThread|SetUnhandledExceptionFilter'; done; echo '(end of list)'"
ev strings-urls "{ strings -n 5 dlo dli; strings -el -n 5 dlo dli; } | grep -niE 'https?://|www\\.|\\.(com|net|org|io)\\b'; echo '(end of list)'"
# The same calls, and those that open another process, change memory protection, catch every crash or load a library,
# searched in the plugins' own source (src, the bridge and mods/garage_info): only LoadLibraryA (XInput, in the controller plugin) is there; the rest that the
# import tables list come from the MinGW-w64 runtime linked in.
ev source-calls "cd \$SRC && grep -rnE 'ws2_32|wininet|winhttp|urlmon|socket\\(|InternetOpen|WinHttp|URLDownload|CreateProcess|ShellExecute|WinExec|system\\(|SendInput|keybd_event|SetWindowsHookEx|WriteProcessMemory|ReadProcessMemory|OpenProcess|VirtualProtect|Reg[A-Z][a-zA-Z]+\\(|LoadLibrary|SetUnhandledExceptionFilter|AddVectored|SuspendThread|SetThreadContext' src pont_bridge mods/garage_info/src; echo '(end of list)'"
ev import-callers "for f in dlo dli garage; do echo \"== \$f\"; objdump -d --no-show-raw-insn \$f | awk '/^[0-9a-f]+ <.*>:\$/{fn=\$2} /__imp_(OpenProcess|SetThreadContext|SuspendThread|VirtualProtect|AddVectoredExceptionHandler|LoadLibraryA|LoadLibraryW)>/{match(\$0,/<__imp_[^>]+>/); print fn, substr(\$0,RSTART,RLENGTH)}' | sort | uniq -c; done"
# Files the plugins copy, move or delete, in the source.
ev source-file-calls "cd \$SRC && grep -rnE 'CopyFileA|MoveFileA|MoveFileExA|DeleteFileA|RemoveDirectoryA|copier_dossier\\(|rename\\(|remove\\(' src mods/garage_info/src; echo '(end of list)'"
# Words about online play or servers in either plugin.
ev online-words "strings -n 5 dlo dli garage | grep -niE 'online|en ligne|serveur|server|multijoueur|multiplayer'; echo '(end of list)'"
ev bridge-header "grep -v '^\\s*\$' $V/pont_bridge/mxb_engine_damage_bridge.h | cat -n"
ev bridge-readme "cat -n $V/pont_bridge/LISEZMOI_PONT_BRIDGE.txt"
ev analyser-page "grep -noE 'https?://[^\"'\\'' )<>]+|fetch\\(|XMLHttpRequest|WebSocket|sendBeacon|localStorage\\.[a-zA-Z]+\\([^)]*\\)|indexedDB|document\\.cookie|eval\\(|new Function|<iframe|<form|window\\.open|<script src' '$V/SetupPilot MX - Analyseur.html'; echo '(end of list)'"
ev mxb-mods "for p in 199033; do curl -sS -A 'mxb-facts-fetch/1.0' \"https://mxb-mods.com/wp-json/wp/v2/posts/\$p?_fields=link,date,modified,title,content\" | python3 -I -c 'import json,sys,re,html;d=json.load(sys.stdin);print(d[\"link\"],d[\"date\"],d[\"modified\"],d[\"title\"][\"rendered\"]);t=html.unescape(re.sub(\"<[^>]+>\",\"\\n\",d[\"content\"][\"rendered\"]));print(\"\\n\".join(l.strip() for l in t.splitlines() if l.strip()))'; done; for u in https://mxb-mods.com/mxb-engine-tyre-damage-2/; do echo \"== buttons on \$u\"; curl -sS -A 'mxb-facts-fetch/1.0' \$u | grep -oE 'href=\"[^\"]+\\.zip\"' | sort -u; done"
money dlo dli $V/README_EN.txt $V/LICENCE.txt
# T3: build attestations for the zip and the three plugins in Sigstore's public log, by SHA-256 (the workflow attests only
# what it builds from a v* tag).
ev attestation "rekor.py ac3f0a6b6acddb9e4b315ae955d6921ebaa751487b99cf5f91c0bd35b25e4a6d 2efdb405b57100678b6d4efaf5f5dacf5038f2d35153106cef619f8bc4a3d28b 95ca7dd772eb7d5eb44d66065978deb8574392ee3988b7c1b9982ffd90bafbf4 a54a585c0d08e3f1ee01636c36f118ff94a889d00dfc733d98b0a66022b68a3f"
# D10: the size of the shared block the plugin creates (CreateFileMappingA's size argument, 0x140 = 320 bytes), in the
# built plugin's ouvrirPont.
dis dlo 373626d1d 373626d3f
# MXB Garage Info (optional, INSTALL.bat asks, N by default): how it works (its header), the import-table hooks on the game's
# CreateFileA and fopen (by name, chained through whoever hooked them first, put back only if still its own), the menu
# copies it writes and hands the game, the memory search (outside the track only) and the check before each write.
ev source-garage "cd \$SRC/mods/garage_info/src && sed -n '1,16p' garage_info.cpp; grep -n -A6 'HANDLE WINAPI crochetCreateFileA\\|FILE\\* __cdecl crochetFopen' garage_info.cpp; grep -n -B2 -A21 'void\\*\\* caseImport(const' garage_info.cpp; grep -n -A12 'bool mettreAJour(Emplacement' garage_info.cpp; grep -n 'g_enPiste\\|mxb_garage_info_menus\\|ui.pkz\\|garage.mnu' garage_info.cpp garage_menus.h | head -30"
# The garage option in the installer and uninstaller, and the security note's paragraph on it.
ev garage-scripts "grep -n -i 'garage' $V/INSTALL.bat $V/UNINSTALL.bat; grep -n -i -A8 'garage info' $V/SECURITE_SECURITY.txt | head -60"
# C2: what Garage Info's copy of ui.pkz holds. The game's own ui.pkz, from the demo lab/real-game/ downloads (pinned by
# SHA-256, cached in lab/real-game/cache, never in the repository), its entries counted by kind; nothing is unpacked.
export DEMO="$(cd "$(dirname "$0")/../../real-game/cache/mxbikes/beta21g/game" && pwd)"
ev ui-pkz "unzip -Z1 \$DEMO/ui.pkz | sed -n 's/.*\\.\\([a-z0-9]*\\)\$/\\1/p' | sort | uniq -c | sort -rn"
# The rider model's effects on the controls go through the same gate as the damage's (the controller plugin, and online
# only with effets_en_ligne): publier() and the call that passes the rider's limits.
ev source-rider "cd \$SRC/src && grep -n -A10 'void publier(float' casse.cpp; grep -n 'bool enLigne\\|bool effetsActifs\\|bool piloteActif\\|effets_en_ligne\\|gaz \\*= ep.gazMax' casse.cpp"
# Its own save files: the backup copies made at start (secours.h) and the INI writes moved to a background thread.
ev source-saves "cd \$SRC/src && sed -n '1,11p' secours.h; grep -n 'CreateThread\\|WritePrivateProfile' ini_groupe.h | head; grep -n 'g_dossier, sizeof(g_dossier)' casse.cpp"
