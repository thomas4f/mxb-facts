"""VirusTotal lookups for a release before it is analysed, for the "Analyse a tool" workflow, and the uploads of the
downloaded files VirusTotal has no record of (CLAUDE.md, "VirusTotal").

Usage:
  python3 -I tools/vt_release.py hash <release folder> <hashes.json>  (no key: unpack and hash)
  python3 -I tools/vt_release.py lookup <hashes.json> <lookups.json> [--upload <release folder>]  (VT_API_KEY)

"hash" takes the release files tools/fetch_release.py downloaded (each checked again against its SHA-256), unpacks every archive in them
with 7-Zip (zip, 7z, NSIS and MSI installers and the like; up to three levels deep) and writes the SHA-256 of every file
found, with where it was found. Nothing is run: unpacking only reads the archives. "lookup" looks up those hashes with
tools/vt_lookup.py and writes the results by hash, for the analysis to quote on P1 and for the pull request to write to
vt/results.json (tools/vt_lookup.py --from). The two are separate steps, so the key is never in the one that unpacks.

With --upload, each file players download (the release files themselves, not what they unpack to) that VirusTotal has no
record of is uploaded from <release folder>, after its SHA-256 is checked against release.json again, then looked up again
once VirusTotal has scanned it. The workflow passes --upload only when the plan's licence read is "allows" (rule 6).
tools/vt_lookup.py --upload does the same for cards that already exist (upload_cards): it takes each missing download
from a public place the tool publishes it, and only for a card without a "Licence clause" row. Both go through
upload_missing, so there is one way to upload. Uploads never hold the run up: a scan that hasn't finished after
SCAN_WAIT seconds is recorded as not on VirusTotal, with the upload date and "pending", and a failed upload is recorded
the same way with its error. Files over MAX_UPLOAD bytes aren't uploaded; over 32 MB they go to an upload URL. At most
MAX_UPLOADS files are uploaded in one run, to stay inside the public API's 500 requests a day.

The public API allows 4 lookups a minute, so the downloaded files come first, then program files, then the rest
(shallowest folder first), and at most MAX_HASHES are looked up; the rest are listed as not looked up.
"""
import hashlib
import json
import os
import re
import subprocess
import sys
import time
import urllib.error
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))  # vt_lookup.py sits beside this file
import fetch_release  # noqa: E402
import vt_lookup  # noqa: E402

MAX_HASHES = 40
MAX_UPLOAD = 650 * 1024 ** 2  # VirusTotal's limit for one file
DIRECT_UPLOAD = 32 * 1024 ** 2  # larger files go to the URL /files/upload_url gives
MAX_UPLOADS = 10  # each costs about four requests: the upload, a check of its scan or two, the lookup after it
SCAN_WAIT = 15 * 60  # how long the uploads' scans are waited for, all together
POLL = 60  # seconds between two checks of a scan (4 requests a minute in all)
MAX_DEPTH = 3
MAX_BYTES = 2 * 1024 ** 3  # all unpacked files together
# The archive types 7-Zip names that are unpacked ("7z l -slt", its "Type" line).
ARCHIVES = {'zip', '7z', 'rar', 'rar5', 'gzip', 'bzip2', 'xz', 'zstd', 'tar', 'nsis', 'cab', 'compound', 'iso', 'wim', 'xar', 'dmg'}
PROGRAMS = ('.dlo', '.dll', '.exe', '.msi', '.sys', '.ps1', '.bat', '.cmd', '.js', '.py', '.jar')


def sha256(path):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for block in iter(lambda: f.read(1 << 20), b''):
            h.update(block)
    return h.hexdigest()


def unpack(path, into):
    """Unpacks one archive with 7-Zip; returns False when it isn't an archive of a type in ARCHIVES. A program is read as
    one only when it is an installer (7-Zip would otherwise split any .exe into its sections). The dummy password makes
    an encrypted archive fail instead of waiting for one."""
    r = subprocess.run(['7z', 'l', '-slt', '-pnone', path], capture_output=True, text=True, stdin=subprocess.DEVNULL)
    kind = next((l[7:].strip().lower() for l in r.stdout.splitlines() if l.startswith('Type = ')), None)
    if r.returncode != 0 or kind not in ARCHIVES:
        return False
    r = subprocess.run(['7z', 'x', '-y', '-bd', '-pnone', f'-o{into}', path], capture_output=True, text=True, stdin=subprocess.DEVNULL)
    return r.returncode == 0 and os.path.isdir(into) and bool(os.listdir(into))


def hash_release(folder, out_path):
    """The SHA-256 of every release file tools/fetch_release.py saved in <folder>, and of every file unpacked from them."""
    found, total = {}, 0

    def walk(path, where, depth):
        nonlocal total
        for root, _, names in os.walk(path):
            for n in sorted(names):
                p = os.path.join(root, n)
                if os.path.islink(p) or not os.path.isfile(p):
                    continue
                total += os.path.getsize(p)
                assert total <= MAX_BYTES, 'the release unpacks to more than %d bytes' % MAX_BYTES
                add(p, where + '/' + os.path.relpath(p, path).replace(os.sep, '/'), depth)

    def add(p, where, depth):
        h = sha256(p)
        if h not in found:
            found[h] = {'name': where, 'depth': depth, 'program': where.lower().endswith(PROGRAMS)}
        if depth < MAX_DEPTH:
            into = os.path.join(work, '%d.unpacked' % len(os.listdir(work)))
            if unpack(p, into):
                walk(into, where, depth + 1)

    work = os.path.join(os.path.dirname(os.path.abspath(out_path)), 'vt-unpacked')
    os.makedirs(work, exist_ok=True)
    for f in json.load(open(os.path.join(folder, 'release.json'))):
        p = os.path.join(folder, os.path.basename(f['name']))
        assert sha256(p) == f['sha256'], f['name'] + " doesn't match its SHA-256"
        add(p, os.path.basename(f['name']), 0)
    with open(out_path, 'w', encoding='utf-8', newline='\n') as f:
        json.dump(found, f, indent=1)
        f.write('\n')
    print('%d files hashed' % len(found))
    return 0


def lookup_release(hashes_path, out_path, upload_from=None):
    key = os.environ.get('VT_API_KEY')
    if not key:
        print('Set VT_API_KEY first.', file=sys.stderr)
        return 2
    found = json.load(open(hashes_path))
    # The list was made in a job that unpacked untrusted files, so only well-formed hashes go into a request.
    assert all(re.fullmatch(r'[0-9a-f]{64}', h) for h in found), 'not a list of SHA-256 hashes'
    # Downloads, then programs, then the other files, shallowest folder first.
    order = sorted(found, key=lambda h: (found[h]['depth'] > 0, not found[h]['program'], found[h]['name'].count('/'), found[h]['name']))
    results = vt_lookup.lookup_all(key, order[:MAX_HASHES])
    if upload_from:
        files = {f['sha256']: os.path.join(upload_from, os.path.basename(f['name'])) for f in json.load(open(os.path.join(upload_from, 'release.json')))}
        missing = [h for h, r in results.items() if r.get('found') is False and found[h]['depth'] == 0]
        results.update(upload_missing(key, {h: files.get(h) for h in missing}))
    today, url = time.strftime('%Y-%m-%d', time.gmtime()), vt_lookup.run_url()
    out = {}
    for h in order:
        r = results.get(h, {'error': 'not looked up (over %d files in this release)' % MAX_HASHES})
        out[h] = dict(r, name=found[h]['name'], looked_up=today, run=url, permalink=vt_lookup.GUI + h)
        print('%s  %s  %s' % (h, found[h]['name'], vt_lookup.describe(r)))
    with open(out_path, 'w', encoding='utf-8', newline='\n') as f:
        json.dump(out, f, indent=1)
        f.write('\n')
    return 0


def request(key, url, data=None, content_type=None):
    """One VirusTotal API request; waits a minute and retries on "too many requests". Returns the JSON answer."""
    headers = {'x-apikey': key, 'accept': 'application/json', 'User-Agent': vt_lookup.UA}
    if content_type:
        headers['content-type'] = content_type
    for attempt in range(4):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, data=data, headers=headers), timeout=600) as r:
                return json.load(r)
        except urllib.error.HTTPError as e:
            if e.code == 429 and attempt < 3:
                time.sleep(60)
                continue
            raise


def upload(key, path):
    """Uploads one file; returns the id of its analysis."""
    with open(path, 'rb') as f:
        content = f.read()
    url = vt_lookup.API.rstrip('/')
    if len(content) > DIRECT_UPLOAD:
        url = request(key, url + '/upload_url')['data']
        time.sleep(vt_lookup.WAIT)
    boundary = '----mxbfacts' + hashlib.sha256(content).hexdigest()[:32]
    name = re.sub(r'[^A-Za-z0-9._+()-]', '_', os.path.basename(path))[:200] or 'release-file'  # the name players see; untrusted, so plain
    body = b''.join([('--%s\r\nContent-Disposition: form-data; name="file"; filename="%s"\r\n'
                      'Content-Type: application/octet-stream\r\n\r\n' % (boundary, name)).encode(),
                     content, ('\r\n--%s--\r\n' % boundary).encode()])
    return request(key, url, body, 'multipart/form-data; boundary=' + boundary)['data']['id']


def upload_missing(key, paths):
    """Uploads the downloaded files in <paths> ({hash: path, or None when no public copy was found}) and looks each up
    again once it is scanned, waiting at most SCAN_WAIT seconds for all of them. Returns {hash: result}, each with
    'uploaded' (the date) and, while its scan isn't finished, 'pending'; a file not uploaded keeps 'found': False with
    'upload_error'."""
    today, out, analyses = time.strftime('%Y-%m-%d', time.gmtime()), {}, {}
    for h, p in paths.items():
        if len(analyses) >= MAX_UPLOADS:
            out[h] = {'found': False, 'upload_error': 'not uploaded yet: over %d uploads in this run' % MAX_UPLOADS}
            continue
        if not p:
            out[h] = {'found': False, 'upload_error': 'not uploaded: no public download of this file was found'}
            continue
        if not os.path.isfile(p) or sha256(p) != h:
            out[h] = {'found': False, 'upload_error': "not uploaded: the downloaded file doesn't match its SHA-256"}
            continue
        if os.path.getsize(p) > MAX_UPLOAD:
            out[h] = {'found': False, 'upload_error': 'not uploaded: over %d MB, VirusTotal\'s limit' % (MAX_UPLOAD // 1024 ** 2)}
            continue
        time.sleep(vt_lookup.WAIT)
        try:
            analyses[h] = upload(key, p)
            out[h] = {'found': False, 'uploaded': today, 'pending': True}
            print('%s  uploaded to VirusTotal' % h)
        except (urllib.error.URLError, TimeoutError, OSError, KeyError, ValueError) as e:
            out[h] = {'found': False, 'upload_error': 'upload failed (%s)' % (getattr(e, 'code', None) or getattr(e, 'reason', None) or type(e).__name__)}
    deadline = time.monotonic() + SCAN_WAIT
    while analyses and time.monotonic() < deadline:
        time.sleep(POLL)
        for h, aid in list(analyses.items()):
            try:
                status = request(key, vt_lookup.API.replace('/files/', '/analyses/') + aid)['data']['attributes']['status']
            except (urllib.error.URLError, TimeoutError, OSError, KeyError, ValueError):
                continue  # asked again on the next round, until the deadline
            if status == 'completed':
                del analyses[h]
                time.sleep(vt_lookup.WAIT)
                r = vt_lookup.lookup(key, h)
                if r.get('found'):
                    out[h] = dict(r, uploaded=today)
            time.sleep(vt_lookup.WAIT)
    for h in analyses:
        print('%s  uploaded; its scan wasn\'t finished after %d minutes' % (h, SCAN_WAIT // 60))
    return out


def card_slug(card_path):
    """The tool a card belongs to, from registry/tools.json beside its cards/ folder."""
    root = os.path.dirname(os.path.dirname(os.path.abspath(card_path)))
    name = os.path.basename(card_path)
    reg = json.load(open(os.path.join(root, 'registry', 'tools.json')))
    return root, next((slug for slug, t in reg.items() if name in t.get('cards', [])), None)


def why_not_upload(card):
    """None when a card's downloads may be uploaded, else why not. A card with a "Licence clause" row is one whose
    licence forbids analysis (rule 6), run-only included: VirusTotal runs, unpacks and shares what it gets."""
    if 'Licence clause' in card.get('header', {}):
        return 'not uploaded: its licence forbids analysis (rule 6)'
    return None


def public_links(root, slug, h):
    """Where the tool publishes the file with SHA-256 <h>: the places registry/releases.json records, then its GitHub
    releases (GitHub keeps each file's SHA-256); when neither has it, the files its public places offer right now
    (live_links). Nothing sent to us privately is ever among them."""
    links = []
    rel = json.load(open(os.path.join(root, 'registry', 'releases.json')))['tools'].get(slug, {})
    for place in rel.values():
        for f in (place.get('files') or []) if isinstance(place, dict) else []:
            if (f.get('sha256') or '').lower() == h and f.get('url'):
                links.append(f['url'])
    repo = json.load(open(os.path.join(root, 'registry', 'tools.json')))[slug].get('github')
    if repo:
        headers = {'Accept': 'application/vnd.github+json', 'X-GitHub-Api-Version': '2022-11-28', 'User-Agent': vt_lookup.UA}
        for page in (1, 2, 3):
            try:
                with urllib.request.urlopen(urllib.request.Request(
                        'https://api.github.com/repos/%s/releases?per_page=100&page=%d' % (repo, page), headers=headers), timeout=60) as r:
                    releases = json.load(r)
            except (urllib.error.URLError, TimeoutError, ValueError):
                break
            links += [a['browser_download_url'] for x in releases for a in x.get('assets', []) if a.get('digest') == 'sha256:' + h]
            if len(releases) < 100:
                break
    return list(dict.fromkeys(links)) or live_links(root, slug)


LIVE = {}  # what live_links read for each tool in this run, so a card's second missing file doesn't read the pages again


def live_links(root, slug):
    """The files a tool's public places offer right now, for a tool registry/releases.json has no such file of yet: a
    tool new on a pull request, which the inventory only reads once it is on main. Read as the inventory reads them
    (tools/releases_fetch.py): the tool's tied mods-site page and the links in its "downloads". No hash is known here,
    so upload_cards downloads each and keeps only the one that matches the card's SHA-256. Nothing is written."""
    if (root, slug) in LIVE:
        return LIVE[root, slug]
    import releases_fetch  # beside this file; needs pyyaml, so only loaded when a card's file was found nowhere else
    e = json.load(open(os.path.join(root, 'registry', 'tools.json')))[slug]
    reads = [lambda key=key, site=site: releases_fetch.from_mods_site(key, e[key]['post']) if releases_fetch.robots_allow(site) else None
             for key, site in releases_fetch.SITES.items() if e.get(key, {}).get('post')]
    reads += [lambda url=url: releases_fetch.read_link(url) for url in e.get('downloads', [])]
    links = []
    for read in reads:
        try:
            rel = read()
        except Exception as x:  # one place failing doesn't stop the others, as in the inventory
            print('%s  not read: %s' % (slug, x))
            continue
        links += [f['url'] for f in (rel or {}).get('files', []) if f.get('url')]
    LIVE[root, slug] = list(dict.fromkeys(links))
    return LIVE[root, slug]


def upload_cards(key, card_paths, results, folder):
    """For tools/vt_lookup.py --upload: each file players download (a card's files without "inside") that the lookups
    in <results> found nowhere on VirusTotal is downloaded again from a public place the tool publishes it, checked
    against its SHA-256 and uploaded with upload_missing, unless the card's licence rules it out. Returns {hash: result}."""
    import yaml
    paths, out = {}, {}
    for card_path in card_paths:
        card = yaml.safe_load(open(card_path, encoding='utf-8'))
        root, slug = card_slug(card_path)
        for f in card.get('files', []):
            h = str(f.get('sha256', '')).lower()
            if f.get('inside') or results.get(h, {}).get('found') is not False or h in paths or h in out:
                continue
            why = why_not_upload(card) or (None if slug else 'not uploaded: the card is in no tool of registry/tools.json')
            if why:
                out[h] = {'found': False, 'upload_error': why}
                continue
            paths[h] = None
            for link in public_links(root, slug, h):
                into = os.path.join(folder, h)
                os.makedirs(into, exist_ok=True)
                try:
                    p, got = fetch_release.fetch(link, into)
                except (AssertionError, urllib.error.URLError, TimeoutError, OSError, ValueError, ImportError) as e:
                    print('%s  %s: %s' % (h, link, e))
                    continue
                if got == h:
                    paths[h] = p
                    break
    # Programs and archives first, so the run's MAX_UPLOADS go to what can carry malware rather than signatures or feeds.
    first = PROGRAMS + ('.zip', '.7z', '.rar', '.gz', '.pkz')
    out.update(upload_missing(key, dict(sorted(paths.items(), key=lambda x: not (x[1] or '').lower().endswith(first)))))
    return out


if __name__ == '__main__':
    cmd = sys.argv[1:2]
    if cmd == ['hash'] and len(sys.argv) == 4:
        sys.exit(hash_release(sys.argv[2], sys.argv[3]))
    if cmd == ['lookup'] and len(sys.argv) == 4:
        sys.exit(lookup_release(sys.argv[2], sys.argv[3]))
    if cmd == ['lookup'] and len(sys.argv) == 6 and sys.argv[4] == '--upload':
        sys.exit(lookup_release(sys.argv[2], sys.argv[3], sys.argv[5]))
    print(__doc__, file=sys.stderr)
    sys.exit(2)
