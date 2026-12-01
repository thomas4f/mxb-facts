#!/usr/bin/env -S python3 -I
"""Puts back the text that Obfuscar's string hiding takes out of a .NET program, in code that ilspycmd decompiled, so the
code can be read and searched. Nothing is run.

usage: obfuscar_strings.py <folder ilspycmd wrote>

Obfuscar (an open-source .NET obfuscator, https://github.com/obfuscar/obfuscar, its HideStrings option) moves every string
of a program into one byte array in a class under <PrivateImplementationDetails>{<GUID>}, XORs byte i with (i ^ 0xAA) in
that class's static constructor, and replaces each string with a call to a method of that class that returns
Encoding.UTF8.GetString(array, offset, length). ilspycmd shows the array as `internal static byte[] _4 = new byte[n] {...}`,
the methods as `return _5[k] ?? _6(k, offset, length);` and the constructor's loop as `_4[i] = (byte)(_4[i] ^ i ^ 0xAA);`.
This reads those from the decompiled class, checks that its constructor is that loop, and rewrites every call
`<class>.<method>()` in the folder's .cs files as the C# string it returns; the class's own file is left as it is. It prints
the number of strings and of calls replaced.
"""
import json
import os
import re
import sys


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    top = sys.argv[1]
    cls = None
    for d, _, fs in os.walk(top):
        for f in fs:
            p = os.path.join(d, f)
            if f.endswith('.cs') and 'PrivateImplementationDetails' in d:
                t = open(p, encoding='utf-8').read()
                if '_6(int P_0, int P_1, int P_2)' in t:
                    cls = (p, t)
    if not cls:
        sys.exit('no Obfuscar string class found')
    path, t = cls
    if '_4[i] = (byte)(_4[i] ^ i ^ 0xAA);' not in t:
        sys.exit('the string class\'s constructor isn\'t the XOR loop this reads')
    name = re.search(r'internal class (\w+)', t).group(1)
    arr = re.search(r'internal static byte\[\] _4 = new byte\[(\d+)\]\s*\{([^}]*)\}', t)
    if not arr:
        sys.exit('the array isn\'t written out in the class (ilspycmd needs dotnet on PATH to show it)')
    data = bytes(int(x) for x in arr.group(2).replace('\n', ' ').split(',') if x.strip())
    if len(data) != int(arr.group(1)):
        sys.exit('the array\'s length doesn\'t match its declaration')
    data = bytes(b ^ (i & 0xFF) ^ 0xAA for i, b in enumerate(data))
    meth = {m: data[int(o):int(o) + int(n)].decode('utf-8')
            for m, o, n in re.findall(r'public static string (@?\w+)\(\)\s*\{\s*return _5\[\d+\] \?\? _6\(\d+, (\d+), (\d+)\);', t)}
    call = re.compile(re.escape(name) + r'\.(@?\w+)\(\)')
    n = 0
    for d, _, fs in os.walk(top):
        for f in fs:
            p = os.path.join(d, f)
            if not f.endswith('.cs') or p == path:
                continue
            s = open(p, encoding='utf-8').read()
            r, k = call.subn(lambda m: json.dumps(meth[m.group(1)], ensure_ascii=False) if m.group(1) in meth else m.group(0), s)
            if k:
                open(p, 'w', encoding='utf-8').write(r)
                n += k
    print(f'{name}: {len(meth)} strings, {n} calls replaced')


main()
