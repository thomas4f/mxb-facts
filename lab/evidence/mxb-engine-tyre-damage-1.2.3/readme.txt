$ unzip -p 1796039426-mxb-engine-tyre-damage-1.2.3-1.zip '*README_EN.txt'
﻿MXB Engine & Tyre Damage 1.2.3 - by cross6200
==============================================

A plugin for MX Bikes: your engine wears out and your tyres can go flat,
and the bike really loses power. Standalone: works with or without MXBMRP3,
with a widget and a menu in the MXBMRP3 style. English and French.

WHAT IT DOES
- Engine wear: high revs under load, bouncing off the rev limiter,
  overheating, over-revving (bad downshift) and fast crashes wear the engine.
  Riding hard, the engine reaches 80 % after about 8 min (Fragile),
  45 min (Normal) or 1.5 h (Strong); Very strong almost never breaks.
  50 %: less power. 80 %: less power and misfires. 100 %: engine blown.
- Flat tyres: very hard landings and fast crashes can puncture a tyre:
  less power, and the steering shakes and pulls.
- Brakes (new in 1.1): they heat up under long hard braking (less
  stopping power until they cool down) and wear out over a session.
  The widget has a brake heat gauge: green, orange, then red past the
  white mark, where the brakes start to fade.
- Controller rumble (new in 1.1): jolts on misfires, shaking with a flat
  tyre, a big hit when the engine blows. Off / Light / Strong.
- Sounds (new in 1.2): a bang when the engine blows, a hiss when a tyre
  goes flat, a squeal when the brakes overheat. Off / Quiet / Normal.
- Engine smoke (new in 1.2): from 80 % wear, smoke rises from the bottom of
  the screen, thicker as the engine wears out, black when it blows. Drawn
  on the screen (looks best in the on-bike view). Can be turned off.
- "Engine" widget: engine health bar, front and rear tyres, how to repair.
- Repair: in the pits (on by default) or with a key (Ctrl+F12).
- Realism (new in 1.1): repair time (instant, or 10/20/30 s standing
  still) and race mode (no repair key, no test keys: pits only).

THE MENU (Ctrl+F8, can be changed)
- Damage: on/off, repair in the pits, engine, tyre and brake strength
  (Fragile / Normal / Strong / Very strong; brakes can also be Off),
  crash damage (None / Light / Heavy).
- Controls: repair key, menu key, controller throttle (RT, LT, sticks),
  controller brake (LT rear + RB front, LT, RT, sticks, none), rumble,
  test keys (Ctrl+F9 blows the engine, Ctrl+F10/F11 flat front/rear).
- Display: widget on/off, size, background opacity, language.
- Click and drag the widget to put it anywhere on screen (menu open or
  not). With the menu open, drag its title bar to move the menu too.
- Mouse (left click = next, right click = previous) or arrow keys + Enter.
  Esc closes the menu.

INSTALL
1. Close MX Bikes and extract the zip.
2. Double-click INSTALL.bat (it finds your Steam MX Bikes folder).
Manual install: copy the content of the "plugins" folder into
"MX Bikes\plugins", and rename the game's "xinput64.dli" to "xinput64.dli.off".

UNINSTALL: UNINSTALL.bat (puts the game's controller plugin back).

GOOD TO KNOW
- Set "Controller brake" to the inputs you brake with. Default: LT rear +
  RB front (MX Bikes default). RB is a button: when the brakes are hot or
  worn, it is let through in quick pulses, so the front brake bites less.
- The power loss works with Xbox-type (XInput) controllers: the plugin
  replaces the game's xinput64.dli with mxb_engine_damage.dli, which works
  exactly like it, plus the damage. Your controller keeps its bindings.
  With a keyboard or another kind of controller, the damage and the widget
  work, but the throttle is not limited.
- Another mod that also replaces xinput64.dli cannot run at the same time.
- Online: it only affects your own bike, on your PC. It works on servers.
- Settings: Documents\PiBoSo\MX Bikes\mxb_engine_damage.ini
  Log: mxb_engine_damage.log (same folder). Send it with any bug report.

CREDITS
Widget and menu styled after MXBMRP3 by thomas4f (MIT licence).
Fonts: Roboto Mono (SIL OFL 1.1), Enter Sansman (freeware, Digital
Graphics Labs). Icons: Font Awesome (CC BY 4.0).
Sounds and smoke texture: original creations for this mod.
See plugins\mxb_engine_damage_data\THIRD_PARTY_LICENCES.txt

LICENCE: see LICENCE.txt (free to share unmodified; no modification).
(exit 0)
