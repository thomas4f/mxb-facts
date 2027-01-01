$ cat $W/p/README.txt
# MXB Replay

A keyframed cinematic camera for MX Bikes replays. Scrub to a moment, fly the camera where
you want it, press a key. Do that a few times and the camera flies a smooth path between
them — splined position, eased angles, hard cuts between shots, and optional aiming that
keeps a rider framed while the camera moves.

MX Bikes only, 64-bit, Windows.

---

## Install

Unzip somewhere you will keep it — `Documents\MXB Replay` is fine. Keep
`frostreplay.exe`, `frostreplay.dll` and `frostreplay.fnt` together in the same folder.

**Recommended — as a game plugin:**

```
frostreplay.exe --install
```

That copies the mod and its font into the `plugins` folder next to `mxbikes.exe`, which it
finds through Steam. If it can't, give it the folder:
`frostreplay.exe --install "D:\Games\MX Bikes"`. Start MX Bikes normally; you
do not need to run anything else, ever again. This is the mode where **aiming at a rider**
and the **lap axis** work, because both are built on rider positions that only the plugin
callbacks provide.

To remove it: `frostreplay.exe --uninstall` (same optional folder). Close the game first — it holds the file open.

**Alternative — inject:** run `frostreplay.exe` with no arguments before or after starting
MX Bikes. It waits for the game, loads the mod, then shows the log. Paths fly exactly the
same; there is simply no rider data, so aiming and the lap axis have nothing to follow.

---

## The panel

Load a replay and press **F8**.

```
 REPLAY CAM   slot 1                              ARMED
 ┌──────────────────────────────────────────────────────┐
 │      ▏     ▎          ▏    ┃         ▎      ▏        │
 └──────────────────────────────────────────────────────┘
                                                cut → #34
 1:12.4/3:40.0  9k 3s  centri·drone·clock    
```

* The **strip** is the whole replay. Each tick is a key, coloured by what it does: blue
  splines through, amber settles on it, orange cuts from it. A green pip above a tick means
  that key is aimed at a rider. The bright line is where the replay clock is now.
* The **bar along the bottom** of the strip is the stretch your path actually covers. Bright
  when the path is armed, dim when it is not.
* The **shading** behind the ticks alternates per shot, so cuts read as sections rather than
  as ticks that happen to be a different colour.
* The **stripe down the left edge** of the panel is the state: green armed, amber waiting
  for a replay, grey idle, red unavailable. It is the fastest read on the panel.
* The **caption** is clock, key and shot count, then the three settings that change how the
  path flies.
* One **hint** appears on the right when something is standing between you and a working
  path — never more than one at a time.

Press **H** for the key bindings. **F10** cycles the panel size. **Esc** or **F8** closes.

---

## Making a path

1. Load a replay and press **F8**.
2. Scrub to a moment with the game's own transport, and fly the free camera where you want
   the shot to start.
3. **K** sets a key there.
4. Scrub forward, move the camera, **K** again. Two keys is a path.
5. **P** arms it. Rewind and play — the camera flies your path.

The keys are hit at their own times, always. Changing the curve style changes the *shape*
between them, never when the camera arrives, so an edit cannot silently slide a shot off the
moment you cut it for.

### Per-key edits

Scrub onto a key (**,** and **.** jump to the previous and next one) and:

| Key | Does |
|-----|------|
| `E` | Cycles the ease: **smooth** → **hold** (settle on it) → **cut** (a shot boundary) |
| `T` | Cycles what the key aims at: nothing → the nearest rider → up through the race numbers |
| `[` `]` | Nudges the key one replay sample (30 ms) earlier or later |
| `X` | Deletes it |

A **cut** parks the camera on that key until the next one, then jumps hard. That is how you
get two shots out of one path rather than one long drift.

### Whole-path settings

| Key | Does |
|-----|------|
| `R` | Rig: **locked** → **handheld** → **drone** → **crane**. Adds motion off the replay clock, so re-recording the same clip gives the same shake |
| `Ctrl+R` | Respaces every key by distance, so the camera moves at an even speed instead of racing the short legs |
| `V` | Draws the path in the world, with a marker on every key |
| `U` | Undo — 24 deep, and every edit pushes, including `clear` |
| `C` | Clears the path (undo puts it back) |

Curve style, the axis and auto-fov are unbound by default; bind them in the config if you
want them on a key.

### Slots

**1**–**9** picks a slot, **S** saves, **L** loads. Files land in
`Documents\PiBoSo\MX Bikes\FrostReplay\slotN.fcam` — plain text, so they can be shared.
Paths saved by the older FrostMod build still load from where they were.

---

## Aiming, and the lap axis

Both need the mod **installed as a plugin** — they are built on rider positions the plugin
callbacks provide, and injecting gives you none.

**Aiming** (`T`) keeps a rider framed while the camera flies. The mod does not assume which
way the game's camera angles count; it measures it from the game's own view matrix over a
few frames while you swing the camera around. Until it has, the panel says the aim is
uncalibrated — swing the camera round once and it settles.

**The lap axis** keys a path to a rider's lap fraction rather than to the replay clock, so
the same path plays on any lap, for any rider, in any replay of that track. Aim at least one
key at a rider first: that is the rider the path follows.

---

## When it says UNAVAILABLE

MX Bikes moves its internals every build. This mod finds everything it needs by scanning for
instruction patterns at startup and **refuses to run rather than guess** when one of them
does not check out — a wrong guess would write floats into whatever happens to be there.

The caption says which check failed, and `frostreplay.log` (next to the exe) has the detail.
After a game update, that is the expected state until the mod is updated too.

---

## Recording

The mod's own hide key (`F7` by default) hides everything it draws, so a clip has nothing of
this on it. The same key brings it back — it is never a mode you can get stuck in.

Arm the path, hide the overlay, rewind, play, record.
(exit 0)
