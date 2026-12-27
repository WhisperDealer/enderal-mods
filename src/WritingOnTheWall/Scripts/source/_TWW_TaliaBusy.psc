Scriptname _TWW_TaliaBusy Extends Actor
{While she works through the inscription, _TWW_WallCopyQuest blocks her activation, and this tells the player why nothing happens.}

Event OnActivate(ObjectReference akActionRef)
	If akActionRef == Game.GetPlayer() && IsActivationBlocked()
		Debug.Notification("This person is busy.")
	EndIf
EndEvent
