Scriptname _TWW_MarenNote Extends ObjectReference
{On Maren's journal in the dormitory. Reading it where it lies, or taking it, tells the quest. The quest script decides what that means at the current stage. Reading it also wakes the vision of what happened next.}

Quest Property WallCopyQuest Auto

Event OnRead()
	; by FormID: a save that already holds the book would not have a new property
	_TWW_MarenVision vision = Game.GetFormFromFile(0xFE4, "Master Tomes - The Writing on the Wall.esp") as _TWW_MarenVision
	If vision
		vision.Begin()
	EndIf
	(WallCopyQuest as _TWW_WallCopyQuest).NoteFound()
EndEvent

Event OnContainerChanged(ObjectReference akNewContainer, ObjectReference akOldContainer)
	If akNewContainer == Game.GetPlayer()
		(WallCopyQuest as _TWW_WallCopyQuest).NoteFound()
	EndIf
EndEvent
