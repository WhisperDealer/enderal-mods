Scriptname _TSC_KitchenPot Extends ObjectReference
{On an invisible activator over the cooking pot on the front of the hearth in the monastery's kitchen. Once the Mad Cook is dead, touching it plays the vision; the activator is then switched off, and the pot under it is an ordinary cooking pot. (Until 2026-12-26 this sat on the monastery mod's own pot, which then did not appear in a new game.)}

_TSC_KitchenVision Property Vision Auto

Event OnActivate(ObjectReference akActionRef)
	Actor player = Game.GetPlayer()
	If akActionRef != player || Vision.Played
		Return
	EndIf
	Debug.Trace("[TscKitchen] pot touched: " + Self + " in " + GetParentCell() + ", cook dead " + Vision.CookIsDead() + ", in combat " + player.IsInCombat() + "; trigger at " + X + ", " + Y + ", " + Z + ", scale " + GetScale())
	If player.IsInCombat() || !Vision.CookIsDead()
		Debug.Notification("You can't do this with enemies nearby.")
	Else
		Vision.Begin(Self)
	EndIf
EndEvent
