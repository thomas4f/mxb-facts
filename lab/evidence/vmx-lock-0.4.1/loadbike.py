#!/usr/bin/env python3
"""What the game function the swaps go through loads: loadbike.py <the demo's mxbikes.exe>. The function is the one
vmxl.dlo changes to load a swap (code.txt, "swap"), at its address in this build. It lists the texts it and the functions it calls use: the files they
read. Only the texts are printed, none of the game's code."""
import re, struct, subprocess, sys
f = sys.argv[1]; d = open(f, 'rb').read(); p = struct.unpack_from('<I', d, 0x3c)[0]
base = struct.unpack_from('<Q', d, p + 48)[0]; o = p + 24 + struct.unpack_from('<H', d, p + 20)[0]
S = [struct.unpack_from('<4I', d, o + i * 40 + 8) for i in range(struct.unpack_from('<H', d, p + 6)[0])]
off = lambda r: next((ro + r - va for _, va, rs, ro in S if va <= r < va + rs), None)
start = 0x140045420  # beta21g demo, SHA-256 of the installer in lab/real-game/games.json
def texts(a, n):
    out, calls = [], []
    for line in subprocess.run(['objdump', '-d', '--no-show-raw-insn', f'--start-address={a}', f'--stop-address={a + n}', f], capture_output=True, text=True).stdout.splitlines():
        m = re.search(r'lea .*# 0x([0-9a-f]+)', line); c = re.search(r'call +0x([0-9a-f]+)$', line)
        if m and (q := off(int(m[1], 16) - base)):
            s = d[q:q + 60].split(b'\0')[0]
            if len(s) > 2 and all(32 <= x < 127 for x in s): out.append(s.decode())
        if c: calls.append(int(c[1], 16))
    return out, calls
own, calls = texts(start, 0x598); print('LoadBike itself:', own)
for c in dict.fromkeys(calls):
    if t := texts(c, 0x500)[0]: print(f'called from it, {c:x} (its first 0x500 bytes):', t)
