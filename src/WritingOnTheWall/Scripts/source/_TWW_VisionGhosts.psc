Scriptname _TWW_VisionGhosts Hidden
{The people of a vision, made new for each scene and deleted after it. Our placed ones stay switched off: loading a save in the middle of a scene left them standing in the room, without clothes (user, the dormitory's cellar, 2026-12-27). What a script makes, the game throws away when a save is loaded.}

; A new one, still switched off, on the spot. aiBase is his NPC in Master Tomes - The Writing on the Wall.esp.
Actor Function Make(Actor akPlaced, Int aiBase, ObjectReference akWhere) Global
	If !akPlaced.IsDisabled()
		Debug.Trace("[TwwGhosts] left over from before a load: " + akPlaced)
		akPlaced.Disable(False)
	EndIf
	Actor made = akWhere.PlaceAtMe(Game.GetFormFromFile(aiBase, "Master Tomes - The Writing on the Wall.esp"), 1, False, True) as Actor
	Debug.Trace("[TwwGhosts] made " + made + " for " + akPlaced)
	Return made
EndFunction

; Once he is shown: the kitchen's cook came up in another place altogether. A man in a chair sits some way from its origin.
Function Settle(Actor akGhost, ObjectReference akWhere) Global
	If Math.Abs(akGhost.X - akWhere.X) > 200.0 || Math.Abs(akGhost.Y - akWhere.Y) > 200.0
		Debug.Trace("[TwwGhosts] " + akGhost + " came up at " + akGhost.X + ", " + akGhost.Y + ": put in his place")
		akGhost.SetPosition(akWhere.X, akWhere.Y, akWhere.Z)
	EndIf
EndFunction

; What the vision effect does for those in its list. It is given no list, because it would switch our placed ones on.
Function Glow(Actor akGhost) Global
	akGhost.SetAlpha(0.5)
	VisualEffect memory = Game.GetFormFromFile(0x106ADC, "Skyrim.esm") as VisualEffect
	memory.Play(akGhost)
EndFunction

Function Remove(Actor akGhost) Global
	akGhost.Disable(False)
	akGhost.Delete()
EndFunction
