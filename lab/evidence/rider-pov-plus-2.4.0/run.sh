#!/usr/bin/env bash
# Rider POV+ 2.4.0 (closed source: commands on the release files only).
# The folder holds 1794860628-rider-pov-plus.zip, the download of https://mxb-mods.com/rider-pov-2/ (from
# https://mxb-mods.com/wp-content/uploads/2026/10/1794860628-rider-pov-plus.zip). This script unpacks it into the same folder
# (README.txt and plugins\) and links the plugin at the top of the folder, so the outputs are named after it. The plugin
# ships with its function names, so functions are cut from the disassembly by name (objdump --disassemble=<symbol>).
. "$(dirname "$0")/../ev.sh"
(cd "$R" && unzip -o -q 1794860628-rider-pov-plus.zip && ln -sf plugins/camera64.dlo camera64.dlo)
P=camera64.dlo
# fn <short name> <symbol>: one function's instructions.
fn() { ev "$P.$1" "objdump -d --disassemble='$2' $P | tail -n +7"; }
ev files "sha256sum 1794860628-rider-pov-plus.zip; find README.txt plugins -type f | LC_ALL=C sort | xargs -d '\n' sha256sum"
ev file "unzip -l 1794860628-rider-pov-plus.zip; find README.txt plugins -type f | LC_ALL=C sort | xargs -d '\n' file"
pe $P
# Code signing: the Security (certificate) directory.
ev signature "objdump -p $P | grep -E 'file format|Security Directory'"
# Every web address in the plugin and the README.
ev strings-urls "for f in $P README.txt; do echo \"== \$f\"; { strings -n 6 \$f; strings -el -n 6 \$f; } | grep -nE 'https?://|www\\.' | grep -v 'gcc.gnu.org'; done"
# Imports a program would need to connect, listen, start programs, write the registry or another process, hook input system-wide or send input.
ev imports-absent "{ iat.py $P; objdump -p $P | grep 'DLL Name'; } | grep -iE 'ws2_32|wsock|wininet|winhttp|urlmon|dnsapi|SendInput|SetWindowsHookEx|WriteProcessMemory|ReadProcessMemory|CreateRemoteThread|CreateProcess|WinExec|RegSetValue|RegCreateKey|RegDeleteKey|RegOpenKey|advapi32|AddVectoredExceptionHandler|SetUnhandledExceptionFilter'"
# Which of its functions call each import that touches memory, other programs, keys, files or the clipboard.
ev callers "for i in VirtualProtect K32EnumProcessModules OpenProcess QueryFullProcessImageNameA EnumWindows GetWindowTextA GetClassNameA SuspendThread GetThreadContext SetProcessAffinityMask SetThreadPriority keybd_event SetWindowLongPtrA GetAsyncKeyState GetForegroundWindow ShellExecuteA CreateFileMappingA MoveFileExA DeleteFileA CopyFileA RemoveDirectoryA CreateDirectoryA GetLogicalDrives GetVolumeInformationA GetClipboardData SetClipboardData PlaySoundA LoadLibraryA; do echo \"== \$i\"; objdump -d $P | awk -v i=\"<__imp_\$i>\" '/^[0-9a-f]+ <.*>:\$/{fn=\$2} index(\$0, i){print fn}' | c++filt | sort | uniq -c; done"
# Its own function names, by part (hooks, the camera, the menu, Spotify, presets, start-up).
ev symbols "objdump -d $P | grep -E '^[0-9a-f]+ <' | sed 's/^[0-9a-f]* <\\(.*\\)>:/\\1/' | c++filt | grep -E '^((\\(anonymous namespace\\)::)?(swap_pointers|scan_ranges|sibling_hooks|hk_[A-Za-z]+)|hooks_|camera::|camwarp::|bike::|panel::|make_presets_dir|presets_dir|config_load|Startup|Shutdown|Overhaul)' | grep -vE '\\.cold|__tcf|std::' | sort -u"
# Pointer hooks: scan_ranges lists the memory of every loaded module but itself and the author's own plugins (those export
# OverhaulHookFor); swap_pointers rewrites the OpenGL pointers it finds there, after comparing each slot with the real address.
fn scan_ranges '_ZN12_GLOBAL__N_1L11scan_rangesEb.constprop.0'
fn swap_pointers '_ZN12_GLOBAL__N_1L13swap_pointersERKSt6vectorINS_5RangeESaIS1_EEPvS6_'
ev hook-strings "strings -n 6 $P | grep -nE '^(OverhaulHookFor|mxbikes\\.exe|\\.dlo|hook %s|hook gl|%s: %d pointer)' | head"
# Start-up: what Startup calls.
ev startup-calls "objdump -d --disassemble=Startup $P | grep -E 'call' | grep -oE '<[^>]+>' | c++filt | grep -vE 'basic_string|operator|chkstk|_M_' | uniq"
# Keys: the frame hook and the menu read keys with GetAsyncKeyState; the focus checks in front of them.
ev keys-callsites "objdump -d $P | awk '/^[0-9a-f]+ <.*>:\$/{fn=\$2} /<__imp_GetAsyncKeyState>|<__imp_GetForegroundWindow>|<__imp_GetWindowThreadProcessId>/{print fn, \$NF}' | c++filt | sort | uniq -c"
fn hk_SwapBuffers '_ZN12_GLOBAL__N_1L14hk_SwapBuffersEP5HDC__'
# The menu's window hook (panel_proc) and its media keys (keybd_event: 0xB0 next, 0xB1 previous, 0xB3 play/pause).
fn panel_proc '_ZN5panel12_GLOBAL__N_1L10panel_procEP6HWND__jyx'
ev media-keys "objdump -d $P | grep -B6 '<__imp_keybd_event>' | grep -E 'mov +\\\$0xb[0-3],%e?cx|keybd_event'"
# Spotify: a thread that lists the windows on the desktop and, for each, reads its class, the program that owns it and its
# title, looking for Spotify's window; the title is the song playing.
fn nowp_find_cb '_ZN5panel4nowp7find_cbEP6HWND__x'
fn nowp_poll_thread '_ZN5panel4nowp11poll_threadEv'
fn nowp_update '_ZN5panel4nowp6updateEv'
ev strings-spotify "strings -n 4 $P | grep -nE 'Spotify|spotify|Chrome_WidgetWin|now playing|lyrics'"
# The shared memory: a block named Local\\OverhaulPanels_<process id>, so the author's plugins show one menu at a time.
fn bus '_ZN5panel12_GLOBAL__N_1L3busEv'
ev bus-strings "strings -n 6 $P | grep -n 'OverhaulPanels'"
# Files: what it writes and moves (its folder and presets).
ev strings-files "{ strings -n 4 $P; strings -el -n 4 $P; } | grep -nE '^(overhaul\\\\\\\\|overhaul\\.ini|keybinds\\.ini|camera\\.log|race_offset\\.txt|presets\\\\\\\\|\\*\\.ini|Documents|OneDrive|USERPROFILE|Deleted \"|Renamed to \"|Imported |Export failed.*)\$'"
# Presets: make_presets_dir moves presets from plugins\\overhaul\\presets\\ to plugins\\presets\\ (MoveFileExA without replace).
fn make_presets_dir '_Z16make_presets_dirv'
# The menu's texts on Discord, Spotify, the store (money, links, what it offers).
ev strings-money "{ strings -n 6 $P; strings -el -n 6 $P; } | grep -nE 'https?://|[Ss]tore|Advanced|ADVANCED|[Ss]hop|[Bb]uy |[Pp]rice|[Pp]remium|[Pp]atreon|[Pp]ay[Pp]al|[Kk]o-?fi|[Dd]onat|Coming soon|Discord|#presets' | grep -v 'gcc.gnu.org'"
# The settings it reads and the defaults it writes for its camera.
ev strings-ini "strings -n 3 $P | awk '/^; MX Bikes Overhaul/{p=1} p' | grep -nE '^(; MX Bikes|; Hotkeys|\\[camera|camera|chest|gopro|tp_|fov|head|lean|shake)' | head -80"
# Online: any text about servers, online or multiplayer.
ev strings-online "{ strings -n 6 $P; strings -el -n 6 $P; } | grep -niE 'online|server|multiplayer|offline'"
# Third-party code: the compiler and runtime names, and any licence or library name.
ev strings-thirdparty "{ strings -n 6 $P; } | grep -iE 'GCC: |mingw-w64-libraries|winpthreads|libgcc|copyright|licen[cs]e|zlib|stb_|imgui|miniz|lodepng|nlohmann' | sort | uniq -c"
# P10: each program's manifest, the service and driver calls, and anything that asks for administrator rights.
ev privileges "privileges.py 1794860628-rider-pov-plus.zip"
# C4: the fonts, images, sounds and models the release ships and what credits them.
ev assets "assets.py 1794860628-rider-pov-plus.zip"
# Auto FOV boost (fov_boost, off unless set): camera::update searches the game's memory for the FOV value and, when found,
# writes a wider one there (its log texts, and the function).
ev strings-fov "strings -n 4 $P | grep -nE 'fov boost|fov_boost|Auto FOV boost|game FOV|FOV'"
fn camera_update '_ZN6camera6updateEd'
# Its default: config_load reads fov_boost with ini_f(section, "fov_boost", default in xmm2 = 0.0, set by pxor), so it is off
# unless the settings file turns it on.
ev fov-default "objdump -d --disassemble=_Z11config_loadv $P | grep -B4 -A6 'rdata+0x2f79>'; objdump -s -j .rdata --start-address=0x1ee0845c0 --stop-address=0x1ee0845d0 $P | tail -n 1; objdump -s -j .rdata --start-address=0x1ee084c30 --stop-address=0x1ee084c50 $P | tail -n 2"
# The two texts scan_ranges compares with: ".dlo" (a module's name ending, by _stricmp) and "OverhaulHookFor" (the export it
# asks each .dlo for with GetProcAddress; a .dlo that has it is the author's own and is left alone).
ev scan-strings "objdump -s -j .rdata --start-address=0x1ee081540 --stop-address=0x1ee081560 $P | tail -n 2"
