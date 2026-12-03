Scriptname _SFL_SunfireExperiment Extends Quest
{Adrian's experiment with the Sunfire's light (quest stages 25 to 28): he leaves his enchanter, walks to the miniature, casts a ritual spell at it, the model lights up, and he speaks to the player.}

Actor Property AdrianRef Auto
ObjectReference Property StandMarker Auto
{Where he stands to cast, by the reading table. His travel package (stage 25) goes here.}
ObjectReference Property MiniLight Auto
{The light over the miniature. The beam is enabled with it, through its enable parent.}


Bool running = False

Function Begin()
	RegisterForSingleUpdate(0.5)
EndFunction

Event OnUpdate()
	If GetStage() != 25 || running
		Return
	EndIf
	running = True
	AdrianRef.BlockActivation(True)
	; At stage 25 his enchanter package is off and his travel package is on.
	Debug.Trace("[SunfiresLight] stage 25: before EvaluatePackage he runs " + AdrianRef.GetCurrentPackage() + ", sit state " + AdrianRef.GetSitState())
	AdrianRef.EvaluatePackage()
	Utility.Wait(1.0)
	Debug.Trace("[SunfiresLight] one second after EvaluatePackage he runs " + AdrianRef.GetCurrentPackage() + ", sit state " + AdrianRef.GetSitState())
	Int ticks = 0
	Float lastDistance = AdrianRef.GetDistance(StandMarker)
	While ticks < 60 && AdrianRef.GetDistance(StandMarker) > 48.0
		; Every three seconds: if he is still seated at the bench, or has not come closer,
		; pull him out of whatever he is doing and have his packages looked at again.
		If ticks % 6 == 0
			Float nowDistance = AdrianRef.GetDistance(StandMarker)
			If AdrianRef.GetSitState() != 0 || (ticks > 0 && nowDistance > lastDistance - 10.0)
				Debug.Trace("[SunfiresLight] not on his way after " + (ticks * 0.5) + " s (sit state " + AdrianRef.GetSitState() + ", package " + AdrianRef.GetCurrentPackage() + ", distance " + nowDistance + "); resetting him")
				AdrianRef.MoveTo(AdrianRef)
				AdrianRef.EvaluatePackage()
			EndIf
			lastDistance = nowDistance
		EndIf
		Utility.Wait(0.5)
		ticks += 1
	EndWhile
	Debug.Trace("[SunfiresLight] Adrian is " + AdrianRef.GetDistance(StandMarker) + " from the stand marker after " + (ticks * 0.5) + " s, running " + AdrianRef.GetCurrentPackage())
	If AdrianRef.GetDistance(StandMarker) > 80.0
		AdrianRef.MoveTo(StandMarker)
	EndIf
	Utility.Wait(0.5)
	Float turnTo = AdrianRef.GetAngleZ() + AdrianRef.GetHeadingAngle(MiniLight)
	AdrianRef.TranslateTo(AdrianRef.GetPositionX(), AdrianRef.GetPositionY(), AdrianRef.GetPositionZ(), 0.0, 0.0, turnTo, 10.0, 120.0)
	Utility.Wait(1.5)
	AdrianRef.StopTranslation()
	; Stage 26 switches on his UseMagic package: a real cast of the ritual spell at the model,
	; with the engine's own two-handed ritual animation (three seconds of charge, then release).
	SetStage(26)
	AdrianRef.EvaluatePackage()
	Utility.Wait(5.0)
	MiniLight.Enable(True)
	Utility.Wait(3.0)
	SetStage(28)
	AdrianRef.EvaluatePackage()
	Utility.Wait(1.5)
	AdrianRef.BlockActivation(False)
	running = False
	Utility.Wait(0.3)
	; He speaks first: this is the player activating him, which opens his dialogue.
	AdrianRef.Activate(Game.GetPlayer())
EndEvent
