#!/usr/bin/env -S python3 -I
"""MX Setup Lab's installer carries the plugin and its data files as plain bytes (source/installer.c includes them from
installer_payload.h, which the release doesn't ship). This finds every Windows program file inside the installer by its
MZ/PE header, writes the one after the installer's own to <out>/suspension_lab.dlo, and prints where each other release
file sits in the installer, byte for byte.

usage: payload.py <installer.exe> <out folder> <release file>...
"""
import hashlib, os, struct, sys

exe, out, others = sys.argv[1], sys.argv[2], sys.argv[3:]
d = open(exe, 'rb').read()
pes = []
i = d.find(b'MZ')
while i >= 0:
    if i + 0x40 <= len(d):
        e = struct.unpack_from('<I', d, i + 0x3C)[0]
        if e < 0x1000 and d[i + e:i + e + 4] == b'PE\0\0':
            pes.append(i)
    i = d.find(b'MZ', i + 1)
for o in pes:
    p = o + struct.unpack_from('<I', d, o + 0x3C)[0]
    nsec, optsize = struct.unpack_from('<HH', d, p + 6)[0], struct.unpack_from('<H', d, p + 20)[0]
    sec = p + 24 + optsize
    end = max(sum(struct.unpack_from('<II', d, sec + 40 * k + 16)) for k in range(nsec))
    print(f'program file at byte {o}: {end} bytes, sha256 {hashlib.sha256(d[o:o + end]).hexdigest()}')
    if o:
        with open(os.path.join(out, 'suspension_lab.dlo'), 'wb') as f:
            f.write(d[o:o + end])
        print('  written as suspension_lab.dlo')
for f in others:
    b = open(f, 'rb').read()
    at = d.find(b)
    print(f'{f}: {len(b)} bytes, ' + (f'found whole at byte {at}' if at >= 0 else 'not found'))
