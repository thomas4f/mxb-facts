$ cat -n MXB_Vitals_v1.0/README.txt
     1	MXB VITALS - v1.0
     2	=================
     3	Gives your rider a body. Heart rate, arm pump, stamina and impact follow how hard
     4	you ride, on screen, in sound and in your controller.
     5	
     6	It is cosmetic. It never changes how the bike rides, so it gives no advantage and
     7	costs you nothing in a race.
     8	
     9	FLASHING LIGHT WARNING
    10	A hard suspension hit flashes the screen white for a moment. If you are sensitive to
    11	flashing light, set hit_flash=0 in mxb_vitals.ini before you ride. The flash is
    12	limited to one every 0.6 seconds and never goes fully white.
    13	
    14	INSTALL
    15	Copy mxb_vitals.dlo into the "plugins" folder inside the MX Bikes install folder.
    16	To remove it, delete that file.
    17	
    18	THE DISPLAY
    19	  Heart rate   A number beside a beating heart. About 130 on the gate, 160 to 180 at
    20	               race pace, and a spike after a crash.
    21	  ARM PUMP     Green, then amber, then red. Braking bumps, hard braking and hanging on
    22	               under power build it. Air time and smooth ground ease it.
    23	  STAMINA      Drains through a moto and comes back slowly when you stop. As it
    24	               drops, your heart runs higher, you recover more slowly and arm pump
    25	               builds faster.
    26	  IMPACT       How hard your suspension was just hit, held for a moment so you can
    27	               read it after a landing. Green is safe. Amber is where the game starts
    28	               to throw riders off. Red is where it happens more often than not. The
    29	               number beside it is the G force on the bike.
    30	  LAST RIDE    When you stop after a ride of a minute or more: ride time, average and
    31	               peak heart rate, peak arm pump, peak G, hard hits and crashes.
    32	
    33	To move the display, hold the right mouse button on it, drag, and let go.
    34	
    35	WHAT YOU FEEL AND HEAR
    36	  Heartbeat        Comes forward as your heart rate climbs and after a crash.
    37	  Hard hits        The screen flashes white and the controller kicks. Ride smooth and
    38	                   you rarely see it. Tired and pumped up, hits register sooner.
    39	  Crashes          The screen goes dark and hazy, your ears ring and the controller
    40	                   shakes in time with your heartbeat. All of it is stronger and
    41	                   longer the faster you were going.
    42	  Arm pump         Above 80% the controller has a faint steady tremor.
    43	  Goggle fog       Breathing hard and barely moving, the edges of your view fog.
    44	  Racing           Your heart rate jumps as you launch off the gate, and climbs when
    45	                   another rider is right with you.
    46	  Fresh start      Heart rate, arm pump and stamina reset when you go back to the
    47	                   garage and when the session changes, such as practice to race.
    48	
    49	SETTINGS
    50	The first time you go on track the plugin creates mxb_vitals.ini in
    51	Documents\PiBoSo\MX Bikes. Open it in Notepad. Every setting is explained in the file.
    52	Leave the track and go back on to load your changes.
    53	
    54	  volume           overall loudness of the rider sounds, 0 to 1
    55	  heart            heartbeat level, 0 to 2. 0 turns it off
    56	  breath           breathing sounds, 0 to 2. Off by default. Try 1.0 to hear them
    57	  display          0 hides the display
    58	  size             size of the display
    59	  fog              goggle fog on or off
    60	  crash_dim        darkness after a crash on or off
    61	  crash_haze       haze after a crash on or off
    62	  hit_flash        white flash on hard hits on or off
    63	  hit_threshold    how hard a hit must be to flash. Lower flashes more often
    64	  impact_limit     the hit that fills the IMPACT meter
    65	  rumble           controller rumble on or off
    66	  rumble_strength  0 to 1
    67	  summary          LAST RIDE card on or off
    68	  battle           heart rate reacting to nearby riders on or off
    69	  fitness          1 is normal. 1.5 tires more slowly. 0.7 tires sooner
    70	
    71	GOOD TO KNOW
    72	  - IMPACT is a guide, not an exact limit. The game does not tell plugins when it is
    73	    about to throw the rider off. On servers with that feature turned off the meter
    74	    still shows how hard you landed.
    75	  - Rumble needs a controller Windows sees as an Xbox-style pad. A PlayStation pad
    76	    works through Steam Input. Another rumble mod may fight with it.
    77	  - Tested on one PC, with one controller, alongside a small number of other HUD
    78	    plugins. If it clashes with another plugin, drag the display clear or turn parts
    79	    off in the settings file.
    80	  - The plugin is not code signed, so an antivirus tool may ask about it. The full
    81	    source code is in the "source" folder.
    82	
    83	IF SOMETHING IS WRONG
    84	  Nothing drawn on screen   Set flip=1 in mxb_vitals.ini.
    85	  No sound                  The last line of mxb_vitals_log.txt, in the same folder as
    86	                            the settings file, says whether the sound device opened.
    87	  No rumble                 The ride summary in that log says how many controllers
    88	                            answered.
    89	  The game stutters when the LAST RIDE card appears    Set summary=0.
    90	
    91	Developed by UNWILLN | Logan Downing
    92	Built with AI assistance.
(exit 0)
