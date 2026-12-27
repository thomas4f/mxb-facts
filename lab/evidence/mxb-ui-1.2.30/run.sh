#!/usr/bin/env bash
# MXB-UI 1.2.30 (source public on GitHub under its own source-available licence, which allows analysis, decompiling and running
# it; s. 1). The folder holds, by their names, the files of https://github.com/dmkrtz/mxb-ui/releases/tag/v1.2.30
# (MXB-UI-Setup.exe, mxb-htmlui-latest.zip, SHA256SUMS.txt, mxb-ui-sdk.zip), the same names from its CI build's release
# https://github.com/dmkrtz/mxb-ui/releases/tag/ci-v1.2.30, the CI build's pre-release, which since 1.1.3 carries only the plugin zip, named mxb-htmlui-preview-<version>.zip
# (mxb-htmlui-preview-1.2.30.zip; the setup is built by the author, tools/Publish-Site.ps1), and the signed update of https://github.com/dmkrtz/mxb-ui/releases/tag/updates (update.json,
# update.json.sig, mxb-ui-update-1.2.30.zip). This script unpacks the zips and the installer (7-Zip, NSIS).
# The second argument is a checkout of https://github.com/dmkrtz/mxb-ui at 7312c9fe590a111835b3307197b28c63c9ed2b6b
# (tag v1.2.30), with its history and its two submodules checked out: voice/ (mxb-tracktalk a475f29f9710815f255be4547611bf0f732c0802)
# and fixes/ (mxb-runtime-fixes 8e2383853ad8b422b3feb78baa69864d7470f151). For the rebuild, TC names the unpacked winlibs
# compiler (rebuild.sh says which). Needs GNU binutils, file, unzip, 7z, python3 with cryptography, and the lab's Wine for the rebuild.
. "$(dirname "$0")/../ev.sh"
RES="$(cd "$OUT/../../results/mxb-ui-1.2.30" && pwd)"; export RES
(cd "$R" && rm -rf zip upd setup && mkdir zip upd setup && { unzip -q -d zip mxb-htmlui-latest.zip 2>/dev/null || true; } && { unzip -q -d upd mxb-ui-update-1.2.30.zip 2>/dev/null || true; } && { 7z x -y -osetup MXB-UI-Setup.exe >/dev/null 2>&1 || true; })
ev files "sha256sum MXB-UI-Setup.exe mxb-htmlui-latest.zip SHA256SUMS.txt mxb-ui-sdk.zip update.json update.json.sig mxb-ui-update-1.2.30.zip; unzip -l mxb-ui-sdk.zip; cd zip && find . -type f | sort | xargs sha256sum"
# The release is the CI build: the same installer and zip as the release the workflow made from the tag.
ev ci "sha256sum mxb-htmlui-preview-1.2.30.zip mxb-htmlui-latest.zip; cmp mxb-htmlui-preview-1.2.30.zip mxb-htmlui-latest.zip && echo 'release zip = CI build'; cat SHA256SUMS.txt; cd setup/\\\$_58_/plugins && sha256sum mxb_htmlui.dlo mxb_htmlui_data/mxbui_core.dll ../../../zip/plugins/mxb_htmlui.dlo ../../../zip/plugins/mxb_htmlui_data/mxbui_core.dll"
ev file "unzip -l mxb-htmlui-latest.zip | tail -1; cd zip && find . -type f -exec file {} + | grep -E 'PE32|ELF|script' | sed 's/,.*//'; cd ../upd && find . -name '*.dl*' | sort | xargs sha256sum"
ev setup "file MXB-UI-Setup.exe | sed 's/,.*//'; cd setup && find . -type f -name '*.dl*' -o -type f -name '*.exe' | sort | xargs sha256sum"
cp "$R/zip/plugins/mxb_htmlui_data/mxbui_core.dll" "$R/zip/plugins/mxb_htmlui.dlo" "$R/"
pe mxbui_core.dll
pe mxb_htmlui.dlo
ev signature "for f in mxbui_core.dll mxb_htmlui.dlo MXB-UI-Setup.exe; do objdump -p \$f | grep -E 'file format|Security Directory|Time/Date stamp'; done"
# The update the plugin offers: the signed description (the key from the source) and the zip's hash in it.
ev update-sig "cat update.json; echo; python3 -I \"$OUT/verify_sig.py\" \"\$SRC/src/update_pubkey.h\" update.json update.json.sig mxb-ui-update-1.2.30.zip; grep -n 'update_url' \"\$SRC/htmlui.ini\""
# The release rebuilt from the source with the compiler build.ps1 names, compared byte for byte.
ev rebuild "\"$OUT/rebuild.sh\" \"\$SRC\" \"\$TC\" \"\$W/build\" && cd setup/\\\$_58_/plugins && sha256sum \"\$W/build/data/mxbui_core.dll\" mxb_htmlui_data/mxbui_core.dll \"\$W/build/mxb_htmlui.dlo\" mxb_htmlui.dlo \"\$W/build/data/tracktalk_core.dll\" mxb_tracktalk_data/tracktalk_core.dll \"\$W/build/mxb_tracktalk.dlo\" mxb_tracktalk.dlo && cmp \"\$W/build/data/mxbui_core.dll\" mxb_htmlui_data/mxbui_core.dll && cmp \"\$W/build/mxb_htmlui.dlo\" mxb_htmlui.dlo && cmp \"\$W/build/data/tracktalk_core.dll\" mxb_tracktalk_data/tracktalk_core.dll && cmp \"\$W/build/mxb_tracktalk.dlo\" mxb_tracktalk.dlo && echo 'all four identical (the setup carries the same mxb_htmlui files as the zip, ci.txt)'; sha256sum mxb_fixes.dlo"
ev repo-files "cd \"\$SRC\" && git rev-parse HEAD && git ls-files | wc -l && git ls-tree HEAD voice fixes && (git ls-files -z | xargs -0 file | grep -E 'PE32|ELF|Mach-O|WebAssembly|byte-compiled' || echo 'no prebuilt program file in the repository'); sed -n '1,13p' .github/workflows/build.yml; git log --format='%ad' --date=short | sort | uniq -c"
ev deps "cd \"\$SRC\" && grep -nE 'WINLIBS_URL|WINLIBS_SHA256|node-version|python-version|uses:|nsis' .github/workflows/build.yml; grep -rn 'MinHook 1\\|minhook' build.ps1 | head -2; grep -n 'LIBDEFLATE_VERSION_STRING' fixes/third_party/libdeflate/libdeflate.h; sed -n '/^## /p' THIRD-PARTY-NOTICES.md"
# Updates: what is checked, what is asked, which plugins it updates, the restart helper.
ev src-update "cd \"\$SRC\" && sed -n '1,9p' src/update.h; grep -n -A5 '^// The update may carry' src/update.h; grep -n 'kOwnPlugins\\[\\]\\|GetModuleHandleW(k.dlo)\\|Restart now\\|powershell.exe\\|SteamExe' src/update.h | cut -c1-220"
# The installer: which parts are ticked, administrator rights, what the uninstaller removes.
ev src-installer "cd \"\$SRC\" && grep -nE 'RequestExecutionLevel|^Section|SectionIn|Elevate|WriteRegStr|DeleteRegKey|RMDir|MUI_PAGE_COMPONENTS' package/MXB-UI.nsi | cut -c1-200"
# Online Services: defaults, the first-start choice that holds everything back, what the heartbeat carries, the server list.
ev src-online "cd \"\$SRC\" && sed -n '1,7p' src/online.h; grep -n 'iniBit(g_onOnline\\|iniBit(g_onVis\\|iniBit(g_onList' src/modules/modhost.cpp | cut -c1-200; grep -n -A11 '^static bool OnlineConsentPending' src/htmlui.cpp; grep -n 'OnlineConsentPending()' src/online.h src/serverlist.h; sed -n '1,10p;27,30p;96p;123p' web/welcome.js | cut -c1-220; grep -nE 'install_id|kHost|/api/|guid|riders' src/online.h | cut -c1-220 | head -24; sed -n '1,9p' src/serverlist.h; grep -n '/api/submit' src/serverlist.h"
ev src-mxbmods "cd \"\$SRC\" && sed -n '1,12p' src/mxbmods.h; grep -n -B2 -A12 '^static bool Allowed' src/modsweb.h; grep -n 'AddScriptToExecuteOnDocumentCreated\\|ExecuteScript\\|CookieManager' src/modsweb.h || echo 'no script or cookie call in the mods browser'"
ev src-music "cd \"\$SRC\" && sed -n '1,8p' src/modules/musicsrv.cpp; sed -n '1,20p' src/modules/ytedge.cpp; grep -n 'YouTube sign-in\\|ytedge.*ignored' src/modules/music.cpp; grep -n 'remote-debugging\\|--app=\\|inprivate' src/modules/spotify.cpp src/modules/ytedge.cpp | cut -c1-200"
ev src-reports "cd \"\$SRC\" && sed -n '1,12p' src/report.h; sed -n '1,8p' src/crash.h; grep -n 'SetUnhandledExceptionFilter' src/crash.h; grep -n 'int crashReports' src/modules/modhost.cpp; grep -n 'report_url' src/htmlui.cpp"
ev src-memory "cd \"\$SRC\" && sed -n '1,12p' src/betterchat.h; sed -n '1,6p' src/sigs.h; sed -n '1,13p' src/gameassets.h"
ev src-hooks "cd \"\$SRC\" && grep -cE 'MH_CreateHook|PatchImport\\(|VirtualProtect' src/*.cpp src/*.h src/modules/*.cpp src/modules/*.h | grep -v ':0'; grep -n 'exe+0x\\|SetWindowLongPtr[AW](g_hwnd' src/htmlui.cpp src/modules/native_rig.cpp | head; sed -n '8,14p' src/htmlui.cpp; grep -n 'plugin stays passive' src/htmlui.cpp; sed -n '1,8p' src/inframe.cpp"
ev src-input "cd \"\$SRC\" && sed -n '1,5p' src/modules/dimouse.cpp; grep -n 'GetForegroundWindow() == g_hwnd' src/htmlui.cpp | head -8; grep -n 'SendInput\\|static void DmKey' src/htmlui.cpp"
ev src-files "cd \"\$SRC\" && grep -nE 'LOCALAPPDATA|MXBikesHtmlUI|mxb-ui.htmlui|WebView2-mods|edge-youtube|downloads' src/htmlui.cpp src/update.h src/modsweb.h src/modules/ytedge.cpp src/modules/spotify.cpp src/loader.cpp src/gameassets.h | cut -c1-220 | head -30; grep -nE 'RemoveTree\\(|DeleteFile[AW]?\\(' src/*.h src/*.cpp src/modules/*.cpp | cut -c1-200 | head -20"
ev src-registry "cd \"\$SRC\" && grep -rnE 'RegSetValue|RegCreateKey|RegDeleteValue|RegGetValue|RegQueryValue|RegOpenKey' src | cut -c1-200"
ev src-processes "cd \"\$SRC\" && grep -rnE 'CreateProcessW?\\(|ShellExecuteW?\\(' src | cut -c1-200"
ev src-plugin-api "objdump -p mxbui_core.dll | grep -E '^\\s+\\[ *[0-9]+\\] '; cd \"\$SRC\" && sed -n '1,12p' src/mxbui_plugin_api.h"
ev strings-urls "{ strings -n 6 mxbui_core.dll mxb_htmlui.dlo; strings -el -n 6 mxbui_core.dll mxb_htmlui.dlo; } | grep -oE 'https?://[A-Za-z0-9./_?=%-]+' | sort -u"
money mxbui_core.dll mxb_htmlui.dlo
ev privileges "privileges.py MXB-UI-Setup.exe mxb-htmlui-latest.zip mxb-ui-update-1.2.30.zip"
ev assets "assets.py mxb-htmlui-latest.zip"
ev runs "cd \"\$RES\" && for d in baseline ride-ui; do echo \"== \$d\"; sed -n 1p \$d/host.log; grep -v 'htons(53)' \$d/network.txt | grep -v 'SOCK_DGRAM'; echo; sed 's|/[^/]*\$||' \$d/files.diff | sort | uniq -c; done; echo '== the plugin log of the ride'; cat ride-ui/htmlui.log 2>/dev/null"
