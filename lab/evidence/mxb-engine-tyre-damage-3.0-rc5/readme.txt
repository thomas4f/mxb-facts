$ cat -n MXB_Engine_Tyre_Damage_3.0_RC5/README_EN.txt
     1	﻿MXB Engine & Tyre Damage 3.0 RC5 - by cross6200
     2	================================================
     3	
     4	A plugin for MX Bikes: the engine wears out, tyres wear and go flat,
     5	brakes and clutch heat up, the chain finally snaps, crashes leave marks,
     6	and the bike really loses power. SetupPilot MX (suspension analyzer) is
     7	included. Works offline and online (on YOUR bike only), with or without
     8	MXBMRP3. English, French, Spanish, Italian, German and Portuguese.
     9	
    10	RC5 = release candidate: everything is in, last track feedback will be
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
    29	- Ctrl+F8 opens the menu. DAMAGE tab: pick a preset (Arcade, Simulation
    30	  or Hardcore), then change any setting you like.
    31	- Ctrl+F12 repairs (or in the pits, depending on the "Repair" setting).
    32	- Key 5: SetupPilot setup sheet on track (can be changed).
    33	- Every key can be changed in the CONTROLS tab.
    34	
    35	NEW IN 3.0
    36	- All-in-one panel: rev bar, speed, gear, temperatures, career and bike
    37	  condition in one panel (or separate panels if you prefer). Text shadow
    38	  keeps it readable without a background.
    39	- When the throttle is limited, the panel tells you why ("Coolant at 0 %",
    40	  "Front tyre flat", "Air filter clogged 90 %"...) and the SUMMARY tells
    41	  you what to do ("Workshop: top up the coolant").
    42	- New parts and failures:
    43	  . air filter that clogs (sand, mud, wheelspin);
    44	  . fork seals that leak after hard landings;
    45	  . bent rims and damaged spokes (big hits, fast crashes), wheel bearings
    46	    that get play;
    47	  . dented exhaust (less power, backfires);
    48	  . coolant: a holed radiator makes the level drop, the engine heats up,
    49	    wears and can boil over.
    50	- Wear depends on engine size, preventive maintenance (you are warned at
    51	  the start when a part is near its end), reinforced parts in the
    52	  workshop (pricier, tougher).
    53	- Fuel: new FUEL tab. Consumption stays the game's; the mod estimates the
    54	  range, warns you (25 / 10 / 5 %) and charges refuels (workshop stock,
    55	  credits, or on credit). 2-stroke oil (1:40 mix) and 4-stroke oil change.
    56	- Season and HISTORY: budget, spending, crashes, workshop visits, per-bike
    57	  stats and service book.
    58	- "Per part" repair time: every part has its own time.
    59	- Racing: prize money by finishing position.
    60	- SetupPilot MX in 6 languages. It warns you when the bike's condition
    61	  (leaking fork, bent rim, limited throttle or brake) may have skewed a
    62	  setup comparison ("(!) Unreliable comparison", lap marked *).
    63	- Sounds: damaged exhaust, holed silencer, danger beep.
    64	
    65	WHAT THE MOD DOES (REMINDER)
    66	- Engine: wear on the rev limiter, high revs under load, over-revs,
    67	  overheating and crashes; 2- or 4-stroke guessed by itself; progressive
    68	  power loss, misfires, smoke, blow-up; service due.
    69	- Tyres: wear (more when sliding), punctures on big hits and crashes.
    70	- Brakes and clutch: heat up, wear, slip.
    71	- Chain: wears, jumps at 80 %, snaps at 100 %.
    72	- Crashes: holed radiators, bent handlebar, mud on goggles (Ctrl+F5 or a
    73	  controller button = tear-off).
    74	- Workshop ("Economy" option): credits earned by riding, paid parts, race
    75	  mode (pit repairs only).
    76	- Ride summary, career, trophies, goals.
    77	- Controller rumble, sounds, smoke.
    78	
    79	GOOD TO KNOW
    80	- The power loss is OPTIONAL (asked by INSTALL.bat, No by default) and
    81	  works with Xbox-type controllers (XInput): the optional plugin
    82	  mxb_engine_damage.dli takes the place of the game's xinput64.dli and
    83	  works the same, plus the damage. Without it (or with a keyboard or
    84	  another controller), damage, panel, workshop and summary all work, but
    85	  your inputs are never changed.
    86	- Set "Controller brake" (CONTROLS) to the inputs you brake with.
    87	  Default: LT rear + RB front.
    88	- Another mod that also replaces xinput64.dli cannot run at the same time.
    89	- Online (on a server, even alone, or with other riders): damage is only
    90	  SHOWN; throttle, brake and steering are left alone and the tear-off
    91	  button is not hidden from the game. To make it act online too, on your
    92	  bike only: EFFECTS > "Online: damage on controls" = Yes, if the server
    93	  allows it.
    94	- SetupPilot MX: "_auto" setups are off by default (SUSPENSION tab to
    95	  turn them on).
    96	- Files in Documents\PiBoSo\MX Bikes: mxb_engine_damage.ini (settings),
    97	  mxb_engine_damage_motos.ini (wear, credits, season),
    98	  mxb_engine_damage.log (log, attach it to bug reports), suspension_lab\
    99	  (SetupPilot MX).
   100	- "SetupPilot MX - Analyseur.html" is copied to the Desktop (offline page
   101	  to read your reports).
   102	
   103	CREDITS
   104	Panel and menu styled after MXBMRP3 by thomas4f (MIT licence).
   105	Fonts: Roboto Mono (SIL OFL 1.1), Enter Sansman (freeware, Digital
   106	Graphics Labs). Icons: Font Awesome (CC BY 4.0).
   107	Sounds and smoke texture: original creations for this mod.
   108	Built with MinGW-w64 / GCC (runtime libraries libgcc, libstdc++ and
   109	winpthreads, linked into the plugins).
   110	See plugins\mxb_engine_damage_data\THIRD_PARTY_LICENCES.txt
   111	
   112	SECURITY: SECURITE_SECURITY.txt states exactly what the mod does on your
   113	PC (no internet, no registry, files written...). SHA256SUMS.txt lists the
   114	hash of every file. History: CHANGELOG.txt.
   115	
   116	LICENCE: GNU GPL v3 (LICENCE.txt). Free software: you may use, study,
   117	share and modify it; modified versions must stay under the GPL v3 and keep
   118	the credit to cross6200. Full source code and automatic builds:
   119	https://github.com/anthony-dupont02/mxb-engine-tyre-damage
(exit 0)
