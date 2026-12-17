#!/usr/bin/env bash
# MXB FPV Drone 1.1.1 (source public on GitHub, https://github.com/dmkrtz/mxb-fpvdrone; the repository has no licence file).
# The folder holds, by their names, mxb_fpvdrone-1.1.1.zip from https://github.com/dmkrtz/mxb-fpvdrone/releases/tag/v1.1.1
# and fpvdrone-update.json, fpvdrone-update.json.sig and fpvdrone-update-1.1.1.zip from
# https://github.com/dmkrtz/mxb-fpvdrone/releases/tag/updates. Its zips name their files with backslashes (PowerShell's
# Compress-Archive), so this script unpacks them with Python's zipfile, turning them into folders.
# The second argument is a checkout of https://github.com/dmkrtz/mxb-fpvdrone at 220f2c13f5e81a39fe9b8bcb40c4e9c140baf1d1
# (tag v1.1.1), with its history. Needs GNU binutils, file, python3 with cryptography.
. "$(dirname "$0")/../ev.sh"
RES="$(cd "$OUT/../../results/mxb-fpv-drone-1.1.1" && pwd)"; export RES
unz() { python3 -I -c "import os,sys,zipfile
z=zipfile.ZipFile(sys.argv[1])
for i in z.infolist():
    n=i.filename.replace(chr(92),'/')
    p=os.path.join(sys.argv[2],n)
    if n.endswith('/'): os.makedirs(p,exist_ok=True); continue
    os.makedirs(os.path.dirname(p),exist_ok=True); open(p,'wb').write(z.read(i))" "$1" "$2"; }
(cd "$R" && rm -rf zip upd && unz mxb_fpvdrone-1.1.1.zip zip && unz fpvdrone-update-1.1.1.zip upd && cp zip/mxb_fpvdrone.dlo zip/mxb_fpvdrone/fpvdrone_core.dll .)
ev files "sha256sum mxb_fpvdrone-1.1.1.zip fpvdrone-update.json fpvdrone-update.json.sig fpvdrone-update-1.1.1.zip; python3 -I -c 'import zipfile,sys; [print(i.filename, i.file_size) for i in zipfile.ZipFile(sys.argv[1]).infolist()]' mxb_fpvdrone-1.1.1.zip; cd zip && find . -type f | sort | xargs sha256sum; echo '== the update zip'; cd ../upd && find . -type f | sort | xargs sha256sum"
ev file "cd zip && find . -type f -exec file {} + | sed 's/,.*//'"
pe mxb_fpvdrone.dlo
pe fpvdrone_core.dll
ev signature "for f in mxb_fpvdrone.dlo fpvdrone_core.dll; do objdump -p \$f | grep -E 'file format|Security Directory|Time/Date stamp|MajorLinkerVersion|MinorLinkerVersion'; done"
# Its update: offered through MXB-UI from its own release "updates", signed with the key it names in version.h.
ev update-sig "cat fpvdrone-update.json; echo; python3 -I \"$OUT/verify_sig.py\" \"\$SRC/version.h\" fpvdrone-update.json fpvdrone-update.json.sig fpvdrone-update-1.1.1.zip; cat \"\$SRC/version.h\"; grep -rn 'WinHttp\\|InternetOpen\\|URLDownload\\|socket(\\|https://' \"\$SRC\" --include=*.h --include=*.cpp | grep -v 'example.com' || echo 'no network call in the plugin source'"
# Hooks: the game's imports it exchanges at start, the code hook on the view setup and the controller hook, both only with the drone on.
ev src-hooks "cd \"\$SRC\" && grep -n 'static Import imports' -A8 loader.cpp; grep -n -A11 '^static bool replace' loader.cpp; grep -n -A14 '^API int Startup' loader.cpp; sed -n '1,13p;36,60p' camhook.h; sed -n '1,8p;34,60p' pad_route.cpp; grep -n 'static bool want\\|want()' loader.cpp | cut -c1-160"
# Game memory: what it reads and writes outside the plugin interface.
ev src-memory "cd \"\$SRC\" && grep -n 'GetModuleHandleW(nullptr)' *.h *.cpp | cut -c1-200; sed -n '61,66p' drone.h; sed -n '12,26p' hud.h; sed -n '1,4p' hwwatch.h; grep -n 'hwwatch.flag' hwwatch.h | head -3"
# Input: its keys (only with the game in front), the controller held at neutral while it flies, Space for the replay overlay.
ev src-input "cd \"\$SRC\" && sed -n '28,47p' drone.h; sed -n '108,114p' drone.h; grep -n 'GetAsyncKeyState\\|GetForegroundWindow\\|SendInput' *.h *.cpp | cut -c1-200"
# Files: its folder next to the plugin (log, settings, core copies, exports), nothing else.
ev src-files "cd \"\$SRC\" && grep -n '_wfopen\\|CopyFileW\\|fs::remove\\|create_directories\\|CreateProcessW\\|explorer.exe\\|OpenClipboard' *.h *.cpp | cut -c1-200; grep -rnE 'Reg(Set|Create|Delete|Open)|SHGetKnownFolderPath|APPDATA|AddVectoredExceptionHandler|SetUnhandledExceptionFilter|CreateService|Run\\\\\\\\' --include=*.h --include=*.cpp . || echo 'no registry, app data folder, crash handler, service or autostart call'"
# Other plugins and programs: MXB-UI through its plugin interface, MXB Graphics' export, loaded module names, Graphics Overhaul's log date.
ev src-other "cd \"\$SRC\" && sed -n '41,61p' core.cpp; sed -n '219,229p' mxbui_plugin_api.h; grep -n 'soft_oal' spatial.h buzz.h | cut -c1-160"
ev repo-files "cd \"\$SRC\" && git rev-parse HEAD && git ls-files | wc -l && (git ls-files -z | xargs -0 file | grep -E 'PE32|ELF|Mach-O|WebAssembly|byte-compiled' || echo 'no prebuilt program file in the repository'); ls -a; git log --format='%ad' --date=short | sort | uniq -c; git rev-list --count HEAD"
ev deps "cd \"\$SRC\" && cat CMakeLists.txt; grep -nE 'runs-on|uses:|vswhere|cmake' .github/workflows/release.yml build.ps1 release.ps1; grep -rn '#include <' --include=*.h --include=*.cpp . | sed 's/.*#include //' | sort | uniq -c | sort -rn"
ev src-credits "cd \"\$SRC\" && grep -n -i 'kenney\\|cc0\\|licen' README.md docs/*.md | cut -c1-200; ls assets/prompts | head -3"
ev src-release "cd \"\$SRC\" && sed -n '1,40p' .github/workflows/release.yml; sed -n '1,12p' release.ps1; sed -n '1,8p' docs/RELEASE-CI.md"
ev strings-urls "{ strings -n 6 mxb_fpvdrone.dlo fpvdrone_core.dll; strings -el -n 6 mxb_fpvdrone.dlo fpvdrone_core.dll; } | grep -oE 'https?://[A-Za-z0-9./_?=%-]+' | sort -u"
money mxb_fpvdrone.dlo fpvdrone_core.dll
ev privileges "privileges.py mxb_fpvdrone-1.1.1.zip"
ev assets "assets.py mxb_fpvdrone-1.1.1.zip"
ev runs "cd \"\$RES\" && for d in baseline ride-fpv; do echo \"== \$d\"; sed -n 1p \$d/host.log; grep -v 'htons(53)' \$d/network.txt | grep -v 'SOCK_DGRAM'; echo; sed 's|/[^/]*\$||' \$d/files.diff | sort | uniq -c; done; echo '== the plugin log of the ride'; cat ride-fpv/fpvdrone.log"
