#!/usr/bin/env bash
# MXGore 1.0.0 (Aidyn, portylol on GitHub). Its mxb-mods.com page (post 201321) links its GitHub releases; the folder holds
# the release v1.0.0's files: MXGore_1.0.0_release.zip, MXGore_1.0.0_source.zip and SHA256SUMS.txt, from
# https://github.com/portylol/mxgore/releases/download/v1.0.0/<name>. This script unpacks both zips into the same folder.
# The source is public under the MIT licence: https://github.com/portylol/mxgore, tag v1.0.0 = commit
# eea014a8bdfcb55feca4680f2daccb1ca73780de. Give a clone checked out at that commit as the second argument:
# run.sh <folder> <checkout>. The address the author gives in Setup's window and source is cut from every output
# (rule 10); it is shown as <address>.
. "$(dirname "$0")/../ev.sh"
Z=MXGore_1.0.0_release.zip; S=MXGore_1.0.0_source.zip
(cd "$R" && unzip -o -q "$Z" && unzip -o -q "$S" && ln -sf MXGore/plugins/MXGore_probe.dlo dlo && ln -sf MXGore/MXGore-Setup.exe setup)
CUT="sed -E 's/[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[a-z]+/<address>/g'"
ev files "sha256sum $Z $S SHA256SUMS.txt; find MXGore -type f | LC_ALL=C sort | xargs -d '\\n' sha256sum"
ev file "unzip -l $Z; find MXGore -type f | LC_ALL=C sort | xargs -d '\\n' file"
ev sha256sums "cat SHA256SUMS.txt; sha256sum -c SHA256SUMS.txt"
pe dlo
pe setup
ev signature "for f in dlo setup; do objdump -p \$f | grep -E 'file format|Security Directory'; done"
ev privileges "privileges.py $Z"
ev assets "assets.py $Z"
# The source: the commit the tag names, its public history, and every program file in the repository.
ev source-commit "cd \$SRC && git rev-parse HEAD && git tag --points-at HEAD && git log --format='%H %ad %s' --date=short"
ev source-programs "cd \$SRC && git ls-files -z | xargs -0 file | grep -iE 'PE32|executable|ELF|Mach-O|archive|zip'; echo '(end of list)'"
# The release's source zip against the tag: the same files, but for line endings (the zip has CRLF) and what
# tools/package_release.py adds or leaves out.
ev source-zip "for f in \$(cd MXGore-source && find . -type f \\( -name '*.cpp' -o -name '*.h' -o -name '*.inc' -o -name '*.cs' -o -name '*.py' -o -name '*.bat' -o -name '*.manifest' \\) | LC_ALL=C sort); do if tr -d '\\r' < MXGore-source/\$f | cmp -s - \$SRC/\$f; then echo \"same  \$f\"; else echo \"DIFF  \$f\"; fi; done"
# The release's plugin and Setup against the source: version and texts that only this source has.
ev dlo-strings "strings -n 8 dlo | grep -nE 'MXGore v|PROBE|starting \\(menu key|draw slots|swapped %s slot|GORE: player rider|Fair play|frame_%d|MXGore_probe.log|MXGore.ini|HOW TO ADD'; echo '(end of list)'"
ev setup-strings "{ strings -n 6 setup; strings -el -n 6 setup; } | grep -nE 'MXGore Setup|1\\.0\\.0|api\\.github|portylol|discord|SHA256SUMS|Setup\\.exe|SteamPath|libraryfolders|appmanifest' | $CUT; echo '(end of list)'"
# Imports the plugin would need to go online, start programs, press keys, hook Windows' input, read or write another
# process, or catch every crash; then the same calls in the source (the only network code is in Setup).
ev imports-absent "iat.py dlo | grep -iE 'ws2_32|wsock|wininet|winhttp|urlmon|CreateProcess|WinExec|SendInput|keybd_event|mouse_event|SetWindowsHookEx|WriteProcessMemory|ReadProcessMemory|OpenProcess|CreateRemoteThread|SetUnhandledExceptionFilter|Reg[A-Z][a-zA-Z]+'; echo '(end of list)'"
ev source-calls "cd \$SRC && grep -rnE 'socket\\(|InternetOpen|WinHttp|URLDownload|HttpWebRequest|WebRequest|CreateProcess|ShellExecute|Process\\.Start|WinExec|SendInput|keybd_event|SetWindowsHookEx|WriteProcessMemory|ReadProcessMemory|OpenProcess|VirtualProtect|SetWindowLongPtr|Registry\\.|Reg[A-Z][a-zA-Z]+\\(|LoadLibrary|SetUnhandledExceptionFilter|AddVectored|CreateFileMapping' probe/src setup | $CUT | cut -c1-260; echo '(end of list)'"
# G2: every place the plugin changes the game's memory, and what it checks first: the import table entries (by import
# name), the game's table of OpenGL pointers (by the driver's pointer value), and the two draw slots after
# glUnlockArraysEXT (taken as they are); then where each runs.
ev hooks "cd \$SRC/probe/src && sed -n '527,559p;276,307p;480,498p' probe.cpp"
ev hook-calls "cd \$SRC/probe/src && grep -nE 'InstallHooks\\(\\)|ScanAll\\(f\\)|HookDrawSlots\\(\\);|BpArm\\(|BpInit\\(|DumpNames\\(\\)|SetWindowLongPtrW' probe.cpp gore_imglue.cpp | cut -c1-220"
# What it does to the rider: the vertex uploads it rewrites, the draws it skips, and which rider counts as yours.
ev rider-edit "cd \$SRC/probe/src && grep -nE 'static const void\\* GoreFilter|player.s rider is the lod0|GoreHideVbo\\(vbo\\)|hk_BufferSub0|n_BufferSubData\\[0\\]\\(t, o, s, dd\\)' probe.cpp gore_engine.inc | cut -c1-240"
# The rider mesh data built into the plugin, generated from the game's rider.edf (the arrays and their sizes).
ev mesh-data "cd \$SRC && sed -n 1p probe/src/gore_tables.inc; grep -noE '^static const [a-z ]+ k[A-Za-z0-9]+\\[[0-9]*\\]' probe/src/gore_tables.inc; grep -nE 'rider.edf|EDF|encrypted' NOTES.md tools/edf.py tools/rig.py | cut -c1-200"
# Files it writes: its log, frame captures, settings and the sound folders.
ev plugin-files "cd \$SRC/probe/src && grep -nE '_wfopen|CreateDirectoryW|FindDir|MXGore_frame|MXGore_probe.log|MXGore.ini|SoundDir\\(\\) \\{|DeleteFile|MoveFile|CopyFile' *.cpp *.inc | cut -c1-220"
ev captures "cd \$SRC/probe/src && grep -nE 'StartCapture\\(\"' probe.cpp | cut -c1-200"
# Keys and mouse: what it reads, and whether the game must be in front.
ev keys "cd \$SRC/probe/src && grep -nE 'GetAsyncKeyState|GameInFront\\(\\) \\{|static void HotkeyPoll|WheelProc|GetCursorPos' *.cpp *.inc | cut -c1-240"
ev fair-play "cd \$SRC/probe/src && grep -nE 'static bool FairOk|FairOk\\(' *.inc | cut -c1-240"
ev online-words "cd \$SRC && grep -rniE 'online|multiplayer|server' probe/src | grep -v third_party | cut -c1-200; echo '(end of list)'"
ev defaults "cd \$SRC/probe/src && sed -n '10,22p' gore_engine.inc | cut -c1-260"
# Setup: what it installs, how it finds the game, and the optional download of the MXB Server Manager.
ev setup-install "cd \$SRC/setup && grep -nE 'ManagerRepo =|cMgr.Checked = false|bool mgr =|Copy\\(payload|File.Copy|api.github.com|HttpFile\\(|SHA256SUMS|want != got|Setup.exe|startManager = |Process.Start|requestedExecutionLevel' GoreSetup.cs GoreSetup.manifest | $CUT | cut -c1-260"
ev setup-detect "cd \$SRC/setup && grep -nE 'Registry.GetValue|libraryfolders|appmanifest_|GetProcessesByName|mxbmanager.dlo|SpecialFolder.Programs' GoreSetup.cs | cut -c1-260"
ev setup-links "cd \$SRC/setup && grep -nE 'DiscordUrl =|GitHubUrl =|Open\\(url\\)|Open\\(Program' GoreSetup.cs | $CUT | cut -c1-200"
# The texts in the release, whole.
ev readme "cat -n MXGore/README.txt"
ev credits "cat -n MXGore/CREDITS.txt; head -5 MXGore/LICENSE-DearImGui.txt; head -8 MXGore/plugins/mxgore_data/fonts/OFL.txt"
ev licence "cat -n \$SRC/LICENSE"
ev deps "cd \$SRC && grep -n 'define IMGUI_VERSION ' probe/third_party/imgui/imgui.h; ls probe/third_party/imgui probe/third_party/imgui/backends"
ev build-scripts "cd \$SRC && cat -n probe/build.bat setup/build-setup.bat; ls -a .github 2>&1"
ev mxb-mods "curl -sS -A 'mxb-facts-fetch/1.0' 'https://mxb-mods.com/wp-json/wp/v2/posts/201321?_fields=link,date,modified,title,content' | python3 -I -c 'import json,sys,re,html;d=json.load(sys.stdin);print(d[\"link\"],d[\"date\"],d[\"modified\"],d[\"title\"][\"rendered\"]);t=html.unescape(re.sub(\"<[^>]+>\",\"\\n\",d[\"content\"][\"rendered\"]));print(\"\\n\".join(l.strip() for l in t.splitlines() if l.strip()))'; echo '== buttons'; curl -sS -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mxgore/ | grep -oE 'class=\"downloadlink\">[^<]+' | sort -u"
money dlo setup MXGore/README.txt
# G8: the plugin's three calls to SetUnhandledExceptionFilter each pass 0 (xor %ecx,%ecx) right before UnhandledExceptionFilter
# is called: the fail-fast path of the Microsoft C runtime linked in (/MT in build.bat), not a handler of its own. The source
# sets none: AddVectoredExceptionHandler is only in BpInit, which nothing calls but BpArm, which nothing calls (hook-calls.txt).
ev crt-filter "objdump -d --no-show-raw-insn dlo | grep -B3 -A2 '# 0x1800b1360'; iat.py dlo | grep -E '1800b1350|1800b1358|1800b1360|AddVectored'"
# C2: the rider mesh built into the plugin against the game's own default MX rider. Put the MX Bikes demo's installer,
# mxbikes-beta21g.exe (lab/real-game/games.json), in the folder too: its rider.pkz is taken out (is any entry encrypted?) and
# rider/riders/default_mx/rider.edf compared with the source's tables and the plugin's bytes (edfcmp.py).
ev mesh-vs-game "sha256sum mxbikes-beta21g.exe; 7z x -y -o\$W mxbikes-beta21g.exe rider.pkz > /dev/null; (cd \$W && sha256sum rider.pkz); echo \"encrypted entries: \$(7z l -slt \$W/rider.pkz | grep -c 'Encrypted = +')\"; 7z x -y -o\$W/r \$W/rider.pkz rider/riders/default_mx/rider.edf > /dev/null; (cd \$W/r && sha256sum rider/riders/default_mx/rider.edf); edfcmp.py \$SRC/probe/src/gore_tables.inc \$W/r/rider/riders/default_mx/rider.edf dlo"
