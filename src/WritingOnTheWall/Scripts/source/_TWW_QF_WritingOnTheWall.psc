;BEGIN FRAGMENT CODE - Do not edit anything between this and the end comment
;NEXT FRAGMENT INDEX 9
Scriptname _TWW_QF_WritingOnTheWall Extends Quest Hidden

;BEGIN FRAGMENT Fragment_0
Function Fragment_0()
;BEGIN AUTOCAST TYPE _TWW_WallCopyQuest
Quest __temp = self as Quest
_TWW_WallCopyQuest kmyQuest = __temp as _TWW_WallCopyQuest
;END AUTOCAST
;BEGIN CODE
; stage 10
SetObjectiveDisplayed(10)
kmyQuest.Started()
;END CODE
EndFunction
;END FRAGMENT

;BEGIN FRAGMENT Fragment_4
Function Fragment_4()
;BEGIN CODE
; stage 45
SetObjectiveCompleted(44)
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

;BEGIN FRAGMENT Fragment_7
Function Fragment_7()
;BEGIN CODE
; stage 42
SetObjectiveCompleted(40)
SetObjectiveDisplayed(42)
;END CODE
EndFunction
;END FRAGMENT

;BEGIN FRAGMENT Fragment_8
Function Fragment_8()
;BEGIN CODE
; stage 44
SetObjectiveCompleted(42)
SetObjectiveDisplayed(44)
;END CODE
EndFunction
;END FRAGMENT

;END FRAGMENT CODE - Do not edit anything between this and the begin comment
