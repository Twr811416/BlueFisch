; BlueFisch.Card.ahk - drop-down cards for the settings window's top bar (profiles, theme).
;   Drawn like the in-game panel (GDI+, rounded, soft shadow, smooth text) on a layered window that
;   never takes the focus. No window-message hooks: one timer polls the mouse while a card is open,
;   which also closes it on a click outside, Esc, or when the settings window goes away.
;   Actions are handed to the main script's BfCardAction label (BfCardAct / BfCardArg), run after
;   the card has closed, so every profile and theme action is the existing, tested code.
;   Functions only (included at the end of BlueFisch.Main.ahk).

; open a card under a control ("profiles" or "themes"); a second click on the same one closes it
BfCardOpen(kind, anchor) {
	global BfCard
	if (IsObject(BfCard) and BfCard.open)
		{
		same := (BfCard.kind = kind)
		BfCardClose()
		if (same)
			return
		}
	if (!BfCardEnsure())
		return
	WinGetPos, ax, ay, aw, ah, ahk_id %anchor%
	if (ax = "")
		return
	BfCard.kind := kind, BfCard.anchor := anchor, BfCard.ax := ax, BfCard.ay := ay
	BfCard.hover := 0, BfCard.open := true
	; the click that opened it is not a click on it: read (and clear) the button now
	BfCard.down := BfCardKey(1, tapped)
	BfCardRender()
	DllCall("ShowWindow", "Ptr", BfCard.hwnd, "Int", 4)
	fn := Func("BfCardTick")
	SetTimer, % fn, 30
}

BfCardClose() {
	global BfCard
	if (!IsObject(BfCard) or !BfCard.open)
		return
	BfCard.open := false
	fn := Func("BfCardTick")
	SetTimer, % fn, Off
	DllCall("ShowWindow", "Ptr", BfCard.hwnd, "Int", 0)
}

; the layered window and its drawing surface, made once
BfCardEnsure() {
	global BfCard, GuiHwnd
	if (IsObject(BfCard) and BfCard.ok)
		return true
	if (!HudGdipStart())
		return false
	BfCard := {ok: false, open: false}
	s := (A_ScreenDPI > 96) ? A_ScreenDPI / 96 : 1
	BfCard.s := s, BfCard.W := Round(300 * s), BfCard.MaxH := Round(560 * s)
	Gui, BfCd:New, -Caption +ToolWindow +E0x80000 +E0x08000000 +Owner1 +HwndhCd
	Gui, BfCd:Show, NoActivate Hide, BlueFisch card
	Gui, 1:Default
	BfCard.hwnd := hCd
	hdcS := DllCall("GetDC", "Ptr", 0, "Ptr")
	dc := DllCall("CreateCompatibleDC", "Ptr", hdcS, "Ptr")
	DllCall("ReleaseDC", "Ptr", 0, "Ptr", hdcS)
	VarSetCapacity(bi, 40, 0)
	NumPut(40, bi, 0, "UInt"), NumPut(BfCard.W, bi, 4, "Int"), NumPut(-BfCard.MaxH, bi, 8, "Int")
	NumPut(1, bi, 12, "UShort"), NumPut(32, bi, 14, "UShort")
	hbm := DllCall("CreateDIBSection", "Ptr", dc, "Ptr", &bi, "UInt", 0, "Ptr*", pBits, "Ptr", 0, "UInt", 0, "Ptr")
	if (!hbm)
		return false
	DllCall("SelectObject", "Ptr", dc, "Ptr", hbm, "Ptr")
	if (DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", BfCard.W, "Int", BfCard.MaxH, "Int", BfCard.W * 4
		, "Int", 0xE200B, "Ptr", pBits, "Ptr*", pbm) != 0)
		return false
	if (DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", pbm, "Ptr*", pg) != 0)
		return false
	DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", pg, "Int", 4)
	DllCall("gdiplus\GdipSetPixelOffsetMode", "Ptr", pg, "Int", 2)
	DllCall("gdiplus\GdipSetTextRenderingHint", "Ptr", pg, "Int", 4)
	BfCard.dc := dc, BfCard.g := pg, BfCard.ok := true
	return true
}

; "RRGGBB" -> opaque ARGB number. (In v1 ("0xFF" . x) + 0 is blank: a hex string only becomes a
;   number through a variable, so it goes through one.)
BfCardArgb(rgb) {
	v := "0xFF" . rgb
	v += 0
	return v
}

; what the card lists: the profile files, or the themes
BfCardProfiles() {
	global ProfilesDir
	out := []
	Loop, Files, %ProfilesDir%\*.ini
		{
		SplitPath, A_LoopFileName, , , , nm
		out.Push(nm)
		}
	return out
}

BfCardRender() {
	global BfCard, ActiveProfile, BfThemeName, ColorCard, ColorBorder, ColorText, ColorMuted, ColorInput, ColorAccent
	g := BfCard.g, s := BfCard.s, W := BfCard.W, pad := 14 * s
	hits := []
	prof := (BfCard.kind = "profiles")
	rows := prof ? BfCardProfiles() : StrSplit(BfThemeNames(), "|")
	cur := prof ? ActiveProfile : BfThemeName
	; the settings window's own colours, so the card reads as part of it
	;   (the colours it was opened with: a theme picked now reaches the window on a restart)
	cBg := BfCardArgb(ColorCard), cEdge := BfCardArgb(ColorBorder), cText := BfCardArgb(ColorText)
	cMuted := BfCardArgb(ColorMuted), cIn := BfCardArgb(ColorInput), acc := BfCardArgb(ColorAccent)
	; height: header, (profiles: 2 rows of actions + divider), the list (at most 12 rows shown)
	nShow := rows.Length() > 12 ? 12 : rows.Length()
	H := 44 * s + (prof ? 84 * s : 0) + nShow * 32 * s + 12 * s
	H := H > BfCard.MaxH ? BfCard.MaxH : Round(H)
	DllCall("gdiplus\GdipSetCompositingMode", "Ptr", g, "Int", 1)
	DllCall("gdiplus\GdipGraphicsClear", "Ptr", g, "UInt", 0)
	DllCall("gdiplus\GdipSetCompositingMode", "Ptr", g, "Int", 0)
	; card: the window's card colour and border, a light shadow, the bar's corner rounding
	PnlFillRR(g, 2 * s, 3 * s, W - 4 * s, H - 4 * s, 9 * s, 0x38000000)
	PnlFillRR(g, 0, 0, W - 2 * s, H - 4 * s, 8 * s, cBg)
	PnlLineRR(g, 0.5 * s, 0.5 * s, W - 3 * s, H - 5 * s, 8 * s, cEdge, 1 * s)
	; header and close
	PnlText(g, prof ? "PROFILES" : "THEME", pad, 8 * s, 200 * s, 28 * s, 9.5 * s, cMuted, 1)
	hx := W - pad - 26 * s
	hov := (BfCard.hover = "close")
	if (hov)
		PnlFillRR(g, hx, 9 * s, 26 * s, 26 * s, 8 * s, 0x22FFFFFF)
	PnlText(g, "×", hx, 8 * s, 26 * s, 28 * s, 16 * s, hov ? cText : cMuted, 1, 1)
	hits.Push({x: hx, y: 9 * s, w: 26 * s, h: 26 * s, act: "close", id: "close"})
	y := 42 * s
	if (prof)
		{
		acts := [["+  New", "new"], ["Duplicate", "dup"], ["Delete", "del"]
			, ["Copy code", "copy"], ["Paste code", "paste"], ["Undo save", "undo"]]
		bw := (W - 2 * pad - 2 * 6 * s) / 3, bh := 30 * s
		for i, a in acts
			{
			c := Mod(i - 1, 3), r := (i - 1) // 3
			bx := pad + c * (bw + 6 * s), by := y + r * (bh + 6 * s)
			id := "a" . i
			hov := (BfCard.hover = id)
			danger := (a[2] = "del")
			fill := hov ? (danger ? 0x40EF4444 : (acc & 0xFFFFFF) | 0x30000000) : cIn
			PnlFillRR(g, bx, by, bw, bh, 7 * s, fill)
			PnlLineRR(g, bx, by, bw, bh, 7 * s, cEdge, 1 * s)
			tc := hov ? (danger ? 0xFFFCA5A5 : cText) : cText
			PnlText(g, a[1], bx, by, bw, bh, 10.5 * s, tc, 1, 1)
			hits.Push({x: bx, y: by, w: bw, h: bh, act: a[2], id: id})
			}
		y += 2 * bh + 6 * s + 10 * s
		PnlFillRR(g, pad, y, W - 2 * pad, 1 * s, 0, cEdge)
		y += 8 * s
		}
	else
		y += 2 * s
	; the list
	for i, nm in rows
		{
		if (i > nShow)
			break
		id := "r" . i
		hov := (BfCard.hover = id)
		isCur := (nm = cur)
		rh := 30 * s
		if (isCur)
			PnlFillRR(g, pad - 4 * s, y, W - 2 * pad + 8 * s, rh, 6 * s, (acc & 0xFFFFFF) | 0x26000000)
		else if (hov)
			PnlFillRR(g, pad - 4 * s, y, W - 2 * pad + 8 * s, rh, 6 * s, 0x14FFFFFF)
		tx := pad + 8 * s
		if (!prof)
			{
			t := BfThemeLoad(nm, true)
			bg := BfCardArgb(t.gui.BG), ac := t.accent
			PnlFillRR(g, tx, y + 7 * s, 16 * s, 16 * s, 5 * s, bg)
			PnlLineRR(g, tx, y + 7 * s, 16 * s, 16 * s, 5 * s, 0x33FFFFFF, 1 * s)
			PnlCircle(g, tx + 8 * s, y + 15 * s, 4 * s, ac)
			tx += 26 * s
			}
		PnlText(g, nm, tx, y, W - tx - pad - 24 * s, rh, 12 * s, isCur ? acc : cText, isCur ? 1 : 0)
		if (isCur)
			PnlCircle(g, W - pad - 10 * s, y + rh / 2, 3.5 * s, acc)
		hits.Push({x: pad - 4 * s, y: y, w: W - 2 * pad + 8 * s, h: rh, act: prof ? "profile" : "theme", arg: nm, id: id})
		y += rh + 2 * s
		}
	BfCard.hits := hits, BfCard.H := H
	DllCall("gdiplus\GdipFlush", "Ptr", g, "Int", 0)
	; under the control it opened from, kept on screen
	x := BfCard.ax, y0 := BfCard.ay + 31 * s
	SysGet, mon, MonitorWorkArea
	if (x + W > monRight)
		x := monRight - W
	if (x < monLeft)
		x := monLeft
	if (y0 + H > monBottom)
		y0 := monBottom - H
	BfCard.x := Round(x), BfCard.y := Round(y0)
	VarSetCapacity(sz, 8, 0), NumPut(W, sz, 0, "Int"), NumPut(H, sz, 4, "Int")
	VarSetCapacity(dst, 8, 0), NumPut(BfCard.x, dst, 0, "Int"), NumPut(BfCard.y, dst, 4, "Int")
	VarSetCapacity(src, 8, 0)
	VarSetCapacity(bf, 4, 0), NumPut(255, bf, 2, "UChar"), NumPut(1, bf, 3, "UChar")
	DllCall("UpdateLayeredWindow", "Ptr", BfCard.hwnd, "Ptr", 0, "Ptr", &dst, "Ptr", &sz, "Ptr", BfCard.dc
		, "Ptr", &src, "UInt", 0, "Ptr", &bf, "UInt", 2)
}

; a key or mouse button: down now (returned), and pressed at all since the last look (tapped).
;   GetAsyncKeyState, so quick taps between two checks are not lost
BfCardKey(vk, ByRef tapped) {
	st := DllCall("GetAsyncKeyState", "Int", vk, "Short")
	tapped := (st & 1) ? true : false
	return (st & 0x8000) ? true : false
}

; the hit under a screen point ("" if none), and whether the point is on the card at all
BfCardHitAt(mx, my, ByRef onCard) {
	global BfCard
	x := mx - BfCard.x, y := my - BfCard.y
	onCard := (x >= 0 and y >= 0 and x < BfCard.W and y < BfCard.H)
	if (!onCard)
		return ""
	for i, h in BfCard.hits
		if (x >= h.x and x <= h.x + h.w and y >= h.y and y <= h.y + h.h)
			return h
	return ""
}

; every 30 ms while open: hover, clicks (acted on release), click outside / Esc / window gone
BfCardTick() {
	global BfCard, GuiHwnd, BfCardAct, BfCardArg
	if (!BfCard.open)
		return
	if (!GuiHwnd or !DllCall("IsWindowVisible", "Ptr", GuiHwnd) or DllCall("IsIconic", "Ptr", GuiHwnd)
		or BfCardKey(0x1B, tap) or tap)
		{
		BfCardClose()
		return
		}
	; the window moved: the card would float off its button
	WinGetPos, ax, ay, , , % "ahk_id " . BfCard.anchor
	if (ax != BfCard.ax or ay != BfCard.ay)
		{
		BfCardClose()
		return
		}
	CoordMode, Mouse, Screen
	MouseGetPos, mx, my
	h := BfCardHitAt(mx, my, onCard)
	id := IsObject(h) ? h.id : 0
	if (id != BfCard.hover)
		{
		BfCard.hover := id
		BfCardRender()
		}
	down := BfCardKey(1, tapped)
	; a click quicker than one check (down and up in between): a press and a release here
	if (tapped and !down and !BfCard.down)
		{
		BfCard.down := true, BfCard.pressOn := id
		if (!onCard)
			{
			WinGetPos, bx, by, bw, bh, % "ahk_id " . BfCard.anchor
			if (!(mx >= bx and mx < bx + bw and my >= by and my < by + bh))
				{
				BfCardClose()
				return
				}
			}
		}
	if (down and !BfCard.down)
		{
		BfCard.down := true
		BfCard.pressOn := id
		; pressed outside the card (its own button is left to toggle it)
		if (!onCard)
			{
			WinGetPos, bx, by, bw, bh, % "ahk_id " . BfCard.anchor
			if (!(mx >= bx and mx < bx + bw and my >= by and my < by + bh))
				BfCardClose()
			}
		return
		}
	if (!down and BfCard.down)
		{
		BfCard.down := false
		if (IsObject(h) and h.id = BfCard.pressOn)
			{
			BfCardClose()
			if (h.act != "close")
				{
				BfCardAct := h.act, BfCardArg := h.arg
				SetTimer, BfCardAction, -10
				}
			}
		}
}
