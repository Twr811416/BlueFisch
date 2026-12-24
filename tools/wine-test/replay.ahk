; A stand-in Roblox window that replays frames of a screen recording (for tools/wine-test/run.sh
;   with BF_REPLAY=<folder of numbered .jpg frames, 10 per second, cropped to the window's inside>).
;   BlueFisch then watches the real game's look; its inputs change nothing. Frames loop.
;   Args: name  logfile  folder
#NoEnv
#SingleInstance Off
#Persistent
SetBatchLines, -1
Name := A_Args[1], LogF := A_Args[2], Dir := A_Args[3]
Frames := []
Loop, Files, %Dir%\*.jpg
	Frames.Push(A_LoopFileFullPath)
Gui, +LastFound -Caption
Gui, Margin, 0, 0
Gui, Add, Picture, x0 y0 w1920 h1057 vPic, % Frames[1]
Gui, Show, x0 y0 w1920 h1080, Roblox
FileAppend, % A_TickCount . "`t" . Name . "`treplay " . Frames.Length() . " frames`n", %LogF%
Idx := 1
SetTimer, NextFrame, 100
return

NextFrame:
Idx := (Idx >= Frames.Length()) ? 1 : Idx + 1
GuiControl,, Pic, % Frames[Idx]
return
