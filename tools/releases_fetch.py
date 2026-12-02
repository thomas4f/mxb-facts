"""Find each tool's newest release, wherever it is published, into registry/releases.json.

Reads registry/tools.json. Every tool is looked up in each place it publishes releases:

- github     its "github" repo: the newest release through the GitHub API (tag, date, files with
             the SHA-256 GitHub gives for each file). Set GITHUB_TOKEN for a higher rate limit.
- mxb-mods / gpb-mods
             its tied post: the newest file attached to it (public WordPress API, as in
             tools/mxbmods_fetch.py), or, when the download button points at Mega, MediaFire or
             Google Drive, that file read as below; and the post's last update.
- downloads  any other links in its "downloads" list (registry/README.md), each read by its host:
             mediafire.com (file name, size and upload date from the public page),
             drive.google.com (file name from the public page), mega.nz (size and name through Mega's
             public API, the name decrypted with the key in the link), and any other URL (the file
             name, size and date the server gives, or, for a web page such as a forum topic, the
             files it links to on its own site, else the first Mega, MediaFire or Google Drive file
             link on it; a file on any other site, such as a runtime it asks players to install, is
             left out).

A file whose name, size or date changed since the last run is downloaded once to work out its
SHA-256 (GitHub gives it, so its files aren't downloaded). A Mega file is downloaded through Mega's API and decrypted
with the key in its link (tools/fetch_release.py, which needs the cryptography package), and a Google Drive file past
its virus-scan page, so both are hashed as players get them. A release seen before without a hash it can have now is
hashed once. A mods-site post whose download button points at GitHub records where (points_to). Nothing is
uploaded and nothing but GET requests is sent, one at a time, a second apart, with a generic
User-Agent; robots.txt is read first for the mods sites.

For every tool with a card, the newest release is compared with its newest card: newer when the
release's files have hashes, none of them is one the card lists, and its version differs. Tools without a
card are compared with the previous run only. The result goes to the run's summary
($GITHUB_STEP_SUMMARY, or the terminal), and registry/releases.json is only rewritten when a
release changed, so a tool's "seen" date is when that release was first seen. The same file in two
places (a GitHub release and the mods-site page that links to it) is one newer release. A MediaFire
file that was removed is noted as gone, not as a place that couldn't be read. With NEWER_OUT set,
the releases newer than their card, and the tools whose card is their newest release, are also
written there as JSON, for tools/recheck_issues.py.

The "Update inventory" workflow runs it every day, after tools/mxbmods_fetch.py.
By hand:  python3 -I tools/releases_fetch.py

With --latest <tool>, it only looks up that tool's latest GitHub release, at the time it runs, and prints
version=<tag>, release=<release page> and source=github, as the "Analyse a tool" workflow reads them; for a tool
with no "github" repo, or one with no published release, it prints them empty and source=registry, and the analysis
then takes the newest release in registry/releases.json. Nothing is written.
"""
import datetime, hashlib, html, json, os, re, sys, time, urllib.error, urllib.parse, urllib.request, urllib.robotparser

import yaml  # pinned in requirements.txt

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # fetch_release.py sits beside this file
import fetch_release  # noqa: E402  (MEGA download and decryption, as the "Analyse a tool" workflow fetches)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/'
REG = ROOT + 'registry/tools.json'
OUT = ROOT + 'registry/releases.json'
SITES = {'mxb-mods': 'https://mxb-mods.com', 'gpb-mods': 'https://gpb-mods.com'}
UA = 'mxb-facts-fetch/1.0'
MAXHASH = 1 << 30  # files over 1 GiB are listed without a hash
TODAY = datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%d')


def request(url, accept='*/*', headers=None):
    h = {'User-Agent': UA, 'Accept': accept}
    h.update(headers or {})
    return urllib.request.urlopen(urllib.request.Request(url, headers=h), timeout=60)


def get_json(url, headers=None, data=None):
    h = {'User-Agent': UA, 'Accept': 'application/json'}
    h.update(headers or {})
    req = urllib.request.Request(url, headers=h, data=data)
    with urllib.request.urlopen(req, timeout=60) as r:
        out = json.load(r)
    time.sleep(1)
    return out


def get_text(url):
    with request(url, 'text/html') as r:
        out = r.read().decode('utf-8', 'replace')
    time.sleep(1)
    return out


def sha256_of(url):
    """Downloads a file once and returns its SHA-256 and size, or (None, size) when it is too big."""
    h, n = hashlib.sha256(), 0
    with request(url) as r:
        # A web page where a file was expected (Google Drive's quota or access page, a host's error page) is no release
        # file: hashing it would read as a newer release.
        if r.headers.get('Content-Type', '').startswith('text/html'):
            raise ValueError('a web page came back instead of the file')
        size = int(r.headers.get('Content-Length') or 0)
        if size > MAXHASH:
            return None, size
        while True:
            b = r.read(1 << 20)
            if not b:
                break
            h.update(b)
            n += len(b)
            if n > MAXHASH:
                return None, n
    time.sleep(1)
    return h.hexdigest(), n


def mega_sha256(url, size):
    """Downloads a MEGA file through MEGA's API, decrypted with the key in its link (fetch_release.py), into a folder
    that is removed again; returns its SHA-256, or None when it is too big. Its name stays the one from_mega read."""
    import tempfile
    if size and size > MAXHASH:
        return None
    with tempfile.TemporaryDirectory() as d:
        _path, sha = fetch_release.fetch(url, d)
    time.sleep(1)
    return sha


def name_of(url):
    return urllib.parse.unquote(urllib.parse.urlparse(url).path.rsplit('/', 1)[-1])


# Each reader returns a release: {"source", "version", "date", "url", "files": [{"name", "size", "sha256", "url"}]},
# or None when the place has nothing yet.

def from_github(repo):
    h = {'Accept': 'application/vnd.github+json', 'X-GitHub-Api-Version': '2022-11-28'}
    if os.environ.get('GITHUB_TOKEN'):
        h['Authorization'] = 'Bearer ' + os.environ['GITHUB_TOKEN']
    try:
        r = get_json('https://api.github.com/repos/%s/releases/latest' % repo, h)
    except urllib.error.HTTPError as e:
        if e.code == 404:
            return None  # no published release (a repo that ships from its main branch, or holds only a README)
        raise
    files = [{'name': a['name'], 'size': a['size'], 'sha256': (a.get('digest') or '').removeprefix('sha256:') or None,
              'url': a['browser_download_url']} for a in r['assets']]
    return {'source': 'github', 'version': r['tag_name'], 'date': (r.get('published_at') or '')[:10],
            'url': r['html_url'], 'files': files}


def from_mods_site(key, post):
    site = SITES[key]
    p = get_json(site + '/wp-json/wp/v2/posts/%d?_fields=link,modified_gmt' % post)
    media = get_json(site + '/wp-json/wp/v2/media?' + urllib.parse.urlencode(
        {'parent': post, 'per_page': 100, '_fields': 'source_url,date_gmt,mime_type'}))
    files = sorted((m for m in media if m['mime_type'].startswith('application/')), key=lambda m: m['date_gmt'], reverse=True)
    if not files:
        # No attached file: the download button may still point at a file on the site.
        t = get_text(p['link'])
        links = re.findall(re.escape(site) + r'/(?:wp-content/)?uploads/[^"\'\s<>]+\.(?:zip|rar|7z|exe|dlo|msi)', t)
        if not links:
            # Or it points at a file host (Mega, MediaFire, Google Drive): read that link the same way as a "downloads" one.
            ext = re.findall(r'href="(https://(?:mega\.nz/(?:file/|folder/|#!)|(?:www\.)?mediafire\.com/file(?:_premium)?/|drive\.google\.com/file/d/)[^"]+)"', t)
            if ext:
                rel = read_link(html.unescape(ext[0]))
                rel['via'] = p['link']
                return rel
            # Or its download buttons (the site's "download-container" boxes, one per file it offers) point at GitHub: a
            # release, the newest release or the repository. That place is read as GitHub, so only where each button
            # points is kept, for the tool's page to say so; a GitHub link elsewhere on the page (text, credits, menus)
            # is no download.
            buttons = re.findall(r'class="download-container[^"]*">(.*?)</a>', t, re.S)
            gh = [html.unescape(u) for b in buttons for u in re.findall(r'href="(https://github\.com/[^"]+)"', b)]
            return {'source': key, 'version': None, 'date': p['modified_gmt'][:10], 'url': p['link'], 'files': [],
                    **({'points_to': gh} if gh else {})}
        files = [{'source_url': links[0], 'date_gmt': p['modified_gmt']}]
    f = files[0]
    return {'source': key, 'version': None, 'date': f['date_gmt'][:10], 'url': p['link'],
            'files': [{'name': name_of(f['source_url']), 'size': None, 'sha256': None, 'url': f['source_url']}]}


def from_mediafire(url):
    if '/file_premium/' in url:
        # A premium link sends the file itself (a redirect to MediaFire's download host), with no page to read first.
        return {'source': 'mediafire', 'version': None, 'date': None, 'url': url,
                'files': [{'name': urllib.parse.unquote(url.split('/')[-2]), 'size': None, 'sha256': None, 'url': url}]}
    try:
        t = get_text(url)
    except urllib.error.HTTPError as e:
        if e.code == 404:
            # MediaFire answers 404 for a file that was removed: the place holds no release now.
            return {'source': 'mediafire', 'version': None, 'date': None, 'url': url, 'gone': True, 'files': []}
        raise
    name = re.search(r'<div class="filename">\s*([^<]+?)\s*</div>', t) or re.search(r'<title>\s*([^<]+?)\s*-\s*MediaFire', t)
    size = re.search(r'Download \(([\d.]+\s*[KMG]B)\)', t)
    date = re.search(r'Uploaded:\s*<span>\s*([\d-]+)', t)
    direct = re.search(r'href="(https://download\d*\.mediafire\.com/[^"]+)"', t)
    return {'source': 'mediafire', 'version': None, 'date': date.group(1) if date else None, 'url': url,
            'files': [{'name': html.unescape(name.group(1)) if name else None, 'size': size.group(1) if size else None,
                       'sha256': None, 'url': direct.group(1) if direct else None}]}


def from_gdrive(url):
    t = get_text(url)
    name = re.search(r'<title>\s*(.+?)\s*-\s*Google Drive\s*</title>', t)
    fid = re.search(r'/file/d/([\w-]+)', url)
    # The file itself, past Drive's "can't scan this file for viruses" page (confirm=t), so it is hashed like any other.
    direct = 'https://drive.usercontent.google.com/download?' + urllib.parse.urlencode({'id': fid.group(1), 'export': 'download', 'confirm': 't'}) if fid else None
    return {'source': 'drive.google.com', 'version': None, 'date': None, 'url': url,
            'files': [{'name': html.unescape(name.group(1)) if name else None, 'size': None, 'sha256': None, 'url': direct}]}


def from_mega_folder(url, f):
    # A MEGA folder link: the file it names (/file/<handle>), else the files nearest the folder's top (an "Older Versions"
    # subfolder beside them is left out). Each gets its own file link, which fetch_release.py downloads and decrypts.
    fid, fkey, handle = f.group(1) or f.group(4), f.group(2) or f.group(5), f.group(3) or f.group(6)
    nodes = {h: n for h, n in fetch_release.mega_nodes(fid, fkey).items() if n[2] is not None}
    if handle:
        assert handle in nodes, 'the MEGA folder has no file ' + handle
        keep = [handle]
    else:
        top = min(n[1].count('/') for n in nodes.values())
        keep = sorted(h for h, n in nodes.items() if n[1].count('/') == top)
    return {'source': 'mega.nz', 'version': None, 'date': None, 'url': url,
            'files': [{'name': nodes[h][1].rsplit('/', 1)[-1], 'size': nodes[h][2], 'sha256': None,
                       'url': 'https://mega.nz/folder/%s#%s/file/%s' % (fid, fkey, h)} for h in keep]}


def from_mega(url):
    f = fetch_release.FOLDER.match(url)
    if f:
        return from_mega_folder(url, f)
    m = re.search(r'mega\.nz/(?:file/|#!)([\w-]+)', url)
    assert m, 'downloads: a Mega link must be a file or folder link: ' + url
    r = get_json('https://g.api.mega.co.nz/cs', {'Content-Type': 'application/json'}, json.dumps([{'a': 'g', 'p': m.group(1)}]).encode())
    size = r[0].get('s') if isinstance(r[0], dict) else None
    k = fetch_release.MEGA.match(url)
    # The name is encrypted with the file's key, which the link carries; without a key neither name nor file can be read.
    name = fetch_release.attrs(r[0]['at'], fetch_release.b64(k.group(2) or k.group(4)))['n'] if k and isinstance(r[0], dict) and 'at' in r[0] else None
    # The link's key decrypts the file, so it is hashed as players get it (main); without a key it can't be.
    return {'source': 'mega.nz', 'version': None, 'date': None, 'url': url,
            'files': [{'name': name, 'size': size, 'sha256': None, 'url': url if k else None}]}


def page_links(page, text):
    """The release files a web page links to: (files on the page's own site, newest first as the page lists them,
    at most 5; Mega, MediaFire and Google Drive file links). A file on any other site is left out: it is what the
    page asks players to install first (Microsoft's VC++ runtime on the MaXHUD forum topic, issue #27), not the
    tool's release."""
    own = urllib.parse.urlparse(page).hostname
    links, hosted = [], []
    for h in re.findall(r'href="([^"]+)"', text):
        h = urllib.parse.urljoin(page, html.unescape(h))
        if re.match(r'https://(?:mega\.nz/(?:file/|#!)|(?:www\.)?mediafire\.com/file/|drive\.google\.com/file/d/)', h):
            if h not in hosted:
                hosted.append(h)
        elif (urllib.parse.urlparse(h).hostname == own and re.search(r'\.(zip|rar|7z|exe|dlo|msi)(\?|$)', h, re.I)
              and h not in links and len(links) < 5):
            links.append(h)
    return links, hosted


def from_link(url):
    with request(url) as r:
        kind = r.headers.get('Content-Type', '')
        if kind.startswith('text/html'):
            # A web page (a forum topic, a homepage): the files it links to, newest link first as the page lists them.
            t = r.read(4 << 20).decode('utf-8', 'replace')
            time.sleep(1)
            links, hosted = page_links(r.url, t)
            if not links and hosted:
                # No file on the page's own site: read the first Mega, MediaFire or Google Drive file link instead.
                rel = read_link(hosted[0])
                rel['via'] = url
                return rel
            return {'source': urllib.parse.urlparse(url).hostname, 'version': None, 'date': None, 'url': url,
                    'files': [{'name': name_of(h), 'size': None, 'sha256': None, 'url': h} for h in links]}
        cd = re.search(r'filename\*?=(?:UTF-8\'\')?"?([^";]+)', r.headers.get('Content-Disposition', ''))
        mod = r.headers.get('Last-Modified')
        f = {'name': urllib.parse.unquote(cd.group(1)) if cd else name_of(r.url),
             'size': int(r.headers['Content-Length']) if r.headers.get('Content-Length') else None, 'sha256': None, 'url': r.url}
    time.sleep(1)
    date = datetime.datetime.strptime(mod, '%a, %d %b %Y %H:%M:%S GMT').strftime('%Y-%m-%d') if mod else None
    return {'source': urllib.parse.urlparse(url).hostname, 'version': None, 'date': date, 'url': url, 'files': [f]}


def read_link(url):
    host = urllib.parse.urlparse(url).hostname or ''
    if host.endswith('mediafire.com'):
        return from_mediafire(url)
    if host == 'drive.google.com':
        return from_gdrive(url)
    if host in ('mega.nz', 'mega.co.nz'):
        return from_mega(url)
    return from_link(url)


def newer_than_card(slug, e, card, seen):
    """The releases in seen (place -> release) that none of the card's files match, one per release: the same file
    found in two places (the mods-site page and the GitHub release it links to) counts once, under the first place,
    which is the mods-site page when there is one, since that is where players download it. A mods-site page carries
    no version, so the entry takes it from a later place with the same file (its GitHub release) when there is one."""
    known = {str(f.get('sha256', '')).lower() for f in card.get('files', [])}
    found, counted = [], {}
    for place, rel in seen.items():
        if rel.get('others_upload'):
            continue
        hashes = {(f['sha256'] or '').lower() for f in rel['files']} - {''}
        same = [counted[h] for h in hashes if h in counted]
        if same:
            if rel.get('version') and not same[0]['versioned']:
                same[0].update(version=rel['version'], versioned=True)
            continue
        # Only a file with a known hash can show the card is behind (Mega and Drive give none).
        if hashes and not (hashes & known) and rel.get('version') != card.get('version'):
            n = {'tool': slug, 'name': e['name'], 'card': e['cards'][-1], 'card_version': card.get('version'),
                 'place': place, 'version': rel.get('version') or (rel['files'][0]['name'] if rel['files'] else ''),
                 'url': rel.get('url') or '', 'date': rel.get('date') or '', 'versioned': bool(rel.get('version'))}
            counted.update(dict.fromkeys(hashes, n))
            found.append(n)
    for n in found:
        del n['versioned']
    return found


RECHECK_DAYS = 14


def days_since(d):
    return (datetime.date.fromisoformat(TODAY) - datetime.date.fromisoformat(d)).days if d else RECHECK_DAYS


def unhashed(prev, rel):
    # A file the last run kept no hash for that can be hashed now (a MEGA link with its key, a Google Drive file): a
    # release seen before this was added gets its hash. A file that was tried (too big, or the download failed) is tried
    # again every RECHECK_DAYS, so a one-off failure doesn't stick.
    return any(not f.get('sha256') and days_since(f.get('hash_tried')) >= RECHECK_DAYS for f in prev['files']) \
        and any(f['url'] for f in rel['files'])


def stale(prev, rel):
    # A reader that gives neither a date nor a size (Google Drive) can't show a file replaced under the same name: its
    # hash is taken again every RECHECK_DAYS.
    return rel.get('date') is None and any(f['size'] is None for f in rel['files']) \
        and any(days_since(f.get('hashed')) >= RECHECK_DAYS for f in prev['files'])


def same_files(a, b):
    # The same release when the files match by name and size, and the date and version match. A reader that gives no
    # size or name (Google Drive gives no size) compares only what it gives, so a size the hashing added stays equal.
    fa, fb = a['files'], b['files']
    if len(fa) != len(fb) or (a.get('date'), a.get('version')) != (b.get('date'), b.get('version')):
        return False
    return all((y['name'] is None or x['name'] == y['name']) and (y['size'] is None or x['size'] == y['size']) for x, y in zip(fa, fb))


def main():
    reg = json.load(open(REG))
    try:
        old = json.load(open(OUT)).get('tools', {})
    except (OSError, ValueError):
        old = {}
    for key, site in SITES.items():
        if any(key in e and e[key]['post'] for e in reg.values()):
            rp = urllib.robotparser.RobotFileParser()
            with request(site + '/robots.txt') as r:
                rp.parse(r.read().decode('utf-8', 'replace').splitlines())
            if not rp.can_fetch(UA, site + '/wp-json/wp/v2/media'):
                sys.exit('robots.txt of ' + site + ' does not allow ' + UA + ' to read /wp-json/; nothing fetched')
    tools, report, failed, newer, current, read_any = {}, [], [], [], [], set()
    for slug, e in sorted(reg.items()):
        # The mods-site page comes first: it is where players download a tool, so its file is the one a re-check
        # issue names, and a failure to read it fails the run (blocking_failures).
        places = []
        for key in SITES:
            # A page someone else uploaded (tied only by the maintainer's confirmation, when the tool lists its own
            # downloads) is read for the tool's page, which compares its file with the card's, but is no release place:
            # it never opens a re-check issue (newer_than_card).
            if key in e and e[key]['post']:
                others = not e[key].get('tied_by') and bool(e.get('downloads'))
                places.append((key, lambda key=key, e=e, others=others: {**from_mods_site(key, e[key]['post']), **({'others_upload': True} if others else {})}))
        if e.get('github'):
            places.append(('github', lambda e=e: from_github(e['github'])))
        for url in e.get('downloads', []):
            places.append((url, lambda url=url: read_link(url)))
        seen = {}
        for place, read in places:
            prev = old.get(slug, {}).get(place)
            try:
                rel = read()
            except Exception as x:  # one place failing doesn't stop the others; the old entry is kept (blocking_failures says when the run fails)
                failed.append((slug, place, '%s (%s): %s' % (slug, place, x)))
                if prev:
                    seen[place] = prev
                continue
            read_any.add(slug)
            if rel is None:
                continue
            if prev and same_files(prev, rel) and not unhashed(prev, rel) and not stale(prev, rel) and prev.get('points_to') == rel.get('points_to'):
                seen[place] = prev  # unchanged: keep its hashes and the date it was first seen
                continue
            for f in rel['files']:
                if not f['sha256'] and f['url']:
                    try:
                        if rel['source'] == 'mega.nz':
                            f['sha256'] = mega_sha256(f['url'], f['size'])
                        else:
                            f['sha256'], n = sha256_of(f['url'])
                            f['size'] = f['size'] or n
                    except Exception as x:
                        failed.append((slug, place, '%s (%s, hashing %s): %s' % (slug, place, f['name'], x)))
                    if f['sha256']:
                        f['hashed'] = TODAY
                    else:
                        f['hash_tried'] = TODAY  # too big or failed: tried again after RECHECK_DAYS (unhashed)
            if prev and same_files(prev, rel) and [f.get('sha256') for f in prev['files']] == [f.get('sha256') for f in rel['files']] \
                    and prev.get('points_to') == rel.get('points_to'):
                for a, b in zip(prev['files'], rel['files']):  # hashed again, and nothing changed: keep it, with the new dates
                    a.update({k: b[k] for k in ('hashed', 'hash_tried') if k in b})
                seen[place] = prev
                continue
            rel['seen'] = TODAY
            seen[place] = rel
            if prev:
                report.append('%s: %s changed (%s)' % (slug, place, describe(rel)))
        if seen:
            tools[slug] = seen
        for place, rel in seen.items():
            if rel.get('gone'):
                report.append('%s: download gone (%s): %s' % (slug, place, rel['url']))
        if e['cards']:
            card = yaml.safe_load(open(ROOT + 'cards/' + e['cards'][-1]))
            found = newer_than_card(slug, e, card, seen)
            for n in found:
                report.append('%s: newer than its card (%s, version %s): %s' % (slug, e['cards'][-1], card.get('version'), describe(seen[n['place']])))
            newer += found
            # Every place was read and none is ahead of the card: a re-check issue still open for this tool is out of date.
            if not found and not any(s == slug for s, _, _ in failed):
                current.append(slug)
    summary = ['## Releases', '']
    summary += ['- ' + r for r in report] or ['No new release since the last run, and every card matches its newest release.']
    if failed:
        summary += ['', '### Could not be read', ''] + ['- ' + f for _, _, f in failed]
    text = '\n'.join(summary) + '\n'
    if os.environ.get('GITHUB_STEP_SUMMARY'):
        open(os.environ['GITHUB_STEP_SUMMARY'], 'a').write(text)
    print(text)
    # For tools/recheck_issues.py: the releases newer than their card (it opens a re-check issue for each), and the tools
    # whose card is their newest release (it closes a re-check issue still open for one of them).
    if os.environ.get('NEWER_OUT'):
        with open(os.environ['NEWER_OUT'], 'w') as f:
            json.dump({'newer': newer, 'current': current}, f, indent=1, ensure_ascii=False)
    if tools != old:
        with open(OUT, 'w') as f:
            json.dump({'note': 'The newest release seen in each place a tool publishes, written by tools/releases_fetch.py. '
                               '"seen" is the date it was first seen. Hashes come from GitHub or from downloading the file once.',
                       'tools': tools}, f, indent=1, ensure_ascii=False)
            f.write('\n')
        print('wrote ' + os.path.relpath(OUT, ROOT))
    if blocking_failures(failed, read_any):
        sys.exit(1)


def blocking_failures(failed, read_any):
    """The failures (slug, place, text) that fail the run: any on a mods-site page, where players download, and any
    of a tool none of whose places could be read. Another place that fails beside one that was read (a homepage's
    file host that challenges bots) is still listed under "Could not be read", and no re-check issue of the tool is
    closed, but it doesn't turn every daily run red."""
    return [f for slug, place, f in failed if place in SITES or slug not in read_any]


def describe(rel):
    f = rel['files'][0] if rel['files'] else {}
    bits = [rel.get('version') or f.get('name') or 'no file', rel.get('date'), rel.get('url')]
    return ', '.join(str(b) for b in bits if b)


def latest(slug):
    """The tool's latest GitHub release, looked up now, as the lines the "Analyse a tool" workflow reads."""
    e = json.load(open(REG)).get(slug)
    if e is None:
        sys.exit('not in registry/tools.json: ' + slug)
    rel = from_github(e['github']) if e.get('github') else None
    if rel is None:
        return 'version=\nrelease=\nsource=registry\n'
    return 'version=%s\nrelease=%s\nsource=github\n' % (rel['version'], rel['url'])


if __name__ == '__main__':
    if sys.argv[1:2] == ['--latest'] and len(sys.argv) == 3:
        sys.stdout.write(latest(sys.argv[2]))
    else:
        main()
