;BEGIN FRAGMENT CODE - Do not edit anything between this and the end comment
;NEXT FRAGMENT INDEX 7
Scriptname _TSC_QF_SilentCloister Extends Quest Hidden

;BEGIN FRAGMENT Fragment_0
Function Fragment_0()
;BEGIN AUTOCAST TYPE _TSC_CloisterQuest
Quest __temp = self as Quest
_TSC_CloisterQuest kmyQuest = __temp as _TSC_CloisterQuest
;END AUTOCAST
;BEGIN CODE
; stage 10
SetObjectiveDisplayed(10)
kmyQuest.Started()
;END CODE
EndFunction
;END FRAGMENT

;BEGIN FRAGMENT Fragment_1
Function Fragment_1()
;BEGIN CODE
; stage 20
SetObjectiveCompleted(10)
SetObjectiveDisplayed(20)
;END CODE
EndFunction
;END FRAGMENT

;BEGIN FRAGMENT Fragment_2
Function Fragment_2()
;BEGIN CODE
; stage 30. It can be reached straight from stage 10, so objective 20 may never have shown.
SetObjectiveCompleted(10)
If IsObjectiveDisplayed(20)
	SetObjectiveCompleted(20)
EndIf
SetObjectiveDisplayed(30)
SetObjectiveDisplayed(31)
;END CODE
EndFunction
;END FRAGMENT

;BEGIN FRAGMENT Fragment_3
Function Fragment_3()
;BEGIN CODE
; stage 40
SetObjectiveCompleted(30)
SetObjectiveCompleted(31)
SetObjectiveDisplayed(40)
;END CODE
EndFunction
;END FRAGMENT

;BEGIN FRAGMENT Fragment_4
Function Fragment_4()
;BEGIN CODE
; stage 45
SetObjectiveCompleted(40)
;END CODE
EndFunction
;END FRAGMENT

;BEGIN FRAGMENT Fragment_5
Function Fragment_5()
;BEGIN CODE
; stage 48
SetObjectiveDisplayed(48)
;END CODE
EndFunction
;END FRAGMENT

;BEGIN FRAGMENT Fragment_6
Function Fragment_6()
;BEGIN CODE
; stage 50
SetObjectiveCompleted(48)
_00E_EPHandler.GiveEP(300)
;END CODE
EndFunction
;END FRAGMENT

;END FRAGMENT CODE - Do not edit anything between this and the begin comment
