$ unzip -p 1797400683-setuppilot-mx-8.4.zip README_EN.txt | cat -n
     1	SETUPPILOT MX 8.4 - MX Bikes plugin (by cross6200)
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
    13	- Guided session: the test stops by itself after 4 laps (adjustable)
    14	- Live alerts: bottom-out, headshake, rev limiter, wheelie (2 s banner)
    15	- Progress: score and lap time test after test (menu, report, analyzer)
    16	- Setup comparison and track map in the analyzer
    17	- Français / English (automatic, or config.ini: langue=fr / en)
    18	Separate mod: it does not touch MXB Engine & Tyre Damage or your controller.
    19	Works offline and on servers (it only reads your telemetry).
    20	
    21	
    22	INSTALLATION
    23	------------
    24	1. Close MX Bikes.
    25	2. Double-click "Installer_SetupPilot_MX.exe".
    26	   It finds MX Bikes by itself and installs everything. Nothing to copy.
    27	   If Windows shows "Windows protected your PC":
    28	   "More info" then "Run anyway".
    29	3. Run the same program again to update or uninstall.
    30	Manual install: copy suspension_lab.dlo and the suspension_lab_data folder
    31	into MX Bikes\plugins.
    32	
    33	
    34	ONE KEY: F2 = THE MENU
    35	----------------------
    36	F2 opens the SetupPilot MX menu (arrows or mouse, Esc or F2 to close):
    37	  TEST       Setup sheet (Show), Finish the test, Exact values
    38	  FEEL       Front, Rear, Bike, Track type
    39	  SESSION    Guided session (Yes/No), Laps per test (2 to 8), Live alerts
    40	  OPTIONS    Create _auto setups, Live panel, Sheet after each test,
    41	             Language, This menu's key (press the new key)
    42	Up/down arrows: line, left/right or Enter: change. With the mouse: click the
    43	line (on the < side to go back), right-click to go back.
    44	With Ctrl, Alt or Shift held, F2 is ignored (no conflict with other mods).
    45	Optional direct shortcuts (panel, new test, auto setups): config.ini,
    46	touche_panneau / touche_nouveau_test / touche_reglage_auto lines.
    47	
    48	
    49	THE SETUP SHEET (menu > Setup sheet)
    50	--------------------
    51	The lines of the Garage screen, with your CURRENT value and the NEW one:
    52	  SHOCK   High speed comp.   1-3/4 turns  ->  1-1/2 turns  (stiffer on jumps)
    53	In yellow: the only line to change for the next test. "=": don't touch.
    54	In game: clicks and turns -> SMALLER number = STIFFER.
    55	Gearing is set with the rear sprocket: fewer teeth = longer gearing.
    56	
    57	Suzuki RM-Z450 (calibrated bike): exact values, read straight from the Garage.
    58	Other bikes (universal mode): the sheet shows the change only
    59	(e.g. "-2 clicks", "+3 steps"). You can enter your values on track:
    60	menu (F2) > Exact values, up/down arrows to pick the line, left/right to change
    61	the value. Careful: on keyboard the arrows also move the bike. Stop first.
    62	
    63	
    64	AUTO SETUP (all bikes)
    65	----------------------
    66	- After each test, the plugin CREATES a ready setup with the advised change:
    67	  450_auto1, then 450_auto2... (your original setup is never modified).
    68	  In the pits: Garage > Current > pick 450_auto1, and ride.
    69	- Your setup must be saved in the Garage (Save as): the plugin starts from
    70	  that file. It always uses the folder of the bike you are riding.
    71	- Only the yellow line is changed. "To adjust" lines (preload after a spring,
    72	  mapping) are left for you to do by hand.
    73	- Springs: 3 steps max per test on uncalibrated bikes.
    74	- To turn it off: menu > Create _auto setups: No. The choice is
    75	  saved. When off, the sheet still gives the advice but no file is created.
    76	- Online: try an _auto setup offline first.
    77	
    78	
    79	AUTO-TUNING: THE PLUGIN COMPARES BY ITSELF
    80	------------------------------------------
    81	1st test: your setup becomes the REFERENCE and 450_auto1 is created.
    82	Test on 450_auto1: the plugin compares it with the reference (suspension
    83	score, + 2 points per second gained on the best lap):
    84	  BETTER or SAME: 450_auto1 becomes the reference, 450_auto2 starts from it.
    85	  WORSE         : back to the reference; the next try starts from it and
    86	                  changes ANOTHER line (the one that failed is blocked).
    87	The verdict is shown on the sheet (green or orange line) and in the report.
    88	When there is nothing left to try: "Nothing left to try: xxx is your best
    89	setup". You pick another setup by hand? It becomes the new reference.
    90	Compare on the same track, with at least 2-3 timed laps.
    91	
    92	
    93	EXACT VALUES (OPTIONAL, for the curious)
    94	----------------------------------------
    95	You have NOTHING to enter: without values, the plugin gives the changes in
    96	clicks / steps and still creates the _auto setups. That is the normal mode.
    97	To see exact numbers ("48 -> 51 N/mm") on bikes other than the RM-Z450:
    98	on track, menu (F2) > Exact values, and enter the values you see in the Garage
    99	(up/down: line, left/right: value). The plugin links each value to the step
   100	read in the Garage file: it LEARNS the bike.
   101	  once : values deduced for your other setups (estimated step)
   102	  twice with a different step (e.g. after an _auto setup): exact values
   103	Then: exact "current -> new" and _auto setups with the right values.
   104	The message at the top of the sheet shows how many lines are known.
   105	
   106	
   107	RIDER FEEL (F2 menu)
   108	---------------------
   109	On track, stop and open the menu (F2), FEEL section:
   110	  Front (fork)  : too harsh / good / too soft
   111	  Rear (shock)  : too harsh / good / too soft
   112	  Bike          : stable / headshake / won't turn
   113	  Track         : standard / sand / ruts / supercross / hardpack
   114	Up/down arrows: question, left/right: answer. Answers are used at the end of
   115	the test: "too harsh" removes the advice that would stiffen it and proposes
   116	to soften it, etc. If the bike BOTTOMS OUT, the telemetry still wins.
   117	The TRACK profile is saved per circuit and adapts the targets:
   118	  sand: more rear sag, the bike must use its travel
   119	  ruts: front a bit lower to get into the ruts
   120	  supercross: bike higher and firmer
   121	  hardpack: softer, full travel is not needed
   122	Auto-tuning keeps one reference per bike AND per track.
   123	
   124	
   125	SETUP COMPARISON (analyzer, section 3)
   126	--------------------------------------
   127	Drop 2 .stp or .stt Garage files: every line side by side, differences
   128	coloured. Add reglages.ini (suspension_lab folder) to get exact values for
   129	the bikes the plugin has learned.
   130	
   131	
   132	TRACK MAP (analyzer)
   133	--------------------
   134	Section 4 of the analyzer: drop a file from the telemetrie\ folder (tests
   135	made with 8.0 or later). Blue dots = front bottom-out, orange = rear,
   136	yellow = wheel spin, red = headshake, crosses = crashes. Light line = fast.
   137	
   138	
   139	GUIDED SESSION AND ALERTS (new in 8.4)
   140	--------------------------------------
   141	Guided session (on by default): the panel shows "lap 2/4". After the chosen
   142	number of laps the test ends by itself and a green banner says
   143	"TEST DONE: go back to the pits and pick 450_auto3". Nothing you do after
   144	that is recorded, so you can ride back calmly. On a track with no laps, the
   145	test stops after 4 min of riding.
   146	On the first test, a yellow banner reminds you to stop 3 s on flat ground to
   147	measure the sag.
   148	Live alerts: a 2 s banner when the fork or shock bottoms out, when the bike
   149	shakes its head, when you hit the rev limiter or when you wheelie. Turn them
   150	off in the menu (SESSION > Live alerts).
   151	Progress: the menu, the sheet and the report show "score 62 -> 81 (+19),
   152	lap 1:53.4 -> 1:51.5, in 5 tries". The analyzer draws the curve (section 1,
   153	pick the bike and the track): green dot = kept, orange cross = worse.
   154	
   155	
   156	TEST METHOD
   157	-----------
   158	1. Go on track. Stay STILL 2-3 s on flat ground at the start (sag).
   159	2. Do at least one jump, then your clean laps, no crash.
   160	3. The test ends by itself (guided session), or go back to the pits
   161	   (or menu > Finish the test): the sheet shows for 20 s.
   162	4. Pick the _auto setup created (Garage > Current), ride again, repeat.
   163	5. Compare your tests in the analyzer (on your Desktop).
   164	Order followed by the plugin: sag -> bottom-outs -> rebound -> geometry ->
   165	mapping and gearing.
   166	
   167	
   168	FILES
   169	-----
   170	Documents\PiBoSo\MX Bikes\suspension_lab\
   171	  config.ini       sag targets, thresholds, menu key, options, language
   172	  reglages.ini     your CURRENT values and auto-tuning state, per bike
   173	  historique.csv   1 line per test (Excel)
   174	  rapports\        detailed report of each test
   175	  telemetrie\      data for the analyzer and the track map
   176	
   177	
   178	Roboto Mono font (SIL OFL 1.1), converted by the MXBMRP3 project (thomas4f, MIT).
   179	Licence: see LICENCE.txt (free sharing allowed, no modification or resale).
(exit 0)
