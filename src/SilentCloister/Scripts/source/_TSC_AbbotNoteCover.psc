Scriptname _TSC_AbbotNoteCover Extends ObjectReference
{On an invisible activator over the Abbot's Notes about Adila, in the loft of his room. The first touch plays the vision; the activator is then switched off, and the note under it can be read and taken as before.}

_TSC_AbbotVision Property Vision Auto

Event OnActivate(ObjectReference akActionRef)
	Actor player = Game.GetPlayer()
	If akActionRef != player || Vision.Played
		Return
	EndIf
	Debug.Trace("[TscAbbot] note touched, magister dead " + Vision.MagisterIsDead() + ", in combat " + player.IsInCombat())
	If player.IsInCombat() || !Vision.MagisterIsDead()
		Debug.Notification("You can't do this with enemies nearby.")
	Else
		Vision.Begin()
	EndIf
EndEvent
