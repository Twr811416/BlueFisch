#!/usr/bin/env bash
# Tests the tests: breaks each check on purpose and requires it to say FAIL, then requires a sound
#   input to pass. No fishing is run (about a minute, mostly AutoHotkey loading scripts).
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; REPO="$(cd "$HERE/../.." && pwd)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
bad=0
expect() { # expect pass|fail <what> <command...>
	local want=$1 what=$2; shift 2
	if "$@" >"$T/log" 2>&1; then got=pass; else got=fail; fi
	if [ $got = "$want" ]; then echo "ok    $what -> $got"
	else echo "WRONG $what -> $got, should $want"; tail -5 "$T/log"; bad=1; fi
}
# --- check.py
mk() { mkdir -p "$T/$1"; printf '1\tA\tcaught x\n2\tA\tcaught x\n' > "$T/$1/games.log"
	printf '10\tcaught\nend\tcaught 1\n' > "$T/$1/lab.log"
	printf '06:00 started\n06:01 BlueFisch closing (Close)\n' > "$T/$1/bluefisch.log"; }
C() { python3 "$HERE/check.py" "$@"; }
mk good; mk nolog; rm "$T/nolog/bluefisch.log"; mk err; sed -i '1a 06:00 ERROR: boom in X' "$T/err/bluefisch.log"
mk crash; echo '06:00 started' > "$T/crash/bluefisch.log"; mk none; printf 'end\tcaught 0\n' > "$T/none/lab.log"
mk one; printf '1\tA\tcaught x\n' > "$T/one/games.log"
expect pass "solo, clean run" C solo "$T/good"
expect fail "solo, no BlueFisch log" C solo "$T/nolog"
expect fail "solo, an error in the log" C solo "$T/err"
expect fail "solo, never closed normally" C solo "$T/crash"
expect fail "solo, one catch" C solo "$T/one"
expect pass "lab, clean run" C lab "$T/good"
expect fail "lab, no catches" C lab "$T/none"
expect fail "lab, no BlueFisch log" C lab "$T/nolog"
# --- compare.py: a made-up lab run and what BlueFisch read of it
python3 - "$T" <<'PY'
import json, math, sys
T = sys.argv[1]
true = [(i * 33, 800 + 200 * math.sin(i / 9), 960 + 250 * math.sin(i / 13)) for i in range(400)]
json.dump({'frames': [[ms / 1000, b - 150, b + 150, f, 0, 0, 1] for ms, b, f in true]}, open(T + '/run.json', 'w'))
def w(name, fish=0, see=True):
    with open(f'{T}/{name}.csv', 'w') as o:
        o.write('ms,barC,barW,fish,seeL,seeR,seeFish\n')
        for ms, b, f in true[50:350]:
            l, r, sf = (b - 150, b + 150, f) if see else (-1, -1, -1)
            o.write(f'{ms - 1600},{b},300,{f},{l},{r},{sf + fish if see else -1}\n')
w('good'); w('missing', see=False); w('wrongfish', fish=60)
open(T + '/empty.csv', 'w').write('ms,barC,barW,fish,seeL,seeR,seeFish\n')
PY
M() { python3 "$REPO/tools/sandbox/compare.py" "$T/run.json" "$@"; }
expect pass "comparison, all right" M "$T/good.csv" --base --check 90
expect fail "comparison, every reading missing" M "$T/missing.csv" --base --check 90
expect fail "comparison, every fish wrong" M "$T/wrongfish.csv" --base --check 90
expect fail "comparison, nothing recorded" M "$T/empty.csv" --check 0
expect fail "comparison, no fights at all" M --check 0
# --- manifest
F() { python3 "$REPO/tools/manifestcheck.py" "$T/repo"; }
mkdir "$T/repo"; cp "$REPO"/BlueFisch*.ahk "$REPO"/*.txt "$REPO"/BlueFisch.zip "$T/repo/"
expect pass "manifest, as committed" F
echo '; changed' >> "$T/repo/BlueFisch.Card.ahk"; expect fail "manifest, a file changed without it" F
cp "$REPO/BlueFisch.Card.ahk" "$T/repo/"; sed -i '/Card.ahk/d' "$T/repo/manifest.txt"
expect fail "manifest, a module not listed" F
# --- loading (real AutoHotkey, except the silent failure). One after another: they share Wine
R() { env BF_WORK="$T/w" "$@" "$HERE/run.sh" check; }
mkdir "$T/bin"; printf '#!/bin/sh\nexit 42\n' > "$T/bin/xvfb-run"; chmod +x "$T/bin/xvfb-run"
expect fail "loading, a silent failure (exit 42)" R PATH="$T/bin:$PATH"
{ cat "$REPO/BlueFisch.Main.ahk"; printf '\r\nBrokenOnPurpose( {\r\n'; } > "$T/broken.ahk"
expect fail "loading, a syntax error" R BF_MAIN="$T/broken.ahk"
expect pass "loading, as committed" R
[ $bad = 0 ] && echo "every check fails when it should" || echo "SOME CHECKS CAN'T BE TRUSTED"
exit $bad
