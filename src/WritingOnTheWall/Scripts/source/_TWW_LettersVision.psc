Scriptname _TWW_LettersVision Extends Quest
{The Administration, upstairs, before the outbreak: he writes to the families of the dead while she cooks. As he reads the letters out the Red Madness takes him, and the pages are blank. He kills her by the hearth, where her body lies, tells her to wait, and goes down to where his own does. Starts when the player comes near (_TWW_LettersTrigger). The effect is SureAI's own.}

Actor Property Man Auto
Actor Property Woman Auto
FormList Property VisionRefs Auto
{Both ghosts, for VisionControl.}
GlobalVariable Property ManPlace Auto
{0 writing at the table, 1 at her with the knife, 2 to his desk downstairs}
GlobalVariable Property WomanPlace Auto
{0 at the pot, 1 at the table, 2 backed away to where her body lies}
ObjectReference Property Chair Auto
ObjectReference Property Stove Auto
ObjectReference Property Sheet Auto
{The page he is writing on.}
ObjectReference Property WomanTable Auto
ObjectReference Property LookPages Auto
ObjectReference Property LookPot Auto
ObjectReference Property LookStairs Auto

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

Weapon Property Knife Auto
TextureSet Property EyesMad Auto
Sound Property Wind Auto
Sound Property Heartbeat Auto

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
	Debug.Trace("[TwwLetters] the player is in the box")
	RegisterForSingleUpdate(0.1)
EndFunction

; The box only wakes this.
Event OnUpdate()
	If !running || Played
		Return
	EndIf
	Actor player = Game.GetPlayer()
	Float away = player.GetDistance(WomanTable)
	If player.GetParentCell() != WomanTable.GetParentCell() || away > 900.0
		running = False
		Debug.Trace("[TwwLetters] the player left")
	ElseIf away > 430.0 || player.Z < 230.0 || player.Z > 420.0 || player.IsInCombat() || Utility.IsInMenuMode()
		RegisterForSingleUpdate(0.3)
	Else
		Play()
	EndIf
EndEvent

Function Mark(String asWhat)
	Debug.Trace("[TwwLetters] " + asWhat + " at " + Utility.GetCurrentRealTime() + " s")
EndFunction

; Say() turns the speaker's head to the player, so the look is set again once the line has begun.
; afSeconds is the recording's length and half a second: one still speaking drops the next line.
Function Speak(Actor akWho, Topic akLine, ObjectReference akLook, Float afSeconds, Int aiNumber)
	Mark("line " + aiNumber + ", loaded " + akWho.Is3DLoaded() + ", sit state " + akWho.GetSitState() + ", at " + akWho.X + ", " + akWho.Y + ", " + akWho.Z)
	akWho.SetLookAt(akLook)
	akWho.Say(akLine)
	Utility.Wait(0.1)
	akWho.SetLookAt(akLook)
	Utility.Wait(0.4)
	akWho.SetLookAt(akLook)
	Utility.Wait(afSeconds - 0.5)
EndFunction

; The light in his eyes: the texture alone is too dull to be seen in a vision (20-mad-eyes.ps1).
Function MadEyes(Bool abOn)
	VisualEffect glow = Game.GetFormFromFile(0x000EE2, "Master Tomes - The Writing on the Wall.esp") as VisualEffect
	If !glow
		Mark("no eye effect")
	ElseIf abOn
		Man.SetEyeTexture(EyesMad)
		glow.Play(Man)
	Else
		glow.Stop(Man)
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
		Mark("no body " + aiID)
	EndIf
EndFunction

Function SendMan(Int aiPlace)
	ManPlace.SetValueInt(aiPlace)
	Man.EvaluatePackage()
EndFunction

Function SendWoman(Int aiPlace)
	WomanPlace.SetValueInt(aiPlace)
	Woman.EvaluatePackage()
EndFunction

; One who has not set off is put down where they are and sent again (as in the last song).
Function SeeOff(Actor akGhost, Float afFromX, Float afFromY)
	Float dx = akGhost.X - afFromX
	Float dy = akGhost.Y - afFromY
	Float gone = Math.sqrt(dx * dx + dy * dy)
	Mark("gone " + gone + ", sit state " + akGhost.GetSitState() + ", package " + akGhost.GetCurrentPackage())
	If gone < 20.0
		akGhost.MoveTo(akGhost)
		akGhost.EvaluatePackage()
	EndIf
EndFunction

; She dies where her body lies: the hips of the body as it is lying now, or the plugin's spot for it if they cannot be
; read. He stands at arm's length from there, on the table's side.
Function SetMarks(ObjectReference akBack, ObjectReference akStrike)
	Float x = 173.0
	Float y = -716.0
	ObjectReference body = Theirs(0x03FCD6)
	If body && body.Is3DLoaded()
		Float hipX = NetImmerse.GetNodeWorldPositionX(body, "NPC Pelvis [Pelv]", False)
		Float hipY = NetImmerse.GetNodeWorldPositionY(body, "NPC Pelvis [Pelv]", False)
		Mark("her body's hips at " + hipX + ", " + hipY)
		If Math.Abs(hipX - x) < 50.0 && Math.Abs(hipY - y) < 50.0
			x = hipX
			y = hipY
		EndIf
	EndIf
	Float dx = WomanTable.X - x
	Float dy = WomanTable.Y - y
	Float apart = Math.sqrt(dx * dx + dy * dy)
	akBack.SetPosition(x, y, WomanTable.Z)
	akStrike.SetPosition(x + dx / apart * 70.0, y + dy / apart * 70.0, WomanTable.Z)
	akBack.SetAngle(0.0, 0.0, akBack.GetAngleZ() + akBack.GetHeadingAngle(akStrike))
	akStrike.SetAngle(0.0, 0.0, akStrike.GetAngleZ() + akStrike.GetHeadingAngle(akBack))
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

	; not properties: a save from the first test runs this quest without them
	ObjectReference back = Game.GetFormFromFile(0x000F4F, "Master Tomes - The Writing on the Wall.esp") as ObjectReference
	ObjectReference strike = Game.GetFormFromFile(0x000F51, "Master Tomes - The Writing on the Wall.esp") as ObjectReference
	Idle killMove = Game.GetFormFromFile(0x0F469B, "Skyrim.esm") as Idle
	Sound stab = Game.GetFormFromFile(0x0137D4, "Skyrim.esm") as Sound
	Sound gore = Game.GetFormFromFile(0x000E25, "Master Tomes - The Writing on the Wall.esp") as Sound
	Sound bodyFall = Game.GetFormFromFile(0x07BB9C, "Skyrim.esm") as Sound
	Mark("marks " + back + ", " + strike + "; " + killMove + ", " + stab + ", " + gore + ", " + bodyFall)
	SetMarks(back, strike)

	ManPlace.SetValueInt(0)
	WomanPlace.SetValueInt(0)
	Chair.Enable(False)
	Stove.Enable(False)
	Sheet.Enable(False)
	; made new for the scene (_TWW_VisionGhosts); the placed ones come back at its end
	Actor placedMan = Man
	Man = _TWW_VisionGhosts.Make(Man, 0xF44, Chair)
	Actor placedWoman = Woman
	Woman = _TWW_VisionGhosts.Make(Woman, 0xF46, Stove)
	Show(Man, Chair)
	Show(Woman, Stove)
	BodyAlpha(0x03FCD6, 0.0)
	BodyAlpha(0x03FCD4, 0.0)
	Float waited = 0.0
	While waited < 5.0 && (Man.GetSitState() < 3 || Woman.GetSitState() < 3)
		Utility.Wait(0.25)
		waited += 0.25
	EndWhile
	Mark("he sits " + Man.GetSitState() + ", she stirs " + Woman.GetSitState() + " after " + waited + "; he at " + Man.X + ", " + Man.Y + "; she at " + Woman.X + ", " + Woman.Y)
	_TWW_VisionGhosts.Settle(Man, Chair)
	_TWW_VisionGhosts.Settle(Woman, Stove)
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestop(None)
	_TWW_VisionGhosts.Glow(Man)
	_TWW_VisionGhosts.Glow(Woman)
	Mark("effect on")
	Man.SetLookAt(Sheet)
	Woman.SetLookAt(LookPot)
	Int storm = Wind.Play(LookStairs)
	Sound.SetInstanceVolume(storm, 0.2)
	Utility.Wait(2.5)

	Speak(Woman, Line1, LookPot, 3.9, 1)
	Speak(Man, Line2, Sheet, 10.4, 2)
	Speak(Woman, Line3, LookPot, 2.5, 3)
	Speak(Man, Line4, Sheet, 8.1, 4)
	Speak(Woman, Line5, Man, 2.4, 5)
	Speak(Man, Line6, Woman, 4.5, 6)
	Utility.Wait(0.5)
	Speak(Man, Line7, Sheet, 10.8, 7)

	; she leaves the pot
	Float wasX = Woman.X
	Float wasY = Woman.Y
	SendWoman(1)
	Speak(Woman, Line8, Man, 3.3, 8)
	SeeOff(Woman, wasX, wasY)
	; it takes him now, and nothing but his eyes shows it
	Int beat = Heartbeat.Play(player)
	MadEyes(True)
	Speak(Man, Line9, Sheet, 8.6, 9)
	Float left = Woman.GetDistance(WomanTable)
	Mark("she is " + left + " from the table")
	If left > 90.0
		Woman.SetAlpha(0.0, True)
		Utility.Wait(0.8)
		Woman.MoveTo(WomanTable)
		Woman.SetAlpha(0.5, True)
	EndIf
	Speak(Woman, Line10, Man, 1.8, 10)
	Man.SetLookAt(Woman)
	Utility.Wait(1.0)
	Speak(Woman, Line11, LookPages, 4.2, 11)

	; he gets up as he says it, and she backs away from him to where her body lies
	wasX = Man.X
	wasY = Man.Y
	Man.EquipItem(Knife, True, True)
	SendMan(1)
	SendWoman(2)
	Speak(Man, Line12, Woman, 2.5, 12)
	SeeOff(Man, wasX, wasY)
	Woman.SetLookAt(Man)
	waited = 0.0
	Bool turned = False
	While waited < 7.0 && (Man.GetDistance(Woman) > 95.0 || !Man.IsWeaponDrawn() || waited < 1.0)
		If Man.GetSitState() == 0 && !Man.IsWeaponDrawn()
			Man.DrawWeapon()
		EndIf
		If !turned && Woman.GetDistance(back) < 25.0
			; she turns to him where she has got to
			back.SetAngle(0.0, 0.0, back.GetAngleZ() + back.GetHeadingAngle(Man))
			Woman.EvaluatePackage()
			turned = True
		EndIf
		Utility.Wait(0.2)
		waited += 0.2
	EndWhile
	Mark("the blow, " + Man.GetDistance(Woman) + " apart after " + waited + ", knife out " + Man.IsWeaponDrawn() + ", she is " + Woman.GetDistance(back) + " from her mark, turned " + Woman.GetHeadingAngle(Man) + " away")
	If Man.GetDistance(Woman) > 130.0
		Man.SetAlpha(0.0, True)
		Utility.Wait(0.6)
		Man.MoveTo(strike)
		Man.SetAlpha(0.5, True)
		Man.DrawWeapon()
		Utility.Wait(0.6)
	EndIf
	; both play one animation and the victim dies of it, so neither may be protected (18)
	Woman.SetGhost(False)
	Man.SetGhost(False)
	Bool struck = Man.PlayIdleWithTarget(killMove, Woman)
	Int again = 0
	While !struck && again < 5
		Man.DrawWeapon()
		Utility.Wait(0.4)
		struck = Man.PlayIdleWithTarget(killMove, Woman)
		If !struck
			; refused after a load, where this one was taken (the dormitory's cellar, 2026-12-27)
			struck = Man.PlayIdleWithTarget(Game.GetFormFromFile(0x0F469A, "Skyrim.esm") as Idle, Woman)
		EndIf
		again += 1
	EndWhile
	Mark("kill move took " + struck + " after " + again + " more tries")
	; the blade lands half a second into it, and the move is 2.7 seconds long
	Utility.Wait(0.5)
	stab.Play(Woman)
	gore.Play(Woman)
	Utility.Wait(1.3)
	bodyFall.Play(Woman)
	Utility.Wait(0.9)
	If !Woman.IsDead()
		Mark("the move did not kill her")
		Woman.Kill(Man)
	EndIf
	Man.SetGhost(True)
	Mark("she is dead " + Woman.IsDead() + " at " + Woman.X + ", " + Woman.Y)
	Sound.StopInstance(beat)
	Utility.Wait(0.8)

	; he tells her body to wait, and goes down to where his own lies
	Speak(Man, Line13, Woman, 1.9, 13)
	wasX = Man.X
	wasY = Man.Y
	Man.SheatheWeapon()
	SendMan(2)
	Utility.Wait(1.8)
	SeeOff(Man, wasX, wasY)
	Man.ClearLookAt()
	waited = 0.0
	While waited < 6.0 && Man.Z > 238.0
		Utility.Wait(0.2)
		waited += 0.2
	EndWhile
	Mark("he is at " + Man.X + ", " + Man.Y + ", " + Man.Z + " after " + waited)

	MadEyes(False)
	Man.SetAlpha(0.0, True)
	Woman.SetAlpha(0.0, True)
	Utility.Wait(0.8)
	Sound.StopInstance(storm)
	Man.Disable(False)
	Woman.Disable(False)
	Chair.Disable(False)
	Stove.Disable(False)
	Sheet.Disable(False)
	BodyAlpha(0x03FCD6, 1.0, True)
	BodyAlpha(0x03FCD4, 1.0, True)
	; the player ends where the vision began, as in SureAI's
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestopStop(None, None, False)
	Game.EnablePlayerControls()
	playerScript.ResumeRandomHeadTracking()
	_TWW_VisionGhosts.Remove(Man)
	Man = placedMan
	_TWW_VisionGhosts.Remove(Woman)
	Woman = placedWoman
	running = False
	Mark("end, player at " + player.X + ", " + player.Y + ", " + player.Z)
EndFunction
