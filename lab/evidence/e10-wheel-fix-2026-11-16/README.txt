$ unzip -p 1794841769-e10-bikes-wheel-fix.zip 'E10_Bikes_Wheel_Fix/README.txt' | cat -n
     1	E10 Factory Bikes Pack Wheel Fix
     2	
     3	If you are using the "E10 Factory Bike Pack" in MX Bikes, you may have
     4	noticed that the wheels on these bikes stopped appearing after recent
     5	game updates. While the bikes still handle and perform correctly (the
     6	physics are intact), the wheel graphics are missing. This tool is
     7	designed to fix that issue instantly.
     8	
     9	--- THE PROBLEM ---
    10	The E10 Factory Bike Pack utilizes a custom tyre set (Factory_tyre) for
    11	its physics. Previously, when those bikes lacked specific wheel models,
    12	the game would automatically "borrow" the stock wheels from the p_mx set.
    13	Recent updates removed this automatic fallback feature, causing the wheels
    14	to disappear entirely.
    15	
    16	--- HOW THIS FIX WORKS ---
    17	This tool does not modify your original game files or the bike files
    18	themselves. Instead, it identifies the stock wheel graphics within your
    19	own game installation (from your tyres.pkz file) and copies them into
    20	the mod folder: mods\tyres\Factory_tyre\.
    21	
    22	By placing these files there, the game merges them with the E10 pack's
    23	physics data. The result? Your bikes get their wheels back while keeping
    24	the original physics of the E10 Factory Bike Pack.
    25	
    26	--- INSTALLATION ---
    27	1. Run MX Bikes at least once to ensure the necessary folders are created.
    28	2. Double-click "Run_Install.bat".
    29	3. Follow the on-screen prompts (the script will try to find your game
    30	automatically, but you can manually paste the path if needed).
    31	4. Launch the game — your E10 bikes should now have wheels!
    32	
    33	--- UNINSTALLATION ---
    34	To revert the changes, simply run "Run_Uninstall.bat" or manually
    35	delete the "Factory_tyre" folder inside your mods\tyres\ directory.
    36	
    37	--- CREDITS ---
    38	Bike Pack Creator: Jmehrtz
    39	Link: https://mxb-mods.com/eleven10-mods-factory-bike-open-test/
    40	
    41	Fix and Installer by blipieck1
(exit 0)
