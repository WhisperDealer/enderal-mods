Scriptname _TSC_Letter Extends ObjectReference
{On Maren's unsent letter. Reading it where it lies, or taking it, tells the quest she has been found. The quest script decides what that means at the current stage.}

Quest Property CloisterQuest Auto

Event OnRead()
	Debug.Trace("[SilentCloister] the letter was read")
	(CloisterQuest as _TSC_CloisterQuest).LetterFound()
EndEvent

Event OnContainerChanged(ObjectReference akNewContainer, ObjectReference akOldContainer)
	If akNewContainer == Game.GetPlayer()
		Debug.Trace("[SilentCloister] the letter was taken")
		(CloisterQuest as _TSC_CloisterQuest).LetterFound()
	EndIf
EndEvent
