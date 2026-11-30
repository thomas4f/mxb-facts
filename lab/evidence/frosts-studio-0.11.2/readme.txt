$ curl -sSL https://raw.githubusercontent.com/Frostn1/frost-studio/7985b975c510d150b2e8281d97725371dc30ee66/README.md | cat -n; echo '== Frostn1/mxb-app README'; git -C $SRC show $T:README.md | grep -nE "Frost's Studio|Studio"
     1	# Frost's Studio
     2	
     3	Where MX Bikes content is made — the paint Designer, Paint Studio, Track Studio and the
     4	rider rig.
     5	
     6	**This repository holds releases only.** The source lives with its sibling in
     7	[`Frostn1/mxb-app`](https://github.com/Frostn1/mxb-app), under `apps/studio`, because the two
     8	applications share a great deal: one copy of the game's file formats (`crates/core`), one 3D
     9	viewer and UI kit (`packages/shared`), and one config folder — so a bike the Studio paints is
    10	a bike [Frost's Mod Manager](https://github.com/Frostn1/mxb-app) already knows about.
    11	
    12	## Why releases are here and not there
    13	
    14	A Tauri updater endpoint reads `releases/latest`, which resolves to **one release per
    15	repository**. The mod manager's endpoint points at `mxb-app` and is baked into every copy
    16	already installed. Publishing a Studio build there would hand every manager install a Studio
    17	build as its next update — so the Studio gets its own repository, its own `releases/latest`,
    18	and its own signing key.
    19	
    20	Releases are cut by `.github/workflows/release-studio.yml` in the source repo, from tags
    21	named `studio-v*` there, which land as `v*` here.
    22	
    23	## Downloads
    24	
    25	See [Releases](https://github.com/Frostn1/frost-studio/releases). Windows is the primary
    26	build — MX Bikes runs on Windows — with macOS and Linux builds alongside it.
== Frostn1/mxb-app README
54:- **[Frost's Studio](https://mxbsecure.com/studio)**: paints, tracks and the Designer.
57:  for you — its panels open in Frost's Studio.
102:- **Studio** — opens [Frost's Studio](https://mxbsecure.com/studio), or gets it for
165:  working offline for a week between checks. **Their panels open in Frost's Studio**,
168:  buying the licence, installing the bundle, updating it, and an **Open in Studio**
170:  (`"host": "manager"`); saying nothing means the Studio.
248:the public tree; content locking lives in Frost's Studio now. Its absence is the
300:  Frost's Studio has the same gap for its paint preview.
(exit 0)
