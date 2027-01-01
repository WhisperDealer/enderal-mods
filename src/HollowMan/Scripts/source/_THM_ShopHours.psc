Scriptname _THM_ShopHours Extends ObjectReference
{On a marker in Isra's shop: from 8 pm to 8 am the shop is not public, and the player in it is trespassing. The cell belongs to her faction.}

Cell Property Shop Auto
GlobalVariable Property GameHour Auto
_THM_HollowQuest Property HollowQuest Auto

Float Property Opens = 8.0 AutoReadOnly
Float Property Closes = 20.0 AutoReadOnly

Event OnInit()
	Refresh()
EndEvent

Event OnCellAttach()
	Refresh()
EndEvent

Event OnUpdateGameTime()
	Refresh()
EndEvent

; Sets the shop for this hour, and comes back at the next opening or closing, wherever the player is then.
Function Refresh()
	Float hour = GameHour.GetValue()
	Bool isOpen = hour >= Opens && hour < Closes
	; While she is at it with Corvan, and until his fate is settled, the player is her guest: the scene itself takes four hours.
	Int stage = HollowQuest.GetStage()
	Bool guest = stage >= 50 && stage < 100
	Shop.SetPublic(isOpen || guest)
	Float ahead = Opens - hour
	If isOpen
		ahead = Closes - hour
	ElseIf hour >= Closes
		ahead += 24.0
	EndIf
	RegisterForSingleUpdateGameTime(ahead + 0.02)
	Debug.Trace("[HollowMan] shop hours: " + hour + ", open " + isOpen + ", guest " + guest)
EndFunction
