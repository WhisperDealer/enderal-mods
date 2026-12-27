Scriptname _TWW_ChapelVision Extends Quest
{The chapel: a Magister begs the Abbot to let the survivors go, and the Abbot becomes what the player has just killed. Starts when the player closes a body or chest in the chapel, holding the Dock Tower Key, with the Abbot dead. The effect and fades are SureAI's own.}

Actor Property Abbot Auto
Actor Property Magister Auto
Actor Property Monster Auto
FormList Property VisionRefs Auto
{The two men, for VisionControl. The monster joins later.}
GlobalVariable Property MagisterPlace Auto
{0 at the foot of the stairs, 1 before the Abbot}
ObjectReference Property AbbotMarker Auto
ObjectReference Property MagisterStart Auto
ObjectReference Property MonsterMarker Auto
ObjectReference Property BookMarker Auto

Topic Property Line1 Auto
Topic Property Line2 Auto
Topic Property Line3 Auto
Topic Property Line4 Auto
Topic Property Line5 Auto
Topic Property Line6 Auto
Topic Property Line7 Auto
Topic Property Line8 Auto

Idle Property Pain Auto
Idle Property Cower Auto
EffectShader Property RedShader Auto
EffectShader Property FireShader Auto
VisualEffect Property MemoryFX Auto
ImageSpaceModifier Property BlackHold Auto
ImageSpaceModifier Property FadeBack Auto
Sound Property Heartbeat Auto
Sound Property Whisper Auto
Sound Property ChangeSound Auto
Sound Property DustSound Auto
Sound Property FireBlast Auto
Sound Property FireStorm Auto
Sound Property ManScream Auto
Sound Property FarScreams Auto

Bool Property Played = False Auto Hidden

Bool running = False
Int tries = 0
; Add no property here once this has shipped to a save: look new things up with GetFormFromFile.

ObjectReference Function Theirs(Int aiID)
	Return Game.GetFormFromFile(aiID, "EAM SE - Enderal Apothecarii Monastery.esp") as ObjectReference
EndFunction

Bool Function InChapel()
	Cell chapel = Game.GetFormFromFile(0x00145F, "EAM SE - Enderal Apothecarii Monastery.esp") as Cell
	Return chapel && Game.GetPlayer().GetParentCell() == chapel
EndFunction

Bool Function KeyTaken()
	Form towerKey = Game.GetFormFromFile(0x06D586, "EAM SE - Enderal Apothecarii Monastery.esp")
	Actor corpse = Theirs(0x042F60) as Actor
	Return towerKey && Game.GetPlayer().GetItemCount(towerKey) > 0 && (!corpse || corpse.IsDead() || corpse.IsDisabled())
EndFunction

Event OnInit()
	RegisterForMenu("ContainerMenu")
EndEvent

Event OnMenuClose(String asMenu)
	If Played || running || asMenu != "ContainerMenu" || !InChapel()
		Return
	EndIf
	Bool taken = KeyTaken()
	Debug.Trace("[TwwChapel] a container was closed in the chapel, key taken from the dead Abbot " + taken)
	If taken
		running = True
		tries = 0
		RegisterForSingleUpdate(0.3)
	EndIf
EndEvent

; Others may still be fighting in the chapel: the scene waits for them, up to two minutes.
Event OnUpdate()
	If !running || Played
		Return
	EndIf
	If !InChapel() || tries > 120
		running = False
	ElseIf Game.GetPlayer().IsInCombat() || Utility.IsInMenuMode()
		tries += 1
		RegisterForSingleUpdate(1.0)
	Else
		Play()
	EndIf
EndEvent

Function Mark(String asWhat)
	Debug.Trace("[TwwChapel] " + asWhat + " at " + Utility.GetCurrentRealTime() + " s")
EndFunction

; Say() turns the speaker's head to the player, so the look is set again once the line has begun.
; afSeconds is the recording's length and half a second: a man still speaking drops his next line.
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

Function Show(Actor akGhost, ObjectReference akWhere)
	akGhost.MoveTo(akWhere)
	akGhost.Enable(False)
	akGhost.SetAlpha(0.0)
	_00E_Func_WaitForRef.WaitForReferenceToLoad(akGhost)
	akGhost.SetAlpha(0.0)
	akGhost.SetGhost(True)
	akGhost.EvaluatePackage()
EndFunction

; The heap beside the pulpit: nobody has burned yet when the scene begins.
Function ShowBody(Int aiID, Bool abShow)
	ObjectReference body = Theirs(aiID)
	If body
		If abShow
			body.EnableNoWait()
		Else
			body.DisableNoWait()
		EndIf
	Else
		Debug.Trace("[TwwChapel] no body " + aiID)
	EndIf
EndFunction

Function ShowBodies(Bool abShow)
	ShowBody(0x020BC2, abShow)
	ShowBody(0x020BC3, abShow)
	ShowBody(0x0B68D2, abShow)
	ShowBody(0x0B68D3, abShow)
	ShowBody(0x0B68D4, abShow)
EndFunction

Function Play()
	Mark("start, quest running " + IsRunning())
	Played = True
	UnregisterForMenu("ContainerMenu")
	Actor player = Game.GetPlayer()
	_00E_PlayerFunctions playerScript = player as _00E_PlayerFunctions
	Actor corpse = Theirs(0x042F60) as Actor
	_FS_TheriantrophistControlQuest.TransformBackIfTransformed()
	; as in SureAI's visions, the player may walk about and look, and nothing else
	Game.DisablePlayerControls(False, True, True, False, True, True, True, False)
	Game.ForceFirstPerson()
	playerScript.StopRandomHeadTracking()

	MagisterPlace.SetValueInt(0)
	; made new for the scene (_TWW_VisionGhosts); the placed ones come back at its end
	Actor placedAbbot = Abbot
	Abbot = _TWW_VisionGhosts.Make(Abbot, 0xE5D, AbbotMarker)
	Actor placedMagister = Magister
	Magister = _TWW_VisionGhosts.Make(Magister, 0xE5E, MagisterStart)
	Actor placedMonster = Monster
	Monster = _TWW_VisionGhosts.Make(Monster, 0xE5F, MonsterMarker)
	Show(Abbot, AbbotMarker)
	Show(Magister, MagisterStart)
	Abbot.SetLookAt(BookMarker)
	Magister.SetLookAt(Abbot)
	If corpse
		corpse.SetAlpha(0.0)
	EndIf
	ShowBodies(False)
	Mark("player " + player.X + ", " + player.Y + ", " + player.Z + ", " + player.GetDistance(Abbot) + " from the Abbot")
	; He was bent over a body. Turned on the spot, not moved, so that he sees who is speaking.
	player.SetAngle(0.0, 0.0, player.GetAngleZ() + player.GetHeadingAngle(Abbot))
	_TWW_VisionGhosts.Settle(Abbot, AbbotMarker)
	_TWW_VisionGhosts.Settle(Magister, MagisterStart)
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestop(None)
	_TWW_VisionGhosts.Glow(Abbot)
	_TWW_VisionGhosts.Glow(Magister)
	Mark("effect on")
	Abbot.SetLookAt(BookMarker)
	Magister.SetLookAt(Abbot)
	Utility.Wait(1.5)

	MagisterPlace.SetValueInt(1)
	Magister.EvaluatePackage()
	Utility.Wait(0.4)
	Speak(Magister, Line1, Abbot, 4.4, 1)
	Speak(Abbot, Line2, BookMarker, 2.4, 2)
	Speak(Magister, Line3, Abbot, 2.1, 3)
	; he looks up only for "But I still hear it"
	Speak(Abbot, Line4, BookMarker, 2.4, 4)
	Abbot.SetLookAt(Magister)
	Utility.Wait(2.1)

	Int beat = Heartbeat.Play(player)
	Int murmur = Whisper.Play(Abbot)
	RedShader.Play(Abbot)
	Utility.Wait(0.5)
	Speak(Magister, Line5, Abbot, 2.5, 5)
	Bool bent = Abbot.PlayIdle(Pain)
	Mark("bent double " + bent)
	Speak(Abbot, Line6, BookMarker, 5.0, 6)
	Speak(Abbot, Line7, Magister, 4.0, 7)
	Bool cowers = Magister.PlayIdle(Cower)
	Mark("the Magister cowers " + cowers)
	Utility.Wait(1.4)

	; "The gifts from the winged ones": it comes up behind him, and he goes out as it does. It stands a
	; step back, because two bodies in one place push each other away.
	Int change = ChangeSound.Play(Abbot)
	Show(Monster, MonsterMarker)
	RedShader.Play(Monster)
	MemoryFX.Play(Monster)
	Monster.SetAlpha(0.5, True)
	Mark("the monster, loaded " + Monster.Is3DLoaded() + ", at " + Monster.X + ", " + Monster.Y)
	Utility.Wait(1.2)
	MemoryFX.Stop(Abbot)
	RedShader.Stop(Abbot)
	Abbot.SetAlpha(0.0, True)
	DustSound.Play(Monster)
	Utility.Wait(1.5)
	Monster.SetLookAt(Magister)
	; the Abbot, unseen, still has the voice: the monster's own kind has none
	Speak(Abbot, Line8, Magister, 4.3, 8)

	FireBlast.Play(Magister)
	FireShader.Play(Magister)
	Int cry = ManScream.Play(Magister)
	Utility.Wait(1.1)
	BlackHold.Apply()
	Mark("black")
	Int storm = FireStorm.Play(player)
	Sound.StopInstance(beat)
	Utility.Wait(0.8)
	Int crowd = FarScreams.Play(player)
	; The black is the end of the vision (user, 2026-12-26): all is put back in the dark, and the light
	; returns on the present.
	FireShader.Stop(Magister)
	MemoryFX.Stop(Magister)
	RedShader.Stop(Monster)
	MemoryFX.Stop(Monster)
	Monster.ClearLookAt()
	Magister.Disable(False)
	Abbot.Disable(False)
	Monster.Disable(False)
	ShowBodies(True)
	If corpse
		corpse.SetAlpha(1.0)
	EndIf
	Utility.Wait(1.2)
	FireBlast.Play(player)
	Utility.Wait(1.8)
	; the player ends where he was when it began, as in SureAI's visions
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestopStop(None, None, False)
	Utility.Wait(1.0)
	Sound.StopInstance(murmur)
	Sound.StopInstance(change)
	Sound.StopInstance(cry)
	Sound.StopInstance(storm)
	Sound.StopInstance(crowd)
	BlackHold.PopTo(FadeBack)
	Mark("light again, in the present")
	Game.EnablePlayerControls()
	playerScript.ResumeRandomHeadTracking()
	Utility.Wait(1.0)
	; whatever happened above, nobody is left in the dark
	BlackHold.Remove()
	_TWW_VisionGhosts.Remove(Abbot)
	Abbot = placedAbbot
	_TWW_VisionGhosts.Remove(Magister)
	Magister = placedMagister
	_TWW_VisionGhosts.Remove(Monster)
	Monster = placedMonster
	running = False
	Mark("end, player at " + player.X + ", " + player.Y)
EndFunction
