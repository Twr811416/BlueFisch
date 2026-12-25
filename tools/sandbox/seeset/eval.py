#!/usr/bin/env python3
"""Scores BlueFisch's base reader (BfSee) on a fixed test set, under Wine with the real AutoHotkey.

  python3 eval.py <set dir> <ref> [ahk.exe]
     <set dir>  frames made by make_lab.js (+ real ones): <k>.bin (762x29 top-down BGRA) and meta.json
     <ref>      'work' for the working copy of BlueFisch.Main.ahk, or a git ref (HEAD, dev, a commit)

Each frame is read twice: with the bar's width unknown (the start of a fight) and known (the rest
of it). A bar is right when both sides are within 8 px, a fish when it is within 8 px. Real game
frames have no true fish position, so they only count for the bar. Prints the totals per rod and
the time per frame (all frames, width known).
"""
import json, os, subprocess, sys, tempfile
from collections import defaultdict

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
WINE = '/usr/lib/wine/wine64'

def source(ref):
    """BlueFisch.Main.ahk followed by its module files (BlueFisch.<Name>.ahk, not the launcher)."""
    if ref == 'work':
        names = sorted(f for f in os.listdir(REPO) if f.startswith('BlueFisch.') and f.endswith('.ahk') and f not in ('BlueFisch.ahk', 'BlueFisch.Main.ahk'))
        return '\n'.join(open(os.path.join(REPO, f), encoding='utf-8-sig').read() for f in ['BlueFisch.Main.ahk'] + names)
    ls = subprocess.run(['git', '-C', REPO, 'ls-tree', '--name-only', ref], capture_output=True, check=True).stdout.decode().split()
    names = sorted(f for f in ls if f.startswith('BlueFisch.') and f.endswith('.ahk') and f not in ('BlueFisch.ahk', 'BlueFisch.Main.ahk'))
    return '\n'.join(subprocess.run(['git', '-C', REPO, 'show', ref + ':' + f], capture_output=True, check=True).stdout.decode('utf-8-sig') for f in ['BlueFisch.Main.ahk'] + names)

def winpath(p):
    return 'Z:' + os.path.abspath(p).replace('/', '\\')

def main():
    setdir, ref = sys.argv[1], sys.argv[2]
    ahk = sys.argv[3] if len(sys.argv) > 3 else None
    meta = json.load(open(os.path.join(setdir, 'meta.json')))
    src = source(ref)
    src = src.replace('\r\n', '\n')
    i = src.index('BfSeeParams() {'); j = src.index('\n}\n', src.index('BfSeeMean(S, W, n, a, b) {')) + 3
    lines = ['#NoEnv', 'SetBatchLines, -1', 'out := {}, res := ""']
    for m in meta:
        lines.append('FileRead, b%d, *c %s' % (m['k'], winpath(os.path.join(setdir, '%d.bin' % m['k']))))
    for m in meta:
        w = round(m['barR'] - m['barL'])
        for wp in (0, w):
            lines.append('BfSee(&b%d, 762, 29, %d, -1, out)' % (m['k'], wp))
            lines.append('res .= "%d %d " . Round(out.barL) . " " . Round(out.barR) . " " . Round(out.fish) . "`n"' % (m['k'], wp))
    lines += ['DllCall("QueryPerformanceFrequency", "Int64*", f)', 'DllCall("QueryPerformanceCounter", "Int64*", a)']
    for m in meta:
        lines.append('BfSee(&b%d, 762, 29, %d, -1, out)' % (m['k'], round(m['barR'] - m['barL'])))
    lines += ['DllCall("QueryPerformanceCounter", "Int64*", e)',
              'res .= "time " . Round((e - a) * 1000 / f / %d, 2) . "`n"' % len(meta),
              'FileAppend, %res%, *', 'ExitApp']
    body = '\r\n'.join(lines) + '\r\n' + src[i:j].replace('\r\n', '\n').replace('\n', '\r\n')
    work = tempfile.mkdtemp(dir='/tmp/claude-0' if os.path.isdir('/tmp/claude-0') else None)
    hp = os.path.join(work, 'h.ahk')
    open(hp, 'w', encoding='utf-8-sig', newline='').write(body)
    if not ahk:
        subprocess.run(['unzip', '-o', '-q', '-j', os.path.join(REPO, 'BlueFisch.zip'), 'BlueFisch/BlueFisch.exe', '-d', work], check=True)
        ahk = os.path.join(work, 'BlueFisch.exe')
    env = dict(os.environ, WINEDEBUG='-all')
    env.pop('TMPDIR', None)                      # Wine here crashes at start with TMPDIR set
    env.setdefault('WINEPREFIX', '/root/wpfx')
    r = subprocess.run(['xvfb-run', '-a', WINE, ahk, '/ErrorStdOut', hp], capture_output=True, env=env, cwd=work, timeout=900)
    out = r.stdout.decode('utf-8', 'replace').splitlines()
    tot = defaultdict(lambda: [0, 0, 0, 0])      # bar right, bar tried, fish right, fish tried
    t = '?'
    for ln in out:
        p = ln.split()
        if not p or not (p[0] == 'time' or p[0].isdigit()): continue
        if p[0] == 'time': t = p[1]; continue
        k, wp, bl, br, fx = map(int, p[:5]); m = meta[k]
        key = (m['src'] + ' ' + m['rod'], 'known' if wp else 'blind')
        good = abs(bl - max(0, m['barL'])) <= 8 and abs(br - min(761, m['barR'])) <= 8
        tot[key][0] += good; tot[key][1] += 1
        if m.get('fish') is not None and 0 <= m['fish'] <= 761:
            tot[key][2] += abs(fx - m['fish']) <= 8; tot[key][3] += 1
    if not tot:
        print('no results - AutoHotkey said:', r.stderr.decode('utf-8', 'replace')[-800:]); return
    sb = [0, 0, 0, 0]
    for key in sorted(tot):
        a = tot[key]; sb = [x + y for x, y in zip(sb, a)]
        print('  %-24s %-5s bar %3d/%-3d fish %s' % (key[0], key[1], a[0], a[1], '%3d/%-3d' % (a[2], a[3]) if a[3] else '  -'))
    print('%s: bar %d/%d (%.1f%%), fish %d/%d (%.1f%%), %s ms per frame' % (ref, sb[0], sb[1], 100 * sb[0] / sb[1], sb[2], sb[3], 100 * sb[2] / max(1, sb[3]), t))

if __name__ == '__main__':
    main()
