"""Snapshot each tool's mods-site page into registry/mxb-mods.json (MX Bikes, mxb-mods.com)
and registry/gpb-mods.json (GP Bikes, gpb-mods.com).

Reads registry/tools.json. For every tool tied to a post on its game's mods site (its "mxb-mods"
or "gpb-mods" entry), it reads the post through the site's public WordPress REST API
(/wp-json/wp/v2/posts/<id>, the same API MXB App uses; both sites run the same software)
and keeps: title, link, excerpt, published and updated dates, categories.
The site shows only the page link. The excerpt is the page's own claim, kept as input for
the questions that check a tool's claims against its code, never shown as a fact.
It also checks that the post (its body, attached files or public page) still holds the "tied_by" text (a GitHub link, a file name
or a hash) that ties it to the tool; a post that no longer does is kept but marked.

A post is only read in full (post, attached files, public page) when tools/mods_changes.py's listing shows it changed
since its last read, on its day of the week, or with MODS_FULL=1; otherwise its entry is kept, with the title, link,
dates and categories the listing gives. Each entry keeps the listing's stamp of the post it was read from.

The "Update inventory" workflow runs it every day and commits any change to main.
By hand:  python3 -I tools/mxbmods_fetch.py
A file is only rewritten when a page changed, so its "fetched" date is when the text was
last seen to change. Exits 1 when a page no longer holds its tie, so the workflow fails. A post the site took down
(mods_changes.post_gone) keeps its last entry, marked "gone" with the day it was first found so, and only warns.

Rules it keeps: robots.txt is checked first; one request at a time, a second apart;
a generic User-Agent; no user or author lookups (the site forbids them, and the
registry holds each author's published name already); nothing sent but GET requests.
"""
import datetime, html, json, os, re, sys, time, urllib.error, urllib.parse, urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # mods_changes.py sits beside this file
import mods_changes  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/'
REG = ROOT + 'registry/tools.json'
SITES = mods_changes.SITES  # registry key: site; snapshot registry/<key>.json
TODAY = datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%d')
UA = mods_changes.UA
WORDS = 60


def get(site, path, params):
    url = site + path + '?' + urllib.parse.urlencode(params)
    req = urllib.request.Request(url, headers={'User-Agent': UA, 'Accept': 'application/json'})
    with urllib.request.urlopen(req, timeout=30) as r:
        data = json.load(r)
    time.sleep(1)
    return data


def page(site, url):
    assert url.startswith(site + '/'), url
    req = urllib.request.Request(url, headers={'User-Agent': UA, 'Accept': 'text/html'})
    with urllib.request.urlopen(req, timeout=30) as r:
        data = r.read().decode('utf-8', 'replace')
    time.sleep(1)
    return data


def text(h):
    t = html.unescape(re.sub(r'<[^>]+>', ' ', h))
    t = re.sub(r'\s+', ' ', t).strip()
    t = re.sub(r'\s*\[(…|&hellip;|\.\.\.)\]$', '', t)
    w = t.split(' ')
    return ' '.join(w[:WORDS]) + ('…' if len(w) > WORDS or h.rstrip().endswith('[&hellip;]</p>') else '')


def snapshot(key, site, reg):
    """Fetches the tied pages of one site. Returns the tools whose page no longer holds its tie."""
    out = ROOT + 'registry/' + key + '.json'
    tied_here = {slug: e[key] for slug, e in reg.items() if key in e and e[key]['post']}
    try:
        old = json.load(open(out))
    except (OSError, ValueError):
        old = {}
    if tied_here and not mods_changes.robots_allow(site):
        sys.exit('robots.txt of ' + site + ' does not allow ' + UA + ' to read /wp-json/; nothing fetched')
    lst = mods_changes.listing(key, reg) if tied_here else None
    posts, cats, bad, gone = {}, set(), [], []
    for slug, m in tied_here.items():
        pid = m['post']
        st = mods_changes.stamp(key, reg, lst, pid)
        prev = old.get('tools', {}).get(slug)
        if st and prev and prev.get('post') == pid and prev.get('stamp') == st and prev.get('still_tied') is not False \
                and not mods_changes.due(pid):
            # Unchanged since its last read: the listing's fields, and the excerpt and tie as read then.
            lp = lst['posts'][pid]
            cats.update(lp['categories'])
            posts[slug] = dict(prev, link=lp['link'], title=html.unescape(lp['title']['rendered']), published=lp['date_gmt'][:10],
                               updated=lp['modified_gmt'][:10], categories=lp['categories'])
            continue
        try:
            p = get(site, '/wp-json/wp/v2/posts/%d' % pid, {'_fields': 'id,status,link,title,excerpt,content,date_gmt,modified_gmt,categories'})
        except urllib.error.HTTPError as x:
            if not mods_changes.post_gone(x, lst, pid):
                raise
            # The site took the post down (made private, a draft, or deleted): its last entry is kept, marked with the
            # day it was first found gone, and the other pages are still read. A post that comes back loses the mark.
            posts[slug] = dict(prev or {'post': pid}, gone=(prev or {}).get('gone') or TODAY)
            gone.append('%s (post %d, HTTP %d)' % (slug, pid, x.code))
            continue
        media = get(site, '/wp-json/wp/v2/media', {'parent': pid, 'per_page': 100, '_fields': 'source_url'})
        tie = m.get('tied_by')
        if tie:
            # Download buttons are drawn by the page template, not the post body, so the public page is read too.
            hay = p['content']['rendered'] + ' ' + ' '.join(x['source_url'] for x in media) + ' ' + page(site, p['link'])
            tied = tie in hay
            if not tied:
                bad.append(slug)
        else:
            tied = None  # tied by the maintainer's confirmation ("confirmed"), nothing on the page to check
        cats.update(p['categories'])
        posts[slug] = {
            'post': p['id'],
            'link': p['link'],
            'title': html.unescape(p['title']['rendered']),
            'excerpt': text(p['excerpt']['rendered']),
            'published': p['date_gmt'][:10],
            'updated': p['modified_gmt'][:10],
            'categories': p['categories'],
            'still_tied': tied,
            'stamp': st,
        }
    if gone:
        print('::warning::No longer public on %s (check it and update registry/tools.json): %s' % (site, ', '.join(gone)))
    names = {}
    if cats:
        for c in get(site, '/wp-json/wp/v2/categories', {'include': ','.join(map(str, sorted(cats))), 'per_page': 100, '_fields': 'id,name'}):
            names[c['id']] = html.unescape(c['name'])
    for p in posts.values():
        p['categories'] = [names.get(c, str(c)) for c in p['categories']]
    tools = dict(sorted(posts.items()))
    if old.get('tools') == tools:
        print('No change since %s; %s left as it is' % (old.get('fetched'), os.path.relpath(out, ROOT)))
        return bad
    snap = {
        'fetched': datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%d'),
        'source': site + '/wp-json/wp/v2/posts',
        'note': "Each excerpt is quoted from the tool's " + site.split('//')[1] + " page as published, not verified.",
        'tools': tools,
    }
    with open(out, 'w') as f:
        json.dump(snap, f, indent=2, ensure_ascii=False)
        f.write('\n')
    print('%d pages saved to %s' % (len(posts), os.path.relpath(out, ROOT)))
    return bad


def main():
    reg = json.load(open(REG))
    bad = []
    for key, site in SITES.items():
        bad += snapshot(key, site, reg)
    if bad:
        print('No longer tied (check and update registry/tools.json): ' + ', '.join(bad))
        sys.exit(1)


if __name__ == '__main__':
    main()
