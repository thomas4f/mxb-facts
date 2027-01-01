# Scores

A tool's score is a number out of 100, worked out from its answers by the rules below, and pinned to one release, like the card. Each area has its own score beside the overall one, so a closed-source HUD and a tool that patches the game, which are different kinds of concern, show in different areas.

A score sums up what a tool does and how much of it you can check. It isn't a verdict on whether a tool is safe or harmful, and it doesn't rate its features or quality: a low Transparency score means you can't check the code, not that the tool hides something, and an antivirus detection is not proof of malware.

Every number on this page lives in [`scoring.yaml`](https://github.com/thomas4f/mxb-facts/blob/main/rules/scoring.yaml), under `scores`, and the build writes the tables here from it.

## Area scores

Each of the five scored areas (Your PC and files, Your data, Your game, Creators' content, Transparency) starts at 100. Every answer that is a Concern by default takes off its cost from the area of its letter (P, D, G, C, T), and an area stops at 0. Good answers and Notes cost nothing, and neither does behaviour behind a choice you make (rule 5). Money isn't part of the score.

The costs come in tiers, set first:

<!-- rules/scoring.yaml: score_tiers. Written by site/build.py; edit rules/scoring.yaml instead. -->
| Tier | Cost |
|---|---|
| small | 5 |
| low | 10 |
| medium | 15 |
| large | 25 |
| severe | 40 |
| malware | 100 |
<!-- /rules/scoring.yaml -->

- **small:** it only limits how far you can check, or it is expected and has little effect (not signed, no licence, starts with Windows).
- **low:** it changes or reads something it doesn't own, in a way that stays on your PC and is easy to undo or stops when the tool does (changes game files, reads other people's data, changes only what you see while you're online).
- **medium:** something you didn't ask for that stays on your PC and can be undone (installs updates without asking, takes over input).
- **large:** a lasting or wider effect: on Windows, on other tools, on creators' work, or data that becomes public; or the source isn't public, so every other answer rests on weaker evidence.
- **severe:** by default, data tied to you or other people leaves your PC, protected content is shared, the game's play is changed online (physics, timing, lap data or what it sends) or its protection got around, other files are deleted, or updates run with no check.
- **malware:** signs of malware take the area to 0, and the result reads "Signs of malware" in place of a score.

Each question that can be a Concern has one cost:

<!-- rules/scoring.yaml: score_costs. Written by site/build.py; edit rules/scoring.yaml instead. -->
| ID | Area | Concern by default | Cost |
|---|---|---|---|
| P1 | Your PC and files | Do antivirus engines flag the release files (VirusTotal hash lookups)? | 15 |
| P2 | Your PC and files | Does it install updates without asking? | 15 |
| P3 | Your PC and files | Are updates checked before they are installed? | No: 40, Partly: 15 |
| P4 | Your PC and files | Can it delete or overwrite files that aren't its own? | 40 |
| P5 | Your PC and files | Are the release files code-signed? | 5 |
| P6 | Your PC and files | Does it change Windows settings or the registry beyond its own entries? | 25 |
| P7 | Your PC and files | Does it write into the game's folders beyond its own plugin and settings? | 10 |
| P8 | Your PC and files | Does uninstalling leave changes behind? | 5 |
| P9 | Your PC and files | Did the analysis find signs of malware: code that is hidden, disguised, or does something the tool doesn't show you? | 100 |
| P10 | Your PC and files | Does it ask Windows for administrator rights, or install a service or driver? | 15 |
| P11 | Your PC and files | Are mods, programs or models it downloads for you checked before they are installed or run? | No: 15, Partly: 5 |
| D2 | Your data | Is anything about you or your game sent (not counting a plain update check)? | 15 |
| D3 | Your data | Is an identifier sent (install ID, machine ID, Steam ID, GUID)? | 40 |
| D4 | Your data | Is other players' data sent? | 40 |
| D5 | Your data | Does it accept connections from other devices or the internet? | Yes: 40, Partly: 15 |
| D6 | Your data | Does it read other programs' files or data on your PC? | 10 |
| D7 | Your data | Is data about its users published? | 25 |
| D8 | Your data | Can every connection it makes be switched off? | 25 |
| D9 | Your data | Does it need, or create, an online account? | 5 |
| D11 | Your data | Does it show another website's sign-in or payment inside the tool, instead of your own browser? | Yes: 25, Partly: 15 |
| D10 | Your data | Does it share your game data with other programs on your PC? | 5 |
| G1 | Your game | Does it inject code into the game from another program? | 25 |
| G2 | Your game | Does it change the game's code or memory (hooks, patches, pointer swaps, writing records)? | Yes: 25, Partly: 10 |
| G3 | Your game | Does it change the game while you're on online servers? | Yes: 40, Partly: 10 |
| G5 | Your game | Does it take over the game window's input, or press keys for you? | 15 |
| G6 | Your game | Does it change other plugins or tools, their files or their memory? | 25 |
| G9 | Your game | Does it start with Windows? | 5 |
| G12 | Your game | Does it get around a check or protection in the game itself (an integrity or version check, anti-cheat, or the game's own Steam or licence check)? | 40 |
| C1 | Creators' content | Does it decrypt protected content? | 25 |
| C2 | Creators' content | Does it save copies of other people's models or textures as files? | 25 |
| C3 | Creators' content | Does it share other people's content with the protection removed? | 40 |
| C6 | Creators' content | Does it upload other people's mods, paints or other files as they are, for other players to download, instead of linking to where their creator offers them? | 15 |
| T1 | Transparency | Is the full source of the analysed release public? | 25 |
| T2 | Transparency | Do its docs say something its code doesn't do, on a point these questions ask about? | 25 |
| T3 | Transparency | Are the releases built by CI from a public tag? | 5 |
| T4 | Transparency | Was the release rebuilt and matched to the source? | 5 |
| T6 | Transparency | Are its dependencies pinned to exact versions? | 5 |
| T7 | Transparency | Does it have an open-source licence? | 5 |
<!-- /rules/scoring.yaml -->

## One behaviour counts once

Some questions describe the same behaviour from another side: a change to the game made online is still one change. In each group below, only the highest cost counts; the others show 0 and say where they are counted.

<!-- rules/scoring.yaml: score_groups. Written by site/build.py; edit rules/scoring.yaml instead. -->
| Behaviour | Questions |
|---|---|
| changes the game | G1, G2, G3 |
| sends data about you | D2, D3 |
| decrypts and shares content | C1, C3, C6 |
| release not traced to public source | T1, T3, T4 |
<!-- /rules/scoring.yaml -->

G12 (a protection got around) is counted beside the group that changes the game: what was changed and that a check was got around are two facts.

Fixed groups prevent the common overlaps; they don't promise that every behaviour is counted exactly once on every tool, since two questions can describe one behaviour in one tool and two in another.

A release traced to public source by either check needs nothing more: T3 No costs nothing when T4 is Yes, T4 No nothing when T3 is Yes, and P5 (not signed) nothing when either is. A tool whose source isn't public (T1) has no CI build to pin and no licence to name, so T6 and T7 cost nothing while T1 is a Concern, a No or a Partly: closed source is counted once.

## The score

The overall score gives half its weight to the average of the five areas and half to the lowest-scoring area. So the lowest area counts for 60% in all and each other area for 10%: one area with serious findings can't be averaged away by clean ones, and two severe findings in one area cost more than one in each of two areas (a second severe finding takes 24 points off the score in the same area, 4 in another), which is why the area scores stay beside it. It is shown as a whole number out of 100, such as "72 / 100", rounded half up (72.5 shows as 73).

The score stays a number: a letter would need one more set of chosen cut-offs on top of the costs. Where a number would mislead, the result is said in words:

| Case | Shown |
|---|---|
| Every answer checked | the score, such as "72 / 100" |
| Some answers not checked or held back (rule 9) | the score, such as "30 / 100": the open answers count at their full cost, and a line under the score says how many are open |
| The licence forbids the analysis (rule 6) | "Not scored", with no number |
| The analysis found signs of malware (P9) | "Signs of malware", with no number |

## What we don't know

A lack of evidence must never look like evidence. So:

- An answer not checked or held back is charged its highest cost until it is answered, so less analysis never gives a higher score. A line under the score says how many answers are still open, and each of them says "Not checked" or "Held back" with its reason. "Not checked" is only for what genuinely can't be checked here; a gap in our own setup is closed rather than left open (the analysis prompt, step 7).
- An answer not allowed by the licence counts the same way, and the tool isn't scored: what couldn't be checked can't count for it or against it, and a no-analysis clause never reads as a better result. The card quotes the clause (its "Licence clause" row); a clause added in a later release applies from that release on, and the card for an earlier release keeps its score (rule 2).
- A question added after a card's analysis is the one answer that costs nothing while it is open: the card shows it as "Not asked yet", because the analysis didn't skip it, the question didn't exist yet. Charging it would lower every earlier card at once for something nobody had asked. It lasts only until the tool's re-check answers it, and a card analysed after the question was added must answer it ([questions.md](questions.md#when-a-question-is-added-or-changed)).
- If the malware check (P9) wasn't done, the tool isn't scored either: a number with Your PC and files at 0 would read as a finding, and "Signs of malware" needs one.

## Where the numbers come from

The tiers were set first, from what an answer means for you: whether it changes anything, whether it can be undone, whether it leaves your PC, and whether it touches what someone else made. Each question then got a tier from its wording alone, the same for every tool.

## Versions

The rubric has a version, shown with every score and badge. A change to a tier, a cost, a group or how the score is combined is a new version: it rescores every card at once, and is recorded once in the table below with every card's old and new score. Cards get no history row for it: a rubric change says nothing new about any tool, and every score names its version.

## Badge

Each card gets six badges, shown under "For the tool's author" on its page, each with the MXB Facts wordmark: four shields in the shields.io styles (flat, plastic, flat-square, for-the-badge), drawn as shields.io draws them so they sit with a README's other shields on a light or dark page, and a score tile and a card with the area scores in the site's own colours, each pinned to the card's version and linked to its page (`badge/<tool-slug>/<version>…svg`, with a `.json` for other shields.io styles). A badge's title adds the rubric version, the analysis date and that the score is worked out from the answers' costs. A release the daily inventory has seen (`registry/releases.json`), dated after the tool's newest card and with no card yet, gets the same six badges saying "Not analysed yet", under its version as published and without a leading v, so a README that moves to the new version before its card shows that; it scores nothing. Any other version without a card has no badge. Each card is also an image, the picture its page shows in chat apps (`badge/<tool-slug>/<version>-card.png`), with the tool, the release, the analysis date, the score, the area scores and the AI note on it, so it can stand alone; such a pending release gets one saying "Not analysed yet" too. `badge/<tool-slug>/card.png` is always the tool's newest card, at an address that doesn't change, and names any newer release that has no card yet, so it never reads as that release's result. The six badges have such an address too, `badge/<tool-slug>/badge.svg` (`badge-plastic.svg`, …, `badge.json`): drawn from the tool's newest card, they name the release it scored and, the same way, any newer release with no card yet; the pinned badges, which don't name their release, stay as they are. An address the site doesn't have shows its 404 page, which names the tool or release asked for when it can.

## Changes to this rubric

| Date | Change |
|---|---|
| 21 Nov 2026 | v1, the rubric the site launches with. |
| 23 Nov 2026 | v2: G3 gains a Partly answer, for a tool that changes only what you see on your own screen while you're online (not physics, timing, lap data or what the game sends); it costs 10 (low), a Yes still costs 40 (severe), and both are counted with G1 and G2. Scores: FIXXER's Controller Rumble 1.0 85 → 85, MaXHUD 2.2.7 85 → 85, MXB Damage 1.3.0 69 → 78, MXB Discord RPC 2024-10-06 71 → 71, MXB FPS Booster V1 85 → 85. |
| 23 Nov 2026 | v3: P7 is a Concern by default only when the tool adds content you didn't pick. Changing the game's own files is a Note on P7, because P4 (deleting or overwriting files that aren't the tool's own) already counts it; before, one file change cost both. Scores: FIXXER's Controller Rumble 1.0 85 → 85, MaXHUD 2.2.7 85 → 85, MX Dirt Mod 1.7.1 83 → 83, MX Dirt Mod Alt 1.7.1-alt.1 85 → 85, MXB Damage 1.3.0 78 → 78, MXB Discord RPC 2024-10-06 71 → 71, MXB FPS Booster V1 85 → 85, MXBFix 0.1.8 62 → 68. |
| 26 Nov 2026 | v4: P4 and G6 count a file that is copied before it is changed like one that is moved and kept: Partly, a Note, when for each file the latest version that anything other than the tool wrote is kept. Before, a move was Partly and a backup with a rewrite was Yes, so the same outcome was answered two ways. This was chosen over keeping every version something else wrote, which differs when a player replaces a file the tool set and the tool then backs up the player's version over an earlier copy: that rule would answer such a tool Yes, this one Partly. A run showed that Suspension Tuner keeps only its first copy, so it is Yes under both. T2 is a Note when every line of the docs that the code doesn't do describes riskier behaviour than the code has; docs that overstate the risk no longer cost points. Scores: Dirt Gear 1.1.1 97 → 97, Dirt Gear 1.2.0 82 → 82, Dirt Gear 1.2.1 97 → 97, FIXXER's Controller Rumble 1.0 85 → 85, HoleShot HUD 0.24.0 70 → 70, HoleShot HUD 0.24.2 97 → 97, MaXHUD 2.2.7 85 → 85, MX Bikes Setup Duper 0.1.8674.29660 97 → 97, MX Dirt Mod 1.7.1 83 → 83, MX Dirt Mod Alt 1.7.1-alt.1 85 → 85, MXB Damage 1.3.0 78 → 78, MXB Discord RPC 2024-10-06 71 → 71, MXB DualSense Support 1.1.0 85 → 85, MXB FPS Booster V1 85 → 85, MXB Ragdoll 1.0 62 → 62, mxbfix 0.1.8 68 → 68, Pitbox 3.0.4 38 → 40, ProjectGPB2 v2 67 → 67, Suspension Tuner 1.4.1 56 → 56, TrackRelief 1.2.2 85 → 85. |
| 29 Nov 2026 | v5: two new questions and three asked more widely, each card showing them until its re-check. P10 (asks Windows for administrator rights, or installs a service or driver): a Concern that costs 15 (medium), like installing updates without asking (P2), since both widen what the tool can reach without changing anything themselves; only its installer or uninstaller asking is Partly, a Note, and asking only when you choose ("Yes, on request") is a Note. P11 (mods it downloads for you are checked before they are installed), P3's twin for other people's mods: No costs 15 (medium), Partly (some sources checked, or the only hash from the same place as the file) costs 5 (small), and a tool that downloads no mods answers "Doesn't apply". D5 asks about any connection from outside your PC, not only websites in your browser (a port only your PC can reach still counts when any website can read from it or send it something the tool acts on): only devices on your own network is Partly, a Concern that costs 15 (medium); the internet or any website stays a Yes that costs 40. G2 is Partly, a Concern that costs 10 (low) instead of 25, when before every change it checks that what it changes is what it expects and leaves the game alone where it differs. C4 covers assets as well as code, and still costs nothing. Every card was asked v4, so P10 and P11 show as "Not asked yet" and cost nothing, and D5, G2 and C4 keep their answers until each re-check. Scores: Dirt Gear 1.1.1 97 → 97, Dirt Gear 1.2.0 82 → 82, Dirt Gear 1.2.1 97 → 97, FIXXER's Controller Rumble 1.0 85 → 85, Graphics Overhaul 2.4.0 65 → 65, HoleShot HUD 0.24.0 70 → 70, HoleShot HUD 0.24.2 97 → 97, Knee Down 0.1.8 56 → 56, MaXHUD 2.2.7 85 → 85, MX Bikes Setup Duper 0.1.8674.29660 97 → 97, MX Dirt Mod 1.7.1 83 → 83, MX Dirt Mod Alt 1.7.1-alt.1 85 → 85, MXB Damage 1.3.0 78 → 78, MXB Discord RPC 2024-10-06 71 → 71, MXB DualSense Support 1.1.0 85 → 85, MXB FPS Booster V1 85 → 85, MXB Ragdoll 1.0 62 → 62, mxbfix 0.1.8 68 → 68, MXBMRP3 1.35.0 62 → 62, MXBMRP3 1.36.0 87 → 87, MXRP Ragdoll 3.2 36 → 36, MXRP Ragdoll 3.3 44 → 44, Pitbox 3.0.4 40 → 40, ProjectGPB2 v2 67 → 67, Suspension Tuner 1.4.1 59 → 59, TrackRelief 1.2.2 85 → 85; Heightmap Studio 26.11.7 and MXB Studio 1.0.1 stay Not scored. |
| 30 Nov 2026 | v6: P11 asked more widely, showing on each earlier card until its re-check. It asked only about mods the tool downloads for you; it now asks about any mod, program or model it downloads for you and installs or runs, other than its own updates (P3 asks about those), since a downloaded program runs with the same reach whoever made it. Its costs stay: No costs 15 (medium), Partly 5 (small), and a tool that downloads none of these answers "Doesn't apply". Every earlier card was asked v5 and keeps its P11 answer until its re-check. Scores: Dirt Gear 1.1.1 97 → 97, Dirt Gear 1.2.0 82 → 82, Dirt Gear 1.2.1 97 → 97, FIXXER's Controller Rumble 1.0 85 → 85, Graphics Overhaul 2.4.0 74 → 74, HoleShot HUD 0.24.0 70 → 70, HoleShot HUD 0.24.2 97 → 97, Knee Down 0.1.8 56 → 56, MaXHUD 2.2.7 85 → 85, MX Bikes Setup Duper 0.1.8674.29660 97 → 97, MX Dirt Mod 1.7.1 92 → 92, MX Dirt Mod Alt 1.7.1-alt.1 94 → 94, MXB Damage 1.3.0 78 → 78, MXB Discord RPC 2024-10-06 71 → 71, MXB DualSense Support 1.1.0 85 → 85, MXB FPS Booster V1 85 → 85, MXB Ragdoll 1.0 62 → 62, mxbfix 0.1.8 68 → 68, MXBMRP3 1.35.0 62 → 62, MXBMRP3 1.36.0 87 → 87, MXRP Ragdoll 3.2 27 → 27, MXRP Ragdoll 3.3 35 → 35, Pitbox 3.0.4 40 → 40, ProjectGPB2 v2 76 → 76, Suspension Tuner 1.4.1 57 → 57, TrackRelief 1.2.2 85 → 85; Heightmap Studio 26.11.7 and MXB Studio 1.0.1 stay Not scored. |
| 5 Dec 2026 | v7: D11 added: does it show another website's sign-in or payment inside the tool, instead of your own browser? A window the tool controls hides the page's address and can read what you type, which is why sign-in standards ask apps to use the user's browser (RFC 8252). Yes costs 25 (large), Partly 15 (medium). Every earlier card shows it as "Not asked yet" at no cost until its re-check, so no score changes. |
| 6 Dec 2026 | v8: C6 added: does it upload other people's mods, paints or other files as they are, for other players to download, instead of linking to where their creator offers them? A copy passed on this way leaves the creator's own page, and nothing asks the creator. Yes costs 15 (medium); "Yes, on request", sharing the player has to start, is a Note at no cost (rule 5). Content shared with its protection removed stays C3, and C6 is in its group with C1 and C3, so one behaviour is charged once. Every earlier card shows it as "Not asked yet" at no cost until its re-check, so no score changes. |
| 7 Dec 2026 | v9: two marks put in terms the analysis checks in the files, each fixing what a question counts. C2 is a Note when a tool copies only the game's own stock files from your own install to folders on your PC, and ships or uploads none: the game's own files, in your own copy of the game, aren't the creators' content C2 is about. G6's Note, which was "if installing or updating that tool is its stated job", is now "if it only installs or updates the tool you asked it to", so no mark rests on what a tool says it is for; no card used it. Each earlier card keeps its C2 and G6 answers until its re-check; one was re-answered from its own evidence. Scores: E10 Factory Bikes Pack Wheel Fix 2026-11-16 70 → 72; every other card stays the same. |
| 10 Dec 2026 | v10: C1 gains Partly, a Note at no cost: the tool opens protected content only in memory, to show it on your own PC, and content locked to one player's account only when that account is the one in use; it writes no unlocked copy and sends none. Opening it for anyone, or keeping an unlocked copy, stays a Yes that costs 25 (large). Each earlier card keeps its C1 answer until its re-check; one was re-answered from its own evidence. Scores: CoreMX 1.0.65 72 → 74; every other card stays the same. |
| 28 Dec 2026 | v11: G3's Partly (10, low) also covers a patch that acts only when a value in the game's physics is no longer a finite number (NaN or infinity). The test is when the code runs and what it then does, both read from the code, never why it was written: the tool didn't put the bad value there, every finite value stays as the game has it, and the patch only skips the bad value or puts the bike back, standing still, at a place it had just been. A patch that runs during normal riding, or on a value that is only large, late or unwanted, stays a Yes that costs 40 (severe), and so does the whole answer when one such change is on by default beside it. The tag for this Partly is now "Small change online", since it no longer covers only what you see. Seen in two tools: MXBFix skips the value, and Game Integration resets the bike. Two cards were re-answered from their own evidence; each other card keeps its G3 answer until its re-check. Scores: MXBFix 0.1.8 68 → 71, Game Integration 0.66.2 49 → 49 (it also keeps other riders drawn for longer); every other card stays the same. |
| 1 Jan 2027 | v12: T1 is about the tool's own code. A closed library no longer makes T1 No when its vendor publishes it for other developers' programs to ship and the file is the vendor's, unchanged, by its SHA-256 or its code signature: it says nothing about whether the tool's author shows their code. T1 also gains Partly, for a tool whose own plugin or app has public source, in a repository or as readable files in the download, while another part of the release or repository has none (a second plugin, a helper program, the installer). Before, any one closed part made T1 No, and the tool was tagged "Closed source" with the words "nobody outside can read it", which was wrong for the part that is public. Partly has its own tag, "Partly closed source", and costs the same 25 (large) as No: that part still can't be read. A tool whose own plugin or app has no public source for the release analysed stays No. Ten cards were re-answered from their own evidence; each other card keeps its T1 answer until its re-check. Scores: MXB Discord RPC 2024-10-06 71 → 72; every other card stays the same. |
