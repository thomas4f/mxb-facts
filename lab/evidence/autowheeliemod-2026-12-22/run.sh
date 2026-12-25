#!/usr/bin/env bash
# AutoWheelieMod, the file of 22 Dec 2026, by marthxxxx100 (no licence found; closed source: commands on the release file).
# The folder holds 1797962649-wheeliesetup.zip, the download on its mxb-mods.com page (https://mxb-mods.com/autowheeliemod/),
# saved from mxb-mods.com under that name. It holds no setup: INSTALL.txt and the plugin's files, to copy by hand. The three
# program files are .NET Framework 4 libraries, not obfuscated: ilspycmd (ILSpy's command line, `dotnet tool install
# --tool-path <dir> ilspycmd --version 9.1.0.7988`, on .NET 8 with DOTNET_ROLL_FORWARD=Major) decompiles them; set ILSPYCMD to
# it if it isn't on PATH. Needs GNU binutils, file, unzip and python3.
. "$(dirname "$0")/../ev.sh"
ILSPYCMD="${ILSPYCMD:-ilspycmd}"; export ILSPYCMD
Z=1797962649-wheeliesetup.zip
# The zip's paths use backslashes, which unzip warns about (exit 1).
mkdir -p "$W/zip"; unzip -qo "$R/$Z" -d "$W/zip" || [ $? = 1 ]
ev decompile 'd() { "$ILSPYCMD" -p -o "$W/dec/$2" "$1" > "$W/ilspy-$2.log" 2>&1; echo "$1: ilspycmd exit $?" | sed "s#$W#\$W#"; }; F="$W/zip/files"; d "$F/wheelie.dlo" dlo; d "$F/xinput64.dli" dli; d "$F/wheelie_data/WheelieCore.dll" dll; (cd "$W/dec" && find . -name "*.cs" | sort | xargs wc -l); grep -hE "AssemblyName|TargetFramework|PlatformTarget|Reference Include" "$W"/dec/*/*.csproj | sort -u'
ev files "sha256sum $Z; cd \$W/zip; find . -type f ! -path './files/wheelie_data/ui/*' | sort | xargs sha256sum; echo \"files/wheelie_data/ui: \$(ls files/wheelie_data/ui | wc -l) files: \$(ls files/wheelie_data/ui | sed 's/.*\\.//' | sort | uniq -c | tr -s ' \\n' ' ')\""
ev install "cat \$W/zip/INSTALL.txt"
ev signature "cd \$W/zip/files; for f in wheelie.dlo xinput64.dli wheelie_data/WheelieCore.dll; do echo \"\$f\"; objdump -p \$f | sed 1,2d | grep -E 'file format|Security Directory|Time/Date stamp'; done"
ev exports "cd \$W/zip/files; for f in wheelie.dlo xinput64.dli; do echo \"== \$f\"; strings -n 4 \$f | grep -xE 'GetModID|GetModDataVersion|GetInterfaceVersion|Startup|Shutdown|DrawInit|Draw|EventInit|EventDeinit|RunInit|RunDeinit|RunStart|RunStop|RunLap|RunSplit|RunTelemetry|Version|Update|GetNumControllers|GetControllerInfo|GetControllerData|SetControllerRumble' | sort -u; done"
P='$W/dec/dll/Plugin.cs'
# The two small files the game loads: each passes the game's calls to WheelieCore.dll.
ev entry "cat \$W/dec/dlo/Boot.cs \$W/dec/dli/Boot.cs"
# The controller plugin: loads the kept xinput64_stock.dll (not if it is missing or a copy of this mod), hands its answers on, and changes the controller's data in
# Filter: before "if (!offline)" the D-pad for its own menu, after it the throttle, brakes, clutch, gears, lean and steering.
ev controller "sed -n '/private static void LoadStock()/,/^\\t}/p;/public unsafe static int PadData(/,/^\\t}/p;/private unsafe static void Filter(/,/^\\t}/p;/private unsafe static void SetSide(/,/^\\t}/p' $P"
# Offline or online: the server type the plugin interface gives with the event (byte 716, m_iServerType; 0 is offline).
ev online "sed -n '/public unsafe static void EventInit(/,/^\\t}/p;/public static void EventDeinit()/,/^\\t}/p' $P; grep -n 'offline' $P; sed -n '/private static void StartTrick()/,/^\\t}/p' $P"
# Defaults: each assist and whether it is on, and the settings of the menu.
ev defaults "grep -nE '^[[:space:]]public (bool|int|float) [A-Za-z]+( = |;)' \$W/dec/dll/Assists.cs \$W/dec/dll/SideBalance.cs \$W/dec/dll/Balance.cs | sed 's#^.*/##'; sed -n '/list.Add(Bool(0, \"auto/,/})/p' $P"
# When each assist acts without a tap of D-pad down: side balance, the loop-out saver, auto stoppie, level jumps, launch.
ev assists "cat \$W/dec/dll/SideBalance.cs \$W/dec/dll/Assists.cs"
# Keys and the mouse: read only while the window in front belongs to the game.
ev keys "grep -n 'GetAsyncKeyState\\|GetForegroundWindow\\|menuKey\\|trickKey' $P; sed -n '/private static void Keyboard()/,/^\\t}/p' $P"
# Files: what it reads and writes, all in the folder the game gives plugins to save in.
ev plugin-files "grep -nE 'File\\.|Directory\\.|FileIn\\(|saveDir|iniPath =|dataDir =' $P \$W/dec/dll/*.cs | sort -u | sed 's#^.*/##'"
# What its code doesn't do: connect, write the registry, start programs, open or change another process or memory it doesn't
# own, hook windows or input, send keys, start with Windows or catch the game's crashes.
ev absent "grep -rnE 'System\\.Net|Socket|WebClient|HttpClient|WebRequest|https?://|SetValue|CreateSubKey|DeleteValue|Process\\.Start|OpenProcess|WriteProcessMemory|ReadProcessMemory|VirtualProtect|SetWindowsHookEx|SendInput|keybd_event|mouse_event|CurrentVersion|schtasks|UnhandledException|SetUnhandledExceptionFilter|AddVectoredExceptionHandler|MemoryMappedFile' --include=*.cs \$W/dec | sed 's#^.*/dec/##' | cut -c1-200; echo '(end of list)'; grep -rhE 'DllImport' -A1 --include=*.cs \$W/dec | grep -vE '^--' | sort | uniq -c"
ev thirdparty "grep -rniE 'copyright|licen[cs]e|github' --include=*.cs --include=*.csproj \$W/dec | sed 's#^.*/dec/##' | head; ls \$W/zip; echo '(end of list)'"
ev money "grep -rniE 'https?://|www\\.|shop|donat|paypal|ko-?fi|patreon|buy |price|premium' --include=*.cs \$W/dec | sed 's#^.*/dec/##'; echo '(end of list)'"
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/autowheeliemod/ | python3 -I -c \"import html,re,sys;s=sys.stdin.read();print(re.findall(r'https://www.mediafire.com/[^\\\"\\'<> ]+',s)[:2]);s=re.sub(r'(?s)<(script|style).*?</\\1>','',s);s=html.unescape(re.sub(r'<[^>]+>','\\n',s));s=re.sub(r'\\s*\\n\\s*','\\n',s);i=s.find('Made with AI');print(s[i:s.find('MX Bikes / Gameplay',i)]);i=s.find('Downloads',i);print(s[i:s.find('Mod Rating',i)])\""
