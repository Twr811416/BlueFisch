; BlueFisch.Card.ahk - drop-down cards for the settings window's top bar (profiles, theme).
;   Drawn like the in-game panel (GDI+, rounded, soft shadow, smooth text) on a layered window that
;   never takes the focus. No window-message hooks: one timer polls the mouse while a card is open,
;   which also closes it on a click outside, Esc, or when the settings window goes away.
;   Actions are handed to the main script's BfCardAction label (BfCardAct / BfCardArg), run after
;   the card has closed, so every profile and theme action is the existing, tested code.
;   Functions only (included at the end of BlueFisch.Main.ahk).

; open a card under a control ("profiles" or "themes"); a second click on the same one closes it
BfCardOpen(kind, anchor, extra := 0) {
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
	; the card hangs from the whole button: name box and its arrow box
	BfCard.kind := kind, BfCard.anchor := anchor, BfCard.ax := ax, BfCard.ay := ay, BfCard.ah := ah
	BfCard.aw := aw + (extra > 0 ? extra : 0)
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
	ToolTip, , , , 18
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
	global BfCard, ActiveProfile, BfThemeName, ColorCard, ColorBorder, ColorText, ColorMuted, ColorInput, ColorAccent, ColorPanel
	g := BfCard.g, s := BfCard.s
	hits := []
	prof := (BfCard.kind = "profiles")
	rows := prof ? BfCardProfiles() : StrSplit(BfThemeNames(), "|")
	cur := prof ? ActiveProfile : BfThemeName
	; the settings window's own colours: the card reads as one of its drop-downs
	;   (the colours it was opened with: a theme picked now reaches the window on a restart)
	cBg := BfCardArgb(ColorPanel), cEdge := BfCardArgb(ColorBorder), cText := BfCardArgb(ColorText)
	cMuted := BfCardArgb(ColorMuted), acc := BfCardArgb(ColorAccent)
	cHover := (acc & 0xFFFFFF) | 0x2A000000
	; a Windows drop-down: at least as wide as its button, plain rows, thin border, small corners
	W := Round((prof ? 232 : 186) * s)
	W := BfCard.aw > W ? BfCard.aw : W
	W := W > BfCard.W ? BfCard.W : W
	pad := 6 * s, rh := 24 * s
	nShow := rows.Length() > 14 ? 14 : rows.Length()
	top := prof ? 40 * s : 4 * s
	H := Round(top + nShow * rh + 5 * s)
	H := H > BfCard.MaxH ? BfCard.MaxH : H
	DllCall("gdiplus\GdipSetCompositingMode", "Ptr", g, "Int", 1)
	DllCall("gdiplus\GdipGraphicsClear", "Ptr", g, "UInt", 0)
	DllCall("gdiplus\GdipSetCompositingMode", "Ptr", g, "Int", 0)
	PnlFillRR(g, 1 * s, 2 * s, W - 2 * s, H - 2 * s, 5 * s, 0x30000000)
	PnlFillRR(g, 0, 0, W - 2 * s, H - 3 * s, 4 * s, cBg)
	PnlLineRR(g, 0.5 * s, 0.5 * s, W - 3 * s, H - 4 * s, 4 * s, cEdge, 1 * s)
	if (prof)
		{
		; tool row: small icon buttons (a Windows tooltip names each), close at the right
		tools := [["new", "New profile"], ["dup", "Duplicate this profile"], ["del", "Delete this profile"]
			, ["copy", "Copy this profile's minigame code"], ["paste", "Paste a minigame code (asks first)"]
			, ["undo", "Undo the last save"]]
		bx := pad
		for i, t in tools
			{
			id := t[1]
			if (BfCard.hover = id)
				PnlFillRR(g, bx, 6 * s, 26 * s, 26 * s, 3 * s, cHover)
			BfCardIcon(g, t[1], bx + 13 * s, 19 * s, s, (t[1] = "del" and BfCard.hover = id) ? 0xFFEF4444 : cText)
			hits.Push({x: bx, y: 6 * s, w: 26 * s, h: 26 * s, act: t[1], id: id, tip: t[2]})
			bx += 28 * s
			if (i = 3)
				{
				PnlFillRR(g, bx + 1 * s, 11 * s, 1 * s, 16 * s, 0, cEdge)
				bx += 4 * s
				}
			}
		cx := W - pad - 26 * s
		if (BfCard.hover = "close")
			PnlFillRR(g, cx, 6 * s, 26 * s, 26 * s, 3 * s, 0x40EF4444)
		BfCardIcon(g, "close", cx + 13 * s, 19 * s, s, cMuted)
		hits.Push({x: cx, y: 6 * s, w: 26 * s, h: 26 * s, act: "close", id: "close", tip: "Close"})
		PnlFillRR(g, 1 * s, 37 * s, W - 4 * s, 1 * s, 0, cEdge)
		}
	y := top
	for i, nm in rows
		{
		if (i > nShow)
			break
		id := "r" . i
		isCur := (nm = cur)
		if (BfCard.hover = id)
			PnlFillRR(g, 3 * s, y, W - 8 * s, rh, 3 * s, cHover)
		tx := pad + 6 * s
		if (!prof)
			{
			t := BfThemeLoad(nm, true)
			PnlFillRR(g, tx, y + 6 * s, 12 * s, 12 * s, 2 * s, BfCardArgb(t.gui.BG))
			PnlFillRR(g, tx + 3 * s, y + 9 * s, 6 * s, 6 * s, 1 * s, t.accent)
			PnlLineRR(g, tx, y + 6 * s, 12 * s, 12 * s, 2 * s, cEdge, 1 * s)
			tx += 20 * s
			}
		PnlText(g, nm, tx, y, W - tx - pad, rh, 12 * s, isCur ? acc : cText, isCur ? 1 : 0)
		hits.Push({x: 3 * s, y: y, w: W - 8 * s, h: rh, act: prof ? "profile" : "theme", arg: nm, id: id})
		y += rh
		}
	BfCard.hits := hits, BfCard.H := H, BfCard.cw := W
	DllCall("gdiplus\GdipFlush", "Ptr", g, "Int", 0)
	; right under its button, kept on screen
	x := BfCard.ax, y0 := BfCard.ay + BfCard.ah + 2 * s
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

; the tool row's icons, drawn as plain line art centred on (cx, cy)
BfCardIcon(g, kind, cx, cy, s, argb) {
	DllCall("gdiplus\GdipCreatePen1", "UInt", argb, "Float", 1.4 * s, "Int", 2, "Ptr*", pen)
	L := Func("BfCardSeg").Bind(g, pen)
	u := s
	if (kind = "new")
		L.Call(cx - 5 * u, cy, cx + 5 * u, cy), L.Call(cx, cy - 5 * u, cx, cy + 5 * u)
	else if (kind = "dup")
		{
		DllCall("gdiplus\GdipDrawRectangle", "Ptr", g, "Ptr", pen, "Float", cx - 6 * u, "Float", cy - 6 * u, "Float", 8 * u, "Float", 8 * u)
		DllCall("gdiplus\GdipDrawRectangle", "Ptr", g, "Ptr", pen, "Float", cx - 2 * u, "Float", cy - 2 * u, "Float", 8 * u, "Float", 8 * u)
		}
	else if (kind = "del")
		{
		L.Call(cx - 6 * u, cy - 4 * u, cx + 6 * u, cy - 4 * u), L.Call(cx - 2 * u, cy - 6 * u, cx + 2 * u, cy - 6 * u)
		DllCall("gdiplus\GdipDrawRectangle", "Ptr", g, "Ptr", pen, "Float", cx - 4 * u, "Float", cy - 4 * u, "Float", 8 * u, "Float", 10 * u)
		}
	else if (kind = "copy")
		{
		DllCall("gdiplus\GdipDrawRectangle", "Ptr", g, "Ptr", pen, "Float", cx - 5 * u, "Float", cy - 5 * u, "Float", 10 * u, "Float", 11 * u)
		DllCall("gdiplus\GdipDrawRectangle", "Ptr", g, "Ptr", pen, "Float", cx - 2.5 * u, "Float", cy - 7 * u, "Float", 5 * u, "Float", 3 * u)
		L.Call(cx - 2.5 * u, cy, cx + 2.5 * u, cy), L.Call(cx - 2.5 * u, cy + 3 * u, cx + 2.5 * u, cy + 3 * u)
		}
	else if (kind = "paste")
		{
		L.Call(cx, cy - 6 * u, cx, cy + 2 * u), L.Call(cx - 3.5 * u, cy - 1.5 * u, cx, cy + 2 * u), L.Call(cx + 3.5 * u, cy - 1.5 * u, cx, cy + 2 * u)
		L.Call(cx - 6 * u, cy + 6 * u, cx + 6 * u, cy + 6 * u), L.Call(cx - 6 * u, cy + 3 * u, cx - 6 * u, cy + 6 * u), L.Call(cx + 6 * u, cy + 3 * u, cx + 6 * u, cy + 6 * u)
		}
	else if (kind = "undo")
		{
		DllCall("gdiplus\GdipDrawArc", "Ptr", g, "Ptr", pen, "Float", cx - 5 * u, "Float", cy - 4 * u, "Float", 11 * u, "Float", 10 * u, "Float", 200, "Float", 250)
		L.Call(cx - 5 * u, cy - 4 * u, cx - 5.5 * u, cy + 1 * u), L.Call(cx - 5 * u, cy - 4 * u, cx - 0.5 * u, cy - 3 * u)
		}
	else if (kind = "close")
		L.Call(cx - 4 * u, cy - 4 * u, cx + 4 * u, cy + 4 * u), L.Call(cx + 4 * u, cy - 4 * u, cx - 4 * u, cy + 4 * u)
	DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
}

BfCardSeg(g, pen, x1, y1, x2, y2) {
	DllCall("gdiplus\GdipDrawLine", "Ptr", g, "Ptr", pen, "Float", x1, "Float", y1, "Float", x2, "Float", y2)
}

; a key or mouse button: down now (returned), and pressed at all since the last look (tapped).
;   GetAsyncKeyState, so quick taps between two checks are not lost
BfCardKey(vk, ByRef tapped) {
	st := DllCall("GetAsyncKeyState", "Int", vk, "Short")
	tapped := (st & 1) ? true : false
	; plus AutoHotkey's own key state (some systems, Wine among them, don't set the async bits)
	return ((st & 0x8000) or GetKeyState(vk = 1 ? "LButton" : "Esc")) ? true : false
}

; the hit under a screen point ("" if none), and whether the point is on the card at all
BfCardHitAt(mx, my, ByRef onCard) {
	global BfCard
	x := mx - BfCard.x, y := my - BfCard.y
	onCard := (x >= 0 and y >= 0 and x < BfCard.cw and y < BfCard.H)
	if (!onCard)
		return ""
	for i, h in BfCard.hits
		if (x >= h.x and x <= h.x + h.w and y >= h.y and y <= h.y + h.h)
			return h
	return ""
}

; on the button it hangs from (name box and arrow box): its own click toggles it
BfCardOnButton(mx, my) {
	global BfCard
	return (mx >= BfCard.ax and mx < BfCard.ax + BfCard.aw and my >= BfCard.ay and my < BfCard.ay + BfCard.ah)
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
		; the tool buttons are named by a normal Windows tooltip
		; (tooltip places are relative to the active window unless told otherwise)
		CoordMode, ToolTip, Screen
		if (IsObject(h) and h.tip != "")
			ToolTip, % h.tip, % BfCard.x + h.x, % BfCard.y + h.y + h.h + 4, 18
		else
			ToolTip, , , , 18
		}
	down := BfCardKey(1, tapped)
	; a click quicker than one check (down and up in between): a press and a release here
	if (tapped and !down and !BfCard.down)
		{
		BfCard.down := true, BfCard.pressOn := id
		if (!onCard)
			{
			if (!BfCardOnButton(mx, my))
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
			if (!BfCardOnButton(mx, my))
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
