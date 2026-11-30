# Analysis queue

Which tools get a card:

- every tool someone requests (an issue), in the order requested: that part is a rule;
- beyond requests, every other tool on mxb-mods.com and gpb-mods.com that runs on a player's PC (a plugin, an app, an installer), in the order the maintainer picks: that part is a choice, and this file shows it.

Which cards are published: [CLAUDE.md](../CLAUDE.md), first paragraph.

Every tool here has an entry in `registry/tools.json` (its slug is the Registry column), so the daily "Update inventory" run follows its page and its newest release, and "Analyse a tool" offers it. Authors aren't told before their tool's card is published, except about a security problem (rule 9). They can send a correction afterwards, like anyone else.

## Requests

Requested tools and releases, oldest first. Link the issue; remove the line when the card is published.

| Tool | Version | Issue | Note |
|---|---|---|---|
| GP Bikes Content Manager (GP Bikes) | The newest when it runs | Requested by the maintainer, 20 Nov 2026 | [gpb-mods.com page](https://gpb-mods.com/gp-bikes-content-manager-by-fixxer-1001/), by FIXXER 1001. A large desktop app (C#/WPF). Registry `gpb-content-manager`. On hold: too big for now (the maintainer's choice) |

## Re-checks for new questions

A card asked an older rubric than the current one (its `asked` field) shows the questions added since as "Not asked yet" ([rules/questions.md](../rules/questions.md#when-a-question-is-added-or-changed)); every build lists those cards. Each gets a re-check in place: the questions added or changed since, answered from its own evidence or a new check, then `asked` raised. Order: the maintainer's choice; until one is set here, each tool's newest card first.

## To analyse

In the order the maintainer chose (24 Nov 2026): by its weight, the downloads its mods-site page shows, halved for each full year since the page was last updated, so a popular tool comes first and one nobody has updated in years drops back. **Next** overrides the order. Counts and dates read 24 Nov 2026; the licence is read when the tool is analysed. Remove a line when its card is published.

| # | Tool | Game | Author | Page | Hosted on | Downloads | Page updated | Registry | Note |
|---|---|---|---|---|---|---|---|---|---|
| 1 | iNsane's 3D Viewer | MX Bikes | insane | [mxb-mods.com](https://mxb-mods.com/insanes-3d-viewer/) | mxb-mods.com | 11,676 | 2025-01-20 | `insanes-3d-viewer` | Also posted on gpb-mods.com. Zip on file (`dmkrtz3DViewer.exe`, zip SHA-256 `abef11875615b3bea602c07b86a0c2d553cf1b4a69f808643b6bffc63fa2c317`) |
| 2 | Resolute MXB Track Builder Helper | MX Bikes | Resolute Kraken | [mxb-mods.com](https://mxb-mods.com/resolute-mxb-track-builder-helper/) | MediaFire | 4,602 | 2025-07-07 | `resolute-track-builder-helper` | Zip on file (MSI installer, zip SHA-256 `1344d35ad68fabddbf128cf3e881252d13d1d50d03b0da18732caaeda19f5e55`) |
| 3 | PaintHub | MX Bikes | OhTea | [mxb-mods.com](https://mxb-mods.com/painthub/) | MediaFire | 1,688 | 2026-02-07 | `painthub` | Zip on file |
| 4 | PitKit MX Bikes Mod Manager | MX Bikes | bobby-rust | [mxb-mods.com](https://mxb-mods.com/pitkit-mx-bikes-mod-manager/) | GitHub ([bobby-rust/Pitkit](https://github.com/bobby-rust/Pitkit)) | 1,765 | 2025-06-05 | `pitkit` |  |
| 5 | MxTuner | MX Bikes | dfmc_dadogamer91 | [mxb-mods.com](https://mxb-mods.com/danj/) | MediaFire | 478 | 2026-01-19 | `mxtuner` | Waits for a run on the throwaway Windows machine: under Wine its window doesn't open, and its code is compiled to machine code (Nuitka), so a card made here would answer little |
| 6 | Tyre changer Tool (MX Bike Tool) | MX Bikes | Buck3ts41 | [mxb-mods.com](https://mxb-mods.com/tyre-changer-tool/) | MediaFire | 817 | 2024-11-21 | `tyre-changer` | Download gone: MediaFire answers "Invalid or Deleted File" for the page's link (30 Nov 2026), so there is nothing to analyse until it is posted again. |
| 7 | MX Shortcuts | MX Bikes | itswillyferret | [mxb-mods.com](https://mxb-mods.com/140394-2/) | gofile.io | 347 | 2025-09-20 | `mx-shortcuts` | Download gone: the gofile.io link answers that the file isn't there (30 Nov 2026), so there is nothing to analyse until it is posted again. |
| 8 | Resolute MXB Server Manager | MX Bikes | Resolute Kraken | [mxb-mods.com](https://mxb-mods.com/resolute-mxb-server-manager/) | MX Bikes forum | 1,348 | 2022-12-30 | `resolute-server-manager` | Waits for a run on the throwaway Windows machine: under Wine its window (WPF) doesn't start, and most of its code is virtualised, so a card made here would answer little |
| 9 | MXBTT | MX Bikes | DankMaps | [mxb-mods.com](https://mxb-mods.com/mxbtt-com-the-weekly-time-trial-prize-money-racing-platform/) | GitHub ([DankMaps/MXBTT.com-Releases](https://github.com/DankMaps/MXBTT.com-Releases)) | 85 | 2026-08-27 | `mxbtt` | Also its plugin installer from [mxbtt.com](https://mxbtt.com): `MXBTT_Plugin_Setup.exe` on file (SHA-256 `13d0b6e92f4cd165303cdda60cf5bfce8f0e69db81ca21e8db74b00e0eab8047`) |

## On hold

Tools that wait for something before they are analysed or published.

| Tool | Game | Author | Page | Registry | Why |
|---|---|---|---|---|---|
| CoreMX | MX Bikes | rare621 | [mxb-mods.com](https://mxb-mods.com/coremx-your-mx-bikes-companion-app-2/) | `coremx` | Waits for the maintainer's go |
| FrostMod | MX Bikes | Frost (Frostn1) | [GitHub](https://github.com/Frostn1/frostmod) | `frostmod` | Waits for the maintainer's go |

## Not allowed

Tools whose licence or terms forbid reverse engineering, decompiling or AI analysis (rule 6). They are covered from public facts only, unless the author gives written permission.

| Tool | Game | Author | Page | Registry | Terms |
|---|---|---|---|---|---|
| MXB A-Kit Studio | MX Bikes | DankMaps | [mxb-mods.com](https://mxb-mods.com/mxb-a-kit-studio/) | `akit-studio` | [mxbtt.com/terms](https://mxbtt.com/terms), clause 6.3, forbids reverse engineering and decompiling (read 23 Nov 2026) |
| MXB A-Kit Studio PRO | MX Bikes | DankMaps | [mxb-mods.com](https://mxb-mods.com/mxb-a-kit-studio/) | `akit-studio` | The same terms cover its plugin; the PRO release on that page will get its own card, from public facts only; not made yet |

Not listed: logo sheets, templates, guides, setups and other files that don't run, and web apps that run only in a browser (MXB Toolbox, Bodyshop). Dropped from the list on 30 Nov 2026, as neither runs on its own on a player's PC: Simhub Dash 2.0 (a dashboard file for SimHub) and Libpnt (a code library for the paint file format, with no release). Plugins published only on the PiBoSo forum haven't been searched.

## To revisit

- **When VirusTotal lookups run.** The workflow runs by hand only. If lookups should also run on their own (on each card pull request, or weekly for every card), add those triggers to `.github/workflows/virustotal.yml`.
- **MaXHUD 2.2.7: its Caps Lock menu wasn't seen.** The menu shows while Caps Lock is on, so the real-game run's four presses ended with it closed before the screenshot, and the test host's draw list didn't change after its presses. A real-game run with an odd number of Caps Lock presses (a screenshot while it is on) would show it, and settle the G7 limit on `cards/maxhud-2.2.7.yaml`.
- **MXB Discord RPC (download of 6 Oct 2024): the plugin never ran.** The plan put `discord_game_sdk.dll` in `plugins`, as the zip lays it out, so the game didn't load the plugin. A real-game run with the library beside `mxbikes.exe` (as its readme says), once without a Discord app and once with a logged-out Discord app if the runner allows it, would show what the plugin and Discord's library do (files, start-up of Discord, the game closing) and settle the run limit on `cards/mxb-discord-rpc-2024-10-06.yaml`. T4 there is "Not checked": it needs a Windows build with Visual Studio 2022 (v143), and the release was built with the source's `#define CONSOLE` off.
- **MX Dirt Mod 1.7.1: none of its game code ran, and the rebuild is from Linux.** Both plugins switch themselves off unless `mxbikes.exe` is the Steam build in `SUPPORTED_EXE.txt` (a purchase), so the demo runs only show that. The installer, uninstaller and settings window (PowerShell) weren't run; a run of them on the throwaway Windows machine, with a dummy game folder, would show what they move. A rebuild with Zig 0.16.0 for Windows (it fails under Wine) would show whether the two differing runtime constants come from the build host.
- **HoleShot HUD v0.24.2: the program never ran beside the game, and the crash case didn't crash.** The three real-game runs reached the track, but they ran only the plugin, and the program ran on its own. A run of `Holeshot-HUD.exe` beside the demo with F8 pressed and "Browser Source", the Pit Board widget and "MX Bikes menus" switched on, and "Check for updates" off, would show the pitboard override, the menu pack, the local server's answer to another site's Origin and the startup without a GitHub request, and settle the run limits on `cards/holeshot-0.24.2.yaml`; the test host's `--crash` case logged no crash, so a case that does would show the crash handler (G8). A click-through of Setup and its uninstaller with a dummy game folder, and an unpacker that reads Inno Setup 6.7.0, would cover Setup (P6, P8). T4 there is "Not checked": it needs a Windows build with Visual Studio 2022 and Rust.
- **MXB DualSense Support 1.1.0: the HUD plugin never ran, and no button was clicked.** The plugin (`mxbds_hud64.dlo`) is packed inside the program, not in the zip, and the plan's real-game runs and test-host cases load plugins only from the unpacked release, so it wasn't run. A plan step that takes a file unpacked with `tools/carchive.py` (or a run of the app's `--install-hud` against the demo's folder) would let it ride in the real game with the app sending HUD data, and settle the plugin limit on `cards/mxb-dualsense-1.1.0.yaml`. A click-through of Set up proxy_udp.ini, Install and Uninstall in-game HUD and the Ctrl+Shift+H and Ctrl+Shift+M hotkeys, with a dummy game folder, would settle the buttons limit there.
- **MX Bikes Setup Duper 0.1.8674.29660: the app never ran.** It needs Microsoft's .NET 6 Desktop Runtime, and the throwaway Windows machine had only .NET 8, 10 and 11, so .NET's host stopped before the app's code ran. A run with the .NET 6 Desktop Runtime installed (or `DOTNET_ROLL_FORWARD=Major`), a dummy `Documents\PiBoSo\MX Bikes` with a profile, saved setups and a track mod, and clicks through Copy with Specific Track and All Tracks, would show the update check, the folders it reads and the copies, and settle the run limit on `cards/setup-duper-0.1.8674.29660.yaml` (P4, P7, D1, D6, D8, C5).
- **MXB Ragdoll 1.0: the ragdoll never started, and the setup wasn't clicked.** The plugin is made for MX Bikes beta21 on Steam; in the demo (beta21e) its search of the game's memory failed ("ODE world with a rider body not found") and its scene hook, bone override and trainer guard switched off, and with no game profile it didn't hook the respawn key. The crash, walking, physics writes and respawn hooks were read from its code (G2, G4, G5, C5). A run that clicks the setup's Install and then Remove against a dummy game folder with `misc.pkz` and `ui.pkz`, and one of `INSTALL.bat` and `UNINSTALL.bat`, would show what they write, copy and delete (P4, P7, P8); a real-game run with a profile whose `controls.txt` binds the reset key would show the input hooks.
- **MXRP Ragdoll 3.3: nothing online, no update, no install, and no plugin log.** The demo has no online play and no RAGDOLL server or other rider with the plugin, so what it sends through the game's server connection, Steam and the local network, and whether a host passes on other riders' data, were read from its text and README (D2, D3, D4, G3). No newer release was out, so the update's signature check, question and installer weren't seen (P2, P3, G10). The installer wasn't clicked, so its check on `mxb_ragdoll*.dlo` was read from its source and code: a run that clicks Yes with MXB Ragdoll 1.0's `mxb_ragdoll.dlo` in a game folder's `plugins` would show it (P4, G6). The runs didn't hand back `Documents\PiBoSo\MX Bikes\MXRP_Ragdoll` (its log, the `ui.pkz` copy), which would show which patches took hold (G2, G4, G5, C2, C5). The installer's rebuild didn't match its code byte for byte (another MinGW-w64 runtime build); the toolchain the author used would settle T4 for the installer.
- **MXBMRP3 1.35.0: the GP Bikes plugin, Steam, Setup and the settings weren't run, and the crash case didn't crash.** The run covers one game, so `mxbmrp3_gpb.dlo` wasn't run in the GP Bikes demo; the demo isn't a Steam copy, so the Steam presence and friends list were read from the source (D2, D6, D10). A click-through of Setup (with and without the usage-survey box) and its uninstaller against a dummy game folder would cover P6, P7 and P8; real-game runs with the web overlay on (a request with another site's Origin), the Usage survey off (no request at start) and Updates off would settle D5, D8 and D1 on `cards/mxbmrp3-1.35.0.yaml`, and a run on a profile that already has a default Windows voice would show whether the speech entry is still written (P6). The test host's `--crash` case logged no crash (G8). T4 there is "Not checked": it needs Visual Studio 2022 on Windows, and the official build carries secret survey keys.

## Removed

Cards taken off the site, with the date and the reason, so a removal stays visible.

None yet.
- **Suspension Tuner 1.4.1: its installer wasn't unpacked or run.** `SuspensionTuner_Setup.exe` is Inno Setup 6.7, which innoextract 1.9 (the newest release) can't read. A tool that reads Inno Setup 6.7, or a run of the installer and its uninstaller on the throwaway Windows machine with a dummy game folder, would show what it installs, any licence page, its shortcuts and what uninstalling leaves, and settle the installer limit on `cards/suspension-tuner-1.4.1.yaml` (P6, P8, G9, T7). A run that clicks Start listening with a dummy `proxy_udp.ini` would show the rewrite the card reads from the app's constants (P4, G6).
- **ProjectGPB2 v2: the game runs never reached a track.** In all four GP Bikes demo runs, the bare baseline included, the clicks stopped at the main menu ("timed out waiting for the colour"), so the plugins ran and their keys were pressed in the menu; the exhaust, dust, weather and camera effects and the reads of each bike's exhaust data were never seen in the real game (G4, C5, D6). A real-game run that reaches the track and rides, with the Effects page turned on, would close it; the README's "exhaust effects off by default" could then be checked too.
