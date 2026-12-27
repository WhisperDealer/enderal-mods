Scriptname _THM_ToyShip Extends ObjectReference
{The toy ship by the Experimenter's bed, where what is left of him has gone.}

_THM_HollowQuest Property HollowQuest Auto

Event OnActivate(ObjectReference akActionRef)
	If akActionRef == Game.GetPlayer()
		HollowQuest.Catch()
	EndIf
EndEvent
