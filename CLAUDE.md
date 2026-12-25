# BlueFisch - rules for working on this code

BlueFisch is an AutoHotkey v1.1 macro for the Roblox game Fisch. It is a black-box client:
screen pixels in, mouse/keyboard out. It never reads game memory and never relies on anything
but what a player could see.

## Non-negotiables

- **No spaghetti code.** Never add a per-rod copy of logic that already exists. A rod is a set
  of parameters for the shared code; separate code only for a genuinely different mechanic
  (notes to hit, a metronome, ...), and it plugs in on top of the shared code.
- **Modularity.** The macro is a pipeline of separate stages with narrow interfaces:
  1. Capture - copies the screen strip (CaptureStrip).
  2. Perception - turns pixels into an observation: track, bar edges, bar middle, fish, each
     with a confidence. One base reader for every rod; rods only change its parameters.
  3. State estimation - filters observations over time (position + velocity, outlier gating,
     short dropouts bridged, latency compensated). Steering never sees raw readings.
  4. Control - decides press/release from the estimated state only.
  5. Actuation - sends the input.
  A stage never reaches into another stage's internals or globals; it uses the stage's output.
- **Encapsulation.** New code goes in functions with explicit inputs/outputs, not labels
  sharing globals. Keep state inside the module that owns it (static or one object).
- **Security.** Treat everything from outside as untrusted: telemetry responses, update files,
  INI/profile values, OCR text. Validate and bound every value before use; never build
  commands, paths or URLs from unvalidated text; verify update files by SHA-256 (manifest).
  Never put personal data (emails, real names) in telemetry or in the repo.
- **Efficiency.** Perception runs every frame: read only the rows it needs, avoid per-pixel
  allocations, prefer one pass over a row to many.
- **Evidence before shipping.** Test new perception on real frames and in the rod lab
  (tools/sandbox), compare what BlueFisch read with the lab's truth (compare.py), and check
  nothing else regressed (tools/wine-test/run.sh). A change is not done until measured.

## Files

- `BlueFisch.Main.ahk`: the program (start-up, the fight loop, the window, special rods' own
  mechanics). It `#Include`s the modules at its end; they hold functions only.
- `BlueFisch.See.ahk` (perception: the base reader), `BlueFisch.Track.ahk` (state estimation: the
  filter and the speeds), `BlueFisch.Steer.ahk` (control: press or release), `BlueFisch.Pipe.ahk`
  (capture -> reader -> filter, and which rods use it: `BfPipeRods`), `BlueFisch.Telemetry.ahk`,
  `BlueFisch.Update.ahk`, `BlueFisch.Rods.ahk` (rod detection and modes).
- `BlueFisch.ahk`: the launcher (updates every file listed in manifest.txt, then starts the program).
- `tools/sandbox/bfcore.js`: the rod lab's line-for-line copies of the reader, filter, speeds and
  steering. Change the AutoHotkey function first, copy the change, then run
  `python3 tools/sandbox/parity.py work <set dir>` - it must say identical.
- `tools/sandbox/seeset/`: the fixed test set for the reader (make_lab.js, eval.py).
- A new module file must be added to manifest.txt (and the zip) or players won't get it.

## Practicalities

- Files are UTF-8 with BOM and CRLF line endings; edit with tools that keep both.
- AutoHotkey variable names ignore case: `w` and `W`, `s` and `S` are the SAME variable. Never
  use two names in one function that differ only in case. `"" + n` is blank: initialise counters. Likewise `("0xFF" . rgb) + 0` is blank: a hex
  string becomes a number only through a variable (`v := "0xFF" . rgb`, `v += 0`).
- AutoHotkey arrays start at 1: `[0]` puts 0 in slot 1 and leaves slot 0 blank. For 0-based
  tables write `t := [], t[0] := 0`.
- Check a port against its prototype on the same pixels (tools/sandbox) before trusting it.
- `python3 tools/ahkcheck.py BlueFisch.Main.ahk` and `tools/wine-test/run.sh check` must pass.
- Branches: work happens on `dev` (test builds; testers switch to it from the tray menu with the
  tester code). `main` is what every player updates from: only tested, finished steps are merged
  into it. Never push unfinished work to `main`. If a release is bad, push a new version that
  restores the old files (players only update when they press Update).
- dev versions run ahead of main (main 2.8.x, dev 2.9.x); a merge to main gets a main version.
- Releases: bump `version=` in manifest.txt, update the file hashes, rebuild BlueFisch.zip.
  Running copies only offer the update; they never install by themselves.
- Changelog (VersionNotes) only for big player-facing features, not fixes.
