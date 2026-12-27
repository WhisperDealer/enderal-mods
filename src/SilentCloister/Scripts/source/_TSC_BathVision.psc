Scriptname _TSC_BathVision Extends Quest
{The locked steam bath: a couple sits listening while the Red Madness breaks out in the bathhouse. They leave her sister at the door, and never dare the ten steps to their clothes. Everything outside is only heard. Starts when the player walks in (_TSC_BathTrigger). The effect is SureAI's own.}

Actor Property Man Auto
Actor Property Woman Auto
Actor Property Sister Auto
{Unseen, in the corridor behind the shut door: she is there to have a voice and a subtitle.}
FormList Property VisionRefs Auto
{The couple, for VisionControl.}
ObjectReference Property ManMarker Auto
ObjectReference Property WomanMarker Auto
ObjectReference Property SisterMarker Auto
ObjectReference Property PlayerSpot Auto
{Behind the two of them, at the window, facing the door.}
ObjectReference Property FireLight Auto
ObjectReference Property Mist Auto
ObjectReference Property LookDoor Auto
ObjectReference Property Corridor Auto
{Where the sounds from the big bath come from: nearer than it is, or they would not carry.}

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
Topic Property Line15 Auto
Topic Property Line16 Auto

Idle Property SitPropped Auto
Idle Property SitHuddled Auto
Sound Property Tray Auto
Sound Property Fists Auto
Sound Property Hammer Auto
Sound Property Ignite Auto
Sound Property Blaze Auto
Sound Property Screams Auto
Sound Property SteamLoop Auto
Sound Property FireOut Auto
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
	Debug.Trace("[TscBath] the player is in the box")
	RegisterForSingleUpdate(0.1)
EndFunction

; The box only wakes this.
Event OnUpdate()
	If !running || Played
		Return
	EndIf
	Actor player = Game.GetPlayer()
	If player.GetParentCell() != ManMarker.GetParentCell() || player.GetDistance(ManMarker) > 450.0
		running = False
		Debug.Trace("[TscBath] the player left")
	ElseIf player.IsInCombat() || Utility.IsInMenuMode()
		RegisterForSingleUpdate(0.3)
	Else
		Play()
	EndIf
EndEvent

Function Mark(String asWhat)
	Debug.Trace("[TscBath] " + asWhat + " at " + Utility.GetCurrentRealTime() + " s")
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

; He lounges, propped on his hands; she has her arms round herself. SureAI's wounded poses, as in the Warden's tower (21).
Function Pose(Actor akGhost)
	Idle sit = SitHuddled
	If akGhost == Man
		sit = SitPropped
	EndIf
	Mark("pose " + sit + " " + akGhost.PlayIdle(sit))
EndFunction

Function Pin(Actor akGhost, ObjectReference akWhere)
	akGhost.SetVehicle(None)
	akGhost.SetPosition(akWhere.X, akWhere.Y, akWhere.Z)
	akGhost.SetAngle(0.0, 0.0, akWhere.GetAngleZ())
	akGhost.SetRestrained(True)
	akGhost.SetVehicle(akWhere)
EndFunction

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
EndFunction

Function BodyAlpha(Int aiID, Float afAlpha, Bool abFade = False)
	Actor body = Theirs(aiID) as Actor
	If body
		body.SetAlpha(afAlpha, abFade)
	Else
		Mark("no body " + aiID)
	EndIf
EndFunction

Int Function Heard(Sound akSound, ObjectReference akWhere, Float afVolume)
	Int instance = akSound.Play(akWhere)
	Sound.SetInstanceVolume(instance, afVolume)
	Return instance
EndFunction

; Nails into boards: four blows to a nail.
Function Nail(Float afVolume)
	Int blow = 0
	While blow < 4
		Heard(Hammer, Corridor, afVolume)
		Utility.Wait(0.42)
		blow += 1
	EndWhile
EndFunction

Function Play()
	Mark("start, quest running " + IsRunning())
	Played = True
	Actor player = Game.GetPlayer()
	_00E_PlayerFunctions playerScript = player as _00E_PlayerFunctions
	_FS_TheriantrophistControlQuest.TransformBackIfTransformed()
	; here the player may only look (user): the door, as it shut, had pushed them out of the room in the first test
	Game.DisablePlayerControls(True, True, True, False, True, True, True, False)
	Game.ForceFirstPerson()
	playerScript.StopRandomHeadTracking()

	; a save from the first test keeps this marker by the door
	PlayerSpot.SetPosition(916.0, 237.2, 10.0)
	PlayerSpot.SetAngle(0.0, 0.0, 210.0)
	; made new for the scene (_TSC_VisionGhosts); the placed ones come back at its end
	Actor placedMan = Man
	Man = _TSC_VisionGhosts.Make(Man, 0xF0B, ManMarker)
	Actor placedWoman = Woman
	Woman = _TSC_VisionGhosts.Make(Woman, 0xF0D, WomanMarker)
	Actor placedSister = Sister
	Sister = _TSC_VisionGhosts.Make(Sister, 0xF0F, SisterMarker)
	Show(Man, ManMarker)
	Pose(Man)
	Show(Woman, WomanMarker)
	Pose(Woman)
	Show(Sister, SisterMarker)
	FireLight.Enable(False)
	Mist.Enable(False)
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
	Mark("in place " + (still >= 3) + " after " + looks + " looks")
	; the flash of the effect covers the step to the window. The effect notes where the player is, and its end puts them back there.
	BodyAlpha(0x027F66, 0.0)
	BodyAlpha(0x027F68, 0.0)
	player.MoveTo(PlayerSpot)
	player.SetAngle(14.0, 0.0, 210.0)
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestop(None)
	_TSC_VisionGhosts.Glow(Man)
	_TSC_VisionGhosts.Glow(Woman)
	Mark("effect on, player " + player.X + ", " + player.Y + ", " + player.Z)
	ObjectReference shutDoor = Theirs(0x015536)
	If shutDoor
		shutDoor.SetOpen(False)
	EndIf
	Man.SetLookAt(Woman)
	Woman.SetLookAt(Man)
	Int warmth = Heard(SteamLoop, FireLight, 0.5)
	Utility.Wait(2.5)

	Heard(Tray, Corridor, 1.0)
	Utility.Wait(0.35)
	Heard(Tray, Corridor, 0.7)
	Woman.SetLookAt(LookDoor)
	Man.SetLookAt(LookDoor)
	Utility.Wait(1.1)
	Speak(Man, Line1, Woman, 3.1, 1)
	Speak(Woman, Line2, Man, 2.4, 2)
	Int cry = Heard(Screams, Corridor, 0.3)
	Utility.Wait(1.2)

	; her sister
	Int pounding = Heard(Fists, LookDoor, 1.0)
	Man.SetLookAt(LookDoor)
	Woman.SetLookAt(LookDoor)
	Utility.Wait(1.3)
	Speak(Sister, Line3, LookDoor, 3.1, 3)
	Speak(Woman, Line4, Man, 1.9, 4)
	Speak(Man, Line5, LookDoor, 2.2, 5)
	Int pounding2 = Heard(Fists, LookDoor, 1.0)
	Utility.Wait(0.5)
	Speak(Sister, Line6, LookDoor, 2.3, 6)
	Sound.StopInstance(pounding2)
	Heard(BodyFall, LookDoor, 0.9)
	; nobody has moved
	Utility.Wait(2.2)
	Speak(Woman, Line7, LookDoor, 1.8, 7)
	Speak(Man, Line8, Woman, 3.4, 8)

	Nail(0.7)
	Utility.Wait(0.3)
	Nail(0.7)
	Speak(Woman, Line9, LookDoor, 3.9, 9)
	Speak(Man, Line10, Woman, 4.4, 10)
	Nail(0.6)
	Utility.Wait(0.8)

	; oil, and fire
	Heard(Ignite, Corridor, 1.0)
	Utility.Wait(0.4)
	Int burning = Heard(Blaze, Corridor, 0.6)
	Int cry2 = Heard(Screams, Corridor, 0.6)
	Utility.Wait(0.9)
	Int cry3 = Heard(Screams, Corridor, 0.5)
	Utility.Wait(1.5)
	Speak(Woman, Line11, Man, 2.4, 11)
	Speak(Man, Line12, Woman, 3.7, 12)
	Utility.Wait(1.0)
	Sound.StopInstance(burning)
	Sound.StopInstance(cry)
	Sound.StopInstance(cry2)
	Sound.StopInstance(cry3)

	; the fire under the floor goes out, and nobody is left to light it
	Heard(FireOut, FireLight, 0.8)
	FireLight.DisableNoWait(True)
	Mist.DisableNoWait(True)
	Sound.SetInstanceVolume(warmth, 0.2)
	Utility.Wait(1.2)
	Sound.StopInstance(warmth)
	Man.SetLookAt(LookDoor)
	Utility.Wait(2.6)
	Speak(Woman, Line13, LookDoor, 2.1, 13)
	Speak(Man, Line14, LookDoor, 3.1, 14)
	Utility.Wait(0.8)
	Speak(Woman, Line15, Man, 1.8, 15)
	; a long pause: he knows it is
	Utility.Wait(2.6)
	Speak(Man, Line16, LookDoor, 2.5, 16)
	Utility.Wait(1.5)

	Man.SetAlpha(0.0, True)
	Woman.SetAlpha(0.0, True)
	Utility.Wait(0.9)
	Man.SetVehicle(None)
	Woman.SetVehicle(None)
	Sister.SetVehicle(None)
	Man.Disable(False)
	Woman.Disable(False)
	Sister.Disable(False)
	BodyAlpha(0x027F66, 1.0, True)
	BodyAlpha(0x027F68, 1.0, True)
	; the player ends where the vision began, as in SureAI's
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestopStop(None, None, False)
	Game.EnablePlayerControls()
	playerScript.ResumeRandomHeadTracking()
	_TSC_VisionGhosts.Remove(Man)
	Man = placedMan
	_TSC_VisionGhosts.Remove(Woman)
	Woman = placedWoman
	_TSC_VisionGhosts.Remove(Sister)
	Sister = placedSister
	running = False
	Mark("end, player at " + player.X + ", " + player.Y + ", " + player.Z)
EndFunction
