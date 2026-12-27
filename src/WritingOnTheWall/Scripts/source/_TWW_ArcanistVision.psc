Scriptname _TWW_ArcanistVision Extends Quest
{The Warmth Room: the last minute of the dead Arcanist, seen as an echo. The look, the sound and the silence are SureAI's own (_00E_VisionControl), as in "The Voice from the Water" and "Fleshless".}

Actor Property Ghost Auto
{Initially disabled, by the fire.}
FormList Property VisionRefs Auto
{The ghost, for VisionControl: it makes everyone in here translucent.}
ObjectReference Property WarmParent Auto
{Enable parent of the fires that burnt that night.}
ObjectReference Property DoorRef Auto
GlobalVariable Property Turned Auto
{1 swaps the ghost's package from facing the fire to facing the door.}

Topic Property Line1 Auto
Topic Property Line2 Auto
Topic Property Line3 Auto
Topic Property Line4 Auto
Topic Property Line5 Auto

Idle Property IdleWarmHandsCrouched Auto
Idle Property IdleStop_Loose Auto
Idle Property IdleDrinkPotion Auto
VisualEffect Property MemoryFX Auto

Sound Property WindLoop Auto
Sound Property Scream Auto
Sound Property Knock Auto
Sound Property Drink Auto
Sound Property BottleBreak Auto

Bool Property Played = False Auto Hidden

Bool running = False
ObjectReference body
; No new property may be added: a save that already runs this quest would not have it. The marker
; below is looked up instead.
ObjectReference spot          ; where he stands to die: the door marker, moved to the corpse's feet
Float fallX = 0.0             ; the way the corpse lies, feet to head
Float fallY = 0.0

Function Begin(ObjectReference akBody)
	If running || Played
		Return
	EndIf
	running = True
	body = akBody
	RegisterForSingleUpdate(0.05)
EndFunction

Event OnUpdate()
	If running && !Played
		Play()
	EndIf
EndEvent

; He speaks looking at akLook. Say() turns a speaker's head to the player, so the look is set again
; once the line has begun.
Function Speak(Topic akLine, ObjectReference akLook, Float afSeconds, Int aiNumber)
	Debug.Trace("[TwwVision] line " + aiNumber + ", ghost loaded " + Ghost.Is3DLoaded() + ", package " + Ghost.GetCurrentPackage())
	Ghost.SetLookAt(akLook)
	Ghost.Say(akLine)
	Utility.Wait(0.1)
	Ghost.SetLookAt(akLook)
	Utility.Wait(0.4)
	Ghost.SetLookAt(akLook)
	Utility.Wait(afSeconds - 0.5)
EndFunction

Function Mark(String asWhat)
	Debug.Trace("[TwwVision] " + asWhat + " at " + Utility.GetCurrentRealTime() + " s")
EndFunction

Function PlayAt(Sound akSound, ObjectReference akWhere, Float afVolume)
	Int id = akSound.Play(akWhere)
	Sound.SetInstanceVolume(id, afVolume)
EndFunction

Float Function NodeX(String asNode)
	Return NetImmerse.GetNodeWorldPositionX(body, asNode, False)
EndFunction

Float Function NodeY(String asNode)
	Return NetImmerse.GetNodeWorldPositionY(body, asNode, False)
EndFunction

; Read how the corpse really lies, and put the marker he walks to at its feet, turned along it, so
; that he falls onto it. Without the skeleton's nodes the marker keeps its place in the plugin.
Function LineUpWithBody()
	spot = Game.GetFormFromFile(0xDE9, "Master Tomes - The Writing on the Wall.esp") as ObjectReference
	If !body || !NetImmerse.HasNode(body, "NPC Head [Head]", False) || !NetImmerse.HasNode(body, "NPC L Foot [Lft ]", False) || !NetImmerse.HasNode(body, "NPC R Foot [Rft ]", False)
		Debug.Trace("[TwwVision] no skeleton on the body")
		Return
	EndIf
	Float headX = NodeX("NPC Head [Head]")
	Float headY = NodeY("NPC Head [Head]")
	Float feetX = (NodeX("NPC L Foot [Lft ]") + NodeX("NPC R Foot [Rft ]")) / 2.0
	Float feetY = (NodeY("NPC L Foot [Lft ]") + NodeY("NPC R Foot [Rft ]")) / 2.0
	Float dx = headX - feetX
	Float dy = headY - feetY
	Float bodyLen = Math.Sqrt(dx * dx + dy * dy)
	Debug.Trace("[TwwVision] body: feet " + feetX + ", " + feetY + " head " + headX + ", " + headY + " length " + bodyLen)
	If bodyLen < 20.0 || Math.Abs(feetX - body.X) > 150.0 || Math.Abs(feetY - body.Y) > 150.0
		Return
	EndIf
	fallX = dx / bodyLen
	fallY = dy / bodyLen
	; a falling man folds: his feet slide a little under him
	Float standX = feetX + dx * 0.15
	Float standY = feetY + dy * 0.15
	; heading of the fall, clockwise from north; he faces along it or away from it, whichever is
	; nearer to the door
	Float heading = Math.atan(dx / NotZero(dy))
	If dy < 0.0
		heading += 180.0
	EndIf
	Float doorX = DoorRef.X - standX
	Float doorY = DoorRef.Y - standY
	If doorX * dx + doorY * dy < 0.0
		heading += 180.0
	EndIf
	spot.SetPosition(standX, standY, spot.Z)
	spot.SetAngle(0.0, 0.0, heading)
	Debug.Trace("[TwwVision] he dies at " + standX + ", " + standY + " facing " + heading)
EndFunction

Float Function NotZero(Float afValue)
	If Math.Abs(afValue) < 0.01
		Return 0.01
	EndIf
	Return afValue
EndFunction

Float Function FromSpot(ObjectReference akRef)
	Float dx = akRef.X - spot.X
	Float dy = akRef.Y - spot.Y
	Return Math.Sqrt(dx * dx + dy * dy)
EndFunction

Function Play()
	Debug.Trace("[TwwVision] start, quest running " + IsRunning())
	Played = True
	Actor player = Game.GetPlayer()
	_00E_PlayerFunctions playerScript = player as _00E_PlayerFunctions
	Actor corpse = body as Actor
	_FS_TheriantrophistControlQuest.TransformBackIfTransformed()
	; as in SureAI's visions, he may walk about and look, and nothing else. He is not moved until the end.
	Game.DisablePlayerControls(False, True, True, False, True, True, True, False)
	Game.ForceFirstPerson()
	LineUpWithBody()

	Turned.SetValueInt(0)
	WarmParent.Enable()
	; made new for the scene (_TWW_VisionGhosts); the placed ones come back at its end
	Actor placedGhost = Ghost
	Ghost = _TWW_VisionGhosts.Make(Ghost, 0xDE2, Ghost)
	Ghost.Enable(False)
	Ghost.SetAlpha(0.0)
	Bool loaded = _00E_Func_WaitForRef.WaitForReferenceToLoad(Ghost)
	Ghost.SetAlpha(0.0)
	Ghost.SetGhost(True)
	; SureAI's own switch for scenes: nobody's eyes wander to the player on their own
	playerScript.StopRandomHeadTracking()
	Ghost.SetLookAt(WarmParent)
	Utility.Wait(0.5)
	; crouched before he is seen: VisionControl takes some seconds to return
	Bool crouched = Ghost.PlayIdle(IdleWarmHandsCrouched)
	Debug.Trace("[TwwVision] ghost loaded " + loaded + ", crouch idle " + crouched + ", player " + FromSpot(player) + " from the spot at " + player.X + ", " + player.Y)

	; the corpse is not there yet
	If corpse
		corpse.SetAlpha(0.0)
	EndIf
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestop(None)
	_TWW_VisionGhosts.Glow(Ghost)
	Ghost.SetLookAt(WarmParent)
	Int wind = WindLoop.Play(DoorRef)
	Utility.Wait(1.5)

	; the waits are each recording's length and a breath
	Speak(Line1, WarmParent, 6.5, 1)
	Speak(Line2, WarmParent, 5.1, 2)
	PlayAt(Scream, DoorRef, 0.35)
	Utility.Wait(1.5)
	Speak(Line3, WarmParent, 5.0, 3)

	PlayAt(Knock, DoorRef, 0.8)
	Utility.Wait(1.2)
	Ghost.PlayIdle(IdleStop_Loose)
	Ghost.SetLookAt(DoorRef)
	Utility.Wait(2.0)
	PlayAt(Knock, DoorRef, 0.5)
	Utility.Wait(1.0)

	; he sets off on "Now I only want to open the door", 2.3 seconds into the line
	Speak(Line4, DoorRef, 2.3, 4)
	Turned.SetValueInt(1)
	Ghost.EvaluatePackage()
	Int ticks = 0
	While ticks < 24 && (ticks < 10 || FromSpot(Ghost) > 20.0)
		Utility.Wait(0.25)
		ticks += 1
	EndWhile
	Debug.Trace("[TwwVision] walked " + ticks + " ticks, " + FromSpot(Ghost) + " from the spot, heading " + Ghost.GetAngleZ() + ", package " + Ghost.GetCurrentPackage())
	If FromSpot(Ghost) > 45.0
		Ghost.MoveTo(spot)
	EndIf
	Utility.Wait(1.0)
	Speak(Line5, DoorRef, 4.5, 5)

	; The drink is a 5.67 s clip (idledrinkpotion.hkx): he must live to the end of it. It gets no
	; IdleStop before it, and he is given a moment to finish turning.
	Ghost.ClearLookAt()
	Utility.Wait(0.8)
	Bool drank = Ghost.PlayIdle(IdleDrinkPotion)
	Mark("drink idle " + drank + ", heading " + Ghost.GetAngleZ())
	Drink.Play(Ghost)
	Utility.Wait(5.0)
	BottleBreak.Play(Ghost)
	Utility.Wait(0.3)
	Ghost.SetGhost(False)
	Ghost.Kill()
	Mark("dead")
	If fallX != 0.0 || fallY != 0.0
		Utility.Wait(0.1)
		Ghost.ApplyHavokImpulse(fallX, fallY, 0.0, 15.0)
	EndIf
	Utility.Wait(1.2)
	; the ghost goes as the corpse comes
	If corpse
		corpse.SetAlpha(1.0, True)
	EndIf
	Ghost.SetAlpha(0.0, True)
	Sound.StopInstance(wind)
	WarmParent.DisableNoWait(True)
	Utility.Wait(0.7)
	; gone before the player is put back beside the body
	MemoryFX.Stop(Ghost)
	Ghost.Disable(False)
	; The player ends where he was when it began: what SureAI's effect does unless its third argument
	; is True.
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestopStop(None, None, False)
	Game.EnablePlayerControls()
	Mark("effect over, controls back, player at " + player.X + ", " + player.Y)
	playerScript.ResumeRandomHeadTracking()
	If corpse
		corpse.SetAlpha(1.0)
	EndIf
	If body
		body.BlockActivation(False)
	EndIf
	_TWW_VisionGhosts.Remove(Ghost)
	Ghost = placedGhost
	running = False
	Debug.Trace("[TwwVision] end")
EndFunction
