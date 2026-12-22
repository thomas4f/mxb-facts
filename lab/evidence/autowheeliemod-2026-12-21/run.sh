#!/usr/bin/env bash
# AutoWheelieMod, the file of 21 Dec 2026, by marthxxxx100 (no licence found; closed source: commands on the release file).
# The folder holds WheelieSetup.exe, the download on its mxb-mods.com page (https://mxb-mods.com/autowheeliemod/, which links
# the MediaFire folder https://www.mediafire.com/folder/croxzywi1xghv). It is a .NET Framework 4 program, not obfuscated, that
# holds the plugin's files as resources: ilspycmd (ILSpy's command line, `dotnet tool install --tool-path <dir> ilspycmd
# --version 9.1.0.7988`, on .NET 8 with DOTNET_ROLL_FORWARD=Major) decompiles it and the three .NET files inside; set
# ILSPYCMD to it if it isn't on PATH. Needs GNU binutils, file and python3.
. "$(dirname "$0")/../ev.sh"
ILSPYCMD="${ILSPYCMD:-ilspycmd}"; export ILSPYCMD
S=WheelieSetup.exe
ev decompile 'd() { "$ILSPYCMD" -p -o "$W/dec/$2" "$1" > "$W/ilspy-$2.log" 2>&1; echo "$1: ilspycmd exit $?"; }; d WheelieSetup.exe setup; mkdir -p $W/emb; cp $W/dec/setup/file.dl? $W/emb/; for e in dlo dli dll; do d $W/emb/file.$e $e 2>&1 | sed "s#$W#\$W#"; done; (cd "$W/dec" && find . -name "*.cs" | sort | xargs wc -l); grep -hE "AssemblyName|TargetFramework|PlatformTarget|Reference Include" "$W"/dec/*/*.csproj | sort -u'
# The setup's resources, "file:<path in plugins>": every file it installs, with its hash (Mono.Cecil isn't needed: ilspycmd
# lists and writes each one).
ev embedded "grep -oE 'LogicalName>[^<]+|LogicalName=\"[^\"]+' \$W/dec/setup/*.csproj | sort | uniq | head -80; cd \$W/dec/setup && sha256sum file.dlo file.dli file.dll"
ev files "sha256sum $S; file $S"
ev signature "for f in $S \$W/emb/file.dlo \$W/emb/file.dli \$W/emb/file.dll; do echo \"\$(basename \$f)\"; objdump -p \$f | sed 1,2d | grep -E 'file format|Security Directory|Time/Date stamp'; done"
ev exports "for f in dlo dli; do echo \"== \$f\"; strings -n 4 \$W/emb/file.\$f | grep -xE 'GetModID|GetModDataVersion|GetInterfaceVersion|Startup|Shutdown|DrawInit|Draw|EventInit|EventDeinit|RunInit|RunDeinit|RunStart|RunStop|RunLap|RunSplit|RunTelemetry|Version|Update|GetNumControllers|GetControllerInfo|GetControllerData|SetControllerRumble' | sort -u; done"
ev privileges "privileges.py $S"
I='$W/dec/setup/Installer.cs'; P='$W/dec/dll/Plugin.cs'
# The setup: how it finds the game, what it copies, replaces, puts back and deletes; its command line; its window.
ev install "cat -n $I"
ev setup "cat -n \$W/dec/setup/Program.cs; sed -n '/private void Update2()/,/^\\t}/p;/private bool Do(/,/^\\t}/p' \$W/dec/setup/SetupForm.cs | grep -v '//IL_'"
# The two small files the game loads: each passes the game's calls to WheelieCore.dll.
ev entry "cat \$W/dec/dlo/Boot.cs \$W/dec/dli/Boot.cs"
# The controller plugin: loads the kept xinput64_stock.dll, hands its answers on, and changes the controller's data in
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
ev thirdparty "grep -rniE 'copyright|licen[cs]e|github' --include=*.cs --include=*.csproj \$W/dec | sed 's#^.*/dec/##' | head; head -5 \$W/dec/setup/file.txt; echo '(end of list)'"
ev money "grep -rniE 'https?://|www\\.|shop|donat|paypal|ko-?fi|patreon|buy |price|premium' --include=*.cs \$W/dec | sed 's#^.*/dec/##'; echo '(end of list)'"
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/autowheeliemod/ | python3 -I -c \"import html,re,sys;s=sys.stdin.read();print(re.findall(r'https://www.mediafire.com/[^\\\"\\'<> ]+',s)[:2]);s=re.sub(r'(?s)<(script|style).*?</\\1>','',s);s=html.unescape(re.sub(r'<[^>]+>','\\n',s));s=re.sub(r'\\s*\\n\\s*','\\n',s);i=s.find('Made with AI');print(s[i:s.find('Mod Rating',i)])\""
