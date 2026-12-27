Scriptname _TWW_KalpaVision Extends Quest
{The old hall under the Dock Tower, before the outbreak: the Abbot, the Quartermaster and the Magister look at the throne with the dragon round it, and take the hall for older than the Pyreans. The Magister cannot translate "kalpa". Something moves behind the throne, and they leave. Starts when the player closes the Ancient Note. The effect is SureAI's own.}

Actor Property Abbot Auto
Actor Property Quartermaster Auto
Actor Property Magister Auto
FormList Property VisionRefs Auto
{All three ghosts, for VisionControl.}
ObjectReference Property AbbotMark Auto
{Each man walks to his own mark, so the script sends him on by moving it.}
ObjectReference Property QMMark Auto
ObjectReference Property MagisterMark Auto
ObjectReference Property QMAltar Auto
ObjectReference Property MagisterAltar Auto
ObjectReference Property ExitMark Auto
ObjectReference Property PlayerSpot Auto
ObjectReference Property LookDragon Auto
ObjectReference Property LookToy Auto
ObjectReference Property LookLetter Auto
ObjectReference Property LookDark Auto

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

Sound Property Whisper Auto

Bool Property Played = False Auto Hidden

Bool running = False
Int tries = 0
; Add no property here once this has shipped to a save: look new things up with GetFormFromFile.

ObjectReference Function Theirs(Int aiID)
	Return Game.GetFormFromFile(aiID, "EAM SE - Enderal Apothecarii Monastery.esp") as ObjectReference
EndFunction

Event OnInit()
	RegisterForMenu("Book Menu")
EndEvent

; At the altar, on the hall's floor.
Bool Function AtAltar()
	Actor player = Game.GetPlayer()
	If player.GetParentCell() != PlayerSpot.GetParentCell()
		Return False
	EndIf
	Return player.GetDistance(LookLetter) < 330.0 && Math.Abs(player.Z - PlayerSpot.Z) < 120.0
EndFunction

; The Ancient Lost One must be dead first. A body the game has cleaned away counts as dead.
Bool Function LostOneIsDead()
	Actor foe = Theirs(0x0895F3) as Actor
	Return !foe || foe.IsDead() || foe.IsDisabled()
EndFunction

; Two spell books lie in the hall as well. Whichever is under the crosshair as the menu closes is the one that was read.
Bool Function IsSpellBook(ObjectReference akRef)
	Return akRef && (akRef == Theirs(0x0895F4) || akRef == Theirs(0x0A6D30))
EndFunction

Event OnMenuClose(String asMenu)
	If Played || running || asMenu != "Book Menu" || !AtAltar()
		Return
	EndIf
	ObjectReference seen = Game.GetCurrentCrosshairRef()
	Debug.Trace("[TwwKalpa] a book was closed at the altar, crosshair on " + seen + ", Lost One dead " + LostOneIsDead())
	If IsSpellBook(seen)
		Return
	EndIf
	running = True
	tries = 0
	RegisterForSingleUpdate(0.3)
EndEvent

Event OnUpdate()
	If !running || Played
		Return
	EndIf
	If !AtAltar() || tries > 60
		running = False
	ElseIf Game.GetPlayer().IsInCombat() || !LostOneIsDead() || Utility.IsInMenuMode()
		tries += 1
		RegisterForSingleUpdate(1.0)
	Else
		Play()
	EndIf
EndEvent

Function Mark(String asWhat)
	Debug.Trace("[TwwKalpa] " + asWhat + " at " + Utility.GetCurrentRealTime() + " s")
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

Function Send(Actor akWho, ObjectReference akMark, ObjectReference akTo)
	akMark.MoveTo(akTo)
	akWho.EvaluatePackage()
EndFunction

; A man turns where he stands when his mark turns.
Function TurnTo(Actor akWho, ObjectReference akMark, ObjectReference akTo)
	akMark.SetAngle(0.0, 0.0, akMark.GetAngleZ() + akMark.GetHeadingAngle(akTo))
	akWho.SetLookAt(akTo)
	akWho.EvaluatePackage()
EndFunction

; One who has not set off is put down where he stands and sent again.
Function SeeOff(Actor akWho, ObjectReference akMark, Float afFrom)
	Float left = akWho.GetDistance(akMark)
	Mark(akWho + " has " + left + " of " + afFrom + " to go")
	If left > afFrom - 15.0 && left > 40.0
		akWho.MoveTo(akWho)
		akWho.EvaluatePackage()
	EndIf
EndFunction

Function Play()
	Mark("start, quest running " + IsRunning())
	Played = True
	UnregisterForMenu("Book Menu")
	Actor player = Game.GetPlayer()
	_00E_PlayerFunctions playerScript = player as _00E_PlayerFunctions
	_FS_TheriantrophistControlQuest.TransformBackIfTransformed()
	; as in SureAI's visions, the player may walk about and look, and nothing else
	Game.DisablePlayerControls(False, True, True, False, True, True, True, False)
	Game.ForceFirstPerson()
	playerScript.StopRandomHeadTracking()
	; the men need the altar's east end and the way past it
	If player.X > 4605.0 || player.Y > -165.0
		Mark("player moved aside from " + player.X + ", " + player.Y)
		player.SetPosition(PlayerSpot.X, PlayerSpot.Y, PlayerSpot.Z)
	EndIf

	Actor foe = Theirs(0x0895F3) as Actor
	If foe && foe.Is3DLoaded()
		foe.SetAlpha(0.0)
	EndIf
	; made new for the scene (_TWW_VisionGhosts); the placed ones come back at its end
	Actor placedAbbot = Abbot
	Abbot = _TWW_VisionGhosts.Make(Abbot, 0xFB2, AbbotMark)
	Actor placedQuartermaster = Quartermaster
	Quartermaster = _TWW_VisionGhosts.Make(Quartermaster, 0xFB4, QMMark)
	Actor placedMagister = Magister
	Magister = _TWW_VisionGhosts.Make(Magister, 0xFB6, MagisterMark)
	Show(Abbot, AbbotMark)
	Show(Quartermaster, QMMark)
	Show(Magister, MagisterMark)
	Mark("player at " + player.X + ", " + player.Y + ", " + player.Z)
	_TWW_VisionGhosts.Settle(Abbot, AbbotMark)
	_TWW_VisionGhosts.Settle(Quartermaster, QMMark)
	_TWW_VisionGhosts.Settle(Magister, MagisterMark)
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestop(None)
	_TWW_VisionGhosts.Glow(Abbot)
	_TWW_VisionGhosts.Glow(Quartermaster)
	_TWW_VisionGhosts.Glow(Magister)
	Mark("effect on")
	Abbot.SetLookAt(LookDragon)
	Quartermaster.SetLookAt(LookDragon)
	Magister.SetLookAt(LookDragon)
	Utility.Wait(2.0)

	Speak(Magister, Line1, Abbot, 5.0, 1)
	Speak(Abbot, Line2, Magister, 2.2, 2)
	Speak(Magister, Line3, LookDragon, 8.7, 3)
	Speak(Quartermaster, Line4, LookDragon, 2.9, 4)
	Abbot.SetLookAt(LookDragon)
	Speak(Magister, Line5, LookDragon, 5.6, 5)
	Speak(Abbot, Line6, LookDragon, 6.1, 6)

	; the Quartermaster has seen enough of it, and finds the altar
	Float from = Quartermaster.GetDistance(QMAltar)
	Send(Quartermaster, QMMark, QMAltar)
	Quartermaster.SetLookAt(LookToy)
	Speak(Magister, Line7, Abbot, 3.9, 7)
	SeeOff(Quartermaster, QMMark, from)
	Speak(Quartermaster, Line8, LookToy, 5.6, 8)

	; the Magister comes to the letter beside the toy
	from = Magister.GetDistance(MagisterAltar)
	Send(Magister, MagisterMark, MagisterAltar)
	Magister.SetLookAt(LookLetter)
	Abbot.SetLookAt(Quartermaster)
	Utility.Wait(1.2)
	SeeOff(Magister, MagisterMark, from)
	Utility.Wait(0.6)
	Speak(Magister, Line9, LookLetter, 3.7, 9)
	TurnTo(Abbot, AbbotMark, Magister)
	Speak(Abbot, Line10, Magister, 1.4, 10)
	Speak(Magister, Line11, LookLetter, 6.3, 11)
	Utility.Wait(0.4)
	Speak(Abbot, Line12, LookDragon, 2.9, 12)

	; what moved is the one the player has killed
	Int murmur = Whisper.Play(LookDark)
	Sound.SetInstanceVolume(murmur, 0.8)
	TurnTo(Quartermaster, QMMark, LookDark)
	Utility.Wait(0.7)
	Speak(Quartermaster, Line13, LookDark, 3.8, 13)
	TurnTo(Magister, MagisterMark, LookDark)
	Abbot.SetLookAt(LookDark)
	Utility.Wait(0.8)
	Speak(Abbot, Line14, Magister, 5.5, 14)
	from = Abbot.GetDistance(ExitMark)
	Abbot.ClearLookAt()
	Quartermaster.ClearLookAt()
	Magister.ClearLookAt()
	Send(Magister, MagisterMark, ExitMark)
	Send(Abbot, AbbotMark, ExitMark)
	Utility.Wait(0.5)
	Send(Quartermaster, QMMark, ExitMark)
	Utility.Wait(1.0)
	SeeOff(Abbot, AbbotMark, from)
	Utility.Wait(1.5)

	Mark("the Abbot got to " + Abbot.X + ", " + Abbot.Y)
	Abbot.SetAlpha(0.0, True)
	Quartermaster.SetAlpha(0.0, True)
	Magister.SetAlpha(0.0, True)
	Utility.Wait(0.8)
	Sound.StopInstance(murmur)
	Abbot.Disable(False)
	Quartermaster.Disable(False)
	Magister.Disable(False)
	If foe && foe.Is3DLoaded()
		foe.SetAlpha(1.0, True)
	EndIf
	; the player ends where the vision began, as in SureAI's
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestopStop(None, None, False)
	Game.EnablePlayerControls()
	playerScript.ResumeRandomHeadTracking()
	_TWW_VisionGhosts.Remove(Abbot)
	Abbot = placedAbbot
	_TWW_VisionGhosts.Remove(Quartermaster)
	Quartermaster = placedQuartermaster
	_TWW_VisionGhosts.Remove(Magister)
	Magister = placedMagister
	running = False
	Mark("end, player at " + player.X + ", " + player.Y + ", " + player.Z)
EndFunction
