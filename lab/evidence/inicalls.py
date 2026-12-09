#!/usr/bin/env -S python3 -I
# usage: inicalls.py <file> <from> <to> <reg>
# For a plugin without function names: lists each call through register <reg> (such as rbx, which the compiler loaded
# with GetPrivateProfileIntA) between addresses <from> and <to> (hex), with the text its key argument points at (the last
# "lea ...(%rip),%rdx" before it) and its default (the last value put in r8d: "mov $N,%r8d" or "xor %r8d,%r8d").
# objdump shows each piece on its own line; this only puts them side by side, with the address of each, so every line can
# be checked against the disassembly.
import re, subprocess, sys
f, a, b, reg = sys.argv[1], int(sys.argv[2], 16), int(sys.argv[3], 16), sys.argv[4]
data = open(f, 'rb').read()
hdr = subprocess.run(['objdump', '-h', f], capture_output=True, text=True).stdout
secs = [(int(m[1], 16), int(m[0], 16), int(m[2], 16)) for m in re.findall(r'\s\S+\s+([0-9a-f]+)\s+([0-9a-f]+)\s+[0-9a-f]+\s+([0-9a-f]+)\s', hdr)]
def text(va):
    for vma, size, off in secs:
        if vma <= va < vma + size:
            o = off + va - vma
            return data[o:o + 64].split(b'\0')[0].decode('latin1')
    return '?'
dis = subprocess.run(['objdump', '-d', '--no-show-raw-insn', '--start-address=' + hex(a), '--stop-address=' + hex(b), f],
                     capture_output=True, text=True).stdout
key = dflt = None
for line in dis.splitlines():
    m = re.search(r'^\s*([0-9a-f]+):\s+lea\s+\S+\(%rip\),%rdx\s+# 0x([0-9a-f]+)', line)
    if m: key = (m[1], text(int(m[2], 16)))
    m = re.search(r'^\s*([0-9a-f]+):\s+mov\s+\$0x([0-9a-f]+),%r8d', line)
    if m: dflt = (m[1], int(m[2], 16))
    m = re.search(r'^\s*([0-9a-f]+):\s+xor\s+%r8d,%r8d', line)
    if m: dflt = (m[1], 0)
    m = re.search(r'^\s*([0-9a-f]+):\s+call\s+\*%' + reg + r'\s*$', line)
    if m:
        print(f'call at {m[1]}: key {key[1] if key else "?"} (lea at {key[0] if key else "?"}), default {dflt[1] if dflt else "?"} (at {dflt[0] if dflt else "?"})')
        key = dflt = None
