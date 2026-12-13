#!/usr/bin/env bash
# MX/GP Bikes Server Manager by DazTeamRacing 2.4.36 (no licence found; closed source: commands on the release file and on
# what it installs). The folder holds MXGPBikesServerManager-Setup-v2.4.36.zip, the download on its mxb-mods.com page
# (https://mxb-mods.com/mx-gp-bikes-server-manager-by-dazteamracing/, through Mega:
# https://mega.nz/file/TkRFhJQa#mvk5aRCieRsBtCFNKb_883PmHk_Oc4U5MZPzPXSAM6g), and the folder installed/ that
# lab/results/dazteamracing-server-manager-2.4.36/install-start-uninstall-wine/run.sh leaves in its scratch folder (what the
# installer put in C:\Program Files\MX-GP Bikes Server Manager). The installer is Inno Setup 7.0, which innoextract 1.9 can't
# read, so installing it under Wine is the way to its files; innosetup.py reads its setup header (no licence page) without
# running it. The program is a .NET Framework program, not obfuscated: ilspycmd (ILSpy's command line,
# `dotnet tool install --tool-path <dir> ilspycmd --version 9.1.0.7988`, on .NET 8 with DOTNET_ROLL_FORWARD=Major)
# decompiles it into $W/dec; set ILSPYCMD to it if it isn't on PATH. Nearly all of its code is GPBServerManager/MainForm.cs.
. "$(dirname "$0")/../ev.sh"
ILSPYCMD="${ILSPYCMD:-ilspycmd}"; export ILSPYCMD
(cd "$R" && rm -rf zip && mkdir zip && unzip -o -q MXGPBikesServerManager-Setup-v2.4.36.zip -d zip)
X=installed/MXGPBikesServerManager.exe; I=zip/MXGPBikesServerManager-Setup-v2.4.36.exe; export X I
ev files 'sha256sum MXGPBikesServerManager-Setup-v2.4.36.zip "$I" "$X" installed/LISEZ-MOI.txt installed/unins000.exe'
ev file 'unzip -l MXGPBikesServerManager-Setup-v2.4.36.zip; file "$I" "$X"; strings -el "$X" | grep -A1 -xE "CompanyName|FileDescription|FileVersion|ProductName|ProductVersion|OriginalFilename|LegalCopyright"'
# The installer's setup header: name, version, publisher, default folder, and no licence or information page.
ev setup "innosetup.py \"\$I\""
# The program's manifest asks for administrator rights every time it starts (requireAdministrator).
ev privileges 'privileges.py "$I" "$X" installed/unins000.exe'
ev signature 'for f in "$I" "$X" installed/unins000.exe; do echo "$f"; objdump -p "$f" | grep -E "file format|Security Directory"; done'
# Its readme (French): changelog and notes, including why it asks for administrator rights.
ev readme 'cat installed/LISEZ-MOI.txt'
# Decompiled: every source file with its line count, the project's references, and its assembly info.
ev decompile '"$ILSPYCMD" -p -o "$W/dec" "$X" > "$W/ilspy.log" 2>&1; echo "exit $?"; (cd "$W/dec" && find . -name "*.cs" | sort | xargs wc -l); grep -E "TargetFramework|OutputType" "$W/dec"/*.csproj; grep -oE "Include=\"[^\"]+\"" "$W/dec"/*.csproj; cat "$W/dec/Properties/AssemblyInfo.cs"; grep -i level "$W/dec/app.manifest"'
M='$W/dec/GPBServerManager/MainForm.cs'
# Every web address and every outgoing connection in its code: only Discord (webhooks, its API and its gateway).
ev network "grep -noE '\"(https?|wss?)://[^\"]+\"' $M; grep -nE 'WebRequest\\.Create|ConnectAsync|DownloadString|DownloadFile|HttpClient|WebClient|TcpClient|UdpClient' $M | cut -c1-200"
# Remote management: off unless remote-settings.txt says 1; when on, an HTTP server on every network interface
# (http://+:<port>, 8765 by default) that needs the 64-character key (header X-MXGPBSM-Key), with five routes.
ev remote "sed -n '/private void InitializeRemoteControl/,/private void ApplyRemoteSettings/p;/private void StartRemoteApi/,/private void StopRemoteApi/p' $M; grep -noE 'text == \"/api/[a-z]+\"' $M | sort -u; grep -nE 'X-MXGPBSM-Key' $M | cut -c1-200"
# Discord: the export and ban webhooks and the bot are off until you set them up; what the ban message holds (nickname, GUID).
ev discord "grep -nE 'discordBotEnabled = |LoadBanWebhookEnabled\\(\\)|private string SendDiscordWebhook|ProtectedData' $M | cut -c1-220; sed -n '/private bool LoadBanWebhookEnabled/,/^\t}/p' $M; grep -nE 'GUID : ' $M | cut -c1-120"
ev discord-access "sed -n '/private void HandleDiscordInteraction/,/ExecuteDiscordCommand(text,/p' \$W/dec/GPBServerManager/MainForm.cs"
# Starting a server: it sets the [mods] folder line in the game's core.ini, rewriting the file with no copy kept.
ev core-ini "sed -n '/string path = Path.Combine(Path.GetDirectoryName(model.GpbExe), \"core.ini\");/,/catch (Exception ex)/p' $M"
# Server-only tracks: a .gpbsm_server_mx/_gp folder of junctions and links (cmd.exe mklink) inside your mods folder.
ev links "sed -n '/private bool EnsureJunction/,/private void StartServer/p' $M"
# Clean up (a button, after a confirmation): its own gpbsm_* files, and the game server's dedicated_*.log older than 7 days.
ev cleanup "sed -n '/private void ConfirmCleanupServerFiles/,/private void CleanupServerFiles/p' $M | cut -c1-900; sed -n '/private void CleanupServerFiles/,/^\t}/p' $M | grep -nE 'GetFiles|Delete|AddDays'"
# Every file and folder write and delete in its code, and where its own folders are.
ev file-calls "grep -nE 'File\\.(Delete|Move|Copy|WriteAll)|Directory\\.Delete|appDir = |SpecialFolder' $M | cut -c1-200"
# Programs it starts: cmd.exe (mklink), the game's dedicated server, explorer, notepad and links you click.
ev processes "grep -nE 'Process\\.Start\\(|FileName = ' $M | cut -c1-200"
# Mod files it opens: .pkz files are opened as zip archives to list tracks and bikes and show track maps.
ev mods "grep -nE '\\.pkz|ZipFile\\.OpenRead' $M | cut -c1-200"
# Registry, Windows start-up, firewall, memory and key calls in its code: none.
ev absent "grep -rnE 'Registry|RegistryKey|schtasks|netsh|DllImport|OpenProcess|WriteProcessMemory|SendInput|keybd_event|SetWindowsHookEx' --include=*.cs \"\$W/dec\" | cut -c1-200; echo '(end of list)'"
ev money "grep -rniE 'https?://|www\\.|shop|donat|paypal|ko-?fi|patreon|buy |price|premium' --include=*.cs \"\$W/dec\" | cut -c1-200; grep -niE 'donat|paypal|ko-?fi|patreon' installed/LISEZ-MOI.txt; echo '(end of list)'"
ev thirdparty "grep -oE 'Include=\"[^\"]+\"' \"\$W\"/dec/*.csproj; find installed -iname '*licen*' -o -iname '*copying*' -o -iname '*credit*' -o -iname '*notice*'; echo '(end of list)'"
ev assets "assets.py \"\$X\""
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/mx-gp-bikes-server-manager-by-dazteamracing/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^MX\\/GP BIKES SERVER MANAGER By DazTeamRacing\$/,/^Mod Rating/p' | sed -n '2,\$p'"
ev gpb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://gpb-mods.com/mx-gp-bikes-server-manager-by-dazteamracing/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^MX\\/GP Bikes Server Manager by DazTeamRacing\$/,/^Mod Rating/p' | sed -n '2,\$p'"
