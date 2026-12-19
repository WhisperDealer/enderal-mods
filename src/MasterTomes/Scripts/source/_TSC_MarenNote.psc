Scriptname _TSC_MarenNote Extends ObjectReference
{On Maren's note in the dormitory. Reading it where it lies, or taking it, tells the quest. The quest script decides what that means at the current stage.}

Quest Property CloisterQuest Auto

Event OnRead()
	(CloisterQuest as _TSC_CloisterQuest).NoteFound()
EndEvent

Event OnContainerChanged(ObjectReference akNewContainer, ObjectReference akOldContainer)
	If akNewContainer == Game.GetPlayer()
		(CloisterQuest as _TSC_CloisterQuest).NoteFound()
	EndIf
EndEvent
