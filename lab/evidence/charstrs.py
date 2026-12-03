#!/usr/bin/env -S python3 -I
"""The text an obfuscated .NET program spells out one character at a time (ArmDot and similar): ILSpy decompiles each such
string to `new char[N]` followed by N lines `...[i] = <code>;`. Prints file:line and the string rebuilt from those codes, so
a card can quote what the program shows and checks without running it. Nothing is run.

usage: charstrs.py <decompiled .cs file> ...
"""
import re
import sys

for path in sys.argv[1:]:
    lines = open(path, encoding='utf-8').read().split('\n')
    for i, line in enumerate(lines):
        m = re.search(r'new char\[(\d+)\]', line)
        if not m or m[1] == '0':
            continue
        n, chars = int(m[1]), {}
        for nxt in lines[i + 1:]:
            if len(chars) == n or 'new char[' in nxt:
                break
            k = re.search(r'\)\[(\d+)\] = (\d+);', nxt)
            if k:
                chars[int(k[1])] = chr(int(k[2]))
        print(f'{path.rsplit("/", 1)[-1]}:{i + 1}: {"".join(chars.get(x, "?") for x in range(n))!r}')
