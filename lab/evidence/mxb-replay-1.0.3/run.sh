#!/usr/bin/env bash
# MXB Replay 1.0.3 (closed source, no licence in the release). The folder holds mxb-replay-v1.0.3.zip and SHA256SUMS from
# https://github.com/Frostn1/mxb-replay-releases/releases/tag/v1.0.3. Second argument: a checkout of that repository (a README
# only) at 17f9df8c0754ba8301a1285cc840a99f766c0e4f.
# Ghidra 11.4.2 decompiles the programs (../DecompileAll.java; set GHIDRA to its support/analyzeHeadless): the functions
# are named by their address (FUN_...), as the release keeps no names but the exported ones.
# Needs GNU binutils, osslsigncode, curl, python3 and Java 21 for Ghidra.
. "$(dirname "$0")/../ev.sh"
GHIDRA="${GHIDRA:-analyzeHeadless}"; EV="$(cd "$OUT/.." && pwd)"; export GHIDRA EV
Z=mxb-replay-v1.0.3.zip
mkdir -p "$W/p" "$W/x"; python3 -I -m zipfile -e "$R/$Z" "$W/x"; find "$W/x" -type f -exec cp {} "$W/p/" \;
ev files "sha256sum -c SHA256SUMS; sha256sum $Z; cd \$W/p && sha256sum *"
ev readme "cat \$W/p/README.txt"
ev repo "cd \$SRC && git log --format='%ad %s' --date=short; git ls-files; cat README.md"
# The code signatures, checked with osslsigncode against Microsoft's Identity Verification root (the signer's lines only).
ev signature "curl -sSL -A mxb-facts-fetch/1.0 -o \$W/root.crt 'http://www.microsoft.com/pkiops/certs/Microsoft%20Identity%20Verification%20Root%20Certificate%20Authority%202020.crt' && openssl x509 -inform DER -in \$W/root.crt -out \$W/root.pem; cd \$W/p; for f in *.exe *.dll; do echo \"== \$f\"; osslsigncode verify -CAfile \$W/root.pem -TSA-CAfile \$W/root.pem -in \$f 2>&1 | grep -iE 'Subject: .*Creste|Timestamp time|Signature verification|Succeeded|digest'; done"
ev privileges "privileges.py $Z"
ev imports "cd \$W/p; for f in *.exe *.dll; do echo \"== \$f: libraries\"; objdump -p \$f | grep 'DLL Name'; echo '== calls that reach the network, other programs, the registry, the keyboard or windows'; iat.py \$f | grep -iE 'CreateRemoteThread|ProcessMemory|OpenProcess|OpenThread|SuspendThread|VirtualProtect|VirtualAlloc|CreateProcess|ShellExec|WinHttp|Internet|ws2_32|socket|Reg(Set|Create|Delete|Open|Get|Query)|GetAsyncKeyState|GetForegroundWindow|SendInput|keybd|SetWindowsHook|FileMapping|NamedPipe|DeleteFile|CopyFile|MoveFile'; done"
ev strings "cd \$W/p; for f in *.exe *.dll; do echo \"== \$f\"; strings -n 6 \$f | grep -iE 'http|plugins|inject|install|mxbikes|FrostMod|FrostReplay|MinHook|MIT License|glyph|signature|unavailable|resolve' | sort -u | cut -c1-200; done; echo '== names of libraries or licences in README.txt'; grep -iE 'minhook|licen[sc]e|credit' README.txt || echo none"
ev money "cd \$W/p; { cat README.txt; for f in *.exe *.dll; do strings -n 5 \$f; strings -el -n 5 \$f; done; } | grep -iE 'patreon|paypal|ko-?fi|donat|premium|buymeacoffee' || echo none"
# Decompiled with Ghidra: the count of functions, then the functions the card lines read, as Ghidra writes them. DEC names a
# folder that holds the files of an earlier run (dec-<program>.c), to skip the minutes this takes.
for f in "$W"/p/*.exe "$W"/p/*.dll; do b=$(basename "$f"); if [ -n "${DEC:-}" ]; then cp "$DEC/dec-$b.c" "$W/"; continue; fi; mkdir -p "$W/g-$b"; "$GHIDRA" "$W/g-$b" p -import "$f" -scriptPath "$EV" -postScript DecompileAll.java "$W/dec-$b.c" -deleteProject > "$W/ghidra-$b.log" 2>&1 || true; done
ev decompile "cd \$W; for f in dec-*.c; do echo \"\$f: \$(grep -c '^// ==== ' \$f) functions\"; done"
fn() { local n=$1 p=$2; shift 2; ev "dec.$n" "for f in $*; do awk -v n=\"\$f\" '/^\\/\\/ ==== /{p=(\$3==n)} p' \$W/dec-$p.c; done"; }
# The program: loading the plugin into the running game; the folder it installs to and the old copy it removes.
fn inject frostreplay.exe FUN_140001920
fn install frostreplay.exe FUN_1400025e0
# The plugin: its hooks, finding the camera by instruction patterns, the keys it reads, the saved paths, the status file.
fn hooks frostreplay.dll FUN_180008920
fn patterns frostreplay.dll FUN_18000c4b0
fn keys frostreplay.dll FUN_18000bad0
fn slots frostreplay.dll FUN_180009880 FUN_18000b8f0
fn take frostreplay.dll FUN_180010510
fn positions frostreplay.dll RaceTrackPosition SpectateCameras
