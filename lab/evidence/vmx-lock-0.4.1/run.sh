#!/usr/bin/env bash
# vmx-lock 0.4.1 by Virtual MX Studios (no licence found; closed source: commands on the release files). The folder holds
# vmxl-setup.exe and vmx-lock.zip, the two downloads of https://lock.mxbikes-shop.com/download/. That site answers our
# User-Agent with 403, so the maintainer downloaded both by hand in a browser on 1 Jan 2027; their hashes match the ones that page gives.
# The programs are native 64-bit code without function names; Ghidra 11.3.2 decompiles them (../DecompileAll.java; set GHIDRA to
# its support/analyzeHeadless), and a function is named after its address. What the plugin does to open locked mods is not
# shown here (rule 9). Needs GNU binutils, file, unzip, python3 and Java 21 for Ghidra.
. "$(dirname "$0")/../ev.sh"
GHIDRA="${GHIDRA:-analyzeHeadless}"; EV="$(cd "$OUT/.." && pwd)"; OUTD="$OUT"; export GHIDRA EV OUTD; PATH="$OUT:$PATH"
(cd "$R" && rm -rf x && mkdir x && unzip -q -o vmx-lock.zip -d x)
cd "$R/x"; R="$R/x"
ln -sf ../vmxl-setup.exe vmxl-setup.exe; ln -sf plugins/vmxl.dlo vmxl.dlo
ev files "sha256sum ../vmxl-setup.exe ../vmx-lock.zip; unzip -l ../vmx-lock.zip; find . -type f | sort | xargs -d '\n' sha256sum"
ev file "file -L vmxl-setup.exe dinput8.dll vmxl.dlo README.txt"
ev docs "tr -d '\r' < README.txt"
# The installer carries the same two files the zip holds: its two embedded resources, compared byte for byte.
ev setup-payload "python3 -I -c \"import hashlib; s=open('vmxl-setup.exe','rb').read(); [print(f, 'found whole inside vmxl-setup.exe at byte', s.find(open(f,'rb').read())) for f in ('dinput8.dll','vmxl.dlo')]\""
ev signature "for f in vmxl-setup.exe dinput8.dll vmxl.dlo; do objdump -p \$f | grep -E 'file format|Time/Date|Security Directory'; done"
pe vmxl-setup.exe
ev exports "for f in dinput8.dll vmxl.dlo; do echo \"== \$f\"; objdump -p \$f | sed -n '/Ordinal\/Name Pointer/,/^\$/p'; objdump -p \$f | grep 'DLL Name'; done"
# Imports a program would need to start programs, write the registry, control or read another process, hook or send input, share
# memory, install a service, load at start-up or catch the game's crashes; and ShellExecute, with what the plugin opens.
ev imports-absent "for f in vmxl-setup.exe dinput8.dll vmxl.dlo; do echo \"== \$f\"; iat.py \$f | grep -iE 'SendInput|keybd_event|mouse_event|SetWindowsHookEx|GetAsyncKeyState|GetKeyState|WriteProcessMemory|ReadProcessMemory|OpenProcess|CreateRemoteThread|CreateProcess|WinExec|ShellExecute|Reg[A-Z][A-Za-z]*(Key|Value)|CreateFileMapping|CreateNamedPipe|OpenService|CreateService|AddVectoredExceptionHandler|SetUnhandledExceptionFilter|GetTempPath|CopyFile|CoCreateInstance'; done; echo '(end of list)'"
ev strings-urls "for f in vmxl-setup.exe dinput8.dll vmxl.dlo; do echo \"== \$f\"; { strings -n 6 \$f; strings -el -n 6 \$f; } | grep -E 'https?://|lock\\.mxbikes|^/v1/(plugin|swaps)|^wss?:'; done"
ev strings-settings "strings -n 4 vmxl.dlo | grep -nxE 'updates|settings|sharing|bikes|enabled|reload|coming_soon|server|max_riders|test_swap|seen|dedicated|-testing|.*swaps\\.ini|.*vmx-lock(-2)?\\.log'"
ev strings-setup "strings -el -n 6 vmxl-setup.exe | sed -n '/^.mxbikes.exe/,/^Uninstall/p'"
ev strings-checks "strings -n 6 vmxl.dlo | grep -nE 'signature (not )?found|unexpected (control|file record|instruction|size|call|write|count)|hasn.t been checked|already (replaced|changed|patched)|already replaced|beta21|tables disagree|swaps are off|shown with|sharing: |riders. swaps'"
ev strings-messages "strings -n 6 vmxl.dlo | grep -nE 'Steam|PC|out of date|is out|Download it, close|Open the (browser|download)'"
ev strings-thirdparty "for f in vmxl-setup.exe dinput8.dll vmxl.dlo; do { strings -n 6 \$f; strings -el -n 6 \$f; } | grep -iE 'copyright|licen[cs]ed|zlib|stb_|imgui|miniz|lodepng|openssl|mbedtls|sodium|nlohmann|minhook|detours|curl' | grep -v 'licen[cs]e server' | sort | uniq -c; done; echo '(end of list)'"
ev privileges "privileges.py vmxl-setup.exe dinput8.dll vmxl.dlo"
ev assets "assets.py ."
money vmxl-setup.exe dinput8.dll vmxl.dlo README.txt
# Decompiled with Ghidra, outside the repository: how many functions each program has.
ev decompile "mkdir -p \$W/gp; for f in ../vmxl-setup.exe dinput8.dll plugins/vmxl.dlo; do n=\$(basename \$f); \"\$GHIDRA\" \$W/gp p -import \$PWD/\$f -scriptPath \$EV -postScript DecompileAll.java \$W/\$n.c -deleteProject > \$W/\$n.log 2>&1; echo \"\$n: analyzeHeadless exit \$?, \$(grep -c '^// ==== ' \$W/\$n.c) functions\"; done"
# What those functions do is written in words in code.py; none of the code itself is kept here.
ev code "code.py \$W"
ev loader-text "strings -el -n 5 dinput8.dll | grep -iE 'dinput8|vmxl|plugins'"
# What that loading function reads, in the demo's mxbikes.exe: model, paint and sounds (gfx.cfg, .pnt, sfx.cfg), no physics file.
ev loadbike "loadbike.py \"\$OUTD/../../real-game/cache/mxbikes/beta21g/game/mxbikes.exe\""
# The installer's /install and /uninstall on a made-up game folder, and its window (setup.png).
ev install-test "\$OUTD/install-test.sh ../vmxl-setup.exe"
# The rides in the real game demo (lab/results/vmx-lock-0.4.1/).
ev runs "cd \"\$OUTD/../../results/vmx-lock-0.4.1\" && for r in baseline ride server; do echo \"== \$r: steps\"; grep -E 'event|to-track|ride' \"\$r/host.log\"; done; for r in ride server; do echo \"== files \$r added, against the baseline\"; diff <(sed -E 's/textures\/[0-9a-z]{8}\$/textures\/<id>/' baseline/files.diff | sort -u) <(sed -E 's/textures\/[0-9a-z]{8}\$/textures\/<id>/' \$r/files.diff | sort -u) | grep '^[<>]'; done; echo '== network: remote addresses'; for r in baseline ride server; do echo \"-- \$r\"; grep -oE 'sin_port=htons\([0-9]+\), sin_addr=inet_addr\(\"[0-9.]+\"\)|No internet.*' \$r/network.txt | sort | uniq -c; done; echo '== loaded'; grep -iE 'vmx|dinput8|winhttp' ride/loaded.txt"
