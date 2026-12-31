# Developing MXB Facts

How the pieces fit together and how the main jobs run. The rules themselves are in [`CLAUDE.md`](../CLAUDE.md) and [`rules/`](../rules/); this page links to them and doesn't restate them.

## The pieces

```mermaid
flowchart LR
  subgraph In["Inputs"]
    Q["docs/QUEUE.md<br/>what to analyse next"]
    I["GitHub issues<br/>requests, corrections"]
    R["Tool releases<br/>files players download"]
  end

  subgraph Analyse["Analysis"]
    P["prompts/analyse-tool.md<br/>the prompt every analysis starts from"]
    RG["lab/real-game/<br/>the public game demo, offline: Wine in sessions,<br/>a throwaway Windows runner in Actions"]
    L["lab/plugin-test-host/<br/>fake game exe: Wine in sessions,<br/>a throwaway Windows runner in Actions"]
    U["tools/carchive.py, tauri_extract.py<br/>unpackers"]
    VT["VirusTotal lookups<br/>in Analyse a tool, or by hand"]
  end

  subgraph Data["Data"]
    C["cards/*.yaml<br/>one per tool release"]
    LR["lab/results/<br/>run evidence"]
    EV["lab/evidence/<br/>command output"]
    V["vt/results.json"]
    REG["registry/tools.json<br/>+ mxb-mods.json, gpb-mods.json"]
  end

  subgraph Rules["Rules"]
    S["rules/scoring.yaml<br/>questions, marks, costs, tags, thresholds"]
    SC["rules/card.schema.json"]
    T["rules/template.md, questions.md, scores.md<br/>prose + generated tables"]
  end

  B["site/build.py<br/>rules.py, cards.py, feed.py, render.py,<br/>templates/, static/, badges.py, preview.py,<br/>brand.py, icons.py"]
  O["_site/<br/>cards, How it works, For authors"]
  GP["GitHub Pages"]
  A["authors/mxb-facts-check/<br/>check authors run themselves"]

  Q --> P
  I --> Q
  I -->|corrections list| C
  R --> P
  P --> RG --> LR
  P --> L --> LR
  P --> EV --> B
  P --> U
  P --> C
  VT --> V
  S --> B
  SC --> B
  S -->|writes tables| T
  C --> B
  LR --> B
  V --> B
  REG --> B
  B --> O -->|push to main| GP
  P -. steps 1 to 5 .-> A
```

| Piece | What it does | Read more |
|---|---|---|
| `cards/<slug>-<version>.yaml` | One card per tool release: header, answers (verdict, mark, text, evidence), `areas` reasons, limits, corrections | `rules/card.schema.json`, `rules/template.md` |
| `rules/scoring.yaml` | The one place for every question, mark cell, cost, Money label, tag and threshold | its header comment |
| `rules/questions.md`, `rules/template.md`, `rules/scores.md` | Reader-facing explanation; their tables are written by the build from `scoring.yaml` | |
| `site/build.py` | Runs the checks that need every card (listed in `registry/tools.json`), assembles and writes `_site/` | |
| `site/rules.py` | Loads and checks `rules/scoring.yaml` and the schema, writes the generated tables, and works out verdicts, marks, costs, scores, tags and the Money label; `STATES` says how each mark, state and result is shown (label, icon, meaning) | |
| `site/cards.py` | Checks one card (schema, every question it was asked answered, marks, evidence links, held-back rows) and works out what the rules set on it (its answers as lines, their costs, its key answers); loads the registry and `vt/results.json`. It makes no HTML | |
| `site/feed.py` | The data feed (`api/v1/`): every card with its marks, states, costs and notes worked out, and the site's own text (`site/content.yaml`). Anything another site or app needs comes from here | `docs/FEED.md`, `rules/feed.schema.json` |
| `site/render.py` + `site/templates/` | Every page, made from the feed alone with Jinja templates (autoescaped; Markdown only inside text fields): tools list, Tools by feature (`?tool=<id>` shows one tool's features alone), `<tool>/` (newest card), `<tool>/<version>/` (an earlier card), Compare, How it works, For authors. Shared pieces (an answer's row, a fold, a bar) are macros in `macros.html`, so a mark is drawn one way everywhere. It decides no mark or score, and refuses a page that leaves out an answer's mark, a claim's mark, an area, a limit, a file or a history row | |
| `site/static/` | `site.css`, `site.js` (filters, sorts, folds and remembers; never draws a mark) and the self-hosted fonts (OFL), copied to `_site/assets/` | |
| `site/brand.py` + `site/brand.json` | The MXB Facts identity for everything drawn outside the pages: the pit board's colours (read from `site.css`), and the wordmark and score figures as shapes (`brand.json`, made by `tools/wordmark.py` from the site's fonts), so a badge looks the same on any page | |
| `site/badges.py` | The score badges (SVG and shields.io JSON), with the wordmark | |
| `site/preview.py` | The link-preview images (`_site/preview/<card>.png` and `site.png`, 1200 by 630, Pillow) that Discord and other chat apps show for a page, and the phones' home-screen icon (`assets/touch-icon.png`) | |
| `site/icons.py` | The Lucide icons (ISC licence) beside marks, states and results, as CSS masks and as SVG for the badges | |
| `prompts/analyse-tool.md` | The published prompt; changes to how we work change it in the same PR | |
| `lab/real-game/` | Runs plugins in the public MX Bikes or GP Bikes demo, offline, started in its testing mode and clicked to the track (`testing.ini` and steps in `games.json`): under Wine + Xvfb in sessions (`run.sh`, the demo downloaded once into `cache/`), and on a throwaway Windows runner under Process Monitor in "Analyse a tool" (`windows/run.ps1`); the demo is pinned by SHA-256 | its README |
| `lab/plugin-test-host/` | Fake `mxbikes.exe` / `gpbikes.exe` that loads `.dlo` plugins: offline under Wine + Xvfb in sessions (`src/collect.sh` gathers evidence), and on a throwaway Windows runner under Process Monitor in "Analyse a tool" (`windows/run.ps1`) | its README, `windows/README.md` |
| `lab/evidence/` | The output of every command a card's lines name, one folder per card, written by its `run.sh` (helpers in `ev.sh`); the build refuses a line that names a command without linking its output | its README |
| `.claude/hooks/session-start.sh` | Cloud sessions: installs Wine, MinGW, Xvfb and builds the test host | |
| `tools/vt_lookup.py` + `virustotal.yml` | Hash lookups, then uploads of the downloads VirusTotal lacks, through the same code as the "Analyse a tool" run (`tools/vt_release.py`; CLAUDE.md, "VirusTotal"). The workflow runs on its own on each pull request from this repository that adds or changes a card (and by hand with `pr`=N), commits `vt/results.json` to the PR's branch and comments; by hand with `tool`, it commits it to `main` | CONTRIBUTING, "VirusTotal" |
| `registry/` | Every tool and its cards; daily snapshot (and one after a merge that adds a tool or card) of its mxb-mods.com / gpb-mods.com page and its newest release wherever it publishes (`inventory.yml`). Page text is a claim, used only for the says-vs-does questions | `registry/README.md` |
| `authors/mxb-facts-check/SKILL.md` | The check authors drop into their own repository (prompt steps 1 to 5 at a pinned rules release) | |
| `tools/rules_release.py` | The rules release for the current rules version (rules/template.md, "Changes to these rules"): notes, a zip of what the authors' check reads, and SHA256SUMS | |
| `registry/features.yaml` | What each tool offers, by feature, from its page, README and release notes and its card's evidence, with the card it was last gone through for: the "Tools by feature" page and the feed's `features`. No mark or score comes from it | its header comment |
| `docs/QUEUE.md` | Requested tools in request order, then the maintainer's picks, then "To revisit" | |
| `tools/check_links.py`, `check_corrections.py`, `issue_label.py`, `recheck_issues.py` | Pinned links exist; open correction issues are on their card; issues get a tool label; a newer release gets a re-check issue | |
| `tools/agent_run.py`, `check_plan.py` | Run one prompt with the Agent SDK (spending limit); check the plan for a Windows run before anything runs | |
| `.github/held-items.pem` | The maintainer's public key: a held item's report, and how a tool gets at protected content, leave the analysis job only encrypted to it (rule 9), each as its own draft advisory | `analyse.yml` header |
| `tests/test_build.py` | The build's own tests for scores, marks and tags | |
| `tests/site/` | Checks on the built `_site/`: W3C Nu validator, axe (WCAG 2.2 AA, both themes), behaviour and screenshots on a phone and a desktop (Playwright), Lighthouse budgets, ESLint, stylelint | its README |

### Workflows on GitHub

| Workflow | When | Does |
|---|---|---|
| Check cards (`check.yml`) | Every PR and push to `main` (a newer push cancels the older run), when a draft PR is marked ready, and started by "Analyse a tool" on its PR | ruff, tests, build, link check, corrections check; then the site checks in `tests/site/` |
| Publish (`pages.yml`) | Push to `main` that changes a file the site is made from (not `lab/`, `tests/`, `docs/`, the other workflows or `registry/releases.json`), and after Update inventory or a VirusTotal lookup on `main` (their commits use the workflow's token, which starts no other workflow); also by hand | the rules release `rules-<version>` when its tag doesn't exist yet, build, deploy `_site/` |
| VirusTotal lookup (`virustotal.yml`) | Pull request from this repository that changes a file in `cards/` (opened, pushed to, reopened; not from forks, and not the PRs of "Analyse a tool", whose pushes use the workflow's token); also by hand | lookups for the PR's cards whose files are new or changed, or whose P1 is still Not checked, that its branch's `vt/results.json` doesn't cover yet, plus cards with a download not uploaded yet; uploads the missing downloads; commits `vt/results.json` to the branch (that commit starts no workflow, so no loop), starts Check cards there and comments. One run per PR at a time: a newer push waits for the running one and then looks up only what it left. By hand: the same for `pr`=N, or one tool's cards (dropdown) or all cards on `main`. "Analyse a tool" makes its own |
| Analyse a tool (`analyse.yml`) | By hand only | On one tool from `registry/tools.json` (dropdown): a new card if it has none, else a re-check of its newest card, or only the questions it names (same release). With the version and release inputs empty, it first looks up the tool's latest GitHub release (`tools/releases_fetch.py --latest`), so a release out since the last Update inventory run needs no typing; a tool with no GitHub release takes the newest one in `registry/releases.json`. Every later job, the card and the PR use that one release. Claude (Agent SDK, `tools/agent_run.py`, `ANTHROPIC_API_KEY`) first plans the run from the licence and readme ($2 limit; nothing runs when the licence forbids analysis); a throwaway Windows runner with no keys runs the plugins in the real game (`lab/real-game/windows/`, the demo kept in the Actions cache) and the rest in the test host (`lab/plugin-test-host/windows/`); Claude then runs `prompts/analyse-tool.md` with that evidence ($10 limit) in a job that can only read the repository, and never runs the tool itself; a job downloads the release once (`tools/fetch_release.py`: plain https links, MEGA file links and files in MEGA folders) for the Windows runner and the lookups; VirusTotal hash lookups of the release files and what 7-Zip unpacks from them run beside the Windows run (`tools/vt_release.py`; the key only in the job that reads the hashes), which also uploads the downloaded files VirusTotal has no record of when the plan's licence read is `allows` and the `upload` input is on, waiting up to 15 minutes for their scans (one not finished is recorded as pending), and the analysis answers P1 from them; a last job applies its changes, writes `vt/results.json` from the same lookups, opens a draft PR and starts Check cards on it. When an item must be held back (rule 9), there is no PR: its report is encrypted to `.github/held-items.pem` and filed as a private draft security advisory (`HELD_ITEMS_KEY`, `ADVISORY_TOKEN`) |
| Update inventory (`inventory.yml`) | Daily, after a merge that changes `registry/tools.json`, by hand (with "full" to read every mods-site post now) | refreshes the mods-site snapshots and `registry/releases.json`, reading a mods-site post in full only when the sites' listings show it changed, and every post once a week (`tools/mods_changes.py`); its summary lists tools with a release or mods-site file no card covers, and it opens a "Re-check" issue for each (once), and a "New on" issue for each new post in the mods sites' tool categories |
| Issues (`issues.yml`) | Issue opened, closed or reopened | labels a new issue by form and tool; runs the corrections check |

## Analysing a tool

1. Take the next tool from `docs/QUEUE.md` (requests first, in order).
2. Run [`prompts/analyse-tool.md`](../prompts/analyse-tool.md) with the tool's name, version and release link. It covers the licence check, hashes, method, the real-game and test-host runs, card writing and the held-back rule.
3. Run every `.dlo` in the real game (`lab/real-game/run.sh`, with a bare-demo baseline), then what the real game can't do on cue in the test host, and commit the evidence both gather under `lab/results/`, raw logs included (in "Analyse a tool", the Windows runner's evidence goes there instead). Run the commands the card's lines name from `lab/evidence/<card>/run.sh` and commit their output beside it.
4. Write `cards/<slug>-<version>.yaml`, add it to its tool's `cards` in `registry/tools.json` (newest last), and go through every feature in `registry/features.yaml` for it (prompt, step 9); run `python3 -I tools/mxbmods_fetch.py` if the tool has a mods-site page.
5. Run the checks below until they pass, open a PR; the VirusTotal workflow then runs on it by itself. Pull its commit, and fill P1 from its comment, linking each file's VirusTotal entry.

A newer release gets a new card file; the old one stays and is linked under "Earlier reports". The newest card is the tool's page (in the tools list, Compare and `<site>/<tool>/`); each earlier one keeps a page at `<site>/<tool>/<version>/`, with a line pointing to the newest, its badges and its own link-preview image.

## Building and checking

The commands are in [`CLAUDE.md`, "Checks before every push"](../CLAUDE.md#checks-before-every-push), with the tests in `tests/test_build.py`; CI runs the same ones. The build checks every card, writes `_site/` and the generated tables in `rules/`.

Never edit `_site/` or the generated tables in `rules/questions.md`, `rules/template.md` and `rules/scores.md`; edit `rules/scoring.yaml` or `rules/card.schema.json` and build again. CI fails while the tables are out of date.

## Changing a rule or a question

1. Edit `rules/scoring.yaml` (and the prose in `rules/template.md`, `questions.md` or `scores.md` if the explanation changes).
2. Run the build. It rewrites the tables, tells you which entries are missing (a cost and a tag for every Concern answer), and prints what the edit changes on each card compared with the last commit (`CHANGES_BASE` picks another; on a pull request CI uses its base branch). The build stops on a name used twice, or a Concern with no cost or no tag.
3. A new question: answer it on every card before publishing; the build refuses a card that misses one. A question that is removed or renamed can't linger: the build refuses any doc, form, the site's text or a card that still names it.
4. Add a case to `tests/test_build.py` when scores, marks or tags are set differently.
5. If the way an analysis runs changes, update `prompts/analyse-tool.md` and `authors/mxb-facts-check/SKILL.md` in the same PR.

## Handling a suggested question

It comes from the "Suggest a question" form, or from an analysis that found something no question asks. Decide it on a reason that holds for every tool. If it is taken, add it to `rules/scoring.yaml` (marks, cost, tags), answer it on every card in the same PR ("Not checked" where the existing evidence can't settle it), and close the issue with the decision. Details in `CLAUDE.md`, "Requests and corrections".

## Handling a correction

Add it to the card's `corrections` list (status `open`, its `kind` from the form: `correction`, `missing` or `context`, the questions it names); those answers then show "Under review" with its issue number. When decided, fix the line if it holds and set the status (`fixed`, `declined`, or `noted` when it is answered without a change) with the date and a reason. Details in `CLAUDE.md`, "Requests and corrections".

## Where to change what

| To change | Edit |
|---|---|
| A question's wording, a mark cell, an area rule, a tag, the VirusTotal threshold | `rules/scoring.yaml` |
| How rules are explained to readers | prose in `rules/template.md`, `rules/questions.md`, `rules/scores.md` (not the tables) |
| The ten rules | `CLAUDE.md` and `rules/template.md` together; the build refuses the page when they differ |
| What a card may hold: its header rows, report sections, categories, verdicts | `rules/card.schema.json` |
| Page layout and styles | `site/templates/`, `site/static/site.css` (then `npm run screenshots:update` in `tests/site/`) |
| The site's own text (intro, AI note, how a card is made) | `site/content.yaml` |
| The identity: wordmark, colours, badges, link previews | the colour tokens in `site/static/site.css`; `tools/wordmark.py` (then run it) for the wordmark; `site/badges.py`, `site/preview.py` for their layout |
| How an analysis runs | `prompts/analyse-tool.md`, `authors/mxb-facts-check/SKILL.md`, `CLAUDE.md` "How to analyse" |
| What the test host does | `lab/plugin-test-host/src/` (extend it, don't start over) |
| Which game demos there are (newest first), and how the run reaches a track | `lab/real-game/games.json`; a tool that needs an older one: `game_version` in `registry/tools.json` |
| Which tools come next | `docs/QUEUE.md` |
| A tool's links or its list of cards | `registry/tools.json` |
| Which features a tool is listed under | `registry/features.yaml` |
