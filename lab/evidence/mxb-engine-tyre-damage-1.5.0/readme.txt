$ unzip -p 1796403116-mxb-engine-tyre-damage-1.5.0.zip '*README_EN.txt'
﻿MXB Engine & Tyre Damage 1.5.0 - by cross6200
==============================================

A plugin for MX Bikes: your engine wears out, your tyres can go flat, your
brakes and clutch heat up, and the bike really loses power. Standalone:
works with or without MXBMRP3, with a widget and a menu in the MXBMRP3
style. English, French, Spanish, Italian, German and Portuguese.

GETTING STARTED
Ctrl+F8 opens the menu. Pick a preset in the DAMAGE tab:
- Arcade: almost nothing breaks, to try it out.
- Simulation: the default settings.
- Hardcore: everything is fragile, heavy crash damage, repairs in the
  pits only (30 s stopped).
You can then change each setting one by one.

NEW IN 1.5
- Tyre wear: each tyre wears as you ride, and much more when it slides
  (rear wheelspin, wheel locked under braking). The widget shows what is
  left with a gauge, like the engine. A worn tyre grips less (less drive
  at the rear, less braking at the front) and goes flat more easily.
  Flats on very hard landings can still happen, even on new tyres.
  On Fragile: about 50 % wear in 10 min (rear), 1 h on Normal.
- Chain: it wears with riding hours, faster at full throttle and with
  wheelspin. Life: 1 h (Fragile), 5 h (Normal), 10 h (Strong), 20 h
  (Very strong), or off ("Chain strength" setting). At 80 % it is
  stretched and jumps now and then (short cut), at 100 % it snaps: no
  more drive. It shows in the widget from 50 %.
- Workshop: worn tyres can be replaced, new "Chain kit" (120 credits).
  Ctrl+F12 also replaces tyres from 30 % wear and the chain from 50 %.
- Test keys: Ctrl+F6 wears the tyres by 40 %, Ctrl+F7 the chain by 40 %.

NEW IN 1.4.2
- Brakes and clutch much more fragile on "Fragile": about 50 % wear
  after 10 minutes of normal riding (like the engine).

NEW IN 1.4.1: REPAIR WITHOUT GOING BACK TO THE PITS
- The "Repair" setting (DAMAGE tab) has 3 choices:
    Key + pits (default): Ctrl+F12 or going through the pits
    Quick key: Ctrl+F12 only, the pits no longer repair
    In the pits: only by going through the pits
  (Race mode always forces "In the pits".)
- With the economy on, Ctrl+F12 (and the "Repair all" menu button) buys
  and fits every part you need in one go, without going to the pits:
  flat tyres, engine (piston from 20 % wear or when the service is due,
  engine rebuild if blown), clutch and brakes from 30 %. If credits run
  short, the most important parts come first. On "In the pits", they are
  ordered and fitted the next time you go through the pits.

NEW IN 1.4: THE WORKSHOP
- Turn on "Economy (paid parts)" in the DAMAGE tab: repairs are no longer
  free. You earn credits by riding (+10 per km, +20 per valid lap, +100
  at the end of a race) and buy parts in the WORKSHOP tab of the menu:
    Front / rear tyre ............ 60 credits
    Brake pads ................... 80
    Clutch kit .................. 150
    Piston + rings .............. 250  (worn engine or service due)
    Engine rebuild .............. 800  (needed if the engine is blown)
  You start with 500 credits. Each part only fixes its own part of the bike.
- The part is fitted right away (or with the bike stopped for the repair
  time). In race mode, it is ordered and fitted the next time you go
  through the pits.
- With the economy on, the pits no longer repair for free: they only fit
  the parts you ordered.
- Clutch: every slip wears it a little, even cold.

NEW IN 1.3
- Wear kept for each bike: when you quit the game, your bike's wear is
  saved and you get it back next session. Every bike has its own, with
  its own riding-hours counter. With "Repair" on "Key + pits" or
  "In the pits", the bike is repaired every time you leave the pits: pick
  "Quick key" to keep the wear from one session to the next.
- Engine service: after 10 h of riding (4-stroke) or 5 h (2-stroke)
  without a repair, "ENGINE SERVICE DUE" shows up and the engine wears
  1.5 times faster until the next repair.
- Clutch: it heats up when you slip it (starts, corner exits) and wears
  when it gets too hot. A worn clutch slips: part of the throttle no
  longer gets through. Its gauge shows in the widget as soon as you use it.
- 2-stroke or 4-stroke engine: guessed from the bike (can be changed in
  the menu). A 2-stroke hates over-revving and the limiter, a 4-stroke
  hates overheating.
- The engine dies gradually: power drops progressively from 50 % wear,
  and misfires get more and more frequent as it gets close to blowing.
- Warnings before failure: a beep and a flashing red frame at 90 % and
  95 % engine wear, or when the brakes or clutch get too hot. Can be
  turned off.
- Summary: a menu tab shows your run (time, distance, wear, hard landings,
  time on the limiter, over-revs...) and the bike (type, hours, service).
  At the end of a race, the race summary shows on screen for 20 s.
- Controller check: the SUMMARY tab tells you if the virtual controller
  (power loss, brakes) is detected.
- 6 languages, picked automatically from Windows (can be changed).

WHAT ELSE IT DOES
- Engine wear: high revs under load, rev limiter, overheating, over-revs
  (bad downshift) and fast crashes.
- Flat tyres: very hard landings and fast crashes: less power, the
  steering shakes and pulls.
- Brakes: they heat up under long hard braking and wear out over time.
- Controller rumble, sounds, engine smoke from 80 % wear.
- Repair with a key (Ctrl+F12) and/or in the pits, your choice.
- Race mode: repairs in the pits only.

THE MENU (Ctrl+F8, can be changed)
- 4 tabs: DAMAGE, SETTINGS, WORKSHOP, SUMMARY. Tab key or click to switch tabs.
- Mouse (left click = next, right click = previous) or arrows + Enter.
- Click and drag the widget anywhere on screen. Esc closes the menu.
- Test keys: Ctrl+F9 blows the engine, Ctrl+F10/F11 flats the front/rear,
  Ctrl+F6 wears the tyres, Ctrl+F7 wears the chain.

INSTALLATION
1. Close MX Bikes and extract the zip.
2. Double-click INSTALL.bat (it finds your MX Bikes folder by itself).
Updating: just run INSTALL.bat from the new version, your settings are kept.
By hand: copy the content of the "plugins" folder into "MX Bikes\plugins",
and rename the game's "xinput64.dli" to "xinput64.dli.off".

UNINSTALL: UNINSTALL.bat (puts the game's original controller back).

GOOD TO KNOW
- Set "Controller brake" to the controls you brake with. Default: LT rear
  + RB front (the MX Bikes default).
- Power loss works with Xbox-type (XInput) controllers: the plugin swaps
  the game's xinput64.dli for mxb_engine_damage.dli, which works exactly
  the same, plus the damage. With a keyboard or another controller, the
  damage, widget and summary work, but the throttle is not limited.
- Another mod that also replaces xinput64.dli cannot run at the same time.
- Online: it only affects your bike, on your PC. It works on servers.
- Files (Documents\PiBoSo\MX Bikes): mxb_engine_damage.ini (settings),
  mxb_engine_damage_motos.ini (wear and hours of each bike,
  workshop credits),
  mxb_engine_damage.log (log, attach it to bug reports).

CREDITS
Widget and menu in the style of MXBMRP3 by thomas4f (MIT licence).
Fonts: Roboto Mono (SIL OFL 1.1), Enter Sansman (freeware, Digital
Graphics Labs). Icons: Font Awesome (CC BY 4.0).
Sounds and smoke texture: original creations for this mod.
See plugins\mxb_engine_damage_data\THIRD_PARTY_LICENCES.txt

LICENCE: see LICENCE.txt (free to share, no modifications).
(exit 0)
