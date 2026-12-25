#!/usr/bin/env python3
"""Checks what BlueFisch saw against what was really on screen, after a rod lab run.

BlueFisch plays the lab blind (screen pixels only). Afterwards its own fight recordings
(Logs/Fights/*.csv: per frame the bar's middle and width and the fish as it READ them) are lined
up with the lab's true positions (run.json from bridge.js), and the differences show how often it
read the bar or the fish wrong.

  python3 compare.py run.json fight1.csv [fight2.csv ...] [--seen out.json] [--base] [--check PCT]

--base scores the base reader's shadow columns (seeL, seeR, seeFish) instead of the current reader.

--check PCT makes it a test: exit 1 unless the bar and the fish were each read right in at least
PCT % of the frames compared. A frame with no reading counts as wrong, and no frames is a failure.

--seen writes run.json again with what BlueFisch read added to each frame (index 7:
[barL, barR, fish] as read, fish -1 when not seen; 0 where it has no reading), so the lab's
playback can draw it over the game.

Each fight is lined up in time by sliding it along the true fish positions until they match best
(the two clocks aren't shared). A reading counts as right within 12 px (fish) or 10 % (bar width).
"""
import csv, json, sys, bisect

def load_truth(p):
    f = json.load(open(p))['frames']          # [s, barL, barR, fish, prog, held, reel]
    return [(r[0] * 1000, (r[1] + r[2]) / 2, r[2] - r[1], r[3], r[6]) for r in f]

def at(truth, ts, ms):
    i = bisect.bisect_left(ts, ms)
    if i <= 0 or i >= len(ts): return None
    a, b = truth[i - 1], truth[i]
    k = (ms - a[0]) / (b[0] - a[0]) if b[0] > a[0] else 0
    return tuple(a[j] + (b[j] - a[j]) * k for j in (1, 2, 3)) if a[4] and b[4] else None

def load_fight(p, see=False):
    """(ms, bar middle, bar width, fish) per row: what the current reader saw, or with see=True
    what the base reader saw (its shadow columns seeL, seeR, seeFish; -1 = nothing)."""
    out = []
    for r in csv.DictReader(open(p, encoding='utf-8-sig')):
        try:
            if see:
                l, rr = float(r['seeL']), float(r['seeR'])
                if l < 0:                      # not seen: kept, so misses count
                    out.append((float(r['ms']), None, None, -1.0)); continue
                out.append((float(r['ms']), (l + rr) / 2, rr - l, float(r['seeFish'])))
            else: out.append((float(r['ms']), float(r['barC']), float(r['barW']), float(r['fish'])))
        except (KeyError, ValueError, TypeError): pass
    return out

def align(truth, ts, fight):
    best = None
    for off in range(0, int(ts[-1]), 50):      # coarse, then fine
        e = [abs(fx - t[2]) for ms, bc, bw, fx in fight[::3] if fx >= 0 and (t := at(truth, ts, ms + off))]
        if len(e) >= max(5, len(fight[::3]) // 2):
            m = sorted(e)[len(e) // 2]
            if best is None or m < best[0]: best = (m, off)
    if not best: return None
    off0 = best[1]
    for off in range(off0 - 60, off0 + 61, 5):
        e = [abs(fx - t[2]) for ms, bc, bw, fx in fight if fx >= 0 and (t := at(truth, ts, ms + off))]
        if e:
            m = sorted(e)[len(e) // 2]
            if m < best[0]: best = (m, off)
    # a real match is within a few px: further off means it was matched to the wrong moment
    return best[1] if best[0] <= 40 else None

def pct(xs, q): xs = sorted(xs); return xs[min(len(xs) - 1, int(len(xs) * q))] if xs else float('nan')

args = sys.argv[1:]; seen_out = None; need = None
if '--check' in args:
    i = args.index('--check'); need = float(args[i + 1]); del args[i:i + 2]
use_see = '--base' in args
if use_see: args.remove('--base')
if '--seen' in args:
    i = args.index('--seen'); seen_out = args[i + 1]; del args[i:i + 2]
truth = load_truth(args[0]); ts = [t[0] for t in truth]
seen = {}                                       # true frame time (ms) -> what BlueFisch read
allc, allw, allf, n = [], [], [], 0
okB = okF = 0                                   # frames with the bar / the fish read right
for p in args[1:]:
    fight = load_fight(p)
    off = align(truth, ts, fight) if fight else None
    if use_see and off is not None: fight = load_fight(p, see=True)   # lined up by the current reader's clock
    if off is None:
        print(f'{p.split("/")[-1]}: could not line up with the lab (no fight there?)'); continue
    c, w, f, wrongW, wrongF, rows = [], [], [], 0, 0, 0
    for ms, bc, bw, fx in fight:
        t = at(truth, ts, ms + off)
        if not t: continue
        rows += 1
        if bc is None: wrongW += 1; wrongF += 1; continue
        c.append(abs(bc - t[0])); w.append(bw - t[1])
        seen[ms + off] = (bc, bw, fx)
        okB += abs(bc - t[0]) <= 0.1 * t[1] and abs(bw - t[1]) <= 0.1 * t[1]
        okF += 0 <= fx and abs(fx - t[2]) <= 12
        if fx >= 0: f.append(abs(fx - t[2])); wrongF += abs(fx - t[2]) > 12
        else: wrongF += 1
        wrongW += abs(bw - t[1]) > 0.1 * t[1]
    k = rows; n += k; allc += c; allw += w; allf += f
    print(f'{p.split("/")[-1]}: {k} frames  bar middle off by {pct(c,.5):.0f} px (90%: {pct(c,.9):.0f})  '
          f'bar width read {pct(w,.5):+.0f} px vs true (wrong {wrongW*100//max(k,1)}% of frames)  '
          f'fish off by {pct(f,.5):.0f} px (wrong or not seen {wrongF*100//max(k,1)}%)')
if n:
    print(f'ALL: {n} frames  bar middle off by {pct(allc,.5):.0f} px median, {pct(allc,.9):.0f} px at 90%;  '
          f'bar width {pct(allw,.5):+.0f} px median;  fish off by {pct(allf,.5):.0f} px median, {pct(allf,.9):.0f} px at 90%')

if seen_out:
    run = json.load(open(args[0])); keys = sorted(seen)
    for fr in run['frames']:
        ms = fr[0] * 1000; i = bisect.bisect_left(keys, ms); best = None
        for j in (i - 1, i):
            if 0 <= j < len(keys) and abs(keys[j] - ms) <= 80 and (best is None or abs(keys[j] - ms) < abs(best - ms)): best = keys[j]
        if best is None: fr.append(0)
        else:
            bc, bw, fx = seen[best]; fr.append([round(bc - bw / 2), round(bc + bw / 2), round(fx)])
    json.dump(run, open(seen_out, 'w'))

if need is not None:
    pb, pf = (100 * okB / n, 100 * okF / n) if n else (0, 0)
    good = n > 0 and pb >= need and pf >= need
    print(f"{'ok   ' if good else 'FAIL '} {n} frames compared, bar right in {pb:.0f}%, fish right in {pf:.0f}% (needs {need:.0f}%)")
    sys.exit(0 if good else 1)
