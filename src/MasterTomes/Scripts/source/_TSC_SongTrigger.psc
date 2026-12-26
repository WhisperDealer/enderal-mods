Scriptname _TSC_SongTrigger Extends ObjectReference
{On an invisible box over the dormitory's fireside room. Walking in starts the last song once.}

_TSC_SongVision Property Vision Auto

Event OnTriggerEnter(ObjectReference akActionRef)
	If akActionRef == Game.GetPlayer() && !Vision.Played
		Vision.Begin()
	EndIf
EndEvent
