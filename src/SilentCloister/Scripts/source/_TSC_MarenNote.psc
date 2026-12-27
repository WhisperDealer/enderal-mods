Scriptname _TSC_MarenNote Extends ObjectReference
{On Maren's journal in the dormitory. Reading it where it lies, or taking it, tells the quest. The quest script decides what that means at the current stage. Reading it also wakes the vision of what happened next.}

Quest Property CloisterQuest Auto

Event OnRead()
	; by FormID: a save that already holds the book would not have a new property
	_TSC_MarenVision vision = Game.GetFormFromFile(0xFE4, "Master Tomes - The Silent Cloister.esp") as _TSC_MarenVision
	If vision
		vision.Begin()
	EndIf
	(CloisterQuest as _TSC_CloisterQuest).NoteFound()
EndEvent

Event OnContainerChanged(ObjectReference akNewContainer, ObjectReference akOldContainer)
	If akNewContainer == Game.GetPlayer()
		(CloisterQuest as _TSC_CloisterQuest).NoteFound()
	EndIf
EndEvent
