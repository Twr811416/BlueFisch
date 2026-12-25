; ==================================================================================================;
;
;   Perception: the base reader (one way of seeing every rod's bar and fish)
;   (part of BlueFisch.Main.ahk, #Included at its end)
;
; ==================================================================================================;

BfSeeParams() {
	static p := ""
	if (!IsObject(p))
		p := {markT: 30, markRows: 4, sideRows: 5, nomT: 0.3, nomE: 0.4, markMaxW: 14, edgeT: 42, edgeRows: 5, blobW: 0.05, endPen: 40, pairBonus: 20, midBonus: 15, wPen: 1.5, inPen: 0.25}
	return p
}

BfSee(pBits, W, H, wPrior, lastFx, out) {
	static fr := [0.15, 0.3, 0.45, 0.55, 0.7, 0.85], n := 6
	out.barL := -1, out.barR := -1, out.fish := -1, out.score := 0
	if (!pBits or W < 60 or W > 8000 or H < 6)
		return false
	prm := BfSeeParams()
	sc := W / 776, d := Max(5, Round(7 * sc)), m := Max(3, Round(6 * sc))
	; 1) the column profile from three of the six rows (top, middle, bottom), doubled so it is in
	;    the same units as six rows: half the pixel reads. It only nominates places - every line
	;    and edge is then confirmed on all six rows, so a mark the three rows miss can still be
	;    found only if the profile shows it, and nothing is accepted on three rows alone.
	rb := []
	for i, f in fr
		rb.Push(pBits + Round((H - 1) * f) * W * 4)
	r1 := rb[1], r2 := rb[4], r3 := rb[6]
	P := [], x := 0, o := 0
	while (x < W)
		{
		c1 := NumGet(r1 + o, "UInt"), c2 := NumGet(r2 + o, "UInt"), c3 := NumGet(r3 + o, "UInt")
		P[x] := (((c1 >> 16) & 255) + ((c1 >> 8) & 255) + (c1 & 255) + ((c2 >> 16) & 255) + ((c2 >> 8) & 255) + (c2 & 255)
			+ ((c3 >> 16) & 255) + ((c3 >> 8) & 255) + (c3 & 255)) * 2
		x++, o += 4
		}
	; prefix sums of the profile: the mean of any span in one step
	Pc := [], Pc[0] := 0
	Loop, %W%
		Pc[A_Index] := Pc[A_Index - 1] + P[A_Index - 1]
	; 2) marks: thin and darker/lighter than both sides; found on the profile, then checked row
	;    by row (most rows, same direction)
	; the profile only nominates: its threshold is lenient (a line missing from one of the three
	;   rows it is built from shows weaker there), and the six-row check below decides
	T := prm.markT, Tp := T * n * prm.nomT, maxW := prm.markMaxW * sc
	marks := [], cs := -1, cpol := 0, x := d
	while (x <= W - d)
		{
		pol := 0
		if (x < W - d)
			{
			v := P[x], a := P[x - d], b := P[x + d]
			pol := (v < a - Tp and v < b - Tp) ? -1 : (v > a + Tp and v > b + Tp) ? 1 : 0
			}
		if (pol != 0 and cs >= 0 and pol = cpol and x - ce <= 2)
			ce := x
		else
			{
			if (cs >= 0 and ce - cs <= maxW)
				{
				hits := BfSeeRowsHit(rb, W, cs, ce, d, T, cpol)
				if (hits >= prm.markRows)
					marks.Push({x: (cs + ce) / 2, pol: cpol, hits: hits})
				}
			cs := (pol != 0) ? x : -1, ce := x, cpol := pol
			}
		x++
		}
	; a rimmed line (a dark core with light outlines, or the reverse) shows as two or three thin
	;   lines side by side: they are one line - a fish - and never a bar's side (rim = 1)
	if (marks.Length() > 1)
		{
		mg := [], i := 1
		while (i <= marks.Length())
			{
			j := i
			while (j < marks.Length() and marks[j + 1].x - marks[j].x <= 2 * d + 2 and marks[j + 1].pol != marks[j].pol)
				j++
			if (j = i)
				mg.Push(marks[i])
			else
				{
				hb := 0
				Loop, % j - i + 1
					hb := Max(hb, marks[i + A_Index - 1].hits)
				mg.Push({x: (marks[i].x + marks[j].x) / 2, pol: 0, hits: hb, rim: 1})
				}
			i := j + 1
			}
		marks := mg
		}
	; 3) edges: a brightness step on most rows, same direction
	Te := prm.edgeT, edges := [], es := -1, x := 2
	while (x <= W - 2)
		{
		sg := 0
		if (x < W - 2)
			{
			g := P[x + 2] - P[x - 2]
			if (Abs(g) >= Te * n * prm.nomE and BfSeeStepRows(rb, x, Te, g > 0 ? 1 : -1) >= prm.edgeRows)
				sg := (g > 0) ? 1 : -1
			}
		if (sg != 0 and es >= 0 and sg = esg and x - ee <= 3)
			ee := x
		else
			{
			if (es >= 0)
				edges.Push({x: (es + ee) / 2, sg: esg})
			es := (sg != 0) ? x : -1, ee := x, esg := sg
			}
		x++
		}
	; 4) how strongly each place looks like a bar's side. A blob is an up-step and a down-step
	;    close together with the same background either side: drawn on something, not a side
	str := {}, kind := {}, feats := []
	for i, mk in marks
		{
		feats.Push(mk.x)
		; a bar's side runs the full height of the track: a line on fewer rows (an arrow drawn
		;   inside the bar) can be a fish but never a side
		if (!mk.rim and mk.hits >= prm.sideRows)
			str[mk.x] := 60 * mk.hits / n, kind[mk.x] := mk.pol
		}
	for i, e in edges
		{
		feats.Push(e.x), blob := false
		for j, f in edges
			if (f.sg = -e.sg and Abs(f.x - e.x) < prm.blobW * W)
				{
				lo := Min(e.x, f.x), hi := Max(e.x, f.x)
				if (Abs(P[Max(0, Round(lo - m))] - P[Min(W - 1, Round(hi + m))]) < 25 * n)
					blob := true
				}
		if (!blob)
			{
			step := Abs(P[Min(W - 1, Round(e.x + m))] - P[Max(0, Round(e.x - m))]) / n
			str[e.x] := Max(str.HasKey(e.x) ? str[e.x] : 0, Min(60, step * 0.6))
			}
		}
	; 5) the best pair of sides
	cand := [0]
	for k in str
		cand.Push(k)
	cand.Push(W - 1)
	best := "", bA := -1, bB := -1
	for i, a in cand
		for j, b in cand
			{
			bw := b - a
			if (bw < 0.05 * W or bw > 0.98 * W)
				continue
			; with the width known, a pair whose best possible score (both sides as strong as can
			;   be, every bonus, minus its width penalty) can't beat the best so far is skipped
			;   before anything is worked out for it - the same answer, found faster
			if (wPrior > 0 and best != "" and 120 + prm.pairBonus + prm.midBonus - prm.wPen * Abs(bw - wPrior) <= best)
				continue
			atL := (a <= 0.01 * W), atR := (b >= 0.99 * W)
			sco := (str.HasKey(a) ? str[a] : 0) + (str.HasKey(b) ? str[b] : 0) - (atL + atR) * prm.endPen
			; negative search: the track looks the same on both sides of the bar
			if (!atL and !atR)
				sco -= 0.5 * Abs(BfSeeMean(Pc, W, n, a - 3 * m, a - m) - BfSeeMean(Pc, W, n, b + m, b + 3 * m))
			; a bar looks alike just inside both its ends. With the fish outside the bar, the span from
			;   the fish to the bar's far end is track at one end and bar at the other: without this it
			;   scored as well as the bar itself, and a wrong width was learned from it
			sco -= prm.inPen * Abs(BfSeeMean(Pc, W, n, a + m, a + 3 * m) - BfSeeMean(Pc, W, n, b - 3 * m, b - m))
			if (kind.HasKey(a) and kind.HasKey(b) and kind[a] = kind[b])
				sco += prm.pairBonus
			cm := (a + b) / 2
			for k, f in feats
				if (f > a + m and f < b - m and Abs(f - cm) <= Max(4, 0.02 * bw))
					{
					sco += prm.midBonus
					break
					}
			if (wPrior > 0)
				sco -= prm.wPen * Abs(bw - wPrior)
			if (best = "" or sco > best)
				best := sco, bA := a, bB := b
			}
	if (bA >= 0)
		out.barL := bA, out.barR := bB, out.score := best
	; 6) the fish: a mark that is not one of the bar's sides, preferring one away from the bar's
	;    middle (the centerpiece); the most rows wins, then the one nearest where the fish was
	fx := -1, fh := 0, mid := (bA >= 0) ? (bA + bB) / 2 : -1
	Loop, 2
		{
		pass := A_Index
		for i, mk in marks
			{
			if (bA >= 0 and (Abs(mk.x - bA) <= d + 3 or Abs(mk.x - bB) <= d + 3))
				continue
			if (pass = 1 and mid >= 0 and Abs(mk.x - mid) <= 10 * sc)
				continue
			if (mk.hits > fh or (mk.hits = fh and lastFx >= 0 and Abs(mk.x - lastFx) < Abs(fx - lastFx)))
				fx := mk.x, fh := mk.hits
			}
		if (fx >= 0)
			break
		}
	out.fish := fx, out.marks := marks, out.edges := edges
	return (bA >= 0)
}

; rows where columns cs..ce hold a mark of polarity pol (darker -1 / lighter 1 than both sides);
;   rb holds the rows' start addresses in the capture
BfSeeRowsHit(rb, W, cs, ce, d, T, pol) {
	hits := 0
	for i, base in rb
		{
		x := Max(d, cs - 1)
		while (x <= Min(W - 1 - d, ce + 1))
			{
			c := NumGet(base + x * 4, "UInt"), v := ((c >> 16) & 255) + ((c >> 8) & 255) + (c & 255)
			c := NumGet(base + (x - d) * 4, "UInt"), a := ((c >> 16) & 255) + ((c >> 8) & 255) + (c & 255)
			c := NumGet(base + (x + d) * 4, "UInt"), b := ((c >> 16) & 255) + ((c >> 8) & 255) + (c & 255)
			if ((pol < 0 and v < a - T and v < b - T) or (pol > 0 and v > a + T and v > b + T))
				{
				hits++
				break
				}
			x++
			}
		}
	return hits
}

; rows with a step of at least T at column x in direction sg
BfSeeStepRows(rb, x, T, sg) {
	k := 0
	for i, base in rb
		{
		c := NumGet(base + (x + 2) * 4, "UInt"), g := ((c >> 16) & 255) + ((c >> 8) & 255) + (c & 255)
		c := NumGet(base + (x - 2) * 4, "UInt"), g -= ((c >> 16) & 255) + ((c >> 8) & 255) + (c & 255)
		k += (sg > 0) ? (g >= T) : (g <= -T)
		}
	return k
}

; mean brightness (per row, 0..765) of columns a..b from the profile's prefix sums
BfSeeMean(S, W, n, a, b) {
	a := Max(0, Round(a)), b := Min(W - 1, Round(b))
	if (b < a)
		return 0
	return (S[b + 1] - S[a]) / ((b - a + 1) * n)
}
