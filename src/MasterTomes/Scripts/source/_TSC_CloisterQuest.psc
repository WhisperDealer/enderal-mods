Scriptname _TSC_CloisterQuest Extends Quest
{The Silent Cloister: what the quest does outside its dialogue. Arrival at the monastery, Maren's journal in the dormitory, the chapel key, the Abbot and his key, her letter at the docks, the two pieces of the inscription, and Talia's work at her table (stages 45 to 48).}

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
{The key the Abbot carries (and one other of the monastery's dead). Holding it opens the tower.}
ObjectReference Property StandMarker Auto
{Where she stands to cast, behind her alchemy table. Her travel package (stages 45 to 49) goes here.}
ObjectReference Property CastTarget Auto
{What she casts at, on the table.}

Float Property ArrivalDistance = 6000.0 Auto

; What the player has done. Each is a latch: once true it stays true. They are kept from before
; the quest too (this script runs from game start), so that somebody who cleared the monastery
; first is carried forward once it begins. No new PROPERTY or alias is added in later builds:
; a save that already runs the quest would not have it. Things are looked up instead.
Bool noteFound = False        ; Maren's journal read or taken
Bool paperGiven = False
Bool chapelKeyFound = False   ; EAM's Chapel Key held at some point
Bool abbotDead = False        ; the Abbot seen dead (or gone) by the lookup
Bool towerKeyFound = False    ; the Dock Tower Key held at some point
Bool letterFound = False      ; Maren's letter read or taken
Bool cabinetKeyFound = False  ; Maren's key to the cabinet in the dormitory cellar held at some point
Bool abbotAliased = False     ; from the build before alias6Holds; no longer read
Int alias6Holds = 0           ; what alias 6 was last pointed at: 0 not yet set by this build, 1 nothing, 2 the Chapel Key, 3 our marker in the chapel, 4 the Abbot
Int abbotMissing = 0
Bool abbotDone = False        ; from the build before stage 25 (killed OR key held); read once below

Bool busy = False
Bool running = False

; ---------------------------------------------------------------- stages 10 to 39
;
;   10  on the way            20  arrived: search the dormitory
;   22  Maren's journal found: find the key to the chapel
;   24  the Chapel Key held, or the player is in the chapel anyway: deal with the Abbot
;   25  the Abbot is dead: take the Dock Tower Key from his body
;   26  the Dock Tower Key held, or a piece of the work held: find Maren, copy, recover
;   30  Maren's letter found  40  letter, rubbing and tablet: back to Talia
;
; Progress() works out, from the latches and the inventory, the furthest stage the player has
; earned, and sets it. It only ever moves FORWARD, and it does not care in which order things were
; done. The two books, the wall and the tablet call it from their events and the update calls it
; every few seconds, so a lost event costs seconds and nothing else.

Function Started()
	; Stage 10. The tablet appears only now, so that nobody carries it off before the quest.
	TabletRef.Enable()
	Debug.Trace("[SilentCloister] started; tablet enabled, watching every 5 seconds")
	RegisterForSingleUpdate(5.0)
EndFunction

Function NoteFound()
	; From Maren's journal, when it is read or taken.
	noteFound = True
	Debug.Trace("[SilentCloister] Maren's journal found at stage " + GetStage())
	; Wait does not tick while a menu is open, so this returns once the book is closed.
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

Bool Function CanCopyWall()
	; Asked by the inscription. The player can take a rubbing once they know of Maren's work, from
	; her journal or from her letter, with or without her paper; and no longer after the hand-in.
	Int stage = GetStage()
	Return (noteFound || letterFound || stage >= 22) && stage >= 10 && stage < 45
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

Function ReadAbbot(Actor player, Bool inChapel)
	; He is a temporary reference in the monastery mod's chapel, and nothing of ours is attached
	; to him. He is looked up by FormID. While the player is in the chapel the lookup finds him,
	; and then dead or disabled is
	; "dead", as is "not there" on two checks in a row (a corpse that was cleaned up).
	Actor abbot = Game.GetFormFromFile(0x042F60, "EAM SE - Enderal Apothecarii Monastery.esp") as Actor
	If abbot
		abbotMissing = 0
		If !abbotDead && (abbot.IsDead() || (inChapel && abbot.IsDisabled()))
			abbotDead = True
			Debug.Trace("[SilentCloister] the Abbot is dead (signal: the lookup; in the chapel " + inChapel + ")")
		EndIf
	ElseIf inChapel
		abbotMissing += 1
		Debug.Trace("[SilentCloister] in the chapel, and the Abbot's reference is not there (" + abbotMissing + ")")
		If !abbotDead && abbotMissing >= 2
			abbotDead = True
			Debug.Trace("[SilentCloister] the Abbot is dead (signal: his reference is gone)")
		EndIf
	Else
		abbotMissing = 0
	EndIf
EndFunction

Function PointAlias6(Actor player, Bool inChapel)
	; Alias 6 is the one moving target of the quest's middle: objectives 22 "find the key to the
	; chapel", 24 "deal with the Abbot", 25 "take the key from his body", 26 "go down the Dock
	; Tower and find Maren" and 30 "copy the inscription". Only one of them is open at a time.
	; What it should hold is worked out afresh on every check from the stage and from where the
	; player is, so it is right after a save and load, after leaving a room, and on a save made
	; by an earlier build. The rule throughout: NEVER point at a place the player cannot yet
	; enter, and never leave the engine to choose a door into a cell with several.
	;   22       the Chapel Key itself while the player is in the Abbot's Room and the key
	;            still lies there; otherwise nothing
	;   24, 25   the Abbot once he has been found (the player has been in the chapel); until
	;            then our marker at his place, which leads to the chapel from outside
	;   26       Maren's letter once the player is in the Dock Tower, in the Dock Storage or
	;            out on the docks; until then the Dock Tower's door in the grounds, and that
	;            only if they hold its key
	;   30       the wall once the player is in the Ancient Chamber; until then the door behind
	;            the dormitory's cabinet, and that only if they hold Maren's key to it
	; Everything is looked up by FormID (no new property: see above). A lookup that finds
	; nothing means no marker, never an error.
	Int stage = GetStage()
	If stage < 22 || stage >= 45
		Return
	EndIf
	ReferenceAlias target = GetAlias(6) as ReferenceAlias
	If !target
		Return
	EndIf
	If alias6Holds == 0 && abbotAliased
		; A save from the build that put the alias on the Abbot and left it there.
		alias6Holds = 4
	EndIf
	String eam = "EAM SE - Enderal Apothecarii Monastery.esp"
	Cell here = player.GetParentCell()
	Int want = 1
	ObjectReference wantRef = None
	If stage == 22
		Cell abbotRoom = Game.GetFormFromFile(0x0022FD, eam) as Cell
		If abbotRoom && here == abbotRoom && !chapelKeyFound
			ObjectReference keyRef = Game.GetFormFromFile(0x042F4A, eam) as ObjectReference
			If keyRef && keyRef.GetParentCell() == abbotRoom && !keyRef.IsDisabled()
				want = 2
				wantRef = keyRef
			EndIf
		EndIf
	ElseIf stage < 26
		Actor abbot = Game.GetFormFromFile(0x042F60, eam) as Actor
		If alias6Holds == 4 && target.GetReference()
			; Once on him it stays on him, and on his body, also when the player steps outside.
			want = 4
			wantRef = target.GetReference()
		ElseIf inChapel && abbot
			want = 4
			wantRef = abbot
		Else
			want = 3
			wantRef = Game.GetFormFromFile(0xD7C, "Master Tomes.esp") as ObjectReference
		EndIf
	ElseIf stage == 26
		Bool below = here == (Game.GetFormFromFile(0x0647F3, eam) as Cell) || here == (Game.GetFormFromFile(0x066ED3, eam) as Cell)
		If !below && !player.IsInInterior() && player.GetWorldSpace() == Vyn
			; Out on the docks: near the Dock Storage's outer door.
			ObjectReference storageDoor = Game.GetFormFromFile(0x066ED2, eam) as ObjectReference
			If storageDoor
				Float away = player.GetDistance(storageDoor)
				below = away > 0.0 && away < 5000.0
			EndIf
		EndIf
		If below
			want = 5
			wantRef = LetterAlias.GetReference()
		ElseIf towerKeyFound
			want = 6
			wantRef = Game.GetFormFromFile(0x064801, eam) as ObjectReference
		EndIf
	ElseIf stage == 30 && player.GetItemCount(Rubbing) == 0
		If here == (Game.GetFormFromFile(0x063AF7, eam) as Cell)
			want = 7
			wantRef = Game.GetFormFromFile(0xD75, "Master Tomes.esp") as ObjectReference
		ElseIf cabinetKeyFound
			want = 8
			wantRef = Game.GetFormFromFile(0x09223E, eam) as ObjectReference
		EndIf
	EndIf
	If !wantRef
		want = 1
	EndIf
	If want == alias6Holds
		Return
	EndIf
	If wantRef
		target.ForceRefTo(wantRef)
	Else
		target.Clear()
	EndIf
	Debug.Trace("[SilentCloister] alias 6 at stage " + stage + ": " + alias6Holds + " -> " + want + " (1 nothing, 2 chapel key, 3 chapel marker, 4 the Abbot, 5 the letter, 6 Dock Tower door, 7 the wall, 8 the door behind the cabinet) " + wantRef)
	alias6Holds = want
EndFunction

Function Progress()
	Int stage = GetStage()
	If busy || stage < 10 || stage >= 40
		Return
	EndIf
	busy = True
	Actor player = Game.GetPlayer()
	Bool inChapel = player.GetParentCell() == ChapelCell

	; --- read the world into the latches
	If !noteFound && player.GetItemCount(Note) > 0
		noteFound = True
	EndIf
	If !letterFound && player.GetItemCount(Letter) > 0
		letterFound = True
	EndIf
	If !chapelKeyFound
		; EAM's 02B330, from the Abbot's rooms. By FormID rather than a property (see above).
		Form chapelKey = Game.GetFormFromFile(0x02B330, "EAM SE - Enderal Apothecarii Monastery.esp")
		If chapelKey && player.GetItemCount(chapelKey) > 0
			chapelKeyFound = True
		EndIf
	EndIf
	If abbotDone && !abbotDead && !towerKeyFound
		; A save from the build that did not tell the two apart: he was dealt with one way or the other.
		abbotDead = True
	EndIf
	If !towerKeyFound && player.GetItemCount(DockTowerKey) > 0
		towerKeyFound = True
		Debug.Trace("[SilentCloister] the Dock Tower Key is held (signal: the key; Abbot seen dead " + abbotDead + ")")
	EndIf
	ReadAbbot(player, inChapel)
	Bool hasRubbing = player.GetItemCount(Rubbing) > 0
	Bool hasTablet = player.GetItemCount(Tablet) > 0

	; --- Maren's letter goes into the inventory even if it was only read where it lay.
	If letterFound && player.GetItemCount(Letter) == 0
		ObjectReference letterRef = LetterAlias.GetReference()
		If letterRef
			player.AddItem(letterRef, 1, True)
		Else
			player.AddItem(Letter, 1, True)
		EndIf
	EndIf
	; --- her key to the old way (EAM's 043BE5, which this plugin moves from the Library to her
	; body). Whoever has found her letter has the key: it is taken from her body if it is still
	; there, so that the letter's "the key is on me" is true and the copy can be finished.
	Form cabinetKey = Game.GetFormFromFile(0x043BE5, "EAM SE - Enderal Apothecarii Monastery.esp")
	If cabinetKey
		If !cabinetKeyFound && player.GetItemCount(cabinetKey) > 0
			cabinetKeyFound = True
		EndIf
		If letterFound && !cabinetKeyFound
			ObjectReference body = Game.GetFormFromFile(0x0A228B, "EAM SE - Enderal Apothecarii Monastery.esp") as ObjectReference
			If body && body.GetItemCount(cabinetKey) > 0
				body.RemoveItem(cabinetKey, body.GetItemCount(cabinetKey), True)
			EndIf
			player.AddItem(cabinetKey, 1)
			cabinetKeyFound = True
			Debug.Trace("[SilentCloister] Maren's key handed over with the letter (her body: " + body + ")")
		EndIf
	EndIf
	; --- her paper and charcoal come with the journal, once, and only while there is still a
	; rubbing to make with them.
	If noteFound && !paperGiven
		paperGiven = True
		If !hasRubbing
			player.AddItem(Paper, 1)
		EndIf
	EndIf

	; --- the furthest stage earned
	Int target = stage
	If noteFound && target < 22
		target = 22
	EndIf
	If target >= 22 && target < 26
		If towerKeyFound || hasRubbing || hasTablet
			; The tower is open to them (its key is the Abbot's, and one other corpse has one),
			; or they already hold a piece of the work, which lies beyond it. Either way the
			; chapel no longer stands between them and Maren.
			target = 26
		ElseIf abbotDead
			target = 25
		ElseIf (chapelKeyFound || inChapel) && target < 24
			target = 24
		EndIf
	EndIf
	If letterFound && target < 30
		; From any stage: a player who never saw the journal is not held up.
		target = 30
	EndIf
	If target >= 30 && hasRubbing && hasTablet
		target = 40
	EndIf
	If target > stage
		Debug.Trace("[SilentCloister] stage " + stage + " -> " + target + ": journal " + noteFound + ", chapel key " + chapelKeyFound + ", in chapel " + inChapel + ", abbot dead " + abbotDead + ", tower key " + towerKeyFound + ", letter " + letterFound + ", rubbing " + hasRubbing + ", tablet " + hasTablet)
		SetStage(target)
	EndIf
	PointAlias6(player, inChapel)
	ShowStage(GetStage())
	busy = False
EndFunction

Function ShowStage(Int shown)
	; The objectives of stages 20 to 40, worked out here rather than in stage fragments: a
	; fragment calling back into this script while Progress() is inside SetStage would be waiting
	; on the very script that is waiting on it. It is a pure function of the stage and the
	; latches, safe to call any number of times: it shows what is not shown, ticks what was done,
	; and WITHDRAWS what the player went round. It never re-shows a withdrawn or ticked objective.
	If shown < 20 || shown > 40
		Return
	EndIf
	Finish(10)
	If shown == 20
		Show(20)
		Return
	EndIf
	Settle(20, noteFound)
	If shown == 22
		Show(22)
		Return
	EndIf
	Settle(22, chapelKeyFound)
	If shown == 24
		Show(24)
		Return
	EndIf
	Settle(24, abbotDead)
	If shown == 25
		Show(25)
		Return
	EndIf
	Settle(25, towerKeyFound)
	; from 26 on: down the tower to Maren, and the piece that lies on the way
	Actor player = Game.GetPlayer()
	If player.GetItemCount(Tablet) > 0
		Tick(31)
	Else
		Show(31)
	EndIf
	If shown == 26
		Show(26)
		; The inscription is not asked for yet: its way in opens with the key Maren carries.
		; (An earlier build showed it here; a save from it has it taken back.)
		If IsObjectiveDisplayed(30) && !IsObjectiveCompleted(30)
			SetObjectiveDisplayed(30, False)
		EndIf
		Return
	EndIf
	; from 30 on: Maren is found, and the wall can be reached
	If IsObjectiveDisplayed(26)
		Finish(26)
	EndIf
	If player.GetItemCount(Rubbing) > 0
		Tick(30)
	Else
		Show(30)
	EndIf
	If shown == 40
		Tick(30)
		Tick(31)
		Show(40)
	EndIf
EndFunction

Function Show(Int objective)
	If !IsObjectiveDisplayed(objective) && !IsObjectiveCompleted(objective)
		SetObjectiveDisplayed(objective)
	EndIf
EndFunction

Function Finish(Int objective)
	; Ticks an objective that is on the list.
	If IsObjectiveDisplayed(objective) && !IsObjectiveCompleted(objective)
		SetObjectiveCompleted(objective)
	EndIf
EndFunction

Function Tick(Int objective)
	; Ticks an objective whether or not it was on the list yet (a piece picked up early).
	If !IsObjectiveCompleted(objective)
		If !IsObjectiveDisplayed(objective)
			SetObjectiveDisplayed(objective)
		EndIf
		SetObjectiveCompleted(objective)
	EndIf
EndFunction

Function Settle(Int objective, Bool done)
	; An objective the quest has moved past: ticked if the player did it, withdrawn if they
	; went round it.
	If IsObjectiveDisplayed(objective) && !IsObjectiveCompleted(objective)
		If done
			SetObjectiveCompleted(objective)
		Else
			SetObjectiveDisplayed(objective, False)
		EndIf
	EndIf
EndFunction

Function Arrived()
	If GetStage() != 10
		Return
	EndIf
	Debug.Trace("[SilentCloister] the player has reached the monastery")
	SetStage(20)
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
		; Also re-applies the objectives, which covers a stage set from the console.
		Progress()
		stage = GetStage()
		If stage < 40
			; Every second in the chapel while the Abbot matters, so that his death shows at once.
			Cell here = player.GetParentCell()
			If stage >= 22 && stage < 26 && (here == ChapelCell || (stage == 22 && here == Game.GetFormFromFile(0x0022FD, "EAM SE - Enderal Apothecarii Monastery.esp") as Cell))
				RegisterForSingleUpdate(1.0)
			ElseIf stage >= 22
				; In the monastery the markers follow the player from room to room.
				RegisterForSingleUpdate(2.0)
			Else
				RegisterForSingleUpdate(5.0)
			EndIf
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
