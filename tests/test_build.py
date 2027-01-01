"""Tests for how site/build.py sets scores, marks and tags.

Usage: python3 -I tests/test_build.py   (exit 1 on any failure)

They load the rules (site/rules.py) and the card functions (site/cards.py), which read the
registry but no card file, then check made-up answers. Each case is a mistake a review found, kept here so
it can't come back. Add a case when you change how scores, marks or tags are set.
"""
import json
import os
import re
import sys
import urllib.error

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
sys.path.insert(0, os.path.join(ROOT, 'site'))
import rules  # noqa: E402
import cards  # noqa: E402
B = {**vars(rules), **vars(cards)}

SYM = {'+': 'good', '~': 'note', '!': 'concern'}
FAILED = []


def check(name, ok, detail=''):
    print(('ok    ' if ok else 'FAIL  ') + name + ('' if ok else '  ' + str(detail)))
    if not ok:
        FAILED.append(name)


def benign():
    """Every question answered with the verdict its table marks Good."""
    A = {}
    for q in B['QIDS']:
        v = 'Yes' if '+' in B['QMARK'][q]['Yes'] else 'No'
        A[q] = ('+', v)
    return A


def answers(A):
    """The same answers in a card's own form, for the tag functions."""
    back = {'Opt': 'Yes, not by default', 'Req': 'Yes, on request', 'NC': 'Not checked', 'NA': 'Not allowed'}
    return {'answers': {q: dict({'verdict': back.get(v, v), 'text': ''}, **({'mark': SYM[m]} if m else {})) for q, (m, v) in A.items()}}


def with_(**ch):
    A = benign()
    A.update(ch)
    return A


# Every question that can be a Concern by default costs points in its own area, and shows a critical tag.
for q in B['GCOST']:
    v = next(v for v in ('Yes', 'No', 'Partly') if '!' in B['QMARK'][q][v])
    A = with_(**{q: ('!', v)})
    if q in ('P5', 'T3', 'T4'): A.update(T3=('!', 'No'), T4=('!', 'No'))  # a traced release waives these
    g = B['scored'](A)
    check(q + ' ' + v + ' costs points in its own area', g['areas'][B['QAREA'][q]][0] < 100, g['areas'][B['QAREA'][q]])
    crit, _opt, _pos = B['tagsof'](answers(A))
    check(q + ' ' + v + ' shows a critical tag', crit, crit)

# A tool with nothing to report shows no critical tag.
A = benign()
crit, opt, _ = B['tagsof'](answers(A))
check('all-Good answers show no critical or optional tag', not crit and not opt, (crit, opt))

# A closed-source tool answers T3, T4 and T7 "No" only because it has no public source; it gets one tag for that, not four
# (no "Rebuild doesn't match" tag on a tool nobody can rebuild).
A = with_(T1=('!', 'No'), T3=('!', 'No'), T4=('!', 'No'), T7=('!', 'No'), T6=(None, 'NC'))
crit, _, _ = B['tagsof'](answers(A))
check('a closed-source tool shows "Closed source" and no rebuild, CI or licence tag', [l for l, q in crit if q[0] in 'TC'] == ['Closed source'], crit)
A = with_(T1=('!', 'Partly'), T3=('!', 'No'), T7=('!', 'No'))
crit, _, _ = B['tagsof'](answers(A))
check('a tool with public source and one closed part shows "Partly closed source" alone, not "Closed source"', [l for l, q in crit if q[0] in 'TC'] == ['Partly closed source'], crit)
A = with_(T3=('!', 'No'), T4=('!', 'No'), T7=('!', 'No'))
crit, _, _ = B['tagsof'](answers(A))
check('an open, untraced, unlicensed tool shows both tags', {'Not traced to source', 'No open-source licence'} <= {l for l, _q in crit}, crit)
# Either check traces the release (the T3 cost is waived when T4 is Yes), so the tag says nothing a matching rebuild disproves.
A = with_(T3=('~', 'No'), T4=('+', 'Yes'))
crit, _, _ = B['tagsof'](answers(A))
check('a release a matching rebuild traces isn\'t tagged "Not traced to source"', 'Not traced to source' not in {l for l, _q in crit}, crit)

# What each Concern costs, as answers show it.
L = B['charges'](with_(P2=('!', 'Yes')))
check('a P2 Concern costs 15', L.get('P2') == (15, None, False), L)
check('an optional P2 Concern costs nothing (rule 5)', 'P2' not in B['charges'](with_(P2=('!', 'Opt'))))
L = B['charges'](with_(D2=('!', 'Yes'), D3=('!', 'Yes')))
check('of two Concerns in one group, the cheaper says where it is counted', L['D3'] == (40, None, False) and L['D2'][1] == 'D3', L)

# A Concern line or table row shows the costliest of the answers it names; only optional answers show "Off by default";
# no Concern among them shows nothing; a severe one is filled.
A = with_(D2=('!', 'Yes'), G2=('!', 'Opt'))
S = B['charges'](A)
sp = B['concern_span'](['G2', 'D2'], A, S, 'T')
check('a row naming a Concern and an optional answer shows "Concern"', sp and '>Concern<' in sp[1] and 'hi' not in sp[1], sp)
sp = B['concern_span'](['G2'], A, S, 'G')
check('a row naming only an optional answer shows "Off by default"', sp and '>Off by default<' in sp[1], sp)
check('a row naming no Concern answer shows nothing', B['concern_span'](['D1'], A, S, 'D') is None)
A = with_(D3=('!', 'Yes'))
sp = B['concern_span'](['D3'], A, B['charges'](A), 'D')
check('a severe Concern is filled', sp and 'bad hi' in sp[1], sp)

# Partly is a Concern where scoring.yaml says "partly: concern" (P3, G3 and since v5 P11, D5, G2); other Partly answers are Notes.
check('P3, G3, P11, D5 and G2 Partly can only be a Concern', all(B['QMARK'][q]['Partly'] == {'!'} for q in ('P3', 'G3', 'P11', 'D5', 'G2')))
check('other Partly answers are Notes', all(B['QMARK'][q]['Partly'] == {'~'} for q in B['QIDS'] if q not in B['PARTLYC']))
check('a checked game patch (G2 Partly) costs 10 and a plain one 25', B['qcost']('G2', 'Partly') == 10 and B['qcost']('G2', 'Yes') == 25)
check("since v9 a copy of only the game's own stock files (C2 Yes) can be a Note, and any other copy a Concern", B['QMARK']['C2']['Yes'] == {'!', '~'})
check('since v9 no mark rests on what a tool says it is for', not any('stated' in c for q in B['QIDS'] for c in B['QCELL'][q].values()))
check('a port only your network reaches (D5 Partly) costs 15, a website 40', B['qcost']('D5', 'Partly') == 15 and B['qcost']('D5', 'Yes') == 40)

# A choice you make never costs points (rule 5), but shows as an optional tag.
A = with_(G2=('!', 'Opt'), P4=('~', 'Req'))
check('"Yes, not by default" costs nothing', B['scored'](A)['score'] == 100)
crit, opt, _ = B['tagsof'](answers(A))
check('"Yes, not by default" shows as an optional tag', any(q == 'G2' for _l, q in opt) and not crit, (crit, opt))

# Rule 9, protected content: only a C1-C3 Yes or Partly withholds the how, and then fully.
W = B['withheld_error']
WOK = {'verdict': 'Yes', 'text': 'For its previews, in memory only. ' + B['WITHHELD_TEXT'], 'evidence': B['WITHHELD_EV']}
check('a C1 Yes can withhold the how (rule 9)', W('C1', WOK) is None, W('C1', WOK))
check('a C1 Partly can withhold the how (rule 9)', W('C1', {**WOK, 'verdict': 'Partly'}) is None)
check('only C1 to C3 can withhold the how', W('P4', WOK) is not None)
check('a No never withholds its evidence', W('C1', {**WOK, 'verdict': 'No'}) is not None)
check('a withheld answer links no evidence', W('C1', {**WOK, 'evidence': 'Withheld (rule 9). https://example.com'}) is not None)
check('a withheld answer says so in its text', W('C1', {**WOK, 'text': 'For its previews.'}) is not None)
check('an answer with its evidence is not withheld', W('C1', {'verdict': 'Yes', 'text': 'It decrypts.', 'evidence': 'https://x'}) is None)

# Money: its label comes from M1 and M2, the first whose answers all hold; else "Not allowed" when the licence leaves them
# unsettled, or "Not checked" when one is not checked or held back.
check('Money is Free with no price', B['money'](benign()) == 'Free')
check('Money is Free when only donations are asked for', B['money'](with_(M3=('~', 'Yes'))) == 'Free')
check('Money is Paid when M1 is Yes', B['money'](with_(M1=('~', 'Yes'))) == 'Paid')
check('Money is Paid when M1 and M2 are Yes', B['money'](with_(M1=('~', 'Yes'), M2=('~', 'Yes'))) == 'Paid')
check('Money is Paid extras when M2 is Yes and M1 No', B['money'](with_(M2=('~', 'Yes'))) == 'Paid extras')
check('Money is never Free or Paid extras while M1 is unsettled', B['money'](with_(M1=(None, 'NA'), M2=('~', 'Yes'))) == 'Not allowed' and B['money'](with_(M1=(None, 'NC'))) == 'Not checked')
check('Money is never Free while M2 is unsettled', B['money'](with_(M2=(None, 'NA'))) == 'Not allowed' and B['money'](with_(M2=(None, 'NC'))) == 'Not checked')
check('Money is "Not checked" while M2 is held back', B['money'](benign(), {'M2'}) == 'Not checked')
check('Money is "Not allowed" when the licence leaves M1 unsettled', B['money'](with_(M1=(None, 'NA'))) == 'Not allowed')
check('the Money table says when each label shows', [B['money_when'](l) for l in B['MLAB']] == ['M1 is Yes', 'M1 is No and M2 is Yes', 'M1 is No and M2 is No', 'No label above applies, because the licence forbids answering M1 or M2', 'No label above applies, and M1 or M2 is not checked or held back'], [B['money_when'](l) for l in B['MLAB']])

# The "Held back" row (rule 9).
H = re.compile(B['HELD'])
check('held-back row', bool(H.match('3 items (rule 9): P3, P4')) and bool(H.match('1 item (rule 9): D3, D9')))
check('held-back row carries no dates (they are kept privately)', not H.match('1 item until 1 Jan 2030 (rule 9): D3, D9'))
check('held-back row needs question IDs', not H.match('1 item (rule 9)'))

# No word that judges slips through (rule 7).
check('the judging-word list catches "safe"', bool(re.search(r'\b(safe|spyware|shady)\b', 'this tool is safe')))

# Issue labels: the forms' own examples find their tool.
import issue_label
reg = json.load(open(os.path.join(ROOT, 'registry', 'tools.json')))
check('correction for "HoleShot 0.24.0" is labelled holeshot', issue_label.find('### Card\n\nHoleShot 0.24.0\n\n### The line\n\nD3', reg) == ('correction', 'holeshot'))
check('request for "MXB App" is labelled mxb-app', issue_label.find('### Tool name\n\nMXB App\n\n### Version\n\n1', reg) == ('analyse', 'mxb-app'))
check('a tool named with its short form in brackets is found without it', issue_label.find('### Tool name\n\nGP Bikes Content Manager\n', reg) == ('analyse', 'gpb-content-manager'))
check('an unknown tool gets no tool label', issue_label.find('### Tool name\n\nSomething New\n', reg) == ('analyse', '-'))

# A web page's release files are the ones on its own site; a runtime it links to elsewhere is not the tool's release (issue #27).
import releases_fetch
page = ('<a href="https://aka.ms/vs/16/release/vc_redist.x64.exe">VC++</a> <a href="/files/Tool-1.2.zip">zip</a> '
        '<a href="https://mega.nz/file/abc#key">mirror</a> <a href="https://mega.nz/folder/xyz#key">folder</a>')
check('a web page keeps only its own files and file-host links', releases_fetch.page_links('https://forum.example/topic?t=1', page)
      == (['https://forum.example/files/Tool-1.2.zip'], ['https://mega.nz/file/abc#key']), releases_fetch.page_links('https://forum.example/topic?t=1', page))
check('a page linking only to a runtime elsewhere has no release files', releases_fetch.page_links('https://forum.example/t', page.split(' <a href="/files')[0]) == ([], []))
_gj = releases_fetch.get_json
releases_fetch.get_json = lambda u, h=None: [
    {'tag_name': n, 'draft': False, 'prerelease': b, 'published_at': '2026-12-01T00:00:00Z', 'html_url': 'u/' + n, 'assets': []}
    for n, b in (('server-v2', False), ('app-v1.1-beta', True), ('app-v1.0', False))] if 'per_page' in u else None
check('a repository that holds several programs is read by the start of the tool\'s own tags, without pre-releases',
      releases_fetch.from_github('o/r', 'app-v')['version'] == 'app-v1.0' and releases_fetch.from_github('o/r', 'x-') is None)
releases_fetch.get_json = _gj

# The same file on GitHub and on the mods-site page is one newer release, under GitHub's version (issues #125 and #126).
rel_file = [{'name': 'Tool-1.8.0.zip', 'size': 1, 'sha256': 'ab' * 32, 'url': 'u'}]
seen = {'mxb-mods': {'version': None, 'url': 'm', 'date': '2026-11-25', 'files': [dict(rel_file[0], name='1795-tool-1.8.0.zip')]},
        'github': {'version': 'v1.8.0', 'url': 'g', 'date': '2026-11-25', 'files': rel_file}}
tool = {'name': 'Tool', 'cards': ['tool-1.7.1.yaml']}
found = releases_fetch.newer_than_card('tool', tool, [{'version': '1.7.1', 'files': [{'sha256': 'cd' * 32}]}], seen)
check('one file in two places is one newer release, under the mods-site page with the GitHub version',
      [(n['place'], n['version']) for n in found] == [('mxb-mods', 'v1.8.0')], found)
check('a card that lists the file is current', releases_fetch.newer_than_card('tool', tool, [{'version': '1.8.0', 'files': [{'sha256': 'ab' * 32}]}], seen) == [])
# Every file a mods-site page offers must be on some card of the tool: an older card counts, a GitHub release's extra file doesn't.
two = {'mxb-mods': {'version': None, 'url': 'm', 'date': '2026-12-03', 'files': [{'name': 'Tool-1.8.0.zip', 'sha256': 'ab' * 32}, {'name': 'Tool-Pro.zip', 'sha256': 'ef' * 32}]}}
check('a mods-site file no card lists is uncovered, beside one a card lists', [n['version'] for n in releases_fetch.newer_than_card(
      'tool', tool, [{'version': '1.8.0', 'files': [{'sha256': 'ab' * 32}]}], two)] == ['Tool-Pro.zip'])
check('a mods-site file an older card lists is covered', releases_fetch.newer_than_card(
      'tool', tool, [{'version': '1.7.0', 'files': [{'sha256': 'ef' * 32}]}, {'version': '1.8.0', 'files': [{'sha256': 'ab' * 32}]}], two) == [])
extra = {'github': {'version': 'v1.8.0', 'url': 'g', 'date': '2026-12-03', 'files': [{'name': 'Tool-1.8.0.zip', 'sha256': 'ab' * 32}, {'name': 'SHA256SUMS', 'sha256': '12' * 32}]}}
_reg = {'viewer': {'mxb-mods': {'post': 7, 'tied_by': 'uploads/v/viewer.zip'}}, 'conv': {'mxb-mods': {'post': 7, 'tied_by': 'uploads/v/conv/conv.zip'}},
        'solo': {'mxb-mods': {'post': 8, 'tied_by': 'x'}}}
_page = lambda: {'files': [{'name': 'viewer.zip', 'url': 'https://s/uploads/v/viewer.zip'}, {'name': 'conv.zip', 'url': 'https://s/uploads/v/conv/conv.zip'}, {'name': 'extra.zip', 'url': 'https://s/extra.zip'}]}
check('a page offering two tools\' programs gives each tool its own file and the unclaimed ones',
      [f['name'] for f in releases_fetch.own_files('conv', 'mxb-mods', _reg, _page())['files']] == ['conv.zip', 'extra.zip']
      and [f['name'] for f in releases_fetch.own_files('viewer', 'mxb-mods', _reg, _page())['files']] == ['viewer.zip', 'extra.zip']
      and len(releases_fetch.own_files('solo', 'mxb-mods', _reg, _page())['files']) == 3)
check('a mods-site file another tool on the same post lists (its other edition) is covered', releases_fetch.newer_than_card(
      'tool', tool, [{'version': '1.8.0', 'files': [{'sha256': 'ab' * 32}]}], two, [{'version': '1.1.6', 'files': [{'sha256': 'ef' * 32}]}]) == [])
check('every other tool\'s cards count, not only those tied to the same post', releases_fetch.other_cards(
      'setup', {'setup': {'cards': ['s-1.yaml'], 'mxb-mods': {'post': 1}}, 'damage': {'cards': ['d-2.yaml'], 'mxb-mods': {'post': 2}},
                'nocard': {'cards': []}}) == ['d-2.yaml'])
check('a GitHub release with a checksum file no card lists is still covered', releases_fetch.newer_than_card(
      'tool', tool, [{'version': '1.8.0', 'files': [{'sha256': 'ab' * 32}]}], extra) == [])
linked = {'mxb-mods': {'version': None, 'url': 'm', 'date': '2026-12-03', 'files': [], 'points_to': ['https://github.com/o/tool/releases/tag/v2.9.0']}}
check('a mods-site button to a release page of the tool\'s repository no card has is uncovered', [n['version'] for n in releases_fetch.newer_than_card(
      'tool', dict(tool, github='o/tool'), [{'version': '3.0.0', 'files': [{'sha256': 'ab' * 32}]}], linked)] == ['v2.9.0'])
check('a mods-site button to the release a card has is covered', releases_fetch.newer_than_card(
      'tool', dict(tool, github='o/tool'), [{'version': '2.9.0', 'files': []}], linked) == [])
# A release tagged with a word instead of its version (MXB Track Finisher 0.1.0's tag is "mxbikes", #235): its files decide.
worded = {'mxb-mods': dict(linked['mxb-mods'], points_to=['https://github.com/o/tool/releases/tag/tool']),
          'github': {'version': 'tool', 'url': 'https://github.com/o/tool/releases/tag/tool', 'date': '2026-12-19', 'files': rel_file}}
check('a mods-site button to a release whose file a card lists is covered, whatever its tag', releases_fetch.newer_than_card(
      'tool', dict(tool, github='o/tool'), [{'version': '0.1.0', 'files': [{'sha256': 'ab' * 32}]}], worded) == [])
check('a mods-site button to a release whose files no card lists is uncovered, whatever its tag', len(releases_fetch.newer_than_card(
      'tool', dict(tool, github='o/tool'), [{'version': '0.1.0', 'files': [{'sha256': 'cd' * 32}]}], worded)) > 0)
check('a place that fails beside one that was read does not fail the run', releases_fetch.blocking_failures(
      [('a', 'https://a.example/dl', 'a (dl): 403'), ('b', 'github', 'b (github): 404')], {'a'}) == ['b (github): 404'])
check('a mods-site page that fails always fails the run', releases_fetch.blocking_failures(
      [('a', 'mxb-mods', 'a (mxb-mods): 403')], {'a'}) == ['a (mxb-mods): 403'])
# A post the site took down (made private: 401, deleted: 404/410) and that its listing lacks too is gone, and no longer
# stops the daily inventory (post 5737, 17 Dec 2026); a bot check's 403, or a post still listed, still fails it.
import mods_changes
def _http(code):
    return urllib.error.HTTPError('https://mxb-mods.com/wp-json/wp/v2/posts/5', code, 'x', {}, None)
_lst = {'posts': {7: {}}}
check('a post that answers 401 and is not listed is gone', mods_changes.post_gone(_http(401), _lst, 5))
check('a deleted post (404, 410) is gone', mods_changes.post_gone(_http(404), _lst, 5) and mods_changes.post_gone(_http(410), _lst, 5))
check('a 403 is not taken as gone', not mods_changes.post_gone(_http(403), _lst, 5))
check('a post the listing still has is not gone', not mods_changes.post_gone(_http(401), _lst, 7))
check('a network error is not taken as gone', not mods_changes.post_gone(OSError('reset'), _lst, 5))


# A listing whose last page is full (exactly 100 items) stops there: WordPress answers 400 to a page past the last one.
def _listing_of(n):
    def get_page(site, path, params):
        pages = -(-n // params['per_page'])
        if params['page'] > max(pages, 1):
            raise _http(400)
        return list(range(n))[(params['page'] - 1) * params['per_page']:params['page'] * params['per_page']], pages
    return get_page


_real_get_page = mods_changes.get_page
for _n in (0, 99, 100, 101, 200):
    mods_changes.get_page = _listing_of(_n)
    try:
        _got = len(mods_changes.paged('https://mxb-mods.com', '/x', {}))
    except urllib.error.HTTPError as x:
        _got = 'HTTP %d' % x.code
    check('a listing of %d items is read whole, without asking past its last page' % _n, _got == _n)
mods_changes.get_page = _real_get_page

# A re-check issue the inventory opened is closed once its release no longer needs a card (issue #61), also while a
# newer release of the same tool is still behind (issue #145); a person's request never is.
import recheck_issues
opened = {'number': 61, 'title': 'Re-check: Tool v1.8.0', 'body': recheck_issues.OPENER + '**Tool**', 'labels': [{'name': 'analyse'}, {'name': 'tool:tool'}]}
asked = dict(opened, number=7, body='### Tool name\n\nTool')
v19 = {'name': 'Tool', 'version': 'v1.9.0'}
check('an out-of-date re-check issue is closed', [i['number'] for i in recheck_issues.out_of_date([opened, asked], [], {'tool'})] == [61])
check('an issue whose release a card now covers is closed while a newer one is behind', [i['number'] for i in recheck_issues.out_of_date([opened], [v19], {'tool'})] == [61])
check('an issue for a release still behind stays open', recheck_issues.out_of_date([opened], [dict(v19, version='v1.8.0')], {'tool'}) == [])
check('an issue of a tool with a place that could not be read stays open', recheck_issues.out_of_date([opened], [], {'other'}) == [])

# A licence that forbids only taking the tool apart allows one offline run (rule 6): the plan check lets one app through
# and refuses a second one or a test-host case.
import check_plan
run_only = {'game': 'mxbikes', 'licence': 'run-only', 'files': [{'url': 'https://example.com/a.zip', 'sha256': '0' * 64}]}
one_app = dict(run_only, apps=[{'name': 'app', 'exe': 'a.zip\\A.exe'}])


def refused(plan):
    try:
        check_plan.check(plan)
    except AssertionError:
        return True
    return False


check('a run-only licence allows one app', not refused(one_app))
check('a run-only licence refuses a second app', refused(dict(one_app, apps=one_app['apps'] * 2)))
check('a run-only licence refuses a test-host case', refused(dict(run_only, cases=[{'name': 'crash', 'args': ['--crash']}])))

# A tag's "unless" leaves it out only for the answer it names, and a mistyped one stops the build.
check('"unless" holds for its answer only', B['unless'](['T1 no'])(with_(T1=('!', 'No'))) and not B['unless'](['T1 no'])(with_(T1=('+', 'Yes'))))
check('"unless" holds for any of its answers', B['unless'](['T1 no', 'T4 yes'])(with_(T4=('+', 'Yes'))) and not B['unless'](['T1 no', 'T4 yes'])(with_(T4=('!', 'No'))))
try:
    B['unless'](['T1 maybe'])
    check('an unknown answer in "unless" stops the build', False)
except AssertionError:
    check('an unknown answer in "unless" stops the build', True)
# Text that names a removed question is caught.
check('a removed question named in text is caught', B['stale_refs']('P4 and K1 stay; G13 and K11 are gone') == ['G13', 'K11'], B['stale_refs']('P4 and K1 stay; G13 and K11 are gone'))
# Mistakes in rules/scoring.yaml stop the build.
import tempfile
def loads(text):
    with tempfile.NamedTemporaryFile('w', suffix='.yaml', delete=False) as t:
        t.write(text)
    try:
        B['load_yaml'](t.name)
        return True
    except Exception:
        return False
    finally:
        os.unlink(t.name)
check('a name used twice in one place stops the build', not loads('money:\n  Free: {means: a}\n  Free: {means: b}\n') and loads('money:\n  Free: {means: a}\n'))
check('a Partly that is a Concern needs a tag too', all(any(t[0] == q and t[1] == 'Partly' for t in B['TAGS']) for q in B['PARTLYC']))
check('"Note if only on request" comes from its field', B['ONREQ'] == {q for q, x in B['SC']['questions'].items() if x.get('note_on_request')} and B['ONREQ'])

# The card format comes from rules/card.schema.json: the header rows in its order with "Files checked" made by the build,
# and each area's answers in the report section named after it (one name per area, wherever a reader sees it).
check('"Files checked" comes right before "Analysed on"', B['HEADER'][B['HEADER'].index('Analysed on') - 1] == 'Files checked', B['HEADER'])
check('each area section holds that area\'s answers', [k for k in B['SECTIONS'].values() if k] == list(B['SC']['areas']), B['SECTIONS'])
check('each area has one name: its report section is named after it', all(B['SECTIONS'][x['name']] == k for k, x in B['SC']['areas'].items()), B['SECTIONS'])

# For authors: the "Good when" column comes from the mark table, with the condition that makes a Good answer a Note.
check('Good when P3 is "Yes"', B['goodwhen']('P3') == 'Yes')
check('Good when P1 is just the verdict, its Note condition stays in the questions table', B['goodwhen']('P1') == 'No', B['goodwhen']('P1'))
check('every question has a Good answer for authors', all(B['goodwhen'](q) for q in B['QIDS']))


# Card text reaches the page as Markdown without HTML, and links only to https addresses.
def html_refused(d):
    try:
        B['no_html']('t.yaml', d)
        return False
    except AssertionError:
        return True


check('a tag in the summary is refused', html_refused({'summary': 'A plugin <img src=x onerror=alert(1)>'}))
check('a tag in an answer is refused', html_refused({'answers': {'P2': {'text': 'Sends <script>x</script>', 'evidence': 'e'}}}))
check('a tag in the tool name is refused', html_refused({'tool': '<b>Tool</b>'}))
check('a link that isn\'t https is refused', html_refused({'answers': {'P2': {'text': 'See [this](javascript:alert(1))'}}}))
check('a reference-style link is refused (its address would skip the https check)', html_refused({'answers': {'P2': {'text': 'See [this][x]\n\n[x]: javascript:alert(1)'}}}))
check('a reference-style link in a list item or a quote is refused too', html_refused({'answers': {'P2': {'text': '- See [this][x]\n  [x]: javascript:alert(1)'}}})
      and html_refused({'answers': {'P2': {'text': '> [x]: javascript:alert(1)'}}}))
check('a Markdown image is refused', html_refused({'answers': {'P2': {'text': 'Counter ![x](https://example.com/pixel.png)'}}}))
check('< inside code, a lone < and an https link pass', not html_refused({'summary': 'Prints `#<n>`, 1 < 2, [VT](https://www.virustotal.com/gui/file/0)'}))


# A made-up card whose every answer is Good, built from the rules, so these tests need no real card.
def made_up_card():
    answers = {}
    for q in B['QIDS']:
        v = next(v for v, c in B['QCELL'][q].items() if c.startswith('Good'))
        answers[q] = {'verdict': v, 'mark': 'good', 'text': 'Made up.', 'evidence': 'https://example.com/evidence'}
    return {'tool': 'Example', 'version': '1.0', 'asked': B['RUBRICV'], 'summary': 'A made-up tool for the tests.',
            'header': {'What it is': 'A made-up tool.', 'In one line': 'A made-up tool', 'Category': B['CATS'][0], 'Author': 'Nobody (made up)',
                       'Game': 'MX Bikes', 'mxb-mods.com': 'None found', 'Homepage': 'None found', 'GitHub': 'None found',
                       'Version analysed': '1.0', 'Analysed on': '1 Jan 2026', 'Method': 'Made up: `claude-example`, medium effort.'},
            'files': [{'name': 'example.zip', 'sha256': '0' * 64}],
            'key': {k: 'No. Made up' for k, _q, _s, _src in B['KEYS']}, 'areas': {ar: 'Made up.' for ar in B['AREAN']},
            'sections': [], 'answers': answers, 'history': [{'date': '1 Jan 2026', 'change': 'Made-up card.'}]}


check('a made-up card with every answer Good passes the card checks', bool(B['check_card']('t.yaml', made_up_card())))


# A tool for another game, or for none (Game row "Other: ..."): every question about MX Bikes or GP Bikes themselves is
# "Doesn't apply", and costs nothing; on any other card those questions can't be "Doesn't apply".
def other_card(dna, game='Other: Example game'):
    d = made_up_card(); d['header']['Game'] = game
    for q in dna:
        d['answers'][q] = {'verdict': "Doesn't apply", 'text': 'Made for another game.', 'evidence': 'https://example.com/evidence'}
    if set(dna) >= {'G1', 'G2', 'G3', 'G12'}:
        d['key']['K5'] = "Doesn't apply. Made for another game"
    try:
        return B['check_card']('t.yaml', d)
    except AssertionError as e:
        return str(e)


_go = sorted(q for q, x in B['SC']['questions'].items() if x.get('game_only'))
check('an Other card answers every game question "Doesn\'t apply" and keeps its full score', isinstance(other_card(_go), dict)
      and B['scored'](other_card(_go)['A'])['score'] == 100, other_card(_go))
check('an Other card can\'t answer a game question otherwise', isinstance(other_card([q for q in _go if q != 'G2']), str))
check('an MX Bikes card can\'t answer a game question "Doesn\'t apply"', isinstance(other_card(['G2'], 'MX Bikes'), str))

# A Concern its docs describe: a claim from the tool's docs that Matches may name the Concern answers it describes; nothing else may.
def says_card(verdict, answers, mark='concern'):
    d = made_up_card()
    d['answers']['G2'].update(verdict='Yes', mark=mark)
    d['sections'] = [{'title': 'What it says vs what it does', 'blocks': [{'table': ['Claim', 'Verdict', 'Evidence'], 'rows': [
        {'Claim': '"It patches the game in memory." (README)', 'Verdict': verdict, 'Evidence': '-', 'answers': answers}]}]}]
    try:
        return B['check_card']('t.yaml', d)
    except AssertionError as e:
        return str(e)


check('a claim that Matches may name the Concern answers it describes', isinstance(says_card('Matches', ['G2']), dict), says_card('Matches', ['G2']))
check("...but a claim that doesn't match may not", 'only a claim that Matches' in str(says_card("Doesn't match", ['G2'])))
check('...nor name an answer that isn\'t a Concern', "aren't Concerns" in str(says_card('Matches', ['P2'])))
check('...nor an unknown answer', 'unknown answer' in str(says_card('Matches', ['P99'])))


# A question added after a card's analysis (rules/questions.md, "When a question is added or changed"): the card was asked an
# older rubric, so it shows that question as "Not asked yet", which costs nothing; every other question it must answer.
def asked_card(asked, drop=(), keep=True):
    d = made_up_card()
    d['asked'] = asked
    for q in drop:
        del d['answers'][q]
    try:
        return B['check_card']('t.yaml', d)
    except AssertionError as e:
        return str(e)


# The newest rubric that added questions (a later one may only change some): a card asked the one before it.
_last = max(B['QADDED'].values())
_new = sorted(q for q, n in B['QADDED'].items() if n == _last)
_prev = 'v' + str(_last - 1)
_c = asked_card(_prev, _new)
check('a card asked an older rubric may leave out the questions added since', isinstance(_c, dict), _c)
check('...and shows each as "Not asked yet", with no mark', isinstance(_c, dict) and all(_c['A'][q] == (None, 'NY') and _c['rows'][q].startswith('Not asked yet. ') for q in _new))
check('...which costs nothing and isn\'t open', isinstance(_c, dict) and not set(_new) & set(_c['SETS']))
check('...and adds no notice under the score: each such answer shows Not asked yet itself', isinstance(_c, dict) and B['scored'](_c['A'])['why'] == [])
check('a card asked the current rubric must answer every question', 'unanswered' in str(asked_card(B['RUBRICV'], _new[:1])))
check('a card asked an older rubric must still answer the questions it was asked', 'unanswered' in str(asked_card(_prev, _new + ['P1'])))
check('a card can\'t answer a question added after the rubric it was asked; it raises asked', 'raise asked' in str(asked_card(_prev)))
check('a card can\'t be asked a rubric after the current one', 'after the current' in str(asked_card('v' + str(B['RUBRICN'] + 1))))
check('every question added or changed says in which rubric, and a changed one how', all(1 < n <= B['RUBRICN'] for n in list(B['QADDED'].values()) + list(B['QCHANGED'].values())) and set(B['QCHANGE']) == set(B['QCHANGED']))

# A Yes on P9 (signs of malware) is confirmed by a second check, and only such an answer has one.
def second_refused(p9):
    d = made_up_card()
    d['answers']['P9'] = p9
    try:
        B['check_card']('t.yaml', d)
        return ''
    except AssertionError as e:
        return str(e)


_p9 = {'verdict': 'Yes', 'mark': 'concern', 'text': 'Hidden code.', 'evidence': 'e'}
check('P9 Yes without a second check is refused', 'needs its second check' in second_refused(_p9), second_refused(_p9))
_sc = 'Ran it in the test host: it wrote to the game\'s memory, `lab/results/x/host.log`.'
check('P9 Yes with a linked second check passes that check', 'second check' not in second_refused({**_p9, 'second_check': _sc}), second_refused({**_p9, 'second_check': _sc}))
check('a second check with no evidence is refused', 'links no evidence' in second_refused({**_p9, 'second_check': 'Checked again.'}))
check('a second check that repeats the first check\'s evidence is refused', 'only the first' in second_refused({**_p9, 'evidence': 'https://example.com/a', 'second_check': 'Read it again: https://example.com/a'}))
check('a second check on P9 No is refused', 'only a Yes' in second_refused({'verdict': 'No', 'mark': 'good', 'evidence': 'e', 'second_check': 'x'}))


# T2 is Yes only when a claim under "What it says vs what it does" reads "Doesn't match"; a Partly claim leaves it No.
def t2_refused(verdicts):
    d = made_up_card()
    d['answers']['T2'] = {'verdict': 'Yes', 'mark': 'concern', 'text': 'Its docs say otherwise.', 'evidence': '`lab/evidence/README.md`'}
    d['sections'] = [{'title': 'What it says vs what it does', 'blocks': [{'table': ['Claim', 'Verdict', 'Evidence'], 'rows': [{'Claim': 'c', 'Verdict': v, 'Evidence': '`lab/evidence/README.md`'} for v in verdicts]}]}]
    try:
        B['check_card']('t.yaml', d)
        return ''
    except (AssertionError, Exception) as e:
        return str(e)


check('T2 Yes with only Partly claims is refused', 'reads "Doesn' in t2_refused(['Partly']), t2_refused(['Partly']))
check('T2 Yes with a claim that reads Doesn\'t match passes that check', 'reads "Doesn' not in t2_refused(['Partly', "Doesn't match"]), t2_refused(['Partly', "Doesn't match"]))


# Rule 9: with PUBLISH=1 a card with a "Held back" row is refused; a local build still checks it.
def held_refused(publish):
    d = made_up_card()
    d['header']['Held back'] = '1 item (rule 9): D2'
    old = os.environ.get('PUBLISH')
    os.environ['PUBLISH'] = publish
    try:
        B['check_card']('t.yaml', d)
        return ''
    except (AssertionError, Exception) as e:
        return str(e)
    finally:
        if old is None: os.environ.pop('PUBLISH')
        else: os.environ['PUBLISH'] = old


check('a held card is refused when publishing', 'held' in held_refused('1').lower() and 'rule 9' in held_refused('1'), held_refused('1'))
check('a held card is not refused for its hold in a local build', 'until the hold ends' not in held_refused(''), held_refused(''))

# Rule 9: a card with the "Security problem" row is published, with one text only, and nothing else on it may hint at the problem.
def problem_refused(text=None, summary=None, **rows):
    d = made_up_card()
    d['header'].update({'Security problem': text or B['SCHEMA']['properties']['header']['properties']['Security problem']['const'], **rows})
    if summary: d['summary'] = summary
    old = os.environ.get('PUBLISH')
    os.environ['PUBLISH'] = '1'
    try:
        B['check_card']('t.yaml', d)
        return ''
    except Exception as e:
        return str(e)
    finally:
        if old is None: os.environ.pop('PUBLISH')
        else: os.environ['PUBLISH'] = old


check('a card with the Security problem row is not refused for it', 'rule 9' not in problem_refused() and 'const' not in problem_refused(), problem_refused())
check('the Security problem row takes no other text', 'was expected' in problem_refused('Some other words.'), problem_refused('Some other words.'))
check('a card never has both rule 9 rows', 'never both' in problem_refused(**{'Held back': '1 item (rule 9): D2'}))
check('nothing else on the card hints at the problem', 'hints at the problem' in problem_refused(summary='A tool. One item is held back.'), problem_refused(summary='A tool. One item is held back.'))


# Every answer links its evidence, and a line that names a command links its output.
def evidence_refused(ev):
    d = made_up_card()
    d['answers']['P2']['evidence'] = ev
    try:
        B['check_card']('t.yaml', d)
        return ''
    except AssertionError as e:
        return str(e)


check('evidence without a link is refused', 'links no evidence' in evidence_refused('Its forum post'), evidence_refused('Its forum post'))
check('a command without its output is refused', 'link its output' in evidence_refused('`objdump -p` on `x.dlo` [(here)](https://example.com/)'), evidence_refused('`objdump -p` on `x.dlo` [(here)](https://example.com/)'))


# "Tested in" names exactly the demos the card's real-game runs used (the host.log under lab/results/<card>/), from games.json.
GP = cards.GAMESPY
def tested_refused(f, row):
    d = made_up_card()
    if row: d['header']['Tested in'] = row
    try:
        B['check_card'](f, d)
        return ''
    except AssertionError as e:
        return str(e)


_e = GP.pick('mxbikes', 'beta21e'); _row = '%s, installer SHA-256 `%s`' % (_e['name'], _e['sha256'])
check('a card whose real-game runs used a demo needs its "Tested in" row', 'Tested in' in tested_refused('holeshot-0.24.2.yaml', None), tested_refused('holeshot-0.24.2.yaml', None))
check('the "Tested in" row that names the demo the runs used passes', 'Tested in' not in tested_refused('holeshot-0.24.2.yaml', _row), tested_refused('holeshot-0.24.2.yaml', _row))
_f = GP.pick('mxbikes'); _wrong = '%s, installer SHA-256 `%s`' % (_f['name'], _f['sha256'])
check('a "Tested in" row naming another demo than the runs used is refused', _f['version'] == 'beta21e' or 'Tested in' in tested_refused('holeshot-0.24.2.yaml', _wrong))
check('a card with no real-game run has no "Tested in" row', 'no "Tested in" row' in tested_refused('t.yaml', _row), tested_refused('t.yaml', _row))
check('a run takes the newest demo unless one is asked for', GP.pick('mxbikes')['version'] == GP.versions('mxbikes')[0] and GP.choose('mxbikes', 'holeshot', 'beta21e') == ('beta21e', 'asked for'))
try:
    GP.pick('mxbikes', 'beta99'); _bad = False
except AssertionError:
    _bad = True
check('a demo games.json doesn\'t list is refused', _bad)
check('a command with its output passes', evidence_refused('`objdump -p` on `x.dlo`; output: `lab/evidence/README.md`') == '')


# Corrections: an open one marks the answers it names and nothing else; a decided one needs its date and reason,
# and a fixed one its history row.
def corr(cs, history=('first card',)):
    return {'corrections': cs, 'history': [{'date': '19 Nov 2026', 'change': h} for h in history]}


def refused(d):
    try:
        B['corrections_md']('t.yaml', d)
        return False
    except AssertionError:
        return True


B['corrections_md']('t.yaml', corr([{'issue': 12, 'questions': ['D3', 'D8'], 'opened': '21 Nov 2026', 'status': 'open'}]))
check('an open correction marks the answers it names', B['CORR']['t.yaml'] == {'D3': [12], 'D8': [12]}, B['CORR'].get('t.yaml'))
B['corrections_md']('t.yaml', corr([{'issue': 9, 'questions': ['D2'], 'opened': '20 Nov 2026', 'status': 'declined', 'closed': '21 Nov 2026', 'reason': 'The evidence is for another release.'}]))
check('a declined correction marks nothing', B['CORR']['t.yaml'] == {})
check('an open correction has no reason yet', refused(corr([{'issue': 1, 'questions': ['D2'], 'opened': '20 Nov 2026', 'status': 'open', 'reason': 'x'}])))
check('a decided correction needs its date and reason', refused(corr([{'issue': 1, 'questions': ['D2'], 'opened': '20 Nov 2026', 'status': 'declined'}])))
check('a fixed correction needs a history row linking its issue', refused(corr([{'issue': 1, 'questions': ['D2'], 'opened': '20 Nov 2026', 'status': 'fixed', 'closed': '21 Nov 2026', 'reason': 'D2 fixed.'}])))
check('a correction names known questions', refused(corr([{'issue': 1, 'questions': ['Z9'], 'opened': '20 Nov 2026', 'status': 'open'}])))
check('a correction names at least one question', refused(corr([{'issue': 1, 'questions': [], 'opened': '20 Nov 2026', 'status': 'open'}])))
B['corrections_md']('t.yaml', corr([{'issue': 78, 'kind': 'context', 'questions': [], 'opened': '25 Nov 2026', 'status': 'open'}]))
check("the author's context naming no question is allowed, and marks nothing", B['CORR']['t.yaml'] == {})
B['corrections_md']('t.yaml', corr([{'issue': 78, 'kind': 'context', 'questions': ['P4'], 'opened': '25 Nov 2026', 'status': 'open'}]))
check("the author's context marks no answer under review, even one it names", B['CORR']['t.yaml'] == {})

# The comment icon fills in the comment form's card and line fields.
_l = B['correction_link']('HoleShot 0.24.0', 'D3')
check('the correction link fills in the card and the question', 'template=correction.yml' in _l and 'card=HoleShot+0.24.0' in _l and 'line=D3%3A+' in _l, _l)

# The build's list of cards (cards.card_list): from the registry alone, every card file listed once, under its own tool.
_reg = {'mod-alt': {'cards': ['mod-alt-1.0.yaml']}, 'mod': {'cards': ['mod-1.9.yaml', 'mod-1.10.yaml']}, 'queued': {'cards': []}}
_have = ['mod-1.10.yaml', 'mod-1.9.yaml', 'mod-alt-1.0.yaml']


def card_list_error(reg, files):
    try:
        cards.card_list(reg, files)
    except AssertionError as e:
        return str(e)
    return ''


check('cards are listed by tool, each tool\'s in the registry\'s order',
      cards.card_list(_reg, _have) == [('mod-1.9.yaml', 'mod'), ('mod-1.10.yaml', 'mod'), ('mod-alt-1.0.yaml', 'mod-alt')])
check('a file in cards/ that is no .yaml (an editor\'s backup) is left alone', not card_list_error(_reg, _have + ['mod-1.9.yaml~', '.DS_Store']))
check('a card file that isn\'t listed is refused', 'mod-2.0.yaml is in cards/ but not listed' in card_list_error(_reg, _have + ['mod-2.0.yaml']))
check('a listed card with no file is refused', 'mod-1.9.yaml is listed but not in cards/' in card_list_error(_reg, _have[:1] + _have[2:]))
check('a card listed twice under one tool is refused', 'listed twice: mod-1.9.yaml' in card_list_error({**_reg, 'mod': {'cards': ['mod-1.9.yaml', 'mod-1.9.yaml', 'mod-1.10.yaml']}}, _have))
check('a card listed under a tool whose slug its own tool\'s starts with is refused', 'a card of mod-alt' in card_list_error(
    {'mod': {'cards': _reg['mod']['cards'] + ['mod-alt-1.0.yaml']}, 'mod-alt': {'cards': []}}, _have))

# The corrections check: open correction issues and the cards' open corrections agree.
import check_corrections
REG = {'hs': {'cards': ['hs-1.yaml']}}
open12 = {'hs-1.yaml': {'corrections': [{'issue': 12, 'questions': ['D3'], 'opened': '21 Nov 2026', 'status': 'open'}]}}
check('an open issue on its card passes', check_corrections.check({12: 'hs'}, REG, open12) == ([], []))
check('an open issue missing from its card fails', bool(check_corrections.check({13: 'hs'}, REG, {'hs-1.yaml': {}})[0]))
check('a card listing a closed issue as open fails', bool(check_corrections.check({}, REG, open12)[0]))
check('an issue without a tool label only warns', check_corrections.check({14: None}, REG, {'hs-1.yaml': {}})[0] == [])

# Scores (rules/scores.md; numbers in rules/scoring.yaml), from made-up answers only: never tuned on a real card.
def G(**ch): return B['scored'](with_(**ch))
g = G()
check('a clean, open, traced tool scores 100', g['kind'] == 'score' and g['score'] == 100 and B['gtext'](g) == '100 / 100', g)
check('Good, Notes and behaviour behind a choice never cost points (rule 5)', G(G2=('!', 'Opt'), P4=('~', 'Req'), D1=('~', 'Yes'))['score'] == 100)
g = G(D3=('!', 'Yes'))
check('one severe finding: area 60, score 76', g['score'] == 76 and B['gtext'](g) == '76 / 100', g)
check('questions in one group count once (D2 with D3)', G(D2=('!', 'Yes'), D3=('!', 'Yes'))['score'] == 76)
check('the others in a group show where they are counted', dict((q, top) for q, _c, top, _o in G(G2=('!', 'Yes'), G3=('!', 'Yes'))['areas']['Your game'][1])['G2'] == 'G3')
check('changing only what you see online (G3 Partly) costs 10, a Yes 40, each counted with G2', G(G3=('!', 'Partly'))['areas']['Your game'][0] == 90 and G(G3=('!', 'Yes'))['areas']['Your game'][0] == 60 and G(G2=('!', 'Yes'), G3=('!', 'Partly'))['areas']['Your game'][0] == 75)
check('two severe findings in one area cost more than one in each of two areas', G(D3=('!', 'Yes'), D4=('!', 'Yes'))['score'] < G(D3=('!', 'Yes'), G3=('!', 'Yes'))['score'])
check('an area stops at 0', G(D3=('!', 'Yes'), D4=('!', 'Yes'), D5=('!', 'Yes'), D7=('!', 'Yes'))['areas']['Your data'][0] == 0)
check('a release traced by either check costs nothing for the other (T3 No, T4 Yes)', G(T3=('!', 'No'), T4=('+', 'Yes'))['score'] == 100)
check('not signed costs nothing when the release is traced', G(P5=('!', 'No'))['score'] == 100 and G(P5=('!', 'No'), T3=('!', 'No'), T4=('!', 'No'))['score'] < 100)
g = G(D3=(None, 'NC'))
check('an unchecked answer is charged its highest cost and shows a plain score, never read as Good', g['kind'] == 'score' and g['score'] == 76 and g['open'] == ['D3'] and B['gtext'](g) == '76 / 100', g)
g = G(P9=(None, 'NC'))
check('a malware check not done gives "Not scored", never a number that reads as a finding', g['kind'] == 'notscored' and B['gtext'](g) == 'Not scored' and 'malware check' in g['why'][0], g)
check('closed source costs 25, and covers the CI build and the licence it can\'t have', G(T1=('!', 'No'))['areas']['Transparency'][0] == 75 and G(T1=('!', 'No'), T6=('!', 'No'), T7=('!', 'No'))['areas']['Transparency'][0] == 75)
check('partly closed source costs what closed source does', G(T1=('!', 'Partly'), T6=('!', 'No'), T7=('!', 'No'))['score'] == G(T1=('!', 'No'))['score'])
check('an open tool still pays for no CI build and no licence', G(T6=('!', 'No'), T7=('!', 'No'))['areas']['Transparency'][0] == 90)
check('a covered answer left open costs nothing', G(T1=('!', 'No'), T6=(None, 'NC'))['score'] == G(T1=('!', 'No'))['score'])
g = B['scored'](with_(), held={'D3'})
check('a held-back answer is charged like an open one', g['score'] == 76 and g['open'] == ['D3'], g)
check('signs of malware give words in place of a score', B['gtext'](G(P9=('!', 'Yes'))) == 'Signs of malware')
g = G(D2=(None, 'NA'))
check('a licence that forbids analysis gives "Not scored" and no number', B['gtext'](g) == 'Not scored', g)
check('an answer not allowed is charged like an open one, never read as Good', g['score'] < 100, g)
check('Money never changes the score', G(M1=('~', 'Yes'), M2=('~', 'Yes'))['score'] == 100)
g = B['scored'](with_(D3=('!', 'Yes')), held={'D3'})
check('a held-back Concern is charged once', g['kind'] == 'score' and g['score'] == 76 and g['open'] == ['D3'], g)
# A tool with no score shows no area numbers either.
for _g in (G(D2=(None, 'NA')), G(P9=('!', 'Yes'))):
    _out = B['glance'](with_(), _g)
    check(f'"{B["gtext"](_g)}" shows no area numbers', all(_out[ar] == '–' for ar in _g['areas']), _out)

# Boundary cases: random mixes of every verdict (Yes, No, Partly, optional, not checked, not allowed) on every question.
# Seeded, so a failure repeats. Whatever the mix, Money gets the label M1 and M2 give, and the scores stay in range and add up.
import random
_rng = random.Random(20261121)
def _valid(q):
    # Every answer a card could give: each verdict with a mark its cell allows; "not by default" and "on request" only where
    # Yes is a Concern (a behaviour that can be switched); not checked and not allowed anywhere but Money (plain Yes or No).
    out = [(m, v) for v in ('Yes', 'No') + (() if q in B['NOPARTLY'] else ('Partly',)) for m in B['QMARK'][q][v]]
    if '!' in B['QMARK'][q]['Yes']: out += [('!', 'Opt'), ('~', 'Req')]
    if q[0] != 'M': out += [(None, 'NC'), (None, 'NA')]
    return out
_VALID = {q: _valid(q) for q in B['QIDS']}
_bad = []
for _n in range(3000):
    A = {q: _rng.choice(_VALID[q]) if _rng.random() < 0.3 else v for q, v in benign().items()}
    _m = B['money'](A)
    _want = 'Paid' if A['M1'][1] == 'Yes' else {'Yes': 'Paid extras', 'No': 'Free'}[A['M2'][1]]
    if _m != _want: _bad.append(('Money', _m, _want, A['M1'], A['M2']))
    g = B['scored'](A)
    if g['kind'] not in ('score', 'notscored', 'malware') or not all(0 <= x[0] <= 100 for x in g['areas'].values()): _bad.append(('score', g['kind'], g['score']))
    # One more Concern by default never raises the score.
    _q = _rng.choice([q for q in B['GCOST'] if A[q][0] == '+' and '!' in B['QMARK'][q]['Yes']] or [None])
    if _q and B['scored']({**A, _q: ('!', 'Yes')})['score'] > g['score']: _bad.append(('more concerns scored higher', _q))
    # Less evidence never scores better: an answer set to "not checked" never raises the score.
    _q = _rng.choice([q for q in B['GCOST'] if A[q][1] not in ('NC', 'NA')] or [None])
    if _q and B['scored']({**A, _q: (None, 'NC')})['score'] > g['score']: _bad.append(('less evidence scored higher', _q))
    # The costs an area shows add up to what it lost (unless it stopped at 0).
    for ar, (sc, items) in g['areas'].items():
        if sc > 0 and 100 - sc != sum(c for _q2, c, top, _o in items if not top): _bad.append(('shown costs do not add up', ar, sc, items))
    if len(_bad) > 5: break
check('3000 random mixes of verdicts give a consistent Money label and scores, and scores that add up', not _bad, _bad[:5])

# How marks and states are shown (STATES in rules.py): a presentation of the scoring, never a change to it.
sys.path.insert(0, os.path.join(ROOT, 'site'))
import icons  # noqa: E402
ST = B['STATES']
check('every mark, state and result has a label, classes, a Lucide icon and a meaning, and no two share classes or icons',
      all(len(x) == 4 and all(x) and x[2] in icons.LUCIDE for x in ST.values())
      and len({x[1] for x in ST.values()}) == len(ST) and len({x[2] for x in ST.values()}) == len(ST))
check('the grey states are never shown as a Concern', all('bad' not in ST[k][1].split() for k in ('off', 'req', 'nc', 'held', 'na', 'dna')))


def shown(q, mk, v, A=None):
    A = {**(A or benign()), q: (mk, v)}
    return B['state_of'](B['concern_span']([q], A, B['charges'](A), q[0])[1])


_sev = [q for q, c in B['GCOST'].items() if q != B['GSC']['malware'] and not isinstance(c, dict) and c >= B['GT']['severe']]
_low = [q for q, c in B['GCOST'].items() if not isinstance(c, dict) and c < B['GT']['severe'] and q not in B['GCOVER']]
check('a Concern at the severe cost shows as Major, a cheaper one as Concern', all(shown(q, '!', 'Yes') == 'major' for q in _sev) and _low
      and all(shown(q, '!', 'Yes' if '!' in B['QMARK'][q]['Yes'] else 'No') == 'concern' for q in _low), (_sev, _low))
check('P3 Partly costs its own, lower cost and shows as Concern', B['qcost']('P3', 'Partly') < B['GT']['severe'] and shown('P3', '!', 'Partly') == 'concern')
check('"Yes, not by default" shows Off by default and "Yes, on request" On request, both costing nothing',
      shown(_sev[0], '!', 'Opt') == 'off' and shown(_sev[0], '!', 'Req') == 'req'
      and B['scored']({**benign(), _sev[0]: ('!', 'Opt')})['score'] == 100 == B['scored']({**benign(), _sev[0]: ('!', 'Req')})['score'])
_A = {**benign(), 'T1': ('!', 'No'), 'T6': ('!', 'No')}
check('a covered Concern keeps its Concern mark at no cost', shown('T6', '!', 'No', _A) in ('concern', 'major') and B['scored'](_A)['areas']['Transparency'][0] == 75)
check('signs of malware is its own result, never an ordinary Major', B['scored']({**benign(), 'P9': ('!', 'Yes')})['kind'] == 'malware' and shown('P9', '!', 'Yes') == 'malware')

# partly_means: the question table's Partly cell gives the meaning, and so does every Partly answer on a card (site/feed.py).
_pm = {q: x['partly_means'] for q, x in B['SC']['questions'].items() if x.get('partly_means')}
check('partly_means shows in the Partly cell of the question table', _pm and all(B['partly_cell'](B['SC']['questions'][q]).endswith(': ' + m) for q, m in _pm.items()), _pm)
check('no question text holds its own Partly definition', not any('(Partly' in x['text'] for x in B['SC']['questions'].values()))
# names: K5 must say "gets around" while G12 is a Concern, so getting around a game check isn't hidden behind a memory change.
def _key5(text, **ch):
    A = with_(**ch)
    rows = {q: '{' + (A[q][0] or ' ') + '} ' + {'Opt': 'Yes, not by default', 'Req': 'Yes, on request'}.get(A[q][1], A[q][1]) + '. x' for q in A}
    d = {'key': {k: 'No. x' for k, *_r in B['KEYS']}}
    d['key']['K5'] = text
    try:
        B['key_answers']('test', d, rows, A, B['charges'](A), set())
        return True
    except AssertionError:
        return False
check('K5 must name G12 while it is a Concern', not _key5('Yes; it patches memory.', G2=('!', 'Yes'), G12=('!', 'Yes'))
      and _key5('Yes; it patches memory and gets around a check.', G2=('!', 'Yes'), G12=('!', 'Yes'))
      and _key5('Yes; it patches memory.', G2=('!', 'Yes')))
# v3: changing the game's own files is counted under P4 only, so P7 never repeats it.
check('P7 is a Concern only for content you did not pick', 'changes the game' not in B['SC']['questions']['P7']['yes_mark'])

# Every page shows an answer's state and cost as the feed gives them (site/feed.py: answer_state, answer_cost),
# so the branches no card reaches yet can't drift apart: signs of malware, a held-back Note, an open answer, a grouped answer.
import feed  # noqa: E402
_A = with_(P9=('!', 'Yes'))
check('a confirmed P9 Yes shows as Signs of malware', feed.answer_state('P9', _A, B['charges'](_A), set()) == 'malware', feed.answer_state('P9', _A, B['charges'](_A), set()))
_A = with_(D2=('~', 'Yes'))
check('a held-back answer marked Note stays a Note', feed.answer_state('D2', _A, B['charges'](_A, {'D2'}), {'D2'}) == 'note')
_A = with_(P2=(None, 'NC'))
check('an open answer costs its highest cost', feed.answer_cost('P2', _A, B['charges'](_A)) == (B['maxcost']('P2'), None, True), feed.answer_cost('P2', _A, B['charges'](_A)))
_A = with_(D2=('!', 'Yes'), D3=('!', 'Yes'))
check('a grouped answer costs nothing and names where it is counted', feed.answer_cost('D2', _A, B['charges'](_A)) == (0, 'D3', False), feed.answer_cost('D2', _A, B['charges'](_A)))
check('the feed\'s AI note is rule 8\'s words from site/content.yaml, in plain text', feed.ai_note().startswith('Claude, an AI, does the analysis from a public prompt'))
_says = feed.sections_out([{'title': 'What it says vs what it does', 'blocks': [{'table': ['Claim', 'Verdict', 'Evidence'], 'rows': [
    {'Claim': 'a', 'Verdict': 'Matches', 'Evidence': '-'}, {'Claim': 'b', 'Verdict': 'Partly, as far as checked', 'Evidence': '-'}, {'Claim': 'c', 'Verdict': "Doesn't match", 'Evidence': '-'}]}]}])
check('the feed gives each "Says vs does" verdict the state the page draws it as', [r['verdict_state'] for r in _says[0]['blocks'][0]['rows']] == ['good', 'note', 'concern'])
check('the feed accepts a malware state', 'malware' in feed.SCHEMA['$defs']['state']['enum'])

# Every page shows what its card holds: render.complete refuses a page where an answer or a "Says vs does" claim lost its mark,
# the bug that once left the claims grey (site/render.py).
import render  # noqa: E402
_c = {'card': 't-1', 'answers': [{'id': 'P1'}], 'key_answers': [], 'areas': [], 'files': [], 'history': [],
      'sections': [{'title': 'What it says vs what it does', 'blocks': [{'table': ['Claim', 'Verdict', 'Evidence'], 'rows': [{}]}]}]}
_row = lambda i, mark: (f'<div class="row" id="{i}"><span class="id">{i}</span><div class="rb"><div class="q">Q</div>'
                       f'<div class="v">{'<span class="st good">Good</span>' if mark else 'Good'}</div></div></div>')
def _refused(html):
    try: render.complete(_c, html)
    except AssertionError: return True
    return False
check('a page with every mark passes the completeness check', not _refused(_row('q-P1', 1) + _row('claim-1', 1)))
check('a claim drawn without its mark fails the completeness check', _refused(_row('q-P1', 1) + _row('claim-1', 0)))
check('an answer left off the page fails the completeness check', _refused(_row('claim-1', 1)))
check('a row without a mark can\'t borrow the next row\'s', _refused(_row('claim-1', 0) + _row('q-P1', 1)))

# A question ID in a page's text links to that question (render.qlinks): to its answer on the same card, else to For authors;
# never inside a link or code, never the row's own ID column, never an answer naming itself, and the mark's "in G2" too.
_ql = render.qlinks('<div class="row" id="q-G2"><span class="id">G2</span><p>Counted with G3, not G2 (<code>G3</code>, <a href="#x">G3</a>)</p></div>'
                    '<div class="row" id="q-G3"><span class="st note">Partly <span class="c cw">in G2</span></span><p>See P9.</p></div>', '../', ['G2', 'G3', 'P9'])
check('a question ID in a card\'s text links to its answer', 'Counted with <a href="#q-G3">G3</a>' in _ql)
check('the mark\'s "in G2" links to the answer it is counted with', '<span class="c cw">in <a href="#q-G2">G2</a></span>' in _ql)
check('an ID without a row on the page links to For authors', 'See <a href="../authors/#q-P9">P9</a>.' in _ql)
check('an answer naming itself, its ID column, code and links stay as they are',
      'not G2 (' in _ql and '<span class="id">G2</span>' in _ql and '<code>G3</code>' in _ql and '<a href="#x">G3</a>' in _ql)

# "Marked by the rule" shows only where the rule's condition set the mark, not on every answer whose rule has one.
_q = next(q for q, cells in feed.QCELL.items() for v, r in cells.items() if r and r.startswith('Good; Note if'))
_v = next(v for v, r in feed.QCELL[_q].items() if r and r.startswith('Good; Note if'))
check('a Good answer under a "Good; Note if" rule gets no rule note', feed.rule_note(_q, '{x} ' + _v, 'good') is None)
check('a Note under a "Good; Note if" rule names the rule', (feed.rule_note(_q, '{x} ' + _v, 'note') or '').startswith('Marked by the rule: Good; Note if'))

# "Not analysed yet" badges (rules/scores.md, "Badge"): only for a release dated after the newest card, under both spellings.
_pv = B['pending_versions']
check('a newer release with no card gets "Not analysed yet" badges, with and without its v', _pv({'3.0.4'}, '2026-11-24', {'github': {'version': 'v3.0.5', 'date': '2026-11-30'}}) == ['3.0.5', 'v3.0.5'])
check('a release that has a card, written with a v, gets none', _pv({'3.0.4'}, '2026-11-24', {'github': {'version': 'v3.0.4', 'date': '2026-11-30'}}) == [])
check('a release dated on or before the newest card gets none (an old or lagging entry)', _pv({'0.24.2'}, '2026-11-24', {'github': {'version': 'v0.23.0', 'date': '2026-10-01'}, 'mxb-mods': {'version': '0.25', 'date': '2026-11-24'}}) == [])
check('a release with no date, or a version that is not one, gets none', _pv({'1.0'}, '2026-11-24', {'a': {'version': '1.1'}, 'b': {'version': '../x', 'date': '2026-12-01'}, 'c': None}) == [])

# The tool's newest badges (badges.NEWEST, beside card.png): not pinned, so they name the release they scored, and a newer one
# with no card yet; pinned badges keep the score alone.
import badges  # noqa: E402
_G = {'kind': 'score', 'score': 90}
check('a newest badge names the release it scored', badges._msg(_G, ('1.37.0', [])) == '1.37.0 · ' + rules.gtext(_G))
check('a newest badge names a newer release with no card yet', badges._msg(_G, ('1.37.0', ['1.37.1'])).endswith('· 1.37.1 not analysed yet'))
check('a pinned badge shows the score alone', badges._msg(_G, None) == rules.gtext(_G))
check('the newest shield and endpoint carry the same words', json.loads(badges.badge_json('1.37.0', _G, ('1.37.0', ['1.37.1'])))['message'] == badges._msg(_G, ('1.37.0', ['1.37.1'])) and '1.37.1 not analysed yet' in badges.shield('flat', _G, 't', '', ('1.37.0', ['1.37.1'])))

# The "newer release" notice (cards.newer_releases): the weekly run's rule, dated after the newest card, a hash for a mods-site post.
_nr = B['newer_releases']
_gh = {'version': 'v3.0.5', 'date': '2026-11-30', 'url': 'https://github.com/a/b/releases/tag/v3.0.5', 'files': [{'sha256': 'AB' * 32}]}
check('a newer GitHub release is named by its version, without its v', [(n['version'], n['where'], n['date']) for n in _nr({'3.0.4'}, {'cd' * 32}, '2026-11-24', {'github': _gh})] == [('3.0.5', 'GitHub', '30 Nov 2026')])
check('a release whose file a card lists gets no notice, whatever its version says', _nr({'3.0.4'}, {'ab' * 32}, '2026-11-24', {'github': _gh}) == [])
check('a release that has a card, written with a v, gets no notice', _nr({'3.0.5'}, set(), '2026-11-24', {'github': _gh}) == [])
check('a release dated on or before the newest card gets no notice', _nr({'3.0.4'}, set(), '2026-11-30', {'github': _gh}) == [])
_mm = {'version': None, 'date': '2026-11-30', 'url': 'https://www.mediafire.com/file/x', 'via': 'https://mxb-mods.com/x/', 'files': [{'sha256': 'ef' * 32}]}
check('a mods-site download with a new file is named as a newer download, linking its post', [(n['version'], n['where'], n['url']) for n in _nr({'1.0'}, {'cd' * 32}, '2026-11-24', {'mxb-mods': _mm})] == [(None, 'mxb-mods.com', 'https://mxb-mods.com/x/')])
check('a mods-site page with one file no card lists, beside one it lists, gets a notice', len(_nr({'1.0'}, {'cd' * 32}, '2026-11-24', {'mxb-mods': {**_mm, 'files': [{'sha256': 'cd' * 32}, {'sha256': 'ef' * 32}]}})) == 1)
check('a mods-site file on another tool\'s card for the same post gets no notice', _nr({'1.0'}, {'cd' * 32}, '2026-11-24', {'mxb-mods': {**_mm, 'files': [{'sha256': 'cd' * 32}, {'sha256': 'ef' * 32}]}}, {'ef' * 32}) == [])
check('a mods-site download with no hash (Mega, Drive) gets no notice', _nr({'1.0'}, set(), '2026-11-24', {'mxb-mods': {**_mm, 'files': [{'sha256': None}]}}) == [])

# A place's status on a tool page ("Where it's published", cards.place_state and link_state): only hashes prove a release is
# the one analysed; a version tag says only the number.
_ps, _ls = B['place_state'], B['link_state']
_A, _C = 'aa' * 32, 'cc' * 32
check('a place whose every hashed file the card lists is the release analysed', _ps({_A}, {_A, _C}, '1.0', '2026-11-20', '2026-11-01') == ('same', None))
check('a release under the card\'s tag with a file the card doesn\'t list (a checksum) is the release analysed', _ps({_A, 'bb' * 32}, {_A}, '1.0', '2026-11-20', '2026-11-01', 'v1.0') == ('same', None))
check('other hashed files dated after the analysis are newer, named without the v', _ps({'bb' * 32}, {_A}, '1.0', '2026-11-20', '2026-11-30', 'v1.1') == ('newer', '1.1'))
check('other hashed files dated before the analysis are older', _ps({'bb' * 32}, {_A}, '1.0', '2026-11-20', '2026-11-01', 'v0.9') == ('older', '0.9'))
check('without hashes, the card\'s own version is the release analysed', _ps(set(), {_A}, '1.0', '2026-11-20', '2026-11-01', 'v1.0') == ('same', None))
check('without hashes, a version compares by its numbers (1.10 after 1.9)', _ps(set(), {_A}, '1.9', '2026-11-20', '2026-11-01', 'v1.10') == ('newer', '1.10'))
check('without hashes, a lower version is older', _ps(set(), {_A}, '3.0.0', '2026-11-20', '2026-12-01', 'v2.9.0') == ('older', '2.9.0'))
check('without hashes or a version, it can\'t tell', _ps(set(), {_A}, '1.0', '2026-11-20', '2026-11-30') == ('unknown', None))
check('a mods page linking another repository can\'t tell', _ls(['https://github.com/x/other/releases/latest'], 'a/b', '1.0') == ('unknown', None))
check('a mods page linking the newest release follows GitHub', _ls(['https://github.com/A/B/releases/latest'], 'a/b', '1.0') == ('follows', None))
check('a mods page linking the card\'s tag is the release analysed', _ls(['https://github.com/a/b/releases/tag/v1.0'], 'a/b', '1.0') == ('same', None))
check('a mods page linking a lower tag is older', _ls(['https://github.com/a/b/releases/download/v0.9/x.zip'], 'a/b', '1.0') == ('older', '0.9'))
check('a mods page linking the repository follows GitHub, whose newest release it shows first', _ls(['https://github.com/a/b'], 'a/b', '1.0') == ('follows', None))
check('a mods page with buttons for an old repository and the card\'s tag is the release analysed', _ls(['https://github.com/x/old/releases/download/V1.1/a.zip', 'https://github.com/a/b/releases/download/V1.0/b.zip'], 'a/b', '1.0') == ('same', None))
check('a mods page\'s buttons are named by what they point at, never linked', B['button_links'](['https://github.com/a/b/releases/latest/download/x.exe', 'https://github.com/a/b/releases/download/v1.3.0/x.zip', 'https://github.com/x/y'], 'a/b')
      == "GitHub's newest release, GitHub release 1.3.0, another GitHub repository")

# The daily inventory keeps a release it has read before, and hashes again only what it must (releases_fetch).
_today = releases_fetch.TODAY
_old = (__import__('datetime').date.fromisoformat(_today) - __import__('datetime').timedelta(days=releases_fetch.RECHECK_DAYS)).isoformat()
_drive = lambda **f: {'date': None, 'version': None, 'files': [{'name': None, 'size': None, 'url': 'https://drive/x', **f}]}
check('a reader that gives no size compares only what it gives', releases_fetch.same_files({'date': None, 'version': None, 'files': [{'name': 'a.zip', 'size': 5}]}, _drive()))
check('a file never hashed is hashed', releases_fetch.unhashed(_drive(sha256=None), _drive()))
check('a file whose hashing failed today is not tried again', not releases_fetch.unhashed(_drive(sha256=None, hash_tried=_today), _drive()))
check('a file whose hashing failed RECHECK_DAYS ago is tried again', releases_fetch.unhashed(_drive(sha256=None, hash_tried=_old), _drive()))
check('a Drive file hashed today is kept', not releases_fetch.stale(_drive(sha256=_A, hashed=_today), _drive()))
check('a Drive file hashed RECHECK_DAYS ago is hashed again', releases_fetch.stale(_drive(sha256=_A, hashed=_old), _drive()))
check('a file whose reader gives a size is never hashed again for age', not releases_fetch.stale(_drive(sha256=_A, hashed=_old), {'date': '2026-11-01', 'version': None, 'files': [{'name': 'a', 'size': 5, 'url': 'u'}]}))

# The daily inventory reads a mods-site page again only when the site's listing shows its post changed (mods_changes).
import mods_changes  # noqa: E402
_mreg = {'t': {'mxb-mods': {'post': 70, 'tied_by': 'x.zip'}}, 'u': {'mxb-mods': {'post': 71, 'tied_by': 'y.zip'}}}
_lst = {'posts': {70: {'id': 70, 'link': 'https://mxb-mods.com/t/', 'modified_gmt': '2026-12-10T10:30:49', 'categories': [56],
                       'title': {'rendered': 'T'}, 'date_gmt': '2026-11-28T18:47:36'},
                  71: {'id': 71, 'link': 'https://mxb-mods.com/u/', 'modified_gmt': '2026-12-01T00:00:00', 'categories': [22],
                       'title': {'rendered': 'U'}, 'date_gmt': '2026-11-01T00:00:00'},
                  72: {'id': 72, 'link': 'https://mxb-mods.com/n/', 'modified_gmt': '2026-12-12T00:00:00', 'categories': [55],
                       'title': {'rendered': 'New &amp; shiny'}, 'date_gmt': '2026-12-12T00:00:00'}},
        'in_tool_categories': {70, 72},
        'files': {70: [('https://mxb-mods.com/x.zip', '2026-12-10T10:27:22')], 71: [('https://mxb-mods.com/y.zip', '2026-12-01T00:00:00')]},
        'by_url': {'https://mxb-mods.com/x.zip': '2026-12-10T10:27:22', 'https://mxb-mods.com/y.zip': '2026-12-01T00:00:00'}}
_st = mods_changes.stamp('mxb-mods', _mreg, _lst, 70)
check('a post\'s stamp is its last update, its attached files and its tie', _st == {'modified': '2026-12-10T10:30:49', 'files': 1,
      'files_modified': '2026-12-10T10:27:22', 'tied_by': ['x.zip']}, _st)
check('a file of another tied post that a button offers is in the stamp', mods_changes.stamp('mxb-mods', _mreg, _lst, 70, ['https://mxb-mods.com/y.zip'])['files'] == 2)
check('a post the listing no longer finds has no stamp (it is read in full, and fails)', mods_changes.stamp('mxb-mods', _mreg, _lst, 99) is None)
_lst2 = dict(_lst, files={70: [('https://mxb-mods.com/x.zip', '2026-12-13T08:00:00')]}, by_url={})
check('a file replaced on the post changes its stamp', mods_changes.stamp('mxb-mods', _mreg, _lst2, 70) != _st)
check('a new tie changes the stamp', mods_changes.stamp('mxb-mods', {'t': {'mxb-mods': {'post': 70, 'tied_by': 'z.zip'}}}, _lst, 70) != _st)
_d0 = __import__('datetime').date(2026, 12, 13)
check('every post is read in full once a week, a seventh of them each day',
      all(sum(mods_changes.due(p, _d0 + __import__('datetime').timedelta(days=d)) for d in range(7)) == 1 for p in range(70, 84)))
os.environ['MODS_FULL'] = '1'
check('MODS_FULL=1 reads every post in full', mods_changes.due(71, _d0) and mods_changes.due(72, _d0))
del os.environ['MODS_FULL']
check('a post in the tool categories that is neither tied nor skipped is new, wherever the listing found it',
      [(n['post'], n['title']) for n in releases_fetch.untracked(_mreg, {'mxb-mods': _lst})] == [(72, 'New & shiny')])
_prev = {'source': 'mxb-mods', 'version': None, 'date': '2026-12-10', 'url': 'https://mxb-mods.com/t/', 'stamp': _st,
         'files': [{'name': 'x.zip', 'size': 5, 'sha256': _A, 'url': 'https://mxb-mods.com/x.zip', 'button': 'https://mxb-mods.com/x.zip'},
                   {'name': 'T.exe', 'size': 7, 'sha256': _A, 'url': 'https://github.com/o/t/releases/latest/download/T.exe',
                    'button': 'https://github.com/o/t/releases/latest/download/T.exe'}],
         'points_to': ['https://github.com/o/t'], 'not_read': ['https://forum.example/t']}
_heads = []
_fh = releases_fetch.file_head
releases_fetch.file_head = lambda u: _heads.append(u) or {'name': 'T.exe', 'size': 8, 'sha256': None, 'url': u}
_r = releases_fetch.refresh_mods_site('mxb-mods', _prev, _lst['posts'][70])
releases_fetch.file_head = _fh
check('an unchanged page keeps its files on the site and reads every button off the site again, where it points',
      _heads == ['https://github.com/o/t/releases/latest/download/T.exe'] and [(f['name'], f['size'], f['sha256']) for f in _r['files']]
      == [('x.zip', 5, _A), ('T.exe', 8, None)] and _r['points_to'] == _prev['points_to'] and _r['not_read'] == _prev['not_read'], _r)
check('a kept entry takes the new stamp, and only then is a new entry', releases_fetch.with_stamp(_prev, {'stamp': _st}) is _prev
      and releases_fetch.with_stamp(_prev, {'stamp': None})['stamp'] is None and _prev['stamp'] == _st)

# A tool's discussion (discussions.tool_threads): the oldest Tools thread titled with its name, comments and replies counted.
import discussions  # noqa: E402
_th = [{'title': 'Pitbox', 'url': 'u1', 'category': {'slug': 'tools'}, 'comments': {'totalCount': 2, 'nodes': [{'replies': {'totalCount': 3}}, {'replies': {'totalCount': 0}}]}},
       {'title': 'pitbox ', 'url': 'u2', 'category': {'slug': 'tools'}, 'comments': {'totalCount': 9, 'nodes': []}},
       {'title': 'MaXHUD', 'url': 'u3', 'category': {'slug': 'general'}, 'comments': {'totalCount': 1, 'nodes': []}}]
discussions._post = lambda token, v: {'discussions': {'nodes': _th, 'pageInfo': {'hasNextPage': False, 'endCursor': None}}}
os.environ['GITHUB_TOKEN'] = 'x'
check('a tool\'s thread is the oldest Tools one with its title, counting comments and replies; another category is not its thread',
      discussions.tool_threads('https://github.com/o/r/', {'Pitbox': 'Pitbox', 'MaXHUD': 'MaXHUD'}) == {'Pitbox': {'url': 'u1', 'comments': 5}})
check('a renamed tool keeps the thread started under its earlier name',
      discussions.tool_threads('https://github.com/o/r/', {'Pit Box': 'Pit Box', 'Pitbox': 'Pit Box'}) == {'Pit Box': {'url': 'u1', 'comments': 5}})
def _fail(token, v): raise OSError('down')
discussions._post = _fail
check('when GitHub does not answer, the threads are unread (None, so "Discuss" links the list) and the build goes on', discussions.tool_threads('https://github.com/o/r/', {'Pitbox': 'Pitbox'}) is None)
_pages = {None: {'nodes': [_th[2]], 'pageInfo': {'hasNextPage': True, 'endCursor': 'c1'}}, 'c1': {'nodes': [_th[1]], 'pageInfo': {'hasNextPage': False, 'endCursor': None}}}
discussions._post = lambda token, v: {'discussions': _pages[v['after']]}
check('threads are read page by page, so one on a later page is found', discussions.tool_threads('https://github.com/o/r/', {'Pitbox': 'Pitbox'}) == {'Pitbox': {'url': 'u2', 'comments': 9}})
del os.environ['GITHUB_TOKEN']
check('without a token, discussions are not read', discussions.tool_threads('https://github.com/o/r/', {'Pitbox': 'Pitbox'}) is None)

# The rules version (rules.rules_version): the last row's version under this rubric, or <rubric>.0 once the rubric moves on;
# every row from the first versioned one has a version, counting up by one, so a release can't be skipped or left unnamed.
_md = lambda *rows: '\n## Changes to these rules\n\n| Rules | Date | Change |\n|---|---|---|\n' + '\n'.join(f'| {v} | 1 Dec 2026 | {c} |' for v, c in rows) + '\n'


def _rver(md, rubric):
    try: return rules.rules_version(rules.rules_rows(md), rubric)
    except AssertionError: return None


check('the rules version is the last row\'s, and rows before the first versioned one need none',
      _rver(_md(('', 'old'), ('v10.1', 'a'), ('v10.2', 'b')), 'v10') == 'v10.2')
check('a new rubric version with no rules change since is <rubric>.0', _rver(_md(('v10.1', 'a'), ('v10.2', 'b')), 'v11') == 'v11.0')
check('the first rules change under a new rubric is .1', _rver(_md(('v10.2', 'b'), ('v11.1', 'c')), 'v11') == 'v11.1')
check('a row without its version after a versioned one is refused', _rver(_md(('v10.1', 'a'), ('', 'b')), 'v10') is None)
check('a skipped or repeated rules version is refused', _rver(_md(('v10.1', 'a'), ('v10.3', 'b')), 'v10') is None
      and _rver(_md(('v10.1', 'a'), ('v10.1', 'b')), 'v10') is None and _rver(_md(('v10.2', 'a'), ('v11.2', 'b')), 'v11') is None)
check('a rules version newer than the rubric is refused', _rver(_md(('v11.1', 'a'),), 'v10') is None)
check('the rules version is compared by number, not as text', rules.rv('v10.12') > rules.rv('v10.7') and rules.rv('v11.0') > rules.rv('v10.12'))

# Tools by feature (registry/features.yaml).
_ev = 'lab/evidence/holeshot-0.25.0/run.sh'
_src = 'https://github.com/LeadingTrendTechnologies/HoleshotHUD/blob/f61d82ee1484182534e40d2defa3464f3dd78db1/README.md#L1'
_new = {'a': ('holeshot-0.25.0.yaml', True), 'b': ('b-1.yaml', False), 'b-alt': ('b-alt-1.yaml', True), 'c': ('c-1.yaml', True)}
_ft = {'read': {'all': '2026-12-31', 'a': '2026-01-01'}, 'versions_of': {'b-alt': 'b'}, 'groups': [{'name': 'G', 'features': [{'name': 'Lap times, delta', 'what': 'w', 'tools': ['a', {'b': ['MX Bikes']}]}]}],
       'checked': {'a': {'card': 'holeshot-0.25.0.yaml', 'confirmed': {'Lap times, delta': _ev}}, 'b': {'card': 'b-1.yaml'}}}


def _refused(tools=None, name='Other', carded=('a', 'b', 'b-alt', 'c'), **checked):
    # The list above with one more feature and tool c gone through, or with other entries under checked.
    raw = {**_ft, 'groups': [{'name': 'G', 'features': _ft['groups'][0]['features'] + ([{'name': name, 'what': 'w', 'tools': tools}] if tools is not None else [])}],
           'checked': {k: v for k, v in {**_ft['checked'], **({'c': {'card': 'c-1.yaml'}} if 'c' in (tools or []) else {}), **checked}.items() if v}}
    try:
        cards.load_features(raw, {k: _new[k] for k in carded})
    except AssertionError:
        return True
    return False


_two = ('a', 'b', 'b-alt')
_g, _same, _read = cards.load_features(_ft, {k: _new[k] for k in _two})
check('a feature gets its address from its name, and its tools their games', _g[0]['features'][0]['id'] == 'lap-times-delta'
      and _g[0]['features'][0]['tools'] == [{'id': 'a', 'games': None}, {'id': 'b', 'games': ['MX Bikes']}], _g)
check('a tool with a card in no feature is refused; another build of a listed one is not', _refused(['a'], name='Third') and not _refused(['c'], name='Third'))
check('a feature with an unknown tool, none, one twice, or another build of a listed one is refused',
      _refused(['x']) and _refused([]) and _refused(['a', 'a']) and _refused(['b-alt']) and not _refused(['a'], carded=_two))
check('a tool has the day its page was read: its own, or the one for all', _read == {'a': '2026-01-01', 'b': '2026-12-31'}, _read)
check('two features with one address are refused', _refused(['c'], name='Lap times delta'))
check('a listed tool must have been gone through for its newest card, and no other tool is under checked',
      _refused(carded=_two, a={'card': 'holeshot-0.24.2.yaml'}) and _refused(carded=_two, b=None) and _refused(carded=_two, **{'b-alt': {'card': 'b-alt-1.yaml'}}) and not _refused(carded=_two))
check('a confirmed feature is one the tool is listed in, and shown by its own card\'s evidence or source at a commit it names',
      all(_refused(carded=_two, a={'card': 'holeshot-0.25.0.yaml', 'confirmed': x}) for x in (
          {'Other': _ev}, {}, {'Lap times, delta': 'lab/evidence/holeshot-0.25.0/no-such-file'}, {'Lap times, delta': 'lab/evidence/holeshot-0.24.2/run.sh'},
          {'Lap times, delta': 'lab/evidence/holeshot-0.25.0/../../../README.md'}, {'Lap times, delta': _src.replace('f61d82ee1484182534e40d2defa3464f3dd78db1', 'main')},
          {'Lap times, delta': _src.replace('f61d82ee', '00000000')}, {'Lap times, delta': 1}))
      and not _refused(carded=_two, a={'card': 'holeshot-0.25.0.yaml', 'confirmed': {'Lap times, delta': _src}}))
check('a tool its card shows does none of these jobs stands under checked alone, with why', not _refused(c={'card': 'c-1.yaml', 'none': 'why'})
      and _refused(c={'card': 'c-1.yaml', 'none': ''}) and _refused(c={'card': 'c-1.yaml'}) and _refused(['c'], c={'card': 'c-1.yaml', 'none': 'why'})
      and _refused(c={'card': 'c-0.yaml', 'none': 'why'}))
check('a tool whose licence forbids analysis has nothing confirmed', _refused(carded=_two, b={'card': 'b-1.yaml', 'confirmed': {'Lap times, delta': _src}}))

# The tools list puts the card published last first among those analysed on one day.
_log = '@300\n\ncards/b-1.yaml\n@200\n\ncards/a-1.yaml\ncards/b-1.yaml\n'
check('a card is dated by the commit that first added it, and one not committed yet is the newest',
      B['cards_added'](_log, ['a-1', 'b-1', 'c-1']) == {'a-1': 200, 'b-1': 200, 'c-1': 201}, B['cards_added'](_log, ['a-1', 'b-1', 'c-1']))

print(f'{len(FAILED)} failed' if FAILED else 'all passed')
sys.exit(1 if FAILED else 0)
