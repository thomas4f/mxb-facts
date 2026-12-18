#!/usr/bin/env bash
# MXB FPV Drone 1.2.0 (source public on GitHub, https://github.com/dmkrtz/mxb-fpvdrone; the repository has no licence file).
# The folder holds, by their names, mxb_fpvdrone-1.2.0.zip from https://github.com/dmkrtz/mxb-fpvdrone/releases/tag/v1.2.0
# and fpvdrone-update-1.2.0.zip from https://github.com/dmkrtz/mxb-fpvdrone/releases/tag/updates (the signed description
# there, fpvdrone-update.json and its .sig, names 1.3.2 by now; they are kept as fetched on 18 Dec 2026). Its zips name their files with backslashes (PowerShell's
# Compress-Archive), so this script unpacks them with Python's zipfile, turning them into folders.
# The second argument is a checkout of https://github.com/dmkrtz/mxb-fpvdrone at c09f0b90e2befbf7d4f11e167f55c3ebe3894e46
# (branch claude/project-thread-5s2yvv, "1.2.0: ..."), with its history and its tags. The tag v1.2.0 points at its parent,
# e07e3f45e2e5b5d892cfd592f98b44029ed8879d, whose version.h still says 1.1.6 (tag.txt). Needs GNU binutils, file, python3 with cryptography.
. "$(dirname "$0")/../ev.sh"
RES="$(cd "$OUT/../../results/mxb-fpv-drone-1.2.0" && pwd)"; export RES
unz() { python3 -I -c "import os,sys,zipfile
z=zipfile.ZipFile(sys.argv[1])
for i in z.infolist():
    n=i.filename.replace(chr(92),'/')
    p=os.path.join(sys.argv[2],n)
    if n.endswith('/'): os.makedirs(p,exist_ok=True); continue
    os.makedirs(os.path.dirname(p),exist_ok=True); open(p,'wb').write(z.read(i))" "$1" "$2"; }
(cd "$R" && rm -rf zip upd && unz mxb_fpvdrone-1.2.0.zip zip && unz fpvdrone-update-1.2.0.zip upd && cp zip/mxb_fpvdrone.dlo zip/mxb_fpvdrone/fpvdrone_core.dll .)
ev files "sha256sum mxb_fpvdrone-1.2.0.zip fpvdrone-update.json fpvdrone-update.json.sig fpvdrone-update-1.2.0.zip; python3 -I -c 'import zipfile,sys; [print(i.filename, i.file_size) for i in zipfile.ZipFile(sys.argv[1]).infolist()]' mxb_fpvdrone-1.2.0.zip; cd zip && find . -type f | sort | xargs sha256sum; echo '== the update zip'; cd ../upd && find . -type f | sort | xargs sha256sum"
ev file "cd zip && find . -type f -exec file {} + | sed 's/,.*//'"
pe mxb_fpvdrone.dlo
pe fpvdrone_core.dll
ev signature "for f in mxb_fpvdrone.dlo fpvdrone_core.dll; do objdump -p \$f | grep -E 'file format|Security Directory|Time/Date stamp|MajorLinkerVersion|MinorLinkerVersion'; done"
# Its update: offered through MXB-UI from its own release "updates", signed with the key it names in version.h.
ev update-sig "cat fpvdrone-update.json; echo; python3 -I \"$OUT/verify_sig.py\" \"\$SRC/version.h\" fpvdrone-update.json fpvdrone-update.json.sig; echo '-- the 1.2.0 update zip is the release zip:'; sha256sum fpvdrone-update-1.2.0.zip mxb_fpvdrone-1.2.0.zip; cat \"\$SRC/version.h\"; grep -rn 'WinHttp\\|InternetOpen\\|URLDownload\\|socket(\\|https://' \"\$SRC\" --include=*.h --include=*.cpp | grep -v 'example.com' || echo 'no network call in the plugin source'"
# Hooks: the game's imports it exchanges at start, the code hook on the view setup and the controller hook, both only with the drone on.
ev src-hooks "cd \"\$SRC\" && grep -n 'static Import imports' -A8 loader.cpp; grep -n -A11 '^static bool replace' loader.cpp; grep -n -A14 '^API int Startup' loader.cpp; sed -n '1,13p;36,60p' camhook.h; sed -n '1,8p;34,60p' pad_route.cpp; grep -n 'static bool want\\|want()' loader.cpp | cut -c1-160"
# Game memory: what it reads and writes outside the plugin interface.
ev src-memory "cd \"\$SRC\" && grep -n 'GetModuleHandleW(nullptr)' *.h *.cpp | cut -c1-200; sed -n '62,68p' drone.h; sed -n '12,26p' hud.h; sed -n '1,4p' hwwatch.h; grep -n 'hwwatch.flag' hwwatch.h | head -3"
# Input: its keys (only with the game in front), the controller held at neutral while it flies, Space for the replay overlay.
ev src-input "cd \"\$SRC\" && sed -n '29,48p' drone.h; sed -n '110,116p' drone.h; grep -n 'GetAsyncKeyState\\|GetForegroundWindow\\|SendInput' *.h *.cpp | cut -c1-200"
# Files: its folder next to the plugin (log, settings, core copies, exports), nothing else.
ev src-files "cd \"\$SRC\" && grep -n '_wfopen\\|CopyFileW\\|fs::remove\\|create_directories\\|CreateProcessW\\|explorer.exe\\|OpenClipboard' *.h *.cpp | cut -c1-200; grep -rnE 'Reg(Set|Create|Delete|Open)|SHGetKnownFolderPath|APPDATA|AddVectoredExceptionHandler|SetUnhandledExceptionFilter|CreateService|Run\\\\\\\\' --include=*.h --include=*.cpp . || echo 'no registry, app data folder, crash handler, service or autostart call'"
# Other plugins and programs: MXB-UI through its plugin interface, MXB Graphics' export, loaded module names, Graphics Overhaul's log date.
ev src-other "cd \"\$SRC\" && sed -n '43,63p' core.cpp; sed -n '219,229p' mxbui_plugin_api.h; grep -n 'soft_oal' spatial.h buzz.h | cut -c1-160"
# Which source the release was built from: the tag v1.2.0 and the commit after it, their version.h, and the release loader's
# exports and version text (SpectateVehicles and FPVCORE-VERSION:1.2.0 exist only from c09f0b9 on).
ev tag "cd \"\$SRC\" && git rev-parse v1.2.0^{commit} HEAD && git log --format='%H %ad %s' --date=iso -3 HEAD | cut -c1-160 && git branch -r --contains HEAD && git tag --contains HEAD | grep . || echo 'no tag contains HEAD'; echo '-- version.h at the tag and at HEAD:'; git show v1.2.0:version.h | sed -n 3p; sed -n 3p version.h; echo '-- SpectateVehicles in the source at the tag and at HEAD:'; git grep -c SpectateVehicles v1.2.0 -- race_host.h || echo 'none at the tag'; git grep -c SpectateVehicles HEAD -- race_host.h; cd - >/dev/null; echo '-- the release loader:'; objdump -p mxb_fpvdrone.dlo | grep -E '\] (SpectateVehicles|RunTelemetry)\$'; strings -n 6 fpvdrone_core.dll | grep -E 'FPVCORE-VERSION:[0-9]'"
# The replay camera (new in 1.1.3 to 1.1.5): a global int of the game, found by a byte pattern, set to Free Roam while the drone flies in a replay.
ev src-replaycam "cd \"\$SRC\" && sed -n '1,11p;24,56p' replaycam.h; grep -n 'replaycam::' drone.h | cut -c1-200"
# The rider picked in the game's spectate list (1.2.0): the official SpectateVehicles callback, only read.
ev src-spectate "cd \"\$SRC\" && grep -n -B3 -A6 '^API int SpectateVehicles' race_host.h; sed -n '218,240p' chase.h | cut -c1-200"
# The loader reads its core file's version tag at load time (1.1.6).
ev src-loader-version "cd \"\$SRC\" && grep -n -A16 '^// MXB-UI reads this text' loader.cpp | cut -c1-200"
ev repo-files "cd \"\$SRC\" && git rev-parse HEAD && git ls-files | wc -l && (git ls-files -z | xargs -0 file | grep -E 'PE32|ELF|Mach-O|WebAssembly|byte-compiled' || echo 'no prebuilt program file in the repository'); ls -a; git log --format='%ad' --date=short | sort | uniq -c; git rev-list --count HEAD"
ev deps "cd \"\$SRC\" && cat CMakeLists.txt; grep -nE 'runs-on|uses:|vswhere|cmake' .github/workflows/release.yml build.ps1 release.ps1; grep -rn '#include <' --include=*.h --include=*.cpp . | sed 's/.*#include //' | sort | uniq -c | sort -rn"
ev src-credits "cd \"\$SRC\" && grep -n -i 'kenney\\|cc0\\|licen' README.md docs/*.md | cut -c1-200; ls assets/prompts | head -3"
ev src-release "cd \"\$SRC\" && sed -n '1,40p' .github/workflows/release.yml; sed -n '1,12p' release.ps1; sed -n '1,8p' docs/RELEASE-CI.md"
ev strings-urls "{ strings -n 6 mxb_fpvdrone.dlo fpvdrone_core.dll; strings -el -n 6 mxb_fpvdrone.dlo fpvdrone_core.dll; } | grep -oE 'https?://[A-Za-z0-9./_?=%-]+' | sort -u"
money mxb_fpvdrone.dlo fpvdrone_core.dll
ev privileges "privileges.py mxb_fpvdrone-1.2.0.zip"
ev assets "assets.py mxb_fpvdrone-1.2.0.zip"
ev runs "cd \"\$RES\" && for d in baseline ride-fpv; do echo \"== \$d\"; sed -n 1p \$d/host.log; grep -v 'htons(53)' \$d/network.txt | grep -v 'SOCK_DGRAM'; echo; sed 's|/[^/]*\$||' \$d/files.diff | sort | uniq -c; done; echo '== the plugin log of the ride'; cat ride-fpv/fpvdrone.log"
