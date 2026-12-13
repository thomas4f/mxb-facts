#!/usr/bin/env bash
# MX Ctrl, the release of 4 Jun 2026 (no licence found; closed source: commands on the release file only).
# The folder holds MXCtrl.exe, the download on its mxb-mods.com page (https://mxb-mods.com/mx-ctrl/, through MediaFire:
# https://www.mediafire.com/file/ec7wptg4wx8xlc9/MXCtrl.exe/file). This script unpacks the program's PyInstaller archive into
# pkg/ with tools/carchive.py, without running it. pyinst.py reads the bundled Python code with marshal and dis, so it needs
# the Python version the program bundles (3.13, python313.dll): set PY313 to that interpreter if python3.13 isn't on PATH.
# The tool's own code is the script main and the modules config.settings, core.controller, core.input_sender,
# gui.main_window, gui.settings_dialog and gui.styles in the PYZ archive (config, core and gui are empty packages).
. "$(dirname "$0")/../ev.sh"
TOOLS="$(cd "$OUT/../../../tools" && pwd)"; export TOOLS
PY="${PY313:-python3.13}"; export PY OUT
ev files "sha256sum MXCtrl.exe"
ev file "file MXCtrl.exe; strings -el MXCtrl.exe | grep -A1 -xE 'CompanyName|FileDescription|FileVersion|ProductName|ProductVersion|OriginalFilename'"
# The PyInstaller archive at the end of the program: every entry (type, name, size). s = a script it runs, m = a module,
# z = the PYZ archive of bundled Python modules, b = a program file or data, o = an option.
ev carchive "rm -rf pkg; python3 -I \"\$TOOLS/carchive.py\" MXCtrl.exe pkg"
ev bundled "cd pkg; find . -type f \\( -iname '*.dll' -o -iname '*.pyd' -o -iname '*.exe' \\) | sort | while read f; do sha256sum \"\$f\"; file -b \"\$f\"; done"
ev signature "objdump -p MXCtrl.exe | grep -E 'file format|Security Directory'"
ev privileges "privileges.py MXCtrl.exe"
ev versions "strings -el pkg/python313.dll | grep -A1 -xE 'FileVersion'; strings -el pkg/PySide6/Qt6Core.dll | grep -A1 -xE 'FileVersion' | head -2; echo '- pygame:'; \"\$PY\" -I \"\$OUT/../pyinst.py\" consts pkg/PYZ.pyz pygame.version | grep -E \"'[0-9]+\\.[0-9]+\\.[0-9]+'\" | head -2; echo '- SDL2.dll:'; strings -el pkg/SDL2.dll | grep -A1 -xE 'FileVersion' | head -2"
ev pyz "\"\$PY\" -I \"\$OUT/../pyinst.py\" pyz pkg/PYZ.pyz"
# The tool's own code, every function, one line per source line.
ev main "\"\$PY\" -I \"\$OUT/../pyinst.py\" code pkg/main.pyc_raw"
for m in config.settings core.controller core.input_sender gui.main_window gui.settings_dialog gui.styles; do
  ev "$m" "\"\$PY\" -I \"\$OUT/../pyinst.py\" pyzcode pkg/PYZ.pyz $m"
done
OWN="main config.settings core.controller core.input_sender gui.main_window gui.settings_dialog gui.styles"; export OWN
# What its own code imports: Qt (PySide6), pygame (for the controller), and the standard library's ctypes, json, os, re,
# subprocess, sys, threading, time, typing and winreg.
ev imports "cd \"\$OUT\"; for m in \$OWN; do echo \"== \$m\"; grep -oE 'IMPORT_NAME [A-Za-z0-9_.]+' \$m.txt | sort -u; done"
# What it sends to Windows as input: SendInput with mouse moves and left clicks, and an Esc key press, only while mouse mode
# is on; mouse mode starts off and the controller combo (LB+RB, or L1+R1 on a DualSense) turns it on and off.
ev input "cd \"\$OUT\"; grep -nE 'SendInput|VK_ESCAPE|MOUSEEVENTF|tap_escape|mouse_left_click|move_mouse|_mouse_enabled|_toggle_combo|_mouse_button' core.input_sender.txt core.controller.txt | cut -c1-200"
# Finding the game (Settings, Auto-detect, or at start with Launch MX Bikes on): reads Steam's folder from the registry
# (HKCU\\Software\\Valve\\Steam, SteamPath) and Steam's libraryfolders.vdf, and starts mxbikes.exe only with Launch MX Bikes
# on start ticked (off by default).
ev game "cd \"\$OUT\"; grep -nE 'winreg|SteamPath|libraryfolders|mxbikes|Popen|launch_mxbikes' main.txt config.settings.txt gui.settings_dialog.txt | cut -c1-220"
# What it writes: settings.json next to the program, when you Save in Settings and when you Quit. Nothing else.
ev files-written "cd \"\$OUT\"; grep -nE \"settings.json|SETTINGS_FILE|LOAD_GLOBAL open|LOAD_CONST 'w'|remove|unlink|rmtree|rename|makedirs\" \$(for m in \$OWN; do echo \$m.txt; done) | cut -c1-200"
# Network, process and memory calls its own code would need: none (subprocess only starts mxbikes.exe, above).
ev absent "cd \"\$OUT\"; grep -nE 'socket|urllib|http|requests|webbrowser|startfile|OpenProcess|WriteProcessMemory|ReadProcessMemory|SetWindowsHookEx|GetAsyncKeyState|keybd_event|RegisterHotKey|SetValue|CreateKey' \$(for m in \$OWN; do echo \$m.txt; done) | cut -c1-200; echo '(end of list)'"
ev money "cd \"\$OUT\"; grep -niE 'https?://|www\\.|shop|donat|paypal|ko-?fi|patreon|buy |price|premium' \$(for m in \$OWN; do echo \$m.txt; done); echo '(end of list)'"
# Licence and credit files in the bundle.
ev thirdparty "grep -iE 'licen|copying|notice|credits' \"\$OUT/carchive.txt\"; echo '(end of list)'"
ev assets "assets.py MXCtrl.exe"
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mx-ctrl/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^MX Ctrl\$/,/^Mod Rating/p'"
