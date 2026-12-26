Scriptname _TSC_CellarVision Extends Quest
{The dormitory's cellar: three survivors at the locked cabinet, and what jealousy makes of one of them. Starts when the player comes near their bodies (_TSC_CellarTrigger). The effect and fades are SureAI's own.}

Actor Property Woman Auto
Actor Property Man Auto
Actor Property Apothecarius Auto
FormList Property VisionRefs Auto
{All three, for VisionControl.}
GlobalVariable Property ManPlace Auto
{0 behind the Apothecarius, 1 on the rug}
GlobalVariable Property WomanPlace Auto
{0 by the bedrolls, 1 before the man, 2 at the cabinet, 3 before the man with the dagger out, 4 after the Apothecarius with it}
ObjectReference Property CabinetSpot Auto
ObjectReference Property ManStart Auto
ObjectReference Property ManMeet Auto
ObjectReference Property WomanStart Auto
ObjectReference Property LookAtCabinet Auto
Weapon Property Dagger Auto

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

Idle Property ExamineWall Auto
Idle Property DoorBang Auto
Idle Property KillMove Auto
TextureSet Property EyesSane Auto
TextureSet Property EyesMad Auto
VisualEffect Property MemoryFX Auto
ImageSpaceModifier Property FadeOut Auto
ImageSpaceModifier Property BlackHold Auto
ImageSpaceModifier Property FadeBack Auto
Sound Property Heartbeat Auto
Sound Property Whisper Auto
Sound Property Rattle Auto
Sound Property Knock Auto
Sound Property Stab Auto
Sound Property Gore Auto
Sound Property PullOut Auto
Sound Property BodyFall Auto

Bool Property Played = False Auto Hidden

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
	Debug.Trace("[TscCellar] the player is in the box")
	RegisterForSingleUpdate(0.1)
EndFunction

; The box only wakes this. The scene begins once the player is close, on this floor, and out of any
; fight; it gives up when they walk away, and the box wakes it again.
Event OnUpdate()
	If !running || Played
		Return
	EndIf
	Actor player = Game.GetPlayer()
	Float away = player.GetDistance(ManMeet)
	If player.GetParentCell() != ManMeet.GetParentCell() || away > 900.0
		running = False
		Debug.Trace("[TscCellar] the player left")
	ElseIf away > 280.0 || player.Z > -150.0 || player.IsInCombat() || Utility.IsInMenuMode()
		RegisterForSingleUpdate(0.3)
	Else
		Play()
	EndIf
EndEvent

Function Mark(String asWhat)
	Debug.Trace("[TscCellar] " + asWhat + " at " + Utility.GetCurrentRealTime() + " s")
EndFunction

; Say() turns the speaker's head to the player, so the look is set again once the line has begun.
; A speaker who is still speaking drops the next line: the same one never speaks twice running here.
Function Speak(Actor akWho, Topic akLine, ObjectReference akLook, Float afSeconds, Int aiNumber)
	Mark("line " + aiNumber + ", loaded " + akWho.Is3DLoaded() + ", at " + akWho.X + ", " + akWho.Y)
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
	VisualEffect glow = Game.GetFormFromFile(0x000EE0, "Master Tomes.esp") as VisualEffect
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

Function SendMan(Int aiPlace)
	ManPlace.SetValueInt(aiPlace)
	Man.EvaluatePackage()
EndFunction

Function SendWoman(Int aiPlace)
	WomanPlace.SetValueInt(aiPlace)
	Woman.EvaluatePackage()
EndFunction

Function BodyAlpha(Int aiID, Float afAlpha)
	Actor body = Theirs(aiID) as Actor
	If body
		body.SetAlpha(afAlpha)
	Else
		Debug.Trace("[TscCellar] no body " + aiID)
	EndIf
EndFunction

Function BodiesAlpha(Float afAlpha)
	BodyAlpha(0x03FCBC, afAlpha)
	BodyAlpha(0x03FCBD, afAlpha)
	BodyAlpha(0x03FCBF, afAlpha)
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
	WomanPlace.SetValueInt(0)
	Show(Apothecarius, CabinetSpot)
	Show(Man, ManStart)
	Show(Woman, WomanStart)
	; her body has the eyes of the possessed; until the madness takes her she has her own
	Woman.SetEyeTexture(EyesSane)
	BodiesAlpha(0.0)
	Bool examines = Apothecarius.PlayIdle(ExamineWall)
	Man.SetLookAt(LookAtCabinet)
	Woman.SetLookAt(LookAtCabinet)
	Mark("player " + player.X + ", " + player.Y + "; examines the cabinet " + examines)
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestop(VisionRefs)
	Mark("effect on")
	Man.SetLookAt(LookAtCabinet)
	Woman.SetLookAt(LookAtCabinet)
	Rattle.Play(LookAtCabinet)
	Utility.Wait(1.2)
	Rattle.Play(LookAtCabinet)
	Utility.Wait(0.5)

	Speak(Apothecarius, Line1, LookAtCabinet, 4.1, 1)
	Speak(Man, Line2, LookAtCabinet, 5.4, 2)
	Speak(Woman, Line3, Man, 2.4, 3)
	; he turns and comes to her while he explains, and she comes to him
	SendMan(1)
	Speak(Man, Line4, Woman, 4.5, 4)
	SendWoman(1)
	Speak(Woman, Line5, Man, 5.7, 5)
	Speak(Man, Line6, Woman, 5.4, 6)
	Rattle.Play(LookAtCabinet)
	Speak(Apothecarius, Line7, LookAtCabinet, 2.9, 7)

	Int beat = Heartbeat.Play(player)
	Int murmur = Whisper.Play(Woman)
	; nothing but her eyes shows it (user, 2026-12-26: no red glow)
	MadEyes(True)
	Speak(Woman, Line8, Man, 5.2, 8)
	Woman.EquipItem(Dagger, True, True)
	Speak(Man, Line9, Woman, 4.4, 9)
	; the dagger comes out as she says it. Place 3 is where she stands already, in a package that keeps
	; the weapon out: without one the game put it away again.
	SendWoman(3)
	Woman.DrawWeapon()
	Speak(Woman, Line10, Man, 1.9, 10)

	Float waited = 0.0
	While waited < 1.5 && (!Woman.IsWeaponDrawn() || Woman.GetDistance(Man) > 100.0)
		Utility.Wait(0.1)
		waited += 0.1
	EndWhile
	Mark("the blow, " + Woman.GetDistance(Man) + " apart, weapon drawn " + Woman.IsWeaponDrawn() + " after " + waited)
	; both play one animation and the victim dies of it, so neither may be protected
	Man.SetGhost(False)
	Woman.SetGhost(False)
	Bool struck = Woman.PlayIdleWithTarget(KillMove, Man)
	; refused while the dagger is not out (seen in the log of the first test): tried again, and he dies in any case
	Int again = 0
	While !struck && again < 5
		Woman.DrawWeapon()
		Utility.Wait(0.4)
		struck = Woman.PlayIdleWithTarget(KillMove, Man)
		again += 1
	EndWhile
	Mark("kill move took " + struck + " after " + again + " more tries, weapon drawn " + Woman.IsWeaponDrawn())
	; The blade lands half a second into it, and the move is 2.7 seconds long. This one is seen.
	Utility.Wait(0.5)
	Stab.Play(Man)
	Gore.Play(Man)
	Utility.Wait(1.0)
	; the Apothecarius turns round at the noise
	Float spotX = CabinetSpot.X
	Float spotY = CabinetSpot.Y
	Float spotAngle = CabinetSpot.GetAngleZ()
	Idle stopIdle = Game.GetFormFromFile(0x10D9EE, "Skyrim.esm") as Idle
	If stopIdle
		Apothecarius.PlayIdle(stopIdle)
	EndIf
	CabinetSpot.SetPosition(spotX, spotY - 8.0, CabinetSpot.Z)
	CabinetSpot.SetAngle(0.0, 0.0, spotAngle + CabinetSpot.GetHeadingAngle(Woman))
	Apothecarius.EvaluatePackage()
	Apothecarius.SetLookAt(Woman)
	Utility.Wait(0.4)
	BodyFall.Play(Man)
	Utility.Wait(0.8)
	If !Man.IsDead()
		Mark("the move did not kill him")
		Man.Kill(Woman)
	EndIf
	Float off = Apothecarius.GetHeadingAngle(Woman)
	If Math.Abs(off) > 60.0
		Apothecarius.SetAngle(0.0, 0.0, Apothecarius.GetAngleZ() + off)
	EndIf
	Mark("he is dead " + Man.IsDead() + ", the Apothecarius was turned " + off + " away")

	; she comes for him with the dagger, and the picture goes before she reaches him
	Woman.ClearLookAt()
	Woman.SetLookAt(Apothecarius)
	SendWoman(4)
	Speak(Apothecarius, Line11, Woman, 1.6, 11)
	BlackHold.Apply()
	Mark("black, she is " + Woman.GetDistance(Apothecarius) + " from him, weapon drawn " + Woman.IsWeaponDrawn())
	; he is cut off in the middle of a word
	Utility.Wait(0.5)
	Stab.Play(player)
	Gore.Play(player)
	Utility.Wait(0.6)
	PullOut.Play(player)
	Utility.Wait(0.4)
	Stab.Play(player)
	Utility.Wait(0.6)
	BodyFall.Play(player)

	CabinetSpot.SetPosition(spotX, spotY, CabinetSpot.Z)
	CabinetSpot.SetAngle(0.0, 0.0, spotAngle)
	MemoryFX.Stop(Man)
	MemoryFX.Stop(Apothecarius)
	Man.Disable(False)
	Apothecarius.Disable(False)
	MadEyes(False)
	Woman.SheatheWeapon()
	Woman.UnequipItem(Dagger, False, True)
	Woman.ClearLookAt()
	WomanPlace.SetValueInt(2)
	Woman.Disable(False)
	Show(Woman, CabinetSpot)
	MadEyes(True)
	MemoryFX.Play(Woman)
	Woman.SetLookAt(LookAtCabinet)
	Utility.Wait(1.2)
	Woman.SetAlpha(0.5)
	Bool knocks = Woman.PlayIdle(DoorBang)
	BlackHold.PopTo(FadeBack)
	Mark("light again, she knocks " + knocks + ", at " + Woman.X + ", " + Woman.Y)
	Int tap = Knock.Play(LookAtCabinet)
	Sound.SetInstanceVolume(tap, 0.5)
	Utility.Wait(2.2)
	Speak(Woman, Line12, LookAtCabinet, 4.3, 12)

	; The black is the end of the vision: all is put back in the dark, and the light returns on the present.
	FadeOut.Apply()
	Utility.Wait(2.8)
	FadeOut.PopTo(BlackHold)
	Utility.Wait(0.3)
	Mark("black, the end")
	Sound.StopInstance(beat)
	Sound.StopInstance(murmur)
	Sound.StopInstance(tap)
	MemoryFX.Stop(Woman)
	MadEyes(False)
	Woman.Disable(False)
	BodiesAlpha(1.0)
	; the player ends where the vision began, as in SureAI's
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestopStop(None, None, False)
	Utility.Wait(1.0)
	BlackHold.PopTo(FadeBack)
	Mark("light again, in the present")
	Game.EnablePlayerControls()
	playerScript.ResumeRandomHeadTracking()
	Utility.Wait(1.0)
	; whatever happened above, nobody is left in the dark
	FadeOut.Remove()
	BlackHold.Remove()
	running = False
	Mark("end, player at " + player.X + ", " + player.Y)
EndFunction
