; closes BlueFisch the normal way (its log is written on exit), then the fake Roblox windows
#NoEnv
DetectHiddenWindows, On
SetTitleMatchMode, 2
WinClose, BlueFisch.Main.ahk ahk_class AutoHotkey
Sleep, 2500
WinClose, fakegame.ahk ahk_class AutoHotkey
WinClose, fakegame.ahk ahk_class AutoHotkey
ExitApp
