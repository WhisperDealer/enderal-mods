Scriptname _TWW_PyreanTrigger Extends ObjectReference
{On the two invisible activators over the frozen Pyrean in the Curarium. Touching the ice plays "Beneath Us" once; the script then switches both off.}

_TWW_PyreanVision Property Vision Auto

Event OnActivate(ObjectReference akActionRef)
	Actor player = Game.GetPlayer()
	If akActionRef != player || Vision.Played
		Return
	EndIf
	Debug.Trace("[TwwPyrean] ice touched, room cleared " + Vision.RoomIsCleared() + ", in combat " + player.IsInCombat())
	If player.IsInCombat() || !Vision.RoomIsCleared()
		Debug.Notification("You can't do this with enemies nearby.")
	Else
		Vision.Begin()
	EndIf
EndEvent
