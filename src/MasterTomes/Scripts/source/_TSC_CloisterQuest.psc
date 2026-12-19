Scriptname _TSC_CloisterQuest Extends Quest
{The Silent Cloister: what the quest does outside its dialogue. Arrival at the monastery, Maren's journal in the dormitory, the chapel key, the Abbot, her letter at the docks, the two pieces of the inscription, and Talia's work at her table (stages 45 to 48).}

Actor Property TaliaRef Auto
ObjectReference Property MonasteryMarker Auto
{The monastery mod's own map marker. Being near it is "arriving".}
WorldSpace Property Vyn Auto
ObjectReference Property TabletRef Auto
{The tablet on the altar in the Dock Tower. Disabled until the quest starts.}
MiscObject Property Rubbing Auto
MiscObject Property Tablet Auto
Book Property Note Auto
{Maren's journal in the dormitory ("Maren's Note" in the first build). Reading or taking it is stage 22, and her paper and charcoal come with it.}
MiscObject Property Paper Auto
Book Property Letter Auto
{Maren's unsent letter in the dock storage. Reading or taking it is "finding her" (stage 30).}
ReferenceAlias Property LetterAlias Auto
{Holds the letter's ref as a quest object, so the player cannot drop or sell it before the hand-in.}
Cell Property ChapelCell Auto
{The monastery mod's chapel, where the Abbot is.}
Key Property DockTowerKey Auto
{The key the Abbot carries. Holding it means he has been dealt with.}
ObjectReference Property StandMarker Auto
{Where she stands to cast, behind her alchemy table. Her travel package (stages 45 to 49) goes here.}
ObjectReference Property CastTarget Auto
{What she casts at, on the table.}

Float Property ArrivalDistance = 6000.0 Auto

; What the player has done. These are remembered from before the quest too, so that somebody who
; cleared the monastery first is carried forward once it starts.
Bool noteFound = False
Bool paperGiven = False
Bool letterFound = False
Bool chapelKeyFound = False
Bool abbotDone = False
Int abbotMissing = 0

Bool busy = False
Bool running = False

; ---------------------------------------------------------------- stages 10 to 39
;
;   10  on the way            20  arrived: search the dormitory
;   22  Maren's journal found: find the key to the chapel (the wall and the tablet count from here)
;   24  the Chapel Key held, or the player is in the chapel anyway: deal with the Abbot
;   26  the Abbot is dead, or the player got past him another way: find Maren, copy, recover
;   30  Maren's letter found  40  letter, rubbing and tablet: back to Talia
;
; Everything goes through Progress(), which looks at what the player has and holds and moves the
; quest FORWARD only. The books, the wall and the tablet call it from their events, and the update
; calls it every 5 seconds, so a lost event costs a few seconds and nothing else.

Function Started()
	; Stage 10. The tablet appears only now, so that nobody carries it off before the quest.
	TabletRef.Enable()
	Debug.Trace("[SilentCloister] started; tablet enabled, watching every 5 seconds")
	RegisterForSingleUpdate(5.0)
EndFunction

Function NoteFound()
	; From Maren's note, when it is read or taken.
	noteFound = True
	Debug.Trace("[SilentCloister] Maren's note found at stage " + GetStage())
	; Wait does not tick while a menu is open, so this returns once the note is closed.
	Utility.Wait(0.1)
	Progress()
EndFunction

Function LetterFound()
	; From Maren's letter, when it is read or taken.
	letterFound = True
	Debug.Trace("[SilentCloister] Maren's letter found at stage " + GetStage())
	Utility.Wait(0.1)
	Progress()
EndFunction

Function PieceFound()
	; From the inscription and the tablet.
	Progress()
EndFunction

Function GiveLetter(Actor akTo)
	; The hand-in. The alias is cleared first: a quest object cannot be relied on to leave the
	; player's inventory while its alias holds it.
	Actor player = Game.GetPlayer()
	LetterAlias.Clear()
	Int held = player.GetItemCount(Letter)
	Debug.Trace("[SilentCloister] handing over " + held + " letter(s)")
	If held > 0
		player.RemoveItem(Letter, held, False, akTo)
	EndIf
EndFunction

Bool Function AbbotDealtWith(Actor player)
	; He is a temporary reference in the monastery mod's chapel, so no alias can hold him and
	; nothing of ours is attached to him. Two signs are read instead. He carries the Dock Tower
	; Key, so holding it means he is dead and looted. And while the player stands in the chapel
	; his reference can be looked up: dead or disabled counts, and so does "not there" on two
	; checks in a row (a corpse that has been cleaned up).
	If player.GetItemCount(DockTowerKey) > 0
		Return True
	EndIf
	If player.GetParentCell() != ChapelCell
		abbotMissing = 0
		Return False
	EndIf
	Actor abbot = Game.GetFormFromFile(0x042F60, "EAM SE - Enderal Apothecarii Monastery.esp") as Actor
	If !abbot
		abbotMissing += 1
		Debug.Trace("[SilentCloister] in the chapel, and the Abbot's reference is not there (" + abbotMissing + ")")
		Return abbotMissing >= 2
	EndIf
	abbotMissing = 0
	Return abbot.IsDead() || abbot.IsDisabled()
EndFunction

Function Progress()
	Int stage = GetStage()
	If busy || stage < 10 || stage >= 40
		Return
	EndIf
	busy = True
	Actor player = Game.GetPlayer()

	; --- Maren's note: her paper and charcoal come with it, once.
	If !noteFound && player.GetItemCount(Note) > 0
		noteFound = True
	EndIf
	If noteFound && !paperGiven
		paperGiven = True
		player.AddItem(Paper, 1)
	EndIf
	If noteFound && GetStage() < 22
		Debug.Trace("[SilentCloister] stage 22: the note")
		SetStage(22)
		ShowStage(22)
	EndIf

	; --- her letter: it goes into the inventory even if it was only read where it lay.
	If !letterFound && player.GetItemCount(Letter) > 0
		letterFound = True
	EndIf
	If letterFound && player.GetItemCount(Letter) == 0
		ObjectReference letterRef = LetterAlias.GetReference()
		If letterRef
			player.AddItem(letterRef, 1, True)
		Else
			player.AddItem(Letter, 1, True)
		EndIf
	EndIf

	; --- the Chapel Key (EAM's 02B330, from the Abbot's rooms). Looked up by FormID rather than
	; held in a property, so that a save from before this stage existed has it too.
	If !chapelKeyFound
		Form chapelKey = Game.GetFormFromFile(0x02B330, "EAM SE - Enderal Apothecarii Monastery.esp")
		If chapelKey && player.GetItemCount(chapelKey) > 0
			chapelKeyFound = True
		EndIf
	EndIf
	If GetStage() == 22 && (chapelKeyFound || player.GetParentCell() == ChapelCell)
		Debug.Trace("[SilentCloister] stage 24: chapel key " + chapelKeyFound + ", in the chapel " + (player.GetParentCell() == ChapelCell))
		SetStage(24)
		ShowStage(24)
	EndIf

	; --- the Abbot
	If !abbotDone && AbbotDealtWith(player)
		abbotDone = True
		Debug.Trace("[SilentCloister] the Abbot has been dealt with (stage " + GetStage() + ")")
	EndIf

	Bool hasRubbing = player.GetItemCount(Rubbing) > 0
	Bool hasTablet = player.GetItemCount(Tablet) > 0

	; --- 26: past the Abbot. By his death, or by having got at the work or at Maren without it
	; (the library's key opens another way down), so that nobody waits on a fight they skipped.
	stage = GetStage()
	If stage >= 22 && stage < 26 && (abbotDone || hasRubbing || hasTablet || letterFound)
		Debug.Trace("[SilentCloister] stage 26: abbot " + abbotDone + ", rubbing " + hasRubbing + ", tablet " + hasTablet + ", letter " + letterFound)
		SetStage(26)
		ShowStage(26)
	EndIf

	; --- 30: Maren found. From any stage: a player who never saw the note is not held up.
	If letterFound && GetStage() < 30
		Debug.Trace("[SilentCloister] stage 30: the letter (from stage " + GetStage() + ")")
		SetStage(30)
		ShowStage(30)
	EndIf

	; --- the two pieces count from stage 22 on, whenever they are picked up.
	If GetStage() >= 22
		If hasRubbing && !IsObjectiveCompleted(30)
			SetObjectiveDisplayed(30)
			SetObjectiveCompleted(30)
		EndIf
		If hasTablet && !IsObjectiveCompleted(31)
			SetObjectiveDisplayed(31)
			SetObjectiveCompleted(31)
		EndIf
	EndIf

	; --- 40: all three.
	If GetStage() >= 30 && hasRubbing && hasTablet
		Debug.Trace("[SilentCloister] stage 40: letter, rubbing and tablet")
		SetStage(40)
		ShowStage(40)
	EndIf
	busy = False
EndFunction

Function ShowStage(Int shown)
	; The objectives of stages 20 to 40, worked out here rather than in stage fragments: a
	; fragment calling back into this script while Progress() is inside SetStage would be waiting
	; on the very script that is waiting on it. Called from Progress() and from every update, and
	; safe to call twice: it only ever shows what is not shown and completes what is not completed.
	If shown < 20 || shown > 40
		Return
	EndIf
	Finish(10)
	If shown == 20
		Show(20)
		Return
	EndIf
	Finish(20)
	If shown == 22
		Show(22)
		Return
	EndIf
	; from 24 on
	Settle(22, chapelKeyFound)
	If shown == 24
		Show(24)
		Return
	EndIf
	; from 26 on
	Settle(24, abbotDone)
	Show(30)
	Show(31)
	If shown == 26
		Show(26)
		Return
	EndIf
	Finish(26)
	If shown == 40
		Show(40)
	EndIf
EndFunction

Function Show(Int objective)
	If !IsObjectiveDisplayed(objective) && !IsObjectiveCompleted(objective)
		SetObjectiveDisplayed(objective)
	EndIf
EndFunction

Function Settle(Int objective, Bool done)
	; An objective the quest has moved past: ticked if the player did it, withdrawn if they
	; went round it (the Abbot can be bypassed through the library's key).
	If IsObjectiveDisplayed(objective) && !IsObjectiveCompleted(objective)
		If done
			SetObjectiveCompleted(objective)
		Else
			SetObjectiveDisplayed(objective, False)
		EndIf
	EndIf
EndFunction

Function Finish(Int objective)
	If IsObjectiveDisplayed(objective) && !IsObjectiveCompleted(objective)
		SetObjectiveCompleted(objective)
	EndIf
EndFunction

Function Arrived()
	If GetStage() != 10
		Return
	EndIf
	Debug.Trace("[SilentCloister] the player has reached the monastery")
	SetStage(20)
	ShowStage(20)
EndFunction

Event OnUpdate()
	Int stage = GetStage()
	If stage >= 10 && stage < 40
		Actor player = Game.GetPlayer()
		If stage == 10 && !player.IsInInterior() && player.GetWorldSpace() == Vyn
			; GetDistance is only meaningful inside one worldspace, hence the checks above.
			Float distance = player.GetDistance(MonasteryMarker)
			If distance > 0.0 && distance < ArrivalDistance
				Arrived()
			EndIf
		EndIf
		Progress()
		; Also after a stage set from the console, which runs no code of ours.
		ShowStage(GetStage())
		If GetStage() < 40
			RegisterForSingleUpdate(5.0)
		EndIf
	ElseIf stage == 45 && !running
		RunExperiment()
	EndIf
EndEvent

; ---------------------------------------------------------------- stages 45 to 48

Function Begin()
	RegisterForSingleUpdate(0.5)
EndFunction

Function RunExperiment()
	running = True
	TaliaRef.BlockActivation(True)
	; At stage 45 her travel package is on, ahead of her daily packages.
	Debug.Trace("[SilentCloister] stage 45: before EvaluatePackage she runs " + TaliaRef.GetCurrentPackage() + ", sit state " + TaliaRef.GetSitState())
	TaliaRef.EvaluatePackage()
	Utility.Wait(1.0)
	Debug.Trace("[SilentCloister] one second after EvaluatePackage she runs " + TaliaRef.GetCurrentPackage() + ", sit state " + TaliaRef.GetSitState())
	Int ticks = 0
	Float lastDistance = TaliaRef.GetDistance(StandMarker)
	While ticks < 60 && TaliaRef.GetDistance(StandMarker) > 48.0
		; Every three seconds: if she is still at the bench, or has not come closer, pull her
		; out of whatever she is doing and have her packages looked at again.
		If ticks % 6 == 0
			Float nowDistance = TaliaRef.GetDistance(StandMarker)
			If TaliaRef.GetSitState() != 0 || (ticks > 0 && nowDistance > lastDistance - 10.0)
				Debug.Trace("[SilentCloister] not on her way after " + (ticks * 0.5) + " s (sit state " + TaliaRef.GetSitState() + ", package " + TaliaRef.GetCurrentPackage() + ", distance " + nowDistance + "); resetting her")
				TaliaRef.MoveTo(TaliaRef)
				TaliaRef.EvaluatePackage()
			EndIf
			lastDistance = nowDistance
		EndIf
		Utility.Wait(0.5)
		ticks += 1
	EndWhile
	Debug.Trace("[SilentCloister] Talia is " + TaliaRef.GetDistance(StandMarker) + " from the stand marker after " + (ticks * 0.5) + " s, running " + TaliaRef.GetCurrentPackage())
	If TaliaRef.GetDistance(StandMarker) > 80.0
		TaliaRef.MoveTo(StandMarker)
	EndIf
	Utility.Wait(0.5)
	Float turnTo = TaliaRef.GetAngleZ() + TaliaRef.GetHeadingAngle(CastTarget)
	TaliaRef.TranslateTo(TaliaRef.GetPositionX(), TaliaRef.GetPositionY(), TaliaRef.GetPositionZ(), 0.0, 0.0, turnTo, 10.0, 120.0)
	Utility.Wait(1.5)
	TaliaRef.StopTranslation()
	; Stage 46 switches on her UseMagic package: a real cast of the ritual spell at the table,
	; with the engine's own two-handed ritual animation (three seconds of charge, then release).
	SetStage(46)
	TaliaRef.EvaluatePackage()
	Debug.Trace("[SilentCloister] stage 46: she runs " + TaliaRef.GetCurrentPackage())
	Utility.Wait(7.0)
	SetStage(48)
	TaliaRef.EvaluatePackage()
	Utility.Wait(1.5)
	TaliaRef.BlockActivation(False)
	running = False
	Utility.Wait(0.3)
	; She speaks first: this is the player activating her, which opens her dialogue. Not if the
	; player has walked out of the shop in the meantime.
	Actor player = Game.GetPlayer()
	If player.GetParentCell() == TaliaRef.GetParentCell()
		Debug.Trace("[SilentCloister] stage 48: opening her dialogue")
		TaliaRef.Activate(player)
	Else
		Debug.Trace("[SilentCloister] stage 48: the player has left, so she waits to be spoken to")
	EndIf
EndFunction
