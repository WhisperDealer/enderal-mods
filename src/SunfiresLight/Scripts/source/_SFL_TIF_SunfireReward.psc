;BEGIN FRAGMENT CODE - Do not edit anything between this and the end comment
;NEXT FRAGMENT INDEX 1
Scriptname _SFL_TIF_SunfireReward Extends TopicInfo Hidden

;BEGIN FRAGMENT Fragment_0
Function Fragment_0(ObjectReference akSpeakerRef)
Actor akSpeaker = akSpeakerRef as Actor
;BEGIN CODE
Game.GetPlayer().AddItem(Tome, 1)
MasterStockChanceNone.SetValue(0)
; His chest only rolls its lists when it restocks, so put the Master tomes on the shelf now.
; The list is UseAll and its Global is 0 by this point, so this adds all five.
MerchantChest.AddItem(MasterTomes, 1)
GetOwningQuest().SetStage(30)
;END CODE
EndFunction
;END FRAGMENT

;END FRAGMENT CODE - Do not edit anything between this and the begin comment

Book Property Tome Auto
GlobalVariable Property MasterStockChanceNone Auto
ObjectReference Property MerchantChest Auto
LeveledItem Property MasterTomes Auto
