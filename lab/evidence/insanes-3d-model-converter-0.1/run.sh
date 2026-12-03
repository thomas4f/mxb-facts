#!/usr/bin/env bash
# iNsane's 3D Model Converter v0.1 (no licence found anywhere: page, zip or program; closed source). The folder holds
# dmkrtz3DModelConverter_v0.1.zip, the "Optional" download on iNsane's 3D Viewer's mxb-mods.com page
# (https://mxb-mods.com/insanes-3d-viewer/, https://mxb-mods.com/uploads/3DViewer/converter/dmkrtz3DModelConverter_v0.1.zip).
# The zip holds one program, a .NET Framework 4.7.2 WPF program whose code is obfuscated with ArmDot (names replaced, control
# flow split into jump tables, text spelled out one character at a time, libraries packed in as resources). This script
# unpacks the zip and decompiles the program with ilspycmd (ILSpy's command line, `dotnet tool install --tool-path <dir>
# ilspycmd --version 9.1.0.7988`, on .NET 8 with DOTNET_ROLL_FORWARD=Major; set ILSPYCMD to it if it isn't on PATH) into
# $W/dec, and rebuilds its text with charstrs.py. Nothing is run. Needs unzip, GNU binutils (objdump, strings) and file.
# The page command fetches the page as it is when run; the committed output is from the card's date.
. "$(dirname "$0")/../ev.sh"
ILSPYCMD="${ILSPYCMD:-ilspycmd}"; export ILSPYCMD DOTNET_ROLL_FORWARD=Major
(cd "$R" && rm -rf z && unzip -o -q dmkrtz3DModelConverter_v0.1.zip -d z)
X=z/dmkrtz3DModelConverter.exe; export X
ev files 'sha256sum dmkrtz3DModelConverter_v0.1.zip "$X"; unzip -l dmkrtz3DModelConverter_v0.1.zip'
ev file 'file "$X"; strings -el "$X" | grep -A1 -xE "CompanyName|FileDescription|FileVersion|ProductName|ProductVersion|OriginalFilename|LegalCopyright|Comments"'
ev signature 'objdump -p "$X" | grep -E "file format|Security Directory"'
ev privileges 'privileges.py "$X"'
# The obfuscator and what is packed in: ArmDot's runtime and the libraries the program loads from its own resources
# (their names only: they are stored compressed or encrypted, so no file header of theirs is readable in the program).
ev packed 'strings -n 6 "$X" | grep -E "\.dll$|^ArmDot|^Ionic\.|^DotNetZip" | sort -u; echo "== program headers (MZ) in the file (1 is its own header)"; grep -c -aboP "MZ\x90\x00" "$X"'
# Decompiled: every source file with its line count, the project's references, and its assembly info.
ev decompile '"$ILSPYCMD" -p -o "$W/dec" "$X" > "$W/ilspy.log" 2>&1; echo "exit $?"; (cd "$W/dec" && find . -name "*.cs" | sort | xargs wc -l); grep -E "TargetFramework|OutputType|Include=" "$W/dec"/*.csproj; grep -E "^\[assembly: Assembly" "$W/dec/Properties/AssemblyInfo.cs"'
D='$W/dec/dmkrtz3DModelConverter'
# Every string the code spells out, rebuilt: all the program's own text (titles, file filters, the .ini keys, messages).
ev text "charstrs.py $D/MainWindow.cs $D/App.cs \$W/dec/dmkrtz3DModelConverter.AsUintWindowClassSection/*.cs | grep -v \"''\$\""
# Network, process, registry and file calls in the code: no network or process call; it copies, writes and deletes only
# files at the path you choose in its Save dialog; loads its packed libraries from its own resources.
ev calls "grep -rnE 'WebClient|HttpClient|WebRequest|Socket|Dns\\.|Process\\.|Registry|ProtectedData|File\\.|Directory\\.|Assembly\\.Load|GetManifestResource|ZipFile|Password|Encryption' --include=*.cs \$W/dec | sed 's|^.*/dec/||' | cut -c1-220"
# Saving a .model: a Save dialog (Windows' own, which asks before replacing a file) proposes the GLB's name; the GLB you
# picked is copied to the name you chose, an .ini with [info], author= and template= is
# written beside it, both are zipped into the .model (no password), and the .ini is deleted.
ev save "sed -n '/private static void NumberDecimalDigitsVectorViewToReadOnlyCollectionAdapter/,/^\\t}/p;/private static void ImportAsArmpOctetString/,/^\\t}/p;/private static void WriteKeyAssumeUniversal/,/^\\t}/p' $D/MainWindow.cs | grep -vE '^\\s*//IL'"
# The template address must start with http:// or https:// before Save is enabled; it is only written into the .ini.
ev template "grep -nE 'StartsWith|IsEnabled|TMgetAsUint|CanTransformMultipleBlocksIsSet' $D/MainWindow.cs | cut -c1-200"
# Its mxb-mods.com page (the 3D Viewer's), tags removed: what it says of the converter, and the download buttons.
ev mxb-mods "curl -sSL -A mxb-facts-fetch/1.0 https://mxb-mods.com/insanes-3d-viewer/ > \$W/p.html; python3 -I -c \"import html,re,sys;t=open(sys.argv[1]).read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" \$W/p.html | grep -inE 'converter|^Optional|^Default|uploads/3DViewer|licen|donat|premium'"
# Shop, payment and donation words, and licence or credit text, in the program.
ev money "strings -n 5 -e l \"\$X\" | grep -ciE 'donat|paypal|ko-fi|patreon|premium|licen'; strings -n 5 \"\$X\" | grep -iE 'donat|paypal|ko-fi|patreon|premium|license' | head"
(cd "$R" && rm -rf z)
