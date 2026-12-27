Scriptname _TSC_ArcanistBody Extends ObjectReference
{On the dead Arcanist in the monastery's Warmth Room. The first time the player touches him, the vision of his death plays instead of the search menu.}

_TSC_ArcanistVision Property Vision Auto

Event OnInit()
	Guard()
EndEvent

Event OnLoad()
	Guard()
EndEvent

Function Guard()
	If Vision && !Vision.Played
		BlockActivation(True)
	EndIf
EndFunction

Event OnActivate(ObjectReference akActionRef)
	Actor player = Game.GetPlayer()
	If akActionRef != player || !IsActivationBlocked()
		Return
	EndIf
	If Vision.Played
		BlockActivation(False)
	ElseIf player.IsInCombat()
		Debug.Notification("You can't do this with enemies nearby.")
	Else
		Vision.Begin(Self)
	EndIf
EndEvent
