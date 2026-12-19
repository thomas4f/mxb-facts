# Contributing

Most help comes as issues: [request an analysis](../../issues/new?template=analyse-tool.yml), [suggest a correction](../../issues/new?template=correction.yml) (a correction, something missing, or the author's context) or [suggest a question](../../issues/new?template=question.yml). Pull requests that change a card are welcome too, under the same rules.

## Rules for a change to a card

The rules are in [`CLAUDE.md`](CLAUDE.md) ("The rules that don't bend") and [`rules/`](rules/); they aren't repeated here, so they can't drift apart. Briefly: evidence on every line, the same questions and scoring rules for every tool, neutral words, a dated "Card history" row for every change to what a card says, and a new card file for a new release.

**Security problems** you find in a tool, and **how a tool gets at creators' protected content**: report them privately to its author, not in an issue (rule 9). The same goes for a comment on an answer that reads "Details withheld (rule 9).": send it privately, so the details stay out of public issues. To reach this project privately, see [`SECURITY.md`](SECURITY.md).

## Before you push

```
pip install -r requirements.txt
python3 -I tests/test_build.py
python3 -I site/build.py
python3 -I tools/check_links.py
```

All three run in CI on every pull request, with the corrections check.

## VirusTotal

`tools/vt_lookup.py` looks up file hashes; with `--upload <folder>` it also uploads the downloads VirusTotal has no record of, within the limits in `CLAUDE.md`, "VirusTotal" (the workflows use it; run by hand, it uploads under your own key, so leave it off unless you mean to). The "Analyse a tool" run uploads the same way. It needs your own key in the `VT_API_KEY` environment variable (`--card <file>` for one card, `--all` for every card).

The "VirusTotal lookup" workflow does this with the repository secret, and uploads unless its `upload` input is turned off. It runs on its own on every pull request from this repository that adds or changes a card, and the maintainer can also start it by hand:

- On a pull request, or by hand with `pr`, it looks up the hashes of the cards that pull request adds or changes, writes the results to `vt/results.json` on the pull request's branch, starts "Check cards" there and posts the results as a comment on it (one comment, updated on each run). It looks a card up only when its files are new or changed, or its P1 is still "Not checked", and the branch's results don't cover them yet, or when one of its downloads couldn't be uploaded yet, so a push that only edits a card's text uses none of VirusTotal's quota. Pull requests from forks are skipped.
- With `tool` (pick `all` or one tool from the dropdown, which the build keeps in step with `registry/tools.json`), it looks up that tool's cards, writes the results to `vt/results.json` and commits it to `main`. Each entry has the counts, the engines that flagged the file, the scan date, the lookup date, the permalink and the run that looked it up.

How a result is quoted on a card (P1) is in [`rules/questions.md`](rules/questions.md).
