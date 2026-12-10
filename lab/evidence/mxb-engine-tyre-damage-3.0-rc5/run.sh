#!/usr/bin/env bash
# MXB Engine & Tyre Damage 3.0 RC5 (cross6200), which includes SetupPilot MX. The folder holds
# 1796898442-mxb-engine-tyre-damage-3.0-rc5.zip, the file its mxb-mods.com page offers:
# https://mxb-mods.com/wp-content/uploads/2026/11/1796898442-mxb-engine-tyre-damage-3.0-rc5.zip, the same bytes as
# MXB_Engine_Tyre_Damage_3.0_RC5.zip on its GitHub release v3.0-rc5. This script unpacks it into the same folder.
# The source is public under the GPL-3.0 since this release: https://github.com/anthony-dupont02/mxb-engine-tyre-damage,
# tag v3.0-rc5 = commit dda9e3c3902a0ac35ce006062cdff7342bcc84e6. Give a full clone checked out at that commit as the
# second argument: run.sh <folder> <checkout>. The rebuild below needs Ubuntu 24.04's MinGW-w64 packages at the versions
# rebuild.txt names, cmake, g++ and python3.
. "$(dirname "$0")/../ev.sh"
Z=1796898442-mxb-engine-tyre-damage-3.0-rc5.zip; V=MXB_Engine_Tyre_Damage_3.0_RC5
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
# The source: the commit the tag names, the public history up to it, and every program file in the repository.
ev source-commit "cd \$SRC && git rev-parse HEAD && git tag --points-at HEAD && git log --format='%H %ad %s' --date=short"
ev source-programs "cd \$SRC && git ls-files -z | xargs -0 file | grep -iE 'PE32|executable|ELF|Mach-O|archive|zip'; echo '(end of list)'"
# T4: the release rebuilt from the tag, offline (no network), with scripts/compiler.sh as the workflow runs it, then
# its zip and both plugins compared with the release's.
ev rebuild "dpkg -l | grep -E 'mingw-w64' | awk '{print \$2, \$3}'; cp -a \$SRC \$W/src && cd \$W/src && unshare -rn env -i PATH=/usr/bin:/bin HOME=\$W bash scripts/compiler.sh '3.0 RC5' 2>&1 | tail -4; sha256sum dist/*.zip; cd \$OLDPWD && sha256sum $Z $V/plugins/mxb_engine_damage.dlo $V/plugins/mxb_engine_damage.dli; cmp $Z \$W/src/dist/MXB_Engine_Tyre_Damage_3.0_RC5.zip && echo 'zip: identical'; cmp $V/plugins/mxb_engine_damage.dlo \$W/src/build-win/mxb_engine_damage.dlo && echo 'dlo: identical'; cmp $V/plugins/mxb_engine_damage.dli \$W/src/build-win/mxb_engine_damage.dli && echo 'dli: identical'"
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
ev imports-absent "iat.py dlo dli | grep -iE 'ws2_32|wsock|wininet|winhttp|urlmon|advapi32|Reg[A-Z]|CreateProcess|ShellExecute|WinExec|SendInput|keybd_event|mouse_event|SetWindowsHookEx|WriteProcessMemory|ReadProcessMemory|CreateRemoteThread|SetUnhandledExceptionFilter'; echo '(end of list)'"
ev strings-urls "{ strings -n 5 dlo dli; strings -el -n 5 dlo dli; } | grep -niE 'https?://|www\\.|\\.(com|net|org|io)\\b'; echo '(end of list)'"
# The same calls, and those that open another process, change memory protection, catch every crash or load a library,
# searched in the plugins' own source: only LoadLibraryA (XInput, in the controller plugin) is there; the rest that the
# import tables list come from the MinGW-w64 runtime linked in.
ev source-calls "cd \$SRC && grep -rnE 'ws2_32|wininet|winhttp|urlmon|socket\\(|InternetOpen|WinHttp|URLDownload|CreateProcess|ShellExecute|WinExec|system\\(|SendInput|keybd_event|SetWindowsHookEx|WriteProcessMemory|ReadProcessMemory|OpenProcess|VirtualProtect|Reg[A-Z][a-zA-Z]+\\(|LoadLibrary|SetUnhandledExceptionFilter|AddVectored|SuspendThread|SetThreadContext' src pont_bridge; echo '(end of list)'"
ev import-callers "for f in dlo dli; do echo \"== \$f\"; objdump -d --no-show-raw-insn \$f | awk '/^[0-9a-f]+ <.*>:\$/{fn=\$2} /__imp_(OpenProcess|SetThreadContext|SuspendThread|VirtualProtect|AddVectoredExceptionHandler|LoadLibraryA|LoadLibraryW)>/{match(\$0,/<__imp_[^>]+>/); print fn, substr(\$0,RSTART,RLENGTH)}' | sort | uniq -c; done"
# Files the plugins copy, move or delete, in the source.
ev source-file-calls "cd \$SRC && grep -rnE 'CopyFileA|MoveFileA|DeleteFileA|RemoveDirectoryA|copier_dossier\\(' src; echo '(end of list)'"
# Words about online play or servers in either plugin.
ev online-words "strings -n 5 dlo dli | grep -niE 'online|en ligne|serveur|server|multijoueur|multiplayer'; echo '(end of list)'"
ev bridge-header "grep -v '^\\s*\$' $V/pont_bridge/mxb_engine_damage_bridge.h | cat -n"
ev bridge-readme "cat -n $V/pont_bridge/LISEZMOI_PONT_BRIDGE.txt"
ev analyser-page "grep -noE 'https?://[^\"'\\'' )<>]+|fetch\\(|XMLHttpRequest|WebSocket|sendBeacon|localStorage\\.[a-zA-Z]+\\([^)]*\\)|indexedDB|document\\.cookie|eval\\(|new Function|<iframe|<form|window\\.open|<script src' '$V/SetupPilot MX - Analyseur.html'; echo '(end of list)'"
ev mxb-mods "for p in 199033; do curl -sS -A 'mxb-facts-fetch/1.0' \"https://mxb-mods.com/wp-json/wp/v2/posts/\$p?_fields=link,date,modified,title,content\" | python3 -I -c 'import json,sys,re,html;d=json.load(sys.stdin);print(d[\"link\"],d[\"date\"],d[\"modified\"],d[\"title\"][\"rendered\"]);t=html.unescape(re.sub(\"<[^>]+>\",\"\\n\",d[\"content\"][\"rendered\"]));print(\"\\n\".join(l.strip() for l in t.splitlines() if l.strip()))'; done; for u in https://mxb-mods.com/mxb-engine-tyre-damage-2/; do echo \"== buttons on \$u\"; curl -sS -A 'mxb-facts-fetch/1.0' \$u | grep -oE 'href=\"[^\"]+\\.zip\"' | sort -u; done"
money dlo dli $V/README_EN.txt $V/LICENCE.txt
# T3: the build attestations for the zip and both plugins in Sigstore's public log, by SHA-256: who signed each (the
# workflow, repository, commit and ref from the signing certificate), and the GitHub Actions run.
ev attestation "rekor.py ebf2fb6052adbb7af4c08dd69d3cceb808b55cb8ab2735df2d953af1a289d764 a7403bd90f05e79e7c991952f626f1ae061746aaa48f4f622f9126722dbdc728 95ca7dd772eb7d5eb44d66065978deb8574392ee3988b7c1b9982ffd90bafbf4"
# D10: the size of the shared block the plugin creates (CreateFileMappingA's size argument, 0x140 = 320 bytes), in the
# built plugin's ouvrirPont.
dis dlo 373625918 37362595f
