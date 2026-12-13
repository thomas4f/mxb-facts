#!/usr/bin/env bash
# MX Bikes Mods Cleaner 1.0.0.0 (no licence found; closed source: commands on the release file only).
# The folder holds MXBModsCleaner.zip, the download on its mxb-mods.com page (https://mxb-mods.com/mx-bikes-mods-cleaner/,
# through MediaFire: https://www.mediafire.com/file_premium/xsc2s75j0ihwtbf/MXBModsCleaner.zip/file). This script unzips it
# into the same folder and unpacks the program's PyInstaller archive into pkg/ with tools/carchive.py, without running it.
# pyinst.py reads the bundled Python code with marshal and dis, so it needs the Python version the program bundles (3.11,
# python311.dll): set PY311 to that interpreter if python3.11 isn't on PATH. The tool's own code is three modules: main.py
# (the script PyInstaller runs), and mxb_mods_cleaner and ui_main in the PYZ archive.
. "$(dirname "$0")/../ev.sh"
TOOLS="$(cd "$OUT/../../../tools" && pwd)"; export TOOLS
PY="${PY311:-python3.11}"; export PY OUT
(cd "$R" && unzip -o -q MXBModsCleaner.zip)
ev files "sha256sum MXBModsCleaner.zip MXBModsCleaner.exe"
ev file "unzip -l MXBModsCleaner.zip; file MXBModsCleaner.exe; strings -el MXBModsCleaner.exe | grep -A1 -xE 'CompanyName|FileDescription|FileVersion|ProductName|ProductVersion|OriginalFilename'"
# The PyInstaller archive at the end of the program: every entry (type, name, size). s = a script it runs, m = a module,
# z = the PYZ archive of bundled Python modules, b = a program file or data, o = an option.
ev carchive "rm -rf pkg; python3 -I \"\$TOOLS/carchive.py\" MXBModsCleaner.exe pkg"
# Every program file in it: type and SHA-256 (Python 3.11, PySide6/Qt 6 and their runtime libraries).
ev bundled "cd pkg; find . -type f \\( -iname '*.dll' -o -iname '*.pyd' -o -iname '*.exe' \\) | sort | while read f; do sha256sum \"\$f\"; file -b \"\$f\"; done"
ev signature "objdump -p MXBModsCleaner.exe | grep -E 'file format|Security Directory'; echo '== bundled program files with a certificate'; for f in \$(find pkg -type f \\( -iname '*.dll' -o -iname '*.pyd' \\)); do objdump -p \"\$f\" | grep -q 'Security Directory' && objdump -p \"\$f\" | grep -E 'Security Directory' | grep -qv ' 00000000 00000000 ' && echo \"\$f\"; done | sort | head -80"
ev versions "strings -el pkg/python311.dll | grep -A1 -xE 'FileVersion'; strings -el pkg/PySide6/Qt6Core.dll | grep -A1 -xE 'FileVersion|ProductVersion' | head -4; \"\$PY\" -I \"\$OUT/../pyinst.py\" consts pkg/PYZ.pyz PySide6 | grep -E \"'6\\.[0-9]+\\.[0-9]+'\" | head -3"
# The Python modules bundled in the PYZ archive: Python's standard library, PySide6, and the tool's mxb_mods_cleaner and ui_main.
ev pyz "\"\$PY\" -I \"\$OUT/../pyinst.py\" pyz pkg/PYZ.pyz"
# The tool's own code, every function, one line per source line.
ev main "\"\$PY\" -I \"\$OUT/../pyinst.py\" code pkg/main.pyc_raw"
ev cleaner "\"\$PY\" -I \"\$OUT/../pyinst.py\" pyzcode pkg/PYZ.pyz mxb_mods_cleaner"
ev ui "\"\$PY\" -I \"\$OUT/../pyinst.py\" pyzcode pkg/PYZ.pyz ui_main"
# What its own code imports: Qt's core, GUI and widgets, and the standard library's os, sys, pathlib, datetime, dataclasses,
# typing and ctypes (for one Windows call that names its taskbar group).
ev imports "cd \"\$OUT\"; for m in main cleaner ui; do echo \"== \$m\"; grep -oE 'IMPORT_NAME [A-Za-z0-9_.]+' \$m.txt | sort -u; done"
# Network, registry, process and memory calls its own code would need: none. ctypes is used once, for
# SetCurrentProcessExplicitAppUserModelID.
ev absent "cd \"\$OUT\"; grep -nE 'socket|urllib|http|QNetwork|requests|winreg|Registry|subprocess|Popen|startfile|QDesktopServices|OpenProcess|WriteProcessMemory|SendInput|keybd_event|shutil|rmtree|copy|rename|write_text|write_bytes|open\\b|ctypes|windll' main.txt cleaner.txt ui.txt | cut -c1-240"
# What it deletes and how: the files it lists (.pkz under mods\\tracks, .pnt under mods\\bikes or mods\\rider, changed between
# the two dates), the checks before deleting, and the delete itself (Path.unlink: no Recycle Bin).
ev delete "cd \"\$OUT\"; grep -nE '_resolve_target|LOAD_CONST .(tracks|bikes|rider|bike paints|rider paints|\\.pkz|\\.pnt).|rglob|st_mtime|_is_within_mods_root|relative_to|unlink|Refused|Missing file' cleaner.txt | cut -c1-240; echo '== main.py: the folder check, the default folder and the confirmations'; grep -nE 'Documents|Piboso|LOAD_CONST .mods.|must be exactly|Confirm|confirm_delete|Delete |question|QMessageBox.Yes|delete_files|checked_full_paths' main.txt | cut -c1-240"
# Web addresses, shop and donation words in its code (none).
ev money "cd \"\$OUT\"; grep -niE 'https?://|www\\.|shop|donat|paypal|ko-?fi|patreon|buy |price|premium' main.txt cleaner.txt ui.txt"
# Licence and credit files in the bundle (none for Python or Qt/PySide6).
ev thirdparty "grep -iE 'licen|copying|notice|credits' \"\$OUT/carchive.txt\"; echo '(end of list)'"
ev privileges "privileges.py MXBModsCleaner.zip"
ev assets "assets.py MXBModsCleaner.zip"
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mx-bikes-mods-cleaner/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^MX Bikes Mods Cleaner is a free/,/^Mod Rating/p'"
