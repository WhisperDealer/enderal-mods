Scriptname _TSC_KitchenPot Extends ObjectReference
{On the cooking pot on the front of the hearth in the monastery's kitchen. The first time the player touches it, once the Mad Cook is dead, the vision plays instead of the cooking menu. Afterwards it is a cooking pot again.}

_TSC_KitchenVision Property Vision Auto

Event OnInit()
	Guard()
EndEvent

Event OnLoad()
	Guard()
EndEvent

Event OnCellAttach()
	Guard()
EndEvent

Function Guard()
	If Vision && !Vision.Played
		BlockActivation(True)
		Debug.Trace("[TscKitchen] pot guarded, blocked " + IsActivationBlocked())
	EndIf
EndFunction

Event OnActivate(ObjectReference akActionRef)
	Actor player = Game.GetPlayer()
	If akActionRef != player || !IsActivationBlocked()
		Return
	EndIf
	Debug.Trace("[TscKitchen] pot touched, played " + Vision.Played + ", cook dead " + Vision.CookIsDead() + ", in combat " + player.IsInCombat())
	If Vision.Played
		BlockActivation(False)
	ElseIf player.IsInCombat() || !Vision.CookIsDead()
		Debug.Notification("You can't do this with enemies nearby.")
	Else
		Vision.Begin(Self)
	EndIf
EndEvent
