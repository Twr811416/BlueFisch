"""Reads the fake games' log (and BlueFisch's) after run.sh and checks what happened."""
import sys, os, re
mode, out = sys.argv[1], sys.argv[2]
ev = []
for ln in open(os.path.join(out, 'games.log'), encoding='utf-8', errors='replace'):
    p = ln.rstrip('\n').split('\t')
    if len(p) == 3:
        ev.append((int(p[0]), p[1], p[2]))
bf = ''
if os.path.exists(os.path.join(out, 'bluefisch.log')):
    bf = open(os.path.join(out, 'bluefisch.log'), encoding='utf-8-sig', errors='replace').read()
names = sorted({n for _, n, _ in ev})
print('--- what each fake Roblox window saw')
for n in names:
    e = [x for _, m, x in ev if m == n]
    c = lambda k: sum(1 for x in e if x.startswith(k))
    print(f'{n}: casts {c("cast")}, shakes {c("shake")}, reels {c("reel start")}, caught {c("caught")}, lost {c("lost")}')
print('--- order of reels')
print(' '.join(f'{n}:{x.split()[0]}' for _, n, x in ev if x.startswith(('reel start', 'caught', 'lost'))))
fails = []
def need(cond, msg):
    print(('ok    ' if cond else 'FAIL  ') + msg)
    if not cond: fails.append(msg)
caught = {n: sum(1 for _, m, x in ev if m == n and x.startswith('caught')) for n in names}
if mode == 'solo':
    need(caught.get('A', 0) >= 2, 'the window was fished: 2+ catches')
if mode == 'duo':
    need(len(names) == 2 and all(caught.get(n, 0) >= 2 for n in names), 'both accounts caught 2+ fish')
    # a reel in one window never runs while the other window is reeling
    active = {}; overlap = False
    for t, n, x in ev:
        if x.startswith('reel start'):
            if any(v for k, v in active.items() if k != n): overlap = True
            active[n] = True
        elif x.startswith(('caught', 'lost')):
            active[n] = False
    need(not overlap, 'the two minigames never overlapped')
    seq = [n for _, n, x in ev if x.startswith('reel start')]
    alt = sum(1 for a, b in zip(seq, seq[1:]) if a != b)
    need(len(seq) >= 4 and alt >= len(seq) - 2, 'the accounts took turns catch by catch')
    need('Two Accounts: windows' in bf, "BlueFisch's log shows Two Accounts running")
if bf:
    print('--- BlueFisch log (Two Accounts, errors)')
    for ln in bf.splitlines():
        if re.search(r'Two Accounts|error|Error|Paused|crash', ln):
            print('  ' + ln[:160])
else:
    print("(no BlueFisch log - it didn't start or didn't close normally)")
sys.exit(1 if fails else 0)
