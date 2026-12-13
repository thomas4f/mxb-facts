#!/usr/bin/env bash
# Studio BW Skin Packer 1.0 (MIT licence file in the zip; no source public: commands on the release file only).
# The folder holds StudioBW-SkinPacker.zip, the download on its mxb-mods.com page (https://mxb-mods.com/studio-bw-skin-packer/,
# through MediaFire: https://www.mediafire.com/file/6db0d17r2g3tjbz/StudioBW-SkinPacker.zip/file). This script unzips it into
# zip/, without running anything. The program is a .NET Framework 4.8 program, not obfuscated, with Newtonsoft.Json merged
# into it (ILRepack): ilspycmd (ILSpy's command line, `dotnet tool install --tool-path <dir> ilspycmd --version 9.1.0.7988`,
# on .NET 8 with DOTNET_ROLL_FORWARD=Major) decompiles it into $W/dec; set ILSPYCMD to it if it isn't on PATH. The tool's own
# code is MXBTeamPacker/Program.cs, MXBTeamPacker/MainForm.cs, EmbeddedFileExtractor.cs and the settings class; the rest is
# Newtonsoft.Json's.
. "$(dirname "$0")/../ev.sh"
ILSPYCMD="${ILSPYCMD:-ilspycmd}"; export ILSPYCMD
(cd "$R" && rm -rf zip && mkdir zip && unzip -o -q StudioBW-SkinPacker.zip -d zip)
X=zip/StudioBW-SkinPacker.exe; export X
ev files 'sha256sum StudioBW-SkinPacker.zip "$X" zip/License.txt'
ev file 'unzip -l StudioBW-SkinPacker.zip; file "$X"; strings -el "$X" | grep -A1 -xE "CompanyName|FileDescription|FileVersion|ProductName|ProductVersion|OriginalFilename|LegalCopyright"'
ev licence 'cat zip/License.txt'
ev signature 'objdump -p "$X" | grep -E "file format|Security Directory"'
ev privileges 'privileges.py "$X"'
# Decompiled: every source file with its line count, the project's references and embedded resources, and its assembly info.
ev decompile '"$ILSPYCMD" -p -o "$W/dec" "$X" > "$W/ilspy.log" 2>&1; echo "exit $?"; (cd "$W/dec" && find . -name "*.cs" | sort | xargs wc -l); grep -E "TargetFramework|OutputType" "$W/dec"/*.csproj; grep -oE "Include=\"[^\"]+\"" "$W/dec"/*.csproj; cat "$W/dec/Properties/AssemblyInfo.cs"'
# What ILRepack merged into it: Newtonsoft.Json 13.
ev merged 'strings -n 8 "$W/dec/ILRepack.List" 2>/dev/null || strings -n 8 "$X" | grep -m3 -E "Newtonsoft.Json, Version"'
# Start and close: it writes bikes.json and inject.ps1 next to itself from its resources when no file of that name is
# there (and uses the one that is), and deletes both files when it closes.
ev program 'cat "$W/dec/MXBTeamPacker/Program.cs"'
# The two resources it writes: the bike name map and the PowerShell script.
ev resources 'echo "== bikes.json: bikes it maps"; grep -cE "^ *\"[^\"]+\": \\{" "$W/dec/MXBTeamPacker.bikes.json"; echo "== inject.ps1"; cat "$W/dec/MXBTeamPacker.inject.ps1"'
# Packing: each row's files are copied, renamed, into a new folder in %TEMP%, then RunScript starts powershell.exe with
# -ExecutionPolicy Bypass on inject.ps1, which runs the Painted.exe you picked to pack them into <PNT name>.pnt in the
# output folder you picked, unpacks that into %TEMP%\PaintEdVerify_<PNT name> to check it, and deletes both folders.
ev pack 'cd "$W/dec/MXBTeamPacker"; grep -v "//IL_" MainForm.cs | sed -n "/private void RunPack/,/private void RiderPreview_Click/p"; grep -v "//IL_" MainForm.cs | sed -n "/private void RunScript/,/^\t}/p"'
# Its settings: the Painted.exe path and output folder, saved when you pick them (.NET user settings, user.config in
# %LOCALAPPDATA%\Studio_BW\...).
ev settings 'cd "$W/dec"; grep -nE "UserScopedSetting|public string" MXBTeamPacker.Properties/Settings.cs; grep -nE "Settings.Default" MXBTeamPacker/MainForm.cs'
# Every file and folder call in its own code.
ev file-calls 'cd "$W/dec"; grep -nE "File\\.|Directory\\.|FileStream|GetTempPath|StartupPath" MXBTeamPacker/*.cs EmbeddedFileExtractor.cs | cut -c1-200'
# Internet, registry, process and memory calls in its own code: only Process.Start (powershell.exe, above).
ev absent 'cd "$W/dec"; grep -rnE "Http|WebClient|WebRequest|Socket|Dns\\.|Registry|Process\\.Start|DllImport|OpenProcess|WriteProcessMemory|SendInput|keybd_event|https?://" --include=*.cs MXBTeamPacker MXBTeamPacker.Properties EmbeddedFileExtractor.cs Properties | cut -c1-200'
ev money 'cd "$W/dec"; grep -rniE "https?://|www\\.|shop|donat|paypal|ko-?fi|patreon|buy |price|premium" --include=*.cs MXBTeamPacker MXBTeamPacker.Properties Properties; echo "(end of list)"'
ev assets "assets.py StudioBW-SkinPacker.zip"
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/studio-bw-skin-packer/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^Studio BW Skin Packer\$/,/^Mod Rating/p'"
