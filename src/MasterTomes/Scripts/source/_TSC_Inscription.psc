Scriptname _TSC_Inscription Extends ObjectReference
{The activator laid over the broken wall in the Ancient Chamber. Once Maren's letter is found (quest stage 30) it swaps her paper and charcoal for a rubbing.}

Quest Property CloisterQuest Auto
MiscObject Property Paper Auto
MiscObject Property Rubbing Auto

Event OnActivate(ObjectReference akActionRef)
	Actor player = Game.GetPlayer()
	If akActionRef != player
		Return
	EndIf
	Int stage = CloisterQuest.GetStage()
	Debug.Trace("[SilentCloister] inscription activated at stage " + stage + ", rubbings held " + player.GetItemCount(Rubbing))
	If stage < 30
		Debug.Notification("Rows of signs are cut deep into the stone. You have nothing to copy them with.")
	ElseIf stage >= 45 || player.GetItemCount(Rubbing) > 0
		Debug.Notification("You have already taken a rubbing of the inscription.")
	Else
		; The paper is not required: a player who lost it still gets the rubbing.
		player.RemoveItem(Paper, player.GetItemCount(Paper), True)
		player.AddItem(Rubbing, 1)
		(CloisterQuest as _TSC_CloisterQuest).PieceFound()
	EndIf
EndEvent
