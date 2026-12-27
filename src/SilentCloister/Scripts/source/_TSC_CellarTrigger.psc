Scriptname _TSC_CellarTrigger Extends ObjectReference
{On an invisible box around the three bodies in the dormitory's cellar. Walking in starts the vision once.}

_TSC_CellarVision Property Vision Auto

Event OnTriggerEnter(ObjectReference akActionRef)
	If akActionRef == Game.GetPlayer() && !Vision.Played
		Vision.Begin()
	EndIf
EndEvent
