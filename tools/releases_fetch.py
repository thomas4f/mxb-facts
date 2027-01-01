"""Find each tool's newest release, wherever it is published, into registry/releases.json.

Reads registry/tools.json. Every tool is looked up in each place it publishes releases:

- github     its "github" repo: the newest release through the GitHub API (tag, date, files with
             the SHA-256 GitHub gives for each file). Set GITHUB_TOKEN for a higher rate limit.
- mxb-mods / gpb-mods
             its tied post: the newest file attached to it (public WordPress API, as in
             tools/mxbmods_fetch.py), or, when the download button points at Mega, MediaFire or
             Google Drive, that file read as below (for a Google Drive folder, every file in it and its subfolders); and the
             post's last update. The page is only read again when tools/mods_changes.py's listing shows
             the post changed since its last read, on its day of the week, or with MODS_FULL=1; otherwise
             every button that points off the site is read again where it points, and the files on the
             site itself are kept as last read.
- downloads  any other links in its "downloads" list (registry/README.md), each read by its host:
             mediafire.com (file name, size, upload date and SHA-256 from MediaFire's public file API),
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

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # fetch_release.py and mods_changes.py sit beside this file
import fetch_release  # noqa: E402  (MEGA download and decryption, as the "Analyse a tool" workflow fetches)
import mods_changes  # noqa: E402  (which tied mods-site posts changed, from a few listing requests)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/'
REG = ROOT + 'registry/tools.json'
OUT = ROOT + 'registry/releases.json'
SITES = mods_changes.SITES
UA = 'mxb-facts-fetch/1.0'
GDRIVE_FOLDER = re.compile(r'drive\.google\.com/drive/(?:u/\d+/)?folders/([\w-]+)')
MAXHASH = 4 << 30  # files over 4 GiB are listed without a hash (hashing streams the file; nothing is kept)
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

def from_github(repo, tags=None):
    # tags: how the tool's release tags start, for a repo that holds the releases of more than one program (registry/README.md).
    h = {'Accept': 'application/vnd.github+json', 'X-GitHub-Api-Version': '2022-11-28'}
    if os.environ.get('GITHUB_TOKEN'):
        h['Authorization'] = 'Bearer ' + os.environ['GITHUB_TOKEN']
    try:
        if tags:
            r = next((x for x in get_json('https://api.github.com/repos/%s/releases?per_page=100' % repo, h)
                      if x['tag_name'].startswith(tags) and not x['draft'] and not x['prerelease']), None)
            if r is None:
                return None
        else:
            r = get_json('https://api.github.com/repos/%s/releases/latest' % repo, h)
    except urllib.error.HTTPError as e:
        if e.code == 404:
            return None  # no published release (a repo that ships from its main branch, or holds only a README)
        raise
    files = [{'name': a['name'], 'size': a['size'], 'sha256': (a.get('digest') or '').removeprefix('sha256:') or None,
              'url': a['browser_download_url']} for a in r['assets']]
    return {'source': 'github', 'version': r['tag_name'], 'date': (r.get('published_at') or '')[:10],
            'url': r['html_url'], 'files': files}


FILE_EXT = re.compile(r'\.(?:zip|rar|7z|exe|dlo|msi|dmg|tar\.gz|nupkg|pkz)$', re.I)


def from_mods_site(key, post, listed=None):
    """Every file the post's download buttons offer (the site's "download-container" boxes, one per file), each read by
    where it points (read_buttons). A post without buttons falls back to its attached files. The date is the post's last
    update. listed is the post as tools/mods_changes.py listed it (link, modified_gmt), which saves reading it again."""
    site = SITES[key]
    p = listed or get_json(site + '/wp-json/wp/v2/posts/%d?_fields=link,modified_gmt' % post)
    t = get_text(p['link'])
    rel = {'source': key, 'version': None, 'date': p['modified_gmt'][:10], 'url': p['link'], 'files': []}
    buttons = re.findall(r'class="download-container[^"]*">(.*?)</a>', t, re.S)
    read_buttons(key, [html.unescape(u) for b in buttons for u in re.findall(r'href="([^"]+)"', b)], rel)
    if not buttons:
        # No buttons: the newest file attached to the post, as the page then offers it.
        media = get_json(site + '/wp-json/wp/v2/media?' + urllib.parse.urlencode(
            {'parent': post, 'per_page': 100, '_fields': 'source_url,date_gmt,mime_type'}))
        files = sorted((m for m in media if m['mime_type'].startswith('application/')), key=lambda m: m['date_gmt'], reverse=True)
        if files:
            rel['files'] = [file_head(files[0]['source_url'])]
    return rel


def read_buttons(key, urls, rel, kept=None):
    """Reads the download buttons' links (urls) of a mods-site page into rel: a file on the site itself, MediaFire, Mega
    or Google Drive, or a GitHub release file. A button that points at a GitHub release page, the newest release or the
    repository is kept as points_to: the GitHub place reads that release. A button that points anywhere else (a forum
    topic, a manual, a host that needs an account) is kept as not_read, so the run says which download it couldn't hash.
    With kept ({button: files} from the last read), a button to a file on the site itself isn't read again: its files
    are kept as they were (refresh_mods_site)."""
    site_host = urllib.parse.urlparse(SITES[key]).hostname
    gh, other = [], []
    for u in urls:
        if u in gh or u in other or any(f.get('button') == u for f in rel['files']):
            continue
        host = urllib.parse.urlparse(u).hostname or ''
        if host == 'github.com' and not re.search(r'/releases/(?:latest/)?download/', u):
            gh.append(u)
            continue
        folder = fetch_release.FOLDER.match(u)
        if folder and (folder.group(3) or folder.group(6)):
            files = [mega_folder_file(u, folder)]
        elif host.endswith('mediafire.com') and '/file' in u or host in ('mega.nz', 'mega.co.nz') and fetch_release.MEGA.match(u) \
                or host == 'drive.google.com' and ('/file/d/' in u or GDRIVE_FOLDER.search(u)):
            got = read_link(u)
            if got.get('gone'):
                rel.setdefault('gone_links', []).append(u)
            files = got['files']
        elif host == site_host and FILE_EXT.search(urllib.parse.urlparse(u).path) and kept is not None:
            rel['files'] += [dict(f) for f in kept.get(u, [])]
            continue
        elif host == 'github.com' or host == site_host and FILE_EXT.search(urllib.parse.urlparse(u).path):
            files = [file_head(u)]
        else:
            other.append(u)
            continue
        for f in files:
            f['button'] = u
        # A file that is no program or archive (a manual as a PDF) is not the tool's release.
        rel['files'] += [f for f in files if not f['name'] or FILE_EXT.search(f['name'])]
    if gh:
        rel['points_to'] = gh
    if other:
        rel['not_read'] = other


def refresh_mods_site(key, prev, listed):
    """A mods-site page whose post hasn't changed since its last read (prev), without reading the page: every button
    that points off the site is read again where it points, as read_buttons reads it (a GitHub "latest" file, a Mega,
    MediaFire or Google Drive file can change behind the same link), the files on the site itself are kept, and the date
    and link come from the listing."""
    rel = {'source': key, 'version': None, 'date': listed['modified_gmt'][:10], 'url': listed['link'], 'files': []}
    buttons = [f['button'] for f in prev['files'] if f.get('button')] + prev.get('gone_links', []) + prev.get('points_to', []) \
        + prev.get('not_read', [])
    kept = {}
    for f in prev['files']:
        kept.setdefault(f.get('button'), []).append(f)
    read_buttons(key, list(dict.fromkeys(buttons)), rel, kept)
    rel['files'] += [dict(f) for f in kept.get(None, [])]  # a post without buttons: its attached file, as last read
    return rel


def read_mods_place(slug, key, reg, lst, prev):
    """The tool's tied mods-site page, its own files only (own_files): read in full when the listing (lst, or the error
    listing it gave) shows the post changed since prev was read, when it is the post's day of the week, or with
    MODS_FULL=1; else refresh_mods_site. The release keeps the post's stamp, taken with the files it now offers."""
    if isinstance(lst, Exception):
        raise lst
    pid = reg[slug][key]['post']

    def stamp(rel):
        return mods_changes.stamp(key, reg, lst, pid, [f.get('button') for f in (rel or {}).get('files', [])])
    st = stamp(prev)
    if st and prev and prev.get('stamp') == st and not mods_changes.due(pid):
        rel = own_files(slug, key, reg, refresh_mods_site(key, prev, lst['posts'][pid]))
    else:
        rel = own_files(slug, key, reg, from_mods_site(key, pid, lst['posts'].get(pid)))  # a post the listing lacks fails as before
    rel['stamp'] = stamp(rel)
    return rel


def mega_folder_file(url, m):
    """One file in a MEGA folder (a folder link that names the file's handle), by its name and size in the folder."""
    fid, fkey, handle = (m.group(1), m.group(2), m.group(3)) if m.group(1) else (m.group(4), m.group(5), m.group(6))
    nodes = fetch_release.mega_nodes(fid, fkey)
    assert handle in nodes and nodes[handle][2] is not None, 'the MEGA folder has no file ' + handle
    time.sleep(1)
    return {'name': nodes[handle][1].rsplit('/', 1)[-1], 'size': nodes[handle][2], 'sha256': None, 'url': url}


def file_head(url):
    """A file a button links to directly, by the name and size its server gives, without reading it: it is hashed only
    when it changed (main). A GitHub "latest" download keeps its name when a new release replaces it, so its size shows it."""
    with request(url) as r:
        if r.headers.get('Content-Type', '').startswith('text/html'):
            raise ValueError('a web page came back instead of the file: ' + url)
        cd = re.search(r'filename\*?=(?:UTF-8\'\')?"?([^";]+)', r.headers.get('Content-Disposition', ''))
        name = urllib.parse.unquote(cd.group(1)) if cd else name_of(url)
        size = int(r.headers['Content-Length']) if r.headers.get('Content-Length') else None
    time.sleep(1)
    return {'name': name, 'size': size, 'sha256': None, 'url': url}


def from_mediafire(url):
    """A MediaFire file through MediaFire's public file API: name, size, upload date and the SHA-256 MediaFire keeps of
    the stored file (the same hash a download gives). The API is read instead of the download page, which Cloudflare can
    challenge (MXB Studio's 2 GB installer, 3 Dec 2026), and nothing is downloaded. A removed file is noted as gone."""
    key = re.search(r'mediafire\.com/(?:file(?:_premium)?/|\?)([a-z0-9]+)', url)
    assert key, 'not a MediaFire file link: ' + url
    try:
        r = get_json('https://www.mediafire.com/api/1.5/file/get_info.php?' + urllib.parse.urlencode(
            {'quick_key': key.group(1), 'response_format': 'json'}))['response']
    except urllib.error.HTTPError as x:  # an error comes with an HTTP error status and the same JSON answer
        r = json.loads(x.read().decode('utf-8', 'replace') or '{}').get('response', {})
    if r.get('result') != 'Success':
        # Error 110, "Unknown or Invalid QuickKey": the file was removed, so the place holds no release now.
        if r.get('error') == 110:
            return {'source': 'mediafire', 'version': None, 'date': None, 'url': url, 'gone': True, 'files': []}
        raise ValueError('MediaFire answered %s: %s' % (r.get('error'), r.get('message')))
    i = r['file_info']
    return {'source': 'mediafire', 'version': None, 'date': (i.get('created_utc') or i.get('created') or '')[:10] or None, 'url': url,
            'files': [{'name': i.get('filename'), 'size': int(i['size']) if i.get('size') else None,
                       'sha256': (i.get('hash') or '').lower() or None, 'url': None}]}


def from_gdrive(url):
    t = get_text(url)
    name = re.search(r'<title>\s*(.+?)\s*-\s*Google Drive\s*</title>', t)
    fid = re.search(r'/file/d/([\w-]+)', url)
    # The file itself, past Drive's "can't scan this file for viruses" page (confirm=t), so it is hashed like any other.
    direct = 'https://drive.usercontent.google.com/download?' + urllib.parse.urlencode({'id': fid.group(1), 'export': 'download', 'confirm': 't'}) if fid else None
    return {'source': 'drive.google.com', 'version': None, 'date': None, 'url': url,
            'files': [{'name': html.unescape(name.group(1)) if name else None, 'size': None, 'sha256': None, 'url': direct}]}


def from_gdrive_folder(url):
    """Every file a public Google Drive folder holds, its subfolders' files too, read from Drive's plain listing of each
    folder; each is hashed past the virus-scan page, like a single Drive file."""
    todo, seen, files = [GDRIVE_FOLDER.search(url).group(1)], set(), []
    while todo:
        fid = todo.pop(0)
        if fid in seen:
            continue
        seen.add(fid)
        t = get_text('https://drive.google.com/embeddedfolderview?id=' + fid)
        for kind, f, name in re.findall(r'href="https://drive\.google\.com/(file/d|drive/folders)/([\w-]+)[^"]*".*?class="flip-entry-title">([^<]*)<', t, re.S):
            if kind == 'drive/folders':
                todo.append(f)
                continue
            direct = 'https://drive.usercontent.google.com/download?' + urllib.parse.urlencode({'id': f, 'export': 'download', 'confirm': 't'})
            files.append({'name': html.unescape(name).strip() or None, 'size': None, 'sha256': None, 'url': direct})
    return {'source': 'drive.google.com', 'version': None, 'date': None, 'url': url, 'files': files}


def from_mega(url):
    m = re.search(r'mega\.nz/(?:file/|#!)([\w-]+)', url)
    assert m, 'downloads: a Mega link must be a file link (mega.nz/file/...): ' + url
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
        return from_gdrive_folder(url) if GDRIVE_FOLDER.search(url) else from_gdrive(url)
    if host in ('mega.nz', 'mega.co.nz'):
        return from_mega(url)
    return from_link(url)


def newer_than_card(slug, e, cards, seen, shared=()):
    """The releases in seen (place -> release) that no card of the tool covers, one per release. A GitHub release (or
    any place with a version) is newer when none of its files is one a card lists and its version is none a card has:
    a release also carries files no card needs to list (a checksum, an update manifest). A mods-site page has no
    version, and each of its download buttons is a file players get, so the page is uncovered as soon as one of its
    files is one no card lists, even beside a file a card does list. The same file found in two places (the mods-site
    page and the GitHub release it links to) counts once, under the first place, which is the mods-site page when there
    is one, since that is where players download it; the entry then takes its version from the later place. shared holds the
    cards of every other tool (other_cards): a file on a mods-site page that one of them lists is covered too, as a page
    can offer another tool's download (its other edition, or a tool it works with)."""
    known = {str(f.get('sha256', '')).lower() for c in cards for f in c.get('files', [])}
    versions = {str(c.get('version')) for c in cards}
    card = cards[-1]
    github = seen.get('github') or {}
    covered = (github.get('url') or '').lower() if known & {(f['sha256'] or '').lower() for f in github.get('files', [])} - {''} else None
    found, counted = [], {}
    for place, rel in seen.items():
        hashes = {(f['sha256'] or '').lower() for f in rel['files']} - {''}
        same = [counted[h] for h in hashes if h in counted]
        if same:
            if rel.get('version') and not same[0]['versioned']:
                same[0].update(version=rel['version'], versioned=True)
            continue
        # Only a file with a known hash can show the card is behind (one that couldn't be hashed shows nothing).
        if place in SITES:
            mine = known | {str(f.get('sha256', '')).lower() for c in shared for f in c.get('files', [])}
            new = [f for f in rel['files'] if f['sha256'] and f['sha256'].lower() not in mine]
        else:
            new = rel['files'] if hashes and not (hashes & known) and str(rel.get('version')) not in versions else []
        # A mods page's button to one GitHub release page of the tool's own repository names that release's version. When it is
        # the release the GitHub place read and a card lists one of its files, it is covered whatever its tag says.
        tags = [m.group(1) for u in rel.get('points_to', []) if place in SITES and e.get('github') and u.lower() != covered
                for m in [re.match(r'https://github\.com/%s/releases/tag/([^/?#]+)' % re.escape(e['github']), u, re.I)] if m]
        if not new and tags and not any(t in versions or t.lstrip('vV') in {v.lstrip('vV') for v in versions} for t in tags):
            new = [{'name': tags[0]}]
            rel = dict(rel, version=tags[0])
        if new:
            n = {'tool': slug, 'name': e['name'], 'card': e['cards'][-1], 'card_version': card.get('version'),
                 'place': place, 'version': rel.get('version') or new[0]['name'] or '',
                 'url': rel.get('url') or '', 'date': rel.get('date') or '', 'versioned': bool(rel.get('version'))}
            counted.update(dict.fromkeys(hashes, n))
            found.append(n)
    for n in found:
        del n['versioned']
    return found


SKIPPED = ROOT + 'registry/mods-posts-skipped.json'


def untracked(reg, listings):
    """The posts in the tool categories (mods_changes.TOOL_CATEGORIES, as each site's listing found them) that neither
    the registry ties to a tool nor mods-posts-skipped.json lists."""
    skipped = json.load(open(SKIPPED))
    out = []
    for key, lst in listings.items():
        if isinstance(lst, Exception):
            raise lst
        known = set(mods_changes.tied_posts(key, reg)) | {int(p) for p in skipped.get(key, {})}
        for pid, p in lst['posts'].items():
            if pid in lst['in_tool_categories'] and pid not in known:
                out.append({'site': key, 'post': pid, 'title': html.unescape(p['title']['rendered']), 'url': p['link'], 'date': p['date_gmt'][:10]})
    return out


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
    # A file whose reader gives no size (Google Drive) can't show it was replaced under the same name: its hash is taken
    # again every RECHECK_DAYS.
    return any(f['size'] is None for f in rel['files']) and any(days_since(f.get('hashed')) >= RECHECK_DAYS for f in prev['files'])


def other_cards(slug, reg):
    """The card files of every tool but slug. A file one of them lists is covered on slug's mods-site page too: SetupPilot
    MX's page offers MXB Engine & Tyre Damage's zip, which that tool's card covers, so it needs no card of SetupPilot's."""
    return [c for o, oe in reg.items() if o != slug for c in oe.get('cards', [])]


def own_files(slug, key, reg, rel):
    # A page that offers the downloads of two programs, each a tool of its own in the registry tied to the same post: a
    # button that matches another tool's tied_by is that tool's file, so it is left out of this tool's files (the other
    # tool's own entry lists it). Buttons no tool is tied by stay with every tool on the post.
    post = reg[slug][key]['post']
    others = [oe[key]['tied_by'] for o, oe in reg.items() if o != slug and (oe.get(key) or {}).get('post') == post
              and (oe.get(key) or {}).get('tied_by') and oe[key]['tied_by'] != (reg[slug][key].get('tied_by') or '')]
    if others and rel and rel.get('files'):
        rel['files'] = [f for f in rel['files'] if not any(o in (f.get('url') or '') or o in (f.get('button') or '') for o in others)]
    return rel


def same_files(a, b):
    # The same release when the files match by name and size, and the date and version match. A reader that gives no
    # size or name (Google Drive gives no size) compares only what it gives, so a size the hashing added stays equal.
    fa, fb = a['files'], b['files']
    if len(fa) != len(fb) or (a.get('date'), a.get('version')) != (b.get('date'), b.get('version')):
        return False
    return all((y['name'] is None or x['name'] == y['name']) and (y['size'] is None or x['size'] == y['size']) for x, y in zip(fa, fb))


robots_allow = mods_changes.robots_allow  # tools/vt_release.py asks it too


def main():
    reg = json.load(open(REG))
    try:
        old = json.load(open(OUT)).get('tools', {})
    except (OSError, ValueError):
        old = {}
    listings = {}
    for key, site in SITES.items():
        if any(key in e and e[key]['post'] for e in reg.values()):
            if not robots_allow(site):
                sys.exit('robots.txt of ' + site + ' does not allow ' + UA + ' to read /wp-json/; nothing fetched')
            try:
                listings[key] = mods_changes.listing(key, reg)
            except Exception as x:  # every page of the site then fails, keeping its last entry (blocking_failures)
                listings[key] = x
    tools, report, failed, newer, complete, read_any, unread = {}, [], [], [], [], set(), set()
    for slug, e in sorted(reg.items()):
        # The mods-site page comes first: it is where players download a tool, so its file is the one a re-check
        # issue names, and a failure to read it fails the run (blocking_failures).
        places = []
        for key in SITES:
            # A page someone else uploaded (tied only by the maintainer's confirmation) is no release place
            # when the tool lists its own downloads.
            if key in e and e[key]['post'] and (e[key].get('tied_by') or not e.get('downloads')):
                places.append((key, lambda key=key, slug=slug: read_mods_place(slug, key, reg, listings[key], old.get(slug, {}).get(key))))
        if e.get('github'):
            places.append(('github', lambda e=e: from_github(e['github'], e.get('github_tags'))))
        for url in e.get('downloads', []):
            places.append((url, lambda url=url: read_link(url)))
        seen = {}
        for place, read in places:
            prev = old.get(slug, {}).get(place)
            try:
                rel = read()
            except Exception as x:  # one place failing doesn't stop the others; the old entry is kept (blocking_failures says when the run fails)
                if place in SITES and not isinstance(listings[place], Exception) and mods_changes.post_gone(x, listings[place], e[place]['post']):
                    # The site took the page down: reported, not a failure, and the tool's re-check issues stay as they are.
                    report.append('%s: its %s page is no longer public (%s); check it and update registry/tools.json' % (slug, place, x))
                    unread.add(slug)
                else:
                    failed.append((slug, place, '%s (%s): %s' % (slug, place, x)))
                if prev:
                    seen[place] = prev
                continue
            read_any.add(slug)
            if rel is None:
                continue
            if prev and same_files(prev, rel) and not unhashed(prev, rel) and not stale(prev, rel) and prev.get('points_to') == rel.get('points_to') \
                    and prev.get('not_read') == rel.get('not_read') and prev.get('gone_links') == rel.get('gone_links'):
                seen[place] = with_stamp(prev, rel)  # unchanged: keep its hashes and the date it was first seen
                continue
            for f in rel['files']:
                if not f['sha256'] and f['url']:
                    try:
                        if (urllib.parse.urlparse(f['url']).hostname or '') in ('mega.nz', 'mega.co.nz'):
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
                    and prev.get('points_to') == rel.get('points_to') and prev.get('not_read') == rel.get('not_read') and prev.get('gone_links') == rel.get('gone_links'):
                for a, b in zip(prev['files'], rel['files']):  # hashed again, and nothing changed: keep it, with the new dates
                    a.update({k: b[k] for k in ('hashed', 'hash_tried') if k in b})
                seen[place] = with_stamp(prev, rel)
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
        for place, rel in seen.items():
            for u in rel.get('gone_links', []):
                report.append('%s: a download on its %s page was removed from its host: %s' % (slug, place, u))
            for u in rel.get('not_read', []):
                report.append('%s: a download on its %s page that this run can\'t read or hash: %s' % (slug, place, u))
        if e['cards']:
            cards = [yaml.safe_load(open(ROOT + 'cards/' + c)) for c in e['cards']]
            shared = [yaml.safe_load(open(ROOT + 'cards/' + c)) for c in other_cards(slug, reg)]
            found = newer_than_card(slug, e, cards, seen, shared)
            for n in found:
                report.append('%s: not covered by any of its cards (newest %s): %s' % (slug, e['cards'][-1], describe(seen[n['place']])))
            newer += found
            # Every place was read: a re-check issue of this tool whose release isn't in found is out of date (a card
            # covers it now, or no place offers it any more).
            if not any(s == slug for s, _, _ in failed) and slug not in unread:
                complete.append(slug)
    try:
        new_posts = untracked(reg, listings)
    except Exception as x:
        new_posts = None
        failed.append(('', 'mods-site categories', 'listing the tool categories: %s' % x))
    for n in new_posts or []:
        report.append('new on %s, not in the registry: %s (post %d, %s)' % (n['site'], n['title'], n['post'], n['url']))
    summary = ['## Releases', '']
    summary += ['- ' + r for r in report] or ['No new release since the last run, and every card matches its newest release.']
    if failed:
        summary += ['', '### Could not be read', ''] + ['- ' + f for _, _, f in failed]
    text = '\n'.join(summary) + '\n'
    if os.environ.get('GITHUB_STEP_SUMMARY'):
        open(os.environ['GITHUB_STEP_SUMMARY'], 'a').write(text)
    print(text)
    # For tools/recheck_issues.py: the releases newer than their card (it opens a re-check issue for each), and the tools
    # whose every place was read (it closes a re-check issue of one of them whose release no longer needs a card).
    if os.environ.get('NEWER_OUT'):
        with open(os.environ['NEWER_OUT'], 'w') as f:
            json.dump({'newer': newer, 'complete': complete, 'untracked': new_posts}, f, indent=1, ensure_ascii=False)
    if tools != old:
        with open(OUT, 'w') as f:
            json.dump({'note': 'The newest release seen in each place a tool publishes, written by tools/releases_fetch.py. '
                               '"seen" is the date it was first seen. Hashes come from GitHub or from downloading the file once.',
                       'tools': tools}, f, indent=1, ensure_ascii=False)
            f.write('\n')
        print('wrote ' + os.path.relpath(OUT, ROOT))
    if blocking_failures(failed, read_any):
        sys.exit(1)


def with_stamp(prev, rel):
    """The last entry of a place, kept, with the stamp of the post it was just read or refreshed from (mods-site pages)."""
    return dict(prev, stamp=rel['stamp']) if 'stamp' in rel and prev.get('stamp') != rel['stamp'] else prev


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
    rel = from_github(e['github'], e.get('github_tags')) if e.get('github') else None
    if rel is None:
        return 'version=\nrelease=\nsource=registry\n'
    return 'version=%s\nrelease=%s\nsource=github\n' % (rel['version'], rel['url'])


if __name__ == '__main__':
    if sys.argv[1:2] == ['--latest'] and len(sys.argv) == 3:
        sys.stdout.write(latest(sys.argv[2]))
    else:
        main()
