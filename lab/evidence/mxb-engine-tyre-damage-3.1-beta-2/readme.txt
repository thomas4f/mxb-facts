$ cat -n MXB_Engine_Tyre_Damage_3.1_beta_2/README_EN.txt
     1	﻿MXB Engine & Tyre Damage 3.1 beta 2 - by cross6200
     2	================================================
     3	
     4	A plugin for MX Bikes: the engine wears out, tyres wear and go flat,
     5	brakes and clutch heat up, the chain finally snaps, crashes leave marks,
     6	and the bike really loses power. SetupPilot MX (suspension analyzer) is
     7	included. Works offline and online (on YOUR bike only), with or without
     8	MXBMRP3. English, French, Spanish, Italian, German and Portuguese.
     9	
    10	RC6 = release candidate: everything is in, last track feedback will be
    11	fixed before the final 3.0.
    12	
    13	INSTALL
    14	1. Close MX Bikes and extract the zip.
    15	2. Double-click INSTALL.bat: it finds your MX Bikes folder, shows what it
    16	   will do and waits for your answer (Y/N). It deletes nothing.
    17	   It first asks whether to add the OPTIONAL controller plugin (power
    18	   loss on throttle, brake and steering): No by default.
    19	Updating from 2.x: just run INSTALL.bat, your settings, bike wear and
    20	credits are kept.
    21	By hand: copy mxb_engine_damage.dlo and mxb_engine_damage_data into
    22	"MX Bikes\plugins". Optional controller plugin: also copy
    23	mxb_engine_damage.dli and rename the game's "xinput64.dli" to
    24	"xinput64.dli.off".
    25	Uninstall: UNINSTALL.bat (puts the game's controller plugin back, then
    26	offers to also remove your settings, reports and _auto setups).
    27	
    28	GETTING STARTED
    29	- Ctrl+F8 opens the menu. DIFFICULTY tab: pick a preset (Arcade, Simulation
    30	  or Hardcore), then change any setting you like.
    31	- Ctrl+F12 repairs (or in the pits, depending on the "Repair" setting).
    32	- Key 5: SetupPilot setup sheet on track (can be changed).
    33	- Every key can be changed in the CONTROLS tab.
    34	
    35	KEEPING WEAR FROM ONE TRACK TO THE NEXT
    36	Wear is always saved, but the bike can be repaired automatically each
    37	time you leave the pits (so also when you change track):
    38	- "Race mode: Yes" always repairs in the pits;
    39	- "Repair: Key + pits" also repairs in the pits;
    40	- with "Economy: No", that repair is free and complete.
    41	To keep wear, DIFFICULTY tab:
    42	- "Race mode" -> No;
    43	- "Repair" -> "Quick key" (you only repair with your key).
    44	Or "Economy" -> Yes: in the pits only the parts you bought are fitted
    45	and the rest of the wear is kept.
    46	
    47	NEW IN 3.0
    48	- All-in-one panel: rev bar, speed, gear, temperatures, career and bike
    49	  condition in one panel (or separate panels if you prefer). Text shadow
    50	  keeps it readable without a background.
    51	- When the throttle is limited, the panel tells you why ("Coolant at 0 %",
    52	  "Front tyre flat", "Air filter clogged 90 %"...) and the SUMMARY tells
    53	  you what to do ("Workshop: top up the coolant").
    54	- New parts and failures:
    55	  . air filter that clogs (sand, mud, wheelspin);
    56	  . fork seals that leak after hard landings;
    57	  . bent rims and damaged spokes (big hits, fast crashes), wheel bearings
    58	    that get play;
    59	  . dented exhaust (less power, backfires);
    60	  . coolant: a holed radiator makes the level drop, the engine heats up,
    61	    wears and can boil over.
    62	- Wear depends on engine size, preventive maintenance (you are warned at
    63	  the start when a part is near its end), reinforced parts in the
    64	  workshop (pricier, tougher).
    65	- Fuel: new FUEL tab. Consumption stays the game's; the mod estimates the
    66	  range, warns you (25 / 10 / 5 %) and charges refuels (workshop stock,
    67	  credits, or on credit). 2-stroke oil (1:40 mix) and 4-stroke oil change.
    68	- SEASON tab: budget, spending, crashes, workshop visits, per-bike
    69	  stats and service book.
    70	- "Per part" repair time: every part has its own time.
    71	- Racing: prize money by finishing position.
    72	- SetupPilot MX in 6 languages. It warns you when the bike's condition
    73	  (leaking fork, bent rim, limited throttle or brake) may have skewed a
    74	  setup comparison ("(!) Unreliable comparison", lap marked *).
    75	- Sounds: damaged exhaust, holed silencer, danger beep.
    76	
    77	WHAT THE MOD DOES (REMINDER)
    78	- Engine: wear on the rev limiter, high revs under load, over-revs,
    79	  overheating and crashes; 2- or 4-stroke guessed by itself; progressive
    80	  power loss, misfires, smoke, blow-up; service due.
    81	- Tyres: wear (more when sliding), punctures on big hits and crashes.
    82	- Brakes and clutch: heat up, wear, slip.
    83	- Chain: wears, jumps at 80 %, snaps at 100 %.
    84	- Crashes: holed radiators, bent handlebar, mud on goggles (Ctrl+F5 or a
    85	  controller button = tear-off).
    86	- Rider: fatigue, left and right arm pump, legs and back, hydration (heat;
    87	  you drink in the pits), crash injuries with history; Arcade / Realistic
    88	  / Hardcore healing; fitness that improves with your career rank; key 6
    89	  = quick doctor (treats the worst injury, paid with credits when the
    90	  economy is on).
    91	- Chain (3.1): watch oil and slack; WORKSHOP > Chain care to oil and adjust
    92	  (5 cr with the economy).
    93	- Workshop ("Economy" option): credits earned by riding, paid parts, race
    94	  mode (pit repairs only).
    95	- Ride summary, career, trophies, goals.
    96	- Controller rumble, sounds, smoke.
    97	
    98	GOOD TO KNOW
    99	- The power loss is OPTIONAL (asked by INSTALL.bat, No by default) and
   100	  works with Xbox-type controllers (XInput): the optional plugin
   101	  mxb_engine_damage.dli takes the place of the game's xinput64.dli and
   102	  works the same, plus the damage. Without it (or with a keyboard or
   103	  another controller), damage, panel, workshop and summary all work, but
   104	  your inputs are never changed.
   105	- Set "Controller brake" (CONTROLS) to the inputs you brake with.
   106	  Default: LT rear + RB front.
   107	- Another mod that also replaces xinput64.dli cannot run at the same time.
   108	- Online (on a server, even alone, or with other riders): damage is only
   109	  SHOWN; throttle, brake and steering are left alone and the tear-off
   110	  button is not hidden from the game. To make it act online too, on your
   111	  bike only: EFFECTS > "Online: damage on controls" = Yes, if the server
   112	  allows it.
   113	- SetupPilot MX: "_auto" setups are off by default (SUSPENSION tab to
   114	  turn them on).
   115	- Files in Documents\PiBoSo\MX Bikes: mxb_engine_damage.ini (settings),
   116	  mxb_engine_damage_motos.ini (wear, credits, season),
   117	  mxb_engine_damage.log (log, attach it to bug reports), suspension_lab\
   118	  (SetupPilot MX).
   119	- "SetupPilot MX - Analyseur.html" is copied to the Desktop (offline page
   120	  to read your reports).
   121	
   122	CREDITS
   123	Panel and menu styled after MXBMRP3 by thomas4f (MIT licence).
   124	Fonts: Roboto Mono (SIL OFL 1.1), Enter Sansman (freeware, Digital
   125	Graphics Labs). Icons: Font Awesome (CC BY 4.0).
   126	Sounds and smoke texture: original creations for this mod.
   127	Built with MinGW-w64 / GCC (runtime libraries libgcc, libstdc++ and
   128	winpthreads, linked into the plugins).
   129	See plugins\mxb_engine_damage_data\THIRD_PARTY_LICENCES.txt
   130	
   131	SECURITY: SECURITE_SECURITY.txt states exactly what the mod does on your
   132	PC (no internet, no registry, files written...). SHA256SUMS.txt lists the
   133	hash of every file. History: CHANGELOG.txt.
   134	
   135	LICENCE: GNU GPL v3 (LICENCE.txt). Free software: you may use, study,
   136	share and modify it; modified versions must stay under the GPL v3 and keep
   137	the credit to cross6200. Full source code and automatic builds:
   138	https://github.com/anthony-dupont02/mxb-engine-tyre-damage
(exit 0)
