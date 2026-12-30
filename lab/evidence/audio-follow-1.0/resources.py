#!/usr/bin/env -S python3 -I
"""Writes out the five files Audio Follow's Setup carries as RT_RCDATA resources 101 to 105, by the names Setup gives them.
usage: resources.py <MXB-AudioFollow-Setup.exe> <folder>"""
import os, struct, sys

NAMES = {101: 'AudioFollow.dlo', 102: 'soft_oal.dll', 103: 'COPYING.txt', 104: 'openal-soft-1.25.2.tar.gz', 105: 'follow.c'}
d = open(sys.argv[1], 'rb').read()
pe = struct.unpack_from('<I', d, 0x3C)[0]
nsec, optsize = struct.unpack_from('<H', d, pe + 6)[0], struct.unpack_from('<H', d, pe + 20)[0]
secs = [struct.unpack_from('<IIII', d, pe + 24 + optsize + 40 * i + 8) for i in range(nsec)]


def off(rva):
    return next(raw + rva - va for vs, va, rs, raw in secs if va <= rva < va + max(vs, rs))


base = off(struct.unpack_from('<I', d, pe + 24 + 112 + 16)[0])


def entries(o):
    n = sum(struct.unpack_from('<HH', d, o + 12))
    return [struct.unpack_from('<II', d, o + 16 + 8 * i) for i in range(n)]


for kind, p in entries(base):
    for name, q in entries(base + (p & 0x7FFFFFFF)):
        for _lang, r in entries(base + (q & 0x7FFFFFFF)):
            rva, size = struct.unpack_from('<II', d, base + r)
            if kind == 10 and name in NAMES:
                with open(os.path.join(sys.argv[2], NAMES[name]), 'wb') as f:
                    f.write(d[off(rva):off(rva) + size])
                print(name, NAMES[name], size)
