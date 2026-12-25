; ==================================================================================================;
;
;   Telemetry: anonymous stats, crash and fight reports (sent only if allowed)
;   (part of BlueFisch.Main.ahk, #Included at its end)
;
; ==================================================================================================;

; one row in App runs: how the previous run ended and how long it ran (install ID only)
BfTelApp() {
	global BfTelOn, BfTelUrl, BfTelId, BfTelNick, BfVer, BfPrevHow, BfPrevMins
	if (BfTelOn != 1 or BfTelUrl = "" or BfPrevHow = "")
		return
	BfTelPost(BfJson({kind: "app", v: BfVer, id: BfTelId, nick: BfTelNick, how: BfPrevHow
		, mins: (BfPrevMins != "") ? BfPrevMins + 0 : "", os: A_OSVersion}))
}

; the end of the log with a problem (only with "also send the log" ticked; 8 a session at most)
BfTelLog(why) {
	global BfTelOn, BfTelLogOn, BfTelUrl, BfTelId, BfTelNick, BfVer, FishingMethod, BfRodName, BfRodEnch, SpecialRod, BfTelLogN
	if (BfTelOn != 1 or BfTelLogOn != 1 or BfTelUrl = "" or BfTelLogN >= 8)
		return
	BfTelLogN := (BfTelLogN + 0) + 1
	d := {kind: "log", v: BfVer, id: BfTelId, nick: BfTelNick, why: why, method: FishingMethod
		, rod: Trim(BfRodEnch . " " . BfRodName), special: SpecialRod
		, log: SubStr(BfScrub(BfReportHeader() . "`n" . BfTail(BfLogText(), 150)), -29999)}
	BfTelPost(BfJson(d), 2)
	BfLog("Community stats: log sent (" . why . ")")
}

BfTelCrash(type, msg, what, ln, logTail) {
	global BfTelOn, BfTelUrl, BfTelId, BfTelNick, BfVer, SpecialRod, ControlMode, FishingMethod, BfRodName
	if (BfTelOn != 1 or BfTelUrl = "")
		return
	; Basic says "no log": the crash goes without one
	full := BfTelAllowed(2)
	d := {kind: "crash", v: BfVer, id: BfTelId, nick: BfTelNick, type: type, msg: SubStr(msg, 1, 300), what: SubStr(what, 1, 60)
		, line: ln, method: FishingMethod, rod: BfRodName, special: SpecialRod, control: ControlMode
		, os: A_OSVersion, ahk: A_AhkVersion, log: full ? SubStr(BfScrub(logTail), -15999) : ""}
	BfTelPost(BfJson(d), full ? 2 : 1)
	BfLog("Community stats: crash report sent (" . type . ")")
}

;---- Community stats (opt-in) ------------------------------------------------------------------
;   Only with the player's yes (asked once, General > Community stats to change it). Every 30 min
;   of fishing and when the macro stops, one small JSON report goes to the address in
;   telemetry.txt (816's Google Sheet): version, minutes, catches, per rod how fights went,
;   counted problems, fish names that are not in fish.txt, screen size and the main settings.
;   No Roblox name, screenshots, files or chat; a random install ID stands in for the player.
;   The last report is kept in Documents\BlueFisch\Logs\telemetry-last.json to look at.
BfTelInit() {
	global BfTelUrl, BfTelOn, BfTelId, BfTelNick, SettingsFile, BfTelLogOn, BfShotOn, BfDiag
	BfTelUrl := ""
	Loop, Read, %A_ScriptDir%\telemetry.txt
		{
		u := Trim(A_LoopReadLine)
		if (RegExMatch(u, "^https://[\w.-]+/[\w./?=&%-]*$"))
			{
			BfTelUrl := u
			break
			}
		}
	; one setting, like Windows' diagnostic data: -1 not asked yet, 0 off, 1 basic, 2 full
	;   (from before 2.4.2: the three separate boxes become the nearest level)
	IniRead, BfDiag, %SettingsFile%, GUI, Diagnostics, %A_Space%
	if BfDiag not in -1,0,1,2
		{
		IniRead, so, %SettingsFile%, GUI, ShareStats, -1
		IniRead, sl, %SettingsFile%, GUI, ShareLog, 0
		IniRead, ss, %SettingsFile%, GUI, ShareShots, 0
		BfDiag := (so = 1) ? ((sl = 1 or ss = 1) ? 2 : 1) : (so = 0) ? 0 : -1
		}
	BfDiagApply(BfDiag)
	IniRead, BfTelId, %SettingsFile%, GUI, InstallId, %A_Space%
	if (!RegExMatch(BfTelId, "^[a-f][0-9a-f]{15}$"))
		{
		BfTelId := ""
		Loop, 16
			{
			Random, r, % (A_Index = 1) ? 10 : 0, 15   ; starts with a letter, so it always stays text
			BfTelId .= Format("{:x}", r)
			}
		IniWrite, %BfTelId%, %SettingsFile%, GUI, InstallId
		}
	IniRead, BfTelNick, %SettingsFile%, GUI, StatsNickname, %A_Space%
	BfTelNick := BfTelCleanNick(BfTelNick)
	BfTelReset()
}

BfTelCleanNick(n) {
	return SubStr(Trim(RegExReplace(n, "[^\w .-]")), 1, 24)
}

BfTelReset() {
	global BfTel
	BfTel := {t0: A_TickCount, caught: {Rod: 0, Spear: 0, Harpoon: 0}, rods: {}, issues: {}, unk: [], rar: {}, mut: 0, popups: 0, fl: []}
}

BfTelIssue(code) {
	global BfTel
	if (!IsObject(BfTel))
		return
	BfTel.issues[code] := BfTel.issues.HasKey(code) ? BfTel.issues[code] + 1 : 1
}

; the record for the rod in hand
BfTelRod() {
	global BfTel, BfRodName, BfRodEnch, SpecialRod
	k := (BfRodName != "") ? BfRodName : "(not read)"
	if (!BfTel.rods.HasKey(k))
		BfTel.rods[k] := {name: k, ench: BfRodEnch, mode: SpecialRod, fights: 0, on: 0, onN: 0, popups: 0, ends: {}}
	return BfTel.rods[k]
}

; one fight for community tuning (before the self-tune puts the profile's values back): the
;   rod, its bar width (% of the track), the steering values it used and how much of the fight
;   the fish was inside the bar. ok turns 0 when no catch pop-up follows.
BfTelFightSum(why, n, inside) {
	global BfTel, BfTelOn, BfRodName, BfRodEnch, SpecialRod, ControlMode, Kp, Kd, StoppingDistanceMultiplier
	global WhiteBarSize, FishBarLeft, FishBarRight, BfFightT, BfPnLand, BfPnCatch, BfWatch, BfBossN, BfPhys
	; a fight you played is a lesson, not a result of BlueFisch's steering values, and a boss's
	;   attacks say nothing about them either
	if (BfWatch or BfBossFight())
		return
	if (BfTelOn != 1 or !IsObject(BfTel) or n < 40 or ControlMode = "Manual" or BfTel.fl.MaxIndex() >= 120)
		return
	span := FishBarRight - FishBarLeft
	; how this rod's bar moves, once BlueFisch has measured it well (track widths per s and s^2)
	phOk := (IsObject(BfPhys) and span > 0 and BfPhys.nUp >= 40 and BfPhys.nDn >= 40 and BfPhys.vMax > 0)
	BfTel.fl.Push({r: (BfRodName != "") ? BfRodName : "(not read)", e: BfRodEnch, m: SpecialRod, c: BfLeadFor() ? "New steering" : ControlMode
		, w: (span > 0) ? Round(WhiteBarSize * 100 / span, 1) : ""
		, kp: Round(Kp, 3), kd: Round(Kd, 3), sd: Round(StoppingDistanceMultiplier, 3)
		, on: Round(inside * 100 / n, 1), ok: 1, why: (why = "") ? "bargone" : why
		, nl: (SpecialRod = "Pinions Aria") ? BfPnLand : "", nc: (SpecialRod = "Pinions Aria") ? BfPnCatch : ""
		, s: BfFightT ? Round((A_TickCount - BfFightT) / 1000) : ""
		, au: phOk ? Round(BfPhys.aUp / span, 3) : "", ad: phOk ? Round(BfPhys.aDn / span, 3) : "", vm: phOk ? Round(BfPhys.vMax / span, 3) : ""})
}

; a rod fight ended: how it ended and how much of it the fish was inside the bar
BfTelFight(why, n, inside) {
	global BfTel
	if (!IsObject(BfTel))
		return
	r := BfTelRod()
	r.fights += 1
	if (n >= 40)
		r.on += inside / n, r.onN += 1
	why := (why = "") ? "bargone" : why
	r.ends[why] := r.ends.HasKey(why) ? r.ends[why] + 1 : 1
}

BfTelCatch(method) {
	global BfTel
	if (IsObject(BfTel))
		BfTel.caught[method] := (BfTel.caught.HasKey(method) ? BfTel.caught[method] : 0) + 1
}

; what the catch pop-up reader made of it (b = its best read, or "" when no pop-up was read)
BfTelPopup(b) {
	global BfTel, FishingMethod, BfOcrOn, BfTelFirstSent
	if (!IsObject(BfTel))
		return
	; the run's first catch: one report straight away (about 2 KB), so a setup that works
	;   only once, or a rod that catches but reads badly, shows up at once
	if (!BfTelFirstSent)
		{
		BfTelFirstSent := true
		SetTimer, BfTelFirst, -2000
		}
	if (!IsObject(b))
		{
		if (BfOcrOn)
			BfTelIssue("popup_not_read")
		return
		}
	BfTel.popups += 1
	if (FishingMethod = "Rod")
		BfTelRod().popups += 1
	if (b.q >= 1)
		{
		raw := SubStr(Trim(RegExReplace(b.name, "[^\w '-]")), 1, 40)
		if (raw != "" and BfTel.unk.MaxIndex() < 15)
			{
			for i, u in BfTel.unk
				if (u.t = raw)
					return
			BfTel.unk.Push({t: raw, r: SubStr(b.rar, 1, 20)})
			}
		BfTelIssue("fish_not_in_list")
		return
		}
	if (b.rar != "")
		BfTel.rar[b.rar] := BfTel.rar.HasKey(b.rar) ? BfTel.rar[b.rar] + 1 : 1
	if (b.mut != "")
		BfTel.mut += 1
}

; a lost fight's recording (only with the player's yes; at most 5 a session, 100 KB each)
BfTelSendFight() {
	global BfTelOn, BfTelUrl, BfTelId, BfTelNick, BfVer, BfRecLastCsv, BfRecLastWhy, BfRodName, BfRodEnch, SpecialRod, ControlMode, BfTelFightN
	if (BfTelOn != 1 or BfTelUrl = "" or BfRecLastCsv = "" or BfTelFightN >= 5)
		return
	BfTelFightN := BfTelFightN + 1
	d := {kind: "fight", v: BfVer, id: BfTelId, nick: BfTelNick, rod: BfRodName, ench: BfRodEnch, mode: SpecialRod, control: ControlMode
		, why: BfRecLastWhy, csv: SubStr(BfRecLastCsv, 1, 100000)}
	BfRecLastCsv := ""
	BfTelPost(BfJson(d))
	BfLog("Community stats: lost fight sent (" . BfTelFightN . " this session)")
}

; a caught fight where the fish slipped out of the bar (not a perfect catch): its recording, so
;   where the steering lets go can be seen (diagnostic data Full only; at most 5 a session)
BfTelSendSlip() {
	global BfTelOn, BfTelLogOn, BfTelUrl, BfTelId, BfTelNick, BfVer, BfRecLastCsv, BfRodName, BfRodEnch, SpecialRod, ControlMode
	global BfTelSlipN, BfLastOn
	if (BfTelOn != 1 or BfTelLogOn != 1 or BfTelUrl = "" or BfRecLastCsv = "" or BfTelSlipN >= 5 or BfLastOn < 0 or BfLastOn >= 99.5)
		return
	BfTelSlipN := BfTelSlipN + 1
	d := {kind: "fight", v: BfVer, id: BfTelId, nick: BfTelNick, rod: BfRodName, ench: BfRodEnch, mode: SpecialRod, control: ControlMode
		, why: "slip " . Round(BfLastOn) . "%", csv: SubStr(BfRecLastCsv, 1, 100000)}
	BfRecLastCsv := ""
	BfTelPost(BfJson(d), 2)
	BfLog("Community stats: recording of a caught fight with slips sent (" . BfTelSlipN . " this session)")
}

BfTelStart() {
	global BfTelSess, BfTelFightN, BfTelEarlyN, BfTelFirstSent, BfTelLogN, BfTelSlipN
	BfTelFightN := 0, BfTelFirstSent := false, BfTelLogN := 0, BfTelSlipN := 0
	BfTelSess := ""
	Loop, 8
		{
		Random, r, % (A_Index = 1) ? 10 : 0, 15
		BfTelSess .= Format("{:x}", r)
		}
	BfTelReset()
	; two quick reports at the start (a rod that does not work shows in the first minutes, and
	;   its player may not keep it running longer), then one every 10 minutes
	BfTelEarlyN := 0
	SetTimer, BfTelEarly, -90000
	SetTimer, BfTelBeat, 600000
}

BfTelSend(kind) {
	global BfTel, BfTelOn, BfTelUrl, BfTelId, BfTelNick, BfTelSess, BfVer, DataDir, FishingMethod, RobloxHwnd
	global ControlMode, SpecialRod, BfSpecialSetting, BfRodApplied, CastMode, BfOcrOn, BfTuneOn, BfThemeName
	if (BfTelOn != 1 or BfTelUrl = "" or !IsObject(BfTel))
		return
	mins := (A_TickCount - BfTel.t0) / 60000
	tot := 0
	for k, v in BfTel.caught
		tot += v
	if (mins < 1 and tot = 0 and kind != "early")
		return
	rods := []
	for k, r in BfTel.rods
		rods.Push({name: r.name, ench: r.ench, mode: r.mode, fights: r.fights, popups: r.popups, onfish: r.onN ? Round(r.on / r.onN * 100, 1) : "", ends: r.ends})
	rw := "", rh := ""
	if (RobloxHwnd)
		WinGetPos, , , rw, rh, ahk_id %RobloxHwnd%
	d := {v: BfVer, id: BfTelId, nick: BfTelNick, sess: BfTelSess, kind: kind, mins: Round(mins, 1), method: FishingMethod
		, catches: BfTel.caught, popups: BfTel.popups, rods: rods, fl: BfTel.fl, issues: BfTel.issues, unknown: BfTel.unk, rarities: BfTel.rar, mutated: BfTel.mut
		, env: {os: A_OSVersion, screen: A_ScreenWidth . "x" . A_ScreenHeight, dpi: A_ScreenDPI, roblox: (rw != "") ? rw . "x" . rh : ""}
		, cfg: {control: ControlMode, special: BfRodApplied ? BfSpecialSetting : SpecialRod, cast: CastMode, ocr: BfOcrOn ? 1 : 0, tune: BfTuneOn ? 1 : 0, theme: BfThemeName}}
	body := BfJson(d)
	BfTelReset()
	dir := DataDir . "\Logs"
	if !InStr(FileExist(dir), "D")
		FileCreateDir, %dir%
	FileDelete, %dir%\telemetry-last.json
	FileAppend, %body%, %dir%\telemetry-last.json, UTF-8
	BfTelPost(body)
}

; one request at a time, in the background; a failed one waits in a small queue (newest 20)
; may a report that needs this level be sent right now? 0 = the player sent it themselves (a rod
;   request), 1 = Basic, 2 = Full. Asked at the moment of sending, so a report that waited in the
;   queue while the player turned diagnostic data down is dropped, not sent
BfTelAllowed(need) {
	global BfDiag
	return (need = 0 or (need = 1 and BfDiag >= 1) or (need = 2 and BfDiag = 2)) ? true : false
}

BfTelPost(body, need := 1) {
	global BfTelUrl, BfTelReq, BfTelBody, BfTelNeed, BfTelT, BfLabHwnd
	; a Macro test (the rod lab) never reaches the stats sheet
	if (BfLabHwnd or !BfTelAllowed(need))
		return
	if (IsObject(BfTelReq))
		{
		BfTelQueue(body, need)
		return
		}
	try
		{
		r := ComObjCreate("WinHttp.WinHttpRequest.5.1")
		r.SetTimeouts(5000, 5000, 15000, 15000)
		r.Open("POST", BfTelUrl, true)
		r.SetRequestHeader("Content-Type", "text/plain; charset=utf-8")
		r.Send(body)
		}
	catch
		{
		BfTelQueue(body, need)
		return
		}
	BfTelReq := r, BfTelBody := body, BfTelNeed := need, BfTelT := A_TickCount
	SetTimer, BfTelCheck, 1000
}

; the level a waiting line needs, and its report. Lines are "level|report"; those from before
;   2.9.11 are the bare report, and their kind tells (slip recordings and crash logs were Full's)
BfTelLine(line, ByRef body) {
	if (RegExMatch(line, "^([012])\|(.*)$", m))
		{
		body := m2
		return m1 + 0
		}
	body := line
	if (InStr(line, """kind"":""request"""))
		return 0
	if (InStr(line, """kind"":""log""") or InStr(line, """kind"":""shot""") or InStr(line, """why"":""slip ")
		or (InStr(line, """kind"":""crash""") and !InStr(line, """log"":"""",")))
		return 2
	return 1
}

BfTelQueue(body, need := 1) {
	global DataDir
	if (body = "" or !BfTelAllowed(need))
		return
	f := DataDir . "\Logs\telemetry-queue.txt"
	FileRead, q, %f%
	lines := []
	Loop, Parse, q, `n, `r
		if (A_LoopField != "")
			lines.Push(A_LoopField)
	lines.Push(need . "|" . body)
	while (lines.MaxIndex() > 20)
		lines.RemoveAt(1)
	out := ""
	for i, l in lines
		out .= l . "`n"
	FileDelete, %f%
	FileAppend, %out%, %f%, UTF-8
}

; the next waiting report that may still be sent; the ones that may not are thrown away. With
;   peek only the throwing away is done (when the player turns diagnostic data down)
BfTelDequeue(ByRef need, peek := false) {
	global DataDir
	need := 0
	f := DataDir . "\Logs\telemetry-queue.txt"
	if (!FileExist(f))
		return ""
	FileRead, q, %f%
	first := "", rest := ""
	Loop, Parse, q, `n, `r
		{
		if (A_LoopField = "")
			continue
		lvl := BfTelLine(A_LoopField, body)
		if (!BfTelAllowed(lvl))
			continue
		if (first = "" and !peek)
			first := body, need := lvl
		else
			rest .= A_LoopField . "`n"
		}
	FileDelete, %f%
	if (rest != "")
		FileAppend, %rest%, %f%, UTF-8
	return first
}
