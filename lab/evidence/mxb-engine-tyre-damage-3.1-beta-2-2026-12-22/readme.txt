$ cat -n MXB_Race_Team_3.1_beta_2/README_EN.txt
     1	﻿MXB Race Team 3.1 beta 2 - by cross6200
     2	(formerly MXB Engine & Tyre Damage)
     3	=======================================
     4	
     5	A plugin for MX Bikes: the engine wears out, tyres wear and go flat,
     6	brakes and clutch heat up, the chain finally snaps, crashes leave marks,
     7	and the bike really loses power. SetupPilot MX (suspension analyzer) is
     8	included, plus a workshop, a career with sponsors and a championship
     9	against virtual riders. Works offline and online (on YOUR bike only), with or without
    10	MXBMRP3. English, French, Spanish, Italian, German and Portuguese.
    11	
    12	RC6 = release candidate: everything is in, last track feedback will be
    13	fixed before the final 3.0.
    14	
    15	INSTALL
    16	1. Close MX Bikes and extract the zip.
    17	2. Double-click INSTALL.bat: it finds your MX Bikes folder, shows what it
    18	   will do and waits for your answer (Y/N). It deletes nothing.
    19	   It first asks whether to add the OPTIONAL controller plugin (power
    20	   loss on throttle, brake and steering): No by default.
    21	Updating from 2.x: just run INSTALL.bat, your settings, bike wear and
    22	credits are kept.
    23	By hand: copy mxb_engine_damage.dlo and mxb_engine_damage_data into
    24	"MX Bikes\plugins". Optional controller plugin: also copy
    25	mxb_engine_damage.dli and rename the game's "xinput64.dli" to
    26	"xinput64.dli.off".
    27	Uninstall: UNINSTALL.bat (puts the game's controller plugin back, then
    28	offers to also remove your settings, reports and _auto setups).
    29	
    30	GETTING STARTED
    31	- Ctrl+F8 opens the menu: 4 families at the top (BIKE, RACING, CAREER,
    32	  SETTINGS). SETTINGS > FAVOURITES: pick a profile (Casual, Realistic, Pro);
    33	  press F on any setting to pin it there. SETTINGS > DAMAGE: pick a
    34	  preset (Arcade, Simulation
    35	  or Hardcore), then change any setting you like.
    36	- Ctrl+F12 repairs (or in the pits, depending on the "Repair" setting).
    37	- Key 5: SetupPilot setup sheet on track (can be changed).
    38	- Every key can be changed in SETTINGS > CONTROLS.
    39	
    40	KEEPING WEAR FROM ONE TRACK TO THE NEXT
    41	Wear is always saved, but the bike can be repaired automatically each
    42	time you leave the pits (so also when you change track):
    43	- "Race mode: Yes" always repairs in the pits;
    44	- "Repair: Key + pits" also repairs in the pits;
    45	- with "Economy: No", that repair is free and complete.
    46	To keep wear, SETTINGS > DAMAGE:
    47	- "Race mode" -> No;
    48	- "Repair" -> "Quick key" (you only repair with your key).
    49	Or "Economy" -> Yes: in the pits only the parts you bought are fitted
    50	and the rest of the wear is kept.
    51	
    52	NEW IN 3.0
    53	- All-in-one panel: rev bar, speed, gear, temperatures, career and bike
    54	  condition in one panel (or separate panels if you prefer). Text shadow
    55	  keeps it readable without a background.
    56	- When the throttle is limited, the panel tells you why ("Coolant at 0 %",
    57	  "Front tyre flat", "Air filter clogged 90 %"...) and the SUMMARY tells
    58	  you what to do ("Workshop: top up the coolant").
    59	- New parts and failures:
    60	  . air filter that clogs (sand, mud, wheelspin);
    61	  . fork seals that leak after hard landings;
    62	  . bent rims and damaged spokes (big hits, fast crashes), wheel bearings
    63	    that get play;
    64	  . dented exhaust (less power, backfires);
    65	  . coolant: a holed radiator makes the level drop, the engine heats up,
    66	    wears and can boil over.
    67	- Wear depends on engine size, preventive maintenance (you are warned at
    68	  the start when a part is near its end), reinforced parts in the
    69	  workshop (pricier, tougher).
    70	- Fuel: new FUEL tab. Consumption stays the game's; the mod estimates the
    71	  range, warns you (25 / 10 / 5 %) and charges refuels (workshop stock,
    72	  credits, or on credit). 2-stroke oil (1:40 mix) and 4-stroke oil change.
    73	- SEASON tab: budget, spending, crashes, workshop visits, per-bike
    74	  stats and service book.
    75	- "Per part" repair time: every part has its own time.
    76	- Racing: prize money by finishing position.
    77	- SetupPilot MX in 6 languages. It warns you when the bike's condition
    78	  (leaking fork, bent rim, limited throttle or brake) may have skewed a
    79	  setup comparison ("(!) Unreliable comparison", lap marked *).
    80	- Sounds: damaged exhaust, holed silencer, danger beep.
    81	
    82	WHAT THE MOD DOES (REMINDER)
    83	- Engine: wear on the rev limiter, high revs under load, over-revs,
    84	  overheating and crashes; 2- or 4-stroke guessed by itself; progressive
    85	  power loss, misfires, smoke, blow-up; service due.
    86	- Tyres: wear (more when sliding), punctures on big hits and crashes.
    87	- Brakes and clutch: heat up, wear, slip.
    88	- Chain: wears, jumps at 80 %, snaps at 100 %.
    89	- Crashes: holed radiators, bent handlebar, mud on goggles (Ctrl+F5 or a
    90	  controller button = tear-off).
    91	- Rider: fatigue, left and right arm pump, legs and back, hydration (heat;
    92	  you drink in the pits), crash injuries with history; Arcade / Realistic
    93	  / Hardcore healing; fitness that improves with your career rank; key 6
    94	  = quick doctor (treats the worst injury, paid with credits when the
    95	  economy is on).
    96	- Chain (3.1): watch oil and slack; WORKSHOP > Chain care to oil and adjust
    97	  (5 cr with the economy).
    98	- Workshop ("Economy" option): credits earned by riding, paid parts, race
    99	  mode (pit repairs only).
   100	- Ride summary, career, trophies, goals.
   101	- Controller rumble, sounds, smoke.
   102	
   103	GOOD TO KNOW
   104	- The power loss is OPTIONAL (asked by INSTALL.bat, No by default) and
   105	  works with Xbox-type controllers (XInput): the optional plugin
   106	  mxb_engine_damage.dli takes the place of the game's xinput64.dli and
   107	  works the same, plus the damage. Without it (or with a keyboard or
   108	  another controller), damage, panel, workshop and summary all work, but
   109	  your inputs are never changed.
   110	- Set "Controller brake" (CONTROLS) to the inputs you brake with.
   111	  Default: LT rear + RB front.
   112	- Another mod that also replaces xinput64.dli cannot run at the same time.
   113	- Online (on a server, even alone, or with other riders): damage is only
   114	  SHOWN; throttle, brake and steering are left alone and the tear-off
   115	  button is not hidden from the game. To make it act online too, on your
   116	  bike only: EFFECTS > "Online: damage on controls" = Yes, if the server
   117	  allows it.
   118	- SetupPilot MX: "_auto" setups are off by default (SUSPENSION tab to
   119	  turn them on).
   120	- Files in Documents\PiBoSo\MX Bikes: mxb_engine_damage.ini (settings),
   121	  mxb_engine_damage_motos.ini (wear, credits, season),
   122	  mxb_engine_damage.log (log, attach it to bug reports), suspension_lab\
   123	  (SetupPilot MX).
   124	- "SetupPilot MX - Analyseur.html" is copied to the Desktop (offline page
   125	  to read your reports).
   126	
   127	CREDITS
   128	Panel and menu styled after MXBMRP3 by thomas4f (MIT licence).
   129	Fonts: Roboto Mono (SIL OFL 1.1), Enter Sansman (freeware, Digital
   130	Graphics Labs). Icons: Font Awesome (CC BY 4.0).
   131	Sounds and smoke texture: original creations for this mod.
   132	Built with MinGW-w64 / GCC (runtime libraries libgcc, libstdc++ and
   133	winpthreads, linked into the plugins).
   134	See plugins\mxb_engine_damage_data\THIRD_PARTY_LICENCES.txt
   135	
   136	SECURITY: SECURITE_SECURITY.txt states exactly what the mod does on your
   137	PC (no internet, no registry, files written...). SHA256SUMS.txt lists the
   138	hash of every file. History: CHANGELOG.txt.
   139	
   140	LICENCE: GNU GPL v3 (LICENCE.txt). Free software: you may use, study,
   141	share and modify it; modified versions must stay under the GPL v3 and keep
   142	the credit to cross6200. Full source code and automatic builds:
   143	https://github.com/anthony-dupont02/mxb-engine-tyre-damage
(exit 0)
