#!/usr/bin/env bash
# Drag n Drop Creator 4.1 (no licence found; closed source: commands on the release file only).
# The folder holds bh5oDragnDrop_Creator_V4.1.zip, the download on its mxb-mods.com page
# (https://mxb-mods.com/drag-n-drop-creator/, through MediaFire: https://www.mediafire.com/file/8bv1khcxzngguv1). This script
# unzips it into the same folder and unpacks the program's PyInstaller archive into pkg/ with tools/carchive.py, without
# running it. pyinst.py reads the bundled Python code with marshal and dis, so it needs the Python version the program
# bundles (3.11, python311.dll): set PY311 to that interpreter if python3.11 isn't on PATH. The tool's own code is one script,
# "Version 4.1" (the script PyInstaller runs); every module in the PYZ archive is Python's standard library, customtkinter,
# or darkdetect.
. "$(dirname "$0")/../ev.sh"
TOOLS="$(cd "$OUT/../../../tools" && pwd)"; export TOOLS
PY="${PY311:-python3.11}"; export PY OUT
EXE='bh5oDragnDrop Creator V4.1.exe'; export EXE
(cd "$R" && unzip -o -q bh5oDragnDrop_Creator_V4.1.zip)
ev files "sha256sum bh5oDragnDrop_Creator_V4.1.zip \"\$EXE\""
ev file "unzip -l bh5oDragnDrop_Creator_V4.1.zip; file \"\$EXE\"; strings -el \"\$EXE\" | grep -A1 -xE 'CompanyName|FileDescription|FileVersion|ProductName|ProductVersion|OriginalFilename'"
# The PyInstaller archive at the end of the program: every entry (type, name, size). s = a script it runs, m = a module,
# z = the PYZ archive of bundled Python modules, b = a program file or data, o = an option.
ev carchive "rm -rf pkg; python3 -I \"\$TOOLS/carchive.py\" \"\$EXE\" pkg"
# Every program file in it: type and SHA-256 (Python 3.11, Tcl/Tk and their runtime libraries).
ev bundled "cd pkg; find . -type f \\( -iname '*.dll' -o -iname '*.pyd' -o -iname '*.exe' \\) | sort | while read f; do sha256sum \"\$f\"; file -b \"\$f\"; done"
ev signature "objdump -p \"\$EXE\" | grep -E 'file format|Security Directory'; echo '== bundled program files with a certificate'; find pkg -type f \\( -iname '*.dll' -o -iname '*.pyd' \\) | sort | while read f; do objdump -p \"\$f\" | grep -E 'Security Directory' | grep -qv ' 00000000 00000000 ' && echo \"\$f\"; done | head -80"
ev versions "strings -el pkg/python311.dll | grep -A1 -xE 'FileVersion'; \"\$PY\" -I \"\$OUT/../pyinst.py\" consts pkg/PYZ.pyz customtkinter | grep -E \"'[0-9]+\\.[0-9]+\\.[0-9]+'\" | head -3"
# The Python modules bundled in the PYZ archive: Python's standard library, customtkinter and darkdetect. Pillow (PIL), which its
# code imports on line 2, isn't among them, nor anywhere else in the archive (carchive.txt).
ev pyz "\"\$PY\" -I \"\$OUT/../pyinst.py\" pyz pkg/PYZ.pyz"
# The tool's own code, every function, one line per source line.
ev main "\"\$PY\" -I \"\$OUT/../pyinst.py\" code 'pkg/Version 4.1.pyc_raw'"
# What its own code imports.
ev imports "cd \"\$OUT\"; grep -oE 'IMPORT_NAME [A-Za-z0-9_.]+' main.txt | sort -u"
ev pil "cd \"\$OUT\"; grep -n 'IMPORT_NAME PIL' main.txt | cut -c1-200; echo '== PIL or Pillow in the PYZ archive or the PyInstaller archive'; grep -iE '^(PIL|pillow)|[\\\\/ ](PIL|pillow)|_imaging' pyz.txt carchive.txt; echo '(end of list)'"
# Network, registry, process and memory calls its own code would need: none. Its only Windows calls are a beep at start
# (winsound.MessageBeep) and opening the save folder in Explorer when you ask (os.startfile); its two web links open in your
# browser when clicked (webbrowser.open_new).
ev absent "cd \"\$OUT\"; grep -nE 'socket|urllib|http|requests|winreg|Registry|subprocess|Popen|startfile|webbrowser|winsound|OpenProcess|WriteProcessMemory|SendInput|keybd_event|ctypes|windll|rmtree|unlink' main.txt | cut -c1-240"
# What it writes and deletes: the folders it makes and the files it copies (under the save folder you pick, or your Desktop),
# the zip it writes, and its presets (JSON files in a "presets" folder next to its script, which a PyInstaller one-file
# program unpacks into a temporary folder).
ev files-written "cd \"\$OUT\"; grep -nE 'Desktop|askdirectory|askopenfilenames|asksaveasfilename|makedirs|shutil|ZipFile|os\\.remove|LOAD_ATTR remove|LOAD_ATTR rename|LOAD_CONST .presets.|__file__|_MEIPASS|LOAD_CONST .w.|askyesno|Are you sure' main.txt | grep -vE 'selected_(bikes|helmets|boots|protections)' | cut -c1-260"
# Web addresses, shop and donation words in its code: its Discord invite and its mxb-mods.com page, nothing else.
ev money "cd \"\$OUT\"; grep -niE 'https?://|www\\.|shop|donat|paypal|ko-?fi|patreon|buy |price|premium' main.txt | cut -c1-240"
# Licence and credit files in the bundle (only Tcl/Tk's own licence.terms).
ev thirdparty "grep -iE 'licen|copying|notice|credits' \"\$OUT/carchive.txt\"; echo '(end of list)'"
# The pictures it shows: its own logo and the makers' logos on its buttons (bike, helmet and gear brands).
ev logos "grep -E 'assets' \"\$OUT/carchive.txt\"; cd \"\$OUT\"; grep -oE \"LOAD_CONST '[A-Z0-9]+\\.png'\" main.txt | sort -u"
ev privileges "privileges.py bh5oDragnDrop_Creator_V4.1.zip"
ev assets "assets.py bh5oDragnDrop_Creator_V4.1.zip"
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/drag-n-drop-creator/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^Drag n Drop Creator$/,/^Mod Rating/p'"
