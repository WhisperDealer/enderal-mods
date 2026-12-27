Scriptname _TSC_LettersTrigger Extends ObjectReference
{On an invisible box over the hearth upstairs in the Administration. Coming near wakes "Letters Home" once.}

_TSC_LettersVision Property Vision Auto

Event OnTriggerEnter(ObjectReference akActionRef)
	If akActionRef == Game.GetPlayer() && !Vision.Played
		Vision.Begin()
	EndIf
EndEvent
