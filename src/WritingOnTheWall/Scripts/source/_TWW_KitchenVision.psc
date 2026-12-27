Scriptname _TWW_KitchenVision Extends Quest
{The monastery's kitchen: the Quartermaster tells the cook to find more meat, and he does. Starts from the cooking pot (_TWW_KitchenPot). Effect and fades are SureAI's own.}

Actor Property Cook Auto
Actor Property Quartermaster Auto
FormList Property VisionRefs Auto
{Both ghosts, for VisionControl.}
ObjectReference Property Stove Auto
{Our invisible cooking pot, laid over the monastery's: the cook stirs at it.}
ObjectReference Property TurnMarker Auto
ObjectReference Property StalkMarker Auto
GlobalVariable Property CookPlace Auto
{0 at the pot, 1 behind the Quartermaster with the cleaver}
GlobalVariable Property QuartermasterPlace Auto
{0 waits inside the door, 1 to the pot, 2 back to the door, 3 turned round}
Weapon Property Cleaver Auto

Topic Property Line1 Auto
Topic Property Line2 Auto
Topic Property Line3 Auto
Topic Property Line4 Auto
Topic Property Line5 Auto
Topic Property Line6 Auto
Topic Property Line7 Auto
Topic Property Line8 Auto

Idle Property AddIngredient Auto
VisualEffect Property MemoryFX Auto
ImageSpaceModifier Property FadeOut Auto
ImageSpaceModifier Property BlackHold Auto
ImageSpaceModifier Property FadeBack Auto
Sound Property Heartbeat Auto
Sound Property Whisper Auto
Sound Property AxeFlesh Auto
Sound Property BodyFall Auto

Bool Property Played = False Auto Hidden

Bool running = False
ObjectReference pot
ObjectReference leg
ObjectReference hand
Bool byHand = False           ; he does without the furniture (CheckCook)
; Add no property here once this has shipped to a save: look new things up with GetFormFromFile.

ObjectReference Function Theirs(Int aiID)
	Return Game.GetFormFromFile(aiID, "EAM SE - Enderal Apothecarii Monastery.esp") as ObjectReference
EndFunction

; The living cook must be dead first. A body the game has cleaned away counts as dead.
Bool Function CookIsDead()
	Actor madCook = Theirs(0x03FCA8) as Actor
	Return !madCook || madCook.IsDead() || madCook.IsDisabled()
EndFunction

Function Begin(ObjectReference akPot)
	If running || Played
		Return
	EndIf
	running = True
	pot = akPot
	RegisterForSingleUpdate(0.05)
EndFunction

Event OnUpdate()
	If running && !Played
		Play()
	EndIf
EndEvent

Function Mark(String asWhat)
	Debug.Trace("[TwwKitchen] " + asWhat + " at " + Utility.GetCurrentRealTime() + " s")
EndFunction

; Say() turns the speaker's head to the player, so the look is set again once the line has begun.
Function Speak(Actor akWho, Topic akLine, ObjectReference akLook, Float afSeconds, Int aiNumber)
	Mark("line " + aiNumber + ", loaded " + akWho.Is3DLoaded() + ", at " + akWho.X + ", " + akWho.Y + ", package " + akWho.GetCurrentPackage())
	akWho.SetLookAt(akLook)
	akWho.Say(akLine)
	Utility.Wait(0.1)
	akWho.SetLookAt(akLook)
	Utility.Wait(0.4)
	akWho.SetLookAt(akLook)
	Utility.Wait(afSeconds - 0.5)
EndFunction

Function PlayAt(Sound akSound, ObjectReference akWhere, Float afVolume)
	Int id = akSound.Play(akWhere)
	Sound.SetInstanceVolume(id, afVolume)
EndFunction

; Our own sound markers for the game's kill scenes: looked up, because a save that already runs this
; quest would keep the old properties.
Function PlayOurs(Int aiID, ObjectReference akWhere)
	Sound cut = Game.GetFormFromFile(aiID, "Master Tomes - The Writing on the Wall.esp") as Sound
	If cut
		cut.Play(akWhere)
	Else
		Debug.Trace("[TwwKitchen] no sound " + aiID)
	EndIf
EndFunction

Function Show(Actor akGhost)
	akGhost.Enable(False)
	akGhost.SetAlpha(0.0)
	_00E_Func_WaitForRef.WaitForReferenceToLoad(akGhost)
	akGhost.SetAlpha(0.0)
	akGhost.SetGhost(True)
EndFunction

; The Red Madness in his eyes: the texture alone is too dull to be seen in a vision (20-mad-eyes.ps1).
Function MadEyes(Bool abOn)
	VisualEffect glow = Game.GetFormFromFile(0x000EE2, "Master Tomes - The Writing on the Wall.esp") as VisualEffect
	TextureSet red = Game.GetFormFromFile(0x097C1E, "Skyrim.esm") as TextureSet
	Debug.Trace("[TwwKitchen] mad eyes " + abOn + ", light " + glow + ", texture " + red)
	If abOn && red
		Cook.SetEyeTexture(red)
	EndIf
	If glow && abOn
		glow.Play(Cook)
	ElseIf glow
		glow.Stop(Cook)
	EndIf
EndFunction

Function SendCook(Int aiPlace)
	If byHand
		Debug.SendAnimationEvent(Cook, "IdleForceDefaultState")
	EndIf
	CookPlace.SetValueInt(aiPlace)
	Cook.EvaluatePackage()
EndFunction

Function SendQuartermaster(Int aiPlace)
	QuartermasterPlace.SetValueInt(aiPlace)
	Quartermaster.EvaluatePackage()
EndFunction

; Until he sits at the pot (the game's word for using furniture; 2 is taking his place), at most
; afMost seconds.
Function WaitForStirring(Float afMost)
	Float waited = 0.0
	While !byHand && waited < afMost && Cook.GetSitState() < 2
		Utility.Wait(0.25)
		waited += 0.25
	EndWhile
	Mark("stirring: sit state " + Cook.GetSitState() + " after " + waited + ", cook " + Cook.X + ", " + Cook.Y + ", package " + Cook.GetCurrentPackage())
EndFunction

; He must stand at our pot. In a new game he came up at the bloody cleaver in the garden, 180,000 units off, and so did a second
; actor placed at the pot (2026-12-27, cause not known). So he is looked at as soon as he is there, and if he is not at the pot
; he does without the furniture: from the Quartermaster's marker to the pot, with no package, and the stirring played on him.
Bool Function CookIsAtPot()
	Return Cook.GetDistance(Stove) < 200.0 && Math.Abs(Cook.X - Stove.X) < 200.0 && Math.Abs(Cook.Y - Stove.Y) < 200.0
EndFunction

Function Where(String asWhen)
	Mark(asWhen + ": cook " + Cook.X + ", " + Cook.Y + ", " + Cook.Z + ", sit state " + Cook.GetSitState() + ", loaded " + Cook.Is3DLoaded() + ", package " + Cook.GetCurrentPackage())
EndFunction

Function CheckCook()
	If !byHand && CookIsAtPot()
		Return
	EndIf
	If !byHand
		Where("not at the pot")
		Mark("the stove: loaded " + Stove.Is3DLoaded() + ", its mesh at " + NetImmerse.GetNodeWorldPositionX(Stove, "", False) + ", " + NetImmerse.GetNodeWorldPositionY(Stove, "", False) + ", " + NetImmerse.GetNodeWorldPositionZ(Stove, "", False))
		byHand = True
	EndIf
	; no package has this number
	CookPlace.SetValueInt(9)
	Cook.Disable(False)
	Cook.MoveTo(Game.GetFormFromFile(0xE0D, "Master Tomes - The Writing on the Wall.esp") as ObjectReference)
	Show(Cook)
	Where("on the Quartermaster's marker")
	Cook.EvaluatePackage()
	Cook.SetPosition(Stove.X, Stove.Y - 30.0, 0.0)
	Cook.SetAngle(0.0, 0.0, Stove.GetAngleZ())
	Utility.Wait(0.2)
	Debug.SendAnimationEvent(Cook, "IdleCookingPotEnterInstant")
	Where("by hand at the pot")
EndFunction

; The clean way to put a marker somewhere, turned towards akTo.
Function PlaceMarker(ObjectReference akMarker, Float afX, Float afY, ObjectReference akTo)
	akMarker.SetPosition(afX, afY, akMarker.Z)
	akMarker.SetAngle(0.0, 0.0, akMarker.GetAngleZ() + akMarker.GetHeadingAngle(akTo))
EndFunction

Function ShowLimbs(Bool abShow)
	If leg
		If abShow
			leg.EnableNoWait()
		Else
			leg.DisableNoWait()
		EndIf
	EndIf
	If hand
		If abShow
			hand.EnableNoWait()
		Else
			hand.DisableNoWait()
		EndIf
	EndIf
EndFunction

Function Play()
	Mark("start, quest running " + IsRunning())
	Played = True
	Actor player = Game.GetPlayer()
	_00E_PlayerFunctions playerScript = player as _00E_PlayerFunctions
	Actor corpse = Theirs(0x03FCA8) as Actor
	leg = Theirs(0x04EB1D)
	hand = Theirs(0x04EB1F)
	; What they look at in the pot. The pot itself will not do: its origin is on the floor.
	ObjectReference soup = Game.GetFormFromFile(0xE23, "Master Tomes - The Writing on the Wall.esp") as ObjectReference
	Idle pointAt = Game.GetFormFromFile(0x0FFA0C, "Skyrim.esm") as Idle
	Debug.Trace("[TwwKitchen] corpse " + corpse + ", leg " + leg + ", hand " + hand + ", soup " + soup + ", gesture " + pointAt)
	_FS_TheriantrophistControlQuest.TransformBackIfTransformed()
	; as in SureAI's visions, he may walk about and look, and nothing else. He is not moved until the end.
	Game.DisablePlayerControls(False, True, True, False, True, True, True, False)
	Game.ForceFirstPerson()

	; Everyone takes his place unseen; the flash with which the effect begins covers the rest.
	playerScript.StopRandomHeadTracking()
	CookPlace.SetValueInt(0)
	QuartermasterPlace.SetValueInt(0)
	Stove.Enable()
	; Only ever our invisible trigger. A save from before 2026-12-26 still has the script on the monastery's
	; own pot, so what was touched may be that one: switched off, the pot was missing from the vision.
	ObjectReference potCover = Game.GetFormFromFile(0xE3B, "Master Tomes - The Writing on the Wall.esp") as ObjectReference
	ObjectReference theirPot = Theirs(0x003DD6)
	If potCover
		potCover.DisableNoWait()
	EndIf
	If theirPot && theirPot.IsDisabled()
		theirPot.EnableNoWait()
	EndIf
	Debug.Trace("[TwwKitchen] touched " + pot + ", trigger " + potCover + ", their pot " + theirPot)
	; Put each where he belongs before he is seen: once the cook turned up out in the garden instead.
	ObjectReference waitSpot = Game.GetFormFromFile(0xE0D, "Master Tomes - The Writing on the Wall.esp") as ObjectReference
	; made new for the scene (_TWW_VisionGhosts); the placed ones come back at its end
	Actor placedCook = Cook
	Cook = _TWW_VisionGhosts.Make(Cook, 0xDFB, Stove)
	Actor placedQuartermaster = Quartermaster
	Quartermaster = _TWW_VisionGhosts.Make(Quartermaster, 0xDFC, waitSpot)
	Cook.MoveTo(Stove, 0.0, 0.0, 0.0, False)
	If waitSpot
		Quartermaster.MoveTo(waitSpot)
	EndIf
	Show(Cook)
	Show(Quartermaster)
	Debug.Trace("[TwwKitchen] player " + player.X + ", " + player.Y + " in " + player.GetParentCell() + "; stove " + Stove.X + ", " + Stove.Y + " in " + Stove.GetParentCell() + "; cook " + Cook.X + ", " + Cook.Y + " in " + Cook.GetParentCell() + "; quartermaster " + Quartermaster.X + ", " + Quartermaster.Y)
	Cook.EvaluatePackage()
	CheckCook()
	Cook.SetLookAt(soup)
	WaitForStirring(3.0)
	If corpse
		corpse.SetAlpha(0.0)
	EndIf
	ShowLimbs(False)
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestop(None)
	_TWW_VisionGhosts.Glow(Cook)
	_TWW_VisionGhosts.Glow(Quartermaster)
	Mark("effect on")
	Cook.SetLookAt(soup)
	Quartermaster.SetLookAt(Cook)
	Utility.Wait(1.0)

	; The waits are each recording's length and half a second: told to speak while he is still
	; speaking, a man says nothing at all (line 4 was lost to a wait of 3.7 for a line of 3.67).
	SendQuartermaster(1)
	Utility.Wait(2.6)
	; he glances into the pot, then at the man
	Speak(Quartermaster, Line1, soup, 1.8, 1)
	Quartermaster.SetLookAt(Cook)
	Utility.Wait(2.3)
	; to the pot, until "I warned him in autumn"
	Speak(Cook, Line2, soup, 2.4, 2)
	Cook.SetLookAt(Quartermaster)
	Utility.Wait(4.4)
	Speak(Quartermaster, Line3, Cook, 4.2, 3)
	Cook.SetLookAt(soup)
	Speak(Quartermaster, Line4, Cook, 0.6, 4)
	If pointAt
		Quartermaster.PlayIdle(pointAt)
	EndIf
	Utility.Wait(2.4)

	; The madness takes him while the Quartermaster is walking off, and he is after him before he
	; has finished speaking. Nobody waits for anybody.
	Heartbeat.Play(player)
	PlayAt(Whisper, Cook, 0.6)
	MadEyes(True)
	Quartermaster.ClearLookAt()
	SendQuartermaster(2)
	Utility.Wait(0.5)
	Speak(Cook, Line5, soup, 1.1, 5)
	Cook.EquipItem(Cleaver, True, True)
	SendCook(1)
	Utility.Wait(1.2)
	Heartbeat.Play(player)
	Utility.Wait(1.3)
	Cook.ClearLookAt()
	Cook.SetLookAt(Quartermaster)
	Cook.DrawWeapon()

	; "What was that, cook? Wait... your eyes, they're-": he turns wherever he has got to, and the
	; cook is sent to within an arm's length of that spot.
	Float dx = Cook.X - Quartermaster.X
	Float dy = Cook.Y - Quartermaster.Y
	Float apart = Math.Sqrt(dx * dx + dy * dy)
	If apart > 90.0
		PlaceMarker(StalkMarker, Quartermaster.X + dx / apart * 75.0, Quartermaster.Y + dy / apart * 75.0, Quartermaster)
	EndIf
	PlaceMarker(TurnMarker, Quartermaster.X + dx / NotZero(apart) * 6.0, Quartermaster.Y + dy / NotZero(apart) * 6.0, Cook)
	SendQuartermaster(3)
	Cook.EvaluatePackage()
	Mark("he turns at " + Quartermaster.X + ", " + Quartermaster.Y + ", cook " + apart + " away, sit state " + Cook.GetSitState())
	Speak(Quartermaster, Line6, Cook, 1.2, 6)
	Float off = Quartermaster.GetHeadingAngle(Cook)
	If Math.Abs(off) > 60.0
		Quartermaster.SetAngle(0.0, 0.0, Quartermaster.GetAngleZ() + off)
	EndIf
	; the blow falls on "they're", about 3 seconds into a line of 3.6
	Float spoken = 1.2
	While spoken < 4.0 && (spoken < 2.3 || Cook.GetDistance(Quartermaster) > 100.0)
		Utility.Wait(0.2)
		spoken += 0.2
	EndWhile
	Mark("the blow, " + spoken + " s into the line, turned " + off + ", cook " + Cook.GetDistance(Quartermaster) + " away, weapon drawn " + Cook.IsWeaponDrawn())
	; The game refuses an attack event from a man who is not fighting. This is how SureAI's scenes kill:
	; both play one animation, and the victim dies of it, so he must not be protected.
	Idle killMove = Game.GetFormFromFile(0x0F469B, "Skyrim.esm") as Idle
	Quartermaster.SetGhost(False)
	Cook.SetGhost(False)
	Bool struck = Cook.PlayIdleWithTarget(killMove, Quartermaster)
	If !struck
		; refused after a load, where this one was taken (the dormitory's cellar, 2026-12-27)
		struck = Cook.PlayIdleWithTarget(Game.GetFormFromFile(0x0F469A, "Skyrim.esm") as Idle, Quartermaster)
	EndIf
	Mark("kill move " + killMove + " took " + struck)
	; the blade lands half a second into it
	Utility.Wait(0.5)
	AxeFlesh.Play(player)
	Utility.Wait(0.2)
	BlackHold.Apply()
	Mark("black, he is dead " + Quartermaster.IsDead())
	PlayOurs(0xE25, player)
	Utility.Wait(0.6)
	BodyFall.Play(player)

	; In the dark: the cleaver through flesh and bone (E24), blood (E25), bones (E26), the blade pulled
	; out (E27). The kill move is 2.7 seconds long, and nobody is taken away before it is over.
	Utility.Wait(0.9)
	PlayOurs(0xE24, player)
	PlayOurs(0xE25, player)
	Utility.Wait(0.6)
	PlayOurs(0xE27, player)
	Quartermaster.DisableNoWait()
	Cook.SheatheWeapon()
	Cook.UnequipItem(Cleaver, False, True)
	Cook.ClearLookAt()
	; switched off and on again he is at his pot at once; only moved there, he took over 3 seconds
	CookPlace.SetValueInt(0)
	MadEyes(False)
	Cook.Disable(False)
	Cook.MoveTo(Stove, 0.0, 0.0, 0.0, False)
	Show(Cook)
	CheckCook()
	MadEyes(True)
	Cook.EvaluatePackage()
	ShowLimbs(True)
	Utility.Wait(0.3)
	PlayOurs(0xE24, player)
	PlayOurs(0xE26, player)
	Utility.Wait(0.6)
	PlayOurs(0xE27, player)
	Utility.Wait(0.5)
	PlayOurs(0xE24, player)
	PlayOurs(0xE26, player)
	PlayOurs(0xE25, player)
	Utility.Wait(1.0)
	WaitForStirring(3.0)
	Cook.SetAlpha(0.5)
	MemoryFX.Play(Cook)
	Cook.SetLookAt(soup)
	BlackHold.PopTo(FadeBack)
	Mark("light again")
	Utility.Wait(2.5)

	Speak(Cook, Line7, soup, 3.2, 7)
	Bool added = Cook.PlayIdle(AddIngredient)
	Mark("adds to the pot " + added)
	Utility.Wait(2.5)
	Speak(Cook, Line8, soup, 3.2, 8)

	If corpse
		corpse.SetAlpha(1.0, True)
	EndIf
	MadEyes(False)
	Cook.SetAlpha(0.0, True)
	Utility.Wait(0.7)
	; gone before the player is put back: he touched the pot from where the cook stands
	MemoryFX.Stop(Cook)
	Cook.Disable(False)
	Stove.DisableNoWait()
	; As in SureAI's visions, the player ends where he was when it began. That is what the effect does
	; unless its third argument is True. It takes a quarter of a second here.
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestopStop(None, None, False)
	Game.EnablePlayerControls()
	Mark("effect over, controls back, player at " + player.X + ", " + player.Y)
	; whatever happened above, nobody is left in the dark
	BlackHold.Remove()
	playerScript.ResumeRandomHeadTracking()
	MemoryFX.Stop(Quartermaster)
	If corpse
		corpse.SetAlpha(1.0)
	EndIf
	; a save from before 2026-12-26 may still have the monastery's own pot blocked
	If theirPot
		theirPot.BlockActivation(False)
	EndIf
	_TWW_VisionGhosts.Remove(Cook)
	Cook = placedCook
	_TWW_VisionGhosts.Remove(Quartermaster)
	Quartermaster = placedQuartermaster
	running = False
	Mark("end")
EndFunction

Float Function NotZero(Float afValue)
	If afValue < 0.01
		Return 0.01
	EndIf
	Return afValue
EndFunction
