;====================================================================================================;
;
;   BlueFisch launcher  -  keeps BlueFisch up to date and repaired, then starts it.
;
;   MIT License - Copyright (c) 2026 816 and Yato. See BlueFisch.Main.ahk for the full text.
;
;   On every launch:
;     1. Downloads manifest.txt from the GitHub repo set in Launcher.ini. It lists every file
;        with its SHA-256 fingerprint.
;     2. Any file that is missing, out of date or damaged (fingerprint does not match) is
;        downloaded again, checked, and swapped in. The old copy is kept as <file>.bak.
;     3. Starts BlueFisch.Main.ahk, then stays in the background (no tray icon). If BlueFisch
;        closes without having said it was closing on purpose, it is started again and carries
;        on fishing - at most 3 times in 10 minutes.
;   Offline: starts the local copy if it is intact, or the last good backup if it is not.
;
;   Standalone: BlueFisch.exe is AutoHotkey v1.1 (AutoHotkeyU64.exe) renamed. Running it runs
;   this file, the .ahk with the same name - no AutoHotkey install needed.
;
;====================================================================================================;

#NoEnv
#NoTrayIcon
#SingleInstance Force
#Requires AutoHotkey v1.1.33+
SetWorkingDir %A_ScriptDir%
SetBatchLines, -1

LauncherIni := A_ScriptDir . "\Launcher.ini"
; per-PC state (last good fingerprints), kept out of the shared Launcher.ini
StateIni := A_ScriptDir . "\LauncherState.ini"
MainFile := A_ScriptDir . "\BlueFisch.Main.ahk"

IniRead, Repo, %LauncherIni%, Update, Repo, Twr811416/BlueFisch
IniRead, Branch, %LauncherIni%, Update, Branch, main
IniRead, AutoUpdate, %LauncherIni%, Update, AutoUpdate, 1
Repo := Trim(Repo)
if (Repo = "ERROR" or Repo = "")
	Repo := "Twr811416/BlueFisch"
if (Branch = "" or Branch = "ERROR")
	Branch := "main"
BaseUrl := "https://raw.githubusercontent.com/" . Repo . "/" . Branch . "/"
JustUpdatedSelf := InStr(A_Args[1], "/updated")

;---- small status window -----------------------------------------------------------------------
Gui, L:New, -Caption +AlwaysOnTop +ToolWindow +HwndhLGui
Gui, L:Color, 0E1A2F
Gui, L:Margin, 18, 14
Gui, L:Font, s12 Bold c3BA8FF, Segoe UI
Gui, L:Add, Text, w300, BlueFisch
Gui, L:Font, s9 Norm cD3E4FF, Segoe UI
Gui, L:Add, Text, w300 vLStatus, Starting...
Gui, L:Add, Progress, w300 h4 c3BA8FF Background1D3152 vLBar, 0
Gui, L:Show, NoActivate, BlueFisch Launcher
WinSet, Region, 0-0 w336 h96 R14-14, ahk_id %hLGui%

Status(t, pct := -1) {
	GuiControl, L:, LStatus, %t%
	if (pct >= 0)
		GuiControl, L:, LBar, %pct%
}

;---- update / repair ---------------------------------------------------------------------------
Problems := ""
SelfUpdated := false
Manifest := ""
if (AutoUpdate and Repo != "")
	{
	Status("Checking for updates...", 10)
	; Ask GitHub for the newest commit and download everything from exactly that commit.
	; Branch links are cached by GitHub for up to 5 minutes after a push, which could mix an
	; old manifest with new files; a commit link never changes.
	Sha := Trim(HttpGetText("https://api.github.com/repos/" . Repo . "/commits/" . Branch, "application/vnd.github.sha"))
	if (RegExMatch(Sha, "^[0-9a-f]{40}$"))
		BaseUrl := "https://raw.githubusercontent.com/" . Repo . "/" . Sha . "/"
	Manifest := HttpGetText(BaseUrl . "manifest.txt")
	}

if (Manifest != "")
	{
	Files := ParseManifest(Manifest, RemoteVersion)
	n := Files.MaxIndex() ? Files.MaxIndex() : 0
	for i, f in Files
		{
		dest := A_ScriptDir . "\" . f.path
		Status("Checking " . f.path . "...", 10 + Round(80 * (i - 1) / (n ? n : 1)))
		have := FileExist(dest) ? Sha256File(dest) : ""
		if (have = f.sha)
			{
			IniWrite, % f.sha, %StateIni%, Good, % f.path
			continue
			}
		Status((have = "" ? "Installing " : "Updating ") . f.path . "...")
		if (!UpdateFile(BaseUrl . f.path, dest, f.sha))
			{
			Problems .= "`n- " . f.path . ": " . UpdErr
			continue
			}
		IniWrite, % f.sha, %StateIni%, Good, % f.path
		if (f.path = A_ScriptName)
			SelfUpdated := true
		}
	; the version is only recorded once every file of it is in place (a failed update must not
	;   make BlueFisch think it is the new version)
	if (RemoteVersion != "" and Problems = "")
		IniWrite, %RemoteVersion%, %StateIni%, Update, InstalledVersion
	; which GitHub commit this is, so BlueFisch can show it and spot newer ones
	if (Problems = "" and RegExMatch(Sha, "^[0-9a-f]{40}$"))
		IniWrite, %Sha%, %StateIni%, Update, Commit
	}
else
	{
	; offline (or no repo set): use what is here, falling back to the last good backup
	Status("Offline - checking local files...", 50)
	IniRead, GoodMain, %StateIni%, Good, BlueFisch.Main.ahk, %A_Space%
	if (GoodMain != "" and GoodMain != "ERROR")
		{
		haveMain := FileExist(MainFile) ? Sha256File(MainFile) : ""
		if (haveMain != GoodMain)
			{
			if (FileExist(MainFile . ".bak") and Sha256File(MainFile . ".bak") = GoodMain)
				{
				FileCopy, %MainFile%.bak, %MainFile%, 1
				Problems .= "`n- BlueFisch.Main.ahk was damaged and has been restored from its backup"
				}
			else if (haveMain != "")
				Problems .= "`n- BlueFisch.Main.ahk has changed since the last update (starting it anyway)"
			}
		}
	}

; the launcher replaced itself: start the new one (once) so it is the one that runs BlueFisch
if (SelfUpdated and !JustUpdatedSelf)
	{
	Status("Restarting launcher...", 95)
	Run, "%A_AhkPath%" "%A_ScriptFullPath%" /updated, %A_ScriptDir%
	ExitApp
	}

if (!FileExist(MainFile))
	{
	Gui, L:Destroy
	MsgBox, 0x1010, BlueFisch, BlueFisch.Main.ahk is missing and could not be downloaded.`n`nCheck your internet connection and try again.
	ExitApp
	}

; first launch from BlueFisch.exe: add Desktop and Start menu shortcuts
SplitPath, A_AhkPath, ExeName
IniRead, ShortcutsMade, %StateIni%, Setup, Shortcuts, 0
if (ExeName = "BlueFisch.exe" and ShortcutsMade != 1)
	{
	FileCreateShortcut, %A_AhkPath%, %A_Desktop%\BlueFisch.lnk, %A_ScriptDir%, , BlueFisch
	FileCreateShortcut, %A_AhkPath%, %A_Programs%\BlueFisch.lnk, %A_ScriptDir%, , BlueFisch
	IniWrite, 1, %StateIni%, Setup, Shortcuts
	}

Status("Starting BlueFisch...", 100)
Run, "%A_AhkPath%" "%MainFile%", %A_ScriptDir%, UseErrorLevel, MainPid
if (ErrorLevel)
	{
	Gui, L:Destroy
	MsgBox, 0x1010, BlueFisch, Could not start BlueFisch.Main.ahk.
	ExitApp
	}
Sleep, 400
Gui, L:Destroy
if (Problems != "")
	MsgBox, 0x1030, BlueFisch, % "BlueFisch started, but:" . Problems

;---- crash restart -----------------------------------------------------------------------------
; BlueFisch writes Runtime.ini: its process id, and Clean = 1 when it closes on purpose or
; "reload" when it restarts itself.
RuntimeIni := A_MyDocuments . "\BlueFisch\Runtime.ini"
if (!FileExist(RuntimeIni) and FileExist(A_ScriptDir . "\Runtime.ini"))
	RuntimeIni := A_ScriptDir . "\Runtime.ini"
Restarts := []
Loop
	{
	Process, WaitClose, %MainPid%
	Sleep, 1500
	IniRead, Clean, %RuntimeIni%, Run, Clean, 1
	IniRead, NewPid, %RuntimeIni%, Run, Pid, 0
	; it reloaded itself, or was replaced by a newer copy: keep watching the new process
	if (NewPid and NewPid != MainPid)
		{
		Process, Exist, %NewPid%
		if (ErrorLevel)
			{
			MainPid := NewPid
			continue
			}
		}
	if (Clean != 0)
		ExitApp
	; it closed without saying so: a crash
	keep := []
	for i, t in Restarts
		if (A_TickCount - t < 600000)
			keep.Push(t)
	Restarts := keep
	if (Restarts.MaxIndex() >= 3)
		{
		MsgBox, 0x1010, BlueFisch, % "BlueFisch closed unexpectedly 3 times in 10 minutes, so it was not restarted again."
			. "`n`nOpen it again to keep going. If it keeps happening, start it, then press F12 in Roblox to save a problem report."
		ExitApp
		}
	Restarts.Push(A_TickCount)
	Run, "%A_AhkPath%" "%MainFile%" /resume, %A_ScriptDir%, UseErrorLevel, MainPid
	if (ErrorLevel)
		ExitApp
	}

;====================================================================================================;

; manifest.txt:  version=1.2.0   then one   file=<path>|<sha256>   line per file
ParseManifest(txt, ByRef ver) {
	ver := ""
	out := []
	Loop, Parse, txt, `n, `r
		{
		ln := Trim(A_LoopField)
		if (SubStr(ln, 1, 8) = "version=")
			ver := Trim(SubStr(ln, 9))
		else if (SubStr(ln, 1, 5) = "file=")
			{
			parts := StrSplit(SubStr(ln, 6), "|")
			p := Trim(parts[1])
			h := Trim(parts[2])
			; only plain file names in this folder or its sub-folders, never paths that climb out
			if (p = "" or !RegExMatch(h, "i)^[0-9a-f]{64}$") or InStr(p, "..") or InStr(p, ":") or SubStr(p, 1, 1) = "\" or SubStr(p, 1, 1) = "/")
				continue
			StringLower, h, h
			out.Push({path: StrReplace(p, "/", "\"), sha: h})
			}
		}
	return out
}

; Download to <file>.new, check its fingerprint, keep the old file as <file>.bak, swap in.
UpdateFile(url, dest, wantSha) {
	global UpdErr
	UpdErr := ""
	SplitPath, dest, , dir
	if (dir != "" and !InStr(FileExist(dir), "D"))
		FileCreateDir, %dir%
	tmp := dest . ".new"
	FileDelete, %tmp%
	if (!HttpDownload(StrReplace(url, "\", "/"), tmp))
		{
		UpdErr := "download failed (" . HttpLastError . ")"
		return false
		}
	if (Sha256File(tmp) != wantSha)
		{
		FileDelete, %tmp%
		UpdErr := "downloaded copy did not match its fingerprint"
		return false
		}
	if (FileExist(dest))
		FileCopy, %dest%, %dest%.bak, 1
	FileMove, %tmp%, %dest%, 1
	if (ErrorLevel)
		UpdErr := "could not replace the old file (is it open somewhere?)"
	return !ErrorLevel
}

HttpGetText(url, accept := "") {
	try
		{
		req := ComObjCreate("WinHttp.WinHttpRequest.5.1")
		req.SetTimeouts(4000, 4000, 6000, 8000)
		req.Open("GET", url, false)
		req.SetRequestHeader("User-Agent", "BlueFisch-Launcher")
		if (accept != "")
			req.SetRequestHeader("Accept", accept)
		req.Send()
		if (req.Status = 200)
			return req.ResponseText
		}
	return ""
}

HttpDownload(url, path) {
	global HttpLastError
	HttpLastError := "no response"
	try
		{
		req := ComObjCreate("WinHttp.WinHttpRequest.5.1")
		req.SetTimeouts(5000, 5000, 15000, 30000)
		req.Open("GET", url, false)
		req.SetRequestHeader("User-Agent", "BlueFisch-Launcher")
		req.Send()
		if (req.Status != 200)
			{
			HttpLastError := "HTTP " . req.Status
			return false
			}
		; saved with ADODB.Stream (part of Windows); where that is missing or incomplete (some
		;   stripped-down Windows installs, Wine), the bytes are written out directly instead
		saved := false
		try
			{
			st := ComObjCreate("ADODB.Stream")
			st.Type := 1
			st.Open()
			st.Write(req.ResponseBody)
			st.SaveToFile(path, 2)
			st.Close()
			saved := (FileExist(path) != "")
			}
		if (!saved)
			saved := SaveBody(req.ResponseBody, path)
		HttpLastError := saved ? "" : "could not save the file"
		return saved
		}
	catch e
		HttpLastError := "network error"
	return false
}

; writes a response body (a byte array) to a file without ADODB: the array's bytes are read
;   straight from memory (SafeArrayAccessData) and written raw
SaveBody(body, path) {
	try
		{
		psa := ComObjValue(body)
		n := DllCall("oleaut32\SafeArrayGetUBound", "Ptr", psa, "UInt", 1, "Int*", ub) ? -1 : ub + 1
		if (n < 0)
			return false
		if (DllCall("oleaut32\SafeArrayAccessData", "Ptr", psa, "Ptr*", pData) != 0)
			return false
		f := FileOpen(path, "w")
		ok := IsObject(f)
		if (ok)
			{
			if (n > 0)
				ok := (f.RawWrite(pData + 0, n) = n)
			f.Close()
			}
		DllCall("oleaut32\SafeArrayUnaccessData", "Ptr", psa)
		return ok and FileExist(path) != ""
		}
	return false
}

Sha256File(path) {
	; FileRead *c gives the file's exact bytes. (FileOpen skips a UTF-8 BOM when reading, so
	; hashing through it never matched the manifest for .ahk files that start with one.)
	FileGetSize, got, %path%
	if (ErrorLevel)
		return ""
	if (got > 0)
		{
		FileRead, buf, *c %path%
		if (ErrorLevel)
			return ""
		}
	else
		VarSetCapacity(buf, 1, 0)
	if (DllCall("bcrypt\BCryptOpenAlgorithmProvider", "Ptr*", hAlg, "WStr", "SHA256", "Ptr", 0, "UInt", 0) != 0)
		return ""
	if (DllCall("bcrypt\BCryptCreateHash", "Ptr", hAlg, "Ptr*", hHash, "Ptr", 0, "UInt", 0, "Ptr", 0, "UInt", 0, "UInt", 0) != 0)
		{
		DllCall("bcrypt\BCryptCloseAlgorithmProvider", "Ptr", hAlg, "UInt", 0)
		return ""
		}
	DllCall("bcrypt\BCryptHashData", "Ptr", hHash, "Ptr", &buf, "UInt", got, "UInt", 0)
	VarSetCapacity(dig, 32, 0)
	DllCall("bcrypt\BCryptFinishHash", "Ptr", hHash, "Ptr", &dig, "UInt", 32, "UInt", 0)
	DllCall("bcrypt\BCryptDestroyHash", "Ptr", hHash)
	DllCall("bcrypt\BCryptCloseAlgorithmProvider", "Ptr", hAlg, "UInt", 0)
	hex := ""
	Loop, 32
		hex .= Format("{:02x}", NumGet(dig, A_Index - 1, "UChar"))
	return hex
}
