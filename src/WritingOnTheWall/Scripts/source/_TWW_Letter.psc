Scriptname _TWW_Letter Extends ObjectReference
{On Maren's unsent letter. Reading it where it lies, or taking it, tells the quest she has been found. The quest script decides what that means at the current stage.}

Quest Property WallCopyQuest Auto

Event OnRead()
	Debug.Trace("[WritingOnTheWall] the letter was read")
	(WallCopyQuest as _TWW_WallCopyQuest).LetterFound()
EndEvent

Event OnContainerChanged(ObjectReference akNewContainer, ObjectReference akOldContainer)
	If akNewContainer == Game.GetPlayer()
		Debug.Trace("[WritingOnTheWall] the letter was taken")
		(WallCopyQuest as _TWW_WallCopyQuest).LetterFound()
	EndIf
EndEvent
