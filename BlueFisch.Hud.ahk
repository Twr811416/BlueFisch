; BlueFisch.Hud.ahk - the markers under the rod minigame (GDI+, on the surface HudSurfaceMake made).
;
;   A slim rail as long as the track. On it the bar, bright while the button is held and dimmed when
;   let go, and a diamond on the fish, amber when the fish is off the bar. Below, the last second
;   flows away downwards: the bar as a soft ribbon, the fish as a line through it - when the line
;   leaves the ribbon, the fish had left the bar.
;
;   Draws only what the fight already knows; reads nothing from the screen and decides nothing.
;   Functions only (included at the end of BlueFisch.Main.ahk).

; remembers where the bar and fish are, every 40 ms, for the trail; true = forget it (a new fight)
BfHudStep(clear := false) {
	global BfHudWake, HudBel, HudBarCur, HudFishCur
	if (clear or !IsObject(BfHudWake))
		BfHudWake := []
	if (clear or (BfHudWake.MaxIndex() and A_TickCount - BfHudWake[1].t < 40))
		return
	r := IsObject(HudBel) ? {b1: HudBel.b1, w1: HudBel.w1, f1: HudBel.f1, b2: HudBel.b2, w2: HudBel.w2, f2: HudBel.f2}
		: {b1: HudBarCur, w1: HudBarW(), f1: HudFishCur}
	r.t := A_TickCount
	BfHudWake.InsertAt(1, r)
	while (BfHudWake.MaxIndex() > 32)
		BfHudWake.Pop()
}

; a filled shape with rounded ends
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

BfHudDiamond(x, y, r, argb) {
	global pHudGfx
	VarSetCapacity(pt, 32)
	for i, v in [x, y - r, x + r, y, x, y + r, x - r, y]
		NumPut(v, pt, (i - 1) * 4, "Float")
	DllCall("gdiplus\GdipCreateSolidFill", "UInt", argb, "Ptr*", br)
	DllCall("gdiplus\GdipFillPolygon", "Ptr", pHudGfx, "Ptr", br, "Ptr", &pt, "Int", 4, "Int", 0)
	DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
}

; a brush that fades from a colour at y0 to nothing at y1
BfHudFade(y0, y1, argb) {
	VarSetCapacity(a, 8), NumPut(0, a, 0, "Float"), NumPut(y0 - 1, a, 4, "Float")
	VarSetCapacity(b, 8), NumPut(0, b, 0, "Float"), NumPut(y1 + 1, b, 4, "Float")
	DllCall("gdiplus\GdipCreateLineBrush", "Ptr", &a, "Ptr", &b, "UInt", argb, "UInt", argb & 0xFFFFFF, "Int", 0, "Ptr*", br)
	return br
}

; one bar and its fish. x0, w: where on the surface; org, sc: screen position -> surface; k: which
;   of the trail's bars (1 or 2; 2 only with two bars)
BfHudTrack(x0, w, org, sc, k, bar, barW, fish, held, H) {
	global pHudGfx, BfHudWake, ColorAccent
	static mid := 8, span := 1000
	acc := "0x" . ColorAccent
	acc += 0
	if (acc = "")
		acc := 0x5EA6FF
	; --- the trail ---
	now := A_TickCount, n := 0, m := 0
	VarSetCapacity(lp, 34 * 8), VarSetCapacity(rp, 68 * 8), VarSetCapacity(fp, 34 * 8)
	L := [], R := []
	Loop, % BfHudWake.MaxIndex() + 1
		{
		if (A_Index = 1)
			b := bar, bw := barW, f := fish, y := mid
		else
			{
			o := BfHudWake[A_Index - 1], b := o["b" . k], bw := o["w" . k], f := o["f" . k]
			y := mid + (now - o.t) * (H - mid) / span
			if (y <= mid)
				continue
			}
		if (y > H + 2)
			break
		if (b >= 0 and bw > 0)
			{
			hw := Min(w, bw * sc) / 2, cx := Max(hw, Min(w - hw, (b - org) * sc))
			n++, L.Push([x0 + cx - hw + 2, y]), R.Push([x0 + cx + hw - 2, y])
			}
		if (f >= 0)
			NumPut(x0 + Max(2, Min(w - 2, (f - org) * sc)), fp, m * 8, "Float"), NumPut(y, fp, m * 8 + 4, "Float"), m++
		}
	if (n >= 2)
		{
		for i, p in L
			NumPut(p[1], rp, (i - 1) * 8, "Float"), NumPut(p[2], rp, (i - 1) * 8 + 4, "Float")
		for i, p in R
			NumPut(p[1], rp, (2 * n - i) * 8, "Float"), NumPut(p[2], rp, (2 * n - i) * 8 + 4, "Float")
		br := BfHudFade(mid, H, 0x6EF1F1EF)
		DllCall("gdiplus\GdipFillPolygon", "Ptr", pHudGfx, "Ptr", br, "Ptr", &rp, "Int", 2 * n, "Int", 0)
		DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
		}
	if (m >= 2)
		; dark under bright: readable over a light game as well as a dark one
		for i, s in [[4.5, 0x78101114], [2.2, 0xFF000000 | acc]]
			{
			br := BfHudFade(mid, H, s[2])
			DllCall("gdiplus\GdipCreatePen2", "Ptr", br, "Float", s[1], "Int", 2, "Ptr*", pen)
			DllCall("gdiplus\GdipSetPenLineJoin", "Ptr", pen, "Int", 2)
			DllCall("gdiplus\GdipDrawLines", "Ptr", pHudGfx, "Ptr", pen, "Ptr", &fp, "Int", m)
			DllCall("gdiplus\GdipDeletePen", "Ptr", pen), DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
			}
	; --- now: the rail, the bar, the fish ---
	BfHudPill(x0, mid - 3, w, 6, 0xB4101114)
	if (bar >= 0 and barW > 0)
		{
		bw := Min(w, barW * sc), bx := x0 + Max(0, Min(w - bw, (bar - org) * sc - bw / 2))
		BfHudPill(bx - 1, mid - 5, bw + 2, 10, 0xB4101114)
		BfHudPill(bx, mid - 4, bw, 8, held ? 0xFFF4F4F2 : 0xFF8E9299)
		}
	if (fish >= 0)
		{
		fx := x0 + Max(7, Min(w - 7, (fish - org) * sc))
		off := (bar >= 0 and Abs(fish - bar) > barW / 2)
		BfHudDiamond(fx, mid, 8, 0xFF101114)
		BfHudDiamond(fx, mid, 5.6, off ? 0xFFFFB02E : (0xFF000000 | acc))
		}
}

HudRender() {
	global pHudGfx, hHudDC, hHudGui, HudSurfW, HudSurfH, HudGpOk, HudBuilt, HudFishCur, HudBarCur, HudNoteX, HudNote2X
	global HudZoneShown, HudBel, BelDown, FishBarLeft, MaxLeftBar, MaxRightBar
	if (!HudBuilt or !HudGpOk or !pHudGfx)
		return
	W := HudSurfW, H := HudSurfH
	DllCall("gdiplus\GdipGraphicsClear", "Ptr", pHudGfx, "UInt", 0x00000000)
	if (IsObject(HudBel))
		{
		; Bellona's Waraxe: two halves, each its own bar and fish
		gap := 12, hw := (W - gap) / 2, cw := W / 2
		BfHudTrack(0, hw, FishBarLeft, hw / cw, 1, HudBel.b1, HudBel.w1, HudBel.f1, BelDown[1], H)
		BfHudTrack(hw + gap, hw, FishBarLeft + cw, hw / cw, 2, HudBel.b2, HudBel.w2, HudBel.f2, BelDown[2], H)
		}
	else
		{
		BfHudTrack(0, W, FishBarLeft, 1, 1, HudBarCur, HudBarW(), HudFishCur, GetKeyState("LButton"), H)
		; where the bar's middle cannot follow: two small amber marks on the rail
		if (HudZoneShown)
			{
			BfHudDiamond(MaxLeftBar - FishBarLeft, 8, 3.5, 0xFFFFB02E), BfHudDiamond(MaxRightBar - FishBarLeft, 8, 3.5, 0xFFFFB02E)
			}
		; notes: the one being caught a full dot, the next one a small dim one
		if (HudNote2X >= 0)
			BfHudPill(HudNote2X - FishBarLeft - 4, 4, 8, 8, 0xCCB0246E)
		if (HudNoteX >= 0)
			BfHudPill(HudNoteX - FishBarLeft - 7, 1, 14, 14, 0xFF101114), BfHudPill(HudNoteX - FishBarLeft - 5.5, 2.5, 11, 11, 0xFFFF2D9B)
		}
	DllCall("gdiplus\GdipFlush", "Ptr", pHudGfx, "Int", 0)
	VarSetCapacity(hsz, 8, 0), NumPut(W, hsz, 0, "Int"), NumPut(H, hsz, 4, "Int")
	VarSetCapacity(hpt, 8, 0)
	VarSetCapacity(hbf, 4, 0), NumPut(255, hbf, 2, "UChar"), NumPut(1, hbf, 3, "UChar")
	DllCall("UpdateLayeredWindow", "Ptr", hHudGui, "Ptr", 0, "Ptr", 0, "Ptr", &hsz
		, "Ptr", hHudDC, "Ptr", &hpt, "UInt", 0, "Ptr", &hbf, "UInt", 2)
}
