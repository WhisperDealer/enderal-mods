Scriptname _TSC_DalRanNote Extends ObjectReference
{On the monastery mod's book "Dal'Ran's Note". Reading it answers "what happened here" (quest stage 10 or 20 -> 30). The quest script decides; this only reports.}

Quest Property CloisterQuest Auto

Event OnRead()
	(CloisterQuest as _TSC_CloisterQuest).NoteRead()
EndEvent
