;====================================================================================================;
;
;   BlueFisch by 816  -  based on DeepFish BETA by Yato
;
;   MIT License
;
;   Copyright (c) 2026 816 and Yato
;
;   Permission is hereby granted, free of charge, to any person obtaining a copy of this
;   software and associated documentation files (the "Software"), to deal in the Software
;   without restriction, including without limitation the rights to use, copy, modify, merge,
;   publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons
;   to whom the Software is furnished to do so, subject to the following conditions:
;
;   The above copyright notice and this permission notice shall be included in all copies or
;   substantial portions of the Software.
;
;   THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED,
;   INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR
;   PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE
;   FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR
;   OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER
;   DEALINGS IN THE SOFTWARE.
;
;   PORTIONS FROM OTHER PROJECTS
;     Precision/Lines mode's control method (PD steering with velocity tracking and stopping
;     distance) is adapted from IRUS IDIOTPROOF, IRUS COMET by AsphaltCake.
;       Source:  https://www.youtube.com/@AsphaltCake
;     Those portions remain subject to AsphaltCake's own terms, which permit sharing
;     modifications with attribution. The MIT licence above covers 816's and Yato's work
;     and does not override AsphaltCake's terms for their part.
;
;     Changes made to that method in this macro: reimplemented in AutoHotkey v1; driven by
;     this macro's own GDI capture and color-calibration code; extended with an arrow-based
;     fallback for when the bar itself is not visible.
;
;   Automating a game may breach its rules. You use this at your own risk.
;
;====================================================================================================;

#SingleInstance Force
#MaxThreadsPerHotkey 2
#InstallKeybdHook

DFBetaVersion := "1.0.4"
BlueFischVersion := "1.0"

setkeydelay, -1
setmousedelay, -1
setbatchlines, -1
SetTitleMatchMode 2

CoordMode, Tooltip, Relative
CoordMode, Pixel, Client
CoordMode, Mouse, Client


DllCall("QueryPerformanceFrequency", "Int64*", QpcFreq)
if (!QpcFreq)
	QpcFreq := 10000000
LineHitsFn()


; Settings and profiles live in Documents\BlueFisch on each PC, so they stay with that PC
; when the app folder is replaced, moved or downloaded again. Older installs kept them next to
; the script: those are copied over once (the originals are left where they are).
DataDir := A_MyDocuments . "\BlueFisch"
if !InStr(FileExist(DataDir), "D")
	FileCreateDir, %DataDir%
if !InStr(FileExist(DataDir), "D")
	DataDir := A_ScriptDir
if (DataDir != A_ScriptDir and !FileExist(DataDir . "\Settings.ini") and FileExist(A_ScriptDir . "\Settings.ini"))
	{
	FileCopy, %A_ScriptDir%\Settings.ini, %DataDir%\Settings.ini
	if InStr(FileExist(A_ScriptDir . "\Profiles"), "D")
		FileCopyDir, %A_ScriptDir%\Profiles, %DataDir%\Profiles, 1
	}
ProfilesDir := DataDir . "\Profiles"
SettingsFile := DataDir . "\Settings.ini"
DefaultProfileFile := ProfilesDir . "\Default.ini"

ProfileFields := []
ProfileFields.Push( ["General","AutoLowerGraphics","true","bool"]
                  , ["General","AutoGraphicsDelay","50","num"]
                  , ["General","AutoZoomInCamera","true","bool"]
                  , ["General","AutoZoomDelay","50","num"]
                  , ["General","AutoEnableCameraMode","true","bool"]
                  , ["General","AutoCameraDelay","5","num"]
                  , ["General","AutoLookDownCamera","true","bool"]
                  , ["General","AutoLookDelay","200","num"]
                  , ["General","AutoBlurCamera","false","bool"]
                  , ["General","AutoBlurDelay","50","num"]
                  , ["General","RestartDelay","1000","num"]
                  , ["General","HoldRodCastDuration","1000","num"]
                  , ["General","WaitForBobberDelay","1000","num"]
                  , ["General","NavigationKey","\","str"]
                  , ["General","RodSlotKey","1","str"]
                  , ["General","BagSlotKey","2","str"]
                  , ["General","UnstickAfter","2","num"] )
ProfileFields.Push( ["Cast","CastMode","Normal","castmode"]
                  , ["Cast","PerfectGreenColor","0x60AA4A","str"]
                  , ["Cast","PerfectWhiteColor","0xFFFEF3","str"]
                  , ["Cast","PerfectGreenTolerance","0","num"]
                  , ["Cast","PerfectWhiteTolerance","0","num"]
                  , ["Cast","PerfectFailTimeout","20","num"]
                  , ["Cast","PerfectReleaseTiming","0","num"]
                  , ["Cast","PerfectWaitCycles","1","num"] )
ProfileFields.Push( ["Shake","ShakeMode","Navigation","shakemode"]
                  , ["Shake","FishBarColorTolerance","3","num"]
                  , ["Shake","ShakeAreaLeftPct","21","num"]
                  , ["Shake","ShakeAreaRightPct","79","num"]
                  , ["Shake","ShakeAreaTopPct","25","num"]
                  , ["Shake","ShakeAreaBottomPct","88","num"]
                  , ["Shake","NavigationShakeFailsafe","30","num"]
                  , ["Shake","NavigationSpamDelay","10","num"] )
ProfileFields.Push( ["Minigame","ControlMode","Precision","controlmode"]
                  , ["Minigame","BarCalculationFailsafe","60","num"]
                  , ["Minigame","FishColor","0x434B5B","str"]
                  , ["Minigame","BarLeftColor","0xF1F1F1","str"]
                  , ["Minigame","BarRightColor","0xF1F1F1","str"]
                  , ["Minigame","BarColorTolerance","3","num"]
                  , ["Minigame","ArrowColor","0x848587","str"]
                  , ["Minigame","ArrowColorTolerance","3","num"]
                  , ["Minigame","StabilizerLoop","10","num"]
                  , ["Minigame","SideBarRatio","0.8","num"]
                  , ["Minigame","SideBarWaitMultiplier","4.5","num"]
                  , ["Minigame","SpecialRod","Auto","specialrod"]
                  , ["Minigame","RemembranceMode","Living","remembrancemode"]
                  , ["Minigame","NoteColor","0xB2CFFF","str"]
                  , ["Minigame","NoteColorTolerance","15","num"]
                  , ["Minigame","NoteBias","100","num"]
                  , ["Minigame","NoteRegionHeight","1000","num"]
                  , ["Minigame","NoteHandoff","50","num"]
                  , ["Minigame","LullRadiusPct","16","num"]
                  , ["Minigame","LullPivotUp","26","num"]
                  , ["Minigame","LullLightLum","90","num"]
                  , ["Minigame","LullArmDelta","45","num"]
                  , ["Minigame","LullTrigPct","10","num"]
                  , ["Minigame","LullClearMs","100","num"]
                  , ["Minigame","LullMinDeg","4","num"]
                  , ["Minigame","ReelMinHold","200","num"]
                  , ["Minigame","ReelMinRelease","200","num"]
                  , ["Minigame","ManiaLead","45","num"] )
ProfileFields.Push( ["Tuning","StableRightMultiplier","2.1","num"]
                  , ["Tuning","StableRightDivision","1.4","num"]
                  , ["Tuning","StableLeftMultiplier","1.1","num"]
                  , ["Tuning","StableLeftDivision","1.0","num"]
                  , ["Tuning","UnstableRightMultiplier","2.4","num"]
                  , ["Tuning","UnstableRightDivision","1.5","num"]
                  , ["Tuning","UnstableLeftMultiplier","1.3","num"]
                  , ["Tuning","UnstableLeftDivision","1.1","num"]
                  , ["Tuning","RightAnkleBreakMultiplier","1","num"]
                  , ["Tuning","LeftAnkleBreakMultiplier","0.9","num"]
                  , ["Tuning","Kp","0.5","num"]
                  , ["Tuning","Kd","0.3","num"]
                  , ["Tuning","VelocitySmoothing","0.2","num"]
                  , ["Tuning","StoppingDistanceMultiplier","3.0","num"] )
ProfileFields.Push( ["Keeper","KeeperAuto","false","bool"]
                  , ["Keeper","KeeperEveryCatches","20","num"]
                  , ["Keeper","KeeperRecharges","1","num"]
                  , ["Keeper","KeeperRelicKey","","str"]
                  , ["Keeper","KeeperInvKey","g","str"]
                  , ["Keeper","KeeperEnchantX","0","num"]
                  , ["Keeper","KeeperEnchantY","0","num"]
                  , ["Keeper","KeeperConfirmX","0","num"]
                  , ["Keeper","KeeperConfirmY","0","num"]
                  , ["Keeper","KeeperBetweenDelay","2000","num"]
                  , ["Keeper","KeeperStepDelay","100","num"]
                  , ["Keeper","KeeperOpenDelay","100","num"] )
ProfileFields.Push( ["Aquarium","AquariumAuto","false","bool"]
                  , ["Aquarium","AquariumEveryMin","63","num"]
                  , ["Aquarium","AquariumFoodCount","12","num"]
                  , ["Aquarium","AquariumMaxBuys","8","num"]
                  , ["Aquarium","AquariumStepDelay","320","num"]
                  , ["Aquarium","AquariumOpenDelay","1500","num"]
                  , ["Aquarium","AquariumScrollSteps","14","num"] )
ProfileFields.Push( ["Totem","TotemAuto","false","bool"]
                  , ["Totem","TotemPollSec","20","num"]
                  , ["Totem","TotemActDelay","2500","num"]
                  , ["Totem","TotemKeySundial","","str"]
                  , ["Totem","TotemKeyClearcast","","str"]
                  , ["Totem","TotemKeyTempest","","str"]
                  , ["Totem","TotemKeyWindset","","str"]
                  , ["Totem","TotemKeySmokescreen","","str"]
                  , ["Totem","TotemKeyEclipse","","str"]
                  , ["Totem","TotemKeyAurora","","str"]
                  , ["Totem","TotemKeyStarfall","","str"]
                  , ["Totem","TotemKeyShiny","","str"]
                  , ["Totem","TotemKeySparkling","","str"]
                  , ["Totem","TotemKeyMutation","","str"]
                  , ["Totem","TotemSel1","Aurora","str"]
                  , ["Totem","TotemSel2","None","str"] )
ProfileFields.Push( ["Spear","FishingMethod","Rod","method"]
                  , ["Spear","SpearSlotKey","","str"]
                  , ["Spear","SpearCPS","20","num"]
                  , ["Spear","SpearHoldMs","8","num"]
                  , ["Spear","SpearPrime","false","bool"]
                  , ["Spear","SpearIdleDelay","250","num"]
                  , ["Spear","SpearBarColor","0xF1F1F1","str"]
                  , ["Spear","SpearBarTolerance","8","num"]
                  , ["Spear","SpearAreaTopPct","83","num"]
                  , ["Spear","SpearAreaBottomPct","89","num"]
                  , ["Spear","SpearAreaLeftPct","28","num"]
                  , ["Spear","SpearAreaRightPct","72","num"]
                  , ["Spear","SpearEndGrace","1200","num"]
                  , ["Spear","SpearCooldown","800","num"]
                  , ["Spear","HarpoonSlotKey","","str"]
                  , ["Spear","HarpoonFireMode","Red dot","firemode"]
                  , ["Spear","HarpoonDotColor","","str"]
                  , ["Spear","HarpoonDotTolerance","40","num"]
                  , ["Spear","HarpoonDotRadius","4","num"]
                  , ["Spear","HarpoonTimedEvery","4000","num"]
                  , ["Spear","HarpoonReload","3000","num"]
                  , ["Spear","HarpoonHitWait","2000","num"]
                  , ["Spear","HarpoonPullColor","0x252120","str"]
                  , ["Spear","HarpoonPullTolerance","14","num"]
                  , ["Spear","HarpoonPullCooldown","150","num"]
                  , ["Spear","HarpoonPullLead","0","num"]
                  , ["Spear","HarpoonPullEnd","2500","num"] )

gosub, EnsureConfigFiles
gosub, LoadSettingsFile
gosub, LoadActiveProfile
gosub, FirstRunGate

MacroRunning := false
MacroPaused := false
NoteHoldAt := 0
NoteNeeded := false
NoteFresh := true
NoteBlitAt := 0
NoteRefreshMs := 55
NoteMissAt := 0
NoteMissN := 0
TargetIsNote := false
NoteAcc := 0
CastHolding := false
MgInPlay := false
MacroPreview := false
RunKeysArmed := false
BarLostAt := 0
BarWOutFirst := 0
BarWCal := 0
SectionBuilt := {}
ControlModeDdl := 0
NoteIndep := false
NoteOriginX := 0
NoteOriginY := 0
MgScore := 0
MgConf := 0
MgSawBar := false
MgSawFish := false
MgSawArrow := false
MgLastSig := -1
MgStaticN := 0
MgStaticAt := 0
BarSizeBadN := 0
BarSizePend := 0
BarSizePendN := 0
HudBuilt := false
HudGpOk := false
HudGdipToken := 0
hHudDC := 0
hHudBM := 0
hHudOldBM := 0
pHudBits := 0
pHudGfx := 0
pHudBmp := 0
HudSurfW := 0
HudSurfH := 0
HudH := 34
HudNoteX := -1
HudNote2X := -1
HudDirty := true
HudLastKey := ""
HudPrevT := 0
BarWTrust := 0
HudWRing := []
HudWMed := 0
; ==============================================================================================
TargetSection := ""
MgBlocks := {}
MgVisible := {}
MgAllCtrls := []
AllManaged := []
VisibleCtrls := []
CtrlBaseX := {}
CtrlBaseY := {}
CtrlW := {}
CtrlH := {}
CtrlRgnR := {}
CtrlClip := {}
SbTrack := 0
SbThumb := 0
SbTrackH := 0
SbThumbH := 0
SbShown := -1
ContentTopEdge := 120
SecTopEdge := 120
DpiF := (A_ScreenDPI > 0) ? (A_ScreenDPI / 96) : 1
SecScroll := {}
SecMaxScroll := 0
DetTesting := false
CardRects := []
hRunStatus := 0
ColorListCache := {}
ColorListCacheN := 0

CMTargetKeys := ["FishColor","BarLeftColor","BarRightColor","ArrowColor","NoteColor","PerfectGreenColor","PerfectWhiteColor"]
CMTargetLabel := {FishColor: "Fish line", BarLeftColor: "Bar - left end", BarRightColor: "Bar - right end"
	, ArrowColor: "Bar arrow", NoteColor: "Falling note", PerfectGreenColor: "Cast bar - green", PerfectWhiteColor: "Cast bar - white"}
CMTargetSection := {FishColor: "Minigame", BarLeftColor: "Minigame", BarRightColor: "Minigame"
	, ArrowColor: "Minigame", NoteColor: "Minigame", PerfectGreenColor: "Cast", PerfectWhiteColor: "Cast"}
CMTargetHint := {FishColor: "The thin marker that slides along the bar —`nthe fish you are chasing."
	, BarLeftColor: "The LEFT end of the reeling bar.`nAdd every shade it takes if the bar`nchanges color as it fills."
	, BarRightColor: "The RIGHT end of the reeling bar.`nAdd every shade it takes if the bar`nchanges color as it fills."
	, ArrowColor: "The small arrow drawn inside the`nreeling bar."
	, NoteColor: "A falling note.`nPinions Aria only."
	, PerfectGreenColor: "The green perfect-cast marker on`nthe cast power bar."
	, PerfectWhiteColor: "The white fill of the cast power bar."}
CMShortLabel := {FishColor: "Fish line", BarLeftColor: "Bar left", BarRightColor: "Bar right"
	, ArrowColor: "Arrow", NoteColor: "Note", PerfectGreenColor: "Cast green", PerfectWhiteColor: "Cast white"}
for SpCk, SpCv in {SpearBarColor: ["Spear minigame", "Spear bar", "A colour only shown while the spear`nminigame is up."]
	, HarpoonDotColor: ["Harpoon red dot", "Red dot", "The crosshair dot while it is red`n(aimed at a fish in range)."]
	, HarpoonPullColor: ["PULL button", "PULL", "The background of a PULL button`nin the harpoon minigame."]}
	{
	CMTargetLabel[SpCk] := SpCv[1]
	CMShortLabel[SpCk] := SpCv[2]
	CMTargetHint[SpCk] := SpCv[3]
	CMTargetSection[SpCk] := "Spear"
	}
CMSel := "FishColor"
CMRowMax := 9
MiniTab := "Setup"
MiniTop := 162
MiniTabSetupH := 0
MiniTabColorsH := 0
FreezeActive := false
FreezeTarget := ""
FreezeMode := "add"
FreezePicked := ""

HudZoneShown := false
NoteNextX := -1
NoteNextY := -1
NoteLockY := -1
BarLiveL := -1
BarLiveR := -1
BarLiveMiss := 0
BarWLive := -1
BarLiveOnlyAt := 0
BarWidthTrusted := true
BarWOutN := 0
CastBarL := -1
CastBarW := 0
CastFishX := -1
CastScanned := false
CastBlindN := 0
CastPrevL := -1
CastPrevW := -1
CastPrevF := -1
CastSameN := 0
CastSameT := 0
CastStatic := false
RemWhiteX := -1
RemBlackX := -1
RemTargetX := -1
CtrAcc := 0
CtrBias := 0
RemScanned := false
RemFound := false
RemBarScanned := false
RemBarFound := false
RemBarL := -1
RemBarW := 0
RemBarRing := []
MiguFishX := -1
MiguLastX := -1
MiguScanned := false
MiguFound := false
MiguBarScanned := false
MiguBarFound := false
MiguBarL := -1
MiguBarW := 0
TryScanned := false
TryFound := false
TryFishX := -1
TryBarL := -1
TryBarW := 0
if (RemembranceMode = "")
	RemembranceMode := "Living"
CastFound := false
NoteHoldX := -1
LullFrames := 0
LullCalN := 0
LullR := 0
LullSecN := 0
LullCalLt := []
LullCalDk := []
LullCalLs := []
LullBg := []
LullSecA := []
LullSecB := []
LullArmA := []
LullClrT := []
LullActive := false
LullSeen := false
LullGoneN := 0
LullClicks := 0
LullHitSec := 0
NoteAllX := []
NoteAllY := []
NoteAllN := 0
TotemTpl := []
TotemTime := ""
TotemWeather := ""
AqNextTick := 0
KbCatches := 0
KbBusy := false
KbStatus := "idle"
KbLastResult := ""
AqBusy := false
AqHoverOk := false
AqStatus := "idle"
AqLastResult := ""
AqBtnN := 0
AqBtnCX := []
AqBtnCY := []
AqBtnKind := []
AqBuys := 0
AqUses := 0
AqCardPitch := 0
TotemEvents := ""
TotemDbg := ""
TotemLastCheck := 0
TotemWantTime := ""
WhStartTick := 0
WhCatches := 0
WhLastCatchTick := 0
WhLastSummary := 0
WhStalled := false
PausedMs := 0
AutoRefocus := true
LastAutoStop := 0
PCLastGoodY := -1
HotkeysArmed := false
CastFailCount := 0
DarkHoldN := 0
DarkFlashing := false
ManiaPrevY := [-1,-1,-1,-1]
ManiaHitY := -1
ManiaPrevT := [0,0,0,0]
ManiaSpeed := [0,0,0,0]
ManiaFired := [false,false,false,false]
ManiaSeen := false
BelDown := [false,false]
BelA := [0,0]
BelB := [0,0]
BelF := [-1,-1]
BelOK := [false,false]
DutyAvg := 0.5
DarkAcc := 0
hSpMemDC := 0
hSpScreenDC := 0
hSpBM := 0
pSpBits := 0
SpCapW := 0
SpCapH := 0
SpStride := 0
SpTesting := false
FocusWaiting := false
TypingMode := false
settimer, HotkeyWatch, 500

GroupAdd, BfRoblox, ahk_exe RobloxPlayerBeta.exe
GroupAdd, BfRoblox, Roblox ahk_exe Windows10Universal.exe
BfHotkey(StartStopKey, "HotkeyToggle", "Off")
BfHotkey(ReloadKey, "HotkeyReload", "Off")
BfHotkey(ExitKey, "HotkeyExit", "Off")
ForceReEquip := false
RodEquippedOnce := false
Hotkey, $F9, FreezePickHotkey, On
SwitchPending := ""
IniRead, SwitchRodKey, %SettingsFile%, Hotkeys, SwitchRod, F5
IniRead, SwitchSpearKey, %SettingsFile%, Hotkeys, SwitchSpear, F6
IniRead, SwitchHarpoonKey, %SettingsFile%, Hotkeys, SwitchHarpoon, F7
IniRead, PanelToggleKey, %SettingsFile%, Hotkeys, PanelToggle, F8
IniRead, ReportKey, %SettingsFile%, Hotkeys, ProblemReport, F12
Hotkey, IfWinActive, ahk_group BfRoblox
; "/" opens the Roblox chat; Enter or Esc closes it. While it is open the macro pauses and
; its keys type normally. The tilde lets these keys reach Roblox as usual.
Hotkey, ~/, ChatOpened, On UseErrorLevel
Hotkey, ~Enter, ChatClosed, On UseErrorLevel
Hotkey, ~NumpadEnter, ChatClosed, On UseErrorLevel
Hotkey, ~Esc, ChatClosed, On UseErrorLevel
for SwI, SwD in [[SwitchRodKey, "SwitchToRod"], [SwitchSpearKey, "SwitchToSpear"], [SwitchHarpoonKey, "SwitchToHarpoon"], [PanelToggleKey, "PanelToggle"], [ReportKey, "BfMakeReport"]]
	{
	if (SwD[1] != "" and SwD[1] != "ERROR")
		Hotkey, % "$" . SwD[1], % SwD[2], On UseErrorLevel
	}
Hotkey, IfWinActive

Menu, Tray, Tip, BlueFisch
Menu, Tray, Add, Show BlueFisch, ShowGuiFromTray
Menu, Tray, Default, Show BlueFisch
Menu, Tray, Add, Open settings folder, OpenDataDir
Menu, Tray, Add, Save problem report, BfMakeReport
Menu, Tray, Add, Setup wizard, WizOpen
Menu, Tray, Add, Update BlueFisch, BfUpdNow
Menu, Tray, Add, Catch alerts, AlOpen
Menu, Tray, Add, Reset learned tuning, BfTuneReset
Menu, Tray, Add, Use community tuning for this rod, BfCommUseNow
Menu, Tray, Add, Auto appraise..., ApStart
Menu, Tray, Add, Watch and learn (you play the fights), BfWatchToggle
Menu, Tray, Add, Test background mode, BgTest
Menu, Tray, Add, Test two Roblox windows, TwTest
Menu, Tray, Click, 1

gosub, BuildGui
; Two Accounts was the mode last time
IniRead, DuoWasMode, %SettingsFile%, GUI, TwoAccounts, 0
if (DuoWasMode = 1)
	{
	BfMode := "duo"
	BfModeLabel()
	}

BfRuntimeStart()
if (BfCrashPrev != "")
	{
	BfLog("The last run did not close normally")
	BfTelCrash("unclean exit", "The last run did not close normally", "", "", BfCrashPrev)
	BfCrashPrev := ""
	}
OnExit("BfOnExit")
OnError("BfOnError")
SetTimer, BfLogFlush, 30000
SetTimer, BfUpdCheck, 1200000
SetTimer, BfUpdFirst, -60000
BfLog("BlueFisch started" . (A_Args.Length() ? " (" . A_Args[1] . ")" : ""))
if (A_Args[1] = "/resume")
	SetTimer, BfAutoResume, -5000
BfGfxForget()
IniRead, WizDone, %SettingsFile%, Meta, WizardDone, 0
if (ReadThisAccepted and WizDone != 1 and A_Args[1] != "/resume")
	SetTimer, WizOpen, -1500

return

;====================================================================================================;
;
;   STATUS PANEL
;   Every status line goes through Tip(slot, text). Slots are the old tooltip numbers
;   (7 = task, 8 = action, 4-6 = key hints ...). They are drawn, together with the fishing
;   method, catch stats and a last-hour chart, on an animated GDI+ panel over the Roblox window.
;   The panel is click-through and hides itself while a scan that could see it is running.
;   "Old-style tooltips" in the General tab switches back to plain Windows tooltips.
;   Slots 3 and 20 are hover tips in the settings window and always stay tooltips.
;
;====================================================================================================;

Tip(n, txt := "") {
	global TipLines, TipClassic, PnlTimerOn, TooltipX, PnlSeenT, BfWatchT
	static lastTxt := {}
	global Tooltip1, Tooltip2, Tooltip3, Tooltip4, Tooltip5, Tooltip6, Tooltip7, Tooltip8, Tooltip9, Tooltip10
	global Tooltip11, Tooltip12, Tooltip13, Tooltip14, Tooltip15, Tooltip16, Tooltip17, Tooltip18, Tooltip19, Tooltip20
	; every status change goes into the problem log; a new task counts as progress for the watchdog
	if (txt != "" and n != 1 and n != 3 and n != 20 and (n != 2 or InStr(txt, "Paused")) and lastTxt[n] != txt)
		{
		BfLog("[" . n . "] " . txt, n)
		if (n = 7)
			BfWatchT := A_TickCount
		}
	lastTxt[n] := txt
	if (n = 3 or n = 20 or TipClassic)
		{
		if (txt = "")
			ToolTip, , , , %n%
		else
			{
			ty := Tooltip%n%
			ToolTip, %txt%, %TooltipX%, %ty%, %n%
			}
		return
		}
	if (!IsObject(TipLines))
		TipLines := {}
	if (!IsObject(PnlSeenT))
		PnlSeenT := {}
	if (txt = "")
		{
		if (!TipLines.HasKey(n))
			return
		TipLines.Delete(n)
		}
	else
		{
		if (TipLines.HasKey(n) and TipLines[n] == txt)
			return
		; only the task line fades in; other lines change too often for that to read well
		if (n = 7)
			PnlSeenT[n] := A_TickCount
		TipLines[n] := txt
		}
	PnlWake()
}

PnlWake() {
	global PnlTimerOn
	if (!PnlTimerOn)
		{
		PnlTimerOn := true
		SetTimer, PnlTick, 60
		}
}

TipSwitchStyle() {
	global TipClassic, TipLines
	if (TipClassic)
		{
		TipLines := {}
		PnlHide()
		}
	else
		{
		Loop, 20
			{
			if (A_Index != 3 and A_Index != 20)
				ToolTip, , , , %A_Index%
			}
		}
	PnlWake()
}

PnlNoteCatch() {
	global PnlCatchT
	if (!IsObject(PnlCatchT))
		PnlCatchT := []
	PnlCatchT.Push(A_TickCount)
	while (PnlCatchT.MaxIndex() > 400)
		PnlCatchT.RemoveAt(1)
}

;----------------------------------------------------------------------------------------------------

PnlTick:
PnlWant := (!TipClassic and !PnlHidden and RobloxHwnd and !FreezeActive and !DetTesting and McMode = ""
	and !(CastHolding and CastMode = "Perfect") and !AqBusy and !KbBusy
	and WinActive("ahk_id " . RobloxHwnd)
	and (MacroRunning or (IsObject(TipLines) and TipLines.Count() > 0)))
if (!PnlWant)
	{
	PnlHide()
	if (TipClassic or !RobloxHwnd or !WinExist("ahk_id " . RobloxHwnd))
		{
		SetTimer, PnlTick, Off
		PnlTimerOn := false
		}
	else
		SetTimer, PnlTick, 250
	return
	}
; during a rod minigame the panel keeps its last frame, so no drawing competes with the steering
if (MgInPlay and MgFightMode and PnlShown)
	{
	SetTimer, PnlTick, 250
	return
	}
PnlBusy := PnlRender()
if (MgInPlay and MgFightMode)
	SetTimer, PnlTick, 250
else
	SetTimer, PnlTick, % ((PnlBusy = 2) ? 15 : ((PnlBusy = 1) ? 40 : (MacroRunning ? 66 : 150)))
return

PnlMix(c1, c2, f) {
	f := (f < 0) ? 0 : ((f > 1) ? 1 : f)
	out := 0
	Loop, 4
		{
		sh := (A_Index - 1) * 8
		a := (c1 >> sh) & 0xFF
		b := (c2 >> sh) & 0xFF
		out |= (Round(a + (b - a) * f) & 0xFF) << sh
		}
	return out
}

; draw the next frame right away (used when the method changes so the slide starts at once)
PnlKick() {
	global PnlTimerOn
	PnlTimerOn := true
	SetTimer, PnlTick, 10
}

PnlHide() {
	global hPnlGui, PnlShown, PnlRX1, PnlRY1, PnlRX2, PnlRY2
	if (PnlShown)
		{
		DllCall("ShowWindow", "Ptr", hPnlGui, "Int", 0)
		PnlShown := false
		}
	PnlRX1 := -1
	PnlRY1 := -1
	PnlRX2 := -1
	PnlRY2 := -1
}

; The panel's rectangle in client coordinates, so full-screen colour searches can skip it.
PnlCovers(x, y) {
	global PnlShown, PnlRX1, PnlRY1, PnlRX2, PnlRY2
	return (PnlShown and x >= PnlRX1 and x <= PnlRX2 and y >= PnlRY1 and y <= PnlRY2)
}

PnlEnsure() {
	global PnlOk, hPnlGui, hPnlDC, hPnlBM, pPnlBits, pPnlBmp, pPnlGfx, PnlS, PnlW, PnlMaxH, DpiF
	if (PnlOk)
		return true
	if (!HudGdipStart())
		return false
	PnlS := (DpiF > 1) ? DpiF : 1
	PnlW := Round(344 * PnlS)
	PnlMaxH := Round(480 * PnlS)
	Gui, Pnl:New, +AlwaysOnTop -Caption +ToolWindow +E0x80020 +HwndhPnlGui
	Gui, Pnl:Show, NoActivate Hide, BlueFischPanel
	Gui, 1:Default
	hdcS := DllCall("GetDC", "Ptr", 0, "Ptr")
	hPnlDC := DllCall("CreateCompatibleDC", "Ptr", hdcS, "Ptr")
	DllCall("ReleaseDC", "Ptr", 0, "Ptr", hdcS)
	VarSetCapacity(bi, 40, 0)
	NumPut(40, bi, 0, "UInt")
	NumPut(PnlW, bi, 4, "Int")
	NumPut(-PnlMaxH, bi, 8, "Int")
	NumPut(1, bi, 12, "UShort")
	NumPut(32, bi, 14, "UShort")
	hPnlBM := DllCall("CreateDIBSection", "Ptr", hPnlDC, "Ptr", &bi, "UInt", 0, "Ptr*", pPnlBits, "Ptr", 0, "UInt", 0, "Ptr")
	if (!hPnlBM)
		return false
	DllCall("SelectObject", "Ptr", hPnlDC, "Ptr", hPnlBM, "Ptr")
	if (DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", PnlW, "Int", PnlMaxH, "Int", PnlW * 4
		, "Int", 0xE200B, "Ptr", pPnlBits, "Ptr*", pbm) != 0)
		return false
	pPnlBmp := pbm
	if (DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", pPnlBmp, "Ptr*", pg) != 0)
		return false
	pPnlGfx := pg
	DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", pPnlGfx, "Int", 4)
	DllCall("gdiplus\GdipSetPixelOffsetMode", "Ptr", pPnlGfx, "Int", 2)
	DllCall("gdiplus\GdipSetTextRenderingHint", "Ptr", pPnlGfx, "Int", 4)
	PnlOk := true
	return true
}

PnlRender() {
	global PnlOk, hPnlGui, hPnlDC, pPnlGfx, PnlS, PnlW, PnlMaxH, PnlShown
	global PnlRX1, PnlRY1, PnlRX2, PnlRY2, PnlCurH, PnlChipX, PnlSeenT, PnlCatchT
	global PnlChipFrom, PnlChipTo, PnlChipQ0, PnlChipP, QpcFreq
	global TipLines, MacroRunning, MacroPaused, MgInPlay, MgFightMode, FishingMethod, SwitchPending
	global WhCatches, WhStartTick, RobloxHwnd, WindowHeight, PnlPos, PnlAlpha
	global SwitchRodKey, SwitchSpearKey, SwitchHarpoonKey, PnlTh, PnlToast, BfCatchCards, BfVerText, BfUpdateReady
	global BfRodTxt, BfRodWarn
	if (!PnlEnsure())
		return false
	g := pPnlGfx
	s := PnlS
	t := A_TickCount
	W := PnlW
	fast := false
	slow := false
	; only freeze once the bar is actually being steered, not while waiting for it to appear
	calm := (MgInPlay and MgFightMode)
	pad := 14 * s

	DllCall("gdiplus\GdipSetCompositingMode", "Ptr", g, "Int", 1)
	DllCall("gdiplus\GdipGraphicsClear", "Ptr", g, "UInt", 0)
	DllCall("gdiplus\GdipSetCompositingMode", "Ptr", g, "Int", 0)

	; ---- work out the content height first so the card can grow / shrink smoothly ----------------
	lines := []
	for k, v in TipLines
		{
		; slot 2 is the runtime line; it is only shown when it says why the macro is paused
		if (k = 1 or (k = 2 and !MacroPaused) or k = 4 or k = 5 or k = 6 or k = 7 or k = 13)
			continue
		lines.Push(RegExReplace(v, "^Action: ", ""))
		}
	task := TipLines.HasKey(7) ? RegExReplace(TipLines[7], "^Current Task: ", "") : (MacroRunning ? "Working" : "Ready")
	hint := ""
	for i, k in [4, 5, 6]
		if (TipLines.HasKey(k))
			hint .= (hint = "" ? "" : "   ·   ") . RegExReplace(TipLines[k], "^Press ", "")
	bodyTop := 190 * s
	wantH := bodyTop + (26 * s) + (lines.MaxIndex() ? lines.MaxIndex() : 0) * 19 * s
	if (SwitchPending != "")
		wantH += 22 * s
	showRod := (FishingMethod = "Rod" and BfRodTxt != "")
	if (showRod)
		wantH += 18 * s
	nCards := IsObject(BfCatchCards) ? BfCatchCards.MaxIndex() : 0
	nCards := nCards ? nCards : 0
	if (nCards)
		wantH += 22 * s + nCards * 21 * s
	wantH += 30 * s
	if (wantH > PnlMaxH)
		wantH := PnlMaxH
	if (!PnlCurH or calm)
		PnlCurH := wantH
	else if (Abs(wantH - PnlCurH) > 0.6)
		{
		PnlCurH += (wantH - PnlCurH) * 0.3
		fast := true
		}
	else
		PnlCurH := wantH
	H := Round(PnlCurH)

	; ---- card ------------------------------------------------------------------------------------
	PnlFillRR(g, 3 * s, 5 * s, W - 6 * s, H - 6 * s, 18 * s, 0x40000000)
	PnlFillRRGrad(g, 0, 0, W - 2 * s, H - 4 * s, 16 * s, PnlTh.cardTop, PnlTh.cardBot)
	PnlLineRR(g, 0.5 * s, 0.5 * s, W - 3 * s, H - 5 * s, 16 * s, PnlTh.edge, 1.2 * s)
	PnlFillRR(g, 16 * s, 1 * s, W - 34 * s, 2 * s, 1 * s, PnlTh.edge)

	; ---- header ----------------------------------------------------------------------------------
	PnlFish(g, pad, 16 * s, s, PnlTh.accent)
	PnlText(g, "BlueFisch", pad + 30 * s, 10 * s, 160 * s, 26 * s, 17 * s, PnlTh.text, 1)
	if (MacroPaused)
		{
		st := "PAUSED"
		sc := 0xFFF59E0B
		}
	else if (MacroRunning)
		{
		st := "RUNNING"
		sc := 0xFF22C55E
		}
	else
		{
		st := "IDLE"
		sc := PnlTh.muted
		}
	pw := 92 * s
	px := W - pad - pw
	PnlFillRR(g, px, 12 * s, pw, 24 * s, 12 * s, (sc & 0xFFFFFF) | 0x26000000)
	pulse := (MacroRunning and !calm) ? (0.5 + 0.5 * Sin(Mod(t, 1400) / 1400 * 6.2832)) : 1
	if (MacroRunning and !calm)
		{
		slow := true
		PnlCircle(g, px + 14 * s, 24 * s, (4 + 3 * pulse) * s, (sc & 0xFFFFFF) | (Round(70 * (1 - pulse)) << 24))
		}
	PnlCircle(g, px + 14 * s, 24 * s, 4 * s, sc)
	PnlText(g, st, px + 22 * s, 12 * s, pw - 26 * s, 24 * s, 11 * s, sc, 1, 1)

	; ---- method chips (sliding highlight) --------------------------------------------------------
	cy := 48 * s
	ch := 30 * s
	cw := (W - 2 * pad) / 3
	PnlFillRR(g, pad, cy, W - 2 * pad, ch, ch / 2, PnlTh.track)
	mIdx := (FishingMethod = "Spear") ? 1 : ((FishingMethod = "Harpoon") ? 2 : 0)
	tgt := pad + mIdx * cw
	; time-based ease-out (not per frame), so uneven timer ticks don't make it jump
	DllCall("QueryPerformanceCounter", "Int64*", qNow)
	if (PnlChipX = "" or calm)
		{
		PnlChipX := tgt
		PnlChipTo := tgt
		PnlChipP := 1
		}
	else
		{
		if (tgt != PnlChipTo)
			{
			PnlChipFrom := PnlChipX
			PnlChipTo := tgt
			PnlChipQ0 := qNow
			PnlChipP := 0
			}
		if (PnlChipP < 1)
			{
			p := (qNow - PnlChipQ0) / QpcFreq / 0.28
			if (p >= 1)
				p := 1
			e := 1 - (1 - p) ** 3
			PnlChipX := PnlChipFrom + (PnlChipTo - PnlChipFrom) * e
			PnlChipP := p
			fast := true
			}
		}
	; the pill stretches a little mid-slide and settles back
	stretch := (PnlChipP < 1) ? Sin(PnlChipP * 3.14159) * 16 * s : 0
	PnlFillRRGrad(g, PnlChipX + 2 * s - stretch / 2, cy + 2 * s, cw - 4 * s + stretch, ch - 4 * s, (ch - 4 * s) / 2, PnlTh.pillTop, PnlTh.pillBot)
	names := ["Rod", "Spear", "Harpoon"]
	keys := [SwitchRodKey, SwitchSpearKey, SwitchHarpoonKey]
	for i, nm in names
		{
		cx := pad + (i - 1) * cw
		; label colour follows the pill, so it fades across instead of snapping
		ov := 1 - Abs(PnlChipX - cx) / cw
		ov := (ov < 0) ? 0 : ov
		on := (ov > 0.5)
		if (SwitchPending = nm)
			{
			blink := 0.5 + 0.5 * Sin(Mod(t, 900) / 900 * 6.2832)
			PnlLineRR(g, cx + 2 * s, cy + 2 * s, cw - 4 * s, ch - 4 * s, (ch - 4 * s) / 2, 0xF59E0B | (Round(90 + 160 * blink) << 24), 1.6 * s)
			slow := true
			}
		PnlText(g, nm, cx, cy, cw, ch - 1 * s, 13 * s, PnlMix(PnlTh.chipTxt, PnlTh.dark, ov), on, 1)
		PnlText(g, keys[i], cx + cw - 30 * s, cy, 24 * s, ch - 1 * s, 9 * s, PnlMix((PnlTh.muted & 0xFFFFFF) | 0x66000000, (PnlTh.dark & 0xFFFFFF) | 0x99000000, ov), 0, 2)
		}

	; ---- stats -----------------------------------------------------------------------------------
	sy := 88 * s
	sw := (W - 2 * pad) / 3
	ms := WhStartTick ? (t - WhStartTick) : 0
	hrs := ms / 3600000.0
	rate := (hrs > 0.02) ? Round(WhCatches / hrs) : 0
	rt := WhStartTick ? (ms // 3600000) . "h " . Format("{:02}", Mod(ms // 60000, 60)) . "m" : "–"
	vals := [WhCatches + 0, rate, rt]
	labs := ["catches", "per hour", "runtime"]
	for i, v in vals
		{
		sx := pad + (i - 1) * sw
		PnlText(g, v, sx, sy, sw, 26 * s, 20 * s, PnlTh.text, 1, 1)
		PnlText(g, labs[i], sx, sy + 25 * s, sw, 16 * s, 10 * s, PnlTh.muted, 0, 1)
		}

	; ---- last hour, 12 bars of 5 minutes ----------------------------------------------------------
	gy := 134 * s
	gh := 30 * s
	bins := []
	Loop, 12
		bins.Push(0)
	if (IsObject(PnlCatchT))
		{
		while (PnlCatchT.MaxIndex() and t - PnlCatchT[1] > 3600000)
			PnlCatchT.RemoveAt(1)
		for i, ct in PnlCatchT
			{
			b := 12 - ((t - ct) // 300000)
			if (b >= 1 and b <= 12)
				bins[b] := bins[b] + 1
			}
		}
	mx := 1
	for i, v in bins
		if (v > mx)
			mx := v
	bw := (W - 2 * pad) / 12
	for i, v in bins
		{
		bx := pad + (i - 1) * bw
		PnlFillRR(g, bx + 2 * s, gy, bw - 4 * s, gh, 3 * s, (PnlTh.track & 0xFFFFFF) | 0x14000000)
		if (v > 0)
			{
			bh := (gh - 2 * s) * v / mx
			if (bh < 3 * s)
				bh := 3 * s
			PnlFillRR(g, bx + 2 * s, gy + gh - bh, bw - 4 * s, bh, 3 * s, (i = 12) ? PnlTh.barNow : PnlTh.barDim)
			}
		}
	PnlText(g, "last hour", W - pad - 80 * s, gy + gh + 1 * s, 80 * s, 14 * s, 9 * s, (PnlTh.muted & 0xFFFFFF) | 0x80000000, 0, 2)
	bestH := BfBestHour()
	if (bestH > 0)
		PnlText(g, "best hour  " . bestH, pad, gy + gh + 1 * s, 120 * s, 14 * s, 9 * s, (PnlTh.muted & 0xFFFFFF) | 0xB3000000, 0, 0)

	; ---- what it is doing --------------------------------------------------------------------------
	PnlFillRR(g, pad, 184 * s, W - 2 * pad, 1 * s, 0.5 * s, PnlTh.divider)
	ty := bodyTop
	; the rod read from the hotbar and the mode it is played in (amber when something is off)
	if (showRod)
		{
		rc := BfRodWarn ? 0xFFF59E0B : ((PnlTh.accent & 0xFFFFFF) | 0xE6000000)
		PnlFillRR(g, pad, ty + 5 * s, 6 * s, 6 * s, 3 * s, rc)
		PnlText(g, BfRodTxt, pad + 12 * s, ty, W - 2 * pad - 12 * s, 16 * s, 10 * s, rc, 1, 0)
		ty += 18 * s
		}
	fa := 255
	if (PnlSeenT.HasKey(7) and !calm)
		{
		age := t - PnlSeenT[7]
		if (age < 260)
			{
			fa := 60 + Round(195 * age / 260)
			fast := true
			}
		}
	PnlText(g, "▸  " . task, pad, ty, W - 2 * pad, 22 * s, 14 * s, (fa << 24) | (PnlTh.text & 0xFFFFFF), 1)
	ty += 26 * s
	for i, ln in lines
		{
		PnlText(g, ln, pad + 14 * s, ty, W - 2 * pad - 14 * s, 18 * s, 12 * s, PnlTh.sub)
		ty += 19 * s
		}
	if (SwitchPending != "")
		{
		PnlText(g, "Switching to " . SwitchPending . " at the next safe moment…", pad, ty, W - 2 * pad, 18 * s, 12 * s, 0xFFF59E0B, 1)
		ty += 22 * s
		}
	if (nCards)
		{
		ty += 4 * s
		PnlText(g, "RECENT", pad, ty, 120 * s, 14 * s, 9 * s, (PnlTh.muted & 0xFFFFFF) | 0xB3000000, 1, 0)
		ty += 18 * s
		for i, cd in BfCatchCards
			{
			age := t - cd.t
			ca := 255
			dx := 0
			if (i = 1 and age < 420 and !calm)
				{
				e := 1 - (1 - age / 420) ** 3
				ca := Round(255 * e)
				dx := (1 - e) * 40 * s
				fast := true
				}
			col := cd.col ? cd.col : PnlTh.sub
			PnlFillRR(g, pad + dx, ty, W - 2 * pad, 19 * s, 6 * s, ((ca * 0x10 // 255) << 24) | (col & 0xFFFFFF))
			PnlFillRR(g, pad + dx, ty + 3 * s, 3 * s, 13 * s, 1.5 * s, (ca << 24) | (col & 0xFFFFFF))
			PnlText(g, cd.clock, pad + 10 * s + dx, ty, 44 * s, 19 * s, 10 * s, (ca << 24) | (PnlTh.muted & 0xFFFFFF), 0, 0)
			if (IsObject(cd.segs))
				{
				; rarity, mutation and name each in their own colour
				sx := pad + 52 * s + dx, sEnd := W - pad - 6 * s
				for k, sg in cd.segs
					{
					if (sx >= sEnd - 8 * s)
						break
					sx += PnlText(g, sg.t, sx, ty, sEnd - sx, 19 * s, 11 * s, (ca << 24) | (sg.c & 0xFFFFFF), sg.b, 0, true) + 3.5 * s
					}
				}
			else
				PnlText(g, cd.text, pad + 52 * s + dx, ty, W - 2 * pad - 58 * s, 19 * s, 11 * s, (ca << 24) | (col & 0xFFFFFF), (cd.col != 0), 0)
			ty += 21 * s
			}
		}
	if (hint = "")
		hint := "switch  " . SwitchRodKey . " / " . SwitchSpearKey . " / " . SwitchHarpoonKey
	PnlText(g, hint, pad, H - 28 * s, W - 2 * pad - 110 * s, 16 * s, 10 * s, (PnlTh.muted & 0xFFFFFF) | 0xB3000000, 0, 0)
	; which build is running (GitHub version and commit), amber when a newer one is waiting
	PnlText(g, BfUpdateReady ? "update ready" : BfVerText, W - pad - 108 * s, H - 28 * s, 108 * s, 16 * s, 9 * s
		, BfUpdateReady ? 0xFFF59E0B : ((PnlTh.muted & 0xFFFFFF) | 0x99000000), BfUpdateReady, 2)

	; ---- toast: slides down over the top of the card, then back up --------------------------------
	if (IsObject(PnlToast) and (t - PnlToast.t0) < PnlToast.dur)
		{
		age := t - PnlToast.t0
		inE := (age < 260) ? 1 - (1 - age / 260) ** 3 : 1
		outE := (PnlToast.dur - age < 300) ? (PnlToast.dur - age) / 300 : 1
		vis := (inE < outE) ? inE : outE
		tc := (PnlToast.kind = "ok") ? 0xFF22C55E : ((PnlToast.kind = "warn") ? 0xFFF59E0B : PnlTh.accent)
		toY := -34 * s + vis * 42 * s
		ta := Round(255 * vis)
		PnlFillRR(g, pad - 4 * s, toY, W - 2 * pad + 8 * s, 30 * s, 10 * s, (Round(0xF2 * vis) << 24) | (PnlTh.toastBg & 0xFFFFFF))
		PnlLineRR(g, pad - 4 * s, toY, W - 2 * pad + 8 * s, 30 * s, 10 * s, (ta << 24) | (tc & 0xFFFFFF), 1.4 * s)
		PnlCircle(g, pad + 10 * s, toY + 15 * s, 4 * s, (ta << 24) | (tc & 0xFFFFFF))
		PnlText(g, PnlToast.text, pad + 20 * s, toY, W - 2 * pad - 24 * s, 30 * s, 11.5 * s, (ta << 24) | (PnlTh.text & 0xFFFFFF), 1, 0)
		fast := true
		}

	; ---- put it on screen, top-left of the Roblox window -------------------------------------------
	RobloxClientRect(RobloxHwnd, rx, ry, rw, rh)
	ox := Round(16 * s)
	oy := Round(64 * s)
	if (PnlPos = "Top right")
		ox := rw - W - Round(16 * s)
	else if (PnlPos = "Bottom left")
		oy := rh - H - Round(110 * s)
	if (rh > 0 and oy + H > rh - 8)
		oy := rh - 8 - H
	if (oy < 0)
		oy := 0
	DllCall("gdiplus\GdipFlush", "Ptr", g, "Int", 0)
	VarSetCapacity(sz, 8, 0)
	NumPut(W, sz, 0, "Int")
	NumPut(H, sz, 4, "Int")
	VarSetCapacity(dst, 8, 0)
	NumPut(rx + ox, dst, 0, "Int")
	NumPut(ry + oy, dst, 4, "Int")
	VarSetCapacity(src, 8, 0)
	VarSetCapacity(bf, 4, 0)
	NumPut(0, bf, 0, "UChar")
	NumPut(0, bf, 1, "UChar")
	NumPut(Round(255 * PnlAlpha / 100), bf, 2, "UChar")
	NumPut(1, bf, 3, "UChar")
	DllCall("UpdateLayeredWindow", "Ptr", hPnlGui, "Ptr", 0, "Ptr", &dst, "Ptr", &sz
		, "Ptr", hPnlDC, "Ptr", &src, "UInt", 0, "Ptr", &bf, "UInt", 2)
	if (!PnlShown)
		{
		DllCall("ShowWindow", "Ptr", hPnlGui, "Int", 4)
		PnlShown := true
		}
	PnlRX1 := ox
	PnlRY1 := oy
	PnlRX2 := ox + W
	PnlRY2 := oy + H
	; 2 = something is moving (draw at ~60 fps), 1 = only the pulsing dot, 0 = still
	return fast ? 2 : (slow ? 1 : 0)
}

;---- GDI+ drawing helpers --------------------------------------------------------------------------

PnlPath(x, y, w, h, r) {
	if (r * 2 > h)
		r := h / 2
	if (r * 2 > w)
		r := w / 2
	if (r < 0.5)
		r := 0.5
	d := r * 2
	DllCall("gdiplus\GdipCreatePath", "Int", 0, "Ptr*", pth)
	DllCall("gdiplus\GdipAddPathArc", "Ptr", pth, "Float", x, "Float", y, "Float", d, "Float", d, "Float", 180, "Float", 90)
	DllCall("gdiplus\GdipAddPathArc", "Ptr", pth, "Float", x + w - d, "Float", y, "Float", d, "Float", d, "Float", 270, "Float", 90)
	DllCall("gdiplus\GdipAddPathArc", "Ptr", pth, "Float", x + w - d, "Float", y + h - d, "Float", d, "Float", d, "Float", 0, "Float", 90)
	DllCall("gdiplus\GdipAddPathArc", "Ptr", pth, "Float", x, "Float", y + h - d, "Float", d, "Float", d, "Float", 90, "Float", 90)
	DllCall("gdiplus\GdipClosePathFigure", "Ptr", pth)
	return pth
}

PnlFillRR(g, x, y, w, h, r, argb) {
	if (w <= 0 or h <= 0)
		return
	pth := PnlPath(x, y, w, h, r)
	DllCall("gdiplus\GdipCreateSolidFill", "UInt", argb, "Ptr*", br)
	DllCall("gdiplus\GdipFillPath", "Ptr", g, "Ptr", br, "Ptr", pth)
	DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
	DllCall("gdiplus\GdipDeletePath", "Ptr", pth)
}

PnlFillRRGrad(g, x, y, w, h, r, argbTop, argbBottom) {
	if (w <= 0 or h <= 0)
		return
	pth := PnlPath(x, y, w, h, r)
	VarSetCapacity(p1, 8, 0)
	VarSetCapacity(p2, 8, 0)
	NumPut(x, p1, 0, "Float")
	NumPut(y - 1, p1, 4, "Float")
	NumPut(x, p2, 0, "Float")
	NumPut(y + h + 1, p2, 4, "Float")
	DllCall("gdiplus\GdipCreateLineBrush", "Ptr", &p1, "Ptr", &p2, "UInt", argbTop, "UInt", argbBottom, "Int", 0, "Ptr*", br)
	DllCall("gdiplus\GdipFillPath", "Ptr", g, "Ptr", br, "Ptr", pth)
	DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
	DllCall("gdiplus\GdipDeletePath", "Ptr", pth)
}

PnlLineRR(g, x, y, w, h, r, argb, thick) {
	if (w <= 0 or h <= 0)
		return
	pth := PnlPath(x, y, w, h, r)
	DllCall("gdiplus\GdipCreatePen1", "UInt", argb, "Float", thick, "Int", 2, "Ptr*", pen)
	DllCall("gdiplus\GdipDrawPath", "Ptr", g, "Ptr", pen, "Ptr", pth)
	DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
	DllCall("gdiplus\GdipDeletePath", "Ptr", pth)
}

PnlCircle(g, cx, cy, r, argb) {
	DllCall("gdiplus\GdipCreateSolidFill", "UInt", argb, "Ptr*", br)
	DllCall("gdiplus\GdipFillEllipse", "Ptr", g, "Ptr", br, "Float", cx - r, "Float", cy - r, "Float", r * 2, "Float", r * 2)
	DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
}

PnlFish(g, x, y, s, argb) {
	DllCall("gdiplus\GdipCreateSolidFill", "UInt", argb, "Ptr*", br)
	DllCall("gdiplus\GdipFillEllipse", "Ptr", g, "Ptr", br, "Float", x, "Float", y - 6 * s, "Float", 17 * s, "Float", 12 * s)
	VarSetCapacity(pts, 24, 0)
	NumPut(x + 14 * s, pts, 0, "Float")
	NumPut(y, pts, 4, "Float")
	NumPut(x + 23 * s, pts, 8, "Float")
	NumPut(y - 6 * s, pts, 12, "Float")
	NumPut(x + 23 * s, pts, 16, "Float")
	NumPut(y + 6 * s, pts, 20, "Float")
	DllCall("gdiplus\GdipFillPolygon", "Ptr", g, "Ptr", br, "Ptr", &pts, "Int", 3, "Int", 0)
	DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
	PnlCircle(g, x + 4.5 * s, y - 1.5 * s, 1.6 * s, 0xFF06101F)
}

; align: 0 left, 1 centre, 2 right. Text is vertically centred in the box and trimmed with "…".
PnlText(g, txt, x, y, w, h, px, argb, bold := 0, align := 0, measure := false) {
	static fam := 0, fonts := {}, fmts := {}
	if (!fam)
		DllCall("gdiplus\GdipCreateFontFamilyFromName", "WStr", "Segoe UI", "Ptr", 0, "Ptr*", fam)
	fk := Round(px * 10) . "|" . (bold ? 1 : 0)
	if (!fonts.HasKey(fk))
		{
		DllCall("gdiplus\GdipCreateFont", "Ptr", fam, "Float", px, "Int", bold ? 1 : 0, "Int", 2, "Ptr*", fnt)
		fonts[fk] := fnt
		}
	if (!fmts.HasKey(align))
		{
		DllCall("gdiplus\GdipCreateStringFormat", "Int", 0x1000, "Int", 0, "Ptr*", fmt)
		DllCall("gdiplus\GdipSetStringFormatAlign", "Ptr", fmt, "Int", align)
		DllCall("gdiplus\GdipSetStringFormatLineAlign", "Ptr", fmt, "Int", 1)
		DllCall("gdiplus\GdipSetStringFormatTrimming", "Ptr", fmt, "Int", 3)
		fmts[align] := fmt
		}
	VarSetCapacity(rc, 16, 0)
	NumPut(x, rc, 0, "Float")
	NumPut(y, rc, 4, "Float")
	NumPut(w, rc, 8, "Float")
	NumPut(h, rc, 12, "Float")
	DllCall("gdiplus\GdipCreateSolidFill", "UInt", argb, "Ptr*", br)
	DllCall("gdiplus\GdipDrawString", "Ptr", g, "WStr", txt . "", "Int", -1, "Ptr", fonts[fk], "Ptr", &rc, "Ptr", fmts[align], "Ptr", br)
	DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
	if (!measure)
		return 0
	VarSetCapacity(bb, 16, 0)
	DllCall("gdiplus\GdipMeasureString", "Ptr", g, "WStr", txt . "", "Int", -1, "Ptr", fonts[fk], "Ptr", &rc, "Ptr", fmts[align], "Ptr", &bb, "Ptr", 0, "Ptr", 0)
	return NumGet(bb, 8, "Float")
}

;====================================================================================================;

ResolveRoblox:
; Two Accounts: the window whose turn it is
if (DuoRun and DuoCur and WinExist("ahk_id " . DuoCur))
	{
	RobloxHwnd := DuoCur
	return
	}
RobloxHwnd := 0
WinGet, RobloxHwnd, ID, ahk_exe RobloxPlayerBeta.exe
if (!RobloxHwnd)
	{
	SetTitleMatchMode, 3
	WinGet, RobloxHwnd, ID, Roblox
	SetTitleMatchMode, 2
	}
return

;====================================================================================================;

Calculations:
if (!RobloxHwnd)
	gosub, ResolveRoblox
RobloxClientRect(RobloxHwnd, WindowLeft, WindowTop, WindowWidth, WindowHeight)

AqNavX := (WindowWidth // 2) + 101
AqNavY := 29

CameraCheckLeft := WindowWidth/2.8444
CameraCheckRight := WindowWidth/1.5421
CameraCheckTop := WindowHeight/1.28
CameraCheckBottom := WindowHeight

ClickShakeLeft := WindowWidth * ClampPct(ShakeAreaLeftPct, 0, 99) / 100
ClickShakeRight := WindowWidth * ClampPct(ShakeAreaRightPct, 1, 100) / 100
ClickShakeTop := WindowHeight * ClampPct(ShakeAreaTopPct, 0, 99) / 100
ClickShakeBottom := WindowHeight * ClampPct(ShakeAreaBottomPct, 1, 100) / 100
if (ClickShakeRight <= ClickShakeLeft)
	ClickShakeRight := ClickShakeLeft + 1
if (ClickShakeBottom <= ClickShakeTop)
	ClickShakeBottom := ClickShakeTop + 1

if (SpecialRod = "Bellona's Waraxe")
	{
	FishBarLeft := WindowWidth * 0.05
	FishBarRight := WindowWidth * 0.95
	}
else
	{
	FishBarLeft := WindowWidth/3.3160
	FishBarRight := WindowWidth/1.4317
	}
FishBarTop := WindowHeight/1.1871
FishBarBottom := WindowHeight/1.1512

if (SpecialRod = "Remembrance")
	{
	FishBarTop := WindowHeight/1.2318
	FishBarBottom := WindowHeight/1.1862
	}

FishBarTooltipHeight := WindowHeight/1.0626

gosub, SetupCapture

ResolutionScaling := 2560/WindowWidth

LookDownX := WindowWidth/2
LookDownY := WindowHeight/4

runtimeS := 0
runtimeM := 0
runtimeH := 0

TooltipX := WindowWidth/20
Tooltip1 := (WindowHeight/2)-(20*9)
Tooltip2 := (WindowHeight/2)-(20*8)
Tooltip3 := (WindowHeight/2)-(20*7)
Tooltip4 := (WindowHeight/2)-(20*6)
Tooltip5 := (WindowHeight/2)-(20*5)
Tooltip6 := (WindowHeight/2)-(20*4)
Tooltip7 := (WindowHeight/2)-(20*3)
Tooltip8 := (WindowHeight/2)-(20*2)
Tooltip9 := (WindowHeight/2)-(20*1)
Tooltip10 := (WindowHeight/2)
Tooltip11 := (WindowHeight/2)+(20*1)
Tooltip12 := (WindowHeight/2)+(20*2)
Tooltip13 := (WindowHeight/2)+(20*3)
Tooltip14 := (WindowHeight/2)+(20*4)
Tooltip15 := (WindowHeight/2)+(20*5)
Tooltip16 := (WindowHeight/2)+(20*6)
Tooltip17 := (WindowHeight/2)+(20*7)
Tooltip18 := (WindowHeight/2)+(20*8)
Tooltip19 := (WindowHeight/2)+(20*9)
Tooltip20 := (WindowHeight/2)+(20*10)

if (DetTesting)
	goto CalcTipsDone

Tip(1, "BlueFisch by 816")
Tip(2, "Runtime: 0h 0m 0s")


if (DetTesting)
	goto CalcTipsDone
gosub, RefreshHints

if (AutoLowerGraphics == true)
	{
	Tip(8, "AutoLowerGraphics: true")
	}
else
	{
	Tip(8, "AutoLowerGraphics: false")
	}
	
if (AutoEnableCameraMode == true)
	{
	Tip(9, "AutoEnableCameraMode: true")
	}
else
	{
	Tip(9, "AutoEnableCameraMode: false")
	}
	
if (AutoZoomInCamera == true)
	{
	Tip(10, "AutoZoomInCamera: true")
	}
else
	{
	Tip(10, "AutoZoomInCamera: false")
	}
	
if (AutoLookDownCamera == true)
	{
	Tip(11, "AutoLookDownCamera: true")
	}
else
	{
	Tip(11, "AutoLookDownCamera: false")
	}
	
if (AutoBlurCamera == true)
	{
	Tip(12, "AutoBlurCamera: true")
	}
else
	{
	Tip(12, "AutoBlurCamera: false")
	}

Tip(13, "Fishing Method: " . FishingMethod)
Tip(14, "Navigation Key: """ . NavigationKey . """")

if (ShakeMode == "Disabled")
	{
	Tip(16, "Shake Mode: ""Disabled""")
	}
else
	{
	Tip(16, "Shake Mode: ""Navigation""")
	}
CalcTipsDone:
return

;====================================================================================================;

; Checked every 100 ms while running. If Roblox is not the active window, all buttons are let
; go and the macro waits - no clicks or keys are sent anywhere else, and focus is not taken
; back. Click back into Roblox and it carries on.
FocusGuard:
if (!MacroRunning or !RobloxHwnd or FocusWaiting or DuoSwitching or (WinActive("ahk_id " . RobloxHwnd) and !BfTyping()))
	return
FocusWaiting := true
send {lbutton up}
send {rbutton up}
if GetKeyState("Shift")
	send {shift up}
PrecisionDown := false
MacroPaused := true
BfLog(BfTyping() ? "Paused - typing in chat" : "Paused - Roblox not in front")
while (MacroRunning and (!WinActive("ahk_id " . RobloxHwnd) or BfTyping()))
	{
	Tip(2, BfTyping() ? "Paused - typing in chat (Enter or Esc to carry on)" : "Paused - click back into Roblox to carry on")
	if (!WinExist("ahk_id " . RobloxHwnd))
		gosub, ResolveRoblox
	sleep 100
	}
MacroPaused := false
FocusWaiting := false
BfLog("Resumed")
BfWatchT := A_TickCount
return

ChatOpened:
TypingMode := true
if (MacroRunning)
	{
	send {lbutton up}
	send {rbutton up}
	}
return

ChatClosed:
TypingMode := false
return

; True while the Roblox chat box is open. If no key has been pressed for 30 s it is assumed
; closed (for example it was closed by clicking elsewhere).
BfTyping() {
	global TypingMode
	if (TypingMode and A_TimeIdleKeyboard > 30000)
		TypingMode := false
	return TypingMode
}

; A macro key pressed while typing: send the key on to the chat instead of acting on it.
BfPassKey() {
	k := RegExReplace(A_ThisHotkey, "^[~$*+^!#<>]+")
	if (StrLen(k) = 1)
		SendInput, {Blind}{Text}%k%
	else
		SendInput, {Blind}{%k%}
}

runtime:
runtimeS++
if (runtimeS >= 60)
	{
	runtimeS := 0
	runtimeM++
	}
if (runtimeM >= 60)
	{
	runtimeM := 0
	runtimeH++
	}


if WinActive("ahk_id " . RobloxHwnd)
	{
	RunDbg := MacroRunning ? "Y" : "N"
	KeyDbg := HotkeysArmed ? "armed" : "OFF"
	Tip(2, "Runtime: " . runtimeH . "h " . runtimeM . "m " . runtimeS . "s | Running:" . RunDbg . " Keys:" . KeyDbg)
	gosub, RefreshHints
	}
else
	gosub, FocusGuard
return

;====================================================================================================;

HotkeyToggle:
if (BfTyping())
	{
	BfPassKey()
	return
	}
if (!BfKeyFresh())
	return
; the Start/Stop key runs the selected mode and nothing else
if (BfMode = "appraise")
	{
	gosub, ApBtn
	return
	}
if (BfMode = "learn")
	{
	gosub, WlBtn
	return
	}
if (MacroRunning)
	goto ToggleMacro
if (GuiHwnd and WinActive("ahk_id " . GuiHwnd))
	return
goto ToggleMacro

HotkeyReload:
if (BfTyping())
	{
	BfPassKey()
	return
	}
if (!BfKeyFresh())
	return
if (MacroRunning)
	goto DoReload
if (GuiHwnd and WinActive("ahk_id " . GuiHwnd))
	return
goto DoReload

; the menu key (F3): stops fishing if it is running and brings the BlueFisch window back.
;   Quitting is done from the window's close button or the tray menu.
HotkeyExit:
if (BfTyping())
	{
	BfPassKey()
	return
	}
if (!BfKeyFresh())
	return
if (GuiHwnd and WinActive("ahk_id " . GuiHwnd))
	return
if (MacroRunning)
	gosub, ToggleMacro
gosub, ShowGuiFromTray
WinActivate, ahk_id %GuiHwnd%
return

ToggleMacro:
if (!MacroRunning and !ReadThisAccepted)
	{
	gosub, ReadThisLockedNotice
	return
	}
if (MacroRunning)
	{
	BfLog("Stopped by the player")
	MacroRunning := false
	MacroPreview := false
	if (BfWatch)
		{
		BfWatch := false
		Menu, Tray, Uncheck, Watch and learn (you play the fights)
		WlCardState()
		}
	GuiControl, 1:, StartStopDisplay, ▶ Start
	gosub, RefreshRunChip
	settimer, runtime, off
settimer, FocusGuard, off
settimer, BfWatchdog, off
	settimer, NavigationShakeFailsafe, off
	settimer, BarCalculationFailsafe, off
	send {lbutton up}
	send {rbutton up}
	if GetKeyState("Shift")
		send {shift up}
	StopSweepTicks := 0
	settimer, StopSweep, 25
	gosub, StopSweep
	return
	}
MacroRunning := true
BfLog("Started - " . FishingMethod)
BfSessT := []
BfRuntimeRunning(true)
BfWatchT := A_TickCount
BfWatchKicks := 0
LastAutoStop := 0
RodEquippedOnce := false
KbCatches := 0
KbBusy := false
AqNextTick := 0
AqBusy := false
WhStartTick := A_TickCount
WhLastSummary := A_TickCount
GuiControl, 1:, StartStopDisplay, ⏹ Stop
BfModeLabel()
gosub, RefreshRunChip
; Run the loop in a timer thread so the Start/Stop key's own thread ends at once. Before,
; the loop lived inside the hotkey thread, and a quick stop + start left two threads on the
; key so it stopped responding. If the previous loop is still winding down, this timer waits
; for it to finish first.
SetTimer, MacroLoopStart, -1
return

MacroLoopStart:
if (!MacroRunning)
	return
goto StartMacroFlow

PreviewOrToggle:
if (BfMode = "appraise")
	{
	gosub, ApBtn
	return
	}
if (BfMode = "learn")
	{
	gosub, WlBtn
	return
	}
if (MacroRunning)
	{
	gosub, ToggleMacro
	return
	}

if (!ReadThisAccepted)
	{
	gosub, ReadThisLockedNotice
	return
	}

if (LastAutoStop and (A_TickCount - LastAutoStop) < 2500)
	{
	LastAutoStop := 0
	gosub, Idle
	return
	}
LastAutoStop := 0

gosub, ResolveRoblox
if (!RobloxHwnd)
	{
	msgbox, 4144, BlueFisch, Could not find the Roblox game window. Make sure Roblox is running, then try again.
	return
	}
WinActivate, ahk_id %RobloxHwnd%
WinWaitActive, ahk_id %RobloxHwnd%, , 2
WinMaximize, ahk_id %RobloxHwnd%

gosub, Calculations
MacroPreview := true
gosub, ArmHotkeys
if (!GuiKeepOpen)
	Gui, Hide
Tip(7, "Ready - press " . StartStopKey . " in Roblox to start")
return

HotkeyWatch:
if (FreezeActive)
	return
; the keys only work inside Roblox, so they can stay armed while this window is open
gosub, ArmHotkeys
gosub, SyncRunKeys
return

ArmHotkeys:
if (!HotkeysArmed)
	{
	BfHotkey(StartStopKey, "", "On")
	HotkeysArmed := true
	}
gosub, SyncRunKeys
return

SyncRunKeys:
MacroLive := (HotkeysArmed or MacroRunning)
if (MacroLive and !RunKeysArmed)
	{
	BfHotkey(ReloadKey, "", "On")
	BfHotkey(ExitKey, "", "On")
	RunKeysArmed := true
	}
else if (!MacroLive and RunKeysArmed)
	{
	BfHotkey(ReloadKey, "", "Off")
	BfHotkey(ExitKey, "", "Off")
	RunKeysArmed := false
	}
return

DisarmHotkeys:
if (HotkeysArmed)
	{
	BfHotkey(StartStopKey, "", "Off")
	HotkeysArmed := false
	}
gosub, SyncRunKeys
return

DoReload:
MacroRunning := false
send {lbutton up}
send {rbutton up}
if GetKeyState("Shift")
	send {shift up}
reload

DoExit:
MacroRunning := false
send {lbutton up}
send {rbutton up}
if GetKeyState("Shift")
	send {shift up}
exitapp

;====================================================================================================;

StartMacroFlow:

TotemLastCheck := 0
BfRodNeedDetect := true
BfRodMiss := 0
WhStartTick := A_TickCount
WhCatches := 0
WhLastCatchTick := 0
WhLastSummary := A_TickCount
WhStalled := false
BfTelStart()
WhEvent("start")
settimer, WhTick, 30000
send {lbutton up}
send {rbutton up}
if GetKeyState("Shift")
	send {shift up}

DuoStart()
gosub, ResolveRoblox
if (!RobloxHwnd)
	{
	MacroRunning := false
	msgbox, 4144, BlueFisch, Could not find the Roblox game window. Make sure Roblox is running, then try again.
	return
	}
WinActivate, ahk_id %RobloxHwnd%
WinWaitActive, ahk_id %RobloxHwnd%, , 2
WinMaximize, ahk_id %RobloxHwnd%

gosub, Calculations
settimer, runtime, 1000
settimer, FocusGuard, 100
settimer, BfWatchdog, 5000
if (HiResTimer and !HiResOn)
	{
	DllCall("winmm\timeBeginPeriod", "UInt", 1)
	HiResOn := true
	}

gosub, RefreshHints

Tip(6, "")
Tip(10, "")
Tip(11, "")
Tip(12, "")
Tip(13, "")
Tip(14, "")
Tip(16, "")

gosub, WindowSetup

RestartMacro:

if (!MacroRunning)
	goto Idle
; Two Accounts: a catch (or a failsafe reset) is done - the other account's turn
if (DuoRun)
	gosub, DuoNext
if (!MacroRunning)
	goto Idle

send {lbutton up}
send {rbutton up}

if (SwitchPending != "")
	goto MethodSwitch
if (FishingMethod = "Spear")
	goto SpearStart
if (FishingMethod = "Harpoon")
	goto HarpoonStart
gosub, BfRodCheck

if (KeeperAuto and !KbBusy and KbCatches >= Round(KeeperEveryCatches))
	gosub, KeeperRun

if (!MacroRunning)
	goto Idle

if (AquariumAuto and !AqBusy and (AqNextTick = 0 or A_TickCount >= AqNextTick))
	gosub, AquariumRun

if (!MacroRunning)
	goto Idle

Tip(9, "")

Tip(7, "Current Task: AutoLookDownCamera")
if (AutoLookDownCamera == true)
	{
	send {rbutton up}
	sleep %AutoLookDelay%
	mousemove, LookDownX, LookDownY
	Tip(8, "Action: Position Mouse")
	sleep %AutoLookDelay%
	send {rbutton down}
	Tip(8, "Action: Hold Right Click")
	sleep %AutoLookDelay%
	DllCall("mouse_event", "UInt", 0x01, "UInt", 0, "UInt", 10000)
	Tip(8, "Action: Move Mouse Down")
	sleep %AutoLookDelay%
	send {rbutton up}
	Tip(8, "Action: Release Right Click")
	sleep %AutoLookDelay%
	mousemove, LookDownX, LookDownY
	Tip(8, "Action: Position Mouse")
	sleep %AutoLookDelay%
	}
	
if (!MacroRunning)
	goto Idle

Tip(7, "Current Task: AutoBlurCamera")
if (AutoBlurCamera == true)
	{
	sleep %AutoBlurDelay%
	send {m}
	Tip(8, "Action: Press M")
	sleep %AutoBlurDelay%
	}

if (!MacroRunning)
	goto Idle

if (!CamModeOn and RodSlotKey != "" and !RodEquippedOnce)
	ForceReEquip := true

if (RodSlotKey != "" and (ForceReEquip or (UnstickAfter > 0 and CastFailCount >= UnstickAfter)))
	{
	Tip(7, "Current Task: Re-equipping Rod (stuck bobber)")
	send {lbutton up}
	send {rbutton up}
	sleep 120
	if (BagSlotKey != "")
		send {%BagSlotKey%}
	else
		send {%RodSlotKey%}
	sleep 400
	send {%RodSlotKey%}
	sleep 600
	CastFailCount := 0
	ForceReEquip := false
	RodEquippedOnce := true
	if (!MacroRunning)
		goto Idle
	}

gosub, TotemMaybeRun
if (!MacroRunning)
	goto Idle
Tip(7, "Current Task: Casting Rod")
CastHolding := true
if (CastMode = "Perfect")
	{
	send {lbutton down}
	gosub, PerfectCastRelease
	if (!PCReleased)
		send {lbutton up}
	}
else
	{
	send {lbutton down}
	Tip(8, "Action: Casting For " . HoldRodCastDuration . "ms")
	sleep %HoldRodCastDuration%
	send {lbutton up}
	}
CastHolding := false
DuoCastT := A_TickCount
if (!MacroRunning)
	goto Idle
Tip(8, "Action: Waiting For Bobber (" . WaitForBobberDelay . "ms)")
sleep %WaitForBobberDelay%
if (!MacroRunning)
	goto Idle

if (ShakeMode == "Disabled")
goto BarMinigame
else
goto NavigationShakeMode

;====================================================================================================;

NavigationShakeFailsafe:
NavigationFailsafeCount++
Tip(10, "Failsafe: " . NavigationFailsafeCount . "/" . NavigationShakeFailsafe)
if (NavigationFailsafeCount >= NavigationShakeFailsafe)
	{
	settimer, NavigationShakeFailsafe, off
	BfShotMaybe("shake ran out")
	CastFailCount++
	ForceReset := true
	}
return

NavigationShakeMode:

Tip(7, "Current Task: Shaking")
Tip(8, "Attempt Count: 0")

Tip(10, "Failsafe: 0/" . NavigationShakeFailsafe)

MgInPlay := false
NavigationFailsafeCount := 0
NavigationCounter := 0
ForceReset := false
MinigameSeen := 0
MgScore := 0
MgConf := 0
settimer, NavigationShakeFailsafe, 1000
NavigationShakeModeRedo:
if (!MacroRunning)
	goto Idle
if (SwitchPending != "")
	goto MethodSwitch
; Two Accounts failsafe: no bite for too long - give up this cast and go to the other account
if (DuoRun and A_TickCount - DuoCastT > DuoMaxWait * 1000)
	{
	settimer, NavigationShakeFailsafe, off
	BfLog("Two Accounts: no bite in " . DuoMaxWait . " s - to the other account")
	Tip(10, "")
	goto RestartMacro
	}
if (ForceReset == true)
	{
	Tip(10, "")
	goto RestartMacro
	}
sleep %NavigationSpamDelay%
if (SpecialRod = "Splitbranch Twig")
	gosub, TwigMaybePick
gosub, CaptureFishBar
if (SpecialRod = "Tranquility")
	{
	MinigameSeen := ManiaVisible() ? MinigameSeen + 1 : 0
	MinigameHit := (MinigameSeen >= 2)
	}
else
	{
	MinigameHit := FishLineVisible()
	if (MinigameHit)
		MinigameSeen := 0
	else
		{
		MinigameSeen := MinigameVisible(6) ? MinigameSeen + 1 : 0
		if (MinigameSeen >= 2)
			MinigameHit := true
		}
	}
if (MinigameHit and (SpecialRod = "Tranquility" or SpecialRod = "Lullaby" or UiStartGate()))
	{
	settimer, NavigationShakeFailsafe, off
	goto BarMinigame
	}
else
	{
	if (!MinigameHit)
		UiPhantomT := 0
	NavigationCounter++
	Tip(8, "Attempt Count: " . NavigationCounter)
	sleep 1
	send {enter}
	goto NavigationShakeModeRedo
	}

;====================================================================================================;

; what is done once in a Roblox window before fishing in it: graphics down, zoom, camera mode
;   (at Start, and with Two Accounts the first time each window gets its turn)
WindowSetup:
Tip(7, "Current Task: AutoLowerGraphics")
Tip(9, "F10 Count: 0/20")
f10counter := 0
if (AutoLowerGraphics == true and FishingMethod = "Rod")
	{
	send {shift}
	Tip(8, "Action: Press Shift")
	sleep %AutoGraphicsDelay%
	send {shift down}
	Tip(8, "Action: Hold Shift")
	sleep %AutoGraphicsDelay%
	loop, 20
		{
		f10counter++
		Tip(9, "F10 Count: " . f10counter . "/20")
		send {f10}
		Tip(8, "Action: Press F10")
		sleep %AutoGraphicsDelay%
		}
	send {shift up}
	Tip(8, "Action: Release Shift")
	sleep %AutoGraphicsDelay%
	}

Tip(7, "Current Task: AutoZoomInCamera")
Tip(9, "Scroll In: 0/20")
Tip(10, "Scroll Out: 0/1")
scrollcounter := 0
if (AutoZoomInCamera == true and CastMode != "Perfect" and FishingMethod = "Rod")
	{
	sleep %AutoZoomDelay%
	loop, 20
		{
		scrollcounter++
		Tip(9, "Scroll In: " . scrollcounter . "/20")
		send {wheelup}
		Tip(8, "Action: Scroll In")
		sleep %AutoZoomDelay%
		}
	send {wheeldown}
	Tip(10, "Scroll Out: 1/1")
	Tip(8, "Action: Scroll Out")
	ZoomSettleDelay := AutoZoomDelay*5
	sleep %ZoomSettleDelay%
	}
	
Tip(10, "")

Tip(7, "Current Task: AutoEnableCameraMode")
Tip(9, "Right Count: 0/10")
rightcounter := 0
CamModeOn := (AutoEnableCameraMode and FishingMethod = "Rod" and !(TotemAuto or AquariumAuto or KeeperAuto))
if (CamModeOn == true)
	{
	PixelSearch, , , CameraCheckLeft, CameraCheckTop, CameraCheckRight, CameraCheckBottom, 0xFFFFFF, 0, Fast
	if (ErrorLevel == 0)
		{
		CamBagKey := (BagSlotKey != "") ? BagSlotKey : "2"
		CamRodKey := (RodSlotKey != "") ? RodSlotKey : "1"
		sleep %AutoCameraDelay%
		send {%CamBagKey%}
		Tip(8, "Action: Press " . CamBagKey)
		sleep %AutoCameraDelay%
		send {%CamRodKey%}
		Tip(8, "Action: Press " . CamRodKey)
		sleep %AutoCameraDelay%
		send {%NavigationKey%}
		Tip(8, "Action: Press " . NavigationKey)
		sleep %AutoCameraDelay%
		loop, 10
			{
			rightcounter++
			Tip(9, "Right Count: " . rightcounter . "/10")
			send {right}
			Tip(8, "Action: Press Right")
			sleep %AutoCameraDelay%
			}
		send {enter}
		Tip(8, "Action: Press Enter")
		sleep %AutoCameraDelay%
		}
	}
return

CastChargeCheck:
if (MgCastCharged or WindowHeight < 100)
	return
PCSearchTop := Round(WindowHeight * 0.13)
PCSearchBottom := Round(WindowHeight * 0.90)
PCVerifyOff := false
Loop, 2
	{
	if (A_Index = 2)
		sleep 40
	PCLastGoodY := -1
	PCGreenY := -1
	if (!PerfectAcquireGreen() or PerfectTrackFrame() != 2)
		return
	}
MgCastCharged := true
return

TwigMaybePick:
if (!MacroRunning)
	return
DllCall("QueryPerformanceCounter", "Int64*", TwigNow)
if (TwigLastCheck and ((TwigNow - TwigLastCheck) / QpcFreq) < 0.30)
	return
TwigLastCheck := TwigNow
if (!TwigPrompt(TwigLX, TwigRX, TwigLabY))
	return
Tip(8, "Action: Splitbranch Twig - choosing a fish")
MouseGetPos, TwigSaveX, TwigSaveY
TwigIconY := Round(WindowHeight * 0.493)
for TwigI, TwigT in [[TwigLX, TwigIconY], [TwigRX, TwigIconY], [TwigLX, TwigLabY], [TwigRX, TwigLabY]]
	{
	if (!MacroRunning)
		break
	TwigCX := TwigT[1]
	TwigCY := TwigT[2]
	MouseMove, %TwigCX%, %TwigCY%, 0
	sleep 40
	send {lbutton down}
	sleep 40
	send {lbutton up}
	sleep 260
	if (!TwigPrompt(TwigLX, TwigRX, TwigLabY))
		break
	}
MouseMove, %TwigSaveX%, %TwigSaveY%, 0
DllCall("QueryPerformanceCounter", "Int64*", TwigLastCheck)
return

BarCalculationFailsafe:
BarCalcFailsafeCounter++
; This failsafe is for a bar that never shows up. It used to keep counting once the fight had
; started, so any fight longer than the limit (60 s by default) was abandoned mid-reel. Once
; the bar is being played it only acts as a 5-minute safety net for a stuck fight.
BarCalcLimit := MgFightMode ? 300 : BarCalculationFailsafe
if (!MgFightMode)
	Tip(10, "Failsafe: " . BarCalcFailsafeCounter . "/" . BarCalcLimit)
if (BarCalcFailsafeCounter >= BarCalcLimit)
	{
	settimer, BarCalculationFailsafe, off
	if (!MgFightMode)
		BfShotMaybe("bar not found")
	CastFailCount++
	ForceReEquip := true
	ForceReset := true
	}
return

BarMinigame:
MgInPlay := true
ThalSweepT := 0
UiEdgeReset()
BarColRing := []
BarColT := 0
RemBarRing := []
HudWRing := []
HudWMed := 0

CastFailCount := 0
if (SpecialRod = "Tranquility")
	{
	Tip(7, "Current Task: Playing Notes")
	Tip(8, "")
	Tip(10, "")
	ForceReset := false
	MinigameLost := 0
	ManiaPrevY := [-1, -1, -1, -1]
	ManiaHitY := -1
	ManiaPrevT := [0, 0, 0, 0]
	ManiaSpeed := [0, 0, 0, 0]
	ManiaFired := [false, false, false, false]
	goto BarMinigame2
	}

Tip(7, "Current Task: Calculating Bar Size")
Tip(8, "Bar Size: Not Found")
Tip(10, "Failsafe: 0/" . BarCalculationFailsafe)

ForceReset := false
BarCalcFailsafeCounter := 0
MgFightMode := false
MgOverWhy := ""
settimer, BarCalculationFailsafe, 1000

if (SpecialRod = "Noiseform")
	{
	NoiseWCal := 0
	NoiseWCnt := {}
	NoiseWVote := 0
	NoisePrevC := -1
	NoisePrevT := 0
	NoiseVelC := 0
	NoiseCoastN := 0
	NoiseStillX := -1
	NoiseStillC := 0
	NoiseLostN := 0
	NoiseEHist := []
	NoiseBandT := -99
	NoiseBandB := -99
	NoiseRlW := 0
	NoiseRlN := 0
	NoiseFishPrev := -1
	NoiseFishT := 0
	NoiseFoundStreak := 0
	NoiseJumpHold := 0
	NoiseStuckN := 0
	NoiseStuckRel := 0
	NoiseStaleN := 0
	NoiseStaleBlk := 0
	NoiseOnZoneN := 0
	NoiseLastBarX := -1
	NoiseAltW := 0
	NoiseAltN := 0
	NoiseZSeenT := 0
	NoiseRate := 1
	NoiseRateT := 0
	NoiseN6 := 6
	NoiseN8 := 8
	NoiseN15 := 15
	NoiseN45 := 45
	HudZoneShown := false
	HudDirty := true
	}

BarMinigameRedo:
if (!MacroRunning)
	goto Idle
if (SpecialRod = "Splitbranch Twig")
	gosub, TwigMaybePick
if (ForceReset == true)
	{
	Tip(10, "")
	goto RestartMacro
	}
gosub, CaptureFishBar
if (BarPresent() and UiStartGate())
	{
	BarWidthSamples := []
	BarWidthSamples.Push(RunWidth)
	NoiseEntryFish := NoiseFishFresh ? 1 : 0
	Loop, 8
		{
		if (!MacroRunning)
			goto Idle
		sleep 12
		gosub, CaptureFishBar
		if (BarPresent())
			BarWidthSamples.Push(RunWidth)
		if (NoiseFishFresh)
			NoiseEntryFish := NoiseEntryFish + 1
		}
	if (BarWidthSamples.MaxIndex() >= 3 and (SpecialRod != "Noiseform" or NoiseEntryFish >= 2))
		{
		WhiteBarSize := MedianOf(BarWidthSamples)
		BarWCal := WhiteBarSize
		BarWTrust := WhiteBarSize
		goto BarMinigameSingle
		}
	}
sleep 1
goto BarMinigameRedo

;====================================================================================================;

BarMinigameSingle:

MgFightMode := true
MgRealSeenT := A_TickCount
BfFightT := A_TickCount
BfFishColClean()
BfPnW := 0, BfPnT := 0, BfPnV := 0, BfPnBadN := 0, PnFlashAt := 0, BfPnBadAt := 0, BfPnVL := 0, BfPnVR := 0, BfPnAltT := 0
BfPnLand := 0, BfPnCatch := 0, BfPnPend := [], BfPnPrev := [], BfPnFlashSeen := 0, BfPnCovT := 0, BfPnCovX := -999, BfPnMinProg := -1
BfWatchN := 0, BfWatchIn := 0
if (!IsObject(BfPnSpares))
	BfPnSpares := []
BfRecStart()
HudBel := "", BelSplit := 0
BfTuneStart()
BfPhysLoad()
BarCalcFailsafeCounter := 0
Tip(10, "")
MgCastCharged := false
UiEdgeStart()
Tip(7, "Current Task: Playing Bar Minigame")
Tip(8, "Bar Size: " . WhiteBarSize)


HalfBarSize := WhiteBarSize/2
MgLastSig := -1
MgStaticN := 0
BarSizeBadN := 0
BarSizePend := 0
BarSizePendN := 0
DllCall("QueryPerformanceCounter", "Int64*", MgStaticAt)
SideDelay := 0
AnkleBreakDelay := 0
DirectionalToggle := "Disabled"
AtLeastFindWhiteBar := false
LastFishX := -1
LastBarL := -1
LastBarR := -1
MinigameLost := 0
BelNoStrong := 0
NoisePrevC := -1
NoisePrevT := 0
NoiseFishPrev := -1
NoiseFishT := 0
NoiseStillX := -1
NoiseStillC := 0
NoiseWCal := 0
NoiseJumpN := 0
NoiseJumpHold := 0
NoiseStuckN := 0
NoiseStuckRel := 0
NoiseStaleN := 0
NoiseStaleBlk := 0
NoiseOnZoneN := 0
NoiseLastBarX := -1
NoiseRate := 1
NoiseRateT := 0
NoiseN6 := 6
NoiseN8 := 8
NoiseN15 := 15
NoiseN45 := 45
NoiseAltW := 0
NoiseAltN := 0
NoiseZSeenT := 0
NoiseWCnt := {}
NoiseWVote := 0
NoiseLastD := 0
NoiseOscN := 0
NoiseVelC := 0
NoiseLostN := 0
NoiseRowOff := 0
NoiseCoastN := 0
NoiseWBase := 0
NoiseWBaseML := 0
NoiseWDthr := 6
NoiseZoneTgt := -1
NoiseZoneT := 0
NoiseZoneKind := ""
NoiseZScanT := 0
NoiseZFreshT := 0
NoisePendKind := ""
NoisePendT := 0
NoiseWNow := ""
NoiseWBlk := 0
NoiseDkRing := []
NoiseMlRing := []
NoiseD6Ring := []
NoiseDkIdx := 0
NoiseDkN := 0
NoiseWGT := 0
DkI := 0
while (DkI < 32)
	{
	NoiseDkRing[DkI] := -1
	NoiseMlRing[DkI] := -1
	NoiseD6Ring[DkI] := -1
	DkI := DkI + 1
	}
NoiseMissN := 0
NoiseMissT := 0
WMissN := 0
WMissT := 0
WRW := 0
WRH := 0
WRN := 0
WRIdx := 0
WRSkip := 0
NoiseZWx := -1
NoiseZGx := -1
NoiseZKx := -1
NoiseZOK := false
NfPW := -1
NfPG := -1
NfPK := -1
NfCW := -1
NfCG := -1
NfCK := -1
NfIconN := 0
NfGoneN := 0
NfLatchKind := ""
NfLatchT := 0
NfRingN := 0
NfRingIdx := 0
NfWhy := ""
NoiseEHist := []
NoiseBandT := -99
NoiseBandB := -99
NoiseRlW := 0
NoiseRlN := 0
RelLock := 0
DutyAvg := 0.5
DarkAcc := 0
NoteAcc := 0
DarkHoldN := 0
DarkFlashing := false
NoteLockX := -1
NoteLockN := 0
NoteNextX := -1
NoteNextY := -1
NoteLockY := -1
NoteHoldX := -1
PnState := 0
PnFall := 0
PnFallN := 0
PnRes := 0
PnGlueAt := 0
PnGlueLo := 0
PnGlueHi := 0
PnAwayAt := 0
PnTwoN := 0
PnResBlockUntil := 0
PnPrevT := 0
PnPrevY := -1
PnPrevX := -1
PnProg := -1
PnDrainT := 0
PnNoteX := -1
PnCoverX := -1
PnImpactAt := 0
PnWhy := ""
PnSeenY := -1
PnSeenAt := 0
PnLandAt := 0
PnLeaveAt := 0
PnGone := false
PnTipAt := 0
LullFrames := 0
LullCalN := 0
LullR := 0
LullSecN := 0
LullCalLt := []
LullCalDk := []
LullCalLs := []
LullBg := []
LullSecA := []
LullSecB := []
LullArmA := []
LullClrT := []
LullActive := false
LullSeen := false
LullGoneN := 0
LullClicks := 0
NoteAllN := 0
LineBarW := -1
LineBarAge := 99

MaxLeftToggle := false
MaxRightToggle := false

PrevBarX := -1
PrevFishX := -1
PrevSampleT := 0
BarVel := 0.0
FishVel := 0.0
PrevPosAbs := -1
PrecisionDown := false
PrecisionResendAt := 0
BarLostAt := 0
NoFishAt := 0
BlindAcc := 0
BarWOutFirst := 0
BarWCal := WhiteBarSize
FabLastX := -1, FabHold := 0, FabW := 0, FabBorderT := 0, FabFishT := 0
BarWRing := []
BarWMed := 0
BarWOutN := 0
HudWRing := []
HudWMed := 0
BarWidthTrusted := true
BarLiveL := -1
BarLiveR := -1
BarLiveMiss := 0
BarWLive := -1
BarLiveOnlyAt := 0
CastBlindN := 0
CastPrevL := -1
CastPrevW := -1
CastPrevF := -1
CastSameN := 0
CastSameT := 0
CastStatic := false
RemWhiteX := -1
RemBlackX := -1
RemTargetX := -1
CtrAcc := 0
CtrBias := 0
MiguLastX := -1
NoiseFoundStreak := 0
ZoneInset := WhiteBarSize*SideBarRatio
ZoneInsetMax := (FishBarRight-FishBarLeft)*0.4
if (ZoneInset > ZoneInsetMax)
	ZoneInset := ZoneInsetMax
MaxLeftBar := FishBarLeft+ZoneInset
MaxRightBar := FishBarRight-ZoneInset

gosub, ShowHud
gosub, UpdateHud

BarMinigame2:
if (!MacroRunning)
	goto Idle
if (ForceReset == true)
	{
	MgOverWhy := "forcereset"
	goto BarMinigameOver
	}
DllCall("QueryPerformanceCounter", "Int64*", PfA)
PfDt := PfPrev ? Round((PfA - PfPrev) * 1000.0 / QpcFreq, 1) : 0
PfPrev := PfA
sleep 0
DllCall("QueryPerformanceCounter", "Int64*", PfB)
gosub, CaptureFishBar
if (BfAutoCalibOn and !BfCalibDone and MgFightMode and (A_TickCount - BfFightT) > 1500)
	BfAutoCalib()
DllCall("QueryPerformanceCounter", "Int64*", PfC)
PfSleep := Round((PfB - PfA) * 1000.0 / QpcFreq, 1)
PfCap := Round((PfC - PfB) * 1000.0 / QpcFreq, 1)
if (SpecialRod != "Tranquility" and SpecialRod != "Lullaby" and UiEdgeTick() = "gone")
	{
	MgOverWhy := "uigone"
	goto BarMinigameOver
	}
if (UiHandsOff(false))
	{
	MgSleep(10)
	goto BarMinigame2
	}
if (SpecialRod = "Lullaby")
	{
	if (LullScan())
		{
		send {lbutton down}
		MgSleep(20)
		send {lbutton up}
		LullClicks := LullClicks + 1
		Tip(9, "Lullaby: " . LullSecN . " light sector(s), hits " . LullClicks . " (last #" . LullHitSec . ")")
		}
	if (LullActive)
		{
		LullSeen := true
		LullGoneN := 0
		}
	else if (LullSeen)
		{
		LullGoneN := LullGoneN + 1
		if (LullGoneN >= 25)
			{
			MgOverWhy := "lullaby-done"
			goto BarMinigameOver
			}
		}
	goto BarMinigame2
	}

if (SpecialRod = "Tranquility")
	{
	if (ManiaVisible())
		{
		MinigameLost := 0
		ManiaStep()
		}
	else
		{
		MinigameLost++
		if (MinigameLost >= 10)
			goto BarMinigameOver
		}
	goto BarMinigame2
	}

if (SpecialRod = "Bellona's Waraxe" and !BfWatch)
	{
	BelRes := BellonaScan()
	if (BelRes = 2)
		BelNoStrong := 0
	else
		BelNoStrong++
	if (BelRes = 0)
		{
		MinigameLost++
		if (MinigameLost = 1)
			BellonaRelease()
		if (MinigameLost >= 8)
			goto BarMinigameOver
		goto BarMinigame2
		}
	MinigameLost := 0
	if (BelNoStrong >= 150)
		{
		BellonaRelease()
		goto BarMinigameOver
		}
	BellonaDrive(1)
	BellonaDrive(2)
	BfRecBel()
	HudBel := {b1: BelOK[1] ? FishBarLeft + (BelA[1] + BelB[1]) / 2 : -1, w1: BelB[1] - BelA[1], f1: (BelOK[1] and BelF[1] >= 0) ? FishBarLeft + BelF[1] : -1
		, b2: BelOK[2] ? FishBarLeft + (BelA[2] + BelB[2]) / 2 : -1, w2: BelB[2] - BelA[2], f2: (BelOK[2] and BelF[2] >= 0) ? FishBarLeft + BelF[2] : -1}
	HudDirty := true
	goto BarMinigame2
	}

FoundBar := BarPresent()
if (FoundBar and (SpecialRod = "None" or SpecialRod = "Splitbranch Twig") and BarWCal > 0 and RunWidth < BarWCal * 0.2)
	{
	FoundBar := false
	}
; Fabulous Rod: its bar's dark purple border finds it when its pale colours don't (found or not -
;   2.6.8 lost it outright, "bar not seen", and swept blind). See FabBorderScan.
;   Its width is followed as it goes: every third slash widens the bar suddenly for a few
;   seconds, and measured against its width at the start of the fight the wider bar was turned
;   down as a misread - so the border pair is looked for near the width last seen (75-150 % of
;   it, and 80-200 % of the start width), and the fallback below uses that width too.
FabBorderOk := false
if (BarWCal > 40 and InStr(BfRodName, "Fabulous"))
	{
	if (FabW < 40)
		FabW := BarWCal
	if (FabBorderScan(FabW, Max(FabW * 0.75, BarWCal * 0.8), Min(FabW * 1.5, BarWCal * 2), FabBL, FabBW))
		FoundBar := true, RunLeft := FabBL, RunWidth := FabBW, FabBorderOk := true, FabW := FabBW, FabBorderT := A_TickCount
	; a white slash drawn over the bar hides its border for a moment, and its colours read as
	;   bar too (the bar seemed to slide left and right): for a quarter of a second the bar stays
	;   where its border last was
	else if (FabLastX >= 0 and FabBorderT and A_TickCount - FabBorderT < 250)
		FoundBar := true, RunLeft := FabLastX - FabW / 2, RunWidth := FabW, FabBorderOk := true
	}
LineSeen := FishLineVisible()
if (FoundBar or LineSeen)
	MgRealSeenT := A_TickCount
; The arrow alone only keeps the minigame alive for a moment after the bar or fish line was
; last seen. Grey sand, rock or fog can match the arrow colour, and on its own it used to
; keep a finished minigame "running" so the macro sat there instead of casting again.
if (!FoundBar and !LineSeen and SpecialRod != "Remembrance" and SpecialRod != "MiguRod" and SpecialRod != "Halibut Harpoon"
	and SpecialRod != "Tryhard Rod" and (A_TickCount - MgRealSeenT) < 2500)
	LineSeen := (FindArrowX() >= 0)
; Thalassar's Ruin: the bar can be hidden by an effect while the track is still up. Sweep the bar
;   (toward where the fish was first, then back and forth every 0.6 s) until it is seen again;
;   the fight only counts as over when the track has gone, or after 8 s of sweeping.
;   Normal rods: only when the bar AND the fish line have been gone for 0.3 s - a bar that
;   flickers out for a frame is steered by the fish line and the arrow as always (sweeping on
;   every flicker lost the fish on rods like Duskwire)
if (FoundBar)
	ThalSweepT := 0, BarGoneT := 0
else if (!BarGoneT)
	BarGoneT := A_TickCount
if (!FoundBar and !BfWatch
	and ((BfThal or BfNate) ? ThalTrackOK
		: (SpecialRod = "None" and !LineSeen and A_TickCount - BarGoneT >= 300 and UiEdgeOn and TrackEdgesVisible()))
	and (!ThalSweepT or A_TickCount - ThalSweepT < 8000))
	{
	if (!ThalSweepT)
		{
		ThalSweepT := A_TickCount, ThalSweepFlip := A_TickCount
		ThalSweepDir := (LastFishX >= 0 and LastFishX > RunLeft + RunWidth / 2) ? 1 : 0
		BfLog("Bar not seen but the minigame is still up - sweeping " . (ThalSweepDir ? "right" : "left"))
		}
	else if (A_TickCount - ThalSweepFlip >= 600)
		ThalSweepFlip := A_TickCount, ThalSweepDir := !ThalSweepDir
	if (ThalSweepDir and !PrecisionDown)
		{
		send {lbutton down}
		PrecisionDown := true
		}
	else if (!ThalSweepDir and PrecisionDown)
		{
		send {lbutton up}
		PrecisionDown := false
		}
	MinigameLost := 0
	BarLostAt := 0
	goto BarMinigame2
	}
if (!FoundBar and !LineSeen)
	{
	NoiseFoundStreak := 0
	MinigameLost++
	if (MinigameLost = 1 and !BfWatch)
		{
		if (UiState != 2)
			gosub, CastChargeCheck
		send {lbutton up}
		PrecisionDown := false
		DllCall("QueryPerformanceCounter", "Int64*", BarLostAt)
		gosub, HideHud
		}
	DllCall("QueryPerformanceCounter", "Int64*", BarLostNow)
	if (BarLostAt and ((BarLostNow - BarLostAt) * 1000.0 / QpcFreq) > 750)
		{
		MgOverWhy := "barlost"
		goto BarMinigameOver
		}
	goto BarMinigame2
	}
if (MinigameLost and HudBuilt)
	gosub, ShowHud
MinigameLost := 0
BarLostAt := 0
NoiseFoundStreak := NoiseFoundStreak + 1

; Fabulous Rod: while the mouse is held the game draws a glow on the side the bar is moving to,
;   in the bar's colours, and it was counted as bar - 388 px wide became 440-470 and its middle
;   moved 25-40 px, so pressing made the bar seem to jump, BlueFisch let go, the glow went, the
;   bar seemed to jump back, and it pressed again (24 press/let-go switches in one recorded
;   fight). Its pink fish line also cut it in half now and then (about 200 px). The bar keeps
;   its width from the start of the fight, so when the width read is off, one of the two edges
;   read is still the bar's: the one that puts the bar nearest where it just was is taken. A
;   reading that still jumps more than 40 px keeps the last place (5 frames at most). In the
;   two recordings: jumps over 15 px from 20 to 3 and from 12 to 4.
; Its bar has a dark purple border (about 4 px, near #3A2034) that the glow and the light pink
;   track don't: when both sides of it are found a bar's width apart, they are the bar's edges.
if (FoundBar and RunWidth > 0 and BarWCal > 40 and InStr(BfRodName, "Fabulous"))
	{
	if (FabBorderOk)
		FabHold := 0
	else if (RunWidth > FabW * 1.06 or RunWidth < FabW * 0.85)
		{
		FabA := RunLeft + FabW / 2
		FabB := RunLeft + RunWidth - FabW / 2
		FabRef := (FabLastX >= 0) ? FabLastX : RunLeft + RunWidth / 2
		FabX := (Abs(FabA - FabRef) <= Abs(FabB - FabRef)) ? FabA : FabB
		if (FabLastX >= 0 and Abs(FabX - FabLastX) > 40 and FabHold < 5)
			FabX := FabLastX, FabHold := FabHold + 1
		else
			FabHold := 0
		RunLeft := FabX - FabW / 2
		RunWidth := FabW
		}
	else
		FabHold := 0
	FabLastX := RunLeft + RunWidth / 2
	}

if (FoundBar and RunWidth > 0)
	{
	if (BarWidthTrusted and !(BarWCal > 0 and RunWidth > BarWCal * 1.3))
		{
		if (BarWMed <= 0 or Abs(RunWidth - BarWMed) <= (BarWMed * 0.25))
			{
			BarWPush(RunWidth)
			BarWOutN := 0
			BarWOutFirst := 0
			}
		else
			{
			if (BarWOutN > 0 and BarWOutFirst > 0 and Abs(RunWidth - BarWOutFirst) <= (BarWOutFirst * 0.15))
				BarWOutN := BarWOutN + 1
			else
				{
				BarWOutFirst := RunWidth
				BarWOutN := 1
				}
			if (BarWOutN >= 4)
				{
				BarWRing := []
				BarWMed := 0
				BarWOutN := 0
				BarWOutFirst := 0
				BarWPush(RunWidth)
				}
			}
		}
	NewBarSize := (BarWMed > 0) ? BarWMed : RunWidth
	if (SpecialRod = "Noiseform" and NoiseWCal >= 40)
		NewBarSize := NoiseWCal
	if (!HudZoneShown and HudBuilt and (SpecialRod != "Noiseform" or NoiseWCal >= 40))
		{
		HudZoneShown := true
		HudDirty := true
		}
	BarWTrust := (BarWMed > 0 and Abs(RunWidth - BarWMed) <= (BarWMed * 0.25)) ? RunWidth : NewBarSize
	if (BarWidthTrusted and Abs(NewBarSize - WhiteBarSize) > (WhiteBarSize * 0.2))
		{
		WhiteBarSize := NewBarSize
		HalfBarSize := WhiteBarSize/2
		ZoneInset := WhiteBarSize*SideBarRatio
		ZoneInsetMax := (FishBarRight-FishBarLeft)*0.4
		if (ZoneInset > ZoneInsetMax)
			ZoneInset := ZoneInsetMax
		MaxLeftBar := FishBarLeft+ZoneInset
		MaxRightBar := FishBarRight-ZoneInset
		gosub, UpdateHud
		}
	}

DllCall("QueryPerformanceCounter", "Int64*", PfD)
FishX := GetFishPos()
; Fabulous Rod: its bar has pink bands about a quarter of its width either side of its middle,
;   and they were taken for the fish line - the "fish" then rode along inside the bar (always
;   about 96 px right of its middle in the recording) and the bar chased itself away from the
;   real fish. The fish line has two thin dark purple edges 7 px apart, which the bands don't:
;   found that way it is used; for a moment after it was last seen, that place is kept.
if (InStr(BfRodName, "Fabulous"))
	{
	if (FabFishScan(FabFx))
		FishX := FabFx, FabFishLast := FabFx, FabFishT := A_TickCount
	else if (FabFishT and A_TickCount - FabFishT < 300)
		FishX := FabFishLast
	}
DllCall("QueryPerformanceCounter", "Int64*", PfE)

if (SpecialRod != "Tranquility" and SpecialRod != "Lullaby" and SpecialRod != "Noiseform")
	{
	if (FishX >= 0)
		NoFishAt := 0
	else if (!NoFishAt)
		NoFishAt := A_TickCount
	else if ((A_TickCount - NoFishAt) > 8000)
		{
		MgOverWhy := "nofishline"
		goto BarMinigameOver
		}
	}

NoteAt := NoteTarget()
TargetIsNote := false
if (NoteAt < 0)
	HaliChasing := false
DllCall("QueryPerformanceCounter", "Int64*", PfF)
PfFish := Round((PfE - PfD) * 1000.0 / QpcFreq, 1)
PfNote := Round((PfF - PfE) * 1000.0 / QpcFreq, 1)
MoveHudNote(DarkFlashing ? FishX : ((SpecialRod = "Pinions Aria" and NoteAt < 0 and NoteBias >= 100) ? NoteHoldX : NoteAt))
if (SpecialRod = "Remembrance")
	MoveHudNote(RemBlackX)
MoveHudNote2((SpecialRod = "Pinions Aria" and !DarkFlashing) ? NoteNextX : -1)
if (FishX >= 0)
	MoveHudFish(FishX)
BfRecFish := FishX
if (SpecialRod = "Pinions Aria")
	{
	BfPnBarFix()
	FishX := PinionPlan(FishX, NoteAt, TargetIsNote)
	BfPnNotes()
	BfRecFrame(BfRecFish, NoteAt, FishX, TargetIsNote)
	DllCall("QueryPerformanceCounter", "Int64*", PnTipNow)
	if (!PnTipAt or ((PnTipNow - PnTipAt) / QpcFreq) >= 0.2)
		{
		PnTipAt := PnTipNow
		PnTipTxt := "Pinions: progress "
		if (PnProg >= 0)
			PnTipTxt .= Round(PnProg * 100) . "%"
		else
			PnTipTxt .= "?"
		PnTipTxt .= "  |  " . PnWhy
		Tip(13, PnTipTxt)
		}
	}
else if (NoteAt >= 0)
	{
	NoteW2 := NoteBias
	if (SpecialRod = "Noiseform" or SpecialRod = "Halibut Harpoon")
		NoteW2 := 100
	if (NoteW2 < 0)
		NoteW2 := 0
	if (NoteW2 > 100)
		NoteW2 := 100
	; Halibut: the blue "!" circle marks where the next harpoon lands, and a harpoon landing in
	;   the bar is a crit (strong fish need them). The bar goes for it whenever it can cover the
	;   circle and keep the fish inside at the same time: the bar's middle within 36 % of its
	;   width of the fish (72 % of the way to the edge) and within 42 % of the circle - a circle up
	;   to 78 % of the bar's width from the fish. It aims at the middle of the places that do both.
	;   A circle further away can't be had without losing the fish, so it isn't chased at all - the
	;   fish is played as if there were no circle. Once going for a circle it keeps going while it
	;   still can with a little more room (40 % / 44 %), so a fish moving about at the limit doesn't
	;   flick it between chasing and not chasing frame by frame. (2.6.6 stopped at 70 %: the
	;   recordings had circles 214-229 px from the fish with a 296 px bar left alone.)
	HaliCrit := false
	HaliPlay := (SpecialRod = "Halibut Harpoon" and FishX >= 0 and RunWidth > 8)
	if (HaliPlay)
		{
		HaliMf := HaliChasing ? 0.40 : 0.36, HaliMc := HaliChasing ? 0.44 : 0.42
		HaliLo := Max(FishX - RunWidth * HaliMf, NoteAt - RunWidth * HaliMc)
		HaliHi := Min(FishX + RunWidth * HaliMf, NoteAt + RunWidth * HaliMc)
		HaliCrit := (HaliLo <= HaliHi)
		HaliChasing := HaliCrit
		if (HaliCrit)
			FishX := (HaliLo + HaliHi) / 2
		}
	else if (FishX >= 0)
		FishX := ((NoteAt * NoteW2) + (FishX * (100 - NoteW2))) / 100
	else if (SpecialRod != "Noiseform")
		FishX := NoteAt
	if (SpecialRod = "Pinions Aria")
		{
		NoteHoldX := NoteAt
		DllCall("QueryPerformanceCounter", "Int64*", NoteHoldAt)
		}
	; (a Halibut circle out of reach: the fish is the target, moving as it moves)
	TargetIsNote := HaliPlay ? HaliCrit : (NoteW2 >= 60)
	}
else if (SpecialRod = "Pinions Aria" and NoteBias >= 100 and NoteHoldX >= 0)
	{
	DllCall("QueryPerformanceCounter", "Int64*", NoteHoldNow)
	if (NoteHoldAt and ((NoteHoldNow - NoteHoldAt) * 1000.0 / QpcFreq) < 220)
		{
		FishX := NoteHoldX
		TargetIsNote := true
		}
	else
		NoteHoldX := -1
	}
if (SpecialRod != "Pinions Aria")
	BfRecFrame(BfRecFish, NoteAt, FishX, TargetIsNote)
; Watch and learn: you play the fight - everything above (bar, fish, notes, the recording with
;   your mouse button) happens as usual, nothing below (the steering) does
if (BfWatch)
	{
	BfWatchFrame(FishX)
	goto BarMinigame2
	}
if (DarkFlashing)
	{
	DarkAcc := DarkAcc + DutyAvg
	if (DarkAcc >= 1)
		{
		DarkAcc := DarkAcc - 1
		gosub, PrecisionHold
		}
	else
		gosub, PrecisionRelease
	goto BarMinigame2
	}
if (FishX >= 0 and RunWidth > 0)
	{
	DutyErr := Abs(FishX - (RunLeft + RunWidth / 2))
	DutyNear := TargetIsNote ? NoteHoldZone(RunWidth) : 30
	if (DutyNear < 30)
		DutyNear := 30
	if (DutyErr < DutyNear)
		DutyAvg := DutyAvg * 0.9 + (PrecisionDown ? 0.1 : 0)
	}
if (FishX < 0 and SpecialRod = "Noiseform")
	{
	NoiseLostN := NoiseLostN + 1
	if (NoiseLostN = 1)
		NoiseLostAt := A_TickCount

	gosub, PrecisionRelease
	if (NoiseLostN >= 60 and (A_TickCount - NoiseLostAt) >= 2000)
		{
		MgOverWhy := "nofish60"
		goto BarMinigameOver
		}
	goto BarMinigame2
	}
if (SpecialRod = "Noiseform")
	NoiseLostN := 0
; Pinions: going for a note is done like braking a car (held = right, let go = left).
;   Stopping distance = speed x 0.06 s + speed^2 / (2 x braking), braking about 0.8 window widths
;   per second^2 (recorded: from ~400 px/s the bar stopped in 0.25 s and ~72 px on a 1920 window).
;   Further than that (plus a third of the bar) from the note: full throttle towards it. Inside it
;   and still fast: full brake. Slow and close: the normal steering settles it. A fixed hand-over
;   (3/4 of a bar width) overshot when it arrived fast and stopped short when it arrived slow.
if (SpecialRod = "Pinions Aria" and FishX >= 0 and RunWidth > 0 and (PnWhy = "hold" or SubStr(PnWhy, 1, 3) = "go "))
	{
	PnGap := FishX - (RunLeft + RunWidth / 2)
	PnDir := (PnGap > 0) ? 1 : -1
	PnVt := BfPnV * PnDir
	PnStop := (PnVt > 0) ? PnVt * 0.06 + (PnVt * PnVt) / (2 * WindowWidth * 0.8) : 0
	if (Abs(PnGap) > RunWidth * 0.33 + PnStop)
		{
		if (PnDir > 0)
			gosub, PrecisionHold
		else
			gosub, PrecisionRelease
		goto BarMinigame2
		}
	if (PnVt > WindowWidth * 0.08 and Abs(PnGap) > RunWidth * 0.08)
		{
		if (PnDir > 0)
			gosub, PrecisionRelease
		else
			gosub, PrecisionHold
		goto BarMinigame2
		}
	}
if (FishX >= 0)
	{
	if (ControlMode = "Precision" or ControlMode = "Lines" or SpecialRod = "Requiem")
		goto BarPrecisionControl
	if (FishX < MaxLeftBar)
		{
		if (MaxLeftToggle == false)
			{
			MoveHudBarSpan(RunLeft, RunWidth)
			DirectionalToggle := "Right"
			MaxLeftToggle := true
			send {lbutton up}
			MgSleep(1)
			send {lbutton up}
			MgSleep(SideDelay)
			AnkleBreakDelay := 0
			SideDelay := 0
			}
		goto BarMinigame2
		}
	else if (FishX > MaxRightBar)
		{
		if (MaxRightToggle == false)
			{
			MoveHudBarSpan(RunLeft, RunWidth)
			DirectionalToggle := "Left"
			MaxRightToggle := true
			send {lbutton down}
			MgSleep(1)
			send {lbutton down}
			MgSleep(SideDelay)
			AnkleBreakDelay := 0
			SideDelay := 0
			}
		goto BarMinigame2
		}
	MaxLeftToggle := false
	MaxRightToggle := false
	if (FoundBar)
		{
		AtLeastFindWhiteBar := true
		BarX := RunLeft+(RunWidth/2)
		if (BarX > FishX)
			{
			MoveHudBarSpan(RunLeft, RunWidth)
			Difference := (BarX-FishX)*ResolutionScaling*StableLeftMultiplier
			CounterDifference := Difference/StableLeftDivision
			send {lbutton up}
			if (DirectionalToggle == "Right")
				{
				MgSleep(AnkleBreakDelay)
				AnkleBreakDelay := 0
				}
			else
				{
				AnkleBreakDelay := AnkleBreakDelay+(Difference-CounterDifference)*LeftAnkleBreakMultiplier
				SideDelay := AnkleBreakDelay/LeftAnkleBreakMultiplier*SideBarWaitMultiplier
				}
			SleepTrack(Difference, "Left", false)
			CounterDifference := CounterDifference*HeldFraction
			gosub, CaptureFishBar
			FishX := GetFishPos()
			if (UiHandsOff(true))
				goto BarMinigame2
			if (FishX < MaxLeftBar)
				goto BarMinigame2
			send {lbutton down}
			MgSleep(CounterDifference)
			gosub, StabilizeBurst
			DirectionalToggle := "Left"
			}
		else
			{
			MoveHudBarSpan(RunLeft, RunWidth)
			Difference := (FishX-BarX)*ResolutionScaling*StableRightMultiplier
			CounterDifference := Difference/StableRightDivision
			send {lbutton down}
			if (DirectionalToggle == "Left")
				{
				MgSleep(AnkleBreakDelay)
				AnkleBreakDelay := 0
				}
			else
				{
				AnkleBreakDelay := AnkleBreakDelay+(Difference-CounterDifference)*RightAnkleBreakMultiplier
				SideDelay := AnkleBreakDelay/RightAnkleBreakMultiplier*SideBarWaitMultiplier
				}
			SleepTrack(Difference, "Right", false)
			CounterDifference := CounterDifference*HeldFraction
			gosub, CaptureFishBar
			FishX := GetFishPos()
			if (UiHandsOff(true))
				goto BarMinigame2
			if (FishX > MaxRightBar)
				goto BarMinigame2
			send {lbutton up}
			MgSleep(CounterDifference)
			gosub, StabilizeBurst
			DirectionalToggle := "Right"
			}
		}
	else
		{
		Tip(9, "Bar NOT FOUND")
		if (AtLeastFindWhiteBar == false)
			{
			if (FishLineVisible() or FindArrowX() >= 0)
				{
				send {lbutton down}
				send {lbutton up}
				}
			goto BarMinigame2
			}

		ArrowX := FindArrowX()
		if (ArrowX < 0)
			ArrowX := FindColorX(0x878584, ArrowColorTolerance)
		if (ArrowX < 0)
			goto BarMinigame2
		if (ArrowX > FishX)
			{
			MoveHudBarC(ArrowX)
			Difference := HalfBarSize*UnstableLeftMultiplier
			CounterDifference := Difference/UnstableLeftDivision
			send {lbutton up}
			if (DirectionalToggle == "Right")
				{
				MgSleep(AnkleBreakDelay)
				AnkleBreakDelay := 0
				}
			else
				{
				AnkleBreakDelay := AnkleBreakDelay+(Difference-CounterDifference)*LeftAnkleBreakMultiplier
				SideDelay := AnkleBreakDelay/LeftAnkleBreakMultiplier*SideBarWaitMultiplier
				}
			SleepTrack(Difference, "Left", true)
			CounterDifference := CounterDifference*HeldFraction
			gosub, CaptureFishBar
			FishX := GetFishPos()
			if (UiHandsOff(true))
				goto BarMinigame2
			if (FishX < MaxLeftBar)
				goto BarMinigame2
			send {lbutton down}
			MgSleep(CounterDifference)
			gosub, StabilizeBurst
			DirectionalToggle := "Left"
			}
		else
			{
			MoveHudBarC(ArrowX)
			Difference := HalfBarSize*UnstableRightMultiplier
			CounterDifference := Difference/UnstableRightDivision
			send {lbutton down}
			if (DirectionalToggle == "Left")
				{
				MgSleep(AnkleBreakDelay)
				AnkleBreakDelay := 0
				}
			else
				{
				AnkleBreakDelay := AnkleBreakDelay+(Difference-CounterDifference)*RightAnkleBreakMultiplier
				SideDelay := AnkleBreakDelay/RightAnkleBreakMultiplier*SideBarWaitMultiplier
				}
			SleepTrack(Difference, "Right", true)
			CounterDifference := CounterDifference*HeldFraction
			gosub, CaptureFishBar
			FishX := GetFishPos()
			if (UiHandsOff(true))
				goto BarMinigame2
			if (FishX > MaxRightBar)
				goto BarMinigame2
			send {lbutton up}
			MgSleep(CounterDifference)
			gosub, StabilizeBurst
			DirectionalToggle := "Right"
			}
		}
	goto BarMinigame2
	}

BlindAcc := BlindAcc + DutyAvg
if (BlindAcc >= 1)
	{
	BlindAcc := BlindAcc - 1
	gosub, PrecisionHold
	}
else
	gosub, PrecisionRelease
goto BarMinigame2

BarPrecisionControl:

if (!FoundBar)
	{
	if (SpecialRod = "Castbound" and CastBlindN < 40)
		{
		CastBlindN := CastBlindN + 1
		NoteAcc := NoteAcc + DutyAvg
		if (NoteAcc >= 1)
			{
			NoteAcc := NoteAcc - 1
			WantDown := true
			}
		else
			WantDown := false
		goto PrecisionApply
		}
	if (SpecialRod = "Remembrance" or SpecialRod = "MiguRod" or SpecialRod = "Halibut Harpoon" or SpecialRod = "Tryhard Rod")
		{
		gosub, PrecisionRelease
		goto BarMinigame2
		}
	ArrowX := FindArrowX()
	if (ArrowX < 0)
		{
		gosub, PrecisionRelease
		goto BarMinigame2
		}
	MoveHudBarC(ArrowX)
	WantDown := (ArrowX > FishX) ? false : true
	goto PrecisionApply
	}

BarX := RunLeft + (RunWidth/2)
; self-tune score: how much of the fight the fish sits inside the bar (for Pinions Aria FishX is
;   the planner's target, the note or the fish: the score is how well the bar follows it)
if (BfTuneActive and FishX >= 0 and RunWidth > 8)
	{
	BfTrkN++
	if (Abs(FishX - BarX) <= RunWidth / 2)
		BfTrkIn++, BfTrkOutRun := 0
	else
		{
		; a slip: the fish out of the bar for 2 frames in a row (one alone can be a misread)
		BfTrkOutRun++
		if (BfTrkOutRun = 2)
			BfTrkSlip++
		}
	}
if (FishX >= 0 and RunWidth > 8)
	{
	BfTelFN++
	if (Abs(FishX - BarX) <= RunWidth / 2)
		BfTelFIn++
	}
CastBlindN := 0
MoveHudBarSpan(RunLeft, RunWidth)

; --- velocities -------------------------------------------------------------------------------
DllCall("QueryPerformanceCounter", "Int64*", tNowP)
if (PrevSampleT > 0)
	{
	dtP := (tNowP - PrevSampleT) / QpcFreq
	if (dtP > 0.0005)
		{
		rawBarVel := (BarX - PrevBarX) / dtP
		rawFishVel := (FishX - PrevFishX) / dtP
		if (Abs(FishX - PrevFishX) > 100)
			{
			rawFishVel := 0
			FishVel := 0
			}
		if (TargetIsNote)
			{
			rawFishVel := 0
			FishVel := 0
			}
		VsA := VelocitySmoothing
		if (SpecialRod = "Noiseform" and NoiseRate > 1 and VsA > 0 and VsA < 1)
			VsA := 1 - ((1 - VsA) ** NoiseRate)
		if (SpecialRod != "Noiseform" and VsA < 0.6)
			VsA := 0.6
		BarVel := VsA*rawBarVel + (1-VsA)*BarVel
		FishVel := VsA*rawFishVel + (1-VsA)*FishVel
		; every frame teaches Smart steering how this rod's bar moves (on or off)
		BfPhysLearn(tNowP / QpcFreq, BarX, PrecisionDown, RunWidth / 2)
		PrevBarX := BarX
		PrevFishX := FishX
		PrevSampleT := tNowP
		}
	}
else
	{
	PrevBarX := BarX
	PrevFishX := FishX
	PrevSampleT := tNowP
	}

PosError := BarX - FishX             
RelVel := BarVel - FishVel
if (SpecialRod = "Dreambreaker")
	DreamInvCheck(BarX, BarVel, PrecisionDown, RunWidth / 2)

SteadyTarget := (TargetIsNote and SpecialRod != "Halibut Harpoon")
; Smart steering: plays this rod with its learned movement when it is on and the rod is learned
if (BfSmartOn and !BfSmartOff and FishX >= 0 and RunWidth > 8 and !SteadyTarget
	and (SpecialRod = "None" or SpecialRod = "Halibut Harpoon") and BfSmartReady())
	{
	; the moment the fish slips out of the bar under it (2 frames), the usual steering takes this
	;   fight over: a wrong idea of the rod must never cost more than that
	BfSmartUsed := true
	BfSmartOutN := (Abs(FishX - BarX) > RunWidth / 2) ? BfSmartOutN + 1 : 0
	if (BfSmartOutN >= 2)
		{
		BfSmartOff := true
		BfLog("Smart steering let the fish slip - the usual steering plays the rest of this fight")
		}
	else
		{
		WantDown := BfSmartDecide(BarX, BarVel, FishX, FishVel, RunWidth, PrecisionDown)
		goto PrecisionApply
		}
	}
; Halibut Harpoon: a heavy bar whose presses show about 0.2 s late (measured from the recordings),
;   so steering by where the bar is now made it slide full left and full right over a still fish
if (SpecialRod = "Halibut Harpoon" and FishX >= 0 and RunWidth > 8)
	{
	WantDown := BfBrakeDecide(BarX, BarVel, FishX, PrecisionDown)
	goto PrecisionApply
	}

if (SpecialRod = "Noiseform")
	{
	StopDist := Abs(RelVel) * StoppingDistanceMultiplier * 0.04
	if (StopDist < CaptureW * 0.01)
		StopDist := CaptureW * 0.01
	if (StopDist > RunWidth * 0.5)
		StopDist := RunWidth * 0.5
	}
else
	StopDist := Abs(RelVel) * StoppingDistanceMultiplier
if (SteadyTarget and SpecialRod != "Noiseform")
	StopDist := StopDist * 1.6

; --- reachable span ---------------------------------------------------------------------------
HalfW := RunWidth/2
MinReach := FishBarLeft + HalfW
MaxReach := FishBarRight - HalfW
CtrRs := (ResolutionScaling > 0) ? ResolutionScaling : 1
CtrZoneE := 36 / CtrRs
if (CtrZoneE > RunWidth * 0.35)
	CtrZoneE := RunWidth * 0.35
CtrZoneV := 120 / CtrRs
CtrHold := (SpecialRod != "Requiem" and !SteadyTarget
	and Abs(PosError) <= CtrZoneE and Abs(RelVel) <= CtrZoneV)
if (SpecialRod = "Noiseform" and (FishX < RunLeft or FishX > RunLeft + RunWidth))
	{
	if (NoiseFishFresh)
		NoiseStaleN := 0
	NoiseStuckN := 0
	NoiseStuckRel := 0
	NoiseLastBarX := Round(BarX)
	}


if (SpecialRod = "Castbound" and CastStatic
	and RunLeft > FishBarLeft + 2 and (RunLeft + RunWidth) < FishBarRight - 2
	and Abs(PosError) <= RunWidth * 0.5)
	{
	NoteAcc := NoteAcc + 0.5
	if (NoteAcc >= 1)
		{
		NoteAcc := NoteAcc - 1
		WantDown := true
		}
	else
		WantDown := false
	}
else if (FishX < MinReach)
	{
	WantDown := false
	}
else if (FishX > MaxReach)
	{
	WantDown := true
	}
else if (CtrHold)
	{
	CtrKp := 0.0122 * CtrRs
	CtrKd := 0.00488 * CtrRs
	if (dtP > 0 and dtP < 0.1)
		{
		CtrBias := CtrBias - (0.25 * CtrKp * PosError * dtP)
		if (CtrBias > 0.2)
			CtrBias := 0.2
		if (CtrBias < -0.2)
			CtrBias := -0.2
		}
	CtrDuty := 0.463 + CtrBias - (CtrKp * PosError) - (CtrKd * RelVel)
	if (CtrDuty < 0)
		CtrDuty := 0
	if (CtrDuty > 1)
		CtrDuty := 1
	CtrAcc := CtrAcc + CtrDuty
	if (CtrAcc >= 1)
		{
		CtrAcc := CtrAcc - 1
		WantDown := true
		}
	else
		WantDown := false
	}
else if (SpecialRod = "Castbound")
	{
	CastSdm := StoppingDistanceMultiplier
	if (CastSdm <= 0)
		CastSdm := 3.0
	CastStopA := 1000.0 * (3.0 / CastSdm)
	CastSigma := PosError + ((RelVel * Abs(RelVel)) / (2 * CastStopA))
	CastDead := RunWidth * 0.02
	if (CastDead < 2)
		CastDead := 2
	if (CastSigma > CastDead)
		WantDown := false
	else if (CastSigma < -CastDead)
		WantDown := true
	else
		WantDown := PrecisionDown
	}
else if (FishX >= RunLeft and FishX <= (RunLeft + RunWidth))
	{
	if (SpecialRod = "Noiseform")
		{
		if (NoiseFishFresh)
			NoiseStaleN := 0
		else
			NoiseStaleN := NoiseStaleN + 1
		if (PrecisionDown and Abs(Round(BarX) - NoiseLastBarX) <= 2 and Abs(PosError) > 100)
			NoiseStuckN := NoiseStuckN + 1
		else if (Abs(Round(BarX) - NoiseLastBarX) > 2)
			{
			NoiseStuckN := 0
			NoiseLastBarX := Round(BarX)
			}
		if (NoiseStuckN >= NoiseN6 and !PrecisionDown)
			{
			NoiseStuckRel := NoiseStuckRel + 1
			if (NoiseStuckRel >= 12)
				{
				NoiseStuckN := 0
				NoiseStuckRel := 0
				NoiseLastBarX := Round(BarX)
				}
			}
		else
			NoiseStuckRel := 0
		ZoneSlack := 0
		if (NoiseZoneTgt >= 0)
			ZoneSlack := Round(CaptureW * 0.030)
		if (NoiseZoneTgt >= 0 and ZoneSlack > 0 and Abs(PosError) <= ZoneSlack)
			NoiseOnZoneN := NoiseOnZoneN + 1
		else
			NoiseOnZoneN := 0
		if (ZoneSlack > 0 and Abs(PosError) <= ZoneSlack)
			WantDown := ((PosError + (RelVel * 0.12)) > 0) ? false : true
		else
			{
			ControlOut := Kp*PosError + Kd*RelVel*0.60
			WantDown := (ControlOut > 0) ? false : true
			}
		}
	else if (SteadyTarget and Abs(PosError) <= NoteHoldZone(RunWidth))
		{
		NoteDuty := DutyAvg - (PosError / (NoteHoldZone(RunWidth) * 5.4)) - (BarVel * 0.0016)
		if (NoteDuty < 0)
			NoteDuty := 0
		if (NoteDuty > 1)
			NoteDuty := 1
		NoteAcc := NoteAcc + NoteDuty
		if (NoteAcc >= 1)
			{
			NoteAcc := NoteAcc - 1
			WantDown := true
			}
		else
			WantDown := false
		}
	else if (PosError < -StopDist)
		WantDown := true
	else if (PosError > StopDist)
		WantDown := false
	else
		{
		NoteAcc := 0
		CtrLook := (Kp > 0) ? (Kd / Kp) : 0.12
		if (CtrLook < 0.02)
			CtrLook := 0.02
		CtrMax := SteadyTarget ? 0.25 : 1.50
		if (CtrLook > CtrMax)
			CtrLook := CtrMax
		WantDown := ((PosError + (RelVel * CtrLook)) > 0) ? false : true
		}
	}
else
	{
	if (SpecialRod = "Noiseform")
		ControlOut := Kp*PosError + Kd*RelVel*0.60
	else if (SteadyTarget)
		{
		OutLook := (Kp > 0) ? (Kd / Kp) : 0.12
		if (OutLook < 0.02)
			OutLook := 0.02
		if (OutLook > 0.25)
			OutLook := 0.25
		ControlOut := Kp * (PosError + (RelVel * OutLook))
		}
	else
		ControlOut := Kp*PosError + Kd*RelVel
	WantDown := (ControlOut > 0) ? false : true
	}

PrecisionApply:
if (SpecialRod = "Noiseform" and WantDown and !PrecisionDown and NoiseFoundStreak < NoiseN6)
	WantDown := false
if (SpecialRod = "Noiseform" and NoiseStuckN >= NoiseN6)
	WantDown := false
if (SpecialRod = "Noiseform" and WantDown and !PrecisionDown and NoiseStaleN >= NoiseN6
	and !(NoiseZoneTgt >= 0 and NoiseZOK))
	{
	NoiseStaleBlk := NoiseStaleBlk + 1
	if (NoiseStaleBlk < NoiseN15)
		WantDown := false
	else
		NoiseStaleBlk := 0
	}
else
	NoiseStaleBlk := 0
if (SpecialRod = "Dreambreaker" and DreamInv)
	WantDown := !WantDown
if (WantDown)
	gosub, PrecisionHold
else
	gosub, PrecisionRelease
goto BarMinigame2

PrecisionHold:
if (!PrecisionDown)
	{
	if (SpecialRod = "Requiem" and ReelMinRelease > 0 and PrecisionUpAt)
		{
		DllCall("QueryPerformanceCounter", "Int64*", ReelNow)
		if (((ReelNow - PrecisionUpAt) * 1000.0 / QpcFreq) < ReelMinRelease)
			return
		}
	send {lbutton down}
	PrecisionDown := true
	DllCall("QueryPerformanceCounter", "Int64*", PrecisionDownAt)
	PrecisionResendAt := PrecisionDownAt
	return
	}
DllCall("QueryPerformanceCounter", "Int64*", ReelNow)
if (!GetKeyState("LButton") or ((ReelNow - PrecisionResendAt) * 1000.0 / QpcFreq) >= 400)
	{
	send {lbutton down}
	PrecisionResendAt := ReelNow
	}
return

PrecisionRelease:
if (PrecisionDown)
	{
	if (SpecialRod = "Requiem" and ReelMinHold > 0 and PrecisionDownAt)
		{
		DllCall("QueryPerformanceCounter", "Int64*", ReelNow)
		if (((ReelNow - PrecisionDownAt) * 1000.0 / QpcFreq) < ReelMinHold)
			return
		}
	send {lbutton up}
	PrecisionDown := false
	DllCall("QueryPerformanceCounter", "Int64*", PrecisionUpAt)
	return
	}
if (GetKeyState("LButton"))
	send {lbutton up}
return

StabilizeBurst:
if (SpecialRod = "Requiem")
	return
gosub, CaptureFishBar
if (!BarPresent() and !FishLineVisible() and FindArrowX() < 0)
	return
if (UiHandsOff(true))
	return
loop, %StabilizerLoop%
	{
	send {lbutton down}
	send {lbutton up}
	}
return

;====================================================================================================;

BarMinigameOver:
; a rod whose bar is found but then lost fight after fight has a look BlueFisch doesn't know (its
;   colours match parts of the minigame that aren't the bar): the second time in a row, a
;   picture goes to the vision AI to learn its colours (diagnostic data Full), as when the bar
;   isn't found at all. Only a fight that went wrong counts - over in a moment, or the bar mostly
;   off the fish. A fight played well whose bar goes at the end (a catch the track edges missed,
;   seen with the Halibut Harpoon) resets the count instead. (A normal catch ends as "uigone"
;   when the track edges are read, and the picture is only taken while the track is on screen.)
BfBarLostBad := (BfTelFN < 40 or BfTelFIn * 100 / BfTelFN < 60)
if (MgOverWhy = "barlost" and FishingMethod = "Rod" and BfBarLostBad)
	{
	BfBarLostRun := (BfBarLostRod = BfRodName) ? BfBarLostRun + 1 : 1
	BfBarLostRod := BfRodName
	if (BfBarLostRun >= 2)
		BfShotMaybe("bar lost")
	}
else if (MgOverWhy != "forcereset")
	BfBarLostRun := 0
NoFishAt := 0
BarLiveL := -1
BarLiveR := -1
BarLiveMiss := 0
BarWLive := -1
BarLiveOnlyAt := 0
NoFishAt := 0
if (!MgCastCharged and GetKeyState("LButton"))
	gosub, CastChargeCheck
send {lbutton up}
send {rbutton up}
PrecisionDown := false
MgInPlay := false
BfLog("Rod minigame over (" . (MgOverWhy = "" ? "bar gone" : MgOverWhy) . ")")
if (SpecialRod = "Pinions Aria")
	BfPnFightEnd()
if (BfWatch)
	BfWatchFightEnd()
BfRecEnd(MgOverWhy)
BfTelFightSum(MgOverWhy, BfTelFN, BfTelFIn)
; for the pop-up check that follows: how well this fight went
BfLastOn := (BfTelFN >= 40) ? BfTelFIn * 100 / BfTelFN : -1
BfLastSecs := BfFightT ? (A_TickCount - BfFightT) / 1000 : 0
BfLastWhy := MgOverWhy
BfTuneFinish(MgOverWhy)
BfPhysSave()
BfTelFight(MgOverWhy, BfTelFN, BfTelFIn)
BfTelFN := 0, BfTelFIn := 0
BfTelCatch("Rod")
BfAddCatch("Rod", BfFightT ? (A_TickCount - BfFightT) / 1000 : 0)
; read the hotbar again now and then, in case the rod was swapped
BfRodCatches := BfRodCatches + 1
if (BfRodCatches >= 25)
	BfRodNeedDetect := true
BfWatchT := A_TickCount
BfWatchKicks := 0
WhCatches := WhCatches + 1
PnlNoteCatch()
KbCatches := KbCatches + 1
WhLastCatchTick := A_TickCount
WhStalled := false
if (WebhookOnCatch)
	WhEvent("catch")
settimer, BarCalculationFailsafe, off
send {lbutton up}
send {rbutton up}
if (MgCastCharged)
	{
	MgCastCharged := false
	if (RodSlotKey != "")
		ForceReEquip := true
	}

Tip(10, "")
Tip(11, "")
Tip(12, "")
Tip(13, "")
Tip(15, "")
gosub, HideHud
sleep %RestartDelay%
goto RestartMacro

;====================================================================================================;
;
;   SPEAR & HARPOON GUN
;
;   Spear    Equip a spear, stand near fish you can see in the water and left-click. A click
;            near a fish may start the spear minigame; after that you alternate left and right
;            clicks to fill the progress bar before it drains. Rarer fish need faster clicking.
;
;   Harpoon  Hold right-click to aim, left-click to fire. The crosshair dot turns red when a
;            shot will hit a roaming fish. A hit starts the PULL minigame: "PULL" buttons pop
;            up around the screen and move. Clicking one adds progress, missing one (or letting
;            it expire) removes progress, so only buttons that are actually seen get clicked.
;
;====================================================================================================;

SpearStart:
SpToolEquip(SpearSlotKey)
if (!MacroRunning)
	goto Idle
SpDefaults(SpearBarColor, SpearBarTolerance, SpearAreaTopPct, SpearAreaBottomPct, SpCol, SpTol, SpTopP, SpBotP)
SpAreaTop := Round(WindowHeight * ClampPct(SpTopP, 0, 99) / 100)
SpAreaBottom := Round(WindowHeight * ClampPct(SpBotP, 1, 100) / 100) - 1
; the bar only spans the middle of the screen; the weather icons bottom-right are white too
SpAreaLeft := Round(WindowWidth * ClampPct(SpearAreaLeftPct, 0, 99) / 100)
SpAreaRight := Round(WindowWidth * ClampPct(SpearAreaRightPct, 1, 100) / 100) - 1
if (SpAreaRight <= SpAreaLeft)
	SpAreaRight := SpAreaLeft + 1
if (SpAreaBottom <= SpAreaTop)
	SpAreaBottom := SpAreaTop + 1
SpDetect := (ColCount(SpCol) > 0)
SpCps := SpearCPS + 0
if (SpCps < 1)
	SpCps := 12
if (SpCps > 60)
	SpCps := 60
SpGapQ := QpcFreq / SpCps
SpHold := SpearHoldMs + 0
if (SpHold < 1)
	SpHold := 1
if (SpHold > 1000 / SpCps - 2)
	SpHold := 1000 / SpCps - 2
if (SpHold < 1)
	SpHold := 1
SpNextCheck := 0
SpNextQ := 0
SpInGame := false
SpSeenN := 0
SpLastSeen := 0
SpGameStart := 0
SpUseRight := false
; profiles saved with the old 600 ms default ended minigames too eagerly
SpGrace := (SpearEndGrace < 1000) ? 1000 : SpearEndGrace
Tip(7, "Current Task: Spear fishing")
if (SpearPrime and !SpDetect)
	{
	Tip(9, "Prime mode needs the spear minigame colour - set it in the Spear / Harpoon tab")
	MacroRunning := false
	goto Idle
	}
if (SpDetect)
	Tip(9, "")
else
	Tip(9, "Spear minigame colour not set - left-clicking only (no right-clicks)")
if (SpearPrime)
	Tip(7, "Current Task: Spear - primed")

SpearLoop:
if (!MacroRunning)
	goto Idle
if (SwitchPending != "" and !SpInGame)
	goto MethodSwitch
; Looking for the minigame colour costs a screen search, so during a minigame it is only
; done every 150 ms and the clicks in between run at the full rate.
if (SpDetect and (!SpInGame or A_TickCount >= SpNextCheck))
	{
	SpNextCheck := A_TickCount + 150
	SpSee := SpFindBlob(SpCol, SpTol, SpAreaLeft, SpAreaTop, SpAreaRight, SpAreaBottom, 30, 20, SpBX, SpBY)
	if (SpSee)
		{
		SpSeenN++
		SpLastSeen := A_TickCount
		if (!SpInGame and SpSeenN >= 2)
			{
			SpInGame := true
			SpGameStart := A_TickCount
			SpNextQ := 0
			Tip(8, "Action: Spear minigame - alternating clicks " . SpCps . "/s")
			}
		}
	else
		{
		SpSeenN := 0
		; the white block can blink, dim or be covered for a moment; while the bar's black
		; track is still on screen the minigame is not over
		if (SpInGame and SpTrackSeen(SpAreaLeft, SpAreaRight))
			SpLastSeen := A_TickCount
		if (SpInGame and (A_TickCount - SpLastSeen) > SpGrace)
			{
			SpInGame := false
			if ((SpLastSeen - SpGameStart) >= 300)
				gosub, SpCountCatch
			Tip(8, "Action: Spear minigame over")
			if (SpearPrime)
				{
				; primed again for the next strike, until the player presses Start/Stop
				Tip(7, "Current Task: Spear - primed")
				sleep %SpearCooldown%
				goto SpearLoop
				}
			sleep %SpearCooldown%
			goto SpearLoop
			}
		}
	}
if (!MacroRunning)
	goto Idle
if (!WinActive("ahk_id " . RobloxHwnd) or BfTyping())
	{
	sleep 50
	goto SpearLoop
	}
SpIdle := (SpDetect and !SpInGame and !SpSee)
if (SpIdle and SpearPrime)
	{
	; primed: no clicks at all until the player's own strike starts a minigame
	Tip(8, "Action: Primed - strike a fish yourself")
	sleep 30
	goto SpearLoop
	}
if (SpIdle)
	{
	; waiting for a fish: a single left-click is the strike
	send {lbutton down}
	PreciseSleep(SpHold)
	send {lbutton up}
	SpUseRight := true
	Tip(8, "Action: Striking - waiting for a fish")
	sleep %SpearIdleDelay%
	goto SpearLoop
	}
; minigame: alternate left and right on a steady high-resolution clock
DllCall("QueryPerformanceCounter", "Int64*", SpQ)
if (SpNextQ > SpQ)
	PreciseSleep((SpNextQ - SpQ) * 1000 / QpcFreq)
DllCall("QueryPerformanceCounter", "Int64*", SpQ)
SpNextQ := (SpNextQ > 0 and SpQ - SpNextQ < SpGapQ) ? SpNextQ + SpGapQ : SpQ + SpGapQ
if (SpUseRight and SpDetect)
	{
	send {rbutton down}
	PreciseSleep(SpHold)
	send {rbutton up}
	}
else
	{
	send {lbutton down}
	PreciseSleep(SpHold)
	send {lbutton up}
	}
SpUseRight := !SpUseRight
goto SpearLoop

;----------------------------------------------------------------------------------------------------

HarpoonStart:
SpToolEquip(HarpoonSlotKey)
if (!MacroRunning)
	goto Idle
HpLastFire := 0
HpCanPull := true
Tip(7, "Current Task: Harpoon - waiting for a fish")
if (HpCanPull)
	Tip(9, "")
else
	Tip(9, "PULL button colour not set - the PULL minigame can't be played")

; The harpoon never moves the camera or the mouse while waiting. Park the cursor where fish
; swim past: when one is under it the cursor dot turns red and (in Red dot mode) it fires.
HarpoonAimLoop:
if (!MacroRunning)
	goto Idle
if (SwitchPending != "")
	goto MethodSwitch
if (HpCanPull and HpFindPull(HpPX, HpPY))
	goto HarpoonPullGame
if (HarpoonFireMode = "Manual")
	{
	Tip(8, "Action: Click a fish yourself - the macro plays PULL")
	sleep 25
	goto HarpoonAimLoop
	}
HpShoot := false
if ((A_TickCount - HpLastFire) >= HarpoonReload and WinActive("ahk_id " . RobloxHwnd))
	{
	if (HarpoonFireMode = "Timed")
		HpShoot := ((A_TickCount - HpLastFire) >= HarpoonTimedEvery)
	else
		{
		MouseGetPos, HpMX, HpMY
		HpShoot := HpDotRed(HarpoonDotColor, HarpoonDotTolerance, HarpoonDotRadius, HpMX, HpMY)
		}
	}
if (HpShoot)
	{
	Tip(8, "Action: Fire!")
	send {lbutton down}
	sleep 40
	send {lbutton up}
	HpLastFire := A_TickCount
	if (HpCanPull)
		{
		HpWaitEnd := A_TickCount + HarpoonHitWait
		while (MacroRunning and A_TickCount < HpWaitEnd)
			{
			if (HpFindPull(HpPX, HpPY))
				goto HarpoonPullGame
			sleep 30
			}
		Tip(8, "Action: No hit - reloading")
		}
	goto HarpoonAimLoop
	}
Tip(8, (HarpoonFireMode = "Timed") ? "Action: Reloading" : "Action: Waiting for a fish under the cursor")
sleep 25
goto HarpoonAimLoop

HarpoonPullGame:
MouseGetPos, HpHomeX, HpHomeY
Tip(7, "Current Task: Harpoon - PULL minigame")
HpPulls := 0
HpLastSeen := A_TickCount
HpGameStart := A_TickCount
HpNear := Round(120 * WindowHeight / 1080)

HarpoonPullLoop:
if (!MacroRunning)
	goto Idle
; 90 s cap: something in the world with the PULL colour must not keep the macro clicking forever
if ((A_TickCount - HpGameStart) > 90000)
	goto HarpoonPullDone
if (HpFindPull(HpPX, HpPY))
	{
	HpLastSeen := A_TickCount
	if (HarpoonPullLead > 0)
		{
		HpT1 := A_TickCount
		sleep 15
		if (HpFindPull(HpQX, HpQY))
			{
			HpDt := A_TickCount - HpT1
			if (HpDt < 1)
				HpDt := 1
			if (Abs(HpQX - HpPX) + Abs(HpQY - HpPY) < HpNear)
				{
				HpLeadX := Round(HpQX + (HpQX - HpPX) / HpDt * HarpoonPullLead)
				HpLeadY := Round(HpQY + (HpQY - HpPY) / HpDt * HarpoonPullLead)
				HpPX := HpLeadX
				HpPY := HpLeadY
				}
			else
				{
				HpPX := HpQX
				HpPY := HpQY
				}
			}
		}
	if (!MacroRunning)
		goto Idle
	if (!WinActive("ahk_id " . RobloxHwnd))
		{
		sleep 50
		goto HarpoonPullLoop
		}
	MouseMove, HpPX, HpPY, 0
	sleep 12
	send {lbutton down}
	sleep 25
	send {lbutton up}
	HpPulls++
	Tip(8, "Action: PULL clicked (" . HpPulls . ")")
	sleep %HarpoonPullCooldown%
	goto HarpoonPullLoop
	}
if ((A_TickCount - HpLastSeen) < HarpoonPullEnd)
	{
	sleep 15
	goto HarpoonPullLoop
	}

HarpoonPullDone:
if (HpPulls > 0)
	gosub, SpCountCatch
Tip(8, "Action: PULL minigame over")
MouseMove, HpHomeX, HpHomeY, 0
sleep %RestartDelay%
goto HarpoonAimLoop

;----------------------------------------------------------------------------------------------------

SpCountCatch:
BfLog(FishingMethod . " minigame finished")
BfTelCatch(FishingMethod)
BfAddCatch(FishingMethod, (FishingMethod = "Spear") ? (SpLastSeen - SpGameStart) / 1000 : (A_TickCount - HpGameStart) / 1000)
WhCatches := WhCatches + 1
PnlNoteCatch()
WhLastCatchTick := A_TickCount
WhStalled := false
if (WebhookOnCatch)
	WhEvent("catch")
Tip(9, "Minigames finished: " . WhCatches)
return

; The spear minigame uses the same bottom bar as the rod minigame: a black track with a bright
; white (0xF1F1F1) block, about 84-87 % down the screen. That block is the built-in detection.
; Profiles saved before these defaults existed (blank colour, whole-screen area) get them too.
SpDefaults(col, tol, top, bot, ByRef oCol, ByRef oTol, ByRef oTop, ByRef oBot) {
	blank := (ColCount(col) < 1)
	oCol := blank ? "0xF1F1F1" : col
	oTol := (blank and tol = 12) ? 8 : tol
	if (top = 0 and bot = 100)
		{
		top := 83
		bot := 89
		}
	oTop := top
	oBot := bot
}

; True while the spear/rod minigame bar's black track is on screen: a long run of near-black,
; neutral pixels across the middle of the screen at the bar's height (the white block splits
; it, but each side is still hundreds of pixels long; nothing else there comes close).
SpTrackSeen(x1, x2) {
	global pSpBits, SpStride, WindowHeight
	w := x2 - x1 + 1
	y0 := Round(WindowHeight * 0.835)
	h := Round(WindowHeight * 0.05)
	if (w < 50 or h < 4 or !SpCap(x1, y0, w, h))
		return false
	need := Round(150 * WindowHeight / 1080)
	for i, f in [0.25, 0.45, 0.65]
		{
		base := Round(h * f) * SpStride
		run := 0
		x := 0
		while (x < w)
			{
			v := NumGet(pSpBits + base + x * 4, 0, "UInt")
			b := v & 0xFF
			g := (v >> 8) & 0xFF
			r := (v >> 16) & 0xFF
			hi := (r > g) ? ((r > b) ? r : b) : ((g > b) ? g : b)
			lo := (r < g) ? ((r < b) ? r : b) : ((g < b) ? g : b)
			if (hi <= 0x16 and hi - lo <= 8)
				{
				run += 2
				if (run >= need)
					return true
				}
			else
				run := 0
			x += 2
			}
		}
	return false
}

SpToolEquip(k) {
	global BagSlotKey
	if (k = "")
		return
	send {lbutton up}
	send {rbutton up}
	sleep 120
	if (BagSlotKey != "" and BagSlotKey != k)
		{
		send {%BagSlotKey%}
		sleep 400
		}
	send {%k%}
	sleep 600
}

; Grabs a client-area rectangle into a reusable 32-bit DIB (pSpBits, row stride SpStride).
SpCap(x, y, w, h) {
	global hSpMemDC, hSpScreenDC, hSpBM, pSpBits, SpCapW, SpCapH, SpStride, RobloxHwnd
	if (w < 1 or h < 1 or !RobloxHwnd)
		return false
	if (!hSpMemDC or w > SpCapW or h > SpCapH)
		{
		nw := (w > SpCapW) ? w : SpCapW
		nh := (h > SpCapH) ? h : SpCapH
		if (hSpMemDC)
			{
			DllCall("DeleteDC", "Ptr", hSpMemDC)
			DllCall("DeleteObject", "Ptr", hSpBM)
			DllCall("ReleaseDC", "Ptr", 0, "Ptr", hSpScreenDC)
			hSpMemDC := 0
			}
		hSpScreenDC := DllCall("GetDC", "Ptr", 0, "Ptr")
		hSpMemDC := DllCall("CreateCompatibleDC", "Ptr", hSpScreenDC, "Ptr")
		VarSetCapacity(SpBMI, 40, 0)
		NumPut(40, SpBMI, 0, "UInt")
		NumPut(nw, SpBMI, 4, "Int")
		NumPut(-nh, SpBMI, 8, "Int")
		NumPut(1, SpBMI, 12, "UShort")
		NumPut(32, SpBMI, 14, "UShort")
		NumPut(0, SpBMI, 16, "UInt")
		hSpBM := DllCall("CreateDIBSection", "Ptr", hSpScreenDC, "Ptr", &SpBMI, "UInt", 0, "Ptr*", pSpBits, "Ptr", 0, "UInt", 0, "Ptr")
		if (!hSpBM)
			{
			DllCall("DeleteDC", "Ptr", hSpMemDC)
			DllCall("ReleaseDC", "Ptr", 0, "Ptr", hSpScreenDC)
			hSpMemDC := 0
			SpCapW := 0
			SpCapH := 0
			return false
			}
		DllCall("SelectObject", "Ptr", hSpMemDC, "Ptr", hSpBM)
		SpCapW := nw
		SpCapH := nh
		SpStride := nw * 4
		}
	RobloxClientRect(RobloxHwnd, sox, soy)
	DllCall("BitBlt", "Ptr", hSpMemDC, "Int", 0, "Int", 0, "Int", w, "Int", h
		, "Ptr", hSpScreenDC, "Int", sox + x, "Int", soy + y, "UInt", 0x00CC0020)
	return true
}

; Finds a solid patch of any colour in `list` inside the client rectangle x1,y1 - x2,y2.
; PixelSearch gives the top-most matching pixel; the patch under it is then traced row by row
; so the click lands on its middle instead of its edge. Specks smaller than minW x minH (at
; 1080p, scaled to the window) are skipped. cx, cy come back in client coordinates.
SpFindBlob(list, tol, x1, y1, x2, y2, minW, minH, ByRef cx, ByRef cy) {
	global pSpBits, SpStride, WindowWidth, WindowHeight, PnlRX2, PnlRY2
	o := ColorListParse(list)
	if (o.n < 1)
		return false
	sc := WindowHeight / 1080.0
	if (sc < 0.4)
		sc := 0.4
	bwMax := Round(300 * sc)
	bhMax := Round(180 * sc)
	reach := Round(24 * sc)
	maxGap := Round(8 * sc)
	sy := y1
	tries := 0
	while (tries < 6 and sy <= y2)
		{
		tries++
		topX := -1
		topY := -1
		i := 1
		while (i <= o.n)
			{
			col := (o.r[i] << 16) | (o.g[i] << 8) | o.b[i]
			PixelSearch, hx, hy, x1, sy, x2, y2, col, tol, Fast RGB
			if (!ErrorLevel and (topY < 0 or hy < topY))
				{
				topX := hx
				topY := hy
				}
			i++
			}
		if (topY < 0)
			return false
		if (PnlCovers(topX, topY))
			{
			; that hit is the BlueFisch panel itself - look beside it, then below it
			pBot := (PnlRY2 < y2) ? PnlRY2 : y2
			topX := -1
			topY := -1
			if (PnlRX2 + 1 <= x2)
				{
				i := 1
				while (i <= o.n)
					{
					col := (o.r[i] << 16) | (o.g[i] << 8) | o.b[i]
					PixelSearch, hx, hy, PnlRX2 + 1, sy, x2, pBot, col, tol, Fast RGB
					if (!ErrorLevel and (topY < 0 or hy < topY))
						{
						topX := hx
						topY := hy
						}
					i++
					}
				}
			if (topY < 0)
				{
				sy := pBot + 1
				continue
				}
			}
		bx0 := topX - (bwMax // 2)
		if (bx0 < 0)
			bx0 := 0
		bw := WindowWidth - bx0
		if (bw > bwMax)
			bw := bwMax
		bh := WindowHeight - topY
		if (bh > bhMax)
			bh := bhMax
		if (bw < 1 or bh < 1 or !SpCap(bx0, topY, bw, bh))
			return false
		l := topX - bx0
		r := l
		mnX := l
		mxX := l
		bot := 0
		gap := 0
		row := 0
		while (row < bh)
			{
			a := l - reach
			b := r + reach
			if (a < 0)
				a := 0
			if (b > bw - 1)
				b := bw - 1
			sl := -1
			sr := -1
			base := row * SpStride
			x := a
			while (x <= b)
				{
				if (ColorListHitPx(o, NumGet(pSpBits + 0, base + x * 4, "UInt"), tol))
					{
					if (sl < 0)
						sl := x
					sr := x
					}
				x += 2
				}
			if (sl < 0)
				{
				gap += 2
				if (gap > maxGap)
					break
				}
			else
				{
				gap := 0
				l := sl
				r := sr
				if (sl < mnX)
					mnX := sl
				if (sr > mxX)
					mxX := sr
				bot := row
				}
			row += 2
			}
		if ((mxX - mnX + 1) >= minW * sc and (bot + 1) >= minH * sc)
			{
			cx := bx0 + ((mnX + mxX) // 2)
			cy := topY + (bot // 2)
			return true
			}
		sy := topY + 2
		}
	return false
}

; The PULL button is a dark translucent disc (~0x252120) about 125 px across at 1080p, with a
; grey ring and white "PULL!" text. Dark pixels are common in game (outfits, pets, caves), so a
; disc only counts when it is the right size and shape, is dark all round at 80 % of its
; radius, is NOT dark at 135 %, and has white text in the middle.
; The screen is grabbed once, then every 6th row/column is scanned with the native pixel
; finder for runs of dark pixels, which are grouped into boxes.
HpFindPull(ByRef cx, ByRef cy) {
	global pSpBits, SpStride, WindowWidth, WindowHeight, HarpoonPullColor, HarpoonPullTolerance
	static prm, prmI, lastKey := ""
	col := (ColCount(HarpoonPullColor) > 0) ? HarpoonPullColor : "0x252120"
	tol := (HarpoonPullTolerance > 0) ? HarpoonPullTolerance : 14
	if (col . "|" . tol != lastKey)
		{
		PcSetPrm(prm, col, tol, 0, 0)
		PcSetPrm(prmI, col, tol, 0, 1)
		lastKey := col . "|" . tol
		}
	W := WindowWidth
	H := WindowHeight
	if (W < 200 or H < 200 or !SpCap(0, 0, W, H))
		return false
	o := ColorListParse(col)
	sc := H / 1080.0
	D := 125 * sc
	st := 6
	n := W // st
	active := []
	y := Round(H * 0.07)
	while (y < H + 3 * st)
		{
		; boxes that stopped growing are finished: check them (top of the screen first)
		keep := []
		for i, bx in active
			{
			if (bx.last < y - 2 * st)
				{
				if (HpDiscCheck(bx, st, D, W, H, o, tol, cx, cy))
					return true
				}
			else
				keep.Push(bx)
			}
		active := keep
		if (y >= H)
			{
			y += st
			continue
			}
		rowP := pSpBits + y * SpStride
		i := 0
		while (i < n)
			{
			k := PcFind(rowP + i * st * 4, n - i, st * 4, prm)
			if (k < 0)
				break
			s := i + k
			e := PcFind(rowP + s * st * 4, n - s, st * 4, prmI)
			e := (e < 0) ? n : s + e
			if (e - s >= 2)
				{
				rx0 := s * st
				rx1 := (e - 1) * st
				merged := false
				for j, bx in active
					{
					if (rx0 <= bx.x1 + st and rx1 >= bx.x0 - st)
						{
						bx.x0 := (rx0 < bx.x0) ? rx0 : bx.x0
						bx.x1 := (rx1 > bx.x1) ? rx1 : bx.x1
						bx.y1 := y
						bx.last := y
						merged := true
						break
						}
					}
				if (!merged)
					active.Push({x0: rx0, x1: rx1, y0: y, y1: y, last: y})
				}
			i := e + 1
			}
		y += st
		}
	return false
}

HpDiscCheck(bx, st, D, W, H, o, tol, ByRef cx, ByRef cy) {
	global pSpBits, SpStride
	bw := bx.x1 - bx.x0 + st
	bh := bx.y1 - bx.y0 + st
	if (bw < 0.55 * D or bh < 0.55 * D or bw > 2.2 * D or bh > 2.2 * D)
		return false
	if (bw > 1.4 * bh or bh > 1.4 * bw)
		return false
	mx := (bx.x0 + bx.x1) // 2
	my := (bx.y0 + bx.y1) // 2
	if (PnlCovers(mx, my))
		return false
	R := (bw + bh) / 4
	inN := 0
	outN := 0
	Loop, 8
		{
		a := (A_Index - 1) * 0.785398
		px := Round(mx + 0.8 * R * Cos(a))
		py := Round(my + 0.8 * R * Sin(a))
		if (px >= 0 and py >= 0 and px < W and py < H and ColorListHitPx(o, NumGet(pSpBits + py * SpStride + px * 4, 0, "UInt"), tol))
			inN++
		px := Round(mx + 1.35 * R * Cos(a))
		py := Round(my + 1.35 * R * Sin(a))
		if (px >= 0 and py >= 0 and px < W and py < H and ColorListHitPx(o, NumGet(pSpBits + py * SpStride + px * 4, 0, "UInt"), tol))
			outN++
		}
	if (inN < 6 or outN > 3)
		return false
	; white text across the middle
	whiteN := 0
	yy := Round(my - 0.25 * R)
	while (yy <= my + 0.25 * R and whiteN < 8)
		{
		xx := Round(mx - 0.75 * R)
		while (xx <= mx + 0.75 * R)
			{
			if (xx >= 0 and yy >= 0 and xx < W and yy < H)
				{
				v := NumGet(pSpBits + yy * SpStride + xx * 4, 0, "UInt")
				if ((v & 0xFF) >= 0xE6 and ((v >> 8) & 0xFF) >= 0xE6 and ((v >> 16) & 0xFF) >= 0xE6)
					whiteN++
				}
			xx += 2
			}
		yy += 2
		}
	if (whiteN < 8)
		return false
	cx := mx
	cy := my
	return true
}

; True when the crosshair dot at cx, cy is red (the game's "this shot will hit" signal).
; With no colour picked, any strongly red pixel counts.
HpDotRed(list, tol, rad, cx, cy) {
	global pSpBits, SpStride
	r := Round(rad)
	if (r < 1)
		r := 1
	if (r > 30)
		r := 30
	w := r * 2 + 1
	if (!SpCap(cx - r, cy - r, w, w))
		return false
	o := ColorListParse(list)
	hits := 0
	y := 0
	while (y < w)
		{
		x := 0
		while (x < w)
			{
			px := NumGet(pSpBits + 0, y * SpStride + x * 4, "UInt")
			if (o.n > 0)
				{
				if (ColorListHitPx(o, px, tol))
					hits++
				}
			else
				{
				pb := px & 0xFF
				pg := (px >> 8) & 0xFF
				pr := (px >> 16) & 0xFF
				if (pr >= 170 and pr - pg >= 90 and pr - pb >= 90)
					hits++
				}
			x++
			}
		y++
		}
	return (hits >= 2)
}

;====================================================================================================;


;====================================================================================================;
;
;   RELIABILITY
;     Problem log     every status change, catch, pause and recovery, time-stamped, kept in
;                     memory and written to Documents\BlueFisch\Logs\last-session.log
;     Problem report  F12 in Roblox (or the tray menu) saves a screenshot, the log and your
;                     settings into Documents\BlueFisch\Reports\<date time> and opens it
;     Watchdog        rod fishing stuck on the same step for minutes is reset automatically;
;                     three resets in a row without a catch stop the macro
;     Auto-calibrate  during a rod fight the bar and fish line are found by shape, and their
;                     exact colours on this screen are added to the colour lists if missing
;     Crash restart   Documents\BlueFisch\Runtime.ini tells the launcher whether BlueFisch
;                     closed on purpose; if it did not, the launcher starts it again
;
;====================================================================================================;

BfLog(msg, slot := 0) {
	global BfLogLines, BfLogSlotIdx, BfLogSlotT
	if (!IsObject(BfLogLines))
		{
		BfLogLines := []
		BfLogSlotIdx := {}
		BfLogSlotT := {}
		}
	FormatTime, ts, , HH:mm:ss
	ms := SubStr("00" . Mod(A_TickCount, 1000), -2)
	line := ts . "." . ms . "  " . msg
	; a status slot that changes several times a second (counters) overwrites its own last
	; line instead of flooding the log
	if (slot and BfLogSlotIdx.HasKey(slot) and BfLogSlotIdx[slot] = BfLogLines.MaxIndex()
		and A_TickCount - BfLogSlotT[slot] < 1000)
		BfLogLines[BfLogLines.MaxIndex()] := line
	else
		BfLogLines.Push(line)
	if (slot)
		{
		BfLogSlotIdx[slot] := BfLogLines.MaxIndex()
		BfLogSlotT[slot] := A_TickCount
		}
	if (BfLogLines.MaxIndex() > 1500)
		{
		BfLogLines.RemoveAt(1, 300)
		BfLogSlotIdx := {}
		}
}

BfLogText() {
	global BfLogLines
	out := ""
	if (IsObject(BfLogLines))
		for i, l in BfLogLines
			out .= l . "`r`n"
	return out
}

BfLogFlush:
if (!IsObject(BfLogLines) or !BfLogLines.MaxIndex())
	return
if !InStr(FileExist(DataDir . "\Logs"), "D")
	FileCreateDir, %DataDir%\Logs
BfLogF := FileOpen(DataDir . "\Logs\last-session.log", "w", "UTF-8")
if (IsObject(BfLogF))
	{
	BfLogF.Write(BfReportHeader() . "`r`n" . BfLogText())
	BfLogF.Close()
	}
return

BfReportHeader() {
	global FishingMethod, SpecialRod, ControlMode, CastMode, ShakeMode, WindowWidth, WindowHeight
	global ActiveProfile, MacroRunning, WhCatches, BfWatchKicks, BfCalibLog
	IniRead, ver, %A_ScriptDir%\LauncherState.ini, Update, InstalledVersion, unknown
	h := "BlueFisch report  -  version " . ver . "`r`n"
	FormatTime, now, , yyyy-MM-dd HH:mm:ss
	h .= "Time: " . now . "    Windows " . A_OSVersion . (A_Is64bitOS ? " 64-bit" : "") . "    AHK " . A_AhkVersion . "`r`n"
	h .= "Screen: " . A_ScreenWidth . "x" . A_ScreenHeight . " @ " . A_ScreenDPI . " DPI    Roblox client: " . WindowWidth . "x" . WindowHeight . "`r`n"
	h .= "Method: " . FishingMethod . "    Rod: " . SpecialRod . "    Control: " . ControlMode . "    Cast: " . CastMode . "    Shake: " . ShakeMode . "`r`n"
	h .= "Profile: " . ActiveProfile . "    Running: " . (MacroRunning ? "yes" : "no") . "    Catches this run: " . (WhCatches + 0)
		. "    Watchdog resets: " . (BfWatchKicks + 0) . "`r`n"
	if (BfCalibLog != "")
		h .= "Auto-calibration: " . BfCalibLog . "`r`n"
	global BfMode, DuoRun, DuoIdx, DuoWins, DuoMaxWait
	if (BfMode = "duo")
		h .= "Two Accounts: " . (DuoRun ? "on - account " . DuoIdx . "'s turn, windows " . DuoWins[1] . " / " . DuoWins[2] . ", bite wait " . DuoMaxWait . " s" : "picked, not running on two windows") . "`r`n"
	global BfFish
	lf := ""
	for i, e in BfFish
		if (e.learned)
			lf .= (lf != "" ? ", " : "") . e.n
	if (lf != "")
		h .= "Learned fish names: " . lf . "`r`n"
	return h
}

BfMakeReport:
if (BfTyping())
	{
	BfPassKey()
	return
	}
FormatTime, BfRepStamp, , yyyy-MM-dd_HH-mm-ss
BfRepDir := DataDir . "\Reports\" . BfRepStamp
FileCreateDir, %BfRepDir%
BfLog("Problem report saved")
BfTelLog("F12 report")
BfShotOk := BfSaveScreenshot(BfRepDir . "\screenshot.png")
BfRepF := FileOpen(BfRepDir . "\log.txt", "w", "UTF-8")
if (IsObject(BfRepF))
	{
	BfRepF.Write(BfReportHeader() . "`r`n" . BfLogText())
	BfRepF.Close()
	}
FileCopy, %SettingsFile%, %BfRepDir%\Settings.ini, 1
; the fight going on right now (F12 pressed mid-fight), then the last 5 recorded ones
if (BfRec != "")
	FileAppend, % BfRec . "report taken here (fight still going)`r`n", %BfRepDir%\fight-in-progress.csv, UTF-8
BfRepN := 0
Loop, Files, %DataDir%\Logs\Fights\*.csv
	BfRepList .= A_LoopFileName . "`n"
Sort, BfRepList, R
Loop, Parse, BfRepList, `n
	if (A_LoopField != "" and BfRepN < 5)
		{
		BfRepN++
		FileCopy, %DataDir%\Logs\Fights\%A_LoopField%, %BfRepDir%\fight-%A_LoopField%, 1
		}
BfRepList := ""
; and the last 5 recorded Perfect casts
BfRepN := 0
Loop, Files, %DataDir%\Logs\Casts\*.csv
	BfRepList .= A_LoopFileName . "`n"
Sort, BfRepList, R
Loop, Parse, BfRepList, `n
	if (A_LoopField != "" and BfRepN < 5)
		{
		BfRepN++
		FileCopy, %DataDir%\Logs\Casts\%A_LoopField%, %BfRepDir%\cast-%A_LoopField%, 1
		BfRepPng := SubStr(A_LoopField, 1, -4) . ".png"
		if (FileExist(DataDir . "\Logs\Casts\" . BfRepPng))
			FileCopy, %DataDir%\Logs\Casts\%BfRepPng%, %BfRepDir%\cast-%BfRepPng%, 1
		}
BfRepList := ""
FileCopy, %ActiveProfileFile%, %BfRepDir%\Profile-%ActiveProfile%.ini, 1
; the webhook address is private: blank it in the copy
IniWrite, %A_Space%, %BfRepDir%\Settings.ini, Webhook, URL
Run, %BfRepDir%
Tip(9, "Problem report saved" . (BfShotOk ? "" : " (screenshot failed)") . " - send me the folder that just opened")
BfToast("Problem report saved - the folder is open", "ok")
return

;---- Pinions Aria bar clean-up ------------------------------------------------------------------
;   Fight recordings showed the bar reading break for up to a second after a caught note (the
;   hit glow): its width drops (240 -> 42 / 131 px) or it jumps and freezes. Such readings are
;   replaced by the bar predicted from its last good position and speed. The bar also carries a
;   lot of momentum, so steering uses where it will be 0.1 s from now - it brakes earlier.
BfPnBarFix() {
	global RunLeft, RunWidth, BfPnW, BfPnC, BfPnT, BfPnV, BfPnBadN, QpcFreq, FishBarLeft, FishBarRight
	global BfPnBadAt, BfPnVL, BfPnVR, BfPnAltC, BfPnAltT
	if (RunWidth <= 0)
		return
	DllCall("QueryPerformanceCounter", "Int64*", now)
	c := RunLeft + RunWidth / 2
	if (!BfPnW)
		{
		if (RunWidth > 20)
			BfPnW := RunWidth, BfPnC := c, BfPnT := now, BfPnV := 0, BfPnBadN := 0, BfPnBadAt := 0, BfPnVL := 0, BfPnVR := 0
		return
		}
	dt := (now - BfPnT) / QpcFreq
	pred := BfPnC + BfPnV * dt
	bad := (Abs(RunWidth - BfPnW) > BfPnW * 0.25) or (dt < 0.2 and Abs(c - pred) > Max(90, BfPnW * 0.45))
	; A mirror image of the bar (seen flickering in with the mouse button) shows up as two readings
	;   that are reflections of each other about the track centre. Of such a pair, the one nearer
	;   where the bar should be is the bar; the other is never taken (3 s at most).
	ghost := false
	if (bad and FishBarRight > FishBarLeft)
		{
		mir := FishBarLeft + FishBarRight - c
		if (BfPnAltT and (now - BfPnAltT) < 0.4 * QpcFreq and Abs(BfPnAltC - mir) < BfPnW * 0.3)
			{
			if (Abs(c - pred) <= Abs(BfPnAltC - pred))
				{
				; this one is the bar: start again from here
				bad := false, BfPnC := c, BfPnT := now, dt := 0, BfPnV := 0, BfPnBadAt := 0
				if (Abs(RunWidth - BfPnW) > BfPnW * 0.25)
					RunWidth := BfPnW
				}
			else
				ghost := true
			}
		BfPnAltC := c, BfPnAltT := now
		}
	; time-based: up to 1 s of readings that break from the bar's path are replaced
	if (bad and !BfPnBadAt)
		BfPnBadAt := now
	if (bad and ((now - BfPnBadAt) < 1.0 * QpcFreq or (ghost and (now - BfPnBadAt) < 3.0 * QpcFreq)))
		{
		BfPnBadN := 25
		BfPnV := BfPnV * 0.85
		c := pred
		RunWidth := BfPnW
		}
	else
		{
		; a reading that has stayed different for 1 s is real: take it and start from there
		if (bad)
			BfPnW := RunWidth, BfPnV := 0, BfPnC := c, BfPnT := now, dt := 0
		BfPnBadN := 0, BfPnBadAt := 0
		if (dt >= 0.04 and dt < 0.3)
			BfPnV := BfPnV * 0.6 + ((c - BfPnC) / dt) * 0.4
		BfPnW := BfPnW * 0.9 + RunWidth * 0.1
		; the fastest the bar has really moved this fight, either way (it is just as fast both ways;
		;   fading 5 % a second, since slow drifting between notes says nothing about its top speed)
		if (dt >= 0.04 and dt < 0.3)
			{
			BfPnVL := Max(BfPnVL * (1 - 0.05 * dt), Abs(BfPnV))
			BfPnVR := BfPnVL
			}
		}
	; speed is measured over at least 40 ms (pass-to-pass it is mostly pixel noise)
	if (dt >= 0.04)
		BfPnC := c, BfPnT := now
	lead := BfPnV * 0.10
	if (Abs(lead) > BfPnW)
		lead := (lead > 0) ? BfPnW : -BfPnW
	RunLeft := c + lead - RunWidth / 2
	if (FishBarRight > FishBarLeft)
		RunLeft := Max(FishBarLeft, Min(RunLeft, FishBarRight - RunWidth))
}

; Between notes: keep the fish inside the bar but park the bar toward the track centre, so the
;   next note (it can fall anywhere) is a shorter trip. Fight recordings showed a missed note
;   that fell 450 px away while the bar sat at the far edge. Only with progress to spare:
;   none below 50 %, the full shift from 80 %.
BfPnPark(fishX) {
	global RunWidth, FishBarLeft, FishBarRight, PnProg, PnWhy
	; between notes the bar stays nearer the middle (from 30 % progress, fully from 50 %), so the
	;   next note can be reached from where it is, whichever side it falls
	if (fishX < 0 or RunWidth <= 0 or PnProg < 0.3 or FishBarRight <= FishBarLeft)
		return fishX
	w := Min(1, (PnProg - 0.3) / 0.2)
	room := RunWidth / 2 * 0.7
	off := (FishBarLeft + FishBarRight) / 2 - fishX
	off := Max(-room, Min(room, off))
	if (Abs(off) < 4)
		return fishX
	PnWhy := "no note (parked)"
	return fishX + off * w
}

;---- cast recorder: watches Perfect casts, changes nothing -------------------------------------
;   Every frame: fill %, the predicted fill BlueFisch acts on, its lead, the fill speed. Then the
;   release, and ~350 ms after it, to see where the fill really stopped. Logs\Casts, newest 100.

BfMedian(a) {
	b := []
	for i, v in a
		{
		j := b.MaxIndex() ? b.MaxIndex() : 0
		while (j >= 1 and b[j] > v)
			j -= 1
		b.InsertAt(j + 1, v)
		}
	n := b.MaxIndex()
	return (n & 1) ? b[(n + 1) // 2] : (b[n // 2] + b[n // 2 + 1]) / 2
}

; a 32-bit top-down pixel buffer to a PNG file
BfSavePng(pBits, w, h, file) {
	if (!HudGdipStart())
		return false
	pB := 0
	DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", w, "Int", h, "Int", w * 4, "Int", 0x22009, "Ptr", pBits, "Ptr*", pB)
	if (!pB)
		return false
	VarSetCapacity(clsid, 16, 0)
	DllCall("ole32\CLSIDFromString", "WStr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "Ptr", &clsid)
	r := DllCall("gdiplus\GdipSaveImageToFile", "Ptr", pB, "WStr", file, "Ptr", &clsid, "Ptr", 0)
	DllCall("gdiplus\GdipDisposeImage", "Ptr", pB)
	return (r = 0)
}

BfCastRecStart() {
	global BfCRec, BfCT0, PCStart
	BfCRec := "ms,fill,predicted,lead,speed,swings,armed,event`r`n", BfCT0 := PCStart
}

BfCastRecRow(ev) {
	global BfCRec, BfCT0, PCCapT, QpcFreq, PCFill, PCPredicted, PCOffset, PCAvgSpeed, PCCycles, PCReachedBottom, BfCastAdj
	if (BfCRec = "" or StrLen(BfCRec) > 300000)
		return
	BfCRec .= Round((PCCapT - BfCT0) * 1000 / QpcFreq, 1) . "," . Round(PCFill, 1) . "," . Round(PCPredicted, 1) . "," . Round(PCOffset, 2)
		. "," . Round(PCAvgSpeed, 1) . "," . PCCycles . "," . (PCReachedBottom ? 1 : 0) . "," . ev . "`r`n"
}

BfCastRecEnd(ev) {
	global BfCRec, BfCT0, DataDir, QpcFreq, PCCapT, PCFill, PCGreenY, PCWhiteTop, PCWhiteBottom, pPCColBits, PCColW, PCColH
	static snap := ""
	if (BfCRec = "")
		return
	; the frame the decision was made on: the bar as BlueFisch saw it (saved as a PNG below)
	snapW := 0, snapH := 0
	if (pPCColBits and PCColW >= 8 and PCColH >= 8 and PCColW * PCColH <= 2000000)
		{
		VarSetCapacity(snap, PCColW * PCColH * 4)
		DllCall("RtlMoveMemory", "Ptr", &snap, "Ptr", pPCColBits, "Ptr", PCColW * PCColH * 4)
		snapW := PCColW, snapH := PCColH
		}
	DllCall("QueryPerformanceCounter", "Int64*", t)
	BfCRec .= Round((t - BfCT0) * 1000 / QpcFreq, 1) . ",,,,,,," . ev . "`r`n"
	if (InStr(ev, "release"))
		{
		; where does the fill go after letting go?
		t1 := t, after := []
		while ((t - t1) < 0.35 * QpcFreq)
			{
			if (PerfectTrackFrame() > 1 and PCWhiteBottom > PCGreenY)
				{
				af := (1 - ((PCWhiteTop - PCGreenY) / (PCWhiteBottom - PCGreenY))) * 100
				BfCRec .= Round((PCCapT - BfCT0) * 1000 / QpcFreq, 1) . "," . Round(af, 1) . ",,,,,,after`r`n"
				if ((t - t1) < 0.22 * QpcFreq)
					after.Push(af)
				}
			else
				BfCRec .= Round((t - BfCT0) * 1000 / QpcFreq, 1) . ",,,,,,,bar gone`r`n"
			Sleep, 10
			DllCall("QueryPerformanceCounter", "Int64*", t)
			}
		dirUsed := BfCastLearn(after)
		; the game's own verdict, shown above the character a moment after the cast
		gr := BfCastGradeRead()
		DllCall("QueryPerformanceCounter", "Int64*", t)
		BfCRec .= Round((t - BfCT0) * 1000 / QpcFreq, 1) . ",,,,,,,grade " . (gr != "" ? gr : "not read") . "`r`n"
		if (gr != "")
			BfCastGradeLearn(gr, dirUsed)
		}
	dir := DataDir . "\Logs\Casts"
	if !InStr(FileExist(dir), "D")
		FileCreateDir, %dir%
	FormatTime, st, , yyyy-MM-dd_HH-mm-ss
	FileAppend, %BfCRec%, %dir%\%st%.csv, UTF-8
	BfCRec := ""
	if (snapW)
		BfSavePng(&snap, snapW, snapH, dir . "\" . st . ".png")
	for i, ext in ["csv", "png"]
		{
		lst := ""
		Loop, Files, %dir%\*.%ext%
			lst .= A_LoopFileName . "`n"
		Sort, lst, R
		Loop, Parse, lst, `n
			if (A_Index > 100 and A_LoopField != "")
				FileDelete, %dir%\%A_LoopField%
		}
}

;---- Perfect cast learning ---------------------------------------------------------------------
;   When the fill stands still right after the release, that is where the cast stopped: above
;   100 % = released late, below 95.5 % = early. Half of the error is added to the release
;   correction for this rod (at most +-15 points). Nothing is learned if the fill keeps moving or
;   disappears. Switched with Self-tune (General tab).
BfCastKey() {
	global BfRodName
	return "cast_" . ((BfRodName != "") ? BfKey(BfRodName) : "any")
}

BfCastAdjLoad() {
	global DataDir, BfTuneOn
	if (!BfTuneOn)
		return 0
	key := BfCastKey()
	IniRead, a, %DataDir%\Tuning.ini, %key%, Adj, %A_Space%
	; a rod seen for the first time starts from what was learned while rods could not be read
	if (a = "" and key != "cast_any")
		IniRead, a, %DataDir%\Tuning.ini, cast_any, Adj, 0
	a := BfTuneNum(a, 0, -15, 15)
	IniRead, tOn, %DataDir%\Tuning.ini, %key%, TOn, 0
	if (tOn = 1)
		{
		IniRead, tDir, %DataDir%\Tuning.ini, %key%, TDir, 1
		IniRead, st, %DataDir%\Tuning.ini, %key%, Step, 2
		a := Max(-15, Min(15, a + ((tDir < 0) ? -1 : 1) * BfTuneNum(st, 2, 0.5, 5)))
		}
	return a
}

BfCastLearn(after) {
	global DataDir, BfTuneOn, BfCastAdj, BfRodName
	if (!BfTuneOn or !IsObject(after) or after.MaxIndex() < 3)
		return
	lo := 999, hi := -999, sum := 0
	for i, v in after
		lo := Min(lo, v), hi := Max(hi, v), sum += v
	if (hi - lo > 2.5)
		return
	stop := sum / after.MaxIndex()
	f := DataDir . "\Tuning.ini", key := BfCastKey()
	err := (stop > 100.5) ? stop - 99 : ((stop < 95.5) ? stop - 97.5 : 0)
	adj := Max(-15, Min(15, BfCastAdj + err * 0.5))
	IniRead, n, %f%, %key%, Casts, 0
	IniRead, hist, %f%, %key%, Hist, %A_Space%
	hist := Trim(hist . "," . Round(stop), ", ")
	while (StrSplit(hist, ",").MaxIndex() > 40)
		hist := SubStr(hist, InStr(hist, ",") + 1)
	IniWrite, % Round(adj, 2), %f%, %key%, Adj
	IniWrite, % n + 1, %f%, %key%, Casts
	IniWrite, %hist%, %f%, %key%, Hist
	IniWrite, % (BfRodName != "" ? BfRodName : "Any rod") . " - Perfect cast", %f%, %key%, Name
	BfLog("Perfect cast stopped at " . Round(stop, 1) . "%" . (err != 0 ? " - correction " . Round(BfCastAdj, 1) . " -> " . Round(adj, 1) : " - on target"))
	if (err != 0)
		{
		; a known direction beats a trial: start the grade trials again from here
		IniWrite, 0, %f%, %key%, TOn
		IniWrite, 0, %f%, %key%, BN
		IniWrite, 0, %f%, %key%, BSum
		}
	BfCastAdj := adj
	return (err != 0)
}

; Cast-grade text colour (about #F5F5C8): bright, red and green alike, blue lower. The name tag
;   under it is grey-pink and the level text small, so keeping only this colour leaves the grade.
;   Machine code from this C (gcc -O1, ms_abi, no calls or data), checked against the AHK version:
;   for each pixel: cream ? 0xFF000000 : 0xFFFFFFFF; returns how many were cream.
BfCreamMask(p, n) {
	static fn := ""
	if (fn = "")
		{
		fn := 0
		hex := "57565385D27E7F4989C84863D2488D1C91BF00000000BEFFFFFFFFEB1883C701B8000000FFEB0289F04189024983C0044939D874564D89C2418B080FB6D589C8C1E8100FB6C04189D34129C34189C14129D1450F48CB3DCD000000410F9FC381FACD0000000F9FC24184D374BA4183F91B7FB40FB6C929C883F8167E0583F96E7F9B89F0EBA3BF0000000089F85B5E5FC3"
		if (A_PtrSize = 8)
			{
			sz := StrLen(hex) // 2
			m := DllCall("VirtualAlloc", "Ptr", 0, "Ptr", sz, "UInt", 0x3000, "UInt", 0x04, "Ptr")
			if (m)
				{
				Loop, %sz%
					NumPut("0x" . SubStr(hex, 2 * A_Index - 1, 2), m + 0, A_Index - 1, "UChar")
				if (DllCall("VirtualProtect", "Ptr", m, "Ptr", sz, "UInt", 0x20, "UIntP", op))
					{
					; self-test on a few known pixels before trusting it
					VarSetCapacity(tb, 24, 0), VarSetCapacity(ta, 24, 0)
					for i, v in [0xFFF5F5C8, 0xFFB0A0B0, 0xFF785032, 0xFFFFFFFF, 0xFFE6E0A0, 0xFF101828]
						NumPut(v, tb, (i - 1) * 4, "UInt"), NumPut(v, ta, (i - 1) * 4, "UInt")
					a := DllCall(m, "Ptr", &tb, "Int", 6, "Int")
					b := BfCreamMaskAhk(&ta, 6)
					same := (a = b and a = 2)
					Loop, 6
						if (NumGet(tb, (A_Index - 1) * 4, "UInt") != NumGet(ta, (A_Index - 1) * 4, "UInt"))
							same := false
					if (same)
						fn := m
					else
						DllCall("VirtualFree", "Ptr", m, "Ptr", 0, "UInt", 0x8000)
					}
				}
			}
		}
	return fn ? DllCall(fn, "Ptr", p, "Int", n, "Int") : BfCreamMaskAhk(p, n)
}

BfCreamMaskAhk(p, n) {
	hits := 0
	Loop, %n%
		{
		a := p + (A_Index - 1) * 4, v := NumGet(a + 0, 0, "UInt")
		b := v & 255, g := (v >> 8) & 255, r := (v >> 16) & 255
		if (r > 205 and g > 205 and Abs(r - g) < 28 and r - b > 22 and b > 110)
			NumPut(0xFF000000, a + 0, 0, "UInt"), hits++
		else
			NumPut(0xFFFFFFFF, a + 0, 0, "UInt")
		}
	return hits
}

; PERFECT! / Amazing!! / Great! / Good! / Meh.. / Bad, read once or twice above the character
BfCastGradeRead() {
	global RobloxHwnd, BfOcrOn, SettingsFile
	static grades := [["perfect", "Perfect"], ["amazing", "Amazing"], ["great", "Great"], ["good", "Good"], ["meh", "Meh"], ["bad", "Bad"]]
	if (!BfOcrOn or !RobloxHwnd or !WinActive("ahk_id " . RobloxHwnd))
		return ""
	RobloxClientRect(RobloxHwnd, ox, oy, ow, oh)
	if (ow < 300 or oh < 200)
		return ""
	IniWrite, 1, %SettingsFile%, GUI, OcrInProgress
	found := ""
	for i, md in [3, 3]
		{
		; the grade can come up a moment later than the first look
		if (i = 2)
			Sleep, 120
		BfOcr(Round(ow * 0.34), Round(oh * 0.26), Round(ow * 0.32), Round(oh * 0.26), words, px, md)
		for j, wd in words
			{
			k := BfKey(wd.t)
			if (StrLen(k) < 3 or StrLen(k) > 9)
				continue
			for g, gd in grades
				if (BfLev(k, gd[1], 1) <= ((StrLen(gd[1]) >= 4) ? 1 : 0))
					{
					found := gd[2]
					break
					}
			if (found != "")
				break
			}
		if (found != "")
			break
		}
	IniWrite, 0, %SettingsFile%, GUI, OcrInProgress
	return found
}

BfCastGradeScore(g) {
	static sc := {Perfect: 100, Amazing: 80, Great: 65, Good: 50, Meh: 25, Bad: 0}
	return sc.HasKey(g) ? sc[g] : ""
}

; Tuning towards better grades. The grade says how close a cast was, not whether it was early or
;   late, so the direction is found by trial (Twiddle, as for the steering): 4 casts at the current
;   correction, then 4 with it shifted one way; kept if the average grade is clearly better (and
;   the step grows), else the other way is tried, and if neither helps the step shrinks. Casts
;   where the fill stop showed the direction already moved the correction (BfCastLearn).
BfCastGradeLearn(g, dirUsed) {
	global DataDir, BfTuneOn, BfRodName, BfTel, BfCastAdj
	sc := BfCastGradeScore(g)
	if (sc = "")
		return
	f := DataDir . "\Tuning.ini", key := BfCastKey()
	; grade history and counts, for the chart (and the cast learning line)
	IniRead, gh, %f%, %key%, Grades, %A_Space%
	gh := Trim(gh . "," . SubStr(g, 1, 1), ", ")
	while (StrSplit(gh, ",").MaxIndex() > 40)
		gh := SubStr(gh, InStr(gh, ",") + 1)
	IniWrite, %gh%, %f%, %key%, Grades
	IniRead, gn, %f%, %key%, Graded, 0
	IniWrite, % gn + 1, %f%, %key%, Graded
	IniWrite, % (BfRodName != "" ? BfRodName : "Any rod") . " - Perfect cast", %f%, %key%, Name
	BfLog("Perfect cast graded " . g)
	if (!BfTuneOn or dirUsed)
		return
	IniRead, adj, %f%, %key%, Adj, 0
	IniRead, tOn, %f%, %key%, TOn, 0
	IniRead, tDir, %f%, %key%, TDir, 1
	IniRead, tFlip, %f%, %key%, TFlip, 0
	IniRead, st, %f%, %key%, Step, 2
	IniRead, bN, %f%, %key%, BN, 0
	IniRead, bSum, %f%, %key%, BSum, 0
	IniRead, tN, %f%, %key%, TN, 0
	IniRead, tSum, %f%, %key%, TSum, 0
	adj := BfTuneNum(adj, 0, -15, 15), st := BfTuneNum(st, 2, 0.5, 5), tDir := (tDir < 0) ? -1 : 1
	if (tOn != 1)
		{
		bN += 1, bSum += sc
		IniWrite, %bN%, %f%, %key%, BN
		IniWrite, %bSum%, %f%, %key%, BSum
		; 4 casts to know where it stands; nothing to find while they are (nearly) all perfect
		if (bN >= 4 and bSum / bN < 95)
			{
			IniWrite, 1, %f%, %key%, TOn
			IniWrite, 0, %f%, %key%, TN
			IniWrite, 0, %f%, %key%, TSum
			BfLog("Perfect cast: grades average " . Round(bSum / bN) . " - trying the correction " . (tDir > 0 ? "+" : "-") . st)
			}
		else if (bN >= 12)
			{
			; keep the average current
			IniWrite, 4, %f%, %key%, BN
			IniWrite, % bSum / bN * 4, %f%, %key%, BSum
			}
		return
		}
	tN += 1, tSum += sc
	IniWrite, %tN%, %f%, %key%, TN
	IniWrite, %tSum%, %f%, %key%, TSum
	if (tN < 4)
		return
	base := bN ? bSum / bN : 0, avg := tSum / tN
	IniWrite, 0, %f%, %key%, TOn
	if (avg > base + 3)
		{
		na := Max(-15, Min(15, adj + tDir * st))
		IniWrite, % Round(na, 2), %f%, %key%, Adj
		IniWrite, % Min(5, st * 1.25), %f%, %key%, Step
		IniWrite, 0, %f%, %key%, TFlip
		; a winning 4-cast average is a little lucky: meet it half-way
		IniWrite, 2, %f%, %key%, BN
		IniWrite, % (base + avg), %f%, %key%, BSum
		BfLog("Perfect cast: kept " . (tDir > 0 ? "+" : "-") . st . " (grades " . Round(base) . " -> " . Round(avg) . "), correction now " . Round(na, 1))
		BfCastAdj := na
		}
	else if (tFlip != 1)
		{
		IniWrite, % -tDir, %f%, %key%, TDir
		IniWrite, 1, %f%, %key%, TFlip
		IniWrite, 1, %f%, %key%, TOn
		IniWrite, 0, %f%, %key%, TN
		IniWrite, 0, %f%, %key%, TSum
		BfLog("Perfect cast: " . (tDir > 0 ? "+" : "-") . st . " did not help (" . Round(avg) . " vs " . Round(base) . ") - trying the other way")
		}
	else
		{
		IniWrite, % Max(0.5, st * 0.6), %f%, %key%, Step
		IniWrite, 0, %f%, %key%, TFlip
		IniWrite, 0, %f%, %key%, BN
		IniWrite, 0, %f%, %key%, BSum
		BfLog("Perfect cast: neither way helped - smaller steps (" . Round(Max(0.5, st * 0.6), 2) . ")")
		}
}

;---- fight recorder: watches every rod fight, changes nothing ---------------------------------
;   About 20 rows a second: bar, fish, notes, what the planner chose and why, progress, mouse.
;   Each fight goes to Documents\BlueFisch\Logs\Fights (newest 100 kept); F12 adds the last 5.

BfRecStart() {
	global BfRec, BfRecT0, BfRecLast, BfRecWhy, SpecialRod
	if (BfRec != "")
		BfRecEnd("unfinished")
	if (SpecialRod = "Bellona's Waraxe")
		BfRec := "ms,bar1,width1,fish1,left,bar2,width2,fish2,right,seen`r`n"
	else
		BfRec := "ms,barC,barW,fish,note,noteY,noteLandY,nextNote,notesSeen,target,onNote,why,progress,resonance,mouseDown`r`n"
	BfRecT0 := A_TickCount, BfRecLast := 0, BfRecWhy := ""
}

; the fight loop did not run for a while: say so in the recording and the log, with what was busy
BfRecStall(t) {
	global BfRec, BfRecLast, BfPendingCard, BfTelReq, BfUpdReq
	if (BfRecLast <= 0 or t - BfRecLast < 400)
		return
	busy := (IsObject(BfPendingCard) ? " catch-read" : "") . (IsObject(BfTelReq) ? " sending" : "")
	BfRec .= "stall," . (t - BfRecLast) . " ms," . Trim(busy) . "`r`n"
	BfLog("Fight loop stalled " . (t - BfRecLast) . " ms" . (busy != "" ? " (busy:" . busy . ")" : ""))
}

; Bellona's Waraxe: both bars, both fish, both buttons (left drives bar 1, right bar 2)
BfRecBel() {
	global BfRec, BfRecT0, BfRecLast, BelA, BelB, BelF, BelOK, BelDown, BelRes, FishBarLeft
	if (BfRec = "" or StrLen(BfRec) > 400000)
		return
	t := A_TickCount - BfRecT0
	BfRecStall(t)
	if (t - BfRecLast < 50)
		return
	BfRecLast := t
	row := t
	Loop, 2
		{
		k := A_Index
		if (BelOK[k])
			row .= "," . Round(FishBarLeft + (BelA[k] + BelB[k]) / 2) . "," . Round(BelB[k] - BelA[k]) . "," . (BelF[k] >= 0 ? Round(FishBarLeft + BelF[k]) : -1)
		else
			row .= ",-1,-1,-1"
		row .= "," . (BelDown[k] ? 1 : 0)
		}
	BfRec .= row . "," . BelRes . "`r`n"
}

BfRecFrame(fish, note, target, onNote) {
	global BfRec, BfRecT0, BfRecLast, BfRecWhy, RunLeft, RunWidth, NoteLockY, NoteH, NoteNextX, NoteAllN
	global PnWhy, PnProg, PnRes, PrecisionDown, BfWatch
	if (BfRec = "")
		return
	t := A_TickCount - BfRecT0
	BfRecStall(t)
	; every 50 ms, and whenever the planner changes its mind
	if (t - BfRecLast < 50 and PnWhy = BfRecWhy)
		return
	if (StrLen(BfRec) > 400000)
		return
	BfRecLast := t, BfRecWhy := PnWhy
	BfRec .= t . "," . Round(RunLeft + RunWidth / 2) . "," . Round(RunWidth) . "," . Round(fish) . "," . Round(note)
		. "," . Round(NoteLockY) . "," . Round(NoteH) . "," . Round(NoteNextX) . "," . NoteAllN . "," . Round(target)
		. "," . (onNote ? 1 : 0) . "," . StrReplace(PnWhy, ",", ";") . "," . (PnProg >= 0 ? Round(PnProg * 100) : "") . "," . (PnRes ? 1 : 0)
		. "," . ((BfWatch ? GetKeyState("LButton", "P") : PrecisionDown) ? 1 : 0) . "`r`n"
}

BfRecEnd(why) {
	global BfRec, DataDir, BfRodName, BfRodEnch, SpecialRod, ControlMode, BfRecLastCsv, BfRecLastWhy
	if (BfRec = "")
		return
	; kept for a moment: if the catch pop-up never comes, this fight is sent as a lost one
	BfRecLastCsv := BfRec, BfRecLastWhy := why
	dir := DataDir . "\Logs\Fights"
	if !InStr(FileExist(dir), "D")
		FileCreateDir, %dir%
	FormatTime, st, , yyyy-MM-dd_HH-mm-ss
	FileAppend, % BfRec . "end," . why . "`r`n" . "rod," . BfCsv(BfRodName) . "," . BfCsv(BfRodEnch) . "," . SpecialRod . "," . ControlMode . "`r`n", %dir%\%st%.csv, UTF-8
	BfRec := ""
	; keep the newest 20
	lst := ""
	Loop, Files, %dir%\*.csv
		lst .= A_LoopFileName . "`n"
	Sort, lst, R
	Loop, Parse, lst, `n
		if (A_Index > 100 and A_LoopField != "")
			FileDelete, %dir%\%A_LoopField%
}

; Saves the Roblox window (or the whole screen if Roblox is not found) as a PNG.
BfSaveScreenshot(path) {
	global RobloxHwnd, pSpBits, SpStride
	if (!HudGdipStart())
		return false
	x := 0, y := 0, w := A_ScreenWidth, h := A_ScreenHeight
	if (RobloxHwnd and WinExist("ahk_id " . RobloxHwnd))
		RobloxClientRect(RobloxHwnd, x, y, w, h)
	if (w < 50 or h < 50)
		return false
	hdcS := DllCall("GetDC", "Ptr", 0, "Ptr")
	hdcM := DllCall("CreateCompatibleDC", "Ptr", hdcS, "Ptr")
	hbm := DllCall("CreateCompatibleBitmap", "Ptr", hdcS, "Int", w, "Int", h, "Ptr")
	old := DllCall("SelectObject", "Ptr", hdcM, "Ptr", hbm, "Ptr")
	DllCall("BitBlt", "Ptr", hdcM, "Int", 0, "Int", 0, "Int", w, "Int", h, "Ptr", hdcS, "Int", x, "Int", y, "UInt", 0x00CC0020)
	DllCall("SelectObject", "Ptr", hdcM, "Ptr", old)
	DllCall("DeleteDC", "Ptr", hdcM)
	DllCall("ReleaseDC", "Ptr", 0, "Ptr", hdcS)
	ok := false
	if (DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "Ptr", hbm, "Ptr", 0, "Ptr*", pBmp) = 0)
		{
		VarSetCapacity(clsid, 16, 0)
		DllCall("ole32\CLSIDFromString", "WStr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "Ptr", &clsid)
		ok := (DllCall("gdiplus\GdipSaveImageToFile", "Ptr", pBmp, "WStr", path, "Ptr", &clsid, "Ptr", 0) = 0)
		DllCall("gdiplus\GdipDisposeImage", "Ptr", pBmp)
		}
	DllCall("DeleteObject", "Ptr", hbm)
	return ok
}

;----------------------------------------------------------------------------------------------------

; Every 5 s while running. Rod fishing normally moves between steps (cast, shake, bar, fight)
; within a minute; the same step for longer than WatchdogSec means something is stuck.
BfWatchdog:
BfCheckLimits()
if (!MacroRunning or MacroPaused or FishingMethod != "Rod" or AqBusy or KbBusy)
	{
	BfWatchT := A_TickCount
	return
	}
; a fight has its own 5-minute limit, and a wanted-time totem wait its own 40 s
if (MgInPlay and MgFightMode)
	{
	BfWatchT := A_TickCount
	return
	}
if (!BfWatchT)
	BfWatchT := A_TickCount
if ((A_TickCount - BfWatchT) < BfWatchSec * 1000)
	return
BfWatchKicks++
BfWatchT := A_TickCount
BfLog("Watchdog: no progress for " . BfWatchSec . " s on """ . (TipLines.HasKey(7) ? TipLines[7] : "?") . """ - resetting (" . BfWatchKicks . ")")
if (BfWatchKicks >= 3 and (!WhLastCatchTick or A_TickCount - WhLastCatchTick > BfWatchSec * 3000))
	{
	BfLog("Watchdog: 3 resets without a catch - stopping")
	BfTelIssue("stuck_stopped")
	BfTelSend("stuck")
	Tip(7, "Current Task: Stopped - stuck 3 times (F12 saves a problem report)")
	WhEvent("stall")
	MacroRunning := false
	return
	}
BfTelIssue("stuck_reset")
BfTelLog("stuck reset")
BfToast("Stuck for " . BfWatchSec . " s - resetting", "warn")
send {lbutton up}
send {rbutton up}
CastFailCount++
ForceReEquip := true
ForceReset := true
return

;----------------------------------------------------------------------------------------------------

; Called once per fight, 1.5 s in, until it has learned something this session. Finds the
; bar and the fish line by shape (StructBar / FindFishBand, which need no colours) and adds
; their exact colours on this screen to the lists when the current lists miss them.
BfAutoCalib() {
	global RunLeft, RunWidth, BarScanRow, BarRowAgreement, pCaptureBits, CaptureW, CaptureH, FishBarLeft
	global BarLeftColor, BarRightColor, BarColorTolerance, FishColor, FishBarColorTolerance
	global SpecialRod, BfCalibDone, BfCalibTries, BfCalibLog, BfThal, BfNormCol
	BfCalibTries++
	if (BfCalibTries > 8 or BfThal or BfNormCol)
		{
		BfCalibDone := true
		return
		}
	if (SpecialRod != "None" and SpecialRod != "Splitbranch Twig")
		{
		BfCalibDone := true
		return
		}
	sL := RunLeft, sW := RunWidth, sR := BarScanRow, sA := BarRowAgreement
	found := StructBar()
	bl := RunLeft - FishBarLeft
	bw := RunWidth
	row := BarScanRow
	RunLeft := sL, RunWidth := sW, BarScanRow := sR, BarRowAgreement := sA
	if (!found or bw < 20 or row < 0 or row >= CaptureH)
		return
	learned := ""
	rowOff := row * CaptureW * 4
	for i, side in [["BarLeftColor", bl + 3], ["BarRightColor", bl + bw - 4]]
		{
		key := side[1]
		x := side[2]
		if (x < 0 or x >= CaptureW)
			continue
		px := NumGet(pCaptureBits + 0, rowOff + x * 4, "UInt")
		lum := ((px & 0xFF) + ((px >> 8) & 0xFF) + ((px >> 16) & 0xFF)) // 3
		if (lum < 120)
			continue
		cur := %key%
		if (ColCount(cur) and ColorListHitPx(ColorListParse(cur), px, BarColorTolerance))
			continue
		hex := Format("0x{:06X}", px & 0xFFFFFF)
		CMStore(key, ColListAdd(cur, hex))
		learned .= key . "=" . hex . " "
		}
	fx := FindFishBand(bl - 20, bl + bw + 20, true)
	if (fx >= 0)
		{
		cx := fx - FishBarLeft
		samples := []
		for j, f in [0.35, 0.5, 0.65]
			{
			yy := Round(CaptureH * f)
			if (yy >= 0 and yy < CaptureH and cx >= 0 and cx < CaptureW)
				samples.Push(NumGet(pCaptureBits + 0, yy * CaptureW * 4 + cx * 4, "UInt") & 0xFFFFFF)
			}
		if (samples.MaxIndex() >= 3)
			{
			; the middle of the three by brightness (an odd count, so MedianOf returns one of
			; them rather than an average), so one odd pixel does not decide it
			lums := []
			for j, p in samples
				lums.Push(((p & 0xFF) + ((p >> 8) & 0xFF) + ((p >> 16) & 0xFF)) * 1000 + j)
			pick := samples[Mod(MedianOf(lums), 1000)]
			; the fish line hidden behind the bar gives the bar's own colour: never learn that
			if (BfNearBarCol(pick))
				pick := -1
			if (pick >= 0 and (!ColCount(FishColor) or !ColorListHitPx(ColorListParse(FishColor), pick, FishBarColorTolerance)))
				{
				hex := Format("0x{:06X}", pick)
				CMStore("FishColor", ColListAdd(FishColor, hex))
				learned .= "FishColor=" . hex . " "
				}
			}
		}
	BfCalibDone := true
	if (learned != "")
		{
		BfCalibLog := Trim(learned)
		BfLog("Auto-calibration learned " . BfCalibLog)
		Tip(9, "Learned this screen's minigame colours")
		BfToast("Learned this screen's minigame colours", "ok")
		}
	else
		BfLog("Auto-calibration: current colours already match this screen")
}

;----------------------------------------------------------------------------------------------------

; Runtime.ini: Pid, Clean (1 = closed on purpose, reload = restarting itself, 0 = still running
; or crashed) and WasRunning, read by the launcher to restart BlueFisch after a crash.
BfRuntimeStart() {
	global DataDir, BfCrashPrev
	f := DataDir . "\Runtime.ini"
	; the last run never reached BfOnExit (crashed, froze and was killed, or Roblox took the PC
	;   down with it): keep the end of its log for a crash report
	IniRead, wasClean, %f%, Run, Clean, 1
	IniRead, oldPid, %f%, Run, Pid, 0
	BfCrashPrev := ""
	if (wasClean = "0" and !(oldPid and oldPid != DllCall("GetCurrentProcessId") and BfPidAlive(oldPid)))
		{
		FileRead, lt, %DataDir%\Logs\last-session.log
		BfCrashPrev := BfTail(lt, 60)
		}
	IniWrite, % DllCall("GetCurrentProcessId"), %f%, Run, Pid
	IniWrite, 0, %f%, Run, Clean
}

BfPidAlive(pid) {
	Process, Exist, %pid%
	return (ErrorLevel = pid)
}

; the last n lines of a text
BfTail(t, n) {
	lines := StrSplit(RTrim(t, "`r`n"), "`n", "`r")
	out := "", i := Max(1, lines.MaxIndex() - n + 1)
	while (i <= lines.MaxIndex())
		out .= lines[i] . "`n", i++
	return out
}

; a script error (one the code did not catch): logged, and with the player's yes sent as a crash
;   report with the end of the log. AutoHotkey's own message still shows.
BfOnError(ex) {
	static sent := 0
	msg := IsObject(ex) ? ex.Message : ex
	ln := IsObject(ex) ? ex.Line : ""
	what := IsObject(ex) ? ex.What : ""
	extra := IsObject(ex) ? ex.Extra : ""
	BfLog("ERROR: " . msg . (what != "" ? " in " . what : "") . (ln != "" ? " (line " . ln . ")" : "") . (extra != "" ? " - " . extra : ""))
	if (sent < 3)
		{
		sent++
		BfTelCrash("error", msg . (extra != "" ? " - " . extra : ""), what, ln, BfTail(BfLogText(), 40))
		}
	return 0
}

; ---- community tuning ---------------------------------------------------------------------------
; The receiver combines everyone's fights each hour into the best-scoring steering values per rod
;   (+ enchantments, per control mode) and per bar width, once at least 3 players and 30 fights
;   agree. Fetched once a day (only with community stats on) into community-tune.txt; a rod seen
;   for the first time starts from them, then the player's own self-tune carries on from there.
;   Line: type|rod|enchantments|control|bar %|Kp|Kd|Sd|fights|players

BfCommLoad() {
	global BfComm, DataDir, BfCommCol
	BfComm := {}, BfCommCol := {}
	Loop, Read, %DataDir%\community-tune.txt
		{
		p := StrSplit(A_LoopReadLine, "|")
		if (p[1] = "C" and p.MaxIndex() >= 6 and RegExMatch(p[3], "^0x[0-9A-Fa-f]{6}") and RegExMatch(p[5], "^0x[0-9A-Fa-f]{6}"))
			{
			BfCommCol["" . BfKey(p[2])] := {FishColor: p[5], FishBarColorTolerance: p[6] + 0, BarLeftColor: p[3], BarRightColor: p[3], BarColorTolerance: p[4] + 0}
			continue
			}
		if (p.MaxIndex() < 10 or (p[1] != "R" and p[1] != "W"))
			continue
		kp := p[6] + 0, kd := p[7] + 0, sd := p[8] + 0
		if (kp < 0.05 or kp > 2 or kd < 0 or kd > 2 or sd < 0.2 or sd > 10)
			continue
		k := (p[1] = "R") ? "R|" . BfKey(p[2]) . "|" . ((p[3] = "*") ? "*" : BfKey(p[3])) . "|" . p[4] : "W|" . Round(p[5]) . "|" . p[4]
		BfComm[k] := [kp, kd, sd, p[9] + 0, p[10] + 0]
		}
}

; the community values for this rod: its enchantments first, then the rod on its own, then rods
;   with the same bar width (normal rods only)
BfCommFor(rod, ench, control, special, barPct, ByRef from) {
	global BfComm
	from := ""
	if (!IsObject(BfComm) or !BfComm.Count())
		return ""
	keys := []
	if (rod != "")
		{
		keys.Push(["R|" . BfKey(rod) . "|" . BfKey(ench) . "|" . control, "community tuning for " . rod . (ench != "" ? " " . ench : "")])
		keys.Push(["R|" . BfKey(rod) . "|*|" . control, "community tuning for " . rod])
		}
	if (special = "None" and barPct > 0)
		{
		b := Round(barPct / 5) * 5
		for i, bb in [b, b - 5, b + 5]
			keys.Push(["W|" . bb . "|" . control, "community tuning for bars about " . bb . "% wide"])
		}
	for i, k in keys
		if (BfComm.HasKey(k[1]))
			{
			from := k[2]
			return BfComm[k[1]]
			}
	return ""
}

BfCommFetch:
FileGetTime, BfCommAge, %DataDir%\community-tune.txt, M
if (BfCommAge != "")
	{
	BfCommAgeM := A_Now
	EnvSub, BfCommAgeM, %BfCommAge%, Minutes
	}
if (BfTelOn != 1 or BfTelUrl = "" or (!BfCommForce and BfCommAge != "" and BfCommAgeM < 29))
	{
	SetTimer, BfCommFetch, -1800000
	if (BfCommForce)
		gosub, BfCommApplyNow
	return
	}
try
	{
	BfCommReq := ComObjCreate("WinHttp.WinHttpRequest.5.1")
	BfCommReq.SetTimeouts(5000, 5000, 15000, 15000)
	BfCommReq.Open("GET", BfTelUrl . (InStr(BfTelUrl, "?") ? "&" : "?") . "q=tune", true)
	BfCommReq.Send()
	BfCommT := A_TickCount
	SetTimer, BfCommCheck, 1000
	}
catch
	{
	SetTimer, BfCommFetch, -1800000
	if (BfCommForce)
		gosub, BfCommApplyNow
	}
return

BfCommCheck:
BfCommOk := -1
try
	{
	if (BfCommReq.WaitForResponse(0))
		BfCommOk := (BfCommReq.Status = 200) ? 1 : 0
	}
catch
	BfCommOk := 0
if (BfCommOk = -1 and A_TickCount - BfCommT < 30000)
	return
SetTimer, BfCommCheck, Off
if (BfCommOk = 1)
	{
	BfCommTxt := ""
	try BfCommTxt := BfCommReq.ResponseText
	if (SubStr(BfCommTxt, 1, 11) = "#bluefisch ")
		{
		FileDelete, %DataDir%\community-tune.txt
		FileAppend, %BfCommTxt%, %DataDir%\community-tune.txt, UTF-8
		BfCommLoad()
		BfLog("Community tuning: " . BfComm.Count() . " entries")
		}
	}
BfCommReq := ""
SetTimer, BfCommFetch, -1800000
if (BfCommForce)
	gosub, BfCommApplyNow
return

; tray: "Use community tuning for this rod" - fetches the newest values, then puts them on the rod
;   fished last (its own self-tune starts again from them)
;====================================================================================================;
;
;   AUTO APPRAISE (test)  -  hold the fish, stand at the Appraiser, start it from the tray menu.
;     Each round clicks "Can you appraise it again?" (the first time "Can you appraise this
;     fish?" and "Yes!"), reads the "Mutation Changed" notice on the right and stops on a
;     mutation you asked for. Options are found by reading the dialogue, never by number keys
;     (those switch hotbar slots). Stops on the Start/Stop key, after the tries you set, or when
;     the dialogue stops offering an appraisal (closed, or not enough C$).
;
;====================================================================================================;

; tray menu: the in-game card
ApStart:
BfModeNew := "appraise"
gosub, BfModeSetL
return

ApCardShow:
if (BfMode != "appraise")
	{
	BfModeNew := "appraise"
	gosub, BfModeSetL
	}
return

ApCardHide:
BfModeNew := ""
gosub, BfModeSetL
return

; ---- the mode card ------------------------------------------------------------------------------
; Auto Appraise and Watch & Learn take the BlueFisch panel's place while they are open (the panel
;   steps aside, so there is one card), drawn the same way with the mode's accent: purple for Auto
;   Appraise, green for Watch & Learn. Only over Roblox. It can be clicked (START / STOP, the
;   fields, x) without taking the focus from Roblox; x closes the mode and the panel comes back.

McShow(mode) {
	global McMode, McStat, McLast
	if (McMode != mode)
		McStat := "", McLast := ""
	McMode := mode
	PnlHide()
	SetTimer, McTick, 120
	McRender()
}

McHide() {
	global hMcGui, McShown, McMode
	if (McShown)
		DllCall("ShowWindow", "Ptr", hMcGui, "Int", 0)
	McShown := false, McMode := ""
	SetTimer, McTick, Off
	PnlWake()
}

McEnsure() {
	global McOk, hMcGui, hMcDC, pMcGfx, McS, McW, McH
	if (McOk)
		return true
	if (!HudGdipStart())
		return false
	McS := (A_ScreenDPI > 96) ? A_ScreenDPI / 96 : 1
	McW := Round(344 * McS), McH := Round(240 * McS)
	; layered and never activated: clicking it leaves Roblox in front
	Gui, Mc:New, +AlwaysOnTop -Caption +ToolWindow +E0x80000 +E0x08000000 +HwndhMcGui
	Gui, Mc:Show, NoActivate Hide, BlueFisch mode
	Gui, 1:Default
	hdcS := DllCall("GetDC", "Ptr", 0, "Ptr")
	hMcDC := DllCall("CreateCompatibleDC", "Ptr", hdcS, "Ptr")
	DllCall("ReleaseDC", "Ptr", 0, "Ptr", hdcS)
	VarSetCapacity(bi, 40, 0)
	NumPut(40, bi, 0, "UInt"), NumPut(McW, bi, 4, "Int"), NumPut(-McH, bi, 8, "Int")
	NumPut(1, bi, 12, "UShort"), NumPut(32, bi, 14, "UShort")
	hbm := DllCall("CreateDIBSection", "Ptr", hMcDC, "Ptr", &bi, "UInt", 0, "Ptr*", pBits, "Ptr", 0, "UInt", 0, "Ptr")
	if (!hbm)
		return false
	DllCall("SelectObject", "Ptr", hMcDC, "Ptr", hbm, "Ptr")
	if (DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", McW, "Int", McH, "Int", McW * 4, "Int", 0xE200B, "Ptr", pBits, "Ptr*", pbm) != 0)
		return false
	if (DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", pbm, "Ptr*", pg) != 0)
		return false
	pMcGfx := pg
	DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", pg, "Int", 4)
	DllCall("gdiplus\GdipSetPixelOffsetMode", "Ptr", pg, "Int", 2)
	DllCall("gdiplus\GdipSetTextRenderingHint", "Ptr", pg, "Int", 4)
	OnMessage(0x201, "McClick")
	McOk := true
	return true
}

McTick:
if (McMode = "")
	{
	SetTimer, McTick, Off
	return
	}
; only over Roblox (or its own little edit box), like the panel
if (!(RobloxHwnd and (WinActive("ahk_id " . RobloxHwnd) or (hMcEd and WinActive("ahk_id " . hMcEd)))))
	{
	if (McShown)
		{
		DllCall("ShowWindow", "Ptr", hMcGui, "Int", 0)
		McShown := false
		}
	return
	}
; nothing drawn while a fight is being played (the pulse waits)
if (MgInPlay and MgFightMode)
	return
McRender()
return

McRender() {
	global McMode, McShown, hMcGui, hMcDC, pMcGfx, McS, McW, McH, McX, McY, McHits, McStat, McLast
	global PnlTh, ApRunning, BfWatch, MacroRunning, SettingsFile, RobloxHwnd, PnlPos, TipLines, hMcEd
	if (McMode = "" or !McEnsure() or !RobloxHwnd)
		return
	g := pMcGfx, s := McS, W := McW, pad := 14 * s
	learn := (McMode = "learn")
	acc := learn ? 0xFF22C55E : 0xFFA78BFA
	accTop := learn ? 0xFF3EDC7A : 0xFFBBA4FF
	accBot := learn ? 0xFF16A34A : 0xFF8B5CF6
	running := learn ? (BfWatch and MacroRunning) : ApRunning
	H := Round((learn ? 218 : 190) * s)
	McHits := []
	DllCall("gdiplus\GdipSetCompositingMode", "Ptr", g, "Int", 1)
	DllCall("gdiplus\GdipGraphicsClear", "Ptr", g, "UInt", 0)
	DllCall("gdiplus\GdipSetCompositingMode", "Ptr", g, "Int", 0)
	; card: the panel's own, edged in the mode's colour
	PnlFillRR(g, 3 * s, 5 * s, W - 6 * s, H - 6 * s, 18 * s, 0x40000000)
	PnlFillRRGrad(g, 0, 0, W - 2 * s, H - 4 * s, 16 * s, PnlMix(PnlTh.cardTop, acc | 0xF2000000, 0.12), PnlTh.cardBot)
	PnlLineRR(g, 0.5 * s, 0.5 * s, W - 3 * s, H - 5 * s, 16 * s, (acc & 0xFFFFFF) | 0x77000000, 1.2 * s)
	PnlFillRR(g, 16 * s, 1 * s, W - 34 * s, 2 * s, 1 * s, (acc & 0xFFFFFF) | 0x99000000)
	; header: mode, state, close
	PnlCircle(g, pad + 8 * s, 24 * s, 8 * s, (acc & 0xFFFFFF) | 0x33000000)
	PnlCircle(g, pad + 8 * s, 24 * s, 4 * s, acc)
	PnlText(g, learn ? "Watch & Learn" : "Auto Appraise", pad + 24 * s, 10 * s, 170 * s, 28 * s, 16 * s, PnlTh.text, 1)
	st := running ? (learn ? "WATCHING" : "APPRAISING") : "READY"
	sc := running ? acc : PnlTh.muted
	pw := 104 * s, px := W - pad - pw - 26 * s
	PnlFillRR(g, px, 12 * s, pw, 24 * s, 12 * s, (sc & 0xFFFFFF) | 0x26000000)
	if (running)
		{
		pulse := 0.5 + 0.5 * Sin(Mod(A_TickCount, 1400) / 1400 * 6.2832)
		PnlCircle(g, px + 14 * s, 24 * s, (4 + 3 * pulse) * s, (sc & 0xFFFFFF) | (Round(70 * (1 - pulse)) << 24))
		}
	PnlCircle(g, px + 14 * s, 24 * s, 4 * s, sc)
	PnlText(g, st, px + 22 * s, 12 * s, pw - 26 * s, 24 * s, 10.5 * s, sc, 1, 1)
	PnlText(g, "×", W - pad - 20 * s, 9 * s, 20 * s, 28 * s, 17 * s, PnlTh.muted, 1, 1)
	McHits.Push({x: W - pad - 24 * s, y: 6 * s, w: 30 * s, h: 32 * s, act: "close"})
	y := 48 * s
	if (learn)
		{
		PnlText(g, "BlueFisch casts, shakes and reads catches.", pad, y, W - 2 * pad, 18 * s, 11.5 * s, PnlTh.sub)
		PnlText(g, "You play the fights - it watches and learns.", pad, y + 18 * s, W - 2 * pad, 18 * s, 11.5 * s, PnlTh.sub)
		y += 44 * s
		}
	else
		{
		IniRead, want, %SettingsFile%, Appraise, Want, %A_Space%
		IniRead, mx, %SettingsFile%, Appraise, MaxTries, 50
		; two fields: click to change
		fw := W - 2 * pad - 96 * s
		PnlFillRR(g, pad, y, fw, 30 * s, 10 * s, PnlTh.track)
		PnlText(g, "STOP ON", pad + 10 * s, y, 60 * s, 30 * s, 9.5 * s, PnlTh.muted, 1)
		PnlText(g, (want != "") ? want : "choose...", pad + 66 * s, y, fw - 74 * s, 30 * s, 12 * s, (want != "") ? PnlTh.text : PnlTh.muted, 1)
		McHits.Push({x: pad, y: y, w: fw, h: 30 * s, act: "edit"})
		PnlFillRR(g, pad + fw + 8 * s, y, 88 * s, 30 * s, 10 * s, PnlTh.track)
		PnlText(g, "MAX", pad + fw + 16 * s, y, 34 * s, 30 * s, 9.5 * s, PnlTh.muted, 1)
		PnlText(g, mx, pad + fw + 46 * s, y, 40 * s, 30 * s, 12 * s, PnlTh.text, 1)
		McHits.Push({x: pad + fw + 8 * s, y: y, w: 88 * s, h: 30 * s, act: "edit"})
		y += 40 * s
		}
	; the big button
	bw := W - 2 * pad, bh := 40 * s
	if (running)
		PnlFillRRGrad(g, pad, y, bw, bh, 14 * s, 0xFFF0605E, 0xFFD43B3B)
	else
		PnlFillRRGrad(g, pad, y, bw, bh, 14 * s, accTop, accBot)
	PnlText(g, running ? "■   STOP" : "▶   START", pad, y, bw, bh, 14 * s, 0xFFFFFFFF, 1, 1)
	McHits.Push({x: pad, y: y, w: bw, h: bh, act: "go"})
	y += bh + 10 * s
	; what is happening / what the last lesson said
	stat := (McStat != "") ? McStat : (learn ? "F1 also stops it." : "Hold the fish at the Appraiser, then START. F1 stops it.")
	if (learn and running and IsObject(TipLines) and TipLines.HasKey(7))
		stat := RegExReplace(TipLines[7], "^Current Task: ", "")
	PnlText(g, stat, pad, y, W - 2 * pad, 18 * s, 11 * s, PnlTh.chipTxt)
	if (McLast != "")
		{
		a := McLast, b := ""
		if (StrLen(a) > 56)
			{
			cut := InStr(SubStr(a, 1, 56), " ", false, 0)
			cut := cut ? cut : 56
			b := Trim(SubStr(a, cut)), a := SubStr(a, 1, cut)
			}
		PnlText(g, a, pad, y + 18 * s, W - 2 * pad, 17 * s, 10.5 * s, PnlTh.muted)
		PnlText(g, b, pad, y + 34 * s, W - 2 * pad, 17 * s, 10.5 * s, PnlTh.muted)
		}
	DllCall("gdiplus\GdipFlush", "Ptr", g, "Int", 0)
	VarSetCapacity(sz, 8, 0), NumPut(W, sz, 0, "Int"), NumPut(H, sz, 4, "Int")
	; the panel's own place (PnlRender's rule): top left of the Roblox window, or top right / bottom left
	RobloxClientRect(RobloxHwnd, rx, ry, rw, rh)
	ox := Round(16 * s), oy := Round(64 * s)
	if (PnlPos = "Top right")
		ox := rw - W - Round(16 * s)
	else if (PnlPos = "Bottom left")
		oy := rh - H - Round(110 * s)
	McX := rx + ox, McY := ry + oy
	VarSetCapacity(dst, 8, 0), NumPut(McX, dst, 0, "Int"), NumPut(McY, dst, 4, "Int")
	VarSetCapacity(src, 8, 0)
	VarSetCapacity(bf, 4, 0), NumPut(255, bf, 2, "UChar"), NumPut(1, bf, 3, "UChar")
	DllCall("UpdateLayeredWindow", "Ptr", hMcGui, "Ptr", 0, "Ptr", &dst, "Ptr", &sz, "Ptr", hMcDC, "Ptr", &src, "UInt", 0, "Ptr", &bf, "UInt", 2)
	if (!McShown and (WinActive("ahk_id " . RobloxHwnd) or (hMcEd and WinActive("ahk_id " . hMcEd))))
		{
		DllCall("ShowWindow", "Ptr", hMcGui, "Int", 4)
		McShown := true
		}
}

; a click on the card: its buttons, else a drag (the card moves and remembers where)
McClick(wParam, lParam, msg, hwnd) {
	global hMcGui, McHits, McX, McY
	if (hwnd != hMcGui)
		return
	x := lParam & 0xFFFF, y := (lParam >> 16) & 0xFFFF
	for i, h in McHits
		if (x >= h.x and x <= h.x + h.w and y >= h.y and y <= h.y + h.h)
			{
			if (h.act = "go")
				SetTimer, McGo, -10
			else if (h.act = "close")
				SetTimer, McClose, -10
			else if (h.act = "edit")
				SetTimer, McEdit, -10
			return 0
			}
	return 0
}

McGo:
if (McMode = "learn")
	gosub, WlBtn
else
	gosub, ApBtn
McRender()
return

McClose:
if (McMode = "learn")
	gosub, WlCardHide
else
	gosub, ApCardHide
return

; changing what to stop on: a small box next to the card (the mutations as a dropdown)
McEdit:
if (!hMcEd)
	{
	Gui, McEd:New, +AlwaysOnTop -Caption +ToolWindow +Border +HwndhMcEd
	McEdBg := PnlTh.gui.Card, McEdIn := PnlTh.gui.Input, McEdTx := PnlTh.gui.Text, McEdMu := PnlTh.gui.Muted
	Gui, McEd:Color, %McEdBg%, %McEdIn%
	Gui, McEd:Margin, 0, 0
	Gui, McEd:Font, s9 Norm c%McEdMu%, Segoe UI
	Gui, McEd:Add, Text, x12 y12 w250 h16, Stop on (pick one, or type several with commas):
	Gui, McEd:Font, s10 Norm c%McEdTx%, Segoe UI
	Gui, McEd:Add, ComboBox, x12 y32 w276 r14 HwndhMcEdWant, % ApMutList()
	Gui, McEd:Font, s9 Norm c%McEdMu%, Segoe UI
	Gui, McEd:Add, Text, x12 y70 w70 h22 +0x200, Max tries:
	Gui, McEd:Font, s10 Norm c%McEdTx%, Segoe UI
	Gui, McEd:Add, Edit, x84 y70 w60 h22 +Number HwndhMcEdMax
	Gui, McEd:Font, s10 Bold, Segoe UI
	Gui, McEd:Add, Button, x188 y68 w100 h26 Default gMcEdSave, Save
	}
IniRead, McEdW, %SettingsFile%, Appraise, Want, %A_Space%
IniRead, McEdM, %SettingsFile%, Appraise, MaxTries, 50
GuiControl, McEd:Text, %hMcEdWant%, %McEdW%
GuiControl, McEd:, %hMcEdMax%, %McEdM%
McEdX := McX, McEdY := McY + Round(196 * McS)
Gui, McEd:Show, x%McEdX% y%McEdY% w300 h106, BlueFisch - stop on
return

McEdSave:
GuiControlGet, McEdW, McEd:, %hMcEdWant%
GuiControlGet, McEdM, McEd:, %hMcEdMax%
if McEdM is not integer
	McEdM := 50
IniWrite, %McEdW%, %SettingsFile%, Appraise, Want
IniWrite, %McEdM%, %SettingsFile%, Appraise, MaxTries
if (hApWantE)
	{
	GuiControl, 1:Text, %hApWantE%, %McEdW%
	GuiControl, 1:, %hApMaxE%, %McEdM%
	}
Gui, McEd:Hide
if (RobloxHwnd)
	WinActivate, ahk_id %RobloxHwnd%
McRender()
return

McEdGuiEscape:
Gui, McEd:Hide
return

; every mutation in mutations.txt, A to Z, for the dropdowns
ApMutList() {
	global BfMuts
	s := ""
	for i, m in BfMuts
		s .= m.n . "`n"
	Sort, s, U
	return RTrim(StrReplace(s, "`n", "|"), "|")
}

ApCardStatus(t) {
	global McStat, McMode
	if (McMode = "appraise")
		McStat := t, McRender()
}

ApSetBtn(running) {
	global hApBtn, McMode
	BfModeLabel()
	if (hApBtn)
		GuiControl, 1:, %hApBtn%, % running ? "■  STOP" : "▶  START"
	if (McMode = "appraise")
		McRender()
}

; START / STOP (the card, the config's Start, the Start/Stop key, the Utilities page)
ApBtn:
if (ApRunning)
	{
	ApRunning := false
	return
	}
if (BfMode != "appraise")
	{
	BfModeNew := "appraise"
	gosub, BfModeSetL
	}
if (MacroRunning)
	{
	BfToast("Stop fishing first (" . StartStopKey . ")", "warn", 4000)
	return
	}
IniRead, ApWantTxt, %SettingsFile%, Appraise, Want, %A_Space%
IniRead, ApMax, %SettingsFile%, Appraise, MaxTries, 50
if (A_Gui = 1 and hApWantE)
	{
	GuiControlGet, ApWantTxt, 1:, %hApWantE%
	GuiControlGet, ApMax, 1:, %hApMaxE%
	}
if (Trim(ApWantTxt) = "")
	{
	BfToast("Type the mutation(s) to stop on first", "warn", 5000)
	return
	}
if ApMax is not integer
	ApMax := 50
; Roblox is looked up here: the appraiser can run without fishing having been started
gosub, ResolveRoblox
if (!RobloxHwnd)
	{
	BfToast("Roblox isn't open", "warn", 4000)
	return
	}
ApWant := {}, ApWantShow := ""
for ApI, ApW in StrSplit(ApWantTxt, ",")
	{
	ApW := Trim(ApW)
	if (ApW = "")
		continue
	ApWi := BfBestMatch(BfMuts, ApW, ApWd, BfMutIdx)
	ApWn := ApWi ? BfMuts[ApWi].n : ApW
	ApWant[BfKey(ApWn)] := ApWn
	ApWantShow .= (ApWantShow != "" ? ", " : "") . ApWn
	}
IniWrite, %ApWantTxt%, %SettingsFile%, Appraise, Want
IniWrite, %ApMax%, %SettingsFile%, Appraise, MaxTries
ApSetBtn(true)
if (hApWantE)
	{
	GuiControl, 1:Text, %hApWantE%, %ApWantTxt%
	GuiControl, 1:, %hApMaxE%, %ApMax%
	}
gosub, ApCardShow
ApCardStatus("Starting...")
WinActivate, ahk_id %RobloxHwnd%
WinWaitActive, ahk_id %RobloxHwnd%, , 2
BfToast("Auto appraise: looking for " . ApWantShow . " (" . StartStopKey . " stops)", "info", 4000)
BfLog("Auto appraise: looking for " . ApWantShow . ", at most " . ApMax . " tries")
ApRunning := true, ApTries := 0, ApMiss := 0, ApWhy := "", ApOptCache := ""
; the rounds run on their own timer thread, so the button can still be pressed to stop them
SetTimer, ApLoop, -800
return

ApLoop:
if (!ApRunning)
	{
	ApSetBtn(false)
	ApCardStatus("Stopped")
	return
	}
; started on the "appraise it again" screen (or after appraising by hand): the fish may already
;   have what is wanted - read before spending anything
ApHave := ApPlateWanted(ApWant) . ""
if (ApHave = "")
	ApHave := ApNoticeMutation(ApNotice())
if (ApHave != "" and ApWant.HasKey(BfKey(ApHave)))
	{
	ApRunning := false
	ApSetBtn(false)
	ApCardStatus("Already has " . ApHave . " - nothing spent")
	BfLog("Auto appraise: the fish already has " . ApHave . " - nothing spent")
	BfToast("The fish already has " . ApHave . " - nothing to do", "ok", 7000)
	return
	}
while (ApRunning)
	{
	if (!WinActive("ahk_id " . RobloxHwnd))
		{
		ApWhy := "Roblox was not in front"
		break
		}
	; "Can you appraise it again?" stays put round after round: click where it was, and read the
	;   dialogue again only when that click changed nothing
	if (IsObject(ApOptCache))
		opt := ApOptCache, kind := "again"
	else
		opt := ApFindOption(kind)
	if (kind = "money")
		{
		ApWhy := "not enough C$"
		break
		}
	if (!IsObject(opt))
		{
		ApMiss++
		if (ApMiss = 2 or ApMiss = 8)
			BfLog("Auto appraise: no option found yet, read: " . SubStr(StrReplace(ApLastRead, "`n", " | "), 1, 200))
		ApCardStatus("Looking for the Appraiser's options...")
		; the options come up a moment after the Appraiser's line: E only after about 3 s
		if (ApMiss = 8)
			send {e}
		if (ApMiss >= 16)
			{
			ApWhy := "the Appraiser's dialogue isn't open (stand next to it holding the fish)"
			break
			}
		sleep 250
		continue
		}
	if (kind = "skip")
		{
		; his line, once or twice in a row, to bring the options up sooner
		ApSkips := (ApSkips + 0) + 1
		if (ApSkips <= 3)
			{
			ApClick(opt[1], opt[2])
			sleep 150
			continue
			}
		ApMiss++
		sleep 250
		continue
		}
	ApMiss := 0, ApSkips := 0
	if (kind = "appraise" or kind = "again")
		{
		if (ApTries >= ApMax)
			{
			ApWhy := ApMax . " appraisals done"
			break
			}
		ApBefore := ApNotice()
		}
	ApClick(opt[1], opt[2])
	if (kind = "appraise")
		{
		sleep 250
		continue
		}
	; the result notice: wait for it to change (up to 2.5 s; 1.5 s after a remembered click)
	ApT0 := A_TickCount, ApMut := "", ApSeen := "", ApChanged := false
	ApWaitMs := IsObject(ApOptCache) ? 1500 : 2500
	while (ApRunning and A_TickCount - ApT0 < ApWaitMs)
		{
		sleep 250
		ApSeen := ApNotice()
		if (ApSeen != "" and ApSeen != ApBefore)
			{
			ApChanged := true
			break
			}
		}
	if (!ApChanged and IsObject(ApOptCache))
		{
		; the remembered place did nothing: the first time it most likely only skipped the
		;   Appraiser's typing (the options were not up yet) - click it again; the second time
		;   the camera or the dialogue moved - find it again
		ApCacheFail := (ApCacheFail + 0) + 1
		if (ApCacheFail >= 2)
			ApOptCache := "", ApCacheFail := 0
		continue
		}
	ApCacheFail := 0
	ApTries++
	if (kind = "again" and ApChanged)
		ApOptCache := opt
	ApMut := ApNoticeMutation(ApSeen, ApBefore)
	; no new notice to go by (covered, faded): the fish's nameplate says it too
	if (!ApChanged)
		{
		ApP := ApPlateWanted(ApWant)
		if (ApP != "")
			ApMut := ApP
		}
	BfLog("Auto appraise " . ApTries . ": " . (ApMut != "" ? ApMut : "no wanted change") . "  (read: " . SubStr(StrReplace(ApSeen, "`n", " | "), 1, 120) . ")")
	Tip(7, "Auto appraise " . ApTries . "/" . ApMax . ": " . (ApMut != "" ? ApMut : "-"))
	ApCardStatus("Try " . ApTries . "/" . ApMax . ": " . (ApMut != "" ? ApMut : "no wanted mutation"))
	if (ApMut != "" and ApWant.HasKey(BfKey(ApMut)))
		{
		ApWhy := "got " . ApMut . " after " . ApTries . " appraisals"
		BfToast("Auto appraise: " . ApMut . "!", "ok", 10000)
		WhEvent("appraise", "Got " . ApMut . " after " . ApTries . " tries")
		break
		}
	sleep 120
	}
ApRunning := false
ApOptCache := ""
ApSetBtn(false)
ApCardStatus("Stopped: " . (ApWhy != "" ? ApWhy : "by you"))
Tip(7, "")
BfLog("Auto appraise stopped: " . (ApWhy != "" ? ApWhy : "by the player"))
if (ApWhy != "" and !InStr(ApWhy, "got "))
	{
	BfToast("Auto appraise stopped: " . ApWhy, "warn", 7000)
	BfTelLog("auto appraise: " . ApWhy)
	}
return

; the option to click next: [x, y] in the client, kind = again / yes / appraise / money (not
;   enough C$). The dialogue floats in the world, so with the camera close it is huge and runs off
;   the screen, far away it is tiny: most of the screen is read (not the chat on the left or the
;   banner at the top), and options are told by their own look - a line starting with "1." or
;   ["  - not by where they sit (the player's last line, greyed, has neither). Nothing found: read
;   again 4x enlarged in the middle, for tiny far-away text.
ApFindOption(ByRef kind) {
	global RobloxHwnd, ApLastRead, ApSkips
	kind := "", ApLastRead := ""
	RobloxClientRect(RobloxHwnd, ox, oy, ow, oh)
	for pass, a in [[0.22, 0.12, 0.77, 0.68, 0], [0.30, 0.30, 0.45, 0.40, 2]]
		{
		x := Round(ow * a[1]), y := Round(oh * a[2]), w := Round(ow * a[3]) - 2, h := Round(oh * a[4])
		ApLastRead := BfOcr(x, y, w, h, words, px, a[5])
		lines := {}
		for i, wd in words
			{
			if (!lines.HasKey(wd.ln))
				lines[wd.ln] := {t: "", x: wd.x, y: wd.y, h: wd.h, x2: wd.x + wd.w}
			l := lines[wd.ln], l.t .= wd.t . " "
			l.x := Min(l.x, wd.x), l.x2 := Max(l.x2, wd.x + wd.w), l.y := Min(l.y, wd.y), l.h := Max(l.h, wd.h)
			}
		best := "", rank := 0
		; "That'll cost 5 C$. Ready?": the options are Yes / No, so a lone "Yes" is the option even
		;   when a name tag runs through it and spoils its "1.[" look
		;   ("Yes" with "No" just under it: a chat bubble saying "yes" over someone's head has no "No")
		if (RegExMatch(ApLastRead, "i)Ready\s*\?"))
			for i, wd in words
				{
				if (!RegExMatch(wd.t, "i)^\W*yes\W*$"))
					continue
				for j, w2 in words
					if (RegExMatch(w2.t, "i)^\W*no\W*$") and w2.y > wd.y + wd.h * 0.4 and w2.y < wd.y + wd.h * 4
						and Abs(w2.x - wd.x) < wd.h * 6)
						{
						best := [x + wd.x + Round(wd.w / 2), y + wd.y + Round(wd.h / 2)], rank := 2
						break
						}
				if (rank)
					break
				}
		for k, l in lines
			{
			t := Trim(l.t)
			if (RegExMatch(t, "i)not enough|can't afford|cannot afford"))
				{
				kind := "money"
				return ""
				}
			; an option: "1. [" or "[""" anywhere in the line (a name tag can sit in front of it on
			;   the same line, "816 (@...) 1.[""Yes!""]"), or a line that starts "1."
			if (!RegExMatch(t, "\[\s*[""“”']|\d\s*[.,:]\s*\[|^\W*[0-9Il]\s*[.,:]"))
				continue
			r := RegExMatch(t, "i)again") ? 3 : (RegExMatch(t, "i)\byes\b") ? 2 : (RegExMatch(t, "i)apprais\w* this") ? 1 : 0))
			if (r > rank)
				{
				; the middle of what is on screen of that line (a huge line can run off the edge)
				cx := x + Round((l.x + Min(l.x2, w - 4)) / 2)
				rank := r, best := [cx, y + l.y + Round(l.h / 2)]
				}
			}
		if (rank)
			break
		; no option yet, but the Appraiser is still typing his line: clicking his line skips it
		;   (three times at most, then the enlarged read below gets its turn)
		if (pass = 1 and ApSkips < 3)
		for k, l in lines
			if (RegExMatch(l.t, "i)That'?ll cost|Ready\s*\?|anything else|How can I help|Hello, dear")
				and !RegExMatch(l.t, "\[\s*[""“”']|\d\s*[.,:]\s*\["))
				{
				kind := "skip"
				return [x + Round((l.x + Min(l.x2, w - 4)) / 2), y + l.y + Round(l.h / 2)]
				}
		}
	kind := (rank = 3) ? "again" : (rank = 2) ? "yes" : (rank = 1) ? "appraise" : ""
	return best
}

ApClick(cx, cy) {
	MouseMove, % cx + 3, % cy, 0
	sleep 60
	MouseMove, %cx%, %cy%, 0
	sleep 90
	send {lbutton down}
	sleep 50
	send {lbutton up}
}

; a wanted mutation on the held fish's nameplate (its mutation sits on the line above the fish's
;   name, over the player): the middle of the screen, a line that is that mutation on its own.
;   Returns its name, or "".
ApPlateWanted(want) {
	global RobloxHwnd
	RobloxClientRect(RobloxHwnd, ox, oy, ow, oh)
	; only your own nameplate: the camera keeps your character in the middle of the screen, so
	;   a mutation line counts only when it is centred (another player's fish beside you is not)
	x := Round(ow * 0.3), y := Round(oh * 0.3)
	BfOcr(x, y, Round(ow * 0.4), Round(oh * 0.5), words, px, 0)
	lines := {}
	for i, wd in words
		{
		if (!lines.HasKey(wd.ln))
			lines[wd.ln] := {t: "", x: wd.x, x2: wd.x + wd.w}
		l := lines[wd.ln], l.t .= wd.t . " ", l.x := Min(l.x, wd.x), l.x2 := Max(l.x2, wd.x + wd.w)
		}
	for n, l in lines
		{
		if (Abs(x + (l.x + l.x2) / 2 - ow / 2) > ow * 0.06)
			continue
		lk := BfKey(l.t)
		if (StrLen(lk) < 3)
			continue
		for k, nm in want
			if (lk = k or (StrLen(k) >= 6 and StrLen(lk) <= StrLen(k) + 2 and InStr(lk, k)))
				return nm
		}
	return ""
}

; the notices on the right ("Appraised Crimson Driftwood", "Weight Depressed ↓ 0.1kg",
;   "Mutation Changed ↑ Translucent", "Mutation Removed ↓"), one line each. A weight line or a
;   stacked notice moves them up and down, so a tall strip of the right side is read.
ApNotice() {
	global RobloxHwnd
	RobloxClientRect(RobloxHwnd, ox, oy, ow, oh)
	return Trim(BfOcr(Round(ow * 0.74), Round(oh * 0.5), Round(ow * 0.26) - 2, Round(oh * 0.4), words, px, 0), "`r`n ")
}

; what this appraisal did to the mutation: only lines that were not there before it count
;   (older notices stay up for a few seconds). A name from mutations.txt; "" for removed or none.
ApNoticeMutation(t, before := "") {
	global BfMuts, BfMutIdx
	old := {}
	Loop, Parse, before, `n, `r
		old[Trim(A_LoopField)] := 1
	res := ""
	Loop, Parse, t, `n, `r
		{
		ln := Trim(A_LoopField)
		if (ln = "" or old.HasKey(ln))
			continue
		if (RegExMatch(ln, "i)Mutation\W*Remov"))
			res := ""
		else if (RegExMatch(ln, "i)Changed\W*([A-Za-z][A-Za-z' -]*)", m))
			{
			nm := Trim(m1, " -")
			i := BfBestMatch(BfMuts, nm, d, BfMutIdx)
			if (!i)
				i := BfBestMatch(BfMuts, StrSplit(nm, " ")[1], d, BfMutIdx)
			res := i ? BfMuts[i].n : ""
			}
		}
	return res
}

BfCommUseNow:
if (BfTelOn != 1)
	{
	BfToast("Community tuning needs General > Help improve BlueFisch switched on", "warn", 6000)
	return
	}
if (BfTuneLastKey = "")
	{
	BfToast("Fish one fight with the rod first, then try again", "warn", 5000)
	return
	}
BfCommForce := true
SetTimer, BfCommFetch, -10
return

BfCommApplyNow:
BfCommForce := false
BfCommF := DataDir . "\Tuning.ini"
IniRead, BfCommNm, %BfCommF%, %BfTuneLastKey%, Name, %A_Space%
IniRead, BfCommEn, %BfCommF%, %BfTuneLastKey%, Ench, %A_Space%
IniRead, BfCommBp, %BfCommF%, %BfTuneLastKey%, BarPct, 0
BfCommV := BfCommFor((BfCommNm = "Unknown rod") ? "" : BfCommNm, BfCommEn, ControlMode, ((SpecialRod = "Auto" or SpecialRod = "Normal" or SpecialRod = "Thalassar's Ruin") ? "None" : SpecialRod), BfCommBp, BfCommFrom)
if (!IsObject(BfCommV))
	{
	BfToast("No community tuning for this rod yet (it needs 3 players and 30 fights)", "info", 6000)
	return
	}
IniWrite, % BfCommV[1], %BfCommF%, %BfTuneLastKey%, Kp
IniWrite, % BfCommV[2], %BfCommF%, %BfTuneLastKey%, Kd
IniWrite, % BfCommV[3], %BfCommF%, %BfTuneLastKey%, Sd
IniWrite, 0, %BfCommF%, %BfTuneLastKey%, CandOn
IniWrite, 0, %BfCommF%, %BfTuneLastKey%, Score
; the self-tune starts its search again from these values (a fresh average, full-size steps)
IniWrite, 0, %BfCommF%, %BfTuneLastKey%, Fights
for BfCommI, BfCommK in ["dKp", "dKd", "dSd"]
	IniDelete, %BfCommF%, %BfTuneLastKey%, %BfCommK%
BfLog("Community tuning put on " . BfTuneLastKey . ": " . BfCommFrom . " (Kp " . BfCommV[1] . ", Kd " . BfCommV[2] . ", stopping " . BfCommV[3] . ")")
BfToast("Using " . BfCommFrom . " from the next fight", "ok", 5000)
return

; names out of a log: Roblox name tags ("816 (@boogoo816)") and other players in catch messages
;   ("17ili has caught an Orca!")
BfScrub(t) {
	t := RegExReplace(t, "\S*\s*\(@[\w.]+\)", "(name)")
	t := RegExReplace(t, "@[\w.]{2,}", "@name")
	t := RegExReplace(t, "\b[\w.]{2,}(?= has caught\b)", "someone")
	return t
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
	BfTelPost(BfJson(d))
	BfLog("Community stats: log sent (" . why . ")")
}

; ---- Smart steering: each rod's own physics, learned from every fight, and a look ahead -------------
; While a bar is played, every frame adds to what is known about the rod in hand (kept per rod in
;   Tuning.ini, [phys_<rod>]): how fast its bar speeds up while the button is held (aUp) and falls
;   back while it is let go (aDn), and its top speed (vMax) - from the measured bar position, with
;   the walls left out. It learns whether Smart steering is on or not, so it is ready when switched on.
; Smart steering (General > Smart steering) then steers with it: every frame it plays the next half
;   second forward for 22 ways of holding and letting go (hold for k frames then let go, or let go
;   then hold) against where the fish is heading, and does the first step of the one that keeps the
;   fish nearest the middle of the bar, with a heavy cost on the fish leaving it. Until a rod has
;   been learned (about 4 s of each), the usual steering plays it.

BfPhysLearn(t, barX, held, halfW) {
	global BfPhys, BfPhysHeld, BfPhysHeldT, BfPhysChg, BfPhysBuf, BfPhysFitT, FishBarLeft, FishBarRight
	static win := 0.25, lat := 0.07
	if (!IsObject(BfPhys))
		return
	; the button's last changes, for the look ahead (presses still on their way)
	if (held != BfPhysHeld)
		{
		BfPhysHeld := held, BfPhysHeldT := t, BfPhysBuf := []
		BfPhysChg.Push([A_TickCount, held])
		if (BfPhysChg.Length() > 8)
			BfPhysChg.RemoveAt(1)
		}
	; at a wall the bar stops, and a long gap says nothing: start the stretch again
	if (halfW < 4 or barX - halfW <= FishBarLeft + 6 or barX + halfW >= FishBarRight - 6
		or (BfPhysBuf.Length() and t - BfPhysBuf[BfPhysBuf.Length()][1] > 0.1))
		{
		BfPhysBuf := []
		return
		}
	; the press shows on the bar a little late
	if (t - BfPhysHeldT < lat)
		return
	BfPhysBuf.Push([t, barX])
	while (BfPhysBuf.Length() and BfPhysBuf[1][1] < t - win)
		BfPhysBuf.RemoveAt(1)
	n := BfPhysBuf.Length()
	if (n < 5 or BfPhysBuf[n][1] - BfPhysBuf[1][1] < win * 0.8 or t - BfPhysFitT < win / 2)
		return
	; a smooth curve through the stretch (x = c0 + c1 u + c2 u^2): single frames jitter by a few
	;   pixels, which made speeds from one frame to the next useless for this
	tm := 0
	for k, b in BfPhysBuf
		tm += b[1]
	tm /= n
	s0 := 0.0, s1 := 0.0, s2 := 0.0, s3 := 0.0, s4 := 0.0, t0 := 0.0, t1 := 0.0, t2 := 0.0
	for k, b in BfPhysBuf
		{
		u := b[1] - tm, u2 := u * u
		s0 += 1, s1 += u, s2 += u2, s3 += u2 * u, s4 += u2 * u2
		t0 += b[2], t1 += b[2] * u, t2 += b[2] * u2
		}
	det := s0 * (s2 * s4 - s3 * s3) - s1 * (s1 * s4 - s3 * s2) + s2 * (s1 * s3 - s2 * s2)
	if (Abs(det) < 1e-15)
		return
	c1 := (s0 * (t1 * s4 - s3 * t2) - t0 * (s1 * s4 - s3 * s2) + s2 * (s1 * t2 - t1 * s2)) / det
	c2 := (s0 * (s2 * t2 - t1 * s3) - s1 * (s1 * t2 - t1 * s2) + t0 * (s1 * s3 - s2 * s2)) / det
	BfPhysFitT := t
	a := 2 * c2
	vE := c1 + 2 * c2 * (t - tm), vS := c1 + 2 * c2 * (BfPhysBuf[1][1] - tm)
	if (Abs(a) > 40000 or Abs(vE) > 8000)
		return
	; speeding up (held) / falling back (let go): only while clearly below top speed
	if (BfPhys.vMax <= 0 or Max(Abs(vE), Abs(vS)) < 0.8 * BfPhys.vMax)
		{
		if (held)
			BfPhys.aUp := (BfPhys.nUp < 60) ? (BfPhys.aUp * BfPhys.nUp + a) / (BfPhys.nUp + 1) : BfPhys.aUp * 0.97 + a * 0.03, BfPhys.nUp++
		else
			BfPhys.aDn := (BfPhys.nDn < 60) ? (BfPhys.aDn * BfPhys.nDn - a) / (BfPhys.nDn + 1) : BfPhys.aDn * 0.97 - a * 0.03, BfPhys.nDn++
		}
	; top speed: what it reaches, and settles at when held (or let go) a while
	if (Abs(vE) > BfPhys.vMax)
		BfPhys.vMax := (BfPhys.vMax > 0) ? BfPhys.vMax * 0.8 + Abs(vE) * 0.2 : Abs(vE)
	else if (t - BfPhysHeldT > 0.45 and Abs(a) < 0.3 * Max(BfPhys.aUp, BfPhys.aDn, 1))
		BfPhys.vMax := BfPhys.vMax * 0.95 + Abs(vE) * 0.05
}

; at the start of a fight: the rod's model (or a fresh one). It is kept as a share of the bar's
;   width per second, so it holds at any window size. A rod that wasn't recognised isn't learned.
BfPhysLoad() {
	global BfPhys, BfPhysKey, DataDir, BfPhysPV, BfPhysHeldT, BfRodName, FishBarLeft, FishBarRight
	global BfPhysChg, BfPhysBuf, BfPhysFitT, BfSmartOff, BfSmartUsed, BfSmartOutN, BfBrkHist
	global DreamInv, DreamHist, DreamCheckT, DreamStreak, DreamT0
	BfBrkHist := []
	DreamInv := false, DreamHist := [], DreamCheckT := 0, DreamStreak := 0, DreamT0 := A_TickCount
	BfPhys := "", BfPhysKey := "", BfPhysPV := "", BfPhysHeldT := 0, BfPhysChg := [], BfPhysBuf := [], BfPhysFitT := 0
	BfSmartOff := false, BfSmartUsed := false, BfSmartOutN := 0
	span := FishBarRight - FishBarLeft
	if (BfRodName = "" or span < 50)
		return
	BfPhysKey := "phys2_" . BfKey(BfRodName)
	f := DataDir . "\Tuning.ini"
	IniRead, u, %f%, %BfPhysKey%, aUp, 0
	IniRead, d, %f%, %BfPhysKey%, aDn, 0
	IniRead, m, %f%, %BfPhysKey%, vMax, 0
	IniRead, nu, %f%, %BfPhysKey%, nUp, 0
	IniRead, nd, %f%, %BfPhysKey%, nDn, 0
	IniRead, bad, %f%, %BfPhysKey%, Bad, 0
	BfPhys := {aUp: u * span, aDn: d * span, vMax: m * span, nUp: nu + 0, nDn: nd + 0, bad: bad + 0, span: span}
}

; at the end of a fight
BfPhysSave() {
	global BfPhys, BfPhysKey, DataDir, BfSmartOff, BfSmartUsed
	if (!IsObject(BfPhys) or BfPhysKey = "")
		return
	; a rod Smart steering keeps letting slip (3 fights more than it plays cleanly) learns again
	if (BfSmartUsed)
		{
		BfPhys.bad := BfSmartOff ? BfPhys.bad + 1 : Max(0, BfPhys.bad - 1)
		if (BfPhys.bad >= 3)
			{
			BfLog("Smart steering: this rod kept slipping with it - learning the rod again")
			BfPhys.aUp := 0, BfPhys.aDn := 0, BfPhys.vMax := 0, BfPhys.nUp := 0, BfPhys.nDn := 0, BfPhys.bad := 0
			}
		}
	f := DataDir . "\Tuning.ini"
	sp := BfPhys.span
	IniWrite, % Round(BfPhys.aUp / sp, 4), %f%, %BfPhysKey%, aUp
	IniWrite, % Round(BfPhys.aDn / sp, 4), %f%, %BfPhysKey%, aDn
	IniWrite, % Round(BfPhys.vMax / sp, 4), %f%, %BfPhysKey%, vMax
	IniWrite, % Min(BfPhys.nUp, 100000), %f%, %BfPhysKey%, nUp
	IniWrite, % Min(BfPhys.nDn, 100000), %f%, %BfPhysKey%, nDn
	IniWrite, % BfPhys.bad, %f%, %BfPhysKey%, Bad
	BfPhys := ""
}

BfSmartReady() {
	global BfPhys
	return (IsObject(BfPhys) and BfPhys.nUp >= 40 and BfPhys.nDn >= 40 and BfPhys.aUp > 50 and BfPhys.aDn > 50 and BfPhys.vMax > 40)
}

; hold (true) or let go (false) now. What was pressed in the last 50 ms hasn't reached the bar yet,
;   so that is played first; then 26 plans over the next half second (hold for k steps and then let
;   go, or let go and then hold, k = 1..13) against where the fish is heading, and the first step
;   of the cheapest is done: the cost is how far the fish is from the bar's middle, and much more
;   once it is past 70 % of the way to the bar's edge.
BfSmartDecide(barX, barV, fishX, fishV, width, heldNow) {
	global BfPhys, BfPhysChg, FishBarLeft, FishBarRight
	static lat := 50, sub := 10, stp := 0.04, nStp := 13
	halfW := width / 2
	lo := FishBarLeft + halfW, hi := FishBarRight - halfW
	aU := BfPhys.aUp, aD := BfPhys.aDn, vM := BfPhys.vMax
	x := barX, v := Max(-vM, Min(vM, barV))
	now := A_TickCount, n := BfPhysChg.Length()
	t := now - lat
	while (t < now)
		{
		; what was pressed at that moment: the last change at or before it
		down := heldNow
		i := n
		while (i >= 1)
			{
			if (BfPhysChg[i][1] <= t)
				{
				down := BfPhysChg[i][2]
				break
				}
			down := !BfPhysChg[i][2]
			i--
			}
		v := Max(-vM, Min(vM, v + (down ? aU : -aD) * sub / 1000))
		x := x + v * sub / 1000
		if (x < lo)
			x := lo, v := 0
		else if (x > hi)
			x := hi, v := 0
		t += sub
		}
	fv := Max(-vM, Min(vM, fishV)) * 0.3
	inner := halfW * 0.70
	best := heldNow, bestC := -1
	Loop, 2
		{
		holdFirst := (A_Index = 1)
		k := 1
		while (k <= nStp)
			{
			cx := x, cv := v, cost := 0
			Loop, %nStp%
				{
				down := (A_Index <= k) ? holdFirst : !holdFirst
				cv := cv + (down ? aU : -aD) * stp
				cv := (cv > vM) ? vM : (cv < -vM) ? -vM : cv
				cx := cx + cv * stp
				if (cx < lo)
					cx := lo, cv := 0
				else if (cx > hi)
					cx := hi, cv := 0
				ft := lat / 1000 + A_Index * stp
				fp := fishX + fv * ((ft < 0.15) ? ft : 0.15)
				e := Abs(cx - fp)
				cost += e * e
				if (e > inner)
					cost += (e - inner) * (e - inner) * 40
				}
			if (bestC < 0 or cost < bestC)
				bestC := cost, best := holdFirst
			k++
			}
		}
	return best
}

; ---- Dreambreaker: when are the controls the wrong way round? -----------------------------------
; The wiki: after 40 % progress the screen's edges dim and the input is inverted. Rather than
;   trust a number (or read the dimming), the bar itself is watched. Over the last 1.2 s, each
;   frame's change in the bar's speed is set against what was pressed 0.08-0.3 s before it (a
;   press shows late): held should speed it up to the right, let go to the left. A bar pinned
;   against a wall counts too: pushing away from the wall and staying pinned means the other way
;   round. When the frames clearly say "the other way round" (45 % of the weight against) at 3
;   checks in a row (one every 0.1 s), the steering flips; the same the other way flips it back.
;   Each fight starts the right way round. In tests on simulated bars (slow to fast, little to
;   a lot of jitter, presses landing 0.08-0.25 s late) it never flipped wrongly and found a real
;   flip in about 1.7 s.
DreamInvCheck(barX, barV, down, halfW) {
	global DreamInv, DreamHist, DreamCheckT, DreamStreak, DreamT0, FishBarLeft, FishBarRight
	static win := 1200, uFrom := 300, uTo := 80, thr := 0.45, minN := 10, streakN := 3
	now := A_TickCount
	if (!IsObject(DreamHist))
		DreamHist := []
	DreamHist.Push([now, barX, barV, down ? 1 : -1])
	while (DreamHist.Length() > 3 and DreamHist[1][1] < now - win - uFrom)
		DreamHist.RemoveAt(1)
	if (now - DreamCheckT < 100 or now - DreamT0 < 600)
		return
	DreamCheckT := now
	span := FishBarRight - FishBarLeft
	if (span <= 0)
		return
	lo := FishBarLeft + 6, hi := FishBarRight - 6, wallK := span * 0.5
	num := 0.0, den := 0.0, cnt := 0
	n := DreamHist.Length()
	i := 3
	while (i <= n)
		{
		h1 := DreamHist[i], h0 := DreamHist[i - 2]
		i++
		if (h1[1] < now - win or h1[1] = h0[1])
			continue
		; what was pressed shortly before this frame
		uS := 0, uN := 0
		for k, h in DreamHist
			{
			if (h[1] > h1[1] - uTo)
				break
			if (h[1] >= h1[1] - uFrom)
				uS += h[4], uN++
			}
		if (!uN)
			continue
		u := uS / uN
		atL := (h1[2] - halfW <= lo and h0[2] - halfW <= lo), atR := (h1[2] + halfW >= hi and h0[2] + halfW >= hi)
		if (atL or atR)
			{
			if (Abs(u) < 0.7)
				continue
			away := atL ? (u > 0) : (u < 0)
			num += away ? -wallK : wallK, den += wallK, cnt++
			continue
			}
		if (h1[2] - halfW <= lo or h1[2] + halfW >= hi or h0[2] - halfW <= lo or h0[2] + halfW >= hi)
			continue
		a := (h1[3] - h0[3]) * 1000.0 / (h1[1] - h0[1])
		num += u * a, den += Abs(u * a), cnt++
		}
	if (den <= 0 or cnt < minN)
		return
	c := num / den
	DreamStreak := ((!DreamInv and c < -thr) or (DreamInv and c > thr)) ? DreamStreak + 1 : 0
	if (DreamStreak >= streakN)
		{
		DreamStreak := 0
		DreamInv := !DreamInv
		; what was learned the old way round says nothing about the new one
		DreamHist := [DreamHist[n]]
		BfLog("Dreambreaker: the controls are " . (DreamInv ? "inverted now - steering flipped" : "back to normal"))
		}
}

; ---- steering a heavy, late bar (Halibut Harpoon) ---------------------------------------------------
; The recordings showed the Halibut bar keeps going for about half a second after a press changes:
;   it speeds up at about 1.3 track widths/s^2 held, falls back at about 1.5 let go, tops out at
;   about 0.65 widths/s, and a press shows about 0.2 s late. Steering by where the bar is now,
;   the press always came too late, so it slid from one side of a still fish to the other.
; Here the presses still on their way are played first (where the bar will really be once they
;   land), then: let go when the bar couldn't stop before the fish otherwise, hold when it couldn't
;   stop coming the other way, and in between alternate to hover. The rod's own learned values
;   are used once known (a little lower, and the delay taken a little long: in tests, guessing
;   that way round kept the fish in, the other way round less so).
BfBrakeDecide(barX, barV, fishX, held) {
	global BfPhys, BfBrkHist, FishBarLeft, FishBarRight, RunWidth
	static lag := 220, sub := 10
	span := FishBarRight - FishBarLeft
	if (IsObject(BfPhys) and BfPhys.nUp >= 40 and BfPhys.nDn >= 40 and BfPhys.aUp > 50 and BfPhys.aDn > 50 and BfPhys.vMax > 40)
		aU := BfPhys.aUp * 0.9, aD := BfPhys.aDn * 0.9, vM := BfPhys.vMax
	else
		aU := 1.3 * span * 0.9, aD := 1.5 * span * 0.9, vM := 0.65 * span
	if (!IsObject(BfBrkHist))
		BfBrkHist := []
	halfW := RunWidth / 2, lo := FishBarLeft + halfW, hi := FishBarRight - halfW
	x := barX, v := Max(-vM, Min(vM, barV))
	now := A_TickCount, n := BfBrkHist.Length()
	t := now - lag
	while (t < now)
		{
		; what was pressed at that moment: the last change at or before it
		down := held
		i := n
		while (i >= 1)
			{
			if (BfBrkHist[i][1] <= t)
				{
				down := BfBrkHist[i][2]
				break
				}
			down := !BfBrkHist[i][2]
			i--
			}
		v := Max(-vM, Min(vM, v + (down ? aU : -aD) * sub / 1000))
		x := x + v * sub / 1000
		if (x < lo)
			x := lo, v := 0
		else if (x > hi)
			x := hi, v := 0
		t += sub
		}
	; where it would come to rest if braked from there (let go to brake going right, hold going left)
	s := (x - fishX) + v * Abs(v) / (2 * ((v > 0) ? aD : aU))
	dead := Max(3, RunWidth * 0.015)
	want := (s > dead) ? false : (s < -dead) ? true : !held
	if (n = 0 or BfBrkHist[n][2] != want)
		{
		BfBrkHist.Push([now, want])
		if (BfBrkHist.Length() > 40)
			BfBrkHist.RemoveAt(1)
		}
	return want
}

; ---- rod colours from a snapshot -------------------------------------------------------------------
; When a rod's minigame is on screen but BlueFisch can't play it (the shake or the bar search runs
;   out while the track's edges are visible), and the player ticked "send a picture of the minigame
;   bar", a crop of just the minigame strip goes to the stats sheet. The sheet's script asks a vision
;   AI for the bar, fish and track colours and answers with them. BlueFisch checks them against the
;   same crop (the nearest real pixel colours, a bar 20+ px wide, a fish 3-40 px) and keeps them for
;   that rod in rodcolors.ini; the sheet shares them with everyone. At most one try per rod a run.

BfShotMaybe(why) {
	global BfTelOn, BfShotOn, BfTelUrl, BfShotReq, BfShotDone, BfRodName, UiEdgeOn, RobloxHwnd
	if (BfTelOn != 1 or BfShotOn != 1 or BfTelUrl = "" or IsObject(BfShotReq) or !RobloxHwnd)
		return
	if (!IsObject(BfShotDone))
		BfShotDone := {}
	k := "k" . BfKey(BfRodName != "" ? BfRodName : "unknown")
	if (BfShotDone.HasKey(k) or BfShotDone.Count() >= 4)
		return
	CaptureStrip()
	CaptureEdgeStrips()
	if (!(UiEdgeOn and TrackEdgesVisible()))
		return
	BfShotDone[k] := 1
	BfShotSend(why)
}

; the strip: the track with 80 px above (fish icons, the line) and 60 below
BfShotGrab(ByRef w, ByRef h, ByRef trTop, ByRef trBot) {
	static hDC := 0, hBM := 0, pBits := 0, bw := 0, bh := 0
	global hCaptureScreenDC, RobloxHwnd, FishBarLeft, FishBarRight, FishBarTop, FishBarBottom
	x0 := Round(FishBarLeft) - 40, y0 := Round(FishBarTop) - 80
	w := Round(FishBarRight - FishBarLeft) + 80, h := Round(FishBarBottom - FishBarTop) + 140
	trTop := 80, trBot := Round(FishBarBottom - FishBarTop) + 80
	if (w < 40 or h < 40 or !hCaptureScreenDC)
		return 0
	if (bw != w or bh != h)
		{
		if (hBM)
			DllCall("DeleteObject", "Ptr", hBM)
		if (!hDC)
			hDC := DllCall("CreateCompatibleDC", "Ptr", hCaptureScreenDC, "Ptr")
		VarSetCapacity(bi, 40, 0)
		NumPut(40, bi, 0, "UInt"), NumPut(w, bi, 4, "Int"), NumPut(-h, bi, 8, "Int")
		NumPut(1, bi, 12, "UShort"), NumPut(32, bi, 14, "UShort")
		hBM := DllCall("CreateDIBSection", "Ptr", hDC, "Ptr", &bi, "UInt", 0, "Ptr*", pBits, "Ptr", 0, "UInt", 0, "Ptr")
		if (!hBM)
			return 0
		DllCall("SelectObject", "Ptr", hDC, "Ptr", hBM, "Ptr")
		bw := w, bh := h
		}
	RobloxClientRect(RobloxHwnd, cwx, cwy)
	DllCall("BitBlt", "Ptr", hDC, "Int", 0, "Int", 0, "Int", w, "Int", h, "Ptr", hCaptureScreenDC, "Int", cwx + x0, "Int", cwy + y0, "UInt", 0x00CC0020)
	return pBits
}

BfB64File(path) {
	f := FileOpen(path, "r")
	if (!IsObject(f))
		return ""
	n := f.Length, VarSetCapacity(buf, n, 0), f.RawRead(buf, n), f.Close()
	DllCall("crypt32\CryptBinaryToStringW", "Ptr", &buf, "UInt", n, "UInt", 0x40000001, "Ptr", 0, "UInt*", chars)
	VarSetCapacity(out, chars * 2, 0)
	DllCall("crypt32\CryptBinaryToStringW", "Ptr", &buf, "UInt", n, "UInt", 0x40000001, "Str", out, "UInt*", chars)
	return out
}

BfShotSend(why) {
	global BfTelUrl, BfTelId, BfTelNick, BfVer, BfRodName, BfRodEnch, SpecialRod, FishingMethod, DataDir
	global BfShotReq, BfShotT, BfShotRod, BfShotW, BfShotH, BfShotTop, BfShotBot, BfShotBits, FishColor, BarLeftColor
	p := BfShotGrab(w, h, trTop, trBot)
	if (!p)
		return
	; keep a copy of the pixels for checking the answer
	VarSetCapacity(BfShotBits, w * h * 4, 0)
	DllCall("RtlMoveMemory", "Ptr", &BfShotBits, "Ptr", p, "UPtr", w * h * 4)
	BfShotW := w, BfShotH := h, BfShotTop := trTop, BfShotBot := trBot, BfShotRod := BfRodName
	dir := DataDir . "\Logs\Shots"
	if !InStr(FileExist(dir), "D")
		FileCreateDir, %dir%
	FormatTime, st, , yyyy-MM-dd_HH-mm-ss
	f := dir . "\" . st . "_" . RegExReplace(BfRodName != "" ? BfRodName : "rod", "[^\w' -]") . ".png"
	if (!BfSavePng(p, w, h, f))
		return
	b64 := BfB64File(f)
	if (b64 = "" or StrLen(b64) > 1800000)
		return
	d := {kind: "shot", v: BfVer, id: BfTelId, nick: BfTelNick, why: why, rod: BfRodName, ench: BfRodEnch, special: SpecialRod
		, method: FishingMethod, w: w, h: h, trackTop: trTop, trackBottom: trBot, fishCol: FishColor, barCol: BarLeftColor, png: b64}
	try
		{
		r := ComObjCreate("WinHttp.WinHttpRequest.5.1")
		r.SetTimeouts(5000, 10000, 60000, 60000)
		r.Open("POST", BfTelUrl, true)
		r.SetRequestHeader("Content-Type", "text/plain; charset=utf-8")
		r.Send(BfJson(d))
		}
	catch
		return
	BfShotReq := r, BfShotT := A_TickCount
	BfLog("Snapshot of the " . (BfRodName != "" ? BfRodName : "unread rod") . " minigame sent (" . why . ") - asking for its colours")
	SetTimer, BfShotCheck, 1000
}

BfShotCheck:
BfShotOk := -1
try
	{
	if (BfShotReq.WaitForResponse(0))
		BfShotOk := (BfShotReq.Status = 200) ? 1 : 0
	}
catch
	BfShotOk := 0
if (BfShotOk = -1 and A_TickCount - BfShotT < 90000)
	return
SetTimer, BfShotCheck, Off
BfShotTxt := ""
if (BfShotOk = 1)
	try BfShotTxt := BfShotReq.ResponseText
BfShotReq := ""
BfShotAnswer(BfShotTxt)
return

; "colors<TAB>bar=0x..,0x..<TAB>fish=0x..<TAB>track=0x.." -> checked against the crop, then kept
BfShotAnswer(t) {
	global BfShotRod, DataDir, BfRodName, BfRodApplied
	if (SubStr(t, 1, 6) != "colors")
		{
		BfLog("Snapshot: no colours came back" . (t != "" ? " (" . SubStr(t, 1, 60) . ")" : ""))
		return
		}
	v := {}
	for i, part in StrSplit(t, "`t")
		if (p := InStr(part, "="))
			v[SubStr(part, 1, p - 1)] := SubStr(part, p + 1)
	bar := BfShotRefine(v.bar, 20, 9999, bt)
	fish := BfShotRefine(v.fish, 3, 40, ft)
	if (bar = "" or fish = "")
		{
		BfLog("Snapshot: the colours that came back don't fit the picture (bar " . v.bar . ", fish " . v.fish . ") - not used")
		return
		}
	k := BfKey(BfShotRod != "" ? BfShotRod : "unknown")
	f := DataDir . "\rodcolors.ini"
	IniWrite, %BfShotRod%, %f%, %k%, Name
	IniWrite, %bar%, %f%, %k%, Bar
	IniWrite, %bt%, %f%, %k%, BarTol
	IniWrite, %fish%, %f%, %k%, Fish
	IniWrite, %ft%, %f%, %k%, FishTol
	BfLog("Snapshot: learned " . (BfShotRod != "" ? BfShotRod : "this rod") . "'s colours - bar " . bar . " (" . bt . "), fish " . fish . " (" . ft . ")")
	BfToast("Learned " . (BfShotRod != "" ? BfShotRod : "this rod") . "'s minigame colours", "ok", 6000)
	; the rod in hand: use them from the next cast
	if (BfShotRod = BfRodName and BfRodApplied)
		{
		BfRodApplied := false
		BfRodApply()
		}
}

; the colour actually on the crop nearest a suggested one (its pixels' median), and a tolerance that
;   covers their spread; "" when its pixels don't make runs of the right width on the track rows
BfShotRefine(list, minW, maxW, ByRef tol) {
	global BfShotBits, BfShotW, BfShotH, BfShotTop, BfShotBot
	tol := 0
	for i, c in StrSplit(list, ",")
		{
		c := Trim(c)
		if !RegExMatch(c, "^0x[0-9A-Fa-f]{6}$")
			continue
		sr := (c >> 16) & 0xFF, sg := (c >> 8) & 0xFF, sb := c & 0xFF
		; only pixels of stretches the right width count (a black fish line, not the black track)
		rs := [], gs := [], bs := []
		y := BfShotTop + 2
		while (y <= BfShotBot - 2)
			{
			runS := -1, cr := [], cg := [], cb := []
			Loop, % BfShotW + 1
				{
				x := A_Index - 1, hit := false
				if (x < BfShotW)
					{
					px := NumGet(BfShotBits, (y * BfShotW + x) * 4, "UInt")
					r := (px >> 16) & 0xFF, g := (px >> 8) & 0xFF, b := px & 0xFF
					if (Abs(r - sr) + Abs(g - sg) + Abs(b - sb) <= 45)
						hit := true, cr.Push(r), cg.Push(g), cb.Push(b)
					}
				if (hit and runS < 0)
					runS := x
				else if (!hit and runS >= 0)
					{
					if (x - runS >= minW and x - runS <= maxW)
						for j, v in cr
							rs.Push(v), gs.Push(cg[j]), bs.Push(cb[j])
					runS := -1, cr := [], cg := [], cb := []
					}
				}
			y += 3
			}
		if (rs.MaxIndex() < 6)
			continue
		mr := MedianOf(rs), mg := MedianOf(gs), mb := MedianOf(bs)
		sp := 0
		for j, r in rs
			sp := Max(sp, Abs(r - mr), Abs(gs[j] - mg), Abs(bs[j] - mb))
		tol := Max(8, Min(30, Round(sp * 0.6)))
		return Format("0x{:02X}{:02X}{:02X}", mr, mg, mb)
		}
	return ""
}

BfTelCrash(type, msg, what, ln, logTail) {
	global BfTelOn, BfTelUrl, BfTelId, BfTelNick, BfVer, SpecialRod, ControlMode, FishingMethod, BfRodName
	if (BfTelOn != 1 or BfTelUrl = "")
		return
	d := {kind: "crash", v: BfVer, id: BfTelId, nick: BfTelNick, type: type, msg: SubStr(msg, 1, 300), what: SubStr(what, 1, 60)
		, line: ln, method: FishingMethod, rod: BfRodName, special: SpecialRod, control: ControlMode
		, os: A_OSVersion, ahk: A_AhkVersion, log: SubStr(BfScrub(logTail), -15999)}
	BfTelPost(BfJson(d))
	BfLog("Community stats: crash report sent (" . type . ")")
}

BfRuntimeRunning(on) {
	global DataDir
	IniWrite, % (on ? 1 : 0), %DataDir%\Runtime.ini, Run, WasRunning
}

BfOnExit(reason, code) {
	global DataDir
	BfLog("BlueFisch closing (" . reason . ")")
	gosub, BfLogFlush
	IniWrite, % (reason = "Reload" ? "reload" : 1), %DataDir%\Runtime.ini, Run, Clean
}

; Auto-lower graphics lowers them at the start and leaves them low: putting them back at the stop
;   (F10 pressed up to 20 times) held up F1 and the stop, and went wrong for many players. A
;   put-back still pending from an older version is dropped, without a key pressed.
BfGfxForget() {
	global DataDir
	IniRead, low, %DataDir%\Runtime.ini, Graphics, Lowered, 0
	if (low = 1)
		BfLog("Graphics: an older BlueFisch was going to put them back - left as they are now")
	IniDelete, %DataDir%\Runtime.ini, Graphics
}

; started by the launcher after a crash: carry on fishing if it was fishing before
BfAutoResume:
IniRead, BfWasRunning, %DataDir%\Runtime.ini, Run, WasRunning, 0
if (BfWasRunning != 1 or MacroRunning or !ReadThisAccepted)
	return
gosub, ResolveRoblox
if (!RobloxHwnd)
	return
WinActivate, ahk_id %RobloxHwnd%
WinWaitActive, ahk_id %RobloxHwnd%, , 3
if (!WinActive("ahk_id " . RobloxHwnd))
	return
BfLog("Restarted after a crash - resuming")
gosub, ToggleMacro
return

;====================================================================================================;
;
;   CATCH LOG, SESSION LIMITS, TOASTS, THEMES, VERSION
;
;====================================================================================================;

; Fisch rarity and mutation colours for the catch log (ARGB). Matched case-insensitively.
BfRarityColour(r) {
	static c := {trash: 0xFF8C8C8C, common: 0xFFD9D9D9, uncommon: 0xFF6BE36B, unusual: 0xFFB97CFF
		, rare: 0xFF4DA6FF, legendary: 0xFFFF9A3C, mythical: 0xFFFF4D6D, exotic: 0xFFFFE066
		, secret: 0xFF3DF2E0, relic: 0xFFC9A26B, limited: 0xFFFF7BD5, "divine secret": 0xFFFFF3B0}
	StringLower, k, r
	return c.HasKey(k) ? c[k] : 0
}

BfMutationColour(m) {
	static c := {shiny: 0xFFFFF59D, sparkling: 0xFFB3E5FC, albino: 0xFFF5F5F5, darkened: 0xFF9E9E9E
		, glossy: 0xFFE1F5FE, frozen: 0xFF81D4FA, electric: 0xFFFFEB3B, mosaic: 0xFFFF80AB
		, midas: 0xFFFFD54F, royal: 0xFFCE93D8, coral: 0xFFFF8A65, withered: 0xFFA1887F
		, aurora: 0xFF80CBC4, abyssal: 0xFF5C6BC0, lunar: 0xFFE0E0FF, solarblaze: 0xFFFFB74D}
	StringLower, k, m
	return c.HasKey(k) ? c[k] : 0
}

; One finished minigame: panel card, CSV row, best-hour stats.
;   name / rarity / mutation stay empty until catch pop-ups can be read.
BfAddCatch(method, secs, name := "", rarity := "", mutation := "") {
	global BfCatchCards, BfSessT, DataDir, SpecialRod, PnlTh, BfPendingCard, BfReadTry, BfReadBest
	if (!IsObject(BfCatchCards))
		BfCatchCards := []
	if (!IsObject(BfSessT))
		BfSessT := []
	BfSessT.Push(A_TickCount)
	FormatTime, clock, , HH:mm
	if (name != "")
		{
		text := "You caught " . (rarity != "" ? Format("{:U}", rarity) . " " : "") . (mutation != "" ? mutation . " " : "") . name
		col := BfMutationColour(mutation)
		if (!col)
			col := BfRarityColour(rarity)
		}
	else
		{
		text := "Caught a fish  ·  " . method . (secs > 0 ? "  ·  " . Round(secs) . " s" : "")
		col := 0
		}
	card := {t: A_TickCount, clock: clock, text: text, col: col, method: method, secs: secs}
	BfCatchCards.InsertAt(1, card)
	while (BfCatchCards.MaxIndex() > 4)
		BfCatchCards.Pop()
	; a catch still waiting to be read gets written as it is
	if (IsObject(BfPendingCard))
		BfCatchFinish()
	BfPendingCard := card, BfReadTry := 0, BfReadBest := ""
	SetTimer, BfCatchRead, -700
	PnlKick()
}

; one row in Documents\BlueFisch\Logs\catches.csv (an older file with other columns is kept aside)
BfWriteCatchCsv(card, name := "", mutation := "", kg := "", col := -1, rarity := "") {
	global DataDir, SpecialRod, TargetSection, GuiHwnd
	static head := "Date,Time,Method,Rod,Seconds,Fish,Rarity,Mutation,WeightKg,Colour"
	dir := DataDir . "\Logs"
	if !InStr(FileExist(dir), "D")
		FileCreateDir, %dir%
	f := dir . "\catches.csv"
	if (FileExist(f))
		{
		FileReadLine, first, %f%, 1
		if (!InStr(first, head))
			{
			FormatTime, st, , yyyyMMdd-HHmmss
			FileMove, %f%, %dir%\catches-old-%st%.csv
			}
		}
	if (!FileExist(f))
		FileAppend, %head%`r`n, %f%, UTF-8
	FormatTime, d, , yyyy-MM-dd
	FormatTime, tm, , HH:mm:ss
	rod := (card.method = "Rod") ? SpecialRod : ""
	row := d . "," . tm . "," . card.method . "," . rod . "," . Round(card.secs, 1) . "," . BfCsv(name) . "," . BfCsv(rarity) . "," . BfCsv(mutation)
		. "," . kg . "," . (col >= 0 ? Format("#{:06X}", col) : "") . "`r`n"
	FileAppend, %row%, %f%, UTF-8
	; an open Logs tab updates itself
	if (TargetSection = "Logs" and GuiHwnd and DllCall("IsWindowVisible", "Ptr", GuiHwnd))
		SetTimer, LogsRefresh, -400
}

BfCsv(v) {
	if (InStr(v, ",") or InStr(v, """"))
		return """" . StrReplace(v, """", """""") . """"
	return v
}

; most catches in any 60-minute window of this run
BfBestHour() {
	global BfSessT
	if (!IsObject(BfSessT) or !BfSessT.MaxIndex())
		return 0
	best := 0
	j := 1
	for i, t in BfSessT
		{
		while (t - BfSessT[j] > 3600000)
			j++
		n := i - j + 1
		if (n > best)
			best := n
		}
	return best
}

; Stop after N minutes / N catches (General tab, 0 = off). Called every 5 s while running.
BfCheckLimits() {
	global MacroRunning, WhStartTick, WhCatches, BfStopMin, BfStopCatches
	if (!MacroRunning)
		return
	why := ""
	if (BfStopMin > 0 and WhStartTick and (A_TickCount - WhStartTick) >= BfStopMin * 60000)
		why := "time limit (" . BfStopMin . " min) reached"
	else if (BfStopCatches > 0 and WhCatches >= BfStopCatches)
		why := BfStopCatches . " catches reached"
	if (why = "")
		return
	BfLog("Stopping: " . why)
	BfToast("Stopped - " . why, "ok", 8000)
	MacroRunning := false
}

;----------------------------------------------------------------------------------------------------

; A short message that slides into the top of the panel. kind: info | ok | warn
BfToast(text, kind := "info", ms := 3500) {
	global PnlToast
	PnlToast := {text: text, kind: kind, t0: A_TickCount, dur: ms}
	BfLog("Toast: " . text)
	PnlKick()
}

;----------------------------------------------------------------------------------------------------

; Themes: the panel switches at once, the settings window on the next start.
BfThemeNames() {
	return "Blue|Midnight|Ocean|Ember"
}

BfThemeLoad(name) {
	global PnlTh, BfThemeName
	static th := ""
	if (!IsObject(th))
		{
		th := {}
		th.Blue := {cardTop: 0xF2132542, cardBot: 0xF2081224, edge: 0x663BA8FF, accent: 0xFF3BA8FF
			, pillTop: 0xFF4DB5FF, pillBot: 0xFF2386E8, text: 0xFFEAF3FF, sub: 0xFFA9BEDD, muted: 0xFF7E9AC4
			, chipTxt: 0xFFB7CCEB, dark: 0xFF06101F, track: 0x1FD3E4FF, barNow: 0xFF4DB5FF, barDim: 0xB32386E8
			, divider: 0x333BA8FF, toastBg: 0xF20B1526
			, gui: {BG: "0A1222", Panel: "0E1A2F", Card: "112039", Input: "081020", Accent: "3BA8FF"
				, Text: "D3E4FF", Muted: "7E9AC4", Border: "1D3152", SbTrack: "0D1830", SbThumb: "3A5A8A"}}
		th.Midnight := {cardTop: 0xF2201838, cardBot: 0xF20E0A1C, edge: 0x669B7BFF, accent: 0xFF9B7BFF
			, pillTop: 0xFFB49BFF, pillBot: 0xFF7C5BEA, text: 0xFFF1ECFF, sub: 0xFFBDB2E0, muted: 0xFF9388C0
			, chipTxt: 0xFFCBC0EE, dark: 0xFF120C24, track: 0x1FE4DCFF, barNow: 0xFFB49BFF, barDim: 0xB37C5BEA
			, divider: 0x339B7BFF, toastBg: 0xF2160F2A
			, gui: {BG: "100C1E", Panel: "17112B", Card: "1C1536", Input: "0C0918", Accent: "9B7BFF"
				, Text: "E4DCFF", Muted: "9388C0", Border: "2E2452", SbTrack: "140F26", SbThumb: "53468A"}}
		th.Ocean := {cardTop: 0xF2103A40, cardBot: 0xF2061A1E, edge: 0x6622C7B8, accent: 0xFF22C7B8
			, pillTop: 0xFF3FDCCB, pillBot: 0xFF139E92, text: 0xFFE6FFFB, sub: 0xFFA6D6CF, muted: 0xFF79AFA8
			, chipTxt: 0xFFB8E6E0, dark: 0xFF04191B, track: 0x1FD2F4EF, barNow: 0xFF3FDCCB, barDim: 0xB3139E92
			, divider: 0x3322C7B8, toastBg: 0xF2082226
			, gui: {BG: "07161A", Panel: "0B2026", Card: "0E2A31", Input: "061216", Accent: "22C7B8"
				, Text: "D2F4EF", Muted: "79AFA8", Border: "18414A", SbTrack: "0A1C21", SbThumb: "2F6E6A"}}
		th.Ember := {cardTop: 0xF2402512, cardBot: 0xF21E1008, edge: 0x66FF8A3D, accent: 0xFFFF8A3D
			, pillTop: 0xFFFFA563, pillBot: 0xFFE96D1E, text: 0xFFFFF1E8, sub: 0xFFE6C2AA, muted: 0xFFC09A80
			, chipTxt: 0xFFF0CDB6, dark: 0xFF1E0F06, track: 0x1FFFE6D5, barNow: 0xFFFFA563, barDim: 0xB3E96D1E
			, divider: 0x33FF8A3D, toastBg: 0xF2261509
			, gui: {BG: "1A0F08", Panel: "25160C", Card: "2D1B0F", Input: "140B06", Accent: "FF8A3D"
				, Text: "FFE6D5", Muted: "C09A80", Border: "4A2E1A", SbTrack: "1F1209", SbThumb: "7A4F33"}}
		}
	if (!th.HasKey(name))
		name := "Blue"
	BfThemeName := name
	PnlTh := th[name]
	return PnlTh
}

;----------------------------------------------------------------------------------------------------

; what the General page's update button says (the in-game toasts don't show over this window)
BfUpdBtnText(t) {
	global hBfUpdBtn
	if (hBfUpdBtn)
		GuiControl, 1:, %hBfUpdBtn%, %t%
}

; Which build is installed (written by the launcher), and whether GitHub has a newer one.
BfVersionLoad() {
	global BfVer, BfCommit, BfVerText
	IniRead, BfVer, %A_ScriptDir%\LauncherState.ini, Update, InstalledVersion, %A_Space%
	IniRead, BfCommit, %A_ScriptDir%\LauncherState.ini, Update, Commit, %A_Space%
	if (BfVer = "ERROR")
		BfVer := ""
	if (BfCommit = "ERROR")
		BfCommit := ""
	BfVerText := (BfVer != "" ? "v" . BfVer : "dev") . (BfCommit != "" ? "  ·  " . SubStr(BfCommit, 1, 7) : "")
}

; every 20 minutes, never during a rod fight; the request runs in the background
BfUpdCheck:
if (MgInPlay or BfCommit = "" or BfUpdateReady)
	return
try
	{
	BfUpdReq := ComObjCreate("WinHttp.WinHttpRequest.5.1")
	BfUpdReq.Open("GET", "https://api.github.com/repos/Twr811416/BlueFisch/commits/main", true)
	BfUpdReq.SetRequestHeader("User-Agent", "BlueFisch")
	BfUpdReq.SetRequestHeader("Accept", "application/vnd.github.sha")
	BfUpdReq.Send()
	BfUpdPolls := 0
	SetTimer, BfUpdPoll, 500
	}
return

BfUpdPoll:
BfUpdPolls++
BfUpdDone := false
try
	BfUpdDone := BfUpdReq.WaitForResponse(0)
if (!BfUpdDone)
	{
	if (BfUpdPolls > 30)
		{
		SetTimer, BfUpdPoll, Off
		if (BfUpdManual)
			{
			BfUpdManual := false
			BfUpdBtnText("⟳  Check again")
			BfToast("Couldn't reach GitHub to check for updates - try again in a minute", "warn", 5000)
			}
		}
	return
	}
SetTimer, BfUpdPoll, Off
try
	{
	if (BfUpdReq.Status = 200)
		{
		BfUpdSha := Trim(BfUpdReq.ResponseText)
		if (RegExMatch(BfUpdSha, "^[0-9a-f]{40}$") and BfUpdSha != BfCommit)
			{
			BfUpdateReady := true
			BfLog("Update available: " . SubStr(BfUpdSha, 1, 7))
			BfUpdBtnText("⬇  Update now")
			if (BfUpdManual)
				{
				BfUpdManual := false
				gosub, BfUpdInstall
				return
				}
			BfToast("Update available - General > Update now (or the tray menu) installs it", "info", 7000)
			}
		else if (BfUpdManual and RegExMatch(BfUpdSha, "^[0-9a-f]{40}$"))
			{
			BfUpdBtnText("✓  Up to date")
			BfToast("BlueFisch is up to date (" . BfVerText . ")", "ok", 4000)
			}
		}
	else if (BfUpdManual)
		{
		BfUpdBtnText("⟳  Check again")
		BfToast("Couldn't reach GitHub to check for updates - try again in a minute", "warn", 5000)
		}
	}
BfUpdManual := false
return

; the Update button / tray item: installs a known update, or checks now and installs what it finds
BfUpdNow:
if (BfCommit = "")
	{
	BfUpdBtnText("Open with BlueFisch.exe")
	BfToast("Updates come through the launcher - start BlueFisch with BlueFisch.exe", "warn", 6000)
	return
	}
if (BfUpdateReady)
	{
	gosub, BfUpdInstall
	return
	}
if (BfUpdManual)
	return
BfUpdManual := true
BfUpdBtnText("Checking...")
gosub, BfUpdCheck
; the check doesn't start during a rod fight
if (MgInPlay)
	{
	BfUpdManual := false
	BfUpdBtnText("⟳  Check for updates")
	BfToast("Finish this fight first, then press Update again", "info", 4000)
	}
return

; the launcher updates the files and opens BlueFisch again; this copy closes (cleanly, so the
;   launcher doesn't treat it as a crash). Not in the middle of a rod fight.
BfUpdInstall:
if (MgInPlay)
	{
	BfToast("Finish this fight first, then press Update again", "info", 4000)
	return
	}
BfUpdLauncher := A_ScriptDir . "\BlueFisch.ahk"
if (!FileExist(BfUpdLauncher))
	{
	BfToast("The launcher (BlueFisch.ahk) is missing - download BlueFisch.zip again", "warn", 6000)
	return
	}
BfLog("Updating: starting the launcher and closing")
BfUpdBtnText("Updating...")
Run, "%A_AhkPath%" "%BfUpdLauncher%", %A_ScriptDir%, UseErrorLevel
if (ErrorLevel)
	{
	BfUpdBtnText("⬇  Update now")
	BfToast("Couldn't start the launcher to update", "warn", 5000)
	return
	}
gosub, DoExit
return

;====================================================================================================;
;
;   SETUP WIZARD  -  shown once after READ THIS is accepted, and from General / the tray menu.
;   1 method   2 hotbar keys   3 Roblox window check   4 detection test   5 keys overview
;   Every field starts from the current settings, so finishing without changes changes nothing.
;
;====================================================================================================;

WizOpen:
if (!ReadThisAccepted)
	{
	gosub, ReadThisLockedNotice
	return
	}
if (WizBuilt)
	{
	Gui, Wiz:Show
	return
	}
WizPage := 1
WizPages := {1: [], 2: [], 3: [], 4: [], 5: []}
Gui, Wiz:New, +Owner1 +AlwaysOnTop -MinimizeBox +HwndhWizGui, BlueFisch Setup
Gui, Wiz:Color, %ColorBG%, %ColorInput%
Gui, Wiz:Margin, 0, 0
Gui, Wiz:Font, s9 Norm c%ColorMuted%, Segoe UI
Gui, Wiz:Add, Text, x24 y16 w400 h18 vWizStep, Step 1 of 5

; ---- 1: method ----
Gui, Wiz:Font, s15 Bold c%ColorText%, Segoe UI
WizAdd(1, "Text", "x24 y38 w472 h30", "Welcome to BlueFisch")
Gui, Wiz:Font, s10 Norm c%ColorText%, Segoe UI
WizAdd(1, "Text", "x24 y78 w472 h60", "A minute of setup and you're fishing. Everything here can be changed later in the main window.`n`nWhat will you fish with most?")
WizMethodList := "Rod|Spear|Harpoon"
WizAdd(1, "DropDownList", "x24 y150 w200 h100 vWizMethod", WizMethodList)
GuiControl, Wiz:ChooseString, WizMethod, %FishingMethod%
Gui, Wiz:Font, s9 Norm c%ColorMuted%, Segoe UI
WizAdd(1, "Text", "x24 y186 w472 h60", "Rod: cast, shake and the reeling bar.`nSpear: strike fish you can see in the water.`nHarpoon: shoot roaming fish and play the PULL minigame.")

; ---- 2: hotbar keys ----
Gui, Wiz:Font, s15 Bold c%ColorText%, Segoe UI
WizAdd(2, "Text", "x24 y38 w472 h30", "Your hotbar")
Gui, Wiz:Font, s10 Norm c%ColorText%, Segoe UI
WizAdd(2, "Text", "x24 y78 w472 h40", "Which number key is each tool on in Roblox? Leave one blank if you don't use it.")
WizKeyDefs := [["Rod", "WizRodKey", RodSlotKey], ["Spear", "WizSpearKey", SpearSlotKey]
	, ["Harpoon gun", "WizHarpoonKey", HarpoonSlotKey], ["Equipment bag", "WizBagKey", BagSlotKey]]
WizY := 128
for WizI, WizD in WizKeyDefs
	{
	WizAdd(2, "Text", "x24 y" . WizY . " w180 h22 +0x200", WizD[1] . ":")
	WizAdd(2, "Edit", "x210 y" . WizY . " w80 h22 Limit2 v" . WizD[2], WizD[3])
	WizY += 32
	}
Gui, Wiz:Font, s9 Norm c%ColorMuted%, Segoe UI
WizAdd(2, "Text", "x24 y262 w472 h40", "The equipment bag key is used to swap tools reliably (bag, then the tool) so a tool never gets unequipped by accident.")

; ---- 3: Roblox window ----
Gui, Wiz:Font, s15 Bold c%ColorText%, Segoe UI
WizAdd(3, "Text", "x24 y38 w472 h30", "Check Roblox")
Gui, Wiz:Font, s10 Norm c%ColorText%, Segoe UI
WizAdd(3, "Text", "x24 y78 w472 h40", "Open Fisch, then press the button. BlueFisch reads the screen, so the window size matters.")
Gui, Wiz:Font, s10 Bold c%ColorAccent%, Segoe UI
WizAdd(3, "Button", "x24 y124 w160 h30 gWizCheckRoblox", "Check Roblox")
Gui, Wiz:Font, s10 Norm c%ColorText%, Segoe UI
WizAdd(3, "Text", "x24 y166 w472 h130 vWizChkOut", "")

; ---- 4: detection test ----
Gui, Wiz:Font, s15 Bold c%ColorText%, Segoe UI
WizAdd(4, "Text", "x24 y38 w472 h30", "Test detection")
Gui, Wiz:Font, s10 Norm c%ColorText%, Segoe UI
WizAdd(4, "Text", "x24 y78 w472 h44 vWizTestHow", "")
Gui, Wiz:Font, s10 Bold c%ColorAccent%, Segoe UI
WizAdd(4, "Button", "x24 y128 w160 h30 gWizTestToggle vWizTestBtn", "Start test")
Gui, Wiz:Font, s10 Norm c%ColorText%, Segoe UI
WizAdd(4, "Text", "x24 y170 w472 h120 vWizTestOut", "")

; ---- 5: keys ----
Gui, Wiz:Font, s15 Bold c%ColorText%, Segoe UI
WizAdd(5, "Text", "x24 y38 w472 h30", "You're set")
Gui, Wiz:Font, s10 Norm c%ColorText%, Segoe UI
WizKeysTxt := "These keys work while Roblox is in front:`n`n"
	. StartStopKey . "`tstart / stop fishing`n"
	. SwitchRodKey . " / " . SwitchSpearKey . " / " . SwitchHarpoonKey . "`tswitch to Rod / Spear / Harpoon`n"
	. PanelToggleKey . "`thide or show the panel`n"
	. ReportKey . "`tsave a problem report`n"
	. ReloadKey . "`treload BlueFisch`n"
	. ExitKey . "`tstop and open this window`n`n"
	. "Typing in chat? Press / to open it and the keys type normally."
WizAdd(5, "Text", "x24 y78 w472 h200", WizKeysTxt)

; ---- buttons ----
Gui, Wiz:Font, s10 Norm c%ColorText%, Segoe UI
Gui, Wiz:Add, Button, x24 y318 w90 h30 gWizBack vWizBackBtn, Back
Gui, Wiz:Add, Button, x406 y318 w90 h30 gWizNext vWizNextBtn Default, Next
Gui, Wiz:Show, w520 h366
WizBuilt := true
gosub, WizShowPage
Gui, 1:Default
return

WizAdd(page, type, opts, text := "") {
	; assume-global: the controls' v-variables (WizMethod, WizRodKey, ...) must be global
	global
	Gui, Wiz:Add, %type%, %opts% HwndhW, %text%
	WizPages[page].Push(hW)
	return hW
}

WizShowPage:
for WizP, WizList in WizPages
	for WizJ, WizH in WizList
		GuiControl, % "Wiz:" . (WizP = WizPage ? "Show" : "Hide"), %WizH%
GuiControl, Wiz:, WizStep, Step %WizPage% of 5
GuiControl, % "Wiz:" . (WizPage = 1 ? "Disable" : "Enable"), WizBackBtn
GuiControl, Wiz:, WizNextBtn, % (WizPage = 5 ? "Finish" : "Next")
if (WizPage = 4)
	{
	GuiControlGet, WizM, Wiz:, WizMethod
	WizHow := (WizM = "Spear") ? "Start a spear minigame (strike a fish), then press Start test while it is on screen."
		: ((WizM = "Harpoon") ? "Hit a roaming fish so PULL buttons appear, then press Start test."
		: "Cast and wait for the reeling bar, then press Start test while you play it.")
	GuiControl, Wiz:, WizTestHow, %WizHow%
	}
return

WizBack:
if (WizPage > 1)
	WizPage--
gosub, WizStopTest
gosub, WizShowPage
return

WizNext:
gosub, WizStopTest
if (WizPage < 5)
	{
	WizPage++
	gosub, WizShowPage
	return
	}
; Finish: save
Gui, Wiz:Submit, NoHide
FishingMethod := WizMethod
RodSlotKey := Trim(WizRodKey)
SpearSlotKey := Trim(WizSpearKey)
HarpoonSlotKey := Trim(WizHarpoonKey)
BagSlotKey := Trim(WizBagKey)
IniWrite, %FishingMethod%, %ActiveProfileFile%, Spear, FishingMethod
IniWrite, %RodSlotKey%, %ActiveProfileFile%, General, RodSlotKey
IniWrite, %BagSlotKey%, %ActiveProfileFile%, General, BagSlotKey
IniWrite, %SpearSlotKey%, %ActiveProfileFile%, Spear, SpearSlotKey
IniWrite, %HarpoonSlotKey%, %ActiveProfileFile%, Spear, HarpoonSlotKey
for WizI, WizK in ["RodSlotKey", "BagSlotKey", "SpearSlotKey", "HarpoonSlotKey"]
	GuiControl, 1:, %WizK%, % %WizK%
GuiControl, 1:ChooseString, FishingMethod, %FishingMethod%
IniWrite, 1, %SettingsFile%, Meta, WizardDone
BfLog("Setup wizard finished: " . FishingMethod . ", keys rod=" . RodSlotKey . " spear=" . SpearSlotKey . " harpoon=" . HarpoonSlotKey . " bag=" . BagSlotKey)
Gui, Wiz:Destroy
WizBuilt := false
BfToast("All set - press " . StartStopKey . " in Roblox to start", "ok", 6000)
return

WizGuiClose:
WizGuiEscape:
gosub, WizStopTest
IniWrite, 1, %SettingsFile%, Meta, WizardDone
Gui, Wiz:Destroy
WizBuilt := false
return

WizCheckRoblox:
gosub, ResolveRoblox
if (!RobloxHwnd)
	{
	GuiControl, Wiz:, WizChkOut, ✘  Roblox isn't open. Start Fisch and press Check again.
	return
	}
RobloxClientRect(RobloxHwnd, WizRx, WizRy, WizRw, WizRh)
WinGet, WizMM, MinMax, ahk_id %RobloxHwnd%
WizFull := (WizRw >= A_ScreenWidth and WizRh >= A_ScreenHeight)
WizOut := "✔  Roblox found: " . WizRw . " x " . WizRh . (WizFull ? " (fullscreen)" : "") . "`n"
if (WizRw < 1280 or WizRh < 720)
	WizOut .= "⚠  The window is small. Maximise Roblox (or press F11 for fullscreen) - small windows make detection unreliable.`n"
else
	WizOut .= "✔  Size is fine.`n"
if (Abs(WizRw / WizRh - 16 / 9) > 0.12)
	WizOut .= "⚠  Not widescreen (" . Round(WizRw / WizRh, 2) . ":1). The search areas are tuned for 16:9; detection may miss.`n"
if (!WizFull and WizMM != 1)
	WizOut .= "ℹ  Not maximised - BlueFisch maximises it when you start fishing.`n"
if (A_ScreenDPI != 96)
	WizOut .= "ℹ  Windows display scaling is " . Round(A_ScreenDPI / 96 * 100) . "%. That's fine; the panel scales with it.`n"
GuiControl, Wiz:, WizChkOut, %WizOut%
return

WizTestToggle:
if (WizTesting)
	{
	gosub, WizStopTest
	return
	}
if (MacroRunning)
	{
	GuiControl, Wiz:, WizTestOut, Stop fishing first (%StartStopKey%) - the test needs the screen to itself.
	return
	}
GuiControlGet, WizTestMethod, Wiz:, WizMethod
WizTesting := true
WizTestHits := 0
WizTestN := 0
DetTesting := true
GuiControl, Wiz:, WizTestBtn, Stop test
SetTimer, WizTestTick, 250
return

WizStopTest:
if (!WizTesting)
	return
WizTesting := false
DetTesting := false
SetTimer, WizTestTick, Off
GuiControl, Wiz:, WizTestBtn, Start test
return

WizTestTick:
WizTestN++
if (WizTestN > 120)
	{
	gosub, WizStopTest
	return
	}
gosub, ResolveRoblox
if (!RobloxHwnd)
	{
	GuiControl, Wiz:, WizTestOut, ✘  Roblox isn't open.
	return
	}
gosub, Calculations
WizSeen := false
if (WizTestMethod = "Spear")
	{
	SpDefaults(SpearBarColor, SpearBarTolerance, SpearAreaTopPct, SpearAreaBottomPct, WizCol, WizTol, WizTop, WizBot)
	WizX1 := Round(WindowWidth * ClampPct(SpearAreaLeftPct, 0, 99) / 100)
	WizX2 := Round(WindowWidth * ClampPct(SpearAreaRightPct, 1, 100) / 100) - 1
	WizSeen := SpFindBlob(WizCol, WizTol, WizX1, Round(WindowHeight * WizTop / 100), WizX2, Round(WindowHeight * WizBot / 100) - 1, 30, 20, WizBX, WizBY)
		or SpTrackSeen(WizX1, WizX2)
	WizWhat := "spear minigame bar"
	}
else if (WizTestMethod = "Harpoon")
	{
	WizSeen := HpFindPull(WizBX, WizBY)
	WizWhat := "PULL button"
	}
else
	{
	gosub, CaptureFishBar
	WizConf := MgDetect()
	WizSeen := (MgSawBar and MgSawFish)
	WizWhat := "reeling bar and fish line"
	}
if (WizSeen)
	WizTestHits++
WizMsg := (WizSeen ? "✔  I can see the " . WizWhat . " right now." : "…  Looking for the " . WizWhat . " - not on screen yet.") . "`n`n"
if (WizTestHits >= 4)
	WizMsg .= "Detection works. Press Next."
else if (WizTestN > 40 and !WizTestHits)
	WizMsg .= "Nothing seen for 10 seconds. Make sure the minigame is on screen and Roblox isn't covered. If it is and this still fails, press "
		. ReportKey . " in Roblox to save a problem report and send it."
if (WizTestMethod = "Rod" and !WizSeen and WizTestN > 8)
	WizMsg .= "`nBar " . (MgSawBar ? "✔" : "✘") . "   Fish line " . (MgSawFish ? "✔" : "✘")
GuiControl, Wiz:, WizTestOut, %WizMsg%
return

;====================================================================================================;
;
;   FISH AND MUTATION LISTS, CATCH ALERTS
;
;     mutations.txt and fish.txt sit next to BlueFisch.Main.ahk and are kept up to date by the
;     launcher. They turn what OCR read into real names (fixing misread letters), split the
;     mutation from the fish, and give the fish's real rarity.
;
;====================================================================================================;

BfDataLoad() {
	global BfMuts, BfFish, BfRarCol, BfTiers, BfMutIdx, BfFishIdx, BfRarSeen, DataDir
	global BfRods, BfRodIdx, BfEnch, BfEnchIdx
	BfMuts := [], BfFish := [], BfRarCol := {}, BfTiers := [], BfMutIdx := {}, BfFishIdx := {}
	BfRods := [], BfRodIdx := {}, BfEnch := [], BfEnchIdx := {}
	global BfRodPresets
	BfRodPresets := {}
	Loop, Read, %A_ScriptDir%\rodpresets.txt
		{
		ln := Trim(A_LoopReadLine, " `t`r`n" . Chr(0xFEFF))
		if (ln = "" or SubStr(ln, 1, 1) = "#")
			continue
		p := StrSplit(ln, "|")
		if (p.MaxIndex() >= 4 and Trim(p[1]) != "")
			BfRodPresets["k" . BfKey(Trim(p[1]))] := [Trim(p[2]) + 0, Trim(p[3]) + 0, Trim(p[4]) + 0]
		}
	for i, lf in ["rods", "enchants"]
		Loop, Read, %A_ScriptDir%\%lf%.txt
			{
			ln := Trim(A_LoopReadLine, " `t`r`n" . Chr(0xFEFF))
			if (ln = "" or SubStr(ln, 1, 1) = "#")
				continue
			p := StrSplit(ln, "|")
			nm := Trim(p[1])
			if (nm = "")
				continue
			e := {n: nm, k: BfKey(nm)}
			e.bg := BfBigrams(e.k)
			if (lf = "rods")
				{
				e.mode := Trim(p[2])
				BfRods.Push(e)
				if (!BfRodIdx.HasKey("k" . e.k))
					BfRodIdx["k" . e.k] := BfRods.MaxIndex()
				}
			else
				{
				e.col := BfHexCol(p[2])
				BfEnch.Push(e)
				if (!BfEnchIdx.HasKey("k" . e.k))
					BfEnchIdx["k" . e.k] := BfEnch.MaxIndex()
				}
			}
	Loop, Read, %A_ScriptDir%\mutations.txt
		{
		ln := Trim(A_LoopReadLine, " `t`r`n" . Chr(0xFEFF))
		if (ln = "" or SubStr(ln, 1, 1) = "#")
			continue
		p := StrSplit(ln, "|")
		nm := Trim(p[1])
		if (nm = "")
			continue
		BfMuts.Push({n: nm, k: BfKey(nm), col: BfHexCol(p[2])})
		BfMuts[BfMuts.MaxIndex()].bg := BfBigrams(BfMuts[BfMuts.MaxIndex()].k)
		if (!BfMutIdx.HasKey("k" . BfMuts[BfMuts.MaxIndex()].k))
			BfMutIdx["k" . BfMuts[BfMuts.MaxIndex()].k] := BfMuts.MaxIndex()
		}
	Loop, Read, %A_ScriptDir%\fish.txt
		{
		ln := Trim(A_LoopReadLine, " `t`r`n" . Chr(0xFEFF))
		if (ln = "" or SubStr(ln, 1, 1) = "#")
			continue
		p := StrSplit(ln, "|")
		if (Trim(p[1]) = "RARITY")
			{
			tier := Trim(p[2])
			if (tier != "")
				{
				BfTiers.Push(tier)
				c := BfHexCol(p[3])
				if (c >= 0)
					BfRarCol[BfKey(tier)] := c
				}
			continue
			}
		nm := Trim(p[1])
		if (nm != "")
			{
			BfFish.Push({n: nm, k: BfKey(nm), r: Trim(p[2])})
			BfFish[BfFish.MaxIndex()].bg := BfBigrams(BfFish[BfFish.MaxIndex()].k)
			if (!BfFishIdx.HasKey("k" . BfFish[BfFish.MaxIndex()].k))
				BfFishIdx["k" . BfFish[BfFish.MaxIndex()].k] := BfFish.MaxIndex()
			}
		}
	; fish names learned from catch pop-ups (BfFishLearnCatch); fish.txt wins once it has them
	IniRead, sec, %DataDir%\FishNames.ini, Learned
	Loop, Parse, sec, `n, `r
		{
		q := InStr(A_LoopField, "=")
		p := StrSplit(SubStr(A_LoopField, q + 1), "|")
		k := BfKey(p[1])
		if (!q or k = "" or BfFishIdx.HasKey("k" . k))
			continue
		; learned by an older version that let misreads through: checked again, and dropped
		if ((why := BfFishNameOk(Trim(p[1]))) != "")
			{
			IniDelete, %DataDir%\FishNames.ini, Learned, % SubStr(A_LoopField, 1, q - 1)
			BfLog("Dropped a learned fish name: " . Trim(p[1]) . " (" . why . ")")
			continue
			}
		BfFish.Push({n: Trim(p[1]), k: k, r: Trim(p[2]), bg: BfBigrams(k), learned: 1})
		BfFishIdx["k" . k] := BfFish.MaxIndex()
		}
	; colours each rarity has been seen in on this screen (learned from clean reads)
	BfRarSeen := {}
	IniRead, sec, %DataDir%\RarityColours.ini, Seen
	Loop, Parse, sec, `n, `r
		{
		q := InStr(A_LoopField, "=")
		c := BfHexCol(SubStr(A_LoopField, q + 1))
		if (q and c >= 0)
			BfRarSeen[BfKey(SubStr(A_LoopField, 1, q - 1))] := c
		}
	BfLog("Lists: " . BfRods.MaxIndex() . " rods, " . BfEnch.MaxIndex() . " enchantments, " . BfMuts.MaxIndex() . " mutations, " . (BfFish.MaxIndex() ? BfFish.MaxIndex() : 0) . " fish")
}

BfHexCol(s) {
	s := Trim(s, " #")
	return RegExMatch(s, "i)^[0-9a-f]{6}$") ? ("0x" . s) + 0 : -1
}

; letters and digits only, lower case, with OCR's usual mix-ups folded together
BfKey(s) {
	StringLower, s, s
	s := RegExReplace(s, "[^a-z0-9]")
	s := StrReplace(s, "rn", "m")
	s := StrReplace(s, "vv", "w")
	return RegExReplace(RegExReplace(RegExReplace(s, "[1i|]", "l"), "0", "o"), "5", "s")
}

; edit distance, giving up (returns lim + 1) once it is past lim
BfLev(a, b, lim := 99) {
	la := StrLen(a), lb := StrLen(b)
	if (Abs(la - lb) > lim)
		return lim + 1
	if (a == b)
		return 0
	prev := []
	Loop, % lb + 1
		prev[A_Index] := A_Index - 1
	Loop, Parse, a
		{
		ca := A_LoopField
		cur := [A_Index]
		rowMin := A_Index
		j := 0
		Loop, Parse, b
			{
			j++
			cost := (ca == A_LoopField) ? 0 : 1
			v := Min(prev[j + 1] + 1, cur[j] + 1, prev[j] + cost)
			cur[j + 1] := v
			if (v < rowMin)
				rowMin := v
			}
		if (rowMin > lim)
			return lim + 1
		prev := cur
		}
	return prev[lb + 1]
}

; how many misread letters a name of this length may have
BfTol(n) {
	return (n <= 3) ? 0 : (n <= 6 ? 1 : Floor(n / 5))
}

; best entry of list (objects with .k) for text s; returns the index (0 = none close enough)
;   idx: {"k" key: index} for an instant exact hit; the slower fuzzy scan only runs on misreads
BfBestMatch(list, s, ByRef dist, idx := "") {
	k := BfKey(s)
	dist := 99
	if (k = "" or !IsObject(list))
		return 0
	if (IsObject(idx) and idx.HasKey("k" . k))
		{
		dist := 0
		return idx["k" . k]
		}
	best := 0
	for i, e in list
		{
		tol := BfTol(StrLen(e.k))
		if (Abs(StrLen(e.k) - StrLen(k)) > tol)
			continue
		d := BfLev(k, e.k, Min(tol, dist))
		if (d <= tol and d < dist)
			{
			dist := d, best := i
			if (d = 0)
				break
			}
		}
	return best
}

; letter pairs of a key: {count, "_xy": 1, ...}
BfBigrams(k) {
	o := {n: 0}
	Loop, % StrLen(k) - 1
		{
		b := "_" . SubStr(k, A_Index, 2)
		if (!o.HasKey(b))
			o[b] := 1, o.n += 1
		}
	return o
}

; For badly misread text: the 20 entries sharing the most letter pairs are compared letter by
;   letter, and the closest wins if no more than 40 % differs. col (the colour seen on screen)
;   breaks near-ties using the colours each rarity has been seen in.
BfLooseMatch(list, s, ByRef dist, col := -1) {
	global BfRarSeen
	k := BfKey(s)
	dist := 99
	if (StrLen(k) < 4 or !IsObject(list))
		return 0
	q := BfBigrams(k)
	; rarities whose learned colour is what the screen shows
	near := {}
	if (col >= 0)
		for rk, rc in BfRarSeen
			if (BfColDist(rc, col) <= 50)
				near[rk] := 1
	cand := ""
	for i, e in list
		{
		c := 0
		for b in q
			if (b != "n" and e.bg.HasKey(b))
				c++
		if (c * 3 >= q.n)
			cand .= Format("{:06}", Round(2000 * c / (q.n + e.bg.n))) . "`t" . i . "`n"
		}
	Sort, cand, R
	best := 0, bestAdj := 99
	Loop, Parse, cand, `n
		{
		if (A_Index > 20 or A_LoopField = "")
			break
		i := SubStr(A_LoopField, InStr(A_LoopField, "`t") + 1) + 0
		e := list[i]
		; a fragment ("erfish") must not snap to a longer name
		if (StrLen(k) < 0.75 * StrLen(e.k))
			continue
		lim := Floor(0.4 * Max(StrLen(k), StrLen(e.k)))
		d := BfLev(k, e.k, lim)
		if (d > lim)
			continue
		adj := d
		if (col >= 0 and e.HasKey("r"))
			{
			; a fish whose rarity is drawn in a clearly different colour cannot be it
			rk := BfKey(e.r)
			if (BfRarSeen.HasKey(rk) and BfColDist(BfRarSeen[rk], col) > 90)
				continue
			if (!BfRarSeen.HasKey(rk) and near.Count() > 0)
				continue
			adj += BfRarSeen.HasKey(rk) ? 0 : 0.5
			}
		if (adj < bestAdj)
			bestAdj := adj, best := i, dist := d
		}
	return best
}

; remembers the colour a rarity was drawn in (after a clean read), for cards and tie-breaks
BfRarLearn(rarity, col) {
	global BfRarSeen, DataDir
	if (rarity = "" or col < 0)
		return
	rk := BfKey(rarity)
	if (BfRarSeen.HasKey(rk))
		{
		o := BfRarSeen[rk]
		col := (((o >> 16 & 255) * 3 + (col >> 16 & 255)) // 4) << 16 | (((o >> 8 & 255) * 3 + (col >> 8 & 255)) // 4) << 8 | (((o & 255) * 3 + (col & 255)) // 4)
		}
	BfRarSeen[rk] := col
	IniWrite, % Format("#{:06X}", col), %DataDir%\RarityColours.ini, Seen, %rarity%
}

; Splits the words between "a" and "at" into mutation + fish, using the lists and the colour
;   split (first = index of the first word in the name's colour). Fixes misread letters.
BfResolveCatch(parts, first, ByRef name, ByRef mutation, ByRef rarity, ByRef mutCol, col := -1, ByRef quality := "", ByRef rawFish := "", ByRef rawMut := "") {
	global BfMuts, BfFish, BfMutIdx, BfFishIdx
	rawFish := "", rawMut := ""
	n := parts.MaxIndex()
	haveFish := BfFish.MaxIndex() ? true : false
	haveMut := BfMuts.MaxIndex() ? true : false
	quality := 1
	; pass 1 allows a few misread letters; pass 2 (only if no fish was found) snaps to the closest
	Loop, 2
		{
		loose := (A_Index = 2)
		if (loose and (!haveFish or quality < 1))
			break
		bestS := 99
		Loop, %n%
			{
			k := A_Index - 1                 ; words 1..k are the mutation
			; when snapping, a word drawn in another colour than the name cannot be part of it
			if (loose and first >= 2 and k < first - 1)
				continue
			fishRaw := "", mutRaw := ""
			Loop, %n%
				{
				if (A_Index <= k)
					mutRaw .= (mutRaw != "" ? " " : "") . parts[A_Index]
				else
					fishRaw .= (fishRaw != "" ? " " : "") . parts[A_Index]
				}
			fi := loose ? BfLooseMatch(BfFish, fishRaw, fd, col) : BfBestMatch(BfFish, fishRaw, fd, BfFishIdx)
			fs := fi ? fd / Max(StrLen(BfKey(fishRaw)), 1) : (haveFish ? 1 : 0.35)
			ms := 0, mName := "", mc := -1
			if (k > 0)
				{
				mi := BfBestMatch(BfMuts, mutRaw, md, BfMutIdx)
				pen := 0
				; misread mutation: snap it when the colours say it is one, or when snapping anyway
				if (!mi and (loose or k = first - 1))
					mi := BfLooseMatch(BfMuts, mutRaw, md), pen := (k = first - 1) ? 0 : 0.15
				if (mi)
					ms := md / Max(StrLen(BfKey(mutRaw)), 1) + pen, mName := BfMuts[mi].n, mc := BfMuts[mi].col
				else
					{
					; stacked mutations ("Shiny Albino"): every word has to be one
					ok := haveMut, tot := 0
					Loop, %k%
						{
						wi := BfBestMatch(BfMuts, parts[A_Index], wd, BfMutIdx)
						if (!wi)
							{
							ok := false
							break
							}
						tot += wd / Max(StrLen(BfKey(parts[A_Index])), 1)
						mName .= (mName != "" ? " " : "") . BfMuts[wi].n
						if (mc < 0)
							mc := BfMuts[wi].col
						}
					if (ok)
						ms := tot / k
					else if (haveMut)
						{
						; glued or run-together text ("BigaNuclear" when two catch pop-ups were on
						;   screen): the longest known mutation inside it, else no mutation at all
						rk := BfKey(mutRaw), bestL := 0, mName := "", mc := -1
						for mj, mu in BfMuts
							if (StrLen(mu.k) >= 4 and StrLen(mu.k) > bestL and InStr(rk, mu.k))
								bestL := StrLen(mu.k), mName := mu.n, mc := mu.col
						ms := (mName != "") ? 0.35 : 1
						}
					else
						ms := 0.2, mName := mutRaw, mc := -1
					}
				}
			sc := fs + ms - ((k = first - 1) ? 0.3 : 0)
			if (sc < bestS)
				{
				bestS := sc
				name := fi ? BfFish[fi].n : fishRaw
				rarity := fi ? BfFish[fi].r : ""
				mutation := mName
				mutCol := mc
				quality := fi ? fs : 1
				rawFish := fishRaw, rawMut := mName
				}
			}
		}
	; the fish part as read, for learning names the lists lack (BfFishLearnCatch). The name is
	;   drawn in its own colour, so when the colours were read it starts at the first word in
	;   that colour - the lists can't be trusted to split a name they don't have ("Coal" is one
	;   letter from the mutation Coral). Leading words that are exactly a mutation are dropped.
	;   The words in front are its mutation (each snapped to the list, or kept as read).
	if (first >= 1)
		{
		rawFish := "", pre := []
		Loop, %n%
			if (A_Index >= first)
				rawFish .= (rawFish != "" ? " " : "") . parts[A_Index]
			else
				pre.Push(parts[A_Index])
		}
	w := StrSplit(Trim(rawFish), " ")
	while (w.MaxIndex() > 1 and BfMutIdx.HasKey("k" . BfKey(w[1])))
		{
		if (first >= 1)
			pre.Push(w[1])
		else
			rawMut .= (rawMut != "" ? " " : "") . BfMuts[BfMutIdx["k" . BfKey(w[1])]].n
		w.RemoveAt(1)
		}
	rawFish := ""
	for i, t in w
		rawFish .= (rawFish != "" ? " " : "") . t
	if (first >= 1)
		{
		rawMut := ""
		for i, t in pre
			{
			mi := BfBestMatch(BfMuts, t, md, BfMutIdx)
			rawMut .= (rawMut != "" ? " " : "") . (mi ? BfMuts[mi].n : Format("{:T}", t))
			}
		}
	return (name != "")
}

;----------------------------------------------------------------------------------------------------
;   Catch alerts: Documents\BlueFisch\Alerts.ini, one [RuleN] section per rule.
;     Mutation / Fish: "Any", or names separated by commas. Fish may also be a rarity
;     (Legendary, Mythical...). Mutation "None" means no mutation. MinKg 0 = any weight.

BfAlertsLoad() {
	global BfAlerts, DataDir
	BfAlerts := []
	f := DataDir . "\Alerts.ini"
	Loop, 50
		{
		sec := "Rule" . A_Index
		IniRead, m, %f%, %sec%, Mutation, %A_Space%
		if (m = "ERROR" or m = "")
			{
			IniRead, chk, %f%, %sec%, Fish, %A_Space%
			if (chk = "ERROR" or chk = "")
				continue
			m := "Any"
			}
		r := {mutation: m}
		for i, key in ["Fish", "MinKg", "On", "Toast", "Sound", "Windows", "Discord", "Stop"]
			{
			IniRead, v, %f%, %sec%, %key%, %A_Space%
			r[key] := (v = "ERROR") ? "" : v
			}
		if (r.Fish = "")
			r.Fish := "Any"
		r.On := (r.On = "") ? 1 : r.On
		BfAlerts.Push(r)
		}
}

BfAlertsSave() {
	global BfAlerts, DataDir
	f := DataDir . "\Alerts.ini"
	FileDelete, %f%
	for i, r in BfAlerts
		{
		sec := "Rule" . i
		IniWrite, % r.mutation, %f%, %sec%, Mutation
		for j, key in ["Fish", "MinKg", "On", "Toast", "Sound", "Windows", "Discord", "Stop"]
			IniWrite, % r[key], %f%, %sec%, %key%
		}
}

; one rule field against what was caught (comma list, "Any", rarities, small misreads allowed)
BfAlertField(field, value, rarity := "", isMut := false) {
	field := Trim(field)
	if (field = "" or field = "any" or field = "*")
		return true
	for i, term in StrSplit(field, ",")
		{
		term := Trim(term)
		if (term = "")
			continue
		if (isMut and term = "none")
			{
			if (value = "")
				return true
			continue
			}
		if (term = "any" or term = "*")
			return (isMut ? value != "" : true)
		if (!isMut and rarity != "" and BfKey(term) = BfKey(rarity))
			return true
		tk := BfKey(term), vk := BfKey(value)
		if (tk = "" or vk = "")
			continue
		if (BfLev(tk, vk, BfTol(StrLen(tk))) <= BfTol(StrLen(tk)))
			return true
		; stacked mutations: any one of them
		if (isMut)
			for j, w in StrSplit(value, " ")
				if (BfLev(tk, BfKey(w), BfTol(StrLen(tk))) <= BfTol(StrLen(tk)))
					return true
		}
	return false
}

BfAlertCheck(name, mutation, rarity, kg, text, col) {
	global BfAlerts, MacroRunning, WebhookURL
	; an unreadable fish name still matches rules whose fish is "Any"
	if (!IsObject(BfAlerts) or (name = "" and mutation = ""))
		return
	for i, r in BfAlerts
		{
		if (!r.On)
			continue
		if (!BfAlertField(r.mutation, mutation, "", true) or !BfAlertField(r.Fish, name, rarity))
			continue
		if (r.MinKg + 0 > 0 and kg != "" and kg + 0 < r.MinKg + 0)
			continue
		msg := text . (rarity != "" ? "  (" . rarity . ")" : "") . (r.MinKg + 0 > 0 and kg = "" ? "  - weight not read" : "")
		BfLog("Alert rule " . i . ": " . msg)
		BfAlertFire(r, msg, col)
		}
}

BfAlertFire(r, msg, col := -1) {
	global MacroRunning, WebhookURL
	if (r.Toast)
		BfToast("Alert: " . msg, "ok", 9000)
	if (r.Sound)
		{
		snd := A_WinDir . "\Media\Windows Notify System Generic.wav"
		if (FileExist(snd))
			SoundPlay, %snd%
		else
			SoundPlay, *64
		}
	if (r.Windows)
		TrayTip, BlueFisch catch alert, %msg%, 10, 1
	if (r.Discord and WebhookURL != "")
		WhSendAsync(WhBuildJson("Catch alert", msg, (col >= 0) ? col : 3066993, "", "BlueFisch"))
	if (r.Stop and MacroRunning)
		{
		MacroRunning := false
		BfLog("Stopping: catch alert")
		BfToast("Stopped - " . msg, "ok", 10000)
		}
}

BfAlertActions(r) {
	s := ""
	for i, a in [["Toast", "toast"], ["Sound", "sound"], ["Windows", "Windows"], ["Discord", "Discord"], ["Stop", "stop"]]
		if (r[a[1]])
			s .= (s != "" ? ", " : "") . a[2]
	return (s = "") ? "-" : s
}

;---- the Catch alerts window ----------------------------------------------------------------------

AlOpen:
if (!IsObject(BfAlerts))
	BfAlertsLoad()
if (AlBuilt)
	{
	gosub, AlRefresh
	Gui, Al:Show
	return
	}
AlBuilt := true
Gui, Al:New, +Owner1 +AlwaysOnTop -MinimizeBox +HwndhAlGui, BlueFisch catch alerts
Gui, Al:Color, %ColorBG%, %ColorInput%
Gui, Al:Margin, 0, 0
Gui, Al:Font, s14 Bold c%ColorText%, Segoe UI
Gui, Al:Add, Text, x20 y14 w560 h28, Catch alerts
Gui, Al:Font, s9 Norm c%ColorMuted%, Segoe UI
Gui, Al:Add, Text, x20 y44 w560 h32 vAlNote, Tell me when a fish like this is caught. Uses the catch pop-up reader (General tab), so small misreads are allowed.
Gui, Al:Font, s9 Norm c%ColorText%, Segoe UI
Gui, Al:Add, ListView, x20 y80 w560 h150 vAlList gAlPick AltSubmit -Multi Checked Background%ColorInput% c%ColorText% Grid, Mutation|Fish or rarity|Min kg|Then
LV_ModifyCol(1, 130), LV_ModifyCol(2, 190), LV_ModifyCol(3, 60), LV_ModifyCol(4, 176)
AlMutList := "Any|None"
for AlI, AlM in BfMuts
	AlMutList .= "|" . AlM.n
AlFishList := "Any"
for AlI, AlT in BfTiers
	AlFishList .= "|" . AlT
for AlI, AlF in BfFish
	AlFishList .= "|" . AlF.n
Gui, Al:Font, s9 Norm c%ColorMuted%, Segoe UI
Gui, Al:Add, Text, x20 y242 w160 h20, Mutation
Gui, Al:Add, Text, x190 y242 w250 h20, Fish or rarity (commas for several)
Gui, Al:Add, Text, x450 y242 w130 h20, At least (kg, 0 = any)
Gui, Al:Font, s9 Norm c%ColorText%, Segoe UI
Gui, Al:Add, ComboBox, x20 y262 w160 h200 vAlMut, %AlMutList%
Gui, Al:Add, ComboBox, x190 y262 w250 h200 vAlFishE, %AlFishList%
Gui, Al:Add, Edit, x450 y262 w130 h22 vAlKg, 0
Gui, Al:Add, CheckBox, x20 y298 w100 h20 c%ColorText% vAlToast Checked, Panel toast
Gui, Al:Add, CheckBox, x124 y298 w70 h20 c%ColorText% vAlSound Checked, Sound
Gui, Al:Add, CheckBox, x198 y298 w140 h20 c%ColorText% vAlWin, Windows notification
Gui, Al:Add, CheckBox, x342 y298 w110 h20 c%ColorText% vAlDisc, Discord webhook
Gui, Al:Add, CheckBox, x456 y298 w124 h20 c%ColorText% vAlStop, Stop the macro
Gui, Al:Font, s9 Bold c%ColorAccent%, Segoe UI
Gui, Al:Add, Button, x20 y332 w100 h28 gAlAdd, Add rule
Gui, Al:Add, Button, x126 y332 w110 h28 gAlUpdate, Save changes
Gui, Al:Add, Button, x242 y332 w80 h28 gAlDelete, Delete
Gui, Al:Add, Button, x328 y332 w80 h28 gAlTest, Test
Gui, Al:Add, Button, x500 y332 w80 h28 gAlClose, Close
Gui, Al:Font, s8 Norm c%ColorMuted%, Segoe UI
Gui, Al:Add, Text, x20 y370 w560 h30 vAlFoot, % "Examples:  Any + Megalodon  ·  Albino + Any, at least 50 kg  ·  Any + Mythical, Exotic.`nDiscord uses the webhook address from the Webhook tab."
Gui, 1:Default
gosub, AlRefresh
Gui, Al:Show, w600 h408
return

AlRefresh:
AlRefreshing := true
Gui, Al:Default
LV_Delete()
for AlI, AlR in BfAlerts
	LV_Add(AlR.On ? "Check" : "", AlR.mutation, AlR.Fish, (AlR.MinKg + 0 > 0) ? AlR.MinKg : "-", BfAlertActions(AlR))
GuiControl, Al:, AlNote, % BfOcrOn ? "Tell me when a fish like this is caught. Small misreads in the pop-up are allowed."
	: "Turn on ""Read catch pop-ups"" on the General tab first - alerts need it."
AlRefreshing := false
Gui, 1:Default
return

AlPick:
Gui, Al:Default
if (A_GuiEvent = "I" and !AlRefreshing and BfAlerts.HasKey(A_EventInfo))
	{
	; ticking or unticking a rule switches it on or off
	if (InStr(ErrorLevel, "C", true))
		BfAlerts[A_EventInfo].On := 1, BfAlertsSave()
	else if (InStr(ErrorLevel, "c", true))
		BfAlerts[A_EventInfo].On := 0, BfAlertsSave()
	}
AlRow := LV_GetNext(0)
if (AlRow and BfAlerts.HasKey(AlRow) and (A_GuiEvent = "Normal" or A_GuiEvent = "I"))
	{
	AlR := BfAlerts[AlRow]
	GuiControl, Al:Text, AlMut, % AlR.mutation
	GuiControl, Al:Text, AlFishE, % AlR.Fish
	GuiControl, Al:, AlKg, % (AlR.MinKg = "" ? 0 : AlR.MinKg)
	GuiControl, Al:, AlToast, % AlR.Toast ? 1 : 0
	GuiControl, Al:, AlSound, % AlR.Sound ? 1 : 0
	GuiControl, Al:, AlWin, % AlR.Windows ? 1 : 0
	GuiControl, Al:, AlDisc, % AlR.Discord ? 1 : 0
	GuiControl, Al:, AlStop, % AlR.Stop ? 1 : 0
	}
Gui, 1:Default
return

AlFromForm:
Gui, Al:Submit, NoHide
AlKg := StrReplace(Trim(AlKg), ",", ".")
if AlKg is not number
	AlKg := 0
AlNew := {mutation: (Trim(AlMut) = "" ? "Any" : Trim(AlMut)), Fish: (Trim(AlFishE) = "" ? "Any" : Trim(AlFishE)), MinKg: AlKg + 0
	, On: 1, Toast: AlToast, Sound: AlSound, Windows: AlWin, Discord: AlDisc, Stop: AlStop}
return

AlAdd:
gosub, AlFromForm
if (!AlToast and !AlSound and !AlWin and !AlDisc and !AlStop)
	{
	MsgBox, 0x40030, BlueFisch, Tick at least one thing to do when the fish is caught.
	return
	}
BfAlerts.Push(AlNew)
BfAlertsSave()
gosub, AlRefresh
return

AlUpdate:
Gui, Al:Default
AlRow := LV_GetNext(0)
Gui, 1:Default
if (!AlRow or !BfAlerts.HasKey(AlRow))
	return
gosub, AlFromForm
AlNew.On := BfAlerts[AlRow].On
BfAlerts[AlRow] := AlNew
BfAlertsSave()
gosub, AlRefresh
return

AlDelete:
Gui, Al:Default
AlRow := LV_GetNext(0)
Gui, 1:Default
if (!AlRow or !BfAlerts.HasKey(AlRow))
	return
BfAlerts.RemoveAt(AlRow)
BfAlertsSave()
gosub, AlRefresh
return

AlTest:
gosub, AlFromForm
AlNew.Stop := 0
BfAlertFire(AlNew, "Test: " . (AlNew.mutation = "Any" or AlNew.mutation = "None" ? "" : AlNew.mutation . " ") . (AlNew.Fish = "Any" ? "Pufferfish" : AlNew.Fish)
	. "  (stop the macro is not tested)")
return

AlClose:
AlGuiClose:
AlGuiEscape:
Gui, Al:Hide
return

;====================================================================================================;
;
;   LOGS TAB  -  Lifetime stats and the full, searchable list of catches
;
;     Reads every catches*.csv in Documents\BlueFisch\Logs (older files with other columns too).
;
;====================================================================================================;

BfCsvSplit(ln) {
	out := [], cur := "", q := false, i := 1, n := StrLen(ln)
	while (i <= n)
		{
		ch := SubStr(ln, i, 1)
		if (q)
			{
			if (ch = """")
				{
				if (SubStr(ln, i + 1, 1) = """")
					cur .= """", i++
				else
					q := false
				}
			else
				cur .= ch
			}
		else if (ch = """")
			q := true
		else if (ch = ",")
			out.Push(cur), cur := ""
		else
			cur .= ch
		i++
		}
	out.Push(cur)
	return out
}

; all logged catches, newest first: [{d, t, m, rod, sec, fish, rar, mut, kg}]
BfLogsLoad(force := false) {
	global DataDir
	static cache := "", sig := ""
	dir := DataDir . "\Logs"
	s := ""
	Loop, Files, %dir%\catches*.csv
		s .= A_LoopFileName . A_LoopFileSize . A_LoopFileTimeModified . "|"
	if (!force and IsObject(cache) and s = sig)
		return cache
	sig := s
	rows := [], keys := ""
	Loop, Files, %dir%\catches*.csv
		{
		FileRead, txt, %A_LoopFileFullPath%
		col := {}
		Loop, Parse, txt, `n, `r
			{
			if (A_LoopField = "")
				continue
			f := BfCsvSplit(A_LoopField)
			if (A_Index = 1)
				{
				for i, h in f
					col[Trim(h, " " . Chr(0xFEFF))] := i
				continue
				}
			r := {d: f[col.Date], t: f[col.Time], m: f[col.Method], rod: f[col.Rod], sec: f[col.Seconds]
				, fish: col.HasKey("Fish") ? f[col.Fish] : "", rar: col.HasKey("Rarity") ? f[col.Rarity] : ""
				, mut: col.HasKey("Mutation") ? f[col.Mutation] : "", kg: col.HasKey("WeightKg") ? f[col.WeightKg] : ""}
			if (r.d = "")
				continue
			rows.Push(r)
			keys .= r.d . " " . r.t . "`t" . rows.MaxIndex() . "`n"
			}
		}
	; newest first
	Sort, keys, R
	cache := []
	Loop, Parse, keys, `n
		if (A_LoopField != "")
			cache.Push(rows[SubStr(A_LoopField, InStr(A_LoopField, "`t") + 1) + 0])
	return cache
}

BfTopN(counts, n) {
	lst := ""
	for k, v in counts
		lst .= Format("{:09}", v) . "`t" . k . "`n"
	Sort, lst, R
	out := []
	Loop, Parse, lst, `n
		{
		if (A_LoopField = "" or out.MaxIndex() >= n)
			continue
		p := StrSplit(A_LoopField, "`t")
		out.Push([p[1] + 0, p[2]])
		}
	return out
}

BfDur(sec) {
	sec := Round(sec)
	h := sec // 3600, m := Mod(sec, 3600) // 60
	return h ? h . "h " . m . "m" : m . "m " . Mod(sec, 60) . "s"
}

BfNum(n) {
	return RegExReplace(Round(n), "\G\d+?(?=(\d{3})+$)", "$0,")
}

;---- building the section ---------------------------------------------------------------------------

BuildLogsSection:
Gui, Font, s9 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CARDX% y122 w170 h30 Center +0x100 +0x200 vLogsTabStats gLogsTabClick HwndhLogsTabS, 📊  Lifetime stats
RoundCtrl(hLogsTabS, 170, 30, 8)
Gui, Add, Text, x364 y122 w170 h30 Center +0x100 +0x200 vLogsTabList gLogsTabClick HwndhLogsTabL, 📋  All catches
RoundCtrl(hLogsTabL, 170, 30, 8)
Gui, Add, Text, x540 y122 w170 h30 Center +0x100 +0x200 vLogsTabTune gLogsTabClick HwndhLogsTabT, 🎛  Rod tuning
RoundCtrl(hLogsTabT, 170, 30, 8)

; ---- Lifetime stats ----
hC := AddPanel(CARDX, 168, CARDW, 84)
LogsStatsCtrls.Push(hC)
LogsTiles := {}
for LgI, LgT in [["catches", "catches"], ["species", "different fish"], ["mutated", "with a mutation"], ["days", "days fishing"]]
	{
	LgX := CARDX + (LgI - 1) * 139
	Gui, Font, s18 Bold c%ColorAccent%, Segoe UI
	Gui, Add, Text, x%LgX% y176 w139 h34 Center HwndhC, 0
	LogsStatsCtrls.Push(hC)
	SpecialBrushes[hC] := {brush: hBrushCard, text: ColorAccentBGR}
	LogsTiles[LgT[1]] := hC
	Gui, Font, s8 Norm c%ColorMuted%, Segoe UI
	Gui, Add, Text, x%LgX% y214 w139 h18 Center HwndhC, % LgT[2]
	LogsStatsCtrls.Push(hC)
	SpecialBrushes[hC] := {brush: hBrushCard, text: ColorMutedBGR}
	}

hC := AddPanel(CARDX, 262, CARDW, 118)
LogsStatsCtrls.Push(hC)
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y274 w100 h96 HwndhC, Today`nLast 7 days`nBest day`nFirst catch`nLast catch
LogsStatsCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorMutedBGR}
Gui, Add, Text, x474 y274 w100 h96 HwndhC, Rod`nSpear`nHarpoon`nIn minigames`nTotal weight
LogsStatsCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorMutedBGR}
Gui, Font, s9 Bold c%ColorText%, Segoe UI
Gui, Add, Text, x306 y274 w160 h96 HwndhLogsValL,
LogsStatsCtrls.Push(hLogsValL)
Gui, Add, Text, x576 y274 w160 h96 HwndhLogsValR,
LogsStatsCtrls.Push(hLogsValR)

hC := AddPanel(CARDX, 390, CARDW, 78)
LogsStatsCtrls.Push(hC)
Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y400 w%TXW% h16 HwndhC, BY RARITY
LogsStatsCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorMutedBGR}
Gui, Font, s9 Norm c%ColorText%, Segoe UI
Gui, Add, Text, x%CX% y420 w%TXW% h40 HwndhLogsRar,
LogsStatsCtrls.Push(hLogsRar)

hC := AddPanel(CARDX, 478, CARDW, 214)
LogsStatsCtrls.Push(hC)
Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y488 w250 h16 HwndhC, MOST CAUGHT
LogsStatsCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorMutedBGR}
Gui, Add, Text, x474 y488 w250 h16 HwndhC, TOP MUTATIONS
LogsStatsCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorMutedBGR}
Gui, Font, s9 Norm c%ColorText%, Segoe UI
Gui, Add, Text, x%CX% y508 w262 h176 HwndhLogsTopF,
LogsStatsCtrls.Push(hLogsTopF)
Gui, Add, Text, x474 y508 w262 h176 HwndhLogsTopM,
LogsStatsCtrls.Push(hLogsTopM)

hC := AddPanel(CARDX, 702, CARDW, 92)
LogsStatsCtrls.Push(hC)
Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y712 w%TXW% h16 HwndhC, HEAVIEST
LogsStatsCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorMutedBGR}
Gui, Font, s9 Norm c%ColorText%, Segoe UI
Gui, Add, Text, x%CX% y732 w%TXW% h54 HwndhLogsHeavy,
LogsStatsCtrls.Push(hLogsHeavy)
Gui, Font, s8 Norm c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CARDX% y802 w%CARDW% h18 HwndhC, Every catch BlueFisch has logged on this PC (Documents\BlueFisch\Logs). Names need "Read catch pop-ups".
LogsStatsCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushBG, text: ColorMutedBGR}

; ---- All catches ----
Gui, Font, s9 Norm c%ColorText%, Segoe UI
Gui, Add, Edit, x%CARDX% y166 w172 h24 vLogsSearch gLogsFilterSoon HwndhC
LogsListCtrls.Push(hC)
ThemedCtrls.Push(hC)
DllCall("SendMessage", "Ptr", hC, "UInt", 0x1501, "Ptr", 1, "WStr", "Search fish, rod...")   ; cue banner
Gui, Add, DropDownList, x366 y166 w138 h300 vLogsMutF gLogsFilter HwndhLogsMutDD, All mutations||
LogsListCtrls.Push(hLogsMutDD)
ThemedCtrls.Push(hLogsMutDD)
Gui, Add, DropDownList, x510 y166 w124 h300 vLogsRarF gLogsFilter HwndhLogsRarDD, All rarities||
LogsListCtrls.Push(hLogsRarDD)
ThemedCtrls.Push(hLogsRarDD)
Gui, Add, DropDownList, x640 y166 w104 h120 vLogsMetF gLogsFilter HwndhC, All methods||Rod|Spear|Harpoon
LogsListCtrls.Push(hC)
ThemedCtrls.Push(hC)
Gui, Font, s8 Norm c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CARDX% y198 w420 h18 HwndhLogsCount,
LogsListCtrls.Push(hLogsCount)
SpecialBrushes[hLogsCount] := {brush: hBrushBG, text: ColorMutedBGR}
Gui, Font, s8 Bold c%ColorAccent%, Segoe UI
Gui, Add, Text, x614 y196 w130 h20 Right +0x100 gLogsOpenFolder HwndhC, Open the CSV folder
LogsListCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushBG, text: ColorAccentBGR}
Gui, Font, s9 Norm c%ColorText%, Segoe UI
Gui, Add, ListView, x%CARDX% y220 w%CARDW% h286 vLogsLV HwndhLogsLV -Multi Grid Background%ColorInput% c%ColorText% +LV0x10000, Date|Time|Fish|Mutation|Rarity|Kg|Method|Rod
LogsListCtrls.Push(hLogsLV)
ThemedCtrls.Push(hLogsLV)
Gui, ListView, LogsLV
LV_ModifyCol(1, 78), LV_ModifyCol(2, 58), LV_ModifyCol(3, 140), LV_ModifyCol(4, 86), LV_ModifyCol(5, 74)
LV_ModifyCol(6, "50 Float"), LV_ModifyCol(7, 58), LV_ModifyCol(8, 90)
; ---- Rod tuning ----
Gui, Font, s9 Norm c%ColorText%, Segoe UI
LgDdW := CARDW - 3 * 84
Gui, Add, DropDownList, x%CARDX% y166 w%LgDdW% h300 vLogsTuneRod gLogsTunePick HwndhLogsTuneRod
LogsTuneCtrls.Push(hLogsTuneRod)
ThemedCtrls.Push(hLogsTuneRod)
SendMessage, 0x160, % Round(CARDW * A_ScreenDPI / 96), 0, , ahk_id %hLogsTuneRod%   ; CB_SETDROPPEDWIDTH: the open list shows whole names
Gui, Add, Text, x%CARDX% y200 w%CARDW% h306 +0xE HwndhLogsTunePic
LogsTuneCtrls.Push(hLogsTunePic)
Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
LgBx := CARDX + LgDdW + 6
for LgI, LgB in [["Copy code", "LogsTuneCopy", "Copies this rod's tuning as a share code (BFT1|...)`nto send to a friend or to 816 for the shared presets."]
	, ["Paste code", "LogsTunePaste", "Replaces what this rod has learned with a share code."]
	, ["Reset rod", "LogsTuneForget", "Forgets what was learned for this entry;`nit starts again from your profile's values."]]
	{
	Gui, Add, Text, % "x" . LgBx . " y165 w78 h26 Center +0x100 +0x200 g" . LgB[2] . " HwndhC", % LgB[1]
	LogsTuneCtrls.Push(hC)
	SpecialBrushes[hC] := {brush: hBrushBorder, text: (LgI = 3) ? ColorMutedBGR : ColorAccentBGR}
	RoundCtrl(hC, 78, 26, 7)
	IconTips[hC] := LgB[3]
	LgBx += 84
	}
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
if (!LogsTab)
	LogsTab := "Stats"
return

;---- behaviour ---------------------------------------------------------------------------------------

; the four big numbers count up when the tab opens
LogsTileAnim:
LogsTileP := (A_TickCount - LogsTileT0) / 420
if (LogsTileP >= 1)
	{
	LogsTileP := 1
	SetTimer, LogsTileAnim, Off
	}
gosub, LogsTileFrame
return

LogsTileFrame:
LgE := 1 - (1 - Min(1, LogsTileP)) ** 3
for LgI, LgT in LogsTileVals
	GuiControl, 1:, % LgT[1], % BfNum(LgT[2] * LgE) . (LogsTileP >= 1 ? LgT[3] : "")
return

LogsTabClick:
LogsTab := (A_GuiControl = "LogsTabList") ? "List" : ((A_GuiControl = "LogsTabTune") ? "Tune" : "Stats")
TargetSection := "Logs"
gosub, ShowSection
return

LogsOpenFolder:
LogsDir := DataDir . "\Logs"
if !InStr(FileExist(LogsDir), "D")
	FileCreateDir, %LogsDir%
Run, explore "%LogsDir%"
return

LogsFilterSoon:
SetTimer, LogsFilter, -250
return

; fills the stats page, or the filter lists and the list page, from the CSV files
LogsRefresh:
if (LogsTab = "Tune")
	{
	gosub, LogsTuneRefresh
	return
	}
LogsRows := BfLogsLoad()
if (LogsTab = "List")
	{
	; mutations and rarities that appear in the log
	LgMuts := {}, LgRars := {}
	for LgI, LgR in LogsRows
		{
		if (LgR.mut != "")
			LgMuts[LgR.mut] := 1
		if (LgR.rar != "")
			LgRars[LgR.rar] := 1
		}
	GuiControlGet, LogsMutF, 1:, LogsMutF
	GuiControlGet, LogsRarF, 1:, LogsRarF
	LgList := "|All mutations|Any mutation|No mutation"
	for LgK in LgMuts
		LgList .= "|" . LgK
	GuiControl, 1:, LogsMutF, %LgList%
	GuiControl, 1:ChooseString, LogsMutF, % (LogsMutF = "" ? "All mutations" : LogsMutF)
	if (ErrorLevel)
		GuiControl, 1:Choose, LogsMutF, 1
	LgList := "|All rarities"
	for LgI, LgT in BfTiers
		if (LgRars.HasKey(LgT))
			LgList .= "|" . LgT
	for LgK in LgRars
		{
		LgKnown := false
		for LgI, LgT in BfTiers
			if (LgT = LgK)
				LgKnown := true
		if (!LgKnown)
			LgList .= "|" . LgK
		}
	GuiControl, 1:, LogsRarF, %LgList%
	GuiControl, 1:ChooseString, LogsRarF, % (LogsRarF = "" ? "All rarities" : LogsRarF)
	if (ErrorLevel)
		GuiControl, 1:Choose, LogsRarF, 1
	gosub, LogsFilter
	return
	}
; ---- lifetime stats ----
LgDays := {}, LgFish := {}, LgMutC := {}, LgRarC := {}, LgMet := {Rod: 0, Spear: 0, Harpoon: 0}
LgMutated := 0, LgKg := 0, LgSec := 0, LgToday := 0, LgWeek := 0, LgHeavy := []
FormatTime, LgNow, , yyyy-MM-dd
LgWk := A_Now
EnvAdd, LgWk, -6, Days
FormatTime, LgWk, %LgWk%, yyyy-MM-dd
for LgI, LgR in LogsRows
	{
	LgDays[LgR.d] := LgDays.HasKey(LgR.d) ? LgDays[LgR.d] + 1 : 1
	if (LgR.fish != "")
		LgFish[LgR.fish] := LgFish.HasKey(LgR.fish) ? LgFish[LgR.fish] + 1 : 1
	if (LgR.mut != "")
		{
		LgMutated++
		LgMutC[LgR.mut] := LgMutC.HasKey(LgR.mut) ? LgMutC[LgR.mut] + 1 : 1
		}
	if (LgR.rar != "")
		LgRarC[LgR.rar] := LgRarC.HasKey(LgR.rar) ? LgRarC[LgR.rar] + 1 : 1
	if (LgMet.HasKey(LgR.m))
		LgMet[LgR.m] += 1
	LgV := LgR.kg
	if LgV is number
		{
		LgKg += LgR.kg
		LgHeavy.Push(LgR)
		}
	LgV := LgR.sec
	if LgV is number
		LgSec += LgR.sec
	if (LgR.d = LgNow)
		LgToday++
	if (LgR.d >= LgWk)
		LgWeek++
	}
LgTotal := LogsRows.MaxIndex() ? LogsRows.MaxIndex() : 0
LgSpecies := 0
for LgK in LgFish
	LgSpecies++
LgNDays := 0
for LgK in LgDays
	LgNDays++
LgBest := BfTopN(LgDays, 1)
LogsTileVals := [[LogsTiles.catches, LgTotal, ""], [LogsTiles.species, LgSpecies, ""]
	, [LogsTiles.mutated, LgMutated, LgTotal ? "  (" . Round(LgMutated * 100 / LgTotal) . "%)" : ""], [LogsTiles.days, LgNDays, ""]]
LogsTileT0 := A_TickCount
LogsTileP := (LogsAnimNext and BfAnimOk()) ? 0 : 1
gosub, LogsTileFrame
if (LogsTileP < 1)
	SetTimer, LogsTileAnim, 15
GuiControl, 1:, %hLogsValL%, % BfNum(LgToday) . "`n" . BfNum(LgWeek) . "`n" . (LgBest.MaxIndex() ? BfNum(LgBest[1][1]) . "  on " . LgBest[1][2] : "-")
	. "`n" . (LgTotal ? LogsRows[LgTotal].d : "-") . "`n" . (LgTotal ? LogsRows[1].d . "  " . SubStr(LogsRows[1].t, 1, 5) : "-")
GuiControl, 1:, %hLogsValR%, % BfNum(LgMet.Rod) . "`n" . BfNum(LgMet.Spear) . "`n" . BfNum(LgMet.Harpoon) . "`n" . BfDur(LgSec) . "`n" . Round(LgKg, 1) . " kg"
LgTxt := ""
for LgI, LgT in BfTiers
	if (LgRarC.HasKey(LgT))
		LgTxt .= (LgTxt != "" ? "   ·   " : "") . LgT . "  " . BfNum(LgRarC[LgT])
GuiControl, 1:, %hLogsRar%, % (LgTxt != "" ? LgTxt : "No rarities logged yet - they come from the catch pop-up reader and fish.txt.")
LgTxt := ""
for LgI, LgP in BfTopN(LgFish, 10)
	LgTxt .= Format("{:5}", BfNum(LgP[1])) . "    " . LgP[2] . "`n"
GuiControl, 1:, %hLogsTopF%, % (LgTxt != "" ? LgTxt : "No fish names logged yet.")
LgTxt := ""
for LgI, LgP in BfTopN(LgMutC, 10)
	LgTxt .= Format("{:5}", BfNum(LgP[1])) . "    " . LgP[2] . "`n"
GuiControl, 1:, %hLogsTopM%, % (LgTxt != "" ? LgTxt : "No mutations logged yet.")
LgHv := {}
for LgI, LgR in LgHeavy
	LgHv[LgI] := Round(LgR.kg * 1000)
LgTxt := ""
for LgI, LgP in BfTopN(LgHv, 3)
	{
	LgR := LgHeavy[LgP[2] + 0]
	LgTxt .= LgR.kg . " kg   " . (LgR.mut != "" ? LgR.mut . " " : "") . (LgR.fish != "" ? LgR.fish : "fish") . (LgR.rar != "" ? "  (" . LgR.rar . ")" : "") . "   ·   " . LgR.d . "`n"
	}
GuiControl, 1:, %hLogsHeavy%, % (LgTxt != "" ? LgTxt : "No weights logged yet.")
return

LogsFilter:
if (!hLogsLV)
	return
GuiControlGet, LogsSearch, 1:, LogsSearch
GuiControlGet, LogsMutF, 1:, LogsMutF
GuiControlGet, LogsRarF, 1:, LogsRarF
GuiControlGet, LogsMetF, 1:, LogsMetF
if (!IsObject(LogsRows))
	LogsRows := BfLogsLoad()
LgTerms := StrSplit(Trim(LogsSearch), " ")
Gui, 1:Default
Gui, ListView, LogsLV
GuiControl, 1:-Redraw, LogsLV
LV_Delete()
LgShown := 0, LgMatch := 0
for LgI, LgR in LogsRows
	{
	if (LogsMutF = "Any mutation" and LgR.mut = "")
		continue
	if (LogsMutF = "No mutation" and LgR.mut != "")
		continue
	if (LogsMutF != "" and LogsMutF != "All mutations" and LogsMutF != "Any mutation" and LogsMutF != "No mutation" and LgR.mut != LogsMutF)
		continue
	if (LogsRarF != "" and LogsRarF != "All rarities" and LgR.rar != LogsRarF)
		continue
	if (LogsMetF != "" and LogsMetF != "All methods" and LgR.m != LogsMetF)
		continue
	if (LgTerms.MaxIndex() and LgTerms[1] != "")
		{
		LgHay := LgR.fish . " " . LgR.mut . " " . LgR.rar . " " . LgR.rod . " " . LgR.m . " " . LgR.d
		LgOk := true
		for LgJ, LgW in LgTerms
			if (LgW != "" and !InStr(LgHay, LgW))
				{
				LgOk := false
				break
				}
		if (!LgOk)
			continue
		}
	LgMatch++
	if (LgShown >= 5000)
		continue
	LV_Add("", LgR.d, SubStr(LgR.t, 1, 5), (LgR.fish != "" ? LgR.fish : "(not read)"), LgR.mut, LgR.rar, LgR.kg, LgR.m, LgR.rod)
	LgShown++
	}
GuiControl, 1:+Redraw, LogsLV
LgTot := LogsRows.MaxIndex() ? LogsRows.MaxIndex() : 0
GuiControl, 1:, %hLogsCount%, % (LgTot = 0) ? "No catches logged yet." : BfNum(LgMatch) . " of " . BfNum(LgTot) . " catches" . (LgShown < LgMatch ? "  (newest " . BfNum(LgShown) . " shown)" : "")
return

;====================================================================================================;
;
;   ROD DETECTION  -  reads the rod's hotbar slot (Rod slot key) when rod fishing starts
;
;     Special rod "Auto" picks the rod's mode from rods.txt; "Normal" always plays it as a normal
;     rod; any rod name in the list forces that mode. Rod fishing only. The hotbar shows the
;     enchantment(s) above the rod name, so they are split off with enchants.txt.
;
;====================================================================================================;

BfRodDetect() {
	global RobloxHwnd, RodSlotKey, BfRods, BfRodName, BfRodEnch, BfRodRaw, BfRodMode
	BfRodName := "", BfRodEnch := "", BfRodRaw := "", BfRodMode := ""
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
	; a rod still being worked on: said once a run
	global BfWipTold
	if (!IsObject(BfWipTold))
		BfWipTold := {}
	wipS := BfRodWip(BfRodName)
	if (wipS != "" and !BfWipTold.HasKey(BfRodName))
		{
		BfWipTold[BfRodName] := 1
		BfToast(BfRodName . " is " . wipS . " - watch it for a few fights. About > Request a rod fix says what goes wrong", "info", 8000)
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

; Thalassar's Ruin plays like a normal rod but its bar is red on a dark track, and its fish line
;   is dark red, the same colour as the bar's own border. While it is the rod: the bar colours are
;   swapped for its red (the profile keeps yours) and the fish is found by ThalFishX.
BfThalSet(on) {
	global BfThal, BfThalSave, BarLeftColor, BarRightColor, BarColorTolerance
	if (on and !BfThal)
		{
		BfThalSave := [BarLeftColor, BarRightColor, BarColorTolerance]
		BarLeftColor := "0x592627,0x7A3537,0x853B3C,0x8C3E3F,0x96464A"
		BarRightColor := BarLeftColor, BarColorTolerance := 12
		BfThal := true
		}
	else if (!on and BfThal)
		{
		BarLeftColor := BfThalSave[1], BarRightColor := BfThalSave[2], BarColorTolerance := BfThalSave[3]
		BfThal := false
		}
}

; the bar by shape: the track is an even near-black (about 27,19,24); the bar is the widest stretch
;   that is not track, bright red with the fish on it or dark red without. Rows in the lower half
;   of the strip (the top rows of the bar are as dark as the track). Needs most of the row to be
;   track, so scenery during the shake is not taken for a bar.
; mode "nate" (Nates Blade): bar = bright red (its own red, its arrows, a red slash), track = the
;   dark red and the glow next to the bar, the yellow fish icon is skipped like light
ThalBarScan(mode := "thal") {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft, RunLeft, RunWidth, BarScanRow, ThalBarDark
	global ThalWRing, ThalLastL, MgInPlay, ThalTrackOK, ThalLastC, ThalPendC
	if (!IsObject(ThalWRing) or !MgInPlay)
		ThalWRing := [], ThalLastL := 0, ThalLastC := -1, ThalPendC := -1
	; once the bar is known: each row takes the stretch of about its width nearest where it was,
	;   not just the widest (a red sword, end marker or slash near the track's end can be wider)
	mwK := (ThalWRing.MaxIndex() >= 5) ? MedianOf(ThalWRing) : 0
	ls := [], ws := [], ThalTrackOK := false
	; the fish icon's dark outline can cut Nates Blade's bar for a few pixels
	gapMax := (mode = "nate") ? 8 : 3
	for i, f in [0.4, 0.55, 0.7, 0.85]
		{
		y := Round((CaptureH - 1) * f)
		if (y < 0 or y >= CaptureH)
			continue
		off := y * CaptureW * 4, runS := -1, runE := -1, bS := -1, bW := 0, nTrack := 0, bD := 999999
		; the track is see-through: its colour here is the row's most common colour (dark cave
		;   27,19,24; over sand 51,32,36)
		tr := ThalTrackRef(off)
		Loop, % CaptureW + 1
			{
			x := A_Index - 1, bar := false
			if (x < CaptureW)
				{
				px := NumGet(pCaptureBits + 0, off + x * 4, "UInt")
				pr := (px >> 16) & 0xFF, pg := (px >> 8) & 0xFF, pb := px & 0xFF
				; white or grey light (the stab's slash, sparks) is neither bar nor track: skipped,
				;   so it neither stretches the bar nor cuts it in two
				if (pg > 120 and Max(pr, pg, pb) - Min(pr, pg, pb) < 60)
					continue
				if (mode = "nate")
					{
					; the fish icon sits on the bar: inside a run it keeps the run going
					if (pr >= 150 and pg >= 70)
						{
						if (runS >= 0)
							runE := x
						continue
						}
					bar := (pr >= 135 and pg <= 75 and pb <= 80)
					}
				else
					{
					; the black arrows on the bar keep its run going
					if (Max(pr, pg, pb) < 12)
						{
						if (runS >= 0)
							runE := x
						continue
						}
					; bar = unlike the track AND redder than it (bright or dark red); a darker strip of
					;   track at its end is not redder
					d := Abs(pr - tr[1]) + Abs(pg - tr[2]) + Abs(pb - tr[3])
					bar := (d > 22 and pr - pg >= tr[1] - tr[2] + 15)
					}
				if (!bar)
					nTrack++
				}
			if (bar)
				{
				if (runS < 0)
					runS := x
				runE := x
				}
			else if (runS >= 0 and (x >= CaptureW or x - runE > gapMax))
				{
				rw := runE - runS + 1
				if (mwK > 0 and ThalLastC >= 0)
					{
					if (rw >= mwK * 0.6 and rw <= mwK * 1.6 and Abs(runS + rw / 2 - ThalLastC) < bD)
						bD := Abs(runS + rw / 2 - ThalLastC), bW := rw, bS := runS
					}
				else if (rw > bW)
					bW := rw, bS := runS
				runS := -1
				}
			}
		trackMin := CaptureW * ((mode = "nate") ? 0.05 : 0.3)
		if (nTrack >= trackMin)
			ThalTrackOK := true
		if (nTrack >= trackMin and bW >= 30 and bW <= CaptureW * ((mode = "nate") ? 0.92 : 0.6))
			ls.Push(bS), ws.Push(bW)
		}
	if (ls.MaxIndex() < 2)
		return false
	; the middle reading of the rows (a slash of light across one row cannot move it)
	ord := ""
	for i, w in ws
		ord .= Format("{:05}", w) . "`t" . i . "`n"
	Sort, ord
	lines := StrSplit(Trim(ord, "`n"), "`n")
	k := SubStr(lines[Ceil(lines.MaxIndex() / 2)], 7) + 0
	bl := ls[k], bw := ws[k]
	; the bar's width does not change in a fight: a reading off by more than 20% (an effect
	;   lighting the track beside it) keeps the edge that moved least and the usual width
	if (ThalWRing.MaxIndex() >= 5)
		{
		mw := MedianOf(ThalWRing)
		if (Abs(bw - mw) > mw * 0.2)
			{
			if (Abs(bl - ThalLastL) <= Abs(bl + bw - ThalLastL - mw))
				bw := mw
			else
				bl := bl + bw - mw, bw := mw
			}
		else
			ThalWRing.Push(bw)
		}
	else
		ThalWRing.Push(bw)
	if (ThalWRing.MaxIndex() > 15)
		ThalWRing.RemoveAt(1)
	; the bar cannot jump across the track between two frames: a big jump counts only when the
	;   next frame sees the bar there too (until then the last place stands)
	c := bl + bw / 2
	if (ThalLastC >= 0 and Abs(c - ThalLastC) > CaptureW * 0.18)
		{
		if (ThalPendC < 0 or Abs(c - ThalPendC) > 30)
			{
			ThalPendC := c
			return true
			}
		}
	ThalPendC := -1, ThalLastC := c
	ThalLastL := bl
	ls[k] := bl, ws[k] := bw
	RunLeft := FishBarLeft + bl, RunWidth := bw
	BarScanRow := Round((CaptureH - 1) * 0.7)
	; dark inside = the fish is not on the bar (then nothing inside it is the fish line)
	off := BarScanRow * CaptureW * 4, nDark := 0
	for i, f in [0.2, 0.35, 0.5, 0.65, 0.8]
		if (((NumGet(pCaptureBits + 0, off + Round(ls[k] + ws[k] * f) * 4, "UInt") >> 16) & 0xFF) < 75)
			nDark++
	ThalBarDark := (nDark >= 3)
	return true
}

; the profile's colours are one special rod's preset (Halibut Harpoon, Noiseform, ...)
BfIsRodPreset() {
	global FishColor, BarLeftColor
	for i, s in [["0x0C4125","0x33A95F"], ["0x0D0B0B","0x5D52A8"], ["0x434B5B","0x67512C"]
		, ["0xFFFFFF","0x474747"], ["0xFFFFFF","0xB5B5B5"]
		, ["0xF9D9D4,0xFAD6CE,0xF9D4C7,0xF9D2C4,0xF8D0B7","0xE9B681,0xE0A66F,0xD1935B"]]
		if (FishColor = s[1] and BarLeftColor = s[2])
			return true
	return false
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

; A normal rod with a special rod's colours still in the profile (picked once for Halibut, say)
;   never sees its white bar. For the run the normal colours are used; the profile keeps its own.
BfNormColSet(on, vals := "") {
	global BfNormCol, BfNormSave, ProfileFields, FishColor, BarLeftColor, BarRightColor, ArrowColor, BarColorTolerance, FishBarColorTolerance
	static keys := ["FishColor", "BarLeftColor", "BarRightColor", "ArrowColor", "BarColorTolerance", "FishBarColorTolerance"]
	if (on and !BfNormCol)
		{
		BfNormSave := {}
		for i, k in keys
			BfNormSave[k] := %k%
		for i, f in ProfileFields
			for j, k in keys
				if (f[2] = k)
					%k% := f[3]
		if (IsObject(vals))
			for k, v in vals
				%k% := v
		BfNormCol := true
		if (!IsObject(vals))
			BfLog("Normal rod with another rod's colours in the profile - using the normal colours for this run")
		}
	else if (!on and BfNormCol)
		{
		for k, v in BfNormSave
			%k% := v
		BfNormCol := false
		}
}

; Random Rod: a pure black fish line on a near-black track (about 9,11,12) and a pure white bar
;   with a black arrow on it. The line is 6-14 px wide at the same place on at least two of three
;   rows; the arrow's strokes are thinner and move from row to row.
RandFishX() {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft, LastFishX, RunLeft, RunWidth
	cand := []
	for i, f in [0.25, 0.5, 0.75]
		{
		y := Round((CaptureH - 1) * f), off := y * CaptureW * 4, runS := -1
		Loop, % CaptureW + 1
			{
			x := A_Index - 1, hit := false
			if (x < CaptureW)
				{
				px := NumGet(pCaptureBits + 0, off + x * 4, "UInt")
				hit := ((px & 0xFF) <= 5 and ((px >> 8) & 0xFF) <= 5 and ((px >> 16) & 0xFF) <= 5)
				}
			if (hit)
				{
				if (runS < 0)
					runS := x
				}
			else if (runS >= 0)
				{
				w := x - runS
				if (w >= 6 and w <= 14)
					cand.Push({c: runS + w / 2, row: i})
				runS := -1
				}
			}
		}
	ref := (LastFishX >= 0) ? LastFishX : RunLeft + RunWidth / 2
	best := -1, bestD := 999999
	for i, a in cand
		{
		n := 1
		for j, b in cand
			if (b.row != a.row and Abs(b.c - a.c) <= 3)
				n++
		c := FishBarLeft + a.c
		if (n >= 2 and Abs(c - ref) < bestD)
			bestD := Abs(c - ref), best := c
		}
	if (best >= 0)
		LastFishX := best
	return best
}

; The fish icon that rides above the track (orange, red, ... a coloured fish about 40 px wide,
;   tilted). Used when the fish line itself can't be seen (a black line on a black track, a
;   slash across it). Reads a band 8-62 px above the track: columns with several clearly coloured
;   pixels, the group nearest where the fish was, its weighted middle.
FishIconX() {
	static hDC := 0, hBM := 0, pBits := 0, bw := 0
	global hCaptureScreenDC, RobloxHwnd, FishBarLeft, FishBarTop, CaptureW, LastFishX, RunLeft, RunWidth
	bh := 54
	if (CaptureW < 20 or !hCaptureScreenDC)
		return -1
	if (bw != CaptureW)
		{
		if (hBM)
			DllCall("DeleteObject", "Ptr", hBM)
		if (!hDC)
			hDC := DllCall("CreateCompatibleDC", "Ptr", hCaptureScreenDC, "Ptr")
		VarSetCapacity(bi, 40, 0)
		NumPut(40, bi, 0, "UInt"), NumPut(CaptureW, bi, 4, "Int"), NumPut(-bh, bi, 8, "Int")
		NumPut(1, bi, 12, "UShort"), NumPut(32, bi, 14, "UShort")
		hBM := DllCall("CreateDIBSection", "Ptr", hDC, "Ptr", &bi, "UInt", 0, "Ptr*", pBits, "Ptr", 0, "UInt", 0, "Ptr")
		if (!hBM)
			return -1
		DllCall("SelectObject", "Ptr", hDC, "Ptr", hBM, "Ptr")
		bw := CaptureW
		}
	RobloxClientRect(RobloxHwnd, cwx, cwy)
	DllCall("BitBlt", "Ptr", hDC, "Int", 0, "Int", 0, "Int", bw, "Int", bh
		, "Ptr", hCaptureScreenDC, "Int", cwx + Round(FishBarLeft), "Int", cwy + Round(FishBarTop) - 62, "UInt", 0x00CC0020)
	; per column (every 2nd): how many coloured pixels (every 3rd row)
	cols := []
	x := 0
	while (x < bw)
		{
		n := 0, y := 0
		while (y < bh)
			{
			px := NumGet(pBits + 0, (y * bw + x) * 4, "UInt")
			r := (px >> 16) & 0xFF, g := (px >> 8) & 0xFF, b := px & 0xFF
			if (Max(r, g, b) >= 120 and Max(r, g, b) - Min(r, g, b) >= 45)
				n++
			y += 3
			}
		cols[x] := n
		x += 2
		}
	ref := (LastFishX >= 0) ? LastFishX - FishBarLeft : RunLeft + RunWidth / 2 - FishBarLeft
	best := -1, bestD := 999999, gS := -1, gSum := 0, gW := 0
	x := 0
	while (x <= bw)
		{
		n := (x < bw) ? cols[x] : 0
		if (n >= 2)
			{
			if (gS < 0)
				gS := x, gSum := 0, gW := 0
			gSum += x * n, gW += n
			}
		else if (gS >= 0)
			{
			span := x - gS
			if (span >= 14 and span <= 90 and gW >= 8)
				{
				c := gSum / gW
				if (Abs(c - ref) < bestD)
					bestD := Abs(c - ref), best := c
				}
			gS := -1
			}
		x += 2
		}
	return (best >= 0) ? FishBarLeft + best : -1
}

; Nates Blade's fish: a yellow fish icon that dims and brightens. Any yellow counts - red at least
;   110, green over half the red, little blue (the bar's red, the icon's orange outline, the dark
;   track and white light are not); 3-40 px wide, on three rows, the place nearest the last fish
;   (the rows that agree with it are averaged).
NateFishX() {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft, LastFishX, RunLeft, RunWidth
	ref := (LastFishX >= 0) ? LastFishX - FishBarLeft : RunLeft + RunWidth / 2 - FishBarLeft
	cs := []
	for i, f in [0.25, 0.5, 0.75]
		{
		y := Round((CaptureH - 1) * f), off := y * CaptureW * 4, runS := -1, best := -1, bestD := 999999
		Loop, % CaptureW + 1
			{
			x := A_Index - 1, hit := false
			if (x < CaptureW)
				{
				px := NumGet(pCaptureBits + 0, off + x * 4, "UInt")
				r := (px >> 16) & 0xFF, g := (px >> 8) & 0xFF, b := px & 0xFF
				; (green over 0.42 of the red: the icon blended into the red bar behind it is orange-red)
				hit := (r >= 110 and g >= r * 0.42 and b <= g * 0.7 and r - b >= 50)
				}
			if (hit)
				{
				if (runS < 0)
					runS := x
				}
			else if (runS >= 0)
				{
				w := x - runS
				if (w >= 3 and w <= 44 and Abs(runS + w / 2 - ref) < bestD)
					bestD := Abs(runS + w / 2 - ref), best := runS + w / 2
				runS := -1
				}
			}
		if (best >= 0)
			cs.Push(best)
		}
	if (!cs.MaxIndex())
		return -1
	; the reading nearest the last fish, averaged with the rows that agree with it
	pick := cs[1]
	for i, c in cs
		if (Abs(c - ref) < Abs(pick - ref))
			pick := c
	sum := 0, n := 0
	for i, c in cs
		if (Abs(c - pick) <= 12)
			sum += c, n++
	fx := FishBarLeft + sum / n
	LastFishX := fx
	return fx
}

; the fish line: a dark red run 5-16 px wide (the bar's border is 4 px at most), the one nearest
;   where the fish was
; the track's colour on one capture row: the median of every 6th pixel, channel by channel (most
;   of a row is track)
ThalTrackRef(off) {
	global pCaptureBits, CaptureW
	rs := [], gs := [], bs := []
	x := 0
	while (x < CaptureW)
		{
		px := NumGet(pCaptureBits + 0, off + x * 4, "UInt")
		rs.Push((px >> 16) & 0xFF), gs.Push((px >> 8) & 0xFF), bs.Push(px & 0xFF)
		x += 6
		}
	return [MedianOf(rs), MedianOf(gs), MedianOf(bs)]
}

ThalFishX() {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft, BarScanRow, LastFishX, RunLeft, RunWidth, ThalBarDark
	; nearest the last fish, or the bar's middle (the red arrows at the track's ends match too)
	ref := (LastFishX >= 0) ? LastFishX : RunLeft + RunWidth / 2
	row := BarScanRow
	if (row < 0 or row >= CaptureH)
		row := CaptureH // 2
	off := row * CaptureW * 4, runS := -1, best := -1, bestD := 999999
	tr := ThalTrackRef(off), trRG := tr[1] - tr[2]
	Loop, % CaptureW + 1
		{
		x := A_Index - 1, hit := false
		if (x < CaptureW)
			{
			px := NumGet(pCaptureBits + 0, off + x * 4, "UInt")
			r := (px >> 16) & 0xFF, g := (px >> 8) & 0xFF, b := px & 0xFF
			; the slash's white light across the line: skipped, it does not cut the line
			if (g > 120 and Max(r, g, b) - Min(r, g, b) < 60 and runS >= 0)
				continue
			; redder than the track by 15 or more, not bright, little green (the track's own shade
			;   comes from what is behind it)
			hit := (r >= 31 and r <= 120 and g <= 40 and r - g >= trRG + 15)
			}
		if (hit)
			{
			if (runS < 0)
				runS := x
			}
		else if (runS >= 0)
			{
			w := x - runS
			if (w >= 5 and w <= 16)
				{
				c := FishBarLeft + runS + w / 2
				d := Abs(c - ref)
				if (ThalBarDark and RunWidth > 0 and c > RunLeft and c < RunLeft + RunWidth)
					d := 999998
				if (d < bestD and d < 999990)
					bestD := d, best := c
				}
			runS := -1
			}
		}
	if (best >= 0)
		LastFishX := best
	return best
}

; at the start of a rod cycle: read the hotbar when it is due, then set the run's mode
BfRodCheck:
if (FishingMethod != "Rod")
	return
if (BfRodNeedDetect)
	{
	BfRodNeedDetect := false
	BfRodCatches := 0
	BfSet := BfRodApplied ? BfSpecialSetting : SpecialRod
	; reading only matters for Auto; with a mode set by hand it is still read to warn about a mismatch
	if (RobloxHwnd and WinActive("ahk_id " . RobloxHwnd))
		{
		IniWrite, 1, %SettingsFile%, GUI, OcrInProgress
		BfRodDetect()
		IniWrite, 0, %SettingsFile%, GUI, OcrInProgress
		; a pop-up or the slot's highlight can spoil one read: try again on the next 3 casts
		if (BfRodName = "")
			{
			BfRodMiss++
			if (BfRodMiss <= 3)
				BfRodNeedDetect := true
			else
				{
				BfTelIssue("rod_not_read")
				BfTelLog("rod not read")
				}
			}
		else
			BfRodMiss := 0
		}
	BfPrevSR := SpecialRod
	BfRodApply()
	; the capture area and rod set-up depend on the mode (Pinions needs room for the notes)
	if (SpecialRod != BfPrevSR)
		gosub, Calculations
	}
return

; the settings window copied its values back (save, code, profile switch): keep the run's mode
BfRodResubmit:
; the window put your own colours back into the variables
BfThal := false
BfNormCol := false
BfRandom := false
BfNate := false
if (BfRodApplied)
	{
	BfRodApplied := false
	BfRodApply()
	}
return

;---- Logs > Rod tuning: what self-tuning has learned for each rod ----------------------------------

; What the Rod tuning list shows: steering per rod (most fights first), then Perfect cast per rod.
BfTuneEntries() {
	global DataDir
	f := DataDir . "\Tuning.ini"
	out := []
	if (!FileExist(f))
		return out
	IniRead, secs, %f%
	rods := [], casts := []
	Loop, Parse, secs, `n, `r
		{
		sec := A_LoopField
		if (sec = "" or SubStr(sec, 1, 1) = "_")
			continue
		IniRead, nm, %f%, %sec%, Name, %A_Space%
		IniRead, en, %f%, %sec%, Ench, %A_Space%
		IniRead, bp, %f%, %sec%, BarPct, %A_Space%
		if (SubStr(sec, 1, 5) = "cast_")
			{
			IniRead, n, %f%, %sec%, Casts, 0
			nm := RegExReplace(nm, " - Perfect cast$")
			casts.Push({key: sec, n: n + 0, label: "🎯  Perfect cast  ·  " . (nm != "" ? nm : "Any rod") . "  ·  " . (n + 0) . " cast" . (n = 1 ? "" : "s")})
			continue
			}
		IniRead, n, %f%, %sec%, Fights, 0
		if (nm = "")
			nm := "Unknown rod"
		lbl := "🎣  " . nm . (en != "" ? "  (" . en . ")" : "")
		if (SubStr(nm, 1, 11) = "Unknown rod" and bp != "")
			lbl .= "  ·  bar about " . bp . "%"
		rods.Push({key: sec, n: n + 0, label: lbl . "  ·  " . (n + 0) . " fight" . (n = 1 ? "" : "s")})
		}
	for gi, grp in [rods, casts]
		{
		; most used first (insertion sort - there are only a handful)
		i := 2
		while (i <= grp.MaxIndex())
			{
			e := grp[i], j := i - 1
			while (j >= 1 and grp[j].n < e.n)
				{
				grp[j + 1] := grp[j]
				j -= 1
				}
			grp[j + 1] := e
			i += 1
			}
		for i, e in grp
			out.Push(e)
		}
	return out
}

; Draws the Rod tuning page for one Tuning.ini section into an HBITMAP of w x h pixels (s = scale,
;   t = 0..1 eased progress of the opening animation). Fills LgHits with the hover regions.
BfTuneChart(key, w, h, s, t := 1) {
	global DataDir, PnlTh, ColorCard, LgHits, LgLastV
	f := DataDir . "\Tuning.ini"
	LgHits := []
	if (!IsObject(LgLastV))
		LgLastV := {}
	if (!HudGdipStart() or w < 50 or h < 50)
		return 0
	pBmp := 0, g := 0
	DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", w, "Int", h, "Int", 0, "Int", 0x21808, "Ptr", 0, "Ptr*", pBmp)
	if (!pBmp)
		return 0
	DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", pBmp, "Ptr*", g)
	if (!g)
		{
		DllCall("gdiplus\GdipDisposeImage", "Ptr", pBmp)
		return 0
		}
	DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", g, "Int", 4)
	DllCall("gdiplus\GdipSetPixelOffsetMode", "Ptr", g, "Int", 4)
	DllCall("gdiplus\GdipSetTextRenderingHint", "Ptr", g, "Int", 5)
	bg := 0xFF000000 | ("0x" . ColorCard)
	DllCall("gdiplus\GdipGraphicsClear", "Ptr", g, "UInt", bg)
	BfGGrad(g, 0, 0, w, h * 0.6, 0x0CFFFFFF, 0x00FFFFFF)
	C := {txt: PnlTh.text, sub: PnlTh.sub, mut: PnlTh.muted, acc: PnlTh.accent, amber: 0xFFF5A524, green: 0xFF2ECC71, tipBg: PnlTh.toastBg}
	t := Max(0, Min(1, t))
	if (key = "")
		BfChartEmpty(g, w, h, s, C)
	else if (SubStr(key, 1, 5) = "cast_")
		BfChartCast(g, f, key, w, h, s, t, C)
	else
		BfChartRod(g, f, key, w, h, s, t, C)
	hbm := 0
	DllCall("gdiplus\GdipCreateHBITMAPFromBitmap", "Ptr", pBmp, "Ptr*", hbm, "UInt", bg)
	DllCall("gdiplus\GdipDeleteGraphics", "Ptr", g)
	DllCall("gdiplus\GdipDisposeImage", "Ptr", pBmp)
	return hbm
}

;---- drawing helpers for the Rod tuning page ----

; vertical gradient over a rectangle
BfGGrad(g, x, y, w, h, c1, c2) {
	if (w <= 0 or h <= 0)
		return
	VarSetCapacity(p1, 8, 0), VarSetCapacity(p2, 8, 0)
	NumPut(x, p1, 0, "Float"), NumPut(y - 1, p1, 4, "Float")
	NumPut(x, p2, 0, "Float"), NumPut(y + h + 1, p2, 4, "Float")
	br := 0
	DllCall("gdiplus\GdipCreateLineBrush", "Ptr", &p1, "Ptr", &p2, "UInt", c1, "UInt", c2, "Int", 0, "Ptr*", br)
	DllCall("gdiplus\GdipFillRectangle", "Ptr", g, "Ptr", br, "Float", x, "Float", y, "Float", w, "Float", h)
	DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
}

BfGLine(g, x1, y1, x2, y2, argb, pw, dash := 0) {
	pen := 0
	DllCall("gdiplus\GdipCreatePen1", "UInt", argb, "Float", pw, "Int", 2, "Ptr*", pen)
	if (dash)
		DllCall("gdiplus\GdipSetPenDashStyle", "Ptr", pen, "Int", 1)
	DllCall("gdiplus\GdipDrawLine", "Ptr", g, "Ptr", pen, "Float", x1, "Float", y1, "Float", x2, "Float", y2)
	DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
}

BfGDot(g, cx, cy, r, argb) {
	br := 0
	DllCall("gdiplus\GdipCreateSolidFill", "UInt", argb, "Ptr*", br)
	DllCall("gdiplus\GdipFillEllipse", "Ptr", g, "Ptr", br, "Float", cx - r, "Float", cy - r, "Float", r * 2, "Float", r * 2)
	DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
}

BfGRing(g, cx, cy, r, argb, pw) {
	pen := 0
	DllCall("gdiplus\GdipCreatePen1", "UInt", argb, "Float", pw, "Int", 2, "Ptr*", pen)
	DllCall("gdiplus\GdipDrawEllipse", "Ptr", g, "Ptr", pen, "Float", cx - r, "Float", cy - r, "Float", r * 2, "Float", r * 2)
	DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
}

BfGStrokeRR(g, x, y, w, h, r, argb, pw) {
	pth := PnlPath(x, y, w, h, r)
	pen := 0
	DllCall("gdiplus\GdipCreatePen1", "UInt", argb, "Float", pw, "Int", 2, "Ptr*", pen)
	DllCall("gdiplus\GdipDrawPath", "Ptr", g, "Ptr", pen, "Ptr", pth)
	DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
	DllCall("gdiplus\GdipDeletePath", "Ptr", pth)
}

; a raised panel: faint fill, hairline edge, a lighter top edge
BfGPanel(g, x, y, w, h, s) {
	PnlFillRR(g, x, y, w, h, 10 * s, 0x0AFFFFFF)
	BfGStrokeRR(g, x + 0.5, y + 0.5, w - 1, h - 1, 10 * s, 0x16FFFFFF, 1)
	BfGLine(g, x + 12 * s, y + 1, x + w - 12 * s, y + 1, 0x14FFFFFF, 1)
}

; width of a line of text (drawn invisibly to measure it)
BfGTextW(g, txt, px, bold) {
	return PnlText(g, txt, 0, 0, 4000, px * 2, px, 0x00FFFFFF, bold, 0, true)
}

; a rounded label, right edge at xr; dot = a small status light in front
BfGPill(g, xr, y, txt, col, s, hh := 22, dot := false) {
	tw := BfGTextW(g, txt, 9.5 * s, 1)
	pw := tw + (dot ? 30 : 18) * s
	x := xr - pw
	PnlFillRR(g, x, y, pw, hh, hh / 2, (col & 0xFFFFFF) | 0x24000000)
	BfGStrokeRR(g, x + 0.5, y + 0.5, pw - 1, hh - 1, hh / 2, (col & 0xFFFFFF) | 0x40000000, 1)
	if (dot)
		{
		BfGDot(g, x + 13 * s, y + hh / 2, 5 * s, (col & 0xFFFFFF) | 0x40000000)
		BfGDot(g, x + 13 * s, y + hh / 2, 2.6 * s, col)
		}
	PnlText(g, txt, x + (dot ? 22 : 9) * s, y, tw + 4 * s, hh, 9.5 * s, col, 1, 0)
	return pw
}

; small circled "i" that marks something you can hover for an explanation
BfGInfo(g, cx, cy, r, col, s) {
	BfGRing(g, cx, cy, r, col, 1.2 * s)
	PnlText(g, "i", cx - r, cy - r, r * 2, r * 2, 8 * s, col, 1, 1)
}

; a hover card with a soft shadow; lines = [[text, px, colour, bold], ...]; anchored under (ax, ay)
BfGTip(g, ax, ay, lines, s, W, H, C) {
	pad := 12 * s, tw := 0, th := 0
	for i, ln in lines
		{
		if (ln[1] != "")
			tw := Max(tw, BfGTextW(g, ln[1], ln[2] * s, ln[4]))
		th += ln[2] * s * 1.6
		}
	bw := tw + pad * 2 + 4 * s, bh := th + pad * 2 - 4 * s
	x := Max(6 * s, Min(ax, W - bw - 6 * s))
	y := (ay + bh + 6 * s <= H) ? ay : Max(6 * s, ay - bh - 34 * s)
	PnlFillRR(g, x - 2 * s, y + 1 * s, bw + 4 * s, bh + 6 * s, 12 * s, 0x22000000)
	PnlFillRR(g, x, y + 3 * s, bw, bh, 10 * s, 0x48000000)
	PnlFillRR(g, x, y, bw, bh, 10 * s, (C.tipBg & 0xFFFFFF) | 0xFA000000)
	BfGStrokeRR(g, x + 0.5, y + 0.5, bw - 1, bh - 1, 10 * s, (C.acc & 0xFFFFFF) | 0x55000000, 1)
	yy := y + pad - 2 * s
	for i, ln in lines
		{
		lh := ln[2] * s * 1.6
		if (ln[1] != "")
			PnlText(g, ln[1], x + pad, yy, bw - pad * 2 + 4 * s, lh, ln[2] * s, ln[3], ln[4], 0)
		yy += lh
		}
}

BfFmt2(v) {
	return Format("{:.2f}", v)
}

; the value shown while the page animates: from what was on screen towards the stored value
BfChartTween(id, target, t) {
	global LgFromV, LgLastV
	from := (IsObject(LgFromV) and LgFromV.HasKey(id)) ? LgFromV[id] : 0
	v := from + (target - from) * t
	LgLastV[id] := v
	return v
}

BfChartEmpty(g, w, h, s, C) {
	cx := w / 2, cy := h / 2 - 34 * s
	BfGDot(g, cx, cy, 26 * s, (C.acc & 0xFFFFFF) | 0x1A000000)
	BfGRing(g, cx, cy, 26 * s, (C.acc & 0xFFFFFF) | 0x55000000, 1.5 * s)
	BfGLine(g, cx - 13 * s, cy + 8 * s, cx - 4 * s, cy - 2 * s, C.acc, 2.4 * s)
	BfGLine(g, cx - 4 * s, cy - 2 * s, cx + 3 * s, cy + 4 * s, C.acc, 2.4 * s)
	BfGLine(g, cx + 3 * s, cy + 4 * s, cx + 13 * s, cy - 9 * s, C.acc, 2.4 * s)
	PnlText(g, "No tuning data yet", 0, cy + 36 * s, w, 24 * s, 15 * s, C.txt, 1, 1)
	PnlText(g, "Rods appear here after their first fight with Precision or Lines control", 0, cy + 62 * s, w, 18 * s, 10.5 * s, C.sub, 0, 1)
	PnlText(g, "and Self-tune switched on (General tab).", 0, cy + 80 * s, w, 18 * s, 10.5 * s, C.sub, 0, 1)
}

; ---- steering: Kp / Kd / Sd against the profile, and time on the fish per fight ----
BfChartRod(g, f, key, w, h, s, t, C) {
	global LgHits, LgHoverId
	static info := {Kp: ["Proportional gain", "How hard the bar is pushed toward the fish, in", "proportion to how far away the fish is. Higher reacts", "faster but overshoots more easily."]
		, Kd: ["Derivative gain", "Damping. Pushes against the bar's own speed so it", "settles on the fish instead of bouncing past it.", "Higher is steadier but slower to respond."]
		, Sd: ["Stopping distance", "How far ahead of the fish the bar starts braking,", "scaled by how fast it is moving. Higher brakes", "earlier; lower runs in closer before slowing."]}
	IniRead, nm, %f%, %key%, Name, Unknown rod
	IniRead, en, %f%, %key%, Ench, %A_Space%
	IniRead, bp, %f%, %key%, BarPct, %A_Space%
	IniRead, fights, %f%, %key%, Fights, 0
	IniRead, sc, %f%, %key%, Score, 0
	IniRead, cOn, %f%, %key%, CandOn, 0
	IniRead, twp, %f%, %key%, TwP, 0
	IniRead, twh, %f%, %key%, TwPh, 0
	fights := BfTuneNum(fights, 0, 0, 1000000), sc := BfTuneNum(sc, 0, 0, 1)
	stp := {}
	for i, k in ["Kp", "Kd", "Sd"]
		{
		IniRead, v, %f%, %key%, d%k%, % (k = "Sd") ? 0.3 : 0.05
		stp[k] := BfTuneNum(v, (k = "Sd") ? 0.3 : 0.05, 0, 10)
		}
	if (cOn = 1)
		{
		pn := ["KP", "KD", "SD"]
		status := "TESTING " . pn[Mod(Round(BfTuneNum(twp, 0, 0, 1000000)), 3) + 1] . (twh = 1 ? " −" : " +"), sCol := C.amber
		}
	else if (stp.Kp <= 0.0101 and stp.Kd <= 0.0101 and stp.Sd <= 0.0501)
		status := "CONVERGED", sCol := C.green
	else if (fights < 3)
		status := "WARMING UP", sCol := C.sub
	else
		status := "LEARNING", sCol := C.acc
	; header
	pw := BfGPill(g, w - 16 * s, 16 * s, status, sCol, s, 24 * s, true)
	PnlText(g, nm, 16 * s, 9 * s, w - pw - 44 * s, 26 * s, 15 * s, C.txt, 1, 0)
	meta := (en != "" ? en . "    ·    " : "") . (bp != "" ? "Bar " . bp . "%    ·    " : "") . fights . (fights = 1 ? " fight" : " fights")
	PnlText(g, meta, 16 * s, 35 * s, w - pw - 44 * s, 18 * s, 10 * s, C.sub, 0, 0)
	py := 62 * s, ph := h - py - 12 * s, lx := 12 * s, lw := Round((w - 36 * s) * 0.48), rx := lx + lw + 12 * s, rw := w - rx - 12 * s
	BfGPanel(g, lx, py, lw, ph, s)
	BfGPanel(g, rx, py, rw, ph, s)
	tip := ""
	; ---- left: gains ----
	PnlText(g, "STEERING GAINS", lx + 14 * s, py + 10 * s, lw - 28 * s, 16 * s, 9 * s, C.sub, 1, 0)
	PnlText(g, "change from profile", lx + 14 * s, py + 10 * s, lw - 28 * s, 16 * s, 9 * s, C.mut, 0, 2)
	rh := (ph - 36 * s) / 3, ry := py + 36 * s
	for i, k in ["Kp", "Kd", "Sd"]
		{
		IniRead, v, %f%, %key%, %k%, 0
		IniRead, pv, %f%, %key%, Prof%k%, %v%
		v := BfTuneNum(v, 0, -100, 100), pv := BfTuneNum(pv, v, -100, 100)
		pct := (pv != 0) ? (v - pv) * 100 / pv : 0
		shown := BfChartTween("r" . i, pct, t)
		hov := (LgHoverId = "row" . i)
		x0 := lx + 14 * s, x1 := lx + lw - 14 * s
		if (hov)
			PnlFillRR(g, lx + 5 * s, ry - 6 * s, lw - 10 * s, rh - 2 * s, 8 * s, 0x0EFFFFFF)
		PnlFillRR(g, x0, ry, 30 * s, 20 * s, 6 * s, (C.acc & 0xFFFFFF) | (hov ? 0x60000000 : 0x2A000000))
		PnlText(g, k, x0, ry, 30 * s, 20 * s, 10.5 * s, hov ? C.txt : C.acc, 1, 1)
		nw := PnlText(g, info[k][1], x0 + 40 * s, ry, lw - 150 * s, 20 * s, 11 * s, C.txt, 0, 0, true)
		BfGInfo(g, x0 + 40 * s + nw + 9 * s, ry + 10 * s, 6 * s, hov ? C.acc : C.mut, s)
		dc := (Abs(pct) < 0.5) ? C.sub : ((pct > 0) ? C.acc : C.amber)
		dt := (Abs(pct) < 0.5) ? "±0%" : ((shown >= 0 ? "+" : "−") . Abs(Round(shown)) . "%")
		BfGPill(g, x1, ry, dt, dc, s, 20 * s)
		ty := ry + 29 * s, cx := (x0 + x1) / 2, half := (x1 - x0) / 2
		PnlFillRR(g, x0, ty, x1 - x0, 6 * s, 3 * s, 0x16FFFFFF)
		bw := Min(Abs(shown), 50) / 50 * half
		if (bw >= 1)
			PnlFillRR(g, (shown >= 0) ? cx : cx - bw, ty, bw, 6 * s, 3 * s, dc)
		PnlFillRR(g, cx - 1 * s, ty - 3 * s, 2 * s, 12 * s, 1 * s, C.sub)
		PnlText(g, "Profile  " . BfFmt2(pv), x0, ty + 10 * s, half, 16 * s, 9.5 * s, C.mut, 0, 0)
		PnlText(g, "Tuned  " . BfFmt2(v), cx, ty + 10 * s, half, 16 * s, 9.5 * s, C.txt, 1, 2)
		LgHits.Push({x: lx, y: ry - 6 * s, w: lw, h: rh - 2 * s, id: "row" . i})
		if (hov)
			tip := {x: x0, y: ry + 26 * s, lines: [[k . "   ·   " . info[k][1], 11, C.txt, 1], [info[k][2], 10, C.sub, 0], [info[k][3], 10, C.sub, 0], [info[k][4], 10, C.sub, 0], ["", 4, 0, 0]
				, ["Profile " . BfFmt2(pv) . "   →   tuned " . BfFmt2(v) . "     Twiddle step ±" . Round(stp[k], 3), 9.5, C.acc, 1]]}
		ry += rh
		}
	; ---- right: time on the fish ----
	PnlText(g, "TIME ON FISH", rx + 14 * s, py + 10 * s, rw - 28 * s, 16 * s, 9 * s, C.sub, 1, 0)
	PnlText(g, "last 40 fights", rx + 14 * s, py + 10 * s, rw - 28 * s, 16 * s, 9 * s, C.mut, 0, 2)
	IniRead, hist, %f%, %key%, Hist, %A_Space%
	pts := []
	for i, v in StrSplit(Trim(hist, ", "), ",")
		if v is number
			pts.Push(Max(0, Min(100, v + 0)))
	n := pts.MaxIndex() ? pts.MaxIndex() : 0
	mean := 0
	for i, v in pts
		mean += v
	mean := n ? mean / n : sc * 100
	kw := PnlText(g, Format("{:.1f}", BfChartTween("mean", mean, t)) . "%", rx + 14 * s, py + 28 * s, 140 * s, 32 * s, 21 * s, C.txt, 1, 0, true)
	if (n >= 6)
		{
		a := 0, b := 0
		Loop, 3
			a += pts[A_Index], b += pts[n - 3 + A_Index]
		tr := (b - a) / 3
		PnlText(g, (tr >= 0 ? "▲ " : "▼ ") . Format("{:.1f}", Abs(tr)), rx + 22 * s + kw, py + 36 * s, 80 * s, 18 * s, 10 * s, (tr >= 0) ? C.green : C.amber, 1, 0)
		}
	PnlText(g, "average share of the fight the fish stayed in the bar", rx + 14 * s, py + 60 * s, rw - 28 * s, 16 * s, 9 * s, C.mut, 0, 0)
	x0 := rx + 40 * s, x1 := rx + rw - 16 * s, top := py + 88 * s, bot := py + ph - 24 * s
	for i, lv in [50, 75, 100]
		{
		gy := bot - (lv - 40) / 60 * (bot - top)
		BfGLine(g, x0, gy, x1, gy, 0x1AFFFFFF, 1, 1)
		PnlText(g, lv . "%", rx + 4 * s, gy - 8 * s, x0 - rx - 10 * s, 16 * s, 9 * s, C.mut, 0, 2)
		}
	if (n >= 2)
		{
		VarSetCapacity(P, n * 8, 0)
		dx := (x1 - x0) / (n - 1)
		for i, v in pts
			{
			NumPut(x0 + (i - 1) * dx, P, (i - 1) * 8, "Float")
			NumPut(bot - (Max(40, v) - 40) / 60 * (bot - top), P, (i - 1) * 8 + 4, "Float")
			}
		; reveal left to right
		DllCall("gdiplus\GdipSetClipRect", "Ptr", g, "Float", x0 - 8 * s, "Float", top - 12 * s, "Float", (x1 - x0) * t + 16 * s, "Float", bot - top + 24 * s, "Int", 0)
		pth := 0
		DllCall("gdiplus\GdipCreatePath", "Int", 0, "Ptr*", pth)
		DllCall("gdiplus\GdipAddPathCurve2", "Ptr", pth, "Ptr", &P, "Int", n, "Float", 0.35)
		DllCall("gdiplus\GdipAddPathLine", "Ptr", pth, "Float", x1, "Float", NumGet(P, (n - 1) * 8 + 4, "Float"), "Float", x1, "Float", bot)
		DllCall("gdiplus\GdipAddPathLine", "Ptr", pth, "Float", x1, "Float", bot, "Float", x0, "Float", bot)
		DllCall("gdiplus\GdipClosePathFigure", "Ptr", pth)
		VarSetCapacity(q1, 8, 0), VarSetCapacity(q2, 8, 0)
		NumPut(x0, q1, 0, "Float"), NumPut(top - 1, q1, 4, "Float"), NumPut(x0, q2, 0, "Float"), NumPut(bot + 1, q2, 4, "Float")
		br := 0
		DllCall("gdiplus\GdipCreateLineBrush", "Ptr", &q1, "Ptr", &q2, "UInt", (C.acc & 0xFFFFFF) | 0x55000000, "UInt", C.acc & 0xFFFFFF, "Int", 0, "Ptr*", br)
		DllCall("gdiplus\GdipFillPath", "Ptr", g, "Ptr", br, "Ptr", pth)
		DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
		DllCall("gdiplus\GdipDeletePath", "Ptr", pth)
		pen := 0
		DllCall("gdiplus\GdipCreatePen1", "UInt", C.acc, "Float", 2.2 * s, "Int", 2, "Ptr*", pen)
		DllCall("gdiplus\GdipSetPenLineJoin", "Ptr", pen, "Int", 2)
		DllCall("gdiplus\GdipDrawCurve2", "Ptr", g, "Ptr", pen, "Ptr", &P, "Int", n, "Float", 0.35)
		DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
		DllCall("gdiplus\GdipResetClip", "Ptr", g)
		hp := 0
		for i, v in pts
			{
			LgHits.Push({x: x0 + (i - 1.5) * dx, y: top - 10 * s, w: dx, h: bot - top + 20 * s, id: "pt" . i})
			if (LgHoverId = "pt" . i)
				hp := i
			}
		if (t >= 1)
			{
			lxp := NumGet(P, (n - 1) * 8, "Float"), lyp := NumGet(P, (n - 1) * 8 + 4, "Float")
			BfGDot(g, lxp, lyp, 7 * s, (C.acc & 0xFFFFFF) | 0x3A000000)
			BfGDot(g, lxp, lyp, 3.5 * s, C.acc)
			if (hp)
				{
				hx := NumGet(P, (hp - 1) * 8, "Float"), hy := NumGet(P, (hp - 1) * 8 + 4, "Float")
				BfGLine(g, hx, top - 4 * s, hx, bot, (C.txt & 0xFFFFFF) | 0x40000000, 1, 1)
				BfGDot(g, hx, hy, 6 * s, C.tipBg | 0xFF000000)
				BfGRing(g, hx, hy, 5 * s, C.acc, 2 * s)
				tip := {x: hx - 60 * s, y: hy + 14 * s, lines: [["Fight " . hp . " of " . n, 10.5, C.txt, 1], [Round(pts[hp]) . "% of the time on the fish", 10, C.sub, 0]]}
				}
			}
		PnlText(g, "oldest", x0, bot + 4 * s, 80 * s, 16 * s, 8.5 * s, C.mut, 0, 0)
		PnlText(g, "latest", x1 - 80 * s, bot + 4 * s, 80 * s, 16 * s, 8.5 * s, C.mut, 0, 2)
		}
	else
		PnlText(g, "The curve starts after 2 fights.", x0, top, x1 - x0, bot - top, 10.5 * s, C.sub, 0, 1)
	if (IsObject(tip))
		BfGTip(g, tip.x, tip.y, tip.lines, s, w, h, C)
}

; ---- Perfect cast: learned release correction, and where the fill stopped ----
BfChartCast(g, f, key, w, h, s, t, C) {
	global LgHits, LgHoverId
	IniRead, adj, %f%, %key%, Adj, 0
	IniRead, casts, %f%, %key%, Casts, 0
	IniRead, nm, %f%, %key%, Name, %A_Space%
	IniRead, hist, %f%, %key%, Hist, %A_Space%
	adj := BfTuneNum(adj, 0, -15, 15), casts := BfTuneNum(casts, 0, 0, 1000000)
	nm := RegExReplace(nm, " - Perfect cast$")
	pts := []
	for i, v in StrSplit(Trim(hist, ", "), ",")
		if v is number
			pts.Push(v + 0)
	n := pts.MaxIndex() ? pts.MaxIndex() : 0
	inB := 0, last := 0
	for i, v in pts
		if (v >= 95.5 and v <= 100.5)
			inB += 1, last += (i > n - 5) ? 1 : 0
	; the game's grades, when they were read
	IniRead, gh, %f%, %key%, Grades, %A_Space%
	gs := (gh != "") ? StrSplit(gh, ",") : []
	gP := 0, gL5 := 0, gNm := {P: "Perfect", A: "Amazing", G: "Good or Great", M: "Meh", B: "Bad"}, gCnt := {}
	for i, gc in gs
		{
		gP += (gc = "P") ? 1 : 0
		gL5 += (gc = "P" and i > gs.MaxIndex() - 5) ? 1 : 0
		gCnt[gc] := gCnt.HasKey(gc) ? gCnt[gc] + 1 : 1
		}
	if (casts = 0 and !gs.MaxIndex())
		status := "NO DATA", sCol := C.sub
	else if ((gs.MaxIndex() >= 5 and gL5 >= 4) or (!gs.MaxIndex() and n >= 5 and last >= 4))
		status := "ON TARGET", sCol := C.green
	else
		status := "LEARNING", sCol := C.acc
	pw := BfGPill(g, w - 16 * s, 16 * s, status, sCol, s, 24 * s, true)
	PnlText(g, "Perfect cast", 16 * s, 9 * s, w - pw - 44 * s, 26 * s, 15 * s, C.txt, 1, 0)
	PnlText(g, (nm != "" ? nm : "Any rod") . "    ·    " . casts . (casts = 1 ? " cast" : " casts") . " learned from", 16 * s, 35 * s, w - pw - 44 * s, 18 * s, 10 * s, C.sub, 0, 0)
	py := 62 * s, ph := h - py - 12 * s, lx := 12 * s, lw := Round((w - 36 * s) * 0.48), rx := lx + lw + 12 * s, rw := w - rx - 12 * s
	BfGPanel(g, lx, py, lw, ph, s)
	BfGPanel(g, rx, py, rw, ph, s)
	tip := ""
	; ---- left: the correction ----
	hov := (LgHoverId = "corr")
	if (hov)
		PnlFillRR(g, lx + 5 * s, py + 5 * s, lw - 10 * s, ph - 10 * s, 8 * s, 0x0AFFFFFF)
	tw := PnlText(g, "RELEASE CORRECTION", lx + 14 * s, py + 10 * s, lw - 28 * s, 16 * s, 9 * s, C.sub, 1, 0, true)
	BfGInfo(g, lx + 14 * s + tw + 9 * s, py + 18 * s, 6 * s, hov ? C.acc : C.mut, s)
	LgHits.Push({x: lx, y: py, w: lw, h: ph, id: "corr"})
	shown := BfChartTween("c", adj, t)
	vc := (Abs(adj) < 0.1) ? C.txt : ((adj > 0) ? C.amber : C.acc)
	vw := PnlText(g, (shown > 0.05 ? "+" : "") . Format("{:.1f}", shown), lx + 14 * s, py + 34 * s, 140 * s, 40 * s, 26 * s, vc, 1, 0, true)
	PnlText(g, "points", lx + 20 * s + vw, py + 48 * s, 80 * s, 18 * s, 10 * s, C.sub, 0, 0)
	PnlText(g, (Abs(adj) < 0.1) ? "No correction needed for this rod" : ((adj > 0) ? "Lets go earlier than the bar predicts" : "Lets go later than the bar predicts"), lx + 14 * s, py + 78 * s, lw - 28 * s, 18 * s, 10 * s, C.sub, 0, 0)
	x0 := lx + 22 * s, x1 := lx + lw - 22 * s, cx := (x0 + x1) / 2, gy := py + 128 * s
	PnlFillRR(g, x0, gy, x1 - x0, 8 * s, 4 * s, 0x16FFFFFF)
	for i, tv in [-15, -10, -5, 0, 5, 10, 15]
		{
		tx := cx + tv / 15 * (x1 - x0) / 2
		BfGLine(g, tx, gy + 12 * s, tx, gy + 16 * s, 0x40FFFFFF, 1)
		PnlText(g, (tv > 0 ? "+" : "") . tv, tx - 16 * s, gy + 17 * s, 32 * s, 14 * s, 8.5 * s, C.mut, 0, 1)
		}
	mx := cx + Max(-15, Min(15, shown)) / 15 * (x1 - x0) / 2
	if (Abs(mx - cx) >= 1)
		PnlFillRR(g, Min(cx, mx), gy, Abs(mx - cx), 8 * s, 4 * s, (vc & 0xFFFFFF) | 0xB0000000)
	BfGDot(g, mx, gy + 4 * s, 10 * s, (vc & 0xFFFFFF) | 0x30000000)
	BfGDot(g, mx, gy + 4 * s, 6 * s, vc)
	PnlText(g, "◀ later", x0, gy + 34 * s, 100 * s, 16 * s, 9 * s, C.acc, 1, 0)
	PnlText(g, "earlier ▶", x1 - 100 * s, gy + 34 * s, 100 * s, 16 * s, 9 * s, C.amber, 1, 2)
	if (hov)
		tip := {x: lx + 14 * s, y: py + 32 * s, lines: [["Release correction", 11, C.txt, 1]
			, ["Learned per rod from where the fill stands right after", 10, C.sub, 0]
			, ["the release: above 100% it let go late, below 95.5% early.", 10, C.sub, 0]
			, ["Half of each miss is corrected, at most ±15 points.", 10, C.sub, 0], ["", 4, 0, 0]
			, ["Release timing on the Cast tab still adds on top.", 9.5, C.acc, 1]]}
	; ---- right: stop points ----
	PnlText(g, "WHERE THE FILL STOPPED", rx + 14 * s, py + 10 * s, rw - 28 * s, 16 * s, 9 * s, C.sub, 1, 0)
	PnlText(g, "last 40 casts", rx + 14 * s, py + 10 * s, rw - 28 * s, 16 * s, 9 * s, C.mut, 0, 2)
	if (gs.MaxIndex())
		{
		kw := PnlText(g, Round(gP * 100 / gs.MaxIndex()) . "%", rx + 14 * s, py + 28 * s, 140 * s, 32 * s, 21 * s, C.txt, 1, 0, true)
		PnlText(g, "Perfect, last " . gs.MaxIndex() . " graded", rx + 22 * s + kw, py + 38 * s, 180 * s, 18 * s, 10 * s, C.sub, 0, 0)
		gl := ""
		for i, c in ["P", "A", "G", "M", "B"]
			if (gCnt.HasKey(c))
				gl .= (gl = "" ? "" : "   ·   ") . gNm[c] . " " . gCnt[c]
		PnlText(g, gl, rx + 14 * s, py + 60 * s, rw - 28 * s, 16 * s, 9 * s, C.mut, 0, 0)
		}
	else
		{
		kw := PnlText(g, inB . " / " . n, rx + 14 * s, py + 28 * s, 140 * s, 32 * s, 21 * s, C.txt, 1, 0, true)
		PnlText(g, "on target", rx + 22 * s + kw, py + 38 * s, 100 * s, 18 * s, 10 * s, C.sub, 0, 0)
		PnlText(g, "fill level the moment the cast went out", rx + 14 * s, py + 60 * s, rw - 28 * s, 16 * s, 9 * s, C.mut, 0, 0)
		}
	x0 := rx + 40 * s, x1 := rx + rw - 16 * s, top := py + 88 * s, bot := py + ph - 24 * s
	y100 := bot - (100.5 - 80) / 30 * (bot - top), y95 := bot - (95.5 - 80) / 30 * (bot - top)
	PnlFillRR(g, x0, y100, x1 - x0, y95 - y100, 3 * s, (C.green & 0xFFFFFF) | 0x1E000000)
	BfGLine(g, x0, y100, x1, y100, (C.green & 0xFFFFFF) | 0x50000000, 1, 1)
	BfGLine(g, x0, y95, x1, y95, (C.green & 0xFFFFFF) | 0x50000000, 1, 1)
	for i, lv in [80, 90, 110]
		{
		gy := bot - (lv - 80) / 30 * (bot - top)
		BfGLine(g, x0, gy, x1, gy, 0x1AFFFFFF, 1, 1)
		PnlText(g, lv . "%", rx + 4 * s, gy - 8 * s, x0 - rx - 10 * s, 16 * s, 9 * s, C.mut, 0, 2)
		}
	PnlText(g, "target", rx + 4 * s, (y100 + y95) / 2 - 8 * s, x0 - rx - 10 * s, 16 * s, 8.5 * s, C.green, 1, 2)
	hp := 0
	if (n)
		{
		dx := (x1 - x0) / n
		show := Ceil(n * t)
		for i, v in pts
			{
			xx := x0 + (i - 0.5) * dx, yy := bot - (Max(80, Min(110, v)) - 80) / 30 * (bot - top)
			LgHits.Push({x: xx - dx / 2, y: top - 10 * s, w: dx, h: bot - top + 20 * s, id: "cp" . i})
			if (i > show)
				continue
			ok := (v >= 95.5 and v <= 100.5)
			col := ok ? C.green : C.amber
			if (LgHoverId = "cp" . i)
				{
				hp := i
				BfGLine(g, xx, top - 4 * s, xx, bot, (C.txt & 0xFFFFFF) | 0x40000000, 1, 1)
				BfGDot(g, xx, yy, 8 * s, (col & 0xFFFFFF) | 0x40000000)
				}
			BfGDot(g, xx, yy, 4 * s, col)
			if (hp = i)
				tip := {x: xx - 60 * s, y: yy + 14 * s, lines: [["Cast " . i . " of " . n, 10.5, C.txt, 1]
					, ["Stopped at " . Format("{:.1f}", v) . "%  ·  " . (ok ? "on target" : (v > 100.5 ? "let go late" : "let go early")), 10, ok ? C.green : C.amber, 0]]}
			}
		}
	else
		PnlText(g, "Dots appear after a few Perfect casts.", x0, top, x1 - x0, bot - top, 10.5 * s, C.sub, 0, 1)
	if (IsObject(tip))
		BfGTip(g, tip.x, tip.y, tip.lines, s, w, h, C)
}

LogsTuneRefresh:
BfTuneMigrate()
LgEntries := BfTuneEntries()
LogsTuneKeys := []
LgList := "|"
LgSel := 0
for LgI, LgE in LgEntries
	{
	LogsTuneKeys.Push(LgE.key)
	LgList .= LgE.label . "|"
	if (LgE.key = LogsTuneKey)
		LgSel := LgI
	}
if (!LgEntries.MaxIndex())
	LgList .= "Nothing tuned yet|"
GuiControl, 1:, LogsTuneRod, %LgList%
if (!LgSel)
	LgSel := 1
GuiControl, 1:Choose, LogsTuneRod, %LgSel%
LogsTuneKey := LogsTuneKeys.MaxIndex() ? LogsTuneKeys[LgSel] : ""
gosub, LogsTuneDraw
return

LogsTunePick:
GuiControlGet, LgPick, 1:, LogsTuneRod
SendMessage, 0x147, 0, 0, , ahk_id %hLogsTuneRod%   ; CB_GETCURSEL
LgI := ErrorLevel + 1
LogsTuneKey := (LgI >= 1 and LgI <= LogsTuneKeys.MaxIndex()) ? LogsTuneKeys[LgI] : ""
gosub, LogsTuneDraw
return

; the chart grows in over about a quarter of a second (ease-out), then stays still
LogsTuneDraw:
LgFromV := IsObject(LgLastV) ? LgLastV.Clone() : {}
LgHoverId := ""
LgAnimT0 := A_TickCount
LgAnimP := BfAnimOk() ? 0 : 1
SetTimer, LogsTuneHoverTick, 40
gosub, LogsTuneFrame
if (LgAnimP < 1)
	SetTimer, LogsTuneAnim, 15
return

LogsTuneAnim:
LgAnimP := (A_TickCount - LgAnimT0) / 320
if (LgAnimP >= 1 or !hLogsTunePic or !DllCall("IsWindowVisible", "Ptr", hLogsTunePic))
	{
	LgAnimP := 1
	SetTimer, LogsTuneAnim, Off
	}
gosub, LogsTuneFrame
return

LogsTuneFrame:
if (!hLogsTunePic)
	return
VarSetCapacity(LgRc, 16, 0)
DllCall("GetClientRect", "Ptr", hLogsTunePic, "Ptr", &LgRc)
LgW := NumGet(LgRc, 8, "Int"), LgH := NumGet(LgRc, 12, "Int")
if (LgW < 50 or LgH < 50)
	return
LgE := 1 - (1 - Min(1, LgAnimP)) ** 3
LgHbm := BfTuneChart(LogsTuneKey, LgW, LgH, LgW / 556, LgE)
if (!LgHbm)
	return
SendMessage, 0x172, 0, %LgHbm%, , ahk_id %hLogsTunePic%   ; STM_SETIMAGE
LgOld := ErrorLevel
if (LgOld and LgOld != "FAIL" and LgOld != LgHbm)
	DllCall("DeleteObject", "Ptr", LgOld)
; if the control kept a copy instead of ours, ours is not needed any more
SendMessage, 0x173, 0, 0, , ahk_id %hLogsTunePic%   ; STM_GETIMAGE
if (ErrorLevel != LgHbm)
	DllCall("DeleteObject", "Ptr", LgHbm)
DllCall("UpdateWindow", "Ptr", hLogsTunePic)   ; paint now, not whenever the queue gets to it
return

; hover: which part of the page is under the mouse; redrawn only when that changes
LogsTuneHoverTick:
if (!hLogsTunePic or !DllCall("IsWindowVisible", "Ptr", hLogsTunePic) or MacroRunning)
	{
	SetTimer, LogsTuneHoverTick, Off
	LgHoverId := ""
	return
	}
if (LgAnimP < 1)
	return
VarSetCapacity(LgPt, 8, 0)
DllCall("GetCursorPos", "Ptr", &LgPt)
LgUnder := DllCall("WindowFromPoint", "Int64", NumGet(LgPt, 0, "Int64"), "Ptr")
DllCall("ScreenToClient", "Ptr", hLogsTunePic, "Ptr", &LgPt)
LgMx := NumGet(LgPt, 0, "Int"), LgMy := NumGet(LgPt, 4, "Int")
LgNewId := ""
if ((LgUnder = hLogsTunePic or LgUnder = GuiHwnd) and IsObject(LgHits))
	for LgI, LgHt in LgHits
		if (LgMx >= LgHt.x and LgMx < LgHt.x + LgHt.w and LgMy >= LgHt.y and LgMy < LgHt.y + LgHt.h)
			LgNewId := LgHt.id
if (LgNewId != LgHoverId)
	{
	LgHoverId := LgNewId
	gosub, LogsTuneFrame
	}
return

LogsTuneCopy:
LgTf := DataDir . "\Tuning.ini"
if (LogsTuneKey = "")
	return
Clipboard := BfTuneCode(LogsTuneKey)
BfToast("Tuning code copied - paste it to a friend or send it to 816 for the shared presets", "ok", 5000)
return

LogsTunePaste:
LgTf := DataDir . "\Tuning.ini"
if (LogsTuneKey = "")
	{
	MsgBox, 0x40030, BlueFisch, Fish with the rod once first, then paste its code here.
	return
	}
InputBox, LgCode, BlueFisch, Paste a tuning code (it starts with BFT1|). It replaces what this rod has learned.,, 460, 150
if (ErrorLevel)
	return
LgP := StrSplit(Trim(LgCode), "|")
if (LgP.MaxIndex() < 5 or LgP[1] != "BFT1")
	{
	MsgBox, 0x40030, BlueFisch, That is not a BlueFisch tuning code.
	return
	}
LgOk := true
Loop, 3
	{
	LgV := LgP[A_Index + 2]
	if LgV is not number
		LgOk := false
	}
if (!LgOk)
	{
	MsgBox, 0x40030, BlueFisch, That tuning code is damaged.
	return
	}
IniWrite, % LgP[3], %LgTf%, %LogsTuneKey%, Kp
IniWrite, % LgP[4], %LgTf%, %LogsTuneKey%, Kd
IniWrite, % LgP[5], %LgTf%, %LogsTuneKey%, Sd
IniWrite, 0, %LgTf%, %LogsTuneKey%, CandOn
BfLog("Tuning code applied to " . LogsTuneKey . " (from " . LgP[2] . ")")
BfToast("Tuning code applied", "ok", 3000)
gosub, LogsTuneDraw
return

LogsTuneForget:
LgTf := DataDir . "\Tuning.ini"
if (LogsTuneKey = "")
	return
MsgBox, 0x40024, BlueFisch, Forget what BlueFisch has learned for this rod? It starts again from your profile's values.
IfMsgBox, No
	return
IniDelete, %LgTf%, %LogsTuneKey%
LogsTuneKey := ""
gosub, LogsTuneRefresh
return

;====================================================================================================;
;
;   SCREEN TEXT (OCR) AND PER-ROD SELF-TUNING
;
;   OCR      Windows' built-in, on-device text recognition (Windows.Media.Ocr). Nothing is
;            installed and nothing leaves the PC. After each catch the middle of the Roblox
;            window is read once to find the fish's rarity, name and mutation.
;   Tuning   Each rod (its name read from the hotbar, or its bar width when that fails) keeps
;            its own Kp / Kd / Stopping Distance in Documents\BlueFisch\Tuning.ini. Each fight
;            is scored by how much of the time the fish stayed inside the bar; Twiddle tries one
;            small change at a time and keeps it only when it scores better over three fights.
;
;====================================================================================================;

BfWinRtFactory(cls, iid) {
	DllCall("combase\WindowsCreateString", "WStr", cls, "UInt", StrLen(cls), "Ptr*", hs)
	VarSetCapacity(g, 16, 0)
	DllCall("ole32\CLSIDFromString", "WStr", iid, "Ptr", &g)
	fac := 0
	hr := DllCall("combase\RoGetActivationFactory", "Ptr", hs, "Ptr", &g, "Ptr*", fac)
	DllCall("combase\WindowsDeleteString", "Ptr", hs)
	return (hr = 0) ? fac : 0
}

; waits for a WinRT IAsyncOperation and returns its result (0 on failure or after 3 s)
BfAwait(op) {
	if (!op)
		return 0
	info := ComObjQuery(op, "{00000036-0000-0000-C000-000000000046}")
	if (!info)
		{
		ObjRelease(op)
		return 0
		}
	t0 := A_TickCount
	Loop
		{
		st := 0
		DllCall(NumGet(NumGet(info + 0) + 7 * A_PtrSize), "Ptr", info, "UInt*", st)
		if (st != 0 or A_TickCount - t0 > 3000)
			break
		Sleep, 10
		}
	res := 0
	if (st = 0)
		DllCall(NumGet(NumGet(info + 0) + 9 * A_PtrSize), "Ptr", info)   ; Cancel
	if (st = 1)
		DllCall(NumGet(NumGet(op + 0) + 8 * A_PtrSize), "Ptr", op, "Ptr*", res)
	DllCall(NumGet(NumGet(info + 0) + 10 * A_PtrSize), "Ptr", info)
	ObjRelease(info)
	ObjRelease(op)
	return res
}

BfHStr(h) {
	if (!h)
		return ""
	p := DllCall("combase\WindowsGetStringRawBuffer", "Ptr", h, "UInt*", n, "Ptr")
	s := StrGet(p, n, "UTF-16")
	DllCall("combase\WindowsDeleteString", "Ptr", h)
	return s
}

; Reads the text in a rectangle of the Roblox window (client coordinates). One line per row.
;   words: [{t, ln, x, y, w, h}] in rectangle pixels.  px: the captured pixels (BGRA, w*4 per row).
;   mode 0: colour, twice the size.  mode 1: inverted high-contrast grey, three times the size
;   (dark text on light - the usual fix for light game text on bright, blooming backgrounds).
BfOcr(x, y, w, h, ByRef words := "", ByRef px := "", mode := 0) {
	static engine := 0, ready := false, clsidPng, iidRas
	global RobloxHwnd, SettingsFile
	words := []
	if (!ready)
		{
		ready := true
		if (!HudGdipStart())
			return ""
		VarSetCapacity(clsidPng, 16, 0)
		DllCall("ole32\CLSIDFromString", "WStr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "Ptr", &clsidPng)
		VarSetCapacity(iidRas, 16, 0)
		DllCall("ole32\CLSIDFromString", "WStr", "{905A0FE1-BC53-11DF-8C49-001E4FC686DA}", "Ptr", &iidRas)
		stat := BfWinRtFactory("Windows.Media.Ocr.OcrEngine", "{5BFFA85A-3384-3540-9940-699120D428A8}")
		if (stat)
			{
			eng := 0
			DllCall(NumGet(NumGet(stat + 0) + 10 * A_PtrSize), "Ptr", stat, "Ptr*", eng)   ; TryCreateFromUserProfileLanguages
			ObjRelease(stat)
			engine := eng
			}
		BfLog(engine ? "OCR ready (Windows text recognition)" : "OCR unavailable - no Windows OCR language installed")
		}
	if (!engine or !RobloxHwnd or w < 20 or h < 20)
		return ""
	; grab the rectangle into a top-down 32-bit DIB so its pixels can be read too
	RobloxClientRect(RobloxHwnd, ox, oy)
	VarSetCapacity(bi, 40, 0)
	NumPut(40, bi, 0, "UInt"), NumPut(w, bi, 4, "Int"), NumPut(-h, bi, 8, "Int"), NumPut(1, bi, 12, "UShort"), NumPut(32, bi, 14, "UShort")
	hdcS := DllCall("GetDC", "Ptr", 0, "Ptr")
	hdcM := DllCall("CreateCompatibleDC", "Ptr", hdcS, "Ptr")
	bits := 0
	hbm := DllCall("CreateDIBSection", "Ptr", hdcM, "Ptr", &bi, "UInt", 0, "Ptr*", bits, "Ptr", 0, "UInt", 0, "Ptr")
	old := DllCall("SelectObject", "Ptr", hdcM, "Ptr", hbm, "Ptr")
	DllCall("BitBlt", "Ptr", hdcM, "Int", 0, "Int", 0, "Int", w, "Int", h, "Ptr", hdcS, "Int", ox + x, "Int", oy + y, "UInt", 0x00CC0020)
	DllCall("SelectObject", "Ptr", hdcM, "Ptr", old)
	DllCall("DeleteDC", "Ptr", hdcM)
	DllCall("ReleaseDC", "Ptr", 0, "Ptr", hdcS)
	if (!hbm or !bits)
		return ""
	VarSetCapacity(px, w * h * 4, 0)
	DllCall("RtlMoveMemory", "Ptr", &px, "Ptr", bits, "UPtr", w * h * 4)
	; mode 3: only the cream-yellow of the cast grade survives, as black on white; nothing to read
	;   (the usual case between casts) costs no text recognition at all
	if (mode = 3 and BfCreamMask(&px, w * h) < 30)
		{
		DllCall("DeleteObject", "Ptr", hbm)
		return ""
		}
	pSrc := 0
	DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", w, "Int", h, "Int", w * 4, "Int", 0x22009, "Ptr", &px, "Ptr*", pSrc)   ; 32bpp RGB
	DllCall("DeleteObject", "Ptr", hbm)
	if (!pSrc)
		return ""
	; upscaling reads small text (low resolutions, small windows) far better
	up := (mode = 2) ? 4 : (mode ? 3 : 2)
	pBmp := 0
	DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", w * up, "Int", h * up, "Int", 0, "Int", 0x22009, "Ptr", 0, "Ptr*", pBmp)
	if (pBmp)
		{
		g := 0, attr := 0
		DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", pBmp, "Ptr*", g)
		DllCall("gdiplus\GdipSetInterpolationMode", "Ptr", g, "Int", 7)
		DllCall("gdiplus\GdipSetPixelOffsetMode", "Ptr", g, "Int", 4)
		if (mode = 1)
			{
			; colour matrix: grey = 1.6 * (1 - brightness) - 0.3, the same value in R, G and B
			VarSetCapacity(cm, 100, 0)
			for i, wt in [0.299, 0.587, 0.114]
				Loop, 3
					NumPut(-1.6 * wt, cm, ((i - 1) * 5 + A_Index - 1) * 4, "Float")
			NumPut(1.0, cm, (3 * 5 + 3) * 4, "Float")
			Loop, 3
				NumPut(1.3, cm, (4 * 5 + A_Index - 1) * 4, "Float")
			NumPut(1.0, cm, (4 * 5 + 4) * 4, "Float")
			DllCall("gdiplus\GdipCreateImageAttributes", "Ptr*", attr)
			DllCall("gdiplus\GdipSetImageAttributesColorMatrix", "Ptr", attr, "Int", 1, "Int", 1, "Ptr", &cm, "Ptr", 0, "Int", 0)
			}
		DllCall("gdiplus\GdipDrawImageRectRectI", "Ptr", g, "Ptr", pSrc, "Int", 0, "Int", 0, "Int", w * up, "Int", h * up
			, "Int", 0, "Int", 0, "Int", w, "Int", h, "Int", 2, "Ptr", attr, "Ptr", 0, "Ptr", 0)
		if (attr)
			DllCall("gdiplus\GdipDisposeImageAttributes", "Ptr", attr)
		DllCall("gdiplus\GdipDeleteGraphics", "Ptr", g)
		DllCall("gdiplus\GdipDisposeImage", "Ptr", pSrc)
		}
	else
		pBmp := pSrc, up := 1
	scale := up
	pStream := 0
	DllCall("ole32\CreateStreamOnHGlobal", "Ptr", 0, "Int", 1, "Ptr*", pStream)
	DllCall("gdiplus\GdipSaveImageToStream", "Ptr", pBmp, "Ptr", pStream, "Ptr", &clsidPng, "Ptr", 0)
	DllCall("gdiplus\GdipDisposeImage", "Ptr", pBmp)
	DllCall(NumGet(NumGet(pStream + 0) + 5 * A_PtrSize), "Ptr", pStream, "Int64", 0, "UInt", 0, "Ptr", 0)   ; IStream::Seek to start
	pRas := 0
	DllCall("shcore\CreateRandomAccessStreamOverStream", "Ptr", pStream, "UInt", 0, "Ptr", &iidRas, "Ptr*", pRas)
	ObjRelease(pStream)
	if (!pRas)
		return ""
	text := ""
	decStat := BfWinRtFactory("Windows.Graphics.Imaging.BitmapDecoder", "{438CCB26-BCEF-4E95-BAD6-23A822E58D01}")
	if (decStat)
		{
		op := 0
		DllCall(NumGet(NumGet(decStat + 0) + 14 * A_PtrSize), "Ptr", decStat, "Ptr", pRas, "Ptr*", op)   ; CreateAsync
		ObjRelease(decStat)
		dec := BfAwait(op)
		if (dec)
			{
			frame := ComObjQuery(dec, "{FE287C9A-420C-4963-87AD-691436E08383}")   ; IBitmapFrameWithSoftwareBitmap
			if (frame)
				{
				op := 0
				DllCall(NumGet(NumGet(frame + 0) + 6 * A_PtrSize), "Ptr", frame, "Ptr*", op)   ; GetSoftwareBitmapAsync
				sb := BfAwait(op)
				if (sb)
					{
					op := 0
					DllCall(NumGet(NumGet(engine + 0) + 6 * A_PtrSize), "Ptr", engine, "Ptr", sb, "Ptr*", op)   ; RecognizeAsync
					res := BfAwait(op)
					if (res)
						{
						lines := 0
						DllCall(NumGet(NumGet(res + 0) + 6 * A_PtrSize), "Ptr", res, "Ptr*", lines)   ; get_Lines
						if (lines)
							{
							n := 0
							DllCall(NumGet(NumGet(lines + 0) + 7 * A_PtrSize), "Ptr", lines, "UInt*", n)   ; get_Size
							Loop, %n%
								{
								lnIdx := A_Index
								ln := 0
								DllCall(NumGet(NumGet(lines + 0) + 6 * A_PtrSize), "Ptr", lines, "UInt", A_Index - 1, "Ptr*", ln)   ; GetAt
								if (!ln)
									continue
								hs := 0
								DllCall(NumGet(NumGet(ln + 0) + 7 * A_PtrSize), "Ptr", ln, "Ptr*", hs)   ; get_Text
								text .= BfHStr(hs) . "`n"
								wv := 0
								DllCall(NumGet(NumGet(ln + 0) + 6 * A_PtrSize), "Ptr", ln, "Ptr*", wv)   ; get_Words
								if (wv)
									{
									nw := 0
									DllCall(NumGet(NumGet(wv + 0) + 7 * A_PtrSize), "Ptr", wv, "UInt*", nw)
									Loop, %nw%
										{
										wd := 0
										DllCall(NumGet(NumGet(wv + 0) + 6 * A_PtrSize), "Ptr", wv, "UInt", A_Index - 1, "Ptr*", wd)
										if (!wd)
											continue
										VarSetCapacity(rc, 16, 0)
										DllCall(NumGet(NumGet(wd + 0) + 6 * A_PtrSize), "Ptr", wd, "Ptr", &rc)   ; get_BoundingRect
										hs := 0
										DllCall(NumGet(NumGet(wd + 0) + 7 * A_PtrSize), "Ptr", wd, "Ptr*", hs)   ; get_Text
										words.Push({t: BfHStr(hs), ln: lnIdx
											, x: Round(NumGet(rc, 0, "Float") / scale), y: Round(NumGet(rc, 4, "Float") / scale)
											, w: Round(NumGet(rc, 8, "Float") / scale), h: Round(NumGet(rc, 12, "Float") / scale)})
										ObjRelease(wd)
										}
									ObjRelease(wv)
									}
								ObjRelease(ln)
								}
							ObjRelease(lines)
							}
						ObjRelease(res)
						}
					ObjRelease(sb)
					}
				ObjRelease(frame)
				}
			ObjRelease(dec)
			}
		}
	ObjRelease(pRas)
	return text
}

; Fisch's pop-up:  "You just caught a Heavenly Flying Pufferfish at 1.7kg! (1/13)"
;   The fish name is drawn in its rarity colour and a mutation in its own colour, so the words
;   between "a" and "at" are split by colour: the last word's colour is the name's.
;   Returns false when no catch line is found. col = the name's colour (0xRRGGBB) or -1.
BfParseCatch(text, words, ByRef px, pw, ph, ByRef name, ByRef mutation, ByRef weight, ByRef col, ByRef rarity := "", ByRef mutCol := "", ByRef quality := "", ByRef raw := "", ByRef rawMut := "") {
	name := "", mutation := "", weight := "", col := -1, rarity := "", mutCol := -1, raw := "", rawMut := ""
	; Windows OCR often splits the sentence into several "lines" where the coloured name sits on
	;   a busy background, so the sentence is rebuilt from word positions: every word at the
	;   height of "caught" (or of "at 1.7kg"), left to right.
	; several pop-ups can be up at once ("Extra! Your Idol ... caught", "Duplicate! You just
	;   caught ..."): your own plain catch line wins
	ref := 0, refBad := 9
	for i, wd in words
		if (RegExMatch(Trim(wd.t, ".,!:"), "i)^ca[a-z]?[gq]h?[tf]$"))
			{
			rowT := ""
			for j, w2 in words
				if (Abs(w2.y + w2.h / 2 - (wd.y + wd.h / 2)) <= Max(wd.h, w2.h) * 0.6 and w2.x < wd.x)
					rowT .= w2.t . " "
			bad := RegExMatch(rowT, "i)\b(your|idol|extra|companion)\b") ? 2 : (RegExMatch(rowT, "i)duplicate") ? 1 : 0)
			if (bad < refBad)
				ref := i, refBad := bad
			}
	if (!ref)
		for i, wd in words
			if (RegExMatch(wd.t, "i)^at\W*\d|\d[\d.,]*k?g\b"))
				{
				ref := i
				break
				}
	if (!ref)
		return false
	cy := words[ref].y + words[ref].h / 2, rh := Max(words[ref].h, 6)
	order := ""
	for i, wd in words
		if (Abs(wd.y + wd.h / 2 - cy) <= Max(rh, wd.h) * 0.6)
			order .= Format("{:06}", wd.x) . "`t" . i . "`n"
	Sort, order
	row := []
	Loop, Parse, order, `n
		if (A_LoopField != "")
			row.Push(words[SubStr(A_LoopField, InStr(A_LoopField, "`t") + 1) + 0])
	; the name starts after "caught a" / "caught an" (or the first "a" / "an") ...
	s := 0
	for i, wd in row
		if (RegExMatch(Trim(wd.t, ".,!:"), "i)^ca[a-z]?[gq]h?[tf]$"))
			{
			s := i + 1
			break
			}
	if (s and s <= row.MaxIndex() and RegExMatch(row[s].t, "i)^an?$"))
		s++
	if (!s)
		for i, wd in row
			if (RegExMatch(wd.t, "i)^an?$"))
				{
				s := i + 1
				break
				}
	if (!s)
		return false
	parts := []
	lineText := ""
	for i, wd in row
		lineText .= wd.t . " "
	i := s
	while (i <= row.MaxIndex())
		{
		t := row[i].t
		; ... and ends at "at" - also when OCR glued it to the weight ("at,4.6kg!") - or a number
		if (RegExMatch(t, "i)^at(\W|\d|$)") or RegExMatch(t, "\d"))
			break
		t := Trim(t, "!.,:;""'")
		if (t != "")
			parts.Push(row[i])
		i++
		}
	if (RegExMatch(lineText, "i)\bat\W*([0-9][0-9.,]*)\s*(kg|g|lbs?)\b", m))
		{
		weight := StrReplace(m1, ",")
		if (m2 = "g")
			weight := Round(weight / 1000, 3)
		}
	if (!parts.MaxIndex())
		return false
	; colours: line background from the strips above and below the text
	lx := 99999, ly := 99999, lr := 0, lb := 0
	for i, wd in row
		lx := Min(lx, wd.x), ly := Min(ly, wd.y), lr := Max(lr, wd.x + wd.w), lb := Max(lb, wd.y + wd.h)
	bg := BfBgBins(px, pw, ph, lx, ly, lr, lb)
	cols := []
	for i, wd in parts
		cols.Push(BfWordColour(px, pw, ph, wd.x, wd.y, wd.w, wd.h, bg))
	nLast := parts.MaxIndex()
	col := cols[nLast]
	; first word in the name's colour; words whose colour could not be read go with the name.
	;   0 = no colour to go by (the lists alone decide).
	first := 0
	if (col >= 0)
		{
		j := nLast - 1
		while (j >= 1)
			{
			if (cols[j] >= 0 and BfColDist(cols[j], col) > 90)
				break
			j--
			}
		first := j + 1
		}
	; the fish and mutation lists settle the split and fix misread letters
	texts := []
	for i, wd in parts
		texts.Push(Trim(wd.t, "!.,:;""'"))
	BfResolveCatch(texts, first, name, mutation, rarity, mutCol, col, quality, raw, rawMut)
	if (mutCol < 0 and mutation != "" and first > 1 and cols[1] >= 0)
		mutCol := cols[1]
	return (name != "")
}

BfColDist(a, b) {
	return Abs((a >> 16 & 255) - (b >> 16 & 255)) + Abs((a >> 8 & 255) - (b >> 8 & 255)) + Abs((a & 255) - (b & 255))
}

; colour bins (r>>4, g>>4, b>>4) that cover at least 10 % of the strips above and below a text line
BfBgBins(ByRef px, pw, ph, x0, y0, x1, y1) {
	h := Max(y1 - y0, 6)
	cnt := {}, n := 0
	Loop, 2
		{
		ya := (A_Index = 1) ? y0 - h : y1 + 3
		yb := (A_Index = 1) ? y0 - 3 : y1 + h
		y := Max(ya, 0)
		while (y < Min(yb, ph))
			{
			x := Max(x0, 0)
			while (x < Min(x1, pw))
				{
				c := NumGet(px, (y * pw + x) * 4, "UInt")
				k := ((c >> 20) & 15) << 8 | ((c >> 12) & 15) << 4 | ((c >> 4) & 15)
				cnt[k] := cnt.HasKey(k) ? cnt[k] + 1 : 1
				n++
				x += 3
				}
			y += 2
			}
		}
	out := []
	for k, v in cnt
		if (v * 10 >= n)
			out.Push(k)
	return out
}

; The fill colour of one word: the most common colour among bright pixels next to the dark glyph
;   outline, leaving out the background. Returns 0xRRGGBB or -1.
BfWordColour(ByRef px, pw, ph, x, y, w, h, bg) {
	x0 := Max(x, 2), y0 := Max(y, 2), x1 := Min(x + w, pw - 2), y1 := Min(y + h, ph - 2)
	if (x1 - x0 < 3 or y1 - y0 < 3)
		return -1
	hist := {}
	yy := y0
	while (yy < y1)
		{
		xx := x0
		while (xx < x1)
			{
			c := NumGet(px, (yy * pw + xx) * 4, "UInt")
			r := (c >> 16) & 255, g := (c >> 8) & 255, b := c & 255
			if ((r * 299 + g * 587 + b * 114) // 1000 >= 80)
				{
				k := (r >> 4) << 8 | (g >> 4) << 4 | (b >> 4)
				isBg := false
				for i, bk in bg
					if (Abs((k >> 8) - (bk >> 8)) <= 1 and Abs((k >> 4 & 15) - (bk >> 4 & 15)) <= 1 and Abs((k & 15) - (bk & 15)) <= 1)
						{
						isBg := true
						break
						}
				if (!isBg and BfNearDark(px, pw, xx, yy))
					hist[k] := hist.HasKey(k) ? hist[k] + 1 : 1
				}
			xx++
			}
		yy++
		}
	best := -1, bn := 0
	for k, v in hist
		if (v > bn)
			best := k, bn := v
	if (best < 0 or bn < 8)
		return -1
	; average the real pixels in and next to the winning bin
	sr := 0, sg := 0, sb := 0, sn := 0
	yy := y0
	while (yy < y1)
		{
		xx := x0
		while (xx < x1)
			{
			c := NumGet(px, (yy * pw + xx) * 4, "UInt")
			r := (c >> 16) & 255, g := (c >> 8) & 255, b := c & 255
			if (Abs((r >> 4) - (best >> 8)) <= 1 and Abs((g >> 4) - (best >> 4 & 15)) <= 1 and Abs((b >> 4) - (best & 15)) <= 1
				and (r * 299 + g * 587 + b * 114) // 1000 >= 80)
				sr += r, sg += g, sb += b, sn++
			xx++
			}
		yy++
		}
	return sn ? ((sr // sn) << 16 | (sg // sn) << 8 | (sb // sn)) : -1
}

BfNearDark(ByRef px, pw, x, y) {
	for i, d in [-2, 0, 2]
		for j, e in [-2, 0, 2]
			{
			c := NumGet(px, ((y + e) * pw + x + d) * 4, "UInt")
			if ((((c >> 16) & 255) * 299 + ((c >> 8) & 255) * 587 + (c & 255) * 114) // 1000 < 60)
				return true
			}
	return false
}

; Runs ~0.7 s after a catch. Reads the pop-up up to 4 times (colour, inverted grey, colour,
;   inverted grey) while it is on screen and keeps the read that matches the fish list best;
;   it stops as soon as one matches a fish exactly and has the weight.
BfCatchRead:
if (!IsObject(BfPendingCard))
	return
if (!(BfOcrOn and !MgInPlay and RobloxHwnd and WinActive("ahk_id " . RobloxHwnd)))
	{
	BfCatchFinish()
	return
	}
BfReadTry++
BfOcrMode := Mod(BfReadTry + 1, 2)
; safety net: if BlueFisch dies inside OCR, the next start turns OCR off
IniWrite, 1, %SettingsFile%, GUI, OcrInProgress
RobloxClientRect(RobloxHwnd, BfOx, BfOy, BfOw, BfOh)
BfOcrW := Round(BfOw * 0.6), BfOcrH := Round(BfOh * 0.2)
BfOcrText := BfOcr(Round(BfOw * 0.2), Round(BfOh * 0.7), BfOcrW, BfOcrH, BfOcrWords, BfOcrPx, BfOcrMode)
if (BfOcrText != "")
	BfLog("OCR " . BfReadTry . (BfOcrMode ? " (grey)" : "") . ": " . SubStr(StrReplace(BfOcrText, "`n", " | "), 1, 160))
BfName := "", BfMut := "", BfKg := "", BfCol := -1, BfRar := "", BfMutCol := -1, BfQ := 1, BfRaw := "", BfRawMut := ""
if (BfParseCatch(BfOcrText, BfOcrWords, BfOcrPx, BfOcrW, BfOcrH, BfName, BfMut, BfKg, BfCol, BfRar, BfMutCol, BfQ, BfRaw, BfRawMut))
	{
	; the name exactly as read, and through which filter (1 normal, 2 grey), for BfFishLearnCatch
	if (BfRaw != "" and BfKey(BfRaw) != "")
		{
		if (!IsObject(BfReadRaw))
			BfReadRaw := {}
		BfRk := "k" . BfKey(BfRaw)
		if (!BfReadRaw.HasKey(BfRk))
			BfReadRaw[BfRk] := {disp: BfRaw, mut: BfRawMut, modes: 0, n: 0}
		BfReadRaw[BfRk].modes := BfReadRaw[BfRk].modes | (BfOcrMode ? 2 : 1)
		BfReadRaw[BfRk].n := BfReadRaw[BfRk].n + 1
		}
	BfR := {name: BfName, mut: BfMut, kg: BfKg, col: BfCol, rar: BfRar, mutCol: BfMutCol, q: BfQ}
	if (!IsObject(BfReadBest) or BfQ < BfReadBest.q)
		{
		if (IsObject(BfReadBest))
			{
			; keep what the earlier read had that this one missed
			if (BfR.kg = "")
				BfR.kg := BfReadBest.kg
			if (BfR.col < 0 and BfReadBest.name = BfR.name)
				BfR.col := BfReadBest.col
			}
		BfReadBest := BfR
		}
	else
		{
		if (BfReadBest.kg = "")
			BfReadBest.kg := BfKg
		if (BfReadBest.col < 0 and BfReadBest.name = BfName)
			BfReadBest.col := BfCol
		}
	}
IniWrite, 0, %SettingsFile%, GUI, OcrInProgress
VarSetCapacity(BfOcrPx, 0)
if ((IsObject(BfReadBest) and BfReadBest.q = 0 and BfReadBest.kg != "") or BfReadTry >= 4)
	BfCatchFinish()
else
	SetTimer, BfCatchRead, % (BfReadTry = 2) ? -450 : -30
return

; Whether a name read off a pop-up can be a fish the list doesn't have: "" if so, else why not.
;   Only letters (an apostrophe only in 's, a hyphen between letters), 1 to 4 words.
;   Not a mutation, nor within a letter or so of a listed fish - a misread that repeats, which
;   auto-correct should keep fixing ("Aandfish" for Sandfish).
;   Not a misread mutation in front of a listed fish ("Hady Catfish": Shady + Catfish).
;   Not a piece of a listed fish's name ("Bass" from "Crown Bass", "Marsh" from "Marsh Gar").
BfFishNameOk(disp) {
	global BfFish, BfMuts, BfMutIdx
	k := BfKey(disp)
	w := StrSplit(Trim(disp), " ")
	if (StrLen(k) < 4 or w.MaxIndex() > 4)
		return "too short or too long"
	if (!RegExMatch(disp, "^[A-Za-z]+([-][A-Za-z]+|'s)?( [A-Za-z]+([-][A-Za-z]+|'s)?)*$"))
		return "not just letters"
	if (BfMutIdx.HasKey("k" . k) or BfBestMatch(BfMuts, disp, d, BfMutIdx))
		return "a mutation"
	if (fi := BfBestMatch(BfFish, disp, d))
		return "close to " . BfFish[fi].n
	; drop leading words that are (nearly) a mutation: what's left must not be a listed fish
	j := 1
	while (j < w.MaxIndex() and BfBestMatch(BfMuts, w[j], d, BfMutIdx))
		{
		j++
		rest := ""
		Loop, % w.MaxIndex() - j + 1
			rest .= (rest != "" ? " " : "") . w[j + A_Index - 1]
		if (fi := BfBestMatch(BfFish, rest, d))
			return "a mutation in front of " . BfFish[fi].n
		}
	for i, e in BfFish
		if (!e.learned and StrLen(e.k) > StrLen(k) and InStr(e.k, k))
			return "part of " . e.n
	return ""
}

; Fish names the list doesn't have yet (new event fish), learned from the catch pop-ups.
;   A misread is noise: it almost never comes out letter for letter the same twice, least of
;   all through both OCR filters (normal and grey). A real name does, catch after catch. Each
;   catch adds evidence for the name it read: 1 when both filters read it exactly so, 0.5 when
;   only one did. At 3 the name is learned, and from then on it is matched like a listed fish.
;   Kept in Documents\BlueFisch\FishNames.ini. Some misreads do repeat, though (a run in 2.6.5
;   learned "Hady Catfish" - Shady losing its S every time - "Aandfish", and "Bass" cut from
;   "Crown Bass"), so a name has to pass BfFishNameOk first.
BfFishLearnCatch(raws, b) {
	global BfFish, BfFishIdx, BfMutIdx, BfRarSeen, BfTiers, DataDir
	if (!IsObject(raws) or !IsObject(b) or !BfFish.MaxIndex())
		return
	best := "", bestW := 0, bestN := 0
	for rk, e in raws
		{
		w := (e.modes = 3) ? 1 : 0.5
		if (w > bestW or (w = bestW and e.n > bestN))
			best := e, bestW := w, bestN := e.n
		}
	if (!IsObject(best))
		return
	disp := Format("{:T}", RegExReplace(Trim(best.disp), "\s+", " "))
	k := BfKey(disp)
	if (BfFishIdx.HasKey("k" . k) or BfFishNameOk(disp) != "")
		return
	need := 3
	f := DataDir . "\FishNames.ini"
	IniRead, v, %f%, Evidence, %k%, %A_Space%
	p := StrSplit(Trim(v), "|")
	; (a blank in AHK v1 sums leaves the result blank, so the first catch starts from 0 explicitly)
	ev := Round((p[1] != "" ? p[1] : 0) + bestW, 1), nc := (p[2] != "" ? p[2] : 0) + 1
	if (ev < need)
		{
		IniWrite, % ev . "|" . nc . "|" . disp, %f%, Evidence, %k%
		BfLog("Fish name not in the list: " . disp . " - read the same way in " . nc . " catch" . (nc = 1 ? "" : "es") . " (" . ev . " of " . need . " to learn it)")
		return
		}
	; its rarity from the colour the name is drawn in, when that colour is a known rarity's
	rar := "", rd := 51
	if (b.col >= 0)
		for i, t in BfTiers
			if (BfRarSeen.HasKey(BfKey(t)) and BfColDist(BfRarSeen[BfKey(t)], b.col) < rd)
				rd := BfColDist(BfRarSeen[BfKey(t)], b.col), rar := t
	IniDelete, %f%, Evidence, %k%
	IniWrite, % disp . "|" . rar, %f%, Learned, %k%
	BfFish.Push({n: disp, k: k, r: rar, bg: BfBigrams(k), learned: 1})
	BfFishIdx["k" . k] := BfFish.MaxIndex()
	BfLog("Learned a new fish name: " . disp . (rar != "" ? " (" . rar . ")" : "") . " - read the same way in " . nc . " catches")
	BfToast("Learned a new fish: " . disp, "ok", 5000)
	; this catch is that fish (with the mutation read in front of it)
	b.name := disp, b.rar := rar, b.q := 0, b.mut := best.mut
}

; the catch card, toasts, alerts and the CSV row from the best read (or none)
BfCatchFinish() {
	global BfPendingCard, BfReadBest, BfReadTry, PnlTh, BfRarCol, BfRarSeen, BfFish, BfNoCatchRun, BfReadRaw
	if (!IsObject(BfPendingCard))
		return
	SetTimer, BfCatchRead, Off
	pc := BfPendingCard, BfPendingCard := ""
	b := BfReadBest, BfReadBest := ""
	raws := BfReadRaw, BfReadRaw := ""
	BfTelPopup(b)
	if (!IsObject(b))
		{
		; read four times and no catch text at all: the minigame ended without a fish (escaped,
		;   or not a real minigame - e.g. stuck underwater), so it is not counted as a catch
		if (BfReadTry >= 4 and pc.method = "Rod")
			{
			BfUncount(pc)
			return
			}
		BfWriteCatchCsv(pc)
		return
		}
	BfNoCatchRun := 0
	if (pc.method = "Rod")
		BfTelSendSlip()
	BfFishLearnCatch(raws, b)
	; a clean read teaches BlueFisch the colour of that rarity on this screen
	if (b.q = 0)
		BfRarLearn(b.rar, b.col)
	; no read matched a listed fish: say so rather than log a misread name
	if (b.q >= 1 and BfFish.MaxIndex())
		{
		BfLog("Fish name not readable (best read: " . b.name . ")")
		b.name := "", b.rar := ""
		}
	shown := (b.name != "") ? b.name : "a fish (name not readable)"
	rk := BfKey(b.rar)
	nameCol := BfRarCol.HasKey(rk) ? BfRarCol[rk] : ((b.col >= 0) ? b.col : (BfRarSeen.HasKey(rk) ? BfRarSeen[rk] : -1))
	pc.text := "You caught " . (b.rar != "" ? Format("{:U}", b.rar) . " " : "") . (b.mut != "" ? b.mut . " " : "") . shown . (b.kg != "" ? "  ·  " . b.kg . " kg" : "")
	pc.col := (nameCol >= 0) ? 0xFF000000 | BfReadable(nameCol) : 0
	pc.segs := [{t: "You caught", c: PnlTh.sub, b: 0}]
	if (b.rar != "")
		pc.segs.Push({t: Format("{:U}", b.rar), c: pc.col ? pc.col : PnlTh.text, b: 1})
	if (b.mut != "")
		pc.segs.Push({t: b.mut, c: (b.mutCol >= 0) ? BfReadable(b.mutCol) : PnlTh.text, b: 1})
	pc.segs.Push({t: shown, c: pc.col ? pc.col : PnlTh.text, b: (b.name != "")})
	if (b.kg != "")
		pc.segs.Push({t: "· " . b.kg . " kg", c: PnlTh.muted, b: 0})
	BfLog("Catch: " . pc.text . "  (" . BfReadTry . " read" . (BfReadTry = 1 ? "" : "s") . (b.q > 0 ? ", closest list match" : "") . (b.col >= 0 ? Format(", colour #{:06X}", b.col) : "") . ")")
	rar := b.rar
	if rar in Legendary,Mythical,Exotic,Secret,Divine Secret,Relic,Apex,Gemstone,Extinct,Limited+
		BfToast(pc.text . "!", "ok", 5000)
	PnlKick()
	BfAlertCheck(b.name, b.mut, b.rar, b.kg, pc.text, nameCol)
	BfWriteCatchCsv(pc, b.name, b.mut, b.kg, b.col, b.rar)
}

; takes back a catch that turned out not to be one; 6 in a row stops the macro
BfUncount(pc) {
	global BfCatchCards, BfSessT, PnlCatchT, WhCatches, KbCatches, BfTel, BfNoCatchRun, MacroRunning
	global BfLastOn, BfLastSecs, BfLastWhy
	; the community stats showed every "no catch" fight with the fish 100% on the bar for 5-8 s
	;   and a normal end: those were caught, only their pop-up was not read. A fight like that
	;   stays counted (just without a name); only a real miss is taken back.
	;   Still counted towards the 6-in-a-row stop, which is there for a macro fishing nothing.
	if (BfLastOn >= 95 and BfLastSecs >= 3 and (BfLastWhy = "" or BfLastWhy = "uigone" or BfLastWhy = "bargone")
		and BfNoCatchRun < 5)
		{
		BfTelIssue("popup_missed")
		BfTelSendSlip()
		BfNoCatchRun := BfNoCatchRun + 1
		BfLog("No catch pop-up read, but the fish was on the bar " . Round(BfLastOn) . "% of a " . Round(BfLastSecs) . " s fight - counted as caught")
		return
		}
	for i, c in BfCatchCards
		if (c = pc)
			{
			BfCatchCards.RemoveAt(i)
			break
			}
	for i, lst in [BfSessT, PnlCatchT]
		if (IsObject(lst) and lst.MaxIndex() and Abs(lst[lst.MaxIndex()] - pc.t) < 2000)
			lst.Pop()
	WhCatches := Max(0, WhCatches - 1), KbCatches := Max(0, KbCatches - 1)
	if (IsObject(BfTel) and BfTel.caught.Rod > 0)
		BfTel.caught.Rod -= 1
	BfTelIssue("no_catch")
	BfTelLog("no catch / lost fight")
	if (BfTel.fl.MaxIndex())
		BfTel.fl[BfTel.fl.MaxIndex()].ok := 0
	BfTelSendFight()
	BfNoCatchRun := BfNoCatchRun + 1
	BfLog("Minigame ended without a catch pop-up - not counted (" . BfNoCatchRun . " in a row)")
	PnlKick()
	if (BfNoCatchRun >= 6 and MacroRunning)
		{
		BfNoCatchRun := 0
		BfLog("6 minigames in a row without a catch - stopping")
		BfToast("Stopped: 6 minigames in a row without a fish (stuck underwater?)", "warn", 15000)
		WhEvent("stall")
		SetTimer, BfStopFromTimer, -10
		}
}

; ---- Background mode test ----------------------------------------------------------------------
;   Can this PC run BlueFisch with Roblox behind other windows? Two questions, tried and recorded:
;   1. Seeing: PrintWindow with PW_RENDERFULLCONTENT asks Roblox to draw itself into memory even
;      when covered (works for many DirectX windows on Windows 8.1+, black on some).
;   2. Input: the rod key and a cast click posted straight to Roblox's window, first plainly, then
;      with Roblox told it is the active window (WM_ACTIVATE / WM_SETFOCUS), as background tools do.
;   A picture is saved before and after each step (Logs\BgTest), so the result can be checked.
BgShot(hwnd, file) {
	VarSetCapacity(rc, 16, 0)
	DllCall("GetClientRect", "Ptr", hwnd, "Ptr", &rc)
	w := NumGet(rc, 8, "Int"), h := NumGet(rc, 12, "Int")
	if (w < 50 or h < 50)
		return -1
	VarSetCapacity(bi, 40, 0)
	NumPut(40, bi, 0, "UInt"), NumPut(w, bi, 4, "Int"), NumPut(-h, bi, 8, "Int"), NumPut(1, bi, 12, "UShort"), NumPut(32, bi, 14, "UShort")
	hdcS := DllCall("GetDC", "Ptr", 0, "Ptr")
	hdc := DllCall("CreateCompatibleDC", "Ptr", hdcS, "Ptr")
	DllCall("ReleaseDC", "Ptr", 0, "Ptr", hdcS)
	bits := 0
	hbm := DllCall("CreateDIBSection", "Ptr", hdc, "Ptr", &bi, "UInt", 0, "Ptr*", bits, "Ptr", 0, "UInt", 0, "Ptr")
	old := DllCall("SelectObject", "Ptr", hdc, "Ptr", hbm, "Ptr")
	ok := DllCall("PrintWindow", "Ptr", hwnd, "Ptr", hdc, "UInt", 3)   ; client area + full content
	; how bright is it (all black = this PC cannot see Roblox in the background)
	sum := 0, n := 0
	Loop, 400
		{
		Random, px, 0, w * h - 1
		v := NumGet(bits + 0, px * 4, "UInt")
		sum += ((v & 255) + ((v >> 8) & 255) + ((v >> 16) & 255)) / 3, n++
		}
	BfSavePng(bits, w, h, file)
	DllCall("SelectObject", "Ptr", hdc, "Ptr", old)
	DllCall("DeleteObject", "Ptr", hbm)
	DllCall("DeleteDC", "Ptr", hdc)
	return ok ? Round(sum / n) : -2
}

BgPostKey(hwnd, key) {
	vk := GetKeyVK(key), sc := GetKeySC(key)
	PostMessage, 0x100, %vk%, % (sc << 16) | 1, , ahk_id %hwnd%
	Sleep, 80
	PostMessage, 0x101, %vk%, % (sc << 16) | 0xC0000001, , ahk_id %hwnd%
}

BgPostClick(hwnd, holdMs) {
	VarSetCapacity(rc, 16, 0)
	DllCall("GetClientRect", "Ptr", hwnd, "Ptr", &rc)
	x := NumGet(rc, 8, "Int") // 2, y := NumGet(rc, 12, "Int") // 2
	lp := (y << 16) | (x & 0xFFFF)
	PostMessage, 0x200, 0, %lp%, , ahk_id %hwnd%
	Sleep, 30
	PostMessage, 0x201, 1, %lp%, , ahk_id %hwnd%
	Sleep, %holdMs%
	PostMessage, 0x202, 0, %lp%, , ahk_id %hwnd%
}

BgTest:
if (MacroRunning)
	{
	MsgBox, 0x40030, BlueFisch, Stop the macro first (F1), then run the test again.
	return
	}
gosub, ResolveRoblox
if (!RobloxHwnd)
	{
	MsgBox, 0x40030, BlueFisch, Open Roblox first (in Fisch, standing somewhere you can cast), then run the test again.
	return
	}
MsgBox, 0x40021, BlueFisch - background test, % "This tests whether BlueFisch can work with Roblox behind other windows.`n`n"
	. "1. Stand somewhere you can cast, with your rod NOT in your hand.`n"
	. "2. Press OK, then within 5 seconds click on another window so it covers Roblox (do NOT minimise Roblox).`n"
	. "3. Wait about 15 seconds. BlueFisch will press your rod key (" . RodSlotKey . ") and try a cast, twice, and save pictures.`n"
	. "4. Look at Roblox afterwards: is the rod in your hand? Was a cast made? A folder opens with the pictures - send it and your answer."
IfMsgBox, Cancel
	return
BgDir := DataDir . "\Logs\BgTest"
FileRemoveDir, %BgDir%, 1
FileCreateDir, %BgDir%
Sleep, 5000
BgFront := WinActive("ahk_id " . RobloxHwnd) ? "Roblox was STILL IN FRONT (the test needs it behind another window)" : "Roblox was behind another window"
BgRes := []
BgRes.Push("0 before: brightness " . BgShot(RobloxHwnd, BgDir . "\0-before.png"))
BgPostKey(RobloxHwnd, RodSlotKey)
Sleep, 1500
BgRes.Push("1 rod key, plain: brightness " . BgShot(RobloxHwnd, BgDir . "\1-after-key.png"))
BgPostClick(RobloxHwnd, 700)
Sleep, 1500
BgRes.Push("2 cast click, plain: brightness " . BgShot(RobloxHwnd, BgDir . "\2-after-click.png"))
; the same again with Roblox told it is the active window
SendMessage, 0x0006, 1, 0, , ahk_id %RobloxHwnd%   ; WM_ACTIVATE (WA_ACTIVE)
SendMessage, 0x0007, 0, 0, , ahk_id %RobloxHwnd%   ; WM_SETFOCUS
BgPostKey(RobloxHwnd, RodSlotKey)
Sleep, 1500
BgRes.Push("3 rod key, activated: brightness " . BgShot(RobloxHwnd, BgDir . "\3-after-key-activated.png"))
SendMessage, 0x0006, 1, 0, , ahk_id %RobloxHwnd%
BgPostClick(RobloxHwnd, 700)
Sleep, 1500
BgRes.Push("4 cast click, activated: brightness " . BgShot(RobloxHwnd, BgDir . "\4-after-click-activated.png"))
BgTxt := "Background test " . A_Now . "`r`n" . BgFront . "`r`n(brightness -2 = PrintWindow failed, about 0 = black picture)`r`n"
for BgI, BgL in BgRes
	BgTxt .= BgL . "`r`n"
FileAppend, %BgTxt%, %BgDir%\result.txt, UTF-8
BfLog("Background test: " . StrReplace(BgTxt, "`r`n", " | "))
Run, explore "%BgDir%"
MsgBox, 0x40040, BlueFisch - background test, % "Done.`n`n" . BgTxt . "`nNow look at Roblox: is the rod in your hand, and was a cast made (and after which step, if you saw it)? Send the folder that just opened and your answer."
return

; Rod support, from the community fight data (December 2026). BfRodWip: rods still being worked on,
;   or not supported yet - equipping one says so once a run.
BfRodSupportText() {
	return "Plays well (hundreds of fights, almost never loses the bar): Shady, Olympian Godbreaker,`n"
		. "Volcanic, Plaguereaver, Sunken, Seraphic, Scavenger, Merlin's Staff.`n`n"
		. "Still being improved - watch a few fights before leaving it: Fabulous Rod,`n"
		. "Halibut Harpoon, Pinion's Aria, Onirifalx, Nate's Blade.`n`n"
		. "Not supported yet (special tricks): D.R.E.D., Black Fairy, Rod of the Singularity.`n"
		. "Any other rod: not tested much yet - it may well work. Tell us below if not."
}
BfRodWip(name) {
	static wip := {"fabulous rod": "being improved", "halibut harpoon": "being improved", "pinion's aria": "being improved"
		, "onirifalx": "being improved", "nates blade": "being improved"
		, "d.r.e.d.": "not supported yet", "black fairy": "not supported yet", "rod of the singularity": "not supported yet"}
	StringLower, k, name
	return wip.HasKey(k) ? wip[k] : ""
}

; ---- Two Accounts: one BlueFisch, two Roblox windows ---------------------------------------------
; Roblox ignores input sent to a window that isn't in front (Test background mode), so the two
;   accounts are played one at a time: a whole catch on one (cast, bite, reel - the catch pop-up
;   read too), then BlueFisch brings the other window to the front (about 0.25 s, Test two Roblox
;   windows) and does a catch there. A bite that hasn't come within DuoMaxWait seconds gives up
;   that cast and switches anyway. Each account keeps its own rod (read once from its hotbar)
;   and gets the window set-up (graphics, zoom, camera) the first time it is played.
DuoStart() {
	global BfMode, FishingMethod, DuoRun, DuoWins, DuoIdx, DuoCur, DuoFirst, DuoSeen, DuoRods, DuoMaxWait, SettingsFile
	DuoRun := false, DuoCur := 0
	if (BfMode != "duo")
		return
	if (FishingMethod != "Rod")
		{
		BfToast("Two Accounts is for rod fishing - fishing this window only", "warn", 6000)
		return
		}
	WinGet, lst, List, ahk_exe RobloxPlayerBeta.exe
	wins := []
	Loop, %lst%
		{
		h := lst%A_Index%
		VarSetCapacity(rc, 16, 0)
		DllCall("GetClientRect", "Ptr", h, "Ptr", &rc)
		if (NumGet(rc, 8, "Int") >= 300 and NumGet(rc, 12, "Int") >= 200)
			wins.Push(h)
		}
	if (wins.Length() < 2)
		{
		BfLog("Two Accounts: only " . wins.Length() . " Roblox window open - fishing one")
		BfToast("Two Accounts: open Roblox twice (one account each) - fishing this window only", "warn", 7000)
		return
		}
	; the window in front goes first
	act := WinExist("A")
	first := wins[1], second := wins[2]
	if (act = wins[2])
		first := wins[2], second := wins[1]
	DuoWins := [first, second], DuoIdx := 1, DuoCur := first
	DuoFirst := true, DuoSeen := {1: true}, DuoRods := {}
	IniRead, DuoMaxWait, %SettingsFile%, GUI, TwoAccountsMaxWait, 20
	DuoMaxWait := (DuoMaxWait + 0 >= 5) ? DuoMaxWait + 0 : 20
	DuoRun := true
	BfLog("Two Accounts: windows " . first . " and " . second)
}

; between catches: the other account's turn
DuoNext:
if (DuoFirst)
	{
	DuoFirst := false
	return
	}
; spear or harpoon picked meanwhile (F6 / F7): those play one window
if (FishingMethod != "Rod")
	{
	DuoRun := false
	BfLog("Two Accounts: " . FishingMethod . " picked - fishing this window only")
	return
	}
; this window's catch pop-up is still being read: let it finish before the other window covers
;   it (and settle it with what was read if it takes too long, so it can't read the other window)
DuoT0 := A_TickCount
while (IsObject(BfPendingCard) and MacroRunning and A_TickCount - DuoT0 < 4000)
	sleep 50
if (IsObject(BfPendingCard))
	BfCatchFinish()
if (!MacroRunning)
	return
; what belongs to this account: its rod, and its own counts for re-equip, the keeper, the
;   aquarium and totems (they act in its game)
DuoRods[DuoIdx] := {n: BfRodName, e: BfRodEnch, r: BfRodRaw, m: BfRodMode, eq: RodEquippedOnce
	, cf: CastFailCount, kb: KbCatches, aq: AqNextTick, tt: TotemLastCheck, fr: ForceReEquip}
DuoNxt := 3 - DuoIdx
if (!WinExist("ahk_id " . DuoWins[DuoNxt]))
	{
	DuoRun := false
	BfLog("Two Accounts: the other Roblox window has closed - fishing this one")
	BfToast("Two Accounts: the other Roblox window closed - fishing this one only", "warn", 7000)
	return
	}
send {lbutton up}
send {rbutton up}
DuoSwitching := true
; to the front AND on top: focus alone isn't enough - the other window, still on top, would take
;   the clicks and be what the screen shows (seen in the Wine test, where a focused window isn't
;   raised by itself)
WinActivate, % "ahk_id " . DuoWins[DuoNxt]
WinSet, Top, , % "ahk_id " . DuoWins[DuoNxt]
WinWaitActive, % "ahk_id " . DuoWins[DuoNxt], , 2
if (ErrorLevel)
	{
	; Windows can refuse a switch now and then: once more
	WinActivate, % "ahk_id " . DuoWins[DuoNxt]
	WinSet, Top, , % "ahk_id " . DuoWins[DuoNxt]
	WinWaitActive, % "ahk_id " . DuoWins[DuoNxt], , 2
	}
DuoIdx := DuoNxt, DuoCur := DuoWins[DuoNxt], RobloxHwnd := DuoCur
sleep 250
DuoSwitching := false
Tip(7, "Two Accounts: account " . DuoIdx)
BfLog("Two Accounts: account " . DuoIdx . "'s turn")
gosub, Calculations
; this account's rod: as read before, or read from its hotbar now
if (IsObject(DuoRods[DuoIdx]))
	{
	DuoR := DuoRods[DuoIdx]
	BfRodName := DuoR.n, BfRodEnch := DuoR.e, BfRodRaw := DuoR.r, BfRodMode := DuoR.m
	RodEquippedOnce := DuoR.eq
	CastFailCount := DuoR.cf, KbCatches := DuoR.kb, AqNextTick := DuoR.aq, TotemLastCheck := DuoR.tt
	ForceReEquip := DuoR.fr
	; a rod that wasn't read last time is read again
	BfRodNeedDetect := (BfRodName = "")
	BfRodApply()
	gosub, Calculations
	}
else
	{
	; first turn of this account: its rod is read from its own hotbar (nothing of the other
	;   account's rod carries over, even if the read fails)
	BfRodName := "", BfRodEnch := "", BfRodRaw := "", BfRodMode := ""
	BfRodNeedDetect := true
	RodEquippedOnce := false
	CastFailCount := 0, KbCatches := 0, AqNextTick := 0, TotemLastCheck := 0
	; a cast that failed in the other window says nothing about this one
	ForceReEquip := false
	}
if (!DuoSeen[DuoIdx])
	{
	DuoSeen[DuoIdx] := true
	gosub, WindowSetup
	}
BfWatchT := A_TickCount
return

DuoExplainOnce:
IniRead, DuoTold, %SettingsFile%, GUI, TwoAccountsTold, 0
if (DuoTold = 1)
	return
IniWrite, 1, %SettingsFile%, GUI, TwoAccountsTold
MsgBox, 0x40040, BlueFisch - Two Accounts, % "Fish two Roblox accounts on this PC.`n`n"
	. "1. Open Roblox twice (Fishstrap: turn on multi-instance), one account in each, both in Fisch at a fishing spot, full screen (F11).`n"
	. "2. Press Start ×2 (or " . StartStopKey . " in either Roblox window).`n`n"
	. "BlueFisch catches a fish on one account (cast, bite, reel), switches to the other window, catches one there, and so on. If a bite doesn't come within 20 s it switches anyway.`n`n"
	. "The PC can't be used while it runs. Rod fishing only."
return

; ---- Two windows test -----------------------------------------------------------------------------
;   Two accounts on one PC: the background test showed this PC CAN see a covered Roblox window
;   (PrintWindow) but Roblox ignores input sent to it in the background. Every multi-account tool
;   found works by bringing each window to the front in turn and using the real mouse and keys.
;   For fishing that can work because only parts of the cycle need input (cast, shake, the bar
;   minigame); while one account waits for a bite the other can be played.
;   This test checks the pieces on this PC with two Roblox windows open:
;   1. How fast each window takes focus (WinActivate until it is really the active window).
;   2. Whether the rod key and a cast reach the window right after it takes focus.
;   3. Whether a window keeps going while the other one has focus (pictures of both, any time,
;      through PrintWindow).
TwTest:
if (MacroRunning)
	{
	MsgBox, 0x40030, BlueFisch, Stop the macro first (F1), then run the test again.
	return
	}
WinGet, TwList, List, ahk_exe RobloxPlayerBeta.exe
TwWins := []
Loop, %TwList%
	{
	TwH := TwList%A_Index%
	VarSetCapacity(TwRc, 16, 0)
	DllCall("GetClientRect", "Ptr", TwH, "Ptr", &TwRc)
	if (NumGet(TwRc, 8, "Int") >= 300 and NumGet(TwRc, 12, "Int") >= 200)
		TwWins.Push(TwH)
	}
if (TwWins.Length() < 2)
	{
	MsgBox, 0x40030, BlueFisch - two windows test, % "Found " . TwWins.Length() . " Roblox window" . (TwWins.Length() = 1 ? "" : "s") . " - this test needs two.`n`n"
		. "Open Roblox twice (Fishstrap or Bloxstrap: turn on 'multi-instance' in its settings), sign in a different account in each, join Fisch in both, then run the test again."
	return
	}
MsgBox, 0x40021, BlueFisch - two windows test, % "Two Roblox windows found.`n`n"
	. "1. In BOTH windows stand somewhere you can cast, rod NOT in hand.`n"
	. "2. Press OK and don't touch the mouse or keyboard for about 20 seconds.`n`n"
	. "BlueFisch puts the windows side by side, then in turn brings each to the front, presses your rod key (" . RodSlotKey . ") and casts, and saves pictures of both windows after every step. A folder opens at the end."
IfMsgBox, Cancel
	return
MsgBox, 0x40023, BlueFisch - two windows test, % "How should the two windows be?`n`n"
	. "Yes - leave them as they are (for example both full screen, F11): BlueFisch only switches between them.`n"
	. "No - put them side by side.`n`n"
	. "For full screen: make BOTH Roblox windows full screen (F11 in each) before pressing Yes."
IfMsgBox, Cancel
	return
TwSide := false
IfMsgBox, No
	TwSide := true
TwDir := DataDir . "\Logs\TwoWindowTest"
FileRemoveDir, %TwDir%, 1
FileCreateDir, %TwDir%
; side by side on the main screen, each half of it
SysGet, TwMon, MonitorWorkArea
TwHalf := (TwMonRight - TwMonLeft) // 2
Loop, % TwSide ? 2 : 0
	{
	TwH := TwWins[A_Index]
	WinRestore, ahk_id %TwH%
	WinMove, ahk_id %TwH%, , % TwMonLeft + (A_Index - 1) * TwHalf, %TwMonTop%, %TwHalf%, % TwMonBottom - TwMonTop
	}
Sleep, 1500
TwTxt := "Two windows test " . A_Now . (TwSide ? " (side by side)" : " (left as they were)") . "`r`n"
Loop, 2
	{
	VarSetCapacity(TwRc, 16, 0)
	DllCall("GetClientRect", "Ptr", TwWins[A_Index], "Ptr", &TwRc)
	TwTxt .= (A_Index = 1 ? "A" : "B") . " size " . NumGet(TwRc, 8, "Int") . "x" . NumGet(TwRc, 12, "Int") . "`r`n"
	}
TwTxt .= "Pictures: brightness (about 0 = black, -2 = could not take it)`r`n"
TwTxt .= "start: A " . BgShot(TwWins[1], TwDir . "\0-A.png") . ", B " . BgShot(TwWins[2], TwDir . "\0-B.png") . "`r`n"
TwStep := 0
Loop, 2
	{
	TwRound := A_Index
	Loop, 2
		{
		TwI := A_Index, TwH := TwWins[TwI], TwName := (TwI = 1) ? "A" : "B"
		TwStep++
		TwT0 := A_TickCount
		WinActivate, ahk_id %TwH%
		WinWaitActive, ahk_id %TwH%, , 2
		TwFocusMs := ErrorLevel ? "failed" : (A_TickCount - TwT0) . " ms"
		Sleep, 150
		if (TwRound = 1)
			{
			Send, {%RodSlotKey%}
			TwWhat := "rod key"
			}
		else
			{
			VarSetCapacity(TwRc, 16, 0)
			DllCall("GetClientRect", "Ptr", TwH, "Ptr", &TwRc)
			VarSetCapacity(TwPt, 8, 0)
			NumPut(NumGet(TwRc, 8, "Int") // 2, TwPt, 0, "Int"), NumPut(NumGet(TwRc, 12, "Int") // 2, TwPt, 4, "Int")
			DllCall("ClientToScreen", "Ptr", TwH, "Ptr", &TwPt)
			CoordMode, Mouse, Screen
			MouseMove, % NumGet(TwPt, 0, "Int"), % NumGet(TwPt, 4, "Int"), 0
			Send, {lbutton down}
			Sleep, 700
			Send, {lbutton up}
			TwWhat := "cast"
			}
		Sleep, 1500
		TwTxt .= TwStep . " " . TwName . " in front (took " . TwFocusMs . "), " . TwWhat . ": pictures A " . BgShot(TwWins[1], TwDir . "\" . TwStep . "-A.png")
			. ", B " . BgShot(TwWins[2], TwDir . "\" . TwStep . "-B.png") . "`r`n"
		}
	}
FileAppend, %TwTxt%, %TwDir%\result.txt, UTF-8
BfLog("Two windows test: " . StrReplace(TwTxt, "`r`n", " | "))
Run, explore "%TwDir%"
MsgBox, 0x40040, BlueFisch - two windows test, % "Done.`n`n" . TwTxt . "`nCheck both windows: does each have the rod in hand and a line cast?`n`n"
	. "One more thing only you can check: cast in one window and when the fish bites, DON'T shake. Roughly how many seconds before it gets away (or does it wait)?`n`nSend the folder that opened, plus your answers."
return

BfStopFromTimer:
if (MacroRunning)
	gosub, ToggleMacro
return

; very dark name colours are lifted a little so they stay readable on the panel
BfReadable(c) {
	r := (c >> 16) & 255, g := (c >> 8) & 255, b := c & 255
	if ((r * 299 + g * 587 + b * 114) // 1000 < 110)
		r := r + (255 - r) * 2 // 5, g := g + (255 - g) * 2 // 5, b := b + (255 - b) * 2 // 5
	return r << 16 | g << 8 | b
}

;----------------------------------------------------------------------------------------------------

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

; the diagnostic data level -> what is sent (and kept in Settings)
BfDiagApply(lvl, save := false) {
	global BfDiag, BfTelOn, BfTelLogOn, BfShotOn, SettingsFile, hBfDiagTxt
	BfDiag := lvl
	BfTelOn := (lvl = -1) ? -1 : (lvl >= 1) ? 1 : 0
	BfTelLogOn := (lvl = 2) ? 1 : 0
	BfShotOn := (lvl = 2) ? 1 : 0
	if (hBfDiagTxt)
		GuiControl, 1:, %hBfDiagTxt%, % BfDiagText(lvl)
	if (save)
		{
		IniWrite, %lvl%, %SettingsFile%, GUI, Diagnostics
		IniWrite, %BfTelOn%, %SettingsFile%, GUI, ShareStats
		IniWrite, %BfTelLogOn%, %SettingsFile%, GUI, ShareLog
		IniWrite, %BfShotOn%, %SettingsFile%, GUI, ShareShots
		}
}

BfDiagText(lvl) {
	if (lvl = 2)
		return "Basic, plus the end of the log when something goes wrong, recordings of caught fights where the fish slipped out, and a picture of the minigame bar when a rod can't be played (to learn its colours)."
	if (lvl = 1)
		return "Anonymous rod stats, lost-fight recordings and crash reports. No log, no pictures."
	return "Nothing is sent."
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
	global WhiteBarSize, FishBarLeft, FishBarRight, BfFightT, BfPnLand, BfPnCatch, BfWatch
	; a fight you played is a lesson, not a result of BlueFisch's steering values
	if (BfWatch)
		return
	if (BfTelOn != 1 or !IsObject(BfTel) or n < 40 or ControlMode = "Manual" or BfTel.fl.MaxIndex() >= 120)
		return
	span := FishBarRight - FishBarLeft
	BfTel.fl.Push({r: (BfRodName != "") ? BfRodName : "(not read)", e: BfRodEnch, m: SpecialRod, c: ControlMode
		, w: (span > 0) ? Round(WhiteBarSize * 100 / span, 1) : ""
		, kp: Round(Kp, 3), kd: Round(Kd, 3), sd: Round(StoppingDistanceMultiplier, 3)
		, on: Round(inside * 100 / n, 1), ok: 1, why: (why = "") ? "bargone" : why
		, nl: (SpecialRod = "Pinions Aria") ? BfPnLand : "", nc: (SpecialRod = "Pinions Aria") ? BfPnCatch : ""
		, s: BfFightT ? Round((A_TickCount - BfFightT) / 1000) : ""})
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
	BfTelPost(BfJson(d))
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
BfTelPost(body) {
	global BfTelUrl, BfTelReq, BfTelBody, BfTelT
	if (IsObject(BfTelReq))
		{
		BfTelQueue(body)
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
		BfTelQueue(body)
		return
		}
	BfTelReq := r, BfTelBody := body, BfTelT := A_TickCount
	SetTimer, BfTelCheck, 1000
}

BfTelQueue(body) {
	global DataDir
	f := DataDir . "\Logs\telemetry-queue.txt"
	FileRead, q, %f%
	lines := []
	Loop, Parse, q, `n, `r
		if (A_LoopField != "")
			lines.Push(A_LoopField)
	lines.Push(body)
	while (lines.MaxIndex() > 20)
		lines.RemoveAt(1)
	out := ""
	for i, l in lines
		out .= l . "`n"
	FileDelete, %f%
	FileAppend, %out%, %f%, UTF-8
}

BfTelDequeue() {
	global DataDir
	f := DataDir . "\Logs\telemetry-queue.txt"
	if (!FileExist(f))
		return ""
	FileRead, q, %f%
	first := "", rest := ""
	Loop, Parse, q, `n, `r
		{
		if (A_LoopField = "")
			continue
		if (first = "")
			first := A_LoopField
		else
			rest .= A_LoopField . "`n"
		}
	FileDelete, %f%
	if (rest != "")
		FileAppend, %rest%, %f%, UTF-8
	return first
}

; JSON for plain AHK objects: arrays (keys 1..n) and objects, numbers, strings (ASCII + \u escapes)
BfJson(v) {
	if (IsObject(v))
		{
		n := v.Count()
		arr := (n = 0) ? false : (v.MinIndex() = 1 and v.MaxIndex() = n)
		out := ""
		for k, x in v
			out .= (out = "" ? "" : ",") . (arr ? "" : BfJsonStr(k) . ":") . BfJson(x)
		return arr ? "[" . out . "]" : "{" . out . "}"
		}
	if (RegExMatch(v, "^-?(0|[1-9]\d*)(\.\d+)?$"))
		return v
	return BfJsonStr(v)
}

BfJsonStr(s) {
	; the usual case (plain text, line breaks, tabs) with built-in replaces - a 100 KB fight
	;   recording took about a second character by character
	out := StrReplace(StrReplace(s, "\", "\\"), """", "\""")
	out := StrReplace(StrReplace(StrReplace(out, "`r", "\r"), "`n", "\n"), "`t", "\t")
	if (!RegExMatch(out, "[^\x20-\x7E]"))
		return """" . out . """"
	s := out, out := ""
	Loop, Parse, s
		{
		c := A_LoopField, o := Ord(c)
		if (o < 32 or o > 126)
			out .= Format("\u{:04x}", o)
		else
			out .= c
		}
	return """" . out . """"
}

BfTelFirst:
if (MacroRunning)
	BfTelSend("first")
return

BfTelEarly:
if (!MacroRunning)
	return
BfTelSend("early")
BfTelEarlyN++
if (BfTelEarlyN < 2)
	SetTimer, BfTelEarly, -150000
return

BfTelBeat:
if (!MacroRunning)
	{
	SetTimer, BfTelBeat, Off
	return
	}
BfTelSend("beat")
return

BfTelCheck:
; the sheet answers ok, "slow down" (more items from one install in 10 minutes than it takes -
;   lost fights and slips during a busy run can reach that), "error" or "rejected". Only "ok" is sent:
;   a "slow down" or "error" is kept and tried again once the 10 minutes are up (an F12 report
;   lost that way used to vanish without a word); "rejected" would be turned down again.
BfTelOk := -1, BfTelAns := ""
try
	{
	if (BfTelReq.WaitForResponse(0))
		{
		BfTelOk := (BfTelReq.Status >= 200 and BfTelReq.Status < 400) ? 1 : 0
		BfTelAns := Trim(BfTelReq.ResponseText)
		}
	}
catch
	BfTelOk := 0
if (BfTelOk = -1 and A_TickCount - BfTelT < 30000)
	return
SetTimer, BfTelCheck, Off
BfTelReq := ""
if (BfTelOk = 1 and BfTelAns = "rejected")
	{
	BfLog("Community stats: turned down by the sheet (too big or not readable) - not sent")
	BfTelOk := -2
	}
else if (BfTelOk = 1 and BfTelAns != "ok")
	BfTelOk := 0
if (BfTelOk = 0 or BfTelOk = -1)
	{
	BfTelQueue(BfTelBody)
	BfLog("Community stats: could not send" . (BfTelAns != "" ? " (" . BfTelAns . ")" : "") . " - kept for later")
	if (InStr(BfTelBody, """F12 report"""))
		BfToast("Report kept - it goes out in a few minutes (the sheet is busy)", "info", 5000)
	SetTimer, BfTelFlush, -660000
	return
	}
BfTelNext := BfTelDequeue()
if (BfTelNext != "")
	BfTelPost(BfTelNext)
return

; reports that could not be sent before go out a while after start
BfTelFlush:
if (BfTelOn = 1 and BfTelUrl != "" and !IsObject(BfTelReq))
	{
	BfTelNext := BfTelDequeue()
	if (BfTelNext != "")
		BfTelPost(BfTelNext)
	}
return

; asked once, when there is somewhere to send to and the player has read the rules
BfTelAsk:
if (BfTelUrl = "" or BfTelOn != -1)
	return
if (!ReadThisAccepted or MacroRunning)
	{
	SetTimer, BfTelAsk, -60000
	return
	}
; new installs start on Full (few people change a setting they are only asked about once, and
;   closing the old question meant Off). A window in BlueFisch's own look says what is sent, with
;   Full / Basic / Off right there; closing it keeps Full.
BfDiagApply(2, true)
Gui, Diag:New, +Owner1 +AlwaysOnTop -MinimizeBox +HwndhDiagGui, BlueFisch
Gui, Diag:Color, %ColorBG%, %ColorInput%
Gui, Diag:Margin, 0, 0
Gui, Diag:Font, s15 Bold c%ColorText%, Segoe UI
Gui, Diag:Add, Text, x24 y20 w440 h30, Help improve BlueFisch
Gui, Diag:Font, s10 Norm c%ColorText%, Segoe UI
Gui, Diag:Add, Text, x24 y56 w440 h40, BlueFisch sends anonymous data about how your fishing goes, so it can be fixed and tuned for everyone.
Gui, Diag:Font, s8 Bold c%ColorAccent%, Segoe UI
Gui, Diag:Add, Text, x24 y104 w440 h16, WHAT'S SENT
Gui, Diag:Font, s10 Norm c%ColorText%, Segoe UI
Gui, Diag:Add, Text, x24 y124 w440 h68, % "•  Version, time fished and catches`n•  For each rod: fights, time on the fish, how fights ended`n•  Problems it hit, and recordings of lost fights (bar and fish positions)`n•  Screen size, Windows version and the main settings"
Gui, Diag:Font, s8 Bold c%ColorAccent%, Segoe UI
Gui, Diag:Add, Text, x24 y202 w440 h16, FULL ALSO SENDS
Gui, Diag:Font, s10 Norm c%ColorText%, Segoe UI
Gui, Diag:Add, Text, x24 y222 w440 h56, % "•  The end of BlueFisch's log when something goes wrong (names removed)`n•  A picture of just the minigame bar when a rod can't be played"
Gui, Diag:Font, s9 Norm c%ColorMuted%, Segoe UI
Gui, Diag:Add, Text, x24 y288 w440 h20, Never your Roblox name, files or chat. A random ID stands in for you.
Gui, Diag:Font, s10 Norm c%ColorText%, Segoe UI
Gui, Diag:Add, Radio, x24 y324 w150 h22 vDiagPick Checked, Full (recommended)
Gui, Diag:Add, Radio, x184 y324 w80 h22, Basic
Gui, Diag:Add, Radio, x274 y324 w60 h22, Off
Gui, Diag:Font, s10 Bold, Segoe UI
Gui, Diag:Add, Button, x364 y318 w100 h32 Default gDiagOk, OK
Gui, Diag:Font, s9 Norm c%ColorMuted%, Segoe UI
Gui, Diag:Add, Text, x24 y366 w440 h20, Change it any time: General > Help improve BlueFisch.
Gui, Diag:Show, w488 h400
return

DiagOk:
Gui, Diag:Submit
; the radios are Full, Basic, Off in that order
BfDiagApply((DiagPick = 1) ? 2 : (DiagPick = 2) ? 1 : 0, true)
DiagGuiClose:
DiagGuiEscape:
Gui, Diag:Destroy
if (hBfDiagDdl)
	GuiControl, 1:Choose, %hBfDiagDdl%, % BfDiag + 1
BfLog("Diagnostic data: " . ((BfDiag = 2) ? "Full" : (BfDiag = 1) ? "Basic" : "Off"))
return

BfTelChanged:
GuiControlGet, BfDiagV, 1:, BfDiagChoice
GuiControlGet, BfTelNickV, 1:, BfTelNickIn
if (BfDiagV >= 1 and BfDiagV - 1 != BfDiag)
	BfDiagApply(BfDiagV - 1, true)
BfTelNick := BfTelCleanNick(BfTelNickV)
IniWrite, %BfTelNick%, %SettingsFile%, GUI, StatsNickname
return

BfTelShow:
BfTelLast := DataDir . "\Logs\telemetry-last.json"
if (FileExist(BfTelLast))
	Run, notepad.exe "%BfTelLast%"
else
	MsgBox, 0x40040, BlueFisch - help improve the program, Nothing has been sent from this PC yet.`n`nWhen it is on, each report holds: version, minutes, catches per method, per rod (name, enchantments, fights, time on the fish, how fights ended), counted problems, fish names missing from the list, screen size, DPI, Windows version and the main settings. A lost fight also sends its recording (bar, fish and note positions; at most 5 a session).`n`nThe last one sent is kept in Documents\BlueFisch\Logs\telemetry-last.json.
return

BfTuneKey() {
	global WhiteBarSize, FishBarLeft, FishBarRight, BfRodName
	span := FishBarRight - FishBarLeft
	if (span <= 0 or WhiteBarSize <= 0)
		return ""
	BfTuneMigrate()
	; one entry per rod read from the hotbar; when the rod could not be read, one per 10 % of bar width
	if (BfRodName != "")
		return "rod_" . BfKey(BfRodName)
	return "unknown_w" . Round(WhiteBarSize / span * 10) * 10
}

; Tuning.ini from 1.6 / 1.7.0 kept one entry per measured bar width ("None_w26", "None_w4", ...),
;   which split one rod into many. Once: entries for the same rod (or the same 10 % of bar width
;   when the rod is unknown) are folded into one, keeping the one with the most fights.
BfTuneMigrate() {
	global DataDir
	static done := false
	if (done)
		return
	done := true
	f := DataDir . "\Tuning.ini"
	if (!FileExist(f))
		return
	IniRead, ver, %f%, _meta, Version, 1
	if (ver >= 2)
		return
	IniRead, secs, %f%
	best := {}
	Loop, Parse, secs, `n, `r
		{
		sec := A_LoopField
		if (sec = "" or SubStr(sec, 1, 1) = "_" or SubStr(sec, 1, 5) = "cast_" or SubStr(sec, 1, 4) = "rod_" or SubStr(sec, 1, 9) = "unknown_w")
			continue
		if (!RegExMatch(sec, "_w(\d+)$", m))
			continue
		IniRead, nm, %f%, %sec%, Name, %A_Space%
		IniRead, bp, %f%, %sec%, BarPct, %A_Space%
		if (bp = "")
			bp := m1 * 2
		if (nm != "" and SubStr(nm, 1, 11) != "Unknown rod")
			nk := "rod_" . BfKey(nm)
		else
			nk := "unknown_w" . Round(bp / 10) * 10
		IniRead, fights, %f%, %sec%, Fights, 0
		if (!best.HasKey(nk) or fights + 0 > best[nk].fights)
			best[nk] := {sec: sec, fights: fights + 0, nm: nm, bp: bp}
		}
	moved := 0
	for nk, b in best
		{
		IniRead, body, %f%, % b.sec
		IniRead, have, %f%, %nk%, Seen, 0
		if (have = 1)
			continue
		IniWrite, %body%, %f%, %nk%
		IniWrite, % (b.nm != "" and SubStr(b.nm, 1, 11) != "Unknown rod") ? b.nm : "Unknown rod", %f%, %nk%, Name
		IniWrite, % b.bp, %f%, %nk%, BarPct
		moved += 1
		}
	n := 0
	Loop, Parse, secs, `n, `r
		{
		sec := A_LoopField
		if (sec = "" or SubStr(sec, 1, 1) = "_" or SubStr(sec, 1, 5) = "cast_" or SubStr(sec, 1, 4) = "rod_" or SubStr(sec, 1, 9) = "unknown_w")
			continue
		if (RegExMatch(sec, "_w\d+$"))
			{
			IniDelete, %f%, %sec%
			n += 1
			}
		}
	IniWrite, 2, %f%, _meta, Version
	if (n)
		BfLog("Self-tune: folded " . n . " old per-width entries into " . moved)
}

; a stored tuning value, or the fallback when it is missing, not a number or out of range
BfTuneNum(v, fallback, lo, hi) {
	if v is not number
		return fallback
	v += 0
	return (v < lo or v > hi) ? fallback : v
}

; fight start: pick this rod's values (or start it from a preset / the profile's), new rod => relearn colours
BfTuneStart() {
	global BfTuneOn, ControlMode, SpecialRod, Kp, Kd, StoppingDistanceMultiplier, DataDir
	global BfTuneKeyNow, BfTuneActive, BfTrkN, BfTrkIn, BfTrkSlip, BfTrkOutRun, BfProfKp, BfProfKd, BfProfSd, BfTuneLastKey
	global BfCalibDone, BfCalibTries, BfTuneUseCand, BfRodName, BfRodEnch, BfRodPresets, WhiteBarSize, FishBarLeft, FishBarRight
	BfTrkN := 0
	BfTrkIn := 0
	BfTrkSlip := 0
	BfTrkOutRun := 0
	if (!BfTuneActive)
		{
		BfProfKp := Kp
		BfProfKd := Kd
		BfProfSd := StoppingDistanceMultiplier
		}
	BfTuneActive := false
	; every rod is tuned (special rods too: their steering uses the same Kp / Kd / stopping
	;   distance); only Manual control has nothing to tune
	if (!BfTuneOn or ControlMode = "Manual")
		return
	key := BfTuneKey()
	if (key = "")
		return
	f := DataDir . "\Tuning.ini"
	IniRead, seen, %f%, %key%, Seen, 0
	span := FishBarRight - FishBarLeft
	adopted := ""
	if (seen != 1 and SubStr(key, 1, 4) = "rod_" and span > 0)
		{
		; the rod was fished before while its name could not be read: same bar width, so most
		;   likely this rod - its tuning carries over (exact width first, then the neighbours)
		b0 := Round(WhiteBarSize / span * 10) * 10
		for i, bk in [b0, b0 - 10, b0 + 10]
			{
			IniRead, us, %f%, unknown_w%bk%, Seen, 0
			if (us = 1)
				{
				adopted := "unknown_w" . bk
				break
				}
			}
		}
	if (adopted != "")
		{
		IniRead, body, %f%, %adopted%
		IniWrite, %body%, %f%, %key%
		IniDelete, %f%, %adopted%
		IniRead, uf, %f%, %key%, Fights, 0
		BfLog("Self-tune: the unknown rod at bar ~" . SubStr(adopted, 10) . "% is " . BfRodName . " - " . uf . " fights of tuning carried over")
		BfToast("Recognised " . BfRodName . " - its earlier tuning carries over", "ok", 4500)
		}
	else if (seen != 1)
		{
		kp := BfProfKp, kd := BfProfKd, sd := BfProfSd, from := "the profile's values"
		pk := BfKey(BfRodName)
		cv := BfCommFor(BfRodName, BfRodEnch, ControlMode, SpecialRod, (span > 0) ? WhiteBarSize * 100 / span : 0, cFrom)
		if (IsObject(cv))
			kp := cv[1], kd := cv[2], sd := cv[3], from := cFrom . " (" . cv[4] . " fights, " . cv[5] . " players)"
		else if (BfRodName != "" and IsObject(BfRodPresets) and BfRodPresets.HasKey("k" . pk))
			{
			pr := BfRodPresets["k" . pk]
			kp := pr[1], kd := pr[2], sd := pr[3], from := "the shared preset for this rod"
			}
		IniWrite, 1, %f%, %key%, Seen
		IniWrite, %kp%, %f%, %key%, Kp
		IniWrite, %kd%, %f%, %key%, Kd
		IniWrite, %sd%, %f%, %key%, Sd
		BfLog("Self-tune: new rod " . key . " - starting from " . from)
		BfToast("New rod - BlueFisch will tune itself to it", "info", 4000)
		}
	; what the Autotuning page shows
	span := FishBarRight - FishBarLeft
	IniWrite, % (BfRodName != "" ? BfRodName : "Unknown rod"), %f%, %key%, Name
	IniWrite, %BfRodEnch%, %f%, %key%, Ench
	IniWrite, % (span > 0 ? Round(WhiteBarSize * 100 / span) : 0), %f%, %key%, BarPct
	IniWrite, %BfProfKp%, %f%, %key%, ProfKp
	IniWrite, %BfProfKd%, %f%, %key%, ProfKd
	IniWrite, %BfProfSd%, %f%, %key%, ProfSd
	if (key != BfTuneLastKey and BfTuneLastKey != "")
		{
		BfCalibDone := false
		BfCalibTries := 0
		}
	BfTuneLastKey := key
	IniRead, cOn, %f%, %key%, CandOn, 0
	sec := (cOn = 1) ? "c" : ""
	IniRead, kp, %f%, %key%, %sec%Kp, %BfProfKp%
	IniRead, kd, %f%, %key%, %sec%Kd, %BfProfKd%
	IniRead, sd, %f%, %key%, %sec%Sd, %BfProfSd%
	; a damaged or hand-edited Tuning.ini never gets to steer: anything odd falls back to the profile
	Kp := BfTuneNum(kp, BfProfKp, 0.05, 2), Kd := BfTuneNum(kd, BfProfKd, 0, 2), StoppingDistanceMultiplier := BfTuneNum(sd, BfProfSd, 0.2, 10)
	BfTuneKeyNow := key
	BfTuneUseCand := (cOn = 1)
	BfTuneActive := true
}

; Twiddle (coordinate descent with adaptive steps), the standard way to tune PD steering by trial:
;   try one value + step over 3 fights; keep it if it beats the average by half a point (step x1.25),
;   else try - step; if both lose, shrink that step (x0.6) and move on to the next value.
BfTuneFinish(why) {
	global BfTuneActive, BfTuneKeyNow, BfTrkN, BfTrkIn, BfTrkSlip, DataDir, Kp, Kd, StoppingDistanceMultiplier
	global BfProfKp, BfProfKd, BfProfSd, SpecialRod, BfPnLand, BfPnCatch, BfWatch, BfPnMinProg
	static names := ["Kp", "Kd", "Sd"], d0 := [0.05, 0.05, 0.3], dMin := [0.01, 0.01, 0.05], dMax := [0.2, 0.2, 1.0]
	static lo := [0.15, 0.05, 1.0], hi := [1.2, 1.0, 6.0]
	if (!BfTuneActive)
		return
	BfTuneActive := false
	Kp := BfProfKp, Kd := BfProfKd, StoppingDistanceMultiplier := BfProfSd
	if (BfTrkN < 60 or why = "forcereset" or why = "stopped" or BfWatch)
		return
	; time on the fish, less 4 points for each time it slipped out: a perfect catch (never out)
	;   is what is aimed for, so one fight with a slip scores clearly below a clean one
	onFish := BfTrkIn / BfTrkN
	score := Max(0, onFish - 0.04 * BfTrkSlip)
	; Pinions Aria: catching the notes is what counts (80 %), the rest is how much progress the
	;   fight kept in hand (its lowest point, 30 % or more = full marks) - not time on the fish
	if (SpecialRod = "Pinions Aria" and BfPnLand >= 1)
		score := 0.8 * (BfPnCatch / BfPnLand) + 0.2 * ((BfPnMinProg >= 0) ? Min(1, BfPnMinProg / 0.30) : 0.5)
	key := BfTuneKeyNow
	f := DataDir . "\Tuning.ini"
	IniRead, n, %f%, %key%, Fights, 0
	IniRead, base, %f%, %key%, Score, 0
	IniRead, cOn, %f%, %key%, CandOn, 0
	; scores from before slips counted (2.4.3) aren't comparable: this fight starts the average again
	IniRead, sv, %f%, %key%, ScoreV, 1
	fresh := (sv < 2)
	if (fresh)
		{
		cOn := 0
		IniWrite, 0, %f%, %key%, CandOn
		IniWrite, 2, %f%, %key%, ScoreV
		}
	IniRead, pi, %f%, %key%, TwP, 0
	IniRead, ph, %f%, %key%, TwPh, 0
	d := []
	for i, nm in names
		{
		IniRead, v, %f%, %key%, d%nm%, % d0[i]
		d.Push(v + 0)
		}
	n += 1
	IniWrite, %n%, %f%, %key%, Fights
	; score history for the graph (last 40 fights)
	IniRead, hist, %f%, %key%, Hist, %A_Space%
	hist := Trim(hist . "," . Round(score * 100), ", ")
	while (StrSplit(hist, ",").MaxIndex() > 40)
		hist := SubStr(hist, InStr(hist, ",") + 1)
	IniWrite, %hist%, %f%, %key%, Hist
	idx := Mod(pi, 3) + 1
	if (cOn = 1)
		{
		IniRead, cSum, %f%, %key%, CandSum, 0
		IniRead, cN, %f%, %key%, CandN, 0
		cSum += score
		cN += 1
		if (cN < 3)
			{
			IniWrite, %cSum%, %f%, %key%, CandSum
			IniWrite, %cN%, %f%, %key%, CandN
			return
			}
		avg := cSum / cN
		IniWrite, 0, %f%, %key%, CandOn
		if (avg > base + 0.005)
			{
			for i, k in names
				{
				IniRead, v, %f%, %key%, c%k%, 0
				IniWrite, %v%, %f%, %key%, %k%
				}
			BfLog("Self-tune " . key . ": kept " . names[idx] . " " . (ph ? "-" : "+") . d[idx] . " (score " . Round(base * 100) . " -> " . Round(avg * 100) . ")")
			BfToast("Steering improved for this rod (score " . Round(avg * 100) . ")", "ok", 4000)
			; a winning 3-fight average is a little lucky: meet it half-way (tested in simulation)
			base := (base + avg) / 2
			d[idx] := Min(dMax[idx], d[idx] * 1.25)
			pi += 1, ph := 0
			}
		else if (ph = 0)
			{
			BfLog("Self-tune " . key . ": " . names[idx] . " +" . d[idx] . " did not help (score " . Round(avg * 100) . " vs " . Round(base * 100) . ") - trying it lower")
			ph := 1
			}
		else
			{
			BfLog("Self-tune " . key . ": " . names[idx] . " -" . d[idx] . " did not help either - smaller steps for it")
			d[idx] := Max(dMin[idx], d[idx] * 0.6)
			pi += 1, ph := 0
			}
		IniWrite, % Round(base, 3), %f%, %key%, Score
		}
	else
		{
		base := (n <= 1 or fresh) ? score : base * 0.7 + score * 0.3
		IniWrite, % Round(base, 3), %f%, %key%, Score
		BfLog("Self-tune " . key . ": fight scored " . Round(score * 100) . " (" . Round(onFish * 100) . "% on the fish, " . BfTrkSlip . " slip" . (BfTrkSlip = 1 ? "" : "s") . "; average " . Round(base * 100) . ")")
		}
	; settled: every step at its smallest; a clear drop later starts the search again
	settled := true
	for i, v in d
		if (v > dMin[i] * 1.01)
			settled := false
	if (settled and base < 0.85)
		{
		for i, v in d0
			d[i] := v
		settled := false
		}
	for i, nm in names
		IniWrite, % Round(d[i], 3), %f%, %key%, d%nm%
	IniWrite, %pi%, %f%, %key%, TwP
	IniWrite, %ph%, %f%, %key%, TwPh
	if (n < 2 or base >= 0.97 or settled)
		return
	; next trial
	IniRead, kp, %f%, %key%, Kp, %BfProfKp%
	IniRead, kd, %f%, %key%, Kd, %BfProfKd%
	IniRead, sd, %f%, %key%, Sd, %BfProfSd%
	v := [kp + 0, kd + 0, sd + 0]
	Loop, 3
		{
		idx := Mod(pi, 3) + 1
		nv := v[idx] + (ph ? -1 : 1) * d[idx]
		nv := Max(lo[idx], Min(hi[idx], nv))
		if (Abs(nv - v[idx]) > 0.0001)
			break
		; at its limit: try the other direction, or the next value
		if (ph = 0)
			ph := 1
		else
			pi += 1, ph := 0
		}
	v[idx] := nv
	IniWrite, %pi%, %f%, %key%, TwP
	IniWrite, %ph%, %f%, %key%, TwPh
	IniWrite, % Round(v[1], 3), %f%, %key%, cKp
	IniWrite, % Round(v[2], 3), %f%, %key%, cKd
	IniWrite, % Round(v[3], 2), %f%, %key%, cSd
	IniWrite, 0, %f%, %key%, CandSum
	IniWrite, 0, %f%, %key%, CandN
	IniWrite, 1, %f%, %key%, CandOn
}

; share codes: "BFT1|Rod name|Kp|Kd|Sd" - copy one from the Autotuning page, paste one to use it
BfTuneCode(key) {
	global DataDir
	f := DataDir . "\Tuning.ini"
	IniRead, nm, %f%, %key%, Name, %A_Space%
	IniRead, kp, %f%, %key%, Kp, 0
	IniRead, kd, %f%, %key%, Kd, 0
	IniRead, sd, %f%, %key%, Sd, 0
	return "BFT1|" . nm . "|" . kp . "|" . kd . "|" . sd
}

BfTuneReset:
FileDelete, %DataDir%\Tuning.ini
BfTuneLastKey := ""
BfLog("Self-tune: learned tuning reset")
BfToast("Learned tuning cleared - rods start from your profile again", "ok")
return

;----------------------------------------------------------------------------------------------------
;   Switching method while running. The hotkeys only ask for a switch; the fishing loops take it
;   at a safe moment (between catches, never in the middle of a minigame).

PanelToggle:
if (BfTyping())
	{
	BfPassKey()
	return
	}
PnlHidden := !PnlHidden
PnlWake()
return

SwitchToRod:
if (BfTyping())
	{
	BfPassKey()
	return
	}
if (!BfKeyFresh())
	return
SwitchRequest("Rod")
return
SwitchToSpear:
if (BfTyping())
	{
	BfPassKey()
	return
	}
if (!BfKeyFresh())
	return
SwitchRequest("Spear")
return
SwitchToHarpoon:
if (BfTyping())
	{
	BfPassKey()
	return
	}
if (!BfKeyFresh())
	return
SwitchRequest("Harpoon")
return

; A key held down repeats, and only the press should count: start/stop runs in two threads at
;   once (one is the fishing, the other stops it), so a held F1's repeats started, stopped,
;   started... fishing, and a held F5 / F6 asked for the switch over and over. Once a key has
;   been taken, its next ones are ignored until it is let go (BfKeysRelease watches for that).
BfKeyFresh() {
	global BfKeysHeld
	k := RegExReplace(A_ThisHotkey, "^[$~*^!+#<>]+")
	if (!IsObject(BfKeysHeld))
		BfKeysHeld := {}
	if (BfKeysHeld.HasKey(k))
		return false
	BfKeysHeld[k] := 1
	SetTimer, BfKeysRelease, 30
	return true
}

BfKeysRelease:
for BfKrK in BfKeysHeld.Clone()
	if (!GetKeyState(BfKrK, "P"))
		BfKeysHeld.Delete(BfKrK)
if (!BfKeysHeld.Count())
	SetTimer, BfKeysRelease, Off
return

; Start/Stop, Reload, Exit and the switch keys only fire while Roblox is the active window,
; so typing those letters anywhere else works normally and never starts the macro.
BfHotkey(k, lbl, opts) {
	if (k = "")
		return
	Hotkey, IfWinActive, ahk_group BfRoblox
	if (lbl = "")
		Hotkey, % "$" . k, , % opts . " UseErrorLevel"
	else
		Hotkey, % "$" . k, % lbl, % opts . " UseErrorLevel"
	Hotkey, IfWinActive
}

SwitchRequest(m) {
	global MacroRunning, FishingMethod, SwitchPending
	if (!MacroRunning)
		{
		SwitchPending := ""
		ApplyMethod(m)
		PnlWake()
		return
		}
	SwitchPending := (m = FishingMethod) ? "" : m
	PnlWake()
}

ApplyMethod(m) {
	global FishingMethod, ActiveProfileFile
	FishingMethod := m
	IniWrite, %m%, %ActiveProfileFile%, Spear, FishingMethod
	GuiControl, 1:ChooseString, FishingMethod, %m%
	PnlKick()
}

MethodSwitch:
BfLog("Switching method to " . SwitchPending)
if (SwitchPending != "")
	BfToast("Switched to " . SwitchPending)
send {lbutton up}
send {rbutton up}
PrecisionDown := false
MgInPlay := false
settimer, NavigationShakeFailsafe, off
settimer, BarCalculationFailsafe, off
gosub, HideHud
SwNew := SwitchPending
SwitchPending := ""
if (SwNew = "")
	goto RestartMacro
ApplyMethod(SwNew)
Loop, 8
	Tip(A_Index + 7, "")
Tip(7, "Current Task: Switching to " . SwNew)
if (SwNew = "Rod" and RodSlotKey != "")
	ForceReEquip := true
if (SwNew = "Rod")
	BfRodNeedDetect := true
sleep 300
goto RestartMacro
KeeperRun:

KbBusy := true
SetBatchLines, -1
KbLastResult := ""
KbStatus := "opening"
KbRecharged := 0
MouseGetPos, KbSaveX, KbSaveY
send {lbutton up}
send {rbutton up}
Tip(7, "Current Task: Keeperbound Recharge")

if (KeeperRelicKey = "")
	{
	KbLastResult := "no relic key set"
	goto KeeperBail
	}
if (RobloxHwnd)
	{
	WinActivate, ahk_id %RobloxHwnd%
	WinWaitActive, ahk_id %RobloxHwnd%, , 3
	sleep 300
	}

gosub, KeeperClearDialog

KbWant := Round(KeeperRecharges)
if (KbWant < 1)
	KbWant := 1
if (KbWant > 20)
	KbWant := 20

KbManual := (KbSpot("enchant", KbEx, KbEy) and KbSpot("confirm", KbCx, KbCy))
KbStatus := "recharging"

if (KbManual)
	{
	Tip(8, "Action: Open Inventory")
	KbKey(KeeperInvKey)
	sleep %KeeperOpenDelay%

	Tip(8, "Action: Equip Relic")
	KbKey(KeeperRelicKey)
	sleep %KeeperStepDelay%

	KbI := 0
	while (KbI < KbWant and MacroRunning)
		{
		KbI++
		Tip(8, "Action: Enchant Rod")
		KbTapSaved(KbEx, KbEy)
		sleep %KeeperStepDelay%
		Tip(8, "Action: Confirm")
		KbTapSaved(KbCx, KbCy)
		sleep %KeeperStepDelay%
		KbRecharged++
		if (KbI < KbWant)
			sleep %KeeperBetweenDelay%
		}
	KbLastResult := "pressed " . KbRecharged . " of " . KbWant
	goto KeeperBail
	}

; ---- no saved positions: find the buttons instead ------------------------------------------
Tip(8, "Action: Open Inventory")
if (!KbWaitFor("enchant", KbEx, KbEy, 700))
	{
	KbKey(KeeperInvKey)
	if (!KbWaitFor("enchant", KbEx, KbEy, KeeperOpenDelay + 3000))
		{
		KbKey(KeeperInvKey)
		if (!KbWaitFor("enchant", KbEx, KbEy, KeeperOpenDelay + 3000))
			{
			KbLastResult := "could not open the inventory"
			goto KeeperBail
			}
		}
	}

Tip(8, "Action: Equip Relic")
KbKey(KeeperRelicKey)
sleep %KeeperStepDelay%

KbGuard := 0
Loop
	{
	KbGuard++
	if (KbGuard > 24 or !MacroRunning or KbRecharged >= KbWant)
		break
	Tip(8, "Action: Enchant Rod")
	KbTap(KbEx, KbEy)
	if (!KbWaitFor("confirm", KbCx, KbCy, 3500))
		{
		KbLastResult := "Enchant Rod did nothing - try setting the button positions"
		break
		}
	sleep 300
	Tip(8, "Action: Confirm")
	KbTap(KbCx, KbCy)
	sleep %KeeperStepDelay%
	if (!KbGone("confirm", 3000))
		gosub, KeeperClearDialog
	KbRecharged++
	KbLastResult := ""
	if (KbRecharged < KbWant)
		sleep %KeeperBetweenDelay%
	}
if (KbLastResult != "")
	KbLastResult := "recharged " . KbRecharged . " of " . KbWant . " - " . KbLastResult
else
	KbLastResult := "recharged " . KbRecharged . " of " . KbWant

KeeperBail:
gosub, KeeperClearDialog
Tip(8, "Action: Close Inventory")
KbGuard := 0
while (KbGuard < 4)
	{
	KbGuard++
	if (KbGone("enchant", 1200))
		break
	KbKey(KeeperInvKey)
	sleep %KeeperOpenDelay%
	}
if (!KbGone("enchant", 1200))
	KbLastResult .= " (inventory still open)"

Tip(8, "Action: Select Rod")
sleep 300
ForceReEquip := true
MouseMove, KbSaveX, KbSaveY
Tip(8, "")
KbStatus := (KbRecharged > 0) ? "done" : "failed"
WhEvent("keeper", ((KbStatus = "done") ? "Done: " : "Failed: ") . KbLastResult)
KbCatches := 0
KbBusy := false
SetBatchLines, -1
return

;====================================================================================================;

KeeperClearDialog:
KbClr := 0
while (KbClr < 4 and KbFind("confirm", KbCx, KbCy))
	{
	KbClr++
	if (KbFind("confirm", KbRx, KbRy, "red"))
		KbTap(KbRx, KbRy)
	else
		break
	sleep 900
	}
return

;====================================================================================================;

AquariumRun:

AqBusy := true
SetBatchLines, -1
AqBuys := 0
AqUses := 0
AqUseOnly := false
AqHoverOk := false
AqLastResult := ""
AqStatus := "opening"
MouseGetPos, AqSaveX, AqSaveY
send {lbutton up}
send {rbutton up}
Tip(7, "Current Task: Auto Aquarium")
Tip(8, "Action: Open Aquariums")

if (RobloxHwnd)
	{
	WinActivate, ahk_id %RobloxHwnd%
	WinWaitActive, ahk_id %RobloxHwnd%, , 3
	sleep 350
	}

if (!AqPanelSure())
	{
	AqTap(AqNavX, AqNavY)
	AqWaitPanel(1)
	}
if (!AqPanelSure())
	AqRecoverRow()
if (!AqPanelSure())
	{
	AqLastResult := "could not find the fish food panel"
	AqStatus := "failed"
	WhEvent("aquarium", "Failed: " . AqLastResult)
	MouseMove, AqSaveX, AqSaveY
	Tip(8, "")
	AqNextTick := A_TickCount + (Round(AquariumEveryMin) * 60000)
	AqBusy := false
	SetBatchLines, -1
	return
	}

AqStatus := "feeding"
AqCap := Round(AquariumFoodCount)
if (AqCap < 10)
	AqCap := 10

Tip(8, "Action: Scroll To Start")
AqMeasurePitch()

AqUseOnly := false
gosub, AquariumSweep

if (AqBuys > 0 and MacroRunning)
	{
	Tip(8, "Action: Use New Fish Food")
	AqUseOnly := true
	gosub, AquariumSweep
	}

Tip(8, "Action: Back To Start")
AqScrollHome()

AqLastResult := "bought " . AqBuys . ", used " . AqUses
AqStatus := "done"

AquariumClose:
Tip(8, "Action: Close Aquariums")
if (AqPanelSure())
	{
	AqTap(AqNavX, AqNavY)
	AqWaitPanel(0)
	}
MouseMove, AqSaveX, AqSaveY
Tip(8, "")
AqNextTick := A_TickCount + (Round(AquariumEveryMin) * 60000)
if (AqStatus = "done")
	WhEvent("aquarium", "Done: " . AqLastResult)
else
	WhEvent("aquarium", "Stopped: " . ((AqLastResult != "") ? AqLastResult : AqStatus))
AqBusy := false
SetBatchLines, -1
return

;====================================================================================================;

;====================================================================================================;

AquariumSweep:
AqDone := 0
AqHitShop := false
AqScrollHome()

AqShiftAcc := 0
AqSeenMax := -999999
AqHalf := AqCardPitch // 2
if (AqHalf < 20)
	AqHalf := 20
AqStep := 1
AqStall := 0
AqGuard := 0
AqScan()
Loop
	{
	AqGuard++
	if (AqGuard > 60 or !MacroRunning or AqDone >= AqCap)
		break
	gosub, AquariumHandleNew
	if (AqHitShop)
		break
	AqPrevLeft := AqLeftX()
	AqOldX := []
	AqOldN := AqBtnN
	AqI := 1
	while (AqI <= AqOldN)
		{
		AqOldX.Push(AqBtnCX[AqI])
		AqI++
		}
	Tip(8, "Action: Next Fish Food")
	if (!AqWheel(AqStep, 1))
		break
	if (AqScan() < 1)
		{
		AqBack := 0
		while (AqBack < AqStep + 3)
			{
			AqBack++
			if (!AqWheel(1, -1))
				break
			if (AqScan() >= 1)
				break
			}
		if (AqBtnN >= 1)
			{
			AqShiftAcc := AqShiftAcc + AqShiftBetween(AqOldX, AqOldN, AqBtnCX, AqBtnN, AqCardPitch)
			gosub, AquariumHandleNew
			}
		break
		}
	if (AqLeftX() = AqPrevLeft)
		{
		AqStall++
		if (AqStall >= 5)
			break
		}
	else
		AqStall := 0
	AqMoved := AqShiftBetween(AqOldX, AqOldN, AqBtnCX, AqBtnN, AqCardPitch)
	AqShiftAcc := AqShiftAcc + AqMoved
	}
return

;====================================================================================================;

AquariumHandleNew:
AqLstN := AqBtnN
AqLstX := []
AqLstY := []
AqLstK := []
AqI := 1
while (AqI <= AqLstN)
	{
	AqLstX.Push(AqBtnCX[AqI])
	AqLstY.Push(AqBtnCY[AqI])
	AqLstK.Push(AqBtnKind[AqI])
	AqI++
	}

AqI := 1
while (AqI <= AqLstN)
	{
	if (!MacroRunning or AqDone >= AqCap)
		break
	AqCx := AqLstX[AqI]
	AqCy := AqLstY[AqI]
	AqKind := AqLstK[AqI]
	AqContentX := AqCx + AqShiftAcc
	if (AqContentX <= AqSeenMax + AqHalf)
		{
		AqI++
		continue
		}
	AqSeenMax := AqContentX
	if (AqKind = "buy" and AqUseOnly)
		{
		AqHitShop := true
		break
		}
	if (AqKind = "buy" and AqBuys >= AquariumMaxBuys)
		{
		AqI++
		continue
		}
	AqDone++
	if (AqKind = "buy")
		{
		Tip(8, "Action: Buy Fish Food")
		AqBuys++
		}
	else
		{
		Tip(8, "Action: Use Fish Food")
		AqUses++
		}
	AqTap(AqCx, AqCy)
	sleep %AquariumStepDelay%
	AqScan()
	AqI++
	}
AqScan()
return

;====================================================================================================;

StopSweep:
StopSweepTicks++
Loop, 10
	Tip(A_Index + 6, "")
gosub, HideHud
if (StopSweepTicks >= 60)
	{
	settimer, StopSweep, off
	gosub, RefreshHints
	}
return

;====================================================================================================;

Idle:

send {lbutton up}
send {rbutton up}
DuoRun := false
PrecisionDown := false
AqBusy := false
KbBusy := false
MacroPreview := false
MgInPlay := false
BfTuneFinish("stopped")
BfPhysSave()
BfRecEnd("stopped")
BfRodUnapply()
BfRuntimeRunning(false)
if (HiResOn)
	{
	DllCall("winmm\timeEndPeriod", "UInt", 1)
	HiResOn := false
	}
if (SwitchPending != "")
	{
	ApplyMethod(SwitchPending)
	SwitchPending := ""
	}
settimer, WhTick, off
SetTimer, BfTelBeat, Off
SetTimer, BfTelEarly, Off
if (WhStartTick)
	{
	BfTelSend("stop")
	WhEvent("stop")
	}
WhStartTick := 0
settimer, runtime, off
settimer, FocusGuard, off
settimer, BfWatchdog, off
settimer, NavigationShakeFailsafe, off
settimer, BarCalculationFailsafe, off

GuiControl, 1:, StartStopDisplay, ▶ Start
gosub, RefreshRunChip

send {lbutton up}
send {rbutton up}
if GetKeyState("Shift")
	send {shift up}

Tip(6, "")
Tip(7, "")
Tip(8, "")
Tip(9, "")
Tip(10, "")
Tip(11, "")
Tip(12, "")
Tip(13, "")
Tip(14, "")
Tip(15, "")
Tip(16, "")
gosub, HideHud
gosub, RefreshHints

return

;====================================================================================================;

RefreshHints:
if (DetTesting)
	return
if (MacroRunning)
	{
	Tip(4, "Press """ . StartStopKey . """ to Stop")
	Tip(5, "Press """ . ReloadKey . """ to Reload")
	Tip(6, "")
	}
else
	{
	Tip(4, "Press """ . StartStopKey . """ to Start")
	Tip(5, "Press """ . ReloadKey . """ to Reload")
	Tip(6, "Press """ . ExitKey . """ for the menu")
	}
return

;====================================================================================================;

EnsureConfigFiles:

if !InStr(FileExist(ProfilesDir), "D")
	FileCreateDir, %ProfilesDir%

if !FileExist(DefaultProfileFile)
	gosub, BuildDefaultProfile

if !FileExist(SettingsFile)
	{
	IniWrite, Default, %SettingsFile%, Profiles, ActiveProfile
	IniWrite, F1, %SettingsFile%, Hotkeys, StartStop
	IniWrite, F2, %SettingsFile%, Hotkeys, Reload
	IniWrite, F3, %SettingsFile%, Hotkeys, Exit
	IniWrite, 0, %SettingsFile%, GUI, AlwaysOnTop
	IniWrite, 0, %SettingsFile%, GUI, KeepOpen
	IniWrite, 0, %SettingsFile%, GUI, AutoSave
	IniWrite, 0, %SettingsFile%, Meta, FirstRunDone
	}

return

;====================================================================================================;

FirstRunGate:

IniRead, FirstRunDone, %SettingsFile%, Meta, FirstRunDone, 0
if (FirstRunDone = 1)
	return

IniWrite, 1, %SettingsFile%, Meta, FirstRunDone
FirstRunDone := 1
return

;====================================================================================================;

LoadSettingsFile:

IniRead, ActiveProfile, %SettingsFile%, Profiles, ActiveProfile, Default
IniRead, TotemGlobal, %SettingsFile%, Totem, Global, 0
IniRead, StartStopKey, %SettingsFile%, Hotkeys, StartStop, F1
IniRead, ReloadKey, %SettingsFile%, Hotkeys, Reload, F2
IniRead, ExitKey, %SettingsFile%, Hotkeys, Exit, F3
; Letter keys fire while typing in any Roblox text box (the macro cannot see those), so the
; old P / O / M defaults are moved to F1 / F2 / F3 once. Keys someone picked themselves stay.
IniRead, KeysMigrated, %SettingsFile%, Meta, FKeysMigrated, 0
if (KeysMigrated != 1)
	{
	if (StartStopKey = "p")
		StartStopKey := "F1"
	if (ReloadKey = "o")
		ReloadKey := "F2"
	if (ExitKey = "m")
		ExitKey := "F3"
	IniWrite, %StartStopKey%, %SettingsFile%, Hotkeys, StartStop
	IniWrite, %ReloadKey%, %SettingsFile%, Hotkeys, Reload
	IniWrite, %ExitKey%, %SettingsFile%, Hotkeys, Exit
	IniWrite, 1, %SettingsFile%, Meta, FKeysMigrated
	}
IniRead, GuiAlwaysOnTop, %SettingsFile%, GUI, AlwaysOnTop, 0
if (GuiAlwaysOnTop != 1)
	GuiAlwaysOnTop := 0
IniRead, GuiKeepOpen, %SettingsFile%, GUI, KeepOpen, 0
if (GuiKeepOpen != 1)
	GuiKeepOpen := 0
IniRead, PnlPos, %SettingsFile%, GUI, PanelPosition, Top left
if (PnlPos != "Top left" and PnlPos != "Top right" and PnlPos != "Bottom left")
	PnlPos := "Top left"
IniRead, PnlAlpha, %SettingsFile%, GUI, PanelOpacity, 100
if PnlAlpha is not integer
	PnlAlpha := 100
if (PnlAlpha < 20 or PnlAlpha > 100)
	PnlAlpha := 100
IniRead, MgOverlayOn, %SettingsFile%, GUI, MinigameOverlay, 1
MgOverlayOn := (MgOverlayOn = 0) ? 0 : 1
IniRead, HiResTimer, %SettingsFile%, GUI, HighPrecisionTiming, 1
HiResTimer := (HiResTimer = 0) ? 0 : 1
IniRead, BfThemeSet, %SettingsFile%, GUI, Theme, Blue
BfThemeLoad(BfThemeSet)
IniRead, BfStopMin, %SettingsFile%, GUI, StopAfterMinutes, 0
IniRead, BfStopCatches, %SettingsFile%, GUI, StopAfterCatches, 0
if BfStopMin is not integer
	BfStopMin := 0
if BfStopCatches is not integer
	BfStopCatches := 0
BfVersionLoad()
BfDataLoad()
BfAlertsLoad()
BfTelInit()
BfCommLoad()
SetTimer, BfCommFetch, -45000
SetTimer, BfTelAsk, -8000
if (A_Args[1] != "/resume")
	SetTimer, BfWhatsNew, -5000
SetTimer, BfTelFlush, -90000
BfUpdateReady := false
IniRead, BfAutoCalibOn, %SettingsFile%, GUI, AutoCalibrate, 1
IniRead, BfTuneOn, %SettingsFile%, GUI, SelfTune, 1
BfTuneOn := (BfTuneOn = 0) ? 0 : 1
IniRead, BfOcrOn, %SettingsFile%, GUI, ReadCatchText, 1
IniRead, BfSmartOn, %SettingsFile%, GUI, SmartSteer, 0
BfSmartOn := (BfSmartOn = 1) ? 1 : 0
BfOcrOn := (BfOcrOn = 0) ? 0 : 1
; BlueFisch closed in the middle of reading text last time: leave it off this time
IniRead, BfOcrCrashed, %SettingsFile%, GUI, OcrInProgress, 0
if (BfOcrCrashed = 1)
	{
	BfOcrOn := 0
	IniWrite, 0, %SettingsFile%, GUI, ReadCatchText
	IniWrite, 0, %SettingsFile%, GUI, OcrInProgress
	}
BfTuneActive := false
BfTuneLastKey := ""
BfPendingCard := ""
BfAutoCalibOn := (BfAutoCalibOn = 0) ? 0 : 1
IniRead, BfWatchSec, %SettingsFile%, GUI, WatchdogSeconds, 240
if BfWatchSec is not integer
	BfWatchSec := 240
if (BfWatchSec < 60)
	BfWatchSec := 60
BfWatchT := 0
BfWatchKicks := 0
BfCalibDone := false
BfCalibTries := 0
BfCalibLog := ""
BfFightT := 0
HiResOn := false
PnlHidden := false
IniRead, TipClassic, %SettingsFile%, GUI, ClassicTips, 0
if (TipClassic != 1)
	TipClassic := 0
IniRead, GuiAutoSave, %SettingsFile%, GUI, AutoSave, 0
if (GuiAutoSave != 1)
	GuiAutoSave := 0
IniRead, ReadThisAccepted, %SettingsFile%, GUI, ReadThisAccepted, 0
if (ReadThisAccepted != 1)
	ReadThisAccepted := 0
hReadThisLockMsg := 0
IniRead, WebhookURL, %SettingsFile%, Webhook, URL, %A_Space%
if (WebhookURL = "ERROR")
	WebhookURL := ""
IniRead, WebhookOn, %SettingsFile%, Webhook, Enabled, 0
IniRead, WebhookShot, %SettingsFile%, Webhook, Screenshot, 0
IniRead, WebhookSummaryMin, %SettingsFile%, Webhook, SummaryMinutes, 10
IniRead, WebhookStallMin, %SettingsFile%, Webhook, StallMinutes, 10
IniRead, WebhookOnCatch, %SettingsFile%, Webhook, OnCatch, 0
IniRead, WebhookOnAlert, %SettingsFile%, Webhook, OnAlert, 0
if (WebhookOn != 1)
	WebhookOn := 0
if (WebhookShot != 1)
	WebhookShot := 0
if (WebhookOnCatch != 1)
	WebhookOnCatch := 0
if (WebhookOnAlert != 1)
	WebhookOnAlert := 0
if (WebhookSummaryMin < 1)
	WebhookSummaryMin := 10
if (WebhookStallMin < 1)
	WebhookStallMin := 10

ActiveProfileFile := ProfilesDir . "\" . ActiveProfile . ".ini"
if !FileExist(ActiveProfileFile)
	{
	ActiveProfile := "Default"
	ActiveProfileFile := DefaultProfileFile
	IniWrite, Default, %SettingsFile%, Profiles, ActiveProfile
	}

return

;====================================================================================================;

LoadActiveProfile:

ConfigWarnings := ""

for i, f in ProfileFields
	{
	sec := f[1]
	key := f[2]
	def := f[3]
	type := f[4]
	SrcFile := (sec = "Aquarium" or sec = "Keeper" or (TotemGlobal and sec = "Totem")) ? SettingsFile : ActiveProfileFile
	IniRead, val, %SrcFile%, %sec%, %key%, %def%
	if (val = "ERROR" and def = "")
		val := ""
	if (val = "" and def != "")
		val := def
	if (!ProfFieldOk(type, val))
		{
		ConfigWarnings .= key . "`n"
		val := def
		IniWrite, %val%, %SrcFile%, %sec%, %key%
		}
	if (type = "bool")
		val := (val = "true") ? true : false
	%key% := val
	}

if (ConfigWarnings != "")
	msgbox, 4144, BlueFisch - Config Notice, One or more settings in "%ActiveProfile%.ini" were invalid and have been reset to defaults:`n`n%ConfigWarnings%

gosub, AstraMigrateColours
gosub, RefreshControlModes

return

;====================================================================================================;

ProfFieldOk(type, ByRef val) {
	if (type = "bool")
		return (val = "true" or val = "false")
	if (type = "shakemode")
		{
		if (val = "Click")
			val := "Navigation"
		return (val = "Navigation" or val = "Disabled")
		}
	if (type = "specialrod")
		{
		if (val = "Pinion Aria")
			val := "Pinions Aria"
		; "None" became Auto (read the rod from the hotbar); Normal forces a normal rod
		if (val = "None")
			val := "Auto"
		return (val = "Auto" or val = "Normal" or val = "Pinions Aria" or val = "Requiem" or val = "Darkheart" or val = "Bellona's Waraxe" or val = "Dreambreaker" or val = "Tranquility" or val = "Noiseform" or val = "Verdant Oath" or val = "Lullaby" or val = "Castbound" or val = "Remembrance" or val = "MiguRod" or val = "Halibut Harpoon" or val = "Splitbranch Twig" or val = "Astraenus Serenade" or val = "Tryhard Rod" or val = "Thalassar's Ruin")
		}
	if (type = "remembrancemode")
		return (val = "Living" or val = "Departed")
	if (type = "controlmode")
		{
		if (val = "Classic")
			val := "Manual"
		return (val = "Manual" or val = "Precision" or val = "Lines")
		}
	if (type = "castmode")
		return (val = "Normal" or val = "Perfect")
	if (type = "method")
		return (val = "Rod" or val = "Spear" or val = "Harpoon")
	if (type = "firemode")
		return (val = "Red dot" or val = "Timed" or val = "Manual")
	if (type = "num")
		{
		if val is number
			return true
		return false
		}
	return true
}

MgShareFields() {
	global ProfileFields
	static Cached := ""
	if (IsObject(Cached))
		return Cached
	Cached := []
	for i, f in ProfileFields
		{
		if (f[1] = "Minigame" or f[1] = "Tuning" or f[2] = "FishBarColorTolerance")
			Cached.Push(f)
		}
	return Cached
}

MgShareHash(txt) {
	h := 2166136261
	Loop, Parse, txt
		{
		h := h ^ Asc(A_LoopField)
		h := (h * 16777619) & 0xFFFFFFFF
		}
	return Format("{:04X}", (h ^ (h >> 16)) & 0xFFFF)
}

MgShareSig() {
	sig := ""
	for i, f in MgShareFields()
		sig .= f[2] . ","
	return MgShareHash(sig)
}

BuildDefaultProfile:

for i, f in ProfileFields
	{
	sec := f[1]
	key := f[2]
	val := f[3]
	IniWrite, %val%, %DefaultProfileFile%, %sec%, %key%
	}

return


BuildCastHud:
CastHudIds := []
for idx, spec in [["CkA","F04747"], ["CkB","F04747"], ["CkC","FFD400"], ["CkD","FFD400"], ["CkE","22D3EE"], ["CkF","22D3EE"]]
	{
	nm := spec[1]
	cl := spec[2]
	Gui, %nm%:New, -Caption +AlwaysOnTop +ToolWindow +E0x20 +HwndhMk
	Gui, %nm%:Color, %cl%
	Gui, %nm%:Margin, 0, 0
	Gui, %nm%:Show, NoActivate Hide x0 y0 w22 h7
	CastHudIds.Push(hMk)
	}
CastHudBuilt := true
CH_LastG := -9999
CH_LastT := -9999
CH_LastB := -9999
return

ShowCastHud:
if (!CastHudBuilt)
	gosub, BuildCastHud
CH_LX := WindowLeft + PCGreenL - 28
CH_RX := WindowLeft + PCGreenR + 8
CH_LastG := -9999
CH_LastT := -9999
CH_LastB := -9999
for idx, id in CastHudIds
	DllCall("ShowWindow", "Ptr", id, "Int", 8)
return

HideCastHud:
if (!CastHudBuilt)
	return
for idx, id in CastHudIds
	DllCall("ShowWindow", "Ptr", id, "Int", 0)
return

CastHudMark(gy, wt, wb, gl, gr) {
	global CastHudBuilt, CastHudIds, WindowLeft, WindowTop, CH_LX, CH_RX, CH_LastG, CH_LastT, CH_LastB
	if (!CastHudBuilt)
		return
	lx := WindowLeft + gl - 28
	rx := WindowLeft + gr + 8
	moved := (lx != CH_LX or rx != CH_RX)
	if (moved)
		{
		CH_LX := lx
		CH_RX := rx
		}
	if (gy != CH_LastG or moved)
		{
		CH_LastG := gy
		ay := WindowTop + gy - 3
		DllCall("SetWindowPos", "Ptr", CastHudIds[1], "Ptr", -1, "Int", CH_LX, "Int", ay, "Int", 22, "Int", 7, "UInt", 0x0010)
		DllCall("SetWindowPos", "Ptr", CastHudIds[2], "Ptr", -1, "Int", CH_RX, "Int", ay, "Int", 22, "Int", 7, "UInt", 0x0010)
		}
	if (wt != CH_LastT or moved)
		{
		CH_LastT := wt
		ay := WindowTop + wt - 3
		DllCall("SetWindowPos", "Ptr", CastHudIds[3], "Ptr", -1, "Int", CH_LX, "Int", ay, "Int", 22, "Int", 7, "UInt", 0x0010)
		DllCall("SetWindowPos", "Ptr", CastHudIds[4], "Ptr", -1, "Int", CH_RX, "Int", ay, "Int", 22, "Int", 7, "UInt", 0x0010)
		}
	if (wb != CH_LastB or moved)
		{
		CH_LastB := wb
		ay := WindowTop + wb - 3
		DllCall("SetWindowPos", "Ptr", CastHudIds[5], "Ptr", -1, "Int", CH_LX, "Int", ay, "Int", 22, "Int", 7, "UInt", 0x0010)
		DllCall("SetWindowPos", "Ptr", CastHudIds[6], "Ptr", -1, "Int", CH_RX, "Int", ay, "Int", 22, "Int", 7, "UInt", 0x0010)
		}
}


PerfectCastRelease:

PCGreenRGB := ColMain(PerfectGreenColor)
PCWhiteBGR := ToBGR(ColMain(PerfectWhiteColor))
PCSearchTop := Round(WindowHeight * 0.13)
PCSearchBottom := Round(WindowHeight * 0.90)
PCGreenY := -1
PCGreenL := -1
PCGreenR := -1
PCGreenSeen := false
PCGreenHoldT := 0
PCReachedBottom := false
PCLastFill := -1
PCSpeedSum := 0.0
PCSpeedCount := 0
PCReleased := false
PCLostCount := 0
PCValidFrames := 0
PCFrameDt := 0
PCTipT := 0
PCCycles := 0
PCSawTop := false
PCDir := 0
PCWaitN := PerfectWaitCycles + 0
if (PCWaitN < 0 or PCWaitN > 5)
	PCWaitN := 1

DllCall("QueryPerformanceCounter", "Int64*", PCStart)
PCLastT := PCStart
PCCapT := PCStart
BfCastRecStart()
BfCastAdj := BfCastAdjLoad()

PerfectCastLoop:
if (!MacroRunning)
	{
	Tip(8, "")
	gosub, HideCastHud
	return
	}
DllCall("QueryPerformanceCounter", "Int64*", PCNow)
PCElapsed := (PCNow - PCStart) / QpcFreq
if (PCElapsed > PerfectFailTimeout)
	{
	Tip(8, "Action: Perfect cast timed out - released")
	BfTelIssue("perfect_cast_timeout")
	BfCastRecEnd("timeout")
	gosub, HideCastHud
	return
	}

if (PCGreenY < 0)
	{
	PCVerifyOff := (PCElapsed > 1.5)
	if (!PerfectAcquireGreen())
		{
		Tip(8, "Action: Looking for cast bar")
		goto PerfectCastLoop
		}
	PCLostCount := 0
	gosub, ShowCastHud
	}

PCState := PerfectTrackFrame()
if (PCState = 0)
	{
	if (PCLostCount = 0)
		BfCastRecRow("bar lost")
	PCLostCount++
	if (PCLostCount >= 6)
		{
		PCGreenY := -1
		PCLostCount := 0
		}
	goto PerfectCastLoop
	}
PCLostCount := 0
if (PCState = 1)
	{
	Tip(8, "Action: Perfect cast - bar empty, waiting")
	goto PerfectCastLoop
	}

PCTotal := PCWhiteBottom - PCGreenY
if (PCTotal <= 0)
	goto PerfectCastLoop

PCFill := (1 - ((PCWhiteTop - PCGreenY) / PCTotal)) * 100

if (PCFill >= 90)
	PCSawTop := true
if (PCSawTop and PCFill <= 10)
	{
	PCCycles++
	PCSawTop := false
	}

PCOffset := 0.0
if (PCLastFill >= 0)
	{
	PCdt := (PCCapT - PCLastT) / QpcFreq
	if (PCdt > 0.0005)
		{
		PCFrameDt := PCdt
		PCChange := PCFill - PCLastFill
		if (PCChange > 0.5)
			PCDir := 1
		else if (PCChange < -0.5)
			PCDir := -1
		if (PCChange < -50)
			{
			PCSpeedSum := 0.0
			PCSpeedCount := 0
			PCReachedBottom := false
			PCValidFrames := 0
			PCLastFill := -1
			}
		else
			{
			if (PCChange > 0)
				{
				PCSpeedSum += PCChange / PCdt
				PCSpeedCount++
				if (PCSpeedCount > 20)
					{
					PCSpeedSum := PCSpeedSum * 20 / PCSpeedCount
					PCSpeedCount := 20
					}
				}
			if (PCSpeedCount > 0)
				{
				PCAvgSpeed := PCSpeedSum / PCSpeedCount
				PCOffset := 1.5 * Ln(1 + PCAvgSpeed / 25.0)
				if (PerfectReleaseTiming < 0)
					{
					PCBaseMult := 1.0 - (PerfectReleaseTiming / 5.0)
					PCScale := (PCAvgSpeed / 100.0) ** 2
					if (PCScale > 6.0)
						PCScale := 6.0
					PCOffset := PCOffset * (PCBaseMult + (PCBaseMult - 1.0) * PCScale)
					}
				if (PCOffset > 50.0)
					PCOffset := 50.0
				}
			}
		}
	}

PCPredicted := PCFill + PCOffset + BfCastAdj
BfCastRecRow(PCGreenHeld ? "green covered" : "")

if (!PCReachedBottom)
	{
	PCValidFrames++
	if (PCPredicted <= (5.0 + PCOffset) or PCValidFrames >= 3)
		{
		PCReachedBottom := true
		PCLastFill := -1
		PCSpeedSum := 0.0
		PCSpeedCount := 0
		}
	}

if (PerfectReleaseTiming <= 0)
	PCThreshold := 95.5
else
	{
	PCThreshold := 95.5 + (PerfectReleaseTiming / 50.0) * 4.5
	if (PCThreshold > 100)
		PCThreshold := 100
	}

if (PCReachedBottom and PCCycles >= PCWaitN and PCDir > 0 and PCPredicted >= PCThreshold)
	{
	send {lbutton up}
	PCReleased := true
	BfCastRecEnd("release")
	gosub, HideCastHud
	return
	}

if (PCReachedBottom and PCCycles >= PCWaitN and PCDir > 0 and PCSpeedCount >= 3 and PCAvgSpeed > 1 and PCFrameDt > 0)
	{
	PCLead := ((PCThreshold - PCPredicted) / PCAvgSpeed) + 0.010
	DllCall("QueryPerformanceCounter", "Int64*", PCNowR)
	PCLatency := (PCNowR - PCCapT) / QpcFreq
	if (PCLead < PCFrameDt + PCLatency)
		{
		PCWaitMs := (PCLead - PCLatency) * 1000
		if (PCWaitMs > 250)
			PCWaitMs := 250
		if (PCWaitMs > 0)
			PreciseSleep(PCWaitMs)
		send {lbutton up}
		PCReleased := true
		BfCastRecEnd("release (timed " . Round(PCWaitMs) . " ms)")
		gosub, HideCastHud
		return
		}
	}

CastHudMark(PCGreenY, Round(PCWhiteTop - (PCOffset / 100.0) * PCTotal), PCWhiteBottom, PCGreenL, PCGreenR)
if ((PCCapT - PCTipT) / QpcFreq >= 0.12)
	{
	PCTipT := PCCapT
	PCFillDbg := Round(PCPredicted)
	PCGateDbg := PCReachedBottom ? "armed" : "arming"
	if (PCCycles < PCWaitN)
		PCGateDbg := "watching swing " . (PCCycles + 1) . "/" . PCWaitN
	Tip(8, "Action: Perfect " . PCFillDbg . "% / " . PCThreshold . "% (" . PCGateDbg . ")")
	}

PCLastFill := PCFill
PCLastT := PCCapT
goto PerfectCastLoop

;====================================================================================================;

PerfectAcquireGreen() {
	global PCGreenY, PCGreenL, PCGreenR, PerfectGreenColor, PerfectGreenTolerance
	global PCSearchTop, PCSearchBottom, WindowLeft, WindowTop, WindowWidth
	global hPCFullDC, hPCFullBM, pPCFullBits, PCFullW, PCFullH, hPCFullOld
	global PCLastGoodY, PCPrmG, PCPrmGI

	pFn := PcFindPixFn()
	if (!pFn)
		return PerfectAcquireGreenAhk()

	w := WindowWidth
	h := PCSearchBottom - PCSearchTop
	if (w < 8 or h < 8)
		return false

	if (PCFullW != w or PCFullH != h or !hPCFullDC)
		{
		if (hPCFullDC)
			{
			DllCall("SelectObject", "Ptr", hPCFullDC, "Ptr", hPCFullOld)
			DllCall("DeleteObject", "Ptr", hPCFullBM)
			DllCall("DeleteDC", "Ptr", hPCFullDC)
			}
		hSD := DllCall("GetDC", "Ptr", 0, "Ptr")
		hPCFullDC := DllCall("CreateCompatibleDC", "Ptr", hSD, "Ptr")
		VarSetCapacity(bi, 40, 0)
		NumPut(40, bi, 0, "UInt")
		NumPut(w, bi, 4, "Int")
		NumPut(-h, bi, 8, "Int")
		NumPut(1, bi, 12, "UShort")
		NumPut(32, bi, 14, "UShort")
		NumPut(0, bi, 16, "UInt")
		hPCFullBM := DllCall("CreateDIBSection", "Ptr", hPCFullDC, "Ptr", &bi, "UInt", 0, "Ptr*", pPCFullBits, "Ptr", 0, "UInt", 0, "Ptr")
		hPCFullOld := DllCall("SelectObject", "Ptr", hPCFullDC, "Ptr", hPCFullBM, "Ptr")
		DllCall("ReleaseDC", "Ptr", 0, "Ptr", hSD)
		PCFullW := w
		PCFullH := h
		}

	hSD2 := DllCall("GetDC", "Ptr", 0, "Ptr")
	DllCall("BitBlt", "Ptr", hPCFullDC, "Int", 0, "Int", 0, "Int", w, "Int", h
		, "Ptr", hSD2, "Int", WindowLeft, "Int", WindowTop + PCSearchTop, "UInt", 0x00CC0020)
	DllCall("ReleaseDC", "Ptr", 0, "Ptr", hSD2)

	PcSetPrm(PCPrmG, PerfectGreenColor, PerfectGreenTolerance, 1, 0)
	PcSetPrm(PCPrmGI, PerfectGreenColor, PerfectGreenTolerance, 1, 1)

	gRow := -1
	gl := -1
	gr := -1
	Loop, 2
		{
		narrow := (A_Index = 1 and PCLastGoodY >= 0)
		if (narrow)
			{
			y0 := PCLastGoodY - PCSearchTop - 70
			if (y0 < 0)
				y0 := 0
			y1 := PCLastGoodY - PCSearchTop + 70
			if (y1 > h)
				y1 := h
			}
		else
			{
			y0 := 0
			y1 := h
			}
		y := y0
		while (y < y1)
			{
			if (DllCall(pFn, "Ptr", pPCFullBits + y * w * 4, "Int", w, "Int", 4, "Ptr", &PCPrmG, "Int") < 0)
				{
				y++
				continue
				}
			if (!PcRowRun(pPCFullBits + y * w * 4, w, PCPrmG, PCPrmGI, lo, hi))
				{
				y++
				continue
				}
			if ((hi - lo + 1) >= 6 and (hi - lo + 1) < 60 and PcCapVerify(y, lo, hi))
				{
				gRow := y
				gl := lo
				gr := hi
				break
				}
			y++
			while (y < h and PcFind(pPCFullBits + y * w * 4, w, 4, PCPrmG) >= 0)
				y++
			}
		if (gRow >= 0 or !narrow)
			break
		}
	if (gRow < 0)
		return false

	PCGreenY := PCSearchTop + gRow
	PCGreenL := gl
	PCGreenR := gr
	PCLastGoodY := PCGreenY
	return true
}

PerfectTrackFrame() {
	global PCGreenY, PCGreenL, PCGreenR, PCWhiteTop, PCWhiteBottom, PCSearchBottom, PCCapT
	global PerfectGreenColor, PerfectWhiteColor, PerfectGreenTolerance, PerfectWhiteTolerance
	global WindowLeft, WindowTop, WindowWidth
	global hPCColDC, hPCColBM, pPCColBits, PCColW, PCColH, hPCColOld
	global PCPrmG, PCPrmGI, PCPrmW, PCPrmWI, PCGreenSeen, PCGreenHoldT, PCGreenHeld, QpcFreq
	PCGreenHeld := false

	if (!PcFindPixFn())
		return PerfectTrackFrameAhk()

	w := 160
	mid := Round((PCGreenL + PCGreenR) / 2)
	sx := mid - 80
	if (sx < 0)
		sx := 0
	if (sx + w > WindowWidth)
		sx := WindowWidth - w
	if (sx < 0)
		return 0

	sy := PCGreenY - 50
	if (sy < 0)
		sy := 0
	h := PCSearchBottom - sy
	if (h < 8)
		return 0

	if (PCColW != w or PCColH != h or !hPCColDC)
		{
		if (hPCColDC)
			{
			DllCall("SelectObject", "Ptr", hPCColDC, "Ptr", hPCColOld)
			DllCall("DeleteObject", "Ptr", hPCColBM)
			DllCall("DeleteDC", "Ptr", hPCColDC)
			}
		hSD := DllCall("GetDC", "Ptr", 0, "Ptr")
		hPCColDC := DllCall("CreateCompatibleDC", "Ptr", hSD, "Ptr")
		VarSetCapacity(bi, 40, 0)
		NumPut(40, bi, 0, "UInt")
		NumPut(w, bi, 4, "Int")
		NumPut(-h, bi, 8, "Int")
		NumPut(1, bi, 12, "UShort")
		NumPut(32, bi, 14, "UShort")
		NumPut(0, bi, 16, "UInt")
		hPCColBM := DllCall("CreateDIBSection", "Ptr", hPCColDC, "Ptr", &bi, "UInt", 0, "Ptr*", pPCColBits, "Ptr", 0, "UInt", 0, "Ptr")
		hPCColOld := DllCall("SelectObject", "Ptr", hPCColDC, "Ptr", hPCColBM, "Ptr")
		DllCall("ReleaseDC", "Ptr", 0, "Ptr", hSD)
		PCColW := w
		PCColH := h
		}

	hSD2 := DllCall("GetDC", "Ptr", 0, "Ptr")
	DllCall("QueryPerformanceCounter", "Int64*", PCCapT)
	DllCall("BitBlt", "Ptr", hPCColDC, "Int", 0, "Int", 0, "Int", w, "Int", h
		, "Ptr", hSD2, "Int", WindowLeft + sx, "Int", WindowTop + sy, "UInt", 0x00CC0020)
	DllCall("ReleaseDC", "Ptr", 0, "Ptr", hSD2)

	PcSetPrm(PCPrmG, PerfectGreenColor, PerfectGreenTolerance, 1, 0)
	PcSetPrm(PCPrmGI, PerfectGreenColor, PerfectGreenTolerance, 1, 1)
	PcSetPrm(PCPrmW, PerfectWhiteColor, PerfectWhiteTolerance, 2, 0)
	PcSetPrm(PCPrmWI, PerfectWhiteColor, PerfectWhiteTolerance, 2, 1)

	scanTo := (h < 110) ? h : 110
	gRow := -1
	gl := -1
	gr := -1
	yPrev := PCGreenY - sy
	for i, y in [yPrev, yPrev - 1, yPrev + 1, yPrev - 2, yPrev + 2]
		{
		if (y < 0 or y >= scanTo)
			continue
		if (PcRowRun(pPCColBits + y * w * 4, w, PCPrmG, PCPrmGI, lo, hi) and (hi - lo + 1) >= 6 and (hi - lo + 1) < 60)
			{
			gRow := y
			gl := lo
			gr := hi
			break
			}
		}
	; the white fill covers the green line as it passes it: the bar has not moved, so the line is
	;   still where it was a moment ago (for up to 0.6 s) - before, this frame counted as "bar lost"
	;   exactly when it was time to let go
	if (gRow < 0 and PCGreenSeen and yPrev >= 0 and yPrev < scanTo)
		{
		if (!PCGreenHoldT)
			PCGreenHoldT := PCCapT
		if ((PCCapT - PCGreenHoldT) < 0.6 * QpcFreq)
			{
			gRow := yPrev, gl := PCGreenL - sx, gr := PCGreenR - sx
			PCGreenHeld := true
			}
		}
	if (gRow < 0)
		{
		y := 0
		while (y < scanTo)
			{
			if (PcRowRun(pPCColBits + y * w * 4, w, PCPrmG, PCPrmGI, lo, hi) and (hi - lo + 1) >= 6 and (hi - lo + 1) < 60)
				{
				gRow := y
				gl := lo
				gr := hi
				break
				}
			y++
			}
		}
	if (gRow < 0)
		return 0
	if (!PCGreenHeld)
		PCGreenSeen := true, PCGreenHoldT := 0

	PCGreenY := sy + gRow
	PCGreenL := sx + gl
	PCGreenR := sx + gr

	; the fill: in five columns across the bar, the longest white run below the green line (gaps
	;   up to 5 px bridged), and the median of where those runs start. A bright speck of sky, snow
	;   or glare seen through the empty part of the bar is a short separate run and is ignored;
	;   before, the highest white pixel in any of 12 columns was taken as the top.
	cx := (gl + gr) // 2
	xlo := (gr - gl >= 4) ? gl + 1 : gl, xhi := (gr - gl >= 4) ? gr - 1 : gr
	tops := [], bots := []
	for i, dx in [-4, -2, 0, 2, 4]
		{
		x := Max(xlo, Min(xhi, cx + dx))
		if (x < 0 or x > w - 1)
			continue
		bs := -1, be := -1, rs := -1, re := -1
		y := gRow
		while (y < h)
			{
			k := PcFind(pPCColBits + (y * w + x) * 4, h - y, w * 4, PCPrmW)
			if (k < 0)
				break
			s0 := y + k
			j := PcFind(pPCColBits + ((s0 + 1) * w + x) * 4, h - s0 - 1, w * 4, PCPrmWI)
			e0 := (j < 0) ? h - 1 : s0 + j
			if (rs >= 0 and s0 - re <= 6)
				re := e0
			else
				rs := s0, re := e0
			if (re - rs > be - bs)
				bs := rs, be := re
			y := e0 + 1
			}
		if (bs >= 0 and be - bs >= 2)
			tops.Push(bs), bots.Push(be)
		}
	if (!tops.MaxIndex() or tops.MaxIndex() < 3)
		return 1
	top := BfMedian(tops), bot := BfMedian(bots)

	PCWhiteTop := sy + top
	PCWhiteBottom := sy + bot
	return 2
}

; ---- pixel finder -------------------------------------------------------------------------------------

PcSetPrm(ByRef prm, rgbHex, tol, mode, inv) {
	bgr := ToBGR(ColMain(rgbHex))
	VarSetCapacity(prm, 24, 0)
	NumPut((bgr >> 16) & 0xFF, prm, 0, "Int")
	NumPut((bgr >> 8) & 0xFF, prm, 4, "Int")
	NumPut(bgr & 0xFF, prm, 8, "Int")
	NumPut(tol, prm, 12, "Int")
	NumPut(mode, prm, 16, "Int")
	NumPut(inv, prm, 20, "Int")
}

PcFind(p, n, stride, ByRef prm) {
	if (n <= 0)
		return -1
	pFn := PcFindPixFn()
	if (pFn)
		return DllCall(pFn, "Ptr", p, "Int", n, "Int", stride, "Ptr", &prm, "Int")
	return PcFindPixAhk(p, n, stride, NumGet(prm, 0, "Int"), NumGet(prm, 4, "Int"), NumGet(prm, 8, "Int"), NumGet(prm, 12, "Int"), NumGet(prm, 16, "Int"), NumGet(prm, 20, "Int"))
}

PcRowRun(rowP, w, ByRef prm, ByRef prmInv, ByRef lo, ByRef hi) {
	lo := -1
	hi := -1
	x := 0
	while (x < w)
		{
		i := PcFind(rowP + x * 4, w - x, 4, prm)
		if (i < 0)
			break
		rs := x + i
		re := rs
		Loop
			{
			j := PcFind(rowP + (re + 1) * 4, w - re - 1, 4, prmInv)
			if (j < 0)
				{
				re := w - 1
				break
				}
			re := re + j
			k := PcFind(rowP + (re + 1) * 4, (w - re - 1 < 3) ? (w - re - 1) : 3, 4, prm)
			if (k < 0 or k > 2)
				break
			re := re + 1 + k
			}
		if (re - rs + 1 > hi - lo + 1)
			{
			lo := rs
			hi := re
			}
		x := re + 2
		}
	return (lo >= 0)
}

PcCapVerify(gRow, lo, hi) {
	global pPCFullBits, PCFullW, PCFullH, WindowHeight, PCVerifyOff
	if (PCVerifyOff)
		return true
	w := PCFullW
	cx := (lo + hi) // 2
	edge := Round(w * 0.0023)
	if (edge < 4)
		edge := 4
	if (lo - edge < 0 or hi + edge >= w or hi - lo < 3)
		return false
	ok := 0
	tried := 0
	for i, fr in [0.020, 0.040, 0.070, 0.100, 0.145, 0.190]
		{
		y := gRow + Round(WindowHeight * fr)
		if (y >= PCFullH)
			break
		tried++
		p := pPCFullBits + (y * w * 4)
		li := (lo + 2 < cx) ? lo + 2 : cx
		ri := (hi - 2 > cx) ? hi - 2 : cx
		if (!PcBarPx(p, cx) or !PcBarPx(p, li) or !PcBarPx(p, ri))
			continue
		if (Abs(PcLumPx(p, lo + 1) - PcLumPx(p, lo - edge)) < 25)
			continue
		if (Abs(PcLumPx(p, hi - 1) - PcLumPx(p, hi + edge)) < 25)
			continue
		ok++
		}
	if (tried < 3)
		return (ok > 0 and ok = tried)
	return (ok >= 3)
}

PcBarPx(p, x) {
	px := NumGet(p + 0, x * 4, "UInt")
	b := px & 0xFF
	g := (px >> 8) & 0xFF
	r := (px >> 16) & 0xFF
	mx := (r > g) ? ((r > b) ? r : b) : ((g > b) ? g : b)
	mn := (r < g) ? ((r < b) ? r : b) : ((g < b) ? g : b)
	return ((mx < 100 or mn > 150) and (mx - mn) < 45)
}

PcLumPx(p, x) {
	px := NumGet(p + 0, x * 4, "UInt")
	return ((px & 0xFF) + ((px >> 8) & 0xFF) + ((px >> 16) & 0xFF)) // 3
}

TwigPrompt(ByRef lcx, ByRef rcx, ByRef labY) {
	global WindowLeft, WindowTop, WindowWidth, WindowHeight
	global hTwigDC, hTwigBM, pTwigBits, TwigW, TwigH, hTwigOld
	w := Round(WindowWidth * 0.20)
	h := Round(WindowHeight * 0.41)
	if (w < 60 or h < 60)
		return false
	x0 := Round(WindowWidth * 0.40)
	y0 := Round(WindowHeight * 0.17)
	if (TwigW != w or TwigH != h or !hTwigDC)
		{
		if (hTwigDC)
			{
			DllCall("SelectObject", "Ptr", hTwigDC, "Ptr", hTwigOld)
			DllCall("DeleteObject", "Ptr", hTwigBM)
			DllCall("DeleteDC", "Ptr", hTwigDC)
			}
		hSD := DllCall("GetDC", "Ptr", 0, "Ptr")
		hTwigDC := DllCall("CreateCompatibleDC", "Ptr", hSD, "Ptr")
		VarSetCapacity(bi, 40, 0)
		NumPut(40, bi, 0, "UInt")
		NumPut(w, bi, 4, "Int")
		NumPut(-h, bi, 8, "Int")
		NumPut(1, bi, 12, "UShort")
		NumPut(32, bi, 14, "UShort")
		NumPut(0, bi, 16, "UInt")
		hTwigBM := DllCall("CreateDIBSection", "Ptr", hTwigDC, "Ptr", &bi, "UInt", 0, "Ptr*", pTwigBits, "Ptr", 0, "UInt", 0, "Ptr")
		hTwigOld := DllCall("SelectObject", "Ptr", hTwigDC, "Ptr", hTwigBM, "Ptr")
		DllCall("ReleaseDC", "Ptr", 0, "Ptr", hSD)
		TwigW := w
		TwigH := h
		}
	hSD2 := DllCall("GetDC", "Ptr", 0, "Ptr")
	DllCall("BitBlt", "Ptr", hTwigDC, "Int", 0, "Int", 0, "Int", w, "Int", h
		, "Ptr", hSD2, "Int", WindowLeft + x0, "Int", WindowTop + y0, "UInt", 0x00CC0020)
	DllCall("ReleaseDC", "Ptr", 0, "Ptr", hSD2)

	pbH := Round(h * 0.17)
	white := 0
	y := 0
	while (y < pbH)
		{
		p := pTwigBits + (y * w * 4)
		x := 0
		while (x < w)
			{
			px := NumGet(p + 0, x * 4, "UInt")
			b := px & 0xFF
			g := (px >> 8) & 0xFF
			r := (px >> 16) & 0xFF
			mx := (r > g) ? ((r > b) ? r : b) : ((g > b) ? g : b)
			mn := (r < g) ? ((r < b) ? r : b) : ((g < b) ? g : b)
			if (mn > 225 and (mx - mn) < 30)
				white++
			x += 2
			}
		y += 2
		}
	if (white * 4 < (pbH * w) * 0.04)
		return false

	yb := Round(h * 0.878)
	half := w // 2
	lN := 0
	rN := 0
	lSum := 0
	rSum := 0
	ySum := 0
	y := yb
	while (y < h)
		{
		p := pTwigBits + (y * w * 4)
		x := 3
		while (x < w - 3)
			{
			px := NumGet(p + 0, x * 4, "UInt")
			b := px & 0xFF
			g := (px >> 8) & 0xFF
			r := (px >> 16) & 0xFF
			mx := (r > g) ? ((r > b) ? r : b) : ((g > b) ? g : b)
			if (mx > 185)
				{
				dark := false
				d := 1
				while (d <= 3)
					{
					q := NumGet(p + 0, (x - d) * 4, "UInt")
					if ((q & 0xFF) < 70 and ((q >> 8) & 0xFF) < 70 and ((q >> 16) & 0xFF) < 70)
						dark := true
					q := NumGet(p + 0, (x + d) * 4, "UInt")
					if ((q & 0xFF) < 70 and ((q >> 8) & 0xFF) < 70 and ((q >> 16) & 0xFF) < 70)
						dark := true
					d++
					}
				if (dark)
					{
					if (x < half)
						{
						lN++
						lSum += x
						}
					else
						{
						rN++
						rSum += x
						}
					ySum += y
					}
				}
			x += 2
			}
		y += 2
		}
	slot := ((h - yb) * half) * 0.035
	if (lN * 4 < slot or rN * 4 < slot)
		return false
	lcx := x0 + Round(lSum / lN)
	rcx := x0 + Round(rSum / rN)
	labY := y0 + Round(ySum / (lN + rN))
	return true
}

PcFindPixAhk(p, n, stride, tB, tG, tR, tol, mode, inv) {
	i := 0
	while (i < n)
		{
		px := NumGet(p + i * stride, 0, "UInt"), b := px & 0xFF, g := (px >> 8) & 0xFF, r := (px >> 16) & 0xFF
		hit := (Abs(b - tB) <= tol and Abs(g - tG) <= tol and Abs(r - tR) <= tol)
		if (!hit and mode = 1 and g > 80 and g - r > 22 and g - b > 22)
			hit := true
		if (!hit and mode = 2 and r > 200 and g > 200 and b > 200)
			{
			mx := r > g ? (r > b ? r : b) : (g > b ? g : b)
			mn := r < g ? (r < b ? r : b) : (g < b ? g : b)
			if (mx - mn < 32)
				hit := true
			}
		if ((hit ? 1 : 0) != inv)
			return i
		i++
		}
	return -1
}

PcFindPixFn() {
	static pFn := "", Hex := "5356575531C04889CE4D63C039D00F8D180100000FB61E0FB66E010FB67E024189DA452B11790341F7DA453B510C0F8F310000004189EA452B5104790341F7DA453B510C0F8F1B0000004189FA452B5108790341F7DA453B510C0F8F05000000E9A2000000458B51104183FA010F852E00000083FD500F8E9B0000004189EA4129FA4183FA160F8E8B0000004189EA4129DA4183FA160F8E7B000000E9660000004183FA020F856C00000081FFC80000000F8E6000000081FDC80000000F8E5400000081FBC80000000F8E480000004189DA4189DB4439D57E034189EA4439DD7D034189EB4439D77E034189FA4439DF7D034189FB4529DA4183FA200F8D15000000E90000000041837914000F841F000000E90B00000041837914000F850F000000FFC04C01C6E9E0FEFFFFB8FFFFFFFF5D5F5E5BC3"
	if (pFn != "")
		return pFn
	pFn := 0
	if (A_PtrSize != 8)
		return 0
	n := StrLen(Hex) // 2
	p := DllCall("VirtualAlloc", "Ptr", 0, "Ptr", n, "UInt", 0x3000, "UInt", 0x04, "Ptr")
	if (!p)
		return 0
	Loop, %n%
		NumPut("0x" . SubStr(Hex, 2 * A_Index - 1, 2), p + 0, A_Index - 1, "UChar")
	if (!DllCall("VirtualProtect", "Ptr", p, "Ptr", n, "UInt", 0x20, "UIntP", oldProt))
		{
		DllCall("VirtualFree", "Ptr", p, "Ptr", 0, "UInt", 0x8000)
		return 0
		}
	tw := 240
	VarSetCapacity(tBits, tw * 4, 0)
	seed := 4242
	Loop, %tw%
		{
		seed := Mod(seed * 1103515245 + 12345, 2147483648)
		v := (seed >> 8) & 0xFFFFFF
		m := Mod(A_Index, 23)
		if (m = 3)
			v := 0x61AC4A
		else if (m = 9)
			v := 0xF8FCFF
		else if (m = 14)
			v := 0x30C030
		else if (m = 19)
			v := 0xE0FFE0
		NumPut(v, tBits, (A_Index - 1) * 4, "UInt")
		}
	VarSetCapacity(prm, 24, 0)
	same := true
	sawHit := false
	sawMiss := false
	for i, pt in [[0x4A,0xAC,0x61,20,1,0], [0x4A,0xAC,0x61,20,1,1], [0xF3,0xFE,0xFF,25,2,0], [0xF3,0xFE,0xFF,25,2,1], [0x4A,0xAC,0x61,5,0,0], [0x10,0x20,0x30,0,0,0]]
		{
		Loop, 6
			NumPut(pt[A_Index], prm, (A_Index - 1) * 4, "Int")
		for j, S in [[0, 4], [tw - 1, -4], [5, 12]]
			{
			Loop, 8
				{
				st := S[1] + ((S[2] > 0) ? (A_Index - 1) * 5 : -(A_Index - 1) * 5)
				c := (S[2] > 0) ? ((tw - 1 - st) // (S[2] // 4) + 1) : (st + 1)
				a := DllCall(p, "Ptr", &tBits + st * 4, "Int", c, "Int", S[2], "Ptr", &prm, "Int")
				b := PcFindPixAhk(&tBits + st * 4, c, S[2], pt[1], pt[2], pt[3], pt[4], pt[5], pt[6])
				if (a != b)
					same := false
				if (a >= 0)
					sawHit := true
				else
					sawMiss := true
				}
			}
		}
	if (!same or !sawHit or !sawMiss)
		{
		DllCall("VirtualFree", "Ptr", p, "Ptr", 0, "UInt", 0x8000)
		return 0
		}
	pFn := p
	return pFn
}

PerfectAcquireGreenAhk() {
	global PCGreenY, PCGreenL, PCGreenR, PerfectGreenColor, PerfectGreenTolerance
	global PerfectWhiteColor, PerfectWhiteTolerance
	global PCSearchTop, PCSearchBottom, WindowLeft, WindowTop, WindowWidth
	global hPCFullDC, hPCFullBM, pPCFullBits, PCFullW, PCFullH, hPCFullOld
	global PCLastGoodY

	w := WindowWidth
	h := PCSearchBottom - PCSearchTop
	if (w < 8 or h < 8)
		return false

	if (PCFullW != w or PCFullH != h or !hPCFullDC)
		{
		if (hPCFullDC)
			{
			DllCall("SelectObject", "Ptr", hPCFullDC, "Ptr", hPCFullOld)
			DllCall("DeleteObject", "Ptr", hPCFullBM)
			DllCall("DeleteDC", "Ptr", hPCFullDC)
			}
		hSD := DllCall("GetDC", "Ptr", 0, "Ptr")
		hPCFullDC := DllCall("CreateCompatibleDC", "Ptr", hSD, "Ptr")
		VarSetCapacity(bi, 40, 0)
		NumPut(40, bi, 0, "UInt")
		NumPut(w, bi, 4, "Int")
		NumPut(-h, bi, 8, "Int")
		NumPut(1, bi, 12, "UShort")
		NumPut(32, bi, 14, "UShort")
		NumPut(0, bi, 16, "UInt")
		hPCFullBM := DllCall("CreateDIBSection", "Ptr", hPCFullDC, "Ptr", &bi, "UInt", 0, "Ptr*", pPCFullBits, "Ptr", 0, "UInt", 0, "Ptr")
		hPCFullOld := DllCall("SelectObject", "Ptr", hPCFullDC, "Ptr", hPCFullBM, "Ptr")
		DllCall("ReleaseDC", "Ptr", 0, "Ptr", hSD)
		PCFullW := w
		PCFullH := h
		}

	hSD2 := DllCall("GetDC", "Ptr", 0, "Ptr")
	DllCall("BitBlt", "Ptr", hPCFullDC, "Int", 0, "Int", 0, "Int", w, "Int", h
		, "Ptr", hSD2, "Int", WindowLeft, "Int", WindowTop + PCSearchTop, "UInt", 0x00CC0020)
	DllCall("ReleaseDC", "Ptr", 0, "Ptr", hSD2)

	bgr := ToBGR(ColMain(PerfectGreenColor))
	tB := (bgr >> 16) & 0xFF
	tG := (bgr >> 8) & 0xFF
	tR := bgr & 0xFF
	tol := PerfectGreenTolerance

	wbgr := ToBGR(ColMain(PerfectWhiteColor))
	wB := (wbgr >> 16) & 0xFF
	wG := (wbgr >> 8) & 0xFF
	wR := wbgr & 0xFF
	wtol := PerfectWhiteTolerance

	gRow := -1
	gl := -1
	gr := -1
	Loop, 2
		{
		narrow := (A_Index = 1 and PCLastGoodY >= 0)
		if (narrow)
			{
			y0 := PCLastGoodY - PCSearchTop - 70
			if (y0 < 0)
				y0 := 0
			y1 := PCLastGoodY - PCSearchTop + 70
			if (y1 > h)
				y1 := h
			}
		else
			{
			y0 := 0
			y1 := h
			}
		y := y0
		while (y < y1 and gRow < 0)
		{
		rowOff := y * w * 4
		lo := -1
		hi := -1
		runStart := -1
		runEnd := -1
		miss := 0
		x := 0
		while (x < w)
			{
			px := NumGet(pPCFullBits + 0, rowOff + (x*4), "UInt")
			b := px & 0xFF
			g := (px >> 8) & 0xFF
			r := (px >> 16) & 0xFF
			if ((g > 80 and g > r + 22 and g > b + 22)
				or (Abs(b - tB) <= tol and Abs(g - tG) <= tol and Abs(r - tR) <= tol))
				{
				if (runStart < 0)
					runStart := x
				runEnd := x
				miss := 0
				}
			else if (runStart >= 0)
				{
				miss++
				if (miss > 1)
					{
					if (runEnd - runStart + 1 > hi - lo + 1)
						{
						lo := runStart
						hi := runEnd
						}
					runStart := -1
					miss := 0
					}
				}
			x += 2
			}
		if (runStart >= 0 and runEnd - runStart + 1 > hi - lo + 1)
			{
			lo := runStart
			hi := runEnd
			}
		if (lo >= 0 and (hi - lo + 1) >= 6 and (hi - lo + 1) < 60)
			{
			gRow := y
			gl := lo
			gr := hi
			}
		else if (lo >= 0)
			{
			skip := y
			while (skip < h)
				{
				rOff := skip * w * 4
				any := false
				x2 := 0
				while (x2 < w)
					{
					p2 := NumGet(pPCFullBits + 0, rOff + (x2*4), "UInt")
					b2 := p2 & 0xFF
					g2 := (p2 >> 8) & 0xFF
					r2 := (p2 >> 16) & 0xFF
					if ((g2 > 80 and g2 > r2 + 22 and g2 > b2 + 22)
						or (Abs(b2 - tB) <= tol and Abs(g2 - tG) <= tol and Abs(r2 - tR) <= tol))
						{
						any := true
						break
						}
					x2 += 2
					}
				if (!any)
					break
				skip++
				}
			y := skip
			continue
			}
		y++
		}
		if (gRow >= 0 or !narrow)
			break
		}
	if (gRow < 0)
		return false

	PCGreenY := PCSearchTop + gRow
	PCGreenL := gl
	PCGreenR := gr
	PCLastGoodY := PCGreenY
	return true
}


PerfectTrackFrameAhk() {
	global PCGreenY, PCGreenL, PCGreenR, PCWhiteTop, PCWhiteBottom, PCSearchBottom, PCCapT
	global PerfectGreenColor, PerfectWhiteColor, PerfectGreenTolerance, PerfectWhiteTolerance
	global WindowLeft, WindowTop, WindowWidth
	global hPCColDC, hPCColBM, pPCColBits, PCColW, PCColH, hPCColOld

	w := 160
	mid := Round((PCGreenL + PCGreenR) / 2)
	sx := mid - 80
	if (sx < 0)
		sx := 0
	if (sx + w > WindowWidth)
		sx := WindowWidth - w
	if (sx < 0)
		return 0

	sy := PCGreenY - 50
	if (sy < 0)
		sy := 0
	h := PCSearchBottom - sy
	if (h < 8)
		return 0

	if (PCColW != w or PCColH != h or !hPCColDC)
		{
		if (hPCColDC)
			{
			DllCall("SelectObject", "Ptr", hPCColDC, "Ptr", hPCColOld)
			DllCall("DeleteObject", "Ptr", hPCColBM)
			DllCall("DeleteDC", "Ptr", hPCColDC)
			}
		hSD := DllCall("GetDC", "Ptr", 0, "Ptr")
		hPCColDC := DllCall("CreateCompatibleDC", "Ptr", hSD, "Ptr")
		VarSetCapacity(bi, 40, 0)
		NumPut(40, bi, 0, "UInt")
		NumPut(w, bi, 4, "Int")
		NumPut(-h, bi, 8, "Int")
		NumPut(1, bi, 12, "UShort")
		NumPut(32, bi, 14, "UShort")
		NumPut(0, bi, 16, "UInt")
		hPCColBM := DllCall("CreateDIBSection", "Ptr", hPCColDC, "Ptr", &bi, "UInt", 0, "Ptr*", pPCColBits, "Ptr", 0, "UInt", 0, "Ptr")
		hPCColOld := DllCall("SelectObject", "Ptr", hPCColDC, "Ptr", hPCColBM, "Ptr")
		DllCall("ReleaseDC", "Ptr", 0, "Ptr", hSD)
		PCColW := w
		PCColH := h
		}

	hSD2 := DllCall("GetDC", "Ptr", 0, "Ptr")
	DllCall("QueryPerformanceCounter", "Int64*", PCCapT)
	DllCall("BitBlt", "Ptr", hPCColDC, "Int", 0, "Int", 0, "Int", w, "Int", h
		, "Ptr", hSD2, "Int", WindowLeft + sx, "Int", WindowTop + sy, "UInt", 0x00CC0020)
	DllCall("ReleaseDC", "Ptr", 0, "Ptr", hSD2)

	gbgr := ToBGR(ColMain(PerfectGreenColor))
	tgtB := (gbgr >> 16) & 0xFF
	tgtG := (gbgr >> 8) & 0xFF
	tgtR := gbgr & 0xFF
	gtol := PerfectGreenTolerance

	gRow := -1
	gl := -1
	gr := -1
	scanTo := (h < 110) ? h : 110
	y := 0
	while (y < scanTo and gRow < 0)
		{
		p := pPCColBits + (y * w * 4)
		lo := -1
		hi := -1
		runStart := -1
		runEnd := -1
		miss := 0
		x := 0
		while (x < w)
			{
			px := NumGet(p + 0, 0, "UInt"), bb := px & 0xFF, gg := (px >> 8) & 0xFF, rr := (px >> 16) & 0xFF, p += 4
			if ((gg > 80 and gg > rr + 22 and gg > bb + 22) or (Abs(bb - tgtB) <= gtol and Abs(gg - tgtG) <= gtol and Abs(rr - tgtR) <= gtol))
				runStart := (runStart < 0) ? x : runStart, runEnd := x, miss := 0
			else if (runStart >= 0 and ++miss > 2)
				{
				if (runEnd - runStart + 1 > hi - lo + 1)
					lo := runStart, hi := runEnd
				runStart := -1, miss := 0
				}
			x++
			}
		if (runStart >= 0 and runEnd - runStart + 1 > hi - lo + 1)
			{
			lo := runStart
			hi := runEnd
			}
		if (lo >= 0)
			{
			gRow := y
			gl := lo
			gr := hi
			}
		y++
		}
	if (gRow < 0)
		return 0

	if ((gr - gl + 1) < 6 or (gr - gl + 1) >= 60)
		return 0

	PCGreenY := sy + gRow
	PCGreenL := sx + gl
	PCGreenR := sx + gr

	wbgr := ToBGR(ColMain(PerfectWhiteColor))
	wB := (wbgr >> 16) & 0xFF
	wG := (wbgr >> 8) & 0xFF
	wR := wbgr & 0xFF
	wtol := PerfectWhiteTolerance

	top := -1
	bot := -1
	y := gRow
	while (y < h and (top < 0 or y - bot <= 16))
		{
		p := pPCColBits + ((y * w + 74) * 4)
		pe := p + 48
		while (p < pe)
			{
			px := NumGet(p + 0, 0, "UInt"), bb := px & 0xFF, gg := (px >> 8) & 0xFF, rr := (px >> 16) & 0xFF, p += 4
			if ((rr > 200 and gg > 200 and bb > 200 and ((rr > gg) ? ((rr > bb) ? rr : bb) : ((gg > bb) ? gg : bb)) - ((rr < gg) ? ((rr < bb) ? rr : bb) : ((gg < bb) ? gg : bb)) < 32) or (Abs(bb - wB) <= wtol and Abs(gg - wG) <= wtol and Abs(rr - wR) <= wtol))
				{
				if (top < 0)
					top := y
				bot := y
				break
				}
			}
		y++
		}

	if (top < 0)
		return 1
	PCWhiteTop := sy + top
	PCWhiteBottom := sy + bot
	return 2
}

;====================================================================================================;


SetupCapture:

if (hCaptureMemDC)
	{
	DllCall("SelectObject", "Ptr", hCaptureMemDC, "Ptr", hCaptureOldBitmap)
	DllCall("DeleteObject", "Ptr", hCaptureBitmap)
	DllCall("DeleteDC", "Ptr", hCaptureMemDC)
	DllCall("ReleaseDC", "Ptr", 0, "Ptr", hCaptureScreenDC)
	}

CaptureW := Round(FishBarRight - FishBarLeft)
if (CaptureW < 1)
	CaptureW := 1
CaptureH := Round(FishBarBottom - FishBarTop) + 1
CapExtra := (SpecialRod = "Pinions Aria") ? Round(WindowHeight * 0.035) : 0
PnProgRow := Round(WindowHeight * 0.9111) - Round(FishBarTop)
if (!CapExtra or PnProgRow < 4 or PnProgRow + 4 >= CaptureH + 20 + CapExtra)
	PnProgRow := -1
PcSetPrm(PnPrmW, "0xDEE4FA", 28, 2, 0)
PcSetPrm(PnPrmWI, "0xDEE4FA", 28, 2, 1)
PcSetPrm(PnPrmP, "0x998FE4", 30, 0, 0)
PcSetPrm(PnPrmPI, "0x998FE4", 30, 0, 1)
if (CaptureH < 1)
	CaptureH := 1

hCaptureScreenDC := DllCall("GetDC", "Ptr", 0, "Ptr")
hCaptureMemDC := DllCall("CreateCompatibleDC", "Ptr", hCaptureScreenDC, "Ptr")

VarSetCapacity(CaptureBMI, 40, 0)
NumPut(40, CaptureBMI, 0, "UInt")
NumPut(CaptureW, CaptureBMI, 4, "Int")
NumPut(-(CaptureH + 38 + CapExtra), CaptureBMI, 8, "Int")
NumPut(1, CaptureBMI, 12, "UShort")
NumPut(32, CaptureBMI, 14, "UShort")
NumPut(0, CaptureBMI, 16, "UInt")

hCaptureBitmap := DllCall("CreateDIBSection", "Ptr", hCaptureScreenDC, "Ptr", &CaptureBMI, "UInt", 0, "Ptr*", pCaptureBits, "Ptr", 0, "UInt", 0, "Ptr")
hCaptureOldBitmap := DllCall("SelectObject", "Ptr", hCaptureMemDC, "Ptr", hCaptureBitmap, "Ptr")
pUiEdgeOwn := pCaptureBits
pCaptureOwn := pCaptureBits + (18 * CaptureW * 4)
pCaptureBits := pCaptureOwn

UiTopRows := 29
UiBotRows := 33
UiBotOff := CaptureH + 5
UiEdgeH := CaptureH + 38
UiEdgeOn := true
UiTopStart := 18 - Round(WindowHeight * 0.0095)
if (UiTopStart < 2)
	UiTopStart := 2
UiGateN := 0
UiLatchMs := (SpecialRod = "Pinions Aria" or SpecialRod = "Darkheart") ? 500 : 130
UiResumeF := (SpecialRod = "Pinions Aria" or SpecialRod = "Darkheart") ? 0 : 0.75
if (hUiGrnDC)
	{
	DllCall("SelectObject", "Ptr", hUiGrnDC, "Ptr", hUiGrnOld)
	DllCall("DeleteObject", "Ptr", hUiGrnBM)
	DllCall("DeleteDC", "Ptr", hUiGrnDC)
	}
UiGrnW := Round(WindowWidth * 0.045)
UiGrnH := Round(WindowHeight * 0.10)
if (UiGrnW < 8)
	UiGrnW := 8
if (UiGrnH < 8)
	UiGrnH := 8
hUiGrnDC := DllCall("CreateCompatibleDC", "Ptr", hCaptureScreenDC, "Ptr")
VarSetCapacity(UiGrnBMI, 40, 0)
NumPut(40, UiGrnBMI, 0, "UInt")
NumPut(UiGrnW, UiGrnBMI, 4, "Int")
NumPut(-UiGrnH, UiGrnBMI, 8, "Int")
NumPut(1, UiGrnBMI, 12, "UShort")
NumPut(32, UiGrnBMI, 14, "UShort")
hUiGrnBM := DllCall("CreateDIBSection", "Ptr", hCaptureScreenDC, "Ptr", &UiGrnBMI, "UInt", 0, "Ptr*", pUiGrnBits, "Ptr", 0, "UInt", 0, "Ptr")
hUiGrnOld := DllCall("SelectObject", "Ptr", hUiGrnDC, "Ptr", hUiGrnBM, "Ptr")
UiState := 0
UiEdgesKnownGood := false

if (hNoteMemDC)
	{
	DllCall("SelectObject", "Ptr", hNoteMemDC, "Ptr", hNoteOldBitmap)
	DllCall("DeleteObject", "Ptr", hNoteBitmap)
	DllCall("DeleteDC", "Ptr", hNoteMemDC)
	DllCall("ReleaseDC", "Ptr", 0, "Ptr", hNoteScreenDC)
	}

NoteW := CaptureW
NoteH := Round(NoteRegionHeight)
if (SpecialRod = "Tranquility" and NoteH < Round(WindowHeight * 0.55))
	NoteH := Round(WindowHeight * 0.55)
if (SpecialRod = "Noiseform" and NoteH < Round(WindowHeight * 0.50))
	NoteH := Round(WindowHeight * 0.50)
if (SpecialRod = "Halibut Harpoon")
	NoteH := Round(WindowHeight * 0.075)
if (NoteH < 20)
	NoteH := 20
if (NoteH > 1400)
	NoteH := 1400
NoteTop := Round(FishBarTop) - NoteH
if (NoteTop < 0)
	{
	NoteTop := 0
	NoteH := Round(FishBarTop)
	if (NoteH < 20)
		NoteH := 20
	}
if (SpecialRod = "Noiseform")
	{
	nfTop := Round(WindowHeight * 0.5194) - Round(WindowHeight * 0.135) - 2
	if (nfTop > NoteTop and nfTop < Round(FishBarTop) - 80)
		{
		NoteTop := nfTop
		NoteH := Round(FishBarTop) - NoteTop
		}
	}

NoteIndep := false
NoteNeeded := (SpecialRod = "Pinions Aria" or SpecialRod = "Noiseform"
	or SpecialRod = "Tranquility" or SpecialRod = "Lullaby" or SpecialRod = "Halibut Harpoon")
NoteOriginX := Round(FishBarLeft)
NoteOriginY := NoteTop
if (SpecialRod = "Pinions Aria")
	{
	; The notes' own area, from what the game shows: they fall from the very top of the screen onto
	;   the fish track. It used to be the shake area (25 % down by default, and whatever width the
	;   shake settings had), so every note had fallen a quarter of the screen before it was seen.
	;   Now: the fish track plus 2 % each side, from 4.5 % down (just under Fisch's Shop / Menu
	;   buttons) to the bar. Nothing here depends on the shake settings.
	nrx := Round(Max(0, FishBarLeft - WindowWidth * 0.02))
	nrw := Round(Min(WindowWidth, FishBarRight + WindowWidth * 0.02)) - nrx
	nry := Round(WindowHeight * 0.045)
	nrh := Round(FishBarTop) - nry
	if (nry + nrh > Round(FishBarTop))
		nrh := Round(FishBarTop) - nry
	if (nrw >= 20 and nrh >= 40)
		{
		NoteIndep := true
		NoteOriginX := nrx
		NoteOriginY := nry
		NoteW := nrw
		NoteH := nrh
		}
	}

hNoteScreenDC := DllCall("GetDC", "Ptr", 0, "Ptr")
hNoteMemDC := DllCall("CreateCompatibleDC", "Ptr", hNoteScreenDC, "Ptr")

VarSetCapacity(NoteBMI, 40, 0)
NumPut(40, NoteBMI, 0, "UInt")
NoteFullH := NoteIndep ? NoteH : (NoteH + CaptureH + 20)
if (!NoteIndep)
	NoteFullH := NoteFullH + CapExtra
NumPut(NoteW, NoteBMI, 4, "Int")
NumPut(-NoteFullH, NoteBMI, 8, "Int")
NumPut(1, NoteBMI, 12, "UShort")
NumPut(32, NoteBMI, 14, "UShort")
NumPut(0, NoteBMI, 16, "UInt")

hNoteBitmap := DllCall("CreateDIBSection", "Ptr", hNoteScreenDC, "Ptr", &NoteBMI, "UInt", 0, "Ptr*", pNoteBits, "Ptr", 0, "UInt", 0, "Ptr")
hNoteOldBitmap := DllCall("SelectObject", "Ptr", hNoteMemDC, "Ptr", hNoteBitmap, "Ptr")

return

;====================================================================================================;

CaptureFishBar:
CaptureStrip()
CaptureEdgeStrips()
LineScanned := false
NoiseScanned := false
CastScanned := false
RemScanned := false
RemBarScanned := false
MiguScanned := false
MiguBarScanned := false
HaliBarScanned := false
TryScanned := false
return

;====================================================================================================;

BuildHud:
gosub, HudDestroySurface
if (HudBuilt)
	Gui, Hud:Destroy
HudW := Round(FishBarRight - FishBarLeft)
if (HudW < 40)
	HudW := 40
HudH := 34
Gui, Hud:New, +AlwaysOnTop -Caption +ToolWindow +E0x80020 +HwndhHudGui
Gui, Hud:Color, 010101
Gui, Hud:Margin, 0, 0
Gui, Hud:Show, NoActivate Hide, DeepFishHud
HudBuilt := true
HudGpOk := HudSurfaceMake(HudW, HudH)
HudFishTgt := -1
HudBarTgt := -1
HudFishCur := -1
HudBarCur := -1
HudNoteX := -1
HudNote2X := -1
HudZoneShown := false
BarWTrust := 0
HudWRing := []
HudWMed := 0
HudDirty := true
HudLastKey := ""
HudPrevT := 0
return

;====================================================================================================;
;====================================================================================================;

HudGdipStart() {
	global HudGdipToken
	if (HudGdipToken)
		return true
	if (!DllCall("GetModuleHandle", "Str", "gdiplus", "Ptr"))
		{
		if (!DllCall("LoadLibrary", "Str", "gdiplus", "Ptr"))
			return false
		}
	VarSetCapacity(gsi, A_PtrSize = 8 ? 24 : 16, 0)
	NumPut(1, gsi, 0, "UInt")
	if (DllCall("gdiplus\GdiplusStartup", "Ptr*", gtk, "Ptr", &gsi, "Ptr", 0, "UInt") != 0)
		return false
	HudGdipToken := gtk
	return true
}

HudSurfaceMake(w, h) {
	global hHudDC, hHudBM, hHudOldBM, pHudBits, pHudGfx, pHudBmp, HudSurfW, HudSurfH
	gosub, HudDestroySurface
	if (!HudGdipStart())
		return false
	hdcS := DllCall("GetDC", "Ptr", 0, "Ptr")
	hHudDC := DllCall("CreateCompatibleDC", "Ptr", hdcS, "Ptr")
	DllCall("ReleaseDC", "Ptr", 0, "Ptr", hdcS)
	if (!hHudDC)
		return false
	VarSetCapacity(hbi, 40, 0)
	NumPut(40, hbi, 0, "UInt")
	NumPut(w, hbi, 4, "Int")
	NumPut(-h, hbi, 8, "Int")
	NumPut(1, hbi, 12, "UShort")
	NumPut(32, hbi, 14, "UShort")
	NumPut(0, hbi, 16, "UInt")
	hHudBM := DllCall("CreateDIBSection", "Ptr", hHudDC, "Ptr", &hbi, "UInt", 0, "Ptr*", pHudBits, "Ptr", 0, "UInt", 0, "Ptr")
	if (!hHudBM)
		return false
	hHudOldBM := DllCall("SelectObject", "Ptr", hHudDC, "Ptr", hHudBM, "Ptr")

	if (DllCall("gdiplus\GdipCreateBitmapFromScan0", "Int", w, "Int", h, "Int", w*4
		, "Int", 0xE200B, "Ptr", pHudBits, "Ptr*", pbm) != 0)
		return false
	pHudBmp := pbm
	if (DllCall("gdiplus\GdipGetImageGraphicsContext", "Ptr", pHudBmp, "Ptr*", pg) != 0)
		return false
	pHudGfx := pg
	DllCall("gdiplus\GdipSetSmoothingMode", "Ptr", pHudGfx, "Int", 4)
	DllCall("gdiplus\GdipSetPixelOffsetMode", "Ptr", pHudGfx, "Int", 2)
	HudSurfW := w
	HudSurfH := h
	return true
}

HudWPush(w) {
	global HudWRing, HudWMed
	if (w <= 0)
		return
	if (!IsObject(HudWRing))
		HudWRing := []
	HudWRing.Push(w)
	if (HudWRing.MaxIndex() > 5)
		HudWRing.RemoveAt(1)
	n := HudWRing.MaxIndex()
	srt := []
	Loop, %n%
		srt.Push(HudWRing[A_Index])
	i := 2
	while (i <= n)
		{
		v := srt[i]
		j := i - 1
		while (j >= 1 and srt[j] > v)
			{
			srt[j+1] := srt[j]
			j--
			}
		srt[j+1] := v
		i++
		}
	HudWMed := srt[(n // 2) + 1]
}

HudBarW() {
	global BarWTrust, WhiteBarSize, RunWidth, HudWMed, HudWRing
	if (HudWMed > 8 and IsObject(HudWRing) and HudWRing.MaxIndex() >= 3)
		return HudWMed
	if (WhiteBarSize > 8)
		return WhiteBarSize
	if (BarWTrust > 8)
		return BarWTrust
	return (RunWidth > 8) ? RunWidth : 8
}

HudRoundRect(x, y, w, h, r, argb) {
	global pHudGfx
	if (w <= 0 or h <= 0)
		return
	if (r*2 > h)
		r := h/2
	if (r*2 > w)
		r := w/2
	if (r < 0.5)
		r := 0.5
	d := r*2
	DllCall("gdiplus\GdipCreatePath", "Int", 0, "Ptr*", pth)
	DllCall("gdiplus\GdipAddPathArc", "Ptr", pth, "Float", x, "Float", y, "Float", d, "Float", d, "Float", 180, "Float", 90)
	DllCall("gdiplus\GdipAddPathArc", "Ptr", pth, "Float", x+w-d, "Float", y, "Float", d, "Float", d, "Float", 270, "Float", 90)
	DllCall("gdiplus\GdipAddPathArc", "Ptr", pth, "Float", x+w-d, "Float", y+h-d, "Float", d, "Float", d, "Float", 0, "Float", 90)
	DllCall("gdiplus\GdipAddPathArc", "Ptr", pth, "Float", x, "Float", y+h-d, "Float", d, "Float", d, "Float", 90, "Float", 90)
	DllCall("gdiplus\GdipClosePathFigure", "Ptr", pth)
	DllCall("gdiplus\GdipCreateSolidFill", "UInt", argb, "Ptr*", br)
	DllCall("gdiplus\GdipFillPath", "Ptr", pHudGfx, "Ptr", br, "Ptr", pth)
	DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
	DllCall("gdiplus\GdipDeletePath", "Ptr", pth)
}

HudRoundOutline(x, y, w, h, r, argb, thick) {
	global pHudGfx
	if (w <= 0 or h <= 0)
		return
	if (r*2 > h)
		r := h/2
	if (r*2 > w)
		r := w/2
	if (r < 0.5)
		r := 0.5
	d := r*2
	DllCall("gdiplus\GdipCreatePath", "Int", 0, "Ptr*", pth)
	DllCall("gdiplus\GdipAddPathArc", "Ptr", pth, "Float", x, "Float", y, "Float", d, "Float", d, "Float", 180, "Float", 90)
	DllCall("gdiplus\GdipAddPathArc", "Ptr", pth, "Float", x+w-d, "Float", y, "Float", d, "Float", d, "Float", 270, "Float", 90)
	DllCall("gdiplus\GdipAddPathArc", "Ptr", pth, "Float", x+w-d, "Float", y+h-d, "Float", d, "Float", d, "Float", 0, "Float", 90)
	DllCall("gdiplus\GdipAddPathArc", "Ptr", pth, "Float", x, "Float", y+h-d, "Float", d, "Float", d, "Float", 90, "Float", 90)
	DllCall("gdiplus\GdipClosePathFigure", "Ptr", pth)
	DllCall("gdiplus\GdipCreatePen1", "UInt", argb, "Float", thick, "Int", 2, "Ptr*", pen)
	DllCall("gdiplus\GdipDrawPath", "Ptr", pHudGfx, "Ptr", pen, "Ptr", pth)
	DllCall("gdiplus\GdipDeletePen", "Ptr", pen)
	DllCall("gdiplus\GdipDeletePath", "Ptr", pth)
}

HudEllipse(cx, cy, rx, ry, argb) {
	global pHudGfx
	DllCall("gdiplus\GdipCreateSolidFill", "UInt", argb, "Ptr*", br)
	DllCall("gdiplus\GdipFillEllipse", "Ptr", pHudGfx, "Ptr", br, "Float", cx-rx, "Float", cy-ry, "Float", rx*2, "Float", ry*2)
	DllCall("gdiplus\GdipDeleteBrush", "Ptr", br)
}

HudRender() {
	global pHudGfx, pHudBmp, hHudDC, hHudGui, HudSurfW, HudSurfH, HudGpOk, HudBuilt
	global HudFishCur, HudBarCur, HudNoteX, HudNote2X, HudZoneShown, HudBel
	global FishBarLeft, FishBarRight, MaxLeftBar, MaxRightBar, RunWidth, WhiteBarSize
	bx := -1
	bw := -1
	if (!HudBuilt or !HudGpOk or !pHudGfx)
		return
	W := HudSurfW
	H := HudSurfH

	DllCall("gdiplus\GdipSetCompositingMode", "Ptr", pHudGfx, "Int", 1)
	DllCall("gdiplus\GdipGraphicsClear", "Ptr", pHudGfx, "UInt", 0x00000000)
	DllCall("gdiplus\GdipSetCompositingMode", "Ptr", pHudGfx, "Int", 0)

	trY := 9
	trH := 16
	trR := trH / 2

	; --- Bellona's Waraxe: two tracks, each with its own bar and fish ------------------------------
	if (IsObject(HudBel))
		{
		gap := 12, hw := (W - gap) / 2, cw := W / 2
		for k, sd in [[0, HudBel.b1, HudBel.w1, HudBel.f1], [hw + gap, HudBel.b2, HudBel.w2, HudBel.f2]]
			{
			x0 := sd[1], off := (k - 1) * cw, sc := hw / cw
			HudRoundRect(x0, trY, hw, trH, trR, 0xDC0A0D13)
			HudRoundOutline(x0 + 0.75, trY + 0.75, hw - 1.5, trH - 1.5, trR, 0x8C3A465A, 1.5)
			if (sd[2] >= 0 and sd[3] > 0)
				{
				bw := Min(hw, sd[3] * sc)
				bx := x0 + (sd[2] - FishBarLeft - off) * sc - bw / 2
				bx := Max(x0, Min(x0 + hw - bw, bx))
				HudRoundRect(bx, trY - 3, bw, trH + 6, (trH + 6) / 2, 0x4C5EA6FF)
				HudRoundOutline(bx + 1, trY - 2, bw - 2, trH + 4, (trH + 4) / 2, 0xE64EA1F7, 1.6)
				HudRoundRect(bx + (bw / 2) - 0.5, trY + 1, 1, trH - 2, 0.5, 0x805EA6FF)
				}
			if (sd[4] >= 0)
				{
				fx := Max(x0, Min(x0 + hw, x0 + (sd[4] - FishBarLeft - off) * sc))
				cy := trY + (trH / 2)
				HudEllipse(fx, cy, 11, 11, 0x2622C55E)
				HudRoundRect(fx - 1.5, trY - 5, 3, trH + 10, 1.5, 0xE622C55E)
				HudEllipse(fx, cy, 3.6, 3.6, 0xFF34D96F)
				}
			}
		goto HudRenderPush
		}

	; --- track ---------------------------------------------------------------------------------
	HudRoundRect(0, trY, W, trH, trR, 0xDC0A0D13)
	HudRoundOutline(0.75, trY + 0.75, W - 1.5, trH - 1.5, trR, 0x8C3A465A, 1.5)

	; --- edge zones the macro will not chase into ----------------------------------------------
	if (HudZoneShown)
		{
		zl := Round(MaxLeftBar - FishBarLeft)
		zr := Round(MaxRightBar - FishBarLeft)
		if (zl > 2)
			{
			HudRoundRect(0, trY, zl, trH, trR, 0x4DF59E0B)
			HudRoundRect(zl - 1.25, trY - 2, 2.5, trH + 4, 1.25, 0xE6FBB63C)
			}
		if (zr < W - 2)
			{
			HudRoundRect(zr, trY, W - zr, trH, trR, 0x4DF59E0B)
			HudRoundRect(zr - 1.25, trY - 2, 2.5, trH + 4, 1.25, 0xE6FBB63C)
			}
		}

	; --- the reeling bar, at its true width -----------------------------------------------------
	if (HudBarCur >= 0)
		{
		bw := HudBarW()
		if (bw > W)
			bw := W
		bx := Round(HudBarCur - FishBarLeft - (bw / 2))
		if (bx < 0)
			bx := 0
		if (bx + bw > W)
			bx := W - bw
		HudRoundRect(bx, trY - 3, bw, trH + 6, (trH + 6) / 2, 0x4C5EA6FF)
		HudRoundOutline(bx + 1, trY - 2, bw - 2, trH + 4, (trH + 4) / 2, 0xE64EA1F7, 1.6)
		HudRoundRect(bx + (bw / 2) - 0.5, trY + 1, 1, trH - 2, 0.5, 0x805EA6FF)
		}

	; --- notes ----------------------------------------------------------------------------------
	if (HudNote2X >= 0)
		{
		nx := Round(HudNote2X - FishBarLeft)
		HudRoundRect(nx - 1.5, trY + 1, 3, trH - 2, 1.5, 0xCC8C1856)
		}
	if (HudNoteX >= 0)
		{
		nx := Round(HudNoteX - FishBarLeft)
		HudRoundRect(nx - 2, trY - 1, 4, trH + 2, 2, 0xF2FF2D9B)
		}

	; --- the fish --------------------------------------------------------------------------------
	if (HudFishCur >= 0)
		{
		fx := HudFishCur - FishBarLeft
		cy := trY + (trH / 2)
		HudEllipse(fx, cy, 11, 11, 0x2622C55E)
		HudEllipse(fx, cy, 6.5, 6.5, 0x4D22C55E)
		HudRoundRect(fx - 1.5, trY - 5, 3, trH + 10, 1.5, 0xE622C55E)
		HudEllipse(fx, cy, 3.6, 3.6, 0xFF34D96F)
		HudEllipse(fx - 1, cy - 1.2, 1.2, 1.2, 0xB3FFFFFF)
		}

	; --- push to screen ---------------------------------------------------------------------------
	HudRenderPush:
	DllCall("gdiplus\GdipFlush", "Ptr", pHudGfx, "Int", 0)
	VarSetCapacity(hsz, 8, 0)
	NumPut(W, hsz, 0, "Int")
	NumPut(H, hsz, 4, "Int")
	VarSetCapacity(hpt, 8, 0)
	VarSetCapacity(hbf, 4, 0)
	NumPut(0, hbf, 0, "UChar")
	NumPut(0, hbf, 1, "UChar")
	NumPut(255, hbf, 2, "UChar")
	NumPut(1, hbf, 3, "UChar")
	DllCall("UpdateLayeredWindow", "Ptr", hHudGui, "Ptr", 0, "Ptr", 0, "Ptr", &hsz
		, "Ptr", hHudDC, "Ptr", &hpt, "UInt", 0, "Ptr", &hbf, "UInt", 2)
}

HudDestroySurface:
if (pHudGfx)
	{
	DllCall("gdiplus\GdipDeleteGraphics", "Ptr", pHudGfx)
	pHudGfx := 0
	}
if (pHudBmp)
	{
	DllCall("gdiplus\GdipDisposeImage", "Ptr", pHudBmp)
	pHudBmp := 0
	}
if (hHudDC)
	{
	if (hHudOldBM)
		DllCall("SelectObject", "Ptr", hHudDC, "Ptr", hHudOldBM)
	DllCall("DeleteDC", "Ptr", hHudDC)
	hHudDC := 0
	hHudOldBM := 0
	}
if (hHudBM)
	{
	DllCall("DeleteObject", "Ptr", hHudBM)
	hHudBM := 0
	}
pHudBits := 0
return

;====================================================================================================;

ShowHud:
if (!MgOverlayOn)
	return
if (!HudBuilt)
	gosub, BuildHud
HudNeedW := Round(FishBarRight - FishBarLeft)
if (HudNeedW < 40)
	HudNeedW := 40
if (HudNeedW != HudSurfW or !HudGpOk)
	{
	HudW := HudNeedW
	HudGpOk := HudSurfaceMake(HudW, HudH)
	}
RobloxClientRect(RobloxHwnd, HudRX, HudRY)
HudX := HudRX + Round(FishBarLeft)
HudY := HudRY + Round(FishBarTooltipHeight) - 11
Gui, Hud:Show, x%HudX% y%HudY% w%HudW% h%HudH% NoActivate
HudDirty := true
HudLastKey := ""
HudPrevT := 0
HudRenderAvg := 0
HudTickMs := 16
HudTickN := 0
settimer, HudSmooth, 16
return


HideHud:
settimer, HudSmooth, off
if (HudBuilt)
	Gui, Hud:Cancel
return

;====================================================================================================;

HudSmooth:
if (!HudBuilt or !HudGpOk)
	return
DllCall("QueryPerformanceCounter", "Int64*", HudNowT)
HudDt := HudPrevT ? ((HudNowT - HudPrevT) / QpcFreq) : 0.008
HudPrevT := HudNowT
if (HudDt > 0.1)
	HudDt := 0.1
HudEase := 1 - Exp(-HudDt / 0.030)
if (HudFishTgt >= 0)
	{
	if (HudFishCur < 0)
		HudFishCur := HudFishTgt
	else
		HudFishCur := HudFishCur + ((HudFishTgt - HudFishCur) * HudEase)
	}
if (HudBarTgt >= 0)
	{
	if (HudBarCur < 0)
		HudBarCur := HudBarTgt
	else
		HudBarCur := HudBarCur + ((HudBarTgt - HudBarCur) * HudEase)
	}
HudKey := Round(HudFishCur) . "|" . Round(HudBarCur) . "|" . Round(HudNoteX) . "|" . Round(HudNote2X)
	. "|" . Round(RunWidth) . "|" . (HudZoneShown ? Round(MaxLeftBar) . "," . Round(MaxRightBar) : "-")
if (!HudDirty and HudKey = HudLastKey)
	return
HudLastKey := HudKey
HudDirty := false
DllCall("QueryPerformanceCounter", "Int64*", HudR0)
HudRender()
DllCall("QueryPerformanceCounter", "Int64*", HudR1)
HudRenderMs := (HudR1 - HudR0) * 1000.0 / QpcFreq
HudRenderAvg := (HudRenderAvg > 0) ? ((HudRenderAvg * 0.9) + (HudRenderMs * 0.1)) : HudRenderMs
HudTickN := HudTickN + 1
if (Mod(HudTickN, 30) = 0)
	{
	HudWant := (HudRenderAvg > 4.0) ? 50 : ((HudRenderAvg > 2.0) ? 33 : 16)
	if (HudWant != HudTickMs)
		{
		HudTickMs := HudWant
		settimer, HudSmooth, %HudTickMs%
		}
	}
return

MoveHudFish(wx) {
	global HudBuilt, HudFishTgt, HudFishCur
	if (!HudBuilt or wx < 0)
		return
	HudFishTgt := wx
	if (HudFishCur < 0 or Abs(wx - HudFishCur) > 150)
		HudFishCur := wx
}

MoveHudNote(wx) {
	global HudBuilt, HudNoteX, HudDirty
	if (!HudBuilt)
		return
	nv := (wx < 0) ? -1 : wx
	if (nv >= 0 and HudNoteX >= 0 and Abs(nv - HudNoteX) < 2)
		return
	HudNoteX := nv
	HudDirty := true
}

MoveHudNote2(wx) {
	global HudBuilt, HudNote2X, HudDirty
	if (!HudBuilt)
		return
	nv := (wx < 0) ? -1 : wx
	if (nv >= 0 and HudNote2X >= 0 and Abs(nv - HudNote2X) < 2)
		return
	HudNote2X := nv
	HudDirty := true
}

MoveHudBarSpan(l, w) {
	global WhiteBarSize, FishX, HudWMed
	if (l < 0 or w <= 0)
		return
	HudWPush(w)
	if (HudWMed > 0 and Abs(w - HudWMed) > (HudWMed * 0.6))
		return
	MoveHudBarC(l + (w / 2))
}

MoveHudBarC(wx) {
	global HudBuilt, HudBarTgt, HudBarCur, FishBarLeft, FishBarRight, RunWidth, WhiteBarSize
	if (!HudBuilt or wx < 0)
		return
	bw := HudBarW()
	lo := FishBarLeft + (bw / 2)
	hi := FishBarRight - (bw / 2)
	if (hi < lo)
		hi := lo
	if (wx < lo)
		wx := lo
	else if (wx > hi)
		wx := hi
	if (HudBarCur >= 0)
		{
		maxStep := (FishBarRight - FishBarLeft) * 0.15
		if (maxStep > 8)
			{
			if (wx > HudBarCur + maxStep)
				wx := HudBarCur + maxStep
			else if (wx < HudBarCur - maxStep)
				wx := HudBarCur - maxStep
			}
		}
	HudBarTgt := wx
	if (HudBarCur < 0)
		HudBarCur := wx
}

UpdateHud:
if (!HudBuilt)
	return
HudDirty := true
return

RobloxClientRect(hwnd, ByRef rcx, ByRef rcy, ByRef rcw := "", ByRef rch := "") {
	VarSetCapacity(rcr, 16, 0)
	VarSetCapacity(rcp, 8, 0)
	if (!hwnd or !DllCall("GetClientRect", "Ptr", hwnd, "Ptr", &rcr) or !DllCall("ClientToScreen", "Ptr", hwnd, "Ptr", &rcp))
		{
		WinGetPos, rcx, rcy, rcw, rch, ahk_id %hwnd%
		return false
		}
	rcx := NumGet(rcp, 0, "Int")
	rcy := NumGet(rcp, 4, "Int")
	rcw := NumGet(rcr, 8, "Int")
	rch := NumGet(rcr, 12, "Int")
	return true
}

CaptureNoteRegion() {
	global hNoteMemDC, hNoteScreenDC, NoteW, NoteFullH, NoteOriginX, NoteOriginY, RobloxHwnd
	if (!hNoteMemDC)
		return
	RobloxClientRect(RobloxHwnd, nwx, nwy)
	DllCall("BitBlt", "Ptr", hNoteMemDC, "Int", 0, "Int", 0, "Int", NoteW, "Int", NoteFullH
		, "Ptr", hNoteScreenDC, "Int", nwx + NoteOriginX, "Int", nwy + NoteOriginY, "UInt", 0x00CC0020)
}

NoteParseColors() {
	global NoteColor, NoteColorCached, NoteColR, NoteColG, NoteColB, NoteColN
	if (NoteColor = NoteColorCached)
		return NoteColN
	NoteColorCached := NoteColor
	NoteColR := []
	NoteColG := []
	NoteColB := []
	NoteColN := 0
	Loop, Parse, NoteColor, `,; , %A_Space%%A_Tab%
		{
		s := A_LoopField
		if (s = "")
			continue
		if (SubStr(s, 1, 2) = "0x")
			s := SubStr(s, 3)
		if (!RegExMatch(s, "^[0-9a-fA-F]{6}$"))
			continue
		v := "0x" . s
		NoteColN := NoteColN + 1
		NoteColR.Push((v >> 16) & 0xFF)
		NoteColG.Push((v >> 8) & 0xFF)
		NoteColB.Push(v & 0xFF)
		}
	return NoteColN
}

NoteScanFind(lockX) {
	global pNoteBits, NoteW, NoteH, NoteColorTolerance
	global NoteColR, NoteColG, NoteColB, NoteColN
	global NoteDbgPx, NoteDbgRun, NoteDbgBest
	NoteDbgPx := 0
	NoteDbgRun := 0
	NoteDbgBest := "-"
	if (!pNoteBits)
		return -1
	if (NoteParseColors() < 1)
		return -1
	tol := NoteColorTolerance
	if (tol < 6)
		tol := 6
	if (tol > 25)
		tol := 25
	yStep := (lockX >= 0) ? 8 : 16
	xFrom := 0
	xTo := NoteW
	if (lockX >= 0)
		{
		xFrom := Round(lockX) - 80
		xTo := Round(lockX) + 80
		if (xFrom < 0)
			xFrom := 0
		if (xTo > NoteW)
			xTo := NoteW
		}
	y := NoteH - 13
	while (y >= 0)
		{
		off := y * NoteW * 4
		runs := []
		runStart := -1
		x := xFrom
		while (x < xTo)
			{
			v := NumGet(pNoteBits + 0, off + (x*4), "UInt")
			b := v & 0xFF
			g := (v >> 8) & 0xFF
			r := (v >> 16) & 0xFF
			ok := false
			ci := 1
			while (ci <= NoteColN)
				{
				if (Abs(r - NoteColR[ci]) <= tol and Abs(g - NoteColG[ci]) <= tol and Abs(b - NoteColB[ci]) <= tol)
					{
					ok := true
					break
					}
				ci++
				}
			if (ok)
				{
				NoteDbgPx := NoteDbgPx + 1
				if (runStart < 0)
					runStart := x
				}
			else if (runStart >= 0)
				{
				if (x - runStart > NoteDbgRun)
					{
					NoteDbgRun := x - runStart
					NoteDbgBest := "x" . runStart . "y" . y
					}
				if (x - runStart >= 8)
					runs.Push(runStart, x - 1)
				runStart := -1
				}
			x += 4
			}
		if (runStart >= 0 and xTo - runStart >= 8)
			runs.Push(runStart, xTo - 1)

		n := runs.Length() // 2
		if (n > 0)
			{
			gi := 1
			while (gi <= n)
				{
				gl := runs[(gi-1)*2 + 1]
				gr := runs[(gi-1)*2 + 2]
				gj := gi + 1
				while (gj <= n)
					{
					nl := runs[(gj-1)*2 + 1]
					if (nl - gr > 45)
						break
					gr := runs[(gj-1)*2 + 2]
					gj++
					}
				w := gr - gl + 1
				if (w >= 8 and w <= 120)
					{
					cx := gl + (w / 2)
					if (lockX < 0 or Abs(cx - lockX) <= 55)
						return cx
					}
				gi := gj
				}
			}
		y -= yStep
		}
	return -1
}

LullRing(rr) {
	global pNoteBits, NoteW, NoteFullH, NoteTop, FishBarTop, CaptureW, LullPivotUp
	out := []
	if (!pNoteBits or rr < 20)
		return out
	bx := Round(CaptureW / 2)
	by := Round((FishBarTop - LullPivotUp) - NoteTop)
	d := 180
	while (d <= 360)
		{
		th := d * 0.01745329252
		x := Round(bx + (rr * Cos(th)))
		y := Round(by + (rr * Sin(th)))
		if (x >= 0 and x < NoteW and y >= 0 and y < NoteFullH)
			{
			px := NumGet(pNoteBits + 0, ((y * NoteW) + x) * 4, "UInt")
			out[d] := ((px & 0xFF) + ((px >> 8) & 0xFF) + ((px >> 16) & 0xFF)) // 3
			}
		else
			out[d] := -1
		d := d + 2
		}
	return out
}

LullCalStep() {
	global CaptureW, LullCalN, LullCalLt, LullCalDk, LullCalLs, LullRadiusPct
	i := 0
	while (i < 14)
		{
		rr := Round(CaptureW * (7 + (i * 1.2)) / 100)
		v := LullRing(rr)
		d := 180
		while (d <= 360)
			{
			if (v[d] != "" and v[d] >= 0)
				{
				ky := (i * 1000) + d
				if (v[d] >= 140)
					{
					LullCalLt[ky] := ((LullCalLt[ky] = "") ? 0 : LullCalLt[ky]) + 1
					LullCalLs[ky] := ((LullCalLs[ky] = "") ? 0 : LullCalLs[ky]) + v[d]
					}
				else if (v[d] < 40)
					LullCalDk[ky] := ((LullCalDk[ky] = "") ? 0 : LullCalDk[ky]) + 1
				}
			d := d + 2
			}
		i := i + 1
		}
	LullCalN := LullCalN + 1
}

LullPickRadius() {
	global CaptureW, LullCalLt, LullCalDk, LullCalLs, LullR, LullBg, LullLightLum
	bestSc := -1
	bestI := -1
	i := 0
	while (i < 14)
		{
		nl := 0
		nd := 0
		nt := 0
		d := 180
		while (d <= 360)
			{
			ky := (i * 1000) + d
			lt := (LullCalLt[ky] = "") ? 0 : LullCalLt[ky]
			dk := (LullCalDk[ky] = "") ? 0 : LullCalDk[ky]
			if (lt > 0 or dk > 0)
				{
				nt := nt + 1
				if (lt > dk)
					nl := nl + 1
				else if (dk > lt)
					nd := nd + 1
				}
			d := d + 2
			}
		if (nt >= 30 and nd > bestSc)
			{
			bestSc := nd
			bestI := i
			}
		i := i + 1
		}
	if (bestI >= 0)
		{
		nl2 := 0
		d := 180
		while (d <= 360)
			{
			ky := (bestI * 1000) + d
			if (LullCalLt[ky] != "" and LullCalLt[ky] > 0)
				nl2 := nl2 + 1
			d := d + 2
			}
		if (nl2 < 2)
			bestI := -1
		}
	if (bestI < 0)
		{
		LullR := Round(CaptureW * LullRadiusPct / 100)
		return 0
		}
	LullR := Round(CaptureW * (7 + (bestI * 1.2)) / 100)
	LullBg := []
	d := 180
	while (d <= 360)
		{
		ky := (bestI * 1000) + d
		lt := (LullCalLt[ky] = "") ? 0 : LullCalLt[ky]
		dk := (LullCalDk[ky] = "") ? 0 : LullCalDk[ky]
		if (lt > dk and lt > 0)
			LullBg[d] := LullCalLs[ky] / lt
		else
			LullBg[d] := 0
		d := d + 2
		}
	return LullR
}

LullFindSectors() {
	global LullBg, LullSecN, LullSecA, LullSecB, LullLightLum, LullMinDeg
	ll := LullLightLum
	if (ll < 30)
		ll := 30
	if (ll > 220)
		ll := 220
	md := LullMinDeg
	if (md < 2)
		md := 2
	if (md > 60)
		md := 60
	LullSecN := 0
	LullSecA := []
	LullSecB := []
	runS := -1
	d := 180
	while (d <= 362)
		{
		lit := false
		if (d <= 360 and LullBg[d] != "")
			lit := (LullBg[d] >= ll)
		if (lit)
			{
			if (runS < 0)
				runS := d
			}
		else if (runS >= 0)
			{
			if (((d - 2) - runS) >= (md - 2))
				{
				LullSecN := LullSecN + 1
				LullSecA[LullSecN] := runS
				LullSecB[LullSecN] := d - 2
				}
			runS := -1
			}
		d := d + 2
		}
	return LullSecN
}

LullScan() {
	global LullFrames, LullCalN, LullR, LullBg, LullSecN, LullSecA, LullSecB
	global LullArmA, LullClrT, LullActive, LullHitSec
	global LullArmDelta, LullTrigPct, LullClearMs, LullRadiusPct, CaptureW
	LullHitSec := 0
	probe := (LullR > 0) ? LullR : Round(CaptureW * LullRadiusPct / 100)
	v := LullRing(probe)
	vmn := 999
	vmx := -1
	d := 180
	while (d <= 360)
		{
		if (v[d] != "" and v[d] >= 0)
			{
			if (v[d] < vmn)
				vmn := v[d]
			if (v[d] > vmx)
				vmx := v[d]
			}
		d := d + 2
		}
	if (vmx < 0 or vmx < 120)
		{
		LullActive := false
		return false
		}
	LullActive := true
	LullFrames := LullFrames + 1
	if (LullR <= 0)
		{
		LullCalStep()
		if (LullCalN >= 26)
			{
			LullPickRadius()
			LullFindSectors()
			}
		return false
		}
	dv := LullArmDelta
	if (dv < 15)
		dv := 15
	if (dv > 200)
		dv := 200
	tp := LullTrigPct
	if (tp < 3)
		tp := 3
	if (tp > 90)
		tp := 90
	cm := LullClearMs
	if (cm < 20)
		cm := 20
	if (cm > 2000)
		cm := 2000
	now := A_TickCount
	hit := false
	i := 1
	while (i <= LullSecN)
		{
		ka := LullSecA[i]
		dk := 0
		n := 0
		d := ka
		while (d <= LullSecB[i])
			{
			if (v[d] != "" and v[d] >= 0 and LullBg[d] != "")
				{
				n := n + 1
				if (Abs(v[d] - LullBg[d]) >= dv)
					dk := dk + 1
				}
			d := d + 2
			}
		if (n > 0 and (dk * 100) >= (n * tp))
			{
			LullClrT[ka] := 0
			if (LullArmA[ka] = "" or LullArmA[ka])
				{
				LullArmA[ka] := false
				LullHitSec := i
				hit := true
				}
			}
		else
			{
			if (LullClrT[ka] = "" or LullClrT[ka] = 0)
				LullClrT[ka] := now
			if ((now - LullClrT[ka]) >= cm)
				LullArmA[ka] := true
			}
		i := i + 1
		}
	return hit
}

NoteScanAll() {
	global pNoteBits, NoteW, NoteH, NoteColorTolerance
	global NoteColR, NoteColG, NoteColB, NoteColN
	global NoteAllX, NoteAllY, NoteAllN
	NoteAllX := []
	NoteAllY := []
	NoteAllN := 0
	sumX := []
	cntX := []
	if (!pNoteBits)
		return 0
	if (NoteParseColors() < 1)
		return 0
	tol := NoteColorTolerance
	if (tol < 6)
		tol := 6
	if (tol > 25)
		tol := 25
	c1r := NoteColR[1]
	c1g := NoteColG[1]
	c1b := NoteColB[1]
	r1lo := c1r - tol
	r1hi := c1r + tol
	g1lo := c1g - tol
	g1hi := c1g + tol
	b1lo := c1b - tol
	b1hi := c1b + tol
	multi := (NoteColN > 1)
	y := NoteH - 13
	while (y >= 0)
		{
		off := y * NoteW * 4
		runs := []
		runStart := -1
		x := 0
		while (x < NoteW)
			{
			v := NumGet(pNoteBits + 0, off + (x*4), "UInt")
			b := v & 0xFF
			ok := false
			if (b >= b1lo and b <= b1hi)
				{
				g := (v >> 8) & 0xFF
				if (g >= g1lo and g <= g1hi)
					{
					r := (v >> 16) & 0xFF
					ok := (r >= r1lo and r <= r1hi)
					}
				}
			if (!ok and multi)
				{
				g := (v >> 8) & 0xFF
				r := (v >> 16) & 0xFF
				ci := 2
				while (ci <= NoteColN)
					{
					if (Abs(r - NoteColR[ci]) <= tol and Abs(g - NoteColG[ci]) <= tol and Abs(b - NoteColB[ci]) <= tol)
						{
						ok := true
						break
						}
					ci++
					}
				}
			if (ok)
				{
				if (runStart < 0)
					runStart := x
				}
			else if (runStart >= 0)
				{
				if (x - runStart >= 8)
					runs.Push(runStart, x - 1)
				runStart := -1
				}
			x += 4
			}
		if (runStart >= 0 and NoteW - runStart >= 8)
			runs.Push(runStart, NoteW - 1)
		n := runs.Length() // 2
		if (n > 0)
			{
			gi := 1
			while (gi <= n)
				{
				gl := runs[(gi-1)*2 + 1]
				gr := runs[(gi-1)*2 + 2]
				gj := gi + 1
				while (gj <= n)
					{
					nl := runs[(gj-1)*2 + 1]
					if (nl - gr > 45)
						break
					gr := runs[(gj-1)*2 + 2]
					gj++
					}
				w := gr - gl + 1
				if (w >= 8 and w <= 120)
					{
					cx := gl + (w / 2)
					dup := false
					di := 1
					while (di <= NoteAllN)
						{
						if (Abs(cx - NoteAllX[di]) <= 55 and (NoteAllY[di] - y) <= 120)
							{
							sumX[di] := sumX[di] + cx
							cntX[di] := cntX[di] + 1
							NoteAllX[di] := sumX[di] / cntX[di]
							dup := true
							break
							}
						di++
						}
					if (!dup and NoteAllN < 2)
						{
						NoteAllN++
						NoteAllX[NoteAllN] := cx
						NoteAllY[NoteAllN] := y
						sumX[NoteAllN] := cx
						cntX[NoteAllN] := 1
						}
					}
				gi := gj
				}
			}
		if (NoteAllN >= 2)
			break
		y -= 16
		}
	return NoteAllN
}

NoteScan(refX) {
	global FishBarLeft, FishBarRight, NoteOriginX, NoteLockX, NoteLockN, LastNoteX, NoteMissN
	global NoteFresh, NoteIndep, NoteMissAt, QpcFreq
	global NoteAllX, NoteAllY, NoteAllN, NoteH, NoteHandoff
	global NoteNextX, NoteLockY, NoteNextY
	if (NoteIndep and !NoteFresh and NoteLockX >= 0)
		{
		LastNoteX := NoteLockX
		return NoteLockX
		}
	LastNoteX := -1
	NoteNextX := -1
	NoteNextY := -1
	if (NoteScanAll() < 1)
		{
		DllCall("QueryPerformanceCounter", "Int64*", NoteMissNow)
		if (!NoteMissAt)
			NoteMissAt := NoteMissNow
		if (NoteLockX >= 0 and ((NoteMissNow - NoteMissAt) * 1000.0 / QpcFreq) <= 260)
			{
			LastNoteX := NoteLockX
			return NoteLockX
			}
		NoteLockX := -1
		NoteLockN := 0
		NoteLockY := -1
		NoteMissAt := 0
		return -1
		}
	NoteMissAt := 0
	sel := 1
	matched := false
	if (NoteLockX >= 0)
		{
		i := 1
		while (i <= NoteAllN)
			{
			if (Abs((NoteOriginX + NoteAllX[i]) - NoteLockX) <= 55
				and (NoteLockY < 0 or NoteAllY[i] <= NoteLockY + 100))
				{
				sel := i
				matched := true
				break
				}
			i++
			}
		}
	hoff := NoteHandoff
	if (hoff < 0)
		hoff := 0
	if (hoff > 200)
		hoff := 200
	if (NoteAllN > sel and hoff > 0 and NoteAllY[sel] > (NoteH - 13 - hoff))
		{
		sel := sel + 1
		matched := false
		}
	newX := NoteOriginX + NoteAllX[sel]
	if (newX < FishBarLeft)
		newX := FishBarLeft
	if (newX > FishBarRight)
		newX := FishBarRight
	if (!matched)
		{
		NoteLockX := newX
		NoteLockN := 1
		}
	else
		{
		NoteLockN := NoteLockN + 1
		nAvg := (NoteLockN < 8) ? NoteLockN : 8
		NoteLockX := NoteLockX + ((newX - NoteLockX) / nAvg)
		}
	NoteLockY := NoteAllY[sel]
	LastNoteX := NoteLockX
	if (NoteAllN > sel)
		{
		NoteNextX := NoteOriginX + NoteAllX[sel + 1]
		if (NoteNextX < FishBarLeft)
			NoteNextX := FishBarLeft
		if (NoteNextX > FishBarRight)
			NoteNextX := FishBarRight
		NoteNextY := NoteAllY[sel + 1]
		}
	return NoteLockX
}

CaptureStrip() {
	global hCaptureMemDC, hCaptureScreenDC, CaptureW, CaptureH, FishBarLeft, FishBarTop, RobloxHwnd
	global hNoteMemDC, NoteW, NoteH, NoteFullH, NoteTop
	global pNoteBits, pCaptureBits, pCaptureOwn
	global NoteIndep, NoteOriginX, NoteOriginY, NoteNeeded
	global NoteFresh, NoteBlitAt, NoteRefreshMs, QpcFreq, NoteLockX, CapExtra
	RobloxClientRect(RobloxHwnd, cwx, cwy)
	if (!NoteNeeded)
		{
		pCaptureBits := pCaptureOwn
		DllCall("BitBlt", "Ptr", hCaptureMemDC, "Int", 0, "Int", 0, "Int", CaptureW, "Int", CaptureH + 38 + CapExtra
			, "Ptr", hCaptureScreenDC, "Int", cwx + Round(FishBarLeft), "Int", cwy + Round(FishBarTop) - 18, "UInt", 0x00CC0020)
		return
		}
	if (NoteIndep and hNoteMemDC)
		{
		DllCall("QueryPerformanceCounter", "Int64*", NoteNowT)
		NoteRefreshMs := (NoteLockX >= 0) ? 80 : 45
		NoteFresh := (!NoteBlitAt or ((NoteNowT - NoteBlitAt) * 1000.0 / QpcFreq) >= NoteRefreshMs)
		if (NoteFresh)
			{
			NoteBlitAt := NoteNowT
			DllCall("BitBlt", "Ptr", hNoteMemDC, "Int", 0, "Int", 0, "Int", NoteW, "Int", NoteFullH
				, "Ptr", hCaptureScreenDC, "Int", cwx + NoteOriginX, "Int", cwy + NoteOriginY, "UInt", 0x00CC0020)
			}
		pCaptureBits := pCaptureOwn
		DllCall("BitBlt", "Ptr", hCaptureMemDC, "Int", 0, "Int", 0, "Int", CaptureW, "Int", CaptureH + 38 + CapExtra
			, "Ptr", hCaptureScreenDC, "Int", cwx + Round(FishBarLeft), "Int", cwy + Round(FishBarTop) - 18, "UInt", 0x00CC0020)
		return
		}
	if (hNoteMemDC and NoteFullH > CaptureH)
		{
		DllCall("BitBlt", "Ptr", hNoteMemDC, "Int", 0, "Int", 0, "Int", NoteW, "Int", NoteFullH
			, "Ptr", hCaptureScreenDC, "Int", cwx + Round(FishBarLeft), "Int", cwy + Round(NoteTop), "UInt", 0x00CC0020)
		if (NoteW = CaptureW and pNoteBits)
			pCaptureBits := pNoteBits + (NoteH * NoteW * 4)
		else
			{
			pCaptureBits := pCaptureOwn
			DllCall("BitBlt", "Ptr", hCaptureMemDC, "Int", 0, "Int", 0, "Int", CaptureW, "Int", CaptureH + 38
				, "Ptr", hNoteMemDC, "Int", 0, "Int", NoteH - 18, "UInt", 0x00CC0020)
			}
		return
		}
	pCaptureBits := pCaptureOwn
	DllCall("BitBlt", "Ptr", hCaptureMemDC, "Int", 0, "Int", 0, "Int", CaptureW, "Int", CaptureH + 38 + CapExtra
		, "Ptr", hCaptureScreenDC, "Int", cwx + Round(FishBarLeft), "Int", cwy + Round(FishBarTop) - 18, "UInt", 0x00CC0020)
}

CaptureEdgeStrips() {
	global UiEdgeOn, pCaptureBits, pUiEdgeBits, CaptureW
	if (!UiEdgeOn or !pCaptureBits)
		return
	pUiEdgeBits := pCaptureBits - (18 * CaptureW * 4)
}

UiEdgeFrac(r, step) {
	global pUiEdgeBits, CaptureW, UiEdgeH
	if (!pUiEdgeBits or r < 2 or r > UiEdgeH - 3 or CaptureW < 8)
		return 0
	oA := (r - 2) * CaptureW * 4
	oB := (r + 2) * CaptureW * 4
	n := 0
	hit := 0
	x := 0
	while (x < CaptureW)
		{
		pa := NumGet(pUiEdgeBits + 0, oA + (x * 4), "UInt")
		pb := NumGet(pUiEdgeBits + 0, oB + (x * 4), "UInt")
		la := ((pa & 0xFF) + ((pa >> 8) & 0xFF) + ((pa >> 16) & 0xFF)) // 3
		lb := ((pb & 0xFF) + ((pb >> 8) & 0xFF) + ((pb >> 16) & 0xFF)) // 3
		d := la - lb
		if (d < 0)
			d := 0 - d
		if (d >= 20)
			hit := hit + 1
		n := n + 1
		x := x + step
		}
	return n ? (hit / n) : 0
}

UiEdgeBandMax(r0, r1, rstep, cstep, ByRef bestR) {
	best := 0
	bestR := r0
	r := r0
	while (r <= r1)
		{
		f := UiEdgeFrac(r, cstep)
		if (f > best)
			{
			best := f
			bestR := r
			}
		r := r + rstep
		}
	return best
}

TrackEdgesVisible() {
	global UiTopRows, UiBotOff, UiEdgeH, UiGateN
	UiGateN := (UiGateN >= 0 and UiGateN < 3) ? UiGateN + 1 : 0
	tM := UiEdgeBandMax(2 + Mod(UiGateN, 2), UiTopRows - 3, 2, 8, rt)
	bM := UiEdgeBandMax(UiBotOff + 2 + (UiGateN // 2), UiEdgeH - 3, 2, 8, rb)
	return ((tM >= 0.5 and bM >= 0.35) or (bM >= 0.5 and tM >= 0.35))
}

UiStartGate() {
	global UiPhantomT, QpcFreq, UiEdgesKnownGood
	if (TrackEdgesVisible())
		{
		UiPhantomT := 0
		return true
		}
	DllCall("QueryPerformanceCounter", "Int64*", gnow)
	if (!UiPhantomT)
		{
		UiPhantomT := gnow
		return false
		}
	if (((gnow - UiPhantomT) / QpcFreq) >= (UiEdgesKnownGood ? 4.0 : 0.5))
		{
		UiPhantomT := 0
		UiEdgesKnownGood := false
		return true
		}
	return false
}

UiEdgeReset() {
	global UiState, UiPhantomT, UiGoneT, UiGreenT, UiCallN, UiLearnT, UiLearnN, UiAccT, UiAccB
	global UiEdgeTY, UiEdgeBY, UiPeakT, UiPeakB, UiThr, UiCntT, UiCntB, UiEdgeLatch, UiArmT, UiFightT0, UiLastGone
	UiState := 0
	UiArmT := 0
	UiFightT0 := 0
	UiLastGone := false
	UiPhantomT := 0
	UiGoneT := 0
	UiGreenT := 0
	UiCallN := 0
	UiLearnT := 0
	UiLearnN := 0
	UiAccT := {}
	UiAccB := {}
	UiCntT := {}
	UiCntB := {}
	UiEdgeLatch := false
	UiEdgeTY := -1
	UiEdgeBY := -1
	UiPeakT := 0
	UiPeakB := 0
	UiThr := 9
}

UiEdgeStart() {
	global UiState, UiLearnT, UiLearnN, UiAccT, UiAccB, UiGoneT, UiGreenT, UiEdgeOn, UiFightT0
	UiEdgeReset()
	if (!UiEdgeOn)
		{
		UiState := 3
		return
		}
	DllCall("QueryPerformanceCounter", "Int64*", UiLearnT)
	UiFightT0 := UiLearnT
	UiState := 1
}

UiEdgeTick() {
	global UiState, UiLearnT, UiLearnN, UiAccT, UiAccB, UiEdgeTY, UiEdgeBY, UiPeakT, UiPeakB, UiThr
	global UiGoneT, UiGreenT, UiCallN, UiTopRows, UiBotOff, UiEdgeH, QpcFreq, UiEdgesKnownGood
	global UiCntT, UiCntB, UiEdgeLatch, UiTopStart, UiLatchMs, UiFightT0, UiArmT, UiResumeF, UiLastGone
	if (UiState = 0)
		return "off"
	DllCall("QueryPerformanceCounter", "Int64*", unow)
	UiCallN := UiCallN + 1
	if (UiState = 1)
		{
		if (Mod(UiCallN, 2) = 0)
			{
			UiLearnRot := Mod(UiLearnN, 3)
			r := ((UiTopStart >= 2) ? UiTopStart : 2) + UiLearnRot
			while (r <= UiTopRows - 3)
				{
				UiAccT[r] := (UiAccT.HasKey(r) ? UiAccT[r] : 0) + UiEdgeFrac(r, 8)
				UiCntT[r] := (UiCntT.HasKey(r) ? UiCntT[r] : 0) + 1
				r := r + 3
				}
			r := UiBotOff + 2 + UiLearnRot
			while (r <= UiEdgeH - 3)
				{
				UiAccB[r] := (UiAccB.HasKey(r) ? UiAccB[r] : 0) + UiEdgeFrac(r, 8)
				UiCntB[r] := (UiCntB.HasKey(r) ? UiCntB[r] : 0) + 1
				r := r + 3
				}
			UiLearnN := UiLearnN + 1
			}
		if (UiLearnN >= 9 and ((unow - UiLearnT) / QpcFreq) >= 0.5)
			{
			bT := -1
			bTv := -1
			for k, v in UiAccT
				{
				v := v / UiCntT[k]
				if (v > bTv)
					{
					bTv := v
					bT := k
					}
				}
			bB := -1
			bBv := -1
			for k, v in UiAccB
				{
				v := v / UiCntB[k]
				if (v > bBv)
					{
					bBv := v
					bB := k
					}
				}
			UiPeakT := (bT >= 0) ? bTv : 0
			UiPeakB := (bB >= 0) ? bBv : 0
			if (UiPeakT < 0.4 or UiPeakB < 0.4)
				{
				if (((unow - UiFightT0) / QpcFreq) < 3.0)
					{
					UiEdgeRelearn(unow)
					return "learning"
					}
				UiState := 3
				return "present"
				}
			UiEdgeBandMax(bT - 1, bT + 1, 1, 2, rt)
			UiEdgeBandMax(bB - 1, bB + 1, 1, 2, rb)
			UiEdgeTY := rt
			UiEdgeBY := rb
			UiThr := 0.5 * (UiPeakT + UiPeakB)
			UiState := 2
			UiArmT := unow
			UiEdgesKnownGood := true
			}
		return "learning"
		}
	if (UiState = 2 and Mod(UiCallN, 2) = 0)
		{
		sT := UiEdgeFrac(UiEdgeTY, 3)
		sB := UiEdgeFrac(UiEdgeBY, 3)
		if (sT >= 0.5 * UiPeakT or (sT >= 0.25 * UiPeakT and sB >= 0.5 * UiPeakB))
			{
			UiLastGone := false
			if (!UiEdgeLatch and (!UiGoneT or (sT >= UiResumeF * UiPeakT and sB >= UiResumeF * UiPeakB) or ((unow - UiGoneT) * 1000.0 / QpcFreq) >= 500))
				{
				UiGoneT := 0
				UiGreenT := 0
				}
			}
		else
			{
			UiLastGone := true
			if (!UiGoneT)
				UiGoneT := unow
			else if (((unow - UiGoneT) * 1000.0 / QpcFreq) >= UiLatchMs)
				UiEdgeLatch := true
			if (!UiEdgeLatch and ((unow - UiArmT) / QpcFreq) < 1.5 and (UiEdgeBandMax(UiTopStart, UiTopRows - 3, 1, 8, UiRelearnRow) >= 0.5 * UiPeakT or UiEdgeBandMax(UiBotOff + 2, UiEdgeH - 3, 1, 8, UiRelearnRow) >= 0.5 * UiPeakB))
				{
				UiEdgeRelearn(unow)
				return "learning"
				}
			}
		}
	if ((UiState = 3 and Mod(UiCallN, 10) = 0) or (UiState = 2 and UiGoneT and Mod(UiCallN, 3) = 0))
		{
		if (GreenCornerPresent())
			{
			if (!UiGreenT)
				UiGreenT := unow
			}
		else
			UiGreenT := 0
		}
	goneMs := UiGoneT ? ((unow - UiGoneT) * 1000.0 / QpcFreq) : 0
	greenMs := UiGreenT ? ((unow - UiGreenT) * 1000.0 / QpcFreq) : 0
	if (UiState = 2 and goneMs >= 500 and (UiEdgeLatch or UiLastGone))
		return "gone"
	if (UiState = 2 and goneMs >= 200 and greenMs >= 200)
		return "gone"
	if (UiState = 3 and greenMs >= 800)
		return "gone"
	return "present"
}

UiHandsOff(uhTick) {
	global UiGoneT, UiState, SpecialRod, PrecisionDown, PrecisionUpAt, MaxLeftToggle, MaxRightToggle, BelDown, UiCallN, DarkFlashing
	if (SpecialRod = "Tranquility" or SpecialRod = "Lullaby")
		return false
	if (uhTick and UiState = 2)
		{
		if (Mod(UiCallN, 2) = 0)
			UiCallN := UiCallN + 1
		UiEdgeTick()
		}
	if (!UiGoneT)
		return false
	if (SpecialRod = "Darkheart" and (DarkFlashing or FrameIsDark()))
		return false
	MaxLeftToggle := false
	MaxRightToggle := false
	if (PrecisionDown or GetKeyState("LButton"))
		{
		send {lbutton up}
		PrecisionDown := false
		DllCall("QueryPerformanceCounter", "Int64*", PrecisionUpAt)
		}
	if (SpecialRod = "Bellona's Waraxe" and (BelDown[1] or BelDown[2] or GetKeyState("RButton")))
		BellonaRelease()
	return true
}

UiEdgeRelearn(ut) {
	global UiState, UiLearnT, UiLearnN, UiAccT, UiAccB, UiCntT, UiCntB, UiGoneT, UiGreenT, UiCallN, UiLastGone
	UiState := 1
	UiLastGone := false
	UiLearnT := ut
	UiLearnN := 0
	UiAccT := {}
	UiAccB := {}
	UiCntT := {}
	UiCntB := {}
	UiGoneT := 0
	UiGreenT := 0
	UiCallN := 1
}

GreenCornerPresent() {
	global hUiGrnDC, pUiGrnBits, hCaptureScreenDC, UiGrnW, UiGrnH, RobloxHwnd
	if (!hUiGrnDC or !pUiGrnBits)
		return false
	RobloxClientRect(RobloxHwnd, cwx, cwy, cww, cwh)
	DllCall("BitBlt", "Ptr", hUiGrnDC, "Int", 0, "Int", 0, "Int", UiGrnW, "Int", UiGrnH
		, "Ptr", hCaptureScreenDC, "Int", cwx, "Int", cwy + Round(cwh * 0.90), "UInt", 0x00CC0020)
	cnt := 0
	y := 0
	while (y < UiGrnH)
		{
		off := y * UiGrnW * 4
		x := 0
		while (x < UiGrnW)
			{
			px := NumGet(pUiGrnBits + 0, off + (x * 4), "UInt")
			if (((px >> 8) & 0xFF) >= 240)
				{
				pr := (px >> 16) & 0xFF
				pb := px & 0xFF
				if (pr >= 140 and pr <= 170 and pb >= 140 and pb <= 170)
					{
					cnt := cnt + 1
					if (cnt >= 3)
						return true
					}
				}
			x := x + 3
			}
		y := y + 3
		}
	return false
}

ClampPct(v, lo, hi) {
	if (v = "" or v < lo)
		return lo
	if (v > hi)
		return hi
	return v
}

; Sleep used inside the rod minigame. AutoHotkey's own Sleep is rounded up to ~15 ms by
; Windows, so "sleep 1" really waited 15 ms. With high-precision timing on (the macro raises
; the Windows timer to 1 ms while running) short waits are done with the system Sleep instead.
MgSleep(ms) {
	global HiResOn
	if (ms <= 0)
		{
		Sleep, 0
		return
		}
	if (HiResOn and ms <= 40)
		DllCall("Sleep", "UInt", Round(ms))
	else
		Sleep, %ms%
}

PreciseSleep(ms) {
	global QpcFreq
	if (ms <= 0)
		return
	DllCall("QueryPerformanceCounter", "Int64*", tNow)
	tEnd := tNow + Round(ms * QpcFreq / 1000)
	Loop
		{
		DllCall("QueryPerformanceCounter", "Int64*", tNow)
		if (tNow >= tEnd)
			return
		Sleep, -1
		}
}

SleepTrack(ms, dir := "", useArrow := false) {
	global MacroRunning, FishX, FishBarTooltipHeight, QpcFreq, RunLeft, RunWidth, HeldFraction
	HeldFraction := 1.0
	if (ms <= 15)
		{
		MgSleep(ms < 0 ? 0 : ms)
		return
		}

	DllCall("QueryPerformanceCounter", "Int64*", tStart)
	Loop
		{
		if (!MacroRunning)
			return
		DllCall("QueryPerformanceCounter", "Int64*", tNow)
		elapsed := (tNow - tStart) * 1000.0 / QpcFreq
		remain := ms - elapsed
		if (remain <= 0)
			return
		if (remain <= 20)
			{

			MgSleep(Round(remain))
			return
			}
		CaptureStrip()
		if (UiHandsOff(true))
			return
		nx := GetFishPos()
		if (nx >= 0)
			{
			FishX := nx
			MoveHudFish(nx)
			}

		if (dir != "")
			{
			if (useArrow)
				bx := FindArrowX()
			else
				bx := (BarPresent() and RunWidth > 0) ? RunLeft + (RunWidth/2) : -1
			if (bx >= 0)
				{
				if (useArrow)
					MoveHudBarC(bx)
				else
					MoveHudBarSpan(RunLeft, RunWidth)
				if ((dir == "Left" and bx <= FishX) or (dir == "Right" and bx >= FishX))
					{
					HeldFraction := elapsed/ms
					return
					}
				}
			}
		}
}

;====================================================================================================;

ScanRowBar(y, minRun) {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft, RunLeft, RunWidth
	if (y < 0 or y >= CaptureH)
		return false
	rowOffset := y * CaptureW * 4
	minL := 255
	maxL := 0
	Loop, % CaptureW
		{
		px := NumGet(pCaptureBits + 0, rowOffset + ((A_Index-1)*4), "UInt")
		lum := ((px & 0xFF) + ((px >> 8) & 0xFF) + ((px >> 16) & 0xFF)) // 3
		if (lum < minL)
			minL := lum
		if (lum > maxL)
			maxL := lum
		}
	if (maxL - minL < 40)
		return false
	thr := minL + (maxL - minL) * 0.55

	maxGap := Round(CaptureW * 0.06)
	if (maxGap < 6)
		maxGap := 6
	bestStart := -1
	bestLen := 0
	spanStart := -1
	spanEnd := -1
	gap := 0
	Loop, % CaptureW
		{
		x := A_Index - 1
		px := NumGet(pCaptureBits + 0, rowOffset + (x*4), "UInt")
		lum := ((px & 0xFF) + ((px >> 8) & 0xFF) + ((px >> 16) & 0xFF)) // 3
		if (lum > thr)
			{
			if (spanStart < 0)
				spanStart := x
			spanEnd := x
			gap := 0
			}
		else if (spanStart >= 0)
			{
			gap++
			if (gap > maxGap)
				{
				spanLen := spanEnd - spanStart + 1
				if (spanLen > bestLen)
					{
					bestLen := spanLen
					bestStart := spanStart
					}
				spanStart := -1
				spanEnd := -1
				gap := 0
				}
			}
		}
	if (spanStart >= 0)
		{
		spanLen := spanEnd - spanStart + 1
		if (spanLen > bestLen)
			{
			bestLen := spanLen
			bestStart := spanStart
			}
		}
	if (bestLen < minRun)
		return false
	RunLeft := FishBarLeft + bestStart
	RunWidth := bestLen
	return true
}

CalibrateBarRow(minRun) {
	global CaptureH, CaptureW, BarScanRow, RunLeft, RunWidth, BarRowAgreement
	bestLen := 0
	bestRow := -1
	bestLeft := 0
	rowRuns := {}
	Loop, % CaptureH
		{
		y := A_Index - 1
		if (ScanRowBar(y, minRun))
			{
			rowRuns[y] := {l: RunLeft, w: RunWidth}
			if (RunWidth > bestLen)
				{
				bestLen := RunWidth
				bestRow := y
				bestLeft := RunLeft
				}
			}
		}
	if (bestRow < 0)
		{
		BarRowAgreement := 0
		return false
		}

	bestCentre := bestLeft + bestLen/2
	agree := 0
	for y, r in rowRuns
		{
		c := r.l + r.w/2
		if (Abs(c - bestCentre) <= CaptureW*0.15 and r.w >= bestLen*0.5 and r.w <= bestLen*1.5)
			agree++
		}
	BarRowAgreement := agree
	BarScanRow := bestRow
	RunLeft := bestLeft
	RunWidth := bestLen
	return true
}

ToBGR(rgbHex) {
	v := rgbHex + 0
	return ((v & 0xFF) << 16) | (v & 0xFF00) | ((v >> 16) & 0xFF)
}

ColSpread(x0, x1, fishX) {
	global pCaptureBits, CaptureW, CaptureH
	if (x0 < 0)
		x0 := 0
	if (x1 > CaptureW)
		x1 := CaptureW
	loR := 999999, hiR := -1, loG := 999999, hiG := -1, loB := 999999, hiB := -1
	n := 0
	x := x0
	while (x < x1)
		{
		if (Abs(x - fishX) > 14)
			{
			sR := 0, sG := 0, sB := 0
			y := (CaptureH < 22) ? (CaptureH // 3) : 8
			while (y < ((CaptureH < 22) ? CaptureH : 22))
				{
				px := NumGet(pCaptureBits + 0, (y*CaptureW + x)*4, "UInt")
				sB += px & 0xFF
				sG += (px >> 8) & 0xFF
				sR += (px >> 16) & 0xFF
				y += 2
				}
			if (sR < loR)
				loR := sR
			if (sR > hiR)
				hiR := sR
			if (sG < loG)
				loG := sG
			if (sG > hiG)
				hiG := sG
			if (sB < loB)
				loB := sB
			if (sB > hiB)
				hiB := sB
			n++
			}
		x += 2
		}
	if (n < 10)
		return -1
	return ((hiR - loR) + (hiG - loG) + (hiB - loB)) / 7
}

FrameIsDark() {
	global pCaptureBits, CaptureW, CaptureH
	dark := 0
	n := 0
	y := 0
	while (y < CaptureH)
		{
		off := y * CaptureW * 4
		x := 0
		while (x < CaptureW)
			{
			v := NumGet(pCaptureBits + 0, off + (x*4), "UInt")
			if ((((v & 0xFF) + ((v >> 8) & 0xFF) + ((v >> 16) & 0xFF)) // 3) < 40)
				dark++
			n++
			x += 4
			}
		y += 2
		}
	if (n < 1)
		return false
	return ((dark * 100 // n) >= 85)
}

ManiaVisible() {
	global pNoteBits, NoteW, NoteH, ManiaHitY, WindowHeight
	static fr := [0.1230, 0.3740, 0.6220, 0.8750]
	if (!pNoteBits or NoteH < 120)
		return false
	ys := []
	n := 0
	MvExpect := NoteH - (WindowHeight * 0.0767)
	MvWin := WindowHeight * 0.0625
	MvNear := 0
	li := 1
	while (li <= 4)
		{
		cx := Round(NoteW * fr[li])
		low := -1
		MvLaneNear := false
		s := -1
		y := 0
		while (y < NoteH)
			{
			v := NumGet(pNoteBits + 0, (y*NoteW + cx)*4, "UInt")
			b := v & 0xFF
			g := (v >> 8) & 0xFF
			r := (v >> 16) & 0xFF
			mx := r
			mn := r
			if (g > mx)
				mx := g
			if (b > mx)
				mx := b
			if (g < mn)
				mn := g
			if (b < mn)
				mn := b
			if (mx > 90 and (mx - mn) > 35)
				{
				if (s < 0)
					s := y
				}
			else
				{
				h := y - s
				if (s >= 0)
					{
					if (h >= 8 and h <= 30)
						low := s + (h // 2)
					if (Abs((s + (h // 2)) - MvExpect) <= MvWin)
						MvLaneNear := true
					}
				s := -1
				}
			y++
			}
		if (s >= 0 and Abs((s + ((NoteH - s) // 2)) - MvExpect) <= MvWin)
			MvLaneNear := true
		if (low >= 0)
			{
			n++
			ys[n] := low
			}
		if (MvLaneNear)
			MvNear++
		li++
		}
	if (n < 3)
		return false
	i := 1
	while (i <= n)
		{
		c := 0
		j := 1
		while (j <= n)
			{
			if (Abs(ys[j] - ys[i]) <= 10)
				c++
			j++
			}
		if (c >= 3)
			{
			hit := -1
			j := 1
			while (j <= n)
				{
				if (Abs(ys[j] - ys[i]) <= 10 and ys[j] > hit)
					hit := ys[j]
				j++
				}
			expect := NoteH - (WindowHeight * 0.0767)
			if (hit >= 0 and Abs(hit - expect) <= NoteH * 0.04)
				{
				if (ManiaHitY < 0)
					ManiaHitY := hit
				else
					ManiaHitY := (ManiaHitY * 0.8) + (hit * 0.2)
				}
			return true
			}
		i++
		}
	if (MvNear >= 3)
		return true
	return false
}

ManiaStep() {
	global pNoteBits, NoteW, NoteH, QpcFreq, WindowHeight
	global ManiaPrevY, ManiaPrevT, ManiaSpeed, ManiaFired, ManiaLead, ManiaSeen, ManiaHitY
	static fr := [0.1230, 0.3740, 0.6220, 0.8750]
	static keys := ["d", "f", "j", "k"]
	if (!pNoteBits or NoteH < 120)
		return false
	hitY := (ManiaHitY >= 0) ? ManiaHitY : (NoteH - (WindowHeight * 0.0767))
	minH := Round(NoteH * 0.047)
	if (minH < 20)
		minH := 20
	any := false
	DllCall("QueryPerformanceCounter", "Int64*", tn)
	li := 1
	while (li <= 4)
		{
		cx := Round(NoteW * fr[li])
		lowTop := -1
		lowBot := -1
		s := -1
		y := 0
		while (y < NoteH)
			{
			v := NumGet(pNoteBits + 0, (y*NoteW + cx)*4, "UInt")
			b := v & 0xFF
			g := (v >> 8) & 0xFF
			r := (v >> 16) & 0xFF
			mx := r
			mn := r
			if (g > mx)
				mx := g
			if (b > mx)
				mx := b
			if (g < mn)
				mn := g
			if (b < mn)
				mn := b
			if (mx > 90 and (mx - mn) > 35)
				{
				any := true
				if (s < 0)
					s := y
				}
			else
				{
				if (s >= 0 and y - s >= minH)
					{
					lowTop := s
					lowBot := y - 1
					}
				s := -1
				}
			y++
			}
		if (s >= 0 and NoteH - s >= minH)
			{
			lowTop := s
			lowBot := NoteH - 1
			}

		if (lowBot < 0)
			{
			ManiaFired[li] := false
			ManiaPrevY[li] := -1
			li++
			continue
			}
		cy := (lowTop + lowBot) / 2
		if (ManiaPrevY[li] >= 0 and cy < ManiaPrevY[li] - 60)
			ManiaFired[li] := false
		if (ManiaPrevY[li] >= 0 and ManiaPrevT[li] > 0)
			{
			dt := (tn - ManiaPrevT[li]) / QpcFreq
			if (dt > 0.001 and dt < 0.5 and cy > ManiaPrevY[li])
				ManiaSpeed[li] := ManiaSpeed[li] * 0.6 + ((cy - ManiaPrevY[li]) / dt) * 0.4
			}
		ManiaPrevY[li] := cy
		ManiaPrevT[li] := tn
		if (!ManiaFired[li] and ManiaSpeed[li] > 20)
			{
			tth := (hitY - cy) / ManiaSpeed[li] * 1000
			if (tth <= ManiaLead)
				{
				send % "{" . keys[li] . "}"
				ManiaFired[li] := true
				}
			}
		li++
		}
	ManiaSeen := any
	return any
}

NoiseHasMark(arr, n, x, tol) {
	i := 1
	while (i <= n)
		{
		if (Abs(arr[i] - x) <= tol)
			return true
		i++
		}
	return false
}

NoiseScan() {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft, QpcFreq, FishColor, FishBarColorTolerance
	global NoiseBarL, NoiseBarW, NoiseFishX, NoiseFound, NoiseScanned, NoiseFishFresh
	global NoisePrevC, NoisePrevT, NoiseFishPrev, NoiseFishT, NoiseStillX, NoiseStillC, NoiseWCal, NoiseJumpN
	global NoiseWCnt, NoiseWVote, NoiseZOK, NoiseZoneTgt
	global NoiseLastD, NoiseOscN, NoiseVelC
	global NoiseRowOff
	global NoiseCoastN
	global NoiseEHist
	global NoiseJumpHold
	global NoiseRate, NoiseRateT, NoiseN6, NoiseN8, NoiseN15, NoiseN45
	global NoiseAltW, NoiseAltN, NoiseZSeenT
	global NoiseBandT, NoiseBandB, NoiseRlW, NoiseRlN
	if (NoiseScanned)
		return NoiseFound
	NoiseScanned := true
	DllCall("QueryPerformanceCounter", "Int64*", rtnow)
	rdt := (NoiseRateT > 0) ? ((rtnow - NoiseRateT) / QpcFreq) : 0
	NoiseRateT := rtnow
	if (rdt > 0 and rdt < 0.25)
		{
		rnow := rdt / 0.040
		if (rnow < 1)
			rnow := 1
		NoiseRate := (NoiseRate * 0.8) + (rnow * 0.2)
		}
	if (NoiseRate < 1)
		NoiseRate := 1
	NoiseN6 := (NoiseRate <= 1) ? 6 : Max(2, Round(6 / NoiseRate))
	NoiseN8 := (NoiseRate <= 1) ? 8 : Max(2, Round(8 / NoiseRate))
	NoiseN15 := (NoiseRate <= 1) ? 15 : Max(3, Round(15 / NoiseRate))
	NoiseN45 := (NoiseRate <= 1) ? 45 : Max(8, Round(45 / NoiseRate))
	NoiseFound := false
	NoiseFishX := -1
	NoiseFishFresh := false
	y0 := Round(CaptureH * 0.10)
	y1 := Round(CaptureH * 0.35)
	if (y1 - y0 < 2)
		{
		y0 := 0
		y1 := CaptureH
		}
	step := 1
	ncol := CaptureW // step
	if (ncol < 40)
		return false
	bmWmax := Round(CaptureW * 0.008) + 2
	bvStep := CaptureH // 13
	if (bvStep < 1)
		bvStep := 1
	bvTot := 0
	byq := 0
	while (byq < CaptureH)
		{
		bvTot++
		byq += bvStep
		}
	bvNeed := Round(bvTot * 0.60)
	if (bvNeed < 3)
		bvNeed := 3
	bmN := 0
	bmX := []
	if (NoiseBandT > -99)
		{
		bT0 := pCaptureBits + (NoiseBandT * CaptureW * 4)
		bT2 := bT0 + (2 * CaptureW * 4)
		bB0 := pCaptureBits + ((NoiseBandB - 4) * CaptureW * 4)
		bRow := CaptureW * 4
		brun := -1
		bx := 0
		while (bx <= CaptureW)
			{
			bIsEdge := false
			if (bx < CaptureW)
				{
				v := NumGet(bT2 + 0, bx*4, "UInt")
				if (!(v & 0xF0F0F0) and (v & 0xFF) <= 6 and ((v >> 8) & 0xFF) <= 10 and ((v >> 16) & 0xFF) <= 6)
					{
					tMiss := 0
					bMiss := 0
					bk := 0
					while (bk < 5)
						{
						if (bk != 2)
							{
							v := NumGet(bT0 + 0, (bk*bRow) + bx*4, "UInt")
							if !(!(v & 0xF0F0F0) and (v & 0xFF) <= 6 and ((v >> 8) & 0xFF) <= 10 and ((v >> 16) & 0xFF) <= 6)
								tMiss++
							}
						v := NumGet(bB0 + 0, (bk*bRow) + bx*4, "UInt")
						if !(!(v & 0xF0F0F0) and (v & 0xFF) <= 6 and ((v >> 8) & 0xFF) <= 10 and ((v >> 16) & 0xFF) <= 6)
							bMiss++
						if (tMiss > 1 or bMiss > 1)
							break
						bk++
						}
					if (bk >= 5)
						bIsEdge := true
					}
				}
			if (bIsEdge)
				{
				if (brun < 0)
					brun := bx
				}
			else if (brun >= 0)
				{
				if (bx - brun <= bmWmax)
					{
					bmN++
					bmX[bmN] := (brun + bx - 1) // 2
					}
				brun := -1
				}
			bx++
			}
		}
	if (bmN = 0)
		{
		brun := -1
		bx := 0
		while (bx <= CaptureW)
			{
			bIsEdge := false
			if (bx < CaptureW)
				{
				bHit := 0
				bSeen := 0
				by2 := 0
				while (by2 < CaptureH)
					{
					v := NumGet(pCaptureBits + 0, (by2*CaptureW + bx)*4, "UInt")
					bSeen++
					if (!(v & 0xF0F0F0) and (v & 0xFF) <= 6 and ((v >> 8) & 0xFF) <= 10 and ((v >> 16) & 0xFF) <= 6)
						bHit++
					if ((bHit + (bvTot - bSeen)) < bvNeed)
						break
					by2 += bvStep
					}
				if (bHit >= bvNeed)
					bIsEdge := true
				}
			if (bIsEdge)
				{
				if (brun < 0)
					brun := bx
				}
			else if (brun >= 0)
				{
				if (bx - brun <= bmWmax)
					{
					bmN++
					bmX[bmN] := (brun + bx - 1) // 2
					}
				brun := -1
				}
			bx++
			}
		if (bmN >= 2)
			{
			lmid := CaptureH // 2
			lPT := -99
			lPB := -99
			lHit := false
			li := 1
			while (li <= bmN and !lHit)
				{
				lx := bmX[li]
				v := NumGet(pCaptureBits + 0, (lmid*CaptureW + lx)*4, "UInt")
				if (!(v & 0xF0F0F0) and (v & 0xFF) <= 6 and ((v >> 8) & 0xFF) <= 10 and ((v >> 16) & 0xFF) <= 6)
					{
					lt := lmid
					while (lt > -18)
						{
						v := NumGet(pCaptureBits + ((lt - 1)*CaptureW + lx)*4, 0, "UInt")
						if !(!(v & 0xF0F0F0) and (v & 0xFF) <= 6 and ((v >> 8) & 0xFF) <= 10 and ((v >> 16) & 0xFF) <= 6)
							break
						lt--
						}
					lb := lmid
					while (lb < CaptureH + 19)
						{
						v := NumGet(pCaptureBits + ((lb + 1)*CaptureW + lx)*4, 0, "UInt")
						if !(!(v & 0xF0F0F0) and (v & 0xFF) <= 6 and ((v >> 8) & 0xFF) <= 10 and ((v >> 16) & 0xFF) <= 6)
							break
						lb++
						}
					if (lt > -18 and lt < 0 and lb >= CaptureH and lb < CaptureH + 19 and (lb - lt + 1) >= CaptureH * 1.2 and (lb - lt + 1) <= CaptureH * 1.7)
						{
						if (lPT > -99 and Abs(lt - lPT) <= 1 and Abs(lb - lPB) <= 1)
							{
							NoiseBandT := Max(lt, lPT)
							NoiseBandB := Min(lb, lPB)
							lHit := true
							}
						lPT := lt
						lPB := lb
						}
					}
				li++
				}
			}
		}
	NoiseEHist.Push(bmX.Clone())
	if (NoiseEHist.Length() > 20)
		NoiseEHist.RemoveAt(1)
	if (bmN >= 2 and NoiseEHist.Length() >= 20)
		{
		sN := 0
		sKeep := []
		si := 1
		while (si <= bmN)
			{
			sx := bmX[si]
			scnt := 0
			sh := 1
			while (sh <= NoiseEHist.Length())
				{
				harr := NoiseEHist[sh]
				sj := 1
				while (sj <= harr.Length())
					{
					if (Abs(harr[sj] - sx) <= 2)
						{
						scnt++
						break
						}
					sj++
					}
				sh++
				}
			if (scnt < 18 or (NoisePrevC >= 0 and NoiseWCal >= 40 and (Abs(sx - (NoisePrevC - (NoiseWCal / 2))) <= 4 or Abs(sx - (NoisePrevC + (NoiseWCal / 2))) <= 4)))
				{
				sN++
				sKeep[sN] := sx
				}
			si++
			}
		if (sN >= 2)
			{
			bmN := sN
			bmX := sKeep
			}
		}
	if (bmN >= 2 and !NoiseZOK and bmX[1] > 3 and bmX[bmN] < CaptureW - 4)
		{
		wobs := bmX[bmN] - bmX[1]
		if (wobs >= CaptureW * 0.15 and wobs <= CaptureW * 0.45)
			{
			wq := (wobs // 4) * 4
			if (!NoiseWCnt.HasKey(wq))
				NoiseWCnt[wq] := 0
			if (NoiseWCnt[wq] < 40)
				NoiseWCnt[wq] := NoiseWCnt[wq] + 1
			if (NoiseWCal >= 40 and wq != NoiseWCal)
				{
				if (!NoiseWCnt.HasKey(NoiseWCal))
					NoiseWCnt[NoiseWCal] := 0
				if (NoiseWCnt[NoiseWCal] > 0)
					NoiseWCnt[NoiseWCal] := NoiseWCnt[NoiseWCal] - 1
				}
			wLead := 0
			if (NoiseWCal >= 40 and NoiseWCnt.HasKey(NoiseWCal))
				wLead := NoiseWCnt[NoiseWCal]
			if (NoiseWCal < 40 or NoiseWCnt[wq] > wLead)
				{
				NoiseWVote := NoiseWCnt[wq]
				NoiseWCal := wq
				}
			}
		}
	wexp := (NoiseWCal >= 40) ? NoiseWCal : (CaptureW * 0.303)
	wtol := Round(CaptureW * 0.016)
	if (wtol < 10)
		wtol := 10
	pairOK := false
	pi := 1
	while (pi <= bmN)
		{
		pj := pi + 1
		while (pj <= bmN)
			{
			if (Abs((bmX[pj] - bmX[pi]) - wexp) <= wtol)
				pairOK := true
			pj++
			}
		pi++
		}
	arwOK := false
	if (!pairOK)
		{
		ay0 := Round(CaptureH * 0.46)
		ay1 := Round(CaptureH * 0.87)
		if (ay1 <= ay0 + 1)
			{
			ay0 := CaptureH // 2
			ay1 := ay0 + 2
			}
		acnt := []
		astep := 2
		ax := 0
		while (ax < CaptureW)
			{
			cc := 0
			ay := ay0
			while (ay < ay1)
				{
				v := NumGet(pCaptureBits + 0, (ay*CaptureW + ax)*4, "UInt")
				if (((((v & 0xFF) + ((v >> 8) & 0xFF) + ((v >> 16) & 0xFF)) // 3)) <= 12)
					cc++
				ay += 4
				}
			acnt[ax] := cc
			ax += astep
			}
		awmin := Round(CaptureW * 0.019)
		awmax := Round(CaptureW * 0.09)
		bestAw := 0
		bestAa := -1
		bestAb := -1
		ra := -1
		ax := 0
		while (ax <= CaptureW)
			{
			isa := (ax < CaptureW and acnt[ax] >= 1)
			if (isa)
				{
				if (ra < 0)
					ra := ax
				}
			else if (ra >= 0)
				{
			rb := ax - astep
				aw := rb - ra + 1
				if (aw >= awmin and aw <= awmax and aw > bestAw)
					{
					bestAw := aw
					bestAa := ra
					bestAb := rb
					}
				ra := -1
				}
		ax += astep
			}
		if (bestAw > 0)
			{
			th := bestAw // 3
			if (th < 1)
				th := 1
			lsum := 0
			rsum := 0
			kk := 0
			while (kk < th)
				{
				lsum += acnt[bestAa + kk]
				rsum += acnt[bestAb - kk]
				kk++
				}
		useW := (NoiseWCal >= 40) ? NoiseWCal : (CaptureW * 0.30)
			ains := Round(useW * 0.125)
			acx := (bestAa + bestAb) // 2
			if (rsum > lsum)
				{
				barRp := acx + ains
			barLp := barRp - Round(useW)
				}
			else
				{
				barLp := acx - ains
			barRp := barLp + Round(useW)
				}
			if (barLp < 0)
			barLp := barLp
			if (barRp > CaptureW - 1)
			barRp := barRp
			if (barRp - barLp >= 40)
				{
				arwL := barLp
				arwR := barRp
				arwOK := true
				}
			}
		}
	wexp := (NoiseWCal >= 40) ? NoiseWCal : (CaptureW * 0.303)
	wtol := Round(CaptureW * 0.016)
	if (wtol < 10)
		wtol := 10
	nrun := 0
	if (!pairOK and !arwOK)
		{
		lum := []
		gex := []
		hist := []
		bi := 0
		while (bi < 64)
			{
			hist[bi] := 0
			bi++
			}
		i := 0
		while (i < ncol)
			{
			x := i * step
			s := 0
			sg := 0
			smx := 0
			c := 0
			y := y0
			while (y < y1)
				{
				v := NumGet(pCaptureBits + 0, (y*CaptureW + x)*4, "UInt")
				pb := (v & 0xFF)
				pg := ((v >> 8) & 0xFF)
				pr := ((v >> 16) & 0xFF)
				s += (pr + pg + pb) // 3
				sg += pg
				smx += (pr > pb) ? pr : pb
				c++
				y += 2
				}
			if (c < 1)
				c := 1
			lv := s // c
			lum[i] := lv
			gex[i] := (sg - smx) // c
			bi := lv // 4
			if (bi > 63)
				bi := 63
			if (bi < 0)
				bi := 0
			hist[bi] := hist[bi] + 1
			i++
			}
		need := Round(ncol * 0.20)
		acc := 0
		bg := 0
		bi := 0
		while (bi < 64)
			{
			acc += hist[bi]
			if (acc >= need)
				{
				bg := bi * 4
				break
				}
			bi++
			}
		need := Round(ncol * 0.98)
		acc := 0
		pk := 255
		bi := 0
		while (bi < 64)
			{
			acc += hist[bi]
			if (acc >= need)
				{
				pk := bi * 4
				break
				}
			bi++
			}
		if (pk - bg < 40)
			return false
		thr := bg + ((pk - bg) * 0.45)
		gapmax := Round(ncol * 0.025)
		if (gapmax < 5)
			gapmax := 5
		minw := Round(ncol * 0.22)
		if (minw < 20)
			minw := 20
		rs := -1
		re := -1
		gap := 0
		nrun := 0
		rA := []
		rB := []
		i := 0
		while (i <= ncol)
			{
			isb := (i < ncol and lum[i] >= thr)
			if (isb)
				{
				if (rs < 0)
					rs := i
				re := i
				gap := 0
				}
			else if (rs >= 0)
				{
				gap++
				if (gap > gapmax or i = ncol)
					{
					gsum := 0
					gn := 0
					gi := rs
					while (gi <= re)
						{
						gsum += gex[gi]
						gn++
						gi++
						}
					if (gn < 1)
						gn := 1
					if (re - rs + 1 >= minw and (gsum // gn) >= 25)
						{
						nrun++
						rA[nrun] := rs
						rB[nrun] := re
						}
					rs := -1
					gap := 0
					}
				}
			i++
			}
		}
	gotBar := (nrun >= 1)
	bs := -99999
	be := -1
	DllCall("QueryPerformanceCounter", "Int64*", tnow)
	fresh := (NoisePrevT > 0 and ((tnow - NoisePrevT) / QpcFreq) < 0.6)
	if (gotBar)
		{
		bestI := 0
		bestSc := -999999
		k := 1
		while (k <= nrun)
			{
			w := rB[k] - rA[k] + 1
			cx := ((rA[k] + rB[k]) * step) // 2
			sc := w
			if (fresh)
				sc := w - (Abs(cx - NoisePrevC) // step)
			if (sc > bestSc)
				{
				bestSc := sc
				bestI := k
				}
			k++
			}
		bs := rA[bestI]
		be := rB[bestI]
		if (NoiseWCal < 40 and rA[bestI] > 0 and rB[bestI] < ncol - 1)
			NoiseWCal := (be - bs + 1) * step
		}
	bdL := 0
	bdOK := false
	bdR := -1
	bdBest := 999999
	bdPair := false
	bdFresh := (NoisePrevT > 0 and NoisePrevC >= 0 and ((tnow - NoisePrevT) / QpcFreq) < 0.8)
	arwC := arwOK ? ((arwL + arwR) // 2) : -99999
	mirL := NoisePrevC - (wexp / 2)
	mirR := NoisePrevC + (wexp / 2)
	mirTol := Round(CaptureW * 0.03)
	if (mirTol < 12)
		mirTol := 12
	bi2 := 1
	while (bi2 <= bmN)
		{
		bj := bi2 + 1
		while (bj <= bmN)
			{
			sep := bmX[bj] - bmX[bi2]
			isMirror := (bdFresh and ((Abs(bmX[bj] - mirL) <= mirTol and bmX[bi2] < mirL - (wexp / 2))
				or (Abs(bmX[bi2] - mirR) <= mirTol and bmX[bj] > mirR + (wexp / 2))))
			if (Abs(sep - wexp) <= wtol and !isMirror)
				{
				cc := (bmX[bi2] + bmX[bj]) // 2
				scr := Abs(sep - wexp) * 2
				if (bdFresh)
					scr += Abs(cc - NoisePrevC)
				else if (arwOK)
					scr += Abs(cc - arwC)
				if (scr < bdBest)
					{
					bdBest := scr
					bdL := bmX[bi2]
					bdOK := true
					bdR := bmX[bj]
					bdPair := true
					}
				}
			bj++
			}
		bi2++
		}
	if (bdPair and arwOK and !bdFresh and Abs(((bdL + bdR) // 2) - arwC) > Round(CaptureW * 0.07))
		{
		bdOK := false
		bdPair := false
		}
	DllCall("QueryPerformanceCounter", "Int64*", altNow)
	if (NoiseZOK)
		NoiseZSeenT := altNow
	altWin := (!NoiseZOK and NoiseZSeenT > 0 and ((altNow - NoiseZSeenT) / QpcFreq) < 4.0)
	if (bdPair or !altWin)
		NoiseAltN := 0
	else if (NoiseWCal >= 40)
		{
		altBest := -1
		altL := 0
		altR := 0
		ai := 1
		while (ai <= bmN)
			{
			aj := ai + 1
			while (aj <= bmN)
				{
				asep := bmX[aj] - bmX[ai]
				arat := (asep * 100) // NoiseWCal
				if ((arat >= 50 and arat <= 92) or (arat >= 108 and arat <= 150))
					{
					if (NoiseAltW > 0)
						asc := Abs(asep - NoiseAltW)
					else if (NoiseFishPrev >= 0)
						asc := Abs(((bmX[ai] + bmX[aj]) // 2) - NoiseFishPrev)
					else
						asc := 0
					if (altBest < 0 or asc < altBest)
						{
						altBest := asc
						altL := bmX[ai]
						altR := bmX[aj]
						}
					}
				aj++
				}
			ai++
			}
		if (altBest < 0)
			{
			NoiseAltN := 0
			NoiseAltW := 0
			}
		else if (NoiseAltW > 0 and Abs((altR - altL) - NoiseAltW) <= 4)
			NoiseAltN := NoiseAltN + 1
		else
			{
			NoiseAltW := altR - altL
			NoiseAltN := 1
			}
		if (NoiseAltN >= 3)
			{
			NoiseWCal := altR - altL
			NoiseWCnt := {}
			NoiseWVote := 0
			NoiseJumpN := 0
			NoiseOscN := 0
			NoiseCoastN := 0
			NoiseAltN := 0
			NoiseAltW := 0
			bdL := altL
			bdR := altR
			bdOK := true
			bdPair := true
			bdFresh := false
			wexp := NoiseWCal
			}
		}
	if (!bdPair and NoiseWCal >= 40 and bmN >= 2)
		{
		rlN := 0
		ri := 1
		while (ri < bmN)
			{
			rj := ri + 1
			while (rj <= bmN)
				{
				rsep := bmX[rj] - bmX[ri]
				if (rsep >= CaptureW * 0.15 and rsep <= CaptureW * 0.45)
					{
					rlN++
					rlL := bmX[ri]
					rlR := bmX[rj]
					}
				rj++
				}
			ri++
			}
		if (rlN = 1 and Abs((rlR - rlL) - NoiseWCal) > wtol and (NoisePrevC < 0 or Abs(((rlL + rlR) // 2) - NoisePrevC) <= CaptureW * 0.3))
			{
			if (NoiseRlW > 0 and Abs((rlR - rlL) - NoiseRlW) <= 3)
				NoiseRlN := NoiseRlN + 1
			else
				{
				NoiseRlW := rlR - rlL
				NoiseRlN := 1
				}
			if (NoiseRlN >= 2)
				{
				NoiseWCal := rlR - rlL
				NoiseWCnt := {}
				NoiseWVote := 0
				NoiseJumpN := 0
				NoiseOscN := 0
				NoiseCoastN := 0
				NoiseRlN := 0
				NoiseRlW := 0
				bdL := rlL
				bdR := rlR
				bdOK := true
				bdPair := true
				bdFresh := false
				wexp := NoiseWCal
				}
			}
		else
			NoiseRlN := 0
		}
	if (!bdOK)
		{
		bi2 := 1
		while (bi2 <= bmN)
			{
			cLx := bmX[bi2]
			cRx := Round(bmX[bi2] + wexp)
			cc := (cLx + cRx) // 2
			scr := bdFresh ? Abs(cc - NoisePrevC) : (arwOK ? Abs(cc - arwC) : 40)
			if (cRx < CaptureW - 3 and !(NoiseFishPrev >= 0 and Abs(cRx - NoiseFishPrev) <= 12) and !NoiseHasMark(bmX, bmN, cRx, wtol))
				scr += CaptureW // 2
			if (NoiseWCal >= 40 and cRx > CaptureW + (CaptureW // 60))
				scr += CaptureW
			if (scr < bdBest)
				{
				bdBest := scr
				bdL := cLx
				bdOK := true
				bdR := cRx
				}
			cRx := bmX[bi2]
			cLx := Round(bmX[bi2] - wexp)
			cc := (cLx + cRx) // 2
			scr := bdFresh ? Abs(cc - NoisePrevC) : (arwOK ? Abs(cc - arwC) : 60)
			if (cLx > 2 and !(NoiseFishPrev >= 0 and Abs(cLx - NoiseFishPrev) <= 12) and !NoiseHasMark(bmX, bmN, cLx, wtol))
				scr += CaptureW // 2
			if (NoiseWCal >= 40 and cLx < -(CaptureW // 60))
				scr += CaptureW
			if (scr < bdBest)
				{
				bdBest := scr
				bdL := cLx
				bdOK := true
				bdR := cRx
				}
			bi2++
			}
		}
	if (!bdOK and arwOK and NoiseWCal >= 40)
		{
		bdL := arwL
		bdOK := true
		bdR := arwR
		}
	if (bdOK and bdFresh and NoiseCoastN = 0)
		{
		ccF := (bdL + bdR) // 2
		if (Abs(ccF - NoisePrevC) > Round(CaptureW * 0.12 * NoiseRate))
			{
			NoiseJumpN := NoiseJumpN + 1
			if (NoiseJumpN < NoiseN8)
				bdOK := false
			else
				NoiseJumpN := 0
			}
		}
	if (bdOK and bdR - bdL >= 40)
		{
		bs := bdL // step
		be := bdR // step
		gotBar := true
		if (bdPair and NoiseWVote < 2)
			{
			if (NoiseWCal < 40)
				NoiseWCal := bdR - bdL
			else if (Abs((bdR - bdL) - NoiseWCal) <= NoiseWCal * 0.10)
				NoiseWCal := (NoiseWCal * 0.90) + ((bdR - bdL) * 0.10)
			}
		}
	if (gotBar and bs >= 0 and bdFresh and NoiseCoastN = 0)
		{
		ccF2 := ((bs + be) * step) // 2
		if (Abs(ccF2 - NoisePrevC) > Round(CaptureW * 0.12 * NoiseRate))
			{
			NoiseJumpN := NoiseJumpN + 1
			if (NoiseJumpN < NoiseN15)
				gotBar := false
			else
				NoiseJumpN := 0
			}
		else
			NoiseJumpN := 0
		}
	if (gotBar and bdFresh and NoisePrevC >= 0)
		{
		ccF3 := ((bs + be) * step) // 2
		dNow := ccF3 - NoisePrevC
		if (NoiseLastD != 0 and (dNow * NoiseLastD) < 0 and Abs(dNow) > Round(CaptureW * 0.02 * NoiseRate) and NoiseOscN < NoiseN6)
			{
			NoiseOscN := NoiseOscN + 1
			oHalf := (be - bs) // 2
			bs := (NoisePrevC // step) - oHalf
			be := (NoisePrevC // step) + oHalf
			}
		else
			{
			NoiseOscN := 0
			NoiseLastD := dNow
			NoiseVelC := ((NoiseVelC * 6) + (dNow * 4)) // 10
			}
		}
	if (gotBar and NoiseWCal >= 40)
		{
		cwid := (be - bs + 1) * step
		if (Abs(cwid - NoiseWCal) > (NoiseWCal // 4))
			gotBar := false
		}
	if (!gotBar)
		{
		if (NoisePrevC >= 0 and NoiseWCal >= 40 and NoiseCoastN < NoiseN6)
			{
			NoiseCoastN := NoiseCoastN + 1
			cstep := NoiseVelC
			cmax := Round(CaptureW * 0.035 * NoiseRate)
			if (cmax < 25)
				cmax := 25
			if (cstep > cmax)
				cstep := cmax
			if (cstep < -cmax)
				cstep := -cmax
			predC := NoisePrevC + cstep
			if (predC < 0)
				predC := 0
			if (predC > CaptureW)
				predC := CaptureW
			bs := Round((predC - (NoiseWCal / 2)) / step)
			be := Round((predC + (NoiseWCal / 2)) / step)
			gotBar := true
			}
		else
			return false
		}
	else
		NoiseCoastN := 0
	NoiseBarL := FishBarLeft + (bs * step)
	NoiseBarW := (be - bs + 1) * step
	NoiseFound := true
	NoisePrevC := ((bs + be) * step) // 2
	NoisePrevT := tnow
	if (Abs(NoisePrevC - NoiseStillX) <= 2)
		NoiseStillC := NoiseStillC + 1
	else
		{
		NoiseStillC := 0
		NoiseStillX := NoisePrevC
		}
	if (NoiseStillC >= NoiseN45)
		{
		NoisePrevT := 0
		NoiseStillC := 0
		}
	fbgr := ToBGR(ColMain(FishColor))
	ftB := (fbgr >> 16) & 0xFF
	ftG := (fbgr >> 8) & 0xFF
	ftR := fbgr & 0xFF
	ftol := FishBarColorTolerance
	if (ftol < 6)
		ftol := 6
	frow := CaptureH // 2
	fneed := (NoiseZOK or NoiseZoneTgt >= 0) ? 3 : 4
	fwmax := Round(CaptureW * 0.028)
	if (fwmax < 8)
		fwmax := 8
	edgeM := Round(CaptureW * 0.016)
	if (edgeM < 10)
		edgeM := 10
	barA := bs * step
	barB := be * step
	nf := 0
	fX := []
	fx2 := 0
	while (fx2 < CaptureW)
		{
		pv := NumGet(pCaptureBits + 0, (frow*CaptureW + fx2)*4, "UInt")
		if ((Abs((pv & 0xFF) - ftB) <= ftol and Abs(((pv >> 8) & 0xFF) - ftG) <= ftol and Abs(((pv >> 16) & 0xFF) - ftR) <= ftol) or (((pv >> 8) & 0xFF) >= 34 and ((pv >> 8) & 0xFF) <= 104 and ((pv >> 16) & 0xFF) <= 52 and (pv & 0xFF) <= 76 and ((pv >> 8) & 0xFF) >= ((pv >> 16) & 0xFF) + 10 and ((pv >> 8) & 0xFF) >= (pv & 0xFF) + 4 and ((((pv >> 16) & 0xFF) + ((pv >> 8) & 0xFF) + (pv & 0xFF)) // 3) >= 14 and ((((pv >> 16) & 0xFF) + ((pv >> 8) & 0xFF) + (pv & 0xFF)) // 3) <= 74))
			{
			fst := fx2
			while (fx2 < CaptureW)
				{
				pv := NumGet(pCaptureBits + 0, (frow*CaptureW + fx2)*4, "UInt")
				if !((Abs((pv & 0xFF) - ftB) <= ftol and Abs(((pv >> 8) & 0xFF) - ftG) <= ftol and Abs(((pv >> 16) & 0xFF) - ftR) <= ftol) or (((pv >> 8) & 0xFF) >= 34 and ((pv >> 8) & 0xFF) <= 104 and ((pv >> 16) & 0xFF) <= 52 and (pv & 0xFF) <= 76 and ((pv >> 8) & 0xFF) >= ((pv >> 16) & 0xFF) + 10 and ((pv >> 8) & 0xFF) >= (pv & 0xFF) + 4 and ((((pv >> 16) & 0xFF) + ((pv >> 8) & 0xFF) + (pv & 0xFF)) // 3) >= 14 and ((((pv >> 16) & 0xFF) + ((pv >> 8) & 0xFF) + (pv & 0xFF)) // 3) <= 74))
					break
				fx2++
				}
			fw := fx2 - fst
			if (fw >= 3 and fw <= fwmax)
				{
				fcx := fst + (fw // 2)
				fhits := 0
				fk := 1
				while (fk <= 5)
					{
					fy := Floor(CaptureH * (fk*2 - 1) / 10)
					if (fy >= CaptureH)
						fy := CaptureH - 1
					pv := NumGet(pCaptureBits + 0, (fy*CaptureW + fcx)*4, "UInt")
					if (NoiseIsCore(pv, ftB, ftG, ftR, ftol))
						fhits++
					fk++
					}
				if (fhits >= fneed and Abs(fcx - barA) > edgeM and Abs(fcx - barB) > edgeM)
					{
					gSum := 0
					gN := 0
					fy := 2
					while (fy < CaptureH - 2)
						{
						v := NumGet(pCaptureBits + 0, (fy*CaptureW + fcx)*4, "UInt")
						gSum += ((v >> 8) & 0xFF)
						gN++
						fy++
						}
					if (gN < 1)
						gN := 1
					ownG := gSum // gN
					maxL := 0
					maxR := 0
					kk := 1
					while (kk <= 4)
						{
						xx := fst - kk
						if (xx < 0)
							xx := 0
						v := NumGet(pCaptureBits + 0, (frow*CaptureW + xx)*4, "UInt")
						gv := (v >> 8) & 0xFF
						if (gv > maxL)
							maxL := gv
						xx := fx2 - 1 + kk
						if (xx > CaptureW - 1)
							xx := CaptureW - 1
						v := NumGet(pCaptureBits + 0, (frow*CaptureW + xx)*4, "UInt")
						gv := (v >> 8) & 0xFF
						if (gv > maxR)
							maxR := gv
						kk++
						}
					if (maxL >= ownG + 80 and maxR >= ownG + 80)
						{
						nf++
						fX[nf] := fcx
						}
					}
				}
			}
		else
			fx2++
		}
	if (NoiseBandT > -99)
		{
		pTop := Max(-17, NoiseBandT - Round(CaptureH * 0.41) + 1)
		pBot := NoiseBandT - 2
		if (pBot - pTop >= 4)
			{
			pr0 := pCaptureBits + (((pTop + pBot) // 2) * CaptureW * 4)
			pr1 := pCaptureBits + ((pTop + 1) * CaptureW * 4)
			pr2 := pCaptureBits + ((pBot - 1) * CaptureW * 4)
			nc := 0
			cX := []
			fk := 1
			while (fk <= nf)
				{
				pv := NumGet(pr0 + 0, fX[fk]*4, "UInt")
				if ((pv & 0xFF) <= 52 and ((pv >> 16) & 0xFF) <= 12 and ((pv >> 8) & 0xFF) >= 40 and ((pv >> 8) & 0xFF) <= 80 and ((pv >> 8) & 0xFF) >= (pv & 0xFF) + 8)
					{
					pv := NumGet(pr1 + 0, fX[fk]*4, "UInt")
					if ((pv & 0xFF) <= 52 and ((pv >> 16) & 0xFF) <= 12 and ((pv >> 8) & 0xFF) >= 40 and ((pv >> 8) & 0xFF) <= 80 and ((pv >> 8) & 0xFF) >= (pv & 0xFF) + 8)
						{
						pv := NumGet(pr2 + 0, fX[fk]*4, "UInt")
						if ((pv & 0xFF) <= 52 and ((pv >> 16) & 0xFF) <= 12 and ((pv >> 8) & 0xFF) >= 40 and ((pv >> 8) & 0xFF) <= 80 and ((pv >> 8) & 0xFF) >= (pv & 0xFF) + 8)
							{
							nc++
							cX[nc] := fX[fk]
							}
						}
					}
				fk++
				}
			if (nc >= 1)
				{
				fX := cX
				nf := nc
				}
			else
				{
				mN := 0
				mX := []
				mx2 := 0
				while (mx2 < CaptureW)
					{
					pv := NumGet(pr0 + 0, mx2*4, "UInt")
					if ((pv & 0xFF) <= 52 and ((pv >> 16) & 0xFF) <= 12 and ((pv >> 8) & 0xFF) >= 40 and ((pv >> 8) & 0xFF) <= 80 and ((pv >> 8) & 0xFF) >= (pv & 0xFF) + 8)
						{
						mst := mx2
						while (mx2 < CaptureW)
							{
							pv := NumGet(pr0 + 0, mx2*4, "UInt")
							if !((pv & 0xFF) <= 52 and ((pv >> 16) & 0xFF) <= 12 and ((pv >> 8) & 0xFF) >= 40 and ((pv >> 8) & 0xFF) <= 80 and ((pv >> 8) & 0xFF) >= (pv & 0xFF) + 8)
								break
							mx2++
							}
						mw := mx2 - mst
						if (mw >= 3 and mw <= Max(8, Round(CaptureW * 0.014)))
							{
							mcx := mst + (mw // 2)
							pv := NumGet(pr1 + 0, mcx*4, "UInt")
							if ((pv & 0xFF) <= 52 and ((pv >> 16) & 0xFF) <= 12 and ((pv >> 8) & 0xFF) >= 40 and ((pv >> 8) & 0xFF) <= 80 and ((pv >> 8) & 0xFF) >= (pv & 0xFF) + 8)
								{
								pv := NumGet(pr2 + 0, mcx*4, "UInt")
								if ((pv & 0xFF) <= 52 and ((pv >> 16) & 0xFF) <= 12 and ((pv >> 8) & 0xFF) >= 40 and ((pv >> 8) & 0xFF) <= 80 and ((pv >> 8) & 0xFF) >= (pv & 0xFF) + 8)
									{
									ownG := (NumGet(pr0 + 0, mcx*4, "UInt") >> 8) & 0xFF
									maxL := 0
									maxR := 0
									kk := 1
									while (kk <= 4)
										{
										xx := Max(0, mst - kk)
										gv := (NumGet(pr0 + 0, xx*4, "UInt") >> 8) & 0xFF
										if (gv > maxL)
											maxL := gv
										xx := Min(CaptureW - 1, mx2 - 1 + kk)
										gv := (NumGet(pr0 + 0, xx*4, "UInt") >> 8) & 0xFF
										if (gv > maxR)
											maxR := gv
										kk++
										}
									if (maxL >= ownG + 80 and maxR >= ownG + 80)
										{
										mN++
										mX[mN] := mcx
										}
									}
								}
							}
						}
					else
						mx2++
					}
				if (mN >= 1)
					{
					fX := mX
					nf := mN
					}
				}
			}
		}
	if (nf < 1)
		{
		if (NoiseFishT > 0 and NoiseFishPrev >= 0 and ((tnow - NoiseFishT) / QpcFreq) < 1.2)
			NoiseFishX := FishBarLeft + NoiseFishPrev
		return true
		}
	fpick := fX[1]
	if (NoiseFishT > 0 and NoiseFishPrev >= 0 and ((tnow - NoiseFishT) / QpcFreq) < 0.35)
		{
		fjmax := Round(CaptureW * 0.10)
		if (fjmax < 100)
			fjmax := 100
		fnear := false
		fk2 := 1
		while (fk2 <= nf)
			{
			if (Abs(fX[fk2] - NoiseFishPrev) <= fjmax)
				fnear := true
			fk2++
			}
		if (!fnear)
			{
			NoiseFishX := FishBarLeft + NoiseFishPrev
			return true
			}
		}
	if (NoiseFishT > 0 and ((tnow - NoiseFishT) / QpcFreq) < 0.6)
		{
		fbestd := 999999
		k := 1
		while (k <= nf)
			{
			fd := Abs(fX[k] - NoiseFishPrev)
			if (fd < fbestd)
				{
				fbestd := fd
				fpick := fX[k]
				}
			k++
			}
		}
	NoiseFishX := FishBarLeft + fpick
	NoiseFishFresh := true
	NoiseFishPrev := fpick
	NoiseFishT := tnow
	return true
}

;====================================================================================================;

BellonaScan() {
	global pCaptureBits, CaptureW, CaptureH
	global BelA, BelB, BelF, BelOK, BelSeen, BelSplit
	BelSeen := false
	BelA := [0, 0]
	BelB := [0, 0]
	BelF := [-1, -1]
	BelOK := [false, false]
	step := 4
	ncol := CaptureW // step
	col := []
	i := 0
	while (i < ncol)
		{
		x := i * step
		s := 0
		c := 0
		y := 5
		while (y < CaptureH - 5)
			{
			v := NumGet(pCaptureBits + 0, (y*CaptureW + x)*4, "UInt")
			s += ((v & 0xFF) + ((v >> 8) & 0xFF) + ((v >> 16) & 0xFF)) // 3
			c++
			y += 4
			}
		col[i] := (c > 0) ? (s // c) : 0
		i++
		}
	pref := []
	pref[0] := 0
	i := 0
	while (i < ncol)
		{
		pref[i+1] := pref[i] + col[i]
		i++
		}
	halfc := ncol // 2
	gapmax := Round(ncol * 0.035)
	if (gapmax < 4)
		gapmax := 4
		minw := Round(halfc * 0.15)
		maxw := Round(halfc * 0.85)
	sd := 1
	while (sd <= 2)
		{
		; the split between the two bars' halves follows them (halfway between where they are, kept
		;   within the middle 40 %): at a fixed middle, a bar crossing it was cut and lost
		split := (BelSplit >= ncol * 0.3 and BelSplit <= ncol * 0.7) ? Round(BelSplit) : halfc
		lo := (sd = 1) ? 0 : split
		hi := (sd = 1) ? split : ncol
		hist := []
		bi := 0
		while (bi < 64)
			{
			hist[bi] := 0
			bi++
			}
		k := 0
		i := lo
		while (i < hi)
			{
			bi := col[i] // 4
			if (bi > 63)
				bi := 63
			if (bi < 0)
				bi := 0
			hist[bi] := hist[bi] + 1
			k++
			i++
			}
		need := Round(k * 0.20)
		acc := 0
		bg := 0
		bi := 0
		while (bi < 64)
			{
			acc += hist[bi]
			if (acc >= need)
				{
				bg := bi * 4
				break
				}
			bi++
			}
		need := Round(k * 0.98)
		acc := 0
		pk := 255
		bi := 0
		while (bi < 64)
			{
			acc += hist[bi]
			if (acc >= need)
				{
				pk := bi * 4
				break
				}
			bi++
			}
		thr := bg + ((pk - bg) * 0.40)
		if (thr < bg + 25)
			thr := bg + 25

		bestLen := 0
		bestS := -1
		bestE := -1
		rs := -1
		re := -1
		gap := 0
		i := lo
		while (i < hi)
			{
			if (col[i] >= thr)
				{
				if (rs < 0)
					rs := i
				re := i
				gap := 0
				}
			else if (rs >= 0)
				{
				gap++
				if (gap > gapmax)
					{
					if (re - rs > bestLen)
						bestLen := re - rs, bestS := rs, bestE := re
					rs := -1
					gap := 0
					}
				}
			i++
			}
		if (rs >= 0 and re - rs > bestLen)
			bestLen := re - rs, bestS := rs, bestE := re

		barw := bestLen + 1
		bestIn := (bestS >= 0) ? ((pref[bestE+1] - pref[bestS]) / barw) : 0
		bestSc := bestIn - bg
		if (bestS >= 0 and barw >= minw and barw <= maxw and bestSc >= 28)
			BelSeen := true
		if (bestS >= 0 and barw >= minw and barw <= maxw and bestSc >= 120)
			{
			BelA[sd] := bestS * step
			BelB[sd] := bestE * step
			BelOK[sd] := true
			fhi := bestIn * 0.62
			flo := (pk - bg) * 0.15
			if (flo < 20)
				flo := 20
			flo := bg + flo
			wcap := Round(halfc * 0.10)
			if (wcap < 2)
				wcap := 2
			s0 := bestS - 3
			if (s0 < lo)
				s0 := lo
			s1 := bestE + 3
			if (s1 > hi - 1)
				s1 := hi - 1
			fbest := 99999
			fs := -1
			fe := -1
			cs := -1
			i := s0
			while (i <= s1 + 1)
				{
				isf := (i <= s1 and col[i] >= flo and col[i] < fhi)
				if (isf)
					{
					if (cs < 0)
						cs := i
					}
				else if (cs >= 0)
					{
					ce := i - 1
					; the bar's own border is a dark narrow stripe too: one touching an edge
					;   (within 2 columns, 8 px) is the border, not the fish (it was chased)
					if (ce - cs <= wcap and cs > bestS + 2 and ce < bestE - 2)
						{
						cm := (pref[ce+1] - pref[cs]) / (ce - cs + 1)
						if (cm < fbest)
							fbest := cm, fs := cs, fe := ce
						}
					cs := -1
					}
				i++
				}
			if (fs >= 0)
				BelF[sd] := ((fs + fe) * step) // 2
			}
		sd++
		}
	if (BelOK[1] and BelOK[2])
		BelSplit := Max(ncol * 0.3, Min(ncol * 0.7, ((BelA[1] + BelB[1]) / 2 + (BelA[2] + BelB[2]) / 2) / 2 / step))
	return (BelOK[1] or BelOK[2]) ? 2 : (BelSeen ? 1 : 0)
}

; Each Waraxe bar is steered the way a normal rod's bar is (Precision, BarPrecisionControl), with
;   its own state: left click drives bar 1, right click bar 2; held = right, let go = left.
;   Near the centre and slow it pulses at the hover rate with a gentle correction; with the fish
;   in the bar it brakes by the stopping distance; outside the bar it uses Kp / Kd; a fish at the
;   end of its track gets a full push. Positions are inside the capture area, each bar in its half.
BellonaDrive(sd) {
	global BelA, BelB, BelF, BelOK, BelDown, QpcFreq, CaptureW, BelSplit, BfTuneActive, BfTrkN, BfTrkIn
	global Kp, Kd, StoppingDistanceMultiplier, VelocitySmoothing, ResolutionScaling
	static pT := [0, 0], pB := [0, 0], pF := [0, 0], vB := [0, 0], vF := [0, 0], bias := [0, 0], acc := [0, 0]
	static avgW := [0, 0], cand := [-1, -1]
	if (!BelOK[sd] or BelF[sd] < 0)
		return
	bar := (BelA[sd] + BelB[sd]) / 2, w := BelB[sd] - BelA[sd], fish := BelF[sd]
	DllCall("QueryPerformanceCounter", "Int64*", tn)
	dt := pT[sd] ? (tn - pT[sd]) / QpcFreq : 0
	if (dt = 0 or dt > 0.5)
		{
		; a new fight (or a long gap): start from rest
		vB[sd] := 0, vF[sd] := 0, bias[sd] := 0, acc[sd] := 0, avgW[sd] := w, cand[sd] := -1
		pT[sd] := tn, pB[sd] := bar, pF[sd] := fish
		dt := 0
		}
	; Reading slips seen in recordings: (1) the bar touching the middle of the screen, where the two
	;   halves are split, reads up to 100 px wider - the edge away from the split is right, so the
	;   centre is taken from it; (2) the fish reads ~250 px off for a single frame - a jump of over
	;   120 px is only believed when the next reading agrees with it.
	if (avgW[sd] > 0 and Abs(w - avgW[sd]) > avgW[sd] * 0.1)
		{
		mid := (BelSplit > 0) ? BelSplit * 4 : CaptureW / 2
		bar := (Abs(BelA[sd] - mid) > Abs(BelB[sd] - mid)) ? BelA[sd] + avgW[sd] / 2 : BelB[sd] - avgW[sd] / 2
		w := avgW[sd]
		}
	else
		avgW[sd] := avgW[sd] ? avgW[sd] * 0.9 + w * 0.1 : w
	if (dt > 0 and Abs(fish - pF[sd]) > 120)
		{
		if (cand[sd] >= 0 and Abs(fish - cand[sd]) <= 40)
			cand[sd] := -1
		else
			{
			cand[sd] := fish
			fish := pF[sd]
			}
		}
	else
		cand[sd] := -1
	; speeds (not right after the reset above, where dt was set to 0)
	if (dt > 0.0005)
		{
		a := (VelocitySmoothing >= 0.6 and VelocitySmoothing <= 1) ? VelocitySmoothing : 0.6
		rf := (Abs(fish - pF[sd]) > 100) ? 0 : (fish - pF[sd]) / dt
		if (Abs(fish - pF[sd]) > 100)
			vF[sd] := 0
		vB[sd] := a * (bar - pB[sd]) / dt + (1 - a) * vB[sd]
		vF[sd] := a * rf + (1 - a) * vF[sd]
		pT[sd] := tn, pB[sd] := bar, pF[sd] := fish
		}
	pe := bar - fish, rv := vB[sd] - vF[sd]
	; self-tune score: how much of the fight each fish sits inside its bar
	if (BfTuneActive)
		{
		BfTrkN++
		if (Abs(pe) <= w / 2)
			BfTrkIn++
		}
	half := (BelSplit > 0) ? BelSplit * 4 : CaptureW / 2, lo := (sd = 1) ? 0 : half, hi := (sd = 1) ? half : CaptureW
	rs := (ResolutionScaling > 0) ? ResolutionScaling : 1
	; the fish only has to stay inside these wide bars: anywhere in the middle half of the bar, and
	;   not moving fast, the bar is held still by pulsing (before: 36 px and 120 px/s, so it swung)
	zoneE := Max(36 / rs, w * 0.25), zoneV := 300 / rs
	stop := Abs(rv) * StoppingDistanceMultiplier
	if (fish < lo + w / 2)
		want := false
	else if (fish > hi - w / 2)
		want := true
	else if (Abs(pe) <= zoneE and Abs(rv) <= zoneV)
		{
		ckp := Min(0.0122 * rs, 2.0 / Max(w, 1)), ckd := 0.00488 * rs
		if (dt > 0 and dt < 0.1)
			bias[sd] := Max(-0.2, Min(0.2, bias[sd] - 0.25 * ckp * pe * dt))
		duty := Max(0, Min(1, 0.463 + bias[sd] - ckp * pe - ckd * rv))
		acc[sd] := acc[sd] + duty
		if (acc[sd] >= 1)
			acc[sd] := acc[sd] - 1, want := true
		else
			want := false
		}
	else if (fish >= bar - w / 2 and fish <= bar + w / 2)
		{
		acc[sd] := 0
		if (pe < -stop)
			want := true
		else if (pe > stop)
			want := false
		else
			{
			look := (Kp > 0) ? Kd / Kp : 0.12
			look := Max(0.02, Min(1.5, look))
			want := ((pe + rv * look) <= 0)
			}
		}
	else
		want := ((Kp * pe + Kd * rv) <= 0)

	if (want and !BelDown[sd])
		{
		if (sd = 1)
			send {lbutton down}
		else
			send {rbutton down}
		BelDown[sd] := true
		}
	else if (!want and BelDown[sd])
		{
		if (sd = 1)
			send {lbutton up}
		else
			send {rbutton up}
		BelDown[sd] := false
		}
}

BellonaRelease() {
	global BelDown
	send {lbutton up}
	send {rbutton up}
	BelDown := [false, false]
}

LineScan() {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft
	global LineList, LineFishX, LineNoteX, LineFound, LineScanned
	global LineBarL, LineBarW, LineBarAge, LineFishSeen, SpecialRod, DarkHoldN, DarkFlashing, DarkAcc
	if (LineScanned)
		return LineFound
	LineScanned := true
	if (SpecialRod = "Darkheart")
		{
		if (FrameIsDark())
			{
			DarkHoldN := DarkHoldN + 1
			if (DarkHoldN <= 45 and LineBarW >= 1)
				{
				if (!DarkFlashing)
					DarkAcc := 0
				DarkFlashing := true
				return LineFound
				}
			}
		else
			{
			DarkHoldN := 0
			DarkFlashing := false
			}
		}
	LineFound := false
	LineFishSeen := false
	LineFishX := -1
	LineNoteX := -1
	LineList := []

	VarSetCapacity(HitBuf, CaptureW * 4, 0)
	pHits := &HitBuf

	pFn := LineHitsFn()
	if (pFn)
		rows := DllCall(pFn, "Ptr", pCaptureBits, "Int", CaptureW, "Int", CaptureH, "Ptr", pHits, "Int")
	else
		rows := LineHitsAhk(pCaptureBits, CaptureW, CaptureH, pHits)

	need := Round(rows * 0.5)
	if (need < 2)
		need := 2

	s := -1
	p := -1
	x := 1
	q := pHits + 4
	while (x < CaptureW)
		{
		if (NumGet(q + 0, 0, "UInt") >= need)
			{
			if (s < 0)
				s := x, p := x
			else if (x - p <= 3)
				p := x
			else
				{
				LineList.Push((s + p) // 2)
				s := x
				p := x
				}
			}
		x++, q += 4
		}
	if (s >= 0)
		{
		LineList.Push((s + p) // 2)
		}

	bestGap := 999
	fi := -1
	i := 1
	while (i < LineList.Length())
		{
		gap := LineList[i+1] - LineList[i]
		if (gap >= 4 and gap <= 20 and gap < bestGap)
			bestGap := gap, fi := i
		i++
		}
	pinCol := false
	if (SpecialRod = "Pinions Aria" and PinMarkerX(fcx))
		{
		pinCol := true
		ci := 1
		while (ci < LineList.Length())
			{
			cg := LineList[ci+1] - LineList[ci]
			if (cg >= 3 and cg <= 20 and Abs(((LineList[ci] + LineList[ci+1]) / 2) - fcx) <= 8)
				{
				fcx := (LineList[ci] + LineList[ci+1]) / 2
				break
				}
			ci++
			}
		}
	else if (fi < 0)
		{
		LineBarAge := LineBarAge + 1
		return false
		}
	else
		fcx := (LineList[fi] + LineList[fi+1]) / 2
	LineFishX := FishBarLeft + fcx
	LineFishSeen := true

	others := []
	i := 1
	while (i <= LineList.Length())
		{
		if (pinCol ? (Abs(LineList[i] - fcx) > 8 and LineList[i] >= 3 and LineList[i] <= CaptureW - 4) : (i != fi and i != fi + 1))
			others.Push(LineList[i])
		i++
		}

	if (others.Length() >= 2)
		{
		expW := (LineBarW >= 40) ? LineBarW : 0
		lo := -1
		hi := -1
		if (pinCol)
			{
			oLft := others[1]
			oRgt := others[others.Length()]
			if (oRgt - oLft >= 40 and oRgt - oLft <= CaptureW * 0.75)
				{
				lo := oLft
				hi := oRgt
				if (expW > 0 and Abs((oRgt - oLft + 1) - expW) > expW * 0.25)
					{
					pi := 1
					while (pi < others.Length())
						{
						pj := pi + 1
						while (pj <= others.Length())
							{
							if (Abs((others[pj] - others[pi] + 1) - expW) <= 6)
								{
								lo := others[pi]
								hi := others[pj]
								pi := others.Length()
								break
								}
							pj++
							}
						pi++
						}
					}
				}
			}
		vgSkip := false
		if (SpecialRod = "Verdant Oath")
			{
			vgSkip := true
			vgo1 := Round(CaptureW * 0.005)
			vgo2 := Round(CaptureW * 0.018)
			vgR := []
			vgL := []
			vgi := 1
			while (vgi <= LineList.Length())
				{
				vgR[vgi] := LineGreenAt(LineList[vgi] + vgo1, LineList[vgi] + vgo2)
				vgL[vgi] := LineGreenAt(LineList[vgi] - vgo1, LineList[vgi] - vgo2)
				vgi++
				}
			vgi := 1
			while (vgi < LineList.Length())
				{
				if (vgR[vgi] and vgi != fi and vgi != fi + 1)
					{
					vgj := vgi + 1
					while (vgj <= LineList.Length())
						{
						if (vgL[vgj] and vgj != fi and vgj != fi + 1 and LineList[vgj] - LineList[vgi] >= 40 and (lo < 0 or LineList[vgj] - LineList[vgi] > hi - lo))
							{
							lo := LineList[vgi]
							hi := LineList[vgj]
							}
						vgj++
						}
					}
				vgi++
				}
			if (lo < 0 and expW > 0)
				{
				vgi := 1
				while (vgi <= LineList.Length())
					{
					vge := LineList[vgi]
					if (vgi != fi and vgi != fi + 1 and vgR[vgi] and LineBrownAt(vge - vgo1))
						{
						lo := vge
						hi := vge + expW - 1
						if (hi > CaptureW - 1)
							hi := CaptureW - 1
						break
						}
					if (vgi != fi and vgi != fi + 1 and vgL[vgi] and LineBrownAt(vge + vgo1))
						{
						hi := vge
						lo := vge - expW + 1
						if (lo < 0)
							lo := 0
						break
						}
					vgi++
					}
				}
			}
		bestScore := 999999
		oi := vgSkip ? others.Length() : 1
		while (lo < 0 and oi < others.Length())
			{
			oj := oi + 1
			while (oj <= others.Length())
				{
				sep := others[oj] - others[oi]
				if (sep >= 40)
					{
					score := (expW > 0) ? Abs(sep - expW) : Abs(sep - 200)
					if (score < bestScore)
						{
						bestScore := score
						lo := others[oi]
						hi := others[oj]
						}
					}
				oj++
				}
			oi++
			}
		if (lo >= 0)
			{
			LineBarL := FishBarLeft + lo
			LineBarW := hi - lo + 1
			LineBarAge := 0
			}
		else
			LineBarAge := LineBarAge + 1
		}
	else if (others.Length() = 1)
		{
		e := others[1]
		lsSide := ""
		ext := (LineBarW >= 40) ? LineBarW : 200
		if (LineBarW >= 40)
			{
			lsHL := e - LineBarW + 1
			lsHR := e + LineBarW - 1
			lsOkL := (lsHL >= -12)
			lsOkR := (lsHR <= CaptureW + 11)
			if (lsOkL and lsOkR)
				{
				if (LineBarAge <= 3)
					{
					lsPrevL := LineBarL - FishBarLeft
					lsSide := (Abs(lsHL - lsPrevL) <= Abs(e - lsPrevL)) ? "L" : "R"
					}
				else if (Abs(lsHL - fcx) <= 14 or lsHL <= 2)
					lsSide := "L"
				else if (Abs(lsHR - fcx) <= 14 or lsHR >= CaptureW - 3)
					lsSide := "R"
				}
			else if (lsOkL)
				lsSide := "L"
			else if (lsOkR)
				lsSide := "R"
			}
		if (lsSide = "")
			{
			spL := ColSpread(e - 120, e - 6, fcx)
			spR := ColSpread(e + 6, e + 120, fcx)
			if (spL > spR and spL > 0)
				lsSide := "L"
			else if (spR > 0)
				lsSide := "R"
			}
		if (lsSide = "L")
			{
			bl := e - ext + 1
			if (bl < 0)
				bl := 0
			LineBarL := FishBarLeft + bl
			LineBarW := e - bl + 1
			LineBarAge := 0
			}
		else if (lsSide = "R")
			{
			br := e + ext - 1
			if (br > CaptureW - 1)
				br := CaptureW - 1
			LineBarL := FishBarLeft + e
			LineBarW := br - e + 1
			LineBarAge := 0
			}
		else
			LineBarAge := LineBarAge + 1
		}
	else
		LineBarAge := LineBarAge + 1

	if (LineBarW < 1 or LineBarAge > 12)
		return false

	LineFound := true
	return true
}

LineColAvg(x, ByRef cr, ByRef cg, ByRef cb) {
	global pCaptureBits, CaptureW, CaptureH
	cr := 0
	cg := 0
	cb := 0
	if (x < 0 or x >= CaptureW)
		return false
	n := 0
	y := 0
	while (y < CaptureH)
		{
		px := NumGet(pCaptureBits + (y * CaptureW + x) * 4, 0, "UInt")
		cb += px & 0xFF
		cg += (px >> 8) & 0xFF
		cr += (px >> 16) & 0xFF
		n++
		y += 12
		}
	if (!n)
		return false
	cr /= n
	cg /= n
	cb /= n
	return true
}

LineGreenAt(x1, x2) {
	if (LineColAvg(x1, cr, cg, cb) and cg - ((cr > cb) ? cr : cb) > 30)
		return true
	if (LineColAvg(x2, cr, cg, cb) and cg - ((cr > cb) ? cr : cb) > 30)
		return true
	return false
}

LineBrownAt(x) {
	return (LineColAvg(x, cr, cg, cb) and cr > cg + 10 and cr > cb + 20)
}

VerdantBarScan() {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft, VgBarL, VgBarW, VgPrm, VgPrmReady
	if (!pCaptureBits or CaptureW < 40 or CaptureH < 6)
		return false
	if (!VgPrmReady)
		{
		PcSetPrm(VgPrm, "0x3B8113", 0, 1, 0)
		VgPrmReady := true
		}
	vgLs := []
	vgRs := []
	for vgI, vgY in [Floor(CaptureH * 0.30), Floor(CaptureH * 0.50), Floor(CaptureH * 0.70)]
		{
		vgP := pCaptureBits + vgY * CaptureW * 4
		vgA := PcFind(vgP, CaptureW, 4, VgPrm)
		if (vgA < 0)
			continue
		vgB := PcFind(vgP + (CaptureW - 1) * 4, CaptureW, -4, VgPrm)
		if (vgB < 0)
			continue
		vgB := CaptureW - 1 - vgB
		if (vgB - vgA + 1 >= CaptureW * 0.04 and vgB - vgA + 1 <= CaptureW * 0.85)
			{
			vgLs.Push(vgA)
			vgRs.Push(vgB)
			}
		}
	if (vgLs.Length() < 2)
		return false
	vgA := (vgLs.Length() = 3) ? MedianOf(vgLs) : ((vgLs[1] > vgLs[2]) ? vgLs[1] : vgLs[2])
	vgB := (vgRs.Length() = 3) ? MedianOf(vgRs) : ((vgRs[1] < vgRs[2]) ? vgRs[1] : vgRs[2])
	if (vgB - vgA + 1 < CaptureW * 0.04)
		return false
	vgO := Round(CaptureW * 0.005) + 1
	if (!LineBrownAt(vgA - vgO) and !LineBrownAt(vgB + vgO))
		return false
	VgBarL := FishBarLeft + vgA
	VgBarW := vgB - vgA + 1
	return true
}

VerdantFishX() {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft, FishColor, FishBarColorTolerance, LastFishX
	global VgPrmF, VgPrmFI
	if (!pCaptureBits or CaptureW < 40 or CaptureH < 6)
		return -1
	vfL := ColorListParse(FishColor)
	if (vfL.n < 1)
		return -1
	vfMaxW := Round(CaptureW * 0.04)
	for vfI, vfY in [Floor(CaptureH * 0.50), Floor(CaptureH * 0.30), Floor(CaptureH * 0.70)]
		{
		vfP := pCaptureBits + vfY * CaptureW * 4
		vfBest := -1
		vfBestD := 999999
		Loop, % vfL.n
			{
			vfK := A_Index
			vfHex := Format("0x{:02X}{:02X}{:02X}", vfL.r[vfK], vfL.g[vfK], vfL.b[vfK])
			PcSetPrm(VgPrmF, vfHex, FishBarColorTolerance, 0, 0)
			PcSetPrm(VgPrmFI, vfHex, FishBarColorTolerance, 0, 1)
			vfN := 0
			vfX := 0
			while (vfX < CaptureW and vfN < 24)
				{
				vfS := PcFind(vfP + vfX * 4, CaptureW - vfX, 4, VgPrmF)
				if (vfS < 0)
					break
				vfS += vfX
				vfE := PcFind(vfP + (vfS + 1) * 4, CaptureW - vfS - 1, 4, VgPrmFI)
				vfE := (vfE < 0) ? CaptureW - 1 : vfS + vfE
				vfN++
				if (vfE - vfS + 1 >= 3 and vfE - vfS + 1 <= vfMaxW)
					{
					vfC := (vfS + vfE) / 2
					vfD := (LastFishX >= 0) ? Abs(FishBarLeft + vfC - LastFishX) : 0
					if (vfD < vfBestD)
						{
						vfBestD := vfD
						vfBest := vfC
						}
					}
				vfX := vfE + 1
				}
			}
		if (vfBest >= 0)
			{
			LastFishX := FishBarLeft + vfBest
			return LastFishX
			}
		}
	return -1
}

PinMarkerX(ByRef cx) {
	global pCaptureBits, CaptureW, CaptureH, CapExtra, WindowHeight
	global PnPrmM, PnPrmMI, PnPrmC, PnPrmCI, PnPrmReady
	cx := -1
	if (!pCaptureBits or CaptureW < 40)
		return false
	if (!PnPrmReady)
		{
		PcSetPrm(PnPrmM, "0xC580FC", 36, 0, 0)
		PcSetPrm(PnPrmMI, "0xC580FC", 36, 0, 1)
		PcSetPrm(PnPrmC, "0x5AF7F9", 45, 0, 0)
		PcSetPrm(PnPrmCI, "0x5AF7F9", 45, 0, 1)
		PnPrmReady := true
		}
	PinRowsM := [Round(WindowHeight * 0.030), Round(WindowHeight * 0.034), Round(WindowHeight * 0.026), Round(WindowHeight * 0.038), Round(WindowHeight * 0.042)]
	PinRowsC := [0 - Round(WindowHeight * 0.009), 0 - Round(WindowHeight * 0.006), 0 - Round(WindowHeight * 0.012)]
	for i, rr in [PinRowsM[1], PinRowsM[2], PinRowsM[3], PinRowsM[4], PinRowsM[5], PinRowsC[1], PinRowsC[2], PinRowsC[3]]
		{
		if (rr >= CaptureH + 20 + CapExtra or rr < -17)
			continue
		p := pCaptureBits + (rr * CaptureW * 4)
		if (i <= 5)
			{
			i0 := PcFind(p, CaptureW, 4, PnPrmM)
			if (i0 < 0)
				continue
			i1 := PcFind(p + (i0 + 1) * 4, CaptureW - i0 - 1, 4, PnPrmMI)
			}
		else
			{
			i0 := PcFind(p, CaptureW, 4, PnPrmC)
			if (i0 < 0)
				continue
			i1 := PcFind(p + (i0 + 1) * 4, CaptureW - i0 - 1, 4, PnPrmCI)
			}
		w := (i1 < 0) ? (CaptureW - i0) : (i1 + 1)
		if (w < 2 or w > 30)
			continue
		cx := i0 + (w / 2)
		return true
		}
	return false
}

LineHitsAhk(pBits, w, h, pHits) {
	rowBytes := w * 4
	rows := 0
	y := 0
	while (y < h)
		{
		p := pBits + (y * rowBytes)
		pe := p + rowBytes
		px := NumGet(p + 0, 0, "UInt")
		prev := (px & 0xFF) + ((px >> 8) & 0xFF) + ((px >> 16) & 0xFF)
		p += 4, q := pHits + 4
		while (p < pe)
			px := NumGet(p + 0, 0, "UInt"), cur := (px & 0xFF) + ((px >> 8) & 0xFF) + ((px >> 16) & 0xFF), (cur - prev > 54 or prev - cur > 54) ? NumPut(NumGet(q + 0, 0, "UInt") + 1, q + 0, 0, "UInt") : 0, prev := cur, p += 4, q += 4
		rows++
		y += 3
		}
	return rows
}

LineHitsFn() {
	static pFn := "", Hex := "53565755415431C04531D24189D349C1E3024539C20F8D5B000000498BF2490FAFF34801CE0FB61E0FB67E0101FB0FB67E0201FBBF0100000039D77D310FB62CBE440FB664BE014401E5440FB664BE024401E54189EC4129DC790341F7DC4183FC367E0441FF04B989EBFFC7EBCBFFC04183C203EB9C415C5D5F5E5BC3"
	if (pFn != "")
		return pFn
	pFn := 0
	if (A_PtrSize != 8)
		return 0
	n := StrLen(Hex) // 2
	p := DllCall("VirtualAlloc", "Ptr", 0, "Ptr", n, "UInt", 0x3000, "UInt", 0x04, "Ptr")
	if (!p)
		return 0
	Loop, %n%
		NumPut("0x" . SubStr(Hex, 2 * A_Index - 1, 2), p + 0, A_Index - 1, "UChar")
	if (!DllCall("VirtualProtect", "Ptr", p, "Ptr", n, "UInt", 0x20, "UIntP", oldProt))
		{
		DllCall("VirtualFree", "Ptr", p, "Ptr", 0, "UInt", 0x8000)
		return 0
		}
	tw := 157, th := 23
	VarSetCapacity(tBits, tw * th * 4, 0)
	seed := 12345
	Loop, % tw * th
		{
		seed := Mod(seed * 1103515245 + 12345, 2147483648)
		v := (seed >> 8) & 0xFFFFFFFF
		if (Mod(A_Index, 7) < 3)
			v := v & 0x3F3F3F3F
		NumPut(v, tBits, (A_Index - 1) * 4, "UInt")
		}
	VarSetCapacity(hA, tw * 4, 0)
	VarSetCapacity(hB, tw * 4, 0)
	rA := LineHitsAhk(&tBits, tw, th, &hA)
	rB := DllCall(p, "Ptr", &tBits, "Int", tw, "Int", th, "Ptr", &hB, "Int")
	same := (rA = rB)
	anyHit := false
	Loop, %tw%
		{
		a := NumGet(hA, (A_Index - 1) * 4, "UInt")
		if (a != NumGet(hB, (A_Index - 1) * 4, "UInt"))
			same := false
		if (a)
			anyHit := true
		}
	if (!same or !anyHit)
		{
		DllCall("VirtualFree", "Ptr", p, "Ptr", 0, "UInt", 0x8000)
		return 0
		}
	pFn := p
	return pFn
}

PinionScan() {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft, BarScanRow
	global FishColor, FishBarColorTolerance, NoteColor, NoteColorTolerance
	global PinFishX, PinNoteX, PinFound
	PinFishX := -1
	PinNoteX := -1
	PinFound := false
	row := BarScanRow
	if (row < 0 or row >= CaptureH)
		row := CaptureH // 2
	rowOff := row * CaptureW * 4

	fBgr := ToBGR(ColMain(FishColor))
	fB := (fBgr >> 16) & 0xFF
	fG := (fBgr >> 8) & 0xFF
	fR := fBgr & 0xFF
	ftol := FishBarColorTolerance
	if (ftol < 4)
		ftol := 4

	nBgr := ToBGR(NoteColor)
	nB := (nBgr >> 16) & 0xFF
	nG := (nBgr >> 8) & 0xFF
	nR := nBgr & 0xFF
	ntol := NoteColorTolerance
	if (ntol < 4)
		ntol := 4

	bestW := 0
	fRunS := -1
	fRunE := -1
	nRunS := -1
	nRunE := -1
	x := 0
	while (x <= CaptureW)
		{
		isF := false
		isN := false
		if (x < CaptureW)
			{
			px := NumGet(pCaptureBits + 0, rowOff + (x*4), "UInt")
			b := px & 0xFF
			g := (px >> 8) & 0xFF
			r := (px >> 16) & 0xFF
			isF := (Abs(b - fB) <= ftol and Abs(g - fG) <= ftol and Abs(r - fR) <= ftol)
			isN := (Abs(b - nB) <= ntol and Abs(g - nG) <= ntol and Abs(r - nR) <= ntol)
			}
		if (isF)
			{
			if (fRunS < 0)
				fRunS := x
			fRunE := x
			}
		else if (fRunS >= 0)
			{
			w := fRunE - fRunS + 1
			if (w >= 3 and w <= 25 and w > bestW)
				{
				bestW := w
				PinFishX := FishBarLeft + ((fRunS + fRunE) / 2)
				}
			fRunS := -1
			}
		if (isN)
			{
			if (nRunS < 0)
				nRunS := x
			nRunE := x
			}
		else if (nRunS >= 0)
			{
			w := nRunE - nRunS + 1
			if (w >= 2 and w <= 10 and PinNoteX < 0)
				PinNoteX := FishBarLeft + ((nRunS + nRunE) / 2)
			nRunS := -1
			}
		x++
		}
	PinFound := (PinFishX >= 0)
	return PinFound
}


; --- Noiseform zone gimmick -------------------------------------------------------------------

TotemMaybeRun:
if (!TotemAuto or !MacroRunning)
	return
if (TotemLastCheck and (A_TickCount - TotemLastCheck) < (TotemPollSec * 1000))
	return
TotemLastCheck := A_TickCount
if (WhLastCatchTick)
	{
	TotemSinceCatch := A_TickCount - WhLastCatchTick
	if (TotemSinceCatch >= 0 and TotemSinceCatch < 2000)
		sleep % 2000 - TotemSinceCatch
	}
gosub, TotemRunCycle
return

;====================================================================================================;

TotemRunCycle:
TotemDidPop := false
TotemPass := 0
TotemLoop:
TotemPass++
if (TotemPass > 6 or !MacroRunning)
	goto TotemDone
if (!TotemStripInit())
	goto TotemDone
TotemPrevSig := ""
TotemSettleN := 0
TotemSettled := false
Loop, 8
	{
	if (!MacroRunning)
		goto TotemDone
	TotemSig := ""
	if (TotemCaptureStrip() and TotemReadState())
		TotemSig := TotemTime . "|" . TotemWeather . "|" . TotemEvents
	if (TotemSig != "" and TotemSig = TotemPrevSig)
		{
		TotemSettled := true
		break
		}
	TotemPrevSig := TotemSig
	TotemSettleN := TotemSettleN + 1
	sleep 250
	}
if (!TotemSettled)
	goto TotemDone
TotemNext := ""
TotemNextKey := ""
TotemFor := ""
for i, sel in [TotemSel1, TotemSel2]
	{
	if (sel = "" or sel = "None")
		continue
	if (sel = "Day" or sel = "Night")
		tkey := TotemKeySundial
	else
		{
		tkv := "TotemKey" . sel
		tkey := %tkv%
		}
	if (tkey = "")
		continue
	if (TotemHas(sel))
		continue
	if (TotemWeatherConflict(sel))
		continue
	if (TotemIsWeatherState(sel) and TotemWeather = "Unknown")
		continue
	tneed := TotemNeedsTime(sel)
	if (tneed != "" and TotemTime = "")
		continue
	if (tneed != "" and TotemTime != "" and TotemTime != tneed)
		{
		if (TotemConflict(sel))
			continue
		if (TotemKeySundial = "")
			continue
		TotemNext := "Sundial"
		TotemFor := sel
		TotemNextKey := TotemKeySundial
		TotemWantTime := tneed
		break
		}
	if (TotemIsWeather(sel) and TotemWeather != "" and TotemWeather != "Clear")
		{
		if (TotemKeyClearcast = "")
			continue
		TotemNext := "Clearcast"
		TotemFor := sel
		TotemNextKey := TotemKeyClearcast
		break
		}
	if (sel = "Day" or sel = "Night")
		continue
	TotemNext := sel
	TotemFor := sel
	TotemNextKey := tkey
	break
	}
if (TotemNext = "")
	goto TotemDone
Tip(7, "Current Task: Totem - " . TotemNext)
send {%TotemNextKey%}
sleep 300
click
TotemDidPop := true
if (TotemNext = "Sundial")
	WhEvent("totem", "Sundial Totem - changing the time to " . TotemWantTime
		. ((TotemFor = "Day" or TotemFor = "Night") ? "" : " for the " . TotemFor . " Totem"))
else if (TotemNext = "Clearcast")
	WhEvent("totem", "Clearcast Totem - clearing the weather for the " . TotemFor . " Totem")
else
	WhEvent("totem", TotemNext . " Totem")
if (TotemNext = "Sundial")
	{
	TotemWaited := 0
	while (MacroRunning and TotemWaited < 40000)
		{
		sleep 1000
		TotemWaited := TotemWaited + 1000
		TotemWaitS := TotemWaited // 1000
		Tip(7, "Current Task: Totem - waiting for " . TotemWantTime . " (" . TotemWaitS . "s)")
		if (!TotemCaptureStrip())
			continue
		TotemReadState()
		if (TotemTime = TotemWantTime)
			break
		}
	}
else
	sleep %TotemActDelay%
if (!MacroRunning)
	goto TotemDone
goto TotemLoop

TotemDone:
if (TotemDidPop and RodSlotKey != "")
	{
	send {%RodSlotKey%}
	sleep 400
	}
return

;====================================================================================================;

TotemHas(nm) {
	global TotemWeather, TotemEvents, TotemTime
	if (nm = "Day" or nm = "Night")
		return (TotemTime = nm)
	if (nm = "Clearcast")
		return (TotemWeather = "Clear")
	if (nm = "Tempest")
		return (TotemWeather = "Rain")
	if (nm = "Windset")
		return (TotemWeather = "Windy")
	if (nm = "Smokescreen")
		return (TotemWeather = "Foggy")
	return InStr(TotemEvents, nm . ",") ? true : false
}

TotemNeedsTime(nm) {
	if (nm = "Day" or nm = "Night")
		return nm
	if (nm = "Aurora" or nm = "Starfall")
		return "Night"
	if (nm = "Eclipse")
		return "Day"
	return ""
}

TotemIsWeather(nm) {
	return (nm = "Tempest" or nm = "Windset" or nm = "Smokescreen")
}

TotemConflict(nm) {
	global TotemSel1, TotemSel2
	a := TotemNeedsTime(TotemSel1)
	b := TotemNeedsTime(TotemSel2)
	if (a = "" or b = "" or a = b)
		return false
	return (nm = TotemSel2)
}

TotemIsWeatherState(nm) {
	return (nm = "Clearcast" or nm = "Tempest" or nm = "Windset" or nm = "Smokescreen")
}

TotemWeatherConflict(nm) {
	global TotemSel1, TotemSel2
	if (!TotemIsWeatherState(TotemSel1) or !TotemIsWeatherState(TotemSel2))
		return false
	if (TotemSel1 = TotemSel2)
		return false
	return (nm = TotemSel2)
}

WhEsc(t) {
	t := StrReplace(t, "\", "\\")
	t := StrReplace(t, """", "\""")
	t := StrReplace(t, "`r", "")
	t := StrReplace(t, "`n", "\n")
	t := StrReplace(t, "`t", " ")
	return t
}

WhField(nm, val, inline := true) {
	return "{""name"":""" . WhEsc(nm) . """,""value"":""" . WhEsc(val) . """,""inline"":" . (inline ? "true" : "false") . "}"
}

WhStamp() {
	ts := A_NowUTC
	FormatTime, d, %ts%, yyyy-MM-dd
	FormatTime, t, %ts%, HH:mm:ss
	return d . "T" . t . ".000Z"
}

WhBuildJson(title, desc, color, fieldsJson, footer, img := "") {
	j := "{""username"":""DeepFish"",""embeds"":[{"
	j .= """title"":""" . WhEsc(title) . ""","
	if (desc != "")
		j .= """description"":""" . WhEsc(desc) . ""","
	j .= """color"":" . color . ","
	if (fieldsJson != "")
		j .= """fields"":[" . fieldsJson . "],"
	if (img != "")
		j .= """image"":{""url"":""attachment://" . img . """},"
	j .= """footer"":{""text"":""" . WhEsc(footer) . """},"
	j .= """timestamp"":""" . WhStamp() . """"
	j .= "}]}"
	return j
}

WhPost(json) {
	global WebhookURL
	if (WebhookURL = "" or InStr(WebhookURL, "discord") = 0)
		return false
	try
		{
		req := ComObjCreate("WinHttp.WinHttpRequest.5.1")
		req.SetTimeouts(4000, 4000, 4000, 6000)
		req.Open("POST", WebhookURL, false)
		req.SetRequestHeader("Content-Type", "application/json; charset=utf-8")
		req.Send(json)
		}
	catch e
		return false
	return true
}

WhTick:
if (!WebhookOn or WebhookURL = "" or !MacroRunning)
	return
if (WebhookSummaryMin >= 1 and (A_TickCount - WhLastSummary) >= (WebhookSummaryMin * 60000))
	{
	WhLastSummary := A_TickCount
	WhEvent("summary")
	}
if (WebhookOnAlert and !WhStalled and WebhookStallMin >= 1)
	{
	WhRef := WhLastCatchTick ? WhLastCatchTick : WhStartTick
	if (WhRef and (A_TickCount - WhRef) >= (WebhookStallMin * 60000))
		{
		WhStalled := true
		WhEvent("stall")
		}
	}
return

;====================================================================================================;

WhSendShot(json, fallback := "") {
	global WebhookURL
	if (WebhookURL = "")
		return false
	cu := A_WinDir . "\System32\curl.exe"
	if (!FileExist(cu))
		return WhSendAsync(fallback != "" ? fallback : json)
	stamp := A_TickCount
	jf := A_Temp . "\deepfish_wh_" . stamp . ".json"
	pf := A_Temp . "\deepfish_shot_" . stamp . ".jpg"
	sf := A_Temp . "\deepfish_shot_" . stamp . ".ps1"
	FileDelete, %jf%
	FileAppend, % json, %jf%, UTF-8-RAW
	if (!FileExist(jf))
		return false
	sw := A_ScreenWidth
	sh := A_ScreenHeight
	tw := sw // 2
	if (tw > 1280)
		tw := 1280
	if (tw < 640)
		tw := 640
	th := Round(sh * tw / sw)
	ps := "Add-Type -AssemblyName System.Drawing`n"
	ps .= "$ErrorActionPreference='SilentlyContinue'`n"
	ps .= "$W=" . sw . "; $H=" . sh . "; $TW=" . tw . "; $TH=" . th . "`n"
	ps .= "$J='" . jf . "'; $P='" . pf . "'; $S='" . sf . "'`n"
	ps .= "$C='" . cu . "'; $U='" . WebhookURL . "'`n"
	ps .= "$b=New-Object System.Drawing.Bitmap $W,$H`n"
	ps .= "$g=[System.Drawing.Graphics]::FromImage($b)`n"
	ps .= "$g.CopyFromScreen(0,0,0,0,$b.Size)`n"
	ps .= "$t=New-Object System.Drawing.Bitmap $TW,$TH`n"
	ps .= "$g2=[System.Drawing.Graphics]::FromImage($t)`n"
	ps .= "$g2.InterpolationMode='HighQualityBicubic'`n"
	ps .= "$g2.DrawImage($b,0,0,$TW,$TH)`n"
	ps .= "$enc=[System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }`n"
	ps .= "$ep=New-Object System.Drawing.Imaging.EncoderParameters 1`n"
	ps .= "$ep.Param[0]=New-Object System.Drawing.Imaging.EncoderParameter -ArgumentList ([System.Drawing.Imaging.Encoder]::Quality), ([long]70)`n"
	ps .= "$t.Save($P,$enc,$ep)`n"
	ps .= "$g.Dispose(); $g2.Dispose(); $b.Dispose(); $t.Dispose()`n"
	ps .= "$ca=@('-s','-m','30','-F',""payload_json=<$J"",'-F',""files[0]=@$P;filename=shot.jpg"",$U)`n"
	ps .= "& $C @ca`n"
	ps .= "Remove-Item $J,$P,$S -Force -ErrorAction SilentlyContinue`n"
	FileDelete, %sf%
	FileAppend, % ps, %sf%, UTF-8-RAW
	if (!FileExist(sf))
		{
		FileDelete, %jf%
		return false
		}
	Run, powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%sf%", , Hide
	return true
}

WhSendAsync(json) {
	global WebhookURL
	if (WebhookURL = "")
		return false
	tf := A_Temp . "\deepfish_wh_" . A_TickCount . ".json"
	FileDelete, %tf%
	FileAppend, % json, %tf%, UTF-8-RAW
	if (!FileExist(tf))
		return false
	cu := A_WinDir . "\System32\curl.exe"
	if (FileExist(cu))
		{
		cmd := A_ComSpec . " /c """"" . cu . """ -s -m 15 -H ""Content-Type: application/json"" --data-binary @""" . tf . """ """ . WebhookURL . """ & del """ . tf . """"""
		Run, %cmd%, , Hide
		return true
		}
	WhPost(json)
	FileDelete, %tf%
	return true
}

WhRuntimeText() {
	global WhStartTick
	if (!WhStartTick)
		return "0h 0m"
	ms := A_TickCount - WhStartTick
	tsec := ms // 1000
	th := tsec // 3600
	tm := Mod(tsec, 3600) // 60
	return th . "h " . tm . "m"
}

WhCommonFields() {
	global WhCatches, WhStartTick, ActiveProfile
	global TotemAuto, TotemTime, TotemWeather
	ms := WhStartTick ? (A_TickCount - WhStartTick) : 0
	hrs := (ms > 0) ? (ms / 3600000.0) : 0
	rate := (hrs > 0.01) ? Round(WhCatches / hrs) : 0
	f := WhField("Runtime", WhRuntimeText(), true)
	f .= "," . WhField("Fish", WhCatches . "", true)
	f .= "," . WhField("Per hour", rate . "", true)
	f .= "," . WhField("Profile", ActiveProfile, true)
	if (TotemAuto)
		{
		st := (TotemTime = "" ? "?" : TotemTime)
		st .= " / " . (TotemWeather = "" ? "?" : TotemWeather)
		f .= "," . WhField("Server", st, true)
		}
	return f
}

WhEvent(kind, detail := "") {
	global WebhookOn, WebhookURL, WebhookOnAlert, WebhookShot, ActiveProfile
	if (!WebhookOn or WebhookURL = "")
		return
	if (kind = "start")
		j := WhBuildJson("Macro started", "", 3066993, WhCommonFields(), "BlueFisch")
	else if (kind = "stop")
		{
		if (!WebhookOnAlert)
			return
		j := WhBuildJson("Macro stopped", "The macro is no longer running.", 15158332, WhCommonFields(), "BlueFisch")
		}
	else if (kind = "stall")
		{
		if (!WebhookOnAlert)
			return
		j := WhBuildJson("No fish caught recently", "The macro is running but has not landed a fish for a while.", 15844367, WhCommonFields(), "BlueFisch")
		if (WebhookShot)
			{
			cf := WhCommonFields()
			WhSendShot(WhBuildJson("No fish caught recently", "The macro is running but has not landed a fish for a while.", 15844367, cf, "BlueFisch", "shot.jpg"), j)
			return
			}
		}
	else if (kind = "summary")
		{
		j := WhBuildJson("Status report", "", 3447003, WhCommonFields(), "BlueFisch")
		if (WebhookShot)
			{
			cf := WhCommonFields()
			WhSendShot(WhBuildJson("Status report", "", 3447003, cf, "BlueFisch", "shot.jpg"), j)
			return
			}
		}
	else if (kind = "catch")
		j := WhBuildJson("Fish caught", "", 10181046, WhCommonFields(), "BlueFisch")
	else if (kind = "totem")
		j := WhBuildJson("Totem used", detail, 15105570, WhCommonFields(), "BlueFisch")
	else if (kind = "aquarium")
		j := WhBuildJson("Aquarium", detail, 1752220, WhCommonFields(), "BlueFisch")
	else if (kind = "keeper")
		j := WhBuildJson("Keeperbound recharge", detail, 11342935, WhCommonFields(), "BlueFisch")
	else if (kind = "appraise")
		j := WhBuildJson("Auto appraise", detail, 15844367, WhCommonFields(), "BlueFisch")
	else
		return
	WhSendAsync(j)
}

TotemTplInit() {
	global TotemTpl
	if (TotemTpl.MaxIndex() >= 13)
		return
	TotemTpl := []
	TotemTpl.Push({n: "Day", g: "000000000051510000000000000922000025260000211000001985000004040000842000000000078399998407000000000000834800004684000000512504990000000099052551512604990000000099052551000000834600004585000000000000078499998508000000001884000005050000831900001023000025250000221000000000000051510000000000", ar: 1.0, hue: -1, sat: 0})
	TotemTpl.Push({n: "Night", g: "000000001641586565666131000014565627080011653801002566240000000563320000156915000000004249000000523900000000037016000000701800000000157201000000701800000000157201000000523800000000037016000000156914000000004349000000002566230000000564310000000015575526070012653701000000001741586464656131", ar: 0.734, hue: -1, sat: 0})
	TotemTpl.Push({n: "Clear", g: "273300000004040000000000035925045567675408000000000662201500002361030000000035711400000036310000024170256410000015480000434103001862060012684104640100000025590302143552640000000000325401000063552100000000003948000763116453494949494973411528000218212121212121543300000000000000000000035304", ar: 1.11, hue: -1, sat: 0})
	TotemTpl.Push({n: "Foggy", g: "000000054565654706000000000007563101013056010000034959360000000046210000433500000000000030645208640100000000000000002453640200000000000000000064414001000000000000001857024463575757575757586013000003070707070707060000000463656565656516530400000008091012121204050000000029314371717171300000", ar: 1.0, hue: -1, sat: 0})
	TotemTpl.Push({n: "Windy", g: "000000000000105461310000000000000000402808560500000000000000170300461100161616161616161620570300515151515151515149210000060606060606060606060300616161616161616161616226020202020202000000000856636363636363550600000057020202020202392400003449000000005813382500003308000000002861530600000000", ar: 1.178, hue: -1, sat: 0})
	TotemTpl.Push({n: "Rain", g: "510021280045040842000000521112500037240259020000313200560617450044190000105200362601580323390000005507164600412004580000003528015803204100471500001548004022025801273500000058051943004517075600000039240258012438005111000018440044180557003132000001590223390049131052000000410804450026210048", ar: 1.591, hue: -1, sat: 0})
	TotemTpl.Push({n: "Stormy", g: "000000064866665007000000000012592901002760020000055555330000000045270000493000000000000026606114680000000153613400001659660500002574670500000066345309016274391400013053003059707474746464634806000000204574400000000000000000005250010000000000000000115803000000000000000000320600000000000000", ar: 0.97, hue: 60, sat: 31})
	TotemTpl.Push({n: "Eclipse", g: "000000000007250000000000000000000000010000040600000321282126422905150900054046464640284641040000314646464646324146260000444646464646443146380015444646464646443146380017314646464646324146260000054046464640284641040000000321282127433005130700000000000000000000050800000000000007250000000000", ar: 1.032, hue: 27, sat: 75})
	TotemTpl.Push({n: "Starfall", g: "000000000000116376739854000000000045651303674300000000004148000069200000000000176700003444000000003207650725007300000000006475516996185300000000004030280864531600000000016723000070390000000000763500000009790600000000435885086269641800000000000018656700000000000000000000861400000000000000", ar: 1.058, hue: 252, sat: 52})
	TotemTpl.Push({n: "Aurora", g: "000000000000000000000561000018320000000000208257004187853600000145863100667513158436107072110000510200001584874701000000000000000015220000000000000704000000000000000000248472050000000000000000852756740600000027595959080000547507004584403737000000005177647410000000000000000048580300000000", ar: 1.0, hue: 161, sat: 41})
	TotemTpl.Push({n: "Shiny", g: "000000000019200000000000000000000051530000000000000000000574750700000000000000003548473800000000334755627616157763554733116961191200001321597112000765450000000040670800000005711900001673060000000001740415160275010000000013684373734566160000000030815407065281330000000038240000000023400000", ar: 1.057, hue: 47, sat: 38})
	TotemTpl.Push({n: "Sparkling", g: "000000000019190000000000000000000050500000000000000000000674740600000000000000003549493500000000334855627517187562554833126962201300001422626912000865460100000044650800000005701900001970050000000001740417170574010000000014694572724569140000000032795106065179320000000038230000000023390000", ar: 1.057, hue: 98, sat: 35})
	TotemTpl.Push({n: "Mutation", g: "000000000020200000000000000000000050500000000000000000000672720600000000000000003549493500000000354755627318197362554735136762211400001523626713000964460100000145640900000006692000002069060000000001730618180673010000000015684570704568150000000032765107075176320000000039230000000023390000", ar: 1.057, hue: 109, sat: 55})
}

TotemReadState() {
	global TotemTime, TotemWeather, TotemEvents, TotemDbg
	kOk := TotemReadStateAt(0)
	if (kOk and TotemTime != "")
		return true
	if (!kOk)
		return false
	kWeather := TotemWeather
	kEvents := TotemEvents
	kDbg := TotemDbg
	kTime := ""
	for kI, kThr in [215, 190]
		{
		if (TotemReadStateAt(kThr))
			{
			kOk := true
			if (TotemTime != "")
				{
				kTime := TotemTime
				break
				}
			}
		}
	TotemTime := kTime
	TotemWeather := kWeather
	TotemEvents := kEvents
	TotemDbg := kDbg
	return kOk
}

TotemReadStateAt(thrOverride := 0) {
	global pTotemBits, TotemW, TotemH, TotemTpl
	global TotemTime, TotemWeather, TotemEvents, TotemDbg
	TotemTime := ""
	TotemWeather := ""
	TotemEvents := ""
	TotemDbg := ""
	if (!pTotemBits or TotemW < 24 or TotemH < 12)
		return false
	TotemTplInit()
	TotemSoftInit()
	hist := []
	hi := 0
	while (hi < 256)
		{
		hist[hi] := 0
		hi++
		}
	tot := TotemW * TotemH
	ty := 0
	while (ty < TotemH)
		{
		roff := ty * TotemW * 4
		tx := 0
		while (tx < TotemW)
			{
			pv := NumGet(pTotemBits + 0, roff + (tx*4), "UInt")
			pl := ((pv & 0xFF) + ((pv >> 8) & 0xFF) + ((pv >> 16) & 0xFF)) // 3
			hist[pl] := hist[pl] + 1
			tx++
			}
		ty++
		}
	need50 := tot // 2
	need97 := (tot * 97) // 100
	acc := 0
	p50 := -1
	p97 := -1
	hi := 0
	while (hi < 256)
		{
		acc := acc + hist[hi]
		if (p50 < 0 and acc >= need50)
			p50 := hi
		if (acc >= need97)
			{
			p97 := hi
			break
			}
		hi++
		}
	if (p50 < 0)
		p50 := 0
	if (p97 < 0)
		p97 := 255
	thr := p97
	if (thr > 215)
		thr := 215
	if (thr < p50 + 40)
		thr := p50 + 40
	if (thr < 150)
		thr := 150
	if (thr > 250)
		thr := 250
	if (thrOverride > 0)
		thr := thrOverride
	VarSetCapacity(tsMask, tot, 0)
	tsGap := Round(TotemH * 0.075)
	if (tsGap < 2)
		tsGap := 2
	tsMinW := Round(TotemH * 0.2)
	if (tsMinW < 6)
		tsMinW := 6
	tsTrim := Round(TotemH * 0.08)
	if (tsTrim < 2)
		tsTrim := 2
	cnt := []
	ctop := []
	cbot := []
	tx := 0
	while (tx < TotemW)
		{
		cnt[tx] := 0
		ctop[tx] := 9999
		cbot[tx] := -1
		tx++
		}
	ty := 0
	while (ty < TotemH)
		{
		roff := ty * TotemW * 4
		tx := 0
		while (tx < TotemW)
			{
			pv := NumGet(pTotemBits + 0, roff + (tx*4), "UInt")
			qb := pv & 0xFF
			qg := (pv >> 8) & 0xFF
			qr := (pv >> 16) & 0xFF
			pl := (qr + qg + qb) // 3
			qmx := (qr > qg) ? qr : qg
			if (qb > qmx)
				qmx := qb
			qmn := (qr < qg) ? qr : qg
			if (qb < qmn)
				qmn := qb
			qs := (qmx > 0) ? ((qmx - qmn) * 100) // qmx : 0
			if (pl >= thr or (qs >= 40 and qmx >= 160))
				{
				NumPut(1, tsMask, ty * TotemW + tx, "UChar")
				cnt[tx] := cnt[tx] + 1
				if (ty < ctop[tx])
					ctop[tx] := ty
				if (ty > cbot[tx])
					cbot[tx] := ty
				}
			tx++
			}
		ty++
		}
	rs := []
	re := []
	nr := 0
	st := -1
	tx := 0
	while (tx < TotemW)
		{
		if (cnt[tx] >= 2)
			{
			if (st < 0)
				st := tx
			}
		else if (st >= 0)
			{
			nr++
			rs[nr] := st
			re[nr] := tx - 1
			st := -1
			}
		tx++
		}
	if (st >= 0)
		{
		nr++
		rs[nr] := st
		re[nr] := TotemW - 1
		}
	ms := []
	me := []
	nm := 0
	ri := 1
	while (ri <= nr)
		{
		if (nm > 0 and (rs[ri] - me[nm] - 1) <= tsGap)
			me[nm] := re[ri]
		else
			{
			nm++
			ms[nm] := rs[ri]
			me[nm] := re[ri]
			}
		ri++
		}
	keepS := []
	keepE := []
	nk := 0
	mi := 1
	while (mi <= nm)
		{
		if ((me[mi] - ms[mi] + 1) >= tsMinW)
			{
			nk++
			keepS[nk] := ms[mi]
			keepE[nk] := me[mi]
			}
		mi++
		}
	tsA := []
	tsB := []
	tsY0 := []
	tsY1 := []
	tsN := 0
	ki := 1
	while (ki <= nk)
		{
		a := keepS[ki]
		b := keepE[ki]
		gS := -1
		gE := -1
		gN := 0
		bS := -1
		bE := -1
		bN := -1
		ty := 0
		while (ty < TotemH)
			{
			rn := 0
			roff := ty * TotemW
			tx := a
			while (tx <= b)
				{
				rn := rn + NumGet(tsMask, roff + tx, "UChar")
				tx++
				}
			if (rn > 0)
				{
				if (gS >= 0 and ty - gE - 1 > tsTrim)
					{
					if (gN > bN)
						{
						bS := gS
						bE := gE
						bN := gN
						}
					gS := -1
					}
				if (gS < 0)
					{
					gS := ty
					gN := 0
					}
				gE := ty
				gN := gN + rn
				}
			ty++
			}
		if (gS >= 0 and gN > bN)
			{
			bS := gS
			bE := gE
			bN := gN
			}
		if (bS >= 0 and (bE - bS + 1) >= TotemH * 0.35)
			{
			tsN++
			tsA[tsN] := a
			tsB[tsN] := b
			tsY0[tsN] := bS
			tsY1[tsN] := bE
			}
		ki++
		}
	if (tsN < 3)
		return false
	tsHS := tsY1[tsN] - tsY0[tsN] + 1
	tsHT := tsY1[tsN - 1] - tsY0[tsN - 1] + 1
	tsHW := tsY1[tsN - 2] - tsY0[tsN - 2] + 1
	tsArS := (tsB[tsN] - tsA[tsN] + 1) / tsHS
	tsArT := (tsB[tsN - 1] - tsA[tsN - 1] + 1) / tsHT
	tsArW := (tsB[tsN - 2] - tsA[tsN - 2] + 1) / tsHW
	tsHx := (tsHS > tsHT) ? tsHS : tsHT
	if (tsHW > tsHx)
		tsHx := tsHW
	tsHn := (tsHS < tsHT) ? tsHS : tsHT
	if (tsHW < tsHn)
		tsHn := tsHW
	if (tsArS < 0.75 or tsArS > 1.45 or tsArT < 0.5 or tsArT > 1.15 or tsArW < 0.8 or tsArW > 1.9 or tsHx > 2 * tsHn)
		return false
	if (TotemSoftDesc(tsA[tsN - 1], tsB[tsN - 1], tsY0[tsN - 1], tsY1[tsN - 1], tsG, tsAr))
		{
		tsNm := TotemSoftBest(tsG, tsAr, ",Day,Night,", tsD, tsNx)
		TotemSoftBest(tsG, tsAr, ",Clear,Foggy,Windy,Rain,Stormy,", tsWD, tsWN)
		TotemDbg .= tsNm . "(" . tsD . "/" . tsNx . ") "
		if (tsWD <= tsD)
			return false
		if (tsD <= 4000 and tsNx - tsD >= 300)
			TotemTime := tsNm
		}
	TotemWeather := "Unknown"
	if (TotemSoftDesc(tsA[tsN - 2], tsB[tsN - 2], tsY0[tsN - 2], tsY1[tsN - 2], tsG, tsAr))
		{
		tsNm := TotemSoftBest(tsG, tsAr, ",Clear,Foggy,Windy,Rain,Stormy,", tsD, tsNx)
		TotemSoftBest(tsG, tsAr, ",Day,Night,", tsWD, tsWN)
		TotemDbg .= tsNm . "(" . tsD . "/" . tsNx . ") "
		if (tsD < tsWD and tsD <= 2800 and tsNx - tsD >= 300)
			TotemWeather := tsNm
		}
	ki := 1
	while (ki <= tsN - 3)
		{
		a := tsA[ki]
		b := tsB[ki]
		y0 := 9999
		y1 := -1
		tx := a
		while (tx <= b)
			{
			if (cbot[tx] >= 0)
				{
				if (ctop[tx] < y0)
					y0 := ctop[tx]
				if (cbot[tx] > y1)
					y1 := cbot[tx]
				}
			tx++
			}
		if (y1 < y0)
			{
			ki++
			continue
			}
		bw := b - a + 1
		bh := y1 - y0 + 1
		grid := []
		gsum := 0
		gi := 0
		while (gi < 12)
			{
			gj := 0
			while (gj < 12)
				{
				sy0 := y0 + (bh * gi) // 12
				sy1 := y0 + (bh * (gi + 1)) // 12
				if (sy1 <= sy0)
					sy1 := sy0 + 1
				sx0 := a + (bw * gj) // 12
				sx1 := a + (bw * (gj + 1)) // 12
				if (sx1 <= sx0)
					sx1 := sx0 + 1
				ss := 0
				sn := 0
				yy := sy0
				while (yy < sy1 and yy < TotemH)
					{
					roff := yy * TotemW * 4
					xx := sx0
					while (xx < sx1 and xx < TotemW)
						{
						pv := NumGet(pTotemBits + 0, roff + (xx*4), "UInt")
						qb := pv & 0xFF
						qg := (pv >> 8) & 0xFF
						qr := (pv >> 16) & 0xFF
						pl := (qr + qg + qb) // 3
						qmx := (qr > qg) ? qr : qg
						if (qb > qmx)
							qmx := qb
						qmn := (qr < qg) ? qr : qg
						if (qb < qmn)
							qmn := qb
						qs := (qmx > 0) ? ((qmx - qmn) * 100) // qmx : 0
						if (pl >= thr or (qs >= 40 and qmx >= 160))
							ss++
						sn++
						xx++
						}
					yy++
					}
				gv := sn ? (ss * 100) // sn : 0
				grid[gi*12 + gj] := gv
				gsum := gsum + gv
				gj++
				}
			gi++
			}
		if (gsum < 1)
			{
			ki++
			continue
			}
		gmean := gsum / 144
		gi := 0
		while (gi < 144)
			{
			grid[gi] := Round((grid[gi] / gmean) * 20)
			gi++
			}
		sr := 0
		sg := 0
		sb := 0
		sc := 0
		yy := y0
		while (yy <= y1)
			{
			roff := yy * TotemW * 4
			xx := a
			while (xx <= b)
				{
				pv := NumGet(pTotemBits + 0, roff + (xx*4), "UInt")
				cb := pv & 0xFF
				cg := (pv >> 8) & 0xFF
				cr := (pv >> 16) & 0xFF
				pl := (cr + cg + cb) // 3
				mx := (cr > cg) ? cr : cg
				if (cb > mx)
					mx := cb
				mn := (cr < cg) ? cr : cg
				if (cb < mn)
					mn := cb
				csat := (mx > 0) ? ((mx - mn) * 100) // mx : 0
				if (pl >= thr or (csat >= 40 and mx >= 160))
					{
					if ((mx - mn) > 30)
						{
						sr := sr + cr
						sg := sg + cg
						sb := sb + cb
						sc++
						}
					}
				xx++
				}
			yy++
			}
		ihue := -1
		isat := 0
		if (sc > 4)
			{
			ar2 := sr // sc
			ag2 := sg // sc
			ab2 := sb // sc
			ihue := TotemHue(ar2, ag2, ab2)
			mx2 := (ar2 > ag2) ? ar2 : ag2
			if (ab2 > mx2)
				mx2 := ab2
			mn2 := (ar2 < ag2) ? ar2 : ag2
			if (ab2 < mn2)
				mn2 := ab2
			if (mx2 > 0)
				isat := ((mx2 - mn2) * 100) // mx2
			}
		iar := Round((bw * 100) / bh)
		bestD := 999999
		bestN := ""
		nextD := 999999
		ti := 1
		while (ti <= TotemTpl.MaxIndex())
			{
			t := TotemTpl[ti]
			if (!InStr(",Shiny,Sparkling,Mutation,Aurora,Starfall,Eclipse,", "," . t.n . ","))
				{
				ti++
				continue
				}
			if (t.hue >= 0 and ihue >= 0)
				{
				hd := Abs(t.hue - ihue)
				if (hd > 180)
					hd := 360 - hd
				}
			else
				hd := 0
			d := 0
			gi := 0
			while (gi < 144)
				{
				tv := SubStr(t.g, gi*2 + 1, 2) + 0
				dv := grid[gi] - tv
				if (dv < 0)
					dv := 0 - dv
				d := d + dv
				gi++
				}
			d := d + Abs(iar - Round(t.ar * 100)) * 8
			if (t.hue >= 0 and ihue >= 0)
				{
				d := d + hd * 20
				d := d + Abs(isat - t.sat) * 15
				}
			else if (t.hue >= 0 and ihue < 0)
				d := d + 300
			else if (t.hue < 0 and ihue >= 0)
				d := d + 300
			if (d < bestD)
				{
				nextD := bestD
				bestD := d
				bestN := t.n
				}
			else if (d < nextD)
				nextD := d
			ti++
			}
		TotemDbg .= bestN . "(" . Round(bestD) . "/" . Round(nextD) . ") "
		if (bestD <= 3400 and (nextD - bestD) >= 500)
			TotemEvents .= bestN . ","
		ki++
		}
	return true
}

TotemSoftInit() {
	global TotemSoft
	if (TotemSoft.MaxIndex() >= 14)
		return
	TotemSoft := []
	TotemSoft.Push({n: "Day", g: "342009070625510605050706131135080514310504271704041373140313140403613102010105126588867622030000000000547927104578050000233700813215120679152237233700792308091481142236000000477012145377030000000000055686877620020000000467060005070000572600000025000009260000181000000000000013430000000000", a: 100})
	TotemSoft.Push({n: "Night", g: "000000000014313842383210000000174255484648656430000133563610000039542000033653110000001756120000236026000000014841000000356615000000036331000000346615000000056230000000266222000000025336000000054649030000002652050000000546482103000046501500000003305352332838656225000000000116273236363013", a: 73})
	TotemSoft.Push({n: "Windy", g: "242216161816113313080706232116121212444753110401181819181312280434290500161820181814091042220100446565656465656553010000162020191919181805000000416363636363636363571400000000000000000000005000345151515050200000004600081310090812500000184100000000002212470000110500000000001033120000000000", a: 121})
	TotemSoft.Push({n: "Rain", g: "120703160015040216000000332509480137200747000000274202531031360452090000105407373011520339280000004527155000461916500000003040045409303406530800001454024321164900462100000248192144024912244300000028390254082734055407000013520242211549004521000003531027370352073234000000331708430034171041", a: 160})
	TotemSoft.Push({n: "Foggy", g: "161413110846602100040602161412115865506836030300140934715102060866110000063070220400010140592000006813050401000008297011007303030302000000003036004824000203000000003435001170322627272525307109000009374441424343400900000007464847474808300000000000151414161600000000000000320060626363150000", a: 105})
	TotemSoft.Push({n: "Clear", g: "191501010100010000000000305408043551462501000000033752102722245537010000010251520500001057130000012566694000000043230000225738245723000034451000512400001757210013425711561100000018581900003431512200000000315704003034315621090707105942013219012850535353525359390100000000000000000002422100", a: 114})
	TotemSoft.Push({n: "Stormy", g: "030202010214160101030201030202105751496323020201030534621101000357060000034657170301010134330000255603000002030219565003562800000357693700002637503300001785861600000347185705005084420000002433001856578386796850504601000000256285670400000000000000013265130000000000000000015210000000000000", a: 110})
	TotemSoft.Push({n: "Stormy", g: "050504030458754801000202040403127344305165000000040555791202000036350000025349010202020006791100027301000100030200446724185700020047614300000070027400010467651700000067005935023170480701002556010142647366635356574600060200050767520000000000050401001657000000000000020404023806000000000000", a: 110})
	TotemSoft.Push({n: "Rain", g: "210501150013040115000000562307490037190847000000474000521030340452090000175306342910520239270000004424144900451916500000002940015408293305520900001354014220154900462100000149182144024912234300000029380254072733055507000013520143201448004620000002541027380250063235000000321807430033171041", a: 153})
	TotemSoft.Push({n: "Night", g: "000000000005173138383523000000083750494240475850000014463314030020504911023254250000000752481000205340030000002254210000325926000000003150060000336026000000003150060000255637010000002552130000054156180000001155390400000530481905000028554407000000174851412927415846000000000210182833343322", a: 68})
	TotemSoft.Push({n: "Day", g: "000000000044520000000000262300000027330000012723445303001017170900086340000206507570707250100301000557681703012073540100051786300000000023760315031482350000000131730309000240743915134282410000020701296575766329031003566103000002020000096950100800000040480000000909000000000030370000000000", a: 75})
	TotemSoft.Push({n: "Foggy", g: "000100010645533502000000000001116051425552030000000135622900000147350000004548150100000019663702136202000000000004194841146201000000000000000961006017000000000000001857002562393635353636376028000011323435343434341700000028666667676739361100000000170723232322140000000000351445454545290000", a: 100})
	TotemSoft.Push({n: "Clear", g: "102900000000000000000000135920002652523708000000001858191922173854060000000033641900000143330000002059635906000022450000135936164745020011622502373600000347440202285336402900000003464302001256314700000000065829001355115943272424245063171330000933383838383840581700000000000000000000173700", a: 114})
	TotemSoft.Push({n: "Windy", g: "010101000000001342120000010100000000135743560500000000000000323701471600051515151515141417551200176464646564646463480000062322212121212121080300155454545454545354535724000000000000000000001553166363636363602800001252000000000000235500005433000000003439395000002302000000000329300800000000", a: 116})
}

TotemSoftDesc(a, b, y0, y1, ByRef tsG, ByRef tsAr) {
	global pTotemBits, TotemW, TotemH
	if (a > 0)
		a := a - 1
	if (b < TotemW - 1)
		b := b + 1
	if (y0 > 0)
		y0 := y0 - 1
	if (y1 < TotemH - 1)
		y1 := y1 + 1
	bw := b - a + 1
	bh := y1 - y0 + 1
	sh := []
	hi := 0
	while (hi < 256)
		{
		sh[hi] := 0
		hi++
		}
	yy := y0
	while (yy <= y1)
		{
		xx := a
		while (xx <= b)
			{
			pv := NumGet(pTotemBits + 0, (yy * TotemW + xx) * 4, "UInt")
			v := pv & 0xFF
			if (((pv >> 8) & 0xFF) > v)
				v := (pv >> 8) & 0xFF
			if (((pv >> 16) & 0xFF) > v)
				v := (pv >> 16) & 0xFF
			sh[v] := sh[v] + 1
			xx++
			}
		yy++
		}
	sn := bw * bh
	acc := 0
	bg := -1
	pk := 255
	hi := 0
	while (hi < 256)
		{
		acc := acc + sh[hi]
		if (bg < 0 and acc * 100 >= 40 * sn)
			bg := hi
		if (acc * 100 >= 98 * sn)
			{
			pk := hi
			break
			}
		hi++
		}
	if (bg < 0 or pk - bg < 20)
		return false
	rng := pk - bg
	tsG := []
	gsum := 0
	gi := 0
	while (gi < 12)
		{
		gj := 0
		while (gj < 12)
			{
			sy0 := (bh * gi) // 12
			sy1 := (bh * (gi + 1)) // 12
			if (sy1 <= sy0)
				sy1 := sy0 + 1
			sx0 := (bw * gj) // 12
			sx1 := (bw * (gj + 1)) // 12
			if (sx1 <= sx0)
				sx1 := sx0 + 1
			ct := 0.0
			cn := 0
			yy := sy0
			while (yy < sy1)
				{
				xx := sx0
				while (xx < sx1)
					{
					pv := NumGet(pTotemBits + 0, ((y0 + yy) * TotemW + a + xx) * 4, "UInt")
					v := pv & 0xFF
					if (((pv >> 8) & 0xFF) > v)
						v := (pv >> 8) & 0xFF
					if (((pv >> 16) & 0xFF) > v)
						v := (pv >> 16) & 0xFF
					fv := (v - bg) / rng
					if (fv > 1)
						fv := 1
					if (fv > 0)
						ct := ct + fv
					cn++
					xx++
					}
				yy++
				}
			gv := Floor(ct / cn * 100)
			tsG[gi * 12 + gj] := gv
			gsum := gsum + gv
			gj++
			}
		gi++
		}
	if (gsum < 1)
		return false
	gmean := gsum / 144
	gi := 0
	while (gi < 144)
		{
		tsG[gi] := Round(tsG[gi] / gmean * 20)
		gi++
		}
	tsAr := bw / bh
	return true
}

TotemSoftBest(tsG, tsAr, names, ByRef bD, ByRef nD) {
	global TotemSoft
	per := {}
	for sI, st in TotemSoft
		{
		if (!InStr(names, "," . st.n . ","))
			continue
		d := 0
		gi := 0
		while (gi < 144)
			{
			dv := tsG[gi] - (SubStr(st.g, gi * 2 + 1, 2) + 0)
			d := d + ((dv < 0) ? 0 - dv : dv)
			gi++
			}
		d := d + Abs(Round(tsAr * 100) - st.a) * 8
		if (!per.HasKey(st.n) or d < per[st.n])
			per[st.n] := d
		}
	bN := ""
	bD := 999999
	nD := 999999
	for pn, pd in per
		{
		if (pd < bD)
			{
			nD := bD
			bD := pd
			bN := pn
			}
		else if (pd < nD)
			nD := pd
		}
	return bN
}

TotemHue(r, g, b) {
	mx := (r > g) ? r : g
	if (b > mx)
		mx := b
	mn := (r < g) ? r : g
	if (b < mn)
		mn := b
	dl := mx - mn
	if (dl < 1)
		return -1
	if (mx = r)
		h := 60 * (((g - b) / dl) + 0)
	else if (mx = g)
		h := 60 * (((b - r) / dl) + 2)
	else
		h := 60 * (((r - g) / dl) + 4)
	h := Round(h)
	if (h < 0)
		h := h + 360
	if (h >= 360)
		h := h - 360
	return h
}

TotemStripInit() {
	global hTotemMemDC, hTotemScreenDC, hTotemBM, pTotemBits
	global TotemW, TotemH, TotemX0, TotemY0, WindowWidth, WindowHeight
	nx0 := Round(WindowWidth * 0.836)
	ny0 := Round(WindowHeight * 0.876)
	nw := Round(WindowWidth * 0.162)
	nh := Round(WindowHeight * 0.048)
	if (nw < 48)
		nw := 48
	if (nh < 20)
		nh := 20
	if (hTotemMemDC and nw = TotemW and nh = TotemH)
		{
		TotemX0 := nx0
		TotemY0 := ny0
		return true
		}
	if (hTotemMemDC)
		{
		DllCall("DeleteObject", "Ptr", hTotemBM)
		DllCall("DeleteDC", "Ptr", hTotemMemDC)
		DllCall("ReleaseDC", "Ptr", 0, "Ptr", hTotemScreenDC)
		hTotemMemDC := 0
		}
	TotemX0 := nx0
	TotemY0 := ny0
	TotemW := nw
	TotemH := nh
	hTotemScreenDC := DllCall("GetDC", "Ptr", 0, "Ptr")
	hTotemMemDC := DllCall("CreateCompatibleDC", "Ptr", hTotemScreenDC, "Ptr")
	VarSetCapacity(TotemBMI, 40, 0)
	NumPut(40, TotemBMI, 0, "UInt")
	NumPut(TotemW, TotemBMI, 4, "Int")
	NumPut(-TotemH, TotemBMI, 8, "Int")
	NumPut(1, TotemBMI, 12, "UShort")
	NumPut(32, TotemBMI, 14, "UShort")
	NumPut(0, TotemBMI, 16, "UInt")
	hTotemBM := DllCall("CreateDIBSection", "Ptr", hTotemScreenDC, "Ptr", &TotemBMI, "UInt", 0, "Ptr*", pTotemBits, "Ptr", 0, "UInt", 0, "Ptr")
	if (!hTotemBM)
		{
		hTotemMemDC := 0
		return false
		}
	DllCall("SelectObject", "Ptr", hTotemMemDC, "Ptr", hTotemBM)
	return true
}

TotemCaptureStrip() {
	global hTotemMemDC, hTotemScreenDC, TotemW, TotemH, TotemX0, TotemY0, RobloxHwnd
	if (!hTotemMemDC or !RobloxHwnd)
		return false
	RobloxClientRect(RobloxHwnd, twx, twy)
	DllCall("BitBlt", "Ptr", hTotemMemDC, "Int", 0, "Int", 0, "Int", TotemW, "Int", TotemH
		, "Ptr", hTotemScreenDC, "Int", twx + TotemX0, "Int", twy + TotemY0, "UInt", 0x00CC0020)
	return true
}

;====================================================================================================;
;
;====================================================================================================;

KbIsEdge(vb, vg, vr, kind) {
	if (kind = "enchant")
		return (vb - vg >= 35 and vr - vg >= 5 and vb > vr and vb >= 90)
	if (kind = "confirm")
		return (vg - vb >= 45 and vg - vr >= 25 and vg >= 110)
	if (kind = "red")
		return (vr - vg >= 60 and vr - vb >= 60 and vr >= 100)
	return false
}

KbRuns(ry, kind, minW, ByRef starts, ByRef ends) {
	global pAqBits, AqW, AqH
	starts := []
	ends := []
	if (ry < 0 or ry >= AqH)
		return 0
	roff := ry * AqW * 4
	runS := -1
	x := 0
	while (x <= AqW)
		{
		on := false
		if (x < AqW)
			{
			pv := NumGet(pAqBits + 0, roff + (x*4), "UInt")
			on := KbIsEdge(pv & 0xFF, (pv >> 8) & 0xFF, (pv >> 16) & 0xFF, kind)
			}
		if (on and runS < 0)
			runS := x
		else if (!on and runS >= 0)
			{
			if (x - runS >= minW)
				{
				starts.Push(runS)
				ends.Push(x)
				}
			runS := -1
			}
		x++
		}
	return starts.MaxIndex() ? starts.MaxIndex() : 0
}

KbBoxes(kind, ByRef bL, ByRef bR, ByRef bT, ByRef bB) {
	global pAqBits, AqW, AqH
	bL := []
	bR := []
	bT := []
	bB := []
	if (!pAqBits or AqW < 120 or AqH < 60)
		return 0
	minW := (kind = "red") ? 24 : 45
	kstep := (kind = "red") ? 3 : 8
	maxW := Round(AqW * 0.45)
	minH := 16
	maxH := 70
	cand := []
	y := 0
	while (y < AqH)
		{
		hits := 0
		roff := y * AqW * 4
		x := 0
		while (x < AqW)
			{
			pv := NumGet(pAqBits + 0, roff + (x*4), "UInt")
			if (KbIsEdge(pv & 0xFF, (pv >> 8) & 0xFF, (pv >> 16) & 0xFF, kind))
				hits++
			x += kstep
			}
		if (hits >= 5)
			cand.Push(y)
		y++
		}
	if (!cand.MaxIndex())
		return 0
	lines := []
	i := 1
	prev := -99
	while (i <= cand.MaxIndex())
		{
		if (cand[i] - prev > 2)
			lines.Push(cand[i])
		prev := cand[i]
		i++
		}
	a := 1
	while (a <= lines.MaxIndex())
		{
		ya := lines[a]
		KbRuns(ya, kind, minW, sa, ea)
		b := a + 1
		while (b <= lines.MaxIndex())
			{
			yb := lines[b]
			gap := yb - ya
			if (gap < minH)
				{
				b++
				continue
				}
			if (gap > maxH)
				break
			KbRuns(yb, kind, minW, sb, eb)
			ia := 1
			while (ia <= sa.MaxIndex())
				{
				if (ea[ia] - sa[ia] > maxW)
					{
					ia++
					continue
					}
				ib := 1
				while (ib <= sb.MaxIndex())
					{
					if (Abs(sa[ia] - sb[ib]) <= 8 and Abs(ea[ia] - eb[ib]) <= 8)
						{
						bL.Push(sa[ia])
						bR.Push(ea[ia])
						bT.Push(ya)
						bB.Push(yb)
						}
					ib++
					}
				ia++
				}
			b++
			}
		a++
		}
	return bL.MaxIndex() ? bL.MaxIndex() : 0
}

KbFind(kind, ByRef fx, ByRef fy, want := "") {
	global AqX0, AqY0
	fx := -1
	fy := -1
	if (!AqGrab())
		return false
	if (!KbBoxes(kind, gL, gR, gT, gB))
		return false
	if (!KbBoxes("red", rL, rR, rT, rB))
		return false
	i := 1
	while (i <= gL.MaxIndex())
		{
		j := 1
		while (j <= rL.MaxIndex())
			{
			if (Abs(gT[i] - rT[j]) <= 5 and Abs(gB[i] - rB[j]) <= 5)
				{
				ok := (kind = "enchant") ? (rL[j] > gR[i]) : (rR[j] < gL[i])
				if (ok)
					{
					if (want = "red")
						{
						fx := AqX0 + ((rL[j] + rR[j]) // 2)
						fy := AqY0 + ((rT[j] + rB[j]) // 2)
						}
					else
						{
						fx := AqX0 + ((gL[i] + gR[i]) // 2)
						fy := AqY0 + ((gT[i] + gB[i]) // 2)
						}
					return true
					}
				}
			j++
			}
		i++
		}
	return false
}

KbWaitFor(kind, ByRef fx, ByRef fy, ms) {
	started := A_TickCount
	Loop
		{
		if (KbFind(kind, fx, fy))
			return true
		if (A_TickCount - started >= ms)
			return false
		sleep 150
		}
}

KbKey(k) {
	if (k = "")
		return false
	SetKeyDelay, 60, 90
	Send, %k%
	SetKeyDelay, -1, -1
	sleep 200
	return true
}

KbSpot(kind, ByRef fx, ByRef fy) {
	global KeeperEnchantX, KeeperEnchantY, KeeperConfirmX, KeeperConfirmY
	if (kind = "enchant")
		{
		if (Round(KeeperEnchantX) > 0 and Round(KeeperEnchantY) > 0)
			{
			fx := Round(KeeperEnchantX)
			fy := Round(KeeperEnchantY)
			return true
			}
		}
	else if (kind = "confirm")
		{
		if (Round(KeeperConfirmX) > 0 and Round(KeeperConfirmY) > 0)
			{
			fx := Round(KeeperConfirmX)
			fy := Round(KeeperConfirmY)
			return true
			}
		}
	return false
}

KbAt(kind, ByRef fx, ByRef fy) {
	if (KbSpot(kind, fx, fy))
		return true
	return KbFind(kind, fx, fy)
}

KbGone(kind, ms) {
	started := A_TickCount
	miss := 0
	Loop
		{
		if (!KbFind(kind, gx, gy))
			{
			miss++
			if (miss >= 2)
				return true
			}
		else
			miss := 0
		if (A_TickCount - started >= ms)
			return false
		sleep 120
		}
}

KbRodOn() {
	global pAqBits, AqW, AqH, AqY0, WindowHeight
	if (!AqGrab())
		return false
	y0 := Round(WindowHeight * 0.923) - AqY0
	y1 := Round(WindowHeight * 0.942) - AqY0
	if (y0 < 0)
		y0 := 0
	if (y1 >= AqH)
		y1 := AqH - 1
	hits := 0
	y := y0
	while (y <= y1)
		{
		roff := y * AqW * 4
		x := 0
		while (x < AqW)
			{
			pv := NumGet(pAqBits + 0, roff + (x*4), "UInt")
			vb := pv & 0xFF
			vg := (pv >> 8) & 0xFF
			vr := (pv >> 16) & 0xFF
			if (vb > 200 and vr > 130 and vb - vg > 90 and vr - vg > 30)
				hits++
			x += 2
			}
		y++
		}
	return (hits >= 40)
}

KbTap(x, y) {
	MouseMove, %x%, %y%
	sleep 180
	Click, Down
	sleep 90
	Click, Up
	sleep 120
	return
}

KbTapSaved(x, y) {
	global RobloxHwnd
	VarSetCapacity(KbSpt, 8, 0)
	NumPut(x, KbSpt, 0, "Int")
	NumPut(y, KbSpt, 4, "Int")
	if (RobloxHwnd)
		DllCall("ClientToScreen", "Ptr", RobloxHwnd, "Ptr", &KbSpt)
	KbSx := NumGet(KbSpt, 0, "Int")
	KbSy := NumGet(KbSpt, 4, "Int")
	CoordMode, Mouse, Screen
	MouseMove, %KbSx%, %KbSy%
	sleep 180
	Click, Down
	sleep 90
	Click, Up
	sleep 120
	CoordMode, Mouse, Client
	return
}

;====================================================================================================;
;
;====================================================================================================;

AqRegion() {
	global hAqMemDC, hAqScreenDC, hAqBM, pAqBits, AqW, AqH, AqX0, AqY0
	global WindowWidth, WindowHeight
	nx0 := Round(WindowWidth * 0.04)
	ny0 := Round(WindowHeight * 0.33)
	nw := Round(WindowWidth * 0.92)
	nh := Round(WindowHeight * 0.65)
	if (nw < 120 or nh < 60)
		return false
	if (hAqMemDC and nw = AqW and nh = AqH and nx0 = AqX0 and ny0 = AqY0)
		return true
	if (hAqMemDC)
		{
		DllCall("DeleteObject", "Ptr", hAqBM)
		DllCall("DeleteDC", "Ptr", hAqMemDC)
		DllCall("ReleaseDC", "Ptr", 0, "Ptr", hAqScreenDC)
		hAqMemDC := 0
		}
	AqX0 := nx0
	AqY0 := ny0
	AqW := nw
	AqH := nh
	hAqScreenDC := DllCall("GetDC", "Ptr", 0, "Ptr")
	hAqMemDC := DllCall("CreateCompatibleDC", "Ptr", hAqScreenDC, "Ptr")
	VarSetCapacity(AqBMI, 40, 0)
	NumPut(40, AqBMI, 0, "UInt")
	NumPut(AqW, AqBMI, 4, "Int")
	NumPut(-AqH, AqBMI, 8, "Int")
	NumPut(1, AqBMI, 12, "UShort")
	NumPut(32, AqBMI, 14, "UShort")
	NumPut(0, AqBMI, 16, "UInt")
	hAqBM := DllCall("CreateDIBSection", "Ptr", hAqScreenDC, "Ptr", &AqBMI, "UInt", 0, "Ptr*", pAqBits, "Ptr", 0, "UInt", 0, "Ptr")
	if (!hAqBM)
		{
		hAqMemDC := 0
		return false
		}
	DllCall("SelectObject", "Ptr", hAqMemDC, "Ptr", hAqBM)
	return true
}

AqGrab() {
	global hAqMemDC, hAqScreenDC, AqW, AqH, AqX0, AqY0, RobloxHwnd
	if (!AqRegion() or !RobloxHwnd)
		return false
	RobloxClientRect(RobloxHwnd, awx, awy)
	DllCall("BitBlt", "Ptr", hAqMemDC, "Int", 0, "Int", 0, "Int", AqW, "Int", AqH
		, "Ptr", hAqScreenDC, "Int", awx + AqX0, "Int", awy + AqY0, "UInt", 0x00CC0020)
	return true
}

AqEdge(ry, x) {
	global pAqBits, AqW, AqH
	if (ry < 0 or ry >= AqH or x < 0 or x >= AqW)
		return false
	pv := NumGet(pAqBits + 0, (ry*AqW*4) + (x*4), "UInt")
	vb := pv & 0xFF
	vg := (pv >> 8) & 0xFF
	return (vg >= 240 and vb >= 100 and vb <= 160)
}

AqRowRuns(ry, minW, ByRef starts, ByRef ends) {
	global AqW
	starts := []
	ends := []
	runS := -1
	x := 0
	while (x <= AqW)
		{
		on := (x < AqW) ? AqEdge(ry, x) : false
		if (on and runS < 0)
			runS := x
		else if (!on and runS >= 0)
			{
			if (x - runS >= minW)
				{
				starts.Push(runS)
				ends.Push(x)
				}
			runS := -1
			}
		x++
		}
	return starts.MaxIndex() ? starts.MaxIndex() : 0
}

AqFindAll() {
	global pAqBits, AqW, AqH, AqX0, AqY0
	global AqBtnN, AqBtnCX, AqBtnCY, AqBtnKind, AqBtnW, AqBtnH
	AqBtnN := 0
	AqBtnCX := []
	AqBtnCY := []
	AqBtnKind := []
	AqBtnW := 0
	AqBtnH := 0
	if (!pAqBits or AqW < 120 or AqH < 60)
		return 0

	minW := 55
	maxW := Round(AqW * 0.45)
	minH := 16
	maxH := 96

	cand := []
	y := 0
	while (y < AqH)
		{
		hits := 0
		roff := y * AqW * 4
		x := 0
		while (x < AqW)
			{
			pv := NumGet(pAqBits + 0, roff + (x*4), "UInt")
			vb := pv & 0xFF
			if (vb >= 100 and vb <= 160 and ((pv >> 8) & 0xFF) >= 240)
				hits++
			x += 8
			}
		if (hits >= 6)
			cand.Push(y)
		y++
		}
	if (!cand.MaxIndex())
		return 0

	lines := []
	i := 1
	prev := -99
	while (i <= cand.MaxIndex())
		{
		if (cand[i] - prev > 2)
			lines.Push(cand[i])
		prev := cand[i]
		i++
		}

	used := {}
	a := 1
	while (a <= lines.MaxIndex())
		{
		ya := lines[a]
		AqRowRuns(ya, minW, sa, ea)
		b := a + 1
		while (b <= lines.MaxIndex())
			{
			yb := lines[b]
			gap := yb - ya
			if (gap < minH)
				{
				b++
				continue
				}
			if (gap > maxH)
				break
			AqRowRuns(yb, minW, sb, eb)
			ia := 1
			while (ia <= sa.MaxIndex())
				{
				wA := ea[ia] - sa[ia]
				if (wA > maxW)
					{
					ia++
					continue
					}
				ib := 1
				while (ib <= sb.MaxIndex())
					{
					if (Abs(sa[ia] - sb[ib]) <= 6 and Abs(ea[ia] - eb[ib]) <= 6)
						{
						key := Round((sa[ia] + ea[ia]) / 2) . "_" . ya
						if (!used.HasKey(key))
							{
							used[key] := 1
							AqAddBtn(sa[ia], ea[ia], ya, yb)
							}
						}
					ib++
					}
				ia++
				}
			b++
			}
		a++
		}
	AqSortBtns()
	return AqBtnN
}

AqRemember() {
	global AqBtnN, AqBtnCX, AqBtnCY, AqHoverX, AqHoverY, AqHoverOk
	if (AqBtnN >= 1)
		{
		AqHoverX := AqBtnCX[1]
		AqHoverY := AqBtnCY[1]
		AqHoverOk := true
		}
}

AqShiftBetween(ox, on, nx, nn, pitch) {
	if (on < 1 or nn < 1 or pitch < 20)
		return 0
	lo := 3
	hi := Round(pitch * 0.92)
	ds := []
	i := 1
	while (i <= on)
		{
		j := 1
		while (j <= nn)
			{
			d := ox[i] - nx[j]
			if (d >= lo and d <= hi)
				ds.Push(d)
			j++
			}
		i++
		}
	n := ds.MaxIndex()
	if (!n)
		return pitch // 4
	i := 2
	while (i <= n)
		{
		v := ds[i]
		j := i - 1
		while (j >= 1 and ds[j] > v)
			{
			ds[j+1] := ds[j]
			j--
			}
		ds[j+1] := v
		i++
		}
	return ds[(n // 2) + 1]
}

AqAddBtn(s, e, ya, yb) {
	global pAqBits, AqW, AqX0, AqY0
	global AqBtnN, AqBtnCX, AqBtnCY, AqBtnKind, AqBtnW, AqBtnH
	sg := 0
	sn := 0
	x := s
	while (x < e)
		{
		pv := NumGet(pAqBits + 0, (ya*AqW*4) + (x*4), "UInt")
		vb := pv & 0xFF
		vg := (pv >> 8) & 0xFF
		vr := (pv >> 16) & 0xFF
		if (vg >= 240 and vb >= 100 and vb <= 160)
			{
			sg := sg + (vg - vr)
			sn++
			}
		x++
		}
	if (sn < 12)
		return
	gr := sg // sn
	AqBtnN++
	AqBtnCX.Push(AqX0 + ((s + e) // 2))
	AqBtnCY.Push(AqY0 + ((ya + yb) // 2))
	AqBtnKind.Push((gr > 60) ? "buy" : "use")
	if (e - s > AqBtnW)
		AqBtnW := e - s
	if (yb - ya > AqBtnH)
		AqBtnH := yb - ya
}

AqSortBtns() {
	global AqBtnN, AqBtnCX, AqBtnCY, AqBtnKind
	i := 2
	while (i <= AqBtnN)
		{
		j := i
		while (j > 1 and AqBtnCX[j-1] > AqBtnCX[j])
			{
			t := AqBtnCX[j-1]
			AqBtnCX[j-1] := AqBtnCX[j]
			AqBtnCX[j] := t
			t := AqBtnCY[j-1]
			AqBtnCY[j-1] := AqBtnCY[j]
			AqBtnCY[j] := t
			t := AqBtnKind[j-1]
			AqBtnKind[j-1] := AqBtnKind[j]
			AqBtnKind[j] := t
			j--
			}
		i++
		}
}

AqScan() {
	global AqBtnN
	if (!AqGrab())
		return 0
	AqFindAll()
	AqRemember()
	return AqBtnN
}

AqPanelOpen() {
	return (AqScan() > 0)
}

AqPanelSure() {
	tries := 0
	while (tries < 3)
		{
		tries++
		if (AqScan() > 0)
			return true
		sleep 150
		}
	return false
}

AqWheel(n, dir) {
	global AqBtnN, AqHoverX, AqHoverY, AqHoverOk
	if (AqBtnN < 1 and !AqHoverOk)
		{
		if (AqScan() < 1)
			return false
		}
	if (!AqHoverOk)
		return false
	hx := AqHoverX
	hy := AqHoverY
	MouseMove, hx, hy
	sleep 60
	Loop, %n%
		{
		if (dir > 0)
			Click, WheelDown
		else
			Click, WheelUp
		sleep 30
		}
	sleep 130
	return true
}

AqRecoverRow() {
	global WindowWidth, WindowHeight, AqHoverX, AqHoverY, AqHoverOk
	AqHoverX := Round(WindowWidth * 0.50)
	AqHoverY := Round(WindowHeight * 0.62)
	AqHoverOk := true
	spent := 0
	Loop, 6
		{
		if (!AqWheel(5, -1))
			break
		spent := spent + 5
		if (AqScan() >= 1)
			return true
		}
	if (spent > 0)
		AqWheel(spent, 1)
	AqHoverOk := false
	return false
}

AqWaitPanel(want) {
	global AquariumOpenDelay
	started := A_TickCount
	cap := AquariumOpenDelay + 3000
	Loop
		{
		sleep 150
		now := (AqScan() > 0) ? 1 : 0
		if (now = want)
			return true
		if (A_TickCount - started >= cap)
			return false
		}
}

AqTap(x, y) {
	MouseMove, %x%, %y%
	sleep 55
	Click
	return
}

AqLeftX() {
	global AqBtnN, AqBtnCX
	return (AqBtnN >= 1) ? AqBtnCX[1] : -99999
}

AqScrollHome() {
	global AquariumScrollSteps, AqBtnN
	tries := 0
	same := 0
	last := -99999
	while (tries < 20)
		{
		tries++
		if (!AqWheel(AquariumScrollSteps, -1))
			return false
		AqScan()
		cur := AqLeftX()
		if (AqBtnN >= 1 and cur = last)
			{
			same++
			if (same >= 1)
				return true
			}
		else
			same := 0
		last := cur
		}
	return true
}

AqMeasurePitch() {
	global AqBtnN, AqBtnCX, AqCardPitch, AqBtnW
	AqCardPitch := 0
	if (AqScan() < 1)
		return false
	if (AqBtnN >= 2)
		{
		best := 0
		i := 2
		while (i <= AqBtnN)
			{
			d := AqBtnCX[i] - AqBtnCX[i-1]
			if (d > best)
				best := d
			i++
			}
		AqCardPitch := best
		}
	if (AqCardPitch < 20)
		AqCardPitch := Round(AqBtnW * 1.15)
	return (AqCardPitch >= 20)
}

NoiseIsCore(pv, cB, cG, cR, ctol) {
	vb := pv & 0xFF
	vg := (pv >> 8) & 0xFF
	vr := (pv >> 16) & 0xFF
	if (Abs(vb - cB) <= ctol and Abs(vg - cG) <= ctol and Abs(vr - cR) <= ctol)
		return true
	if (vg < 34 or vg > 104)
		return false
	if (vr > 52 or vb > 76)
		return false
	if (vg < vr + 10 or vg < vb + 4)
		return false
	vl := (vr + vg + vb) // 3
	if (vl < 14 or vl > 74)
		return false
	return true
}

NfNow() {
	global NfFakeT, QpcFreq
	if (NfFakeT)
		return NfFakeT
	DllCall("QueryPerformanceCounter", "Int64*", t)
	return t
}

NfLoadBlob(hex) {
	if (A_PtrSize != 8)
		return 0
	n := StrLen(hex) // 2
	p := DllCall("VirtualAlloc", "Ptr", 0, "Ptr", n, "UInt", 0x3000, "UInt", 0x04, "Ptr")
	if (!p)
		return 0
	Loop, %n%
		NumPut("0x" . SubStr(hex, 2 * A_Index - 1, 2), p + 0, A_Index - 1, "UChar")
	if (!DllCall("VirtualProtect", "Ptr", p, "Ptr", n, "UInt", 0x20, "UIntP", oldProt))
		{
		DllCall("VirtualFree", "Ptr", p, "Ptr", 0, "UInt", 0x8000)
		return 0
		}
	return p
}

NfNativeInit() {
	global NfNativeReady, pNfDiffRow, pNfIconHist
	static NfDiffHex := "5356575541544155415641574889CE4889D7418B5904498B691031C04531DB41BCFFFFFFFF41BDFFFFFFFF4439C00F8DAE000000440FB636440FB63F4529FE4585F6790341F7DE4589F2440FB67601440FB67F014529FE4585F6790341F7DE4501F2440FB67602440FB67F024529FE4585F6790341F7DE4501F241D1E34183E30F453B117E044183CB014589DF4183E7014589DE41D1EE4183E6014501F74589DE41C1EE024183E6014501F74589DE41C1EE034183E6014501F74183FF037C154183FC007D0C4189C44183EC0379034531E44189C5FFC04801DE4801DFE949FFFFFF4183FC000F8C8C0000004489E0480FAFC34889CE4801C64889D74801C74531D24531DB31D24489E04439E80F8F48000000440FB636440FB67E010FB64E024501F34501FB4101CB4439F17D034489F14129CF4501FA440FB6374401F2440FB677014401F2440FB677024401F2FFC04801DE4801DFE9AFFFFFFF4489650044896D044489550844895D0C895510B801000000E90200000031C0415F415E415D415C5D5F5E5BC3"
	static NfIconHex := "535657554154415541564157418B19418B69044531ED4183FD030F8DE8000000498B41104589EF440FAFFA41C1E7024889C74C01FF4989FA4189D7456BFF0C4D01FA4531F6453B710C0F8DB10000004489E8410FAF410C4401F0410341080FAFC2C1E0024889CE4801C64531DB41BCFFFFFFFF4139D30F8D5B0000000FB60639D87C200FB6460139D87C180FB6460239D87C104283049F014183FC007D2D4589DCEB284183FC007C224489D84429E039E87C124589E74539DF7D0A438304BA0141FFC7EBF141BCFFFFFFFF41FFC34883C604E99CFFFFFF4183FC007C1B89D04429E039E87C124589E74139D77D0A438304BA0141FFC7EBF141FFC6E945FFFFFF41FFC5E90EFFFFFF415F415E415D415C5D5F5E5BC3"
	if (NfNativeReady)
		return
	NfNativeReady := true
	pNfDiffRow := 0
	pNfIconHist := 0
	p1 := NfLoadBlob(NfDiffHex)
	p2 := NfLoadBlob(NfIconHex)
	VarSetCapacity(prm, 24, 0)
	VarSetCapacity(c1, 40 * 8, 0)
	VarSetCapacity(r1, 40 * 8, 0)
	Loop, 40
		{
		v := Mod(A_Index * 7, 200)
		o := (A_Index - 1) * 8
		NumPut(v, c1, o, "UChar"), NumPut(v + 3, c1, o + 1, "UChar"), NumPut(v + 1, c1, o + 2, "UChar")
		NumPut(v, r1, o, "UChar"), NumPut(v + 3, r1, o + 1, "UChar"), NumPut(v + 1, r1, o + 2, "UChar")
		if (A_Index >= 11 and A_Index <= 20)
			NumPut(v + 90, r1, o, "UChar")
		}
	VarSetCapacity(o1, 24, 0)
	VarSetCapacity(o2, 24, 0)
	NumPut(36, prm, 0, "Int"), NumPut(8, prm, 4, "Int")
	NumPut(&o1, prm, 16, "Int64")
	rvN := p1 ? DllCall(p1, "Ptr", &c1, "Ptr", &r1, "Int", 40, "Ptr", &prm, "Int") : -9
	NumPut(&o2, prm, 16, "Int64")
	rvA := NfDiffRowAhk(&c1, &r1, 40, &prm)
	ok1 := (p1 != 0 and rvN = rvA and rvA = 1)
	Loop, 5
		if (NumGet(o1, (A_Index - 1) * 4, "Int") != NumGet(o2, (A_Index - 1) * 4, "Int"))
			ok1 := false
	if (ok1)
		pNfDiffRow := p1
	w := 30
	h := 12
	VarSetCapacity(img, w * h * 4, 0)
	Loop, % w * h
		{
		x := Mod(A_Index - 1, w)
		y := (A_Index - 1) // w
		v := ((x >= 8 and x <= 18 and y >= 3 and y <= 9) or (x = 24 and y >= 2)) ? 230 : 40
		o := (A_Index - 1) * 4
		NumPut(v, img, o, "UChar"), NumPut(v, img, o + 1, "UChar"), NumPut(v, img, o + 2, "UChar")
		}
	VarSetCapacity(h1, w * 6 * 4, 0)
	VarSetCapacity(h2, w * 6 * 4, 0)
	NumPut(200, prm, 0, "Int"), NumPut(5, prm, 4, "Int"), NumPut(3, prm, 8, "Int"), NumPut(3, prm, 12, "Int")
	NumPut(&h1, prm, 16, "Int64")
	if (p2)
		DllCall(p2, "Ptr", &img, "Int", w, "Int", h, "Ptr", &prm)
	NumPut(&h2, prm, 16, "Int64")
	NfIconHistAhk(&img, w, h, &prm)
	ok2 := (p2 != 0 and NumGet(h2, 12 * 4, "Int") = 3 and NumGet(h2, (3 * w + 12) * 4, "Int") = 3 and NumGet(h2, (3 * w + 24) * 4, "Int") = 0)
	Loop, % w * 6
		if (NumGet(h1, (A_Index - 1) * 4, "Int") != NumGet(h2, (A_Index - 1) * 4, "Int"))
			ok2 := false
	if (ok2)
		pNfIconHist := p2
}

NfDiffRowAhk(pCur, pRef, n, pPrm) {
	T := NumGet(pPrm + 0, 0, "Int")
	step := NumGet(pPrm + 0, 4, "Int")
	pOut := NumGet(pPrm + 0, 16, "Int64")
	sr := 0
	first := -1
	last := -1
	i := 0
	while (i < n)
		{
		o := i * step
		d := Abs(NumGet(pCur + 0, o, "UChar") - NumGet(pRef + 0, o, "UChar")) + Abs(NumGet(pCur + 0, o + 1, "UChar") - NumGet(pRef + 0, o + 1, "UChar")) + Abs(NumGet(pCur + 0, o + 2, "UChar") - NumGet(pRef + 0, o + 2, "UChar"))
		sr := ((sr << 1) & 0xF) | ((d > T) ? 1 : 0)
		if (((sr & 1) + ((sr >> 1) & 1) + ((sr >> 2) & 1) + ((sr >> 3) & 1)) >= 3)
			{
			if (first < 0)
				first := (i >= 3) ? (i - 3) : 0
			last := i
			}
		i++
		}
	if (first < 0)
		return 0
	tint := 0
	sl := 0
	slr := 0
	j := first
	while (j <= last)
		{
		o := j * step
		cb := NumGet(pCur + 0, o, "UChar"), cg := NumGet(pCur + 0, o + 1, "UChar"), cr := NumGet(pCur + 0, o + 2, "UChar")
		tint += cg - ((cb > cr) ? cb : cr)
		sl += cb + cg + cr
		slr += NumGet(pRef + 0, o, "UChar") + NumGet(pRef + 0, o + 1, "UChar") + NumGet(pRef + 0, o + 2, "UChar")
		j++
		}
	NumPut(first, pOut + 0, 0, "Int"), NumPut(last, pOut + 0, 4, "Int"), NumPut(tint, pOut + 0, 8, "Int"), NumPut(sl, pOut + 0, 12, "Int"), NumPut(slr, pOut + 0, 16, "Int")
	return 1
}

NfIconHistAhk(pBits, w, h, pPrm) {
	thr := NumGet(pPrm + 0, 0, "Int")
	minrun := NumGet(pPrm + 0, 4, "Int")
	y0 := NumGet(pPrm + 0, 8, "Int")
	rpb := NumGet(pPrm + 0, 12, "Int")
	pOut := NumGet(pPrm + 0, 16, "Int64")
	band := 0
	while (band < 3)
		{
		pRaw := pOut + band * w * 4
		pSol := pOut + (3 + band) * w * 4
		r := 0
		while (r < rpb)
			{
			y := y0 + band * rpb + r
			q := pBits + y * w * 4
			runS := -1
			x := 0
			while (x < w)
				{
				o := x * 4
				wh := (NumGet(q + 0, o, "UChar") >= thr and NumGet(q + 0, o + 1, "UChar") >= thr and NumGet(q + 0, o + 2, "UChar") >= thr)
				if (wh)
					{
					NumPut(NumGet(pRaw + 0, o, "Int") + 1, pRaw + 0, o, "Int")
					if (runS < 0)
						runS := x
					}
				else if (runS >= 0)
					{
					if (x - runS >= minrun)
						{
						k := runS
						while (k < x)
							{
							NumPut(NumGet(pSol + 0, k * 4, "Int") + 1, pSol + 0, k * 4, "Int")
							k++
							}
						}
					runS := -1
					}
				x++
				}
			if (runS >= 0 and w - runS >= minrun)
				{
				k := runS
				while (k < w)
					{
					NumPut(NumGet(pSol + 0, k * 4, "Int") + 1, pSol + 0, k * 4, "Int")
					k++
					}
				}
			r++
			}
		band++
		}
}

NoiseWarnKind() {
	global pNoteBits, NoteW, NoteH, FishBarLeft, NoteTop, WindowWidth, WindowHeight, QpcFreq
	global NoiseWNow, NfRing, NfRingT, NfRingN, NfRingIdx, NfRowBytes, NfN, NfKS
	global NfNativeReady, NfLatchKind, NfLatchT, NfWhy
	NoiseWNow := ""
	if (!pNoteBits or NoteH < 80 or NoteW < 100)
		return ""
	if (!NfNativeReady)
		NfNativeInit()
	if (!IsObject(NfKS))
		NfKS := [-0.9, -0.8, -0.6, -0.4, -0.2, 0.0, 0.2, 0.4, 0.6, 0.8, 0.9]
	cx := (WindowWidth * 0.5) - FishBarLeft
	cy := (WindowHeight * 0.52) - NoteTop
	R := WindowHeight * 0.139
	x0 := Round(cx - 1.7 * R)
	x1 := Round(cx + 1.7 * R)
	if (x0 < 0)
		x0 := 0
	if (x1 > NoteW - 1)
		x1 := NoteW - 1
	n := (x1 - x0) // 2
	if (n < 60)
		return ""
	rowBytes := n * 8
	if (NfRowBytes != rowBytes or !IsObject(NfRingT))
		{
		NfRowBytes := rowBytes
		VarSetCapacity(NfRing, 32 * 11 * rowBytes, 0)
		NfRingT := []
		NfRingN := 0
		NfRingIdx := 0
		NfLatchKind := ""
		NfLatchT := 0
		}
	now := NfNow()
	slot := NfRingIdx
	if (NfRingN > 0)
		{
		prevSlot := Mod(slot + 31, 32)
		if (((now - NfRingT[prevSlot]) / QpcFreq) < 0.040)
			slot := prevSlot
		}
	i := 0
	while (i < 11)
		{
		y := Round(cy + R * NfKS[i + 1])
		if (y < 0)
			y := 0
		if (y > NoteH - 1)
			y := NoteH - 1
		DllCall("RtlMoveMemory", "Ptr", &NfRing + ((slot * 11 + i) * rowBytes), "Ptr", pNoteBits + ((y * NoteW + x0) * 4), "Ptr", rowBytes)
		i++
		}
	if (slot = NfRingIdx)
		{
		NfRingT[slot] := now
		NfRingIdx := Mod(slot + 1, 32)
		if (NfRingN < 32)
			NfRingN := NfRingN + 1
		}
	kind := NfSingle(strong, weak)
	if (kind != "")
		NfWhy := "single " . kind
	for ri, lo in [0.12, 0.80]
		{
		if (kind != "")
			break
		ref := -1
		s := 0
		while (s < NfRingN)
			{
			if (s != slot)
				{
				age := (now - NfRingT[s]) / QpcFreq
				if (age >= lo and age <= lo + 0.45 and (ref < 0 or NfRingT[s] > NfRingT[ref]))
					ref := s
				}
			s++
			}
		if (ref < 0)
			continue
		kind := NfClassify(slot, ref, n, R, cx - x0, strong)
		if (kind != "")
			break
		}
	if (kind = "")
		return ""
	if (weak)
		{
		if (NfLatchKind != kind or ((now - NfLatchT) / QpcFreq) > 0.4)
			return ""
		NfLatchT := now
		NoiseWNow := kind
		return kind
		}
	latched := strong or (NfLatchKind = kind and ((now - NfLatchT) / QpcFreq) <= 0.4)
	NfLatchKind := kind
	NfLatchT := now
	if (!latched)
		return ""
	NoiseWNow := kind
	return kind
}

NfClassify(slot, ref, n, R, cxs, ByRef strong) {
	global NfRing, NfRowBytes, NfKS, pNfDiffRow, NfPrm, NfOut, NfWhy, NfPrmBuf, NfOutBuf
	strong := false
	if (!NfPrm)
		{
		VarSetCapacity(NfPrmBuf, 24, 0)
		VarSetCapacity(NfOutBuf, 24, 0)
		NfPrm := &NfPrmBuf
		NfOut := &NfOutBuf
		}
	NumPut(36, NfPrm + 0, 0, "Int"), NumPut(8, NfPrm + 0, 4, "Int"), NumPut(NfOut, NfPrm + 0, 16, "Int64")
	w := []
	fl := []
	fr := []
	gchg := 0
	tint := 0
	sl := 0
	slr := 0
	cnt := 0
	mA := Round((cxs - 1.2 * R) / 2)
	mB := Round((cxs + 1.2 * R) / 2)
	lA := 0
	lB := Round((cxs - 1.25 * R) / 2)
	rA := Round((cxs + 1.25 * R) / 2)
	rB := n - 1
	if (mA < 0)
		mA := 0
	if (mB > n - 1)
		mB := n - 1
	if (lB < 4 or rB - rA < 4 or mB - mA < 20)
		return ""
	k := 0
	while (k < 11)
		{
		pc := &NfRing + ((slot * 11 + k) * NfRowBytes)
		pr := &NfRing + ((ref * 11 + k) * NfRowBytes)
		for mi, mo in [lA, rA]
			{
			mn := (mo = lA) ? (lB - lA + 1) : (rB - rA + 1)
			if (pNfDiffRow)
				rv := DllCall(pNfDiffRow, "Ptr", pc + mo * 8, "Ptr", pr + mo * 8, "Int", mn, "Ptr", NfPrm, "Int")
			else
				rv := NfDiffRowAhk(pc + mo * 8, pr + mo * 8, mn, NfPrm)
			if (rv and NumGet(NfOut + 0, 4, "Int") - NumGet(NfOut + 0, 0, "Int") >= 4)
				{
				gchg := gchg + 1
				break
				}
			}
		if (pNfDiffRow)
			rv := DllCall(pNfDiffRow, "Ptr", pc + mA * 8, "Ptr", pr + mA * 8, "Int", mB - mA + 1, "Ptr", NfPrm, "Int")
		else
			rv := NfDiffRowAhk(pc + mA * 8, pr + mA * 8, mB - mA + 1, NfPrm)
		if (rv)
			{
			a := mA + NumGet(NfOut + 0, 0, "Int")
			b := mA + NumGet(NfOut + 0, 4, "Int")
			w[k + 1] := (b - a) * 2 / R
			fl[k + 1] := a
			fr[k + 1] := b
			tint += NumGet(NfOut + 0, 8, "Int")
			sl += NumGet(NfOut + 0, 12, "Int")
			slr += NumGet(NfOut + 0, 16, "Int")
			cnt += b - a + 1
			}
		else
			{
			w[k + 1] := 0
			fl[k + 1] := -1
			fr[k + 1] := -1
			}
		k++
		}
	if (cnt < 1)
		return ""
	if (gchg >= 5)
		{
		if ((sl - slr) / (cnt * 3) > -6)
			return ""
		tok := 0
		bok := 0
		Loop, 3
			{
			if (w[A_Index] <= 1.5)
				tok += 1
			if (w[A_Index + 8] >= 1.9 and w[A_Index + 8] <= 2.3)
				bok += 1
			}
		if (tok < 2 or bok < 2)
			return ""
		}
	shape := NfShape(w)
	gm := tint / cnt
	dl := (sl - slr) / (cnt * 3)
	if (shape = "" and gm >= 40)
		{
		gok := 0
		for i, v in [w[4], w[5], w[6], w[7], w[8]]
			if (v >= 1.5 and v <= 2.4)
				gok := gok + 1
		if (gok >= 3)
			shape := "CIR"
		}
	if (shape = "")
		return ""
	kind := ""
	if (shape = "CIR" and gm >= 25)
		{
		kind := "GREEN"
		strong := (gm >= 45)
		}
	else if (shape = "SQ" and dl >= 10)
		{
		kind := "WHITE"
		strong := (dl >= 20)
		}
	else if (shape = "TRI" and dl <= -6)
		{
		kind := "BLACK"
		strong := (dl <= -15)
		}
	if (kind = "")
		return ""
	if (gchg >= 5)
		{
		if (kind != "BLACK")
			{
			strong := false
			return ""
			}
		gext := 0
		k := 0
		while (k < 11)
			{
			pc := &NfRing + ((slot * 11 + k) * NfRowBytes)
			pr := &NfRing + ((ref * 11 + k) * NfRowBytes)
			for mi, mo in [lA, rA]
				{
				mn := (mo = lA) ? (lB - lA + 1) : (rB - rA + 1)
				if (pNfDiffRow)
					rv := DllCall(pNfDiffRow, "Ptr", pc + mo * 8, "Ptr", pr + mo * 8, "Int", mn, "Ptr", NfPrm, "Int")
				else
					rv := NfDiffRowAhk(pc + mo * 8, pr + mo * 8, mn, NfPrm)
				if (rv and (NumGet(NfOut + 0, 4, "Int") - NumGet(NfOut + 0, 0, "Int") + 1) * 2 >= mn)
					{
					gext := gext + 1
					break
					}
				}
			k++
			}
		if (gext >= 5)
			{
			strong := false
			return ""
			}
		}
	if (kind = "BLACK")
		{
		dk := 0
		tot := 0
		for i, yv in [-0.2, 0.0, 0.2, 0.4, 0.6]
			{
			hw := 0.40 + 0.6 * yv
			pc := &NfRing + ((slot * 11 + i + 3) * NfRowBytes)
			pr := &NfRing + ((ref * 11 + i + 3) * NfRowBytes)
			for j2, sg in [-1, 1]
				{
				ja := Round((cxs + sg * 0.2 * R) / 2)
				jb := Round((cxs + sg * hw * R) / 2)
				j := (ja < jb) ? ja : jb
				je := (ja < jb) ? jb : ja
				while (j <= je)
					{
					o := j * 8
					sc := NumGet(pc + 0, o, "UChar") + NumGet(pc + 0, o + 1, "UChar") + NumGet(pc + 0, o + 2, "UChar")
					sr := NumGet(pr + 0, o, "UChar") + NumGet(pr + 0, o + 1, "UChar") + NumGet(pr + 0, o + 2, "UChar")
					tot += 1
					if (sr - sc >= 36 and sc * 5 <= sr * 4)
						dk += 1
					j += 2
					}
				}
			}
		if (tot < 1 or dk * 10 < tot * 6)
			{
			strong := false
			return ""
			}
		}
	okr := 0
	k := 0
	while (k < 11)
		{
		a := fl[k + 1]
		b := fr[k + 1]
		if (a >= 0 and b - a >= 4)
			{
			pc := &NfRing + ((slot * 11 + k) * NfRowBytes)
			firstHit := -1
			lastHit := -1
			j := a
			while (j <= b)
				{
				o := j * 8
				pb := NumGet(pc + 0, o, "UChar"), pg := NumGet(pc + 0, o + 1, "UChar"), prr := NumGet(pc + 0, o + 2, "UChar")
				mx := (pb > pg) ? pb : pg
				if (prr > mx)
					mx := prr
				mn := (pb < pg) ? pb : pg
				if (prr < mn)
					mn := prr
				if (kind = "BLACK")
					hit := (mx <= 95)
				else if (kind = "WHITE")
					hit := (mn >= 200 and mx - mn <= 40)
				else
					hit := (pg >= 150 and pg - ((pb > prr) ? pb : prr) >= 50)
				if (hit)
					{
					if (firstHit < 0)
						firstHit := j
					lastHit := j
					}
				j++
				}
			if (firstHit >= 0 and (firstHit - a) <= 0.35 * (b - a) and (b - lastHit) <= 0.35 * (b - a))
				okr := okr + 1
			}
		k++
		}
	if (okr < 5)
		{
		strong := false
		return ""
		}
	NfWhy := shape . " g" . Round(gm) . " dL" . Round(dl)
	return kind
}

NfShape(w) {
	global NfKS
	sq := 0
	Loop, 11
		if (w[A_Index] >= 1.9 and w[A_Index] <= 2.3)
			sq := sq + 1
	if (sq >= 9)
		return "SQ"
	cen := [w[4], w[5], w[6], w[7], w[8]]
	cok := 0
	for i, v in cen
		if (v >= 1.75 and v <= 2.3)
			cok := cok + 1
	cmed := NfMedian(cen)
	tnar := (w[1] >= 0.7 and w[1] <= 1.85 and w[2] >= 0.7 and w[2] <= 1.85 and cmed - (w[1] + w[2]) / 2 >= 0.3)
	bnar := (w[10] >= 0.7 and w[10] <= 1.85 and w[11] >= 0.7 and w[11] <= 1.85 and cmed - (w[10] + w[11]) / 2 >= 0.3)
	if (cok >= 3 and (tnar or bnar))
		return "CIR"
	tok := 0
	for i, v in [w[1], w[2], w[3]]
		if (v <= 1.5)
			tok := tok + 1
	bok := 0
	for i, v in [w[9], w[10], w[11]]
		if (v >= 1.9 and v <= 2.3)
			bok := bok + 1
	upm := NfMedian([w[4], w[5]])
	dnm := NfMedian([w[7], w[8]])
	topm := NfMedian([w[1], w[2], w[3]])
	botm := NfMedian([w[9], w[10], w[11]])
	if (tok >= 2 and bok >= 2 and dnm - upm >= 0.15 and botm - topm >= 0.6)
		return "TRI"
	return ""
}

NfMedian(arr) {
	a := []
	for i, v in arr
		a.Push(v)
	nA := a.Length()
	i := 1
	while (i < nA)
		{
		j := i + 1
		while (j <= nA)
			{
			if (a[j] < a[i])
				{
				t := a[i]
				a[i] := a[j]
				a[j] := t
				}
			j++
			}
		i++
		}
	if (Mod(nA, 2) = 1)
		return a[(nA + 1) // 2]
	return (a[nA // 2] + a[nA // 2 + 1]) / 2
}

NfSingle(ByRef strong, ByRef weak) {
	global pNoteBits, NoteW, NoteH, FishBarLeft, NoteTop, WindowWidth, WindowHeight, NfSP, NfSPR
	strong := false
	weak := false
	if (!pNoteBits or NoteH < 80 or NoteW < 100)
		return ""
	R := WindowHeight * 0.139
	cx := (WindowWidth * 0.5) - FishBarLeft
	cy := (WindowHeight * 0.52) - NoteTop
	if (!IsObject(NfSP) or NfSPR != R)
		NfBuildPts(R)
	gi := 0
	for i, p in NfSP.disc
		gi += NfIsGreen(cx + p[1], cy + p[2])
	gi := gi / NfSP.disc.Length()
	if (gi >= 0.7)
		{
		ge := 0
		for i, p in NfSP.edge
			ge += NfIsGreen(cx + p[1], cy + p[2])
		if (ge <= 1)
			{
			strong := (gi >= 0.85)
			return "GREEN"
			}
		}
	wi := 0
	li := 0
	for i, p in NfSP.sq
		{
		v := NfPx(cx + p[1], cy + p[2])
		pb := v & 0xFF, pg := (v >> 8) & 0xFF, pr := (v >> 16) & 0xFF
		l := (pb + pg + pr) / 3
		li += l
		mx := (pb > pg) ? pb : pg
		if (pr > mx)
			mx := pr
		mn := (pb < pg) ? pb : pg
		if (pr < mn)
			mn := pr
		if (l >= 130 and mx - mn <= 50)
			wi += 1
		}
	nS := NfSP.sq.Length()
	li := li / nS
	if (wi / nS >= 0.85)
		{
		lo := 0
		wo := 0
		for i, p in NfSP.sqo
			{
			v := NfPx(cx + p[1], cy + p[2])
			pb := v & 0xFF, pg := (v >> 8) & 0xFF, pr := (v >> 16) & 0xFF
			l := (pb + pg + pr) / 3
			lo += l
			mx := (pb > pg) ? pb : pg
			if (pr > mx)
				mx := pr
			mn := (pb < pg) ? pb : pg
			if (pr < mn)
				mn := pr
			if (l >= 130 and mx - mn <= 50)
				wo += 1
			}
		nO := NfSP.sqo.Length()
		lo := lo / nO
		if (li - lo >= 40 and wo / nO <= 0.5)
			{
			gc := 0
			gs := 0
			for i, yv in [-0.40, -0.30, -0.20]
				{
				gc += NfLum(cx, cy + yv * R)
				gs += NfLum(cx - 0.25 * R, cy + yv * R) + NfLum(cx + 0.25 * R, cy + yv * R)
				}
			if (gs / 6 - gc / 3 >= 12)
				strong := (li - lo >= 80)
			else
				weak := true
			return "WHITE"
			}
		}
	ki := 0
	m := 0
	for i, p in NfSP.tri
		{
		l := NfLum(cx + p[1], cy + p[2])
		m += l
		if (l <= 110)
			ki += 1
		}
	nT := NfSP.tri.Length()
	m := m / nT
	if (ki / nT >= 0.85)
		{
		tout := 0
		for i, p in NfSP.tout
			tout += NfLum(cx + p[1], cy + p[2])
		tout := tout / NfSP.tout.Length()
		sadd := (m * 0.5 > 20) ? m * 0.5 : 20
		if (sadd > 40)
			sadd := 40
		if ((tout >= 50 and m <= 0.70 * tout) or (tout >= 15 and m <= 0.5 * tout))
			{
			side := 0
			for i, p in NfSP.side
				if (NfLum(cx + p[1], cy + p[2]) >= m + sadd)
					side += 1
			corn := 0
			for i, p in NfSP.corn
				if (NfLum(cx + p[1], cy + p[2]) <= 110)
					corn += 1
			if (side >= 4 and corn >= 3)
				{
				gl := 0
				for i, p in NfSP.glyph
					if (NfLum(cx + p[1], cy + p[2]) >= m + 30)
						gl += 1
				if (gl >= 4)
					{
					strong := (m <= 0.55 * tout or (side >= 5 and m <= 0.70 * tout))
					return "BLACK"
					}
				}
			}
		}
	return ""
}

NfPx(x, y) {
	global pNoteBits, NoteW, NoteH
	xx := Round(x)
	yy := Round(y)
	if (xx < 0)
		xx := 0
	if (xx > NoteW - 1)
		xx := NoteW - 1
	if (yy < 0)
		yy := 0
	if (yy > NoteH - 1)
		yy := NoteH - 1
	return NumGet(pNoteBits + 0, ((yy * NoteW) + xx) * 4, "UInt")
}

NfLum(x, y) {
	v := NfPx(x, y)
	return ((v & 0xFF) + ((v >> 8) & 0xFF) + ((v >> 16) & 0xFF)) / 3
}

NfIsGreen(x, y) {
	v := NfPx(x, y)
	pb := v & 0xFF, pg := (v >> 8) & 0xFF, pr := (v >> 16) & 0xFF
	return (pg >= 110 and pg - pr >= 60 and pg - pb >= 15) ? 1 : 0
}

NfBuildPts(R) {
	global NfSP, NfSPR
	NfSPR := R
	NfSP := {disc: [], edge: [], sq: [], sqo: [], tri: [], side: [], corn: [], tout: [], glyph: []}
	yy := -0.8
	while (yy <= 0.81)
		{
		xx := -0.8
		while (xx <= 0.81)
			{
			if (xx * xx + yy * yy <= 0.7225 and Abs(xx) > 0.12)
				NfSP.disc.Push([xx * R, yy * R])
			xx += 0.2
			}
		yy += 0.2
		}
	a := 0
	while (a < 8)
		{
		NfSP.edge.Push([1.12 * R * Cos(a * 0.7853981634), 1.12 * R * Sin(a * 0.7853981634)])
		a++
		}
	yy := -0.75
	while (yy <= 0.76)
		{
		xx := -0.75
		while (xx <= 0.76)
			{
			if (Abs(xx) > 0.15)
				NfSP.sq.Push([xx * R, yy * R])
			xx += 0.25
			}
		yy += 0.25
		}
	v := -0.9
	while (v <= 0.91)
		{
		NfSP.sqo.Push([-1.25 * R, v * R]), NfSP.sqo.Push([1.25 * R, v * R]), NfSP.sqo.Push([v * R, -1.25 * R]), NfSP.sqo.Push([v * R, 1.25 * R])
		v += 0.3
		}
	yy := -0.5
	while (yy <= 0.81)
		{
		hw := 0.65 + 0.5 * yy
		if (hw < 0.05)
			hw := 0.05
		xx := -1.0
		while (xx <= 1.01)
			{
			if (Abs(xx) <= hw - 0.2 and Abs(xx) > 0.15)
				NfSP.tri.Push([xx * R, yy * R])
			xx += 0.2
			}
		yy += 0.2
		}
	for i, yv in [-0.6, -0.35, -0.1]
		{
		hw := 0.65 + 0.5 * yv
		NfSP.side.Push([-(hw + 0.25) * R, yv * R]), NfSP.side.Push([(hw + 0.25) * R, yv * R])
		}
	NfSP.corn := [[-0.65 * R, 0.55 * R], [0.65 * R, 0.55 * R], [-0.45 * R, 0.7 * R], [0.45 * R, 0.7 * R]]
	NfSP.glyph := [[0, -0.40 * R], [0, -0.25 * R], [0, -0.10 * R], [0, 0.05 * R], [0, 0.20 * R], [0, 0.50 * R]
		, [-0.05 * R, -0.20 * R], [0.05 * R, -0.20 * R], [-0.05 * R, 0.10 * R], [0.05 * R, 0.10 * R]]
	NfSP.tout := [[-0.8 * R, -0.85 * R], [0.8 * R, -0.85 * R], [-1.1 * R, -0.5 * R], [1.1 * R, -0.5 * R], [-1.25 * R, 0], [1.25 * R, 0], [-0.45 * R, -1.05 * R], [0.45 * R, -1.05 * R]]
}

NoiseZoneIcons() {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft, WindowHeight, WindowWidth
	global NoiseZWx, NoiseZGx, NoiseZKx, NfIconN, pNfIconHist, NfNativeReady, NfHist, NfHistW, NfHPrm, NfHistBuf, NfHPrmBuf
	NoiseZWx := -1
	NoiseZGx := -1
	NoiseZKx := -1
	NfIconN := 0
	if (!pCaptureBits or CaptureW < 200 or CaptureH < 12)
		return false
	if (!NfNativeReady)
		NfNativeInit()
	w := CaptureW
	if (NfHistW != w)
		{
		NfHistW := w
		VarSetCapacity(NfHistBuf, w * 6 * 4, 0)
		NfHist := &NfHistBuf
		VarSetCapacity(NfHPrmBuf, 24, 0)
		NfHPrm := &NfHPrmBuf
		}
	D := WindowHeight * 0.018
	minrun := Round(D * 0.25)
	if (minrun < 5)
		minrun := 5
	NfZoneHist(w, 0, CaptureH // 3, minrun)
	cand := []
	sumw := 0
	x := 0
	st := -1
	while (x <= w and cand.Length() < 4)
		{
		on := false
		if (x < w)
			on := (NumGet(NfHist + 0, (3 * w + x) * 4, "Int") + NumGet(NfHist + 0, (4 * w + x) * 4, "Int") + NumGet(NfHist + 0, (5 * w + x) * 4, "Int")) > 0
		if (on and st < 0)
			st := x
		else if (!on and st >= 0)
			{
			wid := x - st
			if (wid >= D * 0.45 and wid <= D * 1.7)
				{
				cand.Push([st, x - 1, -1])
				sumw += wid
				}
			st := -1
			}
		x++
		}
	if (cand.Length() < 2)
		return false
	for i, c in cand
		{
		y := CaptureH - 1
		while (y >= 0)
			{
			run := 0
			best := 0
			off := (y * w + c[1]) * 4
			k := c[1]
			while (k <= c[2])
				{
				px := NumGet(pCaptureBits + 0, off, "UInt")
				if (((px >> 16) & 0xFF) >= 200 and ((px >> 8) & 0xFF) >= 200 and (px & 0xFF) >= 200)
					{
					run += 1
					if (run > best)
						best := run
					}
				else
					run := 0
				off += 4
				k++
				}
			if (best >= minrun)
				break
			y--
			}
		c[3] := y
		}
	ybot := -1
	for i, c in cand
		{
		if (c[3] < 4)
			continue
		agree := 0
		for j, d in cand
			if (j != i and d[3] >= 0 and Abs(d[3] - c[3]) <= 3)
				agree += 1
		if (agree >= 1 and c[3] > ybot)
			ybot := c[3]
		}
	if (ybot < 4)
		return false
	rpb := Round(1.1 * (sumw / cand.Length()) / 3)
	if (rpb < 1)
		rpb := 1
	y0 := ybot - (3 * rpb) + 1
	if (y0 < 0)
		y0 := 0
	NfZoneHist(w, y0, rpb, minrun)
	for i, c in cand
		{
		if (c[3] < 4 or Abs(c[3] - ybot) > 3)
			continue
		cT := 0
		cM := 0
		cB := 0
		k := c[1]
		while (k <= c[2])
			{
			cT += NumGet(NfHist + 0, k * 4, "Int")
			cM += NumGet(NfHist + 0, (w + k) * 4, "Int")
			cB += NumGet(NfHist + 0, (2 * w + k) * 4, "Int")
			k++
			}
		cmax := (cT > cM) ? cT : cM
		if (cB > cmax)
			cmax := cB
		cmin := (cT < cM) ? cT : cM
		if (cB < cmin)
			cmin := cB
		if (cmax < 1)
			continue
		kind := ""
		if (cT <= 0.45 * cB)
			kind := "TRI"
		else if (cmin >= 0.75 * cmax)
			kind := "SQ"
		else if (cT >= 0.35 * cM and cT <= 0.75 * cM and cB >= 0.45 * cM and cB <= 0.90 * cM)
			kind := "CIR"
		cx := Round(FishBarLeft + (c[1] + c[2]) / 2)
		sep := WindowWidth * 0.035
		if ((NoiseZWx >= 0 and Abs(cx - NoiseZWx) < sep) or (NoiseZGx >= 0 and Abs(cx - NoiseZGx) < sep) or (NoiseZKx >= 0 and Abs(cx - NoiseZKx) < sep))
			continue
		if (kind = "SQ" and NoiseZWx < 0)
			NoiseZWx := cx
		else if (kind = "CIR" and NoiseZGx < 0)
			NoiseZGx := cx
		else if (kind = "TRI" and NoiseZKx < 0)
			NoiseZKx := cx
		}
	NfIconN := (NoiseZWx >= 0) + (NoiseZGx >= 0) + (NoiseZKx >= 0)
	return (NfIconN >= 2)
}

NfZoneHist(w, y0, rpb, minrun) {
	global pCaptureBits, CaptureH, pNfIconHist, NfHist, NfHPrm
	DllCall("RtlZeroMemory", "Ptr", NfHist, "Ptr", w * 6 * 4)
	NumPut(200, NfHPrm + 0, 0, "Int"), NumPut(minrun, NfHPrm + 0, 4, "Int"), NumPut(y0, NfHPrm + 0, 8, "Int"), NumPut(rpb, NfHPrm + 0, 12, "Int"), NumPut(NfHist, NfHPrm + 0, 16, "Int64")
	if (pNfIconHist)
		DllCall(pNfIconHist, "Ptr", pCaptureBits, "Int", w, "Int", CaptureH, "Ptr", NfHPrm)
	else
		NfIconHistAhk(pCaptureBits, w, CaptureH, NfHPrm)
}


HalibutCircleX() {
	global QpcFreq, HaliLastX, HaliLastT
	DllCall("QueryPerformanceCounter", "Int64*", hnow)
	hx := HalibutFindCircle()
	if (hx >= 0)
		{
		HaliLastX := hx
		HaliLastT := hnow
		return hx
		}
	if (HaliLastT and ((hnow - HaliLastT) / QpcFreq) < 0.15)
		return HaliLastX
	HaliLastT := 0
	return -1
}

HalibutBlue(px) {
	b := px & 0xFF, g := (px >> 8) & 0xFF, r := (px >> 16) & 0xFF
	return (b >= 90 and b - r >= 45 and b - g >= 45 and r <= 90 and g <= 90)
}

HalibutFindCircle() {
	global pNoteBits, NoteW, NoteH, FishBarLeft, WindowHeight
	if (!pNoteBits or NoteH < 20 or NoteW < 20)
		return -1
	D := WindowHeight * 0.040
	gapMax := Round(D * 0.3)
	for ri, fr in [0.55, 0.45, 0.65]
		{
		p := pNoteBits + (Round(NoteH * fr) * NoteW * 4)
		runS := -1
		runE := -1
		x := 0
		while (x < NoteW + gapMax + 2)
			{
			if (x < NoteW and HalibutBlue(NumGet(p + 0, x * 4, "UInt")))
				{
				if (runS < 0)
					runS := x
				runE := x
				}
			else if (runS >= 0 and (x - runE > gapMax))
				{
				w := runE - runS + 1
				if (w >= D * 0.35 and w <= D * 1.5)
					{
					cx := HalibutVerify(runS, runE, D)
					if (cx >= 0)
						return FishBarLeft + cx
					}
				runS := -1
				}
			x += 2
			}
		}
	return -1
}

HalibutVerify(s, e, D) {
	global pNoteBits, NoteW, NoteH
	x0 := s - Round(D * 0.3)
	x1 := e + Round(D * 0.3)
	if (x0 < 0)
		x0 := 0
	if (x1 > NoteW - 1)
		x1 := NoteW - 1
	n := 0, minX := 99999, maxX := -1, minY := 99999, maxY := -1
	y := 0
	while (y < NoteH)
		{
		p := pNoteBits + (y * NoteW * 4)
		x := x0
		while (x <= x1)
			{
			if (HalibutBlue(NumGet(p + 0, x * 4, "UInt")))
				{
				n++
				if (x < minX)
					minX := x
				if (x > maxX)
					maxX := x
				if (y < minY)
					minY := y
				maxY := y
				}
			x += 2
			}
		y += 2
		}
	if (n < 4)
		return -1
	w := maxX - minX + 2
	h := maxY - minY + 2
	if (w < D * 0.45 or w > D * 1.4 or h < D * 0.45 or h > D * 1.4)
		return -1
	if (Abs(w - h) > 0.3 * ((w > h) ? w : h))
		return -1
	if ((n * 4) / (0.7854 * w * h) < 0.6)
		return -1
	cy := (minY + maxY) / 2
	if (cy < NoteH * 0.3 or cy > NoteH * 0.8 or maxY >= NoteH - 3)
		return -1
	return (minX + maxX) / 2
}

NoiseGimmickTarget() {
	global QpcFreq, NoiseZoneTgt, NoiseZoneT, NoiseZoneKind
	global NoiseZScanT, NoiseZWx, NoiseZGx, NoiseZKx, NoiseZOK, NoiseZFreshT
	global NoisePendKind, NoisePendT, NoiseZPrevOK, NoiseOnZoneN
	global WindowWidth, NfIconN, NfCW, NfCG, NfCK, NfPW, NfPG, NfPK, NfGoneN
	DllCall("QueryPerformanceCounter", "Int64*", gnow)
	gk := NoiseWarnKind()
	seq := (NoisePendT > 0 and ((gnow - NoisePendT) / QpcFreq) < 2.0)
	if (gk != "")
		{
		if (gk != "BLACK")
			{
			NoisePendKind := gk
			NoisePendT := gnow
			}
		else if (NoisePendKind = "" or NoisePendKind = "BLACK" or !seq)
			{
			NoisePendKind := "BLACK"
			NoisePendT := gnow
			}
		}
	pend := (NoisePendT > 0 and ((gnow - NoisePendT) / QpcFreq) < 2.20)
	zgone := false
	gint := 1.00
	if (pend or NoiseZoneTgt >= 0)
		gint := 0.15
	if (NoiseZScanT < 1 or ((gnow - NoiseZScanT) / QpcFreq) >= gint)
		{
		NoiseZScanT := gnow
		NoiseZoneIcons()
		tolX := WindowWidth * 0.015
		one := (NfIconN = 3)
		NfCW := (NoiseZWx >= 0 and (one or (NfPW >= 0 and Abs(NoiseZWx - NfPW) <= tolX))) ? NoiseZWx : -1
		NfCG := (NoiseZGx >= 0 and (one or (NfPG >= 0 and Abs(NoiseZGx - NfPG) <= tolX))) ? NoiseZGx : -1
		NfCK := (NoiseZKx >= 0 and (one or (NfPK >= 0 and Abs(NoiseZKx - NfPK) <= tolX))) ? NoiseZKx : -1
		NfPW := NoiseZWx
		NfPG := NoiseZGx
		NfPK := NoiseZKx
		if (NfIconN >= 2)
			{
			NoiseZFreshT := gnow
			NfGoneN := 0
			}
		else if (NoiseZoneTgt >= 0 and ((gnow - NoiseZoneT) / QpcFreq) >= 1.2)
			{
			NfGoneN := NfGoneN + 1
			if (NfGoneN >= 2)
				zgone := true
			}
		}
	NoiseZPrevOK := NoiseZOK
	NoiseZOK := (NoiseZFreshT > 0 and ((gnow - NoiseZFreshT) / QpcFreq) < 0.60)
	if (NoiseZoneTgt >= 0)
		{
		zage := (gnow - NoiseZoneT) / QpcFreq
		zgap := (NoiseZFreshT > 0) ? ((gnow - NoiseZFreshT) / QpcFreq) : 99
		if (!zgone and zage < 1.85 and zgap < 1.00)
			return NoiseZoneTgt
		if (!zgone and zage < 4.00 and NoiseZOK)
			return NoiseZoneTgt
		NoiseZoneTgt := -1
		NoiseZoneKind := ""
		NoisePendKind := ""
		NoisePendT := 0
		}
	if (!pend or !NoiseZOK)
		return -1
	gz := -1
	if (NoisePendKind = "WHITE")
		gz := NfCW
	else if (NoisePendKind = "GREEN")
		gz := NfCG
	else if (NoisePendKind = "BLACK")
		gz := NfCK
	if (gz < 0)
		return -1
	NoiseZoneTgt := gz
	NoiseZoneT := gnow
	NfGoneN := 0
	NoiseZoneKind := NoisePendKind
	NoisePendT := 0
	return gz
}
PinionPlan(fishX, noteX, ByRef isNote) {
	global RunLeft, RunWidth, WindowWidth, WindowHeight, QpcFreq, NoteBias
	global NoteLockY, NoteH, NoteFresh, NoteAllN
	global PnState, PnImpactAt, PnCoverX, PnNoteX, PnFall, PnFallN, PnPrevY, PnPrevT, PnPrevX, PnProg, PnWhy
	global PnRes, PnGlueAt, PnGlueLo, PnGlueHi, PnAwayAt, PnTwoN, PnResBlockUntil
	global PnSeenY, PnSeenAt, PnLandAt, PnLeaveAt, PnGone, NoteMissAt, NoteAllX, NoteAllY, NoteOriginX, PnFlashAt, BfPnVL, BfPnVR
	global PnDrain, PnDrainT, PnDrainP, BfPnV
	isNote := false
	DllCall("QueryPerformanceCounter", "Int64*", pnNow)
	p := PinProgress()
	; a note landing flashes the progress bar (it ramps up to full over a few frames): real
	;   progress never jumps up like that, so a rise of more than 12 % is ignored for 0.6 s
	if (p >= 0 and PnProg >= 0 and p - PnProg > 0.12)
		{
		if (!PnFlashAt)
			PnFlashAt := pnNow
		if ((pnNow - PnFlashAt) < 0.6 * QpcFreq)
			p := -1
		}
	else if (p >= 0)
		PnFlashAt := 0
	if (p >= 0)
		PnProg := p
	if (RunWidth <= 0)
		return fishX
	halfW := RunWidth / 2
	barC := RunLeft + halfW
	; how fast progress really drains while the fish is outside the bar, measured this fight over
	;   0.25 s or more (recorded: 11-13 %/s; the planner used to assume 9.2 %/s and took notes
	;   that left too little progress)
	if (PnProg >= 0 and fishX >= 0 and Abs(fishX - barC) > halfW)
		{
		if (!PnDrainT)
			PnDrainT := pnNow, PnDrainP := PnProg
		else if ((pnNow - PnDrainT) >= 0.25 * QpcFreq)
			{
			r := (PnDrainP - PnProg) / ((pnNow - PnDrainT) / QpcFreq)
			if (r > 0.02 and r < 0.40)
				PnDrain := (PnDrain > 0) ? PnDrain * 0.8 + r * 0.2 : r
			PnDrainT := pnNow, PnDrainP := PnProg
			}
		}
	else
		PnDrainT := 0
	margin := RunWidth * 0.30
	if (margin < 14)
		margin := 14
	reach := halfW - margin
	if (reach < 4)
		reach := 4
	if (fishX >= 0)
		{
		if (Abs(fishX - barC) <= WindowWidth * 0.010)
			{
			if (!PnGlueAt)
				{
				PnGlueAt := pnNow
				PnGlueLo := barC
				PnGlueHi := barC
				}
			if (barC < PnGlueLo)
				PnGlueLo := barC
			if (barC > PnGlueHi)
				PnGlueHi := barC
			}
		else
			PnGlueAt := 0
		if (Abs(fishX - barC) > WindowWidth * 0.06)
			{
			if (!PnAwayAt)
				PnAwayAt := pnNow
			}
		else
			PnAwayAt := 0
		}
	if (NoteFresh)
		{
		vDrop := (PnFallN >= 3 and PnFall > 0) ? PnFall : (WindowHeight * 0.60)
		twoOk := (NoteAllN >= 2)
		if (twoOk and fishX >= 0)
			{
			twoI := 1
			while (twoI <= NoteAllN)
				{
				if (NoteAllY[twoI] >= NoteH - WindowHeight * 0.07 and Abs((NoteOriginX + NoteAllX[twoI]) - fishX) <= WindowWidth * 0.02)
					twoOk := false
				twoI++
				}
			}
		PnTwoN := twoOk ? (PnTwoN + 1) : 0
		if ((PnState = 1 or PnRes) and PnNoteX >= 0)
			{
			if (!NoteMissAt and NoteLockY >= 0 and noteX >= 0 and Abs(noteX - PnNoteX) <= 60 and NoteLockY > PnSeenY)
				{
				PnGone := false
				PnSeenY := NoteLockY
				PnSeenAt := pnNow
				PnPrevY := NoteLockY
				PnPrevT := pnNow
				PnPrevX := noteX
				PnLandAt := pnNow + Round(((NoteH - NoteLockY) / vDrop) * QpcFreq)
				PnLeaveAt := PnLandAt + Round(0.08 * QpcFreq)
				landAt := PnLandAt + Round(0.15 * QpcFreq)
				if (landAt > PnImpactAt)
					PnImpactAt := landAt
				}
			else if (NoteMissAt or noteX < 0 or Abs(noteX - PnNoteX) > 60 or NoteLockY < PnSeenY or (pnNow - PnSeenAt) >= 0.06 * QpcFreq)
				PnGone := true
			}
		}
	if (!PnRes)
		{
		if (PnGlueAt and ((pnNow - PnGlueAt) / QpcFreq) >= 0.30 and (PnGlueHi - PnGlueLo) >= WindowWidth * 0.08)
			PnRes := 1
		else if (PnTwoN >= 3 and fishX >= 0 and Abs(fishX - barC) <= WindowWidth * 0.03 and pnNow >= PnResBlockUntil)
			PnRes := 1
		if (PnRes)
			{
			PnState := 0
			PnNoteX := -1
			PnGone := false
			}
		}
	else if (PnAwayAt and ((pnNow - PnAwayAt) / QpcFreq) >= 0.25)
		{
		PnRes := 0
		PnGlueAt := 0
		PnTwoN := 0
		PnNoteX := -1
		PnGone := false
		PnResBlockUntil := pnNow + Round(1.5 * QpcFreq)
		}
	if (PnRes)
		{
		if (noteX >= 0)
			{
			if (NoteFresh and !NoteMissAt and NoteLockY >= 0 and (PnNoteX < 0 or Abs(noteX - PnNoteX) > 60 or NoteLockY < PnSeenY))
				{
				PnNoteX := noteX
				PnSeenY := NoteLockY
				PnSeenAt := pnNow
				PnLandAt := pnNow + Round(((NoteH - NoteLockY) / vDrop) * QpcFreq)
				PnLeaveAt := PnLandAt + Round(0.08 * QpcFreq)
				PnGone := false
				}
			if (!PnGone or pnNow < PnLeaveAt)
				{
				isNote := true
				PnWhy := "resonance: note"
				return noteX
				}
			PnWhy := "resonance: no note"
			return (fishX >= 0) ? fishX : barC
			}
		PnNoteX := -1
		PnGone := false
		PnWhy := "resonance: no note"
		return (fishX >= 0) ? fishX : barC
		}
	if (PnState = 1)
		{
		if (pnNow >= PnImpactAt or (PnGone and pnNow >= PnLeaveAt))
			PnState := 0
		else
			{
			if (fishX >= 0)
				{
				if (fishX >= PnNoteX - reach and fishX <= PnNoteX + reach)
					PnCoverX := fishX
				else
					PnCoverX := PnNoteX
				}
			isNote := (PnCoverX != fishX and Abs(barC - PnCoverX) <= NoteHoldZone(RunWidth))
			PnWhy := "hold"
			return PnCoverX
			}
		}
	if (noteX < 0 or NoteBias <= 0)
		{
		PnWhy := "no note"
		return BfPnPark(fishX)
		}
	if (NoteFresh and NoteLockY >= 0 and !(NoteMissAt and Abs(noteX - PnNoteX) <= 60 and pnNow >= PnLeaveAt))
		{
		if (PnPrevT and Abs(noteX - PnPrevX) <= 60 and NoteLockY > PnPrevY)
			{
			dtS := (pnNow - PnPrevT) / QpcFreq
			if (dtS > 0.02 and dtS < 0.4)
				{
				v := (NoteLockY - PnPrevY) / dtS
				if (v < WindowHeight * 0.45)
					v := WindowHeight * 0.45
				if (v > WindowHeight * 0.80)
					v := WindowHeight * 0.80
				PnFall := (PnFall > 0) ? (PnFall * 0.8 + v * 0.2) : v
				PnFallN := PnFallN + 1
				}
			}
		PnPrevY := NoteLockY
		PnPrevT := pnNow
		PnPrevX := noteX
		}
	if (NoteLockY < 0 or !PnPrevT)
		return fishX
	vFall := (PnFallN >= 3 and PnFall > 0) ? PnFall : (WindowHeight * 0.60)
	tti := (NoteH - NoteLockY) / vFall - ((pnNow - PnPrevT) / QpcFreq)
	if (tti < -0.05)
		{
		PnWhy := "no note"
		return fishX
		}
	if (fishX >= 0 and fishX >= noteX - reach and fishX <= noteX + reach)
		cover := fishX
	else
		cover := noteX
	; ---- when to leave the fish for this note: as late as possible and still in time ----
	;   T_land    the note lands in tti seconds (its height and measured fall speed)
	;   d         how far the bar's EDGE must travel: the bar catches a note along its width,
	;             so d = |note - bar centre| - (half the bar - a 10 % margin), never below 0
	;   turn      if the bar is moving away from the note, it first has to stop:
	;             + v_away / a seconds and + v_away^2 / (2a) px
	;   t_move    accelerate then brake (a, top speed v): d <= v^2/a: 2 * sqrt(d/a),
	;             else d/v + v/a
	;   leave at  T_land - (turn + t_move + 0.10 s reaction + 0.12 s margin); until then the bar
	;             stays on the fish. More time than that left: "wait". Less than it needs: the
	;             note cannot be reached ("too far").
	;   a = 0.8 window widths/s^2 (recorded: ~400 px/s stopped in 0.25 s on a 1920 window);
	;   v = the fastest the bar has really moved this fight (at least 22 % of the window a second).
	vBar := Max(WindowWidth * 0.22, Min(WindowWidth * 0.40, Max(BfPnVL, BfPnVR) * 0.9))
	aBar := WindowWidth * 0.8
	gapN := cover - barC
	dEdge := Max(0, Abs(gapN) - (halfW - RunWidth * 0.10))
	vTo := BfPnV * ((gapN >= 0) ? 1 : -1)
	tTurn := 0
	if (vTo < 0)
		tTurn := -vTo / aBar, dEdge := dEdge + (vTo * vTo) / (2 * aBar)
	tMove := (dEdge <= vBar * vBar / aBar) ? 2 * Sqrt(dEdge / aBar) : dEdge / vBar + vBar / aBar
	; the margin learns: a note lost while the bar was going for it adds to it, caught ones take
	;   a little off (BfPnNotes)
	tNeed := tTurn + tMove + 0.10 + BfPnMarginGet()
	; a perfect catch with Pinions is every note caught (the wiki), not the fish kept in the bar:
	;   a note that's only reachable without the safety margin is still gone for while there's
	;   progress in hand (30 %+, or progress unknown)
	pnSpare := (PnProg < 0 or PnProg >= 0.30)
	if (tNeed > tti + 0.05 and !(pnSpare and tNeed - BfPnMarginGet() <= tti + 0.05))
		{
		PnWhy := "skip: too far"
		return fishX
		}
	; Note priority 100 (default) = every note: no note is given up to save progress. Below 100,
	;   a note that would leave too little progress (measured drain while away) is let go.
	if (NoteBias < 100 and fishX >= 0 and cover != fishX)
		{
		tOff := tti + Abs(cover - fishX) / vBar + 0.10
		floor := 0.12 + (100 - NoteBias) * 0.005
		if (PnProg >= 0)
			{
			drain := (PnDrain > 0) ? Max(0.08, Min(0.30, PnDrain)) : 0.12
			if (PnProg - drain * tOff < floor)
				{
				PnWhy := "skip: progress " . Round(PnProg * 100) . "%"
				return fishX
				}
			}
		else if (tOff > 1.6)
			{
			PnWhy := "skip: progress unknown"
			return fishX
			}
		}
	; with 30 %+ progress in hand the bar goes with the note as soon as it is seen (it stays on the
	;   fish only while the fish keeps the note well inside the bar): the recordings showed notes
	;   appearing already inside the bar, the bar "waiting" on the fish for a second, the fish
	;   dragging it away and the late dash missing by 50-120 px
	if (!pnSpare and tti > tNeed + 0.04)
		{
		PnWhy := "wait " . Round(tti - tNeed, 1) . "s"
		return fishX
		}
	PnState := 1
	PnNoteX := noteX
	PnCoverX := cover
	PnSeenY := NoteLockY
	PnSeenAt := PnPrevT
	PnGone := false
	PnLandAt := pnNow + Round(tti * QpcFreq)
	PnLeaveAt := PnLandAt + Round(0.08 * QpcFreq)
	PnImpactAt := PnLandAt + Round(0.15 * QpcFreq)
	isNote := (cover != fishX and Abs(barC - cover) <= NoteHoldZone(RunWidth))
	PnWhy := "go " . Round(Abs(cover - barC)) . "px"
	return cover
}

; ---- Pinions Aria: which notes were caught and which were lost --------------------------------
; A note that lands in the bar flashes the progress bar (PnFlashAt); a lost one does not. A note
;   that was low (lowest 18 % of the note area) and is gone next scan has landed; a flash within
;   0.7 s of a landing = caught, none = lost. A flash with no landing seen still counts a caught
;   note. Lost notes the bar was going for push the departure margin up by 0.03 s (at most
;   0.30 s); every caught note takes 0.004 s off (not below 0.08 s). Per fight: BfPnLand landed,
;   BfPnCatch caught - in the log, the recording, the self-tune score and the community stats.
BfPnNotes() {
	global NoteFresh, NoteAllN, NoteAllX, NoteAllY, NoteH, PnFlashAt, PnWhy, QpcFreq
	global BfPnLand, BfPnCatch, BfPnPend, BfPnPrev, BfPnFlashSeen, BfPnMargin
	global BfWatch, BfPnCovX, BfPnCovT, BfPnSpares, NoteOriginX, RunLeft, RunWidth, PnProg, BfPnMinProg
	DllCall("QueryPerformanceCounter", "Int64*", now)
	if (!IsObject(BfPnPend))
		BfPnPend := [], BfPnPrev := []
	if (PnProg >= 0 and !PnFlashAt and (BfPnMinProg < 0 or PnProg < BfPnMinProg))
		BfPnMinProg := PnProg
	if (NoteFresh)
		{
		cur := []
		Loop, % NoteAllN
			cur.Push([NoteAllX[A_Index], NoteAllY[A_Index]])
		; watching: when the bar first got under the lowest note (how early the player gets there)
		if (BfWatch and RunWidth > 0)
			{
			lo := 0
			for j, c in cur
				if (!lo or c[2] > cur[lo][2])
					lo := j
			if (lo)
				{
				nx := NoteOriginX + cur[lo][1]
				if (Abs(nx - BfPnCovX) > 55)
					BfPnCovX := nx, BfPnCovT := 0
				if (!BfPnCovT and Abs(nx - (RunLeft + RunWidth / 2)) <= RunWidth / 2)
					BfPnCovT := now
				}
			}
		for i, pv in BfPnPrev
			{
			if (pv[2] < NoteH * 0.82)
				continue
			still := false
			for j, c in cur
				if (Abs(c[1] - pv[1]) <= 55 and c[2] >= pv[2] - 12)
					still := true
			if (!still)
				{
				BfPnPend.Push({t: now, going: (InStr(PnWhy, "go ") = 1 or InStr(PnWhy, "resonance: note"))
					, spare: (BfWatch and BfPnCovT and Abs(NoteOriginX + pv[1] - BfPnCovX) <= 55) ? (now - BfPnCovT) / QpcFreq : -1})
				BfPnCovT := 0, BfPnCovX := -999
				}
			}
		BfPnPrev := cur
		}
	if (PnFlashAt and PnFlashAt != BfPnFlashSeen)
		{
		BfPnFlashSeen := PnFlashAt
		BfPnCatch++
		e := BfPnPend.MaxIndex() ? BfPnPend.RemoveAt(1) : ""
		BfPnLand++
		if (BfWatch)
			{
			; your caught note: how long before it landed the bar was under it
			if (IsObject(e) and e.spare >= 0 and e.spare < 2)
				BfPnSpares.Push(e.spare)
			}
		else
			BfPnMarginLearn(-0.004)
		}
	while (BfPnPend.MaxIndex() and (now - BfPnPend[1].t) > 0.7 * QpcFreq)
		{
		e := BfPnPend.RemoveAt(1)
		BfPnLand++
		BfLog("Pinions: note lost" . (e.going ? " (the bar was going for it)" : ""))
		if (e.going and !BfWatch)
			BfPnMarginLearn(0.03)
		}
}

; the departure margin (seconds), kept between fights and runs in Tuning.ini
BfPnMarginGet() {
	global BfPnMargin, DataDir
	if (BfPnMargin = "")
		{
		IniRead, BfPnMargin, %DataDir%\Tuning.ini, pinions, Margin, 0.12
		if BfPnMargin is not number
			BfPnMargin := 0.12
		}
	return BfPnMargin
}

BfPnMarginLearn(d) {
	global BfPnMargin
	BfPnMargin := Round(Max(0.08, Min(0.30, BfPnMarginGet() + d)), 3)
}

; at the end of a Pinions fight: what is still waiting counts as lost; the log line and the margin
BfPnFightEnd() {
	global BfPnLand, BfPnCatch, BfPnPend, BfPnMargin, DataDir, BfPnMinProg
	if (IsObject(BfPnPend))
		BfPnLand += BfPnPend.MaxIndex() ? BfPnPend.MaxIndex() : 0
	BfPnPend := []
	if (BfPnLand > 0)
		BfLog("Pinions: notes caught " . BfPnCatch . " of " . BfPnLand . " (" . (BfPnLand - BfPnCatch) . " lost), lowest progress " . ((BfPnMinProg >= 0) ? Round(BfPnMinProg * 100) . "%" : "?") . ", departure margin " . BfPnMarginGet() . " s")
	IniWrite, % BfPnMarginGet(), %DataDir%\Tuning.ini, pinions, Margin
}

; ---- Watch and learn ---------------------------------------------------------------------------
; tray menu > Watch and learn: fishing goes on as usual (cast, shake, catch reading) but the fight
;   is yours. Each fight is a lesson: your time on the fish against BlueFisch's own on that rod,
;   and on Pinions Aria how early you get under the notes you catch (that becomes BlueFisch's
;   departure margin, once 3 such notes are in). With community stats on, the fight's recording
;   goes to the Lessons tab so the steering can be tuned from how you play.

; ---- modes: Fishing (Rod / Spear / Harpoon), Auto Appraise, Watch & Learn - one at a time ------
; The menu next to Start picks the mode; Start (and the Start/Stop key) then runs that mode and
;   only that one. Auto Appraise never starts fishing; Watch & Learn starts its own run (casting
;   and shaking, the fights left to you). The panel shows the selected mode.
BfModeMenuShow:
Menu, BfModes, Add
Menu, BfModes, DeleteAll
Menu, BfModes, Add, 🎣  Fishing  (Rod / Spear / Harpoon), BfModeFish
Menu, BfModes, Add, 🔎  Auto Appraise, ApStart
Menu, BfModes, Add, 👁  Watch && Learn, WlCardShow
Menu, BfModes, Add, 👥  Two Accounts  (two Roblox windows), BfModeDuo
Menu, BfModes, Check, % (BfMode = "appraise") ? "🔎  Auto Appraise" : (BfMode = "learn") ? "👁  Watch && Learn" : (BfMode = "duo") ? "👥  Two Accounts  (two Roblox windows)" : "🎣  Fishing  (Rod / Spear / Harpoon)"
Menu, BfModes, Show
return

BfModeFish:
BfModeNew := ""
gosub, BfModeSetL
return

BfModeDuo:
BfModeNew := "duo"
gosub, BfModeSetL
return

; switching mode stops whatever the old one was running (a label, not a function: it stops the
;   macro through ToggleMacro). Set BfModeNew first: gosub, BfModeSetL
BfModeSetL:
if (BfModeNew = BfMode)
	return
if (ApRunning)
	ApRunning := false
if (MacroRunning)
	gosub, ToggleMacro
BfWatch := false
Menu, Tray, Uncheck, Watch and learn (you play the fights)
BfModeWasDuo := (BfMode = "duo")
BfMode := BfModeNew
if (BfMode = "" or BfMode = "duo")
	McHide()
else
	McShow(BfMode)
; Two Accounts is fishing on two Roblox windows; remembered for next time
if (BfMode = "duo" or BfModeWasDuo)
	IniWrite, % (BfMode = "duo") ? 1 : 0, %SettingsFile%, GUI, TwoAccounts
if (BfMode = "duo")
	gosub, DuoExplainOnce
BfModeLabel()
BfModeName := (BfMode = "appraise") ? "Auto Appraise" : (BfMode = "learn") ? "Watch & Learn" : (BfMode = "duo") ? "Two Accounts" : "Fishing"
BfLog("Mode: " . BfModeName)
BfToast(BfModeName . " mode - " . StartStopKey . " starts it", "info", 4000)
return

; the config's Start button says what it will start
BfModeLabel() {
	global BfMode, ApRunning, BfWatch, MacroRunning
	if (BfMode = "appraise")
		t := ApRunning ? "⏹ Stop" : "▶ Appraise"
	else if (BfMode = "learn")
		t := (BfWatch and MacroRunning) ? "⏹ Stop" : "▶ Watch"
	else if (BfMode = "duo")
		t := MacroRunning ? "⏹ Stop" : "▶ Start ×2"
	else
		t := MacroRunning ? "⏹ Stop" : "▶ Start"
	GuiControl, 1:, StartStopDisplay, %t%
}

WlCardShow:
BfModeNew := "learn"
gosub, BfModeSetL
return

WlCardHide:
BfModeNew := ""
gosub, BfModeSetL
return

WlBtn:
if (BfMode != "learn")
	{
	BfModeNew := "learn"
	gosub, BfModeSetL
	}
if (BfWatch and MacroRunning)
	{
	gosub, ToggleMacro
	return
	}
gosub, ResolveRoblox
if (!RobloxHwnd)
	{
	BfToast("Roblox isn't open", "warn", 4000)
	return
	}
if (MacroRunning)
	gosub, ToggleMacro
BfWatch := true
Menu, Tray, Check, Watch and learn (you play the fights)
send {lbutton up}
PrecisionDown := false
BfLog("Watch and learn on")
WlCardState()
WinActivate, ahk_id %RobloxHwnd%
WinWaitActive, ahk_id %RobloxHwnd%, , 2
SetTimer, WlStartFishing, -300
return

WlStartFishing:
if (BfWatch and !MacroRunning)
	gosub, ToggleMacro
return

WlCardState(last := "") {
	global McMode, McLast, McStat, BfWatch
	BfModeLabel()
	if (McMode != "learn")
		return
	if (last != "")
		McLast := last
	McStat := BfWatch ? "Watching - you play the fights. F1 stops it." : ""
	McRender()
}

BfWatchToggle:
BfModeNew := (BfMode = "learn") ? "" : "learn"
gosub, BfModeSetL
return

BfWatchToggleOld:
BfWatch := !BfWatch
Menu, Tray, % BfWatch ? "Check" : "Uncheck", Watch and learn (you play the fights)
if (BfWatch)
	{
	send {lbutton up}
	PrecisionDown := false
	BfToast("Watch and learn: you play the fights, BlueFisch watches and learns", "info", 6000)
	}
else
	BfToast("Watch and learn off - BlueFisch steers again", "info", 4000)
BfLog("Watch and learn " . (BfWatch ? "on" : "off"))
WlCardState()
PnlKick()
return

; one frame of your fight: time on the fish (the same measure as BlueFisch's own)
BfWatchFrame(fishX) {
	global BfWatchN, BfWatchIn, RunLeft, RunWidth, BfTelFN, BfTelFIn
	if (BfWatchN = 0)
		Tip(7, "Current Task: Watching you play")
	if (fishX < 0 or RunWidth <= 8)
		return
	BfWatchN++, BfTelFN++
	if (Abs(fishX - (RunLeft + RunWidth / 2)) <= RunWidth / 2)
		BfWatchIn++, BfTelFIn++
}

BfWatchFightEnd() {
	global BfWatchN, BfWatchIn, BfRodName, BfRodEnch, DataDir, SpecialRod, BfPnLand, BfPnCatch, BfPnSpares, BfPnMargin, BfPnMinProg
	global BfTelOn, BfTelUrl, BfTelId, BfTelNick, BfVer, BfRec, ControlMode
	if (BfWatchN < 40)
		return
	you := Round(BfWatchIn * 100 / BfWatchN, 1)
	k := "rod_" . BfKey(BfRodName != "" ? BfRodName : "unknown")
	IniRead, hist, %DataDir%\Tuning.ini, %k%, Hist, %A_Space%
	mine := ""
	if (hist != "")
		{
		s := 0, n := 0
		for i, v in StrSplit(hist, ",")
			s += v, n++
		mine := n ? Round(s / n, 1) : ""
		}
	if (SpecialRod = "Pinions Aria" and BfPnLand > 0)
		msg := "Watched: you caught " . BfPnCatch . " of " . BfPnLand . " notes" . ((BfPnMinProg >= 0) ? ", progress never below " . Round(BfPnMinProg * 100) . "%" : "")
	else
		msg := "Watched: you kept the fish on the bar " . you . "%" . (mine != "" ? " (BlueFisch's own average on this rod: " . mine . "%)" : "")
	; Pinions: take your timing as the departure margin (the median of your caught notes' lead,
	;   less the 0.10 s the planner already allows for reacting)
	if (SpecialRod = "Pinions Aria" and IsObject(BfPnSpares) and BfPnSpares.MaxIndex() >= 3)
		{
		m := MedianOf(BfPnSpares)
		BfPnMargin := Round(Max(0.08, Min(0.30, m - 0.10)), 3)
		IniWrite, %BfPnMargin%, %DataDir%\Tuning.ini, pinions, Margin
		msg .= " - you get under a note " . Round(m, 2) . " s before it lands; departure margin now " . BfPnMargin . " s"
		}
	BfLog(msg)
	BfToast(msg, "ok", 6000)
	WlCardState(msg)
	; the lesson for the stats sheet (the recording as it is now, at most 45 KB)
	if (BfTelOn = 1 and BfTelUrl != "" and BfRec != "")
		BfTelPost(BfJson({kind: "lesson", v: BfVer, id: BfTelId, nick: BfTelNick, rod: BfRodName, ench: BfRodEnch, mode: SpecialRod
			, control: ControlMode, on: you, nl: BfPnLand, nc: BfPnCatch, csv: SubStr(BfRec, 1, 45000)}))
}

PinProgress() {
	global pCaptureBits, CaptureW, PnProgRow, PnPrmW, PnPrmWI, PnPrmP, PnPrmPI
	if (!pCaptureBits or PnProgRow < 4 or CaptureW < 40)
		return -1
	best := -1
	bestN := 0
	r := PnProgRow - 4
	while (r <= PnProgRow + 4)
		{
		p := pCaptureBits + (r * CaptureW * 4)
		ww := 0
		pw := 0
		i0 := PcFind(p, CaptureW, 4, PnPrmW)
		if (i0 >= 0)
			{
			i1 := PcFind(p + (i0 + 1) * 4, CaptureW - i0 - 1, 4, PnPrmWI)
			ww := (i1 < 0) ? (CaptureW - i0) : (i1 + 1)
			j0 := PcFind(p + (i0 + ww) * 4, CaptureW - i0 - ww, 4, PnPrmP)
			if (j0 >= 0 and j0 <= 6)
				{
				js := i0 + ww + j0
				j1 := PcFind(p + (js + 1) * 4, CaptureW - js - 1, 4, PnPrmPI)
				pw := (j1 < 0) ? (CaptureW - js) : (j1 + 1)
				}
			}
		else
			{
			j0 := PcFind(p, CaptureW, 4, PnPrmP)
			if (j0 >= 0)
				{
				j1 := PcFind(p + (j0 + 1) * 4, CaptureW - j0 - 1, 4, PnPrmPI)
				pw := (j1 < 0) ? (CaptureW - j0) : (j1 + 1)
				}
			}
		if (ww + pw > bestN)
			{
			bestN := ww + pw
			best := ww / (ww + pw)
			}
		r += 2
		}
	if (bestN < CaptureW * 0.15)
		return -1
	return best
}

NoteTarget() {
	global SpecialRod, RunLeft, RunWidth
	if (SpecialRod = "Noiseform")
		return NoiseGimmickTarget()
	if (SpecialRod = "Halibut Harpoon")
		return HalibutCircleX()
	if (SpecialRod != "Pinions Aria")
		return -1
	ref := (RunWidth > 0) ? RunLeft + (RunWidth / 2) : -1
	return NoteScan(ref)
}

FindBarRelative() {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft, BarScanRow
	global RunLeft, RunWidth, RelBarL, RelBarR, RelBarRow
	row := BarScanRow
	if (row < 0 or row >= CaptureH)
		row := CaptureH // 2
	rowOff := row * CaptureW * 4
	sum := 0
	mx := 0
	x := 0
	while (x < CaptureW)
		{
		px := NumGet(pCaptureBits + 0, rowOff + (x*4), "UInt")
		l := ((px & 0xFF) + ((px >> 8) & 0xFF) + ((px >> 16) & 0xFF)) // 3
		sum += l
		if (l > mx)
			mx := l
		x++
		}
	avg := sum // CaptureW
	thr := (mx - avg) * 35 // 100
	if (thr < 30)
		thr := 30
	thr += avg
	if (mx < thr)
		return false
	bestW := 0
	bestS := -1
	bestE := -1
	runS := -1
	runE := -1
	gap := 0
	x := 0
	while (x < CaptureW)
		{
		px := NumGet(pCaptureBits + 0, rowOff + (x*4), "UInt")
		l := ((px & 0xFF) + ((px >> 8) & 0xFF) + ((px >> 16) & 0xFF)) // 3
		if (l >= thr)
			{
			if (runS < 0)
				runS := x
			runE := x
			gap := 0
			}
		else if (runS >= 0)
			{
			gap++
			if (gap > 4)
				{
				if (runE - runS + 1 > bestW)
					{
					bestW := runE - runS + 1
					bestS := runS
					bestE := runE
					}
				runS := -1
				gap := 0
				}
			}
		x++
		}
	if (runS >= 0 and runE - runS + 1 > bestW)
		{
		bestW := runE - runS + 1
		bestS := runS
		bestE := runE
		}
	if (bestW < 8 or bestW > CaptureW * 0.6)
		return false
	RunLeft := FishBarLeft + bestS
	RunWidth := bestW
	RelBarL := bestS
	RelBarR := bestE
	RelBarRow := row
	return true
}

FindFishRelative() {
	global pCaptureBits, CaptureW, FishBarLeft, RelBarL, RelBarR, RelBarRow, LastFishX
	if (RelBarR - RelBarL < 20)
		return -1
	rowOff := RelBarRow * CaptureW * 4
	sumB := 0
	sumG := 0
	sumR := 0
	n := 0
	x := RelBarL
	while (x <= RelBarR)
		{
		px := NumGet(pCaptureBits + 0, rowOff + (x*4), "UInt")
		sumB += px & 0xFF
		sumG += (px >> 8) & 0xFF
		sumR += (px >> 16) & 0xFF
		n++
		x++
		}
	mB := sumB // n
	mG := sumG // n
	mR := sumR // n
	madSum := 0
	x := RelBarL
	while (x <= RelBarR)
		{
		px := NumGet(pCaptureBits + 0, rowOff + (x*4), "UInt")
		madSum += Abs((px & 0xFF) - mB) + Abs(((px >> 8) & 0xFF) - mG) + Abs(((px >> 16) & 0xFF) - mR)
		x++
		}
	thr := (madSum // n) * 3
	if (thr < 16)
		thr := 16
	bestScore := 0
	bestS := -1
	bestE := -1
	runS := -1
	runE := -1
	runSum := 0
	x := RelBarL
	while (x <= RelBarR)
		{
		px := NumGet(pCaptureBits + 0, rowOff + (x*4), "UInt")
		d := Abs((px & 0xFF) - mB) + Abs(((px >> 8) & 0xFF) - mG) + Abs(((px >> 16) & 0xFF) - mR)
		if (d >= thr)
			{
			if (runS < 0)
				{
				runS := x
				runSum := 0
				}
			runE := x
			runSum += d
			}
		else if (runS >= 0)
			{
			if (runE - runS + 1 <= 25 and runSum > bestScore)
				{
				bestScore := runSum
				bestS := runS
				bestE := runE
				}
			runS := -1
			}
		x++
		}
	if (runS >= 0 and runE - runS + 1 <= 25 and runSum > bestScore)
		{
		bestScore := runSum
		bestS := runS
		bestE := runE
		}
	if (bestS < 0)
		return -1
	fx := FishBarLeft + ((bestS + bestE) / 2)
	LastFishX := fx
	return fx
}

BarWPush(w) {
	global BarWRing, BarWMed
	if (!IsObject(BarWRing))
		BarWRing := []
	BarWRing.Push(w)
	if (BarWRing.MaxIndex() > 5)
		BarWRing.RemoveAt(1)
	n := BarWRing.MaxIndex()
	srt := []
	Loop, %n%
		srt.Push(BarWRing[A_Index])
	i := 2
	while (i <= n)
		{
		v := srt[i]
		j := i - 1
		while (j >= 1 and srt[j] > v)
			{
			srt[j+1] := srt[j]
			j--
			}
		srt[j+1] := v
		i++
		}
	BarWMed := srt[(n // 2) + 1]
}

BarPresent() {
	global BarLeftColor, BarRightColor, BarScanRow, RelLock, SpecialRod, PinFishX, BfThal, BfNate
	global ControlMode, LineBarL, LineBarW, RunLeft, RunWidth, LineFishSeen, NoiseBarL, NoiseBarW
	global BarWidthTrusted, CastBarL, CastBarW, RemBarL, RemBarW, MiguBarL, MiguBarW, HaliBarL, HaliBarW
	global VgBarL, VgBarW, TryBarL, TryBarW
	BarWidthTrusted := true
	if (BfThal or BfNate)
		return ThalBarScan(BfNate ? "nate" : "thal")
	if (SpecialRod = "Castbound")
		{
		if (CastboundScan())
			{
			RunLeft := CastBarL
			RunWidth := CastBarW
			return true
			}
		return false
		}
	if (SpecialRod = "Noiseform")
		{
		if (NoiseScan())
			{
			RunLeft := NoiseBarL
			RunWidth := NoiseBarW
			return true
			}
		return false
		}
	if (SpecialRod = "Remembrance")
		{
		if (RemBarScan())
			{
			RunLeft := RemBarL
			RunWidth := RemBarW
			return true
			}
		return false
		}
	if (SpecialRod = "MiguRod")
		{
		if (MiguBarScan())
			{
			RunLeft := MiguBarL
			RunWidth := MiguBarW
			return true
			}
		return false
		}
	if (SpecialRod = "Halibut Harpoon")
		{
		if (HalibutBarScan())
			{
			RunLeft := HaliBarL
			RunWidth := HaliBarW
			return true
			}
		return false
		}
	if (SpecialRod = "Tryhard Rod")
		{
		if (TryhardScan())
			{
			RunLeft := TryBarL
			RunWidth := TryBarW
			return true
			}
		return false
		}
	if (ControlMode = "Lines")
		{
		if (LineScan())
			{
			RunLeft := LineBarL
			RunWidth := LineBarW
			return true
			}
		if (LineFishSeen and LineBarW >= 1)
			{
			RunLeft := LineBarL
			RunWidth := LineBarW
			return true
			}
		return false
		}
	if (SpecialRod = "Verdant Oath")
		{
		if (VerdantBarScan())
			{
			RunLeft := VgBarL
			RunWidth := VgBarW
			return true
			}
		return false
		}
	if (SpecialRod = "Pinions Aria")
		{
		PinionScan()
		if (LineScan())
			{
			RunLeft := LineBarL
			RunWidth := LineBarW
			return true
			}
		if (LineFishSeen and LineBarW >= 1)
			{
			RunLeft := LineBarL
			RunWidth := LineBarW
			return true
			}
		return false
		}
	if (BarLeftColor != "" and BarRightColor != "" and RelLock != 1)
		{
		if (FindBarByColor())
			{
			RelLock := 2
			return true
			}
		if (RelLock = 2)
			return false
		}
	if (RelLock != 2)
		{
		ok := FindBarRelative()
		if (ok and RelLock = 0 and FindFishRelative() >= 0)
			RelLock := 1
		if (RelLock = 1)
			return ok
		}
	BarWidthTrusted := false
	if (ScanRowBar(BarScanRow, 6))
		return true
	return CalibrateBarRow(6)
}

FindArrowX() {
	global ArrowColor, ArrowColorTolerance, CaptureW, CaptureH, BarScanRow
	if (ArrowColor = "")
		return -1
	tol := ArrowColorTolerance
	if (tol < 8)
		tol := 8
	aList := ColorListParse(ArrowColor)
	if (aList.n < 1)
		return -1
	row := BarScanRow
	if (row < 0 or row >= CaptureH)
		row := CaptureH // 2
	ax := ColorListCenterX(aList, tol, row, 0, CaptureW - 1)
	if (ax >= 0)
		return ax
	Loop, 5
		{
		y2 := Floor(CaptureH * (A_Index*2 - 1) / 10)
		ax := ColorListCenterX(aList, tol, y2, 0, CaptureW - 1)
		if (ax >= 0)
			return ax
		}
	return -1
}

FishLineVisible() {
	global pCaptureBits, CaptureW, CaptureH, FishColor, FishBarColorTolerance, BarScanRow
	global ControlMode, LineFishSeen, SpecialRod, CastFishX, RemWhiteX, MiguFishX, HaliFishX, TryFishX
	if (SpecialRod = "Castbound")
		{
		CastboundScan()
		return (CastFishX >= 0)
		}
	if (SpecialRod = "Halibut Harpoon")
		return (HalibutBarScan() and HaliFishX >= 0)
	if (SpecialRod = "Remembrance")
		{
		RemembranceScan()
		return (RemWhiteX >= 0)
		}
	if (SpecialRod = "MiguRod")
		{
		MiguScan()
		return (MiguFishX >= 0 and BarPresent())
		}
	if (SpecialRod = "Tryhard Rod")
		return (TryhardScan() and TryFishX >= 0)
	if (ControlMode = "Lines")
		{
		LineScan()
		return LineFishSeen
		}
	if (SpecialRod = "Verdant Oath")
		return (VerdantFishX() >= 0 and VerdantBarScan())
	fList := ColorListParse(FishColor)
	if (fList.n < 1)
		return false
	tol := FishBarColorTolerance
	row := BarScanRow
	if (row < 0 or row >= CaptureH)
		row := CaptureH // 2
	rowOffset := row * CaptureW * 4
	x := 0
	while (x < CaptureW)
		{
		if (ColorListHitPx(fList, NumGet(pCaptureBits + 0, rowOffset + (x*4), "UInt"), tol))
			{
			runStart := x
			while (x < CaptureW)
				{
				if (!ColorListHitPx(fList, NumGet(pCaptureBits + 0, rowOffset + (x*4), "UInt"), tol))
					break
				x++
				}
			runLen := x - runStart
			if (runLen > 25)
				continue
			cx := runStart + (runLen // 2)
			hits := 0
			Loop, 7
				{
				y2 := Floor(CaptureH * (A_Index*2 - 1) / 14)
				if (y2 >= CaptureH)
					y2 := CaptureH - 1
				if (ColorListHitPx(fList, NumGet(pCaptureBits + 0, (y2*CaptureW*4) + (cx*4), "UInt"), tol))
					hits++
				}
			if (hits >= 5)
				return true
			continue
			}
		x++
		}
	return false
}

MedianOf(arr) {
	n := arr.MaxIndex()
	if (!n)
		return 0
	vals := []
	for i, v in arr
		vals.Push(v)
	i := 2
	while (i <= n)
		{
		key := vals[i]
		j := i - 1
		while (j >= 1 and vals[j] > key)
			{
			vals[j+1] := vals[j]
			j--
			}
		vals[j+1] := key
		i++
		}
	mid := (n // 2) + 1
	if (Mod(n, 2) = 0)
		return (vals[n//2] + vals[(n//2)+1]) / 2
	return vals[mid]
}

; ---- Single-row bounded scans -------------------------------------------------------------

ScanRowFirst(targetBGR, tol, y, xFrom, xTo) {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft
	if (y < 0 or y >= CaptureH)
		return -1
	if (xFrom < 0)
		xFrom := 0
	if (xTo > CaptureW - 1)
		xTo := CaptureW - 1
	tB := (targetBGR >> 16) & 0xFF
	tG := (targetBGR >> 8) & 0xFF
	tR := targetBGR & 0xFF
	rowOffset := y * CaptureW * 4
	x := xFrom
	while (x <= xTo)
		{
		px := NumGet(pCaptureBits + 0, rowOffset + (x*4), "UInt")
		if (Abs((px & 0xFF) - tB) <= tol and Abs(((px >> 8) & 0xFF) - tG) <= tol and Abs(((px >> 16) & 0xFF) - tR) <= tol)
			return FishBarLeft + x
		x++
		}
	return -1
}

ScanRowLast(targetBGR, tol, y, xFrom, xTo) {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft
	if (y < 0 or y >= CaptureH)
		return -1
	if (xFrom < 0)
		xFrom := 0
	if (xTo > CaptureW - 1)
		xTo := CaptureW - 1
	tB := (targetBGR >> 16) & 0xFF
	tG := (targetBGR >> 8) & 0xFF
	tR := targetBGR & 0xFF
	rowOffset := y * CaptureW * 4
	x := xTo
	while (x >= xFrom)
		{
		px := NumGet(pCaptureBits + 0, rowOffset + (x*4), "UInt")
		if (Abs((px & 0xFF) - tB) <= tol and Abs(((px >> 8) & 0xFF) - tG) <= tol and Abs(((px >> 16) & 0xFF) - tR) <= tol)
			return FishBarLeft + x
		x--
		}
	return -1
}

ScanRowCenter(targetBGR, tol, y, xFrom, xTo) {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft
	if (y < 0 or y >= CaptureH)
		return -1
	if (xFrom < 0)
		xFrom := 0
	if (xTo > CaptureW - 1)
		xTo := CaptureW - 1
	tB := (targetBGR >> 16) & 0xFF
	tG := (targetBGR >> 8) & 0xFF
	tR := targetBGR & 0xFF
	rowOffset := y * CaptureW * 4
	runStart := -1
	runEnd := -1
	x := xFrom
	while (x <= xTo)
		{
		px := NumGet(pCaptureBits + 0, rowOffset + (x*4), "UInt")
		if (Abs((px & 0xFF) - tB) <= tol and Abs(((px >> 8) & 0xFF) - tG) <= tol and Abs(((px >> 16) & 0xFF) - tR) <= tol)
			{
			if (runStart < 0)
				runStart := x
			runEnd := x
			}
		else if (runStart >= 0 and (x - runEnd) > 4)
			break
		x++
		}
	if (runStart < 0)
		return -1
	return FishBarLeft + ((runStart + runEnd) / 2)
}


ColorListParse(s) {
	global ColorListCache, ColorListCacheN
	if (!IsObject(ColorListCache))
		{
		ColorListCache := {}
		ColorListCacheN := 0
		}
	if (ColorListCache.HasKey(s))
		return ColorListCache[s]
	if (ColorListCacheN > 96)
		{
		ColorListCache := {}
		ColorListCacheN := 0
		}
	o := {n: 0, r: [], g: [], b: []}
	Loop, Parse, s, `,;| , %A_Space%%A_Tab%
		{
		v := ColNorm(A_LoopField)
		if (v < 0)
			continue
		o.n := o.n + 1
		o.r.Push((v >> 16) & 0xFF)
		o.g.Push((v >> 8) & 0xFF)
		o.b.Push(v & 0xFF)
		}
	ColorListCache[s] := o
	ColorListCacheN := ColorListCacheN + 1
	return o
}

ColMain(s) {
	o := ColorListParse(s)
	if (o.n < 1)
		return 0
	return (o.r[1] << 16) | (o.g[1] << 8) | o.b[1]
}

ColCount(s) {
	o := ColorListParse(s)
	return o.n
}

ColorListHitPx(o, px, tol) {
	pb := px & 0xFF
	pg := (px >> 8) & 0xFF
	pr := (px >> 16) & 0xFF
	i := 1
	n := o.n
	while (i <= n)
		{
		if (Abs(pr - o.r[i]) <= tol and Abs(pg - o.g[i]) <= tol and Abs(pb - o.b[i]) <= tol)
			return true
		i++
		}
	return false
}

ColorListFirstX(o, tol, y, xFrom, xTo) {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft
	if (o.n < 1 or y < 0 or y >= CaptureH)
		return -1
	if (xFrom < 0)
		xFrom := 0
	if (xTo > CaptureW - 1)
		xTo := CaptureW - 1
	rowOffset := y * CaptureW * 4
	x := xFrom
	while (x <= xTo)
		{
		if (ColorListHitPx(o, NumGet(pCaptureBits + 0, rowOffset + (x*4), "UInt"), tol))
			return FishBarLeft + x
		x++
		}
	return -1
}

ColorListLastX(o, tol, y, xFrom, xTo) {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft
	if (o.n < 1 or y < 0 or y >= CaptureH)
		return -1
	if (xFrom < 0)
		xFrom := 0
	if (xTo > CaptureW - 1)
		xTo := CaptureW - 1
	rowOffset := y * CaptureW * 4
	x := xTo
	while (x >= xFrom)
		{
		if (ColorListHitPx(o, NumGet(pCaptureBits + 0, rowOffset + (x*4), "UInt"), tol))
			return FishBarLeft + x
		x--
		}
	return -1
}

ColorListLineX(o, tol, y, xFrom, xTo) {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft
	if (o.n < 1 or y < 0 or y >= CaptureH)
		return -1
	if (xFrom < 0)
		xFrom := 0
	if (xTo > CaptureW - 1)
		xTo := CaptureW - 1
	rowOffset := y * CaptureW * 4
	x := xFrom
	while (x <= xTo)
		{
		if (!ColorListHitPx(o, NumGet(pCaptureBits + 0, rowOffset + (x*4), "UInt"), tol))
			{
			x++
			continue
			}
		runStart := x
		while (x <= xTo and ColorListHitPx(o, NumGet(pCaptureBits + 0, rowOffset + (x*4), "UInt"), tol))
			x++
		runLen := x - runStart
		if (runLen <= 25)
			{
			cx := runStart + (runLen // 2)
			hits := 0
			Loop, 7
				{
				y2 := Floor(CaptureH * (A_Index*2 - 1) / 14)
				if (y2 >= CaptureH)
					y2 := CaptureH - 1
				if (ColorListHitPx(o, NumGet(pCaptureBits + 0, (y2*CaptureW*4) + (cx*4), "UInt"), tol))
					hits++
				}
			if (hits >= 5)
				return FishBarLeft + cx
			}
		}
	return -1
}

ColorListCenterX(o, tol, y, xFrom, xTo) {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft
	if (o.n < 1 or y < 0 or y >= CaptureH)
		return -1
	if (xFrom < 0)
		xFrom := 0
	if (xTo > CaptureW - 1)
		xTo := CaptureW - 1
	rowOffset := y * CaptureW * 4
	runStart := -1
	runEnd := -1
	x := xFrom
	while (x <= xTo)
		{
		if (ColorListHitPx(o, NumGet(pCaptureBits + 0, rowOffset + (x*4), "UInt"), tol))
			{
			if (runStart < 0)
				runStart := x
			runEnd := x
			}
		else if (runStart >= 0 and (x - runEnd) > 4)
			break
		x++
		}
	if (runStart < 0)
		return -1
	return FishBarLeft + ((runStart + runEnd) / 2)
}

; ---- Color-free structural bar detector -----------------------------------------------------

StructBar() {
	global CaptureW, CaptureH, RunLeft, RunWidth, BarScanRow, BarRowAgreement
	if (CaptureW < 24 or CaptureH < 4)
		return false
	nRows := 9
	if (CaptureH < nRows)
		nRows := CaptureH
	ls := []
	ws := []
	cs := []
	ys := []
	Loop, % nRows
		{
		y := Floor(CaptureH * (A_Index*2 - 1) / (nRows*2))
		if (y < 0)
			y := 0
		if (y >= CaptureH)
			y := CaptureH - 1
		if (!ScanRowBar(y, 8))
			continue
		if (RunWidth < CaptureW * 0.05 or RunWidth > CaptureW * 0.72)
			continue
		ls.Push(RunLeft)
		ws.Push(RunWidth)
		cs.Push(RunLeft + RunWidth/2)
		ys.Push(y)
		}
	cnt := cs.MaxIndex()
	if (!cnt)
		cnt := 0
	if (cnt < 4)
		{
		BarRowAgreement := cnt
		return false
		}
	mc := MedianOf(cs)
	mw := MedianOf(ws)
	agree := 0
	bi := 0
	bd := 999999
	for i, c in cs
		{
		if (Abs(c - mc) <= CaptureW * 0.10 and ws[i] >= mw*0.6 and ws[i] <= mw*1.6)
			{
			agree++
			d := Abs(c - mc)
			if (d < bd)
				{
				bd := d
				bi := i
				}
			}
		}
	BarRowAgreement := agree
	if (agree < 4 or !bi)
		return false
	RunLeft := ls[bi]
	RunWidth := ws[bi]
	BarScanRow := ys[bi]
	return true
}


StripSig() {
	global pCaptureBits, CaptureW, CaptureH
	if (!pCaptureBits or CaptureW < 4 or CaptureH < 1)
		return 0
	sg := 0
	yN := 3
	Loop, % yN
		{
		y := Floor(CaptureH * (A_Index*2 - 1) / (yN*2))
		if (y < 0)
			y := 0
		if (y >= CaptureH)
			y := CaptureH - 1
		off := y * CaptureW * 4
		x := 0
		while (x < CaptureW)
			{
			sg := sg + ((NumGet(pCaptureBits + 0, off + (x*4), "UInt") & 0xFFFFFF) * (x + 1))
			x += 3
			}
		}
	return sg
}

; ---- Minigame presence, scored 0-100 ---------------------------------------------------------

NoteHoldZone(w) {
	z := w * 0.20
	if (z < 10)
		z := 10
	return z
}

MgDetect() {
	global SpecialRod, CaptureW, RunWidth
	global MgSawBar, MgSawFish, MgSawArrow, MgConf
	MgSawBar := false
	MgSawFish := false
	MgSawArrow := false
	if (SpecialRod = "Tranquility")
		{
		MgSawFish := ManiaVisible()
		MgConf := MgSawFish ? 80 : 0
		return MgConf
		}
	sc := 0
	if (FishLineVisible())
		{
		MgSawFish := true
		sc += 55
		}
	if (MinigameVisible(6))
		{
		MgSawBar := true
		sc += 40
		}
	if (sc = 0 and FindArrowX() >= 0)
		{
		MgSawArrow := true
		sc := 30
		}
	if (MgSawBar and RunWidth > 10 and RunWidth < CaptureW * 0.7)
		sc += 5
	if (sc > 100)
		sc := 100
	MgConf := sc
	return sc
}

MgAccumulate() {
	global MgScore
	c := MgDetect()
	if (c >= 90)
		{
		MgScore := 6
		return true
		}
	if (c >= 55)
		MgScore := MgScore + 2
	else if (c >= 30)
		MgScore := MgScore + 1
	else
		MgScore := MgScore - 2
	if (MgScore < 0)
		MgScore := 0
	if (MgScore > 6)
		MgScore := 6
	return (MgScore >= 4)
}

BarByEdges() {
	global RunLeft, RunWidth, LineBarL, LineBarW, LastBarL, LastBarR, CaptureW, MgInPlay
	if (!MgInPlay)
		return false
	if (!LineScan())
		return false
	if (LineBarW < 8 or LineBarW > CaptureW * 0.92)
		return false
	RunLeft := LineBarL
	RunWidth := LineBarW
	LastBarL := LineBarL
	LastBarR := LineBarL + LineBarW - 1
	return true
}

BarSpanFill(lList, rList, tol, y, xFrom, xTo) {
	global pCaptureBits, CaptureW, CaptureH
	if (y < 0 or y >= CaptureH or xTo <= xFrom)
		return 0
	if (xFrom < 0)
		xFrom := 0
	if (xTo > CaptureW - 1)
		xTo := CaptureW - 1
	rowOffset := y * CaptureW * 4
	n := 0
	m := 0
	x := xFrom
	while (x <= xTo)
		{
		px := NumGet(pCaptureBits + 0, rowOffset + (x*4), "UInt")
		n++
		if (ColorListHitPx(lList, px, tol) or ColorListHitPx(rList, px, tol))
			m++
		x += 3
		}
	return (n > 0) ? (m / n) : 0
}

;
RemBarScan() {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft, RemembranceMode
	global RemBarScanned, RemBarFound, RemBarL, RemBarW, RemBarRing
	if (RemBarScanned)
		return RemBarFound
	RemBarScanned := true
	RemBarFound := false
	if (CaptureW < 40 or CaptureH < 6)
		return false
	if (RemembranceMode = "Departed")
		{
		bLo := 55
		bHi := 110
		}
	else
		{
		bLo := 145
		bHi := 235
		}
	bRows := [Floor(CaptureH * 0.2), Floor(CaptureH * 0.5), Floor(CaptureH * 0.8)]
	VarSetCapacity(bHits, CaptureW, 0)
	for bI, bY in bRows
		{
		bOff := bY * CaptureW * 4
		bX := 0
		while (bX < CaptureW)
			{
			bP := NumGet(pCaptureBits + 0, bOff + (bX*4), "UInt")
			bB := bP & 0xFF
			bG := (bP >> 8) & 0xFF
			bR := (bP >> 16) & 0xFF
			if (Abs(bR - bG) <= 10 and Abs(bG - bB) <= 10)
				{
				bLum := (bR + bG + bB) // 3
				if (bLum >= bLo and bLum <= bHi)
					NumPut(NumGet(bHits, bX, "UChar") + 1, bHits, bX, "UChar")
				}
			bX++
			}
		}
	bMinRef := Round(CaptureW * 0.08)
	bMaxRef := Round(CaptureW * 0.35)
	if (!IsObject(RemBarRing))
		RemBarRing := []
	bHaveRef := (RemBarRing.MaxIndex() >= 3)
	bRef := bHaveRef ? Round(MedianOf(RemBarRing)) : Round(CaptureW * 0.206)
	bAccLo := bHaveRef ? Round(bRef * 0.7) : bMinRef
	bAccHi := bHaveRef ? Round(bRef * 1.3) : bMaxRef
	bGap := Round(CaptureW * 0.018)
	if (bGap < 6)
		bGap := 6
	bBestL := -1
	bBestLen := 0
	bRunS := -1
	bLast := -1
	bX := 0
	while (bX <= CaptureW)
		{
		bOn := false
		if (bX < CaptureW)
			bOn := (NumGet(bHits, bX, "UChar") >= 2)
		if (bOn)
			{
			if (bRunS < 0)
				bRunS := bX
			bLast := bX
			}
		else if (bRunS >= 0 and ((bX - bLast) > bGap or bX = CaptureW))
			{
			if ((bLast - bRunS + 1) > bBestLen)
				{
				bBestLen := bLast - bRunS + 1
				bBestL := bRunS
				}
			bRunS := -1
			}
		bX++
		}
	if (bBestL >= 0 and bBestLen >= bAccLo and bBestLen <= bAccHi)
		{
		RemBarL := FishBarLeft + bBestL
		RemBarW := bBestLen
		RemBarRing.Push(bBestLen)
		if (RemBarRing.MaxIndex() > 5)
			RemBarRing.RemoveAt(1)
		RemBarFound := true
		return true
		}
	bSum := 0
	bBest := -1
	bBestSum := 0
	bX := 0
	while (bX < CaptureW)
		{
		bSum := bSum + NumGet(bHits, bX, "UChar")
		if (bX >= bRef)
			bSum := bSum - NumGet(bHits, bX - bRef, "UChar")
		if (bX >= bRef - 1 and bSum > bBestSum)
			{
			bBestSum := bSum
			bBest := bX - bRef + 1
			}
		bX++
		}
	if (bBest < 0 or bBestSum < bRef * 3 * 0.45)
		return false
	RemBarL := FishBarLeft + bBest
	RemBarW := bRef
	RemBarFound := true
	return true
}

RemembranceScan() {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft, BarScanRow
	global FishColor, FishBarColorTolerance
	global RemWhiteX, RemBlackX, RemTargetX, RemScanned, RemFound
	if (RemScanned)
		return RemFound
	RemScanned := true
	RemFound := false
	RemWhiteX := -1
	RemBlackX := -1
	RemTargetX := -1
	if (CaptureW < 40 or CaptureH < 6)
		return false

	rRows := []
	Loop, 5
		{
		ry := Floor(CaptureH * (A_Index*2 - 1) / 10)
		if (ry >= CaptureH)
			ry := CaptureH - 1
		rRows.Push(ry)
		}

	wList := ColorListParse(FishColor)
	if (wList.n < 1)
		wList := ColorListParse("0xFFFFFF")
	wR := wList.r[1]
	wG := wList.g[1]
	wB := wList.b[1]
	wTol := FishBarColorTolerance
	if (wTol < 6)
		wTol := 6
	wMaxW := Round(CaptureW * 0.03)
	if (wMaxW < 8)
		wMaxW := 8
	wBestX := -1
	wBestV := 0
	for wPass, wRowI in [3, 2, 4]
		{
		wRy := rRows[wRowI]
		wOff := wRy * CaptureW * 4
		wRunS := -1
		wX := 0
		while (wX <= CaptureW)
			{
			wHit := false
			if (wX < CaptureW)
				{
				wPx := NumGet(pCaptureBits + 0, wOff + (wX*4), "UInt")
				wHit := (Abs(((wPx >> 16) & 0xFF) - wR) <= wTol and Abs(((wPx >> 8) & 0xFF) - wG) <= wTol and Abs((wPx & 0xFF) - wB) <= wTol)
				}
			if (wHit)
				{
				if (wRunS < 0)
					wRunS := wX
				}
			else if (wRunS >= 0)
				{
				wRunW := wX - wRunS
				if (wRunW >= 2 and wRunW <= wMaxW)
					{
					wCx := wRunS + (wRunW // 2)
					wVotes := 0
					for rI, ry in rRows
						{
						if (RemWhiteAt(wCx, ry, wR, wG, wB, wTol))
							wVotes++
						}
					if (wVotes > wBestV)
						{
						wBestV := wVotes
						wBestX := wCx
						}
					}
				wRunS := -1
				}
			wX++
			}
		if (wBestV >= 4)
			break
		}
	if (wBestV < 4)
		return false
	RemWhiteX := FishBarLeft + wBestX

	rOff := Round(CaptureW * 0.02)
	if (rOff < 8)
		rOff := 8
	bX := -1
	bV := 0
	rx := rOff
	while (rx < CaptureW - rOff)
		{
		if (IsDarkNotch(rx, BarScanRow, rOff))
			{
			rVotes := 0
			for rI, ry in rRows
				{
				if (IsDarkNotch(rx, ry, rOff))
					rVotes++
				}
			if (rVotes >= 3 and rVotes > bV)
				{
				bV := rVotes
				bX := rx
				}
			}
		rx++
		}
	if (bX >= 0)
		RemBlackX := FishBarLeft + bX

	RemFound := true
	RemTargetX := RemAimX(RemWhiteX, RemBlackX)
	return true
}

RemWhiteAt(hx, hy, hr, hg, hb, htol) {
	global pCaptureBits, CaptureW, CaptureH
	if (hy < 0 or hy >= CaptureH)
		return false
	hOff := hy * CaptureW * 4
	hI := hx - 5
	if (hI < 0)
		hI := 0
	hE := hx + 5
	if (hE > CaptureW - 1)
		hE := CaptureW - 1
	while (hI <= hE)
		{
		hP := NumGet(pCaptureBits + 0, hOff + (hI*4), "UInt")
		if (Abs(((hP >> 16) & 0xFF) - hr) <= htol and Abs(((hP >> 8) & 0xFF) - hg) <= htol and Abs((hP & 0xFF) - hb) <= htol)
			return true
		hI++
		}
	return false
}

RemAimX(wx, bx) {
	global RunWidth, RemembranceMode
	rHalf := RunWidth / 2
	if (rHalf < 4 or bx < 0)
		return wx
	rDep := (RemembranceMode = "Departed")
	rClear := rHalf + (rDep ? (RunWidth * 0.15) : (RunWidth * 0.06))
	if (Abs(bx - wx) > rClear + rHalf)
		return wx
	if (bx > wx)
		{
		rAim := bx - rClear
		if (!rDep)
			{
			rLo := wx - rHalf + 2
			if (rAim < rLo)
				rAim := rLo
			}
		return rAim
		}
	rAim := bx + rClear
	if (!rDep)
		{
		rHi := wx + rHalf - 2
		if (rAim > rHi)
			rAim := rHi
		}
	return rAim
}

; Fabulous Rod: the fish line - two dark purple edges (about #5E2F51-#895378, 1-3 px each) 5-10 px
;   apart with brighter pink between, on at least two of five rows across the track, at the same
;   place. Darker than its edges is the bar's border, greener its dark fill; the bar's pink bands
;   have no edges at all.
FabFishScan(ByRef fx) {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft
	fx := -1
	if (!pCaptureBits or CaptureW < 40 or CaptureH < 6)
		return false
	votes := {}, sums := {}
	for i, fr in [0.2, 0.35, 0.5, 0.65, 0.8]
		{
		p := pCaptureBits + (Floor(CaptureH * fr) * CaptureW * 4)
		edges := [], es := -1
		x := 0
		while (x <= CaptureW)
			{
			e := false
			if (x < CaptureW)
				{
				px := NumGet(p + 0, x * 4, "UInt"), b := px & 0xFF, g := (px >> 8) & 0xFF, r := (px >> 16) & 0xFF
				e := (r >= 0x58 and r <= 0x95 and g >= 0x26 and g <= 0x55 and b >= 0x40 and b <= 0x80 and r - g >= 0x18 and b > g)
				}
			if (e and es < 0)
				es := x
			else if (!e and es >= 0)
				{
				if (x - es <= 3)
					edges.Push((es + x - 1) / 2)
				es := -1
				}
			x++
			}
		for j, a in edges
			if (j < edges.MaxIndex())
				{
				d := edges[j + 1] - a
				if (d >= 5 and d <= 10)
					{
					m := Round((a + edges[j + 1]) / 2)
					px := NumGet(p + 0, m * 4, "UInt")
					if (((px >> 16) & 0xFF) >= 0xA0)
						{
						k := m // 4
						votes[k] := (votes.HasKey(k) ? votes[k] : 0) + 1
						sums[k] := (sums.HasKey(k) ? sums[k] : 0) + m
						}
					}
				}
		}
	best := 0
	for k, v in votes
		if (v >= 2 and v > best)
			best := v, fx := FishBarLeft + Round(sums[k] / v)
	return (fx >= 0)
}

; Fabulous Rod: the two dark purple border lines of its bar (see BarMinigame2). Columns where at
;   least two of five rows across the track are that colour (a white slash covers some), in runs 2-10 px wide; the pair
;   whose outer edges are lo-hi apart, nearest cal (the width last seen). Single dark pixels (the track's end arrows) and the fish line (a lighter purple,
;   about #734A66) don't count.
FabBorderScan(cal, lo, hi, ByRef left, ByRef width) {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft
	if (!pCaptureBits or CaptureW < 40 or CaptureH < 6 or cal < 40)
		return false
	VarSetCapacity(hits, CaptureW, 0)
	for i, fr in [0.2, 0.35, 0.5, 0.65, 0.8]
		{
		p := pCaptureBits + (Floor(CaptureH * fr) * CaptureW * 4)
		x := 0
		while (x < CaptureW)
			{
			px := NumGet(p + 0, x * 4, "UInt"), b := px & 0xFF, g := (px >> 8) & 0xFF, r := (px >> 16) & 0xFF
			if (r < 0x60 and g < 0x38 and b < 0x48 and b >= g)
				NumPut(NumGet(hits, x, "UChar") + 1, hits, x, "UChar")
			x++
			}
		}
	runs := [], rs := -1
	x := 0
	while (x <= CaptureW)
		{
		if (x < CaptureW and NumGet(hits, x, "UChar") >= 2)
			{
			if (rs < 0)
				rs := x
			}
		else if (rs >= 0)
			{
			if (x - rs >= 2 and x - rs <= 10)
				runs.Push([rs, x - 1])
			rs := -1
			}
		x++
		}
	best := 99999, left := -1, width := 0
	for i, a in runs
		for j, b in runs
			if (j > i)
				{
				w := b[2] - a[1] + 1
				if (w >= lo and w <= hi and Abs(w - cal) < best)
					best := Abs(w - cal), left := FishBarLeft + a[1], width := w
				}
	return (left >= 0)
}

HalibutBarScan() {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft, BarWCal
	global HaliBarScanned, HaliBarFound, HaliBarL, HaliBarW, HaliFishX
	if (HaliBarScanned)
		return HaliBarFound
	HaliBarScanned := true
	HaliBarFound := false
	HaliFishX := -1
	if (CaptureW < 40 or CaptureH < 8)
		return false
	hRows := [Floor(CaptureH * 0.28), Floor(CaptureH * 0.38), Floor(CaptureH * 0.78), Floor(CaptureH * 0.88)]
	VarSetCapacity(hBar, CaptureW, 0)
	VarSetCapacity(hDark, CaptureW, 0)
	hTrk := 0
	for hI, hY in hRows
		{
		p := pCaptureBits + (hY * CaptureW * 4)
		x := 0
		while (x < CaptureW)
			{
			px := NumGet(p + 0, x * 4, "UInt"), b := px & 0xFF, g := (px >> 8) & 0xFF, r := (px >> 16) & 0xFF
			if (Abs(r - 0x53) <= 12 and Abs(g - 0x48) <= 12 and Abs(b - 0xA0) <= 14)
				NumPut(NumGet(hBar, x, "UChar") + 1, hBar, x, "UChar")
			else if (Abs(r - 0x2A) <= 12 and Abs(g - 0x26) <= 12 and Abs(b - 0x75) <= 14)
				hTrk++
			else
				{
				mx := (r > g) ? r : g
				mx := (b > mx) ? b : mx
				mn := (r < g) ? r : g
				mn := (b < mn) ? b : mn
				if (mx < 60 and mx - mn <= 10)
					NumPut(NumGet(hDark, x, "UChar") + 1, hDark, x, "UChar")
				}
			x++
			}
		}
	if (hTrk < CaptureW * 0.6)
		return false

	hGap := Round(CaptureW * 0.03)
	if (hGap < 12)
		hGap := 12
	hBestL := -1, hBestLen := 0, hBestI := 0, hRunS := -1, hLast := -1, hPieces := []
	x := 0
	while (x <= CaptureW)
		{
		if (x < CaptureW and NumGet(hBar, x, "UChar") >= 2)
			{
			if (hRunS < 0)
				hRunS := x
			hLast := x
			}
		else if (hRunS >= 0 and ((x - hLast) > hGap or x = CaptureW))
			{
			hPieces.Push([hRunS, hLast])
			if ((hLast - hRunS + 1) > hBestLen)
				{
				hBestLen := hLast - hRunS + 1
				hBestL := hRunS
				hBestI := hPieces.MaxIndex()
				}
			hRunS := -1
			}
		x++
		}
	; something drawn across the bar (the fish line and its pointer, a harpoon, the crit circle)
	;   can cut it in two, and the longer half was taken for the bar - its middle jumping from
	;   one half to the other frame by frame (the recordings: width 296 -> 140, middle 885 / 1060
	;   while the bar stood at 970), and the steering pressing after it. A piece much narrower
	;   than the bar's width at the start of the fight is joined with the pieces next to it,
	;   across gaps of up to a third of that width, as long as the whole stays that wide.
	if (BarWCal > 40 and hBestI and hBestLen < BarWCal * 0.8)
		{
		hA := hPieces[hBestI][1], hB := hPieces[hBestI][2], hI := hBestI - 1, hJ := hBestI + 1
		loop
			{
			hGrow := false
			if (hJ <= hPieces.MaxIndex() and hPieces[hJ][1] - hB - 1 <= BarWCal / 3 and hPieces[hJ][2] - hA + 1 <= BarWCal * 1.15)
				hB := hPieces[hJ][2], hJ++, hGrow := true
			if (hI >= 1 and hA - hPieces[hI][2] - 1 <= BarWCal / 3 and hB - hPieces[hI][1] + 1 <= BarWCal * 1.15)
				hA := hPieces[hI][1], hI--, hGrow := true
			if (!hGrow)
				break
			}
		if (hB - hA + 1 >= BarWCal * 0.8)
			hBestL := hA, hBestLen := hB - hA + 1
		}

	hMaxFW := Round(CaptureW * 0.02)
	if (hMaxFW < 12)
		hMaxFW := 12
	hBestHits := 0, hRunS := -1, hHits := 0
	x := 0
	while (x <= CaptureW)
		{
		hd := (x < CaptureW) ? NumGet(hDark, x, "UChar") : 0
		if (hd >= 2)
			{
			if (hRunS < 0)
				hRunS := x, hHits := 0
			hHits += hd
			}
		else if (hRunS >= 0)
			{
			if ((x - hRunS) <= hMaxFW and hHits > hBestHits)
				{
				hBestHits := hHits
				HaliFishX := FishBarLeft + ((hRunS + x - 1) / 2)
				}
			hRunS := -1
			}
		x++
		}

	if (hBestL < 0 or hBestLen < CaptureW * 0.08 or hBestLen > CaptureW * 0.85)
		return false
	HaliBarL := FishBarLeft + hBestL
	HaliBarW := hBestLen
	HaliBarFound := true
	return true
}

TryRowRuns(p, ByRef prm, ByRef prmI, gap, rr) {
	global CaptureW
	x := 0
	n := 0
	s0 := -1
	e0 := -1
	while (x < CaptureW and n < 40)
		{
		s := PcFind(p + x * 4, CaptureW - x, 4, prm)
		if (s < 0)
			break
		s += x
		e := PcFind(p + (s + 1) * 4, CaptureW - s - 1, 4, prmI)
		e := (e < 0) ? CaptureW - 1 : s + e
		n++
		if (s0 >= 0 and s - e0 - 1 <= gap)
			e0 := e
		else
			{
			if (s0 >= 0)
				rr.Push([s0, e0])
			s0 := s
			e0 := e
			}
		x := e + 1
		}
	if (s0 >= 0)
		rr.Push([s0, e0])
}

; Tryhard Rod's fish line just above the track: dark red, see-through - (47,2,12) over a dark
;   background, about (63,20,22) over sand. Any pixel clearly redder than it is green (red 35-120,
;   green at most 40, red - green 30 or more) counts; runs of them as [start, end].
TryFishRuns(p, ByRef rr) {
	global CaptureW
	s0 := -1
	x := 0
	while (x <= CaptureW)
		{
		hit := false
		if (x < CaptureW)
			{
			px := NumGet(p + 0, x * 4, "UInt")
			r := (px >> 16) & 0xFF, g := (px >> 8) & 0xFF, b := px & 0xFF
			hit := (r >= 35 and r <= 120 and g <= 40 and b <= 50 and r - g >= 30)
			}
		if (hit and s0 < 0)
			s0 := x
		else if (!hit and s0 >= 0)
			{
			rr.Push([s0, x - 1])
			s0 := -1
			}
		x++
		}
}

TryTrackAt(x) {
	global pCaptureBits, CaptureW, CaptureH
	if (x < 0 or x >= CaptureW)
		return false
	tkN := 0
	for tkI, tkY in [Floor(CaptureH * 0.30), Floor(CaptureH * 0.50), Floor(CaptureH * 0.70)]
		{
		tkPx := NumGet(pCaptureBits + (tkY * CaptureW + x) * 4, 0, "UInt")
		tkB := tkPx & 0xFF
		tkG := (tkPx >> 8) & 0xFF
		tkR := (tkPx >> 16) & 0xFF
		if (tkR + 16 >= tkB and tkR < 70 and tkG < 40 and tkB < 70)
			tkN++
		}
	return (tkN >= 2)
}

TryhardScan() {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft, WindowHeight, LastFishX
	global TryScanned, TryFound, TryFishX, TryBarL, TryBarW, TryPrmReady
	global TryPrm1, TryPrm1I, TryPrm2, TryPrm2I, TryPrm3, TryPrm3I, TryPrmF, TryPrmFI
	if (TryScanned)
		return TryFound
	TryScanned := true
	TryFound := false
	TryFishX := -1
	if (!pCaptureBits or CaptureW < 40 or CaptureH < 6)
		return false
	if (!TryPrmReady)
		{
		PcSetPrm(TryPrm1, "0x33030B", 14, 0, 0)
		PcSetPrm(TryPrm1I, "0x33030B", 14, 0, 1)
		PcSetPrm(TryPrm2, "0x5F020A", 30, 0, 0)
		PcSetPrm(TryPrm2I, "0x5F020A", 30, 0, 1)
		PcSetPrm(TryPrm3, "0xBE0C0E", 66, 0, 0)
		PcSetPrm(TryPrm3I, "0xBE0C0E", 66, 0, 1)
		PcSetPrm(TryPrmF, "0x2F020C", 14, 0, 0)
		PcSetPrm(TryPrmFI, "0x2F020C", 14, 0, 1)
		TryPrmReady := true
		}
	tfMaxW := Round(CaptureW * 0.02)
	tfNear := Round(CaptureW * 0.003) + 1
	tfC := []
	for tfI, tfO in [Round(WindowHeight * 0.0028), Round(WindowHeight * 0.0049), Round(WindowHeight * 0.0069)]
		{
		if (tfO < 1 or tfO > 17)
			continue
		tfR := []
		TryFishRuns(pCaptureBits - tfO * CaptureW * 4, tfR)
		for tfK, tfV in tfR
			{
			if (tfV[2] - tfV[1] + 1 >= 3 and tfV[2] - tfV[1] + 1 <= tfMaxW)
				tfC.Push([(tfV[1] + tfV[2]) / 2, tfI])
			}
		}
	tfBest := -1
	tfBestD := 999999
	for tfK, tfV in tfC
		{
		tfSeen := 1 << tfV[2]
		for tfK2, tfV2 in tfC
			{
			if (Abs(tfV2[1] - tfV[1]) <= tfNear)
				tfSeen := tfSeen | (1 << tfV2[2])
			}
		if (((tfSeen >> 1) & 1) + ((tfSeen >> 2) & 1) + ((tfSeen >> 3) & 1) >= 2)
			{
			tfD := (LastFishX >= 0) ? Abs(FishBarLeft + tfV[1] - LastFishX) : 0
			if (tfD < tfBestD)
				{
				tfBestD := tfD
				tfBest := tfV[1]
				}
			}
		}
	if (tfBest >= 0)
		{
		TryFishX := FishBarLeft + tfBest
		LastFishX := TryFishX
		}
	tbGap := Round(CaptureW * 0.006)
	tbMinW := Round(CaptureW * 0.02)
	if (tbMinW < 12)
		tbMinW := 12
	tbLs := []
	tbRs := []
	for tbI, tbY in [Floor(CaptureH * 0.30), Floor(CaptureH * 0.50), Floor(CaptureH * 0.70)]
		{
		tbP := pCaptureBits + tbY * CaptureW * 4
		tbR := []
		TryRowRuns(tbP, TryPrm1, TryPrm1I, 0, tbR)
		TryRowRuns(tbP, TryPrm2, TryPrm2I, 0, tbR)
		TryRowRuns(tbP, TryPrm3, TryPrm3I, 0, tbR)
		tbJ := 2
		while (tbJ <= tbR.Length())
			{
			tbV := tbR[tbJ]
			tbK := tbJ - 1
			while (tbK >= 1 and tbR[tbK][1] > tbV[1])
				{
				tbR[tbK + 1] := tbR[tbK]
				tbK--
				}
			tbR[tbK + 1] := tbV
			tbJ++
			}
		tbA := -1
		tbB := -1
		tbS := -1
		tbE := -1
		for tbK, tbV in tbR
			{
			if (tbS >= 0 and tbV[1] - tbE - 1 <= tbGap)
				{
				if (tbV[2] > tbE)
					tbE := tbV[2]
				}
			else
				{
				if (tbS >= 0 and tbE - tbS > tbB - tbA)
					{
					tbA := tbS
					tbB := tbE
					}
				tbS := tbV[1]
				tbE := tbV[2]
				}
			}
		if (tbS >= 0 and tbE - tbS > tbB - tbA)
			{
			tbA := tbS
			tbB := tbE
			}
		if (tbA >= 0 and tbB - tbA + 1 >= tbMinW and tbB - tbA + 1 <= CaptureW * 0.6)
			{
			tbLs.Push(tbA)
			tbRs.Push(tbB)
			}
		}
	if (tbLs.Length() < 2)
		return false
	tbA := (tbLs.Length() = 3) ? MedianOf(tbLs) : ((tbLs[1] > tbLs[2]) ? tbLs[1] : tbLs[2])
	tbB := (tbRs.Length() = 3) ? MedianOf(tbRs) : ((tbRs[1] < tbRs[2]) ? tbRs[1] : tbRs[2])
	tbO := Round(CaptureW * 0.006) + 2
	tbTL := TryTrackAt(tbA - tbO)
	tbTR := TryTrackAt(tbB + tbO)
	if (!(tbTL or tbA - tbO < 0) or !(tbTR or tbB + tbO >= CaptureW) or !(tbTL or tbTR))
		return false
	if (tfBest >= 0)
		{
		tbP := pCaptureBits + Floor(CaptureH * 0.50) * CaptureW * 4
		tbSum := 0
		Loop, 8
			tbSum += (NumGet(tbP + Round(tbA + (tbB - tbA) * (A_Index + 1) / 10) * 4, 0, "UInt") >> 16) & 0xFF
		if (tbSum <= 8 * 90)
			{
			tbPh := Round(CaptureW * 0.006)
			if (tfBest >= tbA - tbPh and tfBest <= tbA + tbPh + 2)
				tbA := Round(tfBest + tbPh + 1)
			else if (tfBest >= tbB - tbPh - 2 and tfBest <= tbB + tbPh)
				tbB := Round(tfBest - tbPh - 1)
			}
		}
	if (tbB - tbA + 1 < tbMinW)
		return false
	TryBarL := FishBarLeft + tbA
	TryBarW := tbB - tbA + 1
	TryFound := true
	return true
}

MiguBarScan() {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft
	global MiguBarScanned, MiguBarFound, MiguBarL, MiguBarW
	if (MiguBarScanned)
		return MiguBarFound
	MiguBarScanned := true
	MiguBarFound := false
	if (CaptureW < 40 or CaptureH < 6)
		return false
	qRows := [Floor(CaptureH * 0.30), Floor(CaptureH * 0.50), Floor(CaptureH * 0.70)]
	qTrk := 0
	qOff := qRows[2] * CaptureW * 4
	qX := 0
	while (qX < CaptureW)
		{
		qP := NumGet(pCaptureBits + 0, qOff + (qX*4), "UInt")
		qB := qP & 0xFF
		qG := (qP >> 8) & 0xFF
		qR := (qP >> 16) & 0xFF
		if (qR > 150 and qG < 110 and (qR - qG) > 90 and (qR - qB) > 55)
			qTrk++
		qX++
		}
	if (qTrk < CaptureW * 0.25)
		return false
	VarSetCapacity(qHits, CaptureW, 0)
	for qI, qY in qRows
		{
		qOff := qY * CaptureW * 4
		qX := 0
		while (qX < CaptureW)
			{
			qP := NumGet(pCaptureBits + 0, qOff + (qX*4), "UInt")
			qB := qP & 0xFF
			qG := (qP >> 8) & 0xFF
			qR := (qP >> 16) & 0xFF
			if (qR > 190 and qG >= 140 and qG <= 245 and qB >= 90 and qB <= 215 and (qR - qB) > 40)
				NumPut(NumGet(qHits, qX, "UChar") + 1, qHits, qX, "UChar")
			qX++
			}
		}
	qGap := Round(CaptureW * 0.035)
	if (qGap < 12)
		qGap := 12
	qMinW := Round(CaptureW * 0.05)
	if (qMinW < 24)
		qMinW := 24
	qBestL := -1
	qBestLen := 0
	qRunS := -1
	qLast := -1
	qX := 0
	while (qX <= CaptureW)
		{
		qOn := false
		if (qX < CaptureW)
			qOn := (NumGet(qHits, qX, "UChar") >= 2)
		if (qOn)
			{
			if (qRunS < 0)
				qRunS := qX
			qLast := qX
			}
		else if (qRunS >= 0 and ((qX - qLast) > qGap or qX = CaptureW))
			{
			if ((qLast - qRunS + 1) > qBestLen)
				{
				qBestLen := qLast - qRunS + 1
				qBestL := qRunS
				}
			qRunS := -1
			}
		qX++
		}
	if (qBestL < 0 or qBestLen < qMinW or qBestLen > CaptureW * 0.85)
		return false
	MiguBarL := FishBarLeft + qBestL
	MiguBarW := qBestLen
	MiguBarFound := true
	return true
}

MiguScan() {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft, FishColor, FishBarColorTolerance
	global MiguFishX, MiguLastX, MiguScanned, MiguFound
	if (MiguScanned)
		return MiguFound
	MiguScanned := true
	MiguFound := false
	MiguFishX := -1
	if (CaptureW < 40 or CaptureH < 6)
		return false

	gkRows := [Floor(CaptureH * 0.30), Floor(CaptureH * 0.55), Floor(CaptureH * 0.85)]
	VarSetCapacity(gkBuf, CaptureW, 0)
	for gkI, gkY in gkRows
		{
		gkOff := gkY * CaptureW * 4
		gkX := 0
		while (gkX < CaptureW)
			{
			gkP := NumGet(pCaptureBits + 0, gkOff + (gkX*4), "UInt")
			if (((gkP >> 16) & 0xFF) < 110 and ((gkP >> 8) & 0xFF) < 35 and (gkP & 0xFF) < 40)
				NumPut(1, gkBuf, gkX, "UChar")
			gkX++
			}
		}
	gkMinW := Round(CaptureW * 0.005)
	if (gkMinW < 3)
		gkMinW := 3
	gkMaxW := Round(CaptureW * 0.034)
	if (gkMaxW < 12)
		gkMaxW := 12
	gkGap := Round(CaptureW * 0.006)
	if (gkGap < 3)
		gkGap := 3
	gkPad := Round(CaptureW * 0.004)
	if (gkPad < 2)
		gkPad := 2
	VarSetCapacity(gkMask, CaptureW, 0)
	gkX := 0
	while (gkX < CaptureW)
		{
		if (!NumGet(gkBuf, gkX, "UChar"))
			{
			gkX++
			continue
			}
		gkA := gkX
		gkLast := gkX
		while (gkX < CaptureW and (NumGet(gkBuf, gkX, "UChar") or (gkX - gkLast) <= gkGap))
			{
			if (NumGet(gkBuf, gkX, "UChar"))
				gkLast := gkX
			gkX++
			}
		gkW := gkLast - gkA + 1
		if (gkW < gkMinW or gkW > gkMaxW)
			continue
		gkM := gkA - gkPad
		if (gkM < 0)
			gkM := 0
		while (gkM <= gkLast + gkPad and gkM < CaptureW)
			{
			NumPut(1, gkMask, gkM, "UChar")
			gkM++
			}
		}

	gkList := ColorListParse(FishColor)
	if (gkList.n < 1)
		return false
	gkTol := FishBarColorTolerance
	if (gkTol < 6)
		gkTol := 6
	gkMinR := 255
	gkMinG := 255
	gkI := 1
	while (gkI <= gkList.n)
		{
		if (gkList.r[gkI] < gkMinR)
			gkMinR := gkList.r[gkI]
		if (gkList.g[gkI] < gkMinG)
			gkMinG := gkList.g[gkI]
		gkI++
		}
	gkMinR := gkMinR - gkTol
	gkMinG := gkMinG - gkTol
	gkFRows := []
	Loop, 5
		{
		gkY := Floor(CaptureH * (A_Index*2 - 1) / 10)
		if (gkY >= CaptureH)
			gkY := CaptureH - 1
		gkFRows.Push(gkY)
		}
	gkFW := Round(CaptureW * 0.03)
	if (gkFW < 8)
		gkFW := 8
	gkCandX := []
	gkCandV := []
	for gkPass, gkRi in [3, 2, 4]
		{
		gkOff := gkFRows[gkRi] * CaptureW * 4
		gkS := -1
		gkX := 0
		while (gkX <= CaptureW)
			{
			gkHit := false
			if (gkX < CaptureW and !NumGet(gkMask, gkX, "UChar"))
				{
				gkP := NumGet(pCaptureBits + 0, gkOff + (gkX*4), "UInt")
				if (((gkP >> 16) & 0xFF) >= gkMinR and ((gkP >> 8) & 0xFF) >= gkMinG)
					gkHit := ColorListHitPx(gkList, gkP, gkTol)
				}
			if (gkHit)
				{
				if (gkS < 0)
					gkS := gkX
				}
			else if (gkS >= 0)
				{
				gkRw := gkX - gkS
				if (gkRw >= 2 and gkRw <= gkFW)
					{
					gkCx := gkS + (gkRw // 2)
					gkV := 0
					for gkI, gkY in gkFRows
						{
						if (MiguFishAt(gkCx, gkY, gkList, gkTol, &gkMask))
							gkV++
						}
					if (gkV >= 4)
						{
						gkCandX.Push(gkCx)
						gkCandV.Push(gkV)
						}
					}
				gkS := -1
				}
			gkX++
			}
		if (gkCandX.MaxIndex())
			break
		}
	if (!gkCandX.MaxIndex())
		return false
	gkBestV := 0
	for gkI, gkV in gkCandV
		{
		if (gkV > gkBestV)
			gkBestV := gkV
		}
	gkBestX := -1
	gkNear := 999999
	for gkI, gkCx in gkCandX
		{
		if (gkCandV[gkI] < gkBestV)
			continue
		if (MiguLastX >= 0)
			{
			gkD := Abs((FishBarLeft + gkCx) - MiguLastX)
			if (gkD < gkNear and gkD <= CaptureW * 0.25)
				{
				gkNear := gkD
				gkBestX := gkCx
				}
			}
		}
	if (gkBestX < 0)
		{
		for gkI, gkCx in gkCandX
			{
			if (gkCandV[gkI] >= gkBestV and (gkBestX < 0 or gkCx < gkBestX))
				gkBestX := gkCx
			}
		}
	MiguFishX := FishBarLeft + gkBestX
	MiguLastX := MiguFishX
	MiguFound := true
	return true
}

MiguFishAt(fx, fy, fList, fTol, pMask) {
	global pCaptureBits, CaptureW, CaptureH
	if (fy < 0 or fy >= CaptureH)
		return false
	fOff := fy * CaptureW * 4
	fI := fx - 5
	if (fI < 0)
		fI := 0
	fE := fx + 5
	if (fE > CaptureW - 1)
		fE := CaptureW - 1
	while (fI <= fE)
		{
		if (!NumGet(pMask + 0, fI, "UChar") and ColorListHitPx(fList, NumGet(pCaptureBits + 0, fOff + (fI*4), "UInt"), fTol))
			return true
		fI++
		}
	return false
}

CastboundScan() {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft
	global CastBarL, CastBarW, CastFishX, CastScanned, CastFound
	global CastPrevL, CastPrevW, CastPrevF, CastSameN, CastSameT, CastStatic, QpcFreq
	if (CastScanned)
		return CastFound
	CastScanned := true
	CastFound := false
	CastBarL := -1
	CastBarW := 0
	CastFishX := -1
	if (CaptureW < 80 or CaptureH < 6)
		return false

	row := CaptureH // 2
	rowOffset := row * CaptureW * 4

	; --- is the minigame even on screen? ----------------------------------------------------
	nTrk := 0
	trkFirst := -1
	trkLast := -1
	x := 0
	while (x < CaptureW)
		{
		px := NumGet(pCaptureBits + 0, rowOffset + (x*4), "UInt")
		tb := px & 0xFF
		tg := (px >> 8) & 0xFF
		tr := (px >> 16) & 0xFF
		tsum := tb + tg + tr
		if ((tb - tg) > 20 and (tr - tg) > 5 and tsum >= 180 and tsum <= 340)
			{
			nTrk++
			if (trkFirst < 0)
				trkFirst := x
			trkLast := x
			}
		x++
		}
	if (nTrk < CaptureW * 0.10)
		return false
	if ((trkLast - trkFirst + 1) < CaptureW * 0.45)
		{
		return false
		}

	cbY1 := CaptureH // 3
	cbY2 := CaptureH // 2
	cbY3 := (CaptureH * 2) // 3
	cbGapMax := Round(CaptureW * 0.035)
	if (cbGapMax < 30)
		cbGapMax := 30
	bestL := -1
	bestLen := 0
	runS := -1
	runE := -1
	gap := 0
	cbX := 0
	while (cbX < CaptureW)
		{
		cbHits := 0
		for cbK, cbYY in [cbY1, cbY2, cbY3]
			{
			px := NumGet(pCaptureBits + 0, (cbYY*CaptureW*4) + (cbX*4), "UInt")
			cbB := px & 0xFF
			cbG := (px >> 8) & 0xFF
			cbR := (px >> 16) & 0xFF
			cbSum := cbB + cbG + cbR
			cbIsTrk := ((cbB - cbG) > 20 and (cbR - cbG) > 5 and cbSum >= 180 and cbSum <= 340)
			cbIsSw := (cbG < 90 and cbB > 130 and (cbB - cbG) > 80 and cbR < 160)
			if (!cbIsTrk and !cbIsSw and cbSum >= 110)
				cbHits++
			}
		if (cbHits >= 2)
			{
			if (runS < 0)
				runS := cbX
			runE := cbX
			gap := 0
			}
		else if (runS >= 0)
			{
			gap++
			if (gap > cbGapMax)
				{
				if (runE - runS + 1 > bestLen)
					{
					bestLen := runE - runS + 1
					bestL := runS
					}
				runS := -1
				gap := 0
				}
			}
		cbX++
		}
	if (runS >= 0 and (runE - runS + 1) > bestLen)
		{
		bestLen := runE - runS + 1
		bestL := runS
		}
	if (bestL >= 0 and bestLen >= 24 and bestLen <= CaptureW * 0.85)
		{
		CastBarL := FishBarLeft + bestL
		CastBarW := bestLen
		}

	; --- fallback: the gap the bar leaves in the purple track --------------------------------
	if (CastBarW <= 0)
		{
		tGap := Round(CaptureW * 0.02)
		if (tGap < 10)
			tGap := 10
		nTrk := 0
		tBest := -1
		tLen := 0
		tRun := -1
		tEnd := -1
		tG := 0
		x := 0
		while (x < CaptureW)
			{
			px := NumGet(pCaptureBits + 0, rowOffset + (x*4), "UInt")
			bb := px & 0xFF
			gg := (px >> 8) & 0xFF
			rr := (px >> 16) & 0xFF
			sum := bb + gg + rr
			isTrk := ((bb - gg) > 20 and (rr - gg) > 5 and sum >= 180 and sum <= 340)
			if (isTrk)
				{
				nTrk++
				if (tRun >= 0)
					{
					tG++
					if (tG > tGap)
						{
						if (tEnd - tRun + 1 > tLen)
							{
							tLen := tEnd - tRun + 1
							tBest := tRun
							}
						tRun := -1
						tG := 0
						}
					}
				}
			else
				{
				if (tRun < 0)
					tRun := x
				tEnd := x
				tG := 0
				}
			x++
			}
		if (tRun >= 0 and (tEnd - tRun + 1) > tLen)
			{
			tLen := tEnd - tRun + 1
			tBest := tRun
			}
		if (nTrk >= CaptureW * 0.25 and tBest >= 0 and tLen >= CaptureW * 0.05 and tLen <= CaptureW * 0.9)
			{
			CastBarL := FishBarLeft + tBest
			CastBarW := tLen
			}
		}

	; --- the sword marker: deep violet, almost no green --------------------------------------
	y1 := CaptureH // 6
	y2 := CaptureH // 2
	y3 := (CaptureH * 5) // 6
	sBest := -1
	sLen := 0
	sRun := -1
	sPrev := -1
	sGap := 0
	x := 0
	while (x < CaptureW)
		{
		hits := 0
		for i, yy in [y1, y2, y3]
			{
			px := NumGet(pCaptureBits + 0, (yy*CaptureW*4) + (x*4), "UInt")
			bb := px & 0xFF
			gg := (px >> 8) & 0xFF
			rr := (px >> 16) & 0xFF
			if (gg < 90 and bb > 130 and (bb - gg) > 80 and rr < 160)
				hits++
			}
		if (hits >= 2)
			{
			if (sRun < 0)
				sRun := x
			sPrev := x
			sGap := 0
			}
		else if (sRun >= 0)
			{
			sGap++
			if (sGap > 6)
				{
				if ((sPrev - sRun + 1) > sLen)
					{
					sLen := sPrev - sRun + 1
					sBest := (sRun + sPrev) // 2
					}
				sRun := -1
				sGap := 0
				}
			}
		x++
		}
	if (sRun >= 0 and (sPrev - sRun + 1) > sLen)
		{
		sLen := sPrev - sRun + 1
		sBest := (sRun + sPrev) // 2
		}
	if (sBest >= 0 and sLen >= 6)
		CastFishX := FishBarLeft + sBest

	DllCall("QueryPerformanceCounter", "Int64*", csNow)
	if (CastBarW > 0 and CastBarL = CastPrevL and CastBarW = CastPrevW and CastFishX = CastPrevF)
		{
		CastSameN := CastSameN + 1
		if (!CastSameT)
			CastSameT := csNow
		}
	else
		{
		CastSameN := 0
		CastSameT := 0
		}
	CastPrevL := CastBarL
	CastPrevW := CastBarW
	CastPrevF := CastFishX
	CastStatic := (CastSameT and ((csNow - CastSameT) / QpcFreq) >= 0.25)

	CastFound := (CastBarW > 0 and CastFishX >= 0)
	return CastFound
}

BarLiveOk(px, po, tol, prev) {
	if (po < 0)
		return prev
	if (Abs(((px >> 16) & 0xFF) - ((po >> 16) & 0xFF)) <= tol and Abs(((px >> 8) & 0xFF) - ((po >> 8) & 0xFF)) <= tol and Abs((px & 0xFF) - (po & 0xFF)) <= tol)
		return -1
	return px
}

BarOneColor(px) {
	o := {n: 1, r: [(px >> 16) & 0xFF], g: [(px >> 8) & 0xFF], b: [px & 0xFF]}
	return o
}

BarPixAt(x, y) {
	global pCaptureBits, CaptureW, CaptureH
	if (x < 0 or x >= CaptureW or y < 0 or y >= CaptureH)
		return -1
	return NumGet(pCaptureBits + 0, (y*CaptureW*4) + (x*4), "UInt") & 0xFFFFFF
}

BarByTrackContrast(row, ByRef bl, ByRef bw) {
	global CaptureH, FishBarLeft
	bl := -1
	bw := 0
	if (!TrackRunAt(row, s0, e0))
		return false
	w0 := e0 - s0 + 1
	slack := Round(w0 * 0.06)
	if (slack < 6)
		slack := 6
	dy := Round(CaptureH * 0.15)
	if (dy < 2)
		dy := 2
	for i, sgn in [-1, 1]
		{
		ry := row + (sgn * dy)
		if (ry < 1)
			ry := 1
		if (ry > CaptureH - 2)
			ry := CaptureH - 2
		if (ry = row)
			continue
		if (!TrackRunAt(ry, s1, e1) or Abs(s1 - s0) > slack or Abs(e1 - e0) > slack)
			return false
		}
	bl := FishBarLeft + s0
	bw := w0
	return true
}

TrackRunAt(row, ByRef rs, ByRef re) {
	global pCaptureBits, CaptureW, CaptureH
	rs := -1
	re := -1
	if (row < 0 or row >= CaptureH or CaptureW < 40)
		return false
	rowOff := row * CaptureW * 4
	VarSetCapacity(tcHist, 64 * 4, 0)
	x := 0
	while (x < CaptureW)
		{
		px := NumGet(pCaptureBits + 0, rowOff + (x*4), "UInt")
		v := ((((px & 0xFF) + ((px >> 8) & 0xFF) + ((px >> 16) & 0xFF)) // 3) // 4)
		NumPut(NumGet(tcHist, v*4, "UInt") + 1, tcHist, v*4, "UInt")
		x++
		}
	half := CaptureW // 2
	acc := 0
	med := 0
	b := 0
	while (b < 64)
		{
		acc += NumGet(tcHist, b*4, "UInt")
		if (acc >= half)
			{
			med := (b * 4) + 2
			break
			}
		b++
		}
	thr := med * 2
	if (thr < med + 15)
		thr := med + 15
	bestLen := 0
	bestS := -1
	runS := -1
	runE := -1
	x := 0
	while (x <= CaptureW)
		{
		on := false
		if (x < CaptureW)
			{
			px := NumGet(pCaptureBits + 0, rowOff + (x*4), "UInt")
			on := ((((px & 0xFF) + ((px >> 8) & 0xFF) + ((px >> 16) & 0xFF)) // 3) > thr)
			}
		if (on)
			{
			if (runS < 0)
				runS := x
			runE := x
			}
		else if (runS >= 0 and ((x - runE) > 20 or x = CaptureW))
			{
			if ((runE - runS + 1) > bestLen)
				{
				bestLen := runE - runS + 1
				bestS := runS
				}
			runS := -1
			}
		x++
		}
	if (bestS < 0 or bestLen < 40)
		return false
	rs := bestS
	re := bestS + bestLen - 1
	return true
}

BarEndInside(row, x, dir) {
	global pCaptureBits, CaptureW, CaptureH
	if (row < 0 or row >= CaptureH)
		return false
	xo := x + (dir * 10)
	xi := x - (dir * 18)
	if (xo < 0 or xo >= CaptureW or xi < 0 or xi >= CaptureW)
		return false
	rowOffset := row * CaptureW * 4
	po := NumGet(pCaptureBits + 0, rowOffset + (xo*4), "UInt")
	pi := NumGet(pCaptureBits + 0, rowOffset + (xi*4), "UInt")
	if (Abs(((po >> 16) & 0xFF) - ((pi >> 16) & 0xFF)) > 40)
		return false
	if (Abs(((po >> 8) & 0xFF) - ((pi >> 8) & 0xFF)) > 40)
		return false
	if (Abs((po & 0xFF) - (pi & 0xFF)) > 40)
		return false
	return true
}

BarColRef() {
	global BarColRing
	if (!IsObject(BarColRing) or BarColRing.MaxIndex() < 3)
		return 0
	return MedianOf(BarColRing)
}

FindBarByColor() {
	global BarLeftColor, BarRightColor, BarColorTolerance, RunLeft, RunWidth, BarScanRow, BarColRing, BarColT, QpcFreq
	global CaptureH, CaptureW, FishBarLeft, LastBarL, LastBarR
	global BarLiveL, BarLiveR, BarLiveMiss, BarWLive, BarLiveOnlyAt, MgInPlay
	if (BarLeftColor = "" or BarRightColor = "")
		return false
	row := BarScanRow
	if (row < 0 or row >= CaptureH)
		row := CaptureH // 2
	lList := ColorListParse(BarLeftColor)
	rList := ColorListParse(BarRightColor)
	if (lList.n < 1 or rList.n < 1)
		return false

	adTol := BarColorTolerance + 24
	lLive := (MgInPlay and BarLiveL >= 0) ? BarOneColor(BarLiveL) : 0
	rLive := (MgInPlay and BarLiveR >= 0) ? BarOneColor(BarLiveR) : 0

	l := -1
	r := -1
	if (LastBarL >= 0)
		{
		lx := Round(LastBarL - FishBarLeft)
		if (lLive)
			l := ColorListFirstX(lLive, adTol, row, lx - 70, lx + 70)
		if (l < 0)
			l := ColorListFirstX(lList, BarColorTolerance, row, lx - 70, lx + 70)
		}
	if (LastBarR >= 0)
		{
		rx := Round(LastBarR - FishBarLeft)
		if (rLive)
			r := ColorListLastX(rLive, adTol, row, rx - 70, rx + 70)
		if (r < 0)
			r := ColorListLastX(rList, BarColorTolerance, row, rx - 70, rx + 70)
		}
	if (l < 0)
		l := ColorListFirstX(lList, BarColorTolerance, row, 0, CaptureW - 1)
	if (r < 0)
		r := ColorListLastX(rList, BarColorTolerance, row, 0, CaptureW - 1)

	if (l < 0 or r < 0)
		{
		Loop, 3
			{
			y2 := Floor(CaptureH * (A_Index*2 - 1) / 6)
			if (l < 0)
				l := ColorListFirstX(lList, BarColorTolerance, y2, 0, CaptureW - 1)
			if (r < 0)
				r := ColorListLastX(rList, BarColorTolerance, y2, 0, CaptureW - 1)
			if (l >= 0 and r >= 0)
				break
			}
		}
	tcUsed := false
	refW := BarColRef()
	DllCall("QueryPerformanceCounter", "Int64*", tcNow)
	if (MgInPlay and refW > 8 and BarColT and ((tcNow - BarColT) / QpcFreq) <= 3.0)
		{
		curW := (l >= 0 and r > l) ? (r - l + 1) : 0
		if (curW < refW * 0.9 and BarByTrackContrast(row, tcL, tcW) and Abs(tcW - refW) <= refW * 0.25)
			{
			l := tcL
			r := tcL + tcW - 1
			tcUsed := true
			}
		}
	if (!tcUsed and l >= 0 and r > l)
		{
		if (BarEndInside(row, Round(r - FishBarLeft), 1) or BarEndInside(row, Round(l - FishBarLeft), -1))
			{
			if (BarByTrackContrast(row, tcL, tcW) and tcW >= (r - l + 1) * 1.3 and tcW <= CaptureW * 0.75)
				{
				if (tcL <= l + 10 and (tcL + tcW - 1) >= r - 10)
					{
					l := tcL
					r := tcL + tcW - 1
					tcUsed := true
					}
				}
			}
		}

	if (l < 0 or r < 0 or r <= l or (r - l + 1) > CaptureW * 0.75)
		{
		LastBarL := -1
		LastBarR := -1
		BarLiveMiss := BarLiveMiss + 1
		if (BarLiveMiss > 12)
			{
			BarLiveL := -1
			BarLiveR := -1
			BarWLive := -1
			BarLiveOnlyAt := 0
			}
		return false
		}
	LastBarL := l
	LastBarR := r
	if (tcUsed)
		{
		LastBarL := -1
		LastBarR := -1
		}
	RunLeft := l
	RunWidth := r - l + 1
	if (!tcUsed)
		{
		if (!IsObject(BarColRing))
			BarColRing := []
		BarColRing.Push(RunWidth)
		if (BarColRing.MaxIndex() > 5)
			BarColRing.RemoveAt(1)
		BarColT := tcNow
		}
	BarScanRow := row
	BarLiveMiss := 0

	pl := BarPixAt(Round(l - FishBarLeft) + 2, row)
	pr := BarPixAt(Round(r - FishBarLeft) - 2, row)
	cfgOk := false
	if (pl >= 0 and ColorListHitPx(lList, pl, BarColorTolerance))
		cfgOk := true
	if (pr >= 0 and ColorListHitPx(rList, pr, BarColorTolerance))
		cfgOk := true
	if (cfgOk)
		BarLiveOnlyAt := 0
	else
		{
		if (!BarLiveOnlyAt)
			BarLiveOnlyAt := A_TickCount
		else if ((A_TickCount - BarLiveOnlyAt) > 6000)
			{
			BarLiveL := -1
			BarLiveR := -1
			BarWLive := -1
			BarLiveOnlyAt := 0
			LastBarL := -1
			LastBarR := -1
			return false
			}
		}
	if (BarWLive <= 0 or Abs(RunWidth - BarWLive) <= (BarWLive * 0.35))
		{
		if (pl >= 0)
			BarLiveL := BarLiveOk(pl, BarPixAt(Round(l - FishBarLeft) - 10, row), adTol, BarLiveL)
		if (pr >= 0)
			BarLiveR := BarLiveOk(pr, BarPixAt(Round(r - FishBarLeft) + 10, row), adTol, BarLiveR)
		}
	BarWLive := RunWidth
	return true
}

MinigameVisible(minRun) {
	global CaptureW, BarRowAgreement, RunWidth, BarLeftColor, BarRightColor, SpecialRod
	global RunLeft, VgBarL, VgBarW, BfThal, BfNate
	if (BfThal or BfNate)
		return ThalBarScan(BfNate ? "nate" : "thal")
	if (SpecialRod = "Castbound" or SpecialRod = "Remembrance" or SpecialRod = "MiguRod" or SpecialRod = "Halibut Harpoon"
		or SpecialRod = "Tryhard Rod")
		return BarPresent()
	if (SpecialRod = "Verdant Oath")
		{
		if (!VerdantBarScan())
			return false
		RunLeft := VgBarL
		RunWidth := VgBarW
		return true
		}
	if (BarLeftColor != "" and BarRightColor != "")
		return FindBarByColor()
	if (!CalibrateBarRow(minRun))
		return false
	if (BarRowAgreement < 3)
		return false
	if (RunWidth > CaptureW * 0.75)
		return false
	return true
}

ColStats(x, ys, ByRef m, ByRef sd) {
	global pCaptureBits, CaptureW
	n := ys.MaxIndex()
	vals := []
	total := 0
	for i, y in ys
		{
		px := NumGet(pCaptureBits + 0, (y*CaptureW*4) + (x*4), "UInt")
		l := ((px & 0xFF) + ((px >> 8) & 0xFF) + ((px >> 16) & 0xFF)) // 3
		vals[i] := l
		total += l
		}
	m := total / n
	q := 0
	for i, l in vals
		q += (l-m)*(l-m)
	sd := Sqrt(q/n)
}

FindFishBand(xFrom, xTo, barKnown) {
	global CaptureW, CaptureH, FishBarLeft, RunLeft, RunWidth, LastFishX
	ys := []
	Loop, 7
		{
		ry := Floor(CaptureH * (A_Index*2 - 1) / 14)
		if (ry >= CaptureH)
			ry := CaptureH - 1
		ys.Push(ry)
		}
	off := Round(CaptureW * 0.025)
	if (off < 10)
		off := 10
	if (xFrom < off)
		xFrom := off
	if (xTo > CaptureW - off - 1)
		xTo := CaptureW - off - 1
	if (xFrom > xTo)
		return -1

	means := []
	sds := []
	x := xFrom - off
	while (x <= xTo + off)
		{
		ColStats(x, ys, m, sd)
		means[x] := m
		sds[x] := sd
		x++
		}

	bestC := -1
	bestScore := -1
	bandStart := -1
	x := xFrom
	while (x <= xTo + 1)
		{
		ok := false
		if (x <= xTo and sds[x] <= 25)
			{
			dl := means[x] - means[x-off]
			dr := means[x] - means[x+off]
			cmin := (Abs(dl) < Abs(dr)) ? Abs(dl) : Abs(dr)
			if (cmin >= 8 and ((dl > 0) = (dr > 0)))
				ok := true
			}
		if (ok)
			{
			if (bandStart < 0)
				bandStart := x
			}
		else if (bandStart >= 0)
			{
			w := x - bandStart
			if (w >= 5 and w <= 14)
				{
				c := Round(bandStart + w/2)
				dl := means[c] - means[c-off]
				dr := means[c] - means[c+off]
				peak := (Abs(dl) < Abs(dr)) ? Abs(dl) : Abs(dr)
				score := (LastFishX >= 0) ? (100000 - Abs((FishBarLeft + c) - LastFishX)) : peak
				if (score > bestScore)
					{
					bestScore := score
					bestC := c
					}
				}
			bandStart := -1
			}
		x++
		}
	if (bestC < 0)
		return -1
	return FishBarLeft + bestC
}

StripHasFishLine() {
	global CaptureW, CaptureH, BarScanRow
	off := Round(CaptureW * 0.025)
	if (off < 10)
		off := 10
	checkRows := []
	Loop, 5
		{
		ry := Floor(CaptureH * (A_Index*2 - 1) / 10)
		if (ry >= CaptureH)
			ry := CaptureH - 1
		checkRows.Push(ry)
		}
	xStart := off
	xEnd := CaptureW - off - 1
	x := xStart
	while (x <= xEnd)
		{
		if (IsDarkNotch(x, BarScanRow, off))
			{
			votes := 0
			for i, ry in checkRows
				{
				if (IsDarkNotch(x, ry, off))
					votes++
				}
			if (votes >= 3)
				return true
			}
		x++
		}
	return false
}

FindColorCenter(targetBGR, tol) {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft
	tB := (targetBGR >> 16) & 0xFF
	tG := (targetBGR >> 8) & 0xFF
	tR := targetBGR & 0xFF
	Loop, 5
		{
		y := Floor(CaptureH * (A_Index*2 - 1) / 10)
		if (y < 0)
			y := 0
		if (y >= CaptureH)
			y := CaptureH - 1
		rowOffset := y * CaptureW * 4
		runStart := -1
		runEnd := -1
		x := 0
		while (x < CaptureW)
			{
			px := NumGet(pCaptureBits + 0, rowOffset + (x*4), "UInt")
			b := px & 0xFF
			g := (px >> 8) & 0xFF
			r := (px >> 16) & 0xFF
			if (Abs(r-tR) <= tol and Abs(g-tG) <= tol and Abs(b-tB) <= tol)
				{
				if (runStart < 0)
					runStart := x
				runEnd := x
				}
			else if (runStart >= 0 and (x - runEnd) > 4)
				break
			x++
			}
		if (runStart >= 0)
			return FishBarLeft + ((runStart + runEnd) / 2)
		}
	return -1
}

GetFishPos() {
	global FishBarColorTolerance, LastFishX, CaptureW, CaptureH, FishBarLeft, FishColor, BarScanRow
	global RelLock, SpecialRod, PinFishX, ControlMode, LineFishX, NoiseFishX, CastFishX, RemTargetX, MiguFishX, HaliFishX
	global TryFishX, BfThal, BfRandom, BfNate, FishMissN
	if (SpecialRod = "Castbound")
		{
		CastboundScan()
		return CastFishX
		}
	if (SpecialRod = "Halibut Harpoon")
		{
		if (HalibutBarScan())
			return HaliFishX
		return -1
		}
	if (SpecialRod = "Noiseform")
		{
		NoiseScan()
		return NoiseFishX
		}
	if (SpecialRod = "Remembrance")
		{
		if (RemembranceScan())
			return RemTargetX
		return -1
		}
	if (SpecialRod = "MiguRod")
		{
		if (MiguScan())
			return MiguFishX
		return -1
		}
	if (SpecialRod = "Tryhard Rod")
		{
		TryhardScan()
		return TryFishX
		}
	if (ControlMode = "Lines")
		{
		LineScan()
		if (LineFishX >= 0)
			{
			if (SpecialRod = "Verdant Oath")
				LastFishX := LineFishX
			return LineFishX
			}
		}
	if (SpecialRod = "Verdant Oath")
		return VerdantFishX()
	if (SpecialRod = "Pinions Aria")
		{
		PinionScan()
		if (PinFishX >= 0)
			return PinFishX
		}
	; Thalassar's Ruin: the profile's fish colours mean nothing on its bar; keep the last place
	if (BfThal or BfRandom or BfNate)
		{
		tfx := BfThal ? ThalFishX() : BfNate ? NateFishX() : RandFishX()
		if (tfx < 0)
			tfx := FishIconX()
		if (tfx >= 0)
			LastFishX := tfx
		return (tfx >= 0) ? tfx : LastFishX
		}
	if (RelLock = 1)
		{
		rfx := FindFishRelative()
		if (rfx >= 0)
			return rfx
		}
	fList := ColorListParse(FishColor)
	tol := FishBarColorTolerance
	row := BarScanRow
	if (row < 0 or row >= CaptureH)
		row := CaptureH // 2

	if (LastFishX >= 0)
		{
		lx := Round(LastFishX - FishBarLeft)
		fx := ColorListCenterX(fList, tol, row, lx - 55, lx + 55)
		if (fx >= 0)
			{
			LastFishX := fx, FishMissN := 0
			return fx
			}
		}
	fx := ColorListCenterX(fList, tol, row, 0, CaptureW - 1)
	if (fx >= 0)
		{
		LastFishX := fx, FishMissN := 0
		return fx
		}
	Loop, 3
		{
		y2 := Floor(CaptureH * (A_Index*2 - 1) / 6)
		fx := ColorListCenterX(fList, tol, y2, 0, CaptureW - 1)
		if (fx >= 0)
			{
			LastFishX := fx, FishMissN := 0
			return fx
			}
		}
	fx := FindFishBand(0, CaptureW - 1, true)
	if (fx >= 0)
		{
		LastFishX := fx, FishMissN := 0
		return fx
		}
	; normal rods: the fish icon above the track - only once the line has been missed 3 frames in a
	;   row, and only near where the fish was (one missed frame keeps the last place, as before)
	FishMissN := FishMissN + 1
	if (SpecialRod = "None" and FishMissN >= 3)
		{
		fx := FishIconX()
		if (fx >= 0 and (LastFishX < 0 or Abs(fx - LastFishX) <= CaptureW * 0.15))
			{
			LastFishX := fx
			return fx
			}
		}
	return LastFishX
}

GetFishX() {
	global CaptureW, CaptureH, FishBarLeft, BarScanRow, RunLeft, RunWidth, LastFishX
	y := BarScanRow
	if (y < 0 or y >= CaptureH)
		y := CaptureH // 2
	off := Round(CaptureW * 0.025)
	if (off < 10)
		off := 10
	ref := (LastFishX >= 0) ? LastFishX : (RunLeft + RunWidth/2)

	checkRows := []
	Loop, 5
		{
		ry := Floor(CaptureH * (A_Index*2 - 1) / 10)
		if (ry < 0)
			ry := 0
		if (ry >= CaptureH)
			ry := CaptureH - 1
		checkRows.Push(ry)
		}

	bestX := -1
	bestDist := 999999
	x := off
	while (x < CaptureW - off)
		{
		if (IsDarkNotch(x, y, off))
			{
			votes := 0
			for i, ry in checkRows
				{
				if (IsDarkNotch(x, ry, off))
					votes++
				}
			if (votes >= 3)
				{
				cx := FishBarLeft + x
				d := Abs(cx - ref)
				if (d < bestDist)
					{
					bestDist := d
					bestX := cx
					}
				}
			}
		x++
		}
	if (bestX < 0)
		return -1
	LastFishX := bestX
	return bestX
}

IsDarkNotch(x, y, off) {
	global pCaptureBits, CaptureW, CaptureH
	if (y < 0 or y >= CaptureH or x < off or x >= CaptureW - off)
		return false
	rowOffset := y * CaptureW * 4
	pc := NumGet(pCaptureBits + 0, rowOffset + (x*4), "UInt")
	pl := NumGet(pCaptureBits + 0, rowOffset + ((x-off)*4), "UInt")
	pr := NumGet(pCaptureBits + 0, rowOffset + ((x+off)*4), "UInt")
	c := ((pc & 0xFF) + ((pc >> 8) & 0xFF) + ((pc >> 16) & 0xFF)) // 3
	lN := ((pl & 0xFF) + ((pl >> 8) & 0xFF) + ((pl >> 16) & 0xFF)) // 3
	rN := ((pr & 0xFF) + ((pr >> 8) & 0xFF) + ((pr >> 16) & 0xFF)) // 3
	navg := (lN + rN) // 2
	margin := Round(navg * 0.25)
	if (margin < 8)
		margin := 8
	return (lN - c >= margin and rN - c >= margin)
}

FindColorX(targetHex, tol) {
	global pCaptureBits, CaptureW, CaptureH, FishBarLeft
	tB := (targetHex >> 16) & 0xFF
	tG := (targetHex >> 8) & 0xFF
	tR := targetHex & 0xFF
	Loop, 5
		{
		y := Floor(CaptureH * (A_Index*2 - 1) / 10)
		if (y < 0)
			y := 0
		if (y >= CaptureH)
			y := CaptureH - 1
		rowOffset := y * CaptureW * 4
		Loop, % CaptureW
			{
			x := A_Index - 1
			px := NumGet(pCaptureBits + 0, rowOffset + (x*4), "UInt")
			b := px & 0xFF
			g := (px >> 8) & 0xFF
			r := (px >> 16) & 0xFF
			if (Abs(r-tR) <= tol and Abs(g-tG) <= tol and Abs(b-tB) <= tol)
				return FishBarLeft + x
			}
		}
	return -1
}


BGR(hex) {
	r := "0x" . SubStr(hex,1,2)
	g := "0x" . SubStr(hex,3,2)
	b := "0x" . SubStr(hex,5,2)
	return (b<<16) | (g<<8) | r
}

EnsureBrush(ByRef hBrush, hexColor) {
	if (!hBrush)
		hBrush := DllCall("CreateSolidBrush", "UInt", BGR(hexColor), "Ptr")
	return hBrush
}

WM_CTLCOLOREDIT(wParam, lParam, msg, hwnd) {
	global hBrushInput, ColorInputBGR, ColorInput, hMgCodeBox, hBrushWhite, ColorTextBGR
	if (hMgCodeBox and lParam = hMgCodeBox)
		{
		DllCall("SetTextColor", "Ptr", wParam, "UInt", 0x101010)
		DllCall("SetBkColor", "Ptr", wParam, "UInt", 0xFFFFFF)
		return EnsureBrush(hBrushWhite, "FFFFFF")
		}
	; soft text instead of pure white on near-black (easier on the eyes)
	DllCall("SetBkMode", "Ptr", wParam, "Int", 1)
	DllCall("SetTextColor", "Ptr", wParam, "UInt", ColorTextBGR)
	DllCall("SetBkColor", "Ptr", wParam, "UInt", ColorInputBGR)
	return EnsureBrush(hBrushInput, ColorInput)
}

 ; Dark controls without the glare: dropdowns get the dark combo-box theme, inputs swap the bright
;   themed frame for a thin dark border.
BfThemeCtrl(h) {
	WinGetClass, cls, ahk_id %h%
	if (cls = "ComboBox")
		{
		DllCall("uxtheme\SetWindowTheme", "Ptr", h, "Str", "DarkMode_CFD", "Ptr", 0)
		return
		}
	DllCall("uxtheme\SetWindowTheme", "Ptr", h, "Str", "DarkMode_Explorer", "Ptr", 0)
	if (cls = "Edit")
		{
		WinSet, ExStyle, -0x200, ahk_id %h%
		WinSet, Style, +0x800000, ahk_id %h%
		DllCall("SetWindowPos", "Ptr", h, "Ptr", 0, "Int", 0, "Int", 0, "Int", 0, "Int", 0, "UInt", 0x37)   ; frame changed, no move/size/z/activate
		}
}

; the open list of a dropdown
WM_CTLCOLORLISTBOX(wParam, lParam, msg, hwnd) {
	global hBrushInput, ColorInputBGR, ColorInput, ColorTextBGR
	DllCall("SetTextColor", "Ptr", wParam, "UInt", ColorTextBGR)
	DllCall("SetBkColor", "Ptr", wParam, "UInt", ColorInputBGR)
	return EnsureBrush(hBrushInput, ColorInput)
}

WM_CTLCOLORBTN(wParam, lParam, msg, hwnd) {
	global hBrushBG, ColorTextBGR, ColorBG
	DllCall("SetBkMode", "Ptr", wParam, "Int", 1)
	DllCall("SetTextColor", "Ptr", wParam, "UInt", ColorTextBGR)
	return EnsureBrush(hBrushBG, ColorBG)
}

WM_MOUSEMOVE(wParam, lParam, msg, hwnd) {
	global IconTips
	static lastHwnd := 0
	if (hwnd = lastHwnd)
		return
	lastHwnd := hwnd
	BfHoverSet(hwnd)
	if (IsObject(IconTips) and IconTips.HasKey(hwnd))
		{
		ToolTip, % IconTips[hwnd], , , 3
		SetTimer, ClearIconTip, 120
		}
	else
		Tip(3, "")
}

WM_SETCURSOR(wParam, lParam, msg, hwnd) {
	global hVersionsBtn
	if ((hVersionsBtn and wParam = hVersionsBtn) or BfHoverable(wParam))
		{
		DllCall("SetCursor", "Ptr", DllCall("LoadCursor", "Ptr", 0, "Ptr", 32649, "Ptr"))
		return true
		}
}

WM_MOUSEWHEEL(wParam, lParam, msg, hwnd) {
	global hFaqBox, hLogsLV, GuiHwnd, SIDEW, HEADH, BARH, DpiF
	mwD := (wParam >> 16) & 0xFFFF
	if (mwD > 32767)
		mwD -= 65536
	MouseGetPos, , , , mwCtl, 2
	if (hLogsLV and mwCtl = hLogsLV)
		return
	if (hFaqBox and mwCtl = hFaqBox)
		{
		mwLines := (mwD > 0) ? -3 : 3
		SendMessage, 0xB6, 0, %mwLines%, , ahk_id %hFaqBox%
		return 0
		}
	if (!GuiHwnd)
		return
	mwSx := lParam & 0xFFFF
	if (mwSx > 32767)
		mwSx -= 65536
	mwSy := (lParam >> 16) & 0xFFFF
	if (mwSy > 32767)
		mwSy -= 65536
	VarSetCapacity(mwPt, 8, 0)
	NumPut(mwSx, mwPt, 0, "Int")
	NumPut(mwSy, mwPt, 4, "Int")
	DllCall("ScreenToClient", "Ptr", GuiHwnd, "Ptr", &mwPt)
	mwCx := NumGet(mwPt, 0, "Int") / DpiF
	mwCy := NumGet(mwPt, 4, "Int") / DpiF
	if (mwCx < SIDEW or mwCy < HEADH + BARH)
		return
	ScrollBy((mwD > 0) ? -66 : 66)
	return 0
}

WM_CTLCOLORSTATIC(wParam, lParam, msg, hwnd) {
	global hBrushBG, hBrushGreen, hBrushRed, hStartStopBtnHwnd, SpecialBrushes, MacroRunning, ColorTextBGR
	global ColorBG, ColorGreen, ColorRed, hFrzGui, BfHoverH, hLogsTunePic
	if (hFrzGui and DllCall("GetParent", "Ptr", lParam, "Ptr") = hFrzGui)
		return
	DllCall("SetBkMode", "Ptr", wParam, "Int", 1)
	if (hLogsTunePic and lParam = hLogsTunePic)
		return DllCall("GetStockObject", "Int", 5, "Ptr")   ; NULL_BRUSH: the picture covers it all
	hov := (BfHoverH and lParam = BfHoverH)
	if (lParam = hStartStopBtnHwnd)
		{
		DllCall("SetTextColor", "Ptr", wParam, "UInt", 0xFFFFFF)
		b := MacroRunning ? EnsureBrush(hBrushRed, ColorRed) : EnsureBrush(hBrushGreen, ColorGreen)
		return hov ? BfHoverBrush(b) : b
		}
	if (IsObject(SpecialBrushes) and SpecialBrushes.HasKey(lParam))
		{
		e := SpecialBrushes[lParam]
		if (e.brush)
			{
			DllCall("SetTextColor", "Ptr", wParam, "UInt", e.text)
			return hov ? BfHoverBrush(e.brush) : e.brush
			}
		}
	DllCall("SetTextColor", "Ptr", wParam, "UInt", ColorTextBGR)
	return EnsureBrush(hBrushBG, ColorBG)
}

;---- small bits of motion: hover, the running chip, nothing while fishing -------------------------

; Animations only run while the macro is stopped, so they never take time from a fight or a cast.
BfAnimOk() {
	global MacroRunning
	return !MacroRunning
}

; anything drawn as a button (a clickable text with its own colour) lights up under the mouse
BfHoverable(h) {
	global SpecialBrushes, hStartStopBtnHwnd
	if (!h)
		return false
	if (h = hStartStopBtnHwnd)
		return true
	if (!IsObject(SpecialBrushes) or !SpecialBrushes.HasKey(h) or !SpecialBrushes[h].brush)
		return false
	WinGetClass, cls, ahk_id %h%
	if (cls != "Static")
		return false
	return (DllCall("GetWindowLong", "Ptr", h, "Int", -16, "UInt") & 0x100) != 0   ; SS_NOTIFY = clickable
}

BfHoverSet(h) {
	global BfHoverH
	h := BfHoverable(h) ? h + 0 : 0
	if (h = BfHoverH)
		return
	old := BfHoverH
	BfHoverH := h
	if (old)
		DllCall("RedrawWindow", "Ptr", old, "Ptr", 0, "Ptr", 0, "UInt", 0x0105)
	if (h)
		{
		DllCall("RedrawWindow", "Ptr", h, "Ptr", 0, "Ptr", 0, "UInt", 0x0105)
		SetTimer, BfHoverCheck, 50
		}
}

; the same colour a touch lighter (one brush per colour, made once)
BfHoverBrush(hBrush) {
	static cache := {}
	if (cache.HasKey(hBrush))
		return cache[hBrush]
	VarSetCapacity(lb, 16, 0)
	if (!DllCall("GetObject", "Ptr", hBrush, "Int", 16, "Ptr", &lb))
		return hBrush
	c := NumGet(lb, 4, "UInt")
	r := c & 0xFF, g := (c >> 8) & 0xFF, b := (c >> 16) & 0xFF
	f := ((r + g + b) / 3 > 140) ? -0.12 : 0.16   ; bright buttons darken a little, dark ones lighten
	if (f > 0)
		r += (255 - r) * f, g += (255 - g) * f, b += (255 - b) * f
	else
		r *= 1 + f, g *= 1 + f, b *= 1 + f
	nb := DllCall("CreateSolidBrush", "UInt", (Round(b) << 16) | (Round(g) << 8) | Round(r), "Ptr")
	cache[hBrush] := nb ? nb : hBrush
	return cache[hBrush]
}

BfHoverCheck:
MouseGetPos, , , , BfHovNow, 2
if (BfHovNow + 0 != BfHoverH)
	{
	SetTimer, BfHoverCheck, Off
	BfHoverSet(BfHovNow)
	}
return

; the Running chip breathes while the macro runs and the window is open
BfChipPulse:
if (!MacroRunning or !hRunStatus)
	{
	SetTimer, BfChipPulse, Off
	return
	}
if (!GuiHwnd or !DllCall("IsWindowVisible", "Ptr", GuiHwnd))
	return
BfChipOn := !BfChipOn
SpecialBrushes[hRunStatus] := {brush: BfChipOn ? hBrushGreen : EnsureBrush(hBrushGreenDim, "15803D"), text: 0x101010}
DllCall("RedrawWindow", "Ptr", hRunStatus, "Ptr", 0, "Ptr", 0, "UInt", 0x0105)
return

;====================================================================================================;

CtrlSnapPos(h, ByRef cx, ByRef cy, ByRef cw, ByRef ch) {
	global GuiHwnd, DpiF
	VarSetCapacity(sr, 16, 0)
	DllCall("GetWindowRect", "Ptr", h, "Ptr", &sr)
	VarSetCapacity(sp, 8, 0)
	NumPut(NumGet(sr, 0, "Int"), sp, 0, "Int")
	NumPut(NumGet(sr, 4, "Int"), sp, 4, "Int")
	DllCall("ScreenToClient", "Ptr", GuiHwnd, "Ptr", &sp)
	cx := Round(NumGet(sp, 0, "Int") / DpiF)
	cy := Round(NumGet(sp, 4, "Int") / DpiF)
	cw := Round((NumGet(sr, 8, "Int") - NumGet(sr, 0, "Int")) / DpiF)
	ch := Round((NumGet(sr, 12, "Int") - NumGet(sr, 4, "Int")) / DpiF)
}

SnapshotBase(lst) {
	global CtrlBaseX, CtrlBaseY, CtrlW, CtrlH
	for i, h in lst
		{
		if (CtrlBaseY.HasKey(h))
			continue
		CtrlSnapPos(h, cx, cy, cw, ch)
		CtrlBaseX[h] := cx
		CtrlBaseY[h] := cy
		CtrlW[h] := cw
		CtrlH[h] := ch
		}
}

SetBase(h, x, y) {
	global CtrlBaseX, CtrlBaseY, CtrlW, CtrlH
	CtrlBaseX[h] := x
	CtrlBaseY[h] := y
	if (!CtrlH.HasKey(h) or !CtrlW.HasKey(h))
		{
		CtrlSnapPos(h, cx, cy, cw, ch)
		CtrlW[h] := cw
		CtrlH[h] := ch
		}
}

ShowList(lst, cond) {
	for i, h in lst
		GuiControl, % (cond ? "1:Show" : "1:Hide"), %h%
}

CollectVisible() {
	global AllManaged, VisibleCtrls
	VisibleCtrls := []
	for i, h in AllManaged
		{
		if (DllCall("GetWindowLong", "Ptr", h, "Int", -16) & 0x10000000)
			VisibleCtrls.Push(h)
		}
}

ApplyScroll() {
	global VisibleCtrls, CtrlBaseX, CtrlBaseY, CtrlW, CtrlH, CtrlRgnR, CtrlClip
	global SecScroll, SecMaxScroll, TargetSection, WINH, WINW, SecTopEdge, GuiHwnd
	global SbTrack, SbThumb, SbTrackH, SbThumbH, SbShown, DpiF
	bot := 0
	for i, h in VisibleCtrls
		{
		if (!CtrlBaseY.HasKey(h))
			continue
		bb := CtrlBaseY[h] + CtrlH[h]
		if (bb > bot)
			bot := bb
		}
	mx := bot + 14 - WINH
	if (mx < 0)
		mx := 0
	SecMaxScroll := mx
	off := SecScroll.HasKey(TargetSection) ? SecScroll[TargetSection] : 0
	if (off > mx)
		off := mx
	if (off < 0)
		off := 0
	SecScroll[TargetSection] := off

	if (SbTrack and SbThumb)
		{
		SbTop := SecTopEdge + 6
		SbH := WINH - SbTop - 12
		SbX := WINW - 15
		if (mx <= 0 or SbH < 40)
			{
			if (SbShown != 0)
				{
				SbShown := 0
				GuiControl, 1:Hide, %SbTrack%
				GuiControl, 1:Hide, %SbThumb%
				}
			}
		else
			{
			SbView := WINH - SecTopEdge
			SbTh := Round(SbH * SbView / (SbView + mx))
			if (SbTh < 30)
				SbTh := 30
			if (SbTh > SbH)
				SbTh := SbH
			SbY := SbTop + Round((SbH - SbTh) * off / mx)
			GuiControl, 1:Move, %SbTrack%, % "x" . SbX . " y" . SbTop . " w9 h" . SbH
			GuiControl, 1:Move, %SbThumb%, % "x" . SbX . " y" . SbY . " w9 h" . SbTh
			if (SbTrackH != SbH)
				{
				SbTrackH := SbH
				SbRgn := DllCall("CreateRoundRectRgn", "Int", 0, "Int", 0, "Int", Round(9 * DpiF) + 1, "Int", Round(SbH * DpiF) + 1
					, "Int", Round(9 * DpiF), "Int", Round(9 * DpiF), "Ptr")
				DllCall("SetWindowRgn", "Ptr", SbTrack, "Ptr", SbRgn, "Int", true)
				}
			if (SbThumbH != SbTh)
				{
				SbThumbH := SbTh
				SbRgn := DllCall("CreateRoundRectRgn", "Int", 0, "Int", 0, "Int", Round(9 * DpiF) + 1, "Int", Round(SbTh * DpiF) + 1
					, "Int", Round(9 * DpiF), "Int", Round(9 * DpiF), "Ptr")
				DllCall("SetWindowRgn", "Ptr", SbThumb, "Ptr", SbRgn, "Int", true)
				}
			if (SbShown != 1)
				{
				SbShown := 1
				GuiControl, 1:Show, %SbTrack%
				GuiControl, 1:Show, %SbThumb%
				}
			; the thumb stays in front of the track (which clips itself around it) and is redrawn
			DllCall("SetWindowPos", "Ptr", SbThumb, "Ptr", 0, "Int", 0, "Int", 0, "Int", 0, "Int", 0, "UInt", 0x13)
			DllCall("InvalidateRect", "Ptr", SbThumb, "Ptr", 0, "Int", true)
			}
		}

	n := VisibleCtrls.MaxIndex()
	if (!n)
		return
	shrunk := []
	hdwp := DllCall("BeginDeferWindowPos", "Int", n, "Ptr")
	for i, h in VisibleCtrls
		{
		if (!CtrlBaseY.HasKey(h))
			continue
		ny := CtrlBaseY[h] - off
		if (!IsCard(h))
			{
			if (ny < SecTopEdge)
				ny := -6000
			hdwp := DllCall("DeferWindowPos", "Ptr", hdwp, "Ptr", h, "Ptr", 0
				, "Int", Round(CtrlBaseX[h] * DpiF), "Int", (ny = -6000) ? ny : Round(ny * DpiF), "Int", 0, "Int", 0, "UInt", 0x001D, "Ptr")
			continue
			}
		cw := CtrlW[h]
		ch := CtrlH[h]
		nh := ch
		cut := 0
		if (ny + ch <= SecTopEdge)
			ny := -6000
		else if (ny < SecTopEdge)
			{
			cut := SecTopEdge - ny
			nh := ch - cut
			ny := SecTopEdge
			}
		shrunk.Push({h: h, cut: cut, w: cw, r: CtrlRgnR[h], ht: nh})
		hdwp := DllCall("DeferWindowPos", "Ptr", hdwp, "Ptr", h, "Ptr", 0
			, "Int", Round(CtrlBaseX[h] * DpiF), "Int", (ny = -6000) ? ny : Round(ny * DpiF)
			, "Int", Round(cw * DpiF), "Int", Round(nh * DpiF), "UInt", 0x0014, "Ptr")
		}
	DllCall("EndDeferWindowPos", "Ptr", hdwp)

	for i, e in shrunk
		{
		h := e.h
		prev := CtrlClip.HasKey(h) ? CtrlClip[h] : 0
		if (e.cut = prev)
			continue
		CtrlClip[h] := e.cut
		if (e.cut > 0)
			DllCall("SetWindowRgn", "Ptr", h, "Ptr", 0, "Int", true)
		else
			{
			rgn := DllCall("CreateRoundRectRgn", "Int", 0, "Int", 0, "Int", Round(e.w * DpiF) + 1, "Int", Round(e.ht * DpiF) + 1
				, "Int", Round(e.r * 2 * DpiF), "Int", Round(e.r * 2 * DpiF), "Ptr")
			DllCall("SetWindowRgn", "Ptr", h, "Ptr", rgn, "Int", true)
			}
		}
	DllCall("RedrawWindow", "Ptr", GuiHwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x0185)
}

IsCard(h) {
	global CtrlRgnR, CtrlH
	if (!CtrlRgnR.HasKey(h) or !CtrlH.HasKey(h))
		return false
	return (CtrlRgnR[h] > 0 and CtrlH[h] > 44)
}


ScrollBy(delta) {
	global SecScroll, SecMaxScroll, TargetSection, GuiHwnd
	off := SecScroll.HasKey(TargetSection) ? SecScroll[TargetSection] : 0
	nw := off + delta
	if (nw < 0)
		nw := 0
	if (nw > SecMaxScroll)
		nw := SecMaxScroll
	if (nw = off)
		return
	SecScroll[TargetSection] := nw
	if (GuiHwnd)
		{
		DllCall("SendMessage", "Ptr", GuiHwnd, "UInt", 0x000B, "Ptr", 0, "Ptr", 0)
		ApplyScroll()
		DllCall("SendMessage", "Ptr", GuiHwnd, "UInt", 0x000B, "Ptr", 1, "Ptr", 0)
		DllCall("RedrawWindow", "Ptr", GuiHwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x0185)
		}
	else
		ApplyScroll()
}

;====================================================================================================;
;====================================================================================================;

MgCodeCue(txt) {
	global hMgCodeBox
	if (hMgCodeBox)
		DllCall("SendMessage", "Ptr", hMgCodeBox, "UInt", 0x1501, "Ptr", 1, "WStr", txt)
}

MgBlockOpen(name, cardY, h) {
	global MgBlocks, MgAllCtrls, CARDX, CARDW
	hc := AddPanel(CARDX, cardY, CARDW, h)
	MgBlocks[name] := {card: hc, y: cardY, h: h, ctrls: [], dxs: [], dys: []}
	MgAllCtrls.Push(hc)
}

MgAdd(name, h) {
	global MgBlocks, MgAllCtrls, CtrlW, CtrlH
	b := MgBlocks[name]
	if (!IsObject(b))
		return
	CtrlSnapPos(h, cx, cy, cw, ch)
	b.ctrls.Push(h)
	b.dxs.Push(cx)
	b.dys.Push(cy - b.y)
	if (!CtrlW.HasKey(h))
		CtrlW[h] := cw
	if (!CtrlH.HasKey(h))
		CtrlH[h] := ch
	MgAllCtrls.Push(h)
}

LayoutMinigame() {
	global MgBlocks, MgVisible, SpecialRod, ControlMode, CARDX, MiniTop, BfRodMode
	MgVisible := {}
	vis := ["mode"]
	if (SpecialRod = "Remembrance")
		vis.Push("remem")
	if (SpecialRod = "Pinions Aria" or (SpecialRod = "Auto" and BfRodMode = "Pinions Aria"))
		vis.Push("notes")
	else if ((ControlMode != "Lines" or SpecialRod = "Remembrance") and SpecialRod != "Tryhard Rod")
		vis.Push("colors")
	if (SpecialRod = "Requiem")
		vis.Push("reel")
	if (ControlMode = "Manual")
		vis.Push("manual")
	else
		vis.Push("precision")
	vis.Push("barctl")
	if (ControlMode = "Manual")
		vis.Push("manrules")
	else
		vis.Push("precrules")
	vis.Push("detcheck")
	y := MiniTop
	for i, nm in vis
		{
		b := MgBlocks[nm]
		if (!IsObject(b))
			continue
		MgVisible[nm] := 1
		SetBase(b.card, CARDX, y)
		for j, h in b.ctrls
			SetBase(h, b.dxs[j], y + b.dys[j])
		y += b.h + 10
		}
}

AddPanel(px, py, pw, ph, pr := 10) {
	global SpecialBrushes, hBrushCard, ColorTextBGR, CardRects, CtrlRgnR, CtrlW, CtrlH
	if (!IsObject(CardRects))
		CardRects := []
	CardRects.Push({x: px, y: py, w: pw, h: ph})
	Gui, 1:Add, Text, x%px% y%py% w%pw% h%ph% HwndhPnl
	SpecialBrushes[hPnl] := {brush: hBrushCard, text: ColorTextBGR}
	if (pr > 0)
		RoundCtrl(hPnl, pw, ph, pr)
	return hPnl
}

FixCardBrushes(lst) {
	global SpecialBrushes, hBrushCard, ColorTextBGR, CardRects, GuiHwnd, DpiF
	if (!IsObject(CardRects))
		return
	for i, h in lst
		{
		if (SpecialBrushes.HasKey(h))
			continue
		VarSetCapacity(fcr, 16, 0)
		DllCall("GetWindowRect", "Ptr", h, "Ptr", &fcr)
		VarSetCapacity(fcp, 8, 0)
		NumPut(NumGet(fcr, 0, "Int"), fcp, 0, "Int")
		NumPut(NumGet(fcr, 4, "Int"), fcp, 4, "Int")
		DllCall("ScreenToClient", "Ptr", GuiHwnd, "Ptr", &fcp)
		cx := Round(NumGet(fcp, 0, "Int") / DpiF)
		cy := Round(NumGet(fcp, 4, "Int") / DpiF)
		for j, rc in CardRects
			{
			if (cx >= rc.x and cy >= rc.y and cx < rc.x + rc.w and cy < rc.y + rc.h)
				{
				SpecialBrushes[h] := {brush: hBrushCard, text: ColorTextBGR}
				break
				}
			}
		}
}

RoundCtrl(h, w, ht, r) {
	global CtrlRgnR, CtrlW, CtrlH, DpiF
	CtrlRgnR[h] := r
	CtrlW[h] := w
	CtrlH[h] := ht
	rgn := DllCall("CreateRoundRectRgn", "Int", 0, "Int", 0, "Int", Round(w * DpiF) + 1, "Int", Round(ht * DpiF) + 1
		, "Int", Round(r * 2 * DpiF), "Int", Round(r * 2 * DpiF), "Ptr")
	DllCall("SetWindowRgn", "Ptr", h, "Ptr", rgn, "Int", true)
}

;====================================================================================================;

BuildGui:

ColorBG := PnlTh.gui.BG
ColorPanel := PnlTh.gui.Panel
ColorCard := PnlTh.gui.Card
ColorInput := PnlTh.gui.Input
ColorAccent := PnlTh.gui.Accent
ColorText := PnlTh.gui.Text
ColorMuted := PnlTh.gui.Muted
ColorBorder := PnlTh.gui.Border
ColorGreen := "22C55E"
ColorRed := "EF4444"
ColorAmber := "F59E0B"
ColorDark := "1F2937"

ColorWhite := "FFFFFF"
ColorTextBGR := BGR(ColorText)
ColorWhiteBGR := BGR(ColorWhite)
ColorPanelBGR := BGR(ColorPanel)
ColorCardBGR := BGR(ColorCard)
ColorInputBGR := BGR(ColorInput)
ColorDarkBGR := BGR(ColorDark)
ColorMutedBGR := BGR(ColorMuted)
ColorAccentBGR := BGR(ColorAccent)
ColorGreenBGR := BGR(ColorGreen)
ColorAmberBGR := BGR(ColorAmber)
ColorYellowBGR := BGR("FACC15")
ColorRedBGR := BGR(ColorRed)

hBrushBG := DllCall("CreateSolidBrush", "UInt", BGR(ColorBG), "Ptr")
hBrushPanel := DllCall("CreateSolidBrush", "UInt", BGR(ColorPanel), "Ptr")
hBrushCard := DllCall("CreateSolidBrush", "UInt", BGR(ColorCard), "Ptr")
hBrushInput := DllCall("CreateSolidBrush", "UInt", BGR(ColorInput), "Ptr")
hBrushGreen := DllCall("CreateSolidBrush", "UInt", BGR(ColorGreen), "Ptr")
hBrushRed := DllCall("CreateSolidBrush", "UInt", BGR(ColorRed), "Ptr")
hBrushBorder := DllCall("CreateSolidBrush", "UInt", BGR(ColorBorder), "Ptr")
hBrushSbTrack := DllCall("CreateSolidBrush", "UInt", BGR(PnlTh.gui.SbTrack), "Ptr")
hBrushSbThumb := DllCall("CreateSolidBrush", "UInt", BGR(PnlTh.gui.SbThumb), "Ptr")
hBrushAmber := DllCall("CreateSolidBrush", "UInt", BGR(ColorAmber), "Ptr")
hBrushAccent := DllCall("CreateSolidBrush", "UInt", BGR(ColorAccent), "Ptr")

SpecialBrushes := {}

OnMessage(0x133, "WM_CTLCOLOREDIT")
OnMessage(0x134, "WM_CTLCOLORLISTBOX")
OnMessage(0x135, "WM_CTLCOLORBTN")
OnMessage(0x138, "WM_CTLCOLORSTATIC")

GeneralCtrls := []
CastCtrls := []
NormalCastCtrls := []
PerfectCastCtrls := []
ShakeCtrls := []
SpearCtrls := []
UtilCtrls := []
TotemCtrls := []
TotemBodyCtrls := []
AquariumCtrls := []
AquariumBodyCtrls := []
KeeperCtrls := []
KeeperBodyCtrls := []
WebhookCtrls := []
WebhookBodyCtrls := []
FaqCtrls := []
AboutCtrls := []
VersionsCtrls := []
LogsStatsCtrls := []
LogsListCtrls := []
LogsTuneCtrls := []
ReadThisCtrls := []
ThemedCtrls := []
CMCtrls := []
NavHwnd := {}

WINW := 760
WINH := 520
SIDEW := 176
HEADH := 70
BARH := 44
CARDX := 188
CARDW := 556
CX := 204
LW := 230
IX := 442
IW := 200
SWX := 678
SWW := 44
QX := 652
DX := 586
DW := 56
RH := 26
TXW := 524
ContentTop := 136

Gui, +HwndGuiHwnd -MaximizeBox +0x02000000
Gui, Font, s9 c%ColorText%, Segoe UI
Gui, Color, %ColorBG%, %ColorBG%
Gui, Margin, 0, 0

;---- Header ----------------------------------------------------------------------------------

Gui, Font, s14 Bold c%ColorText%, Segoe UI
Gui, Add, Text, x20 y13 w320 h28, 🐟 BlueFisch
Gui, Font, s8 Norm c%ColorMuted%, Segoe UI
Gui, Add, Text, x22 y42 w320 h16 HwndhSubtitle, BlueFisch %BfVerText%  •  by 816  •  based on DeepFish 1.0.4 by Yato
SpecialBrushes[hSubtitle] := {brush: hBrushBG, text: ColorMutedBGR}

; asking for a rod to be fixed, where everyone sees it (About > Request a rod fix)
Gui, Font, s9 Bold cFFFFFF, Segoe UI
Gui, Add, Text, x340 y22 w142 h28 Center +0x100 +0x200 gReqBtnClick HwndhReqBtnTop, 🛠  Request a rod fix
SpecialBrushes[hReqBtnTop] := {brush: hBrushAccent, text: 0xFFFFFF}
RoundCtrl(hReqBtnTop, 142, 28, 14)

Gui, Font, s9 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x490 y22 w130 h28 Center +0x100 +0x200 vRunStatusText HwndhRunStatus, ●  Idle
SpecialBrushes[hRunStatus] := {brush: hBrushPanel, text: ColorMutedBGR}
RoundCtrl(hRunStatus, 130, 28, 14)

StartStopLabel := MacroRunning ? "⏹ Stop" : "▶ Start"
Gui, Font, s10 Bold cFFFFFF, Segoe UI
Gui, Add, Text, x632 y18 w84 h36 Center +0x100 +0x200 vStartStopDisplay gPreviewOrToggle HwndhStartStopBtnHwnd, %StartStopLabel%
; the other modes: Auto Appraise, Watch & Learn
Gui, Font, s11 Bold cFFFFFF, Segoe UI
Gui, Add, Text, x718 y18 w26 h36 Center +0x100 +0x200 gBfModeMenuShow HwndhModeBtn, ▾
SpecialBrushes[hModeBtn] := {brush: hBrushBorder, text: 0xFFFFFF}
RoundCtrl(hModeBtn, 26, 36, 8)
IconTips[hModeBtn] := "More modes: Auto Appraise, Watch && Learn"

Gui, Add, Text, x0 y%HEADH% w%WINW% h1 HwndhDiv1
SpecialBrushes[hDiv1] := {brush: hBrushBorder, text: ColorTextBGR}

;---- Profile bar -----------------------------------------------------------------------------

ProfBarY := HEADH + 1
Gui, Add, Text, x0 y%ProfBarY% w%WINW% h%BARH% HwndhProfBG
SpecialBrushes[hProfBG] := {brush: hBrushPanel, text: ColorTextBGR}

Gui, Font, s9 c%ColorText%, Segoe UI
Gui, Add, Text, x20 y82 w20 h22 +0x200 HwndhProfIcon, 📁
SpecialBrushes[hProfIcon] := {brush: hBrushPanel, text: ColorTextBGR}
Gui, Add, DropDownList, x42 y80 w168 h240 vProfileSelect gProfileSelect HwndhProfileSelect
ThemedCtrls.Push(hProfileSelect)
gosub, RefreshProfileList

IconTips := {}

Gui, Add, Text, x218 y79 w28 h26 Center +0x100 +0x200 gProfileNew HwndhTipNew, ➕
SpecialBrushes[hTipNew] := {brush: hBrushBorder, text: ColorTextBGR}
RoundCtrl(hTipNew, 28, 26, 6)
IconTips[hTipNew] := "New profile"
Gui, Add, Text, x250 y79 w28 h26 Center +0x100 +0x200 gProfileDuplicate HwndhTipDup, 📄
SpecialBrushes[hTipDup] := {brush: hBrushBorder, text: ColorTextBGR}
RoundCtrl(hTipDup, 28, 26, 6)
IconTips[hTipDup] := "Duplicate current profile"
Gui, Add, Text, x282 y79 w28 h26 Center +0x100 +0x200 gProfileDelete HwndhTipDel, 🗑
SpecialBrushes[hTipDel] := {brush: hBrushBorder, text: ColorTextBGR}
RoundCtrl(hTipDel, 28, 26, 6)
IconTips[hTipDel] := "Delete current profile"
Gui, Add, Text, x314 y79 w28 h26 Center +0x100 +0x200 gMgCopyCode HwndhTipCopy, 📋
SpecialBrushes[hTipCopy] := {brush: hBrushBorder, text: ColorRedBGR}
RoundCtrl(hTipCopy, 28, 26, 6)
IconTips[hTipCopy] := "Copy your Minigame settings as a code"
Gui, Font, s9 Norm c101010, Segoe UI
Gui, Add, Edit, x346 y80 w156 h24 -Multi vMgCodeBox gMgCodeBoxChanged HwndhMgCodeBox
MgCodeBoxPrevLen := 0
MgCodeCue("Paste minigame code here")
IconTips[hMgCodeBox] := "Paste a Minigame settings code someone sent you.`nIt is applied and saved as soon as you paste it."

Gui, Font, s9 c%ColorAccent%, Segoe UI
Gui, Add, Text, x508 y79 w28 h26 Center +0x100 +0x200 gRevertSettings HwndhTipRevert, ↶
SpecialBrushes[hTipRevert] := {brush: hBrushBorder, text: ColorAccentBGR}
RoundCtrl(hTipRevert, 28, 26, 6)
IconTips[hTipRevert] := "Undo the last save (restores the previous saved values)"
Gui, Font, s9 Bold, Segoe UI
Gui, Add, Text, x546 y78 w84 h28 Center +0x100 +0x200 vSaveStatusText gSaveSettings HwndhTipSave, 💾 Save
SpecialBrushes[hTipSave] := {brush: hBrushAccent, text: 0x101010}
RoundCtrl(hTipSave, 84, 28, 7)
IconTips[hTipSave] := "Save settings to current profile"

Gui, Font, s9 Norm c%ColorText%, Segoe UI
autoChk := GuiAutoSave ? "Checked" : ""
Gui, Add, CheckBox, x640 y83 w100 h20 c%ColorText% vGuiAutoSave %autoChk% gToggleAutoSave HwndhTipAuto, Auto-save
SpecialBrushes[hTipAuto] := {brush: hBrushPanel, text: ColorTextBGR}
IconTips[hTipAuto] := "Save automatically whenever a setting changes"

Gui, Font, s9 c%ColorAccent%, Segoe UI

OnMessage(0x200, "WM_MOUSEMOVE")
OnMessage(0x20A, "WM_MOUSEWHEEL")
OnMessage(0x20, "WM_SETCURSOR")

DivY := HEADH + BARH + 1
Gui, Add, Text, x0 y%DivY% w%WINW% h4 HwndhDivFill
SpecialBrushes[hDivFill] := {brush: hBrushBG, text: ColorTextBGR}
Gui, Add, Text, x0 y%DivY% w%WINW% h1 HwndhDiv2
SpecialBrushes[hDiv2] := {brush: hBrushBorder, text: ColorTextBGR}

;---- Sidebar ---------------------------------------------------------------------------------

SideY := DivY + 1
SideH := WINH - SideY
Gui, Add, Text, x0 y%SideY% w%SIDEW% h%SideH% HwndhSidebarBG
SpecialBrushes[hSidebarBG] := {brush: hBrushPanel, text: ColorTextBGR}

NavDefs := [ ["ReadThis","⚠  READ THIS"], ["General","🎣  General"], ["Cast","🎯  Cast"], ["Shake","🐚  Shake"]
	, ["Minigame","🎮  Minigame"], ["Spear","🔱  Spear / Harpoon"], ["Utilities","🧰  Utilities"]
	, ["Logs","📒  Logs"], ["Faq","❓  FAQ"], ["About","ℹ️  About"] ]

Gui, Font, s10 Bold c%ColorText%, Segoe UI
NavY := SideY + 12
for i, d in NavDefs
	{
	nk := d[1]
	nl := d[2]
	Gui, Add, Text, x4 y%NavY% w4 h28 vNavBar%nk% HwndhNB
	SpecialBrushes[hNB] := {brush: hBrushPanel, text: ColorTextBGR}
	RoundCtrl(hNB, 4, 28, 2)
	NavHwnd["bar" . nk] := hNB
	Gui, Add, Text, x12 y%NavY% w158 h28 +0x200 vNav%nk% gSidebarClick HwndhNV, %nl%
	SpecialBrushes[hNV] := {brush: hBrushPanel, text: (nk = "ReadThis") ? ColorRedBGR : ColorTextBGR}
	NavHwnd[nk] := hNV
	NavY += 31
	}

Gui, Font, s9 Bold c%ColorRed%, Segoe UI
VersionsBtnY := WINH - 80
Gui, Add, Text, x12 y%VersionsBtnY% w152 h28 Center +0x100 +0x200 gVersionsClick HwndhVersionsBtn, 📜  Versions
SpecialBrushes[hVersionsBtn] := {brush: hBrushBorder, text: ColorRedBGR}
RoundCtrl(hVersionsBtn, 152, 28, 7)

Gui, Font, s9 Bold cFFFFFF, Segoe UI
ReqBtnY := WINH - 48
Gui, Add, Text, x12 y%ReqBtnY% w152 h28 Center +0x100 +0x200 gReqBtnClick HwndhReqBtnSide, 🛠  Request a rod fix
SpecialBrushes[hReqBtnSide] := {brush: hBrushAccent, text: 0xFFFFFF}
RoundCtrl(hReqBtnSide, 152, 28, 7)

Gui, Font, s8 Norm c%ColorMuted%, Segoe UI
SideFootY := WINH - 17
Gui, Add, Text, x14 y%SideFootY% w156 h16 HwndhSideFoot1, F9  ·  Colors  ·  by 816
SpecialBrushes[hSideFoot1] := {brush: hBrushPanel, text: ColorMutedBGR}

Gui, Font, s9 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CARDX% y122 w150 h30 Center +0x100 +0x200 vMiniTabSetup gMiniTabClick HwndhMT, Setup
MiniTabSetupH := hMT
RoundCtrl(hMT, 150, 30, 8)
Gui, Add, Text, x336 y122 w170 h30 Center +0x100 +0x200 vMiniTabColors gMiniTabClick HwndhMT, Color Manager
MiniTabColorsH := hMT
RoundCtrl(hMT, 170, 30, 8)
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI

AllManaged := []
NeedSection := "General"
gosub, EnsureSection

TargetSection := ReadThisAccepted ? "General" : "ReadThis"
gosub, ApplyCastModeLocks
gosub, ShowSection

if (GuiAlwaysOnTop)
	Gui, +AlwaysOnTop

RoundCtrl(hStartStopBtnHwnd, 84, 36, 10)
darkAttr := 1
DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", GuiHwnd, "Int", 20, "Int*", darkAttr, "Int", 4)
DllCall("dwmapi\DwmSetWindowAttribute", "Ptr", GuiHwnd, "Int", 19, "Int*", darkAttr, "Int", 4)

SbX := WINW - 15
; +0x4000000 (WS_CLIPSIBLINGS): the track leaves the thumb lying over it alone when it paints -
;   without it the track was painted last and covered the thumb (a scrollbar with no thumb)
Gui, Add, Text, x%SbX% y158 w9 h200 +0x4000000 HwndSbTrack
SpecialBrushes[SbTrack] := {brush: hBrushSbTrack, text: 0xFFFFFF}
Gui, Add, Text, x%SbX% y158 w9 h60 HwndSbThumb
SpecialBrushes[SbThumb] := {brush: hBrushSbThumb, text: 0xFFFFFF}
DllCall("SetWindowPos", "Ptr", SbThumb, "Ptr", 0, "Int", 0, "Int", 0, "Int", 0, "Int", 0, "UInt", 0x13)
GuiControl, 1:Hide, %SbTrack%
GuiControl, 1:Hide, %SbThumb%
; the page was laid out before the scrollbar existed: show it now if the page is longer than the
;   window (the General page is twice its height - without this the bar only came after a scroll)
ApplyScroll()

Gui, Show, w%WINW% h%WINH%, BlueFisch
; update check disabled in BlueFisch - it would download the original DeepFish over this fork
gosub, RepaintGui

return

;====================================================================================================;

EnsureSection:
if (SectionBuilt.HasKey(NeedSection))
	return
SectionBuilt[NeedSection] := 1
ThemedMark := ThemedDone ? ThemedDone : 0
NewLists := []
if (NeedSection = "General")
	{
	gosub, BuildGeneralSection
	NewLists := [GeneralCtrls]
	}
else if (NeedSection = "Cast")
	{
	gosub, BuildCastSection
	NewLists := [CastCtrls, NormalCastCtrls, PerfectCastCtrls]
	}
else if (NeedSection = "Shake")
	{
	gosub, BuildShakeSection
	NewLists := [ShakeCtrls]
	}
else if (NeedSection = "Minigame")
	{
	gosub, BuildMinigameSection
	gosub, BuildColorManagerSection
	NewLists := [MgAllCtrls, CMCtrls]
	}
else if (NeedSection = "Spear")
	{
	gosub, BuildSpearSection
	NewLists := [SpearCtrls]
	}
else if (NeedSection = "Utilities")
	{
	gosub, BuildUtilitiesSection
	NewLists := [UtilCtrls]
	}
else if (NeedSection = "Totem")
	{
	gosub, BuildTotemSection
	NewLists := [TotemCtrls]
	}
else if (NeedSection = "Aquarium")
	{
	gosub, BuildAquariumSection
	NewLists := [AquariumCtrls]
	}
else if (NeedSection = "Keeper")
	{
	gosub, BuildKeeperSection
	NewLists := [KeeperCtrls]
	}
else if (NeedSection = "Webhook")
	{
	gosub, BuildWebhookSection
	NewLists := [WebhookCtrls]
	}
else if (NeedSection = "Faq")
	{
	gosub, BuildFaqSection
	NewLists := [FaqCtrls]
	}
else if (NeedSection = "About")
	{
	gosub, BuildAboutSection
	NewLists := [AboutCtrls]
	}
else if (NeedSection = "Logs")
	{
	gosub, BuildLogsSection
	NewLists := [LogsStatsCtrls, LogsListCtrls, LogsTuneCtrls]
	}
else if (NeedSection = "Versions")
	{
	gosub, BuildVersionsSection
	NewLists := [VersionsCtrls]
	}
else if (NeedSection = "ReadThis")
	{
	gosub, BuildReadThisSection
	NewLists := [ReadThisCtrls]
	}
else
	return

for i, lst in NewLists
	{
	FixCardBrushes(lst)
	SnapshotBase(lst)
	for j, h in lst
		AllManaged.Push(h)
	}
tk := ThemedMark + 1
tn := ThemedCtrls.MaxIndex()
while (tk <= tn)
	{
	BfThemeCtrl(ThemedCtrls[tk])
	tk++
	}
ThemedDone := tn
if (NeedSection = "Minigame")
	gosub, RefreshControlModes
if (NeedSection = "Cast")
	gosub, ApplyCastModeLocks
return

RepaintGui:
DllCall("RedrawWindow", "Ptr", GuiHwnd, "Ptr", 0, "Ptr", 0, "UInt", 0x0185)
return

RefreshRunChip:
gosub, SyncRunKeys
if (!hRunStatus)
	return
if (MacroRunning)
	{
	SpecialBrushes[hRunStatus] := {brush: hBrushGreen, text: 0x101010}
	GuiControl, 1:, RunStatusText, ●  Running
	BfChipOn := true
	SetTimer, BfChipPulse, 700
	}
else
	{
	SpecialBrushes[hRunStatus] := {brush: hBrushPanel, text: ColorMutedBGR}
	GuiControl, 1:, RunStatusText, ●  Idle
	}
DllCall("RedrawWindow", "Ptr", hRunStatus, "Ptr", 0, "Ptr", 0, "UInt", 0x0005)
return

;====================================================================================================;

BuildGeneralSection:

hC := AddPanel(CARDX, 120, CARDW, 152)
GeneralCtrls.Push(hC)
hC := AddPanel(CARDX, 282, CARDW, 168)
GeneralCtrls.Push(hC)
hC := AddPanel(CARDX, 460, CARDW, 152)
GeneralCtrls.Push(hC)
hC := AddPanel(CARDX, 622, CARDW, 188)
GeneralCtrls.Push(hC)

Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y130 w%TXW% h16 HwndhL, HOTKEYS & WINDOW
GeneralCtrls.Push(hL)
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI

Y := 152

GeneralHotDefs := [ ["Start/Stop key","StartStopKeyCtrl",StartStopKey]
	, ["Reload key","ReloadKeyCtrl",ReloadKey]
	, ["Menu key (stop + open this window)","ExitKeyCtrl",ExitKey] ]
for i, d in GeneralHotDefs
	{
	lbl := d[1]
	var := d[2]
	val := d[3]
	Gui, Add, Text, x%CX% y%Y% w%LW% h20 HwndhL, %lbl%:
	GeneralCtrls.Push(hL)
	Gui, Add, Hotkey, x%IX% y%Y% w%IW% h20 v%var% HwndhC, %val%
	GeneralCtrls.Push(hC)
	ThemedCtrls.Push(hC)
	Y += RH
	}

Gui, Font, s9 c%ColorText%, Segoe UI
aotChk := GuiAlwaysOnTop ? "Checked" : ""
Gui, Add, CheckBox, x%CX% y%Y% w300 h20 c%ColorText% vGuiAlwaysOnTop %aotChk% gToggleAlwaysOnTop HwndhC, Window always on top
GeneralCtrls.Push(hC)
Y += 22

keepChk := GuiKeepOpen ? "Checked" : ""
Gui, Add, CheckBox, x%CX% y%Y% w250 h20 c%ColorText% vGuiKeepOpen %keepChk% gToggleKeepOpen HwndhC, Always open after pressing Start
GeneralCtrls.Push(hC)
tipChk := TipClassic ? "Checked" : ""
Gui, Add, CheckBox, x440 y%Y% w200 h20 c%ColorText% vTipClassic %tipChk% gToggleClassicTips HwndhC, Old-style tooltips
GeneralCtrls.Push(hC)
IconTips[hC] := "Show the status as plain Windows tooltips`ninstead of the BlueFisch panel."

Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y292 w%TXW% h16 HwndhL, AUTOMATIC GAME SETUP
GeneralCtrls.Push(hL)
Gui, Font, s8 Norm c%ColorMuted%, Segoe UI
Gui, Add, Text, x%DX% y292 w%DW% h16 Center HwndhL, delay ms
GeneralCtrls.Push(hL)

Y := 314
GeneralBoolDefs := [ ["Auto-lower graphics","AutoLowerGraphics","AutoGraphicsDelay"]
                   , ["Auto-zoom camera","AutoZoomInCamera","AutoZoomDelay"]
                   , ["Auto-enable camera mode","AutoEnableCameraMode","AutoCameraDelay"]
                   , ["Auto-look down","AutoLookDownCamera","AutoLookDelay"]
                   , ["Auto-blur camera","AutoBlurCamera","AutoBlurDelay"] ]

Gui, Font, s9 c%ColorText%, Segoe UI
for i, d in GeneralBoolDefs
	{
	lbl := d[1]
	var := d[2]
	dvar := d[3]
	val := %var%
	chk := val ? "Checked" : ""
	Gui, Add, CheckBox, x%CX% y%Y% w300 h20 c%ColorText% v%var% %chk% gQueueAutoSave HwndhC, %lbl%
	GeneralCtrls.Push(hC)
	if (var = "AutoLowerGraphics")
		IconTips[hC] := "Lowers Roblox's graphics when rod fishing starts.`nThey are left low when you stop - set them back in`nRoblox's settings when you're done."
	Gui, Add, Edit, x%DX% y%Y% w%DW% h20 v%dvar% gQueueAutoSave HwndhD +Number, % %dvar%
	GeneralCtrls.Push(hD)
	ThemedCtrls.Push(hD)
	Y += RH
	}

Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y470 w%TXW% h16 HwndhL, RECOVERY
GeneralCtrls.Push(hL)
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI

Y := 492
GeneralNumDefs := [ ["Restart delay (ms)","RestartDelay"], ["Re-equip after N failed casts","UnstickAfter"] ]
for i, d in GeneralNumDefs
	{
	lbl := d[1]
	var := d[2]
	Gui, Add, Text, x%CX% y%Y% w%LW% h20 HwndhL, %lbl%:
	GeneralCtrls.Push(hL)
	Gui, Add, Edit, x%IX% y%Y% w%IW% h20 v%var% gQueueAutoSave HwndhC +Number, % %var%
	GeneralCtrls.Push(hC)
	ThemedCtrls.Push(hC)
	Y += RH
	}

GeneralKeyDefs := [ ["Rod hotbar slot key","RodSlotKey"
	, "The hotbar key your fishing rod sits on.`n`nUsed to un-equip and re-equip the rod when a`ncast gets stuck on the ground."]
	, ["Equipment bag key","BagSlotKey"
	, "The hotbar key for your equipment bag.`n`nIf set, the macro switches to this and back to`nthe rod to un-stick a cast. Leave blank to just`npress the rod key twice instead."] ]

for i, d in GeneralKeyDefs
	{
	lbl := d[1]
	var := d[2]
	hint := d[3]
	Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
	Gui, Add, Text, x%CX% y%Y% w%LW% h20 HwndhL, %lbl%:
	GeneralCtrls.Push(hL)
	Gui, Add, Edit, x%IX% y%Y% w%IW% h20 v%var% gQueueAutoSave HwndhC, % %var%
	GeneralCtrls.Push(hC)
	ThemedCtrls.Push(hC)
	Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
	Gui, Add, Text, x%QX% y%Y% w16 h20 Center +0x100 +0x200 HwndhQ, ?
	Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
	GeneralCtrls.Push(hQ)
	IconTips[hQ] := hint
	Y += RH
	}


Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y632 w%TXW% h16 HwndhL, IN-GAME PANEL & ACCURACY
GeneralCtrls.Push(hL)
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y654 w%LW% h20 HwndhL, Panel position:
GeneralCtrls.Push(hL)
Gui, Add, DropDownList, x%IX% y654 w%IW% h100 vPnlPos gPanelSettingChanged HwndhC, Top left|Top right|Bottom left
GuiControl, 1:ChooseString, PnlPos, %PnlPos%
GeneralCtrls.Push(hC)
ThemedCtrls.Push(hC)
Gui, Add, Text, x%CX% y680 w%LW% h20 HwndhL, Panel opacity:
GeneralCtrls.Push(hL)
Gui, Add, DropDownList, x%IX% y680 w%IW% h140 vPnlAlphaChoice gPanelSettingChanged HwndhC, 100`%|85`%|70`%|55`%|40`%
GuiControl, 1:ChooseString, PnlAlphaChoice, % PnlAlpha . "%"
GeneralCtrls.Push(hC)
ThemedCtrls.Push(hC)
Gui, Font, s9 c%ColorText%, Segoe UI
mgoChk := MgOverlayOn ? "Checked" : ""
Gui, Add, CheckBox, x%CX% y706 w400 h20 c%ColorText% vMgOverlayOn %mgoChk% gPanelSettingChanged HwndhC, Show the bar overlay during rod minigames
GeneralCtrls.Push(hC)
IconTips[hC] := "The line drawn over the rod minigame bar.`nTurning it off leaves a little more speed for`nthe steering on very hard fish."
hrtChk := HiResTimer ? "Checked" : ""
Gui, Add, CheckBox, x%CX% y730 w400 h20 c%ColorText% vHiResTimer %hrtChk% gPanelSettingChanged HwndhC, High-precision timing (1 ms) while running
GeneralCtrls.Push(hC)
IconTips[hC] := "Makes the rod minigame's short waits exact instead`nof being rounded up to ~15 ms. Turn off if a rod`nsteers worse than before."
acChk := BfAutoCalibOn ? "Checked" : ""
Gui, Add, CheckBox, x%CX% y754 w400 h20 c%ColorText% vBfAutoCalibOn %acChk% gPanelSettingChanged HwndhC, Learn this screen's minigame colours automatically
GeneralCtrls.Push(hC)
IconTips[hC] := "During your first rod fight each session, BlueFisch finds the`nbar and fish line by shape and adds their exact colours on`nyour screen to the Color Manager lists if they are missing."
Gui, Font, s8 Norm c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y780 w%TXW% h20 HwndhL, %PanelToggleKey% hides or shows the panel  ·  %ReportKey% saves a problem report (both in Roblox).
GeneralCtrls.Push(hL)

hC := AddPanel(CARDX, 820, CARDW, 222)
GeneralCtrls.Push(hC)
Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y830 w%TXW% h16 HwndhL, SESSION & LOOK
GeneralCtrls.Push(hL)
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y852 w%LW% h20 HwndhL, Theme:
GeneralCtrls.Push(hL)
BfThemeList := BfThemeNames()
Gui, Add, DropDownList, x%IX% y852 w%IW% h120 vBfThemeChoice gSessionSettingChanged HwndhC, %BfThemeList%
GuiControl, 1:ChooseString, BfThemeChoice, %BfThemeName%
GeneralCtrls.Push(hC)
ThemedCtrls.Push(hC)
Gui, Add, Text, x%CX% y878 w%LW% h20 HwndhL, Stop after (minutes, 0 = never):
GeneralCtrls.Push(hL)
Gui, Add, Edit, x%IX% y878 w%IW% h20 vBfStopMin gSessionSettingChanged HwndhC +Number, %BfStopMin%
GeneralCtrls.Push(hC)
ThemedCtrls.Push(hC)
Gui, Add, Text, x%CX% y904 w%LW% h20 HwndhL, Stop after (catches, 0 = never):
GeneralCtrls.Push(hL)
Gui, Add, Edit, x%IX% y904 w%IW% h20 vBfStopCatches gSessionSettingChanged HwndhC +Number, %BfStopCatches%
GeneralCtrls.Push(hC)
ThemedCtrls.Push(hC)
Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
Gui, Add, Text, x%CX% y932 w166 h26 Center +0x100 +0x200 gWizOpen HwndhC, ✨  Setup wizard
GeneralCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushBorder, text: ColorAccentBGR}
RoundCtrl(hC, 166, 26, 7)
Gui, Add, Text, x380 y932 w166 h26 Center +0x100 +0x200 gAlOpen HwndhC, 🔔  Catch alerts
GeneralCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushBorder, text: ColorAccentBGR}
RoundCtrl(hC, 166, 26, 7)
Gui, Add, Text, x556 y932 w166 h26 Center +0x100 +0x200 gBfUpdNow HwndhBfUpdBtn, % BfUpdateReady ? "⬇  Update now" : "⟳  Check for updates"
GeneralCtrls.Push(hBfUpdBtn)
SpecialBrushes[hBfUpdBtn] := {brush: hBrushBorder, text: ColorAccentBGR}
RoundCtrl(hBfUpdBtn, 166, 26, 7)
IconTips[hBfUpdBtn] := "Checks GitHub for a newer BlueFisch and installs it straight away:`nBlueFisch closes, the launcher updates the files and opens it again (a few seconds).`nYour settings and learned tuning stay as they are."
Gui, Font, s9 c%ColorText%, Segoe UI
stChk := BfTuneOn ? "Checked" : ""
Gui, Add, CheckBox, x%CX% y966 w420 h20 c%ColorText% vBfTuneOn %stChk% gSessionSettingChanged HwndhC, Self-tune each rod: steering (Precision / Lines) and Perfect cast
GeneralCtrls.Push(hC)
IconTips[hC] := "Each rod (read from your hotbar) gets its own`nKp, Kd and Stopping Distance and Perfect cast timing, saved in Documents\BlueFisch\Tuning.ini.`nEach fight is scored by how long the fish stays in the bar, less 4 points`nfor every time it slips out (a perfect catch never lets it out);`nsmall changes are kept only when they do better.`nTray menu > Reset learned tuning starts over."
ocChk := BfOcrOn ? "Checked" : ""
Gui, Add, CheckBox, x%CX% y990 w420 h20 c%ColorText% vBfOcrOn %ocChk% gSessionSettingChanged HwndhC, Read catch pop-ups (fish, rarity, mutation, weight)
GeneralCtrls.Push(hC)
IconTips[hC] := "Uses Windows' built-in text recognition, on this PC only,`nonce after each catch, for the catch log.`nCatches are logged to Documents\BlueFisch\Logs\catches.csv."
ssChk := BfSmartOn ? "Checked" : ""
Gui, Add, CheckBox, x%CX% y1014 w560 h20 c%ColorText% vBfSmartOn %ssChk% gSessionSettingChanged HwndhC, Smart steering: learns how each rod's bar moves and plans ahead (test)
GeneralCtrls.Push(hC)
IconTips[hC] := "Every fight teaches BlueFisch how the rod in hand moves: how fast its bar speeds up while held,`nslows down when let go, and its top speed (kept per rod in Tuning.ini, learned with this box off too).`nWith the box ticked it steers with that: each moment it plays the next half second forward for`nmany ways of holding and letting go, and picks the one that keeps the fish nearest the middle.`nNormal rods and Halibut Harpoon only, and only once the rod has been learned (a fight or two);`nuntil then, and for other rods, the usual steering plays."

hC := AddPanel(CARDX, 1052, CARDW, 168)
GeneralCtrls.Push(hC)
Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y1062 w%TXW% h16 HwndhL, HELP IMPROVE BLUEFISCH
GeneralCtrls.Push(hL)
Gui, Font, s9 Norm c%ColorText%, Segoe UI
tlDis := (BfTelUrl = "") ? "Disabled" : ""
Gui, Add, Text, x%CX% y1086 w%LW% h20 HwndhL, % "Send diagnostic data:" . (BfTelUrl = "" ? "  (coming soon)" : "")
GeneralCtrls.Push(hL)
dgCh := (BfDiag < 0) ? 1 : BfDiag + 1
Gui, Add, DropDownList, x%IX% y1084 w%IW% h100 vBfDiagChoice AltSubmit Choose%dgCh% %tlDis% gBfTelChanged HwndhBfDiagDdl, Off|Basic|Full
GeneralCtrls.Push(hBfDiagDdl)
ThemedCtrls.Push(hBfDiagDdl)
IconTips[hBfDiagDdl] := "Basic: twice in the first few minutes, then every 10 minutes and when you stop, a small report:`nversion, minutes, catches, per rod how fights went, counted problems, fish names missing`nfrom the list, screen size and the main settings, and per fight the bar width and steering values`n(for community tuning). A lost fight also sends its recording (at most 5 a session); a crash sends`nthe error and the log's end.`n`nFull: Basic, plus with a problem (F12, a stuck reset, a rod it can't read, a lost fight, an appraiser`nstop) the last 150 lines of the log, with name tags and other players' names taken out (at most 8`na session), and when a rod's minigame is up but can't be played, a picture of just the minigame`nstrip for the vision AI to learn its colours (at most one per rod a run), and the recording of a caught`nfight where the fish slipped out of the bar (at most 5 a session).`n`nNo Roblox name, files or chat. A random ID stands in for you."
Gui, Font, s8 Norm c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y1112 w%TXW% h30 HwndhBfDiagTxt, % BfDiagText(BfDiag)
GeneralCtrls.Push(hBfDiagTxt)
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y1150 w%LW% h20 HwndhL, Nickname (optional):
GeneralCtrls.Push(hL)
Gui, Add, Edit, x%IX% y1150 w%IW% h20 vBfTelNickIn gBfTelChanged Limit24 HwndhC, %BfTelNick%
GeneralCtrls.Push(hC)
ThemedCtrls.Push(hC)
IconTips[hC] := "Shown with your data so the developer can tell it is you.`nLeave empty to stay anonymous."
Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
Gui, Add, Text, x%CX% y1180 w170 h24 Center +0x100 +0x200 gBfTelShow HwndhC, 🔍  What gets sent
GeneralCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushBorder, text: ColorAccentBGR}
RoundCtrl(hC, 170, 24, 7)
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
return

;====================================================================================================;

BuildCastSection:

hC := AddPanel(CARDX, 120, CARDW, 62)
CastCtrls.Push(hC)

Gui, Font, s9 c%ColorMuted%, Segoe UI
Y := ContentTop

Gui, Add, Text, x%CX% y%Y% w%LW% h20 HwndhL, Cast mode:
CastCtrls.Push(hL)
CastModeChoice := (CastMode = "Perfect") ? 2 : 1
Gui, Add, DropDownList, x%IX% y%Y% w%IW% h100 vCastMode gCastModeChanged Choose%CastModeChoice% HwndhC, Normal|Perfect
CastCtrls.Push(hC)
ThemedCtrls.Push(hC)
Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
Gui, Add, Text, x%QX% y%Y% w16 h20 Center +0x100 +0x200 HwndhQ, ?
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
CastCtrls.Push(hQ)
IconTips[hQ] := "How the rod is cast.`n`nNORMAL - holds the mouse for a fixed time,`nthen lets go. Simple and reliable.`n`nPERFECT - watches the cast power bar and`nlets go the instant it fills, for a perfect`ncast every time. Needs the green and white`nbar colors to match your game."

CastGroupTop := 202

; ---- Normal group ----
hC := AddPanel(CARDX, 192, CARDW, 78)
NormalCastCtrls.Push(hC)
hC := AddPanel(CARDX, 280, CARDW, 108)
NormalCastCtrls.Push(hC)

Y := CastGroupTop
NormalCastDefs := [ ["Hold rod cast duration (ms)","HoldRodCastDuration"
	, "How long the mouse is held down to cast.`n`nHIGHER = casts further out.`nLOWER  = casts closer in."]
	, ["Wait for bobber delay (ms)","WaitForBobberDelay"
	, "How long to wait after casting before it`nstarts looking for the shake button.`n`nRaise it if shaking starts before the`nbobber has landed."] ]
for i, d in NormalCastDefs
	{
	lbl := d[1]
	var := d[2]
	hint := d[3]
	Gui, Add, Text, x%CX% y%Y% w%LW% h20 HwndhL, %lbl%:
	NormalCastCtrls.Push(hL)
	Gui, Add, Edit, x%IX% y%Y% w%IW% h20 v%var% gQueueAutoSave HwndhC +Number, % %var%
	NormalCastCtrls.Push(hC)
	ThemedCtrls.Push(hC)
	Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
	Gui, Add, Text, x%QX% y%Y% w16 h20 Center +0x100 +0x200 HwndhQ, ?
	Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
	NormalCastCtrls.Push(hQ)
	IconTips[hQ] := hint
	Y += RH
	}

Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y290 w%TXW% h16 HwndhNCTipHdr, QUICK RULES — NORMAL
NormalCastCtrls.Push(hNCTipHdr)
Gui, Font, s9 Norm cFFFFFF, Segoe UI
NormalCastTips := "• Casts a fixed distance every time.`n"
NormalCastTips .= "• Raise the hold duration to cast further out.`n"
NormalCastTips .= "• Raise the bobber delay on laggy servers.`n"
NormalCastTips .= "• No colors to calibrate — this always works."
Gui, Add, Text, x%CX% y312 w%TXW% h68 cFFFFFF HwndhNCTips, %NormalCastTips%
NormalCastCtrls.Push(hNCTips)
SpecialBrushes[hNCTips] := {brush: hBrushCard, text: 0xFFFFFF}

; ---- Perfect group ----
hC := AddPanel(CARDX, 192, CARDW, 222)
PerfectCastCtrls.Push(hC)
hC := AddPanel(CARDX, 424, CARDW, 148)
PerfectCastCtrls.Push(hC)

Gui, Font, s9 c%ColorMuted%, Segoe UI
Y := CastGroupTop
PerfectCastDefs := [ ["Green tolerance","PerfectGreenTolerance",1
	, "How closely the green marker on the cast bar`nmust match.`n`nHIGHER = more forgiving.`nTOO HIGH = matches the wrong thing."]
	, ["White tolerance","PerfectWhiteTolerance",1
	, "How closely the white fill bar must match.`n`nHIGHER = more forgiving.`nTOO HIGH = matches other white UI."]
	, ["Fail timeout (s)","PerfectFailTimeout",1
	, "How long to wait for a perfect release before`ngiving up and letting go anyway.`n`nStops the macro hanging if the bar is`nnever found."]
	, ["Release timing","PerfectReleaseTiming",0
	, "Nudges when it lets go.`n`nNEGATIVE = release EARLIER (use if it`nreleases too late).`nPOSITIVE = release LATER (use if it`nreleases too early).`n`n0 = default. Try steps of 0.5."]
	, ["Wait swings","PerfectWaitCycles",1
	, "How many full up-and-down swings of the`nwhite bar to watch before releasing.`n`n1 = watch one swing first (steadier timing,`nabout 0.8 s slower per cast).`n0 = release on the first swing."] ]
for i, d in PerfectCastDefs
	{
	lbl := d[1]
	var := d[2]
	isInt := d[3]
	hint := d[4]
	opt := isInt ? "+Number" : ""
	Gui, Add, Text, x%CX% y%Y% w%LW% h20 HwndhL, %lbl%:
	PerfectCastCtrls.Push(hL)
	Gui, Add, Edit, x%IX% y%Y% w%IW% h20 v%var% gQueueAutoSave HwndhC %opt%, % %var%
	PerfectCastCtrls.Push(hC)
	ThemedCtrls.Push(hC)
	Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
	Gui, Add, Text, x%QX% y%Y% w16 h20 Center +0x100 +0x200 HwndhQ, ?
	Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
	PerfectCastCtrls.Push(hQ)
	IconTips[hQ] := hint
	Y += RH
	}

Gui, Add, Text, x%CX% y%Y% w%LW% h20 HwndhL, Green bar color:
PerfectCastCtrls.Push(hL)
Gui, Add, Edit, x%IX% y%Y% w%IW% h20 vPerfectGreenColor gColorFieldChanged HwndhC, % PerfectGreenColor
PerfectCastCtrls.Push(hC)
ThemedCtrls.Push(hC)
Gui, Add, Progress, x%SWX% y%Y% w%SWW% h20 vCastGreenSwatch HwndhCastGreenSwatch Background60AA4A, 0
PerfectCastCtrls.Push(hCastGreenSwatch)
Y += RH

Gui, Add, Text, x%CX% y%Y% w%LW% h20 HwndhL, White bar color:
PerfectCastCtrls.Push(hL)
Gui, Add, Edit, x%IX% y%Y% w%IW% h20 vPerfectWhiteColor gColorFieldChanged HwndhC, % PerfectWhiteColor
PerfectCastCtrls.Push(hC)
ThemedCtrls.Push(hC)
Gui, Add, Progress, x%SWX% y%Y% w%SWW% h20 vCastWhiteSwatch HwndhCastWhiteSwatch BackgroundFFFEF3, 0
PerfectCastCtrls.Push(hCastWhiteSwatch)
Y += RH + 2

Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
Gui, Add, Text, x%CX% y%Y% w200 h26 Center +0x100 +0x200 gOpenColorManager HwndhC, 🎨  Color Manager  (F9)
PerfectCastCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorAccentBGR}
RoundCtrl(hC, 200, 26, 7)
; whether Perfect cast is learning its timing for the rod in hand (click: Logs > Rod tuning)
CastLrnX := CX + 212, CastLrnW := TXW - 212
Gui, Font, s9 Norm c%ColorText%, Segoe UI
Gui, Add, Text, x%CastLrnX% y%Y% w%CastLrnW% h26 +0x100 +0x200 gCastLearnClick HwndhCastLearn, % "  " . BfCastLearnLine()
PerfectCastCtrls.Push(hCastLearn)
SpecialBrushes[hCastLearn] := {brush: hBrushBorder, text: ColorTextBGR}
RoundCtrl(hCastLearn, CastLrnW, 26, 7)
IconTips[hCastLearn] := "With Self-tune on (General tab), each Perfect cast checks where the fill`nstopped after the release and nudges this rod's timing (at most 15 points).`nRelease timing above still adds on top.`n`nClick to see what it has learned (Logs > Rod tuning)."
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI

Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y434 w%TXW% h16 HwndhPCTipHdr, QUICK RULES — PERFECT
PerfectCastCtrls.Push(hPCTipHdr)
Gui, Font, s9 Norm cFFFFFF, Segoe UI
PerfectCastTips := "• With Self-tune on, the release timing is learned for each rod by itself.`n"
PerfectCastTips .= "• Still too late / too early? Release timing -0.5 / +0.5 on top.`n"
PerfectCastTips .= "• Never releases at all? Re-pick the green and white`n"
PerfectCastTips .= "   colors in the Color Manager, or raise the tolerances.`n"
PerfectCastTips .= "• Falls back to a normal cast if the bar is never found,`n"
PerfectCastTips .= "   so a bad calibration cannot hang it."
Gui, Add, Text, x%CX% y456 w%TXW% h100 cFFFFFF HwndhPCTips, %PerfectCastTips%
PerfectCastCtrls.Push(hPCTips)
SpecialBrushes[hPCTips] := {brush: hBrushCard, text: 0xFFFFFF}

return

;====================================================================================================;

BfCastLearnLine() {
	global BfTuneOn, DataDir, BfRodName
	if (!BfTuneOn)
		return "○  Learning off  ·  General > Self-tune"
	key := BfCastKey()
	IniRead, n, %DataDir%\Tuning.ini, %key%, Casts, 0
	IniRead, a, %DataDir%\Tuning.ini, %key%, Adj, 0
	a := BfTuneNum(a, 0, -15, 15)
	who := (BfRodName != "") ? BfRodName : "this rod"
	IniRead, gh, %DataDir%\Tuning.ini, %key%, Grades, %A_Space%
	if (gh != "")
		{
		p := 0, gs := StrSplit(gh, ",")
		for i, c in gs
			p += (c = "P") ? 1 : 0
		return "🧠  " . who . ": " . Round(p * 100 / gs.MaxIndex()) . "% perfect (last " . gs.MaxIndex() . ")"
		}
	if (n + 0 = 0)
		return "🧠  Learning on  ·  nothing yet for " . who
	return "🧠  Learning  ·  " . who . ": " . (a > 0 ? "+" : "") . Round(a, 1) . "  (" . n . " casts)"
}

CastLearnRefresh:
if (hCastLearn)
	GuiControl, 1:, %hCastLearn%, % "  " . BfCastLearnLine()
return

CastLearnClick:
LogsTab := "Tune"
LogsTuneKey := BfCastKey()
TargetSection := "Logs"
gosub, ShowSection
return

CastModeChanged:
GuiControlGet, CastMode, , CastMode
gosub, ApplyCastModeLocks
TargetSection := "Cast"
gosub, ShowSection
gosub, QueueAutoSave
return

;====================================================================================================;

ApplyCastModeLocks:
if (CastMode = "Perfect")
	{
	AutoZoomInCamera := false
	GuiControl, 1:, AutoZoomInCamera, 0
	GuiControl, 1:Disable, AutoZoomInCamera
	GuiControl, 1:Disable, AutoZoomDelay
	}
else
	{
	GuiControl, 1:Enable, AutoZoomInCamera
	GuiControl, 1:Enable, AutoZoomDelay
	}
return

;====================================================================================================;

BuildShakeSection:

hC := AddPanel(CARDX, 120, CARDW, 88)
ShakeCtrls.Push(hC)
hC := AddPanel(CARDX, 218, CARDW, 192)
ShakeCtrls.Push(hC)

Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y130 w%TXW% h16 HwndhL, MODE
ShakeCtrls.Push(hL)
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI

Y := 152
Gui, Add, Text, x%CX% y%Y% w%LW% h20 HwndhL, Shake mode:
ShakeCtrls.Push(hL)
ShakeModeChoice := (ShakeMode = "Disabled") ? 2 : 1
Gui, Add, DropDownList, x%IX% y%Y% w%IW% h100 vShakeMode gQueueAutoSave Choose%ShakeModeChoice% HwndhC, Navigation|Disabled
ShakeCtrls.Push(hC)
ThemedCtrls.Push(hC)
Y += RH

Gui, Add, Text, x%CX% y%Y% w%LW% h20 HwndhL, In-game navigation key:
ShakeCtrls.Push(hL)
Gui, Add, Edit, x%IX% y%Y% w%IW% h20 vNavigationKey gQueueAutoSave HwndhC, %NavigationKey%
ShakeCtrls.Push(hC)
ThemedCtrls.Push(hC)

Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y228 w%TXW% h16 HwndhL, SEARCH AREA
ShakeCtrls.Push(hL)
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI

Y := 250
ShakeAreaDefs := [ ["Navigation failsafe (s)","NavigationShakeFailsafe"]
                 , ["Navigation spam delay (ms)","NavigationSpamDelay"]
                 , ["Search area left (%)","ShakeAreaLeftPct"]
                 , ["Search area right (%)","ShakeAreaRightPct"]
                 , ["Search area top (%)","ShakeAreaTopPct"]
                 , ["Search area bottom (%)","ShakeAreaBottomPct"] ]
for i, d in ShakeAreaDefs
	{
	lbl := d[1]
	var := d[2]
	Gui, Add, Text, x%CX% y%Y% w%LW% h20 HwndhL, %lbl%:
	ShakeCtrls.Push(hL)
	Gui, Add, Edit, x%IX% y%Y% w%IW% h20 v%var% gQueueAutoSave HwndhC +Number, % %var%
	ShakeCtrls.Push(hC)
	ThemedCtrls.Push(hC)
	Y += RH
	}

return

;====================================================================================================;

BuildSpearSection:

hC := AddPanel(CARDX, 120, CARDW, 118)
SpearCtrls.Push(hC)
Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y130 w%TXW% h16 HwndhL, WHAT TO FISH WITH
SpearCtrls.Push(hL)
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
Y := 152
Gui, Add, Text, x%CX% y%Y% w%LW% h20 HwndhL, Fishing method:
SpearCtrls.Push(hL)
FmChoice := (FishingMethod = "Spear") ? 2 : ((FishingMethod = "Harpoon") ? 3 : 1)
Gui, Add, DropDownList, x%IX% y%Y% w%IW% h100 vFishingMethod gQueueAutoSave Choose%FmChoice% HwndhC, Rod|Spear|Harpoon
SpearCtrls.Push(hC)
ThemedCtrls.Push(hC)
Y += RH + 4
Gui, Font, s8 Norm c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y%Y% w%TXW% h48 HwndhL, Rod uses the Cast, Shake and Minigame tabs. Spear and Harpoon use the settings below and never touch the camera: no zoom, camera mode, look-down or blur. They also skip rod re-equip, totems, aquarium and keeper. Save after changing the method.
SpearCtrls.Push(hL)
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI

; kind: num | str | color | chk | ddl (options in [5])
SpSpearRows := [ ["Spear hotbar key","SpearSlotKey","str"
		, "The hotbar key your spear is on. Leave blank if you`nequip it yourself before pressing Start.`n`nIf the Equipment bag key (General tab) is set, it is`npressed first so the spear always ends up equipped."]
	, ["Clicks per second","SpearCPS","num"
		, "Total clicks per second during the spear minigame,`nalternating left and right. Rarer fish drain the bar`nfaster, so they need more.`n`n20 is a good start. If a fish still drains the bar,`ntry 25-30. Above ~30 Roblox may start dropping clicks`n(it reads input once per frame)."]
	, ["Prime mode: play the minigames I start","SpearPrime","chk"
		, "Start primes the macro instead of fishing on its own:`nyou strike a fish yourself, the macro plays that spear`nminigame, then waits primed for your next strike.`nPress Start/Stop to end it.`n`nNeeds the spear minigame colour below."]
	, ["Click hold time (ms)","SpearHoldMs","num"
		, "How long each click is held down. Lower allows more`nclicks per second. If clicks stop registering, raise it`n(Roblox needs to see the button down for a frame)."]
	, ["Strike every (ms) while waiting","SpearIdleDelay","num"
		, "With a minigame colour set: how often to strike while`nno minigame is up. Each strike near a fish has a`nchance to start the minigame."]
	, ["Spear minigame colour","SpearBarColor","color"
		, "Built in: 0xF1F1F1, the white block on the spear`nminigame's bottom bar (84-87 % down the screen).`nOnly change it if detection fails - check with`nTest detection at the bottom of this tab."]
	, ["Colour tolerance","SpearBarTolerance","num", ""]
	, ["Search area top (%)","SpearAreaTopPct","num", "Only look for the minigame colour between these two`nheights of the window. Narrow it if something in the`nworld has the same colour."]
	, ["Search area bottom (%)","SpearAreaBottomPct","num", ""]
	, ["Search area left (%)","SpearAreaLeftPct","num", "The spear bar sits in the middle of the screen, like`nthe rod bar. Keeping the sides out stops white things`nsuch as the weather icons from counting."]
	, ["Search area right (%)","SpearAreaRightPct","num", ""]
	, ["Minigame over after (ms)","SpearEndGrace","num", "How long the minigame colour must be gone before`nthe minigame counts as finished."]
	, ["Pause after a minigame (ms)","SpearCooldown","num", ""] ]

SpHarpoonRows := [ ["Harpoon gun hotbar key","HarpoonSlotKey","str"
		, "The hotbar key your harpoon gun is on. Leave blank`nif you equip it yourself before pressing Start."]
	, ["Fire mode","HarpoonFireMode","ddl"
		, "Red dot: park the cursor where fish swim past;`nit fires when the cursor dot turns red (a fish is`nunder it and in range).`nTimed: clicks where the cursor is on a timer.`nManual: you click fish, the macro only plays`nthe PULL minigame.`n`nThe camera and mouse are never moved while waiting.", "Red dot|Timed|Manual"]
	, ["Red dot colour","HarpoonDotColor","color"
		, "Optional. Leave blank to accept any strong red.`nPick it from screen if the dot is not detected."]
	, ["Red dot tolerance","HarpoonDotTolerance","num", ""]
	, ["Red dot check radius (px)","HarpoonDotRadius","num", "How far around the cursor to look for the red dot."]
	, ["Timed mode: fire every (ms)","HarpoonTimedEvery","num", ""]
	, ["Reload time (ms)","HarpoonReload","num", "Your gun's Reload stat in ms (e.g. 6 s = 6000).`nThe macro will not fire again before this."]
	, ["Wait for a hit (ms)","HarpoonHitWait","num", "After firing, how long to wait for PULL buttons`nbefore treating the shot as a miss."]
	, ["PULL button colour","HarpoonPullColor","color"
		, "Built in: 0x252120, the dark fill of the round PULL`nbutton. Buttons are also checked for size, shape and`nthe white PULL! text, so dark things in the world are`nignored. Only change this if Test detection misses them."]
	, ["PULL colour tolerance","HarpoonPullTolerance","num", ""]
	, ["Pause after each PULL (ms)","HarpoonPullCooldown","num", "Wait after each click so the same button is not`nclicked twice. A click on empty space costs progress."]
	, ["Lead moving buttons (ms)","HarpoonPullLead","num", "Aim this far ahead of a moving button. 0 = off.`nTry 20-40 if clicks land behind fast buttons."]
	, ["PULL minigame over after (ms)","HarpoonPullEnd","num", "No PULL button for this long = minigame finished."] ]

SpCardY := 248
SpRows := SpSpearRows
SpTitle := "SPEAR"
gosub, SpAddCard
SpCardY := SpCardY + SpCardH + 10
SpRows := SpHarpoonRows
SpTitle := "HARPOON GUN"
gosub, SpAddCard
SpCardY := SpCardY + SpCardH + 10

hC := AddPanel(CARDX, SpCardY, CARDW, 96)
SpearCtrls.Push(hC)
Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Y := SpCardY + 10
Gui, Add, Text, x%CX% y%Y% w%TXW% h16 HwndhL, DETECTION CHECK
SpearCtrls.Push(hL)
Y += 22
Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
Gui, Add, Text, x%CX% y%Y% w170 h28 Center +0x100 +0x200 vSpTestBtn gSpTestToggle HwndhC, ▶  Test detection
SpearCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushBorder, text: ColorAccentBGR}
RoundCtrl(hC, 170, 28, 7)
Gui, Font, s9 Norm cFFFFFF, Segoe UI
SpOutX := CX + 180
SpOutW := TXW - 180
Gui, Add, Text, x%SpOutX% y%Y% w%SpOutW% h52 vSpTestOut HwndhC, Uses the values typed above (even unsaved).`nOpen Roblox next to this window and watch the ticks.
SpearCtrls.Push(hC)
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI

return

SpAddCard:
SpCardH := 40 + SpRows.Length() * RH
hC := AddPanel(CARDX, SpCardY, CARDW, SpCardH)
SpearCtrls.Push(hC)
Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Y := SpCardY + 10
Gui, Add, Text, x%CX% y%Y% w%TXW% h16 HwndhL, %SpTitle%
SpearCtrls.Push(hL)
Y += 22
for i, d in SpRows
	{
	lbl := d[1]
	var := d[2]
	kind := d[3]
	hint := d[4]
	Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
	if (kind = "chk")
		{
		Gui, Font, s9 c%ColorText%, Segoe UI
		chk := %var% ? "Checked" : ""
		Gui, Add, CheckBox, x%CX% y%Y% w300 h20 c%ColorText% v%var% %chk% gQueueAutoSave HwndhC, %lbl%
		SpearCtrls.Push(hC)
		}
	else
		{
		Gui, Add, Text, x%CX% y%Y% w%LW% h20 HwndhL, %lbl%:
		SpearCtrls.Push(hL)
		if (kind = "ddl")
			{
			SpOpts := d[5]
			Gui, Add, DropDownList, x%IX% y%Y% w%IW% h100 v%var% gQueueAutoSave HwndhC, %SpOpts%
			GuiControl, 1:ChooseString, %var%, % %var%
			}
		else if (kind = "color")
			{
			SpEW := IW - 70
			Gui, Add, Edit, x%IX% y%Y% w%SpEW% h20 v%var% gQueueAutoSave HwndhC, % %var%
			SpearCtrls.Push(hC)
			ThemedCtrls.Push(hC)
			SpPX := IX + SpEW + 6
			Gui, Font, s8 Bold c%ColorAccent%, Segoe UI
			Gui, Add, Text, x%SpPX% y%Y% w64 h20 Center +0x100 +0x200 vSpPick%var% gSpPickColor HwndhC, 🎯 Pick
			SpecialBrushes[hC] := {brush: hBrushBorder, text: ColorAccentBGR}
			RoundCtrl(hC, 64, 20, 5)
			Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
			}
		else if (kind = "num")
			Gui, Add, Edit, x%IX% y%Y% w%IW% h20 v%var% gQueueAutoSave HwndhC +Number, % %var%
		else
			Gui, Add, Edit, x%IX% y%Y% w%IW% h20 v%var% gQueueAutoSave HwndhC, % %var%
		SpearCtrls.Push(hC)
		if (kind != "color")
			ThemedCtrls.Push(hC)
		}
	if (hint != "")
		{
		Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
		Gui, Add, Text, x%QX% y%Y% w16 h20 Center +0x100 +0x200 HwndhQ, ?
		SpearCtrls.Push(hQ)
		IconTips[hQ] := hint
		}
	Y += RH
	}
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
return

SpPickColor:
SpPickVar := SubStr(A_GuiControl, 7)
if (!CMTargetSection.HasKey(SpPickVar))
	return
CMSel := SpPickVar
Gui, 1:+OwnDialogs
msgbox, 4160, BlueFisch, % "Colour picker ready for: " . CMTargetLabel[SpPickVar]
	. "`n`n1. Go to Roblox and wait until it is on screen."
	. "`n2. Press F9 - the screen freezes."
	. "`n3. Click it (click a few spots to add more shades)."
	. "`n4. Right-click or Esc to finish."
	. "`n`nTo start over, clear the box before picking."
return

SpTestToggle:
if (SpTesting)
	{
	SpTesting := false
	SetTimer, SpTestTick, Off
	GuiControl, 1:, SpTestBtn, ▶  Test detection
	GuiControl, 1:, SpTestOut, Test stopped.
	return
	}
if (MacroRunning)
	{
	GuiControl, 1:, SpTestOut, Stop the macro first.
	return
	}
SpTesting := true
GuiControl, 1:, SpTestBtn, ⏹  Stop test
SetTimer, SpTestTick, 250
return

SpTestTick:
if (!SpTesting or TargetSection != "Spear" or MacroRunning)
	{
	SpTesting := false
	SetTimer, SpTestTick, Off
	GuiControl, 1:, SpTestBtn, ▶  Test detection
	return
	}
gosub, ResolveRoblox
if (!RobloxHwnd)
	{
	GuiControl, 1:, SpTestOut, Roblox is not open.
	return
	}
RobloxClientRect(RobloxHwnd, SpTL, SpTT, WindowWidth, WindowHeight)
if (WindowWidth < 100 or WindowHeight < 100)
	{
	GuiControl, 1:, SpTestOut, Roblox window is minimised.
	return
	}
for SpTI, SpTK in ["SpearBarColor","SpearBarTolerance","SpearAreaTopPct","SpearAreaBottomPct","SpearAreaLeftPct","SpearAreaRightPct"
	, "HarpoonDotColor","HarpoonDotTolerance","HarpoonDotRadius","HarpoonPullColor","HarpoonPullTolerance"]
	{
	GuiControlGet, SpTV, 1:, %SpTK%
	SpT_%SpTK% := ErrorLevel ? %SpTK% : SpTV
	}
SpDefaults(SpT_SpearBarColor, SpT_SpearBarTolerance, SpT_SpearAreaTopPct, SpT_SpearAreaBottomPct, SpT_SpearBarColor, SpT_SpearBarTolerance, SpT_SpearAreaTopPct, SpT_SpearAreaBottomPct)
SpTTop := Round(WindowHeight * ClampPct(SpT_SpearAreaTopPct, 0, 99) / 100)
SpTBot := Round(WindowHeight * ClampPct(SpT_SpearAreaBottomPct, 1, 100) / 100) - 1
if (SpTBot <= SpTTop)
	SpTBot := SpTTop + 1
if (ColCount(SpT_SpearBarColor) < 1)
	SpTxt := "Spear minigame: colour not set"
else if (SpFindBlob(SpT_SpearBarColor, SpT_SpearBarTolerance + 0, Round(WindowWidth * ClampPct(SpT_SpearAreaLeftPct, 0, 99) / 100), SpTTop, Round(WindowWidth * ClampPct(SpT_SpearAreaRightPct, 1, 100) / 100) - 1, SpTBot, 30, 20, SpTX, SpTY))
	SpTxt := "Spear minigame: ✔ seen at " . SpTX . ", " . SpTY
else
	SpTxt := "Spear minigame: ✘ not seen"
CoordMode, Mouse, Screen
MouseGetPos, SpTMX, SpTMY
CoordMode, Mouse, Client
SpTMX -= SpTL
SpTMY -= SpTT
if (SpTMX < 0 or SpTMY < 0 or SpTMX >= WindowWidth or SpTMY >= WindowHeight)
	SpTxt .= "`nCursor dot: move the mouse over Roblox"
else
	{
	SpTRed := HpDotRed(SpT_HarpoonDotColor, SpT_HarpoonDotTolerance + 0, SpT_HarpoonDotRadius + 0, SpTMX, SpTMY)
	SpTxt .= "`nCursor dot: " . (SpTRed ? "✔ red - would fire" : "✘ not red")
	}
if (HpFindPull(SpTX, SpTY))
	SpTxt .= "`nPULL button: ✔ at " . SpTX . ", " . SpTY
else
	SpTxt .= "`nPULL button: ✘ not seen"
GuiControl, 1:, SpTestOut, %SpTxt%
return

;====================================================================================================;

;====================================================================================================;

BuildMinigameSection:


MgBlocks := {}

; ------------------------------------------------- detection mode, special rod, edge fallback
MgBlockOpen("mode", 120, 90)
Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y130 w%TXW% h16 HwndhL, DETECTION
MgAdd("mode", hL)
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI

Y := 152
Gui, Add, Text, x%CX% y%Y% w%LW% h20 HwndhL, Detection mode:
MgAdd("mode", hL)
ControlModeChoice := (ControlMode = "Manual") ? 1 : ((ControlMode = "Lines") ? 3 : 2)
Gui, Add, DropDownList, x%IX% y%Y% w%IW% h100 vControlMode gControlModeChanged Choose%ControlModeChoice% HwndhC, Manual|Precision|Lines
ControlModeDdl := hC
MgAdd("mode", hC)
ThemedCtrls.Push(hC)
Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
Gui, Add, Text, x%QX% y%Y% w16 h20 Center +0x100 +0x200 HwndhQ, ?
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
MgAdd("mode", hQ)
IconTips[hQ] := "How the macro steers the bar.`n`nPRECISION - looks at the bar every frame and`nre-decides instantly. It also tracks how fast`nthe fish is MOVING, so it aims where the fish`nis going. Almost no tuning needed.`n`nLINES - reads the bar's EDGES instead of`nmatching colors, so your color picks do not`nmatter at all.`n`nMANUAL - presses the mouse for a calculated`nnumber of milliseconds, then brakes. You tune`nthe timings yourself with multipliers."

Y += RH
Gui, Add, Text, x%CX% y%Y% w%LW% h20 HwndhL, Special rod (use default skin):
MgAdd("mode", hL)
SpecialBrushes[hL] := {brush: hBrushCard, text: ColorRedBGR}
SpecialRodChoice := 1
Gui, Add, DropDownList, x%IX% y%Y% w%IW% h320 vSpecialRod gSpecialRodChanged Choose%SpecialRodChoice% HwndhC, Auto|Normal|Pinions Aria|Requiem|Darkheart|Bellona's Waraxe|Dreambreaker|Tranquility|Noiseform|Verdant Oath|Lullaby|Castbound|Remembrance|MiguRod|Halibut Harpoon|Splitbranch Twig|Tryhard Rod|Thalassar's Ruin
GuiControl, 1:ChooseString, SpecialRod, % (SpecialRod = "None" ? "Auto" : SpecialRod)
IconTips[hC] := "Auto: BlueFisch reads your rod from the hotbar (Rod slot key)`nwhen rod fishing starts and picks its mode itself.`nNormal: always play the rod as a normal rod.`nA rod name: always use that rod's mode."
MgAdd("mode", hC)
ThemedCtrls.Push(hC)
Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
Gui, Add, Text, x%QX% y%Y% w16 h20 Center +0x100 +0x200 HwndhQ, ?
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
MgAdd("mode", hQ)
IconTips[hQ] := "Extra behaviour for rods with their own`nmechanics.`n`nUse the DEFAULT rod skin. Other skins`nchange how the bar looks and break detection.`n`nSPLITBRANCH TWIG - clicks one of the two fish`nwhen the rod asks you to choose. The minigame`nitself is unchanged."

; -------------------------------------------------------------------------------- bar colors
MgBlockOpen("colors", 204, 276)
Y := 220
ColorFieldDefs := [ ["Fish line color","FishColor","FishColorSwatch"
	, "The thin marker that slides along the bar."]
	, ["Bar left-end color","BarLeftColor","BarLeftColorSwatch"
	, "The LEFT end of the reeling bar.`n`nEach entry holds a LIST - if the bar changes`nshade as it fills, add every shade its left`nend takes."]
	, ["Bar right-end color","BarRightColor","BarRightColorSwatch"
	, "The RIGHT end of the reeling bar.`n`nEach entry holds a LIST - if the bar changes`nshade as it fills, add every shade its right`nend takes."]
	, ["Bar arrow color","ArrowColor","ArrowColorSwatch"
	, "The small arrow drawn inside the reeling bar."] ]

for i, d in ColorFieldDefs
	{
	lbl := d[1]
	var := d[2]
	sw := d[3]
	hint := d[4]
	Gui, Add, Text, x%CX% y%Y% w%LW% h20 HwndhL, %lbl%:
	MgAdd("colors", hL)
	Gui, Add, Edit, x%IX% y%Y% w%IW% h20 v%var% gColorFieldChanged HwndhC, % %var%
	MgAdd("colors", hC)
	ThemedCtrls.Push(hC)
	swVal := Format("{:06X}", ColMain(%var%))
	if (!ColCount(%var%))
		swVal := "202020"
	Gui, Add, Progress, x%SWX% y%Y% w%SWW% h20 v%sw% Background%swVal% HwndhS, 0
	MgAdd("colors", hS)
	Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
	Gui, Add, Text, x%QX% y%Y% w16 h20 Center +0x100 +0x200 HwndhQ, ?
	Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
	MgAdd("colors", hQ)
	IconTips[hQ] := hint
	Y += RH
	}

MiniColorFieldDefs := [ ["Bar color tolerance","BarColorTolerance"
	, "How closely the picked colors must match.`n`nHIGHER = more forgiving.`nTOO HIGH = matches the wrong thing.`n`nBefore pushing this up, add the extra shade`nas another color in the Color Manager - that`nis far safer than a wide tolerance."]
	, ["Fish line tolerance","FishBarColorTolerance"
	, "How closely a pixel must match the fish line`ncolor to count as the fish.`n`nHIGHER = more forgiving. Raise this if the`nminigame is never detected.`nTOO HIGH = scenery gets mistaken for the fish."]
	, ["Arrow tolerance","ArrowColorTolerance"
	, "How closely the arrow's color must match.`n`nHIGHER = more forgiving (good if the rod`nshifts hue or the screen shakes).`nTOO HIGH = matches the wrong thing."] ]

for i, d in MiniColorFieldDefs
	{
	lbl := d[1]
	var := d[2]
	hint := d[3]
	Gui, Add, Text, x%CX% y%Y% w%LW% h20 HwndhL, %lbl%:
	MgAdd("colors", hL)
	Gui, Add, Edit, x%IX% y%Y% w%IW% h20 v%var% gQueueAutoSave HwndhC +Number, % %var%
	MgAdd("colors", hC)
	ThemedCtrls.Push(hC)
	Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
	Gui, Add, Text, x%QX% y%Y% w16 h20 Center +0x100 +0x200 HwndhQ, ?
	Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
	MgAdd("colors", hQ)
	IconTips[hQ] := hint
	Y += RH
	}

Y += 4
Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
Gui, Add, Text, x%CX% y%Y% w200 h26 Center +0x100 +0x200 gOpenColorManager HwndhC, 🎨  Color Manager  (F9)
MgAdd("colors", hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorAccentBGR}
RoundCtrl(hC, 200, 26, 7)
Gui, Font, s8 Norm c%ColorMuted%, Segoe UI
Gui, Add, Text, x412 y%Y% w316 h26 +0x200 HwndhL, Every entry holds a LIST — add each shade.
MgAdd("colors", hL)
SpecialBrushes[hL] := {brush: hBrushCard, text: ColorMutedBGR}

Y += 30
Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
Gui, Add, Text, x%CX% y%Y% w200 h26 Center +0x100 +0x200 gMgRestoreDefaults HwndhC, ↺  Restore defaults
MgAdd("colors", hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorAccentBGR}
RoundCtrl(hC, 200, 26, 7)
Gui, Font, s8 Norm c%ColorMuted%, Segoe UI
Gui, Add, Text, x412 y%Y% w316 h26 +0x200 HwndhL, Resets Setup and every Color Manager color.
MgAdd("colors", hL)
SpecialBrushes[hL] := {brush: hBrushCard, text: ColorMutedBGR}
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI

; --------------------------------------------------------------------- falling notes (Pinions)
MgBlockOpen("notes", 204, 162)
Y := 220
Gui, Add, Text, x%CX% y%Y% w%LW% h20 HwndhL, Note color:
MgAdd("notes", hL)
SpecialBrushes[hL] := {brush: hBrushCard, text: ColorYellowBGR}
Gui, Add, Edit, x%IX% y%Y% w%IW% h20 vNoteColor gColorFieldChanged HwndhC, % NoteColor
MgAdd("notes", hC)
ThemedCtrls.Push(hC)
swVal := Format("{:06X}", ColMain(NoteColor))
if (!ColCount(NoteColor))
	swVal := "202020"
Gui, Add, Progress, x%SWX% y%Y% w%SWW% h20 vNoteColorSwatch Background%swVal% HwndhS, 0
MgAdd("notes", hS)
Y += RH

NoteFieldDefs := [ ["Note tolerance","NoteColorTolerance"
	, "Leave at 15.`n`nPink note line missing while notes fall:`nraise to 18-22.`n`nFish icon getting marked as a note:`nlower to 10-12.`n`nCapped at 25."]
	, ["Note priority","NoteBias"
	, "Leave at 100.`n`nPinions Aria: 100 = every note. The bar stays on the`nfish until the last moment it can still reach the`nnote, catches it, and goes back.`nLosing fish while the bar is away on notes: lower to`n80 (keeps 22 % progress in hand before leaving) or`n60 (keeps 32 %). 0 = ignore notes.`n`nOther rods: 100 = go straight to the note,`n0 = track the fish only."]
	, ["Resonance hand-off (px)","NoteHandoff"
	, "Resonance state only.`n`nHow many pixels BEFORE a note lands to start`nmoving to the next note behind it.`n`nHIGHER = leaves early, reaches the second note`nin time but can drop the first.`n0 = never leave early (old behaviour)."] ]

for i, d in NoteFieldDefs
	{
	lbl := d[1]
	var := d[2]
	hint := d[3]
	Gui, Add, Text, x%CX% y%Y% w%LW% h20 HwndhL, %lbl%:
	MgAdd("notes", hL)
	SpecialBrushes[hL] := {brush: hBrushCard, text: ColorYellowBGR}
	Gui, Add, Edit, x%IX% y%Y% w%IW% h20 v%var% gQueueAutoSave HwndhC +Number, % %var%
	MgAdd("notes", hC)
	ThemedCtrls.Push(hC)
	Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
	Gui, Add, Text, x%QX% y%Y% w16 h20 Center +0x100 +0x200 HwndhQ, ?
	Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
	MgAdd("notes", hQ)
	IconTips[hQ] := hint
	Y += RH
	}

Y += 4
Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
Gui, Add, Text, x%CX% y%Y% w200 h26 Center +0x100 +0x200 gOpenColorManager HwndhC, 🎨  Color Manager  (F9)
MgAdd("notes", hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorAccentBGR}
RoundCtrl(hC, 200, 26, 7)
Gui, Font, s8 Norm c%ColorMuted%, Segoe UI
Gui, Add, Text, x412 y%Y% w316 h26 +0x200 HwndhL, Notes are hunted across the Shake search area.
MgAdd("notes", hL)
SpecialBrushes[hL] := {brush: hBrushCard, text: ColorMutedBGR}
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI

; ------------------------------------------------------------------- Requiem reel limits
MgBlockOpen("reel", 204, 70)
ReelFieldDefs := [ ["Min hold (ms)","ReelMinHold"
	, "Once the macro presses the mouse it will not`nrelease for at least this long.`n`nRaise it if the reel keeps snapping.`nToo high = sluggish, overshoots the fish."]
	, ["Min release (ms)","ReelMinRelease"
	, "Once the macro releases it will not press again`nfor at least this long.`n`nRaise it if the reel keeps snapping.`nToo high = sluggish, falls behind the fish."] ]
Y := 216
for i, d in ReelFieldDefs
	{
	lbl := d[1]
	var := d[2]
	hint := d[3]
	Gui, Add, Text, x%CX% y%Y% w%LW% h20 HwndhL, %lbl%:
	MgAdd("reel", hL)
	SpecialBrushes[hL] := {brush: hBrushCard, text: ColorYellowBGR}
	Gui, Add, Edit, x%IX% y%Y% w%IW% h20 v%var% gQueueAutoSave HwndhC +Number, % %var%
	MgAdd("reel", hC)
	ThemedCtrls.Push(hC)
	Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
	Gui, Add, Text, x%QX% y%Y% w16 h20 Center +0x100 +0x200 HwndhQ, ?
	Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
	MgAdd("reel", hQ)
	IconTips[hQ] := hint
	Y += RH
	}

; ----------------------------------------------------------- Remembrance: living / departed
MgBlockOpen("remem", 204, 96)
Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y212 w%TXW% h16 HwndhL, REMEMBRANCE
MgAdd("remem", hL)
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
Y := 236
Gui, Add, Text, x%CX% y%Y% w%LW% h20 HwndhL, Rod state:
MgAdd("remem", hL)
SpecialBrushes[hL] := {brush: hBrushCard, text: ColorYellowBGR}
RemembranceChoice := (RemembranceMode = "Departed") ? 2 : 1
Gui, Add, DropDownList, x%IX% y%Y% w%IW% h100 vRemembranceMode gRemembranceModeChanged Choose%RemembranceChoice% HwndhC, Living|Departed
MgAdd("remem", hC)
ThemedCtrls.Push(hC)
Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
Gui, Add, Text, x%QX% y%Y% w16 h20 Center +0x100 +0x200 HwndhQ, ?
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
MgAdd("remem", hQ)
IconTips[hQ] := "Which state the rod is in.`n`nBoth states put a second, BLACK fish line on the`nbar, and you want to stay off it.`n`nLIVING - sitting on both lines PAUSES progress,`nso the bar still takes the white line when the two`nare too close to separate.`n`nDEPARTED - sitting on both LOSES progress, so the`nbar keeps clear of the black line even if it has to`ngive up the white one for a moment."
Y += RH
Gui, Font, s8 Norm c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y%Y% w%TXW% h20 +0x200 HwndhL, Switching state re-fills the bar colors - they differ between the two.
MgAdd("remem", hL)
SpecialBrushes[hL] := {brush: hBrushCard, text: ColorMutedBGR}
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI

; --------------------------------------------------------------------------- manual steering
TuningFieldDefs := [ ["Stable Right Multiplier","StableRightMultiplier"
	, "GAS PEDAL for moving RIGHT.`n`nTOO HIGH  = shoots past the fish.`nTOO LOW   = never catches up to it."]
	, ["Stable Right Division","StableRightDivision"
	, "BRAKES after moving right.`n`nBIGGER number = WEAKER brakes (slides past).`nSMALLER number = STRONGER brakes (stops early).`n`nYes, it works backwards."]
	, ["Stable Left Multiplier","StableLeftMultiplier"
	, "GAS PEDAL for moving LEFT.`n`nTOO HIGH  = shoots past the fish.`nTOO LOW   = never catches up to it."]
	, ["Stable Left Division","StableLeftDivision"
	, "BRAKES after moving left.`n`nBIGGER number = WEAKER brakes (slides past).`nSMALLER number = STRONGER brakes (stops early).`n`nYes, it works backwards."]
	, ["Unstable Right Multiplier","UnstableRightMultiplier"
	, "Gas pedal for RIGHT, used only when the macro`nCANNOT SEE the bar and is guessing.`n`nTOO HIGH = shoots past.  TOO LOW = too slow."]
	, ["Unstable Right Division","UnstableRightDivision"
	, "Brakes for the guessing right move.`n`nBIGGER = weaker brakes.`nSMALLER = stronger brakes."]
	, ["Unstable Left Multiplier","UnstableLeftMultiplier"
	, "Gas pedal for LEFT, used only when the macro`nCANNOT SEE the bar and is guessing.`n`nTOO HIGH = shoots past.  TOO LOW = too slow."]
	, ["Unstable Left Division","UnstableLeftDivision"
	, "Brakes for the guessing left move.`n`nBIGGER = weaker brakes.`nSMALLER = stronger brakes."]
	, ["Right Ankle Break Multiplier","RightAnkleBreakMultiplier"
	, "Tiny PAUSE before turning around to go right.`n`nTOO HIGH = smooth but slow to react.`nTOO LOW  = jittery, shakes back and forth."]
	, ["Left Ankle Break Multiplier","LeftAnkleBreakMultiplier"
	, "Tiny PAUSE before turning around to go left.`n`nTOO HIGH = smooth but slow to react.`nTOO LOW  = jittery, shakes back and forth."] ]

MgBlockOpen("manual", 456, 288)
Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y466 w%TXW% h16 HwndhC, MANUAL STEERING
MgAdd("manual", hC)
Gui, Font, s9 c%ColorDark%, Segoe UI
Gui, Add, Text, x%CX% y486 w%TXW% h22 +0x200 HwndhWarn, ⚠  Wrong values break tracking. Hover a ? to learn more.
MgAdd("manual", hWarn)
SpecialBrushes[hWarn] := {brush: hBrushAmber, text: ColorDarkBGR}
RoundCtrl(hWarn, TXW, 22, 6)
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI

Y := 516
for i, d in TuningFieldDefs
	{
	lbl := d[1]
	var := d[2]
	hint := d[3]
	Gui, Add, Text, x%CX% y%Y% w%LW% h20 HwndhL, %lbl%:
	MgAdd("manual", hL)
	Gui, Add, Edit, x%IX% y%Y% w%IW% h20 v%var% gQueueAutoSave HwndhC, % %var%
	MgAdd("manual", hC)
	ThemedCtrls.Push(hC)
	Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
	Gui, Add, Text, x%QX% y%Y% w16 h20 Center +0x100 +0x200 HwndhQ, ?
	Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
	MgAdd("manual", hQ)
	IconTips[hQ] := hint
	Y += 24
	}

; ------------------------------------------------------------------------ precision steering
PrecisionFieldDefs := [ ["Kp","Kp"
	, "How hard it steers based on DISTANCE from`nthe fish.`n`nTOO HIGH = overshoots and wobbles.`nTOO LOW  = drifts, never quite arrives.`n`nSafe range: 0.3 to 0.8."]
	, ["Kd","Kd"
	, "How hard it steers based on SPEED. This is`nthe part Manual mode has no equivalent for --`nit accounts for the fish MOVING.`n`nTOO HIGH = sluggish, over-damped.`nTOO LOW  = oscillates around the fish.`n`nThis is the most important value here."]
	, ["Velocity Smoothing","VelocitySmoothing"
	, "How much it trusts the newest speed reading.`n0.2 means 20% new, 80% history.`n`nHIGHER = reacts faster but jitters more.`nLOWER  = smoother but slower to notice a`nchange of direction."]
	, ["Stopping Distance","StoppingDistanceMultiplier"
	, "How early it starts braking, measured in`nspeed. Faster closing = brakes sooner.`n`nTOO HIGH = brakes way too early, crawls.`nTOO LOW  = sails straight past the fish."] ]

MgBlockOpen("precision", 456, 144)
Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y466 w%TXW% h16 HwndhC, PRECISION STEERING
MgAdd("precision", hC)
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI

Y := 488
for i, d in PrecisionFieldDefs
	{
	lbl := d[1]
	var := d[2]
	hint := d[3]
	Gui, Add, Text, x%CX% y%Y% w%LW% h20 HwndhL, %lbl%:
	MgAdd("precision", hL)
	Gui, Add, Edit, x%IX% y%Y% w%IW% h20 v%var% gQueueAutoSave HwndhC, % %var%
	MgAdd("precision", hC)
	ThemedCtrls.Push(hC)
	Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
	Gui, Add, Text, x%QX% y%Y% w16 h20 Center +0x100 +0x200 HwndhQ, ?
	Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
	MgAdd("precision", hQ)
	IconTips[hQ] := hint
	Y += 24
	}

; ------------------------------------------------------------------------------- bar behaviour
MgBlockOpen("barctl", 620, 142)
Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y630 w%TXW% h16 HwndhC, BAR BEHAVIOUR
MgAdd("barctl", hC)
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI

Y := 652
MinigameFieldDefs := [ ["Minigame failsafe (s)","BarCalculationFailsafe",1
	, "Max SECONDS for one minigame (including waiting`nfor the bar). If it runs over, the macro re-equips`nthe rod and starts a fresh cast.`n`nDefault 60."]
	, ["Stabilizer clicks","StabilizerLoop",1
	, "Rapid clicks after each move to hold the bar`nstill. Lower control = increase (12-14)`n`nHIGHER = steadier, holds position better.`nLOWER = reacts faster."]
	, ["Side bar ratio","SideBarRatio",0
	, "How far in from the edges the amber markers sit.`n`nHIGHER = markers move inward, so the macro`nstarts edge-holding sooner.`nLOWER = markers sit closer to the edges."]
	, ["Side wait multiplier","SideBarWaitMultiplier",0
	, "How long it waits at the far edges before`ncoming back.`n`nHIGHER = waits longer (less bouncing).`nLOWER = leaves the edge sooner."] ]

for i, d in MinigameFieldDefs
	{
	lbl := d[1]
	var := d[2]
	isInt := d[3]
	hint := d[4]
	opt := isInt ? "+Number" : ""
	Gui, Add, Text, x%CX% y%Y% w%LW% h20 HwndhL, %lbl%:
	MgAdd("barctl", hL)
	Gui, Add, Edit, x%IX% y%Y% w%IW% h20 v%var% gQueueAutoSave HwndhC %opt%, % %var%
	MgAdd("barctl", hC)
	ThemedCtrls.Push(hC)
	Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
	Gui, Add, Text, x%QX% y%Y% w16 h20 Center +0x100 +0x200 HwndhQ, ?
	Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
	MgAdd("barctl", hQ)
	IconTips[hQ] := hint
	Y += RH
	}

; ------------------------------------------------------------------------------- quick rules
MgBlockOpen("manrules", 800, 158)
Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y810 w%TXW% h16 HwndhC, QUICK RULES — MANUAL
MgAdd("manrules", hC)
Gui, Font, s9 Norm cFFFFFF, Segoe UI
ManualTipsLines := ["• RIGHT values should be HIGHER than LEFT values."
	, "• UNSTABLE values should be HIGHER than STABLE values."
	, "• Keep every Division between 1.0 and 1.5."
	, "• Overshoots the fish? Lower the Multiplier."
	, "• Too slow to catch up? Raise the Multiplier."
	, "• Change ONE value at a time, by about 15%."]
RuleY := 832
for i, RuleTxt in ManualTipsLines
	{
	Gui, Add, Text, x%CX% y%RuleY% w%TXW% h16 cFFFFFF HwndhC, %RuleTxt%
	MgAdd("manrules", hC)
	SpecialBrushes[hC] := {brush: hBrushCard, text: 0xFFFFFF}
	RuleY += 16
	}
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI

MgBlockOpen("precrules", 800, 186)
Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y810 w%TXW% h16 HwndhC, QUICK RULES — PRECISION / LINES
MgAdd("precrules", hC)
Gui, Font, s9 Norm cFFFFFF, Segoe UI
PrecTipsLines := ["• Try the defaults FIRST. Precision needs far less"
	, "   tuning than Manual — usually none at all."
	, "• Wobbles or shakes on the fish? Raise Kd."
	, "• Slow to catch a fish that bolts? Raise Kp."
	, "• Sails past the fish? Raise Stopping Distance."
	, "• Crawls and never arrives? Lower Stopping Distance."
	, "• Kd matters most. Kp near 0.5 and Kd near 0.3 is a"
	, "   good place to start."
	, "• Change ONE value at a time, by about 0.1."]
RuleY := 832
for i, RuleTxt in PrecTipsLines
	{
	Gui, Add, Text, x%CX% y%RuleY% w%TXW% h16 cFFFFFF HwndhC, %RuleTxt%
	MgAdd("precrules", hC)
	SpecialBrushes[hC] := {brush: hBrushCard, text: 0xFFFFFF}
	RuleY += 16
	}
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI

; ------------------------------------------------------------------------ live detection check
MgBlockOpen("detcheck", 1000, 88)
Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y1009 w%TXW% h16 HwndhC, DETECTION CHECK
MgAdd("detcheck", hC)
Gui, Font, s9 Norm c%ColorText%, Segoe UI
Gui, Add, Text, x%CX% y1029 w170 h28 Center +0x100 +0x200 vDetTestBtn gDetTestToggle HwndhC, ▶  Test detection
MgAdd("detcheck", hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorAccentBGR}
RoundCtrl(hC, 170, 28, 7)
Gui, Font, s9 Norm cFFFFFF, Segoe UI
Gui, Add, Text, x386 y1029 w342 h28 +0x200 vDetTestOut HwndhC, Stop the macro first`, then press Test.
MgAdd("detcheck", hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: 0xFFFFFF}
Gui, Font, s8 Norm c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y1060 w%TXW% h16 HwndhC, Press Test, then cast your rod and play a minigame to see what it picks up.
MgAdd("detcheck", hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorMutedBGR}
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI

return
;====================================================================================================;
;====================================================================================================;

BuildUtilitiesSection:

Gui, Font, s13 Bold c%ColorText%, Segoe UI
Gui, Add, Text, x%CARDX% y120 w%CARDW% h30 HwndhUH, Fishing Utilities
UtilCtrls.Push(hUH)
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CARDX% y152 w%CARDW% h18 HwndhUS, Extras that run alongside fishing. Turn one on and open it to set it up.
UtilCtrls.Push(hUS)
SpecialBrushes[hUS] := {brush: hBrushBG, text: ColorMutedBGR}

UtilRowDefs := [ ["Auto Totem","UtilTotemOn","UtilTotemToggle","UtilOpenTotem"]
	, ["Auto Aquarium","UtilAquariumOn","UtilAquariumToggle","UtilOpenAquarium"]
	, ["Auto Keeperbound Recharge","UtilKeeperOn","UtilKeeperToggle","UtilOpenKeeper"]
	, ["Discord Webhook","UtilWebhookOn","UtilWebhookToggle","UtilOpenWebhook"] ]

UtilRowY := 180
for i, d in UtilRowDefs
	{
	lbl := d[1]
	cvar := d[2]
	ctog := d[3]
	copen := d[4]
	hC := AddPanel(CARDX, UtilRowY, CARDW, 54)
	UtilCtrls.Push(hC)
	Gui, Font, s10 Bold c%ColorText%, Segoe UI
	UtilLblY := UtilRowY + 17
	Gui, Add, Text, x%CX% y%UtilLblY% w240 h20 HwndhC, %lbl%
	UtilCtrls.Push(hC)
	SpecialBrushes[hC] := {brush: hBrushCard, text: ColorTextBGR}
	Gui, Font, s9 Norm c%ColorText%, Segoe UI
	if (cvar = "UtilTotemOn")
		uchk := TotemAuto ? "Checked" : ""
	else if (cvar = "UtilAquariumOn")
		uchk := AquariumAuto ? "Checked" : ""
	else if (cvar = "UtilKeeperOn")
		uchk := KeeperAuto ? "Checked" : ""
	else
		uchk := WebhookOn ? "Checked" : ""
	Gui, Add, CheckBox, x572 y%UtilLblY% w58 h20 c%ColorText% v%cvar% %uchk% g%ctog% HwndhC, On
	UtilCtrls.Push(hC)
	SpecialBrushes[hC] := {brush: hBrushCard, text: ColorTextBGR}
	UtilBtnY := UtilRowY + 13
	Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
	Gui, Add, Text, x642 y%UtilBtnY% w86 h28 Center +0x100 +0x200 g%copen% HwndhC, Open
	UtilCtrls.Push(hC)
	SpecialBrushes[hC] := {brush: hBrushCard, text: ColorAccentBGR}
	RoundCtrl(hC, 86, 28, 7)
	Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
	UtilRowY += 64
	}

; Auto Appraise: its own START button, apart from fishing
hC := AddPanel(CARDX, UtilRowY, CARDW, 112)
UtilCtrls.Push(hC)
Gui, Font, s10 Bold c%ColorText%, Segoe UI
ApY := UtilRowY + 12
Gui, Add, Text, x%CX% y%ApY% w300 h20 HwndhC, Auto Appraise (test)
UtilCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorTextBGR}
IniRead, ApWantIni, %SettingsFile%, Appraise, Want, %A_Space%
IniRead, ApMaxIni, %SettingsFile%, Appraise, MaxTries, 50
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
ApY += 30
Gui, Add, Text, x%CX% y%ApY% w64 h20 HwndhC, Stop on:
UtilCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorMutedBGR}
ApEX := CX + 66
Gui, Add, ComboBox, x%ApEX% y%ApY% w250 r14 HwndhApWantE, % ApMutList()
GuiControl, 1:Text, %hApWantE%, %ApWantIni%
UtilCtrls.Push(hApWantE)
ThemedCtrls.Push(hApWantE)
ApEX += 262
Gui, Add, Text, x%ApEX% y%ApY% w62 h20 HwndhC, Max tries:
UtilCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorMutedBGR}
ApEX += 64
Gui, Add, Edit, x%ApEX% y%ApY% w46 h20 +Number HwndhApMaxE, %ApMaxIni%
UtilCtrls.Push(hApMaxE)
ThemedCtrls.Push(hApMaxE)
ApBY := UtilRowY + 36
Gui, Font, s10 Bold c%ColorAccent%, Segoe UI
Gui, Add, Text, x618 y%ApBY% w110 h32 Center +0x100 +0x200 gApBtn HwndhApBtn, ▶  START
UtilCtrls.Push(hApBtn)
SpecialBrushes[hApBtn] := {brush: hBrushCard, text: ColorAccentBGR}
RoundCtrl(hApBtn, 110, 32, 8)
Gui, Font, s8 Norm c%ColorMuted%, Segoe UI
ApY += 30
Gui, Add, Text, x%CX% y%ApY% w560 h32 HwndhC, Mutations with a comma between them (Crimson, Translucent). Hold the fish at the Appraiser, then START.`n%StartStopKey% or STOP stops it. Fishing must be off.
UtilCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorMutedBGR}
UtilRowY += 122

UtilNoteY := UtilRowY + 4
Gui, Font, s8 c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CARDX% y%UtilNoteY% w%CARDW% h48 HwndhC, More add-ons will appear here as they are added.`nAuto Totem only works in a private server.`nTotem and Aquarium both turn camera mode off - it hides the UI they read.
UtilCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushBG, text: ColorMutedBGR}
Gui, Font, s9 c%ColorMuted%, Segoe UI

return

UtilTotemToggle:
GuiControlGet, UtilTotemOn, 1:, UtilTotemOn
TotemAuto := UtilTotemOn
GuiControl, 1:, TotemAuto, %UtilTotemOn%
gosub, RefreshCameraLock
gosub, ShowSection
gosub, QueueAutoSave
return

UtilWebhookToggle:
GuiControlGet, UtilWebhookOn, 1:, UtilWebhookOn
WebhookOn := UtilWebhookOn
GuiControl, 1:, WebhookOn, %UtilWebhookOn%
gosub, ShowSection
gosub, QueueAutoSave
return

UtilOpenTotem:
TargetSection := "Totem"
gosub, ShowSection
return

UtilAquariumToggle:
GuiControlGet, UtilAquariumOn, 1:, UtilAquariumOn
AquariumAuto := UtilAquariumOn
GuiControl, 1:, AquariumAuto, %UtilAquariumOn%
gosub, RefreshCameraLock
gosub, ShowSection
gosub, QueueAutoSave
return

UtilOpenAquarium:
TargetSection := "Aquarium"
gosub, ShowSection
return

UtilKeeperToggle:
GuiControlGet, UtilKeeperOn, 1:, UtilKeeperOn
KeeperAuto := UtilKeeperOn
GuiControl, 1:, KeeperAuto, %UtilKeeperOn%
gosub, RefreshCameraLock
gosub, ShowSection
gosub, QueueAutoSave
return

UtilOpenKeeper:
TargetSection := "Keeper"
gosub, ShowSection
return

UtilOpenWebhook:
TargetSection := "Webhook"
gosub, ShowSection
return

UtilBack:
TargetSection := "Utilities"
gosub, ShowSection
return

;====================================================================================================;

BuildKeeperSection:

Gui, Font, s9 Norm c%ColorAccent%, Segoe UI
Gui, Add, Text, x%CARDX% y120 w220 h18 +0x100 gUtilBack HwndhC, <  Fishing Add-ons
KeeperCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushBG, text: ColorAccentBGR}

hC := AddPanel(CARDX, 140, CARDW, 50)
KeeperCtrls.Push(hC)
Gui, Font, s11 Bold c%ColorText%, Segoe UI
Gui, Add, Text, x%CX% y155 w300 h20 HwndhC, Auto Keeperbound Recharge
KeeperCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorTextBGR}
Gui, Font, s9 Norm c%ColorText%, Segoe UI
KBchk := KeeperAuto ? "Checked" : ""
Gui, Add, CheckBox, x572 y155 w58 h20 c%ColorText% vKeeperAuto %KBchk% gKeeperAutoChanged HwndhC, On
KeeperCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorTextBGR}
Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
Gui, Add, Text, x642 y151 w86 h28 Center +0x100 +0x200 gUtilBack HwndhC, Hide
KeeperCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorAccentBGR}
RoundCtrl(hC, 86, 28, 7)

; ---- the gamepass requirement, stated up front ----
hC := AddPanel(CARDX, 196, CARDW, 58)
KeeperCtrls.Push(hC)
Gui, Font, s9 Bold cFFC24B, Segoe UI
Gui, Add, Text, x%CX% y206 w620 h18 HwndhC, Requires the ENCHANT ANYWHERE gamepass - without it this does nothing.
KeeperCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: 0x4BC2FF}
Gui, Add, Text, x%CX% y226 w620 h18 HwndhC, You MUST manually recharge ONCE before starting the macro.
KeeperCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: 0x4BC2FF}
Gui, Font, s9 Norm c%ColorText%, Segoe UI

hC := AddPanel(CARDX, 260, CARDW, 278)
KeeperCtrls.Push(hC)
KeeperBodyCtrls.Push(hC)

KbFieldDefs := [ ["Every (catches)","KeeperEveryCatches","num"
	, "How many catches between recharges.`n`nA Keeperbound rod loses about 0.2% power per`ncatch, so 50 catches is roughly 10% lost."]
	, ["Recharges per trip","KeeperRecharges","num"
	, "How many times to enchant in one visit.`n`nEach one refills about 5% power, so two`nrecharges covers the drain from 50 catches."]
	, ["Relic hotbar key","KeeperRelicKey","str"
	, "The hotbar number your Enchant Relic sits on.`n`nPut the relic in a hotbar slot and type that`nnumber here."]
	, ["Inventory key","KeeperInvKey","str"
	, "The key that opens the inventory.`n`nG in Fisch - the game prints Press (G) To Open`nabove the hotbar."]
	, ["Between relics (ms)","KeeperBetweenDelay","num"
	, "Pause between one enchant and the next.`n`nToo quick and the game only registers the`nfirst one, so keep this around 2000."]
	, ["Step delay (ms)","KeeperStepDelay","num"
	, "Pause after each click, so the game keeps up."]
	, ["Menu delay (ms)","KeeperOpenDelay","num"
	, "Pause after opening or closing the inventory."] ]

KbY := 266
for i, d in KbFieldDefs
	{
	lbl := d[1]
	var := d[2]
	hint := d[4]
	Gui, Add, Text, x%CX% y%KbY% w%LW% h20 HwndhKC, %lbl%:
	KeeperCtrls.Push(hKC)
	KeeperBodyCtrls.Push(hKC)
	SpecialBrushes[hKC] := {brush: hBrushCard, text: ColorTextBGR}
	if (d[3] = "num")
		Gui, Add, Edit, x%IX% y%KbY% w%IW% h20 v%var% gQueueAutoSave HwndhKC +Number, % %var%
	else
		Gui, Add, Edit, x%IX% y%KbY% w%IW% h20 v%var% gQueueAutoSave HwndhKC, % %var%
	KeeperCtrls.Push(hKC)
	KeeperBodyCtrls.Push(hKC)
	ThemedCtrls.Push(hKC)
	Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
	Gui, Add, Text, x%QX% y%KbY% w16 h20 Center +0x100 +0x200 HwndhKQ, ?
	Gui, Font, s9 Norm c%ColorText%, Segoe UI
	KeeperCtrls.Push(hKQ)
	KeeperBodyCtrls.Push(hKQ)
	SpecialBrushes[hKQ] := {brush: hBrushCard, text: ColorAccentBGR}
	IconTips[hKQ] := hint
	KbY += 22
	}

Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
KbSecY := KbY + 2
Gui, Add, Text, x%CX% y%KbSecY% w400 h16 HwndhKC, BUTTON POSITIONS
KeeperCtrls.Push(hKC)
KeeperBodyCtrls.Push(hKC)
SpecialBrushes[hKC] := {brush: hBrushCard, text: ColorMutedBGR}
Gui, Font, s9 Norm c%ColorText%, Segoe UI
KbY := KbSecY + 18

KbPosDefs := [ ["Enchant Rod", "KbEnchantSpot", "KeeperPickEnchant", "KeeperClearEnchant"]
	, ["Confirm", "KbConfirmSpot", "KeeperPickConfirm", "KeeperClearConfirm"] ]
for i, d in KbPosDefs
	{
	plbl := d[1]
	pvar := d[2]
	pset := d[3]
	pclr := d[4]
	Gui, Add, Text, x%CX% y%KbY% w120 h20 HwndhKC, %plbl%:
	KeeperCtrls.Push(hKC)
	KeeperBodyCtrls.Push(hKC)
	SpecialBrushes[hKC] := {brush: hBrushCard, text: ColorTextBGR}
	Gui, Font, s8 c%ColorMuted%, Segoe UI
	Gui, Add, Text, x330 y%KbY% w224 h20 +0x200 v%pvar% HwndhKC, -
	KeeperCtrls.Push(hKC)
	KeeperBodyCtrls.Push(hKC)
	SpecialBrushes[hKC] := {brush: hBrushCard, text: ColorMutedBGR}
	Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
	KbBtnY := KbY - 2
	Gui, Add, Text, x562 y%KbBtnY% w96 h24 Center +0x100 +0x200 g%pset% HwndhKC, Set
	KeeperCtrls.Push(hKC)
	KeeperBodyCtrls.Push(hKC)
	SpecialBrushes[hKC] := {brush: hBrushCard, text: ColorAccentBGR}
	RoundCtrl(hKC, 96, 24, 6)
	Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
	Gui, Add, Text, x666 y%KbBtnY% w62 h24 Center +0x100 +0x200 g%pclr% HwndhKC, Clear
	KeeperCtrls.Push(hKC)
	KeeperBodyCtrls.Push(hKC)
	SpecialBrushes[hKC] := {brush: hBrushCard, text: ColorMutedBGR}
	RoundCtrl(hKC, 62, 24, 6)
	Gui, Font, s9 Norm c%ColorText%, Segoe UI
	KbY += 26
	}

Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
KbStatY := KbY + 2
Gui, Add, Text, x%CX% y%KbStatY% w520 h20 vKbStatLine HwndhKC, Idle.
KeeperCtrls.Push(hKC)
KeeperBodyCtrls.Push(hKC)
SpecialBrushes[hKC] := {brush: hBrushCard, text: ColorMutedBGR}

return

KeeperAutoChanged:
GuiControlGet, KeeperAuto, 1:, KeeperAuto
GuiControl, 1:, UtilKeeperOn, % (KeeperAuto ? 1 : 0)
gosub, RefreshCameraLock
gosub, ShowSection
gosub, QueueAutoSave
return

KeeperRefreshSpots:
if (Round(KeeperEnchantX) > 0 and Round(KeeperEnchantY) > 0)
	KbTxt := "set to " . Round(KeeperEnchantX) . ", " . Round(KeeperEnchantY)
else
	KbTxt := "not set - found by looking"
GuiControl, 1:, KbEnchantSpot, %KbTxt%
if (Round(KeeperConfirmX) > 0 and Round(KeeperConfirmY) > 0)
	KbTxt := "set to " . Round(KeeperConfirmX) . ", " . Round(KeeperConfirmY)
else
	KbTxt := "not set - found by looking"
GuiControl, 1:, KbConfirmSpot, %KbTxt%
return

KeeperClearEnchant:
KeeperEnchantX := 0
KeeperEnchantY := 0
gosub, KeeperRefreshSpots
gosub, QueueAutoSave
return

KeeperClearConfirm:
KeeperConfirmX := 0
KeeperConfirmY := 0
gosub, KeeperRefreshSpots
gosub, QueueAutoSave
return

KeeperPickEnchant:
KbPickWhat := "enchant"
KbPickMsg := "Press U over the ""Enchant Rod"" button        (open your inventory first)`nEsc to cancel"
gosub, KeeperPickPos
return

KeeperPickConfirm:
KbPickWhat := "confirm"
KbPickMsg := "Press U over the ""Confirm"" button        (press Enchant Rod first)`nEsc to cancel"
gosub, KeeperPickPos
return

KeeperPickPos:
Gui, Hide
Sleep 250
CoordMode, Mouse, Screen
CoordMode, ToolTip, Screen
KbPickCancel := false
KbPx := 0
KbPy := 0
Loop
	{
	if GetKeyState("Escape", "P")
		{
		KbPickCancel := true
		break
		}
	if GetKeyState("u", "P")
		{
		MouseGetPos, KbPx, KbPy
		while GetKeyState("u", "P")
			Sleep 20
		break
		}
	MouseGetPos, KbMx, KbMy
	ToolTip, %KbPickMsg%, % KbMx + 26, % KbMy + 30, 20
	Sleep 25
	}
Tip(20, "")
CoordMode, Mouse, Client
CoordMode, ToolTip, Relative
if (!KbPickCancel)
	{
	if (!RobloxHwnd or !WinExist("ahk_id " . RobloxHwnd))
		{
		WinGet, RobloxHwnd, ID, ahk_exe RobloxPlayerBeta.exe
		if (!RobloxHwnd)
			WinGet, RobloxHwnd, ID, Roblox
		}
	if (!RobloxHwnd)
		{
		msgbox, 4144, BlueFisch, Could not find the Roblox window, so that position cannot be saved.`n`nStart Roblox first, then set the positions again.
		Gui, Show
		TargetSection := "Keeper"
		gosub, ShowSection
		gosub, KeeperRefreshSpots
		return
		}
	VarSetCapacity(KbPt, 8, 0)
	NumPut(KbPx, KbPt, 0, "Int")
	NumPut(KbPy, KbPt, 4, "Int")
	DllCall("ScreenToClient", "Ptr", RobloxHwnd, "Ptr", &KbPt)
	KbCliX := NumGet(KbPt, 0, "Int")
	KbCliY := NumGet(KbPt, 4, "Int")
	VarSetCapacity(KbRc, 16, 0)
	DllCall("GetClientRect", "Ptr", RobloxHwnd, "Ptr", &KbRc)
	KbCw := NumGet(KbRc, 8, "Int")
	KbCh := NumGet(KbRc, 12, "Int")
	if (KbCliX < 0 or KbCliY < 0 or KbCliX >= KbCw or KbCliY >= KbCh)
		{
		msgbox, 4144, BlueFisch, That spot is outside the Roblox window, so it was not saved.`n`nThe game window is %KbCw% x %KbCh%, and you picked %KbCliX%`, %KbCliY% inside it.`n`nPut Roblox on the screen you macro on, open your inventory there, and pick the button on that same screen.
		Gui, Show
		TargetSection := "Keeper"
		gosub, ShowSection
		gosub, KeeperRefreshSpots
		return
		}
	if (KbPickWhat = "enchant")
		{
		KeeperEnchantX := KbCliX
		KeeperEnchantY := KbCliY
		}
	else
		{
		KeeperConfirmX := KbCliX
		KeeperConfirmY := KbCliY
		}
	gosub, QueueAutoSave
	}
Gui, Show
TargetSection := "Keeper"
gosub, ShowSection
gosub, KeeperRefreshSpots
return

KeeperStatusTick:
if (KbBusy)
	KbLine := "Running now - " . KbStatus . "..."
else if (!KeeperAuto)
	KbLine := "Off."
else if (KeeperRelicKey = "")
	KbLine := "Set a relic hotbar key to enable."
else if (!MacroRunning)
	KbLine := "Waiting for the macro to start."
else
	{
	KbLeft := Round(KeeperEveryCatches) - KbCatches
	if (KbLeft < 0)
		KbLeft := 0
	KbLine := KbLeft . " more catches until the next recharge."
	}
if (KbLastResult != "")
	KbLine .= "   Last: " . KbLastResult . "."
GuiControl, 1:, KbStatLine, %KbLine%
return

;====================================================================================================;

BuildAquariumSection:

Gui, Font, s9 Norm c%ColorAccent%, Segoe UI
Gui, Add, Text, x%CARDX% y120 w220 h18 +0x100 gUtilBack HwndhC, ‹  Fishing Add-ons
AquariumCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushBG, text: ColorAccentBGR}

hC := AddPanel(CARDX, 140, CARDW, 54)
AquariumCtrls.Push(hC)
Gui, Font, s11 Bold c%ColorText%, Segoe UI
Gui, Add, Text, x%CX% y157 w220 h20 HwndhC, Auto Aquarium
AquariumCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorTextBGR}
Gui, Font, s9 Norm c%ColorText%, Segoe UI
AQchk := AquariumAuto ? "Checked" : ""
Gui, Add, CheckBox, x572 y157 w58 h20 c%ColorText% vAquariumAuto %AQchk% gAquariumAutoChanged HwndhC, On
AquariumCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorTextBGR}
Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
Gui, Add, Text, x642 y153 w86 h28 Center +0x100 +0x200 gUtilBack HwndhC, Hide
AquariumCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorAccentBGR}
RoundCtrl(hC, 86, 28, 7)

hC := AddPanel(CARDX, 204, CARDW, 222)
AquariumCtrls.Push(hC)
AquariumBodyCtrls.Push(hC)

AqFieldDefs := [ ["Run every (minutes)","AquariumEveryMin"
	, "How long to fish between aquarium trips.`n`nFish food lasts one hour, so 60 keeps it`nalways active."]
	, ["Cards per trip","AquariumFoodCount"
	, "A safety cap on how many cards it will press`nin one trip.`n`nThe row holds your owned foods first and then`nthe shop, so there are more cards than there`nare foods - the sweep stops on its own at the`nend of the row.`n`nAnything under 10 is treated as 10, or it`nwould cut the trip short."]
	, ["Buy limit per trip","AquariumMaxBuys"
	, "The most Buy buttons it will press in one trip.`n`nEvery card gets pressed once, so leave this`nabove the number of foods on sale - it is only`nhere to stop a runaway from spending.`n`nA sold-out card looks exactly like a Buy one`nand costs nothing to press."]
	, ["Step delay (ms)","AquariumStepDelay"
	, "Pause after each click, to let the button`nchange from Buy to Use."]
	, ["Menu delay (ms)","AquariumOpenDelay"
	, "Pause after opening or closing the Aquariums`nmenu. Raise it if the panel is slow to appear."]
	, ["Scroll sweep (notches)","AquariumScrollSteps"
	, "Wheel notches per nudge when winding the row`nback to the start.`n`nIt keeps nudging until the row stops moving,`nso this is just the step size."] ]

AqY := 220
Gui, Font, s9 Norm c%ColorText%, Segoe UI
for i, d in AqFieldDefs
	{
	lbl := d[1]
	var := d[2]
	hint := d[3]
	Gui, Add, Text, x%CX% y%AqY% w%LW% h20 HwndhAC, %lbl%:
	AquariumCtrls.Push(hAC)
	AquariumBodyCtrls.Push(hAC)
	SpecialBrushes[hAC] := {brush: hBrushCard, text: ColorTextBGR}
	Gui, Add, Edit, x%IX% y%AqY% w%IW% h20 v%var% gQueueAutoSave HwndhAC +Number, % %var%
	AquariumCtrls.Push(hAC)
	AquariumBodyCtrls.Push(hAC)
	ThemedCtrls.Push(hAC)
	Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
	Gui, Add, Text, x%QX% y%AqY% w16 h20 Center +0x100 +0x200 HwndhAQ, ?
	Gui, Font, s9 Norm c%ColorText%, Segoe UI
	AquariumCtrls.Push(hAQ)
	AquariumBodyCtrls.Push(hAQ)
	SpecialBrushes[hAQ] := {brush: hBrushCard, text: ColorAccentBGR}
	IconTips[hAQ] := hint
	AqY += 26
	}

Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
AqStatY := AqY + 8
Gui, Add, Text, x%CX% y%AqStatY% w520 h20 vAqStatLine HwndhAC, Idle.
AquariumCtrls.Push(hAC)
AquariumBodyCtrls.Push(hAC)
SpecialBrushes[hAC] := {brush: hBrushCard, text: ColorMutedBGR}

AqNoteY := 436
Gui, Font, s8 c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CARDX% y%AqNoteY% w%CARDW% h62 HwndhAC, Presses Aquariums at the top of the screen`, buys each fish food and uses it`, then closes the menu and carries on fishing.`nIt only runs between casts`, never during a minigame.`nCamera mode is forced off while this is on - it hides the Aquariums button.
AquariumCtrls.Push(hAC)
SpecialBrushes[hAC] := {brush: hBrushBG, text: ColorMutedBGR}
Gui, Font, s9 c%ColorMuted%, Segoe UI

return

AquariumAutoChanged:
GuiControlGet, AquariumAuto, 1:, AquariumAuto
GuiControl, 1:, UtilAquariumOn, % (AquariumAuto ? 1 : 0)
gosub, RefreshCameraLock
gosub, ShowSection
gosub, QueueAutoSave
return

AquariumStatusTick:
if (AqBusy)
	AqLine := "Running now - " . AqStatus . "..."
else if (!AquariumAuto)
	AqLine := "Off."
else if (!MacroRunning)
	AqLine := "Waiting for the macro to start."
else if (AqNextTick = 0)
	AqLine := "Next trip: on the next cast."
else
	{
	AqLeft := (AqNextTick - A_TickCount) // 1000
	if (AqLeft < 0)
		AqLeft := 0
	AqLine := "Next trip in " . (AqLeft // 60) . "m " . Mod(AqLeft, 60) . "s."
	}
if (AqLastResult != "")
	AqLine .= "   Last trip: " . AqLastResult . "."
GuiControl, 1:, AqStatLine, %AqLine%
return

;====================================================================================================;

BuildTotemSection:

Gui, Font, s9 Norm c%ColorAccent%, Segoe UI
Gui, Add, Text, x%CARDX% y120 w220 h18 +0x100 gUtilBack HwndhC, ‹  Fishing Add-ons
TotemCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushBG, text: ColorAccentBGR}

hC := AddPanel(CARDX, 140, CARDW, 54)
TotemCtrls.Push(hC)
Gui, Font, s11 Bold c%ColorText%, Segoe UI
Gui, Add, Text, x%CX% y157 w220 h20 HwndhC, Auto Totem
TotemCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorTextBGR}
Gui, Font, s9 Norm c%ColorText%, Segoe UI
TAchk := TotemAuto ? "Checked" : ""
Gui, Add, CheckBox, x572 y157 w58 h20 c%ColorText% vTotemAuto %TAchk% gTotemAutoChanged HwndhC, On
TotemCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorTextBGR}
Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
Gui, Add, Text, x642 y153 w86 h28 Center +0x100 +0x200 gUtilBack HwndhC, Hide
TotemCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorAccentBGR}
RoundCtrl(hC, 86, 28, 7)

; ---- body ----
hC := AddPanel(CARDX, 204, CARDW, 148)
TotemCtrls.Push(hC)
TotemBodyCtrls.Push(hC)

Gui, Font, s9 c%ColorText%, Segoe UI
TGchk := TotemGlobal ? "Checked" : ""
Gui, Add, CheckBox, x%CX% y216 w400 h20 c%ColorText% vTotemGlobal %TGchk% gTotemGlobalChanged HwndhTC, Share Totem settings across all profiles
TotemCtrls.Push(hTC)
TotemBodyCtrls.Push(hTC)
SpecialBrushes[hTC] := {brush: hBrushCard, text: ColorTextBGR}
Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
Gui, Add, Text, x%QX% y216 w16 h20 Center +0x100 +0x200 HwndhTC, ?
TotemCtrls.Push(hTC)
TotemBodyCtrls.Push(hTC)
IconTips[hTC] := "ON  - one set of Totem settings shared by every`n      profile, stored in Settings.ini.`nOFF - each profile keeps its own."
Gui, Font, s9 Norm c%ColorText%, Segoe UI

TotemOptList := "None|Day|Night|Clearcast|Aurora|Starfall|Eclipse|Tempest|Windset|Smokescreen|Shiny|Sparkling|Mutation"

Gui, Add, Text, x%CX% y244 w160 h20 HwndhTC, Totem to macro:
TotemCtrls.Push(hTC)
TotemBodyCtrls.Push(hTC)
Gui, Add, DropDownList, x%IX% y242 w%IW% h240 vTotemSel1 gTotemSelChanged HwndhTC, %TotemOptList%
TotemCtrls.Push(hTC)
TotemBodyCtrls.Push(hTC)
ThemedCtrls.Push(hTC)
GuiControl, 1:ChooseString, TotemSel1, %TotemSel1%

Gui, Add, Text, x%CX% y272 w160 h20 HwndhTC, Second totem:
TotemCtrls.Push(hTC)
TotemBodyCtrls.Push(hTC)
Gui, Add, DropDownList, x%IX% y270 w%IW% h240 vTotemSel2 gTotemSelChanged HwndhTC, %TotemOptList%
TotemCtrls.Push(hTC)
TotemBodyCtrls.Push(hTC)
ThemedCtrls.Push(hTC)
GuiControl, 1:ChooseString, TotemSel2, %TotemSel2%

Gui, Add, Text, x%CX% y302 w130 h20 HwndhTC, Check every (s):
TotemCtrls.Push(hTC)
TotemBodyCtrls.Push(hTC)
Gui, Add, Edit, x338 y300 w60 h20 vTotemPollSec gQueueAutoSave HwndhTC +Number, % TotemPollSec
TotemCtrls.Push(hTC)
TotemBodyCtrls.Push(hTC)
ThemedCtrls.Push(hTC)
Gui, Add, Text, x420 y302 w110 h20 HwndhTC, Pop delay (ms):
TotemCtrls.Push(hTC)
TotemBodyCtrls.Push(hTC)
Gui, Add, Edit, x536 y300 w60 h20 vTotemActDelay gQueueAutoSave HwndhTC +Number, % TotemActDelay
TotemCtrls.Push(hTC)
TotemBodyCtrls.Push(hTC)
ThemedCtrls.Push(hTC)

; ---- hotbar keys ----
hC := AddPanel(CARDX, 362, CARDW, 162)
TotemCtrls.Push(hC)
TotemBodyCtrls.Push(hC)

Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y372 w%TXW% h16 HwndhTotemKeyHdr, HOTBAR KEYS
TotemCtrls.Push(hTotemKeyHdr)
TotemBodyCtrls.Push(hTotemKeyHdr)
Gui, Font, s9 Norm c%ColorText%, Segoe UI
TotemKeyTop := 394

TotemRowNames := ["Sundial","Clearcast","Tempest","Windset","Smokescreen","Eclipse","Aurora","Starfall","Shiny","Sparkling","Mutation"]
TotemRowLabel := {Sundial: "Sundial (day/night)", Clearcast: "Clearcast (clears weather)"
	, Tempest: "Tempest (Rain)", Windset: "Windset (Windy)", Smokescreen: "Smokescreen (Foggy)"
	, Eclipse: "Eclipse", Aurora: "Aurora", Starfall: "Starfall"
	, Shiny: "Shiny", Sparkling: "Sparkling", Mutation: "Mutation"}
TotemLblH := {}
TotemEdtH := {}

for i, nm in TotemRowNames
	{
	kvar := "TotemKey" . nm
	lt := TotemRowLabel[nm]
	Gui, Add, Text, x%CX% y%TotemKeyTop% w260 h20 HwndhTL, %lt%
	TotemCtrls.Push(hTL)
	TotemBodyCtrls.Push(hTL)
	SpecialBrushes[hTL] := {brush: hBrushCard, text: ColorWhiteBGR}
	TotemLblH[nm] := hTL
	Gui, Add, Edit, x%IX% y%TotemKeyTop% w70 h20 v%kvar% gQueueAutoSave HwndhTE Limit6, % %kvar%
	TotemCtrls.Push(hTE)
	TotemBodyCtrls.Push(hTE)
	ThemedCtrls.Push(hTE)
	TotemEdtH[nm] := hTE
	}

; ---- status ----
hC := AddPanel(CARDX, 534, CARDW, 78)
TotemCtrls.Push(hC)
TotemBodyCtrls.Push(hC)
Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y544 w%TXW% h16 HwndhC, STATUS
TotemCtrls.Push(hC)
TotemBodyCtrls.Push(hC)
Gui, Font, s9 Norm cFFFFFF, Segoe UI
Gui, Add, Text, x%CX% y564 w%TXW% h18 vTotemStatusText HwndhC, ---
TotemCtrls.Push(hC)
TotemBodyCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: 0xFFFFFF}
Gui, Font, s8 c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y584 w%TXW% h28 HwndhTotemNote, Private servers only - totems cannot be used in public ones.`nCamera mode hides the weather icons, so it stays off while Auto Totem is on.
TotemCtrls.Push(hTotemNote)
TotemBodyCtrls.Push(hTotemNote)
SpecialBrushes[hTotemNote] := {brush: hBrushCard, text: ColorMutedBGR}
Gui, Font, s9 c%ColorMuted%, Segoe UI

return

;====================================================================================================;

TotemStatusTick:
if (TargetSection != "Totem")
	{
	SetTimer, TotemStatusTick, Off
	return
	}
if (!TotemAuto)
	TotemStat := "Auto Totem is off."
else if (TotemTime = "" and TotemWeather = "")
	TotemStat := "Waiting for the first check..."
else
	{
	TotemStat := "Time: " . (TotemTime = "" ? "?" : TotemTime)
	TotemStat .= "     Weather: " . (TotemWeather = "" ? "?" : TotemWeather)
	if (TotemEvents != "")
		TotemStat .= "     " . TotemEvents
	}
GuiControl, 1:, TotemStatusText, %TotemStat%
return

;====================================================================================================;

RefreshTotemKeys:
if (!TotemLblH)
	return
TotemNeed := {}
TotemNeedList := []
for i, sel in [TotemSel1, TotemSel2]
	{
	if (sel = "" or sel = "None")
		continue
	if (sel = "Day" or sel = "Night")
		{
		TotemNeed["Sundial"] := 1
		continue
		}
	if (!TotemNeed.HasKey(sel))
		{
		TotemNeed[sel] := 1
		TotemNeedList.Push(sel)
		}
	if (sel = "Aurora" or sel = "Starfall" or sel = "Eclipse")
		TotemNeed["Sundial"] := 1
	if (sel = "Tempest" or sel = "Windset" or sel = "Smokescreen")
		TotemNeed["Clearcast"] := 1
	}
TotemOrder := []
if (TotemNeed.HasKey("Sundial"))
	TotemOrder.Push("Sundial")
if (TotemNeed.HasKey("Clearcast"))
	TotemOrder.Push("Clearcast")
for i, nm in TotemNeedList
	{
	if (nm = "Sundial" or nm = "Clearcast")
		continue
	TotemOrder.Push(nm)
	}
RowY := TotemKeyTop
for i, nm in TotemRowNames
	{
	GuiControl, 1:Hide, % TotemLblH[nm]
	GuiControl, 1:Hide, % TotemEdtH[nm]
	}
for i, nm in TotemOrder
	{
	hL := TotemLblH[nm]
	hE := TotemEdtH[nm]
	SetBase(hL, CX, RowY)
	SetBase(hE, IX, RowY)
	if (TargetSection = "Totem" and TotemAuto)
		{
		GuiControl, 1:Show, %hL%
		GuiControl, 1:Show, %hE%
		}
	RowY += 24
	}
return

;====================================================================================================;

TotemSelChanged:
GuiControlGet, TotemSel1, 1:, TotemSel1
GuiControlGet, TotemSel2, 1:, TotemSel2
gosub, ShowSection
gosub, QueueAutoSave
return

;====================================================================================================;

TotemGlobalChanged:
GuiControlGet, TotemGlobal, 1:, TotemGlobal
TGval := TotemGlobal ? 1 : 0
IniWrite, %TGval%, %SettingsFile%, Totem, Global
gosub, QueueAutoSave
return

;====================================================================================================;

TotemAutoChanged:
GuiControlGet, TotemAuto, 1:, TotemAuto
GuiControl, 1:, UtilTotemOn, % (TotemAuto ? 1 : 0)
gosub, RefreshCameraLock
gosub, ShowSection
gosub, QueueAutoSave
return

;====================================================================================================;

RefreshCameraLock:
if (TotemAuto or AquariumAuto or KeeperAuto)
	{
	GuiControl, 1:Disable, AutoEnableCameraMode
	GuiControl, 1:Disable, AutoCameraDelay
	}
else
	{
	GuiControl, 1:Enable, AutoEnableCameraMode
	GuiControl, 1:Enable, AutoCameraDelay
	}
return

;====================================================================================================;

BuildWebhookSection:

Gui, Font, s9 Norm c%ColorAccent%, Segoe UI
Gui, Add, Text, x%CARDX% y120 w220 h18 +0x100 gUtilBack HwndhWC, ‹  Fishing Add-ons
WebhookCtrls.Push(hWC)
SpecialBrushes[hWC] := {brush: hBrushBG, text: ColorAccentBGR}

hC := AddPanel(CARDX, 140, CARDW, 54)
WebhookCtrls.Push(hC)
Gui, Font, s11 Bold c%ColorText%, Segoe UI
Gui, Add, Text, x%CX% y157 w240 h20 HwndhWC, Discord Webhook
WebhookCtrls.Push(hWC)
SpecialBrushes[hWC] := {brush: hBrushCard, text: ColorTextBGR}
Gui, Font, s9 Norm c%ColorText%, Segoe UI
WEchk := WebhookOn ? "Checked" : ""
Gui, Add, CheckBox, x572 y157 w58 h20 c%ColorText% vWebhookOn gWebhookOnChanged %WEchk% HwndhWC, On
WebhookCtrls.Push(hWC)
SpecialBrushes[hWC] := {brush: hBrushCard, text: ColorTextBGR}
Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
Gui, Add, Text, x642 y153 w86 h28 Center +0x100 +0x200 gUtilBack HwndhWC, Hide
WebhookCtrls.Push(hWC)
SpecialBrushes[hWC] := {brush: hBrushCard, text: ColorAccentBGR}
RoundCtrl(hWC, 86, 28, 7)
Gui, Font, s9 Norm c%ColorText%, Segoe UI

hC := AddPanel(CARDX, 204, CARDW, 62)
WebhookCtrls.Push(hC)
WebhookBodyCtrls.Push(hC)
Gui, Add, Text, x%CX% y218 w160 h20 HwndhWC, Webhook URL:
WebhookCtrls.Push(hWC)
WebhookBodyCtrls.Push(hWC)
SpecialBrushes[hWC] := {brush: hBrushCard, text: ColorTextBGR}
Gui, Add, Edit, x%CX% y238 w%TXW% h20 vWebhookURL gQueueAutoSave HwndhWC, % WebhookURL
WebhookCtrls.Push(hWC)
WebhookBodyCtrls.Push(hWC)
ThemedCtrls.Push(hWC)

hC := AddPanel(CARDX, 276, CARDW, 226)
WebhookCtrls.Push(hC)
WebhookBodyCtrls.Push(hC)

Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y286 w%TXW% h16 HwndhWC, NOTIFICATIONS
WebhookCtrls.Push(hWC)
WebhookBodyCtrls.Push(hWC)
Gui, Font, s9 Norm c%ColorText%, Segoe UI

Gui, Add, Text, x%CX% y310 w240 h20 HwndhWC, Status report every (min):
WebhookCtrls.Push(hWC)
WebhookBodyCtrls.Push(hWC)
SpecialBrushes[hWC] := {brush: hBrushCard, text: ColorTextBGR}
Gui, Add, Edit, x%IX% y310 w70 h20 vWebhookSummaryMin gQueueAutoSave HwndhWC +Number, % WebhookSummaryMin
WebhookCtrls.Push(hWC)
WebhookBodyCtrls.Push(hWC)
ThemedCtrls.Push(hWC)

Gui, Add, Text, x%CX% y336 w240 h20 HwndhWC, Alert if no catch for (min):
WebhookCtrls.Push(hWC)
WebhookBodyCtrls.Push(hWC)
SpecialBrushes[hWC] := {brush: hBrushCard, text: ColorTextBGR}
Gui, Add, Edit, x%IX% y336 w70 h20 vWebhookStallMin gQueueAutoSave HwndhWC +Number, % WebhookStallMin
WebhookCtrls.Push(hWC)
WebhookBodyCtrls.Push(hWC)
ThemedCtrls.Push(hWC)

WAchk := WebhookOnAlert ? "Checked" : ""
Gui, Add, CheckBox, x%CX% y368 w%TXW% h20 c%ColorText% vWebhookOnAlert gQueueAutoSave %WAchk% HwndhWC, Send alerts (stopped, stalled, re-equip)
WebhookCtrls.Push(hWC)
WebhookBodyCtrls.Push(hWC)
SpecialBrushes[hWC] := {brush: hBrushCard, text: ColorTextBGR}

WCchk := WebhookOnCatch ? "Checked" : ""
Gui, Add, CheckBox, x%CX% y392 w%TXW% h20 c%ColorText% vWebhookOnCatch gQueueAutoSave %WCchk% HwndhWC, Send a message for every catch
WebhookCtrls.Push(hWC)
WebhookBodyCtrls.Push(hWC)
SpecialBrushes[hWC] := {brush: hBrushCard, text: ColorTextBGR}

WSchk := WebhookShot ? "Checked" : ""
Gui, Add, CheckBox, x%CX% y416 w%TXW% h20 c%ColorText% vWebhookShot gQueueAutoSave %WSchk% HwndhWC, Attach a screenshot to status reports
WebhookCtrls.Push(hWC)
WebhookBodyCtrls.Push(hWC)
SpecialBrushes[hWC] := {brush: hBrushCard, text: ColorTextBGR}

Gui, Font, s8 c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y440 w%TXW% h28 HwndhWC, Captures the whole screen. It shows your username, level`nand cash, and is deleted right after it is sent.
WebhookCtrls.Push(hWC)
WebhookBodyCtrls.Push(hWC)
SpecialBrushes[hWC] := {brush: hBrushCard, text: ColorMutedBGR}

Gui, Font, s9 Norm c%ColorText%, Segoe UI
Gui, Add, Button, x%CX% y470 w170 h26 gWebhookTest HwndhWebhookTestBtn, Send test message
WebhookCtrls.Push(hWebhookTestBtn)
WebhookBodyCtrls.Push(hWebhookTestBtn)
ThemedCtrls.Push(hWebhookTestBtn)
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
return

;====================================================================================================;

WebhookOnChanged:
GuiControlGet, WebhookOn, 1:, WebhookOn
GuiControl, 1:, UtilWebhookOn, % (WebhookOn ? 1 : 0)
gosub, ShowSection
gosub, QueueAutoSave
return

;====================================================================================================;

WebhookTest:
GuiControlGet, WebhookURL, 1:, WebhookURL
if (WebhookURL = "")
	{
	msgbox, 4144, BlueFisch, Enter a webhook URL first.
	return
	}
WhF := WhField("Status", "Test message", true)
WhF .= "," . WhField("Runtime", "0h 0m", true)
WhJ := WhBuildJson("BlueFisch connected", "If you can read this, the webhook is working.", 3066993, WhF, "BlueFisch")
if (WhPost(WhJ))
	msgbox, 4160, BlueFisch, Test message sent.
else
	msgbox, 4144, BlueFisch, Could not send. Check the URL is a full Discord webhook link and that you are online.
return

;====================================================================================================;

BuildFaqSection:

Gui, Font, s13 Bold c%ColorText%, Segoe UI
Gui, Add, Text, x%CARDX% y120 w%CARDW% h28 HwndhFaqHdr, Frequently Asked Questions
FaqCtrls.Push(hFaqHdr)

FaqTexts := []
FaqNames := ["General", "Cast", "Shake", "Minigame", "Special Rods", "Utilities"]
FaqT := ""
FaqT .= "Problems you can hit before the macro even starts fishing, in the order you usually hit them.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "1.  THE MACRO DOES NOTHING AT ALL`n`n"
FaqT .= "Right-click the DeepFish file and choose Run as administrator.`n`n"
FaqT .= "If Roblox, or anything else on your PC, is running with more permission than the macro, Windows quietly throws away every click and key press the macro sends. Nothing looks broken, the game just ignores it. Try this before you change any setting.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "2.  COULD NOT FIND THE ROBLOX GAME WINDOW`n`n"
FaqT .= "Open Roblox and join a game before you press Start.`n`n"
FaqT .= "If Roblox is already open, close it fully and open it again. The macro looks for the Roblox player window, so a Roblox page open in your browser does not count.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "3.  I PRESS START BUT IT DOES NOT FISH`n`n"
FaqT .= "The Start button does not start fishing by itself. It finds Roblox, brings it to the front, maximizes it and turns your Start/Stop key on. Press your Start/Stop key after that to begin.`n`n"
FaqT .= "If the DeepFish window disappears when you press Start, that is normal. Tick Always open after pressing Start in General if you would rather keep it on screen.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "4.  MY START, RELOAD OR EXIT KEY DOES NOTHING`n`n"
FaqT .= "Check the Start/Stop key, Reload key and Exit key in General match the keys you are pressing.`n`n"
FaqT .= "Programs like Discord, OBS, Nvidia or keyboard software can grab a key before the macro sees it. Pick a key nothing else uses, such as F6.`n`n"
FaqT .= "These keys work anywhere on your PC while the macro is armed, so avoid keys you type in chat.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "5.  THE COLOR PICKER OR DETECTION LANDS IN THE WRONG PLACE`n`n"
FaqT .= "Run Roblox in fullscreen. If that does not fix it, set Windows display scale to 100% (Settings > System > Display > Scale) and restart your PC.`n`n"
FaqT .= "Windows scaling above 100% makes the macro look at the wrong part of the screen, so colors get picked from the wrong spot and nothing is ever detected. If true fullscreen breaks detection on your PC, use windowed fullscreen instead.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "6.  IT BROKE AFTER I RESIZED OR MOVED ROBLOX`n`n"
FaqT .= "Stop the macro and start it again.`n`n"
FaqT .= "The macro measures the Roblox window when it starts. Switching fullscreen on or off, resizing the window or dragging it to another monitor while it is running leaves it looking at the old spot.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "7.  THE CAMERA SETUP STEPS MESS THINGS UP`n`n"
FaqT .= "Untick the Auto options you do not want in General > Automatic game setup, or raise the delay ms next to the step that fails.`n`n"
FaqT .= "Each step (lower graphics, zoom, camera mode, look down, blur) presses keys and moves the camera for you. On a slow PC the game may not keep up, and a bigger delay gives it time.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "8.  AUTO-ENABLE CAMERA MODE IS GREYED OUT`n`n"
FaqT .= "That is on purpose. It is locked off while Auto Totem, Auto Aquarium or Auto Keeperbound is turned on, because camera mode hides the game interface those features need to read.`n`n"
FaqT .= "With camera mode off, the rod is equipped with your Rod hotbar slot key, so make sure that key is set in General > Recovery.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "9.  THE MACRO FISHES WITHOUT A ROD IN MY HAND`n`n"
FaqT .= "Set Rod hotbar slot key in General > Recovery to the number your rod sits on.`n`n"
FaqT .= "When camera mode is off, that key is the only way the macro equips your rod.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "10.  MY SETTINGS KEEP RESETTING`n`n"
FaqT .= "Press Save, or tick Auto-save so every change is saved the moment you make it.`n`n"
FaqT .= "Settings are stored per profile, so also check the profile at the top of the window is the one you think you are on. Auto Aquarium and Auto Keeperbound settings are shared by every profile, and Auto Totem can be shared with Share Totem settings across all profiles.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "11.  A POPUP SAYS SOME SETTINGS WERE INVALID AND WERE RESET`n`n"
FaqT .= "A value in that profile file could not be read, so the macro put that one setting back to its default. The popup lists which ones. Set them again and press Save.`n`n"
FaqT .= "This usually happens after editing a profile file by hand.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "12.  A POPUP SAYS A FIELD CONTAINS AN INVALID NUMBER`n`n"
FaqT .= "One of the boxes has letters, spaces or symbols where only a number belongs. The popup lists which field. Fix it and save again. Nothing in that field was saved until you do.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "13.  I CANNOT NAME OR DELETE A PROFILE`n`n"
FaqT .= "Profile names cannot contain these characters: \ / : * ? < > | or double quotes.`n`n"
FaqT .= "The Default profile cannot be deleted, and neither can your only profile. Make another profile first.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "14.  THE DEEPFISH WINDOW COVERS THE GAME`n`n"
FaqT .= "Untick Window always on top in General.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "15.  MY GAME LAGS WHILE THE MACRO RUNS`n`n"
FaqT .= "Tick Auto-lower graphics in General, and close other heavy programs.`n`n"
FaqT .= "The macro reads the screen many times a second. A low frame rate in Roblox makes the minigame harder to follow, so lower graphics directly helps tracking.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "16.  I NEED HELP WITH SOMETHING NOT LISTED HERE`n`n"
FaqT .= "Ask in the Discord (link in About). Say which rod you are using, your screen resolution, and include a screenshot or short video of the problem.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqTexts.Push(FaqT)
FaqT := ""
FaqT .= "Problems with getting the rod into the water.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "1.  THE MACRO NEVER CASTS`n`n"
FaqT .= "Make sure your rod is in your hand. Set Rod hotbar slot key in General > Recovery so the macro can equip it itself.`n`n"
FaqT .= "Also check nothing is open on screen, such as your inventory, a shop or a dialog box. The cast click lands on that instead.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "2.  MY CASTS ARE TOO SHORT OR TOO FAR`n`n"
FaqT .= "Normal cast: change Hold rod cast duration (ms) in Cast. Higher casts further out, lower casts closer in.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "3.  IT STARTS SHAKING BEFORE THE BOBBER LANDS`n`n"
FaqT .= "Raise Wait for bobber delay (ms) in Cast. Laggy servers need a bigger delay.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "4.  PERFECT CAST NEVER LETS GO`n`n"
FaqT .= "Open the Color Manager (F9) and pick the green and white colors of the cast power bar again, or raise Green tolerance and White tolerance a little.`n`n"
FaqT .= "If the bar is never found it gives up after Fail timeout (s) and lets go anyway, so it will not hang forever.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "5.  PERFECT CAST LETS GO TOO EARLY OR TOO LATE`n`n"
FaqT .= "Change Release timing in Cast in steps of 0.5. Lower it if it lets go too late, raise it if it lets go too early.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "6.  PERFECT CAST LETS GO AT RANDOM MOMENTS`n`n"
FaqT .= "Lower Green tolerance and White tolerance. When they are too high, other white or green parts of the screen get mistaken for the cast bar.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "7.  MY ROD OR BOBBER GETS STUCK ON THE GROUND`n`n"
FaqT .= "Set Re-equip after N failed casts in General to 2, and fill in Rod hotbar slot key and Equipment bag key.`n`n"
FaqT .= "After that many failed casts the macro swaps to your equipment bag and back to the rod, which drops the stuck bobber. If you leave Equipment bag key blank it presses the rod key twice instead.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "8.  IT CASTS AGAIN BEFORE THE CATCH ANIMATION FINISHES`n`n"
FaqT .= "Raise Restart delay (ms) in General. Try 3000 and adjust from there.`n`n"
FaqT .= "This is the pause between finishing a catch and the next cast. Too short and the cast is wasted while the game is still showing the catch.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "9.  IT MAKES A STRAY CAST RIGHT AFTER A MINIGAME`n`n"
FaqT .= "First raise Restart delay (ms) in General.`n`n"
FaqT .= "If it still happens, the macro is probably mistaking something on screen for the minigame after it ends, then clicking. Stop the macro, press Test detection in Minigame with no minigame on screen, and lower Fish line tolerance or remove extra colors until nothing is detected.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqTexts.Push(FaqT)
FaqT := ""
FaqT .= "Problems between the cast and the minigame.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "1.  IT CASTS BUT NEVER SHAKES`n`n"
FaqT .= "Check Shake mode in Shake. Navigation uses the keyboard to press the shake button, and Disabled does not shake at all.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "2.  NAVIGATION MODE DOES NOTHING`n`n"
FaqT .= "Set In-game navigation key in Shake to the key Roblox uses to turn on UI navigation. It is backslash by default.`n`n"
FaqT .= "If you changed that key in your Roblox settings, the macro needs the same key.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "3.  SHAKING IS TOO SLOW AND THE FISH GETS AWAY`n`n"
FaqT .= "Lower Navigation spam delay (ms) in Shake.`n`n"
FaqT .= "Going too low can make the game miss inputs, so lower it a little at a time.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "4.  IT SHAKES FOREVER AND NEVER REACHES THE MINIGAME`n`n"
FaqT .= "Check the minigame is actually being detected (see the Minigame tab). The macro keeps shaking until it sees the minigame.`n`n"
FaqT .= "Navigation failsafe (s) in Shake sets how long it shakes before giving up and casting again.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqTexts.Push(FaqT)
FaqT := ""
FaqT .= "Problems once the reeling bar appears. Use Test detection in Minigame to see what the macro can see.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "1.  THE MINIGAME IS NEVER DETECTED`n`n"
FaqT .= "Stop the macro, press Test detection in Minigame, then cast and play a minigame yourself. It shows whether the bar and the fish line are being seen.`n`n"
FaqT .= "If they are not, open the Color Manager (F9) and pick the colors again while the minigame is on screen. Each color keeps a list, so if the bar looks different at night or while it fills, add that shade too.`n`n"
FaqT .= "Raise Fish line tolerance a little at a time if picking again does not help. Colors differ between rod skins, so a new rod often needs a fresh pick.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "2.  TEST DETECTION NEVER SHOWS THE ARROW`n`n"
FaqT .= "That is normal on many rods. The arrow is only a backup used when the bar itself cannot be seen, so the bar and fish line are what matter.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "3.  IT THINKS A MINIGAME IS ON SCREEN WHEN THERE IS NONE`n`n"
FaqT .= "Your tolerances are too high or a picked color matches scenery. Lower Fish line tolerance and Bar color tolerance, and remove any colors in the Color Manager that do not belong to the bar.`n`n"
FaqT .= "Check with Test detection while no minigame is on screen. Nothing should be detected.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "4.  THE BAR IS FOUND BUT DOES NOT FOLLOW THE FISH`n`n"
FaqT .= "Check Special rod in Minigame. It must match the rod you are holding, or set it to None for a normal rod.`n`n"
FaqT .= "Try Precision as the Detection mode. It needs the least tuning. Lines reads the edges of the bar instead of your colors, which helps if your colors keep failing.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "5.  THE BAR WOBBLES OR ROCKS AROUND THE FISH`n`n"
FaqT .= "Precision or Lines: raise Kd a little, then raise Stopping Distance if it still overshoots. Change one value at a time.`n`n"
FaqT .= "Near the fish the macro clicks rapidly on its own to hold the bar centered, so a small amount of fast clicking there is expected.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "6.  THE BAR SAILS PAST THE FISH`n`n"
FaqT .= "Raise Stopping Distance in Minigame. It starts braking sooner.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "7.  THE BAR CRAWLS AND NEVER REACHES THE FISH`n`n"
FaqT .= "Lower Stopping Distance, or raise Kp a little.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "8.  THE BAR FALLS BEHIND A FISH THAT MOVES FAST`n`n"
FaqT .= "Raise Kp a little. Raising Velocity Smoothing makes it react to direction changes sooner, but too high makes it jittery.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "9.  THE BAR GETS STUCK AGAINST ONE EDGE`n`n"
FaqT .= "Usually the steering is too weak to pull it back. Raise Stopping Distance first.`n`n"
FaqT .= "On Manual mode, change Side bar ratio and Side wait multiplier in Minigame.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "10.  THE BLUE BAR ON THE OVERLAY KEEPS CHANGING SIZE`n`n"
FaqT .= "When the bar gets pushed into the edge of the minigame, part of it is cut off, so it is measured smaller. Fix the steering first (see above) and the size usually settles.`n`n"
FaqT .= "A short size change right as a minigame starts or ends is normal.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "11.  MANUAL MODE WILL NOT TRACK PROPERLY`n`n"
FaqT .= "Manual needs tuning by hand, so try Precision first. If you stay on Manual, follow Quick rules in Minigame: Right values higher than Left, Unstable higher than Stable, every Division between 1.0 and 1.5, and change one value by about 15% at a time.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "12.  THE MINIGAME GIVES UP AND RECASTS`n`n"
FaqT .= "Minigame failsafe (s) in Minigame is the longest one minigame may last before the macro re-equips and casts again. Raise it if your fish take longer than 60 seconds.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "13.  SOME DETECTION MODES ARE MISSING`n`n"
FaqT .= "Special rods only list the modes that work with them. Set Special rod to None to see all three.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "14.  I MESSED UP MY MINIGAME SETTINGS`n`n"
FaqT .= "Press Restore defaults in Minigame. It resets the Minigame setup and every color in the Color Manager, so pick your colors again afterwards.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqTexts.Push(FaqT)
FaqT := ""
FaqT .= "Rods with their own mechanics. Pick the rod in Minigame > Special rod. Settings in yellow are specific to that rod.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "1.  I PICKED A SPECIAL ROD AND IT STILL DOES NOT WORK`n`n"
FaqT .= "Stop the macro and start it again after changing Special rod. Some rods watch a different part of the screen, and that is only measured when the macro starts.`n`n"
FaqT .= "Check you are holding the rod you picked. The wrong setting on the wrong rod steers badly.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "2.  CASTBOUND`n`n"
FaqT .= "Castbound ignores the Color Manager and finds the bar on its own, so there are no colors to pick.`n`n"
FaqT .= "Its bar shrinks and grows during the fight. That is the rod, not a detection problem. If the bar rocks or overshoots, raise Stopping Distance.`n`n"
FaqT .= "The game freezes the minigame for about a second now and then. The macro holds steady until it moves again.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "3.  REMEMBRANCE`n`n"
FaqT .= "Set Rod state to Living or Departed to match your rod. Switching it fills in the right bar colors for that state.`n`n"
FaqT .= "The goal is to keep the bar on the white fish line and away from the black one. On Living, covering both only pauses progress. On Departed, covering both loses progress, so the bar steers clear of the black line even if it briefly leaves the white one.`n`n"
FaqT .= "The pink marker on the overlay shows where the macro sees the black line. Restart the macro after picking this rod.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "4.  PINIONS ARIA`n`n"
FaqT .= "The bar stays on the fish and catches every note it can without leaving it. It only leaves the fish for a note when the catch progress can afford the trip. Leave the note settings at their defaults unless you see one of these.`n`n"
FaqT .= "During a fight a line under the bar reads Pinions: progress NN% | reason. The reason tells you what to change:`n`n"
FaqT .= "- no note, while notes are visibly falling: detection. Check Note color in the Color Manager, then raise Note tolerance to 18-22 (above 25 the fish icon counts as a note).`n"
FaqT .= "- skip: progress NN%: the macro chose the fish over that note on purpose. Nothing to change. If fish are being LOST while the bar is away on a note, lower Note priority to 80 or 60.`n"
FaqT .= "- skip: too far: the note landed where the bar could not reach in time. No setting changes that.`n"
FaqT .= "- progress ?: the progress bar could not be read. Report it with your resolution and UI scale.`n`n"
FaqT .= "Resonance state (the fish locked to the bar, notes falling two at a time) is detected on its own: the bar then goes straight for every note until one is missed, and the status line reads resonance. Resonance hand-off (px) is how many pixels before a note lands the bar leaves for the next one; 50 is right for most people.`n`n"
FaqT .= "Notes are searched for across the Shake search area, so it must cover the whole minigame.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "5.  REQUIEM`n`n"
FaqT .= "If the reel keeps snapping, raise Min hold (ms) and Min release (ms). If the bar feels sluggish or falls behind, lower them.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "6.  NOISEFORM AND VERDANT OATH`n`n"
FaqT .= "Picking these rods fills in their colors for you. If detection is off afterwards, pick the colors again in the Color Manager.`n`n"
FaqT .= "Verdant Oath: only the green part of the bar counts. The macro keeps the fish line inside the green and off the wood at both ends, because touching the wood costs progress. Lines is the default. Precision is a backup: it finds the green by its color and the fish by Fish line color, which picking the rod fills in.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "7.  DARKHEART, LULLABY, DREAMBREAKER AND BELLONAS WARAXE`n`n"
FaqT .= "These only allow the detection modes that work with them. Use Lines, or Precision where it is offered, and tune Kp, Kd and Stopping Distance as usual.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "8.  MIGUROD`n`n"
FaqT .= "MiguRod finds its bar on its own, so the bar colors do not matter for it. If the bar on the overlay looks wrong, that is worth reporting. The pale fish line is still matched by color, so pick that again in the Color Manager if the macro loses track of it.`n`n"
FaqT .= "The red exclamation marks slice the bar when they strike, which makes it shorter. That cannot really be avoided, so the macro does not try to dodge them and just keeps following the fish.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "9.  TRYHARD ROD`n`n"
FaqT .= "Finds its bar and fish line on its own, so there are no colors to pick. The bar turns dark red, almost the color of the track, whenever the fish is outside it - the macro still sees it and keeps chasing.`n`n"
FaqT .= "The bar is very small and the fish slips out easily. That is the rod, not a detection problem. If the bar rocks or overshoots, raise Stopping Distance.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqTexts.Push(FaqT)
FaqT := ""
FaqT .= "Problems with Auto Totem, Auto Aquarium, Auto Keeperbound and the Discord webhook. Turn each one on in Utilities first.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "1.  AUTO TOTEM DOES NOTHING`n`n"
FaqT .= "Totems only work in private servers. They cannot be used in public ones.`n`n"
FaqT .= "Pick a totem in Totem to macro, and fill in the hotbar key for that totem. Day and Night need your Sundial key. Weather totems need your Clearcast key.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "2.  AUTO TOTEM USES THE WRONG TOTEM OR MISREADS THE WEATHER`n`n"
FaqT .= "The macro reads the time and weather icons in the bottom right of your screen. Make sure nothing covers them.`n`n"
FaqT .= "Camera mode hides those icons, so it stays off while Auto Totem is on.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "3.  AUTO TOTEM USED A SUNDIAL OR CLEARCAST I DID NOT PICK`n`n"
FaqT .= "That is on purpose. If a totem needs a different time of day, it uses a Sundial first and waits for the time to change. If a weather totem needs clear weather, it uses Clearcast first.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "4.  MY ROD IS NOT BACK IN MY HAND AFTER A TOTEM`n`n"
FaqT .= "Set Rod hotbar slot key in General > Recovery. It is used to re-equip the rod after popping a totem.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "5.  AUTO TOTEM CHECKS TOO OFTEN OR NOT OFTEN ENOUGH`n`n"
FaqT .= "Change Check every (s). Pop delay (ms) is the wait after using a totem before it checks again.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "6.  AUTO AQUARIUM SAYS IT COULD NOT FIND THE FISH FOOD PANEL`n`n"
FaqT .= "The macro presses Aquariums at the top of the screen. Make sure that bar is visible and nothing is covering it. Camera mode hides it, so it stays off while this is on.`n`n"
FaqT .= "If the menu is slow to open on your PC, raise Menu delay (ms).`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "7.  AUTO AQUARIUM SKIPS SOME FISH FOOD`n`n"
FaqT .= "Raise Step delay (ms) so each press has time to register, and raise Scroll sweep (notches) if food far along the row is being missed. Cards per trip limits how many cards it handles.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "8.  AUTO AQUARIUM SPENDS TOO MUCH MONEY`n`n"
FaqT .= "Lower Buy limit per trip. Run every (minutes) controls how often it visits.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "9.  AUTO KEEPERBOUND DOES NOTHING`n`n"
FaqT .= "It needs the ENCHANT ANYWHERE gamepass. Without it the enchant button does nothing.`n`n"
FaqT .= "Put your Enchant Relic in a hotbar slot and type that number into Relic hotbar key.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "10.  AUTO KEEPERBOUND SAYS IT COULD NOT OPEN THE INVENTORY`n`n"
FaqT .= "Set Inventory key to the key that opens your inventory. It is G by default. Raise Menu delay (ms) if your inventory is slow to open.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "11.  AUTO KEEPERBOUND SAYS ENCHANT ROD DID NOTHING`n`n"
FaqT .= "Use Set under Button positions to show the macro exactly where the Enchant Rod and Confirm buttons are.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "12.  MY HOTBAR NUMBER KEYS STOPPED WORKING`n`n"
FaqT .= "The Enchant your Rod confirm box is probably still open. While it is open the game ignores number keys. Press Cancel on it. The macro closes it by itself before each recharge.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "13.  HOW MANY RECHARGES DO I NEED`n`n"
FaqT .= "A Keeperbound rod loses about 0.2% power per catch, and each recharge gives back about 5%. 50 catches drain about 10%, so set Recharges per trip to 2 if Every (catches) is 50.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "14.  THE WEBHOOK TEST SAYS IT COULD NOT SEND`n`n"
FaqT .= "Paste the full Discord webhook link into Webhook URL. It should start with https://discord.com/api/webhooks/. Check you are online.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "15.  I GET NO WEBHOOK MESSAGES`n`n"
FaqT .= "Turn the webhook On in Utilities and on its own page, and press Send test message to check the link works.`n`n"
FaqT .= "Catch messages need Send a message for every catch. Stopped and no-catch alerts need Send alerts. Status reports are sent every Status report every (min) minutes.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqT .= "16.  I DO NOT WANT MY NAME OR MONEY IN WEBHOOK SCREENSHOTS`n`n"
FaqT .= "Untick Attach a screenshot to status reports. The screenshot shows your whole screen, including your username, level and cash.`n`n"
FaqT .= "--------------------------------------------------------`n"
FaqTexts.Push(FaqT)

Gui, Font, s9 Bold c%ColorMuted%, Segoe UI
FaqTabH := []
FaqTabX := CARDX
for i, nm in FaqNames
	{
	Gui, Add, Text, x%FaqTabX% y152 w88 h28 Center +0x100 +0x200 vFaqTab%i% gFaqTabClick HwndhFT, %nm%
	RoundCtrl(hFT, 88, 28, 8)
	FaqTabH.Push(hFT)
	FaqCtrls.Push(hFT)
	FaqTabX += 93
	}

Gui, Font, s9 Norm cFFFFFF, Consolas
FaqStart := FaqTexts[1]
Gui, Add, Edit, x%CARDX% y186 w%CARDW% h314 ReadOnly VScroll +0x4 vFaqBox HwndhFaqBox, %FaqStart%
FaqCtrls.Push(hFaqBox)
ThemedCtrls.Push(hFaqBox)
SpecialBrushes[hFaqBox] := {brush: hBrushCard, text: 0xFFFFFF}
Gui, Font, s9 Norm c%ColorText%, Segoe UI
FaqTab := 1
gosub, FaqPaintTabs

return

FaqTabClick:
FaqTab := SubStr(A_GuiControl, 7) + 0
GuiControl, 1:, FaqBox, % FaqTexts[FaqTab]
gosub, FaqPaintTabs
return

FaqPaintTabs:
for i, h in FaqTabH
	{
	if (i = FaqTab)
		SpecialBrushes[h] := {brush: hBrushAccent, text: 0x101010}
	else
		SpecialBrushes[h] := {brush: hBrushBorder, text: ColorTextBGR}
	WinSet, Redraw, , ahk_id %h%
	}
return

;====================================================================================================;

BuildAboutSection:

hC := AddPanel(CARDX, 120, CARDW, 74)
AboutCtrls.Push(hC)

Gui, Font, s14 Bold c%ColorAccent%, Segoe UI
Gui, Add, Text, x%CX% y132 w%TXW% h28 HwndhAbtHdr, 🐟 BlueFisch
AboutCtrls.Push(hAbtHdr)
SpecialBrushes[hAbtHdr] := {brush: hBrushCard, text: ColorAccentBGR}
Gui, Font, s9 Norm cFFFFFF, Segoe UI
Gui, Add, Text, x%CX% y162 w%TXW% h18 HwndhAbtVer, BlueFisch %BfVerText%  •  by 816  •  based on DeepFish 1.0.4 by Yato
AboutCtrls.Push(hAbtVer)
SpecialBrushes[hAbtVer] := {brush: hBrushCard, text: 0xFFFFFF}

hC := AddPanel(CARDX, 204, CARDW, 64)
AboutCtrls.Push(hC)
Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y214 w%TXW% h16 HwndhAbtLinkHdr, LINKS
AboutCtrls.Push(hAbtLinkHdr)
Gui, Font, s9 Norm cFFFFFF, Segoe UI
Gui, Add, Text, x%CX% y236 w%TXW% h20 +0x100 gOpenAsphalt HwndhAbtAsphalt, ▶  Precision method source  —  youtube.com/@AsphaltCake
AboutCtrls.Push(hAbtAsphalt)
SpecialBrushes[hAbtAsphalt] := {brush: hBrushCard, text: 0xFFFFFF}

hC := AddPanel(CARDX, 278, CARDW, 104)
AboutCtrls.Push(hC)
Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y288 w%TXW% h16 HwndhAbtCredHdr, CREDITS
AboutCtrls.Push(hAbtCredHdr)
Gui, Font, s9 Norm cFFFFFF, Segoe UI
AboutCredits := "• 816 — BlueFisch: Spear, Harpoon Gun, new theme and status panel.`n"
AboutCredits .= "• Yato — DeepFish, the macro BlueFisch is built on.`n"
AboutCredits .= "• AsphaltCake — Precision/Lines mode control method,`n"
AboutCredits .= "   adapted from IRUS IDIOTPROOF/IRUS COMET."
Gui, Add, Text, x%CX% y310 w%TXW% h66 cFFFFFF HwndhAbtCred, %AboutCredits%
AboutCtrls.Push(hAbtCred)
SpecialBrushes[hAbtCred] := {brush: hBrushCard, text: 0xFFFFFF}

hC := AddPanel(CARDX, 392, CARDW, 112)
AboutCtrls.Push(hC)
Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y402 w%TXW% h16 HwndhAbtLicHdr, LICENCE
AboutCtrls.Push(hAbtLicHdr)
Gui, Font, s9 Norm cFFFFFF, Segoe UI
AboutLic := "MIT License  —  © 2026 816 and Yato.`n"
AboutLic .= "Free to use, change and share, as long as the copyright`n"
AboutLic .= "and licence notice stay with it. Provided as is, with no`n"
AboutLic .= "warranty. Automating a game may break its rules -`n"
AboutLic .= "use at your own risk."
Gui, Add, Text, x%CX% y424 w%TXW% h76 cFFFFFF HwndhAbtLic, %AboutLic%
AboutCtrls.Push(hAbtLic)
SpecialBrushes[hAbtLic] := {brush: hBrushCard, text: 0xFFFFFF}

; ---- which rods are known to work, and asking for one to be fixed ----
hC := AddPanel(CARDX, 514, CARDW, 172)
AboutCtrls.Push(hC)
Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y524 w%TXW% h16 HwndhC, ROD SUPPORT
AboutCtrls.Push(hC)
Gui, Font, s9 Norm cFFFFFF, Segoe UI
Gui, Add, Text, x%CX% y546 w%TXW% h134 cFFFFFF HwndhC, % BfRodSupportText()
AboutCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: 0xFFFFFF}

hC := AddPanel(CARDX, 696, CARDW, 222)
AboutCtrls.Push(hC)
Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y706 w%TXW% h16 HwndhC, REQUEST A ROD FIX
AboutCtrls.Push(hC)
Gui, Font, s9 Norm cFFFFFF, Segoe UI
Gui, Add, Text, x%CX% y728 w%TXW% h32 cFFFFFF HwndhC, A rod that doesn't play well, or isn't supported yet? Say which and what goes`nwrong - requests decide what gets fixed next.
AboutCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: 0xFFFFFF}
Gui, Add, Text, x%CX% y770 w70 h22 +0x200 cFFFFFF HwndhC, Rod:
AboutCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: 0xFFFFFF}
BfReqRodInit := BfRodName
Gui, Add, Edit, % "x" . (CX + 74) . " y770 w220 h22 vBfReqRod HwndhC", %BfReqRodInit%
AboutCtrls.Push(hC)
ThemedCtrls.Push(hC)
Gui, Add, DropDownList, % "x" . (CX + 304) . " y770 w220 h200 vBfReqProb HwndhC", Bar or fish not found||Jitters or slides about|Loses the fish / lots of slips|Its special trick isn't handled|Not supported at all|Something else
AboutCtrls.Push(hC)
ThemedCtrls.Push(hC)
Gui, Add, Text, x%CX% y802 w70 h22 +0x200 cFFFFFF HwndhC, Note:
AboutCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: 0xFFFFFF}
Gui, Add, Edit, % "x" . (CX + 74) . " y802 w450 h22 vBfReqNote Limit400 HwndhC"
AboutCtrls.Push(hC)
ThemedCtrls.Push(hC)
Gui, Add, CheckBox, x%CX% y834 w340 h20 vBfReqRec Checked cFFFFFF HwndhC, Include my last fight's recording (bar and fish positions)
AboutCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: 0xFFFFFF}
Gui, Add, Button, % "x" . (CX + 384) . " y830 w140 h26 gBfReqSend HwndhC", Send request
AboutCtrls.Push(hC)
ThemedCtrls.Push(hC)
Gui, Font, s8 Norm c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CX% y864 w%TXW% h46 HwndhBfReqStatus, Sends the rod, what you picked and wrote, your BlueFisch version and (ticked) your last`nfight's recording - nothing else, and only when you press Send.
AboutCtrls.Push(hBfReqStatus)
SpecialBrushes[hBfReqStatus] := {brush: hBrushCard, text: ColorMutedBGR}
Gui, Font, s9 Norm cFFFFFF, Segoe UI

return

; a rod fix request (About > Request a rod fix): what the player typed and picked, the rod in hand,
;   and when ticked the newest recording in Logs\Fights. Sent when they press Send, whatever the
;   diagnostic data setting, at most one a minute.
BfReqSend:
GuiControlGet, BfReqRodV, 1:, BfReqRod
GuiControlGet, BfReqProbV, 1:, BfReqProb
GuiControlGet, BfReqNoteV, 1:, BfReqNote
GuiControlGet, BfReqRecV, 1:, BfReqRec
BfReqRodV := Trim(BfReqRodV)
if (BfReqRodV = "")
	BfReqRodV := BfRodName
if (BfReqRodV = "")
	{
	GuiControl, 1:, %hBfReqStatus%, Type the rod's name first.
	return
	}
if (BfTelUrl = "" or BfTelId = "")
	{
	GuiControl, 1:, %hBfReqStatus%, Requests can't be sent from this copy (it has no address to send to).
	return
	}
if (BfReqLastT and A_TickCount - BfReqLastT < 60000)
	{
	GuiControl, 1:, %hBfReqStatus%, Sent a moment ago - wait a minute before the next one.
	return
	}
BfReqCsv := "", BfReqNewest := "", BfReqNewT := 0
if (BfReqRecV)
	{
	Loop, Files, %DataDir%\Logs\Fights\*.csv
		if (A_LoopFileTimeModified > BfReqNewT)
			BfReqNewT := A_LoopFileTimeModified, BfReqNewest := A_LoopFileFullPath
	if (BfReqNewest != "")
		FileRead, BfReqCsv, %BfReqNewest%
	}
BfReqD := {kind: "request", v: BfVer, id: BfTelId, nick: BfTelNick, rod: SubStr(BfReqRodV, 1, 60), problem: BfReqProbV
	, note: SubStr(Trim(BfReqNoteV), 1, 400), inhand: Trim(BfRodEnch . " " . BfRodName), csv: SubStr(BfReqCsv, 1, 100000)}
BfTelPost(BfJson(BfReqD))
BfReqLastT := A_TickCount
BfLog("Rod fix request sent: " . BfReqRodV . " - " . BfReqProbV . ((BfReqCsv != "") ? " (with a recording)" : ""))
GuiControl, 1:, BfReqNote
GuiControl, 1:, %hBfReqStatus%, % "Sent - thanks! Requests for " . BfReqRodV . " are now on the list." . ((BfReqRecV and BfReqCsv = "") ? "`n(No recording yet - fish a fight with it first to include one.)" : "")
return

;====================================================================================================;

BuildReadThisSection:

ReadThisGroups := [ ["FISCH SETTINGS  (Menu)"
		, [ "Extra Brightness:   →   slider all the way to the RIGHT (max)"
		  , "Camera Shake   →   OFF"
		  , "Fishing Minigame Shake:   →   slider all the way to the LEFT (0)"
		  , "Show Enchant Info   →   OFF" ] ]
	, ["WINDOWS / ROBLOX"
		, [ "Run Roblox in FULLSCREEN. If detection then fails on your PC, use windowed fullscreen instead."
		  , "Windows display scale must be 100% (Settings > System > Display > Scale), then restart your PC."
		  , "Do not resize, move or un-fullscreen the Roblox window while the macro is running - it measures the window once at Start."
		  , "Set Roblox graphics quality to low, or leave Auto-lower graphics ticked in General." ] ] ]
ReadThisImages := [ "Images\readthis1.png", "Images\readthis2.png", "Images\readthis3.png" ]

Gui, Font, s13 Bold c%ColorRed%, Segoe UI
Gui, Add, Text, x%CARDX% y120 w%CARDW% h30 HwndhC, ⚠  Read this first
ReadThisCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushBG, text: ColorRedBGR}
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CARDX% y152 w%CARDW% h18 HwndhC, These must be set exactly like this before you press Start.
ReadThisCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushBG, text: ColorMutedBGR}
Gui, Font, s9 Bold c%ColorRed%, Segoe UI
rtMsg := ReadThisAccepted ? "✔  Unlocked - you can use every tab and Start." : "🔒  Locked - tick the box below to unlock the other tabs and Start."
Gui, Add, Text, x%CARDX% y172 w%CARDW% h18 HwndhReadThisLockMsg, %rtMsg%
ReadThisCtrls.Push(hReadThisLockMsg)
SpecialBrushes[hReadThisLockMsg] := {brush: hBrushBG, text: ReadThisAccepted ? ColorMutedBGR : ColorRedBGR}
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI

RtY := 198
hC := AddPanel(CARDX, RtY, CARDW, 80)
ReadThisCtrls.Push(hC)
Gui, Font, s8 Bold c%ColorRed%, Segoe UI
RtLY := RtY + 10
Gui, Add, Text, x%CX% y%RtLY% w%TXW% h16 HwndhC, UNLOCK
ReadThisCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorRedBGR}
Gui, Font, s9 Norm c%ColorText%, Segoe UI
RtLY += 22
rtChk := ReadThisAccepted ? "Checked" : ""
Gui, Add, CheckBox, x%CX% y%RtLY% w%TXW% h20 c%ColorText% vReadThisChk %rtChk% gReadThisAccept HwndhC, I have read all of this and set everything above
ReadThisCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorTextBGR}
Gui, Font, s8 Norm c%ColorMuted%, Segoe UI
RtLY += 24
Gui, Add, Text, x%CX% y%RtLY% w%TXW% h16 HwndhC, Ticking this unlocks the other tabs and Start. It is remembered in Settings.ini.
ReadThisCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorMutedBGR}
RtY += 90
for gi, grp in ReadThisGroups
	{
	RtCardH := 36
	RtHeights := []
	for i, ln in grp[2]
		{
		RtN := Ceil(StrLen(ln) / 88)
		if (RtN < 1)
			RtN := 1
		RtHeights.Push(RtN * 16 + 8)
		RtCardH += RtN * 16 + 8
		}
	hC := AddPanel(CARDX, RtY, CARDW, RtCardH)
	ReadThisCtrls.Push(hC)
	Gui, Font, s8 Bold c%ColorRed%, Segoe UI
	RtLY := RtY + 10
	Gui, Add, Text, x%CX% y%RtLY% w%TXW% h16 HwndhC, % grp[1]
	ReadThisCtrls.Push(hC)
	SpecialBrushes[hC] := {brush: hBrushCard, text: ColorRedBGR}
	Gui, Font, s9 Norm cFFFFFF, Segoe UI
	RtLY += 24
	for i, ln in grp[2]
		{
		RtH := RtHeights[i] - 8
		Gui, Add, Text, x%CX% y%RtLY% w%TXW% h%RtH% HwndhC, % "•  " . ln
		ReadThisCtrls.Push(hC)
		SpecialBrushes[hC] := {brush: hBrushCard, text: 0xFFFFFF}
		RtLY += RtHeights[i]
		}
	RtY += RtCardH + 10

	if (gi = 1)
		{
		for pi, img in ReadThisImages
			{
			RtPath := A_ScriptDir . "\" . img
			if (!FileExist(RtPath))
				continue
			Gui, Add, Picture, x%CARDX% y%RtY% w%CARDW% h-1 HwndhC, %RtPath%
			ReadThisCtrls.Push(hC)
			CtrlSnapPos(hC, RtPX, RtPY, RtPW, RtPH)
			RtY += RtPH + 10
			}
		}
	}
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI

return

;====================================================================================================;

; after an update with something bigger in it (a VersionNotes entry marked 1), once: what's new
;   since the version this PC last saw. Smaller fixes are only counted. Not on a new install (it is
;   all new), and from before 2.7.9 - when this wasn't kept - it starts after 2.7.6.
BfWhatsNew:
if (BfVer = "")
	return
if (MacroRunning or !ReadThisAccepted or (hDiagGui and WinExist("ahk_id " . hDiagGui)))
	{
	SetTimer, BfWhatsNew, -60000
	return
	}
IniRead, BfWnSeen, %SettingsFile%, GUI, WhatsNewSeen, %A_Space%
BfWnSeen := Trim(BfWnSeen)
if (BfWnSeen = "")
	{
	IniRead, BfWnWiz, %SettingsFile%, Meta, WizardDone, 0
	if (BfWnWiz != 1)
		{
		IniWrite, %BfVer%, %SettingsFile%, GUI, WhatsNewSeen
		return
		}
	BfWnSeen := "2.7.6"
	}
if (BfVerCmp(BfVer, BfWnSeen) <= 0)
	return
gosub, BfVersionNotesLoad
BfWnText := "", BfWnBig := 0, BfWnSmall := 0
for BfWnI, BfWnV in VersionNotes
	{
	BfWnNum := Trim(StrReplace(BfWnV[1], "BlueFisch"))
	if (BfVerCmp(BfWnNum, BfWnSeen) <= 0 or BfVerCmp(BfWnNum, BfVer) > 0)
		continue
	if (BfWnV[3] != 1)
		{
		BfWnSmall++
		continue
		}
	BfWnBig++
	if (BfWnBig > 3)
		continue
	BfWnText .= BfWnV[1] . "`r`n"
	for BfWnJ, BfWnL in BfWnV[2]
		BfWnText .= "   •  " . BfWnL . "`r`n"
	BfWnText .= "`r`n"
	}
IniWrite, %BfVer%, %SettingsFile%, GUI, WhatsNewSeen
if (!BfWnBig)
	return
if (BfWnSmall)
	BfWnText .= "+ " . BfWnSmall . " smaller fix" . (BfWnSmall = 1 ? "" : "es") . " and improvement" . (BfWnSmall = 1 ? "" : "s") . " - all of them on the Versions page."
Gui, Wn:New, +Owner1 +AlwaysOnTop -MinimizeBox +HwndhWnGui, BlueFisch
Gui, Wn:Color, %ColorBG%, %ColorInput%
Gui, Wn:Margin, 0, 0
Gui, Wn:Font, s15 Bold c%ColorText%, Segoe UI
Gui, Wn:Add, Text, x24 y20 w520 h30, % "What's new in BlueFisch " . BfVer
Gui, Wn:Font, s9 Norm c%ColorMuted%, Segoe UI
Gui, Wn:Add, Text, x24 y54 w520 h18, Updated - here are the bigger changes since you last opened it.
Gui, Wn:Font, s10 Norm c%ColorText%, Segoe UI
Gui, Wn:Add, Edit, x24 y82 w520 h260 ReadOnly -E0x200 +Border +VScroll HwndhWnText, %BfWnText%
Gui, Wn:Font, s10 Bold, Segoe UI
Gui, Wn:Add, Button, x284 y356 w130 h32 gWnAll, All changes
Gui, Wn:Add, Button, x424 y356 w120 h32 Default gWnGuiClose, Nice
Gui, Wn:Show, w568 h404
; the text isn't left selected
SendMessage, 0xB1, 0, 0, , ahk_id %hWnText%
return

WnAll:
Gui, Wn:Destroy
; a button in the Wn window makes Wn this thread's default GUI: the main window back first, or
;   the Versions page was built into the closed window
Gui, 1:Default
gosub, ShowGuiFromTray
TargetSection := "Versions"
gosub, ShowSection
return

WnGuiClose:
WnGuiEscape:
Gui, Wn:Destroy
return

; "2.7.10" against "2.7.9": -1, 0 or 1
BfVerCmp(a, b) {
	pa := StrSplit(a, "."), pb := StrSplit(b, ".")
	Loop, % Max(pa.Length(), pb.Length())
		{
		x := (pa[A_Index] != "" ? pa[A_Index] : 0) + 0, y := (pb[A_Index] != "" ? pb[A_Index] : 0) + 0
		if (x != y)
			return (x > y) ? 1 : -1
		}
	return 0
}

; every update's notes, newest first. A third value of 1 marks a bigger update: those are shown
;   in the What's new window after updating (BfWhatsNew); the rest only on the Versions page.
BfVersionNotesLoad:
if (IsObject(VersionNotes) and VersionNotes.Length())
	return
VersionNotes := []
VersionNotes.Push(["BlueFisch 2.7.10", ["Fixed: All changes in the What's new window broke the main window", "Versions page: long notes are shown in full instead of cut off after one line"]])
VersionNotes.Push(["BlueFisch 2.7.9", ["After an update with something bigger in it, a What's new window shows those changes once (smaller fixes are only counted - all of them stay on the Versions page)"]])
VersionNotes.Push(["BlueFisch 2.7.8", ["A Request a rod fix button at the top of the window and in the sidebar, going straight to the form"]])
VersionNotes.Push(["BlueFisch 2.7.7", ["About: which rods play well, which are still being improved and which aren't supported yet (from the community fight data)", "About > Request a rod fix: say which rod and what goes wrong, with your last fight's recording if you like - sent only when you press Send", "Equipping a rod that is still being improved says so once"], 1])
VersionNotes.Push(["BlueFisch 2.7.6", ["The first-run diagnostic data notice is a proper BlueFisch window: what is sent in two short lists, and Full / Basic / Off to pick right there"]])
VersionNotes.Push(["BlueFisch 2.7.5", ["New installs start with diagnostic data on Full, with a notice saying what is sent and where to turn it down (General > Help improve BlueFisch); a choice made before is kept", "Nutcracker Caster (Fischmas 3) added to the rod list"]])
VersionNotes.Push(["BlueFisch 2.7.4", ["The settings window's scrollbar shows: pages longer than the window (General is twice its height) had one, but its thumb was never drawn - the track painted over it - and it only appeared after a first scroll, so nothing said there was more below"]])
VersionNotes.Push(["BlueFisch 2.7.3", ["Reports and recordings the sheet asks to wait for (more than 10 from one PC in 10 minutes - lost fights and slips during a busy run reach that) are kept and sent later instead of being dropped without a word; an F12 report that has to wait says so", "Fixed from a check of the whole app - names AutoHotkey treats as one because it ignores capitals: Perfect cast never matched the green you set for it (only its built-in green test worked); the Pinions back-up scanner read the fish and note colours wrong; the Perfect cast chart drew its labels without colours; Dreambreaker's inversion check weighed the bar hitting a wall far less than designed"]])
VersionNotes.Push(["BlueFisch 2.7.2", ["Fabulous Rod: the fish is no longer lost to its own bar. The bar has pink bands either side of its middle that were read as the fish line, so the 'fish' rode along inside the bar and the bar chased itself away from the real fish (your recording: the fish read about 96 px right of the bar's middle while it was really at 667). The fish line is now found by its two thin dark purple edges, which the bands don't have - tested on both your screenshots, including with the bar gone dark"]])
VersionNotes.Push(["BlueFisch 2.7.1", ["Fabulous Rod: keeps hold of its bar when a slash suddenly widens it. Its width was measured against the start of the fight, so the wider bar was turned down as a misread and squeezed back to the old width - the bar lost until it shrank again. The width is now followed as it changes", "Fabulous Rod: a white slash over the bar no longer makes it seem to slide left and right - the border is looked for on more rows, and while a slash hides it the bar stays where its border last was"]])
VersionNotes.Push(["BlueFisch 2.7.0", ["Fabulous Rod: its bar is found by its dark purple border, which the glow and the pale pink track don't have - also when its colours aren't found at all (it was lost outright, 'bar not seen', and swept blind). When the border can't be seen either, 2.6.9's width fix places it"], 1])
VersionNotes.Push(["BlueFisch 2.6.9", ["Fabulous Rod: no more jittering. While the mouse is held the game draws a glow beside its bar, and BlueFisch counted it as bar, so every press seemed to move the bar and it let go, then pressed again, over and over. Its fish line also cut the bar in half at times. The bar is now kept at its width from the start of the fight and placed by the edge that is really its own (in the two recorded fights: big jumps from 20 to 3 and from 12 to 4)"]])
VersionNotes.Push(["BlueFisch 2.6.8", ["Auto-lower graphics still lowers them when fishing starts, but no longer puts them back when you stop: pressing F10 up to 20 times held up F1 and the stop. Set them back in Roblox's settings when you're done"]])
VersionNotes.Push(["BlueFisch 2.6.7", ["Halibut Harpoon: the bar is no longer lost in halves. Something drawn across it (the fish line and its pointer) cut it in two and the longer half was taken for the bar, its middle jumping from one half to the other - the panel bar twitching and the steering pressing after it, with the fish slipping. Pieces are now joined back into the whole bar", "Halibut Harpoon: goes for the crit circle whenever the bar can cover it and keep the fish inside (circles up to about 3/4 of the bar's width from the fish - the recordings had circles 214-229 px away with a 296 px bar left alone), and once going for one doesn't flick between going and not going", "Start/stop and the switch keys act once per press: held a moment too long, the key's repeats started, stopped, started... fishing, or asked for the switch over and over", "Fish names learned from pop-ups: a misread that repeats is no longer learned (2.6.5 learned 'Hady Catfish' - Shady losing its S every time - 'Aandfish' and 'Bass'). Not learned: a name a letter or so from a listed fish, a misread mutation in front of a listed fish, a piece of a listed fish's name. Names learned wrongly before are dropped when BlueFisch starts"]])
VersionNotes.Push(["BlueFisch 2.6.6", ["Halibut Harpoon: the bar goes for the blue '!' circle (where the next harpoon lands - a crit when it lands in the bar) only when it can cover the circle and keep the fish well inside at the same time, and then aims between the two. A circle too far from the fish isn't chased at all: before, the bar went part of the way, which got no crit and only put the fish nearer the edge", "Rod colours from pictures: only a fight that went wrong (over in a moment, or the bar mostly off the fish) counts towards sending a picture when the bar is lost - well-played Halibut fights were using up the picture"]])
VersionNotes.Push(["BlueFisch 2.6.5", ["Learns fish names the list doesn't have yet (new event fish) from the catch pop-ups. A misread is noise and almost never repeats letter for letter, least of all through both of the reader's filters; a real name does, catch after catch. When a name has been read the same way in about 3 catches (5 when it is one letter or so from a listed fish, like Coal Cod and Coral Cod), it is learned: a toast says so, and from then on it is logged by name and misreads of it are corrected to it", "The name is taken from where its colour starts on the pop-up, so a mutation in front of it is never made part of it (Shady Coal Cod was read as mutation Coral + fish Cod)", "Learned names are kept in Documents\BlueFisch\FishNames.ini and listed in F12 reports, so they can be added to the fish list for everyone"], 1])
VersionNotes.Push(["BlueFisch 2.6.4", ["Fischmas 3 fish added to the fish list (23 so far: the 19 the guides have named, and Reindory, Iceball, Wreath Wahoo and Oarfishnament read off real catch pop-ups). They were logged as ""name not readable"" or as the wrong fish (Coal Cod as Coral Cod, Reindory as John Dory, St. Nautilus as Nautilus); the rest of the 47 will be added as they are named", "The download zip has BlueFisch.exe and the data files in it again (2.6.3's zip held only the script; updating through BlueFisch was not affected)"]])
VersionNotes.Push(["BlueFisch 2.6.3", ["Rod colours from pictures now also covers a rod whose bar is found but then lost (its colours match other parts of its minigame - seen with the Fabulous Rod): the second lost bar in a row sends a picture to the vision AI, as when the bar isn't found at all (diagnostic data Full)"]])
VersionNotes.Push(["BlueFisch 2.6.2", ["Two Accounts: the window whose turn it is is also put on top, not only given focus - otherwise the other window could take its clicks and be what the screen shows. Found by the new end-to-end test, which runs the real BlueFisch against two fake Roblox windows"]])
VersionNotes.Push(["BlueFisch 2.6.1", ["Two Accounts, checked through: each account keeps its own counts for re-equipping, the Keeper, the Aquarium and totems (they act in its own game); a catch pop-up still being read is settled on its own window before switching; an account whose rod wasn't read never borrows the other's rod and is read again on its next turn; a switch Windows refuses is tried once more; picking Spear or Harpoon mid-run stays on one window; F12 reports say which account had the turn"]])
VersionNotes.Push(["BlueFisch 2.6.0", ["Two Accounts, rebuilt: one BlueFisch plays both Roblox windows. Pick Two Accounts in the Start button's menu, open Roblox twice (one account each, full screen) and press Start ×2: it catches a fish on one account (cast, bite, reel), switches to the other window and catches one there, and so on. If a bite doesn't come within 20 s it switches anyway. This replaces the two-copies version (2.5.x), which never got the second account fishing", "Each account keeps its own rod (read from its hotbar once) and gets the usual set-up (graphics, zoom, camera) the first time it is played"], 1])
VersionNotes.Push(["BlueFisch 2.4.12", ["Test two Roblox windows can leave both windows as they are (for example both full screen) and only switch between them; it notes each window's size"]])
VersionNotes.Push(["BlueFisch 2.4.11", ["Tray menu > Test two Roblox windows: with two Roblox windows open (two accounts), puts them side by side, brings each to the front in turn, presses the rod key and casts, and saves pictures of both after every step - the first step towards fishing two accounts on one PC"]])
VersionNotes.Push(["BlueFisch 2.4.10", ["Pinions Aria: with 30 %+ progress in hand the bar goes with a note the moment it appears instead of waiting on the fish (it still follows the fish while the fish keeps the note well inside the bar). Today's recordings: 9 of 12 missed notes were reached too late after waiting, several of them notes that had appeared already inside the bar"]])
VersionNotes.Push(["BlueFisch 2.4.9", ["Pinions Aria puts the notes first. A perfect catch with it is every note caught, not the fish kept in the bar: it no longer waits on the fish until the last moment before a note (a fast fish like the butterfly dragged the bar too far away), it is under the note a moment early, it still tries a note that's only just reachable, and between notes it keeps the bar nearer the middle - all while there's 30 %+ progress in hand"]])
VersionNotes.Push(["BlueFisch 2.4.8", ["Dreambreaker: the controls are no longer inverted for the whole fight. The wiki says they flip after 40 % progress (when the screen's edges dim); BlueFisch flipped them from the start, so the first part of each fight was steered the wrong way. It now watches which way the bar answers the button (and whether it stays pinned to a wall it's being pushed away from) and inverts only once it really goes the other way, and back if it does. In tests on simulated bars it never flipped wrongly and noticed a real flip in about 1.7 s"]])
VersionNotes.Push(["BlueFisch 2.4.7", ["Halibut Harpoon: no more sliding full left and full right over a still fish. The recordings showed its bar is heavy and a press only shows about 0.2 s later, so the steering always pressed too late. It now works out where the bar will really be once the presses on their way land, and brakes in time (in a simulation of the measured bar: a still fish stayed within 60 px of the middle instead of 150, a moving one in the bar the whole time instead of 72 %)"]])
VersionNotes.Push(["BlueFisch 2.4.6", ["Smart steering fix: it learned each rod from frame-to-frame speeds, and a few pixels of jitter in the bar reading made that badly wrong (in tests, a rod that speeds up and falls back equally came out as 93 vs 3277) - which made it slide the bar full left and full right. It now fits smooth curves over a quarter second, and learns every rod again from scratch", "Safety net: when the fish slips out of the bar while Smart steering drives, the usual steering plays the rest of that fight; a rod that keeps slipping with it is learned again"]])
VersionNotes.Push(["BlueFisch 2.4.5", ["Halibut Harpoon: the bar no longer runs off to the blue circle and leaves the fish behind. The recordings showed it chasing a circle to the end of the track at the start of the fight, the fish out of the bar for about a second, then the bar swinging all the way back - and fights lost that way. The circle is now only followed as far as the fish stays well inside the bar"]])
VersionNotes.Push(["BlueFisch 2.4.4", ["Update button: General > Check for updates (and Update BlueFisch in the tray menu) installs a new version straight away - BlueFisch closes, updates and opens again by itself. When an update is found on its own, the button turns into Update now"]])
VersionNotes.Push(["BlueFisch 2.4.3", ["Self-tune now aims for perfect catches: each time the fish slips out of the bar costs a fight 4 points, so settings that keep it in the whole fight win over ones that are only in most of the time. Learned rods start their average again with the new score", "Diagnostic data Full also sends the recording of a caught fight where the fish slipped out (at most 5 a session), so where the steering lets go can be found"]])
VersionNotes.Push(["BlueFisch 2.4.2", ["General > Help improve BlueFisch is now one setting, like Windows: Send diagnostic data Off / Basic / Full. Basic is the anonymous rod stats, lost-fight recordings and crash reports; Full adds the log when something goes wrong and minigame pictures for rods it can't play. Your old ticks carry over to the nearest level", "The first-time question now offers Full, Basic or Off"]])
VersionNotes.Push(["BlueFisch 2.4.1", ["New test option in General: Smart steering. Every fight now teaches BlueFisch how the rod in hand moves (how fast its bar speeds up while held, slows when let go, and its top speed), kept per rod in Tuning.ini, whether the option is on or not", "With it ticked, normal rods and Halibut Harpoon are steered by looking half a second ahead: many ways of holding and letting go are played forward, with the presses still on their way counted, and the one that keeps the fish nearest the middle of the bar is used. Until a rod has been learned (a fight or two), the usual steering plays it"]])
VersionNotes.Push(["BlueFisch 2.4.0", ["New opt-in in General > Help improve BlueFisch: when a rod's minigame is on screen but BlueFisch can't play it, a picture of just the minigame strip goes to the stats sheet; a vision AI there works out the bar and fish colours, BlueFisch checks them against the picture and keeps them for that rod (rodcolors.ini), and they are shared with everyone through the community file"]])
VersionNotes.Push(["BlueFisch 2.3.8", ["Normal rods (Duskwire and others) keep track again: a bar that drops out for a frame is steered by the fish line and the arrow as before - the bar sweep (2.0.19) only starts once the bar and the fish line have both been gone for 0.3 s, and the fish-icon fallback only after the line is missed 3 frames in a row and near where the fish was"]])
VersionNotes.Push(["BlueFisch 2.3.7", ["Tryhard Rod: its see-through fish line is found over light backgrounds too (it is lighter over sand than the one dark red it was looked for by)"]])
VersionNotes.Push(["BlueFisch 2.3.6", ["Thalassar's Ruin over a light background (sand): its see-through track takes the colour of what is behind it, so the track colour is now read from each row instead of assumed dark; the bar is what is redder than the track, so the darker end of the track is not taken for it"]])
VersionNotes.Push(["BlueFisch 2.3.5", ["Pinions Aria: the self-tune judges a fight 80 % on notes caught and 20 % on the progress it kept in hand (its lowest point) - time on the fish no longer counts; the log shows the lowest progress, Watch & Learn shows your notes caught first"]])
VersionNotes.Push(["BlueFisch 2.3.4", ["Modes: Fishing, Auto Appraise and Watch & Learn are separate - the menu next to Start picks one, and Start and the Start/Stop key then run that mode only. In Auto Appraise fishing never starts; in Watch & Learn the key starts its own run (cast and shake, you play the fights). The Start button says what it starts; x on the card goes back to Fishing"]])
VersionNotes.Push(["BlueFisch 2.3.3", ["The Auto Appraise / Watch & Learn card takes the panel's place while it is open (one card, not two) and shows only over Roblox, not over other apps; while watching, it shows what the rod cycle is doing. x closes it and the panel comes back"]])
VersionNotes.Push(["BlueFisch 2.3.2", ["Auto Appraise and Watch & Learn now have one card drawn like the BlueFisch panel (its theme, fonts and rounded card) with their own accent - purple and green - a big START / STOP button and clickable fields; clicking it never takes the focus from Roblox, and it can be dragged anywhere"]])
VersionNotes.Push(["BlueFisch 2.3.1", ["The Start button has a ▾ next to it with the other modes: Start Auto Appraise and Start Watch & Learn - no more digging in the tray"
	, "Watch & Learn has its own green in-game card (START / STOP and what the last lesson showed); Auto Appraise's card is purple"]])
VersionNotes.Push(["BlueFisch 2.3.0", ["Watch and learn (tray menu): BlueFisch casts, shakes and reads catches as usual, but you play the fights while it records everything - the bar, the fish, the notes and your mouse button"
	, "After each watched fight: your time on the fish next to BlueFisch's own average on that rod; on Pinions Aria, how early you get under the notes you catch becomes its departure margin"
	, "With community stats on, each watched fight goes to the stats sheet as a lesson to tune the steering from"]])
VersionNotes.Push(["BlueFisch 2.2.16", ["Pinions Aria: every note that lands is counted as caught (the progress flash) or lost; each fight logs ""notes caught X of Y"" and sends it with the community stats"
	, "Pinions Aria: the self-tune now judges a fight 70 % on notes caught (30 % on staying on the fish), so it tunes towards catching every note"
	, "Pinions Aria: the bar leaves for a note earlier after it loses one it was going for (+0.03 s each, up to 0.30 s) and a little later while it keeps catching them; kept between runs"]])
VersionNotes.Push(["BlueFisch 2.2.15", ["Nates Blade: the fish is still seen when it blends into the red bar behind it (it turns orange-red); a recording showed it lost for half a second, the bar easing off and then left behind"]])
VersionNotes.Push(["BlueFisch 2.2.14", ["Nates Blade and Thalassar's Ruin: the bar reading can no longer jump to the swords or the ends of the track - each row takes the red stretch of the bar's width nearest where the bar was, and a big jump only counts once the next frame confirms it"]])
VersionNotes.Push(["BlueFisch 2.2.13", ["Nates Blade: the yellow fish is followed by its colour family, not one exact yellow, so it is not lost when it dims; three rows are read and the ones that agree are averaged"]])
VersionNotes.Push(["BlueFisch 2.2.12", ["Nates Blade: the bar is read on four rows (the middle reading counts), the fish icon and light are skipped and its width is held steady (it still grows as you reel), so the red slash and the start of a fight no longer make the bar jump about; a hidden bar is swept for like other rods"]])
VersionNotes.Push(["BlueFisch 2.2.11", ["Nates Blade: its red bar and yellow fish are recognised when the hotbar reads it (it kept waiting for a white bar). It plays as a normal rod; your own colours are kept for other rods"]])
VersionNotes.Push(["BlueFisch 2.2.10", ["A fight with the fish on the bar 95% or more that ends normally but whose catch pop-up could not be read now counts as a catch (it was taken back, and sent as a lost fight); the community stats showed every one of those was really caught"
	, "Fish list: Gravy Boat, Flying Turkey and Hiker Turkey (read again and again from catch pop-ups)"]])
VersionNotes.Push(["BlueFisch 2.2.9", ["General > Help improve BlueFisch: new opt-in ""Also send the log when something goes wrong"". With F12, a stuck reset, a rod it can't read, a lost fight or an appraiser stop, the last 150 log lines go with the report (name tags and other players' names taken out; 8 a session at most), so problems can be fixed without sending files"]])
VersionNotes.Push(["BlueFisch 2.2.8", ["Auto appraise gets to ""Yes!"" faster: while the Appraiser is still typing, it clicks his line to skip it, then reads the options straight away"
	, "Auto appraise: a remembered ""appraise it again"" click that only skipped his typing is tried again at once instead of reading the whole dialogue; shorter waits after a remembered click"]])
VersionNotes.Push(["BlueFisch 2.2.7", ["Auto appraise: the backup nameplate check only reads your own fish (the one in the middle of the screen), not another player's beside you; a ""yes"" chat bubble is never taken for the Yes option"]])
VersionNotes.Push(["BlueFisch 2.2.6", ["Auto appraise is quicker: it remembers where ""Can you appraise it again?"" is and clicks there each round, reading the dialogue again only when that stops working; shorter waits"
	, "Auto appraise starts more surely: ""Yes!"" is found even with your name tag running through it"
	, "Auto appraise: the mutation is a dropdown of every mutation (you can still type several with commas)"]])
VersionNotes.Push(["BlueFisch 2.2.5", ["Auto Appraise: a small in-game card (bottom left, drag it by its title) with the mutations, max tries and a START / STOP button and what the last try gave; the tray item and the Utilities START open it"
	, "Auto appraise: finds the options when your name tag sits on the same line as them (""Yes!"" was missed), and logs what it read when it can't find them"]])
VersionNotes.Push(["BlueFisch 2.2.4", ["Auto Appraise has its own card with a START / STOP button in Utilities (the tray item opens it), separate from Rod, Spear and Harpoon"
	, "Auto appraise finds Roblox itself - it used to need fishing started once first, or it said Roblox wasn't open"]])
VersionNotes.Push(["BlueFisch 2.2.3", ["Auto appraise: reads the fish first, so starting it on the ""appraise it again"" screen with a fish that already has a wanted mutation spends nothing; after each try the fish's nameplate is checked too, in case the notice was missed"]])
VersionNotes.Push(["BlueFisch 2.2.2", ["Auto appraise: ""Mutation Removed"" and weight notices are understood, a taller strip is read (the notices move when a weight line is added), only notices new since the click count, and it waits longer for the options to come up"]])
VersionNotes.Push(["BlueFisch 2.2.1", ["Auto appraise: works with the camera close (huge dialogue running off the screen) or far (tiny dialogue): options are found by their own look anywhere in the middle of the screen, and tiny text is read again enlarged"]])
VersionNotes.Push(["BlueFisch 2.2.0", ["Auto appraise (test), from the tray menu: hold the fish at the Appraiser, name the mutations you want and how many tries at most. It clicks the appraisal options itself, reads the ""Mutation Changed"" notice and stops on a wanted mutation (with a webhook alert if those are on), on the Start/Stop key, at the try limit or when there's not enough C$"]])
VersionNotes.Push(["BlueFisch 2.1.1", ["A report goes out right after the first catch of every run"
	, "Community tuning is checked every 30 minutes (was daily); the stats sheet works it out every 30 minutes too"
	, "Tray menu > Use community tuning for this rod: fetches the newest values and puts them on the rod fished last; its self-tune carries on from them"]])
VersionNotes.Push(["BlueFisch 2.1.0", ["Community tuning: with sharing on, each fight sends a short line (rod, bar width, steering values, time on the fish). Every hour the stats sheet works out the values that do best for each rod, its enchantments and each bar width (from 3+ players and 30+ fights); BlueFisch downloads them once a day and a rod you have never fished starts from them. Your own self-tune carries on from there"
	, "Crash reports: a script error, or a run that did not close normally, sends the error and the end of the log (with sharing on)"
	, "Reports go out 1.5 and 4 minutes after starting, then every 10 minutes (was 30), so a rod that does not work shows up quickly; a run stopped for being stuck sends one straight away"]])
VersionNotes.Push(["BlueFisch 2.0.19", ["When the fish line can't be seen (a black line on a black track, a slash across it) the fish icon above the track is followed instead", "Every normal rod: when the bar is lost but the minigame's track is still up, the bar is swept right and left until it is found again (before, only Thalassar's Ruin did this)"]])
VersionNotes.Push(["BlueFisch 2.0.18", ["Random Rod: its pure white bar on a black track and its black fish line are recognised, and the black arrow on the bar is not taken for the fish"]])
VersionNotes.Push(["BlueFisch 2.0.17", ["Normal rods (Random Rod and the rest): when the profile still has a special rod's colours (Halibut Harpoon, Noiseform, Verdant Oath, Remembrance, MiguRod), the normal colours are used for the run, so the white bar is seen again. The profile keeps its own colours"]])
VersionNotes.Push(["BlueFisch 2.0.16", ["Thalassar's Ruin: when the bar can't be seen but the minigame's track is still up, the bar is swept right and left (toward the fish first) until it is found again, instead of the fight being given up"]])
VersionNotes.Push(["BlueFisch 2.0.15", ["Thalassar's Ruin: the stab's slash and other light effects no longer stretch or cut the bar, and a reading whose width is off by more than 20% keeps the bar's usual width, so the bar stops jittering on every stab"]])
VersionNotes.Push(["BlueFisch 2.0.14", ["Thalassar's Ruin: the bar is found by its shape against the dark track instead of by colour. It turns dark when the fish leaves it, and the fish line's red edge matched its colours, so the bar's width jumped about and the bar overshot"]])
VersionNotes.Push(["BlueFisch 2.0.13", ["Rod detection: an enchantment the OCR can't read no longer hides the rod under it (""on roueo Invincible Thalassar's Ruin"" is now Invincible Thalassar's Ruin). Thalassar's Ruin can be picked in Minigame > Special rod, so its colours are used even when the hotbar can't be read"]])
VersionNotes.Push(["BlueFisch 2.0.11", ["Rod detection: a lone digit in another slot's text (""Tier 1"" on a potion) was taken for the slot number, so nothing was read; the slot numbers are now the topmost digits. Rod detection: when the hotbar slot can't be read, it is read again on the next 3 casts instead of giving up for the whole run"]])
VersionNotes.Push(["BlueFisch 2.0.9", ["Thalassar's Ruin: its red bar and dark red fish line are recognised (it used to keep shaking while the fight was already on). It plays as a normal rod; your own colours are kept for other rods"]])
VersionNotes.Push(["BlueFisch 2.0.8", ["Normal rods: fish line colours that are really the bar's own white or pink are removed at the start of every fight and are no longer learned. They made the macro read the edge of its own bar as the fish, so the bar slid to the side and only chased once the real fish had left it"]])
VersionNotes.Push(["BlueFisch 2.0.7", ["Catch reader: a mutation read with extra letters stuck to it (""BigaNuclear"" when two catch pop-ups were on screen) becomes the known mutation inside it, and text that is no known mutation is no longer shown as one"]])
VersionNotes.Push(["BlueFisch 2.0.6", ["Pinions Aria: every note (Note priority 100) - the bar stays on the fish until the last moment it can still reach the next note (worked out from the note's fall, the distance its edge must cover, turning round and the bar's measured speed and braking), catches it and goes back; it only gives up notes that cannot be reached"]])
VersionNotes.Push(["BlueFisch 2.0.5", ["Pinions Aria: before leaving the fish for a note it uses how fast progress really drains (measured during the fight; recorded 11-13 % a second) instead of a fixed 9.2 %, so it stops taking notes that leave too little progress"]])
VersionNotes.Push(["BlueFisch 2.0.4", ["Pinions Aria: going for a note brakes by the bar's real speed - full speed until its stopping distance, then a full brake, then the normal steering settles it (it used to overshoot when fast and stop short when slow)"]])
VersionNotes.Push(["BlueFisch 2.0.3", ["Self-tuning now covers every rod, special rods included (Pinions Aria, Bellona's Waraxe, ...) - only Manual control is left alone"]])
VersionNotes.Push(["BlueFisch 2.0.2", ["Pinions Aria: the note search has its own area (the fish track's width, from just under the top menu down to the bar) instead of borrowing the shake area's size"]])
VersionNotes.Push(["BlueFisch 2.0.1", ["Pinions Aria: notes are seen as soon as they appear near the top of the screen - the note search used the shake area, which starts 25 % down, so every note had already fallen a quarter of the screen"]])
VersionNotes.Push(["BlueFisch 2.0.0", ["Fight recordings mark any moment the fight loop stood still for over 0.4 s, and what was busy then (a 1.3 s freeze was seen in a Pinions fight)"
	, "Sending a lost fight is much faster (the text is prepared with built-in replaces instead of letter by letter)"]])
VersionNotes.Push(["BlueFisch 1.9.9", ["Tray menu > Test background mode: checks whether this PC can see and control Roblox while it is behind other windows (the first step towards running BlueFisch alt-tabbed)"]])
VersionNotes.Push(["BlueFisch 1.9.8", ["Bellona's Waraxe: the dividing line between the two bars follows them instead of sitting fixed in the middle, so a bar that crosses the middle is no longer cut in half and lost"]])
VersionNotes.Push(["BlueFisch 1.9.7", ["Bellona's Waraxe: the bar's own border is no longer taken for the fish (the right bar chased its own edge across the screen)"]])
VersionNotes.Push(["BlueFisch 1.9.6", ["Fixes 1.9.4 and 1.9.5 not starting (Else with no matching If in the Bellona steering)"]])
VersionNotes.Push(["BlueFisch 1.9.5", ["Bellona's Waraxe: the on-screen bar shows two tracks, each with its own bar and fish, instead of one long bar"]])
VersionNotes.Push(["BlueFisch 1.9.4", ["Bellona's Waraxe: much less wobble - each bar is held still while the fish is in the middle half of it, single-frame misreads of the fish are ignored, and a bar touching the middle of the screen no longer reads wider than it is"]])
VersionNotes.Push(["BlueFisch 1.9.3", ["Bellona's Waraxe: each bar is now steered exactly like a normal rod's bar (same hover, braking and Kp / Kd from your profile), left click for the left bar and right click for the right"]])
VersionNotes.Push(["BlueFisch 1.9.2", ["Bellona's Waraxe: calmer steering for both bars - a wider calm zone round the fish where it only stops the bar drifting, and it brakes earlier (it used to swing side to side)"]])
VersionNotes.Push(["BlueFisch 1.9.1", ["With Send anonymised rod data on, a lost fight's recording is sent too (at most 5 a session), so fixes can be made from real fights"]])
VersionNotes.Push(["BlueFisch 1.9.0", ["A rod minigame with no catch pop-up at all (4 reads) is no longer counted or logged as a catch; 6 in a row stops the macro (e.g. stuck underwater)"
	, "Bellona's Waraxe fights are recorded too (both bars, both fish, both buttons) - in F12 reports"]])
VersionNotes.Push(["BlueFisch 1.8.9", ["Pinions Aria: a note well away from the bar is chased at full speed; the normal steering, which brakes early, only takes over once the note is close (it used to crawl towards far notes and lose them)"]])
VersionNotes.Push(["BlueFisch 1.8.8", ["Pinions Aria: the reach check counts the bar's edge, not its centre, since the bar catches a note along its whole width"]])
VersionNotes.Push(["BlueFisch 1.8.7", ["Pinions Aria: reachable notes were skipped as ""too far"" - the bar's top speed was judged from slow drifting between notes. It now uses the fastest it has really moved this fight (either way, fading slowly) and never less than a sensible minimum"]])
VersionNotes.Push(["BlueFisch 1.8.6", ["Graphics restore: the number of F10 presses is worked out before lowering and kept, Shift is let go first, and each press is held briefly so Roblox sees all of them"
	, "Graphics restore: Roblox Studio's settings file is ignored; with Roblox on Automatic it uses the level Roblox was actually running at"
	, "The panel's rod line only shows while fishing (it kept showing the last rod after stopping)"
	, "Minigame tab: the Pinions note settings also show with Special rod on Auto"
	, "Cast grades no longer count as problems in the shared data"]])
VersionNotes.Push(["BlueFisch 1.8.5", ["Cast grades are read by their cream-yellow colour only, so your name tag under them no longer garbles the text (tested on real screenshots: all four grades read)"]])
VersionNotes.Push(["BlueFisch 1.8.4", ["Perfect cast reads the game's grade after each cast (PERFECT! / Amazing!! / Great! / Good! / Meh.. / Bad) and tunes each rod's timing towards better grades"
	, "The grade says how close a cast was but not early or late, so the direction is found by trial: a small shift is tried for 4 casts and kept only if the grades get better"
	, "Cast tab and Logs > Rod tuning show each rod's Perfect rate; needs Read catch pop-ups (General)"]])
VersionNotes.Push(["BlueFisch 1.8.3", ["Perfect cast: when the white fill covers the green line it keeps the line where it was, instead of losing the bar right when it should let go"
	, "Perfect cast: the top of the fill is the median of 5 columns of the longest white run, so bright sky, snow or glare behind the bar no longer looks like fill"
	, "Each recorded cast now saves a small picture of the bar as BlueFisch saw it (Logs\Casts, included in F12 reports)"]])
VersionNotes.Push(["BlueFisch 1.8.2", ["Help improve BlueFisch is switched on: you will be asked once whether to send anonymised rod data (General > Help improve BlueFisch to change it)"]])
VersionNotes.Push(["BlueFisch 1.8.1", ["Clearer wording: General > Help improve BlueFisch > Send anonymised rod data to improve the program"]])
VersionNotes.Push(["BlueFisch 1.8.0", ["Community stats (opt-in, asked once): anonymous reports to 816 every 30 minutes of fishing and on stop - rods used, how fights end, time on the fish, problems, fish names missing from the list"
	, "General > Community stats: switch it on or off, an optional nickname, and What gets sent (opens the last report)"
	, "Nothing is sent until 816 switches the receiver on, and never without your yes"]])
VersionNotes.Push(["BlueFisch 1.7.2", ["Rod tuning page redrawn as a dashboard: steering gains on the left, time on fish on the right, with a status badge"
	, "Kp, Kd and Sd are named properly (proportional gain, derivative gain, stopping distance); hover one for what it does, its profile and tuned values and its current step"
	, "Smooth curve with a gradient fill, mean and trend; hover a fight or a cast to read it"
	, "Switching rods slides the bars from the old values to the new ones; the flicker is gone (the picture was being wiped with the window colour before every frame)"
	, "An unknown rod is matched to the rod once its name is read at the same bar width, and its tuning carries over; Perfect cast starts from what was learned while unread"
	, "Fixed: the Perfect cast chart in 1.7.1 had earlier and later swapped"]])
VersionNotes.Push(["BlueFisch 1.7.1", ["Rod tuning: one entry per rod. The old per-bar-width entries (None_w26, None_w4, ...) are folded together once"
	, "Rod tuning list shows the rod, its enchantments and fight count, most used first; Perfect cast entries are listed after the rods"
	, "Bigger, clearer chart text; the chart grows in when you pick a rod and the stat numbers count up"
	, "Buttons light up under the mouse and show a hand cursor; the Running chip pulses while fishing"
	, "Cast tab shows whether Perfect cast is learning for the rod in hand (click it for its chart)"
	, "The profile dropdown in the top bar is dark like the rest"
	, "Tuning.ini values that are damaged or out of range are ignored instead of used"
	, "Animations only play while the macro is stopped, so fishing never waits on them"]])
VersionNotes.Push(["BlueFisch 1.7.0", ["Reads your rod from the hotbar (Rod slot key) when rod fishing starts: Special rod Auto picks its mode, Normal forces a normal rod"
	, "The panel shows the rod and its mode, amber when something looks off"
	, "Self-tuning is kept per rod (by name and bar width) and uses Twiddle: adaptive steps, each change judged over 3 fights"
	, "Logs > Rod tuning: each rod's tuned values against your profile, its score over the last 40 fights, share codes"
	, "Perfect cast learns its release timing per rod from where the fill stops"
	, "The fight recorder now records every rod; rods.txt, enchants.txt and rodpresets.txt come with the launcher"
	, "Settings window: dark dropdowns, softer input borders and text"]])
VersionNotes.Push(["BlueFisch 1.6.0", ["Perfect cast recorder (fill, prediction and what happens after release) - included in F12 reports; it changes nothing about casting"]])
VersionNotes.Push(["BlueFisch 1.5.9", ["Pinions Aria: fixed the bar-glitch filter (it lasted 0.1 s instead of 1 s) and it now recognises the mirrored bar image that made the steering fight itself"
	, "Pinions Aria: the progress flash after a note is caught however it ramps up, so the bar no longer leaves the fish for far notes on a false 100 %"
	, "Pinions Aria: plans with the bar speed it actually measures (slow fish make the bar slow), so it stays on the fish instead of chasing unreachable notes"
	, "The newest 100 fight recordings are kept"]])
VersionNotes.Push(["BlueFisch 1.5.8", ["Pinions Aria: between notes the bar keeps the fish inside it but waits closer to the middle, so far notes are reachable"]])
VersionNotes.Push(["BlueFisch 1.5.7", ["F12 during a Pinions Aria fight now saves that fight too"]])
VersionNotes.Push(["BlueFisch 1.5.6", ["Pinions Aria: glitched bar readings right after a caught note are replaced by a prediction"
	, "Pinions Aria: steering looks 0.1 s ahead of the bar's momentum, so it brakes earlier and bounces less"
	, "Pinions Aria: the progress flash after each note no longer reads as 100 %"]])
VersionNotes.Push(["BlueFisch 1.5.5", ["Fight recorder for Pinions Aria (bar, fish, notes, decisions, 20 times a second) - included in F12 reports; it changes nothing about how fights are played"
	, "Catch reading ignores your Idol's catches and prefers your own line over Duplicate pop-ups"
	, "Misread mutations (""Glitcr"") snap to the list when the colours mark them as a mutation"]])
VersionNotes.Push(["BlueFisch 1.5.4", ["F3 no longer quits: it stops fishing and opens the BlueFisch window (quit from the window or the tray)"
	, "Spear prime mode stays primed after each minigame until you press F1"
	, "Auto-lower graphics puts your Roblox graphics level back when you stop"]])
VersionNotes.Push(["BlueFisch 1.5.3", ["The catch sentence is rebuilt from word positions, so a name the text reader splits off onto its own line is no longer lost (""Heavefily"" -> Heavenly Flying Pufferfish)"
	, "The weight is found even when it lands on a separate line"
	, "Word fragments (""erfish"") no longer snap to the wrong fish, and fish whose rarity colour clearly differs are ruled out"
	, "A fish no read can identify is logged as ""name not readable"" instead of a misspelling"]])
VersionNotes.Push(["BlueFisch 1.5.2", ["Fixed 1.5.1 not starting (""illegal character"" error at line 22070)"
	, "Every release is now checked for load errors before it is published"]])
VersionNotes.Push(["BlueFisch 1.5.1", ["Catch pop-ups are read up to 4 times (colour and inverted grey) and the best match with the fish list is kept"
	, "Badly misread names snap to the closest fish on the list (""Flying Puffeiilj"" -> Flying Pufferfish)"
	, "Fixed names running on into the weight (""Sky Bass at,4.6kg"")"
	, "Learns each rarity's colour on your screen from clean reads, to break close calls"]])
VersionNotes.Push(["BlueFisch 1.5", ["New Logs tab: Lifetime stats (totals, best day, by rarity, most caught, top mutations, heaviest)"
	, "All catches: every logged catch, searchable, filtered by mutation, rarity or method, sortable by column"
	, "Full lists from the Official Fisch Wiki: 1,735 fish with their rarity and 392 mutations and attributes"
	, "Stacked attributes (Shiny, Sparkling, Big, Giant...) and two-word mutations are split off the fish name"]])
VersionNotes.Push(["BlueFisch 1.4", ["Catch pop-ups are read properly: mutation, fish, weight, and the colours they are drawn in"
	, "mutations.txt and fish.txt (kept up to date by the launcher) fix misread letters and give the real rarity"
	, "Catch cards show rarity, mutation and fish each in their own colour"
	, "Catch alerts (General tab or tray): any mutation / fish / rarity, a minimum weight, then a toast, sound, Windows notification, Discord message or stop"]])
VersionNotes.Push(["BlueFisch 1.3", ["Self-tuning: each rod (recognised by its bar width) gets its own steering values that improve fight by fight"
	, "A new rod also relearns the minigame colours"
	, "Reads catch pop-ups with Windows' built-in text recognition: fish name, rarity and mutation in the catch log"
	, "Both can be switched off in General > Session & Look; tray menu > Reset learned tuning starts over"]])
VersionNotes.Push(["BlueFisch 1.2", ["Recent catches on the panel, plus catches.csv in Documents\BlueFisch\Logs"
	, "Stop after a number of minutes or catches (General tab)"
	, "Best hour this run, shown under the chart"
	, "Setup wizard on first start (also in General and the tray menu)"
	, "Toasts on the panel for switches, resets, reports and updates"
	, "Themes: Blue, Midnight, Ocean, Ember"
	, "Version and GitHub commit shown on the panel; it says when an update is ready"]])
VersionNotes.Push(["BlueFisch 1.1", ["F12 problem reports (screenshot, log and settings)"
	, "Watchdog resets rod fishing that is stuck"
	, "Restarts by itself after a crash and carries on fishing"
	, "Learns this screen's minigame colours during the first rod fight"]])
VersionNotes.Push(["BlueFisch 1.0", ["BlueFisch by 816, based on DeepFish 1.0.4 by Yato"
	, "New blue theme and an animated in-game panel instead of Windows tooltips"
	, "Switch Rod / Spear / Harpoon while running with F5 / F6 / F7"
	, "Start button starts right away - no extra hotkey press needed"
	, "Update checks against the original DeepFish are turned off"
	, "Added Spear fishing (alternating left / right clicks)"
	, "Added Harpoon Gun (red-dot auto fire, camera sweep, PULL minigame)"
	, "Camera mode now uses your rod / bag keys instead of 1 and 2"
	, "Shake mode and navigation key now auto-save"
	, "Clearing a hotkey box no longer breaks Save"
	, "Updates keep a backup of your current script"]])
VersionNotes.Push(["Version 1.0.4", ["Added Verdant Oath"
	, "Added Tryhard Rod"
	, "Fixed Noiseform"
	, "Fixed Auto Totems"]])
VersionNotes.Push(["Version 1.0.3", ["Improved Pinions Aria Tracking"]])
VersionNotes.Push(["Version 1.0.2", ["Added Splitbranch Twig"
	, "Fixed the bar giving up mid-minigame"
	, "Improved perfect casting"
	, "Improved minigame start and end detection"
	, "Improved tracking when the fish leaves the bar"
	, "Smoother overlay"
	, "Updates now install automatically"
	, "Removed Click shake mode"]])
VersionNotes.Push(["Version 1.0.1", ["Fixed Castbound"
	, "Improved Pinions Aria note tracking"]])
VersionNotes.Push(["Version 1.0.0", ["Added Remembrance Rod"
	, "Added Castbound Rod"
	, "Added MiguRod"
	, "Added Halibut Harpoon Rod"
	, "Added Color Manager"
	, "Added Auto Update"
	, "Updated FAQ"
	, "Fixed Bugs"]])
return

BuildVersionsSection:
gosub, BfVersionNotesLoad

Gui, Font, s13 Bold c%ColorText%, Segoe UI
Gui, Add, Text, x%CARDX% y120 w%CARDW% h30 HwndhC, Versions
VersionsCtrls.Push(hC)
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
Gui, Add, Text, x%CARDX% y152 w%CARDW% h18 HwndhC, What changed in each update.
VersionsCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushBG, text: ColorMutedBGR}

VerY := 180
; a note longer than a line wraps: each gets the lines it needs (about 92 characters a line), or
;   the rest of it was cut off
VerLineChars := 92
for vi, vn in VersionNotes
	{
	VerCardH := 44 + 10
	for li, ln in vn[2]
		VerCardH += 20 * Ceil((StrLen(ln) + 3) / VerLineChars)
	hC := AddPanel(CARDX, VerY, CARDW, VerCardH)
	VersionsCtrls.Push(hC)
	Gui, Font, s11 Bold cFFFFFF, Segoe UI
	VerTY := VerY + 12
	Gui, Add, Text, x%CX% y%VerTY% w%TXW% h24 HwndhC, % vn[1]
	VersionsCtrls.Push(hC)
	SpecialBrushes[hC] := {brush: hBrushCard, text: 0xFFFFFF}
	Gui, Font, s9 Norm cFFFFFF, Segoe UI
	VerLY := VerY + 44
	for li, ln in vn[2]
		{
		VerLH := 20 * Ceil((StrLen(ln) + 3) / VerLineChars)
		Gui, Add, Text, x%CX% y%VerLY% w%TXW% h%VerLH% HwndhC, % "•  " . ln
		VersionsCtrls.Push(hC)
		SpecialBrushes[hC] := {brush: hBrushCard, text: 0xFFFFFF}
		VerLY += VerLH
		}
	VerY += VerCardH + 10
	}
Gui, Font, s9 Norm c%ColorMuted%, Segoe UI

return

;====================================================================================================;

VersionsClick:
TargetSection := "Versions"
gosub, ShowSection
return

; the Request a rod fix buttons (header and sidebar): About, scrolled down to the form
ReqBtnClick:
TargetSection := "About"
gosub, ShowSection
; to the bottom, where the form is: the page's length worked out first, then scrolled the way the
;   mouse wheel scrolls (which redraws what moved)
CollectVisible()
ApplyScroll()
ScrollBy(100000)
if (hBfReqStatus)
	GuiControl, 1:Focus, BfReqRod
return

;====================================================================================================;

OpenAsphalt:
Run, https://www.youtube.com/@AsphaltCake
return

;====================================================================================================;

SidebarClick:
TargetSection := SubStr(A_GuiControl, 4)
gosub, ShowSection
return

;====================================================================================================;

ReadThisAccept:
GuiControlGet, ReadThisChk, 1:, ReadThisChk
ReadThisAccepted := ReadThisChk ? 1 : 0
IniWrite, %ReadThisAccepted%, %SettingsFile%, GUI, ReadThisAccepted
gosub, ApplyReadThisLock
if (hReadThisLockMsg)
	{
	if (ReadThisAccepted)
		rtMsg := "✔  Unlocked - you can use every tab and Start."
	else
		rtMsg := "🔒  Locked - tick the box below to unlock the other tabs and Start."
	SpecialBrushes[hReadThisLockMsg] := {brush: hBrushBG, text: ReadThisAccepted ? ColorMutedBGR : ColorRedBGR}
	GuiControl, 1:, %hReadThisLockMsg%, %rtMsg%
	}
if (ReadThisAccepted)
	{
	TargetSection := "General"
	gosub, ShowSection
	IniRead, WizDone, %SettingsFile%, Meta, WizardDone, 0
	if (WizDone != 1)
		SetTimer, WizOpen, -300
	}
return

ReadThisLockedNotice:
if (!(GuiHwnd and WinExist("ahk_id " . GuiHwnd)))
	Gui, 1:Show
TargetSection := "ReadThis"
gosub, ShowSection
msgbox, 4144, BlueFisch, Read the READ THIS page first`, then tick the box under its title to unlock Start and the other tabs.
return

ApplyReadThisLock:
for rtI, rtD in NavDefs
	{
	rtK := rtD[1]
	if (rtK = "ReadThis" or !NavHwnd.HasKey(rtK))
		continue
	GuiControl, % (ReadThisAccepted ? "1:Show" : "1:Hide"), % NavHwnd[rtK]
	GuiControl, % (ReadThisAccepted ? "1:Show" : "1:Hide"), % NavHwnd["bar" . rtK]
	}
if (hVersionsBtn)
	GuiControl, % (ReadThisAccepted ? "1:Show" : "1:Hide"), %hVersionsBtn%
return

;====================================================================================================;

MiniTabClick:
MiniTab := (A_GuiControl = "MiniTabColors") ? "Colors" : "Setup"
TargetSection := "Minigame"
gosub, ShowSection
return

;====================================================================================================;

ShowSection:

if (!ReadThisAccepted and TargetSection != "ReadThis")
	TargetSection := "ReadThis"
if (GuiHwnd)
	DllCall("SendMessage", "Ptr", GuiHwnd, "UInt", 0x000B, "Ptr", 0, "Ptr", 0)
NeedSection := TargetSection
gosub, EnsureSection

OnUtil := (TargetSection = "Utilities")
OnTotem := (TargetSection = "Totem")
OnAqua := (TargetSection = "Aquarium")
OnKeep := (TargetSection = "Keeper")
OnWeb := (TargetSection = "Webhook")
OnMini := (TargetSection = "Minigame")
OnCast := (TargetSection = "Cast")
OnSetup := (OnMini and MiniTab != "Colors")
OnColors := (OnMini and MiniTab = "Colors")
OnLogs := (TargetSection = "Logs")
SecTopEdge := (OnMini or OnLogs) ? 158 : 120

ShowList(GeneralCtrls, TargetSection = "General")
ShowList(CastCtrls, OnCast)
ShowList(NormalCastCtrls, OnCast and CastMode = "Normal")
ShowList(PerfectCastCtrls, OnCast and CastMode != "Normal")
ShowList(ShakeCtrls, TargetSection = "Shake")
ShowList(SpearCtrls, TargetSection = "Spear")
ShowList(UtilCtrls, OnUtil)
ShowList(FaqCtrls, TargetSection = "Faq")
ShowList(AboutCtrls, TargetSection = "About")
ShowList(VersionsCtrls, TargetSection = "Versions")
; ---- Logs: Lifetime stats and All catches ----
ShowList(LogsStatsCtrls, OnLogs and LogsTab = "Stats")
ShowList(LogsListCtrls, OnLogs and LogsTab = "List")
ShowList(LogsTuneCtrls, OnLogs and LogsTab = "Tune")
if (hLogsTabS)
	{
	for LgI, LgT in [[hLogsTabS, "Stats"], [hLogsTabL, "List"], [hLogsTabT, "Tune"]]
		{
		GuiControl, % (OnLogs ? "1:Show" : "1:Hide"), % LgT[1]
		SpecialBrushes[LgT[1]] := (LogsTab = LgT[2]) ? {brush: hBrushAccent, text: 0x101010} : {brush: hBrushBorder, text: ColorTextBGR}
		}
	}
if (OnLogs)
	{
	LogsAnimNext := true
	gosub, LogsRefresh
	LogsAnimNext := false
	}
if (OnCast)
	gosub, CastLearnRefresh
ShowList(ReadThisCtrls, TargetSection = "ReadThis")

; ---- Minigame: two faces, Setup and the Color Manager ----
GuiControl, % (OnMini ? "1:Show" : "1:Hide"), MiniTabSetup
GuiControl, % (OnMini ? "1:Show" : "1:Hide"), MiniTabColors
if (OnSetup)
	LayoutMinigame()
for nm, b in MgBlocks
	{
	MgOn := (OnSetup and MgVisible.HasKey(nm))
	GuiControl, % (MgOn ? "1:Show" : "1:Hide"), % b.card
	ShowList(b.ctrls, MgOn)
	}
ShowList(CMCtrls, OnColors)
if (OnColors)
	gosub, CMRefresh
if (MiniTabSetupH)
	{
	if (OnColors)
		{
		SpecialBrushes[MiniTabSetupH] := {brush: hBrushBorder, text: ColorTextBGR}
		SpecialBrushes[MiniTabColorsH] := {brush: hBrushAccent, text: 0x101010}
		}
	else
		{
		SpecialBrushes[MiniTabSetupH] := {brush: hBrushAccent, text: 0x101010}
		SpecialBrushes[MiniTabColorsH] := {brush: hBrushBorder, text: ColorTextBGR}
		}
	}

; ---- Totem ----
ShowList(TotemCtrls, OnTotem)
if (OnTotem and !TotemAuto)
	ShowList(TotemBodyCtrls, false)
gosub, RefreshTotemKeys
if (OnTotem)
	SetTimer, TotemStatusTick, 1000
else
	SetTimer, TotemStatusTick, Off

; ---- Keeperbound ----
ShowList(KeeperCtrls, OnKeep)
if (OnKeep and !KeeperAuto)
	ShowList(KeeperBodyCtrls, false)
if (OnKeep)
	{
	gosub, KeeperRefreshSpots
	gosub, KeeperStatusTick
	SetTimer, KeeperStatusTick, 1000
	}
else
	SetTimer, KeeperStatusTick, Off

; ---- Aquarium ----
ShowList(AquariumCtrls, OnAqua)
if (OnAqua and !AquariumAuto)
	ShowList(AquariumBodyCtrls, false)
if (OnAqua)
	{
	gosub, AquariumStatusTick
	SetTimer, AquariumStatusTick, 1000
	}
else
	SetTimer, AquariumStatusTick, Off

; ---- Webhook ----
ShowList(WebhookCtrls, OnWeb)
if (OnWeb and !WebhookOn)
	ShowList(WebhookBodyCtrls, false)

if (TargetSection = "Faq" and hFaqBox)
	{
	SendMessage, 0xB1, 0, 0, , ahk_id %hFaqBox%
	SendMessage, 0xB7, 0, 0, , ahk_id %hFaqBox%
	}

GuiControl, 1:, UtilTotemOn, % (TotemAuto ? 1 : 0)
GuiControl, 1:, UtilAquariumOn, % (AquariumAuto ? 1 : 0)
GuiControl, 1:, UtilKeeperOn, % (KeeperAuto ? 1 : 0)
GuiControl, 1:, UtilWebhookOn, % (WebhookOn ? 1 : 0)

; ---- sidebar highlight (the two add-on pages keep Utilities lit) ----
NavActive := TargetSection
if (NavActive = "Totem" or NavActive = "Webhook" or NavActive = "Aquarium" or NavActive = "Keeper")
	NavActive := "Utilities"
for i, d in NavDefs
	{
	nk := d[1]
	hv := NavHwnd[nk]
	hb := NavHwnd["bar" . nk]
	if (nk = NavActive)
		{
		SpecialBrushes[hv] := {brush: hBrushBG, text: (nk = "ReadThis") ? ColorRedBGR : ColorAccentBGR}
		SpecialBrushes[hb] := {brush: hBrushAccent, text: ColorAccentBGR}
		}
	else
		{
		SpecialBrushes[hv] := {brush: hBrushPanel, text: (nk = "ReadThis") ? ColorRedBGR : ColorTextBGR}
		SpecialBrushes[hb] := {brush: hBrushPanel, text: ColorTextBGR}
		}
	}
gosub, ApplyReadThisLock

CollectVisible()
ApplyScroll()
if (GuiHwnd)
	DllCall("SendMessage", "Ptr", GuiHwnd, "UInt", 0x000B, "Ptr", 1, "Ptr", 0)
gosub, RepaintGui

return

;====================================================================================================;

DetTestToggle:
if (DetTesting)
	{
	DetTesting := false
	SetTimer, DetTestTick, Off
	GuiControl, 1:, DetTestBtn, ▶  Test detection
	GuiControl, 1:, DetTestOut, Test stopped.
	Loop, 20
		Tip(A_Index, "")
	return
	}
if (MacroRunning)
	{
	GuiControl, 1:, DetTestOut, Stop the macro first - the test needs the capture to itself.
	return
	}
DetTesting := true
Loop, 20
	Tip(A_Index, "")
GuiControl, 1:, DetTestBtn, ⏹  Stop test
SetTimer, DetTestTick, 250
return

DetTestTick:
if (!DetTesting or TargetSection != "Minigame" or MacroRunning)
	{
	DetTesting := false
	SetTimer, DetTestTick, Off
	GuiControl, 1:, DetTestBtn, ▶  Test detection
	Loop, 20
		Tip(A_Index, "")
	return
	}
gosub, ResolveRoblox
if (!RobloxHwnd)
	{
	GuiControl, 1:, DetTestOut, Roblox is not open.
	return
	}
gosub, Calculations
gosub, CaptureFishBar
DetC := MgDetect()
DetTxt := "Bar " . (MgSawBar ? "✔" : "✘")
DetTxt .= "    Fish line " . (MgSawFish ? "✔" : "✘")
DetTxt .= "    Arrow " . ((MgSawArrow or FindArrowX() >= 0) ? "✔" : "✘")
DetTxt .= "    →  " . DetC . "%"
if (DetC >= 90)
	DetTxt .= "  solid"
else if (DetC >= 55)
	DetTxt .= "  usable"
else if (DetC > 0)
	DetTxt .= "  weak - re-pick colors"
else
	DetTxt .= "  nothing seen"
GuiControl, 1:, DetTestOut, %DetTxt%
return

;====================================================================================================;

RefreshControlModes:
if (SpecialRod = "Noiseform")
	CmList := "Precision"
else
if (SpecialRod = "Darkheart" or SpecialRod = "Pinions Aria" or SpecialRod = "Lullaby"
	or SpecialRod = "Castbound")
	CmList := "Lines"
else if (SpecialRod = "Remembrance")
	CmList := "Lines|Precision"
else if (SpecialRod = "MiguRod" or SpecialRod = "Halibut Harpoon" or SpecialRod = "Tryhard Rod")
	CmList := "Precision"
else if (SpecialRod = "Requiem" or SpecialRod = "Bellona's Waraxe" or SpecialRod = "Dreambreaker"
	or SpecialRod = "Verdant Oath")
	CmList := "Lines|Precision"
else
	CmList := "Manual|Precision|Lines"
if (!InStr("|" . CmList . "|", "|" . ControlMode . "|"))
	{
	sp := InStr(CmList, "|")
	ControlMode := sp ? SubStr(CmList, 1, sp - 1) : CmList
	}
if (ControlModeDdl)
	{
	GuiControl, 1:, ControlMode, % "|" . CmList
	GuiControl, 1:ChooseString, ControlMode, %ControlMode%
	}
return

;====================================================================================================;

AstraMigrateColours:
if (SpecialRod = "Astraenus Serenade")
	{
	SpecialRod := "None"
	ControlMode := "Precision"
	if ((FishColor = "0x434B5B" and BarLeftColor = "0xF1F1F1" and BarRightColor = "0xF1F1F1")
		or (FishColor = "0x8C7A7E" and BarLeftColor = "0xCCC19A" and BarRightColor = "0x845AC0"))
		{
		FishColor := "0x98816E"
		FishBarColorTolerance := 20
		BarLeftColor := "0xD8C55B"
		BarRightColor := "0x9E59FF"
		BarColorTolerance := 10
		}
	}
return

ApplyVerdantOathPreset:
FishColor := "0x434B5B"
BarLeftColor := "0x67512C"
BarRightColor := "0x65502D"
ArrowColor := "0x848587"
BarColorTolerance := 3
FishBarColorTolerance := 12
ArrowColorTolerance := 0
GuiControl, 1:, FishColor, %FishColor%
GuiControl, 1:, BarLeftColor, %BarLeftColor%
GuiControl, 1:, BarRightColor, %BarRightColor%
GuiControl, 1:, ArrowColor, %ArrowColor%
GuiControl, 1:, BarColorTolerance, %BarColorTolerance%
GuiControl, 1:, FishBarColorTolerance, %FishBarColorTolerance%
GuiControl, 1:, ArrowColorTolerance, %ArrowColorTolerance%
gosub, RefreshSwatches
return

ApplyNoRodPreset:
NoRodSets := [ ["0x0C4125","0x33A95F"]                                                  ; Noiseform
	, ["0x0D0B0B","0x5D52A8"]                                                           ; Halibut Harpoon
	, ["0x434B5B","0x67512C"]                                                           ; Verdant Oath
	, ["0xFFFFFF","0x474747"], ["0xFFFFFF","0xB5B5B5"]                                  ; Remembrance
	, ["0xF9D9D4,0xFAD6CE,0xF9D4C7,0xF9D2C4,0xF8D0B7","0xE9B681,0xE0A66F,0xD1935B"] ]   ; MiguRod
NoRodHit := false
for i, s in NoRodSets
	{
	if (FishColor = s[1] and BarLeftColor = s[2] and (s.Length() < 3 or BarColorTolerance = s[3]))
		NoRodHit := true
	}
if (!NoRodHit)
	return
for i, f in ProfileFields
	{
	if (f[2] != "FishColor" and f[2] != "BarLeftColor" and f[2] != "BarRightColor" and f[2] != "ArrowColor"
		and f[2] != "BarColorTolerance" and f[2] != "FishBarColorTolerance")
		continue
	NoRodKey := f[2]
	%NoRodKey% := f[3]
	if (!NoRodQuiet)
		GuiControl, 1:, %NoRodKey%, % f[3]
	}
if (!NoRodQuiet)
	gosub, RefreshSwatches
return

ApplyHalibutPreset:
FishColor := "0x0D0B0B"
BarLeftColor := "0x5D52A8"
BarRightColor := "0x5D52A8"
ArrowColor := "0x413A76"
BarColorTolerance := 3
FishBarColorTolerance := 3
ArrowColorTolerance := 3
GuiControl, 1:, FishColor, %FishColor%
GuiControl, 1:, BarLeftColor, %BarLeftColor%
GuiControl, 1:, BarRightColor, %BarRightColor%
GuiControl, 1:, ArrowColor, %ArrowColor%
GuiControl, 1:, BarColorTolerance, %BarColorTolerance%
GuiControl, 1:, FishBarColorTolerance, %FishBarColorTolerance%
GuiControl, 1:, ArrowColorTolerance, %ArrowColorTolerance%
gosub, RefreshSwatches
return

ApplyRemembrancePreset:
if (RemembranceMode = "Departed")
	{
	BarLeftColor := "0x474747"
	BarRightColor := "0x474747"
	BarColorTolerance := 8
	}
else
	{
	BarLeftColor := "0xB5B5B5"
	BarRightColor := "0xB5B5B5"
	BarColorTolerance := 10
	}
FishColor := "0xFFFFFF"
FishBarColorTolerance := 10
GuiControl, 1:, BarLeftColor, %BarLeftColor%
GuiControl, 1:, BarRightColor, %BarRightColor%
GuiControl, 1:, BarColorTolerance, %BarColorTolerance%
GuiControl, 1:, FishColor, %FishColor%
GuiControl, 1:, FishBarColorTolerance, %FishBarColorTolerance%
gosub, RefreshSwatches
return

ApplyMiguRodPreset:
BarLeftColor := "0xE9B681,0xE0A66F,0xD1935B"
BarRightColor := "0xE9B681,0xE0A66F,0xD1935B"
BarColorTolerance := 14
FishColor := "0xF9D9D4,0xFAD6CE,0xF9D4C7,0xF9D2C4,0xF8D0B7"
FishBarColorTolerance := 10
GuiControl, 1:, BarLeftColor, %BarLeftColor%
GuiControl, 1:, BarRightColor, %BarRightColor%
GuiControl, 1:, BarColorTolerance, %BarColorTolerance%
GuiControl, 1:, FishColor, %FishColor%
GuiControl, 1:, FishBarColorTolerance, %FishBarColorTolerance%
gosub, RefreshSwatches
return

RemembranceModeChanged:
GuiControlGet, RemembranceMode, 1:, RemembranceMode
gosub, ApplyRemembrancePreset
gosub, QueueAutoSave
return

ApplyNoiseformPreset:
FishColor := "0x0C4125"
BarLeftColor := "0x33A95F"
BarRightColor := "0x2C894D"
ArrowColor := "0x000000"
BarColorTolerance := 3
FishBarColorTolerance := 5
ArrowColorTolerance := 0
Kp := 0.3
Kd := 0.3
VelocitySmoothing := 0.5
StoppingDistanceMultiplier := 5.0
GuiControl, 1:, FishColor, %FishColor%
GuiControl, 1:, BarLeftColor, %BarLeftColor%
GuiControl, 1:, BarRightColor, %BarRightColor%
GuiControl, 1:, ArrowColor, %ArrowColor%
GuiControl, 1:, BarColorTolerance, %BarColorTolerance%
GuiControl, 1:, FishBarColorTolerance, %FishBarColorTolerance%
GuiControl, 1:, ArrowColorTolerance, %ArrowColorTolerance%
GuiControl, 1:, Kp, %Kp%
GuiControl, 1:, Kd, %Kd%
GuiControl, 1:, VelocitySmoothing, %VelocitySmoothing%
GuiControl, 1:, StoppingDistanceMultiplier, %StoppingDistanceMultiplier%
gosub, RefreshSwatches
return

SpecialRodChanged:
GuiControlGet, SpecialRod, 1:, SpecialRod
if (SpecialRod = "Requiem" or SpecialRod = "Darkheart" or SpecialRod = "Lullaby"
	or SpecialRod = "Verdant Oath")
	ControlMode := "Lines"
if (SpecialRod = "Remembrance")
	ControlMode := "Lines"
if (SpecialRod = "MiguRod" or SpecialRod = "Halibut Harpoon" or SpecialRod = "Tryhard Rod")
	ControlMode := "Precision"
if (SpecialRod = "Halibut Harpoon")
	gosub, ApplyHalibutPreset
; Normal behaves like the old None; Auto keeps your colours (the rod is read when fishing starts)
if (SpecialRod = "None" or SpecialRod = "Normal" or SpecialRod = "Splitbranch Twig")
	gosub, ApplyNoRodPreset
if (SpecialRod = "Noiseform")
	gosub, ApplyNoiseformPreset
if (SpecialRod = "Remembrance")
	gosub, ApplyRemembrancePreset
if (SpecialRod = "MiguRod")
	gosub, ApplyMiguRodPreset
if (SpecialRod = "Verdant Oath")
	gosub, ApplyVerdantOathPreset
gosub, RefreshControlModes
if (BfRodApplied)
	{
	BfRodApplied := false
	BfRodNeedDetect := true
	}
TargetSection := "Minigame"
gosub, ShowSection
gosub, QueueAutoSave
return

;====================================================================================================;

ControlModeChanged:
GuiControlGet, ControlMode, , ControlMode
TargetSection := "Minigame"
gosub, ShowSection
gosub, QueueAutoSave
return

;====================================================================================================;

RefreshProfileList:

ProfileNames := "|"
Loop, Files, %ProfilesDir%\*.ini
	{
	SplitPath, A_LoopFileName, , , , NameNoExt
	ProfileNames .= NameNoExt . "|"
	}
GuiControl, 1:, ProfileSelect, %ProfileNames%
GuiControl, 1:ChooseString, ProfileSelect, %ActiveProfile%

return

;====================================================================================================;


;====================================================================================================;
;====================================================================================================;

MgCopyCode:

Gui, 1:Submit, NoHide
gosub, BfRodResubmit
MgShareBad := ""
MgShareOut := "DF1;" . MgShareSig()
for MgShareI, MgShareF in MgShareFields()
	{
	MgShareK := MgShareF[2]
	MgShareV := %MgShareK%
	if (InStr(MgShareV, ";"))
		MgShareBad .= MgShareK . "`n"
	MgShareOut .= ";" . MgShareV
	}
if (MgShareBad != "")
	{
	msgbox, 4144, BlueFisch, A settings code cannot hold a semicolon, and these fields contain one:`n`n%MgShareBad%`nTake the semicolons out, then copy again.
	return
	}
MgShareOut .= ";" . MgShareHash(MgShareOut)
clipboard := MgShareOut
MgCodeCue("✅ Code copied to clipboard")
settimer, MgShareStatusClear, -4000
return

;====================================================================================================;

MgCodeBoxChanged:
GuiControlGet, MgShareIn, 1:, MgCodeBox
MgCodeBoxLen := StrLen(MgShareIn)
MgCodeBoxJump := MgCodeBoxLen - MgCodeBoxPrevLen
MgCodeBoxPrevLen := MgCodeBoxLen
if (MgCodeBoxLen = 0 or MgCodeBoxJump < 10)
	return
gosub, MgApplyCode
MgCodeBoxPrevLen := 0
GuiControl, 1:, MgCodeBox,
return

;====================================================================================================;

MgApplyCode:

MgShareIn := StrReplace(MgShareIn, "`r", "")
MgShareIn := StrReplace(MgShareIn, "`n", "")
MgShareIn := StrReplace(MgShareIn, "`t", "")
MgShareIn := Trim(MgShareIn)
MgShareFlds := MgShareFields()
MgShareParts := StrSplit(MgShareIn, ";")
MgShareErr := ""
if (MgShareIn = "")
	MgShareErr := "That box is empty. Copy a settings code first, then paste it into the box."
else if (MgShareParts.MaxIndex() < 3 or MgShareParts[1] != "DF1")
	MgShareErr := "That is not a DeepFish settings code. A code starts with DF1 and is one long line of text."
else if (MgShareParts.MaxIndex() != MgShareFlds.MaxIndex() + 3 or MgShareParts[2] != MgShareSig())
	MgShareErr := "That code was made by a different version of DeepFish, so it cannot be read safely. Ask for a code from someone on this version."
else
	{
	MgShareChk := MgShareParts[MgShareParts.MaxIndex()]
	MgShareBody := SubStr(MgShareIn, 1, StrLen(MgShareIn) - StrLen(MgShareChk) - 1)
	if (MgShareChk != MgShareHash(MgShareBody))
		MgShareErr := "That code is damaged or was cut short. Copy the whole thing again and make sure nothing is missing."
	}

if (MgShareErr = "")
	{
	MgShareBad := ""
	for MgShareI, MgShareF in MgShareFlds
		{
		MgShareV := MgShareParts[MgShareI + 2]
		if (!ProfFieldOk(MgShareF[4], MgShareV))
			MgShareBad .= MgShareF[2] . "`n"
		MgShareNew%MgShareI% := MgShareV
		}
	if (MgShareBad != "")
		MgShareErr := "That code holds values this version does not accept, so nothing was changed:`n`n" . MgShareBad
	}

if (MgShareErr != "")
	{
	msgbox, 4144, BlueFisch, %MgShareErr%
	return
	}

for MgShareI, MgShareF in MgShareFlds
	{
	MgShareK := MgShareF[2]
	%MgShareK% := MgShareNew%MgShareI%
	}

gosub, AstraMigrateColours
gosub, RefreshGuiFields
gosub, RefreshControlModes
gosub, CMRefresh
gosub, ShowSection
gosub, SaveSettings
MgCodeCue("✅ Code applied and saved")
settimer, MgShareStatusClear, -5000
return

;====================================================================================================;

MgShareStatusClear:
MgCodeCue("Paste minigame code here")
return

;====================================================================================================;

MgRestoreDefaults:
MgDefAlso := {FishBarColorTolerance: 1, PerfectGreenColor: 1, PerfectWhiteColor: 1}
for i, f in ProfileFields
	{
	if (f[1] != "Minigame" and !MgDefAlso.HasKey(f[2]))
		continue
	key := f[2]
	%key% := f[3]
	}
gosub, RefreshGuiFields
gosub, RefreshControlModes
gosub, CMRefresh
gosub, ShowSection
gosub, SaveSettings
return

;====================================================================================================;

RefreshGuiFields:

for i, f in ProfileFields
	{
	key := f[2]
	type := f[4]
	val := %key%
	if (type = "bool")
		{
		chkval := val ? 1 : 0
		GuiControl, 1:, %key%, %chkval%
		}
	else if (type = "shakemode" or type = "controlmode" or type = "castmode" or type = "specialrod"
		or type = "remembrancemode" or type = "method" or type = "firemode")
		{
		GuiControl, 1:ChooseString, %key%, %val%
		}
	else
		GuiControl, 1:, %key%, %val%
	}

gosub, RefreshSwatches
gosub, RefreshCameraLock

if (TargetSection != "")
	{
	gosub, ApplyCastModeLocks
	gosub, ShowSection
	}

return

;====================================================================================================;

SaveSettings:

Gui, Submit, NoHide

BadFields := ""
for i, f in ProfileFields
	{
	var := f[2]
	type := f[4]
	if (type = "num")
		{
		val := %var%
		if val is not number
			BadFields .= var . "`n"
		}
	}
if (BadFields != "")
	{
	gosub, BfRodResubmit
	msgbox, 4144, BlueFisch, One or more fields contain an invalid number and were not saved:`n`n%BadFields%
	return
	}

FileCopy, %ActiveProfileFile%, %ActiveProfileFile%.bak, 1

for i, f in ProfileFields
	{
	sec := f[1]
	key := f[2]
	type := f[4]
	val := %key%
	if (type = "bool")
		val := val ? "true" : "false"
	DstFile := (sec = "Aquarium" or sec = "Keeper" or (TotemGlobal and sec = "Totem")) ? SettingsFile : ActiveProfileFile
	IniWrite, %val%, %DstFile%, %sec%, %key%
	}

HotkeyState := HotkeysArmed ? "On" : "Off"
if (StartStopKeyCtrl != "" and StartStopKeyCtrl != StartStopKey)
	{
	BfHotkey(StartStopKey, "", "Off")
	StartStopKey := StartStopKeyCtrl
	BfHotkey(StartStopKey, "HotkeyToggle", HotkeyState)
	}
if (ReloadKeyCtrl != "" and ReloadKeyCtrl != ReloadKey)
	{
	BfHotkey(ReloadKey, "", "Off")
	ReloadKey := ReloadKeyCtrl
	BfHotkey(ReloadKey, "HotkeyReload", HotkeyState)
	}
if (ExitKeyCtrl != "" and ExitKeyCtrl != ExitKey)
	{
	BfHotkey(ExitKey, "", "Off")
	ExitKey := ExitKeyCtrl
	BfHotkey(ExitKey, "HotkeyExit", HotkeyState)
	}
IniWrite, %WebhookURL%, %SettingsFile%, Webhook, URL
WhVal := WebhookOn ? 1 : 0
IniWrite, %WhVal%, %SettingsFile%, Webhook, Enabled
WhVal := WebhookShot ? 1 : 0
IniWrite, %WhVal%, %SettingsFile%, Webhook, Screenshot
IniWrite, %WebhookSummaryMin%, %SettingsFile%, Webhook, SummaryMinutes
IniWrite, %WebhookStallMin%, %SettingsFile%, Webhook, StallMinutes
WhVal := WebhookOnCatch ? 1 : 0
IniWrite, %WhVal%, %SettingsFile%, Webhook, OnCatch
WhVal := WebhookOnAlert ? 1 : 0
IniWrite, %WhVal%, %SettingsFile%, Webhook, OnAlert
IniWrite, %StartStopKey%, %SettingsFile%, Hotkeys, StartStop
IniWrite, %ReloadKey%, %SettingsFile%, Hotkeys, Reload
IniWrite, %ExitKey%, %SettingsFile%, Hotkeys, Exit
gosub, BfRodResubmit

GuiControl, 1:, SaveStatusText, ✅ Saved
settimer, RestoreSaveButton, -1500
return

RestoreSaveButton:
GuiControl, 1:, SaveStatusText, 💾 Save

return

;====================================================================================================;

ProfileSelect:

GuiControlGet, NewProfileChoice, 1:, ProfileSelect
if (NewProfileChoice = "" or NewProfileChoice = ActiveProfile)
	return
ActiveProfile := NewProfileChoice
ActiveProfileFile := ProfilesDir . "\" . ActiveProfile . ".ini"
IniWrite, %ActiveProfile%, %SettingsFile%, Profiles, ActiveProfile
gosub, LoadActiveProfile
gosub, RefreshGuiFields
gosub, BfRodResubmit
return

;====================================================================================================;

ProfileNew:

Gui, 1:-AlwaysOnTop
InputBox, NewProfileName, New Profile, Enter a name for the new profile:, , 300, 130
if (GuiAlwaysOnTop)
	Gui, 1:+AlwaysOnTop
if ErrorLevel
	return
NewProfileName := Trim(NewProfileName)
if (NewProfileName = "")
	return
if RegExMatch(NewProfileName, "[\\/:*?""<>|]")
	{
	msgbox, 4144, BlueFisch, Profile names can't contain \ / : * ? " < > |
	return
	}
NewProfileFile := ProfilesDir . "\" . NewProfileName . ".ini"
if FileExist(NewProfileFile)
	{
	msgbox, 4144, BlueFisch, A profile named "%NewProfileName%" already exists.
	return
	}
for i, f in ProfileFields
	{
	sec := f[1]
	key := f[2]
	def := f[3]
	IniWrite, %def%, %NewProfileFile%, %sec%, %key%
	}
ActiveProfile := NewProfileName
ActiveProfileFile := NewProfileFile
IniWrite, %ActiveProfile%, %SettingsFile%, Profiles, ActiveProfile
gosub, LoadActiveProfile
gosub, RefreshProfileList
gosub, RefreshGuiFields

return

;====================================================================================================;

ProfileDuplicate:

Gui, 1:-AlwaysOnTop
InputBox, NewProfileName, Duplicate Profile, Enter a name for the copy of "%ActiveProfile%":, , 320, 130
if (GuiAlwaysOnTop)
	Gui, 1:+AlwaysOnTop
if ErrorLevel
	return
NewProfileName := Trim(NewProfileName)
if (NewProfileName = "")
	return
if RegExMatch(NewProfileName, "[\\/:*?""<>|]")
	{
	msgbox, 4144, BlueFisch, Profile names can't contain \ / : * ? " < > |
	return
	}
NewProfileFile := ProfilesDir . "\" . NewProfileName . ".ini"
if FileExist(NewProfileFile)
	{
	msgbox, 4144, BlueFisch, A profile named "%NewProfileName%" already exists.
	return
	}
FileCopy, %ActiveProfileFile%, %NewProfileFile%
ActiveProfile := NewProfileName
ActiveProfileFile := NewProfileFile
IniWrite, %ActiveProfile%, %SettingsFile%, Profiles, ActiveProfile
gosub, LoadActiveProfile
gosub, RefreshProfileList
gosub, RefreshGuiFields

return

;====================================================================================================;

ProfileDelete:

ProfileCount := 0
Loop, Files, %ProfilesDir%\*.ini
	ProfileCount++
if (ActiveProfile = "Default")
	{
	msgbox, 4144, BlueFisch, The Default profile can't be deleted.
	return
	}
if (ProfileCount <= 1)
	{
	msgbox, 4144, BlueFisch, You can't delete the only remaining profile.
	return
	}
MsgBox, 4100, BlueFisch, Delete profile "%ActiveProfile%"? This can't be undone.
IfMsgBox, No
	return
FileDelete, %ActiveProfileFile%
ActiveProfile := "Default"
ActiveProfileFile := DefaultProfileFile
IniWrite, %ActiveProfile%, %SettingsFile%, Profiles, ActiveProfile
gosub, LoadActiveProfile
gosub, RefreshProfileList
gosub, RefreshGuiFields

return

;====================================================================================================;


;----------------------------------------------------------------------------------------------------
;----------------------------------------------------------------------------------------------------

ColNorm(v) {
	t := Trim(v)
	if (t = "")
		return -1
	hadPrefix := false
	if (SubStr(t, 1, 1) = "#")
		{
		t := SubStr(t, 2)
		hadPrefix := true
		}
	else if (SubStr(t, 1, 2) = "0x" or SubStr(t, 1, 2) = "0X")
		{
		t := SubStr(t, 3)
		hadPrefix := true
		}
	if (RegExMatch(t, "^[0-9a-fA-F]{6}$"))
		{
		hv := "0x" . t
		return hv + 0
		}
	if (!hadPrefix and RegExMatch(t, "^[0-9]{1,8}$") and (t + 0) <= 0xFFFFFF)
		return t + 0        
	return -1
}

ColListToArray(str) {
	arr := []
	Loop, Parse, str, `,;| , %A_Space%%A_Tab%
		{
		cn := ColNorm(A_LoopField)
		if (cn >= 0)
			arr.Push(cn)
		}
	return arr
}

ColArrayToList(arr) {
	out := ""
	for i, v in arr
		out .= (out = "" ? "" : ", ") . Format("0x{:06X}", v)
	return out
}

; a colour within 24 per channel of one of the bar's colours
BfNearBarCol(px) {
	global BarLeftColor, BarRightColor
	return ColorListHitPx(ColorListParse(BarLeftColor . "," . BarRightColor), px, 24)
}

; Fish line colours that are really the bar's own colours (learned while the fish line was hidden
;   behind the bar) make the macro read the edge of its own bar as the fish: it follows that
;   phantom and lets the real fish swim off. Dropped at the start of every fight.
BfFishColClean() {
	global FishColor, BfThal, BfNormCol
	if (BfThal or BfNormCol)
		return
	arr := ColListToArray(FishColor), keep := [], gone := ""
	for i, v in arr
		{
		if (arr.MaxIndex() > 1 and BfNearBarCol(v))
			gone .= Format(" 0x{:06X}", v)
		else
			keep.Push(v)
		}
	if (gone = "" or !keep.MaxIndex())
		return
	CMStore("FishColor", ColArrayToList(keep))
	BfLog("Fish line colours that matched the bar removed:" . gone)
}

ColListAdd(str, hex) {
	arr := ColListToArray(str)
	cn := ColNorm(hex)
	if (cn < 0)
		return ColArrayToList(arr)
	for i, v in arr
		{
		if (v = cn)
			return ColArrayToList(arr)
		}
	if (arr.MaxIndex() >= 9)
		return ColArrayToList(arr)
	arr.Push(cn)
	return ColArrayToList(arr)
}

ColListRemoveAt(str, idx) {
	arr := ColListToArray(str)
	if (idx < 1 or idx > arr.MaxIndex())
		return ColArrayToList(arr)
	arr.RemoveAt(idx)
	return ColArrayToList(arr)
}

CMStore(key, val) {
	global
	%key% := val
	CMSec := CMTargetSection[key]
	IniWrite, %val%, %ActiveProfileFile%, %CMSec%, %key%
	GuiControl, 1:, %key%, %val%
	gosub, RefreshSwatches
}

;----------------------------------------------------------------------------------------------------
;----------------------------------------------------------------------------------------------------

BuildColorManagerSection:

CMRowSw := []
CMRowTx := []
CMRowBt := []
CMNavH := {}

; ---- left: which color ----
hC := AddPanel(CARDX, 162, 218, 356)
CMCtrls.Push(hC)

Gui, Font, s8 Bold c%ColorMuted%, Segoe UI
Gui, Add, Text, x204 y174 w186 h16 HwndhC, COLOR
CMCtrls.Push(hC)
Gui, Font, s9 Norm c%ColorText%, Segoe UI

CMy := 196
for i, k in CMTargetKeys
	{
	lb := CMTargetLabel[k]
	Gui, Add, Text, x196 y%CMy% w202 h28 +0x200 vCMNav%i% gCMNavClick HwndhCMN, %lb%
	CMCtrls.Push(hCMN)
	CMNavH[k] := hCMN
	CMy += 30
	}

Gui, Font, s9 Bold c%ColorAccent%, Segoe UI
Gui, Add, Text, x204 y414 w186 h28 Center +0x100 +0x200 gCMPickAdd HwndhC, 🎯  Pick from screen  (F9)
CMCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorAccentBGR}
RoundCtrl(hC, 186, 28, 7)
Gui, Font, s9 Norm c%ColorText%, Segoe UI
Gui, Add, Text, x204 y446 w186 h28 Center +0x100 +0x200 gCMTypeAdd HwndhC, ＋  Type a hex value
CMCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorTextBGR}
RoundCtrl(hC, 186, 28, 7)
Gui, Font, s9 Norm c%ColorRed%, Segoe UI
Gui, Add, Text, x204 y478 w186 h28 Center +0x100 +0x200 gCMClearAll HwndhC, Clear this list
CMCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorRedBGR}
RoundCtrl(hC, 186, 28, 7)

; ---- right: the list ----
hC := AddPanel(418, 162, 326, 356)
CMCtrls.Push(hC)

Gui, Font, s11 Bold c%ColorAccent%, Segoe UI
Gui, Add, Text, x434 y176 w294 h22 vCMTitle HwndhC, Fish line
CMCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorAccentBGR}
Gui, Font, s9 Norm cFFFFFF, Segoe UI
Gui, Add, Text, x434 y200 w294 h56 vCMHint HwndhC,
CMCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: 0xFFFFFF}

Gui, Font, s9 Norm c%ColorText%, Segoe UI
CMy := 262
Loop, %CMRowMax%
	{
	ri := A_Index
	Gui, Add, Progress, x434 y%CMy% w40 h22 vCMSw%ri% HwndhCMS Background202020, 0
	CMCtrls.Push(hCMS)
	CMRowSw.Push(hCMS)
	Gui, Add, Text, x482 y%CMy% w160 h22 +0x200 vCMHex%ri% HwndhCMT, --
	CMCtrls.Push(hCMT)
	SpecialBrushes[hCMT] := {brush: hBrushCard, text: 0xFFFFFF}
	CMRowTx.Push(hCMT)
	Gui, Add, Text, x656 y%CMy% w26 h22 Center +0x100 +0x200 vCMDel%ri% gCMRowDelete HwndhCMB, ✕
	CMCtrls.Push(hCMB)
	SpecialBrushes[hCMB] := {brush: hBrushCard, text: ColorRedBGR}
	CMRowBt.Push(hCMB)
	CMy += 24
	}

Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
Gui, Add, Text, x434 y264 w294 h60 vCMEmpty HwndhC, Nothing picked for this one yet.`n`nUse "Pick from screen" and click the color in game.
CMCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorMutedBGR}

Gui, Font, s9 Norm c%ColorAccent%, Segoe UI
Gui, Add, Text, x434 y482 w294 h26 Center +0x100 +0x200 vCMCopyBtn gCMCopyBar HwndhC, ⇄  Copy to the other end
CMCtrls.Push(hC)
SpecialBrushes[hC] := {brush: hBrushCard, text: ColorAccentBGR}
RoundCtrl(hC, 294, 26, 7)

Gui, Font, s9 Norm c%ColorMuted%, Segoe UI
return

CMCopyBar:
if (CMSel = "BarLeftColor")
	CMStore("BarRightColor", BarLeftColor)
else if (CMSel = "BarRightColor")
	CMStore("BarLeftColor", BarRightColor)
gosub, ShowSection
return

;====================================================================================================;

CMNavClick:
CMIdx := SubStr(A_GuiControl, 6)
if (CMIdx >= 1 and CMIdx <= CMTargetKeys.MaxIndex())
	CMSel := CMTargetKeys[CMIdx]
gosub, CMRefresh
gosub, RepaintGui
return

CMRefresh:
if (!CMNavH)
	return
if (CMTargetSection[CMSel] = "Spear")
	CMSel := CMTargetKeys[1]
for i, k in CMTargetKeys
	{
	h := CMNavH[k]
	if (k = CMSel)
		SpecialBrushes[h] := {brush: hBrushBG, text: ColorAccentBGR}
	else
		SpecialBrushes[h] := {brush: hBrushCard, text: ColorTextBGR}
	CMCnt := ColCount(%k%)
	GuiControl, 1:, CMNav%i%, % (k = CMSel ? "  ▸ " : "     ") . CMTargetLabel[k]
		. (CMCnt ? "      " . CMCnt : "      not set")
	}
GuiControl, 1:, CMTitle, % CMTargetLabel[CMSel]
GuiControl, 1:, CMHint, % CMTargetHint[CMSel]
if (CMSel = "BarLeftColor")
	{
	GuiControl, 1:, CMCopyBtn, ⇄  Copy this list to Bar - right end
	GuiControl, 1:Show, CMCopyBtn
	}
else if (CMSel = "BarRightColor")
	{
	GuiControl, 1:, CMCopyBtn, ⇄  Copy this list to Bar - left end
	GuiControl, 1:Show, CMCopyBtn
	}
else
	GuiControl, 1:Hide, CMCopyBtn
CMList := ColListToArray(%CMSel%)
CMn := CMList.MaxIndex()
if (!CMn)
	CMn := 0
Loop, %CMRowMax%
	{
	ri := A_Index
	if (ri <= CMn)
		{
		hx := Format("0x{:06X}", CMList[ri])
		sw := SubStr(hx, 3)
		GuiControl, 1:+Background%sw%, CMSw%ri%
		GuiControl, 1:, CMHex%ri%, % hx . (ri = 1 ? "      (primary)" : "")
		GuiControl, 1:Show, CMSw%ri%
		GuiControl, 1:Show, CMHex%ri%
		GuiControl, 1:Show, CMDel%ri%
		}
	else
		{
		GuiControl, 1:Hide, CMSw%ri%
		GuiControl, 1:Hide, CMHex%ri%
		GuiControl, 1:Hide, CMDel%ri%
		}
	}
if (CMn = 0)
	GuiControl, 1:Show, CMEmpty
else
	GuiControl, 1:Hide, CMEmpty
return

CMRowDelete:
CMIdx := SubStr(A_GuiControl, 6)
CMStore(CMSel, ColListRemoveAt(%CMSel%, CMIdx))
gosub, ShowSection
return

CMClearAll:
CMStore(CMSel, "")
gosub, ShowSection
return

CMTypeAdd:
Gui, 1:+OwnDialogs
InputBox, CMTyped, Add color, Enter a hex color (for example 0xF1F1F1):, , 320, 130
if ErrorLevel
	return
CMTyped := Trim(CMTyped)
CMTest := ColListToArray(CMTyped)
if (!CMTest.MaxIndex())
	{
	msgbox, 4144, BlueFisch, That is not a hex color. Use six hex digits, like 0xF1F1F1.
	return
	}
CMStore(CMSel, ColListAdd(%CMSel%, CMTest[1]))
gosub, ShowSection
return

CMPickAdd:
FreezeTarget := CMSel
FreezeMode := "add"
gosub, FreezePick
return

FreezePickHotkey:
if (FreezeActive)
	return
FreezeTarget := CMSel
FreezeMode := "add"
gosub, FreezePick
return

OpenColorManager:
if (!ReadThisAccepted)
	{
	gosub, ReadThisLockedNotice
	return
	}
gosub, DisarmHotkeys
if (!(GuiHwnd and WinExist("ahk_id " . GuiHwnd)))
	Gui, 1:Show
TargetSection := "Minigame"
MiniTab := "Colors"
gosub, ShowSection
return

;----------------------------------------------------------------------------------------------------
;----------------------------------------------------------------------------------------------------

FreezePick:
if (FreezeActive)
	return
FreezeActive := true
FreezePicked := ""

SysGet, FrzVX, 76
SysGet, FrzVY, 77
SysGet, FrzVW, 78
SysGet, FrzVH, 79
if (FrzVW < 1)
	{
	FrzVX := 0
	FrzVY := 0
	FrzVW := A_ScreenWidth
	FrzVH := A_ScreenHeight
	}

Gui, 1:Hide

if (hFullBM)
	{
	DllCall("DeleteObject", "Ptr", hFullBM)
	hFullBM := 0
	}
if (hFullMemDC)
	{
	DllCall("DeleteDC", "Ptr", hFullMemDC)
	hFullMemDC := 0
	}
hFrzScreenDC := DllCall("GetDC", "Ptr", 0, "Ptr")
hFullMemDC := DllCall("CreateCompatibleDC", "Ptr", hFrzScreenDC, "Ptr")
VarSetCapacity(FrzBMI, 40, 0)
NumPut(40, FrzBMI, 0, "UInt")
NumPut(FrzVW, FrzBMI, 4, "Int")
NumPut(-FrzVH, FrzBMI, 8, "Int")
NumPut(1, FrzBMI, 12, "UShort")
NumPut(32, FrzBMI, 14, "UShort")
NumPut(0, FrzBMI, 16, "UInt")
hFullBM := DllCall("CreateDIBSection", "Ptr", hFrzScreenDC, "Ptr", &FrzBMI, "UInt", 0, "Ptr*", pFullBits, "Ptr", 0, "UInt", 0, "Ptr")
DllCall("SelectObject", "Ptr", hFullMemDC, "Ptr", hFullBM)
DllCall("BitBlt", "Ptr", hFullMemDC, "Int", 0, "Int", 0, "Int", FrzVW, "Int", FrzVH
	, "Ptr", hFrzScreenDC, "Int", FrzVX, "Int", FrzVY, "UInt", 0x00CC0020)
DllCall("ReleaseDC", "Ptr", 0, "Ptr", hFrzScreenDC)
Gui, 1:Show, NoActivate

FrzWhat := CMTargetLabel.HasKey(FreezeTarget) ? CMTargetLabel[FreezeTarget] : FreezeTarget
gosub, FrzBuildMenu
if (!RobloxHwnd)
	gosub, ResolveRoblox
FrzMonL := 0
FrzMonT := 0
FrzMonW := A_ScreenWidth
FrzMonH := A_ScreenHeight
if (RobloxHwnd)
	{
	RobloxClientRect(RobloxHwnd, FrzRx, FrzRy, FrzRw, FrzRh)
	FrzRcx := FrzRx + (FrzRw // 2)
	FrzRcy := FrzRy + (FrzRh // 2)
	SysGet, FrzMonN, MonitorCount
	Loop, %FrzMonN%
		{
		SysGet, FrzM, Monitor, %A_Index%
		if (FrzRcx >= FrzMLeft and FrzRcx < FrzMRight and FrzRcy >= FrzMTop and FrzRcy < FrzMBottom)
			{
			FrzMonL := FrzMLeft
			FrzMonT := FrzMTop
			FrzMonW := FrzMRight - FrzMLeft
			FrzMonH := FrzMBottom - FrzMTop
			break
			}
		}
	}
FrzBW := FrzMonW - 220
if (FrzBW > 1060)
	FrzBW := 1060
if (FrzBW < 420)
	FrzBW := 420
FrzBX := FrzMonL + ((FrzMonW - FrzBW) // 2) - FrzVX
FrzBY := FrzMonT + 54 - FrzVY
FrzTX := FrzBX + 28
FrzTW := FrzBW - 56
Gui, Frz:New, +AlwaysOnTop -Caption +ToolWindow +HwndhFrzGui
Gui, Frz:Color, 000000
Gui, Frz:Margin, 0, 0
Gui, Frz:Add, Picture, x0 y0 w%FrzVW% h%FrzVH%, HBITMAP:%hFullBM%
FrzR1 := FrzBY + 22
FrzR2 := FrzBY + 62
FrzR3 := FrzBY + 92
FrzR4 := FrzBY + 122
Gui, Frz:Add, Progress, x%FrzBX% y%FrzBY% w%FrzBW% h158 Background0A0E16, 0
FrzExitW := 268
FrzHintW := FrzTW - FrzExitW
FrzExitX := FrzTX + FrzHintW
Gui, Frz:Font, s9 Bold cFF6B6B, Segoe UI
Gui, Frz:Add, Text, x%FrzTX% y%FrzR1% w%FrzTW% h20 BackgroundTrans, ❄   SCREEN FROZEN
Gui, Frz:Font, s20 Bold cFF4D4D, Segoe UI
Gui, Frz:Add, Text, x%FrzTX% y%FrzR2% w%FrzTW% h34 BackgroundTrans vFrzTitle, %FrzWhat%
Gui, Frz:Font, s10 Bold cFFD479, Segoe UI
Gui, Frz:Add, Text, x%FrzTX% y%FrzR3% w%FrzTW% h22 BackgroundTrans vFrzMenuTx, %FrzMenu%
Gui, Frz:Font, s10 Norm c9FB4D0, Segoe UI
Gui, Frz:Add, Text, x%FrzTX% y%FrzR4% w%FrzHintW% h24 BackgroundTrans vFrzCount, Click the color in game  ·  number keys switch
Gui, Frz:Font, s10 Bold cFF4D4D, Segoe UI
Gui, Frz:Add, Text, x%FrzExitX% y%FrzR4% w%FrzExitW% h24 BackgroundTrans, Right-click or Esc to finish
Gui, Frz:Show, x%FrzVX% y%FrzVY% w%FrzVW% h%FrzVH% NoActivate, DeepFishFreeze

LoupeSrc := 25
LoupeZoom := 7
LoupeImgW := LoupeSrc * LoupeZoom
LoupeW := LoupeImgW + 12
LoupeH := LoupeImgW + 12 + 28
Gui, Loupe:New, +AlwaysOnTop -Caption +ToolWindow +E0x8000020 +HwndhLoupeGui
Gui, Loupe:Color, 0B0E14
Gui, Loupe:Margin, 0, 0
Gui, Loupe:Show, x0 y0 w%LoupeW% h%LoupeH% NoActivate, DeepFishLoupe
hLoupeRgn := DllCall("CreateRoundRectRgn", "Int", 0, "Int", 0, "Int", LoupeW+1, "Int", LoupeH+1, "Int", 12, "Int", 12, "Ptr")
DllCall("SetWindowRgn", "Ptr", hLoupeGui, "Ptr", hLoupeRgn, "Int", true)

hLoupeDC := DllCall("GetDC", "Ptr", hLoupeGui, "Ptr")
hLoupeMem := DllCall("CreateCompatibleDC", "Ptr", hLoupeDC, "Ptr")
hLoupeBM := DllCall("CreateCompatibleBitmap", "Ptr", hLoupeDC, "Int", LoupeW, "Int", LoupeH, "Ptr")
hLoupeOldBM := DllCall("SelectObject", "Ptr", hLoupeMem, "Ptr", hLoupeBM, "Ptr")
DllCall("ReleaseDC", "Ptr", hLoupeGui, "Ptr", hLoupeDC)
hLoupeFont := DllCall("CreateFont", "Int", -14, "Int", 0, "Int", 0, "Int", 0, "Int", 700
	, "UInt", 0, "UInt", 0, "UInt", 0, "UInt", 1, "UInt", 0, "UInt", 0, "UInt", 0, "UInt", 0, "Str", "Consolas", "Ptr")

CoordMode, Mouse, Screen
FrzCancelled := false
FrzAdded := 0
Loop
	{
	if (GetKeyState("Escape", "P") or GetKeyState("RButton", "P"))
		{
		FrzCancelled := (FrzAdded = 0)
		while GetKeyState("RButton", "P")
			sleep 5
		break
		}
	FrzSwitch := 0
	Loop, % CMTargetKeys.MaxIndex()
		{
		if (A_Index <= 9 and GetKeyState(A_Index, "P"))
			{
			FrzSwitch := A_Index
			break
			}
		}
	if (FrzSwitch)
		{
		while GetKeyState(FrzSwitch, "P")
			sleep 5
		FreezeTarget := CMTargetKeys[FrzSwitch]
		CMSel := FreezeTarget
		FrzWhat := CMTargetLabel[FreezeTarget]
		FrzAdded := 0
		gosub, FrzBuildMenu
		GuiControl, Frz:, FrzTitle, %FrzWhat%
		GuiControl, Frz:, FrzMenuTx, %FrzMenu%
		GuiControl, Frz:, FrzCount, % FrzWhat . " already has " . ColCount(%FreezeTarget%) . "  ·  click to add more"
		}
	MouseGetPos, FrzMx, FrzMy
	FreezePaintLoupe(FrzMx, FrzMy)
	if GetKeyState("LButton", "P")
		{
		while GetKeyState("LButton", "P")
			sleep 5
		FrzHex := FreezePixelAt(FrzMx, FrzMy)
		if (FrzHex != "" and FreezeTarget != "")
			{
			FrzBefore := ColCount(%FreezeTarget%)
			if (FreezeMode = "add")
				CMStore(FreezeTarget, ColListAdd(%FreezeTarget%, FrzHex))
			else
				CMStore(FreezeTarget, FrzHex)
			FrzAfter := ColCount(%FreezeTarget%)
			FreezePicked := FrzHex
			if (FrzAfter > FrzBefore)
				{
				FrzAdded := FrzAdded + 1
				GuiControl, Frz:, FrzCount, % "added " . FrzAdded . "   (" . FrzAfter . " on this color)   last " . FrzHex
				}
			else
				GuiControl, Frz:, FrzCount, % "added " . FrzAdded . "   " . FrzHex . " was already in the list"
			}
		}
	sleep 12
	}
CoordMode, Mouse, Client

Gui, Loupe:Destroy
Gui, Frz:Destroy
Gui, 1:Default
Gui, 1:Show
if (hLoupeMem)
	{
	if (hLoupeOldBM)
		DllCall("SelectObject", "Ptr", hLoupeMem, "Ptr", hLoupeOldBM)
	DllCall("DeleteDC", "Ptr", hLoupeMem)
	hLoupeMem := 0
	hLoupeOldBM := 0
	}
if (hLoupeBM)
	{
	DllCall("DeleteObject", "Ptr", hLoupeBM)
	hLoupeBM := 0
	}
if (hLoupeFont)
	{
	DllCall("DeleteObject", "Ptr", hLoupeFont)
	hLoupeFont := 0
	}
FreezeActive := false

if (CMTargetSection[FreezeTarget] = "Spear")
	{
	TargetSection := "Spear"
	if (FreezePicked != "")
		CMSel := CMTargetKeys[1]
	}
else
	{
	TargetSection := "Minigame"
	MiniTab := "Colors"
	}
gosub, ShowSection
return

FrzBuildMenu:
FrzMenu := ""
for FrzI, FrzK in CMTargetKeys
	FrzMenu .= (FrzMenu = "" ? "" : "     ")
		. ((FrzK = FreezeTarget) ? "▸ " : "") . FrzI . " " . CMShortLabel[FrzK]
return

FreezePixelAt(sx, sy) {
	global pFullBits, FrzVX, FrzVY, FrzVW, FrzVH
	x := sx - FrzVX
	y := sy - FrzVY
	if (x < 0 or y < 0 or x >= FrzVW or y >= FrzVH)
		return ""
	v := NumGet(pFullBits + 0, (y*FrzVW*4) + (x*4), "UInt")
	return Format("0x{:02X}{:02X}{:02X}", (v >> 16) & 0xFF, (v >> 8) & 0xFF, v & 0xFF)
}

FreezePaintLoupe(sx, sy) {
	global hLoupeGui, hLoupeMem, hLoupeFont, hFullMemDC, pFullBits
	global LoupeSrc, LoupeZoom, LoupeImgW, LoupeW, LoupeH
	global FrzVX, FrzVY, FrzVW, FrzVH
	static lastX := -99999, lastY := -99999
	if (!hLoupeMem)
		return
	px := sx - FrzVX
	py := sy - FrzVY
	half := LoupeSrc // 2

	DllCall("SetBkMode", "Ptr", hLoupeMem, "Int", 1)
	brBG := DllCall("CreateSolidBrush", "UInt", 0x140E0B, "Ptr")
	VarSetCapacity(rc, 16, 0)
	NumPut(0, rc, 0, "Int"), NumPut(0, rc, 4, "Int"), NumPut(LoupeW, rc, 8, "Int"), NumPut(LoupeH, rc, 12, "Int")
	DllCall("FillRect", "Ptr", hLoupeMem, "Ptr", &rc, "Ptr", brBG)
	DllCall("DeleteObject", "Ptr", brBG)

	sx0 := px - half
	sy0 := py - half
	if (sx0 < 0)
		sx0 := 0
	if (sy0 < 0)
		sy0 := 0
	if (sx0 > FrzVW - LoupeSrc)
		sx0 := FrzVW - LoupeSrc
	if (sy0 > FrzVH - LoupeSrc)
		sy0 := FrzVH - LoupeSrc
	DllCall("SetStretchBltMode", "Ptr", hLoupeMem, "Int", 3)
	DllCall("StretchBlt", "Ptr", hLoupeMem, "Int", 6, "Int", 6, "Int", LoupeImgW, "Int", LoupeImgW
		, "Ptr", hFullMemDC, "Int", sx0, "Int", sy0, "Int", LoupeSrc, "Int", LoupeSrc, "UInt", 0x00CC0020)
	cpx := (px - sx0)
	cpy := (py - sy0)
	if (cpx < 0)
		cpx := 0
	if (cpy < 0)
		cpy := 0

	cx := 6 + (cpx * LoupeZoom)
	cy := 6 + (cpy * LoupeZoom)
	penW := DllCall("CreatePen", "Int", 0, "Int", 1, "UInt", 0xFFFFFF, "Ptr")
	penK := DllCall("CreatePen", "Int", 0, "Int", 1, "UInt", 0x000000, "Ptr")
	hollow := DllCall("GetStockObject", "Int", 5, "Ptr")
	oldBr := DllCall("SelectObject", "Ptr", hLoupeMem, "Ptr", hollow, "Ptr")
	oldPen := DllCall("SelectObject", "Ptr", hLoupeMem, "Ptr", penK, "Ptr")
	DllCall("Rectangle", "Ptr", hLoupeMem, "Int", cx-2, "Int", cy-2, "Int", cx+LoupeZoom+2, "Int", cy+LoupeZoom+2)
	DllCall("SelectObject", "Ptr", hLoupeMem, "Ptr", penW)
	DllCall("Rectangle", "Ptr", hLoupeMem, "Int", cx-1, "Int", cy-1, "Int", cx+LoupeZoom+1, "Int", cy+LoupeZoom+1)
	DllCall("SelectObject", "Ptr", hLoupeMem, "Ptr", oldPen)
	DllCall("SelectObject", "Ptr", hLoupeMem, "Ptr", oldBr)
	DllCall("DeleteObject", "Ptr", penW)
	DllCall("DeleteObject", "Ptr", penK)

	hex := FreezePixelAt(sx, sy)
	if (hex = "")
		hex := "0x000000"
	sr := "0x" . SubStr(hex, 3, 2)
	sg := "0x" . SubStr(hex, 5, 2)
	sb := "0x" . SubStr(hex, 7, 2)
	swBGR := (sb << 16) | (sg << 8) | sr
	brSw := DllCall("CreateSolidBrush", "UInt", swBGR, "Ptr")
	NumPut(6, rc, 0, "Int"), NumPut(LoupeImgW + 10, rc, 4, "Int")
	NumPut(34, rc, 8, "Int"), NumPut(LoupeImgW + 32, rc, 12, "Int")
	DllCall("FillRect", "Ptr", hLoupeMem, "Ptr", &rc, "Ptr", brSw)
	DllCall("DeleteObject", "Ptr", brSw)

	oldFont := DllCall("SelectObject", "Ptr", hLoupeMem, "Ptr", hLoupeFont, "Ptr")
	DllCall("SetTextColor", "Ptr", hLoupeMem, "UInt", 0xF7F1EE)
	NumPut(40, rc, 0, "Int"), NumPut(LoupeImgW + 10, rc, 4, "Int")
	NumPut(LoupeW - 6, rc, 8, "Int"), NumPut(LoupeImgW + 32, rc, 12, "Int")
	DllCall("DrawText", "Ptr", hLoupeMem, "Str", hex, "Int", -1, "Ptr", &rc, "UInt", 0x24)
	DllCall("SelectObject", "Ptr", hLoupeMem, "Ptr", oldFont)

	hdc := DllCall("GetDC", "Ptr", hLoupeGui, "Ptr")
	DllCall("BitBlt", "Ptr", hdc, "Int", 0, "Int", 0, "Int", LoupeW, "Int", LoupeH
		, "Ptr", hLoupeMem, "Int", 0, "Int", 0, "UInt", 0x00CC0020)
	DllCall("ReleaseDC", "Ptr", hLoupeGui, "Ptr", hdc)

	lx := sx + 26
	ly := sy + 26
	if (lx + LoupeW > FrzVX + FrzVW)
		lx := sx - LoupeW - 26
	if (ly + LoupeH > FrzVY + FrzVH)
		ly := sy - LoupeH - 26
	if (lx != lastX or ly != lastY)
		{
		lastX := lx
		lastY := ly
		DllCall("SetWindowPos", "Ptr", hLoupeGui, "Ptr", -1, "Int", lx, "Int", ly, "Int", 0, "Int", 0, "UInt", 0x0215)
		}
}

;====================================================================================================;

ClearIconTip:
MouseGetPos, , , , HoverCtrlHwnd, 2
if (!IconTips.HasKey(HoverCtrlHwnd))
	{
	Tip(3, "")
	SetTimer, ClearIconTip, Off
	}
return

;====================================================================================================;

ColorFieldChanged:
ColFieldName := A_GuiControl
if (InStr(",PerfectGreenColor,PerfectWhiteColor,FishColor,NoteColor,BarLeftColor,BarRightColor,ArrowColor,", "," . ColFieldName . ","))
	{
	GuiControlGet, ColFieldVal, 1:, %ColFieldName%
	if (!ErrorLevel)
		%ColFieldName% := ColFieldVal
	}
gosub, RefreshSwatches
gosub, QueueAutoSave
return

QueueAutoSave:
if (GuiAutoSave)
	settimer, AutoSaveNow, -1200
return

AutoSaveNow:
if (!GuiAutoSave)
	return
gosub, SaveSettings
return

RefreshSwatches:
SwFish := Format("{:06X}", ColMain(FishColor))
if (!ColCount(FishColor))
	SwFish := "202020"
GuiControl, 1:+Background%SwFish%, FishColorSwatch
SwNote := Format("{:06X}", ColMain(NoteColor))
if (!ColCount(NoteColor))
	SwNote := "202020"
GuiControl, 1:+Background%SwNote%, NoteColorSwatch
SwLeft := Format("{:06X}", ColMain(BarLeftColor))
if (!ColCount(BarLeftColor))
	SwLeft := "202020"
GuiControl, 1:+Background%SwLeft%, BarLeftColorSwatch
SwRight := Format("{:06X}", ColMain(BarRightColor))
if (!ColCount(BarRightColor))
	SwRight := "202020"
GuiControl, 1:+Background%SwRight%, BarRightColorSwatch
SwArrow := Format("{:06X}", ColMain(ArrowColor))
if (!ColCount(ArrowColor))
	SwArrow := "202020"
GuiControl, 1:+Background%SwArrow%, ArrowColorSwatch
SwCastG := Format("{:06X}", ColMain(PerfectGreenColor))
if (!ColCount(PerfectGreenColor))
	SwCastG := "202020"
GuiControl, 1:+Background%SwCastG%, CastGreenSwatch
SwCastW := Format("{:06X}", ColMain(PerfectWhiteColor))
if (!ColCount(PerfectWhiteColor))
	SwCastW := "202020"
GuiControl, 1:+Background%SwCastW%, CastWhiteSwatch
return

;====================================================================================================;


;====================================================================================================;

ClearDumpTip:
Tip(3, "")
return

ToggleAlwaysOnTop:
GuiControlGet, GuiAlwaysOnTop,, GuiAlwaysOnTop
if (GuiAlwaysOnTop)
	Gui, +AlwaysOnTop
else
	Gui, -AlwaysOnTop
IniWrite, %GuiAlwaysOnTop%, %SettingsFile%, GUI, AlwaysOnTop
return

PanelSettingChanged:
GuiControlGet, PnlPos, 1:, PnlPos
GuiControlGet, PnlAlphaChoice, 1:, PnlAlphaChoice
PnlAlpha := RegExReplace(PnlAlphaChoice, "[^0-9]") + 0
if (PnlAlpha < 20 or PnlAlpha > 100)
	PnlAlpha := 100
GuiControlGet, MgOverlayOn, 1:, MgOverlayOn
GuiControlGet, HiResTimer, 1:, HiResTimer
IniWrite, %PnlPos%, %SettingsFile%, GUI, PanelPosition
IniWrite, %PnlAlpha%, %SettingsFile%, GUI, PanelOpacity
IniWrite, %MgOverlayOn%, %SettingsFile%, GUI, MinigameOverlay
IniWrite, %HiResTimer%, %SettingsFile%, GUI, HighPrecisionTiming
GuiControlGet, BfAutoCalibOn, 1:, BfAutoCalibOn
IniWrite, %BfAutoCalibOn%, %SettingsFile%, GUI, AutoCalibrate
if (!MgOverlayOn)
	gosub, HideHud
PnlWake()
return

SessionSettingChanged:
GuiControlGet, BfThemeChoice, 1:, BfThemeChoice
GuiControlGet, BfStopMinIn, 1:, BfStopMin
GuiControlGet, BfStopCatchesIn, 1:, BfStopCatches
BfStopMin := BfStopMinIn + 0
BfStopCatches := BfStopCatchesIn + 0
IniWrite, %BfStopMin%, %SettingsFile%, GUI, StopAfterMinutes
IniWrite, %BfStopCatches%, %SettingsFile%, GUI, StopAfterCatches
GuiControlGet, BfTuneOn, 1:, BfTuneOn
GuiControlGet, BfOcrOn, 1:, BfOcrOn
GuiControlGet, BfSmartOn, 1:, BfSmartOn
IniWrite, %BfSmartOn%, %SettingsFile%, GUI, SmartSteer
IniWrite, %BfTuneOn%, %SettingsFile%, GUI, SelfTune
gosub, CastLearnRefresh
IniWrite, %BfOcrOn%, %SettingsFile%, GUI, ReadCatchText
if (BfThemeChoice != "" and BfThemeChoice != BfThemeName)
	{
	IniWrite, %BfThemeChoice%, %SettingsFile%, GUI, Theme
	BfThemeLoad(BfThemeChoice)
	PnlKick()
	if (!MacroRunning)
		{
		Gui, 1:+OwnDialogs
		MsgBox, 0x1024, BlueFisch, The in-game panel has switched already. Restart BlueFisch now so this window uses the new theme too?
		IfMsgBox, Yes
			gosub, DoReload
		}
	}
return

BfUpdFirst:
gosub, BfUpdCheck
return

ToggleClassicTips:
GuiControlGet, TipClassic, 1:, TipClassic
IniWrite, %TipClassic%, %SettingsFile%, GUI, ClassicTips
TipSwitchStyle()
return

ToggleKeepOpen:
GuiControlGet, GuiKeepOpen,, GuiKeepOpen
IniWrite, %GuiKeepOpen%, %SettingsFile%, GUI, KeepOpen
return

ToggleAutoSave:
GuiControlGet, GuiAutoSave, 1:, GuiAutoSave
IniWrite, %GuiAutoSave%, %SettingsFile%, GUI, AutoSave
if (GuiAutoSave)
	gosub, SaveSettings
return

RevertSettings:
if !FileExist(ActiveProfileFile . ".bak")
	{
	GuiControl, 1:, SaveStatusText, ↶ none
	settimer, RestoreSaveButton, -1500
	return
	}
FileCopy, %ActiveProfileFile%.bak, %ActiveProfileFile%, 1
gosub, LoadActiveProfile
gosub, RefreshGuiFields
gosub, RefreshSwatches
GuiControl, 1:, SaveStatusText, ↶ undone
settimer, RestoreSaveButton, -1500
return

OpenDataDir:
Run, %DataDir%
return

ShowGuiFromTray:
gosub, DisarmHotkeys
Gui, Show
return

GuiClose:
gosub, DoExit
return

GuiEscape:
return