#!/usr/bin/env bash
# MXB_Haptics_PS5 1.0 ("MX Bikes DualSense Haptics v1.0"; no licence found for the tool; closed source: commands on the
# release files only). The folder holds "MX Bikes DualSense Haptics v1.0.zip", the download on its mxb-mods.com page
# (https://mxb-mods.com/mxb_haptics_ps5/, through Google Drive:
# https://drive.google.com/file/d/1X32iypa3roRUWJFWBOd4kf1R97cEoUNi), and, unzipped next to it, its folder
# "MX Bikes DualSense Haptics v1.0" (mxb_dualsense.exe, README-for-players.txt). This script unpacks the program's
# PyInstaller archive into pkg/ with tools/carchive.py, without running it. pyinst.py reads the bundled Python code with
# marshal and dis, so it needs the Python version the program bundles (3.14, python314.dll): set PY314 to that interpreter
# if python3.14 isn't on PATH (`uv python install 3.14` gives one). The tool's own code is one script, mxb_dualsense (the
# script PyInstaller runs); pydualsense 0.7.5 ships as readable .py files, and every other module is Python's standard
# library, setuptools or cffi.
. "$(dirname "$0")/../ev.sh"
TOOLS="$(cd "$OUT/../../../tools" && pwd)"; export TOOLS
PY="${PY314:-python3.14}"; export PY OUT
D="MX Bikes DualSense Haptics v1.0"; X="$D/mxb_dualsense.exe"; export D X
ev files "sha256sum 'MX Bikes DualSense Haptics v1.0.zip'; unzip -l 'MX Bikes DualSense Haptics v1.0.zip'; sha256sum \"\$D\"/*"
ev file "file \"\$X\"; strings -el \"\$X\" | grep -A1 -xE 'CompanyName|FileDescription|FileVersion|ProductName|ProductVersion|OriginalFilename'"
ev readme "cat \"\$D/README-for-players.txt\""
ev carchive "rm -rf pkg; python3 -I \"\$TOOLS/carchive.py\" \"\$X\" pkg"
ev bundled "cd pkg; find . -type f \\( -iname '*.dll' -o -iname '*.pyd' -o -iname '*.exe' \\) | sort | while read f; do sha256sum \"\$f\"; file -b \"\$f\"; done"
ev signature "objdump -p \"\$X\" | grep -E 'file format|Security Directory'"
ev privileges "privileges.py \"\$X\""
ev versions "strings -el pkg/python314.dll | grep -A1 -xE 'FileVersion'; cat pkg/pydualsense-0.7.5.dist-info/METADATA | grep -E '^(Name|Version|License|Requires-Dist):'"
ev pyz "\"\$PY\" -I \"\$OUT/../pyinst.py\" pyz pkg/PYZ.pyz"
# The tool's own code, every function, one line per source line.
ev main "\"\$PY\" -I \"\$OUT/../pyinst.py\" code pkg/mxb_dualsense.pyc_raw"
# What its own code imports: no web or registry module; socket for the game's telemetry (below).
ev imports "cd \"\$OUT\"; grep -oE 'IMPORT_NAME [A-Za-z0-9_.]+' main.txt | sort -u"
# Its one socket: UDP, bound to 127.0.0.1:54321, only received from (recvfrom); it sends nothing.
ev socket "cd \"\$OUT\"; grep -nE 'LISTEN_IP|LISTEN_PORT|socket|bind|recvfrom|sendto|connect' main.txt | cut -c1-220"
# Set up telemetry: finds MX Bikes through Steam's libraryfolders.vdf, asks, then writes the game's proxy_udp.ini (the game's
# own UDP telemetry plugin), moving the old one to proxy_udp.ini.bak only when no .bak is there yet.
ev setup "cd \"\$OUT\"; grep -n 'PROXY_PARAMS' main.txt | head -1 | cut -c1-200; sed -n '/^=== find_mxbikes/,/^=== run_gui (line/p;/^=== run_gui.<locals>.do_setup_telemetry/,/^=== run_gui.<locals>.do_test_controller (line/p' main.txt"
# Every place its code writes or deletes a file: its settings, profiles, active profile, peaks and log, all next to the
# program, and proxy_udp.ini above; os.remove deletes only a profile you pick (Delete).
ev files-written "cd \"\$OUT\"; grep -nE \"LOAD_GLOBAL open|LOAD_ATTR (remove|replace|rename|unlink|makedirs)|rmtree|LOAD_CONST '[^']*\\.(ini|txt)'\" main.txt | cut -c1-220"
# Network, registry, process and memory calls its own code would need: none.
ev absent "cd \"\$OUT\"; grep -nE 'urllib|http|requests|winreg|subprocess|Popen|startfile|webbrowser|ctypes|windll|OpenProcess|WriteProcessMemory|SendInput|keybd_event' main.txt | cut -c1-200; echo '(end of list)'"
# pydualsense, packed as source: reads the controller through hidapi, and reads (never writes) HidGuardian's registry key.
ev pydualsense "cd pkg/pydualsense; ls; cat hidguardian.py; grep -nE 'hidguardian|hidapi|winreg|socket|urllib' pydualsense.py"
ev money "cd \"\$OUT\"; grep -niE 'https?://|www\\.|shop|donat|paypal|ko-?fi|patreon|buy |price|premium' main.txt readme.txt; echo '(end of list)'"
ev thirdparty "grep -iE 'licen|copying|notice|credits' \"\$OUT/carchive.txt\"; echo '(end of list)'"
ev assets "assets.py \"\$X\""
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mxb_haptics_ps5/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^MXB_Haptics_PS5\$/,/^Mod Rating/p'"
