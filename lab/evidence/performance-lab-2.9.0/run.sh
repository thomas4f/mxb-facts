#!/usr/bin/env bash
# Performance Lab by LMG x JCD 2.9.0 (its package.json says "UNLICENSED"; no clause forbids analysis; no source is public:
# the GitHub repository holds only a README). The folder holds the release's download from its GitHub release v2.9.0:
# `Performance.Lab.by.LMG.x.JCD.v2.9.0.1.exe` and `Performance.Lab.by.LMG.x.JCD.v2.9.0.exe.1.sha256` (by those names). The .exe is the tool's own installer, a Go program
# with the app appended as a zip; this script unpacks, without running anything: that zip with unzip into z/, and the
# app's code (z/runtime/resources/app.asar, an Electron archive) with asar.py into asar/. The app's main process is one
# esbuild bundle (dist-native/main.cjs, not minified, 26,286 lines) with four small helpers beside it; line numbers are
# those of the unpacked files. Needs unzip, GNU binutils (objdump, strings) and file. The page command fetches the page as
# it is when run; the committed output is from the card's date.
. "$(dirname "$0")/../ev.sh"
I='Performance.Lab.by.LMG.x.JCD.v2.9.0.1.exe'; export I
(cd "$R" && rm -rf z asar && { unzip -o -q -d z "$I" 2>/dev/null; true; } && python3 -I "$OUT/../asar.py" z/runtime/resources/app.asar asar)
ev files "sha256sum \"\$I\"; cat Performance.Lab.by.LMG.x.JCD.v2.9.0.exe.1.sha256; echo; cd z && sha256sum 'Performance Lab by LMG x JCD.exe' 'Uninstall Performance Lab by LMG x JCD.exe' runtime/PerformanceLabRuntime.exe runtime/resources/app.asar; cat runtime/resources/app.asar.sha256; find runtime/resources/app.asar.unpacked -name '*.node' | sort | xargs sha256sum"
ev file "file \"\$I\" 'z/Performance Lab by LMG x JCD.exe' 'z/Uninstall Performance Lab by LMG x JCD.exe' z/runtime/PerformanceLabRuntime.exe; echo '== the zip appended to the installer'; unzip -l \"\$I\" 2>/dev/null | grep -vE 'runtime/locales/' ; echo '== app.asar'; find asar -path asar/node_modules -prune -o -type f -print | sort | xargs wc -l | tail -1; ls asar/dist-native; wc -l asar/dist-native/*.cjs"
ev bundled "find z -type f \\( -iname '*.dll' -o -iname '*.exe' -o -iname '*.node' \\) | sort | while read f; do sha256sum \"\$f\"; file -b \"\$f\"; done"
ev signature "for f in \"\$I\" 'z/Performance Lab by LMG x JCD.exe' 'z/Uninstall Performance Lab by LMG x JCD.exe' z/runtime/PerformanceLabRuntime.exe; do echo \"\$f\"; objdump -p \"\$f\" | grep -E 'file format|Security Directory'; done"
ev privileges "for f in \"\$I\" 'z/Performance Lab by LMG x JCD.exe' 'z/Uninstall Performance Lab by LMG x JCD.exe' z/runtime/PerformanceLabRuntime.exe; do echo \"== \$f\"; privileges.py \"\$f\"; done"
# The installer (Go): its text that names where it installs, shortcuts, PowerShell and its integrity file.
ev installer "strings -n 8 \"\$I\" | grep -aoE 'ErrorActionPreference.{0,330}|powershell\\.exe|LOCALAPPDATA|Start Menu|Desktop|\\.lnk|empty app integrity file|app integrity file|RegSetValueExW|RegDeleteKeyW|Uninstall Performance Lab by LMG x JCD\\.exe' | sort | uniq -c; echo '== the launcher (Performance Lab by LMG x JCD.exe)'; strings -n 8 'z/Performance Lab by LMG x JCD.exe' | grep -aoE 'integrity check failed|app\\.asar\\.sha256|PerformanceLabRuntime\\.exe|powershell\\.exe|https?://[^ ]+' | sort | uniq -c; echo '== the uninstaller'; strings -n 8 'z/Uninstall Performance Lab by LMG x JCD.exe' | grep -aoE 'ErrorActionPreference.{0,60}|powershell\\.exe|LOCALAPPDATA|APPDATA|\\.lnk|RegDeleteKeyW' | sort | uniq -c"
# What is packed: Electron and Chromium versions, package.json (licence field, dependency), koffi's version, lockfile.
ev versions "strings z/runtime/PerformanceLabRuntime.exe | grep -m1 -oE 'Chrome/[0-9.]+ Electron/[0-9.]+'; cat asar/package.json; echo; grep -m1 '\"version\"' asar/node_modules/koffi/package.json; echo '== lockfile'; ls asar | grep -iE 'lock' || echo none; echo '== notes shipped beside the app (none in this release)'; ls z | grep -iE 'notes|verification|results' || echo none"
# Start-up: what the app does when its window opens: starts the local AI (localAIManager.ensure), and 4.5 s after the
# window shows, checks GitHub for an update.
ev startup "sed -n '26241,26267p' asar/dist-native/main.cjs"
# The local AI: the llama.cpp program and the Qwen model it downloads on first start (no hash is checked; the model only
# by size), unzips with PowerShell and runs on 127.0.0.1:18181.
ev local-ai "sed -n '21310,21316p;21334,21344p;21394,21494p' asar/dist-native/main.cjs"
# The OpenAI client class (AIChief) and where a chief is created: only LocalCrewChief and EmbeddedAIChief are.
ev openai "grep -nE '^var [A-Za-z]*Chief = class|new [A-Za-z]*Chief\\(|api\\.openai\\.com' asar/dist-native/main.cjs | cut -c1-160"
# The app updater: the GitHub API check, the .sha256 asset from the same release, the download and the installer start.
ev updater "sed -n '25684,25826p' asar/dist-native/main.cjs"
# Every web address and connection in its code.
ev network "grep -noE 'https?://[A-Za-z0-9./?=_%:-]+' asar/dist-native/*.cjs asar/dist/*.js asar/dist/*.html | sort -u; echo '== sockets and servers'; grep -nE 'createServer|\\.listen\\(|createSocket|socket\\.bind|http\\.get\\(|fetch\\(' asar/dist-native/*.cjs | cut -c1-200"
# Its game connection settings (on request: the diagnostics' Configure button), finding the game through Steam, and
# starting the game.
ev game-config "sed -n '25418,25467p' asar/dist-native/main.cjs; echo '== callers'; grep -nE 'configureGame\\(|detectGame\\(|launchMxBikes\\(' asar/dist-native/main.cjs | cut -c1-200"
# Telemetry it reads: the game's UDP telemetry on 127.0.0.1:30001, the game's proxy shared memory, and controllers.
ev capture "grep -nE 'createSocket|bind\\(|OpenFileMappingW|MapViewOfFile|Local\\\\\\\\|koffi.default.load|XInputGetState|joyGetPosEx' asar/dist-native/capture-worker.cjs | cut -c1-200"
# Other programs' data: the whole of external-riding-context.cjs, started with the app (main.cjs line 24702).
ev external "cat -n asar/dist-native/external-riding-context.cjs; echo '== where it starts'; grep -n 'createExternalRidingContext' asar/dist-native/main.cjs"
# Where it writes: its data folder, the setups it exports (new files only: flag wx), the game's ini files (with a backup).
# stp-export: it searches Documents\PiBoSo\MX Bikes\profiles for your saved setups, and on Export writes a new .stp into
# <profile>\setups\<track>\<bike>, with a new revision name, never over a file (flag wx).
ev file-writes "grep -nE 'writeFile|copyFile|createWriteStream|\\brename\\(|\\.rm\\(|unlink|mkdir\\(' asar/dist-native/*.cjs | cut -c1-200"
ev stp-export "sed -n '20519,20544p;20597,20654p;25940,25966p' asar/dist-native/main.cjs | cut -c1-400"
# Things not in its code: Windows start-up, global shortcuts, the registry, writing into other processes, crash reporting,
# code from text; the programs it starts.
ev absent "grep -nE 'globalShortcut\\.register|setLoginItemSettings|openAtLogin|crashReporter|reg add|HKEY|WriteProcessMemory|VirtualAllocEx|CreateRemoteThread|SetWindowsHookEx|SendInput|eval\\(|new Function\\(' asar/dist-native/*.cjs asar/dist/*.js | cut -c1-200; echo '== programs started'; grep -nE 'spawn\\(|execFile|exec\\(|shell\\.(openExternal|openPath)' asar/dist-native/*.cjs | cut -c1-200"
ev money "grep -ohiE '.{0,40}(paypal|ko-?fi|patreon|donat|stripe|buymeacoffee|price|purchase|moto coins).{0,40}' asar/dist/*.js asar/dist/*.html asar/dist-native/*.cjs | sort -u"
ev thirdparty "ls z/runtime | grep -iE 'licen|notice'; head -40 z/runtime/LOCAL-AI-LICENSES.txt; echo '== THIRD-PARTY-NOTICES.txt'; cat z/runtime/THIRD-PARTY-NOTICES.txt; echo '== fonts and pictures in the app'; find asar/dist -type f \\( -iname '*.woff*' -o -iname '*.ttf' -o -iname '*.png' -o -iname '*.jpg' -o -iname '*.mp3' -o -iname '*.wav' -o -iname '*.ogg' \\) | sort"
ev assets "assets.py \"\$I\""
ev mxb-mods "curl -sSL -A mxb-facts-fetch/1.0 https://mxb-mods.com/performance-lab-by-lmg-x-jcd/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^by Jah/,/^Mod Rating/p'"
