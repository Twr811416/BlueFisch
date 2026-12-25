#!/usr/bin/env python3
"""Checks that the rod lab's copy of BlueFisch's pipeline (tools/sandbox/bfcore.js) does exactly
what the AutoHotkey modules in BlueFisch.Main.ahk do: both get the same inputs, every output is
compared, and any difference fails the check.

  python3 parity.py [ref]      ref: 'work' (default, the working copy) or a git ref

Inputs are made-up but fight-like sequences (a sliding fish, a bar chasing it, dropouts, misreads,
the bar against a wall), the same every run (fixed seed). Needs Wine and node.
"""
import json, os, random, subprocess, sys, tempfile
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, 'seeset'))
from eval import source, WINE, REPO

def sequences(seed=7, n=6, steps=400):
    rnd = random.Random(seed); out = []
    for s in range(n):
        W = 762; bw = rnd.choice([230, 380, 600]); bx = W / 2; bv = 0.0; fx = rnd.uniform(100, 660); fv = 0.0; t = 0.0
        seq = []
        for i in range(steps):
            dt = rnd.choice([0.016, 0.017, 0.033, 0.05]); t += dt
            fv += rnd.uniform(-900, 900) * dt; fv *= 0.97; fx = min(W - 6, max(6, fx + fv * dt))
            held = 1 if fx > bx else 0
            bv += (700 if held else -700) * dt; bv = max(-500, min(500, bv)); bx = min(W - bw / 2, max(bw / 2, bx + bv * dt))
            l, r, f = bx - bw / 2, bx + bw / 2, fx
            k = rnd.random()
            if k < 0.05: l = r = -1                      # bar not seen
            elif k < 0.08: r = l + bw * 0.6              # one side misread (short)
            if rnd.random() < 0.06: f = -1              # fish not seen
            elif rnd.random() < 0.03: f = rnd.uniform(0, W)   # fish misread
            seq.append({'t': round(t, 4), 'barL': round(l, 2), 'barR': round(r, 2), 'fish': round(f, 2),
                        'barX': round(bx, 2), 'barV': round(bv, 2), 'fishX': round(fx, 2), 'fishV': round(fv, 2), 'dt': dt})
        out.append(seq)
    return out

def ahk_run(src, seqs):
    src = src.replace('\r\n', '\n')
    i, j = src.index('BfSteer(st, prm := "") {'), src.index('BfDodgeFree(c, bad) {')
    k, l = src.index('BfTrk(cmd, obs := "", t := 0, W := 0) {'), src.index('BfSeeAuto(') if 'BfSeeAuto(' in src else None
    trk_end = src.index('\n}\n', src.index('BfTrkPct(a, q) {')) + 3
    L = ['#NoEnv', 'SetBatchLines, -1', 'SetFormat, FloatFast, 0.6', 'res := ""']
    for si, seq in enumerate(seqs):
        L.append('BfSteer("reset"), BfTrk("reset")')
        for p in seq:
            L.append('d := BfSteer({barX: %s, barV: %s, fishX: %s, fishV: %s, runL: %s, runW: %s, trackL: 0, trackR: 762, dt: %s}, {kp: 0.3, kd: 0.836, stop: 5.21, rs: 1.3333, look: 0.05})'
                     % (p['barX'], p['barV'], p['fishX'], p['fishV'], p['barL'] if p['barL'] >= 0 else p['barX'] - 100, max(10, p['barR'] - p['barL']) if p['barL'] >= 0 else 200, p['dt']))
            L.append('BfTrk("update", {barL: %s, barR: %s, fish: %s}, %s, 762), g := BfTrk("get")' % (p['barL'], p['barR'], p['fish'], p['t']))
            L.append('res .= d . " " . g.ok . " " . Round(g.barMid, 4) . " " . Round(g.barW, 4) . " " . Round(g.barV, 4) . " " . g.fishOk . " " . Round(g.fish, 4) . " " . Round(g.fishV, 4) . "`n"')
    L += ['FileAppend, %res%, *', 'ExitApp']
    body = '\n'.join(L) + '\n' + src[i:j] + '\n' + src[k:trk_end]
    work = tempfile.mkdtemp(dir='/tmp/claude-0' if os.path.isdir('/tmp/claude-0') else None); hp = os.path.join(work, 'p.ahk')
    open(hp, 'w', encoding='utf-8-sig', newline='').write(body.replace('\r\n', '\n').replace('\n', '\r\n'))
    subprocess.run(['unzip', '-o', '-q', '-j', os.path.join(REPO, 'BlueFisch.zip'), 'BlueFisch/BlueFisch.exe', '-d', work], check=True)
    env = dict(os.environ, WINEDEBUG='-all'); env.pop('TMPDIR', None); env.setdefault('WINEPREFIX', '/root/wpfx')
    r = subprocess.run(['xvfb-run', '-a', WINE, os.path.join(work, 'BlueFisch.exe'), '/ErrorStdOut', hp], capture_output=True, env=env, cwd=work, timeout=900)
    return [ln.split() for ln in r.stdout.decode('utf-8', 'replace').splitlines() if ln[:1].isdigit() or ln[:1] == '-'], r.stderr.decode()

def js_run(seqs):
    code = r'''
const C=require(process.argv[1]);const seqs=JSON.parse(require('fs').readFileSync(0,'utf8'));const out=[];
const R=(x,n)=>{const m=Math.pow(10,n);return (x<0?-Math.round(-x*m):Math.round(x*m))/m};
for(const seq of seqs){const steer=C.makeSteer(),trk=C.makeTrk();
 for(const p of seq){const d=steer({barX:p.barX,barV:p.barV,fishX:p.fishX,fishV:p.fishV,runL:p.barL>=0?p.barL:p.barX-100,runW:p.barL>=0?Math.max(10,p.barR-p.barL):200,trackL:0,trackR:762,dt:p.dt},{kp:0.3,kd:0.836,stop:5.21,rs:1.3333,look:0.05});
  trk('update',{barL:p.barL,barR:p.barR,fish:p.fish},p.t,762);const g=trk('get');
  out.push([d,g.ok?1:0,R(g.barMid,4),R(g.barW,4),R(g.barV,4),g.fishOk?1:0,R(g.fish,4),R(g.fishV,4)].join(' '))}}
console.log(out.join('\n'));'''
    r = subprocess.run(['node', '-e', code, os.path.join(HERE, 'bfcore.js')], input=json.dumps(seqs).encode(), capture_output=True, check=True)
    return [ln.split() for ln in r.stdout.decode().splitlines()]

def main():
    ref = sys.argv[1] if len(sys.argv) > 1 else 'work'
    seqs = sequences()
    a, err = ahk_run(source(ref), seqs); b = js_run(seqs)
    if len(a) != len(b):
        print('FAIL: AutoHotkey gave %d results, JS %d' % (len(a), len(b)), err[-500:]); sys.exit(1)
    bad = 0
    names = ['press', 'barOk', 'barMid', 'barW', 'barV', 'fishOk', 'fish', 'fishV']
    for n, (x, y) in enumerate(zip(a, b)):
        for c, (u, v) in enumerate(zip(x, y)):
            same = (u == v) if c in (0, 1, 5) else abs(float(u) - float(v)) <= 1e-3
            if not same:
                bad += 1
                if bad <= 8: print('step %d %s: AutoHotkey %s, JS %s' % (n, names[c], u, v))
    print(('FAIL: %d differences' % bad) if bad else 'OK: steering and filter identical on %d steps' % len(a))
    sys.exit(1 if bad else 0)

if __name__ == '__main__':
    main()
