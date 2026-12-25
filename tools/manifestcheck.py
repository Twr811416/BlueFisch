#!/usr/bin/env python3
"""Checks that what players download is complete and consistent: every file in manifest.txt has
the listed SHA-256, every module BlueFisch.Main.ahk includes is listed, and BlueFisch.zip carries
the same files. Exit 1 on any mismatch.   python3 tools/manifestcheck.py [repo folder]"""
import hashlib, os, re, sys, zipfile
root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
P = lambda *a: os.path.join(root, *a)
sha = lambda b: hashlib.sha256(b).hexdigest()
bad, listed = [], {}
for ln in open(P('manifest.txt'), encoding='utf-8-sig').read().split():
    if ln.startswith('file=') and '|' in ln:
        f, h = ln[5:].split('|', 1)
        if f in listed: bad.append(f'{f}: listed twice')
        listed[f] = h.lower()
if not listed: bad.append('manifest.txt lists no files')
for f, h in listed.items():
    if not os.path.exists(P(f)): bad.append(f'{f}: listed but missing')
    elif sha(open(P(f), 'rb').read()) != h: bad.append(f'{f}: hash differs from manifest.txt')
main = open(P('BlueFisch.Main.ahk'), encoding='utf-8-sig').read()
for f in re.findall(r'^#Include %A_ScriptDir%\\(\S+)', main, re.M):
    if f not in listed: bad.append(f'{f}: included by Main but not in manifest.txt')
z = zipfile.ZipFile(P('BlueFisch.zip')); names = {os.path.basename(n): n for n in z.namelist()}
for f, h in listed.items():
    if f not in names: bad.append(f'{f}: not in BlueFisch.zip')
    elif sha(z.read(names[f])) != h: bad.append(f'{f}: BlueFisch.zip has another version')
print('\n'.join('FAIL  ' + b for b in bad) or f'ok    manifest, files and zip agree ({len(listed)} files)')
sys.exit(1 if bad else 0)
