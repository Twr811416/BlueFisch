"""Makes the test copy of an AutoHotkey script read INI files the way Windows does.

Windows' GetPrivateProfileString strips trailing blanks from the default value, so
`IniRead, x, file, sec, key, %A_Space%` gives a blank x when the key is missing (the AHK docs rely
on it). Wine 9 keeps the space, so x is " " and code like `if (x != "")` goes the wrong way. For
the test copy only, each such IniRead is followed by `x := RTrim(x, " ")`, wrapped in an `if (1) { }` block of its own
block so it still works after a brace-less if/else/Loop. The real script is not changed.
"""
import re, sys
src, dst = sys.argv[1], sys.argv[2]
text = open(src, encoding='utf-8-sig', newline='').read()
nl = '\r\n' if '\r\n' in text else '\n'
out, n = [], 0
for ln in text.split(nl):
    m = re.match(r'^(\s*)IniRead,\s*(\w+)\s*,.*,\s*%A_Space%\s*$', ln)
    if m:
        ind, var = m.group(1), m.group(2)
        out += [ind + 'if (1)', ind + '{', ln, f'{ind}{var} := RTrim({var}, " ")', ind + '}']
        n += 1
    else:
        out.append(ln)
open(dst, 'w', encoding='utf-8-sig', newline='').write(nl.join(out))
print(f'winecompat: {n} IniRead defaults made Windows-like', file=sys.stderr)
