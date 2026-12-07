$ cat -n MXB_Engine_Tyre_Damage_2.1.0/README_EN.txt
     1	﻿MXB Engine & Tyre Damage 2.1.0 - by cross6200
     2	==============================================
     3	
     4	A plugin for MX Bikes: your engine wears out, your tyres can go flat, your
     5	brakes and clutch heat up, and the bike really loses power. Standalone:
     6	works with or without MXBMRP3, with a widget and a menu in the MXBMRP3
     7	style. English, French, Spanish, Italian, German and Portuguese.
     8	
     9	GETTING STARTED
    10	Ctrl+F8 opens the menu. Pick a preset in the DAMAGE tab:
    11	- Arcade: almost nothing breaks, to try it out.
    12	- Simulation: the default settings.
    13	- Hardcore: everything is fragile, heavy crash damage, repairs in the
    14	  pits only (30 s stopped).
    15	You can then change each setting one by one.
    16	
    17	NEW IN 2.1: CRASHES LEAVE MARKS
    18	- Damaged radiators: a fast crash can damage the left or the right
    19	  radiator (both on some very big crashes). The engine then heats up and
    20	  wears while it runs (faster at full throttle), with steam on screen.
    21	  The widget shows RADIATOR LEAK L (or R) xx %.
    22	- Bent handlebar: a fast crash can bend the bars. The bike then pulls to
    23	  one side (Xbox-type controller) until it is repaired.
    24	- Both follow the "Crash damage" setting (None / Light / Heavy). Workshop:
    25	  new parts Left radiator, Right radiator (80 cr each) and Handlebar
    26	  (40 cr); Ctrl+F12 replaces them too.
    27	- Repair part by part, even without the economy: in the WORKSHOP tab,
    28	  click a part and only that part is repaired (free). "Repair bike" and
    29	  Ctrl+F12 still repair everything.
    30	- Mud on the goggles: after a crash, mud (and sometimes a crack on very
    31	  big crashes) sticks on the screen. Ctrl+F5 (can be changed) = tear-off:
    32	  the mud goes, cracks stay until the pits, where you get new goggles.
    33	  With a controller: pick a button in SETTINGS > "Controller tear-off
    34	  button" (D-pad, stick click or View button). That button then only does
    35	  the tear-off: the game no longer sees it. Pick one you don't use in game.
    36	  "Mud on goggles" setting (SETTINGS tab): Off / Crashes / Crashes + riding.
    37	- Bridge for other plugins: your bike's state (wear, failures, crashes,
    38	  repairs...) is shared read-only, so other mods can react to it (visual
    39	  damage, ragdoll, stream overlay). See the "pont_bridge" folder and
    40	  SECURITE_SECURITY.txt.
    41	- Test key: Ctrl+F4 simulates a big crash.
    42	
    43	NEW IN 2.0: SETUPPILOT MX INCLUDED
    44	- SetupPilot MX (the suspension analyzer) is now part of this mod: one
    45	  plugin, one menu, one install.
    46	- Its live panel (sag, travel, bottom-outs, score) and its setup sheet
    47	  work as before; its reports, history and your setups
    48	  (Documents\PiBoSo\MX Bikes\suspension_lab) are kept.
    49	- Its old F2 menu is now the SUSPENSION tab of the menu (Ctrl+F8): setup
    50	  sheet, finish the test, exact values, front / rear / bike feel, track
    51	  type, _auto setups, live panel, sheet after each test. F2 is no longer
    52	  used.
    53	- INSTALL.bat removes the old suspension_lab.dlo (otherwise it would run
    54	  twice) and puts the "SetupPilot MX - Analyseur" analyzer on the Desktop.
    55	- In Spanish, Italian, German and Portuguese, SetupPilot texts are in
    56	  English.
    57	
    58	NEW IN 1.5
    59	- Tyre wear: each tyre wears as you ride, and much more when it slides
    60	  (rear wheelspin, wheel locked under braking). The widget shows what is
    61	  left with a gauge, like the engine. A worn tyre grips less (less drive
    62	  at the rear, less braking at the front) and goes flat more easily.
    63	  Flats on very hard landings can still happen, even on new tyres.
    64	  On Fragile: about 50 % wear in 10 min (rear), 1 h on Normal.
    65	- Chain: it wears with riding hours, faster at full throttle and with
    66	  wheelspin. Life: 1 h (Fragile), 5 h (Normal), 10 h (Strong), 20 h
    67	  (Very strong), or off ("Chain strength" setting). At 80 % it is
    68	  stretched and jumps now and then (short cut), at 100 % it snaps: no
    69	  more drive. It shows in the widget from 50 %.
    70	- Workshop: worn tyres can be replaced, new "Chain kit" (120 credits).
    71	  Ctrl+F12 also replaces tyres from 30 % wear and the chain from 50 %.
    72	- Test keys: Ctrl+F6 wears the tyres by 40 %, Ctrl+F7 the chain by 40 %.
    73	
    74	NEW IN 1.4.2
    75	- Brakes and clutch much more fragile on "Fragile": about 50 % wear
    76	  after 10 minutes of normal riding (like the engine).
    77	
    78	NEW IN 1.4.1: REPAIR WITHOUT GOING BACK TO THE PITS
    79	- The "Repair" setting (DAMAGE tab) has 3 choices:
    80	    Key + pits (default): Ctrl+F12 or going through the pits
    81	    Quick key: Ctrl+F12 only, the pits no longer repair
    82	    In the pits: only by going through the pits
    83	  (Race mode always forces "In the pits".)
    84	- With the economy on, Ctrl+F12 (and the "Repair all" menu button) buys
    85	  and fits every part you need in one go, without going to the pits:
    86	  flat tyres, engine (piston from 20 % wear or when the service is due,
    87	  engine rebuild if blown), clutch and brakes from 30 %. If credits run
    88	  short, the most important parts come first. On "In the pits", they are
    89	  ordered and fitted the next time you go through the pits.
    90	
    91	NEW IN 1.4: THE WORKSHOP
    92	- Turn on "Economy (paid parts)" in the DAMAGE tab: repairs are no longer
    93	  free. You earn credits by riding (+10 per km, +20 per valid lap, +100
    94	  at the end of a race) and buy parts in the WORKSHOP tab of the menu:
    95	    Front / rear tyre ............ 60 credits
    96	    Brake pads ................... 80
    97	    Clutch kit .................. 150
    98	    Piston + rings .............. 250  (worn engine or service due)
    99	    Engine rebuild .............. 800  (needed if the engine is blown)
   100	  You start with 500 credits. Each part only fixes its own part of the bike.
   101	- The part is fitted right away (or with the bike stopped for the repair
   102	  time). In race mode, it is ordered and fitted the next time you go
   103	  through the pits.
   104	- With the economy on, the pits no longer repair for free: they only fit
   105	  the parts you ordered.
   106	- Clutch: every slip wears it a little, even cold.
   107	
   108	NEW IN 1.3
   109	- Wear kept for each bike: when you quit the game, your bike's wear is
   110	  saved and you get it back next session. Every bike has its own, with
   111	  its own riding-hours counter. With "Repair" on "Key + pits" or
   112	  "In the pits", the bike is repaired every time you leave the pits: pick
   113	  "Quick key" to keep the wear from one session to the next.
   114	- Engine service: after 10 h of riding (4-stroke) or 5 h (2-stroke)
   115	  without a repair, "ENGINE SERVICE DUE" shows up and the engine wears
   116	  1.5 times faster until the next repair.
   117	- Clutch: it heats up when you slip it (starts, corner exits) and wears
   118	  when it gets too hot. A worn clutch slips: part of the throttle no
   119	  longer gets through. Its gauge shows in the widget as soon as you use it.
   120	- 2-stroke or 4-stroke engine: guessed from the bike (can be changed in
   121	  the menu). A 2-stroke hates over-revving and the limiter, a 4-stroke
   122	  hates overheating.
   123	- The engine dies gradually: power drops progressively from 50 % wear,
   124	  and misfires get more and more frequent as it gets close to blowing.
   125	- Warnings before failure: a beep and a flashing red frame at 90 % and
   126	  95 % engine wear, or when the brakes or clutch get too hot. Can be
   127	  turned off.
   128	- Summary: a menu tab shows your run (time, distance, wear, hard landings,
   129	  time on the limiter, over-revs...) and the bike (type, hours, service).
   130	  At the end of a race, the race summary shows on screen for 20 s.
   131	- Controller check: the SUMMARY tab tells you if the virtual controller
   132	  (power loss, brakes) is detected.
   133	- 6 languages, picked automatically from Windows (can be changed).
   134	
   135	WHAT ELSE IT DOES
   136	- Engine wear: high revs under load, rev limiter, overheating, over-revs
   137	  (bad downshift) and fast crashes.
   138	- Flat tyres: very hard landings and fast crashes: less power, the
   139	  steering shakes and pulls.
   140	- Brakes: they heat up under long hard braking and wear out over time.
   141	- Controller rumble, sounds, engine smoke from 80 % wear.
   142	- Repair with a key (Ctrl+F12) and/or in the pits, your choice.
   143	- Race mode: repairs in the pits only.
   144	
   145	THE MENU (Ctrl+F8, can be changed)
   146	- 5 tabs: DAMAGE, SETTINGS, WORKSHOP, SUSPENSION, SUMMARY. Tab key or click to switch tabs.
   147	- Mouse (left click = next, right click = previous) or arrows + Enter.
   148	- Click and drag the widget anywhere on screen. Esc closes the menu.
   149	- Test keys: Ctrl+F9 blows the engine, Ctrl+F10/F11 flats the front/rear,
   150	  Ctrl+F6 wears the tyres, Ctrl+F7 wears the chain, Ctrl+F4 simulates a big
   151	  crash. Ctrl+F5: tear-off (removes the mud from the goggles).
   152	
   153	INSTALLATION
   154	1. Close MX Bikes and extract the zip.
   155	2. Double-click INSTALL.bat (it finds your MX Bikes folder by itself).
   156	Updating: just run INSTALL.bat from the new version, your settings are kept.
   157	By hand: copy the content of the "plugins" folder into "MX Bikes\plugins",
   158	and rename the game's "xinput64.dli" to "xinput64.dli.off".
   159	
   160	UNINSTALL: UNINSTALL.bat (puts the game's original controller back).
   161	
   162	GOOD TO KNOW
   163	- Set "Controller brake" to the controls you brake with. Default: LT rear
   164	  + RB front (the MX Bikes default).
   165	- Power loss works with Xbox-type (XInput) controllers: the plugin swaps
   166	  the game's xinput64.dli for mxb_engine_damage.dli, which works exactly
   167	  the same, plus the damage. With a keyboard or another controller, the
   168	  damage, widget and summary work, but the throttle is not limited.
   169	- Another mod that also replaces xinput64.dli cannot run at the same time.
   170	- Online: it only affects your bike, on your PC. It works on servers.
   171	- Files (Documents\PiBoSo\MX Bikes): mxb_engine_damage.ini (settings),
   172	  mxb_engine_damage_motos.ini (wear and hours of each bike,
   173	  workshop credits),
   174	  mxb_engine_damage.log (log, attach it to bug reports).
   175	
   176	CREDITS
   177	Widget and menu in the style of MXBMRP3 by thomas4f (MIT licence).
   178	Fonts: Roboto Mono (SIL OFL 1.1), Enter Sansman (freeware, Digital
   179	Graphics Labs). Icons: Font Awesome (CC BY 4.0).
   180	Sounds and smoke texture: original creations for this mod.
   181	See plugins\mxb_engine_damage_data\THIRD_PARTY_LICENCES.txt
   182	
   183	SECURITY: SECURITE_SECURITY.txt states exactly what the mod does on your PC
   184	(no internet, no registry, files written...). SHA256SUMS.txt lists the hash
   185	of every file. Version history: CHANGELOG.txt.
   186	
   187	LICENCE: see LICENCE.txt (free to share, no modifications; security review
   188	is allowed).
(exit 0)
