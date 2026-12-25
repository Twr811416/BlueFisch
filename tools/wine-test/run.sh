#!/usr/bin/env bash
# BlueFisch end-to-end tester: the real BlueFisch.Main.ahk, run by the real AutoHotkey
#   (BlueFisch.exe from BlueFisch.zip) under Wine, against fake Roblox windows (fakegame.ahk)
#   on a virtual 1920x1080 screen. Needs: wine (64-bit), Xvfb, unzip, python3.
#
#   tools/wine-test/run.sh check            load-check BlueFisch.Main.ahk and BlueFisch.ahk
#   tools/wine-test/run.sh duo [seconds]    Two Accounts: two fake Roblox windows, one BlueFisch
#   tools/wine-test/run.sh solo [seconds]   one fake Roblox window, normal fishing
#
# Nothing is sent anywhere: the test settings switch diagnostic data off.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$HERE/../.." && pwd)"
MODE="${1:-check}"
SECS="${2:-90}"
# Wine 9 here crashes at start (free(): invalid pointer) when TMPDIR is set
unset TMPDIR
export WINEPREFIX="${BF_WINEPREFIX:-$HOME/.bluefisch-wine}" WINEDEBUG=-all
WINE=/usr/lib/wine/wine64
[ -x "$WINE" ] || WINE=wine64
WORK="${BF_WORK:-$(mktemp -d /tmp/bf-wine-XXXXXX)}"
mkdir -p "$WORK/app" "$WORK/roblox" "$WORK/out"
if [ ! -f "$WINEPREFIX/system.reg" ]; then
	echo "setting up the Wine prefix (once)..."
	"$WINE" wineboot -i >/dev/null 2>&1 || true
fi
unzip -o -q -j "$REPO/BlueFisch.zip" BlueFisch/BlueFisch.exe -d "$WORK/app"
cp "$REPO"/BlueFisch*.ahk "$REPO"/BlueFisch*.png "$REPO"/*.txt "$WORK/app/"
# a debugging copy of BlueFisch.Main.ahk can stand in for the real one
[ -n "${BF_MAIN:-}" ] && cp "$BF_MAIN" "$WORK/app/BlueFisch.Main.ahk"
# Wine reads INI defaults slightly differently from Windows: even that out in the copy
for f in "$WORK"/app/BlueFisch.*.ahk; do python3 "$HERE/winecompat.py" "$f" "$f"; done
cp "$WORK/app/BlueFisch.exe" "$WORK/roblox/RobloxPlayerBeta.exe"
cp "$HERE/fakegame.ahk" "$WORK/roblox/"
AHK="$WORK/app/BlueFisch.exe"

# load check (real AutoHotkey, nothing run): BlueFisch, the launcher, and the test's own scripts
loadcheck() {
	local rc=0 f out code
	for f in "$WORK/app/BlueFisch.Main.ahk" "$WORK/app/BlueFisch.ahk" "$WORK/roblox/fakegame.ahk" "$HERE/stop.ahk"; do
		# judged by AutoHotkey's own exit code as well as by what it printed
		code=0
		out=$(cd "$(dirname "$f")" && xvfb-run -a "$WINE" "$AHK" /ErrorStdOut /iLib NUL "$(basename "$f")" 2>&1) || code=$?
		out=$(grep -v 'X connection' <<<"$out" || true)
		if [ -z "$out" ] && [ "$code" = 0 ]; then echo "ok    $(basename "$f") loads"
		else echo "FAIL  $(basename "$f") (exit code $code)"; echo "$out"; rc=1; fi
	done
	return $rc
}
if [ "$MODE" = "check" ]; then
	rc=0; python3 "$REPO/tools/manifestcheck.py" || rc=1
	loadcheck || rc=1; exit $rc
fi
loadcheck || { echo "not running the fishing test: a script doesn't load"; exit 1; }

# a clean BlueFisch settings folder: rules read, wizard done, no diagnostics, no pop-up reading
#   (Windows OCR isn't in Wine), start fishing by itself (the crash-resume path)
WUSER="${USER:-$(id -un)}"
DOCS="$WINEPREFIX/drive_c/users/$WUSER/Documents/BlueFisch"
rm -rf "$DOCS"; mkdir -p "$DOCS"
{
	echo "[GUI]"; echo "ReadThisAccepted=1"; echo "Diagnostics=0"; echo "ShareStats=0"
	echo "ReadCatchText=0"; echo "SelfTune=0"
	[ "$MODE" = "duo" ] && { echo "TwoAccounts=1"; echo "TwoAccountsTold=1"; }
	echo "[Meta]"; echo "WizardDone=1"
} > "$DOCS/Settings.ini"
printf '[Run]\nWasRunning=1\nClean=1\n' > "$DOCS/Runtime.ini"
# a special rod mode for the test (BF_SPECIAL=Lullaby ...), as the profile's Special rod setting
# BF_TESTROD="Astraeus Serenade": the rod in hand (the test window has no hotbar to read it from)
[ -n "${BF_SPECIAL:-}" ] && { mkdir -p "$DOCS/Profiles"; printf '[Minigame]\nSpecialRod=%s\n' "$BF_SPECIAL" > "$DOCS/Profiles/Default.ini"; }

DISP="${BF_DISPLAY:-:77}"   # two runs at once: give each its own BF_DISPLAY and BF_WINEPREFIX
Xvfb $DISP -screen 0 1920x1080x24 >/dev/null 2>&1 &
XPID=$!
export DISPLAY=$DISP
sleep 2
cleanup() {
	"$WINE" "$AHK" "$HERE/stop.ahk" >/dev/null 2>&1 || true
	sleep 3
	/usr/lib/wine/wineserver -k 2>/dev/null || wineserver -k 2>/dev/null || true
	kill $XPID 2>/dev/null || true
}
trap cleanup EXIT
GL="$WORK/out/games.log"; : > "$GL"
W() { winepath -w "$1" 2>/dev/null || echo "Z:${1//\//\\}"; }
# account A bites fast and needs 2 shakes; B bites slower and goes straight to the reel
if [ -n "${BF_SANDBOX:-}" ]; then
	export BF_SHADOW=1   # the base reader records what it sees (shadow mode) in lab tests
	# the rod lab instead of the fake game: bridge.js plays it, standin.ahk is its Roblox window
	SB="$WORK/sandbox"; mkdir -p "$SB"; echo 0 > "$SB/in.txt"
	node "$REPO/tools/sandbox/bridge.js" "$SB" "$BF_SANDBOX" "$((SECS + 20))" "${BF_SANDBOX_SET:-}" >"$SB/bridge.out" 2>&1 &
	sleep 3
	cp "$REPO/tools/sandbox/standin.ahk" "$WORK/roblox/"
	(cd "$WORK/roblox" && "$WINE" RobloxPlayerBeta.exe standin.ahk A "$(W "$GL")" "$(W "$SB")" >/dev/null 2>&1 &)
elif [ -n "${BF_REPLAY:-}" ]; then
	# a recording instead of the fake game (see replay.ahk)
	cp "$HERE/replay.ahk" "$WORK/roblox/"
	(cd "$WORK/roblox" && "$WINE" RobloxPlayerBeta.exe replay.ahk A "$(W "$GL")" "$(W "$BF_REPLAY")" >/dev/null 2>&1 &)
else
	(cd "$WORK/roblox" && "$WINE" RobloxPlayerBeta.exe fakegame.ahk A "$(W "$GL")" 1500 0 "${BF_BOSS:-0}" "${BF_SKIN:-}" >/dev/null 2>&1 &)
fi
sleep 3
if [ "$MODE" = "duo" ]; then
	(cd "$WORK/roblox" && "$WINE" RobloxPlayerBeta.exe fakegame.ahk B "$(W "$GL")" 3000 0 >/dev/null 2>&1 &)
	sleep 3
fi
if [ -n "${BF_APP:-}" ]; then
	# another macro in BlueFisch's place (BF_APP=<script.ahk>, e.g. DeepFish, for side-by-side
	#   comparisons - never committed). Its settings sit next to it: first-run screens done,
	#   start/stop on F8. A helper presses its window's Start (which only arms it), then F8 (SendLevel 1: hotkeys ignore keys
	#   sent by other AutoHotkey scripts at the default level)
	cp "$BF_APP" "$WORK/app/Rival.ahk"
	printf '[Meta]\nFirstRunDone=1\n[GUI]\nReadThisAccepted=1\n[Hotkeys]\nStartStop=F8\n' > "$WORK/app/Settings.ini"
	(cd "$WORK/app" && "$WINE" "$AHK" Rival.ahk >/dev/null 2>&1 &)
	sleep 8
	printf 'SendLevel 1\nSetTitleMatchMode 2\nControlClick, x687 y64, DeepFish\nSleep 1500\nSetTitleMatchMode 3\nWinActivate, Roblox\nSleep 500\nSend {F8}\nExitApp\n' > "$WORK/app/press.ahk"
	(cd "$WORK/app" && "$WINE" "$AHK" press.ahk >/dev/null 2>&1)
else
(cd "$WORK/app" && "$WINE" "$AHK" BlueFisch.Main.ahk /resume >/dev/null 2>&1 &)
fi
[ -n "${BF_PROBE:-}" ] && (cd "$(dirname "$BF_PROBE")" && "$WINE" "$AHK" "$(basename "$BF_PROBE")" >/dev/null 2>&1 &)
echo "fishing for $SECS s..."
# BF_RECORD=1: a video of the screen (BlueFisch's panel and the game window) to out/screen.mp4
[ -n "${BF_RECORD:-}" ] && ffmpeg -loglevel error -y -f x11grab -video_size 1920x1080 -framerate 15 -i "$DISP" -t "$SECS" -vf scale=1280:-2 -c:v libx264 -preset veryfast -crf 26 -pix_fmt yuv420p "$WORK/out/screen.mp4" &
sleep "$SECS"
"$WINE" "$AHK" "$HERE/stop.ahk" >/dev/null 2>&1 || true
sleep 4
cp "$DOCS/Logs/last-session.log" "$WORK/out/bluefisch.log" 2>/dev/null || true
if [ -n "${BF_SANDBOX:-}" ]; then
	# the bridge writes its recording (run.json) when its time is up
	for i in $(seq 1 30); do [ -f "$SB/run.json" ] && break; sleep 1; done
	cp "$SB/log.txt" "$WORK/out/lab.log" 2>/dev/null || true; cp "$SB/run.json" "$WORK/out/run.json" 2>/dev/null || true
	# what BlueFisch saw (its fight recordings) against what was really there
	mkdir -p "$WORK/out/fights"; cp "$DOCS"/Logs/Fights/*.csv "$WORK/out/fights/" 2>/dev/null || true
	echo "--- what BlueFisch saw against what was there"
	rc=0; shopt -s nullglob; fights=("$WORK"/out/fights/*.csv); shopt -u nullglob
	if [ -z "${BF_APP:-}" ]; then
		# BF_LAB_MIN=60: also fail below 60 % right; without it any compared frame will do
		python3 "$REPO/tools/sandbox/compare.py" "$WORK/out/run.json" "${fights[@]}" --check "${BF_LAB_MIN:-0}" | tail -2 || rc=1
	fi
	echo "--- rod lab ($BF_SANDBOX): what happened in the game"
	grep -E "caught|got away|^end" "$WORK/out/lab.log" || cat "$SB/bridge.out"
	python3 "$HERE/check.py" "$([ -n "${BF_APP:-}" ] && echo rival || echo lab)" "$WORK/out" || rc=1
	exit $rc
fi
python3 "$HERE/check.py" "$MODE" "$WORK/out"
