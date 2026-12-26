#!/usr/bin/env bash
# MX Dirt Mod 21g, 1.9.0 (open source, GPL-3.0: the release files and the source).
# The folder holds the one file the page https://mxb-mods.com/mx-dirt-erode-overhaul-by-toxystiffy/ offers,
# 1798178020-mx-dirt-mod-1.9.0-21g.zip; this script unpacks it into the same folder.
# The folder also holds the page's earlier file, 1798029138-mx-dirt-mod-1.8.0-21g.zip, for the comparison (since-1.8.0).
# The second argument is a checkout of https://github.com/kadenball/mx-dirt-mod at
# c8ba0206fa919a555d042016e1026c95a4bdc6de (tag v1.8.0). The port's own changes are port-21g.patch, inside the zip;
# $P is a copy of the checkout with that patch applied.
. "$(dirname "$0")/../ev.sh"
(cd "$R" && unzip -qo 1798178020-mx-dirt-mod-1.9.0-21g.zip)
export P="$W/ported"; mkdir "$P"; (cd "$SRC" && git archive c8ba0206fa919a555d042016e1026c95a4bdc6de) | tar x -C "$P"
# The patch: which files it changes, and every changed line (addresses in the game, the expected bytes and hashes there, and the
# accepted mxbikes.exe's SHA-256).
ev patch "cd \"\$P\" && git apply --stat \"$R/port-21g.patch\" && git apply --verbose \"$R/port-21g.patch\" && grep -E '^[-+]' \"$R/port-21g.patch\" | cut -c1-230"
# What changed since the port of 1.8.0: the release's files, then the source both patches give, line by line.
ev since-1.8.0 "O=1798029138-mx-dirt-mod-1.8.0-21g.zip; mkdir -p \"\$W/old\" \"\$W/oldsrc\" && sha256sum \$O && unzip -qo \$O -d \"\$W/old\" && (cd \"\$W/old\" && find . -type f | sort) | while IFS= read -r f; do cmp -s \"\$W/old/\$f\" \"\$f\" && echo \"same: \$f\" || echo \"changed: \$f\"; done; (cd \"\$SRC\" && git archive c8ba0206fa919a555d042016e1026c95a4bdc6de) | tar x -C \"\$W/oldsrc\" && (cd \"\$W/oldsrc\" && git apply \"\$W/old/port-21g.patch\") && (cd \"\$W\" && diff -ruN oldsrc ported | sed -E '/^diff /d; s/^((---|\+\+\+) [^[:space:]]+).*/\\1/')"
ev files "sha256sum 1798178020-mx-dirt-mod-1.9.0-21g.zip plugins/mx_dirt.dlo plugins/mx_dirt_render.dlo plugins/mx_dirt.ini plugins/mx_dirt_render.ini install/Install.ps1 install/Uninstall.ps1 'launcher/MX Dirt Mod.cmd' launcher/MXDirtLauncher.ps1 Install.cmd Uninstall.cmd LICENSE README.txt SUPPORTED_EXE.txt port-21g.patch"
ev file "unzip -l 1798178020-mx-dirt-mod-1.9.0-21g.zip; file plugins/mx_dirt.dlo plugins/mx_dirt_render.dlo install/*.ps1 launcher/*.ps1 *.cmd launcher/*.cmd"
# Every file in the release other than the two plugins and the patch is the same file as in the source at the commit, but for
# SUPPORTED_EXE.txt, which is the patched one.
ev same-as-source "for p in 'install/Install.ps1:install/Install.ps1' 'install/Uninstall.ps1:install/Uninstall.ps1' 'launcher/MX Dirt Mod.cmd:launcher/MX Dirt Mod.cmd' 'launcher/MXDirtLauncher.ps1:launcher/MXDirtLauncher.ps1' 'plugins/mx_dirt.ini:src/core/mx_dirt.ini' 'plugins/mx_dirt_render.ini:src/render/mx_dirt_render.ini' 'Install.cmd:install/Install.cmd' 'Uninstall.cmd:install/Uninstall.cmd' 'LICENSE:LICENSE' 'README.txt:README.md'; do a=\"\${p%%:*}\"; b=\"\${p##*:}\"; cmp \"\$a\" \"\$SRC/\$b\" && echo \"same: \$a = \$b at the commit\"; done; cmp SUPPORTED_EXE.txt \"\$P/SUPPORTED_EXE.txt\" && echo 'same: SUPPORTED_EXE.txt = SUPPORTED_EXE.txt with the patch applied'"
# The usual three for each plugin (ev.sh's pe, with the file in plugins/): headers, imports and exports; sections; import table.
for n in mx_dirt mx_dirt_render; do
  ev $n.dlo.objdump-p "objdump -p plugins/$n.dlo | awk '/^The Function Table|^PE File Base Relocations/{exit} 1'"
  ev $n.dlo.objdump-h "objdump -h plugins/$n.dlo"
  ev $n.dlo.iat "iat.py plugins/$n.dlo"
done
# Code signing: the Security (certificate) directory of each program file.
ev signature "objdump -p plugins/mx_dirt.dlo plugins/mx_dirt_render.dlo | grep -E 'file format|Security Directory'"
# Imports a plugin would need to go online, press keys, hook input, write the registry or another process, start
# with Windows, share memory or catch every crash (none in either plugin).
ev imports-absent "{ iat.py plugins/mx_dirt.dlo; iat.py plugins/mx_dirt_render.dlo; } | grep -iE 'ws2_32|wsock|wininet|winhttp|urlmon|SendInput|keybd_event|mouse_event|SetWindowsHookEx|RegSetValue|RegCreateKey|WriteProcessMemory|OpenProcess|CreateRemoteThread|CreateFileMapping|SetUnhandledExceptionFilter|AddVectoredExceptionHandler|ShellExecute|WinExec'"
# What the plugins import to change code in memory, read the game's memory, read a key and start a program.
ev imports-core "iat.py plugins/mx_dirt.dlo | grep -E 'VirtualProtect|VirtualAlloc|VirtualQuery|FlushInstructionCache|CreateThread|DeleteFileA|MoveFileExA|CreateDirectoryA|Crypt'"
ev imports-render "iat.py plugins/mx_dirt_render.dlo | grep -E 'VirtualProtect|VirtualAlloc|VirtualQuery|FlushInstructionCache|ReadProcessMemory|CreateProcessW|GetAsyncKeyState|GetForegroundWindow|SetForegroundWindow|FindWindowW|CreateFileW|BCrypt'"
# Web addresses in the plugins, and any web request in the scripts (none).
ev strings-urls "for f in plugins/mx_dirt.dlo plugins/mx_dirt_render.dlo; do echo \"== \$f\"; { strings -n 6 \$f; strings -el -n 6 \$f; } | grep -niE 'https?://|www\\.'; done; echo '== scripts'; grep -niE 'https?://|Invoke-WebRequest|Invoke-RestMethod|WebClient|Net\\.Http|DownloadFile|BitsTransfer|curl|wget' install/*.ps1 launcher/*.ps1 *.cmd launcher/*.cmd"
# What the installer, uninstaller and launcher do to files, the registry, shortcuts and programs.
ev scripts-actions "grep -nE 'Move-Item|Copy-Item|Remove-Item|Start-Process|HKCU|HKLM|Set-ItemProperty|New-ItemProperty|CreateShortcut|Unblock-File|libraryfolders|testing\\.dfm|Retire|living_dirt' install/Install.ps1 install/Uninstall.ps1 launcher/MXDirtLauncher.ps1 Install.cmd Uninstall.cmd 'launcher/MX Dirt Mod.cmd' | cut -c1-260"
# The supported game build: the hash both plugins compare mxbikes.exe with, in their text and in SUPPORTED_EXE.txt.
ev supported-exe "cat SUPPORTED_EXE.txt; strings -n 64 plugins/mx_dirt.dlo | grep -nE '^[0-9a-f]{64}\$'; echo '== the hash as bytes in the look plugin'; python3 -I -c 'print(open(\"plugins/mx_dirt_render.dlo\",\"rb\").read().count(bytes.fromhex(\"60703156d21525938f2f11d49f325954bb024ceda01d3864eb1ae888c64cfa0d\")))'; echo '== what the README says about the game version'; grep -nE 'build 26852311|SUPPORTED_EXE|GitHub page' README.txt | cut -c1-240"
# Rebuild (T4): Zig 0.17.1 for Linux, from ziglang.org (needs the network), with the flags of build.ps1 and build_render.ps1 at the
# commit plus -s (strip), on the patched source, writing to files named .dlo (the linker puts the file's name in it).
ev rebuild "H=\$PWD && cd \$W && curl -sSfL -A mxb-facts-fetch/1.0 -O https://ziglang.org/download/0.17.1/zig-x86_64-linux-0.17.1.tar.xz && echo '3581863e3cbcfd0fce0efc682ce7e9e93da96668a977791d356a26d2a7e9b17a  zig-x86_64-linux-0.17.1.tar.xz' | sha256sum -c && tar xf zig-x86_64-linux-0.17.1.tar.xz && Z=\$W/zig-x86_64-linux-0.17.1/zig && \$Z version && export ZIG_GLOBAL_CACHE_DIR=\$W/gc ZIG_LOCAL_CACHE_DIR=\$W/lc && F='-shared -target x86_64-windows-gnu -std=c11 -O2 -msse2 -Wall -Wextra -Werror -ffp-contract=off -fno-fast-math -fms-extensions -s' && (cd \"\$P\" && grep -nE \"'-shared'|-luser32|-lopengl32\" build.ps1 build_render.ps1 && \$Z cc \$F -I src/core -I src/shared src/core/mx_dirt.c src/core/mxdirt_session.c src/core/mxdirt_contact.c src/core/mxdirt_wheel_sample.c src/core/mxdirt_frame_snapshot.c src/core/mxdirt_height_field.c src/core/mxdirt_height_publication.c src/core/mxdirt_publication_hooks.c src/core/mxdirt_transport.c src/core/mxdirt_native_height.c src/core/mxdirt_patches.c -luser32 -ladvapi32 -o \$W/mx_dirt.dlo && \$Z cc \$F -I src/shared -I src/render src/render/mxdirt_render_host.c src/render/mxdirt_render_content.c src/render/mxdirt_terrain_scope.c src/render/mxdirt_dirt.c src/render/mxdirt_dirt_gl.c -lopengl32 -lgdi32 -luser32 -lbcrypt -o \$W/mx_dirt_render.dlo) && cd \"\$H\" && sha256sum \$W/mx_dirt.dlo \$W/mx_dirt_render.dlo plugins/mx_dirt.dlo plugins/mx_dirt_render.dlo && for p in mx_dirt mx_dirt_render; do cmp \$W/\$p.dlo plugins/\$p.dlo && echo \"\$p.dlo: identical, byte for byte\"; done"
# The repository: licence, prebuilt program files (none) and the history up to the commit.
ev repo-files "cd \"\$SRC\" && git ls-files | grep -iE 'licen|copying|\\.(dll|lib|exe|dlo|so|dylib|a|o|obj)\$'; echo '--- every file:'; git ls-files | wc -l; ls -a .github 2>&1; echo '--- history:'; git log --format='%H %ad %s' --date=short c8ba0206fa919a555d042016e1026c95a4bdc6de"
# The build tool and its version (the only dependency; no package manager, no third-party code in src/).
ev deps "cd \"\$SRC\" && grep -nE 'Zig|zig' README.md build.ps1 build_render.ps1 | cut -c1-200; grep -rliE 'copyright|licensed under|SPDX' src || echo 'no copyright or licence header in src/'"
# Third-party code built into the plugins (Zig's MinGW-w64 C runtime) and credits in the release.
ev strings-thirdparty "for f in plugins/mx_dirt.dlo plugins/mx_dirt_render.dlo; do echo \"== \$f\"; strings -n 8 \$f | grep -iE 'mingw|zig|copyright|licen'; done; echo '== README.txt'; grep -niE 'credit|thanks|mingw|zig|copyright|licen|PiBoSo' README.txt"
money plugins/mx_dirt.dlo plugins/mx_dirt_render.dlo README.txt launcher/MXDirtLauncher.ps1
# The runs under Wine (lab/results/mx-dirt-mod-21g-1.9.0/, lab/real-game/run.sh and extras.sh there): the demo's mxbikes.exe isn't
# the build the plugins accept, so the simulation plugin's Startup returned before writing its log, and the look plugin logged the
# mismatch and stopped. Files, network and programs are read against the bare demo's run (baseline); the game's texture cache
# names are random.
export RES="$OUT/../../results/mx-dirt-mod-21g-1.9.0"
ev runs "head -n 1 \"\$RES/ride/host.log\"; cat \"\$RES/ride/exe.sha256\"; grep -E 'plugins/(mx_dirt|mx_dirt_render)\\.dlo' \"\$RES/ride/plugins.sha256\"; cat \"\$RES/ride/plugin-logs.txt\"; echo '== files the ride added beyond the bare demo (texture cache names made alike)'; diff <(sed -E 's/textures\\/[a-z0-9]{8}/textures\\/<random>/' \"\$RES/baseline/files.diff\" | sort -u) <(sed -E 's/textures\\/[a-z0-9]{8}/textures\\/<random>/' \"\$RES/ride/files.diff\" | sort -u); echo '== network calls, ride against the bare demo'; diff <(sed -E 's/^[0-9]+ +//' \"\$RES/baseline/network.txt\" | sort -u) <(sed -E 's/^[0-9]+ +//' \"\$RES/ride/network.txt\" | sort -u) && echo 'the same calls'; echo '== programs started in the ride (powershell, cmd)'; zcat \"\$RES/ride/raw/strace.log.gz\" | grep -ciE 'execve\\(.*(powershell|cmd\\.exe)' || true; echo '== registry: the ride against the bare demo'; cat \"\$RES/ride/registry.txt\""
# P10: what the release asks of Windows in rights: each program's manifest, the service and driver calls, and every place a file asks
# for administrator rights or checks for them (privileges.py unpacks the release files itself, into a scratch folder).
ev privileges "privileges.py 1798178020-mx-dirt-mod-1.9.0-21g.zip"
# C4: the fonts, images, sounds and models the release ships, what each says about who made it, and the files that credit
# or license them (assets.py unpacks the release files itself, into a scratch folder).
ev assets "assets.py 1798178020-mx-dirt-mod-1.9.0-21g.zip"
# What the port's page says: the original it names and the AI note (read 26 Dec 2026; the page's text without its markup).
ev page "curl -sS -A mxb-facts-fetch/1.0 https://mxb-mods.com/wp-json/wp/v2/posts/202145 | python3 -I -c 'import html,json,re,sys; d=json.load(sys.stdin); print(d[\"link\"]); print(html.unescape(d[\"title\"][\"rendered\"]), d[\"date\"], d[\"modified\"]); c=d[\"content\"][\"rendered\"]; print(re.sub(r\"\\s*\\n\\s*\", \"\\n\", html.unescape(re.sub(r\"<[^>]+>\", \" \", c))).strip()[:1500]); print(*sorted(set(re.findall(r\"https?://[^\\s<>]*(?:github|dirt)[^\\s<>]*\", c))), sep=\"\\n\")'"
