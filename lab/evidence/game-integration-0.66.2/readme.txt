$ mkdir -p $W/x && unzip -q -o GameIntegration.zip -d $W/x && cat $W/x/README.txt
Game Integration v0.66.2 for MX Bikes
https://mxbsecure.com/game-integration

Fixes crashes, loads mods without a restart.

INSTALL
  1. In Steam, right-click MX Bikes, then Manage, then Browse local files.
  2. Put gi.dlo in the plugins folder.
  3. Start the game and press F8 for the menu. On the track, press Esc first.

  If you use the MXB App, you already have it and don't need this file. With
  both in the plugins folder, gi.dlo stays off and the app's copy runs.

SETTINGS
  The menu saves its settings in plugins\gi.ini. You can also add lines there:
    filter=0        show every server in the server browser
    nvthreadopt=0   leave the NVIDIA driver setting for MX Bikes alone
    servermsg=0     don't show announcements from the server you're on
  Lines for the crash fixes, to turn one off:
    mapguard=0, shockguard=0, bikelistguard=0, wakeguard=0, listboxguard=0,
    ptr64fix=0, riderinfoguard=0, mipmapguard=0, eventcfgguard=0,
    lookupguard=0, animguard=0, setupguard=0, pathguard=0, nanrecover=0

NVIDIA CARDS
  It turns on the driver's threaded optimization for MX Bikes only, from the
  next game start. nvthreadopt=0 leaves it alone.

WITH MXBFIX
  You can keep both. Every crash fix here stays on.

IF THE GAME STILL CRASHES
  The log and the crash report are in plugins\gi\. They stay on your PC.

REMOVE
  Delete gi.dlo, gi.ini and the gi folder from plugins.

gi.dlo is signed by Creste LLC.
(exit 0)
