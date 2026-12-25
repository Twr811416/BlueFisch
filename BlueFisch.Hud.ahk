; BlueFisch.Hud.ahk - the tracker under the rod minigame, drawn from finished artwork.
;
;   A dark glass rail, the bar as a lit piece of glass in the theme's colour, and a fish that turns
;   the way it swims; its light goes amber while it is off the bar. Its path of the last second
;   flows away below as a strand of light.
;   The artwork is BlueFisch.Hud.png (made from tools/art/markers.html): grey pieces take the theme's
;   colour here. Without the file the same things are drawn as plain shapes.
;
;   Nothing in it may flicker: no part follows the mouse button (that flips many times a second),
;   and the amber light fades in and out.
;   Draws only what the fight already knows; reads nothing from the screen and decides nothing.
;   Functions only (included at the end of BlueFisch.Main.ahk).

; remembers where the fish is, every 30 ms, for the strand; true = forget it (a new fight)
BfHudStep(clear := false) {
	global BfHudWake, BfHudSwim, HudBel, HudFishCur
	if (clear or !IsObject(BfHudWake))
		BfHudWake := [], BfHudSwim := {}
	if (clear or (BfHudWake.MaxIndex() and A_TickCount - BfHudWake[1].t < 30))
		return
	r := IsObject(HudBel) ? {f1: HudBel.f1, f2: HudBel.f2} : {f1: HudFishCur}
	r.t := A_TickCount
	BfHudWake.InsertAt(1, r)
	while (BfHudWake.MaxIndex() > 36)
		BfHudWake.Pop()
}

; the artwork, loaded once; 0 when it is missing
BfHudArt() {
	static img := ""
	if (img = "")
		{
		img := 0, f := A_ScriptDir . "\BlueFisch.Hud.png"
		if (FileExist(f))
			DllCall("gdiplus\GdipCreateBitmapFromFile", "WStr", f, "Ptr*", img)
		if (!img)
			BfLog("Tracker artwork not found - drawing plain shapes")
		}
	return img
}

; colours a grey piece (rgb), at a strength of 0 to 1; kept, so each is made once
BfHudTint(rgb, a := 1) {
	static kept := {}, n := 0
	a := Round(Max(0, Min(1, a)) * 20) / 20, k := rgb . "_" . Round(a * 20)
	if (kept.HasKey(k))
		return kept[k]
	if (n > 200)
		{
		for i, h in kept
			DllCall("gdiplus\GdipDisposeImageAttributes", "Ptr", h)
		kept := {}, n := 0
		}
	VarSetCapacity(m, 100, 0)
	NumPut(((rgb >> 16) & 255) / 255, m, 0, "Float"), NumPut(((rgb >> 8) & 255) / 255, m, 24, "Float"), NumPut((rgb & 255) / 255, m, 48, "Float")
	NumPut(a, m, 72, "Float"), NumPut(1, m, 96, "Float")
	DllCall("gdiplus\GdipCreateImageAttributes", "Ptr*", h)
	DllCall("gdiplus\GdipSetImageAttributesColorMatrix", "Ptr", h, "Int", 0, "Int", 1, "Ptr", &m, "Ptr", 0, "Int", 0)
	kept[k] := h, n++
	return h
}

; one piece of the artwork: from sx, sy (sw x sh) to x, y (w x h)
BfHudPiece(x, y, w, h, sx, sy, sw, sh, attr := 0) {
	global pHudGfx
	DllCall("gdiplus\GdipDrawImageRectRect", "Ptr", pHudGfx, "Ptr", BfHudArt(), "Float", x, "Float", y, "Float", w, "Float", h
		, "Float", sx, "Float", sy, "Float", sw, "Float", sh, "Int", 2, "Ptr", attr, "Ptr", 0, "Ptr", 0)
}

; a long piece: its ends as they are, its middle stretched. On whole pixels, or the joins show
BfHudLong(x, w, sy, attr := 0) {
	x := Round(x), w := Round(w), c := Min(20, w // 2)
	BfHudPiece(x, 0, c, 32, 0, sy, c, 32, attr)
	if (w > 2 * c)
		BfHudPiece(x + c, 0, w - 2 * c, 32, 28, sy, 8, 32, attr)
	BfHudPiece(x + w - c, 0, c, 32, 64 - c, sy, c, 32, attr)
}

; a plain shape with rounded ends (notes, and everything when the artwork is missing)
BfHudPill(x, y, w, h, argb) {
	global pHudGfx
	if (w <= 0)
		return
	d := Min(h, w)
	DllCall("gdiplus\GdipCreatePath", "Int", 0, "Ptr*", pth)
	DllCall("gdiplus\GdipAddPathArc", "Ptr", pth, "Float", x, "Float", y, "Float", d, "Float", h, "Float", 90, "Float", 180)
	DllCall("gdiplus\GdipAddPathArc", "Ptr", pth, "Float", x + w - d, "Float", y, "Float", d, "Float", h, "Float", 270, "Float", 180)
	DllCall("gdiplus\GdipCreateSolidFill", "UInt", argb, "Ptr*", br)
	DllCall("gdiplus\GdipFillPath", "Ptr", pHudGfx, "Ptr", br, "Ptr", pth)
	DllCall("gdiplus\GdipDeleteBrush", "Ptr", br), DllCall("gdiplus\GdipDeletePath", "Ptr", pth)
}

; a brush that fades from a colour at y0 to nothing at y1
BfHudFade(y0, y1, argb) {
	VarSetCapacity(a, 8), NumPut(0, a, 0, "Float"), NumPut(y0 - 1, a, 4, "Float")
	VarSetCapacity(b, 8), NumPut(0, b, 0, "Float"), NumPut(y1 + 1, b, 4, "Float")
	DllCall("gdiplus\GdipCreateLineBrush", "Ptr", &a, "Ptr", &b, "UInt", argb, "UInt", argb & 0xFFFFFF, "Int", 0, "Ptr*", br)
	return br
}

; one bar and its fish. x0, w: where on the surface; org, sc: screen position -> surface; k: which
;   bar (1 or 2; 2 only with two bars)
BfHudTrack(x0, w, org, sc, k, bar, barW, fish, H) {
	global pHudGfx, BfHudWake, BfHudSwim, ColorAccent
	static mid := 15.5, span := 900, amber := 0xFFB02E
	acc := "0x" . ColorAccent
	acc += 0
	if (acc = "")
		acc := 0x5EA6FF
	now := A_TickCount, art := BfHudArt()
	if (!IsObject(BfHudSwim[k]))
		BfHudSwim[k] := {x: fish, dir: 1, off: 0, t: now}
	s := BfHudSwim[k], dt := Min(100, now - s.t), s.t := now
	fx := x0 + Max(12, Min(w - 12, (fish - org) * sc))
	; the fish turns only after swimming 10 px the other way, so a shaky reading cannot make it spin
	if (fish >= 0)
		{
		if (s.x < 0 or (fish - s.x) * s.dir > 0)
			s.x := fish
		else if (Abs(fish - s.x) > 10)
			s.dir := -s.dir, s.x := fish
		}
	out := (fish >= 0 and bar >= 0 and Abs(fish - bar) > barW / 2) ? 1 : 0
	s.off += (out - s.off) * (1 - Exp(-dt / 120))
	; --- the strand of light ---
	n := 0, VarSetCapacity(fp, 38 * 8)
	if (fish >= 0)
		NumPut(fx, fp, 0, "Float"), NumPut(mid, fp, 4, "Float"), n := 1
	for i, o in BfHudWake
		{
		y := mid + (now - o.t) * (H - mid) / span, f := o["f" . k]
		if (y > H + 3)
			break
		if (f >= 0 and y > mid + 0.5)
			NumPut(x0 + Max(12, Min(w - 12, (f - org) * sc)), fp, n * 8, "Float"), NumPut(y, fp, n * 8 + 4, "Float"), n++
		}
	if (n >= 3)
		for i, q in [[8, 0x34000000 | acc], [3.6, 0x90000000 | acc], [1.4, 0xF0F3EEFF]]
			{
			br := BfHudFade(mid + 6, H, q[2])
			DllCall("gdiplus\GdipCreatePen2", "Ptr", br, "Float", q[1], "Int", 2, "Ptr*", pen)
			DllCall("gdiplus\GdipSetPenLineJoin", "Ptr", pen, "Int", 2)
			DllCall("gdiplus\GdipDrawCurve", "Ptr", pHudGfx, "Ptr", pen, "Ptr", &fp, "Int", n)
			DllCall("gdiplus\GdipDeletePen", "Ptr", pen), DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
			}
	; --- the rail, the bar, the fish ---
	if (bar >= 0 and fish >= 0)
		BfHudInfo(x0, w, fx, x0 + Max(3, Min(w - 3, (bar - org) * sc)), Round(fish - bar), k, out, bar - barW / 2 - org < 4 or org + w / sc - bar - barW / 2 < 4)
	bw := Min(w - 6, barW * sc), bx := x0 + Max(3, Min(w - 3 - bw, (bar - org) * sc - bw / 2))
	if (art)
		{
		BfHudLong(x0, w, 0)
		if (bar >= 0 and barW > 0)
			BfHudLong(bx - 6, bw + 12, 32, BfHudTint(acc)), BfHudLong(bx - 6, bw + 12, 64)
		if (fish >= 0)
			{
			BfHudPiece(fx - 32, 0, 64, 32, 0, 128, 64, 32, BfHudTint(0xFFFFFF, 0.55 * (1 - s.off)))
			if (s.off > 0.03)
				BfHudPiece(fx - 36, -2, 72, 36, 0, 128, 64, 32, BfHudTint(amber, s.off))
			BfHudPiece(fx - 24 * s.dir, 0, 48 * s.dir, 32, 0, 96, 48, 32)
			}
		return
		}
	BfHudPill(x0, mid - 4, w, 8, 0xD0101114)
	if (bar >= 0 and barW > 0)
		BfHudPill(bx, mid - 5, bw, 10, 0xFF000000 | acc)
	if (fish >= 0)
		BfHudPill(fx - 6, mid - 6, 12, 12, 0xFF101114), BfHudPill(fx - 4.5, mid - 4.5, 9, 9, out ? 0xFFFFB02E : 0xFFF4F4F2)
}

; the numbers: a line from the bar's middle to the fish, and in words what it is doing, how far the
;   fish is from the bar's middle (px, + = to the right) and how many pictures a second it reads.
;   The words change at most 5 times a second, so they can be read
BfHudInfo(x0, w, fx, bx, gap, k, out, wall) {
	global pHudGfx, BfHudSwim, BfCapN, SpecialRod, PnState, PnProg
	static fam := 0, fnt := 0, fmt := 0, pics := 0, picsN := 0, picsT := 0
	if (Abs(fx - bx) > 3)
		BfHudPill(Min(fx, bx), 27, Abs(fx - bx), 2, 0xE6F3EEFF), BfHudPill(bx - 1, 25, 2, 6, 0xFFF3EEFF)
	s := BfHudSwim[k], now := A_TickCount
	if (now - picsT >= 1000)
		{
		if (picsT and now - picsT < 3000)
			pics := Round((BfCapN - picsN) * 1000 / (now - picsT))
		picsT := now, picsN := BfCapN
		}
	if (now - s.txtT >= 200 or s.txt = "")
		{
		s.txtT := now
		pn := (SpecialRod = "Pinions Aria")
		s.txt := ((pn and PnState = 1) ? "Going for a note" : out ? "Catching up" : (wall and Abs(gap) > 12) ? "At the wall" : "On the fish") . "   " . (gap > 0 ? "+" : "") . gap
			. ((pn and PnProg >= 0) ? "   progress " . Round(PnProg * 100) . "%" : "")
			. ((k = 1 and pics > 0) ? "   " . pics . " reads/s" : "")
		}
	if (!fnt)
		{
		DllCall("gdiplus\GdipCreateFontFamilyFromName", "WStr", "Segoe UI Semibold", "Ptr", 0, "Ptr*", fam)
		if (!fam)
			DllCall("gdiplus\GdipGetGenericFontFamilySansSerif", "Ptr*", fam)
		DllCall("gdiplus\GdipCreateFont", "Ptr", fam, "Float", 11, "Int", 0, "Int", 2, "Ptr*", fnt)
		DllCall("gdiplus\GdipCreateStringFormat", "Int", 0x1000, "Int", 0, "Ptr*", fmt)
		}
	; a dark copy half a step below keeps it readable over anything
	DllCall("gdiplus\GdipSetTextRenderingHint", "Ptr", pHudGfx, "Int", 4)
	for i, c in [[1, 0xC8000000], [0, 0xFFF1EEFA]]
		{
		VarSetCapacity(rc, 16), NumPut(x0 + 6 + c[1], rc, 0, "Float"), NumPut(30 + c[1], rc, 4, "Float"), NumPut(w - 8, rc, 8, "Float"), NumPut(16, rc, 12, "Float")
		DllCall("gdiplus\GdipCreateSolidFill", "UInt", c[2], "Ptr*", br)
		DllCall("gdiplus\GdipDrawString", "Ptr", pHudGfx, "WStr", s.txt, "Int", -1, "Ptr", fnt, "Ptr", &rc, "Ptr", fmt, "Ptr", br)
		DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
		}
}

HudRender() {
	global pHudGfx, hHudDC, hHudGui, HudSurfW, HudSurfH, HudGpOk, HudBuilt, HudFishCur, HudBarCur, HudNoteX, HudNote2X
	global HudZoneShown, HudBel, FishBarLeft, MaxLeftBar, MaxRightBar
	if (!HudBuilt or !HudGpOk or !pHudGfx)
		return
	W := HudSurfW, H := HudSurfH
	DllCall("gdiplus\GdipGraphicsClear", "Ptr", pHudGfx, "UInt", 0x00000000)
	if (IsObject(HudBel))
		{
		; Bellona's Waraxe: two halves, each its own bar and fish
		gap := 12, hw := (W - gap) / 2, cw := W / 2
		BfHudTrack(0, hw, FishBarLeft, hw / cw, 1, HudBel.b1, HudBel.w1, HudBel.f1, H)
		BfHudTrack(hw + gap, hw, FishBarLeft + cw, hw / cw, 2, HudBel.b2, HudBel.w2, HudBel.f2, H)
		}
	else
		{
		BfHudTrack(0, W, FishBarLeft, 1, 1, HudBarCur, HudBarW(), HudFishCur, H)
		; where the bar's middle cannot follow: two small amber marks
		if (HudZoneShown)
			BfHudPill(MaxLeftBar - FishBarLeft - 2, 2, 4, 4, 0xE0FFB02E), BfHudPill(MaxRightBar - FishBarLeft - 2, 2, 4, 4, 0xE0FFB02E)
		; notes: the one being caught bright with its own light, the next one small and dim
		if (HudNote2X >= 0)
			BfHudPill(HudNote2X - FishBarLeft - 4, 11.5, 8, 8, 0xCCB0246E)
		if (HudNoteX >= 0)
			{
			nx := HudNoteX - FishBarLeft
			if (BfHudArt())
				BfHudPiece(nx - 24, 0, 48, 32, 0, 128, 64, 32, BfHudTint(0xFF2D9B))
			BfHudPill(nx - 6, 9.5, 12, 12, 0xFFFF7CC0), BfHudPill(nx - 4.5, 11, 9, 9, 0xFFFF2D9B)
			}
		}
	DllCall("gdiplus\GdipFlush", "Ptr", pHudGfx, "Int", 0)
	VarSetCapacity(hsz, 8, 0), NumPut(W, hsz, 0, "Int"), NumPut(H, hsz, 4, "Int")
	VarSetCapacity(hpt, 8, 0)
	VarSetCapacity(hbf, 4, 0), NumPut(255, hbf, 2, "UChar"), NumPut(1, hbf, 3, "UChar")
	DllCall("UpdateLayeredWindow", "Ptr", hHudGui, "Ptr", 0, "Ptr", 0, "Ptr", &hsz
		, "Ptr", hHudDC, "Ptr", &hpt, "UInt", 0, "Ptr", &hbf, "UInt", 2)
}
