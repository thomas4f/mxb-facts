#!/usr/bin/env -S python3 -I
"""Compare the rider mesh a plugin's source builds in (MXGore's gore_tables.inc: kBindPos, kUv and kIdx, the default MX
rider's most detailed mesh, "generated from rider.edf") with the game's own rider/riders/default_mx/rider.edf, from the
MX Bikes demo's rider.pkz. In rider.edf that mesh starts at offset 0x138: a u32 vertex count n, then one array after another,
n entries each (positions, 3 floats; first UVs, 2 floats; then the rest of 18 floats per vertex in all), then a u32 triangle
count and u32 indices. The
source writes positions with 4 decimals and UVs with 5, so each game value is rounded the same way before comparing; the
indices are compared exactly.

With a third file, the built plugin, it also looks for the source's index list (as u16) and positions (as f32) in it.

usage: edfcmp.py <gore_tables.inc> <rider.edf> [<plugin>]"""
import re
import struct
import sys

src = open(sys.argv[1], encoding='utf-8').read()
edf = open(sys.argv[2], 'rb').read()


def arr(name, conv):
    body = re.search(r'\b' + name + r'\[\d*\]\s*=\s*\{([^}]*)\}', src).group(1)
    return [conv(x.strip().rstrip('f')) for x in body.split(',') if x.strip()]


pos, uv, idx = arr('kBindPos', float), arr('kUv', float), arr('kIdx', int)
n = struct.unpack_from('<I', edf, 0x138)[0]
v = struct.unpack_from('<%df' % (18 * n), edf, 0x13c)
o = 0x13c + 72 * n
tris = struct.unpack_from('<I', edf, o)[0]
gi = struct.unpack_from('<%dI' % (3 * tris), edf, o + 4)
print(f'rider.edf mesh at 0x138: {n} vertices, {tris} triangles ({3 * tris} indices)')
print(f'source: {len(pos) // 3} positions, {len(uv) // 2} UVs, {len(idx)} indices')
same_pos = sum(all(round(v[3 * k + c], 4) == round(pos[3 * k + c], 4) for c in range(3)) for k in range(min(n, len(pos) // 3)))
same_uv = sum(all(round(v[3 * n + 2 * k + c], 5) == round(uv[2 * k + c], 5) for c in range(2)) for k in range(min(n, len(uv) // 2)))
print(f'positions equal to 4 decimals: {same_pos} of {n}')
print(f'first UVs equal to 5 decimals: {same_uv} of {n}')
print(f'indices equal: {sum(a == b for a, b in zip(gi, idx))} of {len(gi)}; same list: {list(gi) == idx}')
if len(sys.argv) > 3:
    dlo = open(sys.argv[3], 'rb').read()
    print(f'in the plugin: index list as u16 at offset {dlo.find(struct.pack("<%dH" % len(idx), *idx))} (-1 = not found); '
          f'positions as f32 at offset {dlo.find(struct.pack("<%df" % len(pos), *pos))}')
