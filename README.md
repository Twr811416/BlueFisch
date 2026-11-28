# BlueFisch

A Fisch macro for rod, spear and harpoon fishing. BlueFisch by 816, based on DeepFish BETA by Yato. MIT License.

## Install

1. **[Download BlueFisch.zip](https://github.com/Twr811416/BlueFisch/raw/main/BlueFisch.zip)**
2. Extract it anywhere, for example to `Documents`.
3. Double-click **BlueFisch.exe**.

That's it. You don't need to install AutoHotkey or anything else. On the first launch, BlueFisch adds itself to the desktop and the Start menu.

Every time BlueFisch starts, it checks this repo, updates itself and repairs any damaged files. Your settings stay on your PC.

Already using BlueFisch? Extract the zip into the folder where your `Settings.ini` and `Profiles` are, and your settings carry over.

## For the maintainer

- `BlueFisch.Main.ahk` is the macro. `BlueFisch.ahk` is the launcher.
- `manifest.txt` lists each file's SHA-256 fingerprint, and every launch compares the local files against it.
- To release a change, run `powershell -ExecutionPolicy Bypass -File tools\publish.ps1 -Version x.y.z`. Then push the changed files and `manifest.txt` together.
- `BlueFisch.exe` in the zip is AutoHotkey v1.1.37.02 (`AutoHotkeyU64.exe`), renamed. AutoHotkey is GPL v2; see `AutoHotkey-license.txt` in the zip.
