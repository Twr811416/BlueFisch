; ==================================================================================================;
;
;   Pipeline: capture -> reader -> filter for the rods that use it
;   (part of BlueFisch.Main.ahk, #Included at its end)
;
; ==================================================================================================;

BfPipeRods() {
	static t := ""
	if (!IsObject(t))
		{
		t := {}
		; a rod is added once its rod-lab copy is confirmed true to the game (built from real
		;   pictures) and BlueFisch plays it at least as well on the pipeline as on its old reader
		;   (Astraeus 80 %: 95 vs 91 % on the fish, 50 %: 65 vs 52 %). Apollo's Sunshot and Lullaby
		;   wait for their lab copies to be tuned.
		for i, name in ["Astraeus Serenade"]
			t[BfKey(name)] := 1
		}
	return t
}

BfPipeOn() {
	global BfRodName, SpecialRod, BfLabHwnd
	static off := ""
	if (off = "")
		{
		EnvGet, e, BF_PIPE
		off := (e = "0") ? 1 : 0
		}
	if (off)
		return false
	k := BfKey(BfRodName)
	return BfPipeRods().HasKey(k)
}

; reads the current picture once (BfCapN numbers the pictures) and keeps the result
BfPipe(cmd := "frame") {
	global pCaptureBits, CaptureW, CaptureH, BfCapN, QpcFreq
	static capN := -1, res := "", lastFx := -1
	if (cmd = "reset")
		{
		BfTrk("reset"), capN := -1, res := "", lastFx := -1
		return
		}
	if (capN = BfCapN and IsObject(res))
		return res
	capN := BfCapN
	g := BfTrk("get"), out := {}
	BfSee(pCaptureBits, CaptureW, CaptureH, g.barW, lastFx, out)
	DllCall("QueryPerformanceCounter", "Int64*", qn)
	BfTrk("update", out, qn / (QpcFreq ? QpcFreq : 1000), CaptureW)
	g := BfTrk("get")
	res := {raw: out, ok: g.ok and g.barW > 0, mid: g.barMid, w: g.barW, fishOk: g.fishOk, fish: g.fish}
	lastFx := g.fishOk ? g.fish : -1
	return res
}

BfPipeBar() {
	global RunLeft, RunWidth, FishBarLeft, BarScanRow, CaptureH, BarWidthTrusted
	r := BfPipe()
	if (!r.ok)
		return false
	RunLeft := FishBarLeft + r.mid - r.w / 2, RunWidth := r.w
	BarScanRow := Round((CaptureH - 1) / 2), BarWidthTrusted := true
	return true
}

BfPipeFish() {
	global FishBarLeft
	r := BfPipe()
	return r.fishOk ? FishBarLeft + r.fish : -1
}
