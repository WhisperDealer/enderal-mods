Scriptname _TWW_BathTrigger Extends ObjectReference
{On an invisible box over the locked steam bath in the bathhouse. Walking in starts "Ten Steps" once.}

_TWW_BathVision Property Vision Auto

Event OnTriggerEnter(ObjectReference akActionRef)
	If akActionRef == Game.GetPlayer() && !Vision.Played
		Vision.Begin()
	EndIf
EndEvent
