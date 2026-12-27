Scriptname _THM_Visions Extends Quest
{Four visions in the Experimenter's room, once he is dead: The Name (the caged corpse), The Third Circle (the bed), The Empty Chair (the throne) and A Lamp (the toy ship, where what is left of him has gone). Only the ship is needed for the quest. The effect is SureAI's own. Generator: 07-visions.ps1.}

ActorBase Property CorvanBase Auto
ActorBase Property IsraBase Auto
ActorBase Property PrisonerBase Auto
{The man in the cage.}
ActorBase Property BoyBase Auto
GlobalVariable Property Place Auto
{Who goes where: 1 the shade at the cage; 2 beside the bed, 4 she goes out; 5 the chair; 6 before the throne, 7 the shade goes to where it sees the ship, 8 the mage leaves}
GlobalVariable Property SeenEleventh Auto
{The Name. It kept the name of the scene it replaced, because saves know it.}
GlobalVariable Property SeenCircle Auto
GlobalVariable Property SeenLamp Auto
ObjectReference Property CageCover Auto
ObjectReference Property CageCoverBack Auto
ObjectReference Property BedCover Auto
ObjectReference Property CorvanBed Auto
ObjectReference Property IsraBed Auto
ObjectReference Property IsraOut Auto
ObjectReference Property Chair Auto
ObjectReference Property LookPillow Auto
ObjectReference Property LookLamp Auto
{The lamp by the bed.}
ObjectReference Property LookShip Auto
ObjectReference Property BedLamp Auto
ObjectReference Property CageFlash Auto
{Never lit since The Eleventh went: the middle of the cage, where the man in it is heard.}
ObjectReference Property GemGlow Auto
ObjectReference Property ViewCage Auto
{Where the player is put if they stand where somebody has to.}
ObjectReference Property ViewBed Auto
ObjectReference Property ViewShip Auto
Sound Property Capture Auto
Sound Property Cold Auto
ImageSpaceModifier Property BlackHold Auto
ImageSpaceModifier Property FadeBack Auto

Topic Property Circle1 Auto
Topic Property Circle2 Auto
Topic Property Circle3 Auto
Topic Property Circle4 Auto
Topic Property Circle5 Auto
Topic Property Circle6 Auto
Topic Property Circle7 Auto
Topic Property Circle8 Auto
Topic Property Circle9 Auto
Topic Property Circle10 Auto
Topic Property Lamp1 Auto
Topic Property Lamp2 Auto
Topic Property Lamp3 Auto
Topic Property Lamp4 Auto
Topic Property Lamp5 Auto
Topic Property Lamp6 Auto
Topic Property Lamp7 Auto
Topic Property Lamp8 Auto
Topic Property Lamp9 Auto

Int running = 0 ; 1 the cage, 2 the bed, 3 the ship, 4 the throne
Float fromX = 0.0
Float fromY = 0.0
Float fromZ = 0.0
; Add no property here: saves run this quest since 2026-12-27. What came later is looked up with Ours().

Function Mark(String asWhat)
	Debug.Trace("[ThmVision] " + running + ": " + asWhat + " at " + Utility.GetCurrentRealTime() + " s")
EndFunction

_THM_HollowQuest Function Hollow()
	Return Game.GetFormFromFile(0xB40, "Master Tomes - The Hollow Man.esp") as _THM_HollowQuest
EndFunction

ObjectReference Function Theirs(Int aiID)
	Return Game.GetFormFromFile(aiID, "Skyrim.esm") as ObjectReference
EndFunction

Form Function Ours(Int aiID)
	Return Game.GetFormFromFile(aiID, "Master Tomes - The Hollow Man.esp")
EndFunction

GlobalVariable Function SeenThrone()
	Return Ours(0xBD3) as GlobalVariable
EndFunction

ObjectReference Function ThroneCover()
	Return Ours(0xD3D) as ObjectReference
EndFunction

Bool Function Seen(Int aiScene)
	If aiScene == 1
		Return SeenEleventh.GetValue() > 0.0
	ElseIf aiScene == 2
		Return SeenCircle.GetValue() > 0.0
	ElseIf aiScene == 4
		Return SeenThrone().GetValue() > 0.0
	EndIf
	Return SeenLamp.GetValue() > 0.0
EndFunction

; He is dead (_THM_HollowQuest): the cage and the bed can be looked at. Called more than once.
; The covers are solid, so none appears round a player who is standing there; it is tried again until they have moved.
Function Open()
	If running != 0
		Return
	EndIf
	Actor player = Game.GetPlayer()
	Bool later = False
	If Seen(1) || CageCover.IsEnabled()
	ElseIf player.GetDistance(CageFlash) < 160.0
		later = True
	Else
		CageCover.EnableNoWait()
		CageCoverBack.EnableNoWait()
		Mark("the cage is open to touch")
	EndIf
	If Seen(2) || BedCover.IsEnabled()
	ElseIf player.GetDistance(LookPillow) < 210.0
		later = True
	Else
		BedCover.EnableNoWait()
		Mark("the bed is open to touch")
	EndIf
	If Seen(4) || ThroneCover().IsEnabled()
	ElseIf player.GetDistance(ThroneCover()) < 280.0
		later = True
	Else
		ThroneCover().EnableNoWait()
		Mark("the throne is open to touch")
	EndIf
	If later
		RegisterForSingleUpdate(2.0)
	EndIf
EndFunction

; From what the player touched (_THM_VisionTrigger, _THM_ToyShip). False when it cannot start now.
Bool Function Begin(Int aiScene)
	If running != 0 || Seen(aiScene)
		Return False
	EndIf
	If Game.GetPlayer().IsInCombat()
		Debug.Notification("You can't do this with enemies nearby.")
		Return False
	EndIf
	running = aiScene
	RegisterForSingleUpdate(0.05)
	Return True
EndFunction

Event OnUpdate()
	If running == 1 && !Seen(1)
		SeenEleventh.SetValue(1)
		TheName()
	ElseIf running == 2 && !Seen(2)
		SeenCircle.SetValue(1)
		Circle()
	ElseIf running == 3 && !Seen(3)
		SeenLamp.SetValue(1)
		Lamp()
	ElseIf running == 4 && !Seen(4)
		SeenThrone().SetValue(1)
		Throne()
	EndIf
	running = 0
	Open()
EndEvent

; ---------------------------------------------------------------- what every scene does

Function Snow(Int aiID, Bool abShow)
	ObjectReference thing = Theirs(aiID)
	If !thing
		Mark("nothing at " + aiID)
	ElseIf abShow
		thing.EnableNoWait()
	Else
		thing.DisableNoWait()
	EndIf
EndFunction

; The snow, the ice and the rubble came after he stopped feeling the cold.
Function Winter(Bool abShow)
	Snow(0x03CFD3, abShow)
	Snow(0x03CFD4, abShow)
	Snow(0x03CFD5, abShow)
	Snow(0x03CFD6, abShow)
	Snow(0x03CFD7, abShow)
	Snow(0x03CFD8, abShow)
	Snow(0x03CFD9, abShow)
	Snow(0x03CFB4, abShow)
	Snow(0x03CFB5, abShow)
	Snow(0x03CFB6, abShow)
	Snow(0x03CFB7, abShow)
	Snow(0x03A419, abShow)
	Snow(0x03CFCD, abShow)
	Snow(0x03CFEE, abShow)
	Snow(0x03CFEF, abShow)
	Snow(0x03CFE5, abShow)
	Snow(0x03CFE6, abShow)
EndFunction

Bool Function InTheWay(ObjectReference akMark)
	Return Game.GetPlayer().GetDistance(akMark) < 110.0
EndFunction

; abWarm: before the cold came, so without the snow.
Function Prepare(Int aiPlace, Bool abWarm = True)
	Mark("start, quest running " + IsRunning())
	Actor player = Game.GetPlayer()
	fromX = player.X
	fromY = player.Y
	fromZ = player.Z
	_FS_TheriantrophistControlQuest.TransformBackIfTransformed()
	; as in SureAI's visions, the player may walk about and look, and nothing else
	Game.DisablePlayerControls(False, True, True, False, True, True, True, False)
	Game.ForceFirstPerson()
	(player as _00E_PlayerFunctions).StopRandomHeadTracking()
	; nothing else can be touched while one plays
	CageCover.DisableNoWait()
	CageCoverBack.DisableNoWait()
	BedCover.DisableNoWait()
	ThroneCover().DisableNoWait()
	Place.SetValueInt(aiPlace)
	If abWarm
		Winter(False)
	EndIf
EndFunction

Function Restore()
	Actor player = Game.GetPlayer()
	BedLamp.DisableNoWait()
	GemGlow.DisableNoWait()
	(Ours(0xD3B) as ObjectReference).DisableNoWait()
	Winter(True)
	Utility.Wait(0.2)
	; the player ends where the vision began, as in SureAI's. By hand: the snow is back, and they must stand on it, not in it.
	player.SetPosition(fromX, fromY, fromZ + 4.0)
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestopStop(None, None, True)
	Game.EnablePlayerControls()
	BlackHold.Remove()
	(player as _00E_PlayerFunctions).ResumeRandomHeadTracking()
	Place.SetValueInt(0)
	Mark("end, player at " + player.X + ", " + player.Y + ", " + player.Z)
EndFunction

; Made new for each scene and deleted after it, so that a load leaves nobody behind (as _TSC_VisionGhosts).
Actor Function Make(ActorBase akWho, ObjectReference akWhere)
	Actor made = akWhere.PlaceAtMe(akWho, 1, False, True) as Actor
	made.MoveTo(akWhere)
	made.Enable(False)
	made.SetAlpha(0.0)
	_00E_Func_WaitForRef.WaitForReferenceToLoad(made)
	made.SetAlpha(0.0)
	made.SetGhost(True)
	made.EvaluatePackage()
	If Math.Abs(made.X - akWhere.X) > 200.0 || Math.Abs(made.Y - akWhere.Y) > 200.0
		Mark(made + " came up at " + made.X + ", " + made.Y + ": put in place")
		made.SetPosition(akWhere.X, akWhere.Y, akWhere.Z)
	EndIf
	Return made
EndFunction

; Somebody who is only heard, from one spot.
Actor Function MakeUnseen(ActorBase akWho, ObjectReference akWhere)
	Actor made = Make(akWho, akWhere)
	made.SetRestrained(True)
	made.BlockActivation(True)
	made.SetPosition(akWhere.X, akWhere.Y, akWhere.Z)
	Return made
EndFunction

; Somebody sitting wounded where there is no navmesh (in the cage). As the Warden's couple (_TSC_WardenVision): pinned first,
; to a marker as his "vehicle", and only then set in the pose. His package is DoNothing: without one he tried to walk
; off, and stood up (user, 2026-12-27).
Function Pin(Actor akWho, ObjectReference akWhere)
	akWho.SetVehicle(None)
	akWho.SetPosition(akWhere.X, akWhere.Y, akWhere.Z)
	akWho.SetAngle(0.0, 0.0, akWhere.GetAngleZ())
	akWho.SetRestrained(True)
	akWho.SetVehicle(akWhere)
EndFunction

; How high his head is over his feet: about 120 standing, half that sitting.
Float Function HeadHeight(Actor akWho)
	Return NetImmerse.GetNodeWorldPositionZ(akWho, "NPC Head [Head]", False) - akWho.Z
EndFunction

; Before every line of his: is he where he belongs, and still sitting?
Function KeepSitting(Actor akWho, ObjectReference akWhere)
	Float head = HeadHeight(akWho)
	Float away = akWho.GetDistance(akWhere)
	Mark("the man's head is at " + head + ", he is " + away + " from his place")
	If away > 15.0
		Pin(akWho, akWhere)
	EndIf
	If away > 15.0 || head > 85.0
		Debug.SendAnimationEvent(akWho, "IdleWounded_03")
	EndIf
EndFunction

Actor Function MakeWounded(ActorBase akWho, ObjectReference akWhere)
	Actor made = Make(akWho, akWhere)
	made.BlockActivation(True)
	Pin(made, akWhere)
	Utility.Wait(0.2)
	; an arm round himself and his head hanging
	Bool sits = made.PlayIdle(Game.GetFormFromFile(0x0B8F1B, "Skyrim.esm") as Idle)
	Mark("wounded pose " + sits)
	; unseen until he sits
	Int tries = 0
	Utility.Wait(0.8)
	While tries < 4 && HeadHeight(made) > 85.0
		Mark("still standing, his head at " + HeadHeight(made))
		Pin(made, akWhere)
		Debug.SendAnimationEvent(made, "IdleWounded_03")
		Utility.Wait(0.8)
		tries += 1
	EndWhile
	KeepSitting(made, akWhere)
	Return made
EndFunction

; The corpse in the cage. Only faded: switched off and on it would fall into another pose.
Function Body(Actor akDead, Float afAlpha)
	If akDead && akDead.Is3DLoaded()
		akDead.SetAlpha(afAlpha)
	Else
		Mark("no corpse to fade: " + akDead)
	EndIf
EndFunction

Function Glow(Actor akGhost)
	akGhost.SetAlpha(0.5)
	(Game.GetFormFromFile(0x106ADC, "Skyrim.esm") as VisualEffect).Play(akGhost)
EndFunction

; What he became: the boss's own body, harmless. Its smoke cannot be faded, so it is made only when it is to be seen.
Actor Function MakeShade(ObjectReference akWhere)
	Actor made = Make(Ours(0xC09) as ActorBase, akWhere)
	(Game.GetFormFromFile(0x092A96, "Skyrim.esm") as VisualEffect).Play(made)
	made.SetAlpha(0.8, True)
	Mark("the shade is there, at " + made.X + ", " + made.Y + ", " + made.Z)
	Return made
EndFunction

Function Remove(Actor akGhost)
	If akGhost
		akGhost.Disable(False)
		akGhost.Delete()
	EndIf
EndFunction

; afSeconds is how long the line takes and a little more: one still speaking drops the next line.
; Say() turns the speaker's head to the player, so the look is set again once the line has begun.
Function Speak(Actor akWho, Topic akLine, ObjectReference akLook, Float afSeconds, Int aiNumber)
	Mark("line " + aiNumber + ", loaded " + akWho.Is3DLoaded() + ", at " + akWho.X + ", " + akWho.Y + ", " + akWho.Z)
	If akLook
		akWho.SetLookAt(akLook)
	EndIf
	akWho.Say(akLine)
	Utility.Wait(0.1)
	If akLook
		akWho.SetLookAt(akLook)
	EndIf
	Utility.Wait(0.4)
	If akLook
		akWho.SetLookAt(akLook)
	EndIf
	Utility.Wait(afSeconds - 0.5)
EndFunction

; Somebody running, further off with every step. The vision mutes real footsteps, so these are sounds of ours.
Function RunAway(ObjectReference akWhere)
	Sound left = Ours(0xC1D) as Sound
	Sound right = Ours(0xC1E) as Sound
	Int i = 0
	While i < 12
		Int step
		If i % 2 == 0
			step = left.Play(akWhere)
		Else
			step = right.Play(akWhere)
		EndIf
		Sound.SetInstanceVolume(step, 1.0 - i * 0.075)
		Utility.Wait(0.24)
		i += 1
	EndWhile
EndFunction

; Someone turns where they stand when their mark turns.
Function TurnTo(Actor akWho, ObjectReference akMark, ObjectReference akTo)
	akMark.SetAngle(0.0, 0.0, akMark.GetAngleZ() + akMark.GetHeadingAngle(akTo))
	akWho.SetLookAt(akTo)
	akWho.EvaluatePackage()
EndFunction

; Sends someone to the next mark and waits. If they have not set off after a second they are started again.
Function Send(Actor akWho, Int aiPlace, ObjectReference akGoal, Float afNear, Float afLongest)
	Float wasX = akWho.X
	Float wasY = akWho.Y
	akWho.ClearLookAt()
	Place.SetValueInt(aiPlace)
	akWho.EvaluatePackage()
	Utility.Wait(1.0)
	Float moved = Math.Abs(akWho.X - wasX) + Math.Abs(akWho.Y - wasY)
	Mark("gone " + moved + ", package " + akWho.GetCurrentPackage())
	If moved < 20.0
		akWho.MoveTo(akWho)
		akWho.EvaluatePackage()
	EndIf
	Float waited = 1.0
	While waited < afLongest && akWho.GetDistance(akGoal) > afNear
		Utility.Wait(0.25)
		waited += 0.25
	EndWhile
	Mark("still " + akWho.GetDistance(akGoal) + " from the goal after " + waited + " s, at " + akWho.X + ", " + akWho.Y)
EndFunction

; ---------------------------------------------------------------- 1. The Name

Topic Function NameLine(Int aiNumber)
	Return Ours(0xC68 + (aiNumber - 1) * 2) as Topic
EndFunction

Function TheName()
	; the room as it is now, snow and all, and the man still alive in the cage
	Prepare(1, False)
	ObjectReference shadeMark = Ours(0xD47) as ObjectReference
	If InTheWay(shadeMark)
		Game.GetPlayer().MoveTo(ViewCage)
	EndIf
	; his body gives way to the man himself, sitting wounded in the cage
	Actor dead = Game.GetFormFromFile(0x01EC0C, "Enderal - Forgotten Stories.esm") as Actor
	ObjectReference seat = Ours(0xD49) as ObjectReference
	Actor prisoner = MakeWounded(PrisonerBase, seat)
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestop(None)
	Glow(prisoner)
	Body(dead, 0.0)
	Actor shade = MakeShade(shadeMark)
	Mark("effect on")
	shade.SetLookAt(CageFlash)
	Utility.Wait(2.0)

	KeepSitting(prisoner, seat)
	Speak(prisoner, NameLine(1), None, 4.1, 1)
	Utility.Wait(0.6)
	Speak(shade, NameLine(2), CageFlash, 2.3, 2)
	KeepSitting(prisoner, seat)
	Speak(prisoner, NameLine(3), None, 3.1, 3)
	Utility.Wait(0.5)
	TurnTo(shade, shadeMark, LookPillow)
	Speak(shade, NameLine(4), LookPillow, 4.9, 4)
	Utility.Wait(1.2)
	KeepSitting(prisoner, seat)
	Speak(prisoner, NameLine(5), None, 1.5, 5)
	; for a moment it might be right
	TurnTo(shade, shadeMark, CageFlash)
	Utility.Wait(1.0)
	Speak(shade, NameLine(6), CageFlash, 1.4, 6)
	Utility.Wait(1.2)
	Speak(shade, NameLine(7), CageFlash, 2.4, 7)
	KeepSitting(prisoner, seat)
	Speak(prisoner, NameLine(8), None, 1.6, 8)
	Utility.Wait(0.8)
	Speak(shade, NameLine(9), CageFlash, 2.7, 9)
	; no answer comes
	Utility.Wait(4.0)
	Speak(shade, NameLine(10), CageFlash, 3.1, 10)
	Utility.Wait(2.0)

	prisoner.SetAlpha(0.0, True)
	Utility.Wait(0.8)
	Body(dead, 1.0)
	Remove(shade)
	Remove(prisoner)
	Restore()
EndFunction

; ---------------------------------------------------------------- 2. The Third Circle

Function Circle()
	Prepare(2)
	If InTheWay(IsraBed) || InTheWay(CorvanBed)
		Game.GetPlayer().MoveTo(ViewBed)
	EndIf
	BedLamp.EnableNoWait()
	Actor corvan = Make(CorvanBase, CorvanBed)
	Actor isra = Make(IsraBase, IsraBed)
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestop(None)
	Glow(corvan)
	Glow(isra)
	Mark("effect on")
	corvan.SetLookAt(isra)
	isra.SetLookAt(CorvanBed)
	Utility.Wait(2.0)

	Speak(corvan, Circle1, isra, 1.8, 1)
	Speak(isra, Circle2, CorvanBed, 1.6, 2)
	Speak(corvan, Circle3, isra, 1.4, 3)
	Speak(isra, Circle4, corvan, 4.3, 4)
	Utility.Wait(1.0)
	Speak(corvan, Circle5, isra, 1.5, 5)
	; a beat too late, and not to his face
	isra.SetLookAt(CorvanBed)
	Utility.Wait(1.8)
	Speak(isra, Circle6, CorvanBed, 1.6, 6)
	Speak(corvan, Circle7, isra, 3.8, 7)
	Send(isra, 4, IsraOut, 200.0, 11.0)
	isra.SetAlpha(0.0, True)
	Utility.Wait(0.8)

	; alone. The light rises round him, and he looks down.
	TurnTo(corvan, CorvanBed, LookPillow)
	Utility.Wait(1.2)
	ObjectReference change = Ours(0xD3B) as ObjectReference
	change.EnableNoWait(True)
	GemGlow.EnableNoWait(True)
	Utility.Wait(2.2)
	Speak(corvan, Circle8, change, 3.6, 8)
	Utility.Wait(0.5)
	ObjectReference flash = Ours(0xD46) as ObjectReference
	flash.EnableNoWait()
	Capture.Play(change)
	BedLamp.DisableNoWait()
	corvan.SetAlpha(0.0, True)
	Actor shade = MakeShade(CorvanBed)
	Remove(corvan)
	flash.DisableNoWait(True)
	Cold.Play(shade)
	Utility.Wait(1.5)
	Speak(shade, Circle9, IsraOut, 1.6, 9)
	RunAway(Ours(0xD44) as ObjectReference)
	; the cold comes in: only what has no body, because the player may stand where the drifts were
	Snow(0x03CFCD, True)
	Snow(0x03CFEE, True)
	Snow(0x03CFEF, True)
	Snow(0x03CFE5, True)
	Snow(0x03CFE6, True)
	Utility.Wait(1.5)
	Speak(shade, Circle10, IsraOut, 2.8, 10)
	Utility.Wait(2.5)

	Remove(shade)
	Remove(isra)
	Restore()
EndFunction

; ---------------------------------------------------------------- 4. The Empty Chair

Topic Function ThroneLine(Int aiNumber)
	Return Ours(0xC58 + (aiNumber - 1) * 2) as Topic
EndFunction

Function Throne()
	; the snow is lying by now
	Prepare(6, False)
	ObjectReference shadeMark = Ours(0xD3E) as ObjectReference
	ObjectReference mageMark = Ours(0xD41) as ObjectReference
	ObjectReference seat = Ours(0xD45) as ObjectReference
	If InTheWay(shadeMark) || InTheWay(mageMark)
		Game.GetPlayer().MoveTo(Ours(0xD43) as ObjectReference)
	EndIf
	Actor mage = Make(Ours(0xC0A) as ActorBase, mageMark)
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestop(None)
	Glow(mage)
	Actor shade = MakeShade(shadeMark)
	Mark("effect on")
	mage.SetLookAt(shade)
	shade.SetLookAt(seat)
	Utility.Wait(2.0)

	Speak(mage, ThroneLine(1), shade, 3.6, 1)
	Speak(shade, ThroneLine(2), seat, 1.8, 2)
	Speak(mage, ThroneLine(3), seat, 3.2, 3)
	Speak(shade, ThroneLine(4), mage, 3.6, 4)
	Utility.Wait(0.8)
	Speak(mage, ThroneLine(5), shade, 2.4, 5)
	Speak(shade, ThroneLine(6), IsraOut, 3.8, 6)
	Utility.Wait(1.0)
	Send(shade, 7, Ours(0xD3F) as ObjectReference, 50.0, 6.0)
	shade.SetLookAt(LookShip)
	Utility.Wait(0.8)
	Speak(shade, ThroneLine(7), LookShip, 4.5, 7)
	Utility.Wait(0.6)
	Speak(mage, ThroneLine(8), shade, 1.6, 8)
	Send(mage, 8, Ours(0xD42) as ObjectReference, 200.0, 4.5)
	mage.SetAlpha(0.0, True)
	shade.SetLookAt(LookShip)
	Utility.Wait(2.5)

	Remove(mage)
	Remove(shade)
	Restore()
EndFunction

; ---------------------------------------------------------------- 3. A Lamp

Function Lamp()
	Hollow().ShipRef.DisableNoWait()
	Prepare(5)
	If InTheWay(Chair) || InTheWay(BedLamp)
		Game.GetPlayer().MoveTo(ViewShip)
	EndIf
	; years before there was a cage: neither it nor its dead man
	Snow(0x03CFBD, False)
	Actor dead = Game.GetFormFromFile(0x01EC0C, "Enderal - Forgotten Stories.esm") as Actor
	If dead && dead.Is3DLoaded()
		dead.SetAlpha(0.0)
	EndIf
	BedLamp.EnableNoWait()
	Chair.Enable(False)
	Actor corvan = Make(CorvanBase, Chair)
	Actor boy = MakeUnseen(BoyBase, LookPillow)
	Float waited = 0.0
	While waited < 4.0 && corvan.GetSitState() < 3
		Utility.Wait(0.25)
		waited += 0.25
	EndWhile
	Mark("seated after " + waited + ": " + corvan.GetSitState() + " at " + corvan.X + ", " + corvan.Y + ", " + corvan.Z)
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestop(None)
	Glow(corvan)
	boy.SetAlpha(0.0)
	Mark("effect on")
	corvan.SetLookAt(LookPillow)
	Utility.Wait(2.0)

	Speak(boy, Lamp1, None, 2.0, 1)
	Speak(corvan, Lamp2, LookShip, 4.3, 2)
	Speak(boy, Lamp3, None, 4.1, 3)
	Utility.Wait(1.2)
	Speak(corvan, Lamp4, LookPillow, 1.8, 4)
	Utility.Wait(0.8)
	Speak(boy, Lamp5, None, 1.7, 5)
	Speak(corvan, Lamp6, LookPillow, 2.7, 6)
	Speak(boy, Lamp7, None, 1.5, 7)
	Speak(corvan, Lamp8, LookPillow, 1.4, 8)
	; his breathing slows and stops here, once it is recorded
	Utility.Wait(4.0)
	Speak(corvan, Lamp9, LookLamp, 3.7, 9)
	corvan.SetLookAt(LookPillow)
	Utility.Wait(2.0)

	corvan.SetAlpha(0.0, True)
	Utility.Wait(0.8)
	Remove(corvan)
	Remove(boy)
	Chair.DisableNoWait()
	Snow(0x03CFBD, True)
	If dead
		dead.SetAlpha(1.0)
	EndIf
	Restore()
	; and what is left of him goes into the stone
	Hollow().ShipRef.Enable(False)
	Utility.Wait(0.6)
	Hollow().Catch()
EndFunction
