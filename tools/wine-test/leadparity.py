#!/usr/bin/env python3
"""BfLead (BlueFisch.Steer.ahk) must press exactly as the original it was tested as
(lead_reference.py). Both get the same made-up fights, with missing and wrong readings; the bar
follows the original's presses. Also checks that BfLead starts afresh after a long gap.

  BF_WINEPREFIX=... python3 tools/wine-test/leadparity.py [other copy of BlueFisch.Steer.ahk]
"""
import os, random, re, subprocess, sys, tempfile
from lead_reference import Controller
HERE = os.path.dirname(os.path.abspath(__file__)); REPO = os.path.join(HERE, '..', '..')
def fights(n=8, steps=600):
    r = random.Random(11); out = []
    for i in range(n):
        c = Controller(); half = r.choice([46, 80, 140, 220]); t = 5000.0 * r.random(); x = 381.; v = 0.; f = 381.; fv = 0.; old = 0; pend = [0, 0]; seq = []
        up, dn, top = r.choice([(1000, 1000, 570), (1800, 1800, 690), (900, 1500, 610)])
        for k in range(steps):
            dt = r.uniform(1/60, 1/20) if k else 0; t += dt
            fv = 0 if r.random() < .05 else r.uniform(-400, 400) if r.random() < .06 else fv; f = min(762, max(0, f + fv * dt))
            v = max(-top, min(top, v + (up if pend.pop(0) else -dn) * dt)); x += v * dt
            if x < half: x, v = half, -.3 * v
            if x > 762 - half: x, v = 762 - half, -.3 * v
            z = lambda p, miss: None if r.random() < miss else round(r.uniform(0, 762) if r.random() < .02 else p + r.gauss(0, 3), 2)
            t = round(t, 5); b, g = z(x, .04), z(f, .05)
            w = int(bool(c.act(t, 0, b, g, half))); seq.append((t, b, g, half, old, w)); old = w; pend.append(w)
        out.append(seq)
    return out
def main():
    src = open(sys.argv[1] if len(sys.argv) > 1 else os.path.join(REPO, 'BlueFisch.Steer.ahk'), encoding='utf-8-sig').read()
    a = re.search(r'^BfLead\(.*\)\s*\{\s*$', src, re.M).start(); fn = src[a:src.index('\n}\n', a) + 3]
    F = fights(); q = lambda p: '""' if p is None else str(p)
    L = ['#NoEnv', 'SetBatchLines, -1', 'res := ""']
    for seq in F:
        L.append('BfLead("reset")')
        for t, b, g, h, old, w in seq: L.append('res .= BfLead({t: %s, bar: %s, fish: %s, half: %s, down: %d})' % (t, q(b), q(g), h, old))
    # held for 2 s without being asked, yet the bar is seen on the left: a fresh start believes that
    #   and holds towards the fish (carrying on, it would think the bar is at the right wall); and
    #   the other way round
    for bar, fish, down in ((100, 400, 1), (660, 360, 0)):
        L += ['BfLead("reset")', 'BfLead({t: 10, bar: 381, fish: 381, half: 80, down: 0})',
              'res .= BfLead({t: 12, bar: %d, fish: %d, half: 80, down: %d})' % (bar, fish, down)]
    L += ['FileAppend, %res%, *', 'ExitApp']
    d = tempfile.mkdtemp(); p = os.path.join(d, 'p.ahk')
    open(p, 'w', encoding='utf-8-sig', newline='').write(('\n'.join(L) + '\n' + fn).replace('\n', '\r\n'))
    subprocess.run(['unzip', '-o', '-q', '-j', os.path.join(REPO, 'BlueFisch.zip'), 'BlueFisch/BlueFisch.exe', '-d', d], check=True)
    env = dict(os.environ, WINEDEBUG='-all', WINEPREFIX=os.environ.get('BF_WINEPREFIX', os.path.expanduser('~/.bluefisch-wine'))); env.pop('TMPDIR', None)
    r = subprocess.run(['xvfb-run', '-a', '/usr/lib/wine/wine64', os.path.join(d, 'BlueFisch.exe'), '/ErrorStdOut', p], capture_output=True, env=env, cwd=d, timeout=300)
    got = re.match(r'[01]*', r.stdout.decode('utf-8', 'replace')).group(); want = ''.join(str(s[5]) for seq in F for s in seq) + '10'
    if len(got) != len(want): print('FAIL  %d answers, %d wanted' % (len(got), len(want)), got[-100:], r.stderr.decode()[:300]); sys.exit(1)
    bad = [i for i, (x, y) in enumerate(zip(got, want)) if x != y]
    n = len(want) - 2
    print('FAIL  %d of %d presses differ, first at %d' % (len(bad), len(want), bad[0]) if bad else 'ok    the new steering presses exactly as tested (%d frames, %d%% held), and starts afresh after a gap' % (n, 100 * want[:n].count('1') / n))
    sys.exit(1 if bad else 0)
if __name__ == '__main__': main()
