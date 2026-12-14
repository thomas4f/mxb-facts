#!/usr/bin/env bash
# Graphics Overhaul 2.5.0 (closed source: commands on the release files only).
# The folder holds 1797233413-graphics-overhaul.zip, the download of https://mxb-mods.com/graphics-overhaul-2/ (from
# https://mxb-mods.com/wp-content/uploads/2026/11/1797233413-graphics-overhaul.zip). This script unpacks it into the same
# folder (README.txt and plugins\) and links the plugin at the top of the folder, so the outputs are named after it.
# For the rig comparison the folder also holds mxbikes-beta21g.exe, the MX Bikes demo installer named in lab/real-game/games.json
# (SHA-256 757d0c5ebfcbfe0d1a82784df93d93760d86a7f5ab6181662e698a81b20c4972); no game file is committed, only the output.
. "$(dirname "$0")/../ev.sh"
(cd "$R" && unzip -o -q 1797233413-graphics-overhaul.zip && ln -sf plugins/overhaul64.dlo overhaul64.dlo)
# fn <import>: the functions of the plugin that call or load that import (it ships with its function names).
fns() { echo "objdump -d overhaul64.dlo | awk '/^[0-9a-f]+ <.*>:\$/{fn=\$2} /<__imp_$1>/{print fn}' | c++filt | sort | uniq -c"; }
ev files "sha256sum 1797233413-graphics-overhaul.zip; find README.txt plugins -type f | LC_ALL=C sort | xargs -d '\n' sha256sum"
ev file "unzip -l 1797233413-graphics-overhaul.zip; find README.txt plugins -type f | LC_ALL=C sort | xargs -d '\n' file"
pe overhaul64.dlo
# Code signing: the Security (certificate) directory.
ev signature "objdump -p overhaul64.dlo | grep -E 'file format|Security Directory'"
# Every web address in the plugin and the text files.
ev strings-urls "for f in overhaul64.dlo README.txt plugins/overhaul/sounds/CREDITS.txt plugins/presets/Low-end.ini; do echo \"== \$f\"; { strings -n 6 \$f; strings -el -n 6 \$f; } | grep -nE 'https?://|www\\.' | grep -v 'gcc.gnu.org'; done"
# Imports a program would need to connect, listen, start programs, write the registry or another process, hook input system-wide or send input.
ev imports-absent "{ iat.py overhaul64.dlo; objdump -p overhaul64.dlo | grep 'DLL Name'; } | grep -iE 'ws2_32|wsock|wininet|winhttp|urlmon|dnsapi|SendInput|SetWindowsHookEx|WriteProcessMemory|CreateRemoteThread|CreateProcess|WinExec|RegSetValue|RegCreateKey|RegDeleteKey|RegOpenKey|advapi32'"
ev imports-present "iat.py overhaul64.dlo | grep -E 'VirtualProtect|K32EnumProcessModules|ReadProcessMemory|SuspendThread|GetThreadContext|AddVectoredExceptionHandler|keybd_event|SetWindowLongPtrA|SetWindowLongPtrW|GetAsyncKeyState|GetForegroundWindow|ShellExecuteA|WinHttpOpen|WinHttpConnect|WinHttpSendRequest|D3D11CreateDevice|CreateDXGIFactory1|CreateFileA|ReadFile|SetEnvironmentVariableA|SHGetKnownFolderPath|DragQueryFileA|MoveFileA|CreateFileMappingA|MapViewOfFile|MoveFileExA|DeleteFileA|CopyFileA|RemoveDirectoryA|CreateDirectoryA|GetLogicalDrives|GetClipboardData|SetClipboardData|LoadLibraryA|GetEnvironmentVariableA'"
# Which of its functions use each of those imports.
ev callers "for i in VirtualProtect K32EnumProcessModules ReadProcessMemory SuspendThread GetThreadContext AddVectoredExceptionHandler keybd_event SetWindowLongPtrA SetWindowLongPtrW GetAsyncKeyState GetForegroundWindow ShellExecuteA WinHttpOpen WinHttpConnect WinHttpOpenRequest WinHttpSendRequest D3D11CreateDevice CreateDXGIFactory1 CreateFileA ReadFile SetEnvironmentVariableA SHGetKnownFolderPath DragQueryFileA MoveFileA LoadLibraryA CreateFileMappingA MoveFileExA DeleteFileA CopyFileA RemoveDirectoryA CreateDirectoryA GetLogicalDrives GetClipboardData SetClipboardData; do echo \"== \$i\"; objdump -d overhaul64.dlo | awk -v i=\"<__imp_\$i>\" '/^[0-9a-f]+ <.*>:\$/{fn=\$2} index(\$0, i){print fn}' | c++filt | sort | uniq -c; done"
# Its own function names, by part (hooks, the menu, the ragdoll, the crash and freeze watch, the ruts link).
ev symbols "objdump -d overhaul64.dlo | grep -E '^[0-9a-f]+ <' | sed 's/^[0-9a-f]* <\\(.*\\)>:/\\1/' | c++filt | grep -E '^((\\(anonymous namespace\\)::)?(swap_pointers|scan_ranges|sibling_hooks|hk_[A-Za-z]+)|hooks_|OverhaulHookFor|updatecheck::|licence::|trackcfg::|rtvk::(init|ready)|hdrout::(present|display_hdr)|panel::rtx_(can_trial|start_trial|guid|open_site)|ui::\\(anonymous namespace\\)::(menu_proc|ad_pic)|ragdoll::(load_rig|before_draw|after_draw|active|set_telemetry)|materials::on_use_program|panel::\\(anonymous namespace\\)::(bus|panel_proc|share_preset|export_preset|import_clipboard|fb_list|browse_start|user_dir|rename_commit|list_presets)|panel::on_swap|crash_catcher|hang_watch|make_presets_dir|presets_dir|Startup|Shutdown)' | sort -u"
# Pointer hooks: scan_ranges lists, for every loaded module but itself, the writable sections (and the import table) of the
# game's program and of every other .dlo that doesn't export OverhaulHookFor; swap_pointers rewrites the pointers it finds there.
dis overhaul64.dlo 38c5fb7c0 38c5fbcf0
ev hook-strings "objdump -s -j .rdata --start-address=0x38c6b74b0 --stop-address=0x38c6b7510 overhaul64.dlo | tail -n +5"
dis overhaul64.dlo 38c5fb650 38c5fb6f0
# Keys: the focus checks in front of the key reads (the frame hook, and the menu's on_swap).
dis overhaul64.dlo 38c518f39 38c518f80
dis overhaul64.dlo 38c58dbfd 38c58dc40
ev keys-callsites "objdump -d overhaul64.dlo | awk '/^[0-9a-f]+ <.*>:\$/{fn=\$2} /<__imp_GetAsyncKeyState>|<__imp_GetForegroundWindow>|L7pressedEib>/{print fn}' | c++filt | sort | uniq -c"
# The shared memory: a 32-byte block named Local\OverhaulPanels_<process id>.
dis overhaul64.dlo 38c556c40 38c556cbf
ev bus-uses "objdump -d overhaul64.dlo | grep -A10 'call.*L3busEv>' | grep -E 'call.*L3busEv>|\\(%r[a-z0-9]+\\)|0x[0-9a-f]+\\(%r(ax|bx|si)\\)' | head -40; strings -n 6 overhaul64.dlo | grep -n 'OverhaulPanels'"
# The menu's window hook (ui::menu_proc): it handles messages only while the menu is open (s_open), else hands them on.
dis overhaul64.dlo 38c5c64e0 38c5c6556
# keybd_event: media keys (0xB0 next track, 0xB1 previous track, 0xB3 play/pause), pressed and released, in the menu's draw.
dis overhaul64.dlo 38c588f18 38c588f32
dis overhaul64.dlo 38c58bc62 38c58bcb3
# The update check (updatecheck::look): one HTTPS GET of graphicsoverhaul.com/versions.json (port 0x1bb = 443, flag 0x800000 =
# secure), sent with no extra headers and no body; its texts (user agent, host, path, method, log lines), and the menu's setting.
dis overhaul64.dlo 38c5c5150 38c5c5290
# Its setting: config_load reads update_check from [general] with ini_f, default 1.0 (xmm2), and Startup starts the check
# right after config_load only when a byte of its settings (g_cfg+0x84) is set.
dis overhaul64.dlo 38c606224 38c606253
dis overhaul64.dlo 38c515aff 38c515b18
ev update-strings "objdump -s -j .rdata --start-address=0x38c68f860 --stop-address=0x38c68f960 overhaul64.dlo | tail -n +5; { strings -n 6 overhaul64.dlo; strings -el -n 6 overhaul64.dlo; } | grep -nE '^update_check|One quiet request|Tell me about updates|updates: |Get update|graphicsoverhaul.com/updates'"
ev update-start "objdump -d overhaul64.dlo | grep -nE 'call.*<_ZN11updatecheck5startEPKcS1_>'; objdump -s -j .rdata --start-address=0x38c663270 --stop-address=0x38c6632c0 overhaul64.dlo | tail -n +5"
# The licence and RTX trial functions of this free build: each returns a constant (licence::ok 1, the rest 0 or empty).
dis overhaul64.dlo 38c5e7ce0 38c5e7d1c
dis overhaul64.dlo 38c56bdb0 38c56bdec
# Its ray-tracing start (rtvk::init) and the update check's start: who calls them, and any stored pointer to them.
ev uncalled "for a in 38c5be500:rtvk::init 38c5c5bd0:updatecheck::start; do n=\${a#*:}; x=\${a%%:*}; echo \"\$n: calls \$(objdump -d overhaul64.dlo | grep -cE \"call +\$x \")\"; done; python3 -I -c \"import struct,sys; b=open('overhaul64.dlo','rb').read(); [print(hex(a), 'stored as a pointer:', b.count(struct.pack('<Q',a))) for a in (0x38c5be500,0x38c5c5bd0)]\""
ev strings-rtx "{ strings -n 6 overhaul64.dlo; strings -el -n 6 overhaul64.dlo; } | grep -nE 'RTX|GUID|trial|I have a key|Buy |dlss_bridge|nvngx_dlss|vulkan-1|opengl32.dll from|ray trac'"
# The track file reader (trackcfg): it opens the track's .pkz (mods\tracks\, or the game's tracks.pkz), finds gfx.cfg and reads
# entries stored (method 0) or deflated (method 8); its texts.
dis overhaul64.dlo 38c5b9380 38c5b93b0
ev trackcfg-strings "objdump -s -j .rdata --start-address=0x38c685be0 --stop-address=0x38c685d80 overhaul64.dlo | tail -n +5"
# Crash handler: for an access violation it logs, then returns 0 so the crash goes on.
dis overhaul64.dlo 38c51aaa0 38c51aacb
# Files: what it writes and moves (its folder, the old shaders folder, presets, screenshots).
ev strings-files "{ strings -n 4 overhaul64.dlo; strings -el -n 4 overhaul64.dlo; } | grep -nE '^(overhaul\\\\|shaders|shaders\\.pak|shaders_old_unused|overhaul\\.log|overhaul\\.ini|keybinds\\.ini|race_offset\\.txt|presets\\\\|\\*\\.ini|shot\\.req|shot\\.bmp|compare\\\\|_vanilla\\.bmp|_overhaul\\.bmp|shader_dump_%02d\\.txt|rig_default_mx\\.bin|Documents|OneDrive|USERPROFILE|::drives|Deleted \"|Renamed to \"|Imported |Export failed.*)\$'"
# presets_dir: the data folder (plugins\overhaul\) with its last 9 characters cut and presets\ added: plugins\presets\.
dis overhaul64.dlo 38c601ad0 38c601bc0
ev startup-calls "objdump -d overhaul64.dlo | awk '/^000000038c515680 <Startup>:/{p=1} p&&/^\$/{exit} p' | grep -E 'call' | grep -oE '<[^>]+>' | c++filt | grep -vE 'basic_string|operator|chkstk' | uniq"
# The menu's texts on the store, Discord, Spotify and lyrics (money, links, what it offers).
ev strings-money "{ strings -n 6 overhaul64.dlo; strings -el -n 6 overhaul64.dlo; } | grep -nE 'https?://|[Ss]tore|Advanced|ADVANCED|[Ss]hop|[Bb]uy |[Pp]rice|[Pp]remium|[Pp]atreon|[Pp]ay[Pp]al|[Kk]o-?fi|[Dd]onat|Coming soon|Spotify|lyrics|Discord|#presets' | grep -v 'gcc.gnu.org'"
# The settings file it writes on first start: its defaults and the sections for its sibling plugins.
ev strings-ini "strings -n 4 overhaul64.dlo | awk '/^; MX Bikes Overhaul - ragdoll/{p=1} p{print} /^max_fit_error=/{exit}' | grep -nE '^(; MX Bikes|; Hotkeys|graphics=|ragdoll=|hotkeys=|materials=|ruts=|physical=|physical_probe=|terrain_log=|camera=|exhaust=|sound=|injuries=|rain=|snow=|\\[)|camera64|exhaust64|soundplus64|injuries64|EXPERIMENTAL|digs the ruts'"
# Online: any text about servers, online or multiplayer.
ev strings-online "{ strings -n 6 overhaul64.dlo; strings -el -n 6 overhaul64.dlo; } | grep -niE 'online|server|multiplayer|offline'"
# The ragdoll and the rider mesh: its log texts.
ev strings-ragdoll "{ strings -n 6 overhaul64.dlo; } | grep -nE '^ragdoll: |rider rig|rig file'"
# The rig file it ships: its header, bone names and mesh names.
ev rig "head -c 8 plugins/overhaul/rig_default_mx.bin | od -c | head -1; strings -n 4 plugins/overhaul/rig_default_mx.bin | grep -nE '^(OVRIG01|riderRIG_[A-Za-z0-9]+|gopro|lod[0-9]|cockpit|shadow)\$' | head -90"
# The shader pack: OVP1, XORed with an xorshift32 stream (its decode loop in pak_lookup), listed entry by entry.
dis overhaul64.dlo 38c5fc708 38c5fc770
ev shaders-pak "ovpak.py plugins/overhaul/shaders.pak"
# Third-party code: the compiler and runtime names, and any licence or library name.
ev strings-thirdparty "{ strings -n 6 overhaul64.dlo; } | grep -iE 'GCC: |mingw-w64-libraries|winpthreads|libgcc|copyright|licen[cs]e|zlib|stb_|imgui|miniz|lodepng|nlohmann|Jimenez|FXAA' | sort | uniq -c"
# The rig file against the game's own default rider: the demo's rider.pkz (is any entry encrypted?), then each mesh's vertices
# looked up in the default rider's model files.
ev rig-vs-game "sha256sum mxbikes-beta21g.exe; 7z x -y -o\$W mxbikes-beta21g.exe rider.pkz > /dev/null; (cd \$W && sha256sum rider.pkz); echo \"encrypted entries: \$(7z l -slt \$W/rider.pkz | grep -c 'Encrypted = +')\"; 7z x -y -o\$W/r \$W/rider.pkz 'rider/riders/default_mx/*.edf' > /dev/null; (cd \$W/r && sha256sum rider/riders/default_mx/*.edf && rigcmp.py \"\$OLDPWD/plugins/overhaul/rig_default_mx.bin\" rider/riders/default_mx/rider.edf rider/riders/default_mx/c_rider.edf rider/riders/default_mx/rider_s.edf)"
# P10: what the release asks of Windows in rights: each program's manifest, the service and driver calls, and every place a file asks
# for administrator rights or checks for them (privileges.py unpacks the release files itself, into a scratch folder).
ev privileges "privileges.py 1797233413-graphics-overhaul.zip"
# C4: the fonts, images, sounds and models the release ships, what each says about who made it, and the files that credit
# or license them (assets.py unpacks the release files itself, into a scratch folder).
ev assets "assets.py 1797233413-graphics-overhaul.zip"
