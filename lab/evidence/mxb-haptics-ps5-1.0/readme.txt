$ cat "$D/README-for-players.txt"
==================================================================
 MX Bikes - DualSense Haptics   (v1.0)
==================================================================
MX Bikes sends no rumble to a controller - this companion app fixes
that for the PS5 DualSense. It reads the game's live telemetry and
turns it into real, physics-driven feedback, so you FEEL what the
bike is doing instead of just seeing it.

It does NOT modify the game. It runs alongside MX Bikes and only
writes one small telemetry-enable file (see SETUP).

------------------------------------------------------------------
 WHAT YOU'LL FEEL
------------------------------------------------------------------
  - Bumps & rear suspension : ground texture through the grips,
       rear-weighted so you feel the back tire over chop & braking bumps.
  - Jumps & landings        : the heavy motor slams on touchdown -
       the harder the landing, the bigger the hit.
  - Going airborne          : terrain cuts out the instant you leave
       the ground, leaving the engine spinning free. Blip the throttle
       in the air and you feel it rev; the landing snaps you back.
  - Engine & gearbox        : a pulsing engine that beats faster with
       revs and changes character through the gears.
  - Gearshifts              : a sharp clunk the instant you shift -
       works mid-air when you pre-load a gear for the landing.
  - Acceleration & braking  : a shove off the corner, weight on the brakes.
  - Tire grip on triggers   : L2 = front tire, R2 = rear. Firm while the
       tire grips, LIGHT the instant it lets go - so you feel the rear
       break loose on the gas and the front wash under braking.

------------------------------------------------------------------
 REQUIREMENTS
------------------------------------------------------------------
  - Windows PC
  - A PlayStation 5 DualSense controller + a USB cable (USB strongly
    recommended; Bluetooth rumble is unreliable)
  - MX Bikes

------------------------------------------------------------------
 INSTALL
------------------------------------------------------------------
  Unzip to a normal folder you can write to - Downloads, Desktop, or
  Documents\MX Bikes Haptics - NOT Program Files. The app creates its
  settings and profiles next to itself, so give it a folder of its own.
  There's nothing to install; it's a single program.

------------------------------------------------------------------
 SETUP (first time only - the app's "Setup & Status" tab has these too)
------------------------------------------------------------------
  1. Plug the DualSense in with a USB cable.
  2. Turn Steam Input OFF for MX Bikes:
        Steam -> right-click MX Bikes -> Properties -> Controller ->
        set "Disable Steam Input".
     Without this you'll feel nothing.
  3. Because Steam Input is now off, RE-BIND your controls in MX Bikes:
        MX Bikes -> Options -> Controls.
  4. Run mxb_dualsense.exe and, on the Setup tab, click
        "Set up telemetry"  (it finds MX Bikes for you and enables it).
     Then RESTART MX Bikes so the change takes effect.
        - If it can't find MX Bikes automatically, run it once from a
          terminal:   mxb_dualsense.exe --setup "C:\path\to\MX Bikes"
  5. Get on track, then press the green "Start" button (top-left). Ride.

  Tip: the "Test controller" button fires each effect once so you can
  confirm the pad is working before you hit the track.

------------------------------------------------------------------
 MAKE IT YOURS
------------------------------------------------------------------
  - The slider panel tunes every effect live - drag a slider while
    riding and you feel the change instantly, no restart.
  - Save your setup as a profile (Save button). Build one for MX, one
    for SMX, one for SX, and switch from the Profile dropdown - even
    mid-session. "MX" and "Realism" presets are included.
  - Profiles are small files in the "profiles" folder next to the exe.
    Share one with a friend - they drop it in and select it.

------------------------------------------------------------------
 TROUBLESHOOTING
------------------------------------------------------------------
  - "Controller NOT FOUND"  -> plug in by USB; make sure Steam Input
       is OFF for MX Bikes; try "Test controller".
  - "No telemetry"          -> click "Set up telemetry", RESTART MX
       Bikes, and be on track (not in a menu).
  - SmartScreen warning      -> "More info" -> "Run anyway" (see below).
  - Anything odd             -> mxb_log.txt is written next to the exe.

------------------------------------------------------------------
 NOTE ON ANTIVIRUS / SMARTSCREEN
------------------------------------------------------------------
This app is built with PyInstaller and isn't code-signed, so Windows
SmartScreen (and occasionally antivirus) may warn the first time. It's
a known false-positive pattern for unsigned PyInstaller apps, not
anything malicious. Choose "More info" -> "Run anyway", or add an
exclusion if your AV quarantines it.

------------------------------------------------------------------
 Not affiliated with PiBoSo or MX Bikes. Use at your own risk.
 Built by a rider who wanted to feel the dirt bike, not just see it.
==================================================================
(exit 0)
