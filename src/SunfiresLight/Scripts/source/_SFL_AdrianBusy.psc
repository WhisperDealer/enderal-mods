Scriptname _SFL_AdrianBusy Extends Actor
{While his experiment runs, _SFL_SunfireExperiment blocks his activation, and this tells the player why nothing happens.}

Event OnActivate(ObjectReference akActionRef)
	If akActionRef == Game.GetPlayer() && IsActivationBlocked()
		Debug.Notification("This person is busy.")
	EndIf
EndEvent
