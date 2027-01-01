"""Compare the page files (ui/) a Tauri app's programs carry with the source's: embedded.py <Windows .exe> <Linux program> <ui folder>.

The Windows program keeps each file as a (pointer, length) pair to its path, followed by a pair to its brotli-compressed
bytes, as tools/tauri_extract.py reads them; each is unpacked and compared with the source's file of that path. The Linux
program is position-independent, so its pointers aren't in the file: there, the compressed files are found by unpacking at
every place in the stretch that holds the ones the two programs share. A text file checked out on Windows gets Windows line ends;
"same text" means only those differ. Tauri's build writes index.html anew from its parsed form, so there the elements,
attributes and texts are compared, and any extra ones printed. Needs pefile and brotli."""
import struct
import sys
from html.parser import HTMLParser
from pathlib import Path

import brotli
import pefile

exe, elf, ui = Path(sys.argv[1]), Path(sys.argv[2]).read_bytes(), Path(sys.argv[3])
pe, d = pefile.PE(exe, fast_load=True), exe.read_bytes()
base = pe.OPTIONAL_HEADER.ImageBase


def at(va):
    for s in pe.sections:
        a = va - base - s.VirtualAddress
        if 0 <= a < s.SizeOfRawData:
            return s.PointerToRawData + a
    return None


seen = {}
for s in pe.sections:
    if s.Name.rstrip(b'\0') not in (b'.rdata', b'.data'):
        continue
    for i in range(s.PointerToRawData, s.PointerToRawData + s.SizeOfRawData - 32, 8):
        p, n, q, m = struct.unpack_from('<QQQQ', d, i)
        a, b = (at(p), at(q)) if 2 <= n < 300 and 0 < m < len(d) else (None, None)
        if a and b and d[a:a + 1] == b'/' and d[a:a + n].isascii() and d[a:a + n].decode().isprintable():
            try:
                seen[d[a:a + n].decode()] = (d[b:b + m], brotli.decompress(d[b:b + m]))
            except brotli.error:
                pass


class Parts(HTMLParser):
    def __init__(self, text):
        super().__init__()
        self.all = []
        self.feed(text)

    def handle_starttag(self, tag, attrs):
        self.all.append((tag, tuple((k, v or '') for k, v in attrs)))

    def handle_data(self, text):
        if text.strip():
            self.all.append(' '.join(text.split()))


def compare(name, data):
    src = (ui / name[1:]).read_bytes()
    if src == data:
        return 'same bytes as the source'
    if data.replace(b'\r\n', b'\n') == src:
        return 'same text as the source (Windows line ends)'
    if name.endswith('.html'):
        a, b = Parts(src.decode()).all, Parts(data.decode()).all
        extra, left = [x for x in b if x not in a], [x for x in a if x not in b]
        return f'same elements, attributes and texts as the source; added: {extra or "none"}; left out: {left or "none"}'
    return 'DIFFERS from the source'


places = [elf.find(packed) for packed, _ in seen.values() if packed in elf]
linux = {}
for i in range(min(places) - 400_000, max(places) + 400_000):
    try:
        head = brotli.Decompressor().process(elf[i:i + 400])
    except brotli.error:
        continue
    for name in seen:
        src = (ui / name[1:]).read_bytes()
        if name not in linux and len(head) > 40 and head[:40] == src[:40]:
            out, unpack = b'', brotli.Decompressor()
            for j in range(i, len(elf)):  # a byte at a time: input after a file's end is an error
                try:
                    out += unpack.process(elf[j:j + 1])
                except brotli.error:
                    break
                if unpack.is_finished():
                    break
            linux[name] = out
for name, (packed, data) in sorted(seen.items()):
    print(f'{name}\n  Windows program: {compare(name, data)}')
    print('  Linux program:', compare(name, data) if packed in elf else compare(name, linux[name]) if name in linux else 'not found')
missing = {'/' + str(p.relative_to(ui)) for p in ui.rglob('*') if p.is_file()} - set(seen)
print('files of ui/ not in the Windows program:', sorted(missing) or 'none')
