#!/usr/bin/env -S python3 -I
"""The assets a release ships (C4): its fonts, images, sounds and 3D models, what each font and media file says about who made
it, and the files that credit or license them. Nothing is run.

usage: assets.py <release file or folder> ...

Each file given, and every file inside it (unpacked by releasewalk.py the way the run.sh scripts unpack them), is sorted by
its kind from its name. Printed:
- every font (.ttf, .otf, .ttc, .woff, .fnt), and every font stored whole inside a program file, with what its own name table says: family (name 1), copyright (0), maker (8),
  designer (9) and licence (13), cut to 160 characters; for the game's bitmap font (.fnt), the name of the font it was drawn from,
  which it starts with; a .woff2 is listed without them (brotli isn't read here);
- every image, sound or model whose own metadata names a maker or a copyright (PNG text chunks, JPEG EXIF and XMP, RIFF
  INFO, ID3 tags), with those words;
- every file whose name says it credits or licenses (licen[cs]e, copying, notice, credits, attribution, third-party, OFL),
  with its first line;
- a count of images, sounds and models by folder, so a large set is summed rather than listed.
"""
import os
import re
import struct
import sys
import zlib
from collections import Counter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import releasewalk  # noqa: E402

FONT = ('.ttf', '.otf', '.ttc', '.woff', '.woff2', '.fnt')
IMAGE = ('.png', '.jpg', '.jpeg', '.tga', '.dds', '.bmp', '.gif', '.webp', '.ico', '.svg', '.psd', '.tif', '.tiff')
SOUND = ('.wav', '.ogg', '.mp3', '.flac', '.m4a', '.opus')
MODEL = ('.edf', '.hrc', '.fbx', '.obj', '.gltf', '.glb', '.blend', '.3ds', '.dae', '.mdl')
CREDIT = re.compile(r'licen[cs]e|copying|notice|credits?\b(?![-_]card)|attribution|third[-_ ]?party|\bofl\b', re.I)
META = re.compile(rb'(?:Copyright|Author|Artist|Creator|Source|Rights|IART|ICOP|TPE1|TCOP)[\x00-\x20:=>"\']{1,8}([\x20-\x7e]{3,160})')
NAMES = {1: 'family', 0: 'copyright', 8: 'maker', 9: 'designer', 13: 'licence'}
COUNT = Counter()


def sfnt_names(d, at=0):
    n = struct.unpack_from('>H', d, at + 4)[0]
    for i in range(n):
        tag, _, off, _ = struct.unpack_from('>4sIII', d, at + 12 + 16 * i)
        if tag != b'name':
            continue
        _, count, strs = struct.unpack_from('>HHH', d, off)
        got = {}
        for k in range(count):
            pid, eid, _, nid, ln, so = struct.unpack_from('>HHHHHH', d, off + 6 + 12 * k)
            if nid not in NAMES or nid in got:
                continue
            raw = d[off + strs + so:off + strs + so + ln]
            s = raw.decode('utf-16-be', 'replace') if pid in (0, 3) else raw.decode('latin-1')
            got[nid] = ' '.join(s.split())[:160]
        return [f'{NAMES[k]}: {got[k]}' for k in sorted(NAMES, key=lambda x: (x != 1, x)) if k in got]
    return []


def woff(d):
    """A .woff unpacked to its sfnt tables (zlib per table), enough for the name table."""
    n = struct.unpack_from('>H', d, 12)[0]
    tables, out = [], bytearray(12 + 16 * n)
    struct.pack_into('>4sH', out, 0, d[4:8], n)
    for i in range(n):
        tag, off, clen, olen, _ = struct.unpack_from('>4sIIII', d, 44 + 20 * i)
        body = d[off:off + clen]
        tables.append((tag, body if clen == olen else zlib.decompress(body)))
    for i, (tag, body) in enumerate(tables):
        struct.pack_into('>4sIII', out, 12 + 16 * i, tag, 0, len(out), len(body))
        out += body + b'\0' * (-len(body) % 4)
    return bytes(out)


def font(d):
    if d[:4] == b'FNT\0':
        return ['made from: ' + d[4:d.index(b'\0', 4)].decode('latin-1')]  # the game's bitmap font: the font it was drawn from
    try:
        if d[:4] in (b'\0\1\0\0', b'OTTO', b'true'):
            return sfnt_names(d)
        if d[:4] == b'ttcf':
            return sfnt_names(d, struct.unpack_from('>I', d, 12)[0])
        if d[:4] == b'wOFF':
            return sfnt_names(woff(d))
    except (struct.error, zlib.error, IndexError):
        return ['(name table not readable)']
    return []


def embedded(d):
    """Fonts stored whole inside a program file: an sfnt header whose table directory names glyph and name tables."""
    for m in re.finditer(rb'(?:\x00\x01\x00\x00|OTTO)\x00[\x06-\x28]', d):
        at = m.start()
        n = struct.unpack_from('>H', d, at + 4)[0]
        tags = {d[at + 12 + 16 * i:at + 16 + 16 * i] for i in range(n)}
        if b'name' in tags and tags & {b'glyf', b'CFF '} and all(re.fullmatch(rb'[ -~]{4}', t) for t in tags):
            try:
                yield at, sfnt_names(d[at:])
            except (struct.error, IndexError):
                yield at, ['(name table not readable)']


def scan(path, shown, d):
    low = path.lower()
    ext = os.path.splitext(low)[1]
    name = os.path.basename(low)
    if ext in FONT:
        print(f'font: {shown}')
        for line in font(d):
            print('  ' + line)
    elif d[:2] == b'MZ' or ext in ('.dll', '.node', '.pyd', '.so'):
        for at, lines in embedded(d):
            print(f'font inside {shown} at byte {at}')
            for line in lines:
                print('  ' + line)
    elif ext in IMAGE + SOUND + MODEL:
        kind = 'image' if ext in IMAGE else 'sound' if ext in SOUND else 'model'
        COUNT[(kind, os.path.dirname(shown) or '.')] += 1
        found = sorted({m.group(0).decode('latin-1').strip() for m in META.finditer(d[:65536] + d[-4096:])
                        if not m.group(1).startswith(b'Adobe XMP')})
        if found:
            print(f'{kind} with maker metadata: {shown}')
            for f in found[:6]:
                print('  ' + ' '.join(f.split())[:200])
    if CREDIT.search(name) and b'\0' not in d[:2048]:
        first = next((x.strip() for x in d[:4096].decode('utf-8', 'replace').splitlines() if x.strip()), '')
        print(f'credit or licence file: {shown}')
        print('  first line: ' + first[:160])


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    n = releasewalk.walk(sys.argv[1:], scan)
    for (kind, folder), c in sorted(COUNT.items()):
        print(f'{c} {kind}{"s" if c > 1 else ""} in {folder}')
    print(f'{n} files read')


if __name__ == '__main__':
    main()
