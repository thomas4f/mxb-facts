"""usage: literals.py <source.cpp> <plugin.dlo>: every text literal of 4 or more characters in the source, and whether the plugin holds it"""
import re, sys
src = open(sys.argv[1]).read(); dlo = open(sys.argv[2], 'rb').read()
src = re.sub(r'(?m)^\s*(#include.*|//.*)$', '', src)
seen = []
for s in re.findall(r'"((?:[^"\\\n]|\\.)*)"', src):
    s = re.sub(r'\\(.)', lambda m: {'r': '\r', 'n': '\n', 't': '\t'}.get(m[1], m[1]), s)
    if len(s) >= 4 and s not in seen: seen.append(s)
found = [s for s in seen if s.encode() in dlo]
print(len(seen), 'texts in the source,', len(found), 'of them in the plugin')
for s in seen:
    if s not in found: print('not found whole:', repr(s))
