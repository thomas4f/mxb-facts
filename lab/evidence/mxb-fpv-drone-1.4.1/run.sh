#!/usr/bin/env bash
# MXB FPV Drone 1.4.1 (source public on GitHub, https://github.com/dmkrtz/mxb-fpvdrone, under its own source-available licence,
# which allows analysis by any means, running it in a test environment and publishing an MXB Facts card; s. 1).
# The folder holds, by their names, mxb_fpvdrone-1.4.1.zip from https://github.com/dmkrtz/mxb-fpvdrone/releases/tag/v1.4.1
# and fpvdrone-update-1.4.1.zip, fpvdrone-update.json and fpvdrone-update.json.sig from
# https://github.com/dmkrtz/mxb-fpvdrone/releases/tag/updates (fetched on 27 Dec 2026). Its zips name their files with
# backslashes (PowerShell's Compress-Archive), so this script unpacks them with Python's zipfile, turning them into folders.
# The second argument is a checkout of https://github.com/dmkrtz/mxb-fpvdrone at 23c4cba80032ea572381d2445d4b6c9dee68e01b
# (tag v1.4.1), with its history and its tags; the 1.2.0 card's commit c09f0b90e2befbf7d4f11e167f55c3ebe3894e46, fetched
# by its hash, is only needed for tag.txt. Needs GNU binutils, file, python3 with cryptography.
. "$(dirname "$0")/../ev.sh"
RES="$(cd "$OUT/../../results/mxb-fpv-drone-1.4.1" && pwd)"; export RES
unz() { python3 -I -c "import os,sys,zipfile
z=zipfile.ZipFile(sys.argv[1])
for i in z.infolist():
    n=i.filename.replace(chr(92),'/')
    p=os.path.join(sys.argv[2],n)
    if n.endswith('/'): os.makedirs(p,exist_ok=True); continue
    os.makedirs(os.path.dirname(p),exist_ok=True); open(p,'wb').write(z.read(i))" "$1" "$2"; }
(cd "$R" && rm -rf zip upd && unz mxb_fpvdrone-1.4.1.zip zip && unz fpvdrone-update-1.4.1.zip upd && cp zip/mxb_fpvdrone.dlo zip/mxb_fpvdrone/fpvdrone_core.dll .)
ev files "sha256sum mxb_fpvdrone-1.4.1.zip fpvdrone-update.json fpvdrone-update.json.sig fpvdrone-update-1.4.1.zip; python3 -I -c 'import zipfile,sys; [print(i.filename, i.file_size) for i in zipfile.ZipFile(sys.argv[1]).infolist()]' mxb_fpvdrone-1.4.1.zip; cd zip && find . -type f | sort | xargs sha256sum; echo '== the update zip'; cd ../upd && find . -type f | sort | xargs sha256sum"
ev file "cd zip && find . -type f -exec file {} + | sed 's/,.*//'"
pe mxb_fpvdrone.dlo
pe fpvdrone_core.dll
ev signature "for f in mxb_fpvdrone.dlo fpvdrone_core.dll; do objdump -p \$f | grep -E 'file format|Security Directory|Time/Date stamp|MajorLinkerVersion|MinorLinkerVersion'; done"
# Its update: offered through MXB-UI from its own release "updates", signed with the key it names in version.h.
ev update-sig "cat fpvdrone-update.json; echo; python3 -I \"$OUT/verify_sig.py\" \"\$SRC/version.h\" fpvdrone-update.json fpvdrone-update.json.sig; echo '-- the 1.4.1 update zip is the release zip:'; sha256sum fpvdrone-update-1.4.1.zip mxb_fpvdrone-1.4.1.zip; cat \"\$SRC/version.h\"; grep -rn 'WinHttp\\|InternetOpen\\|URLDownload\\|socket(\\|https://' \"\$SRC\" --include=*.h --include=*.cpp | grep -v 'example.com' || echo 'no network call in the plugin source'"
# Hooks: the six import slots it exchanges at start; the code hook on the game's view setup, installed from the first frame
# (it only watches while the drone is off) if its 16 bytes are the ones expected; the controller slot; the sendto slot (Online only).
ev src-hooks "cd \"\$SRC\" && grep -n -A8 'static Import imports' loader.cpp; grep -n -A11 '^static bool replace' loader.cpp; sed -n '1,13p;34,61p' camhook.h; grep -n -B1 -A1 'camInstall()' drone.h | cut -c1-220; sed -n '1,8p;31,61p' pad_route.cpp; cat netwatch.h | cut -c1-220"
# Game memory: what it reads and writes outside the plugin interface.
ev src-memory "cd \"\$SRC\" && grep -n 'GetModuleHandleW(nullptr)' *.h *.cpp | cut -c1-200; grep -n -A6 '^static void holdExternalCamera' drone.h; sed -n '90,99p' spatial.h; sed -n '1,8p' fovmem.h; sed -n '12,26p' hud.h; sed -n '1,4p' hwwatch.h; grep -n 'hwwatch.flag' hwwatch.h | head -3"
# Switching the drone on: the camera mode and the replay camera are set before the view hook is checked; when it fails, they stay.
ev src-toggle "cd \"\$SRC\" && grep -n -A26 '^static void toggle(bool on)' drone.h | cut -c1-230"
# The replay camera: a global int of the game, found by a byte pattern, set to Free Roam while the drone flies in a replay.
ev src-replaycam "cd \"\$SRC\" && sed -n '1,11p;24,56p' replaycam.h | cut -c1-220"
# Input: its keys (only with the game in front), the controller held at neutral while it flies, Space for the replay overlay.
ev src-input "cd \"\$SRC\" && grep -n 'GetAsyncKeyState\\|GetForegroundWindow\\|SendInput' *.h *.cpp | cut -c1-200"
# Online (new in 1.4): off until the player switches it on; what is sent, to whom, and what comes back.
ev src-online "cd \"\$SRC\" && sed -n '1,26p' online.h; grep -n 'onlineOn' tune.h | cut -c1-200; grep -n 'What is sent while it is on' tune.h | cut -c1-900; grep -n -A17 '^static void steamAsk' online.h | cut -c1-220; grep -n -A12 '^static void tick' online.h | cut -c1-240; grep -n -A13 '^static void haveModel' online.h | cut -c1-240; grep -n 'api/voice/join\\|api/voice/leave\\|relay/ws\\|relay/model\\|install.id\\|fpvdrone_install' online.h | cut -c1-220"
ev src-model "cd \"\$SRC\" && sed -n '1,26p' rtmodel.h; grep -n -A3 '^static Result parse' rtmodel.h | cut -c1-200"
# Files: its folder next to the plugin (log, settings, core copies, the Studio drone, the cache of other drones), the export and
# import files the player picks in a file dialog, and nothing else.
ev src-files "cd \"\$SRC\" && grep -n '_wfopen\\|CopyFileW\\|fs::remove\\|create_directories\\|CreateDirectoryW\\|CreateProcessW\\|explorer.exe\\|OpenClipboard\\|GetSaveFileName\\|GetOpenFileName\\|bak_' *.h *.cpp | cut -c1-200; grep -rnE 'Reg(Set|Create|Delete|Open)|SHGetKnownFolderPath|APPDATA|AddVectoredExce|SetUnhandledExceptionFilter|ShellExecute' *.h *.cpp | cut -c1-160"
# Other plugins and programs: MXB-UI through its plugin interface, TrackTalk's state, Steam's user ID, MXB Graphics' export,
# loaded module names, Graphics Overhaul's log date.
ev src-other "cd \"\$SRC\" && sed -n '43,66p' core.cpp; grep -n 'GetModuleHandleW(L\\|GetModuleHandleA(\\|LoadLibrary' *.h *.cpp | cut -c1-200"
# Which source the release was built from: the tag, its version.h and the release's version text and build time.
ev tag "strings -n 8 fpvdrone_core.dll | grep FPVCORE-VERSION; for f in mxb_fpvdrone.dlo fpvdrone_core.dll; do echo \"\$f\"; objdump -p \$f | grep -E 'Time/Date'; done; cd \"\$SRC\" && git rev-parse v1.4.1^{commit} HEAD && git log --format='%H %ad %s' --date=iso -1 v1.4.1 | cut -c1-160; (git merge-base --is-ancestor c09f0b90e2befbf7d4f11e167f55c3ebe3894e46 HEAD && echo '1.2.0 commit is an ancestor' || echo '1.2.0 commit c09f0b9 is not in this history'); grep -n 'FPV_VERSION \"' version.h"
ev licence "cd \"\$SRC\" && sed -n '1,30p' LICENSE"
ev repo-files "cd \"\$SRC\" && git rev-parse HEAD && git ls-files | wc -l && (git ls-files -z | xargs -0 file | grep -E 'PE32|ELF|Mach-O|WebAssembly|byte-compiled' || echo 'no prebuilt program file in the repository'); ls -a; git log --format='%ad' --date=short | sort | uniq -c; git rev-list --count HEAD"
ev deps "cd \"\$SRC\" && cat CMakeLists.txt; grep -nE 'runs-on|uses:|vswhere|cmake' .github/workflows/release.yml build.ps1 release.ps1; grep -rn '#include <' --include=*.h --include=*.cpp . | sed 's/.*#include //' | sort | uniq -c | sort -rn"
ev src-credits "cd \"\$SRC\" && grep -n -i 'kenney\\|cc0\\|licen' README.md docs/*.md | cut -c1-200; ls assets/prompts | head -3"
ev src-release "cd \"\$SRC\" && sed -n '1,40p' .github/workflows/release.yml; sed -n '1,12p' release.ps1; sed -n '1,8p' docs/RELEASE-CI.md"
ev strings-urls "{ strings -n 6 mxb_fpvdrone.dlo fpvdrone_core.dll; strings -el -n 6 mxb_fpvdrone.dlo fpvdrone_core.dll; } | grep -oE 'https?://[A-Za-z0-9./_?=%-]+|[a-z0-9.-]+\\.mxb-mods\\.com[A-Za-z0-9./_-]*|/relay/[a-z/]+|/api/voice/[a-z]+' | sort -u"
money mxb_fpvdrone.dlo fpvdrone_core.dll
ev privileges "privileges.py mxb_fpvdrone-1.4.1.zip"
ev assets "assets.py mxb_fpvdrone-1.4.1.zip"
ev runs "cd \"\$RES\" && for d in baseline ride-fpv; do echo \"== \$d\"; sed -n 1p \$d/host.log; grep -v 'htons(53)' \$d/network.txt | grep -v 'SOCK_DGRAM'; echo; sed 's|/[^/]*\$||' \$d/files.diff | sort | uniq -c; done; echo '== the plugin log of the ride'; cat ride-fpv/fpvdrone.log"
