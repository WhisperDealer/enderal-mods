Scriptname _TWW_SongVision Extends Quest
{The dormitory's fireside room: an Apothecarius plays a song so that a novice need not hear the yard. He has his back to her when it ends, and she no longer answers. Starts when the player comes near (_TWW_SongTrigger). The effect is SureAI's own.}

Actor Property Man Auto
Actor Property Woman Auto
FormList Property VisionRefs Auto
{Both ghosts, for VisionControl.}
GlobalVariable Property ManPlace Auto
{0 at the Koppophon, 1 at the hearth}
ObjectReference Property ManWind Auto
ObjectReference Property ManHearth Auto
ObjectReference Property Bench Auto
{A persistent twin of the monastery's own bench, which a package cannot name.}
ObjectReference Property FireParent Auto
ObjectReference Property LookAtFire Auto
ObjectReference Property LookAtDoor Auto
ObjectReference Property Koppophon Auto

Topic Property Line1 Auto
Topic Property Line2 Auto
Topic Property Line3 Auto
Topic Property Line4 Auto
Topic Property Line5 Auto
Topic Property Line6 Auto
Topic Property Line7 Auto
Topic Property Line8 Auto
Topic Property Line9 Auto

TextureSet Property EyesMad Auto
Sound Property Song Auto
Sound Property Screams Auto
Sound Property Wind Auto
Sound Property Embers Auto

Bool Property Played = False Auto Hidden

Float Property SONG_LAST_BARS = 48.0 AutoReadOnly
{Into SureAI's "Song of the Last Sunset", when her eyes turn.}
Float Property SONG_IS_OVER = 52.8 AutoReadOnly
{Its last chord fades from 51.5 seconds and is gone by 52.75. The recording itself runs to 55.}

Bool running = False
; Add no property here once this has shipped to a save: look new things up with GetFormFromFile.

ObjectReference Function Theirs(Int aiID)
	Return Game.GetFormFromFile(aiID, "EAM SE - Enderal Apothecarii Monastery.esp") as ObjectReference
EndFunction

Function Begin()
	If running || Played
		Return
	EndIf
	running = True
	Debug.Trace("[TwwSong] the player is in the box")
	RegisterForSingleUpdate(0.1)
EndFunction

; The box only wakes this. It begins far enough out that both of them are still ahead of the player.
Event OnUpdate()
	If !running || Played
		Return
	EndIf
	Actor player = Game.GetPlayer()
	Float away = player.GetDistance(ManHearth)
	If player.GetParentCell() != ManHearth.GetParentCell() || away > 1000.0
		running = False
		Debug.Trace("[TwwSong] the player left")
	ElseIf away > 430.0 || player.Z > -150.0 || player.IsInCombat() || Utility.IsInMenuMode()
		RegisterForSingleUpdate(0.3)
	Else
		Play()
	EndIf
EndEvent

Function Mark(String asWhat)
	Debug.Trace("[TwwSong] " + asWhat + " at " + Utility.GetCurrentRealTime() + " s")
EndFunction

; Say() turns the speaker's head to the player, so the look is set again once the line has begun.
; afSeconds is the recording's length and half a second: one still speaking drops the next line.
Function Speak(Actor akWho, Topic akLine, ObjectReference akLook, Float afSeconds, Int aiNumber)
	Mark("line " + aiNumber + ", loaded " + akWho.Is3DLoaded() + ", sit state " + akWho.GetSitState() + ", at " + akWho.X + ", " + akWho.Y)
	akWho.SetLookAt(akLook)
	akWho.Say(akLine)
	Utility.Wait(0.1)
	akWho.SetLookAt(akLook)
	Utility.Wait(0.4)
	akWho.SetLookAt(akLook)
	Utility.Wait(afSeconds - 0.5)
EndFunction

; The light in her eyes: SetEyeTexture alone is too dull to be seen in a vision (20-mad-eyes.ps1).
Function MadEyes(Bool abOn)
	VisualEffect glow = Game.GetFormFromFile(0x000EE0, "Master Tomes - The Writing on the Wall.esp") as VisualEffect
	If !glow
		Mark("no eye effect")
	ElseIf abOn
		Woman.SetEyeTexture(EyesMad)
		glow.Play(Woman)
	Else
		glow.Stop(Woman)
	EndIf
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

Function BodyAlpha(Int aiID, Float afAlpha, Bool abFade = False)
	Actor body = Theirs(aiID) as Actor
	If body
		body.SetAlpha(afAlpha, abFade)
	Else
		Debug.Trace("[TwwSong] no body " + aiID)
	EndIf
EndFunction

; He must be at the hearth with his back to her. In two tests he never left the Koppophon: each time an idle
; had been played on him there, a long one and then a short one (2026-12-26). So none is played now. If he has
; not set off he is put down where he is and sent again, which got Adrian walking; if he still is not there
; after his third line he fades out and in, as ghosts may.
Function SeeHimOff(Float afFrom, Bool abLast)
	Float left = Man.GetDistance(ManHearth)
	Mark("he is " + left + " from the hearth, it was " + afFrom + "; package " + Man.GetCurrentPackage())
	If abLast && left > 80.0
		Man.SetAlpha(0.0, True)
		Utility.Wait(0.8)
		Man.MoveTo(ManHearth)
		Man.SetAlpha(0.5, True)
	ElseIf !abLast && left > afFrom - 12.0
		Man.MoveTo(Man)
		Man.EvaluatePackage()
	EndIf
EndFunction

; Their bench gives way to its twin for the vision, and comes back after it.
Function SwapBench(Bool abOurs)
	ObjectReference their = Theirs(0x01D899)
	If abOurs
		If their
			their.DisableNoWait()
		EndIf
		Bench.Enable(False)
	Else
		Bench.DisableNoWait()
		If their
			their.EnableNoWait()
		EndIf
	EndIf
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

	ManPlace.SetValueInt(0)
	; a save from an earlier test keeps the hearth marker where it was then
	ManHearth.SetPosition(3482.0, 1065.0, ManHearth.Z)
	ManHearth.SetAngle(0.0, 0.0, ManHearth.GetAngleZ() + ManHearth.GetHeadingAngle(LookAtFire))
	SwapBench(True)
	; made new for the scene (_TWW_VisionGhosts); the placed ones come back at its end
	Actor placedWoman = Woman
	Woman = _TWW_VisionGhosts.Make(Woman, 0xEB4, Bench)
	Actor placedMan = Man
	Man = _TWW_VisionGhosts.Make(Man, 0xEB3, ManWind)
	Show(Woman, Bench)
	Show(Man, ManWind)
	BodyAlpha(0x03FCB6, 0.0)
	BodyAlpha(0x03FCB7, 0.0)
	FireParent.Enable(False)
	Float waited = 0.0
	While waited < 4.0 && Woman.GetSitState() < 3
		Utility.Wait(0.25)
		waited += 0.25
	EndWhile
	Mark("seated " + Woman.GetSitState() + " after " + waited + " at " + Woman.X + ", " + Woman.Y + "; player " + player.X + ", " + player.Y)
	_TWW_VisionGhosts.Settle(Woman, Bench)
	_TWW_VisionGhosts.Settle(Man, ManWind)
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestop(None)
	_TWW_VisionGhosts.Glow(Woman)
	_TWW_VisionGhosts.Glow(Man)
	Mark("effect on")
	Man.SetLookAt(Koppophon)
	Woman.SetLookAt(LookAtDoor)
	Int storm = Wind.Play(LookAtDoor)
	Sound.SetInstanceVolume(storm, 0.35)
	Int crackle = Embers.Play(LookAtFire)
	Int cry = Screams.Play(LookAtDoor)
	Sound.SetInstanceVolume(cry, 0.4)
	Utility.Wait(2.5)
	Int cry2 = Screams.Play(LookAtDoor)
	Sound.SetInstanceVolume(cry2, 0.3)
	Utility.Wait(1.0)

	Int tune = Song.Play(Koppophon)
	Float began = Utility.GetCurrentRealTime()
	Mark("the song, instance " + tune)
	Sound.SetInstanceVolume(tune, 0.8)
	Utility.Wait(1.0)
	; the music plays, and he goes to the fire (user). His back is to her from here on.
	Float far = Man.GetDistance(ManHearth)
	ManPlace.SetValueInt(1)
	Man.EvaluatePackage()
	Utility.Wait(1.2)
	SeeHimOff(far, False)
	Utility.Wait(3.0)
	Sound.SetInstanceVolume(tune, 0.45)
	Speak(Man, Line1, LookAtFire, 3.2, 1)
	SeeHimOff(far, False)
	Int cry3 = Screams.Play(LookAtDoor)
	Sound.SetInstanceVolume(cry3, 0.2)
	Speak(Woman, Line2, LookAtDoor, 4.3, 2)
	Speak(Man, Line3, LookAtFire, 5.5, 3)
	SeeHimOff(far, True)
	Man.SetLookAt(LookAtFire)
	Woman.SetLookAt(Koppophon)
	Sound.SetInstanceVolume(tune, 0.8)
	Utility.Wait(5.0)
	Sound.SetInstanceVolume(tune, 0.45)
	Speak(Woman, Line4, Koppophon, 2.4, 4)
	Speak(Man, Line5, LookAtFire, 4.3, 5)
	Sound.SetInstanceVolume(tune, 0.8)
	Utility.Wait(2.0)
	Sound.SetInstanceVolume(tune, 0.45)
	Speak(Woman, Line6, LookAtFire, 5.7, 6)
	Speak(Man, Line7, LookAtFire, 3.0, 7)
	Sound.SetInstanceVolume(tune, 0.8)

	Mark("the last line over the music, " + (Utility.GetCurrentRealTime() - began) + " s into the song")
	; The song comes to its end. She stays where she is, and nothing but her eyes shows what has happened to her.
	While Utility.GetCurrentRealTime() - began < SONG_LAST_BARS
		Utility.Wait(0.1)
	EndWhile
	Mark("the last bars")
	MadEyes(True)
	Woman.SetLookAt(Man)
	; he asks as soon as it is still (user)
	While Utility.GetCurrentRealTime() - began < SONG_IS_OVER
		Utility.Wait(0.1)
	EndWhile
	Mark("silence, she is " + Woman.GetDistance(Man) + " from him, sit state " + Woman.GetSitState())
	Speak(Man, Line8, LookAtFire, 2.3, 8)
	Sound.StopInstance(tune)
	; no answer
	Utility.Wait(1.8)
	; he turns round to her as he asks, and that is the end of it: what follows is left to the player (user)
	Float spotX = ManHearth.X
	Float spotY = ManHearth.Y
	Float spotAngle = ManHearth.GetAngleZ()
	ManHearth.SetPosition(spotX - 8.0, spotY, ManHearth.Z)
	ManHearth.SetAngle(0.0, 0.0, spotAngle + ManHearth.GetHeadingAngle(Woman))
	Man.EvaluatePackage()
	Speak(Man, Line9, Woman, 1.2, 9)
	Float off = Man.GetHeadingAngle(Woman)
	Mark("he turned, " + off + " still to go")
	If Math.Abs(off) > 60.0
		Man.SetAngle(0.0, 0.0, Man.GetAngleZ() + off)
	EndIf
	Utility.Wait(2.3)

	MadEyes(False)
	Man.SetAlpha(0.0, True)
	Woman.SetAlpha(0.0, True)
	Sound.SetInstanceVolume(storm, 0.15)
	Sound.SetInstanceVolume(crackle, 0.4)
	Utility.Wait(0.8)
	Sound.StopInstance(storm)
	Sound.StopInstance(crackle)
	Sound.StopInstance(cry)
	Sound.StopInstance(cry2)
	Sound.StopInstance(cry3)
	Man.Disable(False)
	Woman.Disable(False)
	ManHearth.SetPosition(spotX, spotY, ManHearth.Z)
	ManHearth.SetAngle(0.0, 0.0, spotAngle)
	FireParent.Disable(False)
	SwapBench(False)
	BodyAlpha(0x03FCB6, 1.0, True)
	BodyAlpha(0x03FCB7, 1.0, True)
	; the player ends where the vision began, as in SureAI's
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestopStop(None, None, False)
	Game.EnablePlayerControls()
	playerScript.ResumeRandomHeadTracking()
	_TWW_VisionGhosts.Remove(Woman)
	Woman = placedWoman
	_TWW_VisionGhosts.Remove(Man)
	Man = placedMan
	running = False
	Mark("end, player at " + player.X + ", " + player.Y)
EndFunction
