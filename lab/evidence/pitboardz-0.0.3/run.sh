#!/usr/bin/env bash
# Pitboardz 0.0.3 by Maximus True (MIT). The folder holds pitboardz.exe, from
# https://github.com/MaximusTrue/Pitboardz-Public/releases/tag/v0.0.3. Second argument: a checkout of that repository at
# c4ca763628dc704ca76648fc35f9d5af2281f988. INST (a folder) holds what the program installs (pitboardz.dlo, soft_oal.dll;
# ../../results/pitboardz-0.0.3/install-test.sh installs it). Needs GNU binutils, Go (go version -m), curl and python3.
. "$(dirname "$0")/../ev.sh"
INST="$(cd "${INST:?a folder with the installed pitboardz.dlo and soft_oal.dll}" && pwd)"; export INST
ev files "sha256sum pitboardz.exe; cd \$INST && sha256sum pitboardz.dlo soft_oal.dll; echo '== the copies in the repository'; cd \$SRC && git ls-files mod | xargs -d '\n' sha256sum"
# What the program and the plugin were built from: the revision is not in the public repository.
ev buildinfo "for f in pitboardz.exe \$INST/pitboardz.dlo; do go version -m \$f | sed \"s|^\$INST/||\"; done; echo '== that revision in the public repository'; cd \$SRC && git cat-file -t fd1f2263e3c3278d7a24594707bf10fab340ce26; git rev-list --all --count; find . -name go.mod -o -name go.sum -o -path '*.github*' | grep -v '^./.git/'"
# Source files named in the plugin, against the public source.
ev source-compare "nm \$INST/pitboardz.dlo | grep -oE '[A-Za-z0-9_./-]*(audio|installer|updater)[A-Za-z0-9_.]*' | sort -u | head -40; strings -n 6 \$INST/pitboardz.dlo | grep -oE '[A-Za-z0-9_./-]+/src/[a-z/_]+\\.go' | sort -u | grep -vE '^/(opt|usr)/' | cut -c1-120; echo '== in the public source'; cd \$SRC && git ls-files src; grep -rliE 'soft_oal|alcReopen|audio' src"
ev installer "nm pitboardz.exe | grep -oE 'main\\.[A-Za-z.]+' | sort -u; strings -n 6 pitboardz.exe | grep -oiE 'libraryfolders\\.vdf|Software.{0,3}Valve.{0,3}Steam|SteamPath|InstallPath|backup|\\.bak|steam://[a-z/0-9]+' | sort | uniq -c"
ev audio "strings -n 6 \$INST/pitboardz.dlo | grep -E '^(soft_oal|alc[A-Z][A-Za-z]+SOFT|alcGet(CurrentContext|ContextsDevice))' | sort -u; strings -n 6 \$INST/pitboardz.dlo | grep -oE '(Audio|audio|audio device)[ :][A-Za-z =:%]{6,70}' | sort -u | head -20"
ev imports "objdump -p \$INST/pitboardz.dlo | sed -n '/DLL Name/,/^\$/p' | awk '/DLL Name/{print \$3} /^\\t[0-9a-f]+/ && NF==4{print \"  \"\$NF}' | head -120; echo '== exports'; objdump -p \$INST/pitboardz.dlo | awk '/Ordinal.Name Pointer/{p=1;next} p && !/DIR64/ && /\\[/{print \$NF}'"
ev openal "strings -n 6 \$INST/soft_oal.dll | grep -E 'OpenAL Soft|^1\\.[0-9]+\\.[0-9]+|ALSOFT [0-9]' | sort -u | head"
ev signature "for f in pitboardz.exe \$INST/pitboardz.dlo; do echo \"== \${f##*/}\"; osslsigncode verify -in \$f 2>&1 | grep -iE 'signature|Succeeded|Failed'; done"
ev urls "{ strings -n 8 pitboardz.exe; strings -n 8 \$INST/pitboardz.dlo; } | grep -oE 'https?://[A-Za-z0-9./?=_-]{6,90}' | sort -u | grep -vE 'golang|go\\.dev|sqlite|w3\\.org' | head -40; echo '== in the source'; cd \$SRC && grep -rnE 'https?://|exec\\.Command|net\\.Listen' src"
ev keys "cd \$SRC && grep -rnE 'GetAsyncKeyState|getAsyncKeyState|GetForegroundWindow|SetWindowsHookEx|SendInput|VirtualProtect|ReadProcessMemory|WriteProcessMemory|SetUnhandledExceptionFilter|cursorEnabled' src"
ev writes "cd \$SRC && grep -rnE 'os\\.(Create|OpenFile|WriteFile|Mkdir|MkdirAll|Remove|Rename|CreateTemp)' src"
ev credits "cd \$SRC && grep -rn -i 'mxbmrp3' src README.md; grep -n -iE 'credit|thanks|based on|licen[cs]e' README.md"
ev strings-money "{ strings -n 6 pitboardz.exe; cat \$SRC/README.md; } | grep -oiE '.{0,30}(patreon|paypal|ko-?fi|donat|premium|buymeacoffee|webshop).{0,30}'"
