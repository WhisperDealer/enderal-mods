Scriptname _TWW_WardenVision Extends Quest
{The Myrad Warden's tower: he and the woman the monastery would never let in, in the storm, after the Myrad was killed. The Red Madness takes her while she warms him. Starts when the player closes his diary in the tower. The effect, fades and storm are SureAI's own.}

Actor Property Man Auto
Actor Property Woman Auto
FormList Property VisionRefs Auto
{Both ghosts, for VisionControl.}
ObjectReference Property ManMarker Auto
ObjectReference Property WomanMarker Auto
ObjectReference Property PlayerSpot Auto
{Where the player is put if they stand where the two are to be.}
ObjectReference Property Flame Auto
{A marker between them: what they look at, and where the fire is heard. There is no flame to see (user).}
ObjectReference Property FlameLight Auto
ObjectReference Property FlameLightBig Auto
ObjectReference Property Below Auto
{Out over the yard: where the screams come from.}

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

TextureSet Property EyesMad Auto
EffectShader Property FireShader Auto
Weather Property Storm Auto
ImageSpaceModifier Property Flare Auto
ImageSpaceModifier Property BlackHold Auto
ImageSpaceModifier Property FadeBack Auto
Sound Property Wind Auto
Sound Property Embers Auto
Sound Property Screams Auto
Sound Property Heartbeat Auto
Sound Property Ignite Auto

Bool Property Played = False Auto Hidden

Bool running = False
Int tries = 0
; Add no property here once this has shipped to a save: look new things up with GetFormFromFile.

ObjectReference Function Theirs(Int aiID)
	Return Game.GetFormFromFile(aiID, "EAM SE - Enderal Apothecarii Monastery.esp") as ObjectReference
EndFunction

; In the tower's room: near the two marks, and up there, not in the yard below.
Bool Function InTower()
	Actor player = Game.GetPlayer()
	If player.GetWorldSpace() != ManMarker.GetWorldSpace()
		Return False
	EndIf
	Return player.GetDistance(ManMarker) < 450.0 && Math.Abs(player.Z - ManMarker.Z) < 120.0
EndFunction

Event OnInit()
	RegisterForMenu("Book Menu")
EndEvent

; His diary is the only book up there, so whichever way it was opened, this is it.
Event OnMenuClose(String asMenu)
	If Played || running || asMenu != "Book Menu" || !InTower()
		Return
	EndIf
	Debug.Trace("[TwwWarden] a book was closed in the tower")
	running = True
	tries = 0
	RegisterForSingleUpdate(0.3)
EndEvent

Event OnUpdate()
	If !running || Played
		Return
	EndIf
	If !InTower() || tries > 60
		running = False
	ElseIf Game.GetPlayer().IsInCombat() || Utility.IsInMenuMode()
		tries += 1
		RegisterForSingleUpdate(1.0)
	Else
		Play()
	EndIf
EndEvent

Function Mark(String asWhat)
	Debug.Trace("[TwwWarden] " + asWhat + " at " + Utility.GetCurrentRealTime() + " s")
EndFunction

; Say() turns the speaker's head to the player, so the look is set again once the line has begun.
; afSeconds is the recording's length and half a second: one still speaking drops the next line.
Function Speak(Actor akWho, Topic akLine, ObjectReference akLook, Float afSeconds, Int aiNumber)
	Hold(Man, ManMarker)
	Hold(Woman, WomanMarker)
	Mark("line " + aiNumber + ", loaded " + akWho.Is3DLoaded() + ", at " + akWho.X + ", " + akWho.Y + ", " + akWho.Z)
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

; SureAI's wounded poses, sitting on the floor: 01 is the one from the Cleansing, propped on both hands (hers),
; 03 has an arm round himself and the head hanging (his).
Function Pose(Actor akGhost)
	Int idleID = 0x0B8F19
	String fallback = "IdleWounded_01"
	If akGhost == Man
		idleID = 0x0B8F1B
		fallback = "IdleWounded_03"
	EndIf
	Idle sit = Game.GetFormFromFile(idleID, "Skyrim.esm") as Idle
	Bool done = sit && akGhost.PlayIdle(sit)
	If !done
		Debug.SendAnimationEvent(akGhost, fallback)
	EndIf
	Mark(fallback + " " + done)
EndFunction

Function Pin(Actor akGhost, ObjectReference akWhere)
	akGhost.SetVehicle(None)
	akGhost.SetPosition(akWhere.X, akWhere.Y, akWhere.Z)
	akGhost.SetAngle(0.0, 0.0, akWhere.GetAngleZ())
	akGhost.SetRestrained(True)
	akGhost.SetVehicle(akWhere)
EndFunction

; There is no navmesh up here, and the engine carried both of them 1,800 units off to the nearest one, down by the
; foot of the tower (first test, 2026-12-26). So each is pinned, and looked at again before every line.
Bool Function Hold(Actor akGhost, ObjectReference akWhere)
	If akGhost.GetDistance(akWhere) < 15.0
		Return True
	EndIf
	Mark("carried off to " + akGhost.X + ", " + akGhost.Y + ", " + akGhost.Z + ": put back")
	Pin(akGhost, akWhere)
	Pose(akGhost)
	Return False
EndFunction

Function Show(Actor akGhost, ObjectReference akWhere)
	akGhost.Enable(False)
	akGhost.SetAlpha(0.0)
	_00E_Func_WaitForRef.WaitForReferenceToLoad(akGhost)
	akGhost.SetAlpha(0.0)
	akGhost.SetGhost(True)
	Pin(akGhost, akWhere)
	Pose(akGhost)
EndFunction

; The couple as they lie there now.
Function ShowBodies(Bool abShow)
	ObjectReference bodies = Theirs(0x020BE9)
	If !bodies
		Mark("no bodies")
	ElseIf abShow
		bodies.Enable(False)
	Else
		bodies.Disable(False)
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

	If player.GetDistance(ManMarker) < 75.0 || player.GetDistance(WomanMarker) < 75.0
		player.MoveTo(PlayerSpot)
		Mark("the player stood on their mark")
	EndIf
	ShowBodies(False)
	; made new for the scene (_TWW_VisionGhosts); the placed ones come back at its end
	Actor placedMan = Man
	Man = _TWW_VisionGhosts.Make(Man, 0xEE4, ManMarker)
	Actor placedWoman = Woman
	Woman = _TWW_VisionGhosts.Make(Woman, 0xEE6, WomanMarker)
	Show(Man, ManMarker)
	Show(Woman, WomanMarker)
	; a save from an earlier test keeps these where they were then, above their heads
	Float midX = (ManMarker.X + WomanMarker.X) / 2.0
	Float midY = (ManMarker.Y + WomanMarker.Y) / 2.0
	Flame.SetPosition(midX, midY, ManMarker.Z + 25.0)
	FlameLight.SetPosition(midX, midY, ManMarker.Z + 40.0)
	FlameLightBig.SetPosition(midX, midY, ManMarker.Z + 50.0)
	Flame.Enable(False)
	FlameLight.Enable(False)
	Weather before = Weather.GetCurrentWeather()
	Storm.ForceActive(True)
	player.SetAngle(0.0, 0.0, player.GetAngleZ() + player.GetHeadingAngle(Flame))
	; both must have stayed put for a while before the player is shown them
	Int still = 0
	Int looks = 0
	While still < 3 && looks < 15
		Utility.Wait(0.2)
		looks += 1
		If Hold(Man, ManMarker) && Hold(Woman, WomanMarker)
			still += 1
		Else
			still = 0
		EndIf
	EndWhile
	Mark("in place " + (still >= 3) + " after " + looks + " looks; player " + player.X + ", " + player.Y + ", " + player.Z)
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestop(None)
	_TWW_VisionGhosts.Glow(Man)
	_TWW_VisionGhosts.Glow(Woman)
	Mark("effect on")
	Man.SetLookAt(Flame)
	Woman.SetLookAt(Man)
	Int gale = Wind.Play(player)
	Sound.SetInstanceVolume(gale, 0.6)
	Int crackle = Embers.Play(Flame)
	Int cry = Screams.Play(Below)
	Sound.SetInstanceVolume(cry, 0.4)
	Utility.Wait(2.5)

	Speak(Man, Line1, Flame, 8.3, 1)
	Speak(Woman, Line2, Man, 4.0, 2)
	Speak(Man, Line3, Woman, 3.2, 3)
	Int cry2 = Screams.Play(Below)
	Sound.SetInstanceVolume(cry2, 0.25)
	Speak(Woman, Line4, Man, 4.4, 4)
	Speak(Man, Line5, Woman, 5.8, 5)
	; it is the monastery she speaks of, and the glow between them answers
	FlameLightBig.EnableNoWait(True)
	Ignite.Play(Flame)
	Speak(Woman, Line6, Below, 5.5, 6)
	Speak(Man, Line7, Woman, 3.3, 7)
	Speak(Woman, Line8, Man, 2.7, 8)

	Speak(Man, Line9, Flame, 3.0, 9)
	Utility.Wait(0.4)

	; her eyes are seen first, while she looks into the glow; then she turns to him
	Int beat = Heartbeat.Play(player)
	MadEyes(True)
	Woman.SetLookAt(Flame)
	Utility.Wait(1.6)
	Speak(Woman, Line10, Man, 5.1, 10)
	Utility.Wait(0.8)
	; he has seen them, and stays
	Speak(Man, Line11, Woman, 2.8, 11)
	Int blaze = Ignite.Play(Man)
	FireShader.Play(Woman)
	FireShader.Play(Man)
	Utility.Wait(0.9)
	Flare.Apply()
	Utility.Wait(0.25)
	BlackHold.Apply()
	Mark("black")

	; all is put back in the dark, and the light returns on the two of them as they are now
	Sound.StopInstance(beat)
	Sound.StopInstance(cry)
	Sound.StopInstance(cry2)
	Sound.StopInstance(crackle)
	MadEyes(False)
	FireShader.Stop(Woman)
	FireShader.Stop(Man)
	FlameLight.DisableNoWait()
	FlameLightBig.DisableNoWait()
	Woman.SetVehicle(None)
	Man.SetVehicle(None)
	Woman.Disable(False)
	Man.Disable(False)
	ShowBodies(True)
	Weather.ReleaseOverride()
	If before
		before.ForceActive(False)
	EndIf
	Utility.Wait(1.5)
	; the player ends where the vision began, as in SureAI's
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestopStop(None, None, False)
	Utility.Wait(0.5)
	player.SetAngle(0.0, 0.0, player.GetAngleZ() + player.GetHeadingAngle(ManMarker))
	Utility.Wait(0.5)
	Sound.StopInstance(blaze)
	Flare.Remove()
	BlackHold.PopTo(FadeBack)
	Mark("light again, in the present")
	Sound.SetInstanceVolume(gale, 0.3)
	Game.EnablePlayerControls()
	playerScript.ResumeRandomHeadTracking()
	Utility.Wait(1.5)
	; whatever happened above, nobody is left in the dark
	BlackHold.Remove()
	Sound.StopInstance(gale)
	_TWW_VisionGhosts.Remove(Man)
	Man = placedMan
	_TWW_VisionGhosts.Remove(Woman)
	Woman = placedWoman
	running = False
	Mark("end, player at " + player.X + ", " + player.Y + ", " + player.Z)
EndFunction
