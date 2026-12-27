Scriptname _TWW_MarenVision Extends Quest
{Maren's room in the dormitory, the night the sick broke loose: Magister Dal'Ran comes for her, and she leaves her journal behind. Nobody is seen; it is all only heard. Starts when the player closes her journal in the dormitory (_TWW_MarenNote). The effect is SureAI's own.}

Actor Property DalRan Auto
{Both are unseen: they are there to have a voice and a subtitle.}
Actor Property Maren Auto

Topic Property Line1 Auto
Topic Property Line2 Auto
Topic Property Line3 Auto
Topic Property Line4 Auto
Topic Property Line5 Auto
Topic Property Line6 Auto
Topic Property Line7 Auto
Topic Property Line8 Auto
Topic Property Line9 Auto
Topic Property Line10 Auto

Sound Property Fists Auto
Sound Property Screams Auto
Sound Property DoorOpen Auto

Bool Property Played = False Auto Hidden

Bool running = False
Int tries = 0
; Add no property here once this has shipped to a save: look new things up with GetFormFromFile.

; From the journal as it is opened. Read anywhere else, it does nothing, and can be read again here.
Function Begin()
	If running || Played || Game.GetPlayer().GetParentCell() != Maren.GetParentCell()
		Return
	EndIf
	running = True
	tries = 0
	Debug.Trace("[TwwMaren] the journal is open")
	RegisterForSingleUpdate(0.8)
EndFunction

; Updates wait while a menu is open, so this comes once the journal is closed.
Event OnUpdate()
	If !running || Played
		Return
	EndIf
	Actor player = Game.GetPlayer()
	If player.GetParentCell() != Maren.GetParentCell() || tries > 60
		running = False
		Debug.Trace("[TwwMaren] given up")
	ElseIf player.IsInCombat() || Utility.IsInMenuMode()
		tries += 1
		RegisterForSingleUpdate(0.8)
	Else
		Play()
	EndIf
EndEvent

Function Mark(String asWhat)
	Debug.Trace("[TwwMaren] " + asWhat + " at " + Utility.GetCurrentRealTime() + " s")
EndFunction

; afSeconds is the recording's length and a little more: one still speaking drops the next line.
Function Speak(Actor akWho, Topic akLine, Float afSeconds, Int aiNumber)
	Mark("line " + aiNumber + ", loaded " + akWho.Is3DLoaded() + ", at " + akWho.X + ", " + akWho.Y + ", " + akWho.Z)
	akWho.Say(akLine)
	Utility.Wait(afSeconds)
EndFunction

Function Ready(Actor akGhost, Float afX, Float afY, Float afZ)
	akGhost.Enable(False)
	akGhost.SetAlpha(0.0)
	_00E_Func_WaitForRef.WaitForReferenceToLoad(akGhost)
	akGhost.SetAlpha(0.0)
	akGhost.SetGhost(True)
	akGhost.SetRestrained(True)
	akGhost.SetPosition(afX, afY, afZ)
EndFunction

Int Function Heard(Sound akSound, ObjectReference akWhere, Float afVolume)
	Int instance = akSound.Play(akWhere)
	Sound.SetInstanceVolume(instance, afVolume)
	Return instance
EndFunction

Function Play()
	Mark("start, quest running " + IsRunning())
	Played = True
	Actor player = Game.GetPlayer()
	_00E_PlayerFunctions playerScript = player as _00E_PlayerFunctions
	_FS_TheriantrophistControlQuest.TransformBackIfTransformed()
	; as in SureAI's visions, the player may walk about and look, and nothing else
	Game.DisablePlayerControls(False, True, True, False, True, True, True, False)
	Game.ForceFirstPerson()
	playerScript.StopRandomHeadTracking()

	; in her room he is behind the door and she beside the bed; read elsewhere in the dormitory, they are heard near the player
	Bool inRoom = Math.Abs(player.X - 2735.0) < 130.0 && player.Y < 790.0 && player.Y > 560.0 && Math.Abs(player.Z) < 100.0
	Mark("player at " + player.X + ", " + player.Y + ", " + player.Z + ", in her room " + inRoom)
	; made new for the scene (_TWW_VisionGhosts); the placed ones come back at its end
	Actor placedDalRan = DalRan
	DalRan = _TWW_VisionGhosts.Make(DalRan, 0xFE5, player)
	Actor placedMaren = Maren
	Maren = _TWW_VisionGhosts.Make(Maren, 0xFE7, player)
	If inRoom
		Ready(DalRan, 2690.0, 860.0, 1.0)
		Ready(Maren, 2690.0, 620.0, 2.0)
	Else
		Ready(DalRan, player.X + 140.0, player.Y, player.Z)
		Ready(Maren, player.X, player.Y + 140.0, player.Z)
	EndIf
	; no list of ghosts: the effect would make them visible
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestop(None)
	DalRan.SetAlpha(0.0)
	Maren.SetAlpha(0.0)
	Mark("effect on")
	Utility.Wait(1.5)

	Int cry = Heard(Screams, DalRan, 0.4)
	Utility.Wait(2.0)
	Int pounding = Heard(Fists, DalRan, 0.9)
	Utility.Wait(1.4)
	Sound.StopInstance(pounding)
	Speak(DalRan, Line1, 3.6, 1)
	Speak(Maren, Line2, 2.8, 2)
	Heard(DoorOpen, DalRan, 1.0)
	Utility.Wait(0.5)
	If inRoom
		DalRan.SetPosition(2690.0, 720.0, 2.0)
	EndIf
	Speak(DalRan, Line3, 4.2, 3)
	Speak(Maren, Line4, 3.0, 4)
	Speak(DalRan, Line5, 3.3, 5)
	Int cry2 = Heard(Screams, DalRan, 0.5)
	Speak(Maren, Line6, 2.8, 6)
	Speak(DalRan, Line7, 1.6, 7)
	Utility.Wait(0.4)
	Speak(Maren, Line8, 2.8, 8)
	Speak(DalRan, Line9, 3.4, 9)
	Utility.Wait(0.5)
	Speak(Maren, Line10, 2.2, 10)
	Utility.Wait(1.2)

	Sound.StopInstance(cry)
	Sound.StopInstance(cry2)
	DalRan.Disable(False)
	Maren.Disable(False)
	; the player ends where the vision began, as in SureAI's
	_00E_PlayerFunctions.GetVisionControl().VisionEffectNoTimestopStop(None, None, False)
	Game.EnablePlayerControls()
	playerScript.ResumeRandomHeadTracking()
	_TWW_VisionGhosts.Remove(DalRan)
	DalRan = placedDalRan
	_TWW_VisionGhosts.Remove(Maren)
	Maren = placedMaren
	running = False
	Mark("end, player at " + player.X + ", " + player.Y + ", " + player.Z)
EndFunction
