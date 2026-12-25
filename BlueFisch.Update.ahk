; ==================================================================================================;
;
;   Updates: version check and update channels
;   (part of BlueFisch.Main.ahk, #Included at its end)
;
; ==================================================================================================;

; what the General page's update button says (the in-game toasts don't show over this window)
BfUpdBtnText(t) {
	global hBfUpdBtn
	if (hBfUpdBtn)
		GuiControl, 1:, %hBfUpdBtn%, %t%
}

; the update channel: the branch in Launcher.ini that the launcher installs from - "main" for
;   everyone, "dev" for test builds (tester tools only). Anything odd counts as main
BfUpdBranch() {
	IniRead, br, %A_ScriptDir%\Launcher.ini, Update, Branch, main
	br := Trim(br)
	return RegExMatch(br, "^(main|dev)$") ? br : "main"
}

; true on a test build (dev channel). Read once: switching channel restarts BlueFisch
BfIsTest() {
	static t := ""
	if (t = "")
		t := (BfUpdBranch() = "dev")
	return t
}

; switch the update channel and install from it now (the launcher replaces every file that
;   differs from that branch's manifest, so going back to main also undoes a test build)
BfUpdSetBranch(br) {
	global MgInPlay
	if (br != "main" and br != "dev")
		return
	IniWrite, %br%, %A_ScriptDir%\Launcher.ini, Update, Branch
	BfLog("Update channel: " . br)
	SetTimer, BfUpdInstallSoon, -300
}

; true if version a (like 2.8.10) is newer than b; an unreadable b counts as older
BfVerNewer(a, b) {
	pa := StrSplit(a, "."), pb := StrSplit(b, ".")
	Loop, 3
		{
		x := (pa[A_Index] != "") ? pa[A_Index] + 0 : 0, y := (pb[A_Index] != "") ? pb[A_Index] + 0 : 0
		if (x != y)
			return (x > y)
		}
	return false
}
