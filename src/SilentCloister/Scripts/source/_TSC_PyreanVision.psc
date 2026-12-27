Scriptname _TSC_PyreanVision Extends Quest
{The Curarium, long before the outbreak: the Abbot, the Quartermaster and a Magister look up at the frozen Pyrean from the ruins, and the Magister tells what the writing found with it says of the Red Madness. Adila listens at the entrance, is seen, and runs. Starts from the ice (_TSC_PyreanTrigger). The effect is SureAI's own.}

Actor Property Abbot Auto
Actor Property Quartermaster Auto
Actor Property Magister Auto
Actor Property Adila Auto
{She has no lines: SureAI's Adila has an actor's voice.}
FormList Property VisionRefs Auto
{All four ghosts, for VisionControl.}
GlobalVariable Property AdilaPlace Auto
{0 up the corridor, 1 at the entrance listening, 2 running away}
ObjectReference Property AbbotMark Auto
ObjectReference Property QMMark Auto
ObjectReference Property MagisterMark Auto
ObjectReference Property QMStep Auto
ObjectReference Property AdilaHide Auto
ObjectReference Property AdilaFar Auto
ObjectReference Property LookIce Auto
ObjectReference Property IceCover Auto
ObjectReference Property EdgeCover Auto
TextureSet Property EyesSane Auto

Topic Property Line1 Auto
Topic Property Line2 Auto
Topic Property Line3 Auto
Topic Property Line4 Auto
Topic Property Line5 Auto
Topic Property Line6 Auto
Topic Property Line7 Auto
Topic Property Line8 Auto
Topic Property Line9 Auto
Topic Property Line10 Auto
Topic Property Line11 Auto
Topic Property Line12 Auto
Topic Property Line13 Auto
Topic Property Line14 Auto

Bool Property Played = False Auto Hidden

Bool running = False
; Add no property here once this has shipped to a save: look new things up with GetFormFromFile.

ObjectReference Function Theirs(Int aiID)
	Return Game.GetFormFromFile(aiID, "EAM SE - Enderal Apothecarii Monastery.esp") as ObjectReference
EndFunction

Bool Function IsGone(Int aiID)
	Actor foe = Theirs(aiID) as Actor
	Return !foe || foe.IsDead() || foe.IsDisabled()
EndFunction

; The Grotesque Apothecarius on the floor and the Lost One on the gallery must be dead first.
; A body the game has cleaned away counts as dead.
Bool Function RoomIsCleared()
	Return IsGone(0x042F56) && IsGone(0x04C590)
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
	Debug.Trace("[TscPyrean] " + asWhat + " at " + Utility.GetCurrentRealTime() + " s")
EndFunction

; Say() turns the speaker's head to the player, so the look is set again once the line has begun.
; afSeconds is the recording's length and half a second: a man still speaking drops his next line.
Function Speak(Actor akWho, Topic akLine, ObjectReference akLook, Float afSeconds, Int aiNumber)
	Mark("line " + aiNumber + ", loaded " + akWho.Is3DLoaded() + ", at " + akWho.X + ", " + akWho.Y + ", " + akWho.Z)
	akWho.SetLookAt(akLook)
	akWho.Say(akLine)
	Utility.Wait(0.1)
	akWho.SetLookAt(akLook)
	Utility.Wait(0.4)
	akWho.SetLookAt(akLook)
	Utility.Wait(afSeconds - 0.5)
EndFunction

Function Show(Actor akGhost, ObjectReference akWhere)
	akGhost.MoveTo(akWhere)
	akGhost.Enable(False)
	akGhost.SetAlpha(0.0)
	_00E_Func_WaitForRef.WaitForReferenceToLoad(akGhost)
	akGhost.SetAlpha(0.0)
	akGhost.SetGhost(True)
	akGhost.EvaluatePackage()
EndFunction

Function ShowThing(Int aiID, Bool abShow)
	ObjectReference thing = Theirs(aiID)
	If !thing
		Mark("nothing at " + aiID)
	ElseIf abShow
		thing.EnableNoWait()
	Else
		thing.DisableNoWait()
	EndIf
EndFunction

Function BodyAlpha(Int aiID, Float afAlpha)
	Actor body = Theirs(aiID) as Actor
	If body && body.Is3DLoaded()
		body.SetAlpha(afAlpha)
	EndIf
EndFunction

; The burnt and the shrouded, and the two the player has just killed: nobody has died here yet.
Function ShowDead(Bool abShow)
	ShowThing(0x030CC3, abShow)
	ShowThing(0x030CC4, abShow)
	ShowThing(0x030CC2, abShow)
	ShowThing(0x030CC0, abShow)
	ShowThing(0x030CBF, abShow)
	ShowThing(0x030CBE, abShow)
	ShowThing(0x030CBB, abShow)
	ShowThing(0x030CBA, abShow)
	ShowThing(0x042F54, abShow)
	ShowThing(0x030C0A, abShow)
	Float alpha = 0.0
	If abShow
		alpha = 1.0
	EndIf
	BodyAlpha(0x042F56, alpha)
	BodyAlpha(0x04C590, alpha)
EndFunction

Function SendAdila(Int aiPlace)
	AdilaPlace.SetValueInt(aiPlace)
	Adila.EvaluatePackage()
EndFunction

; A man turns where he stands when his mark turns.
Function TurnTo(Actor akWho, ObjectReference akMark, ObjectReference akTo)
	akMark.SetAngle(0.0, 0.0, akMark.GetAngleZ() + akMark.GetHeadingAngle(akTo))
	akWho.SetLookAt(akTo)
	akWho.EvaluatePackage()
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
	IceCover.DisableNoWait()
	EdgeCover.DisableNoWait()

	AdilaPlace.SetValueInt(0)
	ShowDead(False)
	; made new for the scene (_TSC_VisionGhosts); the placed ones come back at its end
	Actor placedAbbot = Abbot
	Abbot = _TSC_VisionGhosts.Make(Abbot, 0xF7A, AbbotMark)
	Actor placedQuartermaster = Quartermaster
	Quartermaster = _TSC_VisionGhosts.Make(Quartermaster, 0xF7C, QMMark)
	Actor placedMagister = Magister
	Magister = _TSC_VisionGhosts.Make(Magister, 0xF7E, MagisterMark)
	Actor placedAdila = Adila
	Adila = _TSC_VisionGhosts.Make(Adila, 0xF80, AdilaFar)
	Show(Abbot, AbbotMark)
	Show(Quartermaster, QMMark)
	Show(Magister, MagisterMark)
	Show(Adila, AdilaFar)
	; her face is the one the player meets later, with the eyes of the possessed
	Adila.SetEyeTexture(EyesSane)
	Mark("player at " + player.X + ", " + player.Y + ", " + player.Z)
	_TSC_VisionGhosts.Settle(Abbot, AbbotMark)
	_TSC_VisionGhosts.Settle(Quartermaster, QMMark)
	_TSC_VisionGhosts.Settle(Magister, MagisterMark)
	_TSC_VisionGhosts.Settle(Adila, AdilaFar)
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestop(None)
	_TSC_VisionGhosts.Glow(Abbot)
	_TSC_VisionGhosts.Glow(Quartermaster)
	_TSC_VisionGhosts.Glow(Magister)
	_TSC_VisionGhosts.Glow(Adila)
	; the effect gives every ghost half alpha, and the corridor can be seen from below: she stays unseen until she comes
	Adila.SetAlpha(0.0)
	Mark("effect on")
	Abbot.SetLookAt(LookIce)
	Quartermaster.SetLookAt(LookIce)
	Magister.SetLookAt(LookIce)
	Utility.Wait(2.0)

	Speak(Quartermaster, Line1, LookIce, 4.8, 1)
	Speak(Magister, Line2, Quartermaster, 7.3, 2)
	Magister.SetLookAt(LookIce)
	Speak(Abbot, Line3, LookIce, 5.1, 3)
	Abbot.SetLookAt(Magister)
	Speak(Magister, Line4, LookIce, 10.2, 4)

	; she comes down the corridor while they talk
	Float wasX = Adila.X
	Float wasY = Adila.Y
	Adila.SetAlpha(0.5, True)
	SendAdila(1)
	Speak(Quartermaster, Line5, Magister, 1.8, 5)
	SeeOff(wasX, wasY)
	Adila.SetLookAt(LookIce)
	Speak(Magister, Line6, Abbot, 10.9, 6)
	Abbot.SetLookAt(LookIce)
	Utility.Wait(0.4)
	Speak(Abbot, Line7, LookIce, 2.2, 7)
	Speak(Magister, Line8, Abbot, 7.9, 8)
	Float left = Adila.GetDistance(AdilaHide)
	Mark("Adila is " + left + " from the entrance, at " + Adila.X + ", " + Adila.Y + ", " + Adila.Z)
	If left > 100.0
		; nobody is looking there yet
		Adila.MoveTo(AdilaHide)
		Adila.EvaluatePackage()
	EndIf
	Speak(Abbot, Line9, Magister, 3.5, 9)
	Speak(Magister, Line10, LookIce, 5.4, 10)

	; the Quartermaster sees her, and all three turn round
	TurnTo(Quartermaster, QMMark, AdilaHide)
	Speak(Quartermaster, Line11, Adila, 2.8, 11)
	TurnTo(Abbot, AbbotMark, AdilaHide)
	TurnTo(Magister, MagisterMark, AdilaHide)
	Utility.Wait(0.9)
	wasX = Adila.X
	wasY = Adila.Y
	Adila.ClearLookAt()
	SendAdila(2)
	; he goes a few steps after her
	QMMark.MoveTo(QMStep)
	Quartermaster.EvaluatePackage()
	Utility.Wait(1.0)
	SeeOff(wasX, wasY)
	Utility.Wait(0.8)
	Speak(Quartermaster, Line12, AdilaHide, 3.8, 12)
	Adila.SetAlpha(0.0, True)
	Speak(Magister, Line13, Abbot, 2.7, 13)
	TurnTo(Abbot, AbbotMark, Magister)
	Speak(Abbot, Line14, Magister, 6.9, 14)
	Utility.Wait(1.3)

	Mark("Adila got to " + Adila.X + ", " + Adila.Y + "; the Quartermaster to " + Quartermaster.X + ", " + Quartermaster.Y)
	Abbot.SetAlpha(0.0, True)
	Quartermaster.SetAlpha(0.0, True)
	Magister.SetAlpha(0.0, True)
	Utility.Wait(0.8)
	Abbot.Disable(False)
	Quartermaster.Disable(False)
	Magister.Disable(False)
	Adila.Disable(False)
	ShowDead(True)
	; the player ends where the vision began, as in SureAI's
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestopStop(None, None, False)
	Game.EnablePlayerControls()
	playerScript.ResumeRandomHeadTracking()
	_TSC_VisionGhosts.Remove(Abbot)
	Abbot = placedAbbot
	_TSC_VisionGhosts.Remove(Quartermaster)
	Quartermaster = placedQuartermaster
	_TSC_VisionGhosts.Remove(Magister)
	Magister = placedMagister
	_TSC_VisionGhosts.Remove(Adila)
	Adila = placedAdila
	running = False
	Mark("end, player at " + player.X + ", " + player.Y + ", " + player.Z)
EndFunction

; If she has not set off, she is put down where she is and sent again (as in the last song).
Function SeeOff(Float afFromX, Float afFromY)
	Float dx = Adila.X - afFromX
	Float dy = Adila.Y - afFromY
	Float gone = Math.sqrt(dx * dx + dy * dy)
	Mark("Adila has gone " + gone + ", package " + Adila.GetCurrentPackage())
	If gone < 20.0
		Adila.MoveTo(Adila)
		Adila.EvaluatePackage()
	EndIf
EndFunction
