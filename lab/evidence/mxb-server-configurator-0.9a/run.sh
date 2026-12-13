#!/usr/bin/env bash
# MX Bikes Server Configurator v0.9a by insane (no licence found; closed source: commands on the release file). The folder
# holds MXBSC_0.9a.zip, the direct download on its mxb-mods.com page (https://mxb-mods.com/uploads/MXBSC_0.9a.zip). This
# script unpacks it into the same folder. The program is a .NET Framework program, not obfuscated: ilspycmd (ILSpy's command
# line, `dotnet tool install --tool-path <dir> ilspycmd --version 9.1.0.7988`, on .NET 8 with DOTNET_ROLL_FORWARD=Major)
# decompiles it into $W/dec; set ILSPYCMD to it if it isn't on PATH. Nearly all of its code is PiBoSoServerConfigurator/Form1.cs.
. "$(dirname "$0")/../ev.sh"
ILSPYCMD="${ILSPYCMD:-ilspycmd}"; export ILSPYCMD
(cd "$R" && unzip -o -q MXBSC_0.9a.zip)
X='MX Bikes Server Configurator.exe'; export X
ev files 'sha256sum MXBSC_0.9a.zip "$X" readme.txt server.ini'
ev file 'unzip -l MXBSC_0.9a.zip; file "$X" readme.txt server.ini'
ev privileges 'privileges.py "$X"'
ev signature 'objdump -p "$X" | grep -E "file format|Security Directory"'
# Its readme: how to use it, credits, and its update history.
ev readme 'cat readme.txt'
# Decompiled: every source file with its line count, the project's references, and its assembly info.
ev decompile '"$ILSPYCMD" -p -o "$W/dec" "$X" > "$W/ilspy.log" 2>&1; echo "exit $?"; (cd "$W/dec" && find . -name "*.cs" | sort | xargs wc -l); grep -E "TargetFramework|OutputType" "$W/dec"/*.csproj; grep -oE "Include=\"[^\"]+\"" "$W/dec"/*.csproj; cat "$W/dec/Properties/AssemblyInfo.cs" | grep -E "^\[assembly: Assembly"'
M='$W/dec/PiBoSoServerConfigurator/Form1.cs'
# Every file it reads or writes: the game's mxbikes.ini and Documents global.ini (read, for the mods folder), the server
# config you create or open (written on Save), and its own settings (the game's path and mods folder).
ev file-calls "grep -rnE 'File\\.|Directory\\.|StreamWriter|FileStream|ini\\.(Load|Save)|Settings\\.Default\\.(Save|mxb)|mxbGlobalIni =|GetFolderPath' --include=*.cs \"\$W/dec\" | grep -v '/Paloma/' | cut -c1-200"
# Writing a config: Save writes every section to the file you created or opened, replacing it; New Config creates the
# file you pick in a save dialog.
ev save "sed -n '/private void btnCreateNew_Click/,/private void btnBrowseConfig_Click/p' $M; sed -n '/public void Save(string sFileName)/,/^\t}/p' \"\$W/dec/IniFile.cs\""
# Mods: it lists the folders and .pkz file names under mods\tracks and mods\bikes; it doesn't open them.
ev mods "sed -n '/public void searchMods()/,/private void linkExplanation_LinkClicked/p' $M"
# Web addresses, programs it starts, and network, registry, process, key and P/Invoke calls in its code.
ev network "grep -rnoE '\"(https?|wss?)://[^\"]+\"' --include=*.cs \"\$W/dec\"; grep -rnE 'WebRequest|WebClient|HttpClient|TcpClient|UdpClient|Socket' --include=*.cs \"\$W/dec\" | cut -c1-200; echo '(end of list)'"
# Its "Config Explanation" tab is a web browser control (Internet Explorer's engine) whose address is set when the window
# is built: the PiBoSo forum's dedicated-server topic, over plain http.
ev browser "grep -nE 'webBrowser1|tabPage3\\.Text' $M | cut -c1-200"
ev processes "grep -rnE 'Process\\.Start\\(' --include=*.cs \"\$W/dec\" | cut -c1-200"
ev absent "grep -rnE 'Registry|RegistryKey|schtasks|netsh|DllImport|OpenProcess|WriteProcessMemory|SendInput|keybd_event|SetWindowsHookEx|File\\.Delete|Directory\\.Delete|ZipFile|ZipArchive' --include=*.cs \"\$W/dec\" | cut -c1-200; echo '(end of list)'"
# The Targa reader (namespace Paloma) and the INI reader: what in the code still uses them.
ev thirdparty "(cd \"\$W/dec\" && ls -R | grep -E '\\.cs\$'); grep -rnE 'TargaImage|new IniFile' --include=*.cs \"\$W/dec\" | grep -v '/Paloma/' | cut -c1-200; grep -niE 'thanks|credit|licen' readme.txt; echo '(end of list)'"
ev money "grep -rniE 'https?://|www\\.|shop|donat|paypal|ko-?fi|patreon|buy |price|premium' --include=*.cs \"\$W/dec\" | cut -c1-200; grep -niE 'donat|paypal|ko-?fi|patreon|shop' readme.txt; echo '(end of list)'"
ev assets 'assets.py "$X"'
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mx-bikes-server-configurator/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^MX Bikes Server Configurator\$/,/^Mod Rating\$/p'"
