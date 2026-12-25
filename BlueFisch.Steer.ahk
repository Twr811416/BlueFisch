; ==================================================================================================;
;
;   Control: the steering module (press or release)
;   (part of BlueFisch.Main.ahk, #Included at its end)
;
; ==================================================================================================;

BfSteer(st, prm := "") {
	static bias := 0, acc := 0
	if (st = "reset")
		{
		bias := 0, acc := 0
		return 0
		}
	fx := st.fishX + ((prm.look > 0) ? st.fishV * prm.look : 0)
	pos := st.barX - fx, rel := st.barV - st.fishV
	stopD := Abs(rel) * prm.stop
	halfW := st.runW / 2
	rs := (prm.rs > 0) ? prm.rs : 1
	zoneE := Min(36 / rs, st.runW * 0.35), zoneV := 120 / rs
	if (fx < st.trackL + halfW)
		return 0
	if (fx > st.trackR - halfW)
		return 1
	if (Abs(pos) <= zoneE and Abs(rel) <= zoneV)
		{
		ckp := 0.0122 * rs, ckd := 0.00488 * rs
		if (st.dt > 0 and st.dt < 0.1)
			bias := Max(-0.2, Min(0.2, bias - 0.25 * ckp * pos * st.dt))
		duty := Max(0, Min(1, 0.463 + bias - ckp * pos - ckd * rel))
		acc += duty
		if (acc >= 1)
			{
			acc -= 1
			return 1
			}
		return 0
		}
	if (fx >= st.runL and fx <= st.runL + st.runW)
		{
		if (pos < -stopD)
			return 1
		if (pos > stopD)
			return 0
		lk := Max(0.02, Min(1.5, (prm.kp > 0) ? prm.kd / prm.kp : 0.12))
		return (pos + rel * lk > 0) ? 0 : 1
		}
	return (prm.kp * pos + prm.kd * rel > 0) ? 0 : 1
}

;   NEW STEERING (BfLead)  -  normal rods, unless switched off (tray menu > New steering)
;
;     The picture is always a little old and a press takes a little time to show, so what is seen is
;     where the bar WAS. This keeps its own idea of the bar: it replays the presses really made
;     since the picture, corrects itself with each new reading, and presses for where the bar will
;     be. It learns the bar's own drift during the fight and ignores a single odd reading.
;       st   {t (seconds), bar, fish (middles, "" = not seen), half (half the bar's width), down
;            (the button right now)} - on a track 762 wide, whatever the window's size
;     Returns 1 to hold the button, 0 to let go. BfLead("reset") at the start of a fight.
;     tools/wine-test/leadparity.py checks it against the original it was tested as (lead_reference.py).
BfLead(st) {
	static x, v, bias, f, u, pt, seenT, pend, odd, qT, qD
	if (st = "reset")
		{
		x := 381, v := 0, bias := 0, f := 381, u := 0, pt := "", seenT := -1, pend := "", odd := "", qT := [-1], qD := [0]
		return 0
		}
	t := st.t, half := st.half, bar := st.bar, fish := st.fish, W := 762
	; nothing asked of it for a while (another part of the fight had the button): start from what is seen
	if (pt != "" and t - pt > 0.3)
		{
		if (bar != "")
			x := bar
		v := 0, odd := "", pt := t, qT := [t - 1], qD := [st.down ? 1 : 0]
		}
	if (pt = "")
		pt := t
	; 0.061 s from a press to seeing it, picture delay included
	a := pt - 0.061, seen := t - 0.061
	; the button as it is now is what has been held since the last time it was asked
	qD[qD.MaxIndex()] := st.down ? 1 : 0
	qT.Push(t), qD.Push(0)
	while (qT.MaxIndex() > 2 and qT[2] <= a)
		qT.RemoveAt(1), qD.RemoveAt(1)
	n := qT.MaxIndex()
	Loop, 2
		{
		; first up to the moment the picture shows, then on to now
		stop := (A_Index = 1) ? seen : t
		Loop, % n - 1
			{
			d := Min(stop, qT[A_Index + 1]) - Max(a, qT[A_Index])
			if (d <= 0)
				continue
			acc := (qD[A_Index] ? 1400 : -1400) + bias
			x += d * (v + 0.5 * d * acc)
			v += d * acc
			}
		; the walls throw the bar back a little
		if (x < half)
			x := half, v := Max(0, -0.3 * v)
		if (x > W - half)
			x := W - half, v := Min(0, -0.3 * v)
		if (A_Index = 2)
			break
		if (bar != "")
			{
			; far from where it should be: believed only when a second reading agrees
			if (Abs(bar - x) >= 55)
				{
				if (odd != "" and Abs(bar - odd) < 40)
					x := bar, v := 0
				odd := bar
				}
			else
				odd := ""
			e := bar - x
			if (Abs(e) < 55)
				x += 0.52 * e, v += 3.2 * e, bias := Max(-480, Min(480, bias + 1.3 * e))
			}
		else
			odd := ""
		xs := x, vs := v, a := seen
		}
	xNow := x, vNow := v
	x := xs, v := vs, pt := t
	if (fish != "")
		{
		d := t - seenT, good := true
		if (d > 0.18 or (pend != "" and Abs(fish - pend) < 45))
			f := fish, u := 0
		else if (Abs(fish - f) > 60)
			pend := fish, good := false
		else if (d > 0)
			u := 0.52 * u + 0.48 * (fish - f) / d, f := fish
		if (good)
			seenT := t, pend := ""
		}
	lead := (t - seenT < 0.08) ? Max(-450, Min(450, u)) : 0
	target := Max(half, Min(W - half, f + 0.09 * lead))
	return (xNow - target + 0.22 * vNow < 0) ? 1 : 0
}
