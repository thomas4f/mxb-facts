"""Make the rules release for the current rules version (rules/template.md, "Changes to these rules"; site/rules.py, RULESV).

Every rules version is a GitHub release tagged rules-<version> (rules-v10.7), made by the Publish workflow before the site is
built, so the authors' check on the site always pins a tag that exists. This script works out the version, and when no tag for
it exists yet, writes what the release holds into --out:

  notes.md                    what changed since the newest rules release before it, in the rules' own words, and whether the
                              questions and costs changed (a new rubric version) or not
  mxb-facts-rules-<v>.zip     what the authors' check reads: CLAUDE.md, rules/, prompts/analyse-tool.md and the check itself with
                              its tag and commit filled in; the same commit always gives the same bytes (fixed dates and order)
  SHA256SUMS                  the SHA-256 of every file in the zip and of the zip, as sha256sum -c reads it

It prints tag=, new= and version= lines for $GITHUB_OUTPUT. It only reads the repository and its tags: the workflow makes the
tag and the release with gh. GitHub has no action that writes release notes from a changelog table in this shape (release-drafter
and GitHub's own generated notes list pull requests, not rule changes), so the notes are made here.

Usage: python3 -I tools/rules_release.py --out DIR [--force]   (--force writes the files even when the tag exists, for a preview)
"""
import argparse, hashlib, io, os, re, subprocess, sys, zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/'
sys.path.insert(0, ROOT + 'site')
from rules import MDTXT, RUBRICV, RULESROWS, RULESTAG, RULESV, SC, rv  # noqa: E402

REPO = 'https://github.com/thomas4f/mxb-facts'
SKILLP = 'authors/mxb-facts-check/SKILL.md'


def git(*a):
    return subprocess.run(['git', '-C', ROOT, *a], capture_output=True, text=True, check=True).stdout.strip()


def released():
    # The rules versions that already have a tag, oldest first.
    tags = [t[len('rules-'):] for t in git('tag', '--list', 'rules-v*').split() if re.fullmatch(r'rules-v\d+\.\d+', t)]
    return sorted(tags, key=rv)


def absolute(md, tag):
    # The rules link to each other and to the repository with relative paths, which a release page can't follow: point them at
    # the files as they are at this tag.
    md = re.sub(r'\]\(\.\./([^)#\s]+)', lambda m: f']({REPO}/blob/{tag}/{m.group(1)}', md)
    return re.sub(r'\]\(((?:scores|questions|template)\.md|scoring\.yaml|card\.schema\.json)', lambda m: f']({REPO}/blob/{tag}/rules/{m.group(1)}', md)


def rubric_rows():
    # "Changes to this rubric" in rules/scores.md: (rubric version, date, change).
    sec = MDTXT['scores.md'].split('\n## Changes to this rubric\n', 1)[1].split('\n## ', 1)[0]
    return [(m.group(3), m.group(1), m.group(2)) for m in re.finditer(r'^\| (\d+ \w+ \d{4}) \| ((v\d+): .*) \|$', sec, re.M)]


def notes(prev, commit):
    cur = rv(RULESV)
    since = rv(prev) if prev else (cur[0], 0)
    out = [f'Rules {RULESV}, at commit [`{commit[:12]}`]({REPO}/commit/{commit}): the rules a card made from now on follows, and the '
           f'rules the [authors\' check](https://thomas4f.github.io/mxb-facts/authors/) pins.', '']
    out += ['## What changed', '', (f'Since [rules {prev}]({REPO}/releases/tag/rules-{prev}):' if prev else
            f'The first tagged rules release. The rules changes made under rubric {RUBRICV}:'), '']
    rows = [r for r in RULESROWS if r[0] and since < rv(r[0]) <= cur]
    out += [f'- **{v}** ({d}): {absolute(c, RULESTAG)}' for v, d, c in rows] or ['- No change to how we work.']
    out += ['', '## Questions and scores', '']
    new_rubrics = [r for r in rubric_rows() if since[0] < int(r[0][1:]) <= cur[0]]
    if new_rubrics:
        for v, d, c in new_rubrics:
            out.append(f'- **Rubric {v}** ({d}): {absolute(c.split(": ", 1)[1], RULESTAG)}')
        qs = [f'{i} ({"added" if x.get("added") in [r[0] for r in new_rubrics] else "changed: " + str(x.get("change", ""))})'
              for i, x in SC['questions'].items() if x.get('added') in [r[0] for r in new_rubrics] or x.get('changed') in [r[0] for r in new_rubrics]]
        if qs: out.append('- Questions: ' + ', '.join(qs) + '.')
        out.append(f'- A card made before keeps its answers and shows a question added since as "Not asked yet", at no cost, until its re-check ([questions.md]({REPO}/blob/{RULESTAG}/rules/questions.md#when-a-question-is-added-or-changed)).')
    else:
        out.append(f'Rubric {RUBRICV}, unchanged: no question, mark or cost changed in this release, so no card\'s score changes.')
    out += ['', '## Using it', '',
            f'- The authors\' check pins this release: `git -C <folder> checkout {RULESTAG}  # rules {RULESV}, commit {commit}`. '
            'Download it again from the [For authors](https://thomas4f.github.io/mxb-facts/authors/) page, or move the pin.',
            f'- `mxb-facts-rules-{RULESV}.zip` holds what the check reads; `SHA256SUMS` lists every file in it and the zip.', '']
    return '\n'.join(out)


def bundle(commit, when):
    # Fixed order, dates and modes, so the same commit always gives the same zip.
    files = ['CLAUDE.md', 'prompts/analyse-tool.md'] + sorted(git('ls-files', 'rules').splitlines())
    skill = open(ROOT + SKILLP).read().replace('{{RULES_TAG}}', RULESTAG).replace('{{RULES_VERSION}}', RULESV).replace('{{RULES_COMMIT}}', commit)
    items = [(f, open(ROOT + f, 'rb').read()) for f in files] + [(SKILLP, skill.encode())]
    stamp = tuple(int(x) for x in re.match(r'(\d+)-(\d+)-(\d+)T(\d+):(\d+):(\d+)', when).groups())
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, 'w', zipfile.ZIP_DEFLATED) as z:
        for name, data in sorted(items):
            info = zipfile.ZipInfo(name, stamp)
            info.external_attr = 0o644 << 16
            info.compress_type = zipfile.ZIP_DEFLATED
            z.writestr(info, data)
    return items, buf.getvalue()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--out', required=True)
    ap.add_argument('--force', action='store_true')
    a = ap.parse_args()
    have = released()
    new = RULESV not in have
    print(f'version={RULESV}\ntag={RULESTAG}\nnew={"true" if new else "false"}')
    if not (new or a.force): return
    commit = git('rev-parse', 'HEAD')
    when = git('log', '-1', '--format=%cI')
    prev = next((v for v in reversed(have) if rv(v) < rv(RULESV)), None)
    os.makedirs(a.out, exist_ok=True)
    open(os.path.join(a.out, 'notes.md'), 'w').write(notes(prev, commit))
    items, zipped = bundle(commit, when)
    zname = f'mxb-facts-rules-{RULESV}.zip'
    open(os.path.join(a.out, zname), 'wb').write(zipped)
    sums = [f'{hashlib.sha256(d).hexdigest()}  {n}' for n, d in sorted(items)] + [f'{hashlib.sha256(zipped).hexdigest()}  {zname}']
    open(os.path.join(a.out, 'SHA256SUMS'), 'w').write('\n'.join(sums) + '\n')


if __name__ == '__main__':
    main()
