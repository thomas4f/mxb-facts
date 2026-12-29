$ cat $W/x/README.txt
Spectra alpha 0.3.3 for MX Bikes (beta21g)
==========================================

Install
-------
1. Close MX Bikes.
2. Unzip this folder anywhere and run spectra-setup.exe.
3. It finds MX Bikes through Steam (or asks for the folder) and asks for each
   module. Spectra core is always installed.
4. Start the game and press F11 for the Spectra menu.

Installing over 0.3.1 or 0.3.2 is fine. Your settings files (spectra.ini, weather.ini,
tellus.ini, rtx.ini, animate.ini) are kept, with one change: Tellus was on in
0.3.1, so the first time you start the game after the update it switches
itself off. The same happens when 0.3.1 updates itself. If you want it, turn
it on again in F11, Game tab, Tellus. From then on it stays on, also after
reinstalling or a later update.

What is on and off out of the box
---------------------------------
Spectra core 0.3.3   on. Default preset: Quality (Performance is faster, Ultra slower).
Weather 0.4.0        on.
Tellus 0.2.3         installed but OFF. Turn it on in F11, Game tab, Tellus,
                     "Bars hold at walking pace". It only works offline
                     (Testing, offline races). On a server it switches itself
                     off.
Ray tracing 0.2.1    installed if you tick it, OFF. Turn it on in F11,
                     Graphics tab, Ray tracing. Needs a card with DirectX
                     ray tracing (DXR 1.1); on other cards it stays off.
Animate 0.65.0       on if you tick it.

New in 0.3.3
------------
- Brown stadium dirt keeps its own colour. In 0.3.2 it could turn green.
- Rider gear detail is off for everyone. It could put a dotted fabric pattern
  on a bike's plastics and pads.
- Foliage sway no longer moves the ground. Grass and bushes built into the track
  stay still; trees still sway.
- Auto brightness holds steadier on the bike and on the ground close to you.

New in 0.3.2
------------
- Tellus ships OFF. In 0.3.1 it was on, and the bike steered differently at
  walking pace. With Tellus off the bike rides exactly like stock.
- Hold fps (F11, next to Quality) no longer switches Ray tracing off. Before,
  with Hold on, Quality and Ultra dropped under the fps target and Hold turned
  Ray tracing off. Now it lowers other settings and leaves Ray tracing as you
  set it.
- Picking a preset (Quality buttons, Look, World, a saved preset or a share
  code) now resets what Hold had lowered, so the preset you pick is what you
  get.
- Presets apply live in both directions: Performance, Quality and Ultra can be
  switched in the menu while riding, with no game restart.

Keys
----
F11        Spectra menu. Ctrl+Shift+M opens it too.
Shift+F11  compare with stock.
F7         Spectra on and off while you ride.

Turn it off
-----------
Everything: press F7 in game (Spectra off until you press it again).
One module: switch it off in F11 (Tellus: Game tab; Ray tracing: Graphics
tab), or rename its .dlo in MX Bikes\plugins (tellus.dlo, rtx.dlo,
animate.dlo) to .dlo.off.
Updates: add this to MX Bikes\plugins\spectra_modules.ini
    [update]
    auto=0

Remove it
---------
Close the game and delete from MX Bikes\plugins: spectra.dlo, spectra.ini,
spectra.log, spectra_menu.dlo, the spectra_menu folder, weather.ini,
tellus.dlo, tellus.ini, tellus.log, spectra-setup.exe, spectra_modules.ini,
spectra_update.log, and if you installed them animate.dlo, animate.ini,
rtx.dlo, rtx.ini, rtx.log.

Servers
-------
Spectra and Ray tracing only change how the game is drawn on your PC. They
send nothing to the server except a small hello that servers without
Spectra ignore, and they don't touch bike files, setups or physics.
Tellus does change how the bike rides, so on a server it switches itself
off unless the server says otherwise (no server does yet).

Tested with 0.3.2, 5 minutes on track each, as installed and with
everything on (Ray tracing on, Tellus on in its ini):
- a stock MX Bikes beta21g dedicated server: joined, rode, no kick.
- our own mxbserver test server: joined, rode, no kick.
If a league asks you not to run plugins, press F7 or remove it.

Known issues
------------
- With Tellus on, short steering inputs at walking pace turn the bike less
  than stock. With it off (the default) the bike rides exactly like stock.
- Quality runs slower than in 0.3.1: about 250 fps against 337 on an RTX 5070
  at 2554x1411. Performance is the faster preset (357 fps there).
- Coloured squares on textures after switching presets were reported on
  0.3.1. They never showed up here (Hawkstone, Performance/Quality/Ultra
  back and forth, Daylight, Ray tracing on and off). If you see them, send
  a screenshot and spectra.log.
- Ray tracing (off by default) can stutter while riding. On an RTX 5070 at
  2554x1411 its frame cost swings between 1 and 12 ms as the view changes,
  and in one of four test rides the 1% low dropped to 24 fps with 65 ms
  hitches. Needs a DXR 1.1 card. Hold lowers its rays and other settings
  when fps drops under the target, but leaves it switched on.

Feedback
--------
Send spectra.log, spectra_update.log (and tellus.log / rtx.log if it is about
those) from MX Bikes\plugins with your GPU and resolution.
(exit 0)
