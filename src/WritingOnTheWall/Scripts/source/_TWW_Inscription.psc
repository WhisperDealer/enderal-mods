Scriptname _TWW_Inscription Extends ObjectReference
{The activator laid over the broken wall in the Ancient Chamber. Once Maren's journal or her letter is found it swaps her paper and charcoal for a rubbing.}

Quest Property WallCopyQuest Auto
MiscObject Property Paper Auto
MiscObject Property Rubbing Auto

Event OnActivate(ObjectReference akActionRef)
	Actor player = Game.GetPlayer()
	If akActionRef != player
		Return
	EndIf
	Int stage = WallCopyQuest.GetStage()
	Debug.Trace("[WritingOnTheWall] inscription activated at stage " + stage + ", rubbings held " + player.GetItemCount(Rubbing))
	If stage >= 42 || player.GetItemCount(Rubbing) > 0
		Debug.Notification("You have already taken a rubbing of the inscription.")
	ElseIf !(WallCopyQuest as _TWW_WallCopyQuest).CanCopyWall()
		; Before the quest, and until Maren's journal or her letter has been found.
		Debug.Notification("Rows of signs are cut deep into the stone. You have nothing to copy them with.")
	Else
		; The paper is not required: a player who lost it still gets the rubbing.
		player.RemoveItem(Paper, player.GetItemCount(Paper), True)
		player.AddItem(Rubbing, 1)
		(WallCopyQuest as _TWW_WallCopyQuest).PieceFound()
	EndIf
EndEvent
