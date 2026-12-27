Scriptname _TSC_TaliaBusy Extends Actor
{While she works through the inscription, _TSC_CloisterQuest blocks her activation, and this tells the player why nothing happens.}

Event OnActivate(ObjectReference akActionRef)
	If akActionRef == Game.GetPlayer() && IsActivationBlocked()
		Debug.Notification("This person is busy.")
	EndIf
EndEvent
