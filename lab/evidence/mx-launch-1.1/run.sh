#!/usr/bin/env bash
# MX Launch 1.1 by jcm.jay14 (no licence found; closed source: commands on the release files). The folder holds
# 1797570775-mx-launch-1.1.zip, the download on its mxb-mods.com page (https://mxb-mods.com/mx-launch/, the file
# https://mxb-mods.com/wp-content/uploads/2026/12/1797570775-mx-launch-1.1.zip). Every program file in it is a .NET Framework
# 4 assembly, not obfuscated: ilspycmd (ILSpy's command line, `dotnet tool install --tool-path <dir> ilspycmd --version
# 9.1.0.7988`, on .NET 8 with DOTNET_ROLL_FORWARD=Major) decompiles each into $W/dec/<name>; set ILSPYCMD to it if it isn't
# on PATH. The plugins' functions are exported to the game through the assemblies' own export table (.sdata). Needs GNU
# binutils, file, unzip and python3.
. "$(dirname "$0")/../ev.sh"
ILSPYCMD="${ILSPYCMD:-ilspycmd}"; export ILSPYCMD
Z=1797570775-mx-launch-1.1.zip
(cd "$R" && rm -rf x && mkdir x && unzip -q -o "$Z" -d x && cp -r "x/MX Launch 1.1" rel)
cd "$R/rel"; R="$R/rel"
SETUP=MX_Launch_1.1_Setup.exe; HUD=Manual/Common/GateDropHUD.dll; PAD=Manual/Common/GateDropPad.dll
DLO=Manual/Common/plugins/GateDrop.dlo; ADAPTER=Manual/XInput/plugins/xinput64.dli; LEGACY=Manual/Legacy/plugins/GateDrop.dli
export SETUP HUD PAD DLO ADAPTER LEGACY
ev files "sha256sum ../$Z; unzip -l ../$Z; find . -type f | sort | xargs -d '\n' sha256sum"
# Its own checksum list matches every other file it ships.
ev sha256sums "tr -d '\r' < Support/SHA256SUMS.txt | awk '{print tolower(\$1)\"  \"substr(\$0, index(\$0, \$2))}' | sha256sum -c"
ev file "find . -type f ! -name '*.tga' | sort | xargs -d '\n' file"
for f in "$SETUP" "$HUD" "$PAD" "$DLO" "$ADAPTER" "$LEGACY"; do
  ev "$(basename "$f").objdump-p" "objdump -p '$f' | awk '/^The Function Table|^PE File Base Relocations/{exit} 1'"
done
ev signature "for f in \"\$SETUP\" \"\$HUD\" \"\$PAD\" \"\$DLO\" \"\$ADAPTER\" \"\$LEGACY\"; do echo \"\$f\"; objdump -p \"\$f\" | grep -E 'file format|Security Directory|Time/Date stamp'; done"
# The functions each plugin offers the game (their names in the export table).
ev exports "for f in \"\$DLO\" \"\$ADAPTER\" \"\$LEGACY\"; do echo \"== \$f\"; strings -n 4 \"\$f\" | grep -xE 'GetModID|GetModDataVersion|GetInterfaceVersion|Startup|Shutdown|DrawInit|Draw|EventInit|EventDeinit|RunTelemetry|RunDeinit|Version|Update|GetNumControllers|GetControllerInfo|GetControllerData|SetControllerRumble' | sort -u; done"
# Decompiled: every source file with its line count, and each project's references.
ev decompile 'for f in "$SETUP" "$HUD" "$PAD" "$DLO" "$ADAPTER" "$LEGACY"; do n=$(basename "$f" | tr . _); "$ILSPYCMD" -p -o "$W/dec/$n" "$f" > "$W/ilspy-$n.log" 2>&1; echo "$f: ilspycmd exit $?"; done; (cd "$W/dec" && find . -name "*.cs" | sort | xargs wc -l); grep -HE "AssemblyName|TargetFramework|PlatformTarget|Include=" "$W"/dec/*/*.csproj'
D='$W/dec'
S="$D/MX_Launch_1_1_Setup_exe/Setup.cs"; H="$D/GateDropHUD_dll/Hud.cs"; K="$D/GateDropHUD_dll/Stock.cs"
L="$D/GateDrop_dli/GateDrop.cs"; P="$D/GateDropPad_dll/GatePad.cs"
# The installer holds the same files as the Manual folder: files.zip (shared files), "stock" (the XInput adapter) and
# "existing" (the Legacy controller).
ev embedded "cd $D/MX_Launch_1_1_Setup_exe && sha256sum stock existing files.zip && mkdir -p \$W/emb && unzip -q -o files.zip -d \$W/emb && cd \$W/emb && find . -type f | sort | xargs -d '\\n' sha256sum"
# The plugin's entry points and the XInput adapter's: each passes the game's call to its own code.
ev entry "cat $D/GateDrop_dlo/Entry.cs $D/xinput64_dli/Controller.cs"
# The adapter calls the game's original XInput plugin, kept as MXLaunchStock.dll, and lowers only the throttle (RT) it
# reports, to the cap MX Launch sets, for 130 ms after each setting.
ev adapter "sed -n '1,47p;99,146p' $K"
# Setup: which files it may replace (its earlier releases' hashes and the game's original xinput64.dli), the checks before
# any write, the dated backup and new-files.txt, the writes and the roll-back.
ev install "sed -n '63,246p' $S"
# Setup: the question before it replaces the game's XInput plugin, and the rest of the Install button.
ev prompt "sed -n '567,606p' $S | grep -v '//IL_'"
# Setup: where it looks for the game (Steam's registry value and libraryfolders.vdf) and the riders' controls.txt it reads.
ev detect "sed -n '248,280p;321,424p' $S"
# The plugin: its settings and log files.
ev plugin-files "grep -nE 'root = |cfg = |directory = |keyboard-only|MXLaunchStock|File\\.|Directory\\.' $H | cut -c1-200; sed -n '/private static void Load()/,/^\\t}/p;/private static void Save()/,/^\\t}/p;/private static void Log(string msg)/,/^\\t}/p' $H"
# The plugin: arming (L, H, + or Y with the D-pad), the throttle cap and the clutch help while armed, and when it lets go.
ev launch "sed -n '/private static void Send(int value)/,/^\\t}/p;/private static void Off()/,/^\\t}/p;/private static void Arm(int which)/,/^\\t}/p;/private static void Limit(double dt)/,/^\\t}/p' $H"
# The plugin: its keys, read with GetAsyncKeyState and acted on only while the game's window is in front.
ev keys "grep -n 'GetAsyncKeyState\\|GetForegroundWindow' $H $L; sed -n '/private static readonly int\\[\\] keys/,/};/p;/private static void Keys(bool focus)/,/^\\t}/p' $H; sed -n '/public static void Draw(int state/,/Limit(dt);/p' $H; sed -n '/private static void ProcessKeys()/,/num2 = last;/p' $H"
# The plugin: what it reads from the game (the plugin interface's bike data and telemetry).
ev telemetry "sed -n '/public static void Bike(IntPtr info)/,/^\\t}/p;/public unsafe static void Sample(IntPtr data)/,/^\\t}/p' $H"
# The Legacy route (only for a rider whose throttle is already bound to the "MX Launch" controller): its own controller,
# fed from XInput controller 1 and the W key, with clutch help and a starter button, and the shared memory it uses.
ev legacy "cat $L; cat $P; sed -n '/public static int Start()/,/Log(\"MX Launch 1.1 started/p' $H"
# What its code doesn't do: connect to the internet, write the registry, start programs, open other processes, hook
# windows or input, send keys, start with Windows or catch the game's crashes.
ev absent "grep -rnE 'System\\.Net|Socket|WebClient|HttpClient|WebRequest|https?://|Registry\\.|RegistryKey|SetValue|Process\\.Start|OpenProcess|WriteProcessMemory|ReadProcessMemory|VirtualProtect|SetWindowsHookEx|SendInput|keybd_event|mouse_event|CurrentVersion\\\\\\\\Run|schtasks|UnhandledException|SetUnhandledExceptionFilter|AddVectoredExceptionHandler' --include=*.cs $D | cut -c1-200; echo '(end of list)'"
ev privileges 'privileges.py "$SETUP" "$HUD" "$PAD" "$DLO" "$ADAPTER" "$LEGACY"'
ev assets 'assets.py .'
ev thirdparty "grep -hoE 'Include=\"[^\"]+\"' \$W/dec/*/*.csproj | sort -u; find . -iname '*licen*' -o -iname '*copying*' -o -iname '*credit*' -o -iname '*notice*'; echo '(end of list)'"
ev money "grep -rniE 'https?://|www\\.|shop|donat|paypal|ko-?fi|patreon|buy |price|premium' --include=*.cs \$W/dec; grep -rniE 'https?://|donat|paypal|ko-?fi|patreon|price|shop' --include=*.txt --include=*.html --include=*.cmd .; echo '(end of list)'"
# Its own docs, as shipped.
ev docs "for f in README.txt Manual/INSTALL.txt Support/Troubleshooting.txt Support/Restore.txt; do echo \"==== \$f\"; tr -d '\\r' < \"\$f\"; done"
ev quick-start "sed -e 's/<[^>]*>/ /g' 'Quick Start.html' | tr -s ' \\r' | grep -v '^ *\$' | grep -vE '[{};]'"
ev scripts "for f in Install.cmd 'Support/Open logs.cmd' 'Support/Check files.cmd'; do echo \"==== \$f\"; tr -d '\\r' < \"\$f\" | cut -c1-400; done"
ev mxb-mods "curl -sSL -A 'mxb-facts-fetch/1.0' https://mxb-mods.com/wp-json/wp/v2/posts/201172 | python3 -I -c \"import html,json,re,sys;p=json.load(sys.stdin);print(p['link']);print('published',p['date_gmt'],'modified',p['modified_gmt']);print(html.unescape(p['title']['rendered']));print(html.unescape(re.sub(r'<[^>]+>','',p['content']['rendered'])).strip())\"; curl -sSL -A 'mxb-facts-fetch/1.0' 'https://mxb-mods.com/wp-json/wp/v2/media?parent=201172' | python3 -I -c \"import json,sys;[print(m['source_url']) for m in json.load(sys.stdin)]\""
