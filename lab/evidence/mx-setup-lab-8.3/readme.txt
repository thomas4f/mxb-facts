$ unzip -p 1796198384-setuppilot-mx-8.3-1.zip README_EN.txt | cat -n
     1	SETUPPILOT MX 8.3 - MX Bikes plugin (by cross6200)
     2	=================================================
     3	Ride. It tunes.  (formerly MX Setup Lab)
     4	Analyses your bike while you ride and tells you what to change in the Garage:
     5	- Suspension: sag, bottom-outs, compression, rebound
     6	- Geometry (Other tab): headshake, wheelies
     7	- Engine: wheel spin (mapping), rev limiter or bogging (gearing)
     8	- AUTO-TUNING: creates the next setup, compares each try with your best
     9	  setup (score + lap time), keeps the best one and goes back if it is worse
    10	- Rider feel: 3 in-game questions, mixed with the telemetry
    11	- Nothing to set or enter: it works on its own on every bike
    12	- Track profiles: standard, sand, ruts, supercross, hardpack
    13	- Setup comparison and track map in the analyzer
    14	- Français / English (automatic, or config.ini: langue=fr / en)
    15	Separate mod: it does not touch MXB Engine & Tyre Damage or your controller.
    16	Works offline and on servers (it only reads your telemetry).
    17	
    18	
    19	INSTALLATION
    20	------------
    21	1. Close MX Bikes.
    22	2. Double-click "Installer_SetupPilot_MX.exe".
    23	   It finds MX Bikes by itself and installs everything. Nothing to copy.
    24	   If Windows shows "Windows protected your PC":
    25	   "More info" then "Run anyway".
    26	3. Run the same program again to update or uninstall.
    27	Manual install: copy suspension_lab.dlo and the suspension_lab_data folder
    28	into MX Bikes\plugins.
    29	
    30	
    31	ONE KEY: F2 = THE MENU
    32	----------------------
    33	F2 opens the SetupPilot MX menu (arrows or mouse, Esc or F2 to close):
    34	  TEST       Setup sheet (Show), Finish the test, Exact values
    35	  FEEL       Front, Rear, Bike, Track type
    36	  OPTIONS    Create _auto setups, Live panel, Sheet after each test,
    37	             Language, This menu's key (press the new key)
    38	Up/down arrows: line, left/right or Enter: change. With the mouse: click the
    39	line (on the < side to go back), right-click to go back.
    40	With Ctrl, Alt or Shift held, F2 is ignored (no conflict with other mods).
    41	Optional direct shortcuts (panel, new test, auto setups): config.ini,
    42	touche_panneau / touche_nouveau_test / touche_reglage_auto lines.
    43	
    44	
    45	THE SETUP SHEET (menu > Setup sheet)
    46	--------------------
    47	The lines of the Garage screen, with your CURRENT value and the NEW one:
    48	  SHOCK   High speed comp.   1-3/4 turns  ->  1-1/2 turns  (stiffer on jumps)
    49	In yellow: the only line to change for the next test. "=": don't touch.
    50	In game: clicks and turns -> SMALLER number = STIFFER.
    51	Gearing is set with the rear sprocket: fewer teeth = longer gearing.
    52	
    53	Suzuki RM-Z450 (calibrated bike): exact values, read straight from the Garage.
    54	Other bikes (universal mode): the sheet shows the change only
    55	(e.g. "-2 clicks", "+3 steps"). You can enter your values on track:
    56	menu (F2) > Exact values, up/down arrows to pick the line, left/right to change
    57	the value. Careful: on keyboard the arrows also move the bike. Stop first.
    58	
    59	
    60	AUTO SETUP (all bikes)
    61	----------------------
    62	- After each test, the plugin CREATES a ready setup with the advised change:
    63	  450_auto1, then 450_auto2... (your original setup is never modified).
    64	  In the pits: Garage > Current > pick 450_auto1, and ride.
    65	- Your setup must be saved in the Garage (Save as): the plugin starts from
    66	  that file. It always uses the folder of the bike you are riding.
    67	- Only the yellow line is changed. "To adjust" lines (preload after a spring,
    68	  mapping) are left for you to do by hand.
    69	- Springs: 3 steps max per test on uncalibrated bikes.
    70	- To turn it off: menu > Create _auto setups: No. The choice is
    71	  saved. When off, the sheet still gives the advice but no file is created.
    72	- Online: try an _auto setup offline first.
    73	
    74	
    75	AUTO-TUNING: THE PLUGIN COMPARES BY ITSELF
    76	------------------------------------------
    77	1st test: your setup becomes the REFERENCE and 450_auto1 is created.
    78	Test on 450_auto1: the plugin compares it with the reference (suspension
    79	score, + 2 points per second gained on the best lap):
    80	  BETTER or SAME: 450_auto1 becomes the reference, 450_auto2 starts from it.
    81	  WORSE         : back to the reference; the next try starts from it and
    82	                  changes ANOTHER line (the one that failed is blocked).
    83	The verdict is shown on the sheet (green or orange line) and in the report.
    84	When there is nothing left to try: "Nothing left to try: xxx is your best
    85	setup". You pick another setup by hand? It becomes the new reference.
    86	Compare on the same track, with at least 2-3 timed laps.
    87	
    88	
    89	EXACT VALUES (OPTIONAL, for the curious)
    90	----------------------------------------
    91	You have NOTHING to enter: without values, the plugin gives the changes in
    92	clicks / steps and still creates the _auto setups. That is the normal mode.
    93	To see exact numbers ("48 -> 51 N/mm") on bikes other than the RM-Z450:
    94	on track, menu (F2) > Exact values, and enter the values you see in the Garage
    95	(up/down: line, left/right: value). The plugin links each value to the step
    96	read in the Garage file: it LEARNS the bike.
    97	  once : values deduced for your other setups (estimated step)
    98	  twice with a different step (e.g. after an _auto setup): exact values
    99	Then: exact "current -> new" and _auto setups with the right values.
   100	The message at the top of the sheet shows how many lines are known.
   101	
   102	
   103	RIDER FEEL (F2 menu)
   104	---------------------
   105	On track, stop and open the menu (F2), FEEL section:
   106	  Front (fork)  : too harsh / good / too soft
   107	  Rear (shock)  : too harsh / good / too soft
   108	  Bike          : stable / headshake / won't turn
   109	  Track         : standard / sand / ruts / supercross / hardpack
   110	Up/down arrows: question, left/right: answer. Answers are used at the end of
   111	the test: "too harsh" removes the advice that would stiffen it and proposes
   112	to soften it, etc. If the bike BOTTOMS OUT, the telemetry still wins.
   113	The TRACK profile is saved per circuit and adapts the targets:
   114	  sand: more rear sag, the bike must use its travel
   115	  ruts: front a bit lower to get into the ruts
   116	  supercross: bike higher and firmer
   117	  hardpack: softer, full travel is not needed
   118	Auto-tuning keeps one reference per bike AND per track.
   119	
   120	
   121	SETUP COMPARISON (analyzer, section 3)
   122	--------------------------------------
   123	Drop 2 .stp or .stt Garage files: every line side by side, differences
   124	coloured. Add reglages.ini (suspension_lab folder) to get exact values for
   125	the bikes the plugin has learned.
   126	
   127	
   128	TRACK MAP (analyzer)
   129	--------------------
   130	Section 4 of the analyzer: drop a file from the telemetrie\ folder (tests
   131	made with 8.0 or later). Blue dots = front bottom-out, orange = rear,
   132	yellow = wheel spin, red = headshake, crosses = crashes. Light line = fast.
   133	
   134	
   135	TEST METHOD
   136	-----------
   137	1. Go on track. Stay STILL 2-3 s on flat ground at the start (sag).
   138	2. Do at least one jump, then 3-4 clean laps, no crash.
   139	3. Go back to the pits (or menu > Finish the test): the sheet shows for 20 s.
   140	4. Pick the _auto setup created (Garage > Current), ride again, repeat.
   141	5. Compare your tests in the analyzer (on your Desktop).
   142	Order followed by the plugin: sag -> bottom-outs -> rebound -> geometry ->
   143	mapping and gearing.
   144	
   145	
   146	FILES
   147	-----
   148	Documents\PiBoSo\MX Bikes\suspension_lab\
   149	  config.ini       sag targets, thresholds, menu key, options, language
   150	  reglages.ini     your CURRENT values and auto-tuning state, per bike
   151	  historique.csv   1 line per test (Excel)
   152	  rapports\        detailed report of each test
   153	  telemetrie\      data for the analyzer and the track map
   154	
   155	
   156	Roboto Mono font (SIL OFL 1.1), converted by the MXBMRP3 project (thomas4f, MIT).
   157	Licence: see LICENCE.txt (free sharing allowed, no modification or resale).
(exit 0)
