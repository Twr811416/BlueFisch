; A stand-in for one Roblox window, for testing BlueFisch under Wine (tools/wine-test/run.sh).
;   Run by a copy of BlueFisch.exe named RobloxPlayerBeta.exe, so BlueFisch finds it as Roblox.
;   It plays a minimal Fisch round with the real game's layout and colours at 1920x1080:
;   rod in hand (the rod key puts it away and back); click -> cast; bite after a while, straight into the
;   reel minigame (dark track, white bar that moves right while the mouse is held and falls back
;   when let go, grey fish line that wanders); fish in the bar fills progress, out of it drains it;
;   full = caught, empty = lost. Every input it receives and every event goes to a log, so a test
;   can check which window got what.
;   Args: name  logfile  biteMs  [shakesNeeded - Enter presses before the reel; 0 (default) = none,
;   shakes have little bearing on the tests]  [boss - 1 = a boss fish: every 5-8 s it throws the bar
;   to one side for 1.5 s (the mouse does nothing meanwhile) and shrinks it by a quarter, and
;   progress fills at a third of the speed, as boss and hunt fish do]
#NoEnv
#SingleInstance Off
#Persistent
SetBatchLines, -1
Name := A_Args[1], LogF := A_Args[2], BiteMs := A_Args[3] + 0, ShakesNeeded := (A_Args[4] != "") ? A_Args[4] + 0 : 0
Boss := (A_Args[5] = "1"), ThrowUntil := 0, NextThrow := 0, Throws := 0
State := "idle", RodOut := true, Held := false, Shakes := 0
Gui, +LastFound -Caption +HwndGameHwnd
Gui, Color, 2F4F6F
Gui, Show, x0 y0 w1920 h1080, Roblox
; the minigame where Fisch puts it, from the window's real inside size (as BlueFisch measures
;   it); again whenever the window changes size (BlueFisch maximises it)
VarSetCapacity(rc, 16, 0)
DllCall("GetClientRect", "Ptr", GameHwnd, "Ptr", &rc)
Layout(NumGet(rc, 8, "Int"), NumGet(rc, 12, "Int"))
Gui, Add, Text, x40 y40 w600 h40 cFFFFFF vInfo, % Name . ": idle"
; the minigame is painted straight onto the window in Fisch's exact colours (controls would be
;   drawn in the system's own theme colours)
BrBg := Brush(0x2F4F6F), BrTrack := Brush(0x101218), BrBar := Brush(0xF1F1F1), BrFish := Brush(0x434B5B)
BrProgBg := Brush(0x202020), BrProg := Brush(0xFFFFFF)
OnMessage(0x201, "OnDown")
OnMessage(0x202, "OnUp")
OnMessage(0x100, "OnKey")
OnMessage(0x0006, "OnActivate")
L("started " . CW . "x" . CH)
SetTimer, Tick, 16
return

Layout(w, h) {
	global
	CW := w, CH := h
	TrL := Round(CW / 3.3160), TrR := Round(CW / 1.4317), TrT := Round(CH / 1.1871), TrH := Round(CH / 1.1512) - TrT
	BarW := Round((TrR - TrL) * 0.39), TrW := TrR - TrL, PrY := TrT + TrH + 30
}

GuiSize:
if (A_EventInfo = 1 or !TrW)
	return
Paint(false)
Layout(A_GuiWidth, A_GuiHeight)
L("size " . CW . "x" . CH)
return

Brush(rgb) {
	return DllCall("CreateSolidBrush", "UInt", ((rgb & 0xFF) << 16) | (rgb & 0xFF00) | ((rgb >> 16) & 0xFF), "Ptr")
}

Box(hdc, x, y, w, h, br) {
	VarSetCapacity(r, 16, 0)
	NumPut(Round(x), r, 0, "Int"), NumPut(Round(y), r, 4, "Int"), NumPut(Round(x + w), r, 8, "Int"), NumPut(Round(y + h), r, 12, "Int")
	DllCall("FillRect", "Ptr", hdc, "Ptr", &r, "Ptr", br)
}

; the minigame as it is now (shown) or cleared away
Paint(shown) {
	global
	local hdc := DllCall("GetDC", "Ptr", GameHwnd, "Ptr")
	if (!shown)
		Box(hdc, TrL - 10, TrT - 10, TrW + 20, TrH + 60, BrBg)
	else
		{
		Box(hdc, TrL, TrT, TrW, TrH, BrTrack)
		Box(hdc, BarX, TrT, BarW, TrH, BrBar)
		Box(hdc, FishX - 3, TrT, 6, TrH, BrFish)
		Box(hdc, TrL + TrW / 4, PrY, TrW / 2, 8, BrProgBg)
		Box(hdc, TrL + TrW / 4, PrY, TrW / 2 * Max(0, Min(100, Progress)) / 100, 8, BrProg)
		}
	DllCall("ReleaseDC", "Ptr", GameHwnd, "Ptr", hdc)
}

L(t) {
	global Name, LogF
	FileAppend, % A_TickCount . "`t" . Name . "`t" . t . "`n", %LogF%
}

; focus changes are logged too: which window is in front when matters for Two Accounts
OnActivate(w) {
	L((w & 0xFFFF) ? "focus in" : "focus out")
}

OnDown() {
	global
	Held := true
	if (State = "idle" and RodOut)
		State := "casting", CastT := A_TickCount
}

OnUp() {
	global
	Held := false
	if (State = "casting")
		{
		State := "bobber", BiteAt := A_TickCount + BiteMs, Shakes := 0
		L("cast")
		GuiControl,, Info, % Name . ": waiting for a bite"
		}
}

OnKey(w) {
	global
	if (w = 0x0D and State = "bite")
		{
		Shakes++
		L("shake " . Shakes)
		if (Shakes >= ShakesNeeded)
			StartReel()
		}
	else if (w = 0x31)
		{
		RodOut := !RodOut
		L(RodOut ? "rod out" : "rod away")
		}
}

StartReel() {
	global
	State := "reel", BarX := (TrL + TrR) / 2 - BarW / 2, BarV := 0, FishX := (TrL + TrR) / 2, Progress := 30, ReelT := A_TickCount
	FishTgt := FishX
	BarW0 := BarW, NextThrow := A_TickCount + 4000, ThrowUntil := 0, Throws := 0
	Paint(true)
	L("reel start")
	GuiControl,, Info, % Name . ": reeling"
}

EndReel(how) {
	global
	State := "idle"
	Paint(false)
	if (Boss)
		BarW := BarW0
	L(how . " " . Round((A_TickCount - ReelT) / 1000, 1) . "s" . (Boss ? " after " . Throws . " throws" : ""))
	GuiControl,, Info, % Name . ": " . how
}

Tick:
if (State = "bobber" and A_TickCount >= BiteAt)
	{
	State := "bite"
	L("bite")
	GuiControl,, Info, % Name . ": BITE - shake"
	if (ShakesNeeded = 0)
		StartReel()
	}
if (State != "reel")
	return
dt := 0.016
if (Boss and !ThrowUntil and A_TickCount >= NextThrow)
	{
	Random, ThrowDir, 0, 1
	ThrowDir := ThrowDir ? 1 : -1, ThrowUntil := A_TickCount + 1500, Throws++
	BarX += (BarW0 - BarW0 * 0.75) / 2, BarW := BarW0 * 0.75
	L("throw " . (ThrowDir > 0 ? "right" : "left"))
	}
if (ThrowUntil and A_TickCount >= ThrowUntil)
	{
	ThrowUntil := 0, BarX -= (BarW0 - BarW) / 2, BarW := BarW0
	Random, nt, 5000, 8000
	NextThrow := A_TickCount + nt
	}
if (ThrowUntil)
	BarV := ThrowDir * 900
else
	BarV += (Held ? 1100 : -1100) * dt
BarV := Max(-900, Min(900, BarV))
BarX += BarV * dt
if (BarX < TrL)
	BarX := TrL, BarV := 0
if (BarX > TrR - BarW)
	BarX := TrR - BarW, BarV := 0
if (Abs(FishX - FishTgt) < 4)
	{
	Random, FishTgt, % TrL + 40, % TrR - 40
	}
FishX += (FishTgt > FishX ? 1 : -1) * 120 * dt
inBar := (FishX >= BarX and FishX <= BarX + BarW)
Progress += (inBar ? (Boss ? 4 : 12) : (Boss ? -4 : -10)) * dt
Paint(true)
if (Progress >= 100)
	EndReel("caught")
else if (Progress <= 0)
	EndReel("lost")
return
