#!/usr/bin/env bash
# EzFont, the file of 25 Dec 2026 (no licence; no source public: commands on the release file only).
# The folder holds 1798194273-ezfont.zip, the download on its mxb-mods.com page (https://mxb-mods.com/font-maker/):
# https://mxb-mods.com/wp-content/uploads/2026/12/1798194273-ezfont.zip. This script unzips it into zip/, without running
# anything. The program is a small .NET Framework program, not obfuscated: ilspycmd (ILSpy's command line, `dotnet tool
# install --tool-path <dir> ilspycmd --version 9.1.0.7988`, on .NET 8 with DOTNET_ROLL_FORWARD=Major) decompiles it into
# $W/dec; set ILSPYCMD to it if it isn't on PATH. Its code is Main_.cs (the window), Core.cs (the drawing and the export) and
# FontItem.cs (one font), read whole.
. "$(dirname "$0")/../ev.sh"
ILSPYCMD="${ILSPYCMD:-ilspycmd}"; export ILSPYCMD
(cd "$R" && rm -rf zip && mkdir zip && unzip -o -q 1798194273-ezfont.zip -d zip)
X=zip/EzFont.exe; export X
ev files 'sha256sum 1798194273-ezfont.zip "$X"'
ev file 'unzip -l 1798194273-ezfont.zip; file "$X"; strings -el "$X" | grep -A1 -xE "CompanyName|FileDescription|FileVersion|ProductName|ProductVersion|OriginalFilename|LegalCopyright"'
ev signature 'objdump -p "$X" | grep -E "file format|Security Directory"'
ev privileges 'privileges.py "$X"'
ev assets 'assets.py 1798194273-ezfont.zip'
# Decompiled: every source file with its line count, and the libraries it refers to (all .NET Framework's own).
ev decompile '"$ILSPYCMD" -p -o "$W/dec" "$X" > "$W/ilspy.log" 2>&1; echo "exit $?"; (cd "$W/dec" && find . -name "*.cs" | sort | xargs wc -l); grep -E "TargetFramework|OutputType" "$W/dec"/*.csproj'
ev references '"$ILSPYCMD" -il "$X" | grep -oE "\\[(mscorlib|System[A-Za-z.]*|Microsoft[A-Za-z.]*|[A-Z][A-Za-z.]+)\\]" | sort | uniq -c; echo "== native libraries (DllImport)"; grep -rn DllImport --include=*.cs "$W/dec"'
# The export: "Export to Bike" and "Export to Rider" write each font in the list into <folder>/<font name>.
ev export 'cd "$W/dec"; grep -v "//IL_" Main_.cs | sed -n "/private void ExportAll/,/^\t}/p"; grep -v "//IL_" Core.cs | sed -n "/public static void Export/,/^\t}/p"'
# The window's set-up: its default folders, its settings files, what it reads at start and saves when it closes.
ev settings 'cd "$W/dec"; grep -n "settings = " Main_.cs; grep -v "//IL_" Main_.cs | sed -n "/string auto = settings/,/this.num).TextChanged/p"'
# Projects (.mxbfont): opening, saving, and sharing, which is saving one font to a file you name.
ev projects 'cd "$W/dec"; grep -v "//IL_" Main_.cs | sed -n "/private void Open(string/,/private void Link/p"; grep -v "//IL_" Main_.cs | sed -n "/private void Share/,/^\t}/p"'
# The "Link .mxbfont files" button: the only registry code.
ev link 'cd "$W/dec"; grep -v "//IL_" Main_.cs | sed -n "/private void Link/,/^\t}/p"'
# Which picture becomes which digit: the first is 1 and the last 0, unless the name ends in _0-9.
ev digit-order 'cd "$W/dec"; grep -nE "_0-9|\\+ 9\\) % 10" Core.cs; grep -n "digits ordered" Main_.cs'
# Every file, folder and process call, then calls that would go online, touch other programs or read keys.
ev file-calls 'cd "$W/dec"; grep -rnE "File\\.|Directory\\.|FileStream|GetTempFileName|Process\\.|GetFolderPath" --include=*.cs . | cut -c1-200'
ev absent 'cd "$W/dec"; grep -rnE "Http|WebClient|WebRequest|WebBrowser|Socket|Dns\\.|TcpListener|DllImport|OpenProcess|ReadProcessMemory|WriteProcessMemory|SendInput|SendKeys|keybd_event|GetAsyncKeyState|RegisterHotKey|Assembly\\.Load|FromBase64|Cryptography|CurrentVersion|ServiceController|runas|https?://" --include=*.cs .'
ev money 'cd "$W/dec"; grep -rniE "https?://|www\\.|shop|donat|paypal|ko-?fi|patreon|buy |price|premium|licen[cs]e" --include=*.cs .'
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/font-maker/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^Description\$/,/^Mod Rating/p'"
