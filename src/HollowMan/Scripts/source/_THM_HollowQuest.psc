Scriptname _THM_HollowQuest Extends Quest
{The Hollow Man: everything the quest does outside its lines. Stages: 10 on the way, 20 in Fortress Rockwatch, 30 the Experimenter is dead, 40 the stone is filled, 50 she and Corvan are at it, 60 what to do with him, 70 decided, 100 done.}

Actor Property IsraRef Auto
ActorBase Property CorvanBase Auto
Cell Property Fortress Auto
ObjectReference Property BossMarker Auto
ObjectReference Property ShipRef Auto
{Our activator over the toy ship by his bed. Its light and mist follow it.}
MiscObject Property StoneEmpty Auto
MiscObject Property StoneFilled Auto
ObjectReference Property StoneOnDesk Auto
{Not read: a save keeps what a property held when it was made. See Stone().}
ObjectReference Property StandMarker Auto
{Not read. See Stand().}
ObjectReference Property SignParent Auto
GlobalVariable Property MasterChanceNone Auto
GlobalVariable Property Fate Auto
ObjectReference Property MerchantChest Auto
LeveledItem Property MasterTomes Auto
ReferenceAlias Property Target Auto
Sound Property Capture Auto
Sound Property Scream Auto
Topic Property Line1 Auto
Topic Property Line2 Auto
Topic Property Line3 Auto
Topic Property Line4 Auto
Topic Property Line5 Auto
Topic Property Line6 Auto

Bool running = False
Int bossMissing = 0

Function Log(String asWhat)
	Debug.Trace("[HollowMan] stage " + GetStage() + ": " + asWhat)
EndFunction

; Looked up by ID, so that a save from an earlier build gets today's refs. Where they stand is the plugin's business.
ObjectReference Function Stone()
	Return Game.GetFormFromFile(0xA14, "Master Tomes - The Hollow Man.esp") as ObjectReference
EndFunction

ObjectReference Function Stand()
	Return Game.GetFormFromFile(0xA16, "Master Tomes - The Hollow Man.esp") as ObjectReference
EndFunction

_THM_ShopHours Function ShopHours()
	Return Game.GetFormFromFile(0xA18, "Master Tomes - The Hollow Man.esp") as _THM_ShopHours
EndFunction

_THM_Visions Function Visions()
	Return Game.GetFormFromFile(0xC00, "Master Tomes - The Hollow Man.esp") as _THM_Visions
EndFunction

; Only ever forward. The objective before is ticked, the new one shown.
Function Go(Int aiStage, Int aiDone)
	If GetStage() >= aiStage
		Return
	EndIf
	SetStage(aiStage)
	If aiDone > 0 && IsObjectiveDisplayed(aiDone)
		SetObjectiveCompleted(aiDone)
	EndIf
	If aiStage < 70
		SetObjectiveDisplayed(aiStage)
	EndIf
	Log("reached")
EndFunction

Function Accept()
	Game.GetPlayer().AddItem(StoneEmpty, 1)
	Go(10, 0)
	RegisterForSingleUpdate(2.0)
EndFunction

Event OnUpdate()
	Int stage = GetStage()
	If stage == 50
		Dictation()
	ElseIf stage >= 10 && stage < 40
		Watch(stage)
		RegisterForSingleUpdate(2.0)
	EndIf
EndEvent

; Rockwatch. The Experimenter is SureAI's own temporary ref, so he is looked up and never held as a property.
Function Watch(Int aiStage)
	If Game.GetPlayer().GetParentCell() != Fortress
		bossMissing = 0
		Return
	EndIf
	If aiStage == 10
		Target.ForceRefTo(BossMarker)
		Go(20, 10)
	EndIf
	If GetStage() == 30
		; also for a save in which he died before there were visions
		Visions().Open()
	EndIf
	If GetStage() != 20
		Return
	EndIf
	Actor boss = Game.GetFormFromFile(0x03D7CE, "Skyrim.esm") as Actor
	Bool dead = False
	If boss
		bossMissing = 0
		dead = boss.IsDead() || boss.IsDisabled()
		If !dead && boss.Is3DLoaded() && Target.GetReference() != boss
			Target.ForceRefTo(boss)
		EndIf
	Else
		; he turns to ash; gone on two looks running counts as dead
		bossMissing += 1
		dead = bossMissing >= 2
	EndIf
	If dead
		ShipRef.Enable(False)
		Target.ForceRefTo(ShipRef)
		Go(30, 20)
	EndIf
EndFunction

; From the ship (_THM_ToyShip), or at the end of its vision (_THM_Visions).
Function Catch()
	If GetStage() != 30
		Return
	EndIf
	Actor player = Game.GetPlayer()
	Capture.Play(player)
	If player.GetItemCount(StoneEmpty) > 0
		player.RemoveItem(StoneEmpty, player.GetItemCount(StoneEmpty), True)
	EndIf
	player.AddItem(StoneFilled, 1)
	ShipRef.Disable(True)
	Target.ForceRefTo(IsraRef)
	Go(40, 30)
EndFunction

; The hand-in's last line.
Function HandIn()
	Actor player = Game.GetPlayer()
	Int held = player.GetItemCount(StoneFilled)
	If held > 0
		player.RemoveItem(StoneFilled, held, False, IsraRef)
		IsraRef.RemoveItem(StoneFilled, held, True)
	EndIf
	Go(50, 40)
	; also after closing time: from here on the player is her guest
	ShopHours().Refresh()
	RegisterForSingleUpdate(0.5)
EndFunction

Function Speak(Actor akWho, Topic akLine, Float afSeconds, Int aiNumber)
	Log("line " + aiNumber + ", loaded " + akWho.Is3DLoaded())
	akWho.Say(akLine)
	Utility.Wait(afSeconds)
EndFunction

Function Dictation()
	If running
		Return
	EndIf
	running = True
	IsraRef.BlockActivation(True)
	IsraRef.EvaluatePackage()
	; To her place behind the long table, a few steps at most. She has stopped in the open on longer walks, so
	; every three seconds: has she moved? After 12 seconds she is put there.
	Int ticks = 0
	Float lastX = IsraRef.X
	Float lastY = IsraRef.Y
	Log("her place is " + Stand().X + ", " + Stand().Y + ", the stone's " + Stone().X + ", " + Stone().Y)
	Log("she starts at " + IsraRef.X + ", " + IsraRef.Y + ", sit state " + IsraRef.GetSitState())
	While ticks < 24 && IsraRef.GetDistance(Stand()) > 48.0
		If ticks > 0 && ticks % 6 == 0
			Float moved = Math.Abs(IsraRef.X - lastX) + Math.Abs(IsraRef.Y - lastY)
			Log("at " + IsraRef.X + ", " + IsraRef.Y + ", player " + IsraRef.GetDistance(Game.GetPlayer()) + " away, moved " + moved + ", sit state " + IsraRef.GetSitState() + ", package " + IsraRef.GetCurrentPackage())
			If moved < 20.0
				Log("stuck: starting her again")
				IsraRef.MoveTo(IsraRef)
				IsraRef.EvaluatePackage()
			EndIf
			lastX = IsraRef.X
			lastY = IsraRef.Y
		EndIf
		Utility.Wait(0.5)
		ticks += 1
	EndWhile
	Log("she is " + IsraRef.GetDistance(Stand()) + " from her place after " + (ticks * 0.5) + " s")
	If IsraRef.GetDistance(Stand()) > 80.0
		IsraRef.MoveTo(Stand())
	EndIf
	IsraRef.SetLookAt(Stone())
	Utility.Wait(1.0)
	Stone().Enable(True)
	Capture.Play(Stone())
	Utility.Wait(2.0)

	; made for the scene and deleted after it, so that a load leaves nobody behind
	Actor corvan = Stone().PlaceAtMe(CorvanBase, 1, False, True) as Actor
	corvan.Enable(False)
	corvan.SetAlpha(0.0)
	Int wait = 0
	While !corvan.Is3DLoaded() && wait < 30
		Utility.Wait(0.1)
		wait += 1
	EndWhile
	corvan.SetAlpha(0.0)
	corvan.SetGhost(True)
	corvan.SetRestrained(True)
	corvan.BlockActivation(True)

	Speak(IsraRef, Line1, 2.7, 1)
	Speak(corvan, Line2, 5.7, 2)
	Speak(IsraRef, Line3, 3.8, 3)
	Speak(corvan, Line4, 4.0, 4)
	Speak(IsraRef, Line5, 5.3, 5)
	Speak(corvan, Line6, 3.6, 6)
	corvan.Disable(False)
	corvan.Delete()

	; he dictates; the night goes by
	Game.FadeOutGame(True, True, 1.0, 1.0)
	Utility.Wait(2.5)
	GlobalVariable hour = Game.GetFormFromFile(0x000038, "Skyrim.esm") as GlobalVariable
	hour.Mod(4.0)
	Game.FadeOutGame(False, True, 1.0, 1.5)
	Utility.Wait(2.0)

	Go(60, 50)
	IsraRef.ClearLookAt()
	IsraRef.BlockActivation(False)
	running = False
	Utility.Wait(0.3)
	; she speaks first: this opens her dialogue
	IsraRef.Activate(Game.GetPlayer())
EndFunction

; 1 he stays in the stone, 2 the stone is broken
Function Decide(Int aiFate)
	Fate.SetValue(aiFate)
	If aiFate == 2
		Scream.Play(Stone())
		Stone().Disable(True)
	EndIf
	Go(70, 60)
EndFunction

Function Finish(Book akTome)
	If GetStage() >= 100
		Return
	EndIf
	Game.GetPlayer().AddItem(akTome, 1)
	MasterChanceNone.SetValue(0)
	; her chest rolls its lists only when it restocks, so the Master tomes go on the shelf now
	MerchantChest.AddItem(MasterTomes, 1)
	SignParent.Disable(False)
	Go(100, 60)
	_00E_EPHandler.GiveEP(300)
	IsraRef.EvaluatePackage()
EndFunction
