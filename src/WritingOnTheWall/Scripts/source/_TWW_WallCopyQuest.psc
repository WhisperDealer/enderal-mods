Scriptname _TWW_WallCopyQuest Extends Quest
{The Writing on the Wall: what the quest does outside its dialogue. Arrival at the monastery, Maren's journal in the dormitory, the chapel key, the Abbot and his key, her letter at the docks, the two pieces of the inscription, and Talia's work at her table (stages 45 to 48).}

Actor Property TaliaRef Auto
ObjectReference Property MonasteryMarker Auto
{The monastery mod's own map marker. Objective 10 points at it until the main gate behind it is loaded.}
WorldSpace Property Vyn Auto
MiscObject Property Rubbing Auto
Book Property Note Auto
{Maren's journal in the dormitory ("Maren's Note" in the first build). Reading or taking it is stage 22.}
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
{How near the map marker the main gate is watched, every second. Near is not arrived: see CheckGate.}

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
Int alias6Holds = 0           ; what alias 6 was last pointed at: see the trace in PointAlias6 for the codes
Int abbotMissing = 0
Bool abbotDone = False        ; from the build before stage 25 (killed OR key held); read once below
Bool roomKeyFound = False     ; EAM's Abbot's Room Key held at some point (it lies in Adila's room)
Bool towerEntered = False     ; in the Dock Tower, the Dock Storage or on the docks, from stage 26 on
Bool year3Found = False       ; Adila's Year 3 diary (EAM's 02B31F, behind the cabinet) held at some point
Bool cabinetOpen = False      ; the secret cabinet in the dormitory cellar (EAM's 0148CA) seen unlocked
Bool chamberReached = False    ; on the Ancient Chamber's floor (below its entrance ledge) from stage 30 on

Float translationStart = 0.0  ; game time (days) at which Talia took the rubbing; 0 = not yet

Bool roomKeyLaidOut = False   ; the Abbot's Room Key in Adila's room has been enabled (stage 22)

Bool busy = False
Bool running = False

; ---------------------------------------------------------------- stages 10 to 39
;
;   10  on the way            20  the main gate unlocked: search the dormitory
;   22  Maren's journal found: go to Adila's room (the Abbot's Room Key lies there)
;   23  the Abbot's Room Key held: gain access to the chapel (its key lies in the Abbot's Room)
;   24  the Chapel Key held, or the player is in the chapel anyway: confront the Abbot
;   25  the Abbot is dead: take the Dock Tower Key from his body
;   26  the Dock Tower Key held, or a piece of the work held: enter the Dock Tower
;   27  in the Dock Tower (or below it): find Maren
;   28  Maren found (her letter or her key, both on her body): find the secret room in the
;       dormitory (no marker)
;   30  the cabinet unlocked, or the player is in the Ancient Chamber: find the ancient chamber (no marker)
;   32  on the chamber floor, near the wall: scribe a copy of the ancient text (marker on the wall)
;   40  letter and rubbing: back to Talia
;
; Progress() works out, from the latches and the inventory, the furthest stage the player has
; earned, and sets it. It only ever moves FORWARD, and it does not care in which order things were
; done. The two books and the wall call it from their events and the update calls it
; every few seconds, so a lost event costs seconds and nothing else.

Function Started()
	; Stage 10. Talia's key to the monastery's main gate (EAM's 042F45). EAM's own copy, in Adila's
	; cave, is disabled by this plugin, so a player who does not hold one yet gets it here. Done
	; from the stage rather than from her line, so that setstage 10 gives it too.
	Form gateKey = Game.GetFormFromFile(0x042F45, "EAM SE - Enderal Apothecarii Monastery.esp")
	If gateKey && Game.GetPlayer().GetItemCount(gateKey) == 0
		Game.GetPlayer().AddItem(gateKey, 1)
	EndIf
	Debug.Trace("[WritingOnTheWall] started, watching every 5 seconds")
	RegisterForSingleUpdate(5.0)
EndFunction

Function NoteFound()
	; From Maren's journal, when it is read or taken.
	noteFound = True
	Debug.Trace("[WritingOnTheWall] Maren's journal found at stage " + GetStage())
	; Wait does not tick while a menu is open, so this returns once the book is closed.
	Utility.Wait(0.1)
	Progress()
EndFunction

Function LetterFound()
	; From Maren's letter, when it is read or taken.
	letterFound = True
	Debug.Trace("[WritingOnTheWall] Maren's letter found at stage " + GetStage())
	Utility.Wait(0.1)
	Progress()
EndFunction

Function PieceFound()
	; From the inscription.
	Progress()
EndFunction

Bool Function CanCopyWall()
	; Asked by the inscription. The player can take a rubbing once they know of Maren's work, from
	; her journal or from her letter, with or without her paper; and no longer after the hand-in.
	Int stage = GetStage()
	Return (noteFound || letterFound || stage >= 22) && stage >= 10 && stage < 42
EndFunction

Function GiveLetter(Actor akTo)
	; The hand-in. The alias is cleared first: a quest object cannot be relied on to leave the
	; player's inventory while its alias holds it.
	Actor player = Game.GetPlayer()
	LetterAlias.Clear()
	Int held = player.GetItemCount(Letter)
	Debug.Trace("[WritingOnTheWall] handing over " + held + " letter(s)")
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
			Debug.Trace("[WritingOnTheWall] the Abbot is dead (signal: the lookup; in the chapel " + inChapel + ")")
		EndIf
	ElseIf inChapel
		abbotMissing += 1
		Debug.Trace("[WritingOnTheWall] in the chapel, and the Abbot's reference is not there (" + abbotMissing + ")")
		If !abbotDead && abbotMissing >= 2
			abbotDead = True
			Debug.Trace("[WritingOnTheWall] the Abbot is dead (signal: his reference is gone)")
		EndIf
	Else
		abbotMissing = 0
	EndIf
EndFunction

Function PointAlias6(Actor player, Bool inChapel)
	; Alias 6 is the one moving target of the quest's middle: objectives 22 "go to Adila's room",
	; 23 "gain access to the chapel", 24 "confront the Abbot", 25 "take the key from his body",
	; 26 "enter the Dock Tower", 27 "find Maren" and 32 "scribe a copy". Only one of them
	; is open at a time. What it should hold is worked out afresh on every check from the stage and
	; from where the player is, so it is right after a save and load, after leaving a room, and on
	; a save made by an earlier build. The rule throughout: never point at a place the player
	; cannot yet enter.
	;   22       the Abbot's Room Key of ours beside Adila's Year 1 diary, while it lies there
	;   23       EAM's Chapel Key while the player is in the Abbot's Room and it lies there;
	;            otherwise our marker on the same spot (the key is a temporary ref)
	;   24, 25   the Abbot once he has been found (the player has been in the chapel); until
	;            then our marker at his place, which leads to the chapel from outside
	;   26       the Dock Tower's door in the grounds (EAM's 064801, the monastery's side, not
	;            the docks'), once they hold its key
	;   27       Maren's body while the player is in the Dock Storage; otherwise our marker on it
	;   28, 30   nothing ("find the secret room", "find the ancient chamber")
	;   32       the wall, while the player is on the chamber's floor; otherwise nothing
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
		ObjectReference roomKey = Game.GetFormFromFile(0xD7D, "Master Tomes - The Writing on the Wall.esp") as ObjectReference
		If !roomKeyFound && roomKey && roomKey.GetParentCell() && !roomKey.IsDisabled()
			want = 9
			wantRef = roomKey
		EndIf
	ElseIf stage == 23
		If !chapelKeyFound
			Cell abbotRoom = Game.GetFormFromFile(0x0022FD, eam) as Cell
			If abbotRoom && here == abbotRoom
				ObjectReference keyRef = Game.GetFormFromFile(0x042F4A, eam) as ObjectReference
				If keyRef && keyRef.GetParentCell() == abbotRoom && !keyRef.IsDisabled()
					want = 2
					wantRef = keyRef
				EndIf
			EndIf
			If !wantRef
				want = 10
				wantRef = Game.GetFormFromFile(0xD7E, "Master Tomes - The Writing on the Wall.esp") as ObjectReference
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
			wantRef = Game.GetFormFromFile(0xD7C, "Master Tomes - The Writing on the Wall.esp") as ObjectReference
		EndIf
	ElseIf stage == 26
		If towerKeyFound
			want = 6
			wantRef = Game.GetFormFromFile(0x064801, eam) as ObjectReference
		EndIf
	ElseIf stage == 27
		If here == (Game.GetFormFromFile(0x066ED3, eam) as Cell)
			ObjectReference body = Game.GetFormFromFile(0x0A228B, eam) as ObjectReference
			If body
				want = 12
				wantRef = body
			EndIf
		EndIf
		If !wantRef
			want = 11
			wantRef = Game.GetFormFromFile(0xD7F, "Master Tomes - The Writing on the Wall.esp") as ObjectReference
		EndIf
	ElseIf stage == 32 && player.GetItemCount(Rubbing) == 0 && InChamberFloor(player)
		; Stages 28 and 30 have no marker at all. Stage 32 shows the wall, and
		; only while the player is on the chamber's floor: its navmesh is three unlinked pieces (the
		; ledge by the door in and a step below it, both above z 6400, and the chamber), EAM's
		; navmesh info links none of them to a door, and from anywhere else a target here is led to
		; through the wrong door (seen in game).
		want = 7
		wantRef = Game.GetFormFromFile(0xD75, "Master Tomes - The Writing on the Wall.esp") as ObjectReference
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
	Debug.Trace("[WritingOnTheWall] alias 6 at stage " + stage + ": " + alias6Holds + " -> " + want + " (1 nothing, 2 chapel key, 3 chapel marker, 4 the Abbot, 6 Dock Tower door, 7 the wall, 8 the door behind the cabinet, 9 the Abbot's Room Key, 10 chapel-key marker, 11 Maren's marker, 12 Maren, 13 Year 3, 14 Year 3 marker) " + wantRef)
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
	If !roomKeyFound
		; EAM's 02B32A, which this plugin lays in Adila's room (its other copy, on the Arcanist, is removed).
		Form roomKey = Game.GetFormFromFile(0x02B32A, "EAM SE - Enderal Apothecarii Monastery.esp")
		If roomKey && player.GetItemCount(roomKey) > 0
			roomKeyFound = True
		EndIf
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
		Debug.Trace("[WritingOnTheWall] the Dock Tower Key is held (signal: the key; Abbot seen dead " + abbotDead + ")")
	EndIf
	ReadAbbot(player, inChapel)
	Bool hasRubbing = player.GetItemCount(Rubbing) > 0

	; --- the key to the dormitory's cabinet (EAM's 043BE5, the "Unknown Key"). Its copy in the
	; Library is disabled by this plugin, so the only one is on Maren's body: holding it is finding
	; her, and her letter, which lies beside her, comes with it.
	Form cabinetKey = Game.GetFormFromFile(0x043BE5, "EAM SE - Enderal Apothecarii Monastery.esp")
	If cabinetKey && !cabinetKeyFound && player.GetItemCount(cabinetKey) > 0
		cabinetKeyFound = True
		letterFound = True
		Debug.Trace("[WritingOnTheWall] Maren's key is held (her body was found)")
	EndIf
	; --- Adila's Year 3 diary, behind the cabinet in the dormitory (stage 28's objective).
	If !year3Found
		Form year3 = Game.GetFormFromFile(0x02B31F, "EAM SE - Enderal Apothecarii Monastery.esp")
		If year3 && player.GetItemCount(year3) > 0
			year3Found = True
		EndIf
	EndIf
	; --- the cabinet itself (user, 2026-12-27: the quest moves on as it is unlocked, not with the diary behind it). It is a
	; temporary ref, so it is only looked at from inside the dormitory, once it is loaded.
	If !cabinetOpen && stage >= 28 && player.GetParentCell() == (Game.GetFormFromFile(0x00220A, "EAM SE - Enderal Apothecarii Monastery.esp") as Cell)
		ObjectReference cabinet = Game.GetFormFromFile(0x0148CA, "EAM SE - Enderal Apothecarii Monastery.esp") as ObjectReference
		If cabinet && cabinet.Is3DLoaded() && !cabinet.IsLocked()
			cabinetOpen = True
			Debug.Trace("[WritingOnTheWall] the cabinet in the dormitory is unlocked")
		EndIf
	EndIf
	; --- in the Dock Tower, in the Dock Storage, or out on the docks by it. Only from stage 26, so
	; that a walk along the docks before then does not skip "Enter the Dock Tower".
	If !towerEntered && stage >= 26
		String eam = "EAM SE - Enderal Apothecarii Monastery.esp"
		Cell here = player.GetParentCell()
		If here == (Game.GetFormFromFile(0x0647F3, eam) as Cell) || here == (Game.GetFormFromFile(0x066ED3, eam) as Cell)
			towerEntered = True
		ElseIf !player.IsInInterior() && player.GetWorldSpace() == Vyn
			ObjectReference storageDoor = Game.GetFormFromFile(0x066ED2, eam) as ObjectReference
			If storageDoor
				Float away = player.GetDistance(storageDoor)
				towerEntered = away > 0.0 && away < 5000.0
			EndIf
		EndIf
		If towerEntered
			Debug.Trace("[WritingOnTheWall] the player is in the Dock Tower or below it")
		EndIf
	EndIf
	; --- Maren's letter goes into the inventory even if it was only read where it lay.
	If letterFound && player.GetItemCount(Letter) == 0
		ObjectReference letterRef = LetterAlias.GetReference()
		If letterRef
			player.AddItem(letterRef, 1, True)
		Else
			player.AddItem(Letter, 1, True)
		EndIf
	EndIf
	; --- her paper and charcoal come with her letter, once, and only while there is still a
	; rubbing to make with them. (Until 2026-12-27 they came with the journal, and gave her work away.)
	If letterFound && !paperGiven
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
		If towerKeyFound || hasRubbing
			; The tower is open to them (its key is the Abbot's),
			; or they already hold a piece of the work, which lies beyond it. Either way the
			; chapel no longer stands between them and Maren.
			target = 26
		ElseIf abbotDead
			target = 25
		ElseIf (chapelKeyFound || inChapel) && target < 24
			target = 24
		ElseIf roomKeyFound && target < 23
			target = 23
		EndIf
	EndIf
	If target == 26 && towerEntered
		target = 27
	EndIf
	If letterFound && target < 28
		; From any stage: a player who never saw the journal is not held up.
		target = 28
	EndIf
	If target == 28 && (cabinetOpen || year3Found || hasRubbing || player.GetParentCell() == (Game.GetFormFromFile(0x063AF7, "EAM SE - Enderal Apothecarii Monastery.esp") as Cell))
		target = 30
	EndIf
	If !chamberReached && target >= 30 && InChamberFloor(player)
		chamberReached = True
		Debug.Trace("[WritingOnTheWall] the player is on the Ancient Chamber's floor")
	EndIf
	If target == 30 && (chamberReached || hasRubbing)
		target = 32
	EndIf
	If target >= 30 && hasRubbing
		target = 40
	EndIf
	If target > stage
		Debug.Trace("[WritingOnTheWall] stage " + stage + " -> " + target + ": journal " + noteFound + ", room key " + roomKeyFound + ", chapel key " + chapelKeyFound + ", in chapel " + inChapel + ", abbot dead " + abbotDead + ", tower key " + towerKeyFound + ", in tower " + towerEntered + ", letter " + letterFound + ", cabinet open " + cabinetOpen + ", Year 3 " + year3Found + ", rubbing " + hasRubbing)
		SetStage(target)
	EndIf
	OpenTheWay(GetStage())
	PointAlias6(player, inChapel)
	ShowStage(GetStage())
	busy = False
EndFunction

Function OpenTheWay(Int stage)
	; Nothing that leads onward is there before its turn, so the monastery cannot be done out of
	; order. Each is enabled once and never again: a key that was picked up must not come back.
	If stage >= 22 && !roomKeyLaidOut
		; Maren's journal says where it is; until then it is not in Adila's room.
		roomKeyLaidOut = True
		ObjectReference roomKey = Game.GetFormFromFile(0xD7D, "Master Tomes - The Writing on the Wall.esp") as ObjectReference
		If roomKey && !roomKeyFound
			roomKey.Enable()
			Debug.Trace("[WritingOnTheWall] the Abbot's Room Key is laid out in Adila's room")
		EndIf
	EndIf
EndFunction

Bool Function InChamberFloor(Actor player)
	; In EAM's Ancient Chamber and below its entrance ledge and step (z 6400), that is, close to the wall.
	Return player.GetParentCell() == (Game.GetFormFromFile(0x063AF7, "EAM SE - Enderal Apothecarii Monastery.esp") as Cell) && player.GetPositionZ() <= 6400.0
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
	Settle(22, roomKeyFound)
	If shown == 23
		Show(23)
		Return
	EndIf
	Settle(23, chapelKeyFound)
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
	; from 26 on: down the tower to Maren
	Actor player = Game.GetPlayer()
	If shown == 26
		Show(26)
		; The inscription is not asked for yet: its way in opens with the key Maren carries.
		; (An earlier build showed it here; a save from it has it taken back.)
		If IsObjectiveDisplayed(30) && !IsObjectiveCompleted(30)
			SetObjectiveDisplayed(30, False)
		EndIf
		Return
	EndIf
	Settle(26, towerEntered)
	If shown == 27
		Show(27)
		If IsObjectiveDisplayed(30) && !IsObjectiveCompleted(30)
			SetObjectiveDisplayed(30, False)
		EndIf
		Return
	EndIf
	Settle(27, letterFound)
	If shown == 28
		Show(28)
		If IsObjectiveDisplayed(30) && !IsObjectiveCompleted(30)
			SetObjectiveDisplayed(30, False)
		EndIf
		Return
	EndIf
	; from 30 on: the way behind the cabinet is found
	Settle(28, cabinetOpen || year3Found)
	If shown == 30
		Show(30)
		Return
	EndIf
	; from 32 on: the chamber is found, and the wall is to be copied
	Settle(30, chamberReached || player.GetItemCount(Rubbing) > 0)
	If player.GetItemCount(Rubbing) > 0
		Tick(32)
	Else
		Show(32)
	EndIf
	If shown == 40
		Tick(32)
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

Function Arrived(String how)
	If GetStage() != 10
		Return
	EndIf
	Debug.Trace("[WritingOnTheWall] the player has entered the monastery (signal: " + how + ")")
	SetStage(20)
EndFunction

Bool Function CheckGate(Actor player)
	; Stage 10. "Arrived" is the main gate unlocked (EAM's 032677, Talia's key), so that the marker
	; never moves to the dormitory while the gate is still shut. The gate is a temporary ref: objective
	; 10's alias (0) holds EAM's map marker, 13 m in front of it, and is moved onto the gate only
	; while the gate is loaded. Returns True while the player is near, for a check every second.
	If player.IsInInterior()
		; Past the gate without unlocking it (the console, or over the walls).
		If InMonasteryRoom(player.GetParentCell())
			Arrived("a room inside")
		EndIf
		Return False
	EndIf
	Bool near = False
	ObjectReference gate = None
	If player.GetWorldSpace() == Vyn
		; GetDistance is only meaningful inside one worldspace, hence the checks above.
		Float distance = player.GetDistance(MonasteryMarker)
		near = distance > 0.0 && distance < ArrivalDistance
	EndIf
	If near
		gate = Game.GetFormFromFile(0x032677, "EAM SE - Enderal Apothecarii Monastery.esp") as ObjectReference
		If gate && !gate.Is3DLoaded()
			gate = None
		EndIf
	EndIf
	If gate && !gate.IsLocked()
		Arrived("the main gate is unlocked")
		Return False
	EndIf
	ReferenceAlias target = GetAlias(0) as ReferenceAlias
	ObjectReference want = MonasteryMarker
	If gate
		want = gate
	EndIf
	If target && target.GetReference() != want
		target.ForceRefTo(want)
		Debug.Trace("[WritingOnTheWall] objective 10 now points at " + want)
	EndIf
	Return near
EndFunction

Bool Function InMonasteryRoom(Cell here)
	; The rooms whose doors lie well inside the walls: dormitory, chapel, Abbot's Room, kitchen,
	; refectory, study room, warmth room. Not the docks, which are reached by water.
	String eam = "EAM SE - Enderal Apothecarii Monastery.esp"
	If !here
		Return False
	EndIf
	Return here == ChapelCell || here == (Game.GetFormFromFile(0x00220A, eam) as Cell) || here == (Game.GetFormFromFile(0x0022FD, eam) as Cell) || here == (Game.GetFormFromFile(0x0022B0, eam) as Cell) || here == (Game.GetFormFromFile(0x002122, eam) as Cell) || here == (Game.GetFormFromFile(0x002FD1, eam) as Cell) || here == (Game.GetFormFromFile(0x002F9F, eam) as Cell)
EndFunction

Event OnUpdate()
	Int stage = GetStage()
	If stage >= 10 && stage < 40
		Actor player = Game.GetPlayer()
		Bool nearGate = False
		If stage == 10
			nearGate = CheckGate(player)
		EndIf
		; Also re-applies the objectives, which covers a stage set from the console.
		Progress()
		stage = GetStage()
		If stage < 40
			; Every second in the chapel while the Abbot matters, so that his death shows at once.
			Cell here = player.GetParentCell()
			If stage >= 22 && stage < 26 && (here == ChapelCell || (stage == 23 && here == Game.GetFormFromFile(0x0022FD, "EAM SE - Enderal Apothecarii Monastery.esp") as Cell))
				RegisterForSingleUpdate(1.0)
			ElseIf stage == 28 && here == (Game.GetFormFromFile(0x00220A, "EAM SE - Enderal Apothecarii Monastery.esp") as Cell)
				; So that the objective changes as the cabinet opens.
				RegisterForSingleUpdate(1.0)
			ElseIf stage == 10 && nearGate
				; So that the objective changes as the gate opens.
				RegisterForSingleUpdate(1.0)
			ElseIf stage >= 22
				; In the monastery the markers follow the player from room to room.
				RegisterForSingleUpdate(2.0)
			Else
				RegisterForSingleUpdate(5.0)
			EndIf
		EndIf
	ElseIf stage == 42
		WaitForTranslation()
	ElseIf stage == 45 && !running
		RunExperiment()
	EndIf
EndEvent

; ---------------------------------------------------------------- stages 42 to 44: her day

Float Function TranslationDays()
	; A function, not a property: a save that already runs the quest would not have a new property.
	Return 1.0
EndFunction

Function WaitForTranslation()
	; Asked every 5 seconds (real time, not while a menu is open), so waiting, sleeping and
	; travelling all count, and it goes on after a load.
	Float now = Utility.GetCurrentGameTime()
	If translationStart <= 0.0 || translationStart > now
		translationStart = now
		Debug.Trace("[WritingOnTheWall] stage 42: Talia begins at game day " + now)
	EndIf
	If now - translationStart >= TranslationDays()
		Debug.Trace("[WritingOnTheWall] Talia has finished at game day " + now)
		SetStage(44)
	Else
		RegisterForSingleUpdate(5.0)
	EndIf
EndFunction

; ---------------------------------------------------------------- stages 45 to 48

Function Begin()
	; From the hand-in (stage 42) and from "Stand back from the table." (stage 45): OnUpdate looks
	; at the stage and does the rest.
	RegisterForSingleUpdate(0.5)
EndFunction

Function RunExperiment()
	running = True
	TaliaRef.BlockActivation(True)
	; At stage 45 her travel package is on, ahead of her daily packages.
	Debug.Trace("[WritingOnTheWall] stage 45: before EvaluatePackage she runs " + TaliaRef.GetCurrentPackage() + ", sit state " + TaliaRef.GetSitState())
	TaliaRef.EvaluatePackage()
	Utility.Wait(1.0)
	Debug.Trace("[WritingOnTheWall] one second after EvaluatePackage she runs " + TaliaRef.GetCurrentPackage() + ", sit state " + TaliaRef.GetSitState())
	Int ticks = 0
	Float lastDistance = TaliaRef.GetDistance(StandMarker)
	While ticks < 60 && TaliaRef.GetDistance(StandMarker) > 48.0
		; Every three seconds: if she is still at the bench, or has not come closer, pull her
		; out of whatever she is doing and have her packages looked at again.
		If ticks % 6 == 0
			Float nowDistance = TaliaRef.GetDistance(StandMarker)
			If TaliaRef.GetSitState() != 0 || (ticks > 0 && nowDistance > lastDistance - 10.0)
				Debug.Trace("[WritingOnTheWall] not on her way after " + (ticks * 0.5) + " s (sit state " + TaliaRef.GetSitState() + ", package " + TaliaRef.GetCurrentPackage() + ", distance " + nowDistance + "); resetting her")
				TaliaRef.MoveTo(TaliaRef)
				TaliaRef.EvaluatePackage()
			EndIf
			lastDistance = nowDistance
		EndIf
		Utility.Wait(0.5)
		ticks += 1
	EndWhile
	Debug.Trace("[WritingOnTheWall] Talia is " + TaliaRef.GetDistance(StandMarker) + " from the stand marker after " + (ticks * 0.5) + " s, running " + TaliaRef.GetCurrentPackage())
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
	Debug.Trace("[WritingOnTheWall] stage 46: she runs " + TaliaRef.GetCurrentPackage())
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
		Debug.Trace("[WritingOnTheWall] stage 48: opening her dialogue")
		TaliaRef.Activate(player)
	Else
		Debug.Trace("[WritingOnTheWall] stage 48: the player has left, so she waits to be spoken to")
	EndIf
EndFunction
