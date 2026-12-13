#!/usr/bin/env bash
# GP Bikes Content Manager (GPBCM) V1.0.0.8 by FIXXER 1001 (no licence found; closed source: commands on the release file and
# on what it installs). The folder holds "GPBCM V1.0.0.8.zip", the file the Mega link on its gpb-mods.com page gives
# (https://gpb-mods.com/gp-bikes-content-manager-by-fixxer-1001/; tools/fetch_release.py downloads and decrypts it), and
# the folder installed/ that lab/results/gpb-content-manager-1.0.0.8/install-start-uninstall-wine11/run.sh leaves in its
# scratch folder (what the installer put in C:\Program Files (x86)\GPBCM). The installer is Inno Setup 6.4, which
# innoextract 1.9 can't read, so installing it under Wine is the way to its files; innosetup.py reads its setup header
# without running it. The program is .NET 8 (WPF), its names and text hidden by Obfuscar: ilspycmd (ILSpy's command line,
# `dotnet tool install --tool-path <dir> ilspycmd --version 9.1.0.7988`, on .NET 8) decompiles each of its own assemblies
# into $W/dec, and obfuscar_strings.py puts the hidden text back; set ILSPYCMD to it if it isn't on PATH. dotnet must be
# on PATH too: ilspycmd finds .NET's own assemblies through it, and without them it shows neither the array that holds the
# hidden text nor argument names.
. "$(dirname "$0")/../ev.sh"
ILSPYCMD="${ILSPYCMD:-ilspycmd}"; export ILSPYCMD
command -v dotnet >/dev/null || { echo "run.sh: dotnet isn't on PATH" >&2; exit 1; }
(cd "$R" && rm -rf zip && mkdir zip && unzip -o -q "GPBCM V1.0.0.8.zip" -d zip && cp installed/GpbPlugin/GPBCM_GPB64.dlo .)
I=zip/GPBCM-Setup.exe; P=GPBCM_GPB64.dlo; export I P
OWN="GPBCM GPBCM.Communication GPBCM.ServerManager GPBCM.FirewallHelper GPBCM.CustomModBuilder.App LVGI.Library LVGI.StyleLibrary"; export OWN
ev files 'sha256sum "GPBCM V1.0.0.8.zip" "$I" "zip/GPBCM Manual.pdf" zip/README.md installed/GPBCM.exe installed/GPBCM.dll "$P" installed/LicenseCore.dll installed/GPBCM.FirewallHelper.exe installed/GPBCM.FirewallHelper.dll installed/GPBCM.CustomModBuilder.App.exe installed/unins000.exe'
ev file 'unzip -l "GPBCM V1.0.0.8.zip"; cd installed && find . -type f \( -iname "*.exe" -o -iname "*.dll" -o -iname "*.dlo" \) | sort | while read -r f; do echo "$f: $(file -b "$f" | cut -c1-90)"; done'
# The installer's setup header: name, version, default folder, no licence or information page, and the rights it asks for.
ev setup "innosetup.py \"\$I\""
# What each program asks of Windows in rights (manifests, service and driver calls, runas).
ev privileges 'privileges.py "$I" installed'
ev signature 'for f in "$I" installed/GPBCM.exe installed/GPBCM.dll "$P" installed/LicenseCore.dll installed/GPBCM.FirewallHelper.exe installed/unins000.exe; do echo "$f"; objdump -p "$f" | grep -E "file format|Security Directory"; done'
# Its readme, and the lines of its manual (the PDF in the zip) on installing, the plugin, ports, the licence and donations.
ev readme 'cat zip/README.md'
ev manual "pdftotext -layout 'zip/GPBCM Manual.pdf' - | grep -nE 'VC_redist|Windowsdesktop|checked if they exist|GPBCM_GPB64|10 Hz|only allow traffic|inbound rule|administrator rights|cannot be stolen|donation of|cannot be bought|linked to your personal PC|Encrypted bike mods cannot|cannot be read out|Live timing can only|active license'"
# Decompiled: every source file with its line count per assembly, and Obfuscar's hidden text put back (the count of strings).
ev decompile 'for a in $OWN; do "$ILSPYCMD" -p -o "$W/dec/$a" "installed/$a.dll" > "$W/ilspy-$a.log" 2>&1; echo "$a: ilspycmd exit $?"; done; for a in $OWN; do obfuscar_strings.py "$W/dec/$a" || true; done; (cd "$W/dec" && find . -name "*.cs" | sort | xargs wc -l | tail -1); grep -hE "TargetFramework|OutputType" "$W"/dec/*/*.csproj | sort | uniq -c'
ev obfuscation "cd \"\$W/dec\" && grep -rn -A6 'static A3BBB249_002D1C96_002D488B_002DA79E_002D15B182B04C32()' GPBCM | cut -c1-160"
D='$W/dec/GPBCM'
# Every web address in its code, and every outgoing connection: stats.gp-bikes.com (the Servers page), PayPal (Donate), and
# a connection to 127.0.0.1:42999 at start (its "master server", which no shipped program starts). The listener is in
# GPBCM.ServerManager.dll's server code, which nothing in the release starts (master-server.txt).
ev network "grep -rnoE '\"(https?|wss?)://[^\"]+\"' --include=*.cs \$W/dec | grep -v ServerInfoService | sed 's|.*/dec/||' | sort -u; grep -rnE 'HttpClient\\(|GetStringAsync|GetAsync|TcpClient\\(|ConnectAsync\\(\"|TcpListener|UdpClient|HttpListener' --include=*.cs \$W/dec | grep -v ServerInfoService | sed 's|.*/dec/||' | cut -c1-200"
ev servers "sed -n '/public void LoadData/,/private void A(object P_0)/p' $D/GPBCM.Controls.Servers.ViewModels/ServersViewModel.cs; sed -n '/public async Task<ObservableCollection<Server>?> GetServersAsync/,/^\t}/p' $D/GPBCM.Controls.Servers.Models/ServerScraper.cs | head -20"
ev master-server "sed -n '/Trying to connect to the GPBCM master server/,/Failed to connect/p' $D/GPBCM.ViewModels/MainViewModel.cs | head -16; echo '--- who creates the listening master server (MasterServer, in GPBCM.ServerManager.dll):'; grep -rn 'new MasterServer\\|ServerManager.ViewModel' --include=*.cs \$W/dec | sed 's|.*/dec/||'"
ev tabs "grep -nE 'Ctl.LoadData\\(|liveTimingCtl|serverCtl' $D/GPBCM.ViewModels/MainViewModel.cs | head -20"
# Licence: a request file with your name and a machine fingerprint (SHA-256 of the CPU name and drive C:'s volume serial),
# saved where you pick, to e-mail yourself; the live timing page shows only with a valid licence, whose Extra field names
# the shared memory it reads.
ev licence "cat $D/GPBCM.Controls.Administration.License/RequestLicense.cs; sed -n '/public static string GetMachineFingerprint/,/^}/p' $D/GPBCM.Controls.Administration.License/Fingerprint.cs | grep -vE '^\\s*(catch|\\{|\\}|try)\\s*\$'; sed -n '/public LiveTimingViewModel(SettingsModel settings, MainViewModel vm)/,/settings.Load/p' $D/GPBCM.Controls.LiveTiming.ViewModels/LiveTimingViewModel.cs; grep -n 'MemoryMappedFile.OpenExisting' $D/GPBCM.Controls.LiveTiming.ViewModels/LiveTimingViewModel.cs"
ev licence-native "objdump -p installed/LicenseCore.dll | grep -E 'DLL Name|^\\s+\\[ *[0-9]+\\] License_'"
# Donations: the Donate button opens PayPal in your browser.
ev money "grep -rniE 'paypal|donat|ko-?fi|patreon|price|buy |premium' --include=*.cs $D | grep -v 'IL_' | sed 's|.*/dec/||' | cut -c1-200; echo '(end of list)'"
# Windows Firewall: "Open port" starts GPBCM.FirewallHelper.exe with the runas verb (administrator rights), which adds an
# inbound UDP rule for the game program you set, on the port you chose, in every profile.
ev firewall "sed -n '/public FirewallRule(int port, string exePath)/,/Process.Start/p' $D/GPBCM.Controls.Servers.CustomServers.Model/FirewallRule.cs; sed -n '/netFwRule.Name = P_1;/,/netFwRule.Profiles/p' \$W/dec/GPBCM.FirewallHelper/A/A.cs"
# Every file and folder write, copy and delete in its code.
ev file-calls "grep -rnE 'File\\.(Delete|Move|Copy|WriteAll\\w*|AppendAll\\w*|Create|Replace)\\(|Directory\\.(Delete|Move)\\(|FileMode\\.Create|WriteAllLines' --include=*.cs \$W/dec | grep -v NetFwTypeLib | sed 's|.*/dec/||' | cut -c1-200"
# Installing a mod (a .zip, .7z, .rar or .gpbcmmod you pick or drop): unpacked to a temporary folder (7-Zip for .7z and
# .rar), then copied into your mods folder over files of the same name, with no copy kept.
ev mod-install "sed -n '/private void A(string P_0)/,/^\t}/p;/private static void A(string P_0, string P_1)/,/^\t}/p' $D/GPBCM.Controls.Mods.Manager.ViewModels/ManagerViewModel.cs"
# The game's own settings it rewrites when you ask: global.ini's [debug] physics line (the debug switch on Home) and the
# rider, bike, track and weather lines of profile.ini (Save to current profile); presets as GPBCM-PRESET_<name>.ini in the
# game folder.
ev game-settings "grep -n -A8 'public bool IsDebug' $D/GPBCM.Controls.Home.ViewModels/HomeViewModel.cs; grep -n 'global.ini' $D/GPBCM.Controls.Home.ViewModels/HomeViewModel.cs; grep -rn 'WriteAllLines\\|profile.ini' --include=*.cs $D/GPBCM.Controls.Administration.Profile.Models $D/GPBCM.Controls.Administration.GameSettings.Models | sed 's|.*/dec/||' | cut -c1-200; grep -n 'GPBCM-PRESET_' $D/GPBCM.Controls.Presets.Models/*.cs $D/GPBCM.Controls.Presets.ViewModels/*.cs | sed 's|^.*/dec/||' | cut -c1-200"
ev profile-delete "sed -n '/Directory.Delete(text, recursive: true);/=' $D/GPBCM.Controls.Administration.Profile.ViewModels/ProfilesViewModel.cs; grep -n -B25 'Directory.Delete(text, recursive: true);' $D/GPBCM.Controls.Administration.Profile.ViewModels/ProfilesViewModel.cs | grep -E 'MessageBox|Delete|Path.Combine'"
# Programs it starts: the game (with its launch options), 7-Zip, its firewall helper (runas), itself (to restart), links.
ev processes "grep -rnE 'Process\\.Start\\(|FileName = |Arguments = ' --include=*.cs \$W/dec | sed 's|.*/dec/||' | cut -c1-200"
# Files of other programs it reads: GP Bikes' screenshots in Steam's userdata folder (the Pictures page), and the game's
# results, records and profiles in its Documents folder.
ev reads "grep -rnE 'Steam|userdata|screenshots|GpbDocumentsFolder|GpbExportsFolder|\\.html' --include=*.cs $D | grep -vE 'IsSteamVr|SteamVr' | sed 's|.*/dec/||' | cut -c1-180 | head -40"
# Mods it opens: track maps from a track's .tcl file, bike, rider and track names from mod folders; a .pkz is only checked for.
ev mods "grep -rnE '\\.pkz|\\.tcl|\\.tsc|encrypt' --include=*.cs $D | sed 's|.*/dec/||' | cut -c1-200"
# Registry, Windows start-up, memory, key and window calls in its code: only the CPU name (fingerprint) is read.
ev absent "grep -rnE 'Registry\\.|RegistryKey|schtasks|CurrentVersion.Run|DllImport|OpenProcess|WriteProcessMemory|ReadProcessMemory|SendInput|keybd_event|SetWindowsHookEx|GetAsyncKeyState|RegisterHotKey' --include=*.cs \$W/dec | grep -v NetFwTypeLib | sed 's|.*/dec/||' | cut -c1-200; echo '(end of list)'"
# The plugin (copied out of installed/GpbPlugin; the installer also puts a file of that name in
# C:\ProgramData\LVGI\GPBCM\Data, where the manual says to take it from): imports and exports, the shared memory it makes
# (CreateFileMappingA with no security attributes, 400 bytes, named Local\GPB_Telemetry), and its two crash-filter calls, both
# on the C runtime's own fail-fast path, which pass 0.
pe GPBCM_GPB64.dlo
ev plugin-strings "strings -n 5 \"\$P\" | grep -nE 'GPB_Telemetry|gpbikes|https?://|\\.dll'"
dis GPBCM_GPB64.dlo 180001030 18000106a
ev crash-filter "objdump -d \"\$P\" | grep -B9 -A3 '# 0x180003040'"
ev plugin-absent "iat.py \"\$P\" | grep -iE 'ws2_32|wininet|winhttp|SendInput|SetWindowsHookEx|GetAsyncKeyState|CreateProcess|WriteProcessMemory|ReadProcessMemory|OpenProcess|VirtualProtect|AddVectoredExceptionHandler|RegSetValue'"
ev plugin-fixed-addresses "objdump -d \"\$P\" | grep -E '0x14[0-9a-f]{7}\\b'"
# What the live timing page reads from that memory: the layout it expects, and what it shows from it (lap and split times,
# RPM, speed, gear, fuel, brakes, throttle, lean, temperatures).
ev shared-memory "sed -n '/private struct A$/,/private struct C$/p' $D/GPBCM.Controls.LiveTiming.ViewModels/LiveTimingViewModel.cs | grep -E 'struct|public|MarshalAs'; grep -n 'MemoryMappedFile.OpenExisting' $D/GPBCM.Controls.LiveTiming.ViewModels/LiveTimingViewModel.cs; sed -n '/CurrentLap.Sector = /,/WaterTemp = /p' $D/GPBCM.Controls.LiveTiming.ViewModels/LiveTimingViewModel.cs"
# Third-party code it ships (its .NET libraries, 7-Zip, PDFium, SkiaSharp) and any file crediting or licensing them.
ev thirdparty "ls installed installed/Resources/7Zip installed/Pdfium/x64 installed/runtimes/win-x64/native; grep -oE 'Include=\"[^\"]+\"' \"\$W\"/dec/GPBCM/GPBCM.csproj"
ev assets "assets.py \"GPBCM V1.0.0.8.zip\" installed"
ev gpb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://gpb-mods.com/gp-bikes-content-manager-by-fixxer-1001/ | python3 -I -c \"import html,re,sys;t=sys.stdin.read();t=re.sub(r'(?s)<(script|style).*?</\\\\1>','',t);t=re.sub(r'<br\\\\s*/?>|</p>|</li>|</h[0-9]>|</div>','\\\\n',t);t=re.sub(r'<[^>]+>','',t);[print(l.strip()) for l in html.unescape(t).splitlines() if l.strip()]\" | sed -n '/^GP Bikes Content Manager (GPBCM)\$/,/^Mod Rating/p'"
