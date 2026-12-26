Scriptname _TSC_AbbotVision Extends Quest
{The Abbot's room: over supper he talks himself into searching Adila's room, and the Quartermaster lets him. Starts from the Abbot's Notes (_TSC_AbbotNoteCover). The effect is SureAI's own.}

Actor Property Abbot Auto
Actor Property Quartermaster Auto
FormList Property VisionRefs Auto
{Both ghosts, for VisionControl.}
ObjectReference Property AbbotChair Auto
{Real chairs, drawn back from the table: the monastery's own two are scenery, and pushed in too far to sit at.}
ObjectReference Property QuartermasterChair Auto
ObjectReference Property CandleMarker Auto
ObjectReference Property NoteCover Auto

Topic Property Line1 Auto
Topic Property Line2 Auto
Topic Property Line3 Auto
Topic Property Line4 Auto
Topic Property Line5 Auto
Topic Property Line6 Auto
Topic Property Line7 Auto
Topic Property Line8 Auto
Topic Property Line9 Auto

Sound Property Heartbeat Auto
Sound Property Whisper Auto

Bool Property Played = False Auto Hidden

Bool running = False
; Add no property here once this has shipped to a save: look new things up with GetFormFromFile.

ObjectReference Function Theirs(Int aiID)
	Return Game.GetFormFromFile(aiID, "EAM SE - Enderal Apothecarii Monastery.esp") as ObjectReference
EndFunction

; The Mad Magister downstairs must be dead first. A body the game has cleaned away counts as dead.
Bool Function MagisterIsDead()
	Actor magister = Theirs(0x03FCB2) as Actor
	Return !magister || magister.IsDead() || magister.IsDisabled()
EndFunction

Function Begin()
	If running || Played
		Return
	EndIf
	running = True
	RegisterForSingleUpdate(0.05)
EndFunction

Event OnUpdate()
	If running && !Played
		Play()
	EndIf
EndEvent

Function Mark(String asWhat)
	Debug.Trace("[TscAbbot] " + asWhat + " at " + Utility.GetCurrentRealTime() + " s")
EndFunction

; Say() turns the speaker's head to the player, so the look is set again once the line has begun.
; afSeconds is the recording's length and half a second: a man still speaking drops his next line.
Function Speak(Actor akWho, Topic akLine, ObjectReference akLook, Float afSeconds, Int aiNumber)
	Mark("line " + aiNumber + ", loaded " + akWho.Is3DLoaded() + ", sit state " + akWho.GetSitState())
	akWho.SetLookAt(akLook)
	akWho.Say(akLine)
	Utility.Wait(0.1)
	akWho.SetLookAt(akLook)
	Utility.Wait(0.4)
	akWho.SetLookAt(akLook)
	Utility.Wait(afSeconds - 0.5)
EndFunction

Function Seat(Actor akGhost, ObjectReference akChair)
	akGhost.MoveTo(akChair)
	akGhost.Enable(False)
	akGhost.SetAlpha(0.0)
	_00E_Func_WaitForRef.WaitForReferenceToLoad(akGhost)
	akGhost.SetAlpha(0.0)
	akGhost.SetGhost(True)
	akGhost.EvaluatePackage()
EndFunction

; The monastery's own two chairs give way to ours for the vision, and come back after it.
Function SwapChairs(Bool abOurs)
	ObjectReference theirs1 = Theirs(0x005A21)
	ObjectReference theirs2 = Theirs(0x01E590)
	If abOurs
		If theirs1
			theirs1.DisableNoWait()
		EndIf
		If theirs2
			theirs2.DisableNoWait()
		EndIf
		AbbotChair.Enable(False)
		QuartermasterChair.Enable(False)
	Else
		AbbotChair.DisableNoWait()
		QuartermasterChair.DisableNoWait()
		If theirs1
			theirs1.EnableNoWait()
		EndIf
		If theirs2
			theirs2.EnableNoWait()
		EndIf
	EndIf
	Debug.Trace("[TscAbbot] chairs ours " + abOurs + ", theirs " + theirs1 + ", " + theirs2)
EndFunction

Function Play()
	Mark("start, quest running " + IsRunning())
	Played = True
	Actor player = Game.GetPlayer()
	_00E_PlayerFunctions playerScript = player as _00E_PlayerFunctions
	_FS_TheriantrophistControlQuest.TransformBackIfTransformed()
	; as in SureAI's visions, the player may walk about and look, and nothing else
	Game.DisablePlayerControls(False, True, True, False, True, True, True, False)
	Game.ForceFirstPerson()
	playerScript.StopRandomHeadTracking()
	NoteCover.DisableNoWait()

	; seated unseen, before the effect begins
	SwapChairs(True)
	Seat(Abbot, AbbotChair)
	Seat(Quartermaster, QuartermasterChair)
	Float waited = 0.0
	While waited < 4.0 && (Abbot.GetSitState() < 3 || Quartermaster.GetSitState() < 3)
		Utility.Wait(0.25)
		waited += 0.25
	EndWhile
	Mark("seated after " + waited + ": Abbot " + Abbot.GetSitState() + " at " + Abbot.X + ", " + Abbot.Y + ", " + Abbot.Z + "; Quartermaster " + Quartermaster.GetSitState() + " at " + Quartermaster.X + ", " + Quartermaster.Y + ", " + Quartermaster.Z)
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestop(VisionRefs)
	Mark("effect on")
	Abbot.SetLookAt(CandleMarker)
	Quartermaster.SetLookAt(Abbot)
	Utility.Wait(2.0)

	Speak(Abbot, Line1, Quartermaster, 2.3, 1)
	Speak(Quartermaster, Line2, Abbot, 3.9, 2)
	; he asks the candles, not the man
	Speak(Abbot, Line3, CandleMarker, 6.9, 3)
	Speak(Quartermaster, Line4, Abbot, 2.1, 4)
	Speak(Abbot, Line5, CandleMarker, 5.0, 5)
	Abbot.SetLookAt(Quartermaster)
	Utility.Wait(3.3)
	Speak(Quartermaster, Line6, Abbot, 4.7, 6)
	; No answer to that. What is coming for him is heard before he speaks.
	Abbot.SetLookAt(CandleMarker)
	; The heartbeat is a recording of 17 seconds, not one beat: played once, and stopped at the end.
	Int beat = Heartbeat.Play(player)
	Int murmur = Whisper.Play(Abbot)
	Sound.SetInstanceVolume(murmur, 0.6)
	Utility.Wait(1.6)
	Speak(Abbot, Line7, Quartermaster, 4.2, 7)
	Quartermaster.SetLookAt(CandleMarker)
	Utility.Wait(0.5)
	Speak(Quartermaster, Line8, Abbot, 3.1, 8)
	Speak(Abbot, Line9, Quartermaster, 2.9, 9)
	Utility.Wait(1.5)

	Abbot.SetAlpha(0.0, True)
	Quartermaster.SetAlpha(0.0, True)
	Sound.SetInstanceVolume(beat, 0.6)
	Utility.Wait(0.35)
	Sound.SetInstanceVolume(beat, 0.25)
	Utility.Wait(0.35)
	Sound.StopInstance(beat)
	Sound.StopInstance(murmur)
	Abbot.Disable(False)
	Quartermaster.Disable(False)
	SwapChairs(False)
	; the player ends where he was when it began, as in SureAI's visions
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestopStop(None, None, False)
	Game.EnablePlayerControls()
	playerScript.ResumeRandomHeadTracking()
	running = False
	Mark("end, player at " + player.X + ", " + player.Y)
EndFunction
