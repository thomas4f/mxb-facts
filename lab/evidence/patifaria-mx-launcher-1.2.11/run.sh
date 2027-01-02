#!/usr/bin/env bash
# Patifaria MX Launcher 1.2.11 (no licence found; closed source, but its code is readable JavaScript). The folder holds the two files
# of https://github.com/jeanvictorbr/patifaria-launcher/releases/tag/v1.2.11 and, in app/, the program they install, unpacked with
# 7-Zip (the setup, then the .7z inside it). Second argument: a checkout of that repository (a README only) at
# a0e3cd75850ec097f2db450983efa86be2437618. Its code is in app/resources/app.asar; its comments are in Portuguese.
. "$(dirname "$0")/../ev.sh"
mkdir -p "$W/a"; asar.py "$R/app/resources/app.asar" "$W/a" > /dev/null
ev files "sha256sum *.exe *.yml; cat latest.yml; echo '== the setup against latest.yml'; [ \"\$(openssl dgst -sha512 -binary Patifaria-MX-Instalador.exe | base64 -w0)\" = \"\$(awk '/^sha512/{print \$2}' latest.yml)\" ] && echo same; echo '== installed'; cd app && find . -maxdepth 2 -type f | sort | xargs -d '\n' sha256sum; echo '== its own code'; cd \$W/a && find . -type f -not -path './node_modules/*' | sort | xargs sha256sum"
ev signature "for f in Patifaria-MX-Instalador.exe app/*.exe; do echo \"== \$f\"; osslsigncode verify -in \"\$f\" 2>&1 | grep -iE 'signature|Succeeded|Failed'; done"
ev repo "cd \$SRC && git log --format='%ad %s' --date=short | head; git ls-files; cat README.md"
ev libraries "cat \$W/a/package.json; echo; cd \$W/a/node_modules; for p in */package.json; do python3 -I -c \"import json,sys;d=json.load(open(sys.argv[1]));print(d['name'],d['version'],d.get('license'))\" \$p; done; echo '== Electron'; strings -n 8 \$R/app/*.exe | grep -oE 'Electron/[0-9.]+|Chrome/[0-9.]+ Electron' | sort -u | head -3"
# js <name> <pattern>: the lines of its own code that hold the pattern, each cut to 900 characters, with file and line. The two files
# of translated words (ui/lg-en.js, ui/lg-es.js: one line each, words only) are left out.
js() { ev "js-$1" "cd \$W/a && grep -nE '$2' src/*.js \$(ls ui/*.js | grep -v /lg-) | grep -vE 'require\\(.node:fs.\\)' | cut -c1-900"; }
js update 'checkForUpdates|autoDownload|downloadUpdate|Procurando versão nova|setFeedURL|quitAndInstall'
js login 'setLoginItemSettings|setAsDefaultProtocolClient|--limpar'
js account 'safeStorage|x-conta|authorization|openExternal'
js connects "fetch\\(|https?://|createServer|listen\\("
js times "records\\.ini|garagem/tempos|semRanking|Sair do ranking|tmp\\.manda"
js skins-send 'autoriza|prepara\(|skin/'
js skins-place 'poeLote|aes-256-gcm|limpa\(|trancada'
js downloads "soma|sha256|pistaDireta|~pmx-pista"
js replaces 'renameSync|rmSync|unlinkSync|cpSync'
js starts 'execFile|spawn|fork\(|openExternal|steam://'
js window 'setWindowOpenHandler|will-navigate|loadFile|loadURL|sandbox|contextIsolation'
js money 'doa[cç]|[Pp]ix|[Pp]aypal|[Pp]atreon|ko-fi|pre[cç]o|R\$|compr'
ev input "cd \$W/a && grep -nE 'globalShortcut|GetAsyncKeyState|koffi|ffi|ReadProcessMemory|robotjs|SendKeys' src/*.js \$(ls ui/*.js | grep -v /lg-) | cut -c1-300"
# New since 1.2.7: the search for the game's folders (its whole file), where it starts, and the help report: what it holds, when it
# is sent, and what the window lists of it. The folder the game would make is made when it is missing.
ev js-search "cd \$W/a && cat -n src/busca.js; grep -nE 'async espia|async procura|mkdirSync\(path.join\(r' src/nucleo.js"
ev js-help "cd \$W/a && grep -nE -A8 'async relatorio' src/nucleo.js; grep -nE 'pedeAjuda|ajudaVe' src/main.js; grep -nE 'AJT|mandaAj|telaAj' ui/tela.js"
ev words "cd \$W/a && grep -cE 'fetch\(|require\(|XMLHttpRequest' ui/lg-en.js ui/lg-es.js ui/trad.js ui/lingua.js ui/salto.js"
# Its site: the launcher page and the privacy page, as text.
ev site "for p in launcher privacidade; do echo \"== /\$p\"; curl -sSL -A mxb-facts-fetch/1.0 https://patifariamx.com.br/\$p | python3 -I -c \"import html,re,sys;t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',sys.stdin.read());t=html.unescape(re.sub(r'<[^>]+>','\\n',t));print('\\n'.join(l.strip() for l in t.split('\\n') if len(l.strip())>25))\"; done"
