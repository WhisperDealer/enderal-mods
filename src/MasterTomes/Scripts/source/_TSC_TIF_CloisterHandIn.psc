;BEGIN FRAGMENT CODE - Do not edit anything between this and the end comment
;NEXT FRAGMENT INDEX 1
Scriptname _TSC_TIF_CloisterHandIn Extends TopicInfo Hidden

;BEGIN FRAGMENT Fragment_0
Function Fragment_0(ObjectReference akSpeakerRef)
Actor akSpeaker = akSpeakerRef as Actor
;BEGIN CODE
Game.GetPlayer().RemoveItem(Rubbing, 1)
Game.GetPlayer().RemoveItem(AncientNote, 1)
GetOwningQuest().SetStage(45)
(GetOwningQuest() as _TSC_CloisterQuest).Begin()
;END CODE
EndFunction
;END FRAGMENT

;END FRAGMENT CODE - Do not edit anything between this and the begin comment

MiscObject Property Rubbing Auto
Book Property AncientNote Auto
