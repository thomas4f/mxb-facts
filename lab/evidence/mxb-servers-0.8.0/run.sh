#!/usr/bin/env bash
# MXB Servers 0.8.0 (a Tauri app; closed source, no licence in the release). The folder holds MXB-Servers-0.8.0-x64.exe and
# latest.json from https://github.com/Frostn1/mxbserver-releases/releases/tag/msm-v0.8.0. Second argument: a checkout of that
# repository (release workflow and docs, no source) at f0bb1b20f46edc4fff71d94f724abea8e102692c.
# Needs 7-Zip, GNU binutils, osslsigncode, curl, python3 with brotli (tauri_extract.py) and cryptography (minisig.py).
. "$(dirname "$0")/../ev.sh"
export T="$(cd "$OUT/../../.." && pwd)/tools"
mkdir -p "$W/p" "$W/ui"; 7z x -y -o"$W/p" "$R/MXB-Servers-0.8.0-x64.exe" > /dev/null; python3 -I "$T/tauri_extract.py" "$W/p/MXB Servers.exe" "$W/ui" > /dev/null
# around <file> <text> <before> <after>: the first place the text stands in the file, with what is around it.
cat > "$W/around.py" <<'P'
import re, sys
f, b, a = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
t = open(f, 'rb').read()
t = ' '.join(m.decode() for m in re.findall(rb'[\t\n\r\x20-\x7e]{6,}', t)) if f.endswith('.exe') else t.decode('utf-8', 'replace')
for s in sys.argv[4:]:
    i = t.find(s); print(f'== {s}'); print(t[max(0, i - b):i + a].replace('\r', '').replace('\n', ' ') if i >= 0 else 'none')
P
export UI="$(ls "$W"/ui/assets/index-*.js)"
ev files "sha256sum *.exe latest.json; cd \$W/p && find . -type f -print0 | sort -z | xargs -0 sha256sum; cd \$W/ui && find . -type f | sort | xargs sha256sum"
ev signature "curl -sSL -A mxb-facts-fetch/1.0 -o \$W/root.crt 'http://www.microsoft.com/pkiops/certs/Microsoft%20Identity%20Verification%20Root%20Certificate%20Authority%202020.crt' && openssl x509 -inform DER -in \$W/root.crt -out \$W/root.pem; for f in MXB-Servers-0.8.0-x64.exe \"\$W/p/MXB Servers.exe\"; do echo \"== \$(basename \"\$f\")\"; osslsigncode verify -CAfile \$W/root.pem -TSA-CAfile \$W/root.pem -in \"\$f\" 2>&1 | grep -iE 'Subject: .*Creste|Timestamp time|Signature verification|Succeeded|digest'; done"
ev privileges "privileges.py MXB-Servers-0.8.0-x64.exe"
# The update signature in latest.json, against the key inside the program.
ev updater "K=\$(strings -n 40 \"\$W/p/MXB Servers.exe\" | grep -oE 'dW50cnVzdGVkIGNvbW1lbnQ6[A-Za-z0-9+/=]+' | head -1 | base64 -d 2>/dev/null | grep -oE 'RW[A-Za-z0-9+/=]{54}'); echo \"key in the program: \$K\"; python3 -I -c \"import json;print(json.load(open('latest.json'))['platforms']['windows-x86_64']['signature'])\" | base64 -d > \$W/s.minisig; minisig.py \"\$K\" MXB-Servers-0.8.0-x64.exe \$W/s.minisig; python3 -I \$W/around.py \$UI 250 1500 'msm-dismissed-update'"
ev imports "for f in \"\$W/p/MXB Servers.exe\"; do iat.py \"\$f\" | grep -iE 'CreateRemoteThread|ProcessMemory|OpenProcess|SetWindowsHook|GetAsyncKeyState|SendInput|keybd|CreateProcess|ShellExecute|Cred(Write|Read|Delete)|listen|connect'; done"
# What its window asks the program to do, by name.
ev commands "grep -oE '[^A-Za-z0-9_][A-Z]\\(\"[a-z]+(_[a-z]+)+\"' \$UI | grep -oE '[a-z_]+\"' | tr -d '\"' | sort -u"
ev urls "strings -n 8 \"\$W/p/MXB Servers.exe\" | grep -oE 'https?://[A-Za-z0-9./_-]*(mxbsecure|github|127\\.0\\.0\\.1)[A-Za-z0-9./_:-]*' | sort -u; grep -oE 'https?://[A-Za-z0-9./_-]+' \$UI | grep -vE 'w3\\.org|react' | sort -u"
ev ssh "python3 -I \$W/around.py \"\$W/p/MXB Servers.exe\" 250 500 'StrictHostKeyChecking'"
ev agent "python3 -I \$W/around.py \"\$W/p/MXB Servers.exe\" 400 700 'SHA256SUMS has no entry' 'match its SHA-256' ' -Verb RunAs' \"Windows didn't allow\"; python3 -I \$W/around.py \$UI 100 500 'Installs the mxb-agent service' 'The agent serves HTTPS'"
ev frostserver "python3 -I \$W/around.py \$UI 100 1100 'Off unless you turn it on' \"A dinput8.dll that FrostServer didn't\""
ev publish "python3 -I \$W/around.py \$UI 100 2600 'function ed(e){const t=[...e.rounds]'; python3 -I \$W/around.py \$UI 200 700 'Publish to mxbsecure.com' '=e=>!!e&&e.publish.enabled' 'enabled:!1,slug:\"\"'"
ev hosted "python3 -I \$W/around.py \"\$W/p/MXB Servers.exe\" 500 900 'Steam sign-in failed'; python3 -I \$W/around.py \$UI 100 700 'Sign in with Steam to add your hosted' 'hosted_sign_in'"
ev config "python3 -I \$W/around.py \$UI 100 500 'Saving a backup, applying' 'Saving a backup, checking' 'Tokens and passwords stay'; python3 -I \$W/around.py \"\$W/p/MXB Servers.exe\" 100 500 'Win32_Process' 'The server did not reload the new settings'"
ev tracks "python3 -I \$W/around.py \"\$W/p/MXB Servers.exe\" 200 400 'This is a protected track package' 'GitHub has no successful main build'"
ev notices "grep -oE '@license [A-Za-z][^*]{0,60}' \$UI | sort -u | head; echo '== licence or credits named for its users in the window'; grep -oiE '.{0,40}(third.party|acknowledg|open.source licen).{0,40}' \$UI | head -5 || true; ls \$W/ui/assets | sed -E 's/-(cyrillic|latin|vietnamese|symbols|greek).*//' | sort | uniq -c | head"
ev money "{ strings -n 5 \"\$W/p/MXB Servers.exe\"; cat \$UI; } | grep -oiE '.{0,30}(patreon|paypal|ko-?fi|donat|buymeacoffee|per month|pricing).{0,30}' | head || true"
