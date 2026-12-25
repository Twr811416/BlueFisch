; ==================================================================================================;
;
;   Rods: reading the rod in hand and applying its mode
;   (part of BlueFisch.Main.ahk, #Included at its end)
;
; ==================================================================================================;

BfRodDetect() {
	global RobloxHwnd, RodSlotKey, BfRods, BfRodName, BfRodEnch, BfRodRaw, BfRodMode, BfLabHwnd, BfLabRod
	BfRodName := "", BfRodEnch := "", BfRodRaw := "", BfRodMode := ""
	; the Wine test and Macro test have no hotbar to read: the rod is named instead
	EnvGet, tr, BF_TESTROD
	if (tr = "" and BfLabHwnd and BfLabRod != "")
		tr := BfLabRod
	if (tr != "" and BfRodResolve([tr], name, ench, rmode))
		{
		BfRodName := name, BfRodEnch := ench, BfRodMode := rmode, BfRodRaw := tr
		return true
		}
	key := Trim(RodSlotKey)
	if (!RobloxHwnd or !IsObject(BfRods) or !BfRods.MaxIndex())
		return false
	if key is not digit
		return false
	RobloxClientRect(RobloxHwnd, ox, oy, ow, oh)
	; 1) where the slot is: the number labels along the top of the hotbar
	x := Round(ow * 0.18), y := Round(oh * 0.925), w := Round(ow * 0.64), h := oh - y - 2
	BfOcr(x, y, w, h, words, px, 2)
	slotW := ow * 0.036, lab := "", first := ""
	order := ""
	for i, wd in words
		if (RegExMatch(wd.t, "^[0-9]$") and wd.h < 40)
			order .= Format("{:06}", wd.x) . "`t" . i . "`n"
	Sort, order
	prev := ""
	for i, ln in StrSplit(Trim(order, "`n"), "`n")
		{
		if (ln = "")
			continue
		wd := words[SubStr(ln, InStr(ln, "`t") + 1) + 0]
		if (!IsObject(first))
			first := wd
		if (IsObject(prev) and wd.t - prev.t = 1 and wd.x - prev.x > ow * 0.02 and wd.x - prev.x < ow * 0.06)
			slotW := wd.x - prev.x
		; the slot numbers are the topmost digits: a "1" lower down is item text ("Tier 1")
		if (wd.t = key and (!IsObject(lab) or wd.y < lab.y - 4))
			lab := wd
		prev := wd
		}
	if (IsObject(lab))
		lx := x + lab.x, ly := y + lab.y + lab.h, how := "label"
	else if (IsObject(first))
		lx := x + first.x + (key - first.t) * slotW, ly := y + first.y + first.h, how := "another label"
	else
		; no label read: a full 9-slot hotbar, centred
		lx := ow / 2 - 4.5 * slotW + (key - 1) * slotW + 4, ly := Round(oh * 0.947), how := "hotbar layout"
	; 2) read just that slot, enlarged
	sx := Round(lx - slotW * 0.1), sw := Round(slotW * 0.95), sy := Round(ly), sh := Round(oh * 0.995 - ly)
	if (sh < oh * 0.03)
		{
		; that label left no room for the name under it: use the hotbar layout instead
		lx := ow / 2 - 4.5 * slotW + (key - 1) * slotW + 4, ly := Round(oh * 0.947)
		sx := Round(lx - slotW * 0.1), sy := ly, sh := Round(oh * 0.995 - ly), how .= ", too low"
		}
	for i, mode in [2, 1]
		{
		txt := BfOcr(sx, sy, sw, sh, sWords, spx, mode)
		raw := "", parts := []
		order := ""
		for j, wd in sWords
			order .= Format("{:05}", Round(wd.y / 6)) . Format("{:06}", wd.x) . "`t" . j . "`n"
		Sort, order
		for j, ln in StrSplit(Trim(order, "`n"), "`n")
			if (ln != "")
				{
				t := Trim(sWords[SubStr(ln, InStr(ln, "`t") + 1) + 0].t, " .,:;!|")
				if (t != "" and !RegExMatch(t, "^[0-9]$"))
					parts.Push(t), raw .= (raw != "" ? " " : "") . t
				}
		BfLog("Rod slot " . key . " (" . how . ", read " . i . "): " . raw)
		BfRodRaw := raw
		if (parts.MaxIndex() and BfRodResolve(parts, name, ench, rmode))
			{
			BfRodName := name, BfRodEnch := ench, BfRodMode := rmode
			return true
			}
		}
	return false
}

; words 1..k are enchantments (each one, or all together), the rest is the rod
BfRodResolve(parts, ByRef name, ByRef ench, ByRef rmode) {
	global BfRods, BfRodIdx, BfEnch, BfEnchIdx
	n := parts.MaxIndex()
	bestS := 99, name := "", ench := "", rmode := ""
	Loop, 2
		{
		loose := (A_Index = 2)
		if (loose and name != "")
			break
		Loop, %n%
			{
			k := A_Index - 1
			rodRaw := "", enRaw := ""
			Loop, %n%
				{
				if (A_Index <= k)
					enRaw .= (enRaw != "" ? " " : "") . parts[A_Index]
				else
					rodRaw .= (rodRaw != "" ? " " : "") . parts[A_Index]
				}
			ri := loose ? BfLooseMatch(BfRods, rodRaw, rd) : BfBestMatch(BfRods, rodRaw, rd, BfRodIdx)
			if (!ri)
				continue
			es := 0, eName := ""
			if (k > 0)
				{
				ei := BfBestMatch(BfEnch, enRaw, ed, BfEnchIdx)
				if (ei)
					es := ed / Max(StrLen(BfKey(enRaw)), 1), eName := BfEnch[ei].n
				else
					{
					; stacked ("Blessed Glittered"): each word an enchantment; a word that is none
					;   (an enchantment the OCR garbled, "on roueo" for "Controlled") is dropped
					;   at a cost, so the rod under it is still found
					tot := 0
					Loop, %k%
						{
						wi := BfBestMatch(BfEnch, parts[A_Index], wd, BfEnchIdx)
						if (!wi)
							wi := BfLooseMatch(BfEnch, parts[A_Index], wd)
						if (!wi)
							{
							tot += 1
							continue
							}
						tot += wd / Max(StrLen(BfKey(parts[A_Index])), 1)
						eName .= (eName != "" ? " " : "") . BfEnch[wi].n
						}
					es := tot / k
					}
				}
			sc := rd / Max(StrLen(BfKey(rodRaw)), 1) + es
			if (sc < bestS)
				bestS := sc, name := BfRods[ri].n, rmode := BfRods[ri].mode, ench := eName
			}
		}
	return (name != "")
}

; the Special rod setting -> the mode this run plays with (and back when it stops)
BfRodApply() {
	global SpecialRod, BfSpecialSetting, BfRodMode, BfRodName, BfRodEnch, BfRodRaw, ControlMode, BfCtlSaved
	global BfRodApplied, BfRodTxt, BfRodWarn, BfRodToldKey, BfThal, BfRandom, BfNate
	if (!BfRodApplied)
		BfSpecialSetting := SpecialRod, BfCtlSaved := ControlMode
	set := BfSpecialSetting
	want := set
	if (set = "Auto")
		want := (BfRodMode != "") ? BfRodMode : "None"
	else if (set = "Normal" or set = "None" or set = "Thalassar's Ruin")
		want := "None"
	SpecialRod := want
	; the control modes each rod works with (the same rule as the Minigame tab), first one if yours isn't
	ControlMode := BfCtlSaved
	cm := "Manual|Precision|Lines"
	if (want = "Noiseform")
		cm := "Precision"
	else if want in Darkheart,Pinions Aria,Lullaby,Castbound
		cm := "Lines"
	else if want in Remembrance,Requiem,Bellona's Waraxe,Dreambreaker,Verdant Oath
		cm := "Lines|Precision"
	else if want in MiguRod,Halibut Harpoon,Tryhard Rod
		cm := "Precision"
	if (!InStr("|" . cm . "|", "|" . ControlMode . "|"))
		ControlMode := StrSplit(cm, "|")[1]
	BfRodApplied := true
	; what the panel shows
	rodShown := (BfRodName != "") ? ((BfRodEnch != "") ? BfRodEnch . " " : "") . BfRodName : "Rod not recognised"
	; how well the rod in hand is supported: said once a run per rod (see BfRodLevel)
	global BfWipTold
	if (!IsObject(BfWipTold))
		BfWipTold := {}
	if (BfRodName != "" and !BfWipTold.HasKey(BfRodName))
		{
		BfWipTold[BfRodName] := 1
		lv := BfRodLevel(BfRodName)
		if (lv = "supported")
			BfToast(BfRodName . ": supported - plays well", "ok", 5000)
		else if (lv = "partial")
			BfToast(BfRodName . ": not fully supported - still being improved, watch a few fights. About > Request a rod fix says what goes wrong", "warn", 9000)
		else if (lv = "unsupported")
			BfToast(BfRodName . ": not supported yet - its minigame has tricks BlueFisch can't play. About > Request a rod fix asks for it", "warn", 9000)
		else
			BfToast(BfRodName . ": not tested much yet - it may well work. If not, About > Request a rod fix", "info", 7000)
		}
	modeShown := (want = "None") ? "normal" : want . " mode"
	BfRodWarn := false
	if (set = "Auto" and BfRodName = "")
		BfRodWarn := true
	if (set != "Auto")
		modeShown .= " (set by hand)"
	if ((set = "Normal" or set = "None") and BfRodMode != "")
		BfRodWarn := true
	if (set != "Auto" and set != "Normal" and set != "None" and set != "Thalassar's Ruin" and BfRodName != "" and BfRodMode != set)
		BfRodWarn := true
	BfThalSet(BfRodName = "Thalassar's Ruin" or set = "Thalassar's Ruin")
	BfNormColSet(false)
	BfRandom := (BfRodName = "Random Rod" and want = "None")
	rcp := (want = "None") ? BfRodColPreset(BfRodName) : ""
	BfNate := (want = "None" and BfKey(BfRodName) = "natesblade")
	if (BfRandom)
		BfNormColSet(true, {FishColor: "0x000000", FishBarColorTolerance: 5, BarLeftColor: "0xFFFFFF", BarRightColor: "0xFFFFFF", BarColorTolerance: 8})
	else if (IsObject(rcp))
		BfNormColSet(true, rcp)
	else
		BfNormColSet(want = "None" and !BfThal and BfIsRodPreset())
	BfRodTxt := rodShown . "  ·  " . modeShown
	BfLog("Rod: " . BfRodTxt . (BfRodRaw != "" ? "  (read: " . BfRodRaw . ")" : ""))
	; say it once per rod
	tk := set . "|" . BfRodName
	if (tk != BfRodToldKey)
		{
		BfRodToldKey := tk
		if (set = "Auto" and BfRodName = "")
			BfToast("Couldn't read the rod's hotbar slot - fishing it as a normal rod", "warn", 6000)
		else if ((set = "Normal" or set = "None") and BfRodMode != "")
			BfToast(BfRodName . " detected - playing it as a normal rod (Special rod is set to Normal)", "warn", 6000)
		else if (BfRodWarn)
			BfToast("Hotbar shows " . BfRodName . " but Special rod is set to " . set, "warn", 6000)
		else if (set = "Auto" and want != "None")
			BfToast(BfRodName . " detected - " . want . " mode on", "ok", 4000)
		if (set = "Auto")
			if want in Noiseform,Verdant Oath,Halibut Harpoon,Remembrance,MiguRod
				BfToast(want . " needs its colours: pick it once in Minigame > Special rod", "warn", 8000)
		}
}

BfRodUnapply() {
	global SpecialRod, BfSpecialSetting, ControlMode, BfCtlSaved, BfRodApplied, BfRodTxt, BfRodWarn, BfRandom, BfNate
	if (BfRodTxt != "")
		{
		BfRodTxt := "", BfRodWarn := false
		PnlKick()
		}
	BfThalSet(false)
	BfNormColSet(false)
	BfRandom := false, BfNate := false
	if (!BfRodApplied)
		return
	SpecialRod := BfSpecialSetting, ControlMode := BfCtlSaved, BfRodApplied := false
}

; Normal rods whose minigame has its own look: their colours for the run (the profile keeps
;   yours). Nates Blade: a solid red bar (176,39,40) on a dark red track with a red glow, and a
;   yellow fish icon (253,224,63) instead of the grey line; its bar grows as you reel.
BfRodColPreset(name) {
	global DataDir, BfCommCol
	k := BfKey(name)
	; learned from a snapshot (this PC), then shared by others (community file)
	IniRead, lb, %DataDir%\rodcolors.ini, %k%, Bar, %A_Space%
	IniRead, lf, %DataDir%\rodcolors.ini, %k%, Fish, %A_Space%
	if (lb != "" and lf != "")
		{
		IniRead, lbt, %DataDir%\rodcolors.ini, %k%, BarTol, 14
		IniRead, lft, %DataDir%\rodcolors.ini, %k%, FishTol, 14
		return {FishColor: lf, FishBarColorTolerance: lft, BarLeftColor: lb, BarRightColor: lb, BarColorTolerance: lbt}
		}
	if (IsObject(BfCommCol) and BfCommCol.HasKey(k))
		return BfCommCol[k]
	if (k = "natesblade")
		return {FishColor: "0xFDE03F", FishBarColorTolerance: 30, BarLeftColor: "0xB02728", BarRightColor: "0xB02728", BarColorTolerance: 14}
	return ""
}

; Rod support, from the community fight data (December 2026). BfRodLevel: how well each rod is supported,
;   said once a run when a rod is equipped.
BfRodSupportText() {
	return "Plays well (hundreds of fights, almost never loses the bar): Shady, Olympian Godbreaker,`n"
		. "Volcanic, Plaguereaver, Sunken, Seraphic, Scavenger, Merlin's Staff.`n`n"
		. "Still being improved - watch a few fights before leaving it: Fabulous Rod,`n"
		. "Halibut Harpoon, Pinion's Aria, Onirifalx, Nate's Blade, Lullaby, Apollo's Sunshot.`n`n"
		. "Not supported yet (special tricks): D.R.E.D., Black Fairy, Rod of the Singularity.`n"
		. "Any other rod: not tested much yet - it may well work. Tell us below if not."
}

; supported / partial (still being improved) / unsupported (not yet) / "" (not tested much) -
;   the same lists as About > Rod support, README and Rod support.txt. Matched on part of the
;   name, so enchant and event words around it ("Valentine's Cryogenic Lullaby") don't matter.
BfRodLevel(name) {
	static good := ["shady", "olympian godbreaker", "volcanic", "plaguereaver", "sunken", "seraphic", "scavenger", "merlin"]
	static part := ["fabulous", "halibut harpoon", "pinion", "onirifalx", "nate", "lullaby", "apollo"]
	static bad := ["d.r.e.d", "dred", "black fairy", "singularity"]
	StringLower, k, name
	for i, w in bad
		if InStr(k, w)
			return "unsupported"
	for i, w in part
		if InStr(k, w)
			return "partial"
	for i, w in good
		if InStr(k, w)
			return "supported"
	return ""
}
