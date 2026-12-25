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
  `BlueFisch.Update.ahk`, `BlueFisch.Rods.ahk` (rod detection and modes), `BlueFisch.Card.ahk` (the
  settings window's drop-down cards).
- Normal rods are steered by `BfLead` (BlueFisch.Steer.ahk; tray menu > New steering, on by default),
  the old `BfSteer` is kept behind that switch. `BfLeadAsk` asks it once per new game picture, never
  once per loop. After touching it run `python3 tools/wine-test/leadparity.py`. It does not use
  Kp/Kd/stopping distance, so self-tune rests on those fights. The rod lab's JS copy still has the old one.
- `BlueFisch.Hud.ahk`: the markers under the rod minigame (draws only; our own look, not DeepFish's).
- `BlueFisch.ahk`: the launcher (updates every file listed in manifest.txt, then starts the program).
- `tools/sandbox/bfcore.js`: the rod lab's line-for-line copies of the reader, filter, speeds and
  steering. Change the AutoHotkey function first, copy the change, then run
  `python3 tools/sandbox/parity.py work <set dir>` - it must say identical.
- `tools/sandbox/seeset/`: the fixed test set for the reader (make_lab.js, eval.py); fight openings, for the
  learned bar width (make_openings.js, eval_openings.js).
- A new module file must be added to manifest.txt (and the zip) or players won't get it.

## Engineering standard (docs/engineering-handbook.pdf, pages 2-3)

- **Order of priorities:** correct behaviour > security and data integrity > reliability >
  clarity > extensibility > measured speed > style. Speed never buys back correctness.
- **Workflow:** inspect (files, callers, who owns the state, failure paths) -> design (smallest
  adequate change, its interface, how it will be checked) -> implement -> verify (ahkcheck,
  Wine load check, lab / wine-test runs) -> report.
- **Report with exact status words:** built / checked how / measured / not tested / assumed.
  Never say something was tested when it was not.
- **Change safety:** before changing a shared function, find its callers. Targeted edits, not
  whole-file replacements. Don't delete "unused" code without checking labels, timers, g-labels
  and INI keys that reach it. Don't change saved formats (INI keys, profile fields, telemetry
  columns) without a migration.
- **Observations must be honest:** a capture, OCR or read that fails says so; stale or partial
  pixels are never passed on as a fresh reading (the filter coasts instead).
- **Ownership:** every timer, GDI/GDI+ object, file handle and window has one owner that frees
  it, also on errors and on stop.
- **Rebuild rule:** BlueFisch is being rebuilt as our own code. Formulas and methods (PD
  steering, least-squares fits, the physics) may be the same as anyone's; the code, structure and
  wording around them are written fresh, never translated line by line from DeepFish.
- **Frames:** every frame carries its window, sequence number, timestamp and valid/invalid. A
  scan belongs to one frame and one window; it is invalidated on a failed copy, a resize or an
  account switch. The frame number only advances on a successful copy.
- **Input:** one component owns releasing input on pause, stop or failure. Estimation and control
  stay separate.

## Guarding against the assistant's own habits

Independent testers found recent models claim more fixes than they make, raise false alarms, wander
into unrelated bugs and ask for approval too often. This project has seen the first two. So:

- "Fixed" needs a check that failed before the change and passes after it. For a list of fixes,
  give each its own status; never a total.
- A bug is "suspected" until it is reproduced. A bad number is first a question about the
  measurement, then about the code.
- A test that passes because nothing happened is worthless: always include a case that must
  succeed. Don't measure while other heavy jobs run.
- Unrelated problems are noted, not fixed. Don't re-ask what 816 has already answered.

## Rebuild plan and findings (docs/engineering-handbook.pdf - read it before rebuild work)

The handbook (standard, technical assessment of main 2.8.13, hotfix brief) is the reference.
Where it differs from dev: the base reader IS live on dev for rods in BfPipeRods (Astraeus);
the launcher no longer records InstalledVersion after a partial install (2.9.4); Wine is
available here, so tests run the real AutoHotkey.

- **Rebuild, in slices:** 1 baseline (record sessions of every method, special rods, dual
  windows, interrupted fights; note which profile/tuning/import formats must carry over) ->
  2 first slice (one ordinary rod, capture to input) -> 3 extend (special rods, spear, harpoon,
  each a step; identical frames replayed against both builds) -> 4 release (profile migration
  on copies, recovery after interrupted updates, old build kept until the new one passes).
- **Judge an improvement** on the same hardware/resolution: p95 frame time, stop latency,
  missed detections, catches, resources, by mode, with sample counts and run-to-run variation.
  A speed gain counts only if it repeats beyond that variation.
- **Fixes for the current build (in order, each its own dev commit):**
  0. DONE. The harness tells the truth: `tools/wine-test/selftest.sh` breaks every check on
     purpose (run it after changing a test tool). `run.sh check` also runs
     `tools/manifestcheck.py`; run that before every commit that touches a player file.
     `compare.py --check PCT` counts frames with no reading as wrong.
  1. DONE (2.9.11). Diagnostics: `BfTelAllowed(level)` is asked at the moment of sending; every new
     report passes its level to `BfTelPost` (0 sent by the player, 1 Basic, 2 Full). No log on
     Basic; turning it down throws away what waits. `tools/wine-test/consent.py` must pass.
     816's decisions: new installs start on Full and closing the window keeps it (the window says
     so); anyone who already has a setting is never asked again.
  2. Capture validity: all 22 BitBlt calls checked (strip, note, SpCap for spear/harpoon,
     totem, OCR, snapshots); failed frames make no press, recording or tuning sample; bounded
     retry, then pause with a reason; resume on a fresh frame.
  3. One idempotent start/stop/abort path (StartMacroFlow can leave WasRunning set);
     BfShotGrab deletes its bitmap while still selected (restore the old one first).
  4. Settings: shared field rules with bounds for load, import and save (positive divisors,
     bounded delays, valid fallback gains); keep DF1 field order; check write results.
  5. Updates: stage and verify the whole release before swapping, recovery record, then
     signed metadata (key plan first).
- **Rollback:** structure separate from features and tuning. If actions differ on valid frames,
  the existing reader stays. A released regression is undone by a higher main version with the
  previous verified files.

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
