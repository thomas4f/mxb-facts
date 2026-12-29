"""Which tied mods-site posts changed since the inventory last read them, from a few listing requests per site.

tools/mxbmods_fetch.py and tools/releases_fetch.py used to read every tied post, its attached files and its public page
on every run: about 230 requests a day to mxb-mods.com and gpb-mods.com, most of them for pages that hadn't changed. The
mxb-mods.com owner asked not to have the site crawled that hard. So each run first lists, per site, in one or two
requests each:

- every post in the tool categories (TOOL_CATEGORIES), and every tied post filed anywhere else (by ID, so a post filed
  under Bikes or moved out of the tool categories is still followed): its link, title, dates and categories;
- every file (not image) attached to a tied post, with the time it was last changed.

A post's stamp() is its last update, its attached files and the tied_by text the registry ties it by. Only a post whose
stamp differs from the one stored with the last read of it is read again in full (its post, its page and its files), and
every post is read in full once a week anyway (due(): a seventh of the posts each day, by post ID), so a change the
stamp can't see (a page template, a field the site changes without updating the post) shows within a week. A post the
listing no longer finds (removed, or no longer public) is read in full too, which fails as it did before. Categories
come from the listing every day: a post's categories can change without its last update moving (Performance Lab, moved
from Bikes to Tools, 3 Dec 2026).

What a download button points at off the site (GitHub, Mega, MediaFire, Google Drive) can change while the post
doesn't: a GitHub "latest" link names a new file under the same address (CoreMX, Heightmap Studio, HoleShot, Pitbox,
Dec 2026). tools/releases_fetch.py reads those links again every day straight from where they point, without the page.

With MODS_FULL=1 in the environment, every post is read in full, as before (the workflow's "full" input).
Requests here are GET only, one at a time, a second apart, with the inventory's User-Agent, after robots.txt.
"""
import datetime, json, os, time, urllib.error, urllib.parse, urllib.request, urllib.robotparser

SITES = {'mxb-mods': 'https://mxb-mods.com', 'gpb-mods': 'https://gpb-mods.com'}  # registry key: site
UA = 'mxb-facts-fetch/1.0'
# The categories of each mods site where tools are posted (by ID: mxb-mods.com Tools, Plugins, Code Mods, Other > Others
# and Tweaks; gpb-mods.com Plugins and Tools). Every post in them is either tied to a tool in registry/tools.json or
# listed in registry/mods-posts-skipped.json with why it isn't one; any other is new, and the inventory says so.
TOOL_CATEGORIES = {'mxb-mods': [55, 56, 609, 567, 130], 'gpb-mods': [31, 32]}
WEEK = 7
POST_FIELDS = 'id,link,title,date_gmt,modified_gmt,categories'


def get_page(site, path, params):
    """One page of a listing and how many pages the site says it has (WordPress's X-WP-TotalPages header)."""
    req = urllib.request.Request(site + path + '?' + urllib.parse.urlencode(params),
                                 headers={'User-Agent': UA, 'Accept': 'application/json'})
    with urllib.request.urlopen(req, timeout=60) as r:
        data, pages = json.load(r), int(r.headers['X-WP-TotalPages'])
    time.sleep(1)
    return data, pages


def robots_allow(site):
    """Whether a mods site's robots.txt lets the inventory read its public API (asked before anything else there).
    It is read with the inventory's User-Agent (gpb-mods.com refuses Python's own)."""
    rp = urllib.robotparser.RobotFileParser()
    req = urllib.request.Request(site + '/robots.txt', headers={'User-Agent': UA})
    with urllib.request.urlopen(req, timeout=30) as r:
        rp.parse(r.read().decode('utf-8', 'replace').splitlines())
    time.sleep(1)
    return rp.can_fetch(UA, site + '/wp-json/wp/v2/posts') and rp.can_fetch(UA, site + '/wp-json/wp/v2/media')


def paged(site, path, params):
    """Every item of a listing. Asking for a page after the last one is answered with an error (400), so the last page
    is told by the site's own count, not by a page being short: the last page can be full (100 files, 29 Dec 2026)."""
    out, page, pages = [], 1, 1
    while page <= pages:
        got, pages = get_page(site, path, dict(params, per_page=100, page=page))
        out += got
        page += 1
    return out


def tied_posts(key, reg):
    """{post ID: [tied_by of each tool tied to it]} for one site."""
    out = {}
    for e in reg.values():
        m = e.get(key) or {}
        if m.get('post'):
            out.setdefault(m['post'], []).append(m.get('tied_by') or '')
    return out


def listing(key, reg):
    """One site's posts and attached files, as described above: {'posts': {id: post}, 'in_tool_categories': {id},
    'files': {post id: [(source_url, modified_gmt)]}, 'by_url': {source_url: modified_gmt}}."""
    site = SITES[key]
    tied = sorted(tied_posts(key, reg))
    posts = {p['id']: p for p in paged(site, '/wp-json/wp/v2/posts', {'categories': ','.join(map(str, TOOL_CATEGORIES[key])),
                                                                       '_fields': POST_FIELDS})}
    in_cats = set(posts)
    rest = [p for p in tied if p not in posts]
    for i in range(0, len(rest), 100):
        posts.update({p['id']: p for p in paged(site, '/wp-json/wp/v2/posts', {'include': ','.join(map(str, rest[i:i + 100])),
                                                                                '_fields': POST_FIELDS})})
    files, by_url = {}, {}
    for i in range(0, len(tied), 100):
        for m in paged(site, '/wp-json/wp/v2/media', {'parent': ','.join(map(str, tied[i:i + 100])), 'media_type': 'application',
                                                       '_fields': 'post,source_url,modified_gmt'}):
            files.setdefault(m['post'], []).append((m['source_url'], m['modified_gmt']))
            by_url[m['source_url']] = m['modified_gmt']
    return {'posts': posts, 'in_tool_categories': in_cats, 'files': files, 'by_url': by_url}


def stamp(key, reg, lst, pid, urls=()):
    """What shows a post changed: its last update, its attached files (and any file of another tied post that one of
    its buttons, urls, offers), and the tied_by text of every tool tied to it. None when the listing lacks the post."""
    p = lst['posts'].get(pid)
    if p is None:
        return None
    own = lst['files'].get(pid, [])
    files = sorted(set(own) | {(u, lst['by_url'][u]) for u in urls if u in lst['by_url']})
    return {'modified': p['modified_gmt'], 'files': len(files), 'files_modified': max((t for _u, t in files), default=None),
            'tied_by': sorted(tied_posts(key, reg).get(pid, []))}


def post_gone(x, lst, pid):
    """Whether error x, from reading post pid, means the site no longer shows the post: it answered 401 (made private or
    a draft), 404 or 410 (deleted), and the listing (lst) lacks the post too. Any other refusal (a bot check's 403, a
    server error) is not taken as gone, so it still fails the run."""
    return isinstance(x, urllib.error.HTTPError) and x.code in (401, 404, 410) and pid not in lst['posts']


def full():
    return os.environ.get('MODS_FULL') == '1'


def due(pid, today=None):
    """Whether today is the post's day of the week to be read in full: a seventh of the posts each day, by post ID."""
    today = today or datetime.datetime.now(datetime.timezone.utc).date()
    return full() or pid % WEEK == today.toordinal() % WEEK
