#!/usr/bin/env bash
# Spectra 0.3.2 Alpha by Frost (no licence found; closed source: commands on the release files). The folder holds
# Spectra-alpha-0.3.2.zip, the download on https://mxbsecure.com/spectra; the zip on its mxb-mods.com page
# (https://mxb-mods.com/wp-content/uploads/2026/12/1798387078-spectra-alpha-0.3.2.zip) is the same file under another name.
# Ghidra 11.4.2 decompiles the programs (../DecompileAll.java; set GHIDRA to its support/analyzeHeadless): the functions
# are named by their address (FUN_...), as the release keeps no names but the exported ones.
# Needs GNU binutils, osslsigncode, openssl, curl, python3 and Java 21 for Ghidra.
. "$(dirname "$0")/../ev.sh"
GHIDRA="${GHIDRA:-analyzeHeadless}"; EV="$(cd "$OUT/.." && pwd)"; export GHIDRA EV
Z=Spectra-alpha-0.3.2.zip
mkdir -p "$W/x"; python3 -I -m zipfile -e "$R/$Z" "$W/x"
# The six programs, each beside the others under its own name.
mkdir -p "$W/p"; (cd "$W/x" && cp spectra-setup.exe modules/core/0.3.2/spectra.dlo modules/core/0.3.2/spectra_menu.dlo modules/tellus/0.2.3/tellus.dlo modules/rtx/0.2.1/rtx.dlo modules/animate/0.65.0/animate.dlo "$W/p/")
ev files "sha256sum $Z; cd \$W/x && find . -type f | sort | xargs -d '\n' sha256sum; echo '== each file against its SHA-256 in modules.tsv'; awk -F'\t' '\$1==\"module\"{v[\$2]=\$3} \$1==\"file\"{f=\$3; gsub(/\\\\/,\"/\",f); print \$4\"  modules/\"\$2\"/\"v[\$2]\"/\"f}' modules/modules.tsv | tr -d '\r' | sha256sum -c --quiet && echo 'all match'"
ev modules "cat \$W/x/modules/modules.tsv"
ev readme "cat \$W/x/README.txt"
ev mxb-mods "curl -sSL -A mxb-facts-fetch/1.0 https://mxb-mods.com/wp-json/wp/v2/posts/203167 | python3 -I -c \"import html,json,re,sys;p=json.load(sys.stdin);print(p['link']);print('published',p['date_gmt'],'modified',p['modified_gmt']);print(html.unescape(p['title']['rendered']));print(html.unescape(re.sub(r'<[^>]+>','',p['content']['rendered'])).strip())\"; curl -sSL -A mxb-facts-fetch/1.0 https://mxb-mods.com/wp-content/uploads/2026/12/1798387078-spectra-alpha-0.3.2.zip | sha256sum"
# The updater's list, at the address the setup program names, next to the list in the zip.
ev feed "curl -sS -A mxb-facts-fetch/1.0 -w 'HTTP %{http_code}\n' -o \$W/feed.tsv https://get.mxbsecure.com/spectra/early/modules.tsv; date -u +%F; grep -P '^module\t' \$W/feed.tsv; cmp \$W/feed.tsv \$W/x/modules/modules.tsv && echo 'same as modules.tsv in the zip'"
# The code signatures, checked with osslsigncode against Microsoft's Identity Verification root (the signer's lines only).
ev signature "curl -sSL -A mxb-facts-fetch/1.0 -o \$W/root.crt 'http://www.microsoft.com/pkiops/certs/Microsoft%20Identity%20Verification%20Root%20Certificate%20Authority%202020.crt' && openssl x509 -inform DER -in \$W/root.crt -out \$W/root.pem; cd \$W/p; for f in *; do echo \"== \$f\"; osslsigncode verify -CAfile \$W/root.pem -TSA-CAfile \$W/root.pem -in \$f 2>&1 | grep -E 'Subject: .*CN=Creste|Issuer : .*CS (AOC|EOC)|Timestamp time|^Signature verification: |^Succeeded|^Failed' | sed -E 's/^\\s+//; s#^Subject: .*(CN=Creste[^/]*).*#Subject: \\1#' | sort -u; done"
ev privileges "privileges.py $Z"
ev assets "assets.py \$W/x"
ev imports "cd \$W/p; for f in *; do echo \"== \$f\"; iat.py \$f | grep -iE 'CreateRemoteThread|WriteProcessMemory|ReadProcessMemory|OpenProcess|OpenThread|WinHttp|ws2_32|Reg(Set|Create|Delete|Open|Get)|GetAsyncKeyState|GetForegroundWindow|SendInput|keybd|SetWindowsHookEx|VirtualProtect|MoveFileEx|CopyFile|DeleteFile|SHFileOperation|ShellExecute|AddVectored|CreateFileMapping|OpenFileMapping|CreateMutex|CreateProcess|SetWindowLongPtr|SetClipboardData|GetClipboardData|WinVerifyTrust|BCryptHash|CreateService' | sed 's/^ *//' | sort -u; done"
# Every web address in the programs, without those of the code signature.
ev strings-urls "cd \$W/p; for f in *; do echo \"== \$f\"; { strings -n 6 \$f; strings -el -n 6 \$f; } | grep -E 'https?://|lrclib|mxbsecure|127\\.0\\.0\\.1' | grep -vE 'microsoft\\.com|w3\\.org' | sort -u; done"
ev strings-thirdparty "cd \$W/p; for f in *; do echo \"== \$f\"; strings -n 6 \$f | grep -E 'Dear ImGui [0-9]|ProggyClean|ThorVG|thorvg|MinHook|MH_[A-Z]+_|zlib|miniz|Lottie' | sort -u | head -12; done; echo '== names in README.txt'; grep -ciE 'minhook|imgui|thorvg|licen[cs]e|credit' \$W/x/README.txt"
ev strings-money "{ cat \$W/x/README.txt; cd \$W/p; for f in *; do strings -n 6 \$f; strings -el -n 6 \$f; done; } | grep -niE '[Pp]atreon|[Pp]ay[Pp]al|[Kk]o-?fi|[Dd]onat|[Pp]remium|buymeacoffee|[Ss]hop'"
# The settings as installed: which switches there are and how they are set.
ev settings "cd \$W/x/modules; cat tellus/0.2.3/tellus.ini; echo; echo '== rtx.ini'; grep -E '^(\\[|enabled)' rtx/0.2.1/rtx.ini; echo '== animate.ini'; grep -vE '^;|^\\s*\$' animate/0.65.0/animate.ini; echo '== weather.ini'; grep -vE '^;|^\\s*\$' weather/0.4.0/weather.ini; echo '== spectra.ini, switches'; grep -E '^(enabled|toggle_key|materials|trees3d|tess_field|ground_detail|go_stack|bloom_yield_reshade)=' core/0.3.2/spectra.ini; echo '== menu settings: music.schema.ini'; cat core/0.3.2/spectra_menu/schemas/music.schema.ini"
ev settings-roost "cd \$W/x/modules/core/0.3.2/spectra_menu; sed -n 1,25p schemas/roost.schema.ini; echo '== presets that hold roost lines'; grep -A3 '^.roost' quality/*.preset stock.preset"
# Decompiled with Ghidra: the count of functions, then the functions the card lines read, as Ghidra writes them. DEC names a
# folder that holds the files of an earlier run (dec-<program>.c), to skip the ten minutes this takes.
for f in "$W"/p/*; do b=$(basename "$f"); if [ -n "${DEC:-}" ]; then cp "$DEC/dec-$b.c" "$W/"; continue; fi; mkdir -p "$W/g-$b"; "$GHIDRA" "$W/g-$b" p -import "$f" -scriptPath "$EV" -postScript DecompileAll.java "$W/dec-$b.c" -deleteProject > "$W/ghidra-$b.log" 2>&1 || true; done
ev decompile "cd \$W; for f in dec-*.c; do echo \"\$f: \$(grep -c '^// ==== ' \$f) functions\"; done"
fn() { local n=$1 p=$2; shift 2; ev "dec.$n" "for f in $*; do awk -v n=\"\$f\" '/^\\/\\/ ==== /{p=(\$3==n)} p' \$W/dec-$p.c; done"; }
# The setup program: fetching from the update address, the check of each fetched file, the signature check, the whole run.
fn setup-fetch spectra-setup.exe FUN_140006f10
fn setup-check spectra-setup.exe FUN_14000a160 FUN_140009ec0
ev dec.setup-text "awk '/^\\/\\/ ==== /{fn=\$3} /\"/ && /update|source|--|running|modules|signed|checksum|auto|https?:/{print fn\": \"\$0}' \$W/dec-spectra-setup.exe.c | grep -vE 'crt|minkernel' | cut -c1-240"
# The hooks spectra.dlo makes at start-up: each found by name, with nothing checked first.
ev dec.hooks "awk '/^\\/\\/ ==== /{p=(\$3==\"FUN_1800070b0\" || \$3==\"FUN_180067280\")} p' \$W/dec-spectra.dlo.c | grep -E '^// ====|GetProcAddress|MH_|not found|memcmp|GetModuleHandle'"
# The question to the game server: the thread that asks, the hook that notes the server's address, the in-an-event flag.
fn server-hello spectra.dlo FUN_180067280 FUN_180067390 FUN_180067610 FUN_180066360 FUN_180066370 EventDeinit
# Keys: each place that reads the keyboard through Windows, with the check of the window in front near it.
ev dec.keys "cd \$W; for b in spectra.dlo spectra_menu.dlo rtx.dlo; do echo \"== \$b\"; awk '/^\\/\\/ ==== /{fn=\$3} /GetAsyncKeyState|GetForegroundWindow|GetWindowThreadProcessId|GetCurrentProcessId\\(/{print fn\": \"\$0}' dec-\$b.c | tr -s ' '; done"
# The menu: its window and DirectInput hooks, the NVIDIA setting and who calls it, the updater it starts, the lyrics request.
fn menu-input spectra_menu.dlo FUN_180003b30 FUN_180004380 FUN_180003d90
fn menu-nvidia spectra_menu.dlo FUN_18002eb00 FUN_18002ec70
ev dec.menu-updater "awk '/^\/\/ ==== /{fn=\$3} /\"auto\",1|--update --quiet|CreateProcessA\(|module update check|spectra_modules\.ini/{print fn\": \"\$0}' \$W/dec-spectra_menu.dlo.c | tr -s ' '"
ev dec.menu-lyrics "awk '/^\\/\\/ ==== /{p=(\$3==\"FUN_18002bdb0\")} p' \$W/dec-spectra_menu.dlo.c | grep -E '^// ====|WinHttp|\"|wb' | cut -c1-200"
# Tellus: what it does on and off a server, and its start-up with the checks before each change of the game's code.
fn tellus tellus.dlo FUN_180001c20
ev dec.tellus-startup "awk '/^\\/\\/ ==== /{p=(\$3==\"Startup\")} p' \$W/dec-tellus.dlo.c | grep -nE 'memcmp|beta21g|hooks|could not|VirtualProtect|FlushInstructionCache|FUN_180003630|0x674f8|tellus|defaults'"
ev dec.rtx "awk '/^\\/\\/ ==== /{fn=\$3} /\"enabled\"|D3D12CreateDevice|GetAsyncKeyState|wglSwapBuffers|MH_/{print fn\": \"\$0}' \$W/dec-rtx.dlo.c | tr -s ' ' | cut -c1-200"
ev dec.animate "awk '/^\\/\\/ ==== /{fn=\$3} /FrostMod|CreateMutexA|OpenFileMapping|MapViewOfFile|animate_pb|global\\.ini|profile\\.ini|paint\\.ini|DirectInput8Create|wglSwapBuffers|\"w\"|\"wb\"/{print fn\": \"\$0}' \$W/dec-animate.dlo.c | tr -s ' ' | cut -c1-200"
# Other programs' files and data the plugins name: Graphics Overhaul, ReShade, the song playing on the PC (Windows' media session).
ev dec.reads-others "cd \$W; for b in spectra.dlo spectra_menu.dlo; do echo \"== \$b\"; awk '/^\\/\\/ ==== /{fn=\$3} /overhaul\\.ini|overhaul64|ReShade|GlobalSystemMedia|frostfx/{print fn\": \"\$0}' dec-\$b.c | tr -s ' ' | cut -c1-200; done"
ev dec.crash "cd \$W; for b in dec-*.c; do echo \"== \$b\"; grep -nE 'SetUnhandledExceptionFilter|AddVectoredExceptionHandler' \$b | tr -s ' '; done"
ev strings-framegen "cd \$W/x; for f in \$(find . -type f | tr ' ' '?' | sort); do { strings -n 4 \"\$f\"; strings -el -n 4 \"\$f\"; } | grep -iE 'frame ?gen|framegen|interpolated frame|optical ?flow' | sed \"s|^|\$f: |\"; done; echo '== homepage'; curl -sSL -A mxb-facts-fetch/1.0 https://mxbsecure.com/spectra | python3 -I -c \"import html,re,sys;t=re.sub(r'(?s)<(script|style).*?</\\1>','',sys.stdin.read());t=html.unescape(re.sub(r'<[^>]+>','\\n',t));print('\\n'.join(l.strip() for l in t.split('\\n') if re.search('(?i)frame',l)))\""
