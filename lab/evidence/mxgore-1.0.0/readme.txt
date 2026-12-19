$ cat -n MXGore/README.txt
     1	MXGore 1.0.0 - first public release - rider gore for MX Bikes
     2	================================================
     3	
     4	Dismemberment, broken bones, blood, ragdoll limbs, puddles and an optional silly "Fun" mode.
     5	Everything is visual only: it never changes bike physics, grip, tyres, lap times or other riders.
     6	Only YOU see it - other players (even with this plugin) do not see your gore, and you do not see theirs.
     7	
     8	INSTALL (easy)
     9	  Extract the whole zip, close MX Bikes and double-click MXGore-Setup.exe. It finds your Steam game, copies the plugin and
    10	  sounds, and can also install the MXB Server Manager (host your own server) for you.
    11	
    12	INSTALL (by hand)
    13	  1. Close MX Bikes.
    14	  2. Copy the contents of the "plugins" folder from this zip into
    15	     <Steam>\steamapps\common\MX Bikes\plugins\
    16	     (the 'plugins' folder next to MXGore-Setup.exe; you should end up with plugins\MXGore_probe.dlo and plugins\mxgore_data\).
    17	  3. Start the game. Press F6 in game for the menu.
    18	UNINSTALL: delete plugins\MXGore_probe.dlo and plugins\mxgore_data.
    19	
    20	KEYS (all of them can be changed in the menu: Controls page - click a bind, press the new key)
    21	  F6  menu          F7  debug overlay          F10  test cut          Shift+F10  restore all          (gore on/off: unbound)
    22	
    23	MENU (F6) - now a Dear ImGui menu with Gore / Body parts / Sound / Tune / Fun / Debug pages. Settings save automatically to Documents\PiBoSo\MX Bikes\MXGore.ini
    24	  Body parts: per body group (fingers, hands, forearms, upper arms, lower legs, upper legs, head) how easy it
    25	           is to dismember, to break the bone, and to bleed (25%..400%)
    26	  Sound  : volume per sound group (bone crack, tear, splat, thud, grunt, scream, drip, spurt, gasp, gurgle,
    27	           groan, star) plus the longest each may play. Blood drips now also play near you when they land.
    28	  Gore   : master switch, intensity, what may come off, blood/sound toggles, test buttons
    29	  FUN    : confetti instead of blood, candy cane bones, cartoon sounds, stars, white flash
    30	  TUNE   : Gore / Blood / Motion / Sound / View sub-pages - dismember scale, torn skin, when parts
    31	           come back (respawn / timer / never), bleeding, drip rate and duration, drop and puddle size,
    32	           wounds, visor blood, flop amount and style, ground offset, per-sound maximum length,
    33	           first-person scale, fair play
    34	  DEBUG  : overlay switch, remove any single part, break a bone, fake crashes of 8/16/28 m/s
    35	
    36	FAIR PLAY (on by default)
    37	  Manual cuts (menu, F10, debug buttons) only work while the bike is nearly stopped or crashed, so
    38	  nobody can use them in a race to remove parts of the rider or bike from view. Automatic cuts only
    39	  happen in crashes, scaled by crash speed. The plugin changes how the rider is DRAWN, nothing else.
    40	
    41	WHAT IT DOES
    42	  - Crash speed decides what can break or come off (fingers, hands, forearms, arms, shins, legs, head).
    43	    The body side that is lower at impact is hit more often.
    44	  - Broken bones: the limb flops like a pendulum under gravity and the bike's/rider's own movement,
    45	    with the bone sticking out through the skin. Wrists ignore the animation and hang.
    46	  - Severed limbs become ragdolls that fall, lie on the ground and can be kicked by the bike's wheels.
    47	    Blood drips from stumps, lands on the ground, builds puddles and the wheels carry it out as tracks.
    48	  - Gashes and road rash appear on the whole body, including arms and hands, and show in first person too.
    49	  - Boots and helmet are hidden when their leg/head comes off.
    50	  - First person: cockpit arms/hands receive the same cuts/bends; the flop is shared with the third person model
    51	    (see known issues).
    52	
    53	SOUNDS (plugins\mxgore_data\sounds\<kind>\, fun\<kind>\ for the Fun set)
    54	  CC0 recordings from freesound.org - see CREDITS.txt.
    55	  ADD YOUR OWN: drag and drop a wav / mp3 / m4a / wma / flac file into the folder of the sound group it belongs to
    56	  (crack, tear, splat, thud, grunt, scream, drip, spurt, gasp, gurgle, groan, star). The game does not need a restart:
    57	  new files are picked up within a couple of seconds. Menu -> Sound has an 'Open the sounds folder' button, the file count
    58	  of every group, a volume slider and a max length for each group.
    59	
    60	KNOWN ISSUES / LIMITS
    61	  - First person dismemberment is still being verified; please report with MXGore_probe.log.
    62	  - Boots are recognised by learning during the first minute of riding.
    63	  - The plugin cannot change the camera (no API for that).
    64	  - Whole-body ragdoll after a crash is not implemented; only the limbs go limp.
    65	  - Written and tested with the Steam version of MX Bikes (64 bit, plugin interface 9).
    66	
    67	SUPPORT / LOG
    68	  Documents\PiBoSo\MX Bikes\MXGore_probe.log lists what the plugin saw. Attach it to bug reports.
    69	  Set debug=1 in MXGore.ini only if asked: it writes large capture files.
    70	
    71	CREDITS
    72	  Dear ImGui (MIT) https://github.com/ocornut/imgui - the menu. Sounds: CC0, see CREDITS.txt. Fonts: Inter (OFL).
    73	  The menu uses Segoe UI from Windows if present.
    74	
    75	LINKS
    76	  Discord: https://discord.gg/vu7sV8kNUc
    77	  GitHub (source, bug reports, updates): https://github.com/portylol/mxgore
    78	  Made by Aidyn
(exit 0)
