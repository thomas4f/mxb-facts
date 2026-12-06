#!/usr/bin/env -S python3 -I
"""For a 64-bit Windows program file that keeps its symbol table (objdump -t names its functions): each named function, the
imports and functions it calls and the texts it loads by address (lea ...(%rip)), in the order they appear, so a call such as
MoveFileA can be read with the file names around it. It reads `objdump -d` and the file's own bytes; it runs nothing.
Evaluated: radare2 and Ghidra show the same, but neither is installed in the lab; objdump already names every call here.

usage: funcrefs.py <file> <function> [<function> ...]
"""
import re, struct, subprocess, sys

path, wanted = sys.argv[1], sys.argv[2:]
d = open(path, 'rb').read()
pe = struct.unpack_from('<I', d, 0x3C)[0]
nsec, optsize = struct.unpack_from('<H', d, pe + 6)[0], struct.unpack_from('<H', d, pe + 20)[0]
opt = pe + 24
base = struct.unpack_from('<Q', d, opt + 24)[0]
secs = [(va, max(vs, rs), raw) for _n, vs, va, rs, raw in (struct.unpack_from('<8sIIII', d, opt + optsize + 40 * i) for i in range(nsec))]


def text_at(va):
    o = next((va - base - s + raw for s, size, raw in secs if s <= va - base < s + size), None)
    if o is None: return None
    e = o
    while e < len(d) and e - o < 300 and (32 <= d[e] < 127 or d[e] in (9, 10, 13) or d[e] >= 0xA0): e += 1
    if e - o >= 2 and e < len(d) and d[e] == 0: return d[o:e].decode('cp1252', 'replace')
    return None


dis = subprocess.run(['objdump', '-d', '--no-show-raw-insn', path], capture_output=True, text=True, check=True).stdout
fn = None
out = {w: [] for w in wanted}
for line in dis.splitlines():
    m = re.match(r'[0-9a-f]+ <(.+)>:$', line)
    if m: fn = m.group(1); continue
    if fn not in out: continue
    m = re.search(r'\b(call|jmp)\s+(\*0x[0-9a-f]+\(%rip\)\s+# [0-9a-f]+ <__imp_([^>]+)>|[0-9a-f]+ <([^>+]+)>)', line)
    if m:
        name = m.group(3) or m.group(4)
        if m.group(1) == 'call' or m.group(3): out[fn].append('call ' + name)
        continue
    m = re.search(r'lea\s+0x[0-9a-f]+\(%rip\),%\w+\s+# ([0-9a-f]+)', line)
    if m:
        t = text_at(int(m.group(1), 16))
        if t is not None: out[fn].append('text ' + repr(t))
for w in wanted:
    print('== ' + w)
    for x in out[w]: print('  ' + x)
