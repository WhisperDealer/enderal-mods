Scriptname _TSC_Tablet Extends ObjectReference
{On the tablet that completes the inscription. Tells the quest when the player picks it up.}

Quest Property CloisterQuest Auto

Event OnContainerChanged(ObjectReference akNewContainer, ObjectReference akOldContainer)
	If akNewContainer == Game.GetPlayer()
		Debug.Trace("[SilentCloister] the tablet is in the player's hands")
		(CloisterQuest as _TSC_CloisterQuest).PieceFound()
	EndIf
EndEvent
