# BlueFisch

BlueFisch by 816, based on DeepFish BETA by Yato. MIT License.

## Files

| File | What it is |
|---|---|
| `BlueFisch.ahk` | The launcher. It updates and repairs BlueFisch, then starts it. |
| `BlueFisch.Main.ahk` | The macro itself. |
| `Launcher.ini` | Which GitHub repo to update from. |
| `manifest.txt` | The version and a SHA-256 fingerprint of each file, written by `tools/publish.ps1`. |
| `BlueFisch.exe` | *Not in the repo.* AutoHotkey v1.1's `AutoHotkeyU64.exe`, renamed. |

`Settings.ini`, `Profiles/` and `LauncherState.ini` are created on each PC, and they stay on that PC.

## Every launch

1. The launcher downloads `manifest.txt` from the repo.
2. If a file is missing, older than the repo's, or damaged (its fingerprint doesn't match), the launcher downloads it again. It checks the fingerprint of the download, then swaps it in. The old copy is kept as `.bak`.
3. The launcher starts BlueFisch.

When there's no internet, the launcher starts the local copy. If that copy is damaged, it restores the last good backup first.

## Setup (once)

1. **Make the repo.** Create a **public** GitHub repo, for example `BlueFisch`.
2. **Add the files.** Add everything in this folder, plus your current BlueFisch script **renamed to `BlueFisch.Main.ahk`**.
3. **Point the launcher at the repo.** In `Launcher.ini`, set `Repo=yourname/BlueFisch`.
4. **Write the manifest.** Run this in the repo folder:
   `powershell -ExecutionPolicy Bypass -File tools\publish.ps1 -Version 1.0.0`
5. **Upload.** Commit and push.

## Install on a PC

1. **Make a folder.** Create a folder, for example `Documents\BlueFisch`. To keep your existing settings, use the folder that already has your `Settings.ini` and `Profiles`.
2. **Add the starter files.** Put `BlueFisch.ahk` and `Launcher.ini` (with `Repo=` filled in) in it.
3. **Add BlueFisch.exe.** Download AutoHotkey **v1.1** (the .zip) from autohotkey.com. Copy `AutoHotkeyU64.exe` into the folder and rename it to **`BlueFisch.exe`**.
4. **Start it.** Double-click `BlueFisch.exe`. The first launch downloads `BlueFisch.Main.ahk`. You can pin `BlueFisch.exe` to Start or the taskbar, or send it to the desktop.

AutoHotkey doesn't need to be installed. A renamed AutoHotkey exe runs the `.ahk` file with the same name next to it.

## Push an update to everyone

1. **Edit.** Change `BlueFisch.Main.ahk` (or the launcher).
2. **Write the manifest.** Run `tools\publish.ps1 -Version <new version>`.
3. **Push.** Commit the changed files **and** `manifest.txt` together, then push.
4. **Done.** Every PC picks up the update the next time BlueFisch is opened.

Anyone with write access to the repo can change the code that runs on every PC, so keep that GitHub account secure (two-factor login).
