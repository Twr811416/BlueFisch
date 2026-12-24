# BlueFisch end-to-end tester (Wine)

Runs the real `BlueFisch.Main.ahk` with the real AutoHotkey (`BlueFisch.exe` from `BlueFisch.zip`)
under Wine, against fake Roblox windows on a virtual 1920x1080 screen. Nothing is sent anywhere
(the test settings switch diagnostic data off).

```
tools/wine-test/run.sh check          # load-check every script (syntax errors with line numbers)
tools/wine-test/run.sh solo [secs]    # one fake Roblox window, normal fishing
BF_BOSS=1 tools/wine-test/run.sh solo 150   # the fake fish is a boss: throws the bar, marks attacks, reels slowly
BF_SKIN=apollo tools/wine-test/run.sh solo  # Apollo's Sunshot's colours: a bar only its hue tells from the track
BF_SKIN=lullaby BF_SPECIAL=Lullaby tools/wine-test/run.sh solo   # Lullaby's look and mode (no metronome)
BF_REPLAY=<folder of .jpg frames> BF_SPECIAL=Lullaby tools/wine-test/run.sh solo   # replay a screen recording as the Roblox window (replay.ahk)
tools/wine-test/run.sh duo  [secs]    # Two Accounts: two fake Roblox windows, one BlueFisch
```

Needs `wine` (64-bit), `Xvfb`, `unzip`, `python3`. The Wine prefix is made once in
`~/.bluefisch-wine` (`BF_WINEPREFIX` to change). `BF_MAIN=file.ahk` runs a debugging copy instead
of the real script; `BF_WORK=dir` keeps the work folder.

- `fakegame.ahk` - one fake Roblox window, run by a copy of BlueFisch.exe named
  `RobloxPlayerBeta.exe`. Fisch's minigame layout and colours (track, white bar that moves while
  the mouse is held, grey fish line); cast, bite, reel, caught / lost (no shakes by default: they have little bearing on the tests). It logs
  every input, event and focus change.
- `check.py` - reads the logs and checks the run (catches, turns, no overlapping minigames).
- `winecompat.py` - Wine keeps the space of an `IniRead ... %A_Space%` default where Windows
  strips it; the test copy is evened out (the real script is not changed).
- `stop.ahk` - closes BlueFisch the normal way so its log is written.

Wine notes: Wine 9 crashes at start when `TMPDIR` is set (run.sh unsets it). Windows OCR isn't
there, so rods aren't read from the hotbar and catch pop-ups aren't read.
