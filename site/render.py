"""The site's pages, made from the data feed alone (api/v1/: index.json, site.json, cards/<card>.json) with the templates in
site/templates/ and the files in site/static/. Nothing here reads a card, the rules or scoring.yaml: every mark, cost, score and
word the pages show is in the feed, so the site, MXB App and a mods site all show the same thing, and a page can't know
something the feed doesn't say.

Usage: from build.py, write_pages(SITE) after the feed is written.
"""
import datetime, hashlib, json, os, re, shutil
from xml.sax.saxutils import escape as xesc
import markdown
from jinja2 import Environment, FileSystemLoader, StrictUndefined, select_autoescape
from markupsafe import Markup, escape
from icons import LICENCE as ICON_LICENCE, mask_url
from cards import ADDED, button_links, link_state, place_state
from brand import DARK, favicon, hero_html, wordmark_html
from preview import card_image, site_image, touch_icon

HERE = os.path.dirname(os.path.abspath(__file__)) + '/'
# The pages a tool's id can't take, since the site uses them for its own folders.
FOLDERS = {'api', 'assets', 'authors', 'badge', 'cards', 'compare', 'features', 'how'}
# A mark's words: a marked answer shows its verdict (Yes, No, Partly ...), every other state its label.
VERDICT_STATES = ('good', 'note', 'concern', 'major', 'malware')
# The order How it works lists the marks and states in; it must hold every state in STATES, so a new one can't be left off the page.
LEGEND_ORDER = ('good', 'note', 'concern', 'major', 'off', 'req', 'dna', 'ny', 'nc', 'held', 'na', 'malware', 'notscored')


class _NoHTML(markdown.Extension):
    # Raw HTML in Markdown is shown as text, never kept: card text holds none (cards.no_html), and this keeps it that way on the page.
    def extendMarkdown(self, md):
        md.preprocessors.deregister('html_block')
        md.inlinePatterns.deregister('html')


_MD = markdown.Markdown(extensions=['tables', 'fenced_code', _NoHTML()])


def copy_block(id, text, label='', attrs=''):
    # A code block with its Copy button (site.js copies the code by its id): every block of text to copy on the site is this one.
    # text is escaped unless it is markup already; label, when given, says what the button copies.
    return Markup(f'<div class="copy"><pre><code id="{id}"{attrs}>{escape(text)}</code></pre><button class="cpb" type="button" '
                  f'data-copy="{id}" title="Copy"><span class="vh">Copy{" " + str(escape(label)) if label else ""}</span></button></div>')


def _post(h):
    # Links to other sites open in a new tab; a table scrolls on its own on a phone and names what its headers head.
    # Card text links only to https addresses and #fragments (cards.no_html); anything else (javascript:, data:) loses its href.
    h = re.sub(r'<a href="(?!https://|#)[^"]*"', '<a', h)
    h = re.sub(r'<a href="(https?://[^"]+)"', r'<a href="\1" target="_blank" rel="noopener"', h)
    h = re.sub(r'<th(?=[ >])(?![^>]*scope)', '<th scope="col"', h)
    # A dated table (its first header is "Date") keeps each date on one line, as the Card history does.
    h = re.sub(r'<table>\s*<thead>\s*<tr>\s*<th scope="col">Date</th>.*?</table>', lambda m: re.sub(r'<tr>\s*<td>', '<tr>\n<td class="nowrap">', m.group(0)), h, flags=re.S)
    # A code block gets its Copy button (copy_block), named by its text so the same block keeps the same id.
    h = re.sub(r'<pre><code([^>]*)>(.*?)</code></pre>', lambda m: copy_block(
        'code-' + hashlib.sha256(m.group(2).encode()).hexdigest()[:8], Markup(m.group(2)), attrs=m.group(1)), h, flags=re.S)
    return h.replace('<table>', '<div class="tw"><table class="t">').replace('</table>', '</table></div>')




# Where a question ID is left as it is: inside a link, code, a fold's summary or a heading (qlinks).
QSKIP = {'a', 'code', 'pre', 'summary', 'script', 'style', 'title', 'button', 'textarea', 'h1', 'h2', 'h3'}
QVOID = {'br', 'img', 'meta', 'link', 'input', 'wbr', 'hr', 'source', 'col', 'area', 'base', 'embed', 'track'}


def qlinks(html, root, questions):
    # Wherever a page names a question ("in G2", "Counted with G2", "(P2)" in an answer, a Card history row), the ID links to
    # its row: on a card, the answer on the same page, as the key answers' "From" and the Limits already do; elsewhere, the
    # question in For authors' "What earns a Good answer". Not inside a link, code, a fold's summary or a heading, not a
    # row's own ID column, and not an answer naming itself.
    rows = set(re.findall(r'\bid="q-([^"]+)"', html))
    href = lambda q: f'#q-{q}' if q in rows else f'{root}authors/#q-{q}'
    qid = re.compile(r'\b(' + '|'.join(sorted(map(re.escape, rows | set(questions)), key=len, reverse=True)) + r')\b')
    out, stack = [], []
    for part in re.split(r'(<[^>]+>)', html):
        if part.startswith('<!') or part.startswith('<?'):
            out.append(part); continue
        m = re.match(r'<(/?)([a-zA-Z0-9]+)([^>]*)>', part)
        if m:
            close, tag, attrs = m.group(1), m.group(2).lower(), m.group(3)
            if close:
                while stack and stack.pop()[0] != tag: pass
            elif tag not in QVOID and not attrs.rstrip().endswith('/'):
                cls = re.search(r'\bclass="([^"]*)"', attrs); rid = re.search(r'\bid="q-([^"]+)"', attrs)
                stack.append((tag, (cls.group(1).split() if cls else []), rid.group(1) if rid else None))
            out.append(part); continue
        if not part or any(t in QSKIP or 'id' in c or 'vh' in c for t, c, _ in stack):
            out.append(part); continue
        own = next((r for _, _, r in reversed(stack) if r), None)
        out.append(qid.sub(lambda q, own=own: f'<a href="{href(q.group(1))}">{q.group(1)}</a>' if q.group(1) != own else q.group(1), part))
    return ''.join(out)


def costs_to_authors(text):
    # How it works shows how a score adds up, not the cost of every question: that list is For authors' "What earns a Good
    # answer" (same costs, from rules/scoring.yaml), so the generated per-question table that ends
    # rules/scores.md's "Area scores" is left out here, and how.html links that list in its place.
    t, n = re.subn(r'Each question that can be a Concern has one cost:\n\n\| ID \| Area \| Concern by default \| Cost \|\n(?:\|.*\|\n?)+',
                   '', text)
    assert n == 1, 'rules/scores.md: the per-question cost table moved; update costs_to_authors()'
    return t
def md(text):
    _MD.reset()
    return Markup(_post(_MD.convert(text or '')))


def mdi(text):
    # One line of Markdown, without the paragraph around it.
    return Markup(re.sub(r'^<p>|</p>$', '', str(md(text)).strip()))


def complete(c, html):
    # Nothing on a card goes missing on its page: every answer and every "Says vs does" claim is a row with its mark, every key
    # answer has its mark, and the page shows each area, limit, file and history row. A section a template forgets fails here,
    # not in front of a reader.
    # Each row's marks line (the row macro: id, question, then <div class="v">), read row by row so one row can't borrow another's mark.
    rows = re.findall(r'<div class="row" id="([^"]+)">\s*<(?:span|a) class="id"[^>]*>[^<]*</(?:span|a)>\s*<div class="rb">\s*<div class="q">.*?</div>\s*<div class="v">(.*?)</div>', html, re.S)
    marked = {i for i, v in rows if 'class="st ' in v}
    claims = sum(len(b['rows']) for s in c['sections'] if s['title'] == 'What it says vs what it does' for b in s['blocks'] if 'Verdict' in b.get('table', []))
    want = {'q-' + x['id'] for x in c['answers']} | {f'claim-{n}' for n in range(1, claims + 1)}
    assert want <= marked, c['card'] + ': rows without their mark on the page: ' + ', '.join(sorted(want - marked))
    keys = re.findall(r'<div class="key"><div class="hd">.*?</div>', html, re.S)
    assert len(keys) == len(c['key_answers']) and all('class="st ' in k for k in keys), c['card'] + ': a key answer without its mark'
    lims = sum(len(b['limits']) for s in c['sections'] if s['title'] == 'Limits of this analysis' for b in s['blocks'])
    for what, n, pat in (('areas', len(c['areas']), r'<details class="fold" id="a-'), ('limits', lims, r'<li id="lim-'),
                         ('files', len(c['files']), r'<code class="hash">'), ('history rows', len(c['history']), r'<td class="nowrap">')):
        assert len(re.findall(pat, html)) == n, f'{c["card"]}: the page shows {len(re.findall(pat, html))} {what}, the card has {n}'


def state_of_tools(IX, CARDS):
    # The tools list's banner: a snapshot of what every tool's newest card answers, counted here from the feed so it can't go
    # stale, and only what those answers show by default (rule 5). The words are in home.html; nothing here judges.
    newest = [CARDS[t['latest']['card']] for t in IX['tools']]
    ans = lambda c, q: next(a for a in c['answers'] if a['id'] == q)
    by_default = lambda c, q: ans(c, q)['state'] in ('concern', 'major')
    analysed = [c for c in newest if ans(c, 'P9')['state'] != 'na']
    date = max(t['latest']['analysed_iso'] for t in IX['tools'])
    return {'tools': len(newest), 'analysed': len(analysed),
            'malware': sum(1 for c in analysed if ans(c, 'P9')['verdict'] == 'Yes'),
            'sends_data': sum(1 for c in analysed if by_default(c, 'D2')),
            'game_memory': sum(1 for c in analysed if by_default(c, 'G2')),
            'date': next(t['latest']['analysed'] for t in IX['tools'] if t['latest']['analysed_iso'] == date),
            # Folding it lasts until these numbers change: a new card opens it again.
            'key': f"{date}-{len(newest)}"}


def write_pages(SITE):
    feed = SITE + 'api/v1/'
    IX = json.load(open(feed + 'index.json'))
    SITEJ = json.load(open(feed + 'site.json'))
    CARDS = {f[:-5]: json.load(open(feed + 'cards/' + f)) for f in sorted(os.listdir(feed + 'cards'))}
    STATES = {s['id']: s for s in IX['states']}
    assert set(LEGEND_ORDER) == set(STATES), 'site/render.py: LEGEND_ORDER must list every state in the feed once: ' + ', '.join(sorted(set(STATES) ^ set(LEGEND_ORDER)))
    AREAS = IX['areas']
    assert not FOLDERS & {t['id'] for t in IX['tools']}, 'a tool id is also a folder name of the site: ' + ', '.join(FOLDERS & {t['id'] for t in IX['tools']})

    env = Environment(loader=FileSystemLoader(HERE + 'templates'), autoescape=select_autoescape(['html']), undefined=StrictUndefined,
                      trim_blocks=True, lstrip_blocks=True)
    env.filters.update(md=md, mdi=mdi, costs_to_authors=costs_to_authors)

    def mark(state, words=None, cost=None, tip=None, said=False, icon_only=False, href=None):
        # One mark: the state's colour and icon, and its words. The state always comes from the feed; nothing is mapped here.
        # href: the mark links where it counts something (the tools list's "1 not checked" goes to that answer, as a tag does).
        # said: the words are an answer's verdict, so the mark's own word ("Concern") goes to screen readers and the hover only.
        s = STATES[state]
        # A number ("−25", "±0") in figures; "in T1" in the mark's own words, since it names a question, which links to its row.
        c = Markup(f' <span class="c{" cw" if cost.startswith("in ") else ""}">{escape(cost)}</span>') if cost else ''
        # icon_only: a key answer, whose text already opens with its verdict or its state ("Not allowed."); every mark there is its
        # colour and icon alone, its word for screen readers and the hover.
        if icon_only:
            return Markup(f'<span class="st {state} io" title="{escape(tip or s["label"] + ": " + s["meaning"])}"><span class="vh">{escape(s["label"])}</span></span>')
        lab = Markup(f'<span class="vh">{escape(s["label"])}: </span>') if said else ''
        el, at = ('a', f' href="{escape(href)}"') if href else ('span', '')
        return Markup(f'<{el} class="st {state}"{at} title="{escape(tip or s["label"] + ": " + s["meaning"])}">{lab}{escape(words or s["label"])}{c}</{el}>')

    def mark_cost(x, scored):
        # What a mark shows of its cost, where the tool has a score: "−25", "in T1", "±0", or nothing.
        if scored and x['cost']: return f'−{x["cost"]}'
        if scored and x['cost_note'] and x['counted_with']: return f'in {x["counted_with"]}'
        if scored and x['cost_note']: return '±0'
        return None

    def changed_marks(ch, was_scored, scored):
        # A release's changes as its marks: the answers whose mark moved (its state or the cost it shows), drawn as marks alone
        # like Compare; the answers whose mark stayed but whose verdict moved ("No" to "Partly", both a Note), in words, since
        # "Note → Note" says nothing; and how many answers show the same as before, counting those whose only change can't be
        # seen on a mark (a Note no longer counted with another answer costs nothing either way).
        # Each side as its own release draws it: a release without a score shows no costs.
        same = lambda r: (r['from']['state'], mark_cost(r['from'], was_scored)) == (r['to']['state'], mark_cost(r['to'], scored))
        moved = [r for r in ch['answers'] if not same(r)]
        worded = [r for r in ch['answers'] if same(r) and r['from']['verdict'] != r['to']['verdict']]
        return {'moved': moved, 'worded': worded, 'unchanged': ch['unchanged'] + len(ch['answers']) - len(moved) - len(worded)}

    def docs_in(pill, x, says):
        # A Concern its own docs describe (a claim that Matches names it): a document icon inside the mark, linking to the first such
        # claim on its page, with the claim's words as its hover and for screen readers. It changes no mark or cost, so it adds no
        # word to the mark. Not where the mark itself is a link (says=True: Compare, a release's changes).
        ds = x.get('docs_name') or []
        if not ds or says: return pill
        n = ds[0]['claim']; words = ' '.join(f'"{d["says"]}"' if not d['says'].startswith('"') else d['says'] for d in ds)
        cl = 'claim ' + ', '.join(str(d['claim']) for d in ds)
        # A quote ends with its source ("... (README)"): the claim's number joins it there.
        tip = f'Its docs say: {words[:-1]}, {cl})' if words.endswith(')') else f'Its docs say: {words} ({cl})'
        a = Markup(f'<a class="doc" href="#claim-{n}" title="{escape(tip)}"><span class="vh">{escape(tip)}</span></a>')
        return Markup(str(pill)[:-len('</span>')]) + a + Markup('</span>')

    def answer_mark(x, scored, says=False, word=True):
        # An answer's mark: its state's word in its colour, with what it costs where the tool has a score ("Concern −25", "in T1"
        # when another answer already counts the same behaviour, or "±0" when the cost is waived), then the verdict itself ("Yes").
        # The word is text, never only a colour or icon, and never only a hover, which a phone doesn't show.
        cost = mark_cost(x, scored)
        # Its hover: why it costs what it does where that needs saying, else what the mark means. Where the answer's own words
        # aren't beside it (says=True: Compare, a release's changes), the hover is those words, so a reader sees what this tool
        # does, not the legend. Compare shows the answer's own words too ("No", "Partly"), as every other view does; the hover holds
        # the full answer, and a tap opens it.
        tip = x['cost_note'] or None
        if says: tip = x['text_plain'] + (f' ({x["cost_note"]}.)' if x['cost_note'] else '')
        # The chip says the verdict ("No −25") in the mark's colour and icon; the mark's word ("Concern") is for screen readers
        # and the hover, and stays in the legend. Grey states and Signs of malware keep their own words, which say more.
        said = x['state'] in VERDICT_STATES and x['state'] != 'malware'
        lab = STATES[x['state']]['label']; plain_tip = tip
        tip = f'{lab}: {tip}' if tip else f'{lab}: {STATES[x["state"]]["meaning"]}'
        if said: return docs_in(mark(x['state'], x['verdict'], cost, tip, said=True), x, says)
        if not word: tip = f'{x["verdict"]}: {plain_tip}' if plain_tip else x['verdict']
        pill = docs_in(mark(x['state'], None, cost, tip), x, says)
        if not word: return pill + Markup(f'<span class="vh"> {escape(x["verdict"])}</span>')
        return pill + Markup(f' <b class="vd">{escape(x["verdict"])}</b>') if x['state'] in VERDICT_STATES else pill

    TAGMEANS = {x['label']: x['means'] for x in IX['tags']}
    def tag(t, hidden=False, base=''):
        # A tag is text and colour only (40 kinds: too many shapes to learn; the marks keep their icons). It links to the answer it comes from: on its own page (#q-ID), or on the tool's page from the tools list (base).
        cls = ('concern malware' if t.get('malware') else 'concern major' if t.get('major') else 'concern') if t['kind'] == 'concern' else t['kind']
        # Its hover says what the tag means for a player (rules/scoring.yaml, the same text Reading a card lists), so the two can't drift.
        tip = TAGMEANS[t['label']] + (' Here, only after a choice you make.' if t['kind'] == 'off_by_default' else '')
        return Markup(f'<a class="tag {cls}" href="{base}#q-{t["question"]}" title="{escape(tip)}"{" hidden" if hidden else ""}>{escape(t["label"])}</a>')

    # The visit counter (GoatCounter, no cookies) is added only to the site GitHub Pages publishes (COUNT_VISITS=1 in
    # pages.yml), so previews, tests and local builds count nothing.
    env.globals['count_visits'] = os.environ.get('COUNT_VISITS') == '1'

    # The CSS made from the feed's states and tags: each state's and tag's icon as a mask, so it takes the mark's colour.
    icon = {k: s['icon'] for k, s in STATES.items()}
    css = ['/* Made by site/render.py from the feed: one icon per state (Lucide, ISC licence, see the end of this file). */']
    css += [f'.st.{k}::before {{ -webkit-mask-image: {mask_url(v)}; mask-image: {mask_url(v)} }}' for k, v in icon.items()]
    # A comment under review (.rv): neither a state nor a tag, since it costs nothing and changes nothing until it is decided.
    css.append(f'.rv::before {{ -webkit-mask-image: {mask_url("message-square-more")}; mask-image: {mask_url("message-square-more")} }}')
    # The author's context (.cx) shares the comment icon, in grey: it is listed and puts no answer under review.
    # A newer release with no card yet (.nw): neither a state nor a tag either, since it says nothing about the release analysed.
    css.append(f'.nw::before {{ -webkit-mask-image: {mask_url("refresh-cw")}; mask-image: {mask_url("refresh-cw")} }}')
    css.append(f'.cx::before {{ -webkit-mask-image: {mask_url("message-square-more")}; mask-image: {mask_url("message-square-more")} }}')
    css += [f'.cpb {{ --i: {mask_url("copy")} }}', f'.cpb.done, .anc.done, .yes {{ --i: {mask_url("check")} }}', f'.anc {{ --i: {mask_url("link")} }}',
            f'.ic.cmt {{ --i: {mask_url("pencil")} }}', f'.ic.dsc {{ --i: {mask_url("messages-square")} }}',
            f'.fi.open {{ --i: {mask_url("code-xml")} }}', f'.fi.partly {{ --i: {mask_url("file-code")} }}', f'.fi.closed {{ --i: {mask_url("file-lock")} }}', f'.fi.extra {{ --i: {mask_url("shopping-cart")} }}', f'.fi.paid {{ --i: {mask_url("circle-dollar-sign")} }}', f'.fi.unk {{ --i: {mask_url("circle-help")} }}',
            f'.menu {{ --i: {mask_url("menu")} }}', f'.menu[aria-expanded="true"] {{ --i: {mask_url("x")} }}',
            f'.theme {{ --i: {mask_url("sun-moon")} }}', f'.theme[data-t="light"] {{ --i: {mask_url("sun")} }}', f'.theme[data-t="dark"] {{ --i: {mask_url("moon")} }}']
    css.append('/*\n' + ICON_LICENCE + '*/')
    icons_css = '\n'.join(css) + '\n'
    # Each page asks for its stylesheets and script with their content's hash (?v=), so a deploy reaches every visitor at once:
    # GitHub Pages lets a browser keep a file 10 minutes, and new pages with the old script once showed a broken tools list.
    digest = lambda b: hashlib.sha256(b).hexdigest()[:10]
    ver = {f: digest(open(HERE + 'static/' + f, 'rb').read()) for f in ('site.css', 'site.js')}
    ver['icons.css'] = digest(icons_css.encode())
    env.globals['asset'] = lambda f: f'assets/{f}?v={ver[f]}'
    env.globals.update(copy_block=copy_block, WORDMARK=Markup(wordmark_html()), HERO_LOGO=Markup(hero_html()), DARK=DARK, mark=mark, answer_mark=answer_mark, changed_marks=changed_marks, tag=tag, IX=IX, SITE=SITEJ, STATES=STATES, LEGEND_ORDER=LEGEND_ORDER, AREAS=AREAS,
                       area_name={a['id']: a['name'] for a in AREAS}, money={m['label']: m for m in IX['money']}, STATE_OF_TOOLS=state_of_tools(IX, CARDS))

    out = SITE
    def page(path, tpl, depth, **kw):
        os.makedirs(os.path.dirname(out + path), exist_ok=True)
        root = kw.pop('root', '../' * depth)
        html = qlinks(stack_tables(anchors(env.get_template(tpl).render(root=root, path=path, **kw))), root, QALL)
        # Every in-page link lands on an id that exists, once (the contents, tags, limits, "From" links).
        ids = re.findall(r'\bid="([^"]+)"', html)
        assert len(ids) == len(set(ids)), path + ': two elements share an id: ' + ', '.join(sorted({i for i in ids if ids.count(i) > 1}))
        # No markup reaches a page as text: a tag escaped by the templates' autoescape means a string was pasted into HTML. Code
        # shows its text on purpose (the HTML snippets authors copy), so what is inside <code> is left out of the check.
        esc_tags = sorted(set(re.findall(r'&lt;/?(?:span|a|b|i|em|strong|code|div|p|br)\b', re.sub(r'<code\b[^>]*>.*?</code>', '', html, flags=re.S))))
        assert not esc_tags, path + ': markup shown as text (' + ', '.join(esc_tags) + '); pass markup from a template block, text through note='
        dead = sorted(set(re.findall(r'href="#([^"]+)"', html)) - set(ids))
        assert not dead, path + ': links to anchors that don\'t exist: ' + ', '.join(dead)
        open(out + path, 'w').write(html.rstrip() + '\n')
        return html

    def stack_tables(html):
        # A table of three columns or more stacks on a phone, as Compare does (site.css, t-stack): each row becomes a panel that
        # reads top to bottom, its first cell as the title and every other cell under its column's heading, which each cell
        # carries as data-l. Two columns (a date and its change) still fit side by side and stay a table.
        def one(m):
            t = m.group(0)
            heads = [re.sub(r'<[^>]+>', '', h).strip() for h in re.findall(r'<th\b[^>]*>(.*?)</th>', (re.search(r'<thead>(.*?)</thead>', t, re.S) or [None, ''])[1], re.S)]
            if len(heads) < 3:
                return t
            t = re.sub(r'<table class="t\b', '<table class="t t-stack', t, count=1) if 't-stack' not in t[:80] else t
            def row(r):
                i = iter(heads)
                return re.sub(r'<td\b', lambda c: f'<td data-l="{escape(next(i, ""))}"', r.group(0))
            head, body = t.split('</thead>', 1)
            return head + '</thead>' + re.sub(r'<tr\b.*?</tr>', row, body, flags=re.S)
        return re.sub(r'<table class="t\b.*?</table>', one, html, flags=re.S)

    def anchors(html):
        # Every section heading with an id gets a link to itself beside it, as on GitHub (site.js copies its address when
        # clicked); folds get theirs from the fold macro, answers from their ID.
        def one(m):
            text = re.sub(r'<[^>]+>', '', m.group(3)).strip()
            return f'{m.group(1)}{m.group(3)}<a class="anc" href="#{m.group(2)}" title="Copy a link to this section"><span class="vh">Link to {escape(text)}</span></a></h2>'
        return re.sub(r'(<h2 class="(?:h2|sec-h)" id="([^"]+)">)(.*?)</h2>', one, html, flags=re.S)

    QALL = [q['id'] for q in SITEJ['questions']]

    def card_path(c):
        return f'{c["tool"]}/' if c['latest'] else f'{c["tool"]}/{c["version"]}/'
    env.globals['card_path'] = card_path

    def open_answers(card, state):
        # The answers of one state on a card ("nc", "na", "held"), in the card's order: the tools list's count of them links to
        # the first, and its hover names them all.
        return [x['id'] for x in CARDS[card]['answers'] if x['state'] == state]
    env.globals['open_answers'] = open_answers
    # The newer release a tool's pages name (the feed's "newer", newest first): one that names its version before a mods-site
    # download that names none, since both usually are the same release. None when its newest card covers the newest release.
    NEWER = {t['id']: next((n for n in t['newer'] if n['version']), t['newer'][0] if t['newer'] else None) for t in IX['tools']}
    env.globals['newer_of'] = NEWER.get

    # Where the tool is published (the tool page's "Where it's published" box): one tile per place that offers it, each
    # mods site the registry ties to it, then GitHub, as the daily inventory (registry/releases.json) last saw it. A
    # tile's status says only what the hashes or the release tag show against this card's files and version, never
    # which place the card's files came from (the card's Version row says that, in "The release analysed").
    reg_dir = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/registry/'
    def load(f):
        with open(reg_dir + f) as fh:
            return json.load(fh)
    rels = load('releases.json')['tools']
    mm = {k: load(f'{k}.json')['tools'] for k in ('mxb-mods', 'gpb-mods')}
    reg_all = load('tools.json')
    mods_sites = {'MX Bikes': ('mxb-mods', 'mxb-mods.com'), 'GP Bikes': ('gpb-mods', 'gpb-mods.com')}

    def day(d):
        return datetime.date.fromisoformat(d).strftime('%d %b %Y').lstrip('0') if d else None

    def hashes_of(src):
        return {(f.get('sha256') or '').lower() for f in src.get('files', [])} - {''}

    def places_of(t, c):
        slug = t['id']; reg = reg_all[slug]; rel = rels.get(slug, {})
        ours = {f['sha256'].lower() for f in c['files']}
        places, missing = [], []
        for k, name in mods_sites.values():
            post = mm[k].get(slug)
            if not post:
                if any(mods_sites.get(g, ('',))[0] == k for g in c['games']):
                    missing.append(name + ' page')
                continue
            # The page's address, as at the top of the feed's facts (site/feed.py, facts): never its title, which is author text.
            page = next((f['text'] for f in c['facts'] if f['label'] == name), f'[{name}]({post["link"]})')
            rows = [('Page', page), ('Updated', day(post['updated']))]
            src = rel.get(k, {}); pt = src.get('points_to')
            if hashes_of(src):  # the files its buttons offer, when it has any; else where its buttons point
                # A page that offers two editions, each a tool of its own: the other's files are covered by its cards.
                other = {f['sha256'].lower() for o, oe in reg_all.items() if o != slug and (oe.get(k) or {}).get('post') == (reg.get(k) or {}).get('post')
                         for cf in oe['cards'] for f in CARDS.get(cf[:-5], {}).get('files', [])}
                st = place_state(hashes_of(src), ours | other, c['version'], c['analysed_iso'], src.get('date'))
            elif pt:
                st = link_state(pt, reg.get('github'), c['version'])
                rows.append(('Download button', button_links(pt, reg.get('github'))))
            else:
                # Nothing to compare: the row says why.
                st = ('unknown', None)
                tried = any(f.get('hash_tried') for f in src.get('files', []))
                why = ('removed from its host' if src.get('gone_links') else "couldn't be downloaded to compare" if tried
                       else 'not compared yet' if src.get('files') else 'on a host we can\'t read' if src.get('not_read') else 'no download we could read')
                rows.append(('File', why))
            places.append({'name': name, 'rows': rows, 'state': st[0], 'version': st[1]})
        if reg.get('github'):
            src = rel.get('github', {}); v = src.get('version')
            ghtext = next((f['text'] for f in c['facts'] if f['label'] == 'GitHub'), f'[{reg["github"]}](https://github.com/{reg["github"]})')
            rows = [('Repository', ghtext)]
            if v:
                rows.append(('Newest release', (f'[{v}]({src["url"]})' if src.get('url') else v) + (f', {day(src["date"])}' if src.get('date') else '')))
            if not v:
                rows.append(('Newest release', 'none published'))
            st = place_state(hashes_of(src), ours, c['version'], c['analysed_iso'], src.get('date'), v) if v else ('none', None)
            places.append({'name': 'GitHub', 'rows': rows, 'state': st[0], 'version': st[1]})
            gh_state = st
        else:
            missing.append('GitHub repository')
            gh_state = ('unknown', None)
        for p in places:  # a mods page that sends players to GitHub's newest release says what GitHub's tile says
            if p['state'] == 'follows':
                p['state'], p['version'] = gh_state if gh_state[0] != 'none' else ('unknown', None)
        return {'places': places, 'missing': missing}
    env.globals['places_of'] = places_of

    # Tools by feature (the feed's "features"): its tools by id, and the tools whose features another tool offers too, whose
    # pages link to the others.
    # What a tool costs on Tools by feature: (icon, words, which price filter keeps it). With no Money label that settles it, M1 may
    # still say it is free to use, and then only its extras are open.
    def cost_of(t):
        money = t['latest']['result']['money']
        if money in ('Free', 'Paid', 'Paid extras'):
            return {'Free': ('', '', 'free'), 'Paid': ('paid', money, 'paid'), 'Paid extras': ('extra', 'Free, paid extras', 'paid')}[money]
        free = next(a for a in CARDS[t['latest']['card']]['answers'] if a['id'] == 'M1')['verdict'].lower() == 'no'
        return ('unk', 'Free, extras not known', 'free') if free else ('unk', 'Price not known', '')
    env.globals['cost_of'] = {t['id']: cost_of(t) for t in IX['tools']}
    env.globals['tool_by_id'] = {t['id']: t for t in IX['tools']}
    env.filters['day'] = lambda d: datetime.date.fromisoformat(d).strftime('%d %b %Y').lstrip('0')
    # The tools Tools by feature can show alone, by their own id; a version of another tool (versions_of) opens that tool's.
    env.globals['offers'] = {y['id'] for g in IX['features']['groups'] for x in g['features'] for y in x['tools']}
    env.globals['with_others'] = {y['id'] for g in IX['features']['groups'] for x in g['features'] if len(x['tools']) > 1 for y in x['tools']}

    # Where each card lives, so a link to a card file id (an old "#<card>" or "#<tool>" address included) finds its page.
    addr = {cid: card_path(c) for cid, c in CARDS.items()}
    addr.update({t['id']: t['id'] + '/' for t in IX['tools']})

    # The card images (preview.py), beside each card's badges: <version>-card.png for each card, which is also its page's link
    # preview; card.png for the tool's newest card, at an address that never changes; and a "Not analysed yet" one for each
    # release the badges have one for. The site's own preview is preview/site.png. A page's preview address carries the image's
    # hash, so a chat app that cached an older image fetches the new one.
    os.makedirs(out + 'preview', exist_ok=True)
    def image(path, data_hash):
        data, h = data_hash
        open(out + path, 'wb').write(data)
        return f'{IX["site"]}{path}?v={h}'
    env.globals['og_image'] = image('preview/site.png', site_image(IX, SITEJ))
    for t in IX['tools']:
        newest = CARDS[t['releases'][0]['card']]
        image(f'badge/{t["id"]}/card.png', card_image(newest, IX, SITEJ, newer=t['not_analysed']))
        for v in t['not_analysed']:
            for spelt in {v, v[1:] if v[:1] in 'vV' and v[1:2].isdigit() else v}:  # as published and without its v, as the badges
                image(f'badge/{t["id"]}/{spelt}-card.png', card_image(newest, IX, SITEJ, pending=spelt))

    page('index.html', 'home.html', 0, addresses=addr, added=ADDED,
         newest_first=sorted(IX['tools'], key=lambda t: (t['latest']['analysed_iso'], ADDED[t['latest']['card']]), reverse=True))
    # What the tools list's search reads inside the cards (site.js, findings): each tool's answers in plain words, its newest
    # card first, then its earlier ones, so a reader who remembers what a tool did (not which tool) finds it. Only the words the
    # cards already publish (the feed's text_plain); the script fetches it on the first search, so the list loads as before.
    # An earlier release's answer that reads as a newer one's for the same question is left out: it would only repeat it.
    def find_of(t):
        seen, rels = set(), []
        for i, r in enumerate(t['releases']):
            c = CARDS[r['card']]
            ans = [[x['id'], x['area'], x['text_plain']] for x in c['answers'] if x['text_plain'].strip() and (x['id'], x['text_plain']) not in seen]
            seen.update((x['id'], x['text_plain']) for x in c['answers'])
            rels.append([card_path(c), c['version'] if i else '', ans])
        return rels
    find = {'areas': {a['id']: a['name'] for a in AREAS}, 'tools': {t['id']: find_of(t) for t in IX['tools']}}
    os.makedirs(out + 'assets', exist_ok=True)
    with open(out + 'assets/find.json', 'w') as fh:
        json.dump(find, fh, ensure_ascii=False, separators=(',', ':'))
    for t in IX['tools']:
        for r in t['releases']:
            c = CARDS[r['card']]
            complete(c, page(card_path(c) + 'index.html', 'tool.html', card_path(c).count('/'), t=t, c=c, cards=CARDS, card_image=image(f'badge/{c["tool"]}/{c["version"]}-card.png', card_image(c, IX, SITEJ))))
    # Every card image the feed names is on the site.
    missing = [u for t in IX['tools'] for u in [t['card_image']] + [r['card_image'] for r in t['releases']] if not os.path.exists(out + u[len(IX['site']):])]
    assert not missing, 'card images the feed names but the site lacks: ' + ', '.join(missing)
    # What each tool offers, for the Compare page's features table: per feature, its tools with the games it holds for, which are
    # named only where they aren't all of the tool's.
    own = {t['id']: t['games'] for t in IX['tools']}
    offer = {'same': IX['features']['versions_of'], 'groups': [[g['name'], [[x['name'], x['what'], {y['id']: [] if y['games'] == own[y['id']] else y['games'] for y in x['tools']}] for x in g['features']]] for g in IX['features']['groups']]}
    page('compare/index.html', 'compare.html', 1, offer_data=offer, cards=[CARDS[r['card']] for t in IX['tools'] for r in t['releases']])
    page('features/index.html', 'features.html', 1)
    page('how/index.html', 'how.html', 1)
    page('authors/index.html', 'authors.html', 1)
    # The page GitHub Pages serves for an address the site doesn't have, at any depth, so its links start at the site's root.
    # It names the tool or release the address asks for when it can (site.js), from every tool's releases listed here.
    known = {t['id']: {'name': t['name'], 'newest': t['releases'][0]['version'], 'versions': {CARDS[r['card']]['version']: card_path(CARDS[r['card']]) for r in t['releases']}}
             for t in IX['tools']}
    page('404.html', '404.html', 0, root='/' + IX['site'].split('://', 1)[1].split('/', 1)[1], known=known)
    write_sitemap_and_atom(out, IX, CARDS, card_path)

    # The static files, and the icons' CSS made above.
    os.makedirs(out + 'assets', exist_ok=True)
    for f in os.listdir(HERE + 'static'):
        src = HERE + 'static/' + f
        if os.path.isdir(src): shutil.copytree(src, out + 'assets/' + f, dirs_exist_ok=True)
        else: shutil.copyfile(src, out + 'assets/' + f)
    open(out + 'assets/icons.css', 'w').write(icons_css)
    # The favicon: the wordmark's badge check (brand.py).
    open(out + 'assets/favicon.svg', 'w').write(favicon() + '\n')
    open(out + 'assets/touch-icon.png', 'wb').write(touch_icon())
    open(out + 'assets/favicon.png', 'wb').write(touch_icon(96))  # for search results, which don't show an SVG icon


def plain(text):
    # Markdown to plain text for the Atom feed: links keep their words, code its text.
    return re.sub(r'`([^`]*)`', r'\1', re.sub(r'\[([^\]]*)\]\([^)]*\)', r'\1', text))


def write_sitemap_and_atom(out, IX, CARDS, card_path):
    # sitemap.xml lists every page for search engines, each card page with the date of its last Card history row. cards.atom
    # lists every card, newest change first, so people and bots (Discord, news readers) can follow new and updated cards.
    # Both are made from the feed only, and their dates from the cards, so a build with no card change writes the same files.
    site = IX['site']
    def last(c): return max(h['date_iso'] for h in c['history'])
    cards = sorted(CARDS.values(), key=lambda c: (last(c), c['card']), reverse=True)
    urls = [(site, None)] + [(site + card_path(c), last(c)) for c in sorted(CARDS.values(), key=lambda c: c['card'])]
    urls += [(site + p, None) for p in ('features/', 'compare/', 'how/', 'authors/')]
    sm = ['<?xml version="1.0" encoding="UTF-8"?>', '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">']
    sm += [f'  <url><loc>{xesc(u)}</loc>' + (f'<lastmod>{d}</lastmod>' if d else '') + '</url>' for u, d in urls]
    open(out + 'sitemap.xml', 'w').write('\n'.join(sm + ['</urlset>']) + '\n')
    at = ['<?xml version="1.0" encoding="utf-8"?>', '<feed xmlns="http://www.w3.org/2005/Atom">',
          '  <title>MXB Facts: new and updated cards</title>', f'  <link href="{xesc(site)}"/>',
          f'  <link rel="self" href="{xesc(site)}cards.atom"/>', f'  <id>{xesc(site)}cards.atom</id>',
          f'  <updated>{last(cards[0])}T00:00:00Z</updated>', '  <author><name>MXB Facts</name></author>']
    for c in cards:
        h = sorted(c['history'], key=lambda x: x['date_iso'])
        what = 'New card' if len(h) == 1 else 'Updated card'
        text = f'{c["summary"]}. {c["result"]["label"]}. {what}, {h[-1]["date"]}: {plain(h[-1]["change"])}'
        at += ['  <entry>', f'    <title>{xesc(c["name"])} {xesc(c["version"])}: {xesc(c["result"]["label"])}</title>',
               f'    <link href="{xesc(site + card_path(c))}"/>', f'    <id>{xesc(site)}api/v1/cards/{xesc(c["card"])}.json</id>',
               f'    <published>{h[0]["date_iso"]}T00:00:00Z</published>', f'    <updated>{last(c)}T00:00:00Z</updated>',
               f'    <summary type="text">{xesc(text)}</summary>', '  </entry>']
    open(out + 'cards.atom', 'w').write('\n'.join(at + ['</feed>']) + '\n')
