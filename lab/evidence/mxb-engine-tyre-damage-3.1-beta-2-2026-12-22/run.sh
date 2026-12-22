#!/usr/bin/env bash
# MXB Race Team 3.1 beta 2, the zip of 22 Dec 2026 (cross6200; called MXB Engine & Tyre Damage before), a test build, which
# includes SetupPilot MX and the rider model of MXB Rider Fatigue. The zip of 17 Dec 2026 also says 3.1 beta 2. The folder holds
# 1797933709-mxb-race-team-3.1-beta-2.zip, the file its mxb-mods.com page offers:
# https://mxb-mods.com/wp-content/uploads/2026/11/1797933709-mxb-race-team-3.1-beta-2.zip (no GitHub release, no
# tag). This script unpacks it into the same folder. The source is public under the GPL-3.0:
# https://github.com/anthony-dupont02/mxb-engine-tyre-damage, branch dev-3.1. Give a full clone (with the branch
# origin/dev-3.1) checked out at commit 8151647b64b7235a5547bafe9d613de044eab19e as the second argument:
# run.sh <folder> <checkout>. The rebuild below needs Ubuntu 24.04's MinGW-w64 packages at the versions
# rebuild.txt names, cmake, g++ and python3.
. "$(dirname "$0")/../ev.sh"
Z=1797933709-mxb-race-team-3.1-beta-2.zip; V=MXB_Race_Team_3.1_beta_2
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
# The source: the commit, the branches that hold it, that no tag does, the public history up to it, and every program file
# in the repository.
ev source-commit "cd \$SRC && git rev-parse HEAD && git branch -r --contains HEAD && (git tag --contains HEAD | grep . || echo 'no tag holds this commit'); git tag; git log --format='%H %ad %s' --date=iso"
ev source-programs "cd \$SRC && git ls-files -z | xargs -0 file | grep -iE 'PE32|executable|ELF|Mach-O|archive|zip'; echo '(end of list)'"
# T4: the release rebuilt from the commit, offline (no network), with scripts/compiler.sh, its zip dated as the release's
# is (its files carry the time of an earlier commit, d30bb42: scripts/paquet.py dates them
# with SOURCE_DATE_EPOCH, which compiler.sh takes from the checkout's last commit); then the two plugins and every
# file in the zip compared with the release's, and the zip's entries (names, dates, sizes, CRC-32) listed side by side.
ev rebuild "dpkg -l | grep -E 'mingw-w64' | awk '{print \$2, \$3}'; cp -a \$SRC \$W/src && cd \$W/src && unshare -rn env -i PATH=/usr/bin:/bin HOME=\$W SOURCE_DATE_EPOCH=\$(git log -1 --format=%ct d30bb42) bash scripts/compiler.sh '3.1 beta 2' 2>&1 | tail -4; sha256sum dist/MXB_Race_Team_3.1_beta_2.zip; cd \$OLDPWD && sha256sum $Z; for f in mxb_engine_damage.dlo mxb_engine_damage.dli; do cmp $V/plugins/\$f \$W/src/build-win/\$f && echo \"\$f: identical\"; done; mkdir \$W/rb && cd \$W/rb && unzip -q \$W/src/dist/MXB_Race_Team_3.1_beta_2.zip && cd \$OLDPWD && diff -r $V \$W/rb/$V && echo 'every file in the zip: identical'; diff <(unzip -v $Z | awk '{print \$1, \$5, \$6, \$7, \$8, \$9}') <(unzip -v \$W/src/dist/MXB_Race_Team_3.1_beta_2.zip | awk '{print \$1, \$5, \$6, \$7, \$8, \$9}') && echo 'zip entries: same names, sizes, dates and CRC-32'; cmp $Z \$W/src/dist/MXB_Race_Team_3.1_beta_2.zip || echo 'zip bytes differ: only the compressed data (sizes after compression differ)'"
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
ev imports-absent "for f in dlo dli; do echo \"== \$f\"; iat.py \$f | grep -iE 'ws2_32|wsock|wininet|winhttp|urlmon|advapi32|Reg[A-Z]|CreateProcess|ShellExecute|WinExec|SendInput|keybd_event|mouse_event|SetWindowsHookEx|WriteProcessMemory|ReadProcessMemory|CreateRemoteThread|SetUnhandledExceptionFilter'; done; echo '(end of list)'"
ev strings-urls "{ strings -n 5 dlo dli; strings -el -n 5 dlo dli; } | grep -niE 'https?://|www\\.|\\.(com|net|org|io)\\b'; echo '(end of list)'"
# The same calls, and those that open another process, change memory protection, catch every crash or load a library,
# searched in the plugins' own source (src and the bridge; mods/garage_info isn't in this release): only LoadLibraryA (XInput, in the controller plugin) is there; the rest that the
# import tables list come from the MinGW-w64 runtime linked in.
ev source-calls "cd \$SRC && grep -rnE 'ws2_32|wininet|winhttp|urlmon|socket\\(|InternetOpen|WinHttp|URLDownload|CreateProcess|ShellExecute|WinExec|system\\(|SendInput|keybd_event|SetWindowsHookEx|WriteProcessMemory|ReadProcessMemory|OpenProcess|VirtualProtect|Reg[A-Z][a-zA-Z]+\\(|LoadLibrary|SetUnhandledExceptionFilter|AddVectored|SuspendThread|SetThreadContext' src pont_bridge; echo '(end of list)'"
ev import-callers "for f in dlo dli; do echo \"== \$f\"; objdump -d --no-show-raw-insn \$f | awk '/^[0-9a-f]+ <.*>:\$/{fn=\$2} /__imp_(OpenProcess|SetThreadContext|SuspendThread|VirtualProtect|AddVectoredExceptionHandler|LoadLibraryA|LoadLibraryW)>/{match(\$0,/<__imp_[^>]+>/); print fn, substr(\$0,RSTART,RLENGTH)}' | sort | uniq -c; done"
# Files the plugins copy, move or delete, in the source.
ev source-file-calls "cd \$SRC && grep -rnE 'CopyFileA|MoveFileA|MoveFileExA|DeleteFileA|RemoveDirectoryA|copier_dossier\\(|rename\\(|remove\\(' src; echo '(end of list)'"
# Words about online play or servers in either plugin.
ev online-words "strings -n 5 dlo dli | grep -niE 'online|en ligne|serveur|server|multijoueur|multiplayer'; echo '(end of list)'"
ev bridge-header "grep -v '^\\s*\$' $V/pont_bridge/mxb_engine_damage_bridge.h | cat -n"
ev bridge-readme "cat -n $V/pont_bridge/LISEZMOI_PONT_BRIDGE.txt"
ev analyser-page "grep -noE 'https?://[^\"'\\'' )<>]+|fetch\\(|XMLHttpRequest|WebSocket|sendBeacon|localStorage\\.[a-zA-Z]+\\([^)]*\\)|indexedDB|document\\.cookie|eval\\(|new Function|<iframe|<form|window\\.open|<script src' '$V/SetupPilot MX - Analyseur.html'; echo '(end of list)'"
ev mxb-mods "for p in 199033; do curl -sS -A 'mxb-facts-fetch/1.0' \"https://mxb-mods.com/wp-json/wp/v2/posts/\$p?_fields=link,date,modified,title,content\" | python3 -I -c 'import json,sys,re,html;d=json.load(sys.stdin);print(d[\"link\"],d[\"date\"],d[\"modified\"],d[\"title\"][\"rendered\"]);t=html.unescape(re.sub(\"<[^>]+>\",\"\\n\",d[\"content\"][\"rendered\"]));print(\"\\n\".join(l.strip() for l in t.splitlines() if l.strip()))'; done; for u in https://mxb-mods.com/mxb-engine-tyre-damage-2/; do echo \"== buttons on \$u\"; curl -sS -A 'mxb-facts-fetch/1.0' \$u | grep -oE 'href=\"[^\"]+\\.zip\"' | sort -u; done"
money dlo dli $V/README_EN.txt $V/LICENCE.txt
# T3: build attestations for the zip and the two plugins in Sigstore's public log, by SHA-256 (the workflow attests only
# what it builds from a v* tag).
ev attestation "rekor.py 0d1da47bbc3e880bd218a291de9036b23c4d7176a7fa87155e823c5821fd2f74 91fbc639aa41efda0f7d80bb55824b9ba14103b82cc8ec73d86ac384146e5f89 95ca7dd772eb7d5eb44d66065978deb8574392ee3988b7c1b9982ffd90bafbf4"
# D10: the size of the shared block the plugin creates (CreateFileMappingA's size argument, 0x140 = 320 bytes), in the
# built plugin's ouvrirPont.
dis dlo 3736279ad 3736279c5
# What the scripts and the security note say of MXB Garage Info, the separate plugin the zip of 17 Dec held and this one doesn't.
ev garage-scripts "grep -n -i 'garage' $V/INSTALL.bat $V/UNINSTALL.bat; grep -n -i -A8 'garage info' $V/SECURITE_SECURITY.txt | head -60"
# The rider model's effects on the controls go through the same gate as the damage's (the controller plugin, and online
# only with effets_en_ligne): publier() and the call that passes the rider's limits.
ev source-rider "cd \$SRC/src && grep -n -A10 'void publier(float' casse.cpp; grep -n 'bool enLigne\\|bool effetsActifs\\|bool piloteActif\\|effets_en_ligne\\|gaz \\*= ep.gazMax' casse.cpp"
# Its own save files: the backup copies made at start (secours.h) and the INI writes moved to a background thread.
ev source-saves "cd \$SRC/src && sed -n '1,11p' secours.h; grep -n 'CreateThread\\|WritePrivateProfile' ini_groupe.h | head; grep -n 'g_dossier, sizeof(g_dossier)' casse.cpp"
# New since the zip of 17 Dec: the championship reads the names in the game's track folders and in your profiles' track folders
# (names only), the setup copies it makes per track, and the race against virtual riders and the sponsor deal, off online.
ev source-new "cd \$SRC/src && grep -n 'FindFirstFileA\\|FindNextFileA' casse.cpp setuppilot/*.c; grep -n 'courseVirtuelle\\|enLigne()' casse.cpp | head -60; cd .. && git log --format='%h %ad %s' --date=iso 196a659c616a81eb6316b8725d4f56ad494627ff..HEAD && git diff --stat 196a659c616a81eb6316b8725d4f56ad494627ff HEAD | tail -40"
