Scriptname _THM_ToyShip Extends ObjectReference
{The toy ship by the Experimenter's bed, where what is left of him has gone.}

_THM_HollowQuest Property HollowQuest Auto

Event OnActivate(ObjectReference akActionRef)
	If akActionRef == Game.GetPlayer()
		; the first time it is touched the vision plays, and catches him at its end. A look-up: a save may hold this ref without the property.
		_THM_Visions visions = Game.GetFormFromFile(0xC00, "Master Tomes - The Hollow Man.esp") as _THM_Visions
		If !visions || !visions.IsRunning() || visions.Seen(3)
			HollowQuest.Catch()
		ElseIf HollowQuest.GetStage() == 30
			visions.Begin(3)
		EndIf
	EndIf
EndEvent
