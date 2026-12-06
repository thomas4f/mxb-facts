$ cat -n MXB_Engine_Tyre_Damage_2.0.1/README_EN.txt
     1	﻿MXB Engine & Tyre Damage 2.0.1 - by cross6200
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
    17	NEW IN 2.0: SETUPPILOT MX INCLUDED
    18	- SetupPilot MX (the suspension analyzer) is now part of this mod: one
    19	  plugin, one menu, one install.
    20	- Its live panel (sag, travel, bottom-outs, score) and its setup sheet
    21	  work as before; its reports, history and your setups
    22	  (Documents\PiBoSo\MX Bikes\suspension_lab) are kept.
    23	- Its old F2 menu is now the SUSPENSION tab of the menu (Ctrl+F8): setup
    24	  sheet, finish the test, exact values, front / rear / bike feel, track
    25	  type, _auto setups, live panel, sheet after each test. F2 is no longer
    26	  used.
    27	- INSTALL.bat removes the old suspension_lab.dlo (otherwise it would run
    28	  twice) and puts the "SetupPilot MX - Analyseur" analyzer on the Desktop.
    29	- In Spanish, Italian, German and Portuguese, SetupPilot texts are in
    30	  English.
    31	
    32	NEW IN 1.5
    33	- Tyre wear: each tyre wears as you ride, and much more when it slides
    34	  (rear wheelspin, wheel locked under braking). The widget shows what is
    35	  left with a gauge, like the engine. A worn tyre grips less (less drive
    36	  at the rear, less braking at the front) and goes flat more easily.
    37	  Flats on very hard landings can still happen, even on new tyres.
    38	  On Fragile: about 50 % wear in 10 min (rear), 1 h on Normal.
    39	- Chain: it wears with riding hours, faster at full throttle and with
    40	  wheelspin. Life: 1 h (Fragile), 5 h (Normal), 10 h (Strong), 20 h
    41	  (Very strong), or off ("Chain strength" setting). At 80 % it is
    42	  stretched and jumps now and then (short cut), at 100 % it snaps: no
    43	  more drive. It shows in the widget from 50 %.
    44	- Workshop: worn tyres can be replaced, new "Chain kit" (120 credits).
    45	  Ctrl+F12 also replaces tyres from 30 % wear and the chain from 50 %.
    46	- Test keys: Ctrl+F6 wears the tyres by 40 %, Ctrl+F7 the chain by 40 %.
    47	
    48	NEW IN 1.4.2
    49	- Brakes and clutch much more fragile on "Fragile": about 50 % wear
    50	  after 10 minutes of normal riding (like the engine).
    51	
    52	NEW IN 1.4.1: REPAIR WITHOUT GOING BACK TO THE PITS
    53	- The "Repair" setting (DAMAGE tab) has 3 choices:
    54	    Key + pits (default): Ctrl+F12 or going through the pits
    55	    Quick key: Ctrl+F12 only, the pits no longer repair
    56	    In the pits: only by going through the pits
    57	  (Race mode always forces "In the pits".)
    58	- With the economy on, Ctrl+F12 (and the "Repair all" menu button) buys
    59	  and fits every part you need in one go, without going to the pits:
    60	  flat tyres, engine (piston from 20 % wear or when the service is due,
    61	  engine rebuild if blown), clutch and brakes from 30 %. If credits run
    62	  short, the most important parts come first. On "In the pits", they are
    63	  ordered and fitted the next time you go through the pits.
    64	
    65	NEW IN 1.4: THE WORKSHOP
    66	- Turn on "Economy (paid parts)" in the DAMAGE tab: repairs are no longer
    67	  free. You earn credits by riding (+10 per km, +20 per valid lap, +100
    68	  at the end of a race) and buy parts in the WORKSHOP tab of the menu:
    69	    Front / rear tyre ............ 60 credits
    70	    Brake pads ................... 80
    71	    Clutch kit .................. 150
    72	    Piston + rings .............. 250  (worn engine or service due)
    73	    Engine rebuild .............. 800  (needed if the engine is blown)
    74	  You start with 500 credits. Each part only fixes its own part of the bike.
    75	- The part is fitted right away (or with the bike stopped for the repair
    76	  time). In race mode, it is ordered and fitted the next time you go
    77	  through the pits.
    78	- With the economy on, the pits no longer repair for free: they only fit
    79	  the parts you ordered.
    80	- Clutch: every slip wears it a little, even cold.
    81	
    82	NEW IN 1.3
    83	- Wear kept for each bike: when you quit the game, your bike's wear is
    84	  saved and you get it back next session. Every bike has its own, with
    85	  its own riding-hours counter. With "Repair" on "Key + pits" or
    86	  "In the pits", the bike is repaired every time you leave the pits: pick
    87	  "Quick key" to keep the wear from one session to the next.
    88	- Engine service: after 10 h of riding (4-stroke) or 5 h (2-stroke)
    89	  without a repair, "ENGINE SERVICE DUE" shows up and the engine wears
    90	  1.5 times faster until the next repair.
    91	- Clutch: it heats up when you slip it (starts, corner exits) and wears
    92	  when it gets too hot. A worn clutch slips: part of the throttle no
    93	  longer gets through. Its gauge shows in the widget as soon as you use it.
    94	- 2-stroke or 4-stroke engine: guessed from the bike (can be changed in
    95	  the menu). A 2-stroke hates over-revving and the limiter, a 4-stroke
    96	  hates overheating.
    97	- The engine dies gradually: power drops progressively from 50 % wear,
    98	  and misfires get more and more frequent as it gets close to blowing.
    99	- Warnings before failure: a beep and a flashing red frame at 90 % and
   100	  95 % engine wear, or when the brakes or clutch get too hot. Can be
   101	  turned off.
   102	- Summary: a menu tab shows your run (time, distance, wear, hard landings,
   103	  time on the limiter, over-revs...) and the bike (type, hours, service).
   104	  At the end of a race, the race summary shows on screen for 20 s.
   105	- Controller check: the SUMMARY tab tells you if the virtual controller
   106	  (power loss, brakes) is detected.
   107	- 6 languages, picked automatically from Windows (can be changed).
   108	
   109	WHAT ELSE IT DOES
   110	- Engine wear: high revs under load, rev limiter, overheating, over-revs
   111	  (bad downshift) and fast crashes.
   112	- Flat tyres: very hard landings and fast crashes: less power, the
   113	  steering shakes and pulls.
   114	- Brakes: they heat up under long hard braking and wear out over time.
   115	- Controller rumble, sounds, engine smoke from 80 % wear.
   116	- Repair with a key (Ctrl+F12) and/or in the pits, your choice.
   117	- Race mode: repairs in the pits only.
   118	
   119	THE MENU (Ctrl+F8, can be changed)
   120	- 4 tabs: DAMAGE, SETTINGS, WORKSHOP, SUMMARY. Tab key or click to switch tabs.
   121	- Mouse (left click = next, right click = previous) or arrows + Enter.
   122	- Click and drag the widget anywhere on screen. Esc closes the menu.
   123	- Test keys: Ctrl+F9 blows the engine, Ctrl+F10/F11 flats the front/rear,
   124	  Ctrl+F6 wears the tyres, Ctrl+F7 wears the chain.
   125	
   126	INSTALLATION
   127	1. Close MX Bikes and extract the zip.
   128	2. Double-click INSTALL.bat (it finds your MX Bikes folder by itself).
   129	Updating: just run INSTALL.bat from the new version, your settings are kept.
   130	By hand: copy the content of the "plugins" folder into "MX Bikes\plugins",
   131	and rename the game's "xinput64.dli" to "xinput64.dli.off".
   132	
   133	UNINSTALL: UNINSTALL.bat (puts the game's original controller back).
   134	
   135	GOOD TO KNOW
   136	- Set "Controller brake" to the controls you brake with. Default: LT rear
   137	  + RB front (the MX Bikes default).
   138	- Power loss works with Xbox-type (XInput) controllers: the plugin swaps
   139	  the game's xinput64.dli for mxb_engine_damage.dli, which works exactly
   140	  the same, plus the damage. With a keyboard or another controller, the
   141	  damage, widget and summary work, but the throttle is not limited.
   142	- Another mod that also replaces xinput64.dli cannot run at the same time.
   143	- Online: it only affects your bike, on your PC. It works on servers.
   144	- Files (Documents\PiBoSo\MX Bikes): mxb_engine_damage.ini (settings),
   145	  mxb_engine_damage_motos.ini (wear and hours of each bike,
   146	  workshop credits),
   147	  mxb_engine_damage.log (log, attach it to bug reports).
   148	
   149	CREDITS
   150	Widget and menu in the style of MXBMRP3 by thomas4f (MIT licence).
   151	Fonts: Roboto Mono (SIL OFL 1.1), Enter Sansman (freeware, Digital
   152	Graphics Labs). Icons: Font Awesome (CC BY 4.0).
   153	Sounds and smoke texture: original creations for this mod.
   154	See plugins\mxb_engine_damage_data\THIRD_PARTY_LICENCES.txt
   155	
   156	SECURITY: SECURITE_SECURITY.txt states exactly what the mod does on your PC
   157	(no internet, no registry, files written...). SHA256SUMS.txt lists the hash
   158	of every file. Version history: CHANGELOG.txt.
   159	
   160	LICENCE: see LICENCE.txt (free to share, no modifications; security review
   161	is allowed).
(exit 0)
