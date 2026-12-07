# Tool card template

## How AI is used

- **Who does the work.** Every card is written by Claude, Anthropic's AI model, running in [Claude Code](https://claude.com/claude-code) with this repository checked out, in a session or in the "Analyse a tool" run on GitHub. Thomas directs the work, in chat as well as through these rules. The "Analyse a tool" run makes a card from the prompt alone; whatever is asked about a card's answers in chat afterwards is written in its pull request.
- **The prompt.** Every analysis starts from the same prompt, [`prompts/analyse-tool.md`](https://github.com/thomas4f/mxb-facts/blob/main/prompts/analyse-tool.md), shown in full below. It names the model and effort we use, says what else the AI reads, and explains why two runs can give different cards. Anyone can run it, a tool's author included.

## Rules

The ten rules every card follows. The AI's instructions, [`CLAUDE.md`](https://github.com/thomas4f/mxb-facts/blob/main/CLAUDE.md), list the same rules under the same numbers.

1. **Only provable facts.** Each line says what the tool does, in plain words a player understands, and links its evidence: the exact lines of code at the analysed release's full commit hash (a tag can move, so it isn't used), a file in the release, or a test anyone can repeat (for example "searching the source for `VirtualProtect` finds nothing"). Anything we could not prove, or did not test, goes under "Limits of this analysis" or is left out.
2. **Pinned to one release.** The header names the release, the commit, the hashes of the files players download, and the date of the analysis. A newer release gets a new card; the old one stays.
3. **Same questions for every tool.** Every card answers every question in `questions.md`, each in its area's section: Yes, No, Partly, Not checked with the reason, or Not allowed when the tool's licence forbids the analysis. A new check on any tool is first added there as a question; every card analysed from then on answers it, and every earlier card shows it as "Not asked yet" until its re-check answers it ([questions.md](questions.md#when-a-question-is-added-or-changed)). Where a tool's own docs make a claim, the card quotes it and says whether the code matches. The build stops if a card misses a question it was asked.
4. **Scores come from fixed costs** (see "How scores are worked out"), never from a case-by-case judgement. Each area's score and the overall score are worked out from the answers by [`scores.md`](scores.md): each Concern by default has a fixed cost, the same for every tool.
5. **Defaults decide scores.** Where a behaviour can be switched, the card says whether it is on or off when you first install. What only happens after a choice you make is still listed and marked, but costs no points.
6. **Licences that forbid analysis are respected.** Such a tool's card covers only public facts; the rest says "Not allowed", quoting the clause. Where the clause forbids only taking the program apart (reverse engineering, decompiling, modifying), and not running it or analysing it with AI or automated tools, the tool is also run once, offline in the sandbox, and watched from outside only; the card stays "Not scored".
7. **No words that judge.** No "safe", "spyware" or "shady". "Sends the full rider list of your server every 30 seconds" is a fact; "spies on you" is not. "No malware found" is the strongest positive phrase.
8. **100% AI-assisted, said on every card.** An AI assistant (Claude) does the analysis from one published prompt; no person reviews it line by line. So every line carries its own evidence, and each card's Method row names the model and effort it was made with.
9. **Undisclosed vulnerabilities are held back for 30 days at most, and how a tool gets at protected content for good.** A security problem that isn't public is reported privately to the tool's author first. Until a fix ships or 30 days have passed since the author was told, the card isn't published at all, because naming the questions a held item touches would show where to look. The private card leaves out the details, and its "Held back" row says that an item is held and which questions it touches; those answers can't be Good. When the hold ends, the card is published with the details. The dates are kept privately by the maintainer, not on the card. How a tool gets at creators' protected content (C1 to C3) is reported privately too, and never published: the answer still says whether and what, with its mark and cost, and reads "Details withheld (rule 9)."; how it is done goes into a private report the maintainer sends the author.
10. **No personal data** about authors beyond the name they publish themselves as their public identity.

## Marks and scores

These help a reader at a glance. They follow fixed rules, so the same fact gets the same mark on every card.

**Each fact is marked:**

- **Good**: protects you or creators (for example signed updates, removals to the Recycle Bin, full source public, opt-in data).
- **Note**: worth knowing, but no harm on its own.
- **Concern**: can affect your PC, your data, your game or creators' rights, or the tool's docs say something its code doesn't do (docs that only overstate a risk are a Note).

**Each area is scored on its own**, out of 100, from fixed costs: [how scores are worked out](scores.md).

- Notes cost nothing. Partly is a Note, except where the questions table's Partly column says Concern. Moving, renaming, or backing up and rewriting a file that isn't the tool's own is Partly on P4 and G6, a Note, when what their Partly answer means holds (in the questions table); a plugin or file that ships with the game is the game's own, counted under P4 and P7, not another plugin (G6); deleting, corrupting or permanently disabling such a file counts as deleting or overwriting it (P4). Changing the game's own files is counted under P4 only, so P7 costs points only for content added that you didn't pick. A request that carries nothing about you or your game, such as an update check, is a Note.
- A tool the analysed tool runs or installs (for example FrostMod run by MXB App) has its own card and isn't counted here.
- **Money** isn't scored, because paying for a tool isn't a risk in itself. Its label says what the tool costs, from the answers to M1 and M2, as in the table below.
- Tags and scores are separate. A tag marks one answer worth attention; a tag that another tag already says is left out (a closed-source tool shows "Closed source", not also "Not traced to source").
- **How a Concern answer is shown.** A Concern by default reads "Concern" with its cost beside it, or "Major", when the cost is the severe tier in [`scoring.yaml`](scoring.yaml) or more (40). Major is how a Concern is shown, not another mark: it costs what the cost table says, like any Concern. One that only happens after a choice you make reads "Off by default" ("Yes, not by default") or "On request" ("Yes, on request"), in grey, and costs nothing (rule 5). A Concern line under "Also found" is shown the same way, beside the answers it backs. An answer with no mark shows its state in grey: "Not checked", "Held back" (rule 9), "Not allowed", "Doesn't apply" or "Not asked yet" (a question added after the analysis, which costs nothing until the next re-check answers it); none of them is a Concern, though an open one counts at its highest cost until it is answered. Signs of malware and Not scored replace the score. Each mark and state has its own icon, so none relies on colour alone; the list is `STATES` in `site/rules.py`.

<!-- rules/scoring.yaml: money. Edit that file, not this table: the build writes it. -->
| Label | Shown when | What it means |
|---|---|---|
| Paid | M1 is Yes | You have to pay to use it |
| Paid extras | M1 is No and M2 is Yes | It is free to use, but features, versions or some kinds of use are sold separately |
| Free | M1 is No and M2 is No | It costs nothing to use and sells nothing extra; donation links are allowed |
| Not allowed | No label above applies, because the licence forbids answering M1 or M2 | The tool's licence forbids the analysis, and the questions it does allow don't say what it costs |
| Not checked | No label above applies, and M1 or M2 is not checked or held back | The analysis couldn't settle what it costs; the Money answers say why |
<!-- /rules/scoring.yaml -->

**How a comment is decided.** A mark or a cost follows from what the analysis can see, never from why the author did it: a crash fix and a cheat that change the same code get the same answer. So a comment that a score feels unfair is decided in this order, and the first step that fits is the one taken:

1. **Context.** The fact and its mark are right, but players need more to read it well: the answer's text says more, with a Card history row, and the comment is "noted".
2. **Correction.** The card applies the rules as they're written wrongly, or a fact on it is wrong: the answer is fixed, with a Card history row, and the comment is "fixed".
3. **Wording.** A question reads differently from the rest, and no answer on any card changes: the wording is fixed, and no score moves.
4. **Rubric change.** Only when all three hold: it turns on something the analysis can observe (not intent, and not a judgement such as "gives an advantage"), the reason holds for every tool, and the same pattern shows on two or more tools or the change fixes how something is counted. It is a new rubric version, decided with every card's old and new score in view ([scores.md](scores.md#changes-to-this-rubric)), never on what it does to one card. Otherwise the comment is "declined" with the reason.

**Tools whose licence forbids analysing them.** When a tool's licence forbids reverse engineering, decompiling or similar analysis, its card covers only what is public: the release page, its README, changelog and licence, the update feed, file hashes, and whether the files are code-signed. Everything that would need looking inside the release is shown as **Not allowed**, quoting the licence clause. The tool isn't scored ("Not scored"). The card states the restriction and nothing more: it doesn't guess what the release does.

We don't call any tool "safe": a card can only say what was found, and "No malware found" means nothing hidden or deceptive turned up in what was checked.

## Sections

A card is a data file, `cards/<tool-slug>-<version>.yaml`, in the format of [`card.schema.json`](https://github.com/thomas4f/mxb-facts/blob/main/rules/card.schema.json): the tool's name and version, a `summary` (two short sentences shown on its page, written from the analysis), the header rows, the files, then the parts below. The build checks it against the schema and the rules, sets the marks and scores it can work out, and makes every page from it.

Header block:

<!-- card.schema.json: header. Edit that file, not this table: the build writes it. -->
| | |
|---|---|
| What it is | What the tool is and where it goes, in two or three sentences, from the analysis |
| In one line | What the tool is and does, at most 90 characters, written from the analysis: never the author's own claims and no words that judge. Shown under the tool's name |
| Category | One of: HUD; Setup and coaching; Gameplay and visuals; Fixes and performance; Mod managers; Content creation; Controllers; Social. It says what kind of tool it is, so readers can find similar ones; it says nothing about the tool's quality |
| Author | The name the author publishes as their public identity (GitHub name, the name on its licence or page) |
| Game | One or both of: MX Bikes; GP Bikes, in that order. The PiBoSo games the release shows it is made for: a plugin or setting for that game in its files, or code that reads that game's folders, never only the author's word. Each game named is run in its demo, or a Limits line says it wasn't |
| mxb-mods.com | For a tool whose Game row names MX Bikes: its mxb-mods.com page, "None found", or "Not checked" with the reason |
| gpb-mods.com | For a tool whose Game row names GP Bikes: its gpb-mods.com page, "None found", or "Not checked" with the reason |
| Homepage | Its own website, or "None found" |
| GitHub | Its GitHub repository or releases, or "None found" |
| Received as | Only for a file sent to us: what was received and where it came from |
| Version analysed | Release name and tag |
| Source commit | Full hash, linked |
| Files checked | File names + SHA-256 of what players download, and of the files inside them that were checked (the `files` list) |
| Analysed on | Date |
| Held back | Only while an item is held back under rule 9: "&lt;n> item(s) (rule 9): &lt;question IDs>". Those answers can't be Good. The dates (when the author was told, and the end, 30 days later at most) are kept privately by the maintainer, not in the repository |
| Licence clause | Only when the licence forbids the analysis (rule 6): the clause, quoted, with a link to it or the SHA-256 of the file it is in. A card has this row if, and only if, an answer is "Not allowed"; that card gets "Not scored" in place of a score. A clause added in a later release applies from that release on; a card for an earlier release stays (rule 2) |
| Earlier reports | Only when the tool has earlier cards: a link to each, newest first, as `[&lt;version>](https://thomas4f.github.io/mxb-facts/&lt;tool>/&lt;version>/)`, so a reader can see what changed between releases. The newest card is the tool's page; each earlier one keeps its page and badges at that address |
| Tested in | Only when the analysis ran the tool's plugins in the real game: each game demo the runs used, as lab/real-game/games.json names it, with its installer's SHA-256, joined by "; " ("MX Bikes beta21f (demo), installer SHA-256 `&lt;hash>`"). A run takes the newest demo unless the tool's registry entry pins an older one or the run asked for one (lab/real-game/README.md, "Which demo"). The build reads it against the host.log of each real-game run in lab/results/&lt;card>/ and refuses a card where they differ |
| Method | That the analysis was done by an AI assistant, and the model and effort it ran with; read the source at the commit; compared release files to source where possible; what was and wasn't run |
<!-- /card.schema.json -->

The header facts shown at the top of the tool's page (name, what it is, category, author, links, version, date) aren't repeated in the report's header table. Each fact is said once: in its answer, or in an "Also found" line when no answer says it.

1. **Key questions** - the ten key questions from `questions.md`, each with a short answer (a few words, then the detail) and the full questions it comes from. The build sets each mark from those answers. On the page they come after the areas; everything else folds into "All answers and evidence".
2. **Areas** - the five areas and the Money row, each with a one-line reason (the `areas` field). The build sets each area's score from the costs of its answers. The top of the page shows the overall score with a bar per area, beside the key findings; in "All answers and evidence", each area's reason sits beside its score in that area's heading. A held-back item is said once, in the header, not here.
3. **Your PC and files** - What it installs, deletes and updates, and how. Crash handling. Code signing (why antivirus may flag it).
4. **Your data** - What leaves your PC, to whom, how often, whether it is on by default, whether you need an account, what is stored about you and who can read it.
5. **Your game** - Plugin API only? Reads or writes game memory? Hooks or patches the game's code? Gets around one of the game's checks? Changes game files? Runs outside the game (launcher, background app)?
6. **Creators' content** - How it treats other people's protected or paid content. Credits for code it reuses.
7. **Transparency** - Is the source public, and is all of it public? Its licence. Can the release be traced to the source? Do its docs match the code? How is it built and developed?
8. **Money** - Price, paid tiers, donations, shops. Sections 3 to 8 each start with the area's answers to the questions in `questions.md` (also shown side by side under "Compare tools"), then their tables, folded (for example "Connections found"), then **Also found**: lines that add what no answer says. A line that only repeats an answer is left out.
9. **What it says vs what it does** - Quotes from its own docs, each with a verdict: Matches, Partly, Doesn't match, Not checked or Not allowed (`rules/card.schema.json`), drawn like the mark it reads like; a verdict costs nothing itself, T2 is the answer that counts: it is Yes when a claim on a point these questions ask about reads "Doesn't match" (the build checks it), and a Partly claim, or a mismatch on another point, leaves it No. It shows in the Transparency area, under T2. A claim that Matches names, in `answers`, each Concern answer whose behaviour it describes; that answer's mark then carries a document icon that links to the claim and shows its words on hover, so a Concern the tool tells you about doesn't read like a hidden one. It changes no mark, cost or score.
10. **Limits of this analysis** - Everything we could not prove or run, and why. Each limit names every answer whose verdict or mark could change if the limit were lifted (it was run, the file was tied to its build, the service could be seen), and those answers link to it. A limit on the method as a whole (for example Wine isn't Windows) names none. A held-back question is never named (rule 9), and the one line saying how a tool gets at protected content is withheld names none.
11. **Corrections** - Every comment sent through the "Suggest a correction" form (the `corrections` list): its issue, what it is (a correction, something missing, or the author's context), the questions it names, and its status, open, fixed, declined or noted, with the date and why. Every answer in "All answers and evidence", Good ones included, has a "Correct" link that opens the form with the card and the question filled in; while a correction or something missing is open, that icon shows the count and links here, each key question built from the answer shows "Under review #N", and the tool's findings show "N under review". It is neutral: no answer, mark, tag or score moves until it is decided. The author's context is listed here too, and puts no answer under review.
12. **Card history** - A table with a Date and a Change column: one change per row, oldest first. A score change caused by an answer says the old score, the new one and that answer; a rubric change is recorded in [scores.md](scores.md#changes-to-this-rubric) instead. The history records changes to what the card says about the tool (an answer, its evidence, a score, a correction), not changes to the site, the layout or the card format.

## Wording

- Second person ("your PC", "your Steam friends").
- Present tense, for the version analysed.
- Short sentences. One fact per line.
- Name settings exactly as the tool's own screens name them.

## Changes to these rules

How we work changes here; a change to scores is recorded in [scores.md](scores.md#changes-to-this-rubric) instead.

| Date | Change |
|---|---|
| 24 Nov 2026 | VirusTotal: the "Analyse a tool" run uploads each downloaded release file VirusTotal has no record of, by default, and looks it up again once it is scanned; before, only the maintainer uploaded, by hand. Never a private file or a file of a tool whose licence forbids analysis (rule 6); the run's "Skip upload" input turns it off ([`CLAUDE.md`](https://github.com/thomas4f/mxb-facts/blob/main/CLAUDE.md), "VirusTotal"). |
| 24 Nov 2026 | A tool with a newer card: the newest card is the tool's page, in the tools list and Compare; each earlier card keeps its own page, at the address its successors link under "Earlier reports", and its badges (rule 2). |
| 24 Nov 2026 | Rule 9: an analysis that finds a security problem to hold back no longer stops there. It finishes the card, with its "Held back" row, and reports every problem it finds; the "Analyse a tool" run then opens no pull request and sends the report and the finished card to the maintainer privately, sealed, until the author has been told. |
| 24 Nov 2026 | Rule 9: dropped the line that kept the whole site unpublished while a security problem in the maintainer's own tool was held back. That tool's card is held back like any other: it shows a "Held back" row in place of the details. |
| 25 Nov 2026 | A card can name both games: the Game row lists each game the release shows it is made for (never only the author's word), with each game's mods-site row, and each named game's plugin runs in that game's demo or gets a Limits line. The registry has a mods-site entry for each game its cards name. |
| 25 Nov 2026 | The site is made from a data feed (`api/v1/`, [docs/FEED.md](../docs/FEED.md)) that anyone can read: every tool, card and answer, with its evidence. The cards, rules, site text and feed are under CC BY 4.0 (credit MXB Facts with a link); the code stays MIT. |
| 25 Nov 2026 | Badges: a newer release the inventory has seen, with no card yet, gets badges saying "Not analysed yet" (it scores nothing); an address the site doesn't have shows a 404 page that names the tool or release asked for. |
| 25 Nov 2026 | The footer links to the maintainer's Ko-fi. Donations change nothing: not a card, a score or a place in the queue, whoever gives, a tool's author included. |
| 26 Nov 2026 | Tags name what the answer says: "Deletes or overwrites others' files" (P4), "Takes over game input" (G5), "Publishes riders' data" (D7), and "Some antivirus engines flag it" (P1). Each tag says what it means for a player (its `means` in rules/scoring.yaml): Reading a card lists every tag with that line, and a tag's hover shows it. Key question K1 asks first whether the analysis found signs of malware. What is asked in chat about a card's answers is written in its pull request. |
| 26 Nov 2026 | Comments: the author's context marks no answer as under review, and a comment lists only the questions it names itself. Every author with a public contact gets the same short note from the maintainer when their card is published, and from this date no author is shown a card before it is published. The maintainer, who makes MXBMRP3, directs and publishes every card. |
| 26 Nov 2026 | VirusTotal: the "Analyse a tool" run uploads nothing unless its "upload" input is on, which the maintainer sets only when the tool's author agreed, because VirusTotal shares uploads with antivirus makers and a first scan of an unsigned build can itself start detections. Hash lookups still run for every file. |
| 26 Nov 2026 | Rule 9: a card with a held item isn't published until the hold ends (a fix ships, or 30 days pass since the author was told); the Pages build refuses a card with a "Held back" row. Before, the card was published during the hold with that row, which named the questions a held item touches. |
| 26 Nov 2026 | Backups: a tool that copies a file before it rewrites it is Partly on P4 or G6 only when its code read step by step, or a run (run it, run it again, edit the file by hand, run it again), shows that the copy keeps the latest version something else wrote. Names and texts read from a compiled program don't settle it, and once led to a wrong line; until code or a run does, the answer is Not checked. The prompt says so in step 4. |
| 26 Nov 2026 | The game version: plugins run in the newest public demo of their game ([`lab/real-game/games.json`](../lab/real-game/games.json) lists each with its SHA-256), unless the tool's registry entry pins an older one because it needs it, or the run asks for one. A card whose plugins ran in the real game names each demo in its "Tested in" row; the build reads it against the runs' evidence. Earlier cards ran in MX Bikes beta21e and GP Bikes beta22b, as their rows say. |
| 28 Nov 2026 | VirusTotal: the maintainer turns the "Analyse a tool" run's "upload" input on without asking the tool's author first. It still uploads only files anyone can download from the public release, never a private file or a file of a tool whose licence forbids analysis (rule 6). |
| 28 Nov 2026 | Discussions: talk goes to the repository's Discussions, decisions to issues. Each tool has one thread for all its releases ("Tools"), linked from its page and its card in the tools list, and the site, its questions and rules are discussed under "General". What is said there changes no card and no rule; a disagreement with an answer still comes in through the correction form ([`CLAUDE.md`](https://github.com/thomas4f/mxb-facts/blob/main/CLAUDE.md), "Requests and corrections"). |
| 29 Nov 2026 | New questions: each card names the rubric version whose questions it was asked (`asked`). A question added after a card's analysis shows on it as "Not asked yet", in grey, and costs nothing, and an answer to a question changed since says how it changed, until the tool's re-check answers it; every card analysed from then on answers every question. Before, a new question had to be answered on every card in the same pull request, or charged in full as "Not checked" (rule 3, [questions.md](questions.md#when-a-question-is-added-or-changed)). |
| 29 Nov 2026 | The "Update inventory" run checks every tool's pages and newest release daily instead of weekly, so a newer release shows as not analysed, and gets its re-check issue, within a day. |
| 30 Nov 2026 | A card can be made in a Claude Code cloud session as well as by the "Analyse a tool" workflow. There the tool runs only under Wine inside a bubblewrap sandbox (`lab/sandbox.sh`: no network, an empty environment, and only its run folder and the game demo visible), the Method row says how the card was made, and Limits names what a run on Windows could change ([`CLAUDE.md`](https://github.com/thomas4f/mxb-facts/blob/main/CLAUDE.md), "How to analyse"). |
| 30 Nov 2026 | Published cards cover tools that stay within what the game, its online servers and content creators intend ([`CLAUDE.md`](https://github.com/thomas4f/mxb-facts/blob/main/CLAUDE.md), first paragraph). |
| 1 Dec 2026 | Runs under Wine use Wine 11.23 (WineHQ's development build, pinned by SHA-256 in [`lab/plugin-test-host/setup.sh`](../lab/plugin-test-host/setup.sh)) instead of Ubuntu's Wine 9.0, which lacked what several apps need (Qt's ICU, a function NumPy uses, a working Chromium window). Earlier cards keep their Wine 9.0 runs and say so; `LAB_WINE=system` re-runs them as they were. |
| 3 Dec 2026 | Every file a tool's mods-site page offers is covered: the daily inventory reads each of the page's download buttons (not only its newest attached file), hashes each file once when it first appears or changes (MediaFire's own SHA-256 through its public API), and opens a "Re-check" issue when one of them matches no file on any of the tool's cards. It also opens a "New on" issue for each new post in the mods sites' tool categories, until the post is in `registry/tools.json` or in `registry/mods-posts-skipped.json` with why it isn't a tool ([`registry/README.md`](../registry/README.md)). |
| 5 Dec 2026 | Rule 6: a licence clause that forbids only reverse engineering, decompiling, disassembling or modifying, and names neither running the tool nor AI or automated tools, no longer stops one offline run in the sandbox, watched only from outside the program (files and registry written, DLLs loaded, connection attempts, windows shown). Nothing is read inside the program, no trial or activation limit is got around, nothing is uploaded to VirusTotal, and the card stays "Not scored". Before, no such tool was run. |
| 5 Dec 2026 | The "Analyse a tool" workflow follows rule 6's one offline run: its plan reads such a clause as `run-only` and plans one real-game run or one app at most, with no test-host cases (`tools/check_plan.py` refuses more). The daily inventory also closes a re-check issue whose release a card now covers, while a newer release of the same tool has its own. |
| 7 Dec 2026 | A Concern answer that a claim from the tool's own docs describes, and that the analysis found to match, carries a document icon in its mark that links to the claim and shows the claim's words on hover (`answers` on the claim). Every card's matching claims were tagged the same day. It changes no mark, cost or score. |
| 7 Dec 2026 | The VirusTotal lookup on a pull request looks up only the cards it adds, whose files it changes, or whose P1 is still Not checked; a card changed only in its text keeps the lookups it has. |
| 7 Dec 2026 | The inventory also runs after a merge that changes `registry/tools.json`, so a new card's mods-site and release tiles show the file it offers within minutes of going live, instead of after the next daily run. |
