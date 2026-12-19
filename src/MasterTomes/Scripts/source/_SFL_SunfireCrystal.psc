Scriptname _SFL_SunfireCrystal Extends ObjectReference
{The crystal at the Sunfire that fills Adrian Sunwright's lantern (quest stage 10 -> 20).}

Quest Property SunfireQuest Auto
MiscObject Property EmptyLantern Auto
MiscObject Property FilledLantern Auto

Event OnActivate(ObjectReference akActionRef)
	Actor player = Game.GetPlayer()
	If akActionRef != player
		Return
	EndIf
	Int stage = SunfireQuest.GetStage()
	If stage == 10
		; The lantern is not required: a player who lost it still gets the sample.
		player.RemoveItem(EmptyLantern, player.GetItemCount(EmptyLantern), True)
		player.AddItem(FilledLantern, 1)
		SunfireQuest.SetStage(20)
	ElseIf stage < 10
		Debug.Notification("The crystal hums with light. You have nothing to carry it in.")
	Else
		Debug.Notification("The lantern already holds the Sunfire's light.")
	EndIf
EndEvent
