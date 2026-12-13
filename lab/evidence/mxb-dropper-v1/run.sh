#!/usr/bin/env bash
# MXB Dropper V1 (no licence found; closed source: commands on the release file only).
# The folder holds MXBdropper.exe, the download on its mxb-mods.com page (https://mxb-mods.com/mxb-dropper-v1/, through
# MediaFire: https://www.mediafire.com/file/rq8b4f7q5vuegaq/MXBdropper.exe/file). This script unpacks the program's
# PyInstaller archive into pkg/ with tools/carchive.py, without running it. pyinst.py reads the bundled Python code with
# marshal and dis, so it needs the Python version the program bundles (3.14, python314.dll): set PY314 to that interpreter
# if python3.14 isn't on PATH (`uv python install 3.14` gives one). The tool's own code is one script, MXBdropper (the
# script PyInstaller runs); every module in the PYZ archive is Python's standard library or tkinterdnd2.
. "$(dirname "$0")/../ev.sh"
TOOLS="$(cd "$OUT/../../../tools" && pwd)"; export TOOLS
PY="${PY314:-python3.14}"; export PY OUT
ev files "sha256sum MXBdropper.exe"
ev file "file MXBdropper.exe; strings -el MXBdropper.exe | grep -A1 -xE 'CompanyName|FileDescription|FileVersion|ProductName|ProductVersion|OriginalFilename'"
ev carchive "rm -rf pkg; python3 -I \"\$TOOLS/carchive.py\" MXBdropper.exe pkg"
ev bundled "cd pkg; find . -type f \\( -iname '*.dll' -o -iname '*.pyd' -o -iname '*.exe' \\) | sort | while read f; do sha256sum \"\$f\"; file -b \"\$f\"; done"
ev signature "objdump -p MXBdropper.exe | grep -E 'file format|Security Directory'"
ev privileges "privileges.py MXBdropper.exe"
ev versions "strings -el pkg/python314.dll | grep -A1 -xE 'FileVersion'; ls pkg/tkinterdnd2/tkdnd/win-x64/ | grep -E 'dll\$'"
ev pyz "\"\$PY\" -I \"\$OUT/../pyinst.py\" pyz pkg/PYZ.pyz"
# The tool's own code, every function, one line per source line.
ev main "\"\$PY\" -I \"\$OUT/../pyinst.py\" code pkg/MXBdropper.pyc_raw"
# What its own code imports: os, sys, shutil, json, re, tkinter and tkinterdnd2 (drag and drop).
ev imports "cd \"\$OUT\"; grep -oE 'IMPORT_NAME [A-Za-z0-9_.]+' main.txt | sort -u"
# Where it installs: Documents\\PiBoSo\\MX Bikes\\mods and the subfolder you pick in its steps. copy_any copies a file or a
# folder there; when one of the same name is there it asks (Replace, Create copy, Cancel), and Replace deletes the old one
# first (os.remove, or shutil.rmtree for a folder).
ev install "cd \"\$OUT\"; sed -n '/^=== documents_path/,/^=== __annotate__ (line 242)/p' main.txt"
# Every place its code deletes or writes a file: copy_any above, and save_rules (rules.json), which nothing calls.
ev files-written "cd \"\$OUT\"; grep -nE 'rmtree|LOAD_ATTR remove|unlink|rename|copytree|copy2|makedirs|LOAD_GLOBAL open|save_rules|rules.json' main.txt | cut -c1-200"
# Network, registry, process and memory calls its own code would need: none.
ev absent "cd \"\$OUT\"; grep -nE 'socket|urllib|http|requests|winreg|subprocess|Popen|startfile|webbrowser|ctypes|windll|OpenProcess|WriteProcessMemory|SendInput|keybd_event' main.txt | cut -c1-200; echo '(end of list)'"
ev money "cd \"\$OUT\"; grep -niE 'https?://|www\\.|shop|donat|paypal|ko-?fi|patreon|buy |price|premium' main.txt; echo '(end of list)'"
ev thirdparty "grep -iE 'licen|copying|notice|credits' \"\$OUT/carchive.txt\"; echo '(end of list)'"
ev assets "assets.py MXBdropper.exe"
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mxb-dropper-v1/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^MXB Dropper V1\$/,/^Mod Rating/p'"
