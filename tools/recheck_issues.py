#!/usr/bin/env python3
"""Open a re-check issue for each release newer than its tool's card, unless one is already open, and close the ones
that are out of date.

Usage: python3 -I tools/recheck_issues.py <newer.json>   (written by tools/releases_fetch.py with NEWER_OUT set)

Each issue is titled "Re-check: <tool name> <version>" and labelled "analyse" and "tool:<slug>", like a request from the
"Analyse a tool" form, so it joins the queue the same way (CLAUDE.md, "Requests and corrections"). An open issue with the
same title means it was opened before, so nothing is opened twice. A re-check issue this script opened is closed, with
a comment, once every place its tool publishes was read and its release no longer needs a card: a card covers it now,
or no place offers it any more (a newer release has its own issue). It also opens a "New on <site>: <title> (post <id>)" issue for each post in a mods site's tool
categories that the registry doesn't list yet (new_posts), and closes it once the post is listed. Needs GH_TOKEN and GITHUB_REPOSITORY (the workflow sets
them). Release names and versions come from the places a tool publishes: they are passed to gh as arguments and a body
file, never through a shell.
"""
import json
import os
import subprocess
import sys
import tempfile


def gh(*args):
    return subprocess.run(['gh', *args, '--repo', os.environ['GITHUB_REPOSITORY']], capture_output=True, text=True, check=True).stdout


# The first line of every issue this script opens; only those are ever closed by it.
OPENER = 'The daily "Update inventory" run found a release of '


def title(n):
    """The title of the re-check issue for a release newer than its tool's card."""
    return f'Re-check: {n["name"]} {n["version"]}'.strip()


def out_of_date(issues, newer, complete):
    """The open issues this script opened whose release no longer needs a card: every place of its tool was read
    (complete) and none still lists that release (newer). A tool with a place that couldn't be read keeps its issues."""
    wanted = {title(n) for n in newer}
    return [i for i in issues if i['body'].startswith(OPENER) and i['title'] not in wanted
            and any(label['name'].removeprefix('tool:') in complete for label in i['labels'] if label['name'].startswith('tool:'))]


def main(path):
    data = json.load(open(path))
    newer, complete = data['newer'], set(data['complete'])
    issues = json.loads(gh('issue', 'list', '--state', 'open', '--label', 'analyse', '--limit', '500', '--json', 'number,title,body,labels'))
    for i in out_of_date(issues, newer, complete):
        gh('issue', 'close', str(i['number']), '--reason', 'completed', '--comment',
           'Closed by the daily "Update inventory" run: this release no longer needs a card. A card covers it now, or no '
           'place the tool publishes offers it any more; a newer release has its own issue.')
        print('closed #%d: %s' % (i['number'], i['title']))
    titles = {i['title'] for i in issues}
    new_posts(data.get('untracked'), titles)
    if not newer:
        print('No release is newer than its card.')
        return 0
    for slug in sorted({n['tool'] for n in newer}):
        gh('label', 'create', 'tool:' + slug, '--color', 'ededed', '--description', 'Issues about this tool', '--force')
    gh('label', 'create', 'analyse', '--color', 'd4c5f9', '--force')
    for n in newer:
        t = title(n)
        if t in titles:
            print('already open: ' + t)
            continue
        body = (OPENER + f'**{n["name"]}** with a file that none of its cards list '
                f'(newest card `cards/{n["card"]}`, version {n["card_version"]}).\n\n'
                f'- Where: {n["place"]}\n- Version or file: {n["version"]}\n' + (f'- Date: {n["date"]}\n' if n['date'] else '')
                + (f'- Link: {n["url"]}\n' if n['url'] else '')
                + '\nA newer release gets a new card; the old one stays. Opened automatically; the release details above are what '
                  'the release page says, not a finding.\n')
        with tempfile.NamedTemporaryFile('w', suffix='.md', delete=False) as f:
            f.write(body)
        try:
            print(gh('issue', 'create', '--title', t, '--body-file', f.name, '--label', 'analyse', '--label', 'tool:' + n['tool']).strip())
        finally:
            os.unlink(f.name)
        titles.add(t)
    return 0


# The first line of every "new post" issue; only those are ever closed by new_posts.
POSTS_OPENER = 'The daily "Update inventory" run found a post in the tool categories of '


def new_posts(posts, titles):
    """Opens a "New on <site>: <title>" issue for each post in a mods site's tool categories that the registry neither
    ties to a tool nor lists in registry/mods-posts-skipped.json, and closes one this script opened once its post is in
    either. posts is None when the categories couldn't be listed: then nothing is closed."""
    if posts is None:
        return
    open_ = json.loads(gh('issue', 'list', '--state', 'open', '--search', 'in:title "New on"', '--limit', '500', '--json', 'number,title,body'))
    wanted = {f'New on {p["site"]}.com: {p["title"]} (post {p["post"]})': p for p in posts}
    for i in open_:
        if i['body'].startswith(POSTS_OPENER) and i['title'] not in wanted:
            gh('issue', 'close', str(i['number']), '--reason', 'completed', '--comment',
               'Closed by the daily "Update inventory" run: the post is now in registry/tools.json or registry/mods-posts-skipped.json.')
            print('closed #%d: %s' % (i['number'], i['title']))
    if wanted:
        gh('label', 'create', 'analyse', '--color', 'd4c5f9', '--force')
    for title, p in wanted.items():
        if title in titles or any(i['title'] == title for i in open_):
            continue
        body = (POSTS_OPENER + f'{p["site"]}.com that the registry doesn\'t list.\n\n- Page: {p["url"]}\n- Posted: {p["date"]}\n\n'
                'If it is a tool (anything that runs: a plugin, an app, a script or installer), add it to `registry/tools.json`, '
                'and it joins the queue. If it isn\'t (a setup, a paint, sound or model files, a web app), add its post to '
                '`registry/mods-posts-skipped.json` with why. Either way this issue then closes itself. Opened automatically; '
                'the title is the page\'s own, not a finding.\n')
        with tempfile.NamedTemporaryFile('w', suffix='.md', delete=False) as f:
            f.write(body)
        try:
            print(gh('issue', 'create', '--title', title, '--body-file', f.name, '--label', 'analyse').strip())
        finally:
            os.unlink(f.name)
        titles.add(title)


if __name__ == '__main__':
    sys.exit(main(sys.argv[1]))
