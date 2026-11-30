$ curl -sSL https://raw.githubusercontent.com/Frostn1/mxb-coach/859453ad69a0addb066d79356f45d4eaa97c3fa9/README.md | cat -n; echo '== Frostn1/mxb-app README'; git -C $SRC show $T:README.md | grep -nE 'MXB Coach|coach'
     1	# MXB Coach
     2	
     3	The MX Bikes lap-time coach. It records your laps, compares them with your fastest one, and
     4	tells you corner by corner where the time went and what to change — brake point, line, lean,
     5	throttle — and builds the setup to go with it.
     6	
     7	**This repository holds releases only.** The source lives with its siblings in
     8	[`Frostn1/mxb-app`](https://github.com/Frostn1/mxb-app), under `apps/coach`, because the three
     9	applications share a great deal: one copy of the game's file formats (`crates/core`), one 3D
    10	viewer and UI kit (`packages/shared`), and one config folder — so the track you ride is a track
    11	[MXB App](https://github.com/Frostn1/mxb-app) and
    12	[Frost's Studio](https://github.com/Frostn1/frost-studio) already know about.
    13	
    14	## Why releases are here and not there
    15	
    16	Every installed app checks for its own updates against a repository's release list. MXB App's
    17	endpoint points at `mxb-app`, so for as long as the coach released from there, each coach build
    18	had to be published as a pre-release to keep `releases/latest` on the manager — which left the
    19	coach with no real releases of its own and its versions mixed into the manager's list.
    20	
    21	Its own repository gives it its own release list, its own `releases/latest`, and its own signing
    22	key: with both separate, a leaked coach release token still cannot sign a manager update.
    23	
    24	Releases are cut by `.github/workflows/release-coach.yml` in the source repo, from tags named
    25	`coach-v*` there, which land as `v*` here.
    26	
    27	## Downloads
    28	
    29	See [Releases](https://github.com/Frostn1/mxb-coach/releases). Windows is the primary build —
    30	MX Bikes runs on Windows — with macOS and Linux builds alongside it.
    31	
    32	## Getting started
    33	
    34	1. Install MXB Coach (Windows: the `.exe` from the latest release).
    35	2. Open **Settings** and press **Install** to add the recorder to MX Bikes. Restart the game
    36	   if it's open.
    37	3. Ride a few laps, ideally in Testing. Every stint on track becomes a session.
    38	4. Open **Sessions**, pick the session and press **Review** on a lap.
    39	
    40	The recorder only saves your laps. It changes nothing in the game.
== Frostn1/mxb-app README
52:- **[MXB Coach](https://mxbsecure.com/coach)**: reviews your laps, sets up your bike and calls
(exit 0)
