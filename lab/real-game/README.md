# Real game: running plugins in the game itself

Every analysis runs each game plugin (`.dlo`) here first: in the public demo of MX Bikes or GP Bikes, offline, clicked through to a track and ridden. Cloud sessions run it under Wine (`run.sh`); the "Analyse a tool" workflow runs it on a throwaway Windows machine (`windows/run.ps1`, "On Windows" below). The fake game in [`../plugin-test-host/`](../plugin-test-host/README.md) stays for what the real game can't do on cue (a crash at a given frame, the bystander plugin's checks) and for apps.

## What it is

- `games.json` lists each game's demos, newest first: each one's version, name, download URL and SHA-256, with the game's exe and the menu steps that reach a track (a demo whose buttons moved has `steps` of its own). `games.py` reads it ("Which demo" below). The demos are PiBoSo's public downloads; nothing of the game goes into this repository. The run downloads the installer once into `cache/` (which git ignores), checks it against its SHA-256 and unpacks it with 7-Zip (the installers are self-extracting zips). We only run the game: its data files (`.pkz`) are never unpacked and nothing of it is decompiled.
- `run.sh` makes a fresh run folder (the game's small files copied, its `.pkz` files linked from the cache, the plugins under test in its `plugins` folder, a fresh copy of the test host's Wine prefix) and runs the game inside `unshare -n` (no network at all), on a virtual 1280x720 screen (Xvfb), traced with `strace -f` and `WINEDEBUG=+loaddll`.
- It clicks through the menus as `games.json` lists them (Demo, a wait for the main menu to settle, Testing, Start, To Track; MX Bikes beta21f misses a Testing click made while its main menu is still drawing). Each step waits for the screen to settle (or for a button's colour, `until`), and clicks again when the screen didn't change, three tries at most. On the track it holds the throttle for `--ride` seconds and presses each `--key` at its second, with a screenshot after each.
- Environment: the test host's (Wine 11.23, pinned; Wine 9.0 before 1 Dec 2026, Mesa llvmpipe software OpenGL, Xvfb), which `../plugin-test-host/setup.sh` installs; `run.sh` runs it when the prefix is missing and adds `xdotool` and ImageMagick.

## Which demo

A run takes the newest demo of its game, the first one `games.json` lists, so a new demo is used from the day it is added. Two things can choose an older one:

- **A pin in the registry.** A tool whose readme, page or code says it needs an older version has `"game_version": {"mxbikes": {"version": "beta21e", "why": "<what it shows>"}}` in its entry in `registry/tools.json` (one per game). Pin only on what the tool shows, never to get a better or worse result.
- **The run asks for one.** "Analyse a tool" has a `game_version` input; `run.sh` takes `--game-version <version>`. It wins over the pin.

`python3 -I games.py plan <plan.json> <tool> [<version>]` makes that choice for the workflow and writes it into the plan as `game_version`; `python3 -I games.py pick <game> [<version>]` prints one demo. A card whose plugins ran here names each demo the runs used in its "Tested in" row, and the build reads that against each run's `host.log`. So every demo a card used stays in `games.json`, as long as PiBoSo still serves it.

Adding a new demo: put it first in its game's `versions` with its SHA-256, run the bare demo once (`run.sh <game> baseline <slug>`) and check that every step's screenshot shows the screen it should; a button that moved gets `steps` of its own on that demo.

## Running a plugin

1. Download the release files players get, by the URL and SHA-256 named on the card.
2. Run the bare demo once, as the baseline: `lab/real-game/run.sh <game> baseline <card-slug>`, where `<game>` is `mxbikes` or `gpbikes`; add `--game-version <version>` (to every run of the card) when the tool's registry entry pins one.
3. Run it with the plugin: `lab/real-game/run.sh <game> <case> <card-slug> --ride 60 --key 20 F8 <file>.dlo [more files or folders]`. Files and folders go into the game's `plugins` folder as given. Key names are `xdotool`'s (`F8`, `ctrl+r`). For a tool whose README installs it by hand in place of a file of the game's own (a controller plugin such as `plugins/xinput64.dli`), add `--off <that file>`: the run renames it to `<file>.off` first, as the README says.
4. The evidence is in `lab/results/<card-slug>/<case>/`, laid out as the test host's `collect.sh` does: `host.log` (game, installer SHA-256, the steps with their times), `files.diff` (files added or removed in the game folder and the Wine user folders), `network.txt` (internet sockets, from strace), `loaded.txt` (DLLs Wine loaded), `plugins.sha256`, a screenshot after each step and key, and `raw/` with the originals, compressed (`strace.log.gz`, `wine.log.gz` and `game.log.gz`, everything the game printed). Commit that folder and link its files from the card.

Read the network and file lines against the baseline: the demo itself tries DNS lookups (to 8.8.8.8 and 8.8.4.4) and writes its own profile and log files, so only what the plugin's run adds is the plugin's.

The first run downloads the demo (MX Bikes 2.4 GB, GP Bikes 590 MB) and takes a few minutes more; later runs reuse the cache. A run takes about 3 to 5 minutes.

## On Windows

In the "Analyse a tool" workflow, a throwaway `windows-2025` runner with no keys runs the plan's `realgame` entries (`../plugin-test-host/windows/README.md`, "The plan") with `windows/run.ps1`:

- The demo is the one the plan's `game_version` names ("Which demo"). Its installer comes from the Actions cache, keyed by its SHA-256, or is downloaded and checked first; the cache is saved before any plugin runs, and `run.ps1` checks the installer again.
- The game runs full screen at 1280x720 with Mesa's software OpenGL (llvmpipe) beside `mxbikes.exe`, under Process Monitor, with an outbound firewall block on every program in the run folder. Clicks and keys go through `SendInput` (keys by scan code) to the game's window, brought to the front first.
- The bare demo runs first as `baseline`, ridden as long as the longest run; then each run gets a fresh game folder with the release's plugins, from the release files the workflow's fetch job downloaded (`-Release`).
- The evidence has the layout of the Windows test host (`network.txt` from Process Monitor and the firewall's drops, `outside.txt`, `registry.txt`, `procmon.txt`, `raw/` and the rest), plus `host.log` with the steps and a screenshot after each step and key. The analysis copies each run's folder to `../results/<card>/<run>-windows/`.

A run takes about 4 minutes; the first one with an empty cache also downloads the demo.

## Limits

- It's a demo, pinned by version and SHA-256 (`games.json`), not the full game: content behind the full version (online play, other tracks and bikes) can't be reached, and the game never gets a network.
- Neither Wine nor the Windows runner is Windows on a real GPU (both use Mesa's software OpenGL), and frame times are meaningless: say so on the card.
- The clicks go to fixed places at 1280x720. A new demo version can move a button: check the screenshots when one is added ("Which demo").
- Only what the run reaches is seen: a plugin's code for a race, a crash or a menu the run doesn't open isn't exercised here (use the test host's `--crash`, or say so under "Limits of this analysis").

Run it only in a throwaway environment, never with real accounts, keys or a real game install, and never on a tool whose licence forbids analysis (see `CLAUDE.md`).
