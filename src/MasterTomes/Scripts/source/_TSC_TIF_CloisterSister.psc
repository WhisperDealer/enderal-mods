;BEGIN FRAGMENT CODE - Do not edit anything between this and the end comment
;NEXT FRAGMENT INDEX 1
Scriptname _TSC_TIF_CloisterSister Extends TopicInfo Hidden

;BEGIN FRAGMENT Fragment_0
Function Fragment_0(ObjectReference akSpeakerRef)
Actor akSpeaker = akSpeakerRef as Actor
;BEGIN CODE
; Runs as the line BEGINS, so that the choices after it already see the Global.
SisterBeatDone.SetValue(1)
If Letter
	Game.GetPlayer().RemoveItem(Letter, 1, False, akSpeaker)
EndIf
;END CODE
EndFunction
;END FRAGMENT

;END FRAGMENT CODE - Do not edit anything between this and the begin comment

GlobalVariable Property SisterBeatDone Auto
Book Property Letter Auto
{Left empty on the line for a player who did not find her.}
