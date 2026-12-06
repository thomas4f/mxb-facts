#!/usr/bin/env bash
# Pitbox 3.1.0 (GitHub release v3.1.0, https://github.com/cristianboni22/pitbox/releases/tag/v3.1.0; the repository holds
# only a README, so the commands run on the release files). The folder holds Pitbox-Windows-3.1.0.zip,
# Pitbox-Linux-3.1.0.tar.gz, actualizacion.json and actualizacion.json.sig from that release page, and README.md from the
# repository at the tag's commit (https://raw.githubusercontent.com/cristianboni22/pitbox/dc05ea0caf9d89b36ea6b23bb50c9ae2b33f5ac3/README.md).
# This script unpacks the zip into win/ and the tarball into lin/, and copies the two plugins beside them. The app is Python source (win/Pitbox/gpbmods_app.py and win/Pitbox/gpbmods/),
# read as it ships; the two game plugins are prebuilt (.dlo) without names in them.
. "$(dirname "$0")/../ev.sh"
export H="$(cd "$(dirname "$0")" && pwd)"
(cd "$R" && rm -rf win lin && mkdir win lin && unzip -q Pitbox-Windows-3.1.0.zip -d win && tar xzf Pitbox-Linux-3.1.0.tar.gz -C lin \
  && cp win/Pitbox/hud/gpbmods_hud64.dlo win/Pitbox/asistente/asistente_reglaje64.dlo .)
P=win/Pitbox; G=win/Pitbox/gpbmods
HUD=gpbmods_hud64.dlo; AS=asistente_reglaje64.dlo
ev files "sha256sum Pitbox-Windows-3.1.0.zip Pitbox-Linux-3.1.0.tar.gz actualizacion.json actualizacion.json.sig $HUD $AS $P/gpbmods_app.py $P/Instalar.bat $P/integridad.json $P/vendor/7z/7z.exe $P/python/python.exe lin/Pitbox/requirements.txt lin/Pitbox/hud/gpbmods_hud64.dlo lin/Pitbox/asistente/asistente_reglaje64.dlo"
# Every program file in both packages (T1), and the top of the Windows package.
ev file "find win lin -type f \\( -iname '*.dlo' -o -iname '*.dll' -o -iname '*.exe' -o -iname '*.pyd' -o -iname '*.so' \\) | sort | xargs -d '\\n' file; echo; ls -la $P $P/vendor/7z; echo; ls lin/Pitbox"
# Bundled libraries and their versions (the dist-info folders) and licence files (C4, T6), and what the Linux package installs.
ev thirdparty "ls -d $P/lib/*.dist-info; ls $P/python/LICENSE.txt $P/vendor/7z/License.txt $P/hud/datos/OFL-*.txt $P/gpbmods/web/fonts/OFL-*.txt; strings -el $P/vendor/7z/7z.exe | grep -m1 -E '^[0-9]+\\.[0-9]+\$'; head -3 $P/python/LICENSE.txt; echo '== lin/Pitbox/requirements.txt'; cat lin/Pitbox/requirements.txt; echo '== lin/Pitbox/instalar.sh'; cat lin/Pitbox/instalar.sh"
# Code signing: where the Security (certificate) directory of each program file starts (0 = no certificate, not signed).
ev signature "find $P -type f \\( -iname '*.dlo' -o -iname '*.dll' -o -iname '*.exe' -o -iname '*.pyd' \\) | sort | while read -r f; do printf '%s  ' \"\$f\"; objdump -p \"\$f\" | awk '/Security Directory/ {print \$3}'; done"
# The update notice and the file list are signed (Ed25519) with the key built into actualizar.py (P3).
ev ed25519 "grep -n '^CLAVE_PUBLICA' $G/actualizar.py; k=\$(sed -n 's/^CLAVE_PUBLICA = \"\\([0-9a-f]*\\)\"/\\1/p' $G/actualizar.py); python3 -I \$H/../ed25519_sig.py \$k actualizacion.json actualizacion.json.sig; python3 -I \$H/../ed25519_sig.py \$k $P/integridad.json $P/integridad.json.sig; cat actualizacion.json; grep -A2 -E '\"(asistente/asistente_reglaje64.dlo|hud/gpbmods_hud64.dlo)\"' $P/integridad.json"
# The updater: how it checks (manifest signature, SHA-256), and that the page installs only after a click (P2, P3, T2).
ev updater "sed -n '1,60p;93,104p' $G/actualizar.py; echo '== actualizar.py: after an update'; sed -n '738,775p' $G/actualizar.py; echo '== webapp.py'; sed -n '1214,1267p' $G/webapp.py; echo '== web/index.html'; sed -n '6540,6581p' $P/gpbmods/web/index.html"
ev readme-claims "grep -nE 'actualiza solo|updates itself|firmad|signed|no oficial|Unofficial|No hay|no source|Ko-fi|Discord|tal cual|as is|Instalar|acceso directo|shortcut' README.md"
# Every web address in the app's code (D1).
ev urls "grep -rnoE 'https?://[A-Za-z0-9._/{}%?=-]+' $P/gpbmods_app.py $G/*.py $G/hosts/*.py"
# The app's run dropped 9 connections to 5 addresses; which names they are (DNS lookup on the day of the analysis).
ev hosts "for h in gpbmods-ranking.secundariac2003.workers.dev gpb-mods.com stats.gp-bikes.com api.github.com github.com cdn.discordapp.com; do printf '%s: ' \$h; getent ahostsv4 \$h | awk '{print \$1}' | sort -u | tr '\\n' ' '; echo; done; date -u +%F"
# Access screen: Steam sign-in, linked Discord, public ranking and shared telemetry are required (D2, D3, D7, D8, D9).
ev access "sed -n '1,61p' $G/acceso.py"
# What the app sends to its server: every POST, PUT and DELETE, and the bodies of the lap and telemetry uploads.
ev sends "grep -n '_peticion(\"\\(POST\\|PUT\\|DELETE\\)\"\\|requests\\.\\(put\\|post\\)' $G/*.py; echo '== ranking_mundial.py'; sed -n '1,45p;239,253p;261,267p;511,556p;601,620p;814,852p' $G/ranking_mundial.py"
ev presence "sed -n '1,24p;174,181p' $G/amigos.py; echo '== webapp.py'; sed -n '2741,2776p' $G/webapp.py"
ev limits "sed -n '1,12p;39,44p;120,123p;202,230p' $G/compartidos.py; echo '== web/index.html'; sed -n '6325,6334p;11978,11986p' $P/gpbmods/web/index.html"
ev report "sed -n '1,22p;614,625p' $G/informe.py"
ev probe "sed -n '1,10p;30,31p;47,54p' $G/conectividad.py; echo '== servers.py'; sed -n '17p' $G/servers.py; echo '== catalog.py'; sed -n '15p' $G/catalog.py"
# Local servers: pywebview's page server, the background-image server and the sign-in callback, all on 127.0.0.1 (D5).
ev servers "sed -n '1,13p;54,57p;112,113p;125,133p' $G/servidor_fondo.py; echo '== ranking_mundial.py'; sed -n '28,33p;916,925p;981,998p' $G/ranking_mundial.py; echo '== webapp.py'; sed -n '5068,5078p' $G/webapp.py"
# Installing into the game (on request), the desktop shortcut on first start, and what the app does at start (P4, P7, P8).
ev install "sed -n '1,2p;54,90p;114,121p;137,154p;248,296p;350,372p;468,484p;598,636p;661,708p' $G/instalacion.py; echo '== gpbmods_app.py'; sed -n '103,125p;236,261p' $P/gpbmods_app.py; echo '== Instalar.bat'; cat $P/Instalar.bat"
ev deletes "grep -nE 'rmtree|\\.unlink\\(|os\\.remove|send2trash' $G/*.py; echo '== mis_mods.py'; sed -n '1,22p;49p;488,500p' $G/mis_mods.py; echo '== mods_al_dia.py'; sed -n '1,30p' $G/mods_al_dia.py"
ev graphics "sed -n '1,13p' $G/graficos.py"
# Windows registry, processes and other programs' data (P6, G9, G10, D6).
ev registry "grep -nE 'winreg|HKEY|CurrentVersion.Run|Startup|schtasks|RegSetValue|SetValueEx' $P/gpbmods_app.py $G/*.py $G/hosts/*.py; sed -n '157,175p' $G/steam_cliente.py; sed -n '238,250p' $G/plataforma.py"
ev processes "grep -nE 'subprocess\\.(Popen|run)\\(|popen=subprocess|OpenProcess\\(|SendInput|keybd_event|WriteProcessMemory|ReadProcessMemory|CreateRemoteThread|SetWindowsHookEx|GetAsyncKeyState|RegisterHotKey' $P/gpbmods_app.py $G/*.py $G/hosts/*.py"
ev content "grep -niE 'cifrad|descifr|decrypt|iNLock' $G/*.py | grep -v '^$G/i18n'; echo '== inventory.py'; sed -n '80,90p' $G/inventory.py; echo '== fisicas_moto.py'; sed -n '14,19p' $G/fisicas_moto.py; echo '== modders.py'; sed -n '1,8p' $G/modders.py"
ev money "grep -nE 'ko-fi|Ko-fi|donar|premium|comprar|precio|patreon|paypal' $G/comunidad.py $G/mods_pitbox.py $G/webapp.py $P/GUIDE.html README.md"
# The plugins: headers, imports, sections (T1, G1, G2, G4, D1).
pe $HUD
pe $AS
ev imports-absent "for f in $HUD $AS; do iat.py \$f; done | grep -iE 'ws2_32|wsock|wininet|winhttp|urlmon|SendInput|keybd_event|mouse_event|SetWindowsHookEx|CreateProcess|ShellExecute|WinExec|RegSetValue|RegCreateKey|RegOpenKey|WriteProcessMemory|ReadProcessMemory|OpenProcess|CreateRemoteThread|LoadLibrary|GetProcAddress|AddVectoredExceptionHandler|SetUnhandledExceptionFilter'"
# Their memory-protection calls sit in the MinGW runtime routine that prints the pseudo-relocation messages (G2).
ev vp-hud "\$H/imports_at.sh $HUD VirtualProtect VirtualQuery DeleteFileA MoveFileExA CopyFileA"
ev vp-assistant "\$H/imports_at.sh $AS VirtualProtect VirtualQuery DeleteFileA MoveFileExA RemoveDirectoryA remove"
# Keys: each GetAsyncKeyState read follows a check that the window in front belongs to the game's own process (G7).
ev keys "\$H/imports_at.sh $HUD GetForegroundWindow GetWindowThreadProcessId GetCurrentProcessId GetAsyncKeyState; \$H/imports_at.sh $AS GetForegroundWindow GetWindowThreadProcessId GetCurrentProcessId GetAsyncKeyState"
dis $AS 180003ab6 180003b16
dis $HUD 180002900 180002a24
# Files the plugins name: their own folders and logs, the game's profiles, setups, bikes and tyres (P7, D6, C5).
ev strings-plugins "for f in $HUD $AS; do echo \"== \$f\"; strings -n 6 \$f | grep -E '%s|\\.(stp|csv|ini|log|txt|tlm|cfg|fnt|tga)' | grep -vE '^[^A-Za-z]*\$|\\[_\\^' | sort -u; done"
ev strings-urls "for f in $HUD $AS; do { strings -n 5 \$f; strings -el -n 5 \$f; } | grep -niE 'https?://|www\\.|\\.(com|net|org|io)\\b|ws2_32|wininet|winhttp|socket'; done"
# «Mi sala» (your own online room, on request): the router is asked through UPnP to forward the room's port.
ev upnp "grep -n -i 'upnp' $G/sala_propia.py | head -20"
# P10: what the release asks of Windows in rights: each program's manifest, the service and driver calls, and every place a file asks
# for administrator rights or checks for them (privileges.py unpacks the release files itself, into a scratch folder).
ev privileges "privileges.py Pitbox-Windows-3.1.0.zip"
# C4: the fonts, images, sounds and models the release ships, what each says about who made it, and the files that credit
# or license them (assets.py unpacks the release files itself, into a scratch folder).
ev assets "assets.py Pitbox-Windows-3.1.0.zip"
# P11: installing a mod from gpb-mods.com takes the download links from the mod's page and installs what they give, with no
# check of the file; a mod from Pitbox's own catalogue is checked against the size and SHA-256 its server lists for it.
ev mod-downloads "sed -n '390,391p;407,424p;438,452p' $G/engine.py; grep -n 'confirm_downloads = True' $G/webapp.py; grep -n -iE 'sha256|hashlib|digest' $G/engine.py $G/catalog.py $G/hosts/*.py; echo '== mods_pitbox.py'; sed -n '386,392p;518,535p' $G/mods_pitbox.py; echo '== https and unpacking'; grep -n 'https\\?://' $G/hosts/*.py; sed -n '119,142p' $G/archive.py; sed -n '506,515p;581,582p' $G/engine.py"
# Since 3.0.5: the search covers every root category of gpb-mods.com; what doesn't go in the mods folder (menu backgrounds,
# plugins, tools, templates, ReShade presets) isn't downloaded, and the result links its page instead (P11).
ev catalog-kinds "sed -n '25,55p' $G/catalog.py; echo '== engine.py'; sed -n '203,204p;224,231p' $G/engine.py"
# The release's date and the digests GitHub publishes for its assets, as the daily inventory run recorded them (GitHub's
# API answered 403 from the session this card was made in), and the commit the tags point to.
export REG="$(cd "$H/../../.." && pwd)/registry/releases.json"
ev release "python3 -I -c 'import json,sys;r=json.load(open(sys.argv[1]))[\"tools\"][\"pitbox\"][\"github\"];print(r[\"version\"],r[\"date\"],r[\"url\"]);[print(a[\"name\"],a.get(\"size\"),\"sha256:\"+str(a.get(\"sha256\"))) for a in r[\"files\"]]' \"\$REG\"; git ls-remote https://github.com/cristianboni22/pitbox | grep -E 'refs/tags/v3\\.(0\\.[45]|1\\.0)\$'"
# What changed since 3.0.5: the signed file lists (integridad.json) of both Windows packages compared, path by path. The 3.0.5
# package is fetched from its release page; the 3.0.5 card's evidence stands for every file whose hash is the same.
ev changed "curl -sSL -o \$W/old.zip https://github.com/cristianboni22/pitbox/releases/download/v3.0.5/Pitbox-Windows-3.0.5.zip && echo '15d2cbf2a853b608d68f05ee7b297c4c354dab88cfa86f9ea3270423f53e73c2  '\$W/old.zip | sha256sum -c && unzip -p \$W/old.zip Pitbox/integridad.json > \$W/old.json && python3 -I -c 'import json,sys;a=json.load(open(sys.argv[1]));b=json.load(open(sys.argv[2]));f=lambda d:d.get(\"archivos\",d);a,b=f(a),f(b);h=lambda v:v if isinstance(v,str) else v.get(\"sha256\");print(len(a),\"files in 3.0.5,\",len(b),\"in 3.1.0\");[print(\"changed\" if k in a and k in b else (\"new\" if k in b else \"gone\"),k) for k in sorted(set(a)|set(b)) if h(a.get(k,{}) or \"\")!=h(b.get(k,{}) or \"\")]' \$W/old.json win/Pitbox/integridad.json; echo '== the Setup Assistant: text new in 3.1.0 (its imports are the same)'; unzip -p \$W/old.zip Pitbox/asistente/asistente_reglaje64.dlo > \$W/old.dlo; diff <(strings -n 6 \$W/old.dlo | sort -u) <(strings -n 6 $AS | sort -u); diff <(iat.py \$W/old.dlo | awk '{print \$NF}' | sort -u) <(iat.py $AS | awk '{print \$NF}' | sort -u) && echo 'imports: the same'"
# New in 3.1.0, shared paints: receiving other riders' paints is on by default and runs when you enter a room from Pitbox;
# sharing your own is off by default. Where files come from (Discord's CDN, parts checked by SHA-256), what is sent, where
# they are written, and that a file of yours is never overwritten (P4, P7, P11, D1, D2, C2, C3).
ev paints "sed -n '1,22p;45,63p;97,107p;167,198p;232,300p;315,395p;627,650p;651,720p;721,839p' $G/pinturas_compartidas.py; echo '== pinturas_compartidas_web.py'; sed -n '19,32p;64,80p;119,135p;173,228p' $G/pinturas_compartidas_web.py"
# Sign-in pages (Steam, Discord) open in your default browser, which returns to a local port (D11).
ev signin "sed -n '105,116p' $G/game.py; grep -n 'abrir_url\\|steamcommunity.com/\\|discord.com/oauth2' $G/ranking_mundial.py $G/acceso.py $G/webapp.py"
