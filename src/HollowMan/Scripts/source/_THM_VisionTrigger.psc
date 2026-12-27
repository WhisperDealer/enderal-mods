Scriptname _THM_VisionTrigger Extends ObjectReference
{On our invisible activators over the cage, the bed and the throne in the Experimenter's room. They are off until he is dead, and again once their vision has been seen.}

_THM_Visions Property Visions Auto
Int Property Which Auto
{1 the cage, 2 the bed, 4 the throne}

Event OnActivate(ObjectReference akActionRef)
	If akActionRef == Game.GetPlayer()
		Visions.Begin(Which)
	EndIf
EndEvent
