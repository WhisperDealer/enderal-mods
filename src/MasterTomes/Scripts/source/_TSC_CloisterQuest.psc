Scriptname _TSC_CloisterQuest Extends Quest
{The Silent Cloister: what the quest does outside its dialogue. Arrival at the monastery, Dal'Ran's note, the two pieces of the inscription, and Talia's work at her table (stages 45 to 48).}

Actor Property TaliaRef Auto
ObjectReference Property MonasteryMarker Auto
{The monastery mod's own map marker. Being near it is "arriving".}
WorldSpace Property Vyn Auto
ObjectReference Property TabletRef Auto
{The tablet on the altar in the Dock Tower. Disabled until the quest starts.}
MiscObject Property Rubbing Auto
MiscObject Property Tablet Auto
ObjectReference Property StandMarker Auto
{Where she stands to cast, behind her alchemy table. Her travel package (stages 45 to 49) goes here.}
ObjectReference Property CastTarget Auto
{What she casts at, on the table.}

Float Property ArrivalDistance = 6000.0 Auto

Bool noteRead = False
Bool running = False

; ---------------------------------------------------------------- stages 10 to 39

Function Started()
	; Stage 10. The tablet appears only now, so that nobody carries it off before the quest.
	TabletRef.Enable()
	Debug.Trace("[SilentCloister] started; tablet enabled, watching for arrival and for the two pieces")
	RegisterForSingleUpdate(5.0)
EndFunction

Function NoteRead()
	; Called by Dal'Ran's Note whenever it is read. Before the quest it is only remembered.
	noteRead = True
	Int stage = GetStage()
	Debug.Trace("[SilentCloister] Dal'Ran's Note read at stage " + stage)
	If stage >= 10 && stage < 30
		SetStage(30)
	EndIf
EndFunction

Function PieceFound()
	; Called by the inscription and by the tablet, and from the update below. Never moves the
	; quest backwards: it acts only between stages 10 and 39.
	Int stage = GetStage()
	If stage < 10 || stage >= 40
		Return
	EndIf
	Actor player = Game.GetPlayer()
	Bool hasRubbing = player.GetItemCount(Rubbing) > 0
	Bool hasTablet = player.GetItemCount(Tablet) > 0
	If !hasRubbing && !hasTablet
		Return
	EndIf
	If stage < 30
		Debug.Trace("[SilentCloister] first piece at stage " + stage + ": rubbing " + hasRubbing + ", tablet " + hasTablet)
		SetStage(30)
	EndIf
	; Guarded, because the update below calls this every few seconds.
	If hasRubbing && !IsObjectiveCompleted(30)
		SetObjectiveCompleted(30)
	EndIf
	If hasTablet && !IsObjectiveCompleted(31)
		SetObjectiveCompleted(31)
	EndIf
	If hasRubbing && hasTablet
		Debug.Trace("[SilentCloister] both pieces held: stage 40")
		SetStage(40)
	EndIf
EndFunction

Function Arrived()
	If GetStage() != 10
		Return
	EndIf
	Debug.Trace("[SilentCloister] the player has reached the monastery; note already read: " + noteRead)
	If noteRead
		SetStage(30)
	Else
		SetStage(20)
	EndIf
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
		; The events on the wall and the tablet call PieceFound themselves. This is the net under
		; them: whatever happens to those events, holding the pieces moves the quest on.
		PieceFound()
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
