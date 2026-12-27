#!/usr/bin/env bash
# Game Integration 0.66.2 by Frostn1 (MIT): FrostMod's code as one game plugin. Run it with a folder that holds
# GameIntegration.zip and, from the same release (https://github.com/Frostn1/frostmod/releases/tag/v0.66.2), SHA256SUMS and
# frostmod.dll, and a clone of https://github.com/Frostn1/frostmod with its tags:
#   lab/evidence/game-integration-0.66.2/run.sh <release folder> <clone>
# The zip on its mxb-mods.com page (https://mxb-mods.com/wp-content/uploads/2026/12/1798361829-gameintegration.zip) is the
# same file under another name. Needs unzip, binutils, osslsigncode, openssl, curl, git, python3.
. "$(dirname "$0")/../ev.sh"
T=151cf004ad573ec6ffa998d9e8e785aa02d2954e
UNZ="mkdir -p \$W/x && unzip -q -o GameIntegration.zip -d \$W/x"
# The files with their SHA-256, the release's own list of hashes, and which files are the same bytes.
ev files "sha256sum GameIntegration.zip; $UNZ && (cd \$W/x && find . -type f | sort | xargs sha256sum); echo '== the release SHA256SUMS'; grep -E 'GameIntegration.zip|gi.dlo|frostmod.dl' SHA256SUMS; cmp frostmod.dll \$W/x/gi.dlo && echo 'gi.dlo: same bytes as frostmod.dll'"
ev mxb-mods "curl -sSL -A mxb-facts-fetch/1.0 https://mxb-mods.com/game-integration/ -o \$W/p.html; grep -oE 'https://mxb-mods.com/wp-content/uploads/[^\"]*gameintegration.zip' \$W/p.html | sort -u; curl -sSL -A mxb-facts-fetch/1.0 https://mxb-mods.com/wp-content/uploads/2026/12/1798361829-gameintegration.zip | sha256sum; python3 -Ic 'import re,sys,html;t=open(sys.argv[1],encoding=\"utf-8\").read();t=re.sub(r\"(?s)<(script|style).*?</\\1>\",\"\",t);t=html.unescape(re.sub(r\"<[^>]+>\",\"\\n\",t));print(\"\\n\".join(l.strip() for l in t.split(\"\\n\") if re.search(r\"one file in your plugins|crash|NVIDIA|nvthreadopt|remove it|update itself|MXBFix|MXB App|stay on your PC|AI tools|Hides|Reload|Free plugin\",l)))' \$W/p.html"
ev readme "$UNZ && cat \$W/x/README.txt"
# The code signature, checked with osslsigncode against Microsoft's Identity Verification root (the signer's lines only).
ev signature "$UNZ && curl -sSL -A mxb-facts-fetch/1.0 -o \$W/root.crt 'http://www.microsoft.com/pkiops/certs/Microsoft%20Identity%20Verification%20Root%20Certificate%20Authority%202020.crt' && openssl x509 -inform DER -in \$W/root.crt -out \$W/root.pem && osslsigncode verify -CAfile \$W/root.pem -TSA-CAfile \$W/root.pem -in \$W/x/gi.dlo 2>&1 | grep -E 'Subject: .*CN=Creste|Issuer : .*CS (AOC|EOC)|Timestamp time|^Signature verification: |^Succeeded|^Failed' | sed -E 's/^\\s+//; s#^Subject: .*(CN=Creste[^/]*).*#Subject: \\1#' | sort -u"
ev privileges "$UNZ && privileges.py \$W/x/gi.dlo"
ev assets "$UNZ && assets.py \$W/x"
ev imports "$UNZ && iat.py \$W/x/gi.dlo | grep -iE 'CreateRemoteThread|WriteProcessMemory|OpenProcess|WinHttp|ws2_32|Reg(Set|Create|Delete|Open)|GetAsyncKeyState|GetForegroundWindow|SendInput|keybd|SetWindowsHookEx|VirtualProtect|MoveFileEx|CopyFile|DeleteFile|CreateHardLink|ShellExecute|SetUnhandledExceptionFilter|AddVectored|CreateFileMapping|OpenFileMapping|CreateProcess|SetWindowLongPtr|Crypt' | sed 's/^ *//' | sort -u"
# What the README and the licence file in the zip credit, next to what the source compiles into the plugin.
ev credits "$UNZ && echo '== names in the zip'\"'\"'s text files'; for n in MinHook ImGui stb_ 'Roboto'; do printf '%s: ' \"\$n\"; grep -il \"\$n\" \$W/x/*.txt | xargs -rn1 basename | tr '\\n' ' '; echo; done; echo '== names in gi.dlo'; strings -n 5 \$W/x/gi.dlo | grep -E 'Dear ImGui [0-9]|^RobotoMono|ProggyClean' | sort -u | head; echo '== NOTICE and THIRD-PARTY-LICENSES.txt at the commit'; cd \$SRC; for f in NOTICE THIRD-PARTY-LICENSES.txt; do for n in MinHook ImGui Roboto; do printf '%s, %s: ' \$f \$n; git show $T:\$f | grep -ic \"\$n\"; done; done"
ev source "cd \$SRC && git rev-parse v0.66.2^{commit} && git log --format='%H %cs %s' 31089db147854a4120cab6e0113d19ff670bf1bb..$T && echo '== the plugin and MinHook in CMakeLists.txt' && git show $T:CMakeLists.txt | grep -nE -A4 'FetchContent_Declare\\($|add_library\\(frostmod |set\\(IMGUI|gi\\.dlo' && echo '== licence' && git show $T:LICENSE | head -4"
# Searches of the plugin's own source files at the commit (the launcher, Animate, FrostServer and the recorder are other programs).
SRCX="mkdir -p \$W/src && git -C \$SRC archive $T | tar -x -C \$W/src && cd \$W/src/src"
F='frostmod.cpp guards.cpp hookutil.cpp serverfilter.cpp crashreport.cpp nantrap.cpp'
ev search-network "$SRCX && grep -nE 'WinHttp(Open|Connect|OpenRequest)\\(|socket\\(|bind\\(|listen\\(|INADDR|g_msgPort\\{|kMsgMaxFail =|selfupdate' $F"
ev search-programs "$SRCX && grep -nE 'CreateProcessA?W?\\(|ShellExecute|frostmod_display|RegSetValue|RegCreateKey|LoadLibrary' $F nvthread.h"
ev search-files "$SRCX && grep -nE 'MoveFileExA?\\(|CopyFileA?\\(|DeleteFileA?\\(|RemoveDirectoryA?\\(|CreateHardLinkA\\(' $F"
ev search-standalone "$SRCX && grep -n 'g_standalone' frostmod.cpp && echo '== shared memory' && grep -nE 'CreateFileMappingA|OpenFileMappingA|Local\\\\\\\\' $F"
ev search-keys "$SRCX && grep -nE 'GetAsyncKeyState|GetForegroundWindow|SendInput|SetWindowsHookEx|SetWindowLongPtrW|WM_NULL|hkDi(State|Data)[AW]\\(' $F"
ev search-hooks "$SRCX && grep -nE 'InstallHook\\(|MH_CreateHook\\(|VirtualProtect\\(' $F"
ev search-defaults "$SRCX && grep -nE 'std::atomic<bool> +[a-zA-Z_]+(\\{| *= *)(true|false)' frostmod.cpp guards.cpp && echo '== NVIDIA setting' && grep -n 'mode = 1' nvthread.h"
ev search-crash "$SRCX && grep -nE 'SetUnhandledExceptionFilter|AddVectoredExceptionHandler' $F"
ev search-money "$SRCX && cd .. && grep -rniE 'ko-fi|patreon|paypal|donat|buymeacoffee' README.md docs src; $UNZ 2>/dev/null; true"
