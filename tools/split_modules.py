#!/usr/bin/env python3
"""Moves BlueFisch's self-contained functions out of BlueFisch.Main.ahk into module files.

Only whole functions move (a line `Name(params) {` at the start of a line, to the matching `}`
at the start of a line), with the comment block right above each. AutoHotkey functions are
global and defined at load wherever they are written, so moving them changes nothing; labels and
the auto-execute section stay in BlueFisch.Main.ahk. The modules are #Included at the end.

  python3 tools/split_modules.py            does it (BlueFisch.Main.ahk and the module files)
  python3 tools/split_modules.py --check    only lists what would move
"""
import os, re, sys

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
MAIN = os.path.join(REPO, 'BlueFisch.Main.ahk')

# module file -> (title, rule for which functions belong to it)
MODULES = [
    ('BlueFisch.See.ahk', 'Perception: the base reader (one way of seeing every rod\'s bar and fish)',
     lambda n: n.startswith('BfSee') and n != 'BfSeeShadow'),
    ('BlueFisch.Track.ahk', 'State estimation: the filter (steady positions), the speeds (BfVel) and shadow mode',
     lambda n: n.startswith('BfTrk') or n in ('BfSeeShadow', 'BfVel')),
    ('BlueFisch.Steer.ahk', 'Control: the steering module (press or release)',
     lambda n: n == 'BfSteer'),
    ('BlueFisch.Pipe.ahk', 'Pipeline: capture -> reader -> filter for the rods that use it',
     lambda n: n.startswith('BfPipe')),
    ('BlueFisch.Telemetry.ahk', 'Telemetry: anonymous stats, crash and fight reports (sent only if allowed)',
     lambda n: n.startswith('BfTel')),
    ('BlueFisch.Update.ahk', 'Updates: version check and update channels',
     lambda n: n.startswith('BfUpd') or n == 'BfVerNewer'),
    ('BlueFisch.Rods.ahk', 'Rods: reading the rod in hand and applying its mode',
     lambda n: n.startswith('BfRod')),
]

FUNC = re.compile(r'^([A-Za-z_][A-Za-z0-9_]*)\(.*\)\s*\{\s*$')

def blocks(lines):
    """(name, start, end) of every top-level function; start includes the comment block above."""
    out = []; i = 0
    while i < len(lines):
        m = FUNC.match(lines[i])
        if m and not lines[i].startswith(('if', 'while', 'for', 'loop', 'Loop', 'else')):
            j = i + 1
            while j < len(lines) and lines[j].rstrip('\r\n') != '}':
                if FUNC.match(lines[j]):      # another function before a closing brace: not a function
                    j = None; break
                j += 1
            if j is None or j >= len(lines):
                i += 1; continue
            s = i
            while s > 0 and lines[s - 1].startswith(';'):
                s -= 1
            out.append((m.group(1), s, j)); i = j + 1
        else:
            i += 1
    return out

def main():
    check = '--check' in sys.argv
    raw = open(MAIN, encoding='utf-8-sig', newline='').read()
    lines = raw.split('\r\n')
    found = blocks(lines)
    take = {}
    for name, s, e in found:
        for fn, title, rule in MODULES:
            if rule(name):
                take.setdefault(fn, []).append((name, s, e)); break
    for fn, title, rule in MODULES:
        print('%-26s %s' % (fn, ', '.join(n for n, s, e in take.get(fn, [])) or '(none)'))
    if check:
        return
    drop = set()
    for fn, title, rule in MODULES:
        items = take.get(fn, [])
        if not items:
            continue
        body = ['; ' + '=' * 98 + ';', ';', ';   ' + title, ';   (part of BlueFisch.Main.ahk, #Included at its end)', ';', '; ' + '=' * 98 + ';', '']
        for name, s, e in items:
            body += lines[s:e + 1] + ['']
            drop.update(range(s, e + 1))
        open(os.path.join(REPO, fn), 'w', encoding='utf-8-sig', newline='').write('\r\n'.join(body))
    kept = [ln for k, ln in enumerate(lines) if k not in drop]
    # collapse runs of blank lines left behind
    out = []
    for ln in kept:
        if ln.strip() == '' and out and out[-1].strip() == '':
            continue
        out.append(ln)
    while out and out[-1].strip() == '':
        out.pop()
    out += ['', '; ---- modules (functions only; see tools/split_modules.py) ----']
    out += ['#Include %A_ScriptDir%\\' + fn for fn, t, r in MODULES if take.get(fn)]
    out.append('')
    open(MAIN, 'w', encoding='utf-8-sig', newline='').write('\r\n'.join(out))
    print('moved %d functions into %d files' % (sum(len(v) for v in take.values()), len(take)))

if __name__ == '__main__':
    main()
