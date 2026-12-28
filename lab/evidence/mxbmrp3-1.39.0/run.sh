#!/usr/bin/env bash
# MXBMRP3 1.39.0 (source public on GitHub under the MIT licence: the release files and the source).
# The folder holds the files of https://github.com/thomas4f/mxbmrp3/releases/tag/v1.39.0, by their names: mxbmrp3.zip and
# mxbmrp3-Setup.msi, the downloads for players, and mxbmrp3-build.sigstore.json and mxbmrp3-installer.sigstore.json, the build
# attestations (mxbmrp3.cdx.json is a software bill of materials). This script unpacks the zip into zip/, the data file in it
# (mxbmrp3_data.pkz, a zip) into data/, the MSI's cabinet into msi/ and its streams into msi-streams/.
# The second argument is a checkout of https://github.com/thomas4f/mxbmrp3 at
# 0753d3223ee97d49988cc43d588fc861005bc639 (tag v1.39.0), with its history.
# Needs GNU binutils, file, unzip, 7z (p7zip 16.02), openssl and python3.
. "$(dirname "$0")/../ev.sh"
RES="$(cd "$OUT/../../results/mxbmrp3-1.39.0" && pwd)"; export RES
(cd "$R" && rm -rf zip data msi msi-streams && mkdir zip data msi msi-streams && unzip -q -d zip mxbmrp3.zip \
  && unzip -q -d data zip/mxbmrp3_data.pkz && 7z x -y -omsi mxbmrp3-Setup.msi >/dev/null \
  && 7z x -y -tCompound -omsi-streams mxbmrp3-Setup.msi >/dev/null)
ev files "sha256sum mxbmrp3.zip mxbmrp3-Setup.msi mxbmrp3.cdx.json mxbmrp3-build.sigstore.json mxbmrp3-installer.sigstore.json zip/* msi-streams/Binary.MxbCa msi-streams/Binary.Wix4UtilCA_X64"
# Every program file in the downloads, the data file included (the rest of it is fonts, textures, icons, themes, web pages,
# texts and sounds).
ev file "unzip -l zip/mxbmrp3_data.pkz | tail -1; file mxbmrp3-Setup.msi; find zip data msi msi-streams -type f -exec file {} + | grep -E 'PE32|MS-DOS|ELF|script' | sed 's/,.*//'"
# The three plugins and the data file are the same files byte for byte in the zip and in the MSI.
ev same-dlo "sha256sum zip/*.dlo zip/*.pkz msi/MXBDlo msi/GPBDlo msi/KRPDlo msi/MXBPack msi/GPBPack msi/KRPPack | sort"
# The MSI is WiX 5.0.2, with its custom-action DLL (MxbCa, from packaging/msi/ca) and WiX's own (Wix4UtilCA_X64).
ev setup "file mxbmrp3-Setup.msi | tr ',' '\n' | grep -E 'Creating Application|Author'; 7z l -tCompound mxbmrp3-Setup.msi | grep -E 'Binary\\.|DigitalSignature|cab1'"
ev mxbmrp3.dlo.objdump-p "objdump -p zip/mxbmrp3.dlo | awk '/^The Function Table|^PE File Base Relocations/{exit} 1'"
ev mxbmrp3.dlo.objdump-h "objdump -h zip/mxbmrp3.dlo"
ev mxbmrp3.dlo.iat "iat.py zip/mxbmrp3.dlo"
ev signature "objdump -p zip/mxbmrp3.dlo zip/mxbmrp3_gpb.dlo zip/mxbmrp3_krp.dlo msi-streams/Binary.MxbCa | grep -E 'file format|Security Directory'; echo '--- MSI signature stream:'; 7z l -tCompound mxbmrp3-Setup.msi | grep -c DigitalSignature"
# What the plugin imports: the crash handler and dump writer, the window-procedure swap for the mouse wheel, the key
# and clipboard reads, the web requests, registry reads; and what it doesn't import.
ev imports-dlo "objdump -p zip/mxbmrp3.dlo | grep 'DLL Name'; iat.py zip/mxbmrp3.dlo | grep -E 'SetUnhandledExceptionFilter|MiniDumpWriteDump|SetWindowLongPtr|GetAsyncKeyState|GetForegroundWindow|[GS]etClipboardData|WinHttpOpen\\b|WinHttpConnect|RegOpenKeyExA|RegGetValueA|RegQueryValueExA|OpenProcess|QueryFullProcessImageNameW|K32EnumProcessModules|ShellExecuteA|LoadLibraryW|GetProcAddress|VirtualProtect|XInputGetState|WSAStartup'; echo '--- absent:'; iat.py zip/mxbmrp3.dlo | grep -E 'RegSetValue|RegCreateKey|RegDeleteValue|WriteProcessMemory|ReadProcessMemory|VirtualAllocEx|CreateRemoteThread|SetWindowsHookEx|SendInput|keybd_event|mouse_event|CreateProcess|WinExec|AddVectoredExceptionHandler' || echo 'none of: registry writes, Read/WriteProcessMemory, VirtualAllocEx, CreateRemoteThread, SetWindowsHookEx, SendInput, keybd_event, mouse_event, CreateProcess, WinExec, AddVectoredExceptionHandler'"
# The plugin's three VirtualProtect calls (IAT slot 0x1803cc340) all take its own .fptable section (0x180538000, 0x100
# bytes), a table of the statically linked MSVC C runtime, not the game's code.
ev virtualprotect "objdump -h zip/mxbmrp3.dlo | grep -E 'fptable'; objdump -d zip/mxbmrp3.dlo | grep -E '# 0x1803cc340|# 0x180538000'"
# Web addresses and host names in the plugin.
ev strings-urls "strings -n 6 zip/mxbmrp3.dlo | grep -oE 'https?://[A-Za-z0-9./{}_?=%-]+|[a-z0-9.-]+\\.(com|tv|net|io|gg)\\b' | sort -u; echo '--- wide:'; strings -el -n 6 zip/mxbmrp3.dlo | grep -oE '[a-z0-9.-]+\\.(com|tv|net|io|gg)\\b' | sort -u"
# The build attestations in the release: which files (name and SHA-256) they name, the workflow, the run and the commit, and
# who the signing certificate was given to (the signatures themselves weren't checked here).
ev attestations "sha256sum mxbmrp3-Setup.msi zip/*.dlo mxbmrp3.zip; for b in mxbmrp3-build mxbmrp3-installer; do echo \"== \$b.sigstore.json\"; python3 -I -c 'import json,sys,base64; d=json.load(open(sys.argv[1])); a=d[\"dsseEnvelope\"]; p=json.loads(base64.b64decode(a[\"payload\"])); b=p[\"predicate\"][\"buildDefinition\"]; [print(s[\"name\"], s[\"digest\"][\"sha256\"]) for s in p[\"subject\"]]; print(b[\"externalParameters\"][\"workflow\"], b[\"resolvedDependencies\"][0][\"digest\"], p[\"predicate\"][\"runDetails\"][\"metadata\"][\"invocationId\"]); open(sys.argv[2],\"wb\").write(base64.b64decode(d[\"verificationMaterial\"][\"certificate\"][\"rawBytes\"]))' \$b.sigstore.json \$W/c.der; openssl x509 -inform der -in \$W/c.der -noout -issuer -dates -ext subjectAltName; done"
# Prebuilt program files in the repository (none), its licence, and the public history.
ev repo-files "cd \"\$SRC\" && git rev-parse HEAD && git ls-files | wc -l && (git ls-files -z | xargs -0 file | grep -E 'PE32|ELF|Mach-O|WebAssembly|byte-compiled' | grep -v script || echo 'no prebuilt program file in the repository'); head -3 LICENSE; git log --format=%ad --date=short | sort | sed -n '1p;\$p'; echo \"commits: \$(git rev-list --count HEAD), named for a release: \$(git log --format=%s | grep -c '^Release v'), days: \$(git log --format=%ad --date=short | sort -u | wc -l)\""
# How the release is built: a manual run of release.yml on main, which tags the commit and publishes a draft; the
# toolchain and how it is pinned; the vendored libraries.
ev deps "cd \"\$SRC\" && grep -nE 'workflow_dispatch|runs-on|uses:|tool install|wix extension|install_deps.sh|cmake --build|git tag|attest|makensis \"' .github/workflows/release.yml; grep -nE 'nsis' tools/install_deps.sh | head -5; grep -nE '\"(name|version|shipped)\"' mxbmrp3/vendor/vendored.json"
# The updater: when it checks (at load, once a settings file exists; Off or Notify, Notify by default, never installs on
# its own), what it trusts (GitHub's digest from the same API answer), and the backup of its own files.
ev src-update "cd \"\$SRC\" && grep -nE 'enum class UpdateMode|OFF|NOTIFY' mxbmrp3/core/update_checker.h | head -6; grep -nE 'm_mode\\(UpdateMode::NOTIFY\\)|GITHUB_API_HOST|/releases\\?per_page|browser_download_url|\"digest\"|sha256:' mxbmrp3/core/update_checker.cpp mxbmrp3/core/update_checker.h; grep -nE 'Trigger update check on startup|isEnabled\\(\\)\\) \\{|checkForUpdates\\(\\);|return;\$|No settings file found' mxbmrp3/core/settings_manager.cpp | sed -n '1,12p'; grep -nE 'checksumError|m_expectedSize|https://github.com' mxbmrp3/core/update_downloader.cpp | head -8; grep -nE 'backupDir \\+ GAME_DLO_NAME|MXB_DATA_DIR_NAME;|find\\(\"\\.\\.\"\\)|shouldSkipFile\\(const' mxbmrp3/core/update_downloader_install.cpp; grep -rn 'mxbmrp3_update_backup' mxbmrp3/core/plugin_constants.h mxbmrp3/core/update_downloader*.h | head -3"
# The usage survey: on by default in the plugin, off on the first start of a zip install, off when Setup's box is
# unticked; what each ping carries; the random install ID; where it goes; the remote file that can only lower it.
ev src-analytics "cd \"\$SRC\" && grep -nE 'm_enabled\\(true\\)' mxbmrp3/core/analytics_manager.cpp; grep -nE 'optOutWithoutSetup|setEnabled\\(false\\)' mxbmrp3/core/settings_manager.cpp; grep -nE 'Property Id=\"ANALYTICS\"|PrefOptOut|OptOut\" Directory|Property=\"ANALYTICS\"' packaging/msi/mxbmrp3.wxs packaging/msi/game.wxi packaging/msi/ui.wxs | cut -c1-260; grep -nE 'define GAME_HAS_ANALYTICS' -B2 mxbmrp3/game/game_config.h; grep -nE 'sys\\[\"|props\\[\"|hit\\[\"' mxbmrp3/core/analytics_manager.cpp | head -70; grep -nE 'generateUuidV4|BCryptGenRandom' mxbmrp3/core/analytics_manager_identity.cpp mxbmrp3/core/analytics_identity.h | head -4; grep -nE 'aptabase.com|goatcounter.com|ANALYTICS_CONFIG_HOST|GOATCOUNTER_CODE =' mxbmrp3/core/analytics_endpoint.h mxbmrp3/core/analytics_manager.cpp mxbmrp3/core/plugin_constants.h; grep -n 'return' mxbmrp3/core/analytics_remote_config.h; cat analytics_config.json; grep -n 'analytics_disabled' mxbmrp3/hud/settings/settings_tab_general.cpp; echo '--- the crash summary: memory, what the game was doing, the other plugins loaded'; grep -nE '\"(mem_[a-z_]+_mb|ctx_[a-z_]+|addons)\"' mxbmrp3/core/analytics_manager.cpp; grep -nE 'ctx_|addons|endsWithDlo\(path|K32EnumProcessModules' mxbmrp3/core/crash_context.h mxbmrp3/core/crash_context.cpp; grep -nE '_HASOPTOUT|_KEEPOPTOUT OR' packaging/msi/game.wxi"
# Settings > Share (new in 1.39.0): a layout or tune as text on the clipboard and in the plugin's own folder; what an
# import may set is an allow-list, and only presets it imported itself are deleted.
ev src-share "cd \"\$SRC\" && sed -n 14,31p mxbmrp3/core/settings_share.cpp; grep -nE 'DeleteFileA|CreateDirectoryA|imported' mxbmrp3/core/settings_share.cpp | head -40; grep -nE 'OpenClipboard|EmptyClipboard|[GS]etClipboardData' mxbmrp3/core/share_clipboard.cpp; grep -rn 'WinHttp' mxbmrp3/core/settings_share.cpp mxbmrp3/core/share_clipboard.cpp mxbmrp3/core/share_text.h mxbmrp3/hud/settings/settings_tab_share.cpp || echo 'no web request in the share code'"
# Everything else that goes online or shares data, and its default: Steam presence, Discord, records, stream chat, the
# local web server (127.0.0.1:8080, Host and Origin checks), media controls, spotter.
ev src-network "cd \"\$SRC\" && grep -nE 'm_enabled(\\(|\\{) ?false' mxbmrp3/core/steam_friends_manager.cpp mxbmrp3/core/discord_manager.cpp mxbmrp3/core/http_server.cpp mxbmrp3/core/media_manager.h mxbmrp3/core/companion_window.h mxbmrp3/core/spotter_manager.h; grep -nE 'SetRichPresence, m_friends' mxbmrp3/core/steam_friends_manager.cpp; grep -nE 'GetModuleHandle|SteamAPI_Init' mxbmrp3/core/steam_friends_manager.cpp | head -3; grep -nE 'm_bAutoFetch = false' mxbmrp3/hud/records_hud.h; grep -nE 'url \\+= \"&(track|category)=|trackname' mxbmrp3/core/records_fetcher.cpp; grep -nE 'DEFAULT_BIND_ADDRESS =|DEFAULT_PORT =' mxbmrp3/core/http_server.h; grep -nE 'isAllowedHost\\(host\\)|isSameOrigin\\(req|res.status = 403' mxbmrp3/core/http_server.cpp; grep -nE 'return origin == ' mxbmrp3/core/http_server_internal.h; grep -rn 'Access-Control-Allow' mxbmrp3/core || echo 'no Access-Control-Allow header'; grep -n 'out += \",\\\\\"name\\\\\":\";' mxbmrp3/core/http_server_snapshot.cpp"
# Input: keys are read only while a window of the game's process is in front; the mouse-wheel handler on the game
# window; the clipboard read; nothing presses keys.
ev src-input "cd \"\$SRC\" && grep -nE 'GetAsyncKeyState|m_bKeyboardFocus = (true|false)|mouseButton \\? m_bCursorEnabled' mxbmrp3/core/input_manager.cpp; grep -nE 'WM_MOUSEWHEEL|return 0;|CallWindowProc|SetWindowLongPtr|GetCurrentProcessId' mxbmrp3/core/mouse_wheel.cpp; grep -n 'HtmlUiBridge::hasInput' mxbmrp3/core/input_manager.cpp; grep -n 'OpenClipboard' mxbmrp3/core/hotkey_manager.cpp mxbmrp3/core/share_clipboard.cpp; grep -rnE 'SendInput|keybd_event|mouse_event|SetWindowsHookEx' mxbmrp3 --include=*.cpp --include=*.h || echo 'none of: SendInput, keybd_event, mouse_event, SetWindowsHookEx'"
# The crash handler: set at load for the whole game, writes a minidump to its own folder, then passes the crash on.
ev src-crash "cd \"\$SRC\" && grep -nE 'SetUnhandledExceptionFilter|MiniDumpWriteDump\\(|return s_previousFilter|EXCEPTION_CONTINUE_SEARCH' mxbmrp3/core/crash_handler.cpp; grep -n 'CrashHandler::install' mxbmrp3/core/plugin_manager.cpp"
# Registry and files: what the plugin reads; what Setup and the MSI write and delete; what the uninstallers remove and
# leave; the voice list read at load (Windows' speech library).
# D11 and C6: no web view or embedded browser anywhere in the plugin; web pages (the links in Settings, Brapped's
# page) open in the player's own browser through ShellExecute; Twitch chat is read with an anonymous login, no password;
# the only POST requests are the usage survey's events and the YouTube chat poll, and no request sends a file.
ev src-web "cd \"\$SRC\" && (grep -rliE 'webview|IWebBrowser|mshtml' mxbmrp3 || echo 'no web view'); grep -rnE 'ShellExecuteA?W?\\(' mxbmrp3 --include=*.cpp | grep -v '/tests/'; grep -nE 'justinfan|no PASS' mxbmrp3/core/twitch_chat_manager.cpp; grep -rnE 'WinHttpOpenRequest\\(.*\"POST\"|request\\(L\"POST\"' mxbmrp3 --include=*.cpp; grep -rnE 'WinHttpOpenRequest' mxbmrp3 --include=*.cpp | wc -l"
ev src-registry "cd \"\$SRC\" && grep -rnE 'Reg(OpenKeyEx|GetValue|QueryValueEx|SetValueEx|CreateKeyEx)' mxbmrp3 --include=*.cpp | grep -v test_; grep -nE 'RegistryValue|RemoveRegistry' packaging/msi/mxbmrp3.wxs packaging/msi/game.wxi; grep -nE 'enumerateTtsVoicesViaSapi|SPCAT_VOICES,' mxbmrp3/core/spotter_manager_audio.cpp"
ev src-files "cd \"\$SRC\" && grep -nE 'RemoveFolderEx|RemoveFile ' packaging/msi/game.wxi; grep -rnE 'DeleteFileA|RemoveDirectoryA|MoveFileExA' mxbmrp3 --include=*.cpp | grep -v test_; grep -n 'mxbmrp3_update_backup' docs/uninstallation.md docs/how-it-works.md | cut -c1-120"
money zip/mxbmrp3.dlo
ev strings-thirdparty "grep -nE '^#+ ' zip/THIRD_PARTY_LICENSES.md | head -40"
# The runs under Wine 11.23 (in the sandbox, offline), read against the bare demos: connections, files written in the game
# folder and the Wine user folders, the registry against the bare demo's, the plugin's own log lines about the speech
# voices, the bystander plugin's checks in the test host, and what Setup installed and the uninstaller left.
ev runs "cd \"\$RES\" && for d in baseline ride-defaults ride-hotkeys baseline-gpb ride-gpb hotkeys-crash helmet; do echo \"== \$d\"; sed -n 1p \$d/host.log; cat \$d/network.txt; echo; sed -E 's#cache/textures/[a-z0-9]+\$#cache/textures/(a cache file)#' \$d/files.diff | sort | uniq -c; [ -f \$d/registry.txt ] && cat \$d/registry.txt; [ -f \$d/mxbmrp3_log.txt ] && grep -E 'SAPI|Spotter:|Analytics|Update' \$d/mxbmrp3_log.txt | cut -c16-; grep -cE 'untouched' \$d/host.log; grep -E 'changed|PATCHED|hooked' \$d/host.log | head -3; done; echo '== setup-wine'; cat setup-wine/log.txt | grep -v AF_UNIX; sed -n '/outside/,\$p' setup-wine/install-files.txt; cat setup-wine/install-registry.txt; grep -E 'update_backup|^ +[0-9]+ MXBikes/plugins/\$' setup-wine/after-uninstall.txt; sed -n '/files left/,\$p' setup-wine/after-uninstall.txt"
# P10: what the release asks of Windows in rights: each program's manifest, an MSI's summary (whether Windows asks for
# administrator rights to install it), the service and driver calls, and every place a file asks for administrator rights
# or checks for them (privileges.py unpacks the release files itself, into a scratch folder).
ev privileges "privileges.py mxbmrp3-Setup.msi mxbmrp3.zip"
# C4: the fonts, images, sounds and models the release ships (in its data file), what each says about who made it, and the
# files that credit or license them.
ev assets "assets.py data zip"
# D5: the web overlay's bind address, a setting in the settings file, and the comment the plugin writes beside it.
ev strings-bind "{ strings -n 6 zip/mxbmrp3.dlo; strings -el -n 6 zip/mxbmrp3.dlo; } | grep -nE 'webServerBindAddress|Bind address|^127\\.0\\.0\\.1\$'"
