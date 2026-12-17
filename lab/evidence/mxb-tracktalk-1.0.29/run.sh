#!/usr/bin/env bash
# MXB TrackTalk 1.0.29 (source public on GitHub under its own source-available licence, which allows analysis, decompiling and
# running it; s. 1). It ships as its GitHub release v1.0.29 (zip and its own installer), as an option of MXB-UI 1.2.0's
# installer, and as its own signed update. The folder holds, by their names, mxb-tracktalk-1.0.29.zip, MXB-TrackTalk-Setup.exe
# and SHA256SUMS.txt from https://github.com/dmkrtz/mxb-tracktalk/releases/tag/v1.0.29, tracktalk-update.json,
# tracktalk-update.json.sig and tracktalk-update-1.0.29.zip from https://github.com/dmkrtz/mxb-tracktalk/releases/tag/updates,
# and MXB-UI-Setup.exe from MXB-UI's release v1.2.0; this script unpacks the zips and installers (7-Zip, NSIS). The second argument is a checkout of https://github.com/dmkrtz/mxb-tracktalk at
# 1c50b8d65716c45cce0acbad020b2ed88c358476 (tag v1.0.29), with its history: MXB-UI's v1.2.0 checks out 7370ce3c (the next commit, which changes only docs/TRACKTALK.md) as voice/.
# Its rebuild (it is built by MXB-UI's build.ps1, with MXB-UI's headers) is lab/evidence/mxb-ui-1.2.0/rebuild.txt.
# Needs GNU binutils, file, unzip and python3.
. "$(dirname "$0")/../ev.sh"
RES="$(cd "$OUT/../../results/mxb-tracktalk-1.0.29" && pwd)"; export RES
(cd "$R" && rm -rf zip upd ui setup && mkdir zip upd ui setup && { unzip -q -d zip mxb-tracktalk-1.0.29.zip 2>/dev/null || true; } && { unzip -q -d upd tracktalk-update-1.0.29.zip 2>/dev/null || true; } && { 7z x -y -oui MXB-UI-Setup.exe >/dev/null 2>&1 || true; } && { 7z x -y -osetup MXB-TrackTalk-Setup.exe >/dev/null 2>&1 || true; })
ev files "cat tracktalk-update.json; echo; cat SHA256SUMS.txt; sha256sum mxb-tracktalk-1.0.29.zip MXB-TrackTalk-Setup.exe SHA256SUMS.txt tracktalk-update.json tracktalk-update.json.sig tracktalk-update-1.0.29.zip MXB-UI-Setup.exe; cd zip && find . -type f | sort | xargs sha256sum; echo '== the same program files in the update, its own installer and MXB-UI 1.2.0 installer'; cd ../upd && find . -name '*.dl*' | sort | xargs sha256sum; cd ../setup && find . -name '*.dl*' -o -name '*.exe' | sort | xargs sha256sum; cd ../ui/\\\$_58_/plugins && sha256sum mxb_tracktalk.dlo mxb_tracktalk_data/tracktalk_core.dll"
# Its update: the signed description with the key the plugin names in its MXBUI_UPDATE_INFO (since 1.0.26 its own key and channel).
ev update-sig "cat tracktalk-update.json; echo; python3 -I \"$OUT/verify_sig.py\" \"\$SRC/src/tracktalk.cpp\" tracktalk-update.json tracktalk-update.json.sig tracktalk-update-1.0.29.zip"
# Its own installer: MXB-UI's script built for TrackTalk (package/MXB-UI.nsi with PRODUCT=tracktalk, in MXB-UI's repository).
ev setup "file MXB-TrackTalk-Setup.exe | sed 's/,.*//'; cd setup && find . -type f | sort | sed 's|^./||' | grep -E 'plugins/[^/]+\$|\\.dl|\\.exe' "
ev file "cd zip && find . -type f -exec file {} + | grep -E 'PE32|ELF|script' | sed 's/,.*//'"
cp "$R/zip/plugins/mxb_tracktalk.dlo" "$R/zip/plugins/mxb_tracktalk_data/tracktalk_core.dll" "$R/zip/plugins/mxb_tracktalk_data/WebView2Loader.dll" "$R/"
pe mxb_tracktalk.dlo
pe tracktalk_core.dll
ev signature "for f in mxb_tracktalk.dlo tracktalk_core.dll WebView2Loader.dll; do echo \"== \$f\"; objdump -p \$f | grep -E 'Security Directory|Time/Date stamp'; done; sha256sum WebView2Loader.dll"
ev repo-files "cd \"\$SRC\" && git rev-parse HEAD && git ls-files | wc -l && (git ls-files .github | grep . || echo 'no .github folder: no build workflow of its own') && (git ls-files -z | xargs -0 file | grep -E 'PE32|ELF|Mach-O|WebAssembly|byte-compiled' || echo 'no prebuilt program file in the repository'); grep -n 'include' src/tracktalk.cpp | grep '\"'; git log --format='%ad' --date=short | sort | uniq -c"
ev src-about "cd \"\$SRC\" && sed -n '1,15p' src/tracktalk.cpp; sed -n '1,12p' src/srvaddr.h"
# Defaults: off on a new installation; the settings file it writes; the sendto watch only while on.
ev src-defaults "cd \"\$SRC\" && grep -n -A8 '^struct Cfg' src/tracktalk.cpp; grep -n 'srvaddr::Start\\|srvaddr::Stop' src/tracktalk.cpp; git log --format='%h %s' -1 e8df16b"
ev src-join "cd \"\$SRC\" && grep -n -A12 'the room: POST /api/voice/join' src/tracktalk.cpp | cut -c1-260; grep -n 'ICE\\|wss://\\|stun:\\|turn:\\|iceTransportPolicy\\|relay\\|direct' web/voice.js src/tracktalk.cpp | cut -c1-240 | head -40"
# Updates: only through MXB-UI's update window (its MXBUI_UpdateInfo export); no updater of its own.
ev src-update "cd \"\$SRC\" && grep -n 'MXBUI_UPDATE_INFO\\|auto_update\\|WinHttpOpen' src/tracktalk.cpp | cut -c1-240; git log --format='%h %s' -1 0460e93; ls src"
ev src-input "cd \"\$SRC\" && grep -n 'GetAsyncKeyState\\|GetForegroundWindow' src/overlay.h src/tracktalk.cpp | cut -c1-220"
ev src-api "cd \"\$SRC\" && sed -n '1,20p' tracktalk_api.h; grep -n 'TrackTalk_State' src/tracktalk.cpp | head -4"
ev src-files "cd \"\$SRC\" && grep -nE 'LOCALAPPDATA|MXBTrackTalk|tracktalk.log|settings.ini|DeleteFile|RemoveDirectory|MoveFileEx' src/*.cpp src/*.h | cut -c1-200 | head -30; grep -rnE 'RegSetValue|RegCreateKey|CreateProcess|ShellExecute|SetWindowsHookEx|SendInput|SetUnhandledExceptionFilter' src || echo 'none of: registry writes, CreateProcess, ShellExecute, SetWindowsHookEx, SendInput, crash handler'"
ev src-credits "ls zip/plugins/mxb_tracktalk_data/licenses; cd \"\$SRC\" && cat THIRD-PARTY-NOTICES.md | head -40"
ev strings-urls "{ strings -n 6 tracktalk_core.dll mxb_tracktalk.dlo; strings -el -n 6 tracktalk_core.dll mxb_tracktalk.dlo; cat zip/plugins/mxb_tracktalk_data/web/*.js zip/plugins/mxb_tracktalk_data/web/*.html; } | grep -oE '(https?://|wss://|stun:|turn:)[A-Za-z0-9./_?=%:-]+' | sort -u"
money tracktalk_core.dll mxb_tracktalk.dlo
ev privileges "privileges.py mxb-tracktalk-1.0.29.zip"
ev assets "assets.py mxb-tracktalk-1.0.29.zip"
ev runs "cd \"\$RES\" && for d in baseline ride-tt; do echo \"== \$d\"; sed -n 1p \$d/host.log; grep -v 'htons(53)' \$d/network.txt | grep -v 'SOCK_DGRAM'; echo; sed 's|/[^/]*\$||' \$d/files.diff | sort | uniq -c; done; echo '== the plugin log of the ride'; cat ride-tt/tracktalk.log 2>/dev/null; echo '== settings.ini written'; cat ride-tt/settings.ini 2>/dev/null"
