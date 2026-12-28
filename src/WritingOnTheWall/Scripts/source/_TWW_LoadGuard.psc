Scriptname _TWW_LoadGuard Extends ReferenceAlias
{On the player. Three visions switch off the invisible activator that starts them. Loading an earlier save in the same session did not switch it on again, and the player used the kitchen's real cooking pot instead (user, 2026-12-28). So each is looked at after every load.}

_TWW_KitchenVision Property Kitchen Auto
_TWW_AbbotVision Property AbbotRoom Auto
_TWW_PyreanVision Property Curarium Auto
ObjectReference Property PotCover Auto

Event OnInit()
	Check()
EndEvent

Event OnPlayerLoadGame()
	Check()
EndEvent

Function Check()
	Debug.Trace("[TwwLoad] played: kitchen " + Kitchen.Played + ", Abbot's room " + AbbotRoom.Played + ", Curarium " + Curarium.Played)
	CheckAll(False)
	; what the room shows is only there a moment after the load
	Utility.Wait(1.0)
	CheckAll(True)
EndFunction

Function CheckAll(Bool abLook)
	If !Kitchen.Played
		Restore(PotCover, abLook)
	EndIf
	If !AbbotRoom.Played
		Restore(AbbotRoom.NoteCover, abLook)
	EndIf
	If !Curarium.Played
		Restore(Curarium.IceCover, abLook)
		Restore(Curarium.EdgeCover, abLook)
	EndIf
EndFunction

; Switched off, or on but without its mesh although the player is in the room.
Function Restore(ObjectReference akCover, Bool abLook)
	If !akCover
		Return
	EndIf
	Bool off = akCover.IsDisabled()
	Bool missing = abLook && !off && akCover.GetParentCell() == Game.GetPlayer().GetParentCell() && !akCover.Is3DLoaded()
	If missing
		akCover.Disable(False)
	EndIf
	If off || missing
		akCover.Enable(False)
		Debug.Trace("[TwwLoad] " + akCover + " was off " + off + ", without its mesh " + missing + ": switched on, now off " + akCover.IsDisabled())
	EndIf
EndFunction
