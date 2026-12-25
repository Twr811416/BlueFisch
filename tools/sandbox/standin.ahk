; A stand-in Roblox window for the Wine test that shows the rod lab (bridge.js): it shows the
;   newest frame from <dir>\frame.jpg and writes the mouse button it receives to <dir>\in.txt.
;   Each frame is loaded off-screen and copied onto the window in one go - a picture control
;   reloaded 30 times a second blanked the window between frames, and BlueFisch saw no bar.
;   Args: name  logfile  dir
#NoEnv
#SingleInstance Off
#Persistent
SetBatchLines, -1
Name := A_Args[1], LogF := A_Args[2], Dir := A_Args[3]
Gui, +LastFound -Caption +HwndHw
Gui, Color, 000000
Gui, Show, x0 y0 w1920 h1080, Roblox
OnMessage(0x201, "OnDown")
OnMessage(0x202, "OnUp")
MemDC := DllCall("CreateCompatibleDC", "Ptr", 0, "Ptr")
FileAppend, % A_TickCount . "`t" . Name . "`tstand-in started`n", %LogF%
SetTimer, NextFrame, 25
return

NextFrame:
f := Dir . "\frame.jpg"
FileGetSize, sz, %f%
if (sz < 1000)
	return
hb := LoadPicture(f)
if (!hb)
	return
old := DllCall("SelectObject", "Ptr", MemDC, "Ptr", hb, "Ptr")
hdc := DllCall("GetDC", "Ptr", Hw, "Ptr")
DllCall("BitBlt", "Ptr", hdc, "Int", 0, "Int", 0, "Int", 1920, "Int", 1080, "Ptr", MemDC, "Int", 0, "Int", 0, "UInt", 0x00CC0020)
DllCall("ReleaseDC", "Ptr", Hw, "Ptr", hdc)
DllCall("SelectObject", "Ptr", MemDC, "Ptr", old, "Ptr")
DllCall("DeleteObject", "Ptr", hb)
return

OnDown() {
	global Dir
	f := FileOpen(Dir . "\in.txt", "w"), f.Write("1"), f.Close()
}

OnUp() {
	global Dir
	f := FileOpen(Dir . "\in.txt", "w"), f.Write("0"), f.Close()
}
