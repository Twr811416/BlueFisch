; ==================================================================================================;
;
;   State estimation: the filter (steady positions), the speeds (BfVel) and shadow mode
;   (part of BlueFisch.Main.ahk, #Included at its end)
;
; ==================================================================================================;

; ---- shadow mode: the base reader and the filter run beside the current readers, and what they
;   make of each frame is only recorded (seeL, seeR, seeFish in the fight recordings)
BfSeeShadow(pBits, W, H, out) {
	global QpcFreq
	static lastFx := -1
	if (pBits = "reset")
		{
		BfTrk("reset"), lastFx := -1
		return
		}
	g := BfTrk("get")
	BfSee(pBits, W, H, g.barW, lastFx, out)
	DllCall("QueryPerformanceCounter", "Int64*", qn)
	BfTrk("update", out, qn / (QpcFreq ? QpcFreq : 1000), W)
	g := BfTrk("get")
	; below 0 means "not seen" to whoever reads this: at the left wall the side is 0
	out.barL := g.ok ? Max(0, g.barMid - (g.barW > 0 ? g.barW : 0) / 2) : -1
	out.barR := g.ok ? g.barMid + (g.barW > 0 ? g.barW : 0) / 2 : -1
	if (g.ok and g.barW <= 0)
		out.barL := -1, out.barR := -1
	out.fish := g.fishOk ? g.fish : -1
	lastFx := out.fish
	return g.ok
}

BfTrk(cmd, obs := "", t := 0, W := 0) {
	static st := ""
	static prm := {aBar: 0.6, bBar: 0.3, aFish: 0.7, bFish: 0.35, gateBar: 0.12, gateFish: 0.2, coast: 0.4, wN: 15}
	if (cmd = "reset" or !IsObject(st))
		{
		st := {bar: BfTrkNew(), fish: BfTrkNew(), ws: [], w: 0}
		if (cmd = "reset")
			return
		}
	if (cmd = "get")
		return {ok: st.bar.ok, barMid: st.bar.x, barW: st.w, barV: st.bar.v, fishOk: st.fish.ok, fish: st.fish.x, fishV: st.fish.v, t: st.bar.t}
	if (cmd != "update" or !IsObject(obs) or W < 60)
		return
	; ---- the bar: its width first, then a reading of its middle -------------------------------
	z := -1, edge := 0.01 * W
	if (obs.barL >= 0 and obs.barR > obs.barL)
		{
		l := obs.barL, r := obs.barR, inL := (l > edge), inR := (r < W - 1 - edge)
		if (inL and inR)
			{
			st.ws.Push(r - l)
			if (st.ws.Length() > prm.wN)
				st.ws.RemoveAt(1)
			; misreadings are only ever short (an arrow or a mark inside the bar taken for a
			;   side), so the width is taken from the wider readings
			st.w := BfTrkPct(st.ws, 0.8)
			}
		bw := st.w
		if (bw <= 0)
			z := (l + r) / 2
		else if (inL and inR and Abs((r - l) - bw) <= 0.08 * bw)
			z := (l + r) / 2
		else if (!inL and inR)
			z := r - bw / 2
		else if (inL and !inR)
			z := l + bw / 2
		else
			{
			; one side misread: keep the side that agrees with where the bar should be now
			pz := st.bar.ok ? st.bar.x + st.bar.v * (t - st.bar.t) : (l + r) / 2
			z1 := l + bw / 2, z2 := r - bw / 2
			z := (Abs(z1 - pz) <= Abs(z2 - pz)) ? z1 : z2
			}
		}
	BfTrkStep(st.bar, z, t, prm.aBar, prm.bBar, prm.gateBar * W, prm.coast)
	BfTrkStep(st.fish, obs.fish, t, prm.aFish, prm.bFish, prm.gateFish * W, prm.coast)
}

BfTrkNew() {
	return {ok: false, x: 0, v: 0, t: 0, miss: 0, seenT: 0}
}

; one alpha-beta step for one thing (f is changed in place); z < 0 = not seen this frame
BfTrkStep(f, z, t, a, b, gate, coast) {
	dt := f.ok ? t - f.t : 0
	if (dt < 0 or dt > 1)
		f.ok := false, dt := 0
	if (z < 0)
		{
		; not seen: keep going on the last speed for a while, then let go
		if (f.ok)
			{
			f.x += f.v * dt, f.t := t
			if (t - f.seenT > coast)
				f.ok := false
			}
		return
		}
	if (!f.ok)
		{
		f.ok := true, f.x := z, f.v := 0, f.t := t, f.seenT := t, f.miss := 0
		return
		}
	xp := f.x + f.v * dt, res := z - xp
	if (Abs(res) > gate)
		{
		; far from where it should be: a misread, unless it keeps happening (then it moved)
		f.miss++
		if (f.miss >= 3)
			f.x := z, f.v := 0, f.miss := 0, f.seenT := t
		else
			f.x := xp
		f.t := t
		return
		}
	f.miss := 0, f.x := xp + a * res, f.t := t, f.seenT := t
	if (dt > 0.001)
		f.v += b * res / dt
}

; where a filtered thing will be after delay seconds (from its speed); -1 if not tracked
BfTrkAhead(which, delay) {
	g := BfTrk("get")
	if (which = "fish")
		return g.fishOk ? g.fish + g.fishV * delay : -1
	return g.ok ? g.barMid + g.barV * delay : -1
}

BfTrkMedian(a) {
	return BfTrkPct(a, 0.5)
}

; the value below which a share q of the list lies
BfTrkPct(a, q) {
	if (!a.Length())
		return 0
	srt := ""
	for i, v in a
		srt .= Format("{:08.2f}", v) . "`n"
	Sort, srt
	return StrSplit(Trim(srt, "`n"), "`n")[Max(1, Min(a.Length(), Ceil(a.Length() * q)))] + 0
}

; ---- SPEEDS: the bar's and the fish's speeds from their places over time (px / s), smoothed ----
;   Each frame's raw speed is blended into the last (vs = share of the new one). A fish that
;   jumps over 100 px in a frame was misread or is a new target: its speed starts again from 0;
;   zeroFish (a note as the target) keeps it at 0. Returns {barV, fishV, dt}; BfVel("reset") at the
;   start of a fight.
BfVel(barX, fishX := "", t := 0, vs := 0.6, zeroFish := false) {
	static pb := -1, pf := -1, pt := 0, bv := 0, fv := 0
	if (barX = "reset")
		{
		pb := -1, pf := -1, pt := 0, bv := 0, fv := 0
		return
		}
	dt := 0
	if (pt > 0)
		{
		dt := t - pt
		if (dt > 0.0005)
			{
			rb := (barX - pb) / dt, rf := (fishX - pf) / dt
			if (Abs(fishX - pf) > 100 or zeroFish)
				rf := 0, fv := 0
			bv := vs * rb + (1 - vs) * bv, fv := vs * rf + (1 - vs) * fv
			pb := barX, pf := fishX, pt := t
			}
		}
	else
		pb := barX, pf := fishX, pt := t
	return {barV: bv, fishV: fv, dt: dt}
}
