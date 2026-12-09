$ cat -n MXB_Engine_Tyre_Damage_3.0_RC4/README_EN.txt
     1	﻿MXB Engine & Tyre Damage 3.0 RC4 - by cross6200
     2	================================================
     3	
     4	A plugin for MX Bikes: the engine wears out, tyres wear and go flat,
     5	brakes and clutch heat up, the chain finally snaps, crashes leave marks,
     6	and the bike really loses power. SetupPilot MX (suspension analyzer) is
     7	included. Works offline and online (on YOUR bike only), with or without
     8	MXBMRP3. English, French, Spanish, Italian, German and Portuguese.
     9	
    10	RC4 = release candidate: everything is in, last track feedback will be
    11	fixed before the final 3.0.
    12	
    13	INSTALL
    14	1. Close MX Bikes and extract the zip.
    15	2. Double-click INSTALL.bat: it finds your MX Bikes folder, shows what it
    16	   will do and waits for your answer (Y/N). It deletes nothing.
    17	Updating from 2.x: just run INSTALL.bat, your settings, bike wear and
    18	credits are kept.
    19	By hand: copy the content of "plugins" into "MX Bikes\plugins" and rename
    20	the game's "xinput64.dli" to "xinput64.dli.off".
    21	Uninstall: UNINSTALL.bat (puts the game's controller plugin back, then
    22	offers to also remove your settings, reports and _auto setups).
    23	
    24	GETTING STARTED
    25	- Ctrl+F8 opens the menu. DAMAGE tab: pick a preset (Arcade, Simulation
    26	  or Hardcore), then change any setting you like.
    27	- Ctrl+F12 repairs (or in the pits, depending on the "Repair" setting).
    28	- Key 5: SetupPilot setup sheet on track (can be changed).
    29	- Every key can be changed in the CONTROLS tab.
    30	
    31	NEW IN 3.0
    32	- All-in-one panel: rev bar, speed, gear, temperatures, career and bike
    33	  condition in one panel (or separate panels if you prefer). Text shadow
    34	  keeps it readable without a background.
    35	- When the throttle is limited, the panel tells you why ("Coolant at 0 %",
    36	  "Front tyre flat", "Air filter clogged 90 %"...) and the SUMMARY tells
    37	  you what to do ("Workshop: top up the coolant").
    38	- New parts and failures:
    39	  . air filter that clogs (sand, mud, wheelspin);
    40	  . fork seals that leak after hard landings;
    41	  . bent rims and damaged spokes (big hits, fast crashes), wheel bearings
    42	    that get play;
    43	  . dented exhaust (less power, backfires);
    44	  . coolant: a holed radiator makes the level drop, the engine heats up,
    45	    wears and can boil over.
    46	- Wear depends on engine size, preventive maintenance (you are warned at
    47	  the start when a part is near its end), reinforced parts in the
    48	  workshop (pricier, tougher).
    49	- Fuel: new FUEL tab. Consumption stays the game's; the mod estimates the
    50	  range, warns you (25 / 10 / 5 %) and charges refuels (workshop stock,
    51	  credits, or on credit). 2-stroke oil (1:40 mix) and 4-stroke oil change.
    52	- Season and HISTORY: budget, spending, crashes, workshop visits, per-bike
    53	  stats and service book.
    54	- "Per part" repair time: every part has its own time.
    55	- Racing: prize money by finishing position.
    56	- SetupPilot MX in 6 languages. It warns you when the bike's condition
    57	  (leaking fork, bent rim, limited throttle or brake) may have skewed a
    58	  setup comparison ("(!) Unreliable comparison", lap marked *).
    59	- Sounds: damaged exhaust, holed silencer, danger beep.
    60	
    61	WHAT THE MOD DOES (REMINDER)
    62	- Engine: wear on the rev limiter, high revs under load, over-revs,
    63	  overheating and crashes; 2- or 4-stroke guessed by itself; progressive
    64	  power loss, misfires, smoke, blow-up; service due.
    65	- Tyres: wear (more when sliding), punctures on big hits and crashes.
    66	- Brakes and clutch: heat up, wear, slip.
    67	- Chain: wears, jumps at 80 %, snaps at 100 %.
    68	- Crashes: holed radiators, bent handlebar, mud on goggles (Ctrl+F5 or a
    69	  controller button = tear-off).
    70	- Workshop ("Economy" option): credits earned by riding, paid parts, race
    71	  mode (pit repairs only).
    72	- Ride summary, career, trophies, goals.
    73	- Controller rumble, sounds, smoke.
    74	
    75	GOOD TO KNOW
    76	- The power loss works with Xbox-type controllers (XInput): the mod
    77	  replaces the game's xinput64.dli with mxb_engine_damage.dli, which works
    78	  the same, plus the damage. With a keyboard or another controller, the
    79	  damage, panel and summary work, but the throttle is not limited.
    80	- Set "Controller brake" (CONTROLS) to the inputs you brake with.
    81	  Default: LT rear + RB front.
    82	- Another mod that also replaces xinput64.dli cannot run at the same time.
    83	- Online (on a server, even alone, or with other riders): damage is only
    84	  SHOWN; throttle, brake and steering are left alone and the tear-off
    85	  button is not hidden from the game. To make it act online too, on your
    86	  bike only: EFFECTS > "Online: damage on controls" = Yes, if the server
    87	  allows it.
    88	- SetupPilot MX: "_auto" setups are off by default (SUSPENSION tab to
    89	  turn them on).
    90	- Files in Documents\PiBoSo\MX Bikes: mxb_engine_damage.ini (settings),
    91	  mxb_engine_damage_motos.ini (wear, credits, season),
    92	  mxb_engine_damage.log (log, attach it to bug reports), suspension_lab\
    93	  (SetupPilot MX).
    94	- "SetupPilot MX - Analyseur.html" is copied to the Desktop (offline page
    95	  to read your reports).
    96	
    97	CREDITS
    98	Panel and menu styled after MXBMRP3 by thomas4f (MIT licence).
    99	Fonts: Roboto Mono (SIL OFL 1.1), Enter Sansman (freeware, Digital
   100	Graphics Labs). Icons: Font Awesome (CC BY 4.0).
   101	Sounds and smoke texture: original creations for this mod.
   102	Built with MinGW-w64 / GCC (runtime libraries libgcc, libstdc++ and
   103	winpthreads, linked into the plugins).
   104	See plugins\mxb_engine_damage_data\THIRD_PARTY_LICENCES.txt
   105	
   106	SECURITY: SECURITE_SECURITY.txt states exactly what the mod does on your
   107	PC (no internet, no registry, files written...). SHA256SUMS.txt lists the
   108	hash of every file. History: CHANGELOG.txt.
   109	
   110	LICENCE: see LICENCE.txt (free sharing without modification; security
   111	review is allowed).
(exit 0)
