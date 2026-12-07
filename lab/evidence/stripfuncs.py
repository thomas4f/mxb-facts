#!/usr/bin/env -S python3 -I
"""funcrefs.py for a 64-bit Windows program file without a symbol table (stripped): its functions are found from its
exception table (.pdata, one entry per function start; an instruction belongs to the nearest start before it) and named by
address (fn_<address>), calls through the import table are named from it (as iat.py prints it), and, as in funcrefs.py, each
function lists the imports and functions it calls and the texts it loads by address (lea ...(%rip)), in order. It reads
`objdump -d` and the file's own bytes; it runs nothing. Evaluated: Ghidra and radare2 name functions the same way (by address)
but aren't installed in the lab; objdump with the two tables gives what a card line needs.

usage: stripfuncs.py <file> calls <import> [<import> ...]   every function that calls one of these imports
       stripfuncs.py <file> fn <address> [<address> ...]    the functions that hold these addresses (hex)
       stripfuncs.py <file> text <words>                   every function that loads a text holding these words
"""
import bisect, re, struct, subprocess, sys

path, mode, args = sys.argv[1], sys.argv[2], sys.argv[3:]
d = open(path, 'rb').read()
pe = struct.unpack_from('<I', d, 0x3C)[0]
nsec, optsize = struct.unpack_from('<H', d, pe + 6)[0], struct.unpack_from('<H', d, pe + 20)[0]
opt = pe + 24
assert struct.unpack_from('<H', d, opt)[0] == 0x20B, 'not a 64-bit (PE32+) file'
base = struct.unpack_from('<Q', d, opt + 24)[0]
dirs = opt + 112
secs = [(va, max(vs, rs), raw) for _n, vs, va, rs, raw in (struct.unpack_from('<8sIIII', d, opt + optsize + 40 * i) for i in range(nsec))]


def off(rva):
    return next((rva - s + raw for s, size, raw in secs if s <= rva < s + size), None)


def cstr(o): return d[o:d.index(b'\0', o)].decode('ascii', 'replace')


# Import table: slot address -> name.
imp = {}
i = off(struct.unpack_from('<I', d, dirs + 8)[0])
while True:
    ilt, _t, _f, name, iat = struct.unpack_from('<IIIII', d, i)
    if not name: break
    k = 0
    while True:
        e = struct.unpack_from('<Q', d, off(ilt or iat) + 8 * k)[0]
        if not e: break
        imp[base + iat + 8 * k] = f'#{e & 0xFFFF}' if e >> 63 else cstr(off(e & 0x7FFFFFFF) + 2)
        k += 1
    i += 20
# Exception table: function starts.
prva, psize = struct.unpack_from('<II', d, dirs + 3 * 8)
po = off(prva)
starts = sorted({base + struct.unpack_from('<I', d, po + 12 * k)[0] for k in range(psize // 12)})


def fn_of(a):
    k = bisect.bisect_right(starts, a) - 1
    return f'fn_{starts[k]:x}' if k >= 0 else 'start'


def text_at(va):
    o = off(va - base)
    if o is None: return None
    e = o
    while e < len(d) and e - o < 300 and (32 <= d[e] < 127 or d[e] in (9, 10, 13) or d[e] >= 0xA0): e += 1
    if e - o >= 2 and e < len(d) and d[e] == 0: return d[o:e].decode('cp1252', 'replace')
    o2 = o  # a UTF-16 text (wide characters), as Windows' W functions take
    while o2 + 1 < len(d) and o2 - o < 600 and 32 <= d[o2] < 127 and d[o2 + 1] == 0: o2 += 2
    if o2 - o >= 4 and d[o2:o2 + 2] == b'\0\0': return 'L' + repr(d[o:o2].decode('utf-16-le'))
    return None


dis = subprocess.run(['objdump', '-d', '--no-show-raw-insn', path], capture_output=True, text=True, check=True).stdout
# A call to an import through a thunk (a lone `jmp *<slot>(%rip)`, as MinGW links them) is named after the import.
thunk = {int(m.group(1), 16): imp[int(m.group(2), 16)] for m in re.finditer(r'^\s*([0-9a-f]+):\s+jmp\s+\*0x[0-9a-f]+\(%rip\)\s+# (?:0x)?([0-9a-f]+)', dis, re.M)
         if int(m.group(2), 16) in imp}
refs = {}
for line in dis.splitlines():
    m = re.match(r'\s*([0-9a-f]+):\s+(.*)$', line)
    if not m: continue
    a, ins = int(m.group(1), 16), m.group(2)
    f = fn_of(a)
    m = re.search(r'\b(call|jmp)\s+\*0x[0-9a-f]+\(%rip\)\s+# (0x)?([0-9a-f]+)', ins)
    if m and int(m.group(3), 16) in imp:
        refs.setdefault(f, []).append((a, 'call ' + imp[int(m.group(3), 16)])); continue
    m = re.search(r'\bcall\s+(?:0x)?([0-9a-f]+)\b', ins)
    if m:
        t = int(m.group(1), 16)
        refs.setdefault(f, []).append((a, 'call ' + thunk.get(t, fn_of(t)))); continue
    m = re.search(r'lea\s+0x[0-9a-f]+\(%rip\),%\w+\s+# (0x)?([0-9a-f]+)', ins)
    if m:
        t = text_at(int(m.group(2), 16))
        if t is not None: refs.setdefault(f, []).append((a, 'text ' + (t if t.startswith('L') else repr(t))))
if mode == 'calls':
    pick = [f for f, r in refs.items() if any(x == 'call ' + n for _a, x in r for n in args)]
elif mode == 'fn':
    pick = list(dict.fromkeys(fn_of(int(x, 16)) for x in args))
elif mode == 'text':
    w = ' '.join(args)
    pick = [f for f, r in refs.items() if any(x.startswith('text') and w in x for _a, x in r)]
else:
    sys.exit(__doc__)
for f in sorted(pick):
    print('== ' + f)
    for a, x in refs.get(f, []): print(f'  {a:x}  {x}')
