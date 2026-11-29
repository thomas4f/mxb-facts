#!/usr/bin/env -S python3 -I
"""Unpacks a release the way the cards' run.sh scripts do, for the scanners beside it (privileges.py, downloadmark.py,
assets.py): zip (and a PyInstaller program's payload.zip), NSIS and 7z with 7-Zip, PyInstaller programs with
tools/carchive.py, Electron app.asar with asar.py, .NET single-file bundles with netbundle.py. Nothing is run.

walk(paths, visit) calls visit(path, shown, data) for each file given and every file inside it, recursively, in a scratch
folder it removes afterwards; shown is the path as printed (an unpacked file as "outer > inner"). It returns the count.
"""
import os
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
TOOLS = os.path.join(HERE, '..', '..', 'tools')


def unpack(path, d, work):
    """A folder with what the file holds, or None when it holds nothing this tool unpacks."""
    out = tempfile.mkdtemp(dir=work)
    low = path.lower()
    try:
        if d[:4] == b'PK\x03\x04' and zipfile.is_zipfile(path):
            with zipfile.ZipFile(path) as z:
                for i in z.infolist():
                    name = i.filename.replace('\\', '/')
                    if name.endswith('/') or '..' in name.split('/'):
                        continue
                    dst = os.path.join(out, name.lstrip('/'))
                    os.makedirs(os.path.dirname(dst), exist_ok=True)
                    with z.open(i) as s, open(dst, 'wb') as t:
                        shutil.copyfileobj(s, t)
            return out
        if low.endswith('.asar'):
            subprocess.run([sys.executable, '-I', os.path.join(HERE, 'asar.py'), path, out], check=True, capture_output=True)
            return out
        if d[:2] == b'MZ':
            if b'MEI\x0c\x0b\x0a\x0b\x0e' in d[-4096:] or d.rfind(b'MEI\x0c\x0b\x0a\x0b\x0e') > 0:
                subprocess.run([sys.executable, '-I', os.path.join(TOOLS, 'carchive.py'), path, out], check=True, capture_output=True)
                return out
            if bytes.fromhex('8b1202b96a612038727b930214d7a03213f5b9e6efae3318ee3b2dce24b36aae') in d:
                subprocess.run([sys.executable, '-I', os.path.join(HERE, 'netbundle.py'), path, out], check=True, capture_output=True)
                return out
            t = subprocess.run(['7z', 'l', path], capture_output=True, text=True).stdout
            if re.search(r'^Type = (Nsis|7z)$', t, re.M):
                subprocess.run(['7z', 'x', '-y', '-o' + out, path], check=True, capture_output=True)
                return out
        elif d[:6] == b"7z\xbc\xaf'\x1c":
            subprocess.run(['7z', 'x', '-y', '-o' + out, path], check=True, capture_output=True)
            return out
    except (subprocess.CalledProcessError, zipfile.BadZipFile, OSError) as e:
        print(f'  (could not unpack: {e})')
    shutil.rmtree(out, ignore_errors=True)
    return None


def walk(paths, visit):
    work = tempfile.mkdtemp()
    count = [0]

    def one(path, shown):
        count[0] += 1
        d = open(path, 'rb').read()
        visit(path, shown, d)
        inner = unpack(path, d, work)
        if inner:
            folder(inner, shown + ' > ')
            shutil.rmtree(inner, ignore_errors=True)

    def folder(f, prefix):
        for root, dirs, files in os.walk(f):
            dirs.sort()
            for n in sorted(files):
                p = os.path.join(root, n)
                if os.path.islink(p) or not os.path.isfile(p):
                    continue
                one(p, prefix + os.path.relpath(p, f))

    try:
        for a in paths:
            if os.path.isdir(a):
                folder(a, '')
            else:
                one(a, a)
    finally:
        shutil.rmtree(work, ignore_errors=True)
    return count[0]
