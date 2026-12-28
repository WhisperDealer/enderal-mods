#requires -Version 5.1
<#
.SYNOPSIS
  Shared by the Elementalism generators (08, 09, 10): paths, FormIDs, and the helpers that write
  dialogue records. Dot-source it; it writes nothing itself.

.DESCRIPTION
  THE BLOCK. Elementalism ("The Writing on the Wall", prefix _TWW_) owns D60-FFF of Master Tomes - The Writing on the Wall.esp;
  the IDs below D60 are free (they were Light Magic's until the two became separate mods, 2026-12-27).
  Every FormID it uses is in $ID below, and nowhere else. To retire a record, leave its line here
  with a note rather than reusing the number.

  NB: PowerShell variable names are case-insensitive. Record text and FormKeys must not share a
  name ($npc / $fkNpc), and the helpers here use long names for that reason.
#>
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repo    = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
$ref     = Join-Path $repo 'reference\base'
$eamTree = Join-Path $repo 'reference\mods\EAM\esp'
$tree    = Join-Path $repo 'src\WritingOnTheWall\WritingOnTheWallESP'
$enc     = New-Object System.Text.UTF8Encoding($false)
$inv     = [Globalization.CultureInfo]::InvariantCulture
$ESP     = 'Master Tomes - The Writing on the Wall.esp'
$EAM     = 'EAM SE - Enderal Apothecarii Monastery.esp'
if (-not (Test-Path -LiteralPath $eamTree)) { throw "the monastery mod is not serialized at $eamTree" }

$ID = [ordered]@{
  # --- D60-D6F: Talia's side (08)
  VoiceType      = 0xD60   # VTYP _TWW_VT_Talia
  VendorFaction  = 0xD61   # FACT _TWW_TaliaVendorFaction
  Chest          = 0xD62   # CONT _TWW_Merchant_Talia
  Hook           = 0xD63   # LVLI _TWW_Talia_CustomMerchandise
  Stock          = 0xD64   # LVLI _TWW_Talia_ElementalismTomes
  MasterStock    = 0xD65   # LVLI _TWW_Talia_MasterTomes
  MasterGlobal   = 0xD66   # GLOB _TWW_MasterStockChanceNone
  ChestRef       = 0xD67   # REFR her merchant chest, in SuntempleAlchemy
  WalkPackage    = 0xD68   # PACK _TWW_TaliaWalkToTable
  CastPackage    = 0xD69   # PACK _TWW_TaliaCastAtTable
  StandMarker    = 0xD6A   # REFR where she stands to cast, in SuntempleAlchemy
  CastTarget     = 0xD6B   # REFR what she casts at, on her alchemy table
  DebugMQ11b     = 0xD6C   # GLOB _TWW_DebugMQ11bDone (test switch)
  # D6D burned: GLOB _TWW_SisterBeatDone, retired with the first hand-in (2026-12-19)
  AskedGlobal    = 0xD6E   # GLOB _TWW_TaliaAsked: 1 once her force greet has been heard
  GreetPackage   = 0xD6F   # PACK _TWW_TaliaForceGreet
  # --- D70-D7F: quest items and what is placed in the monastery (09)
  Paper          = 0xD70   # MISC _TWW_PaperAndCharcoal
  Rubbing        = 0xD71   # MISC _TWW_InscriptionRubbing
  # D72 burned: MISC _TWW_InscriptionTablet, retired 2026-12-20 (the Ancient Note replaces it)
  Letter         = 0xD73   # BOOK _TWW_UnsentLetter
  WallAct        = 0xD74   # ACTI _TWW_InscriptionAct
  WallRef        = 0xD75   # REFR over EAM's wall 08C8BC, in EAMritual
  # D76 burned: the tablet's ref, then our copy of the Ancient Note; retired 2026-12-20 (round 8)
  # D77 burned: the letter's ref beside the corpse, retired 2026-12-20 (the letter is on her body)
  SpellEffect    = 0xD78   # MGEF _TWW_WrittenFireME
  Spell          = 0xD79   # SPEL _TWW_WrittenFire
  Note           = 0xD7A   # BOOK _TWW_MarenNote
  NoteRef        = 0xD7B   # REFR on a table in EAMdormitory
  AbbotMarker    = 0xD7C   # REFR XMarker at the Abbot's place in EAMchapel: what alias 6 holds until he is loaded
  RoomKeyRef     = 0xD7D   # REFR EAM's Abbot's Room Key 02B32A, beside Adila's Year 1 diary in EAMdormitory
  ChapelKeyMarker = 0xD7E  # REFR XMarker at the Chapel Key 042F4A in EAMabbotroom: alias 6 at stage 23 from outside
  MarenMarker    = 0xD7F   # REFR XMarker at Maren's body 0A228B in EAMdockshop: alias 6 at stage 27 from outside
  # --- D80-DAF: her dialogue quest (08)
  DlgQuest       = 0xD80   # QUST _TWW_TaliaDialogue
  HelloTopic     = 0xD81   # DIAL the one Hello topic of that quest
  HelloOld1      = 0xD82; HelloOld2 = 0xD83      # her two SureAI hellos, before induction
  HelloNew1      = 0xD84; HelloNew2 = 0xD85      # after induction
  HelloAfter     = 0xD86                         # after the quest
  IdleTopic      = 0xD87; Idle1 = 0xD88; Idle2 = 0xD89
  TrespassTopic  = 0xD8A; Trespass = 0xD8B
  CorpseTopic    = 0xD8C; Corpse = 0xD8D
  AssaultTopic   = 0xD8E; Assault = 0xD8F
  AttackTopic    = 0xD90; Attack1 = 0xD91; Attack2 = 0xD92; Attack3 = 0xD93
  HitTopic       = 0xD94; Hit1 = 0xD95; Hit2 = 0xD96; Hit3 = 0xD97
  DeathTopic     = 0xD98; Death1 = 0xD99; Death2 = 0xD9A
  WhoBranch      = 0xD9B; WhoTopic = 0xD9C; WhoInfo = 0xD9D
  TeachTopic     = 0xD9E; TeachInfo = 0xD9F
  BarterBranch   = 0xDA0; BarterTopic = 0xDA1; BarterInfo = 0xDA2
  MonasteryBranch = 0xDA3; MonasteryTopic = 0xDA4; MonasteryInfo = 0xDA5
  OrderDebug     = 0xDA6   # GLOB _TWW_DebugOrderMember, the test switch for the induction (08)
  LoadGuard      = 0xDA7   # QUST _TWW_LoadGuard, the triggers after a load (27)
  # DA7-DAF free
  # --- DB0-DCF: the quest (09)
  Quest          = 0xDB0   # QUST _TWW_WritingOnTheWall
  AskBranch      = 0xDB1; AskTopic = 0xDB2; AskInfo = 0xDB3      # the force greet (a Blocking branch) and her opening line
  WantTopic      = 0xDB4; WantInfo = 0xDB5                       # "What is it?"
  AcceptTopic    = 0xDB6; AcceptInfo = 0xDB7                     # "I'll find her."
  QuestHello     = 0xDB8; HelloAway = 0xDB9; HelloDone = 0xDBA
  HandInBranch   = 0xDBB; HandInTopic = 0xDBC; HandInInfo = 0xDBD
  # DBE, DBF burned: "The Red Madness took them..." (topic, info), retired 2026-12-19
  SisterYesTopic = 0xDC0; SisterYesInfo = 0xDC1                  # "Maren is dead. ... She wrote you this."
  # DC2, DC3 burned: "I didn't find your sister." (topic, info), retired 2026-12-19
  PiecesTopic    = 0xDC4; PiecesInfo = 0xDC5
  ResultBranch   = 0xDC6; ResultTopic = 0xDC7; ResultInfo = 0xDC8
  FireTopic      = 0xDC9; FireInfo = 0xDCA
  FrostTopic     = 0xDCB; FrostInfo = 0xDCC
  ShockTopic     = 0xDCD; ShockInfo = 0xDCE
  DeclineTopic   = 0xDCF; DeclineInfo = 0xDD0                    # "I can't promise that now."
  ReaskBranch    = 0xDD1; ReaskTopic = 0xDD2; ReaskInfo = 0xDD3  # "You asked for my help."
  # --- DD4-DDF: markers placed in the monastery, round 7 (09)
  # DD4 burned: the marker on Adila's Year 3 diary, until the user had it removed (2026-12-27)
  # --- DD7-DDF: the day she needs for the translation (09)
  HelloReading   = 0xDD7                                         # stage 42: she is still at it
  HelloReady     = 0xDD8                                         # stage 44: the day has passed
  HelloFound     = 0xDD9                                         # stages 28-39: Maren is found, the copy is not made
  CureBranch     = 0xDDA; CureTopic = 0xDDB; CureInfo = 0xDDC    # "Is it the cure?"
  SorryTopic     = 0xDDD; SorryInfo = 0xDDE                      # "I'm sorry. Was it all for nothing?"
  # --- DE0-DFF: visions of the monastery's last days (13); the body's script and voice are set by 09
  Visions        = 0xDE0   # QUST _TWW_MonasteryVisions
  ArcVoice       = 0xDE1   # VTYP _TWW_VT_Arcanist
  ArcGhost       = 0xDE2   # NPC_ _TWW_ArcanistGhost
  ArcGhostRef    = 0xDE3   # REFR (ACHR) in EAMwarmthroom, initially disabled
  ArcVisionRefs  = 0xDE4   # FLST _TWW_ArcanistVisionRefs
  ArcTurned      = 0xDE5   # GLOB _TWW_ArcanistTurned
  ArcFacePackage = 0xDE6   # PACK _TWW_ArcanistFaceFire
  ArcDoorPackage = 0xDE7   # PACK _TWW_ArcanistFaceDoor
  ArcFireMarker  = 0xDE8; ArcDoorMarker = 0xDE9; ArcWarmParent = 0xDEA
  ArcFire1       = 0xDEB; ArcFire2 = 0xDEC; ArcFire3 = 0xDED
  ArcBranch      = 0xDEE   # DLBR _TWW_ArcanistBranch
  ArcTopic1 = 0xDEF; ArcInfo1 = 0xDF0; ArcTopic2 = 0xDF1; ArcInfo2 = 0xDF2; ArcTopic3 = 0xDF3; ArcInfo3 = 0xDF4
  ArcTopic4 = 0xDF5; ArcInfo4 = 0xDF6; ArcTopic5 = 0xDF7; ArcInfo5 = 0xDF8
  KitPotAct      = 0xE3A; KitPotTrigger = 0xE3B   # ACTI and REFR, invisible, over EAM's cooking pot
  # --- E28-E39: the living Mad Cook's lines (15); a topic's infos are the IDs right after it
  CookQuest = 0xE28; CookIdle = 0xE29; CookSpot = 0xE2B; CookTaunt = 0xE2D; CookHit = 0xE30; CookDeath = 0xE33; CookAttack = 0xE35; CookPower = 0xE38
  CookInfoIdle = 0xE2A; CookInfoSpot = 0xE2C; CookInfoTaunt1 = 0xE2E; CookInfoTaunt2 = 0xE2F; CookInfoHit1 = 0xE31; CookInfoHit2 = 0xE32
  CookInfoDeath = 0xE34; CookInfoAttack1 = 0xE36; CookInfoAttack2 = 0xE37; CookInfoPower = 0xE39
  # DF9 burned: where the player was moved to if he stood in the ghost's way, until 2026-12-26
  # --- DFA-E27: the kitchen's vision (14)
  KitQuest       = 0xDFA   # QUST _TWW_KitchenVision
  KitCookGhost   = 0xDFB; KitQMGhost = 0xDFC; KitCookRef = 0xDFD; KitQMRef = 0xDFE
  KitVisionRefs  = 0xDFF   # FLST both ghosts
  KitCookPlace   = 0xE00; KitQMPlace = 0xE01                     # GLOB which package each follows
  KitStirPackage = 0xE02; KitStalkPackage = 0xE03; KitPotPackage = 0xE04; KitLeavePackage = 0xE05; KitTurnPackage = 0xE06; KitWaitPackage = 0xE07
  KitPotMarker   = 0xE08; KitLeaveMarker = 0xE09; KitTurnMarker = 0xE0A; KitStalkMarker = 0xE0B; KitWaitMarker = 0xE0D
  KitStove       = 0xE0E   # REFR XMarker in the place of EAM's pot 003DD6, initially disabled: the cook is pinned to it (an invisible pot until 2026-12-28)
  KitBranch      = 0xE0F   # DLBR
  KitTopic1 = 0xE10; KitInfo1 = 0xE11
  KitTopic2 = 0xE12; KitInfo2 = 0xE13
  KitTopic3 = 0xE14; KitInfo3 = 0xE15
  KitTopic4 = 0xE16; KitInfo4 = 0xE17
  KitTopic5 = 0xE18; KitInfo5 = 0xE19
  KitTopic6 = 0xE1A; KitInfo6 = 0xE1B
  KitTopic7 = 0xE1C; KitInfo7 = 0xE1D
  KitTopic8 = 0xE1E; KitInfo8 = 0xE1F
  KitSoupMarker  = 0xE23   # REFR in the pot at eye-catching height: what the two look at (the script knows it by number)
  KitSndChop     = 0xE24; KitSndGore = 0xE25; KitSndBones = 0xE26; KitSndPull = 0xE27   # SOUN over the game's kill-scene descriptors (known to the script by number)
  # --- E3C-E5B: the Abbot's room (16)
  AbbQuest       = 0xE3C   # QUST _TWW_AbbotVision
  AbbGhost       = 0xE3D; AbbQMGhost = 0xE3E; AbbRef = 0xE3F; AbbQMRef = 0xE40
  AbbVisionRefs  = 0xE41   # FLST both ghosts
  AbbSitPackage  = 0xE42; AbbQMSitPackage = 0xE43
  AbbChair       = 0xE44; AbbQMChair = 0xE45                     # REFR chairs for the two, initially disabled
  AbbCandle      = 0xE46   # REFR XMarker at the candles on the round table: what they look at
  AbbNoteAct     = 0xE47; AbbNoteCover = 0xE48                   # ACTI and REFR, invisible, over EAM's Abbot's Notes 01D7D4
  AbbBranch      = 0xE49   # DLBR
  AbbTopic1 = 0xE4A; AbbInfo1 = 0xE4B
  AbbTopic2 = 0xE4C; AbbInfo2 = 0xE4D
  AbbTopic3 = 0xE4E; AbbInfo3 = 0xE4F
  AbbTopic4 = 0xE50; AbbInfo4 = 0xE51
  AbbTopic5 = 0xE52; AbbInfo5 = 0xE53
  AbbTopic6 = 0xE54; AbbInfo6 = 0xE55
  AbbTopic7 = 0xE56; AbbInfo7 = 0xE57
  AbbTopic8 = 0xE58; AbbInfo8 = 0xE59
  AbbTopic9 = 0xE5A; AbbInfo9 = 0xE5B
  # --- E5C-E7E: the chapel (17)
  ChaQuest       = 0xE5C   # QUST _TWW_ChapelVision
  ChaAbbot       = 0xE5D; ChaMagister = 0xE5E; ChaMonster = 0xE5F; ChaAbbotRef = 0xE60; ChaMagisterRef = 0xE61; ChaMonsterRef = 0xE62
  ChaVisionRefs  = 0xE63   # FLST the two men
  ChaMagPlace    = 0xE64   # GLOB which package the Magister follows
  ChaStandPackage = 0xE65; ChaMagWaitPackage = 0xE66; ChaMagUpPackage = 0xE67; ChaMonsterPackage = 0xE68
  ChaAbbotMarker = 0xE69; ChaMagStart = 0xE6A; ChaMagUp = 0xE6B; ChaMonsterMarker = 0xE6C; ChaBook = 0xE6D
  ChaBranch      = 0xE6E   # DLBR
  ChaTopic1 = 0xE6F; ChaInfo1 = 0xE70
  ChaTopic2 = 0xE71; ChaInfo2 = 0xE72
  ChaTopic3 = 0xE73; ChaInfo3 = 0xE74
  ChaTopic4 = 0xE75; ChaInfo4 = 0xE76
  ChaTopic5 = 0xE77; ChaInfo5 = 0xE78
  ChaTopic6 = 0xE79; ChaInfo6 = 0xE7A
  ChaTopic7 = 0xE7B; ChaInfo7 = 0xE7C
  ChaTopic8 = 0xE7D; ChaInfo8 = 0xE7E
  # --- E7F-EB1: the dormitory's cellar, before the secret cabinet (18)
  CelQuest       = 0xE7F   # QUST _TWW_CellarVision
  CelWoman       = 0xE80; CelMan = 0xE81; CelApo = 0xE82; CelWomanRef = 0xE83; CelManRef = 0xE84; CelApoRef = 0xE85
  CelVisionRefs  = 0xE86   # FLST the three ghosts
  CelManPlace    = 0xE87; CelWomanPlace = 0xE88                  # GLOB which package each follows
  CelApoPackage  = 0xE89; CelManWaitPackage = 0xE8A; CelManMeetPackage = 0xE8B; CelWomanWaitPackage = 0xE8C; CelWomanMeetPackage = 0xE8D; CelWomanDoorPackage = 0xE8E
  CelApoMarker   = 0xE8F; CelManStart = 0xE90; CelManMeet = 0xE91; CelWomanStart = 0xE92; CelWomanMeet = 0xE93; CelLook = 0xE94
  CelTrigAct     = 0xE95; CelTrigger = 0xE96                     # ACTI and REFR, the box the player walks into
  CelBranch      = 0xE97   # DLBR
  CelWomanArmedPackage = 0xEB0; CelWomanHuntPackage = 0xEB1      # the same places with the dagger out
  CelTopic1 = 0xE98; CelInfo1 = 0xE99
  CelTopic2 = 0xE9A; CelInfo2 = 0xE9B
  CelTopic3 = 0xE9C; CelInfo3 = 0xE9D
  CelTopic4 = 0xE9E; CelInfo4 = 0xE9F
  CelTopic5 = 0xEA0; CelInfo5 = 0xEA1
  CelTopic6 = 0xEA2; CelInfo6 = 0xEA3
  CelTopic7 = 0xEA4; CelInfo7 = 0xEA5
  CelTopic8 = 0xEA6; CelInfo8 = 0xEA7
  CelTopic9 = 0xEA8; CelInfo9 = 0xEA9
  CelTopic10 = 0xEAA; CelInfo10 = 0xEAB
  CelTopic11 = 0xEAC; CelInfo11 = 0xEAD
  CelTopic12 = 0xEAE; CelInfo12 = 0xEAF
  # --- EB2-EDE: the fireside room of the dormitory, the last song (19)
  SonQuest            = 0xEB2   # QUST _TWW_SongVision
  SonMan              = 0xEB3   # NPC_ the Apothecarius
  SonWoman            = 0xEB4   # NPC_ the novice
  SonManRef           = 0xEB5
  SonWomanRef         = 0xEB6
  SonVisionRefs       = 0xEB7   # FLST both ghosts
  SonManPlace         = 0xEB8   # GLOB which package each follows
  SonManWindPackage   = 0xEBA
  SonManHearthPackage = 0xEBB
  SonWomanSitPackage  = 0xEBC
  SonManWind          = 0xEBE   # markers
  SonManHearth        = 0xEBF
  SonBench            = 0xEC1   # REFR a persistent twin of the bench 01D899
  SonFireParent       = 0xEC2   # the fire of that night
  SonFire             = 0xEC3
  SonFireLight        = 0xEC4
  SonLookFire         = 0xEC5
  SonLookDoor         = 0xEC6
  SonKoppophon        = 0xEC7   # REFR marker the song comes from
  SonTrigAct          = 0xEC8   # ACTI and REFR, the box the player walks into
  SonTrigger          = 0xEC9
  SonBranch           = 0xECA   # DLBR
  # 0xECB is burned: our descriptor of the Winter Sky, until 2026-12-28
  SonSong             = 0xECC   # SOUN, SureAI's Song of the Last Sunset
  SonTopic1 = 0xECD; SonInfo1 = 0xECE
  SonTopic2 = 0xECF; SonInfo2 = 0xED0
  SonTopic3 = 0xED1; SonInfo3 = 0xED2
  SonTopic4 = 0xED3; SonInfo4 = 0xED4
  SonTopic5 = 0xED5; SonInfo5 = 0xED6
  SonTopic6 = 0xED7; SonInfo6 = 0xED8
  SonTopic7 = 0xED9; SonInfo7 = 0xEDA
  SonTopic8 = 0xEDB; SonInfo8 = 0xEDC
  SonTopic9 = 0xEDD; SonInfo9 = 0xEDE
  MadEyesArt = 0xEDF; MadEyesFX = 0xEE0     # ARTO and RFCT, the red light in a mad woman's eyes (20)
  MadEyesManArt = 0xEE1; MadEyesManFX = 0xEE2     # the same for a man's
  # --- EE3-F09: the Myrad Warden's tower, "Warm" (21); refs in Vyn's persistent cell
  WarQuest = 0xEE3
  WarMan = 0xEE4
  WarManRef = 0xEE5
  WarWoman = 0xEE6
  WarWomanRef = 0xEE7
  WarManMarker = 0xEE8
  WarWomanMarker = 0xEE9
  WarPlayerSpot = 0xEEA
  WarVisionRefs = 0xEEB
  WarManPackage = 0xEEC
  WarWomanPackage = 0xEED
  WarFlame = 0xEEE
  # EEF burned: REFR a second flame, for the first two test rounds
  WarLight = 0xEF0
  WarLightBig = 0xEF1
  WarBelow = 0xEF2
  WarBranch = 0xEF3
  WarTopic1 = 0xEF4; WarInfo1 = 0xEF5
  WarTopic2 = 0xEF6; WarInfo2 = 0xEF7
  WarTopic3 = 0xEF8; WarInfo3 = 0xEF9
  WarTopic4 = 0xEFA; WarInfo4 = 0xEFB
  WarTopic5 = 0xEFC; WarInfo5 = 0xEFD
  WarTopic6 = 0xEFE; WarInfo6 = 0xEFF
  WarTopic7 = 0xF00; WarInfo7 = 0xF01
  WarTopic8 = 0xF02; WarInfo8 = 0xF03
  WarTopic9 = 0xF04; WarInfo9 = 0xF05
  WarTopic10 = 0xF06; WarInfo10 = 0xF07
  WarTopic11 = 0xF08; WarInfo11 = 0xF09
  # --- F0A-F42: the bathhouse, "Ten Steps" (22)
  BatQuest = 0xF0A
  BatMan = 0xF0B
  BatManRef = 0xF0C
  BatWoman = 0xF0D
  BatWomanRef = 0xF0E
  BatSister = 0xF0F
  BatSisterRef = 0xF10
  BatManMarker = 0xF11
  BatWomanMarker = 0xF12
  BatSisterMarker = 0xF13
  BatPlayerSpot = 0xF14
  BatVisionRefs = 0xF15
  BatManPackage = 0xF16
  BatWomanPackage = 0xF17
  BatSisterPackage = 0xF18
  BatFireLight = 0xF19
  BatSteam = 0xF1A
  BatLookDoor = 0xF1B
  BatCorridor = 0xF1C
  BatTrigAct = 0xF1D
  BatTrigger = 0xF1E
  BatBranch = 0xF1F
  BatFistsDesc = 0xF20
  BatFists = 0xF21
  BatTray = 0xF22
  BatTopic1 = 0xF23; BatInfo1 = 0xF24
  BatTopic2 = 0xF25; BatInfo2 = 0xF26
  BatTopic3 = 0xF27; BatInfo3 = 0xF28
  BatTopic4 = 0xF29; BatInfo4 = 0xF2A
  BatTopic5 = 0xF2B; BatInfo5 = 0xF2C
  BatTopic6 = 0xF2D; BatInfo6 = 0xF2E
  BatTopic7 = 0xF2F; BatInfo7 = 0xF30
  BatTopic8 = 0xF31; BatInfo8 = 0xF32
  BatTopic9 = 0xF33; BatInfo9 = 0xF34
  BatTopic10 = 0xF35; BatInfo10 = 0xF36
  BatTopic11 = 0xF37; BatInfo11 = 0xF38
  BatTopic12 = 0xF39; BatInfo12 = 0xF3A
  BatTopic13 = 0xF3B; BatInfo13 = 0xF3C
  BatTopic14 = 0xF3D; BatInfo14 = 0xF3E
  BatTopic15 = 0xF3F; BatInfo15 = 0xF40
  BatTopic16 = 0xF41; BatInfo16 = 0xF42
  # --- F43-F78: the Administration, "Letters Home" (23)
  LetQuest = 0xF43
  LetMan = 0xF44
  LetManRef = 0xF45
  LetWoman = 0xF46
  LetWomanRef = 0xF47
  LetVisionRefs = 0xF48
  LetManPlace = 0xF49
  LetWomanPlace = 0xF4A
  LetChair = 0xF4B
  LetStove = 0xF4C
  LetSheet = 0xF4D
  LetWomanTable = 0xF4E
  LetWomanBack = 0xF4F
  LetManDesk = 0xF50
  LetManKill = 0xF51
  LetLookPages = 0xF52
  LetLookPot = 0xF53
  LetLookStairs = 0xF54
  # F55 is free: a sound marker of the first test build, never committed
  LetManWritePackage = 0xF56
  LetManGoPackage = 0xF57
  LetManKillPackage = 0xF58
  LetWomanStirPackage = 0xF59
  LetWomanTablePackage = 0xF5A
  LetWomanBackPackage = 0xF5B
  LetTrigAct = 0xF5C
  LetTrigger = 0xF5D
  LetBranch = 0xF5E
  LetTopic1 = 0xF5F; LetInfo1 = 0xF60
  LetTopic2 = 0xF61; LetInfo2 = 0xF62
  LetTopic3 = 0xF63; LetInfo3 = 0xF64
  LetTopic4 = 0xF65; LetInfo4 = 0xF66
  LetTopic5 = 0xF67; LetInfo5 = 0xF68
  LetTopic6 = 0xF69; LetInfo6 = 0xF6A
  LetTopic7 = 0xF6B; LetInfo7 = 0xF6C
  LetTopic8 = 0xF6D; LetInfo8 = 0xF6E
  LetTopic9 = 0xF6F; LetInfo9 = 0xF70
  LetTopic10 = 0xF71; LetInfo10 = 0xF72
  LetTopic11 = 0xF73; LetInfo11 = 0xF74
  LetTopic12 = 0xF75; LetInfo12 = 0xF76
  LetTopic13 = 0xF77; LetInfo13 = 0xF78
  # --- F79-FB0: the frozen Pyrean in the Curarium, "Beneath Us" (24)
  PyrQuest = 0xF79
  PyrAbbot = 0xF7A
  PyrAbbotRef = 0xF7B
  PyrQM = 0xF7C
  PyrQMRef = 0xF7D
  PyrMagister = 0xF7E
  PyrMagisterRef = 0xF7F
  PyrAdila = 0xF80
  PyrAdilaRef = 0xF81
  PyrVisionRefs = 0xF82
  PyrAdilaPlace = 0xF83
  PyrAbbotMark = 0xF84
  PyrQMMark = 0xF85
  PyrMagisterMark = 0xF86
  PyrAdilaHide = 0xF87
  PyrAdilaFar = 0xF88
  PyrQMStep = 0xF89
  PyrLookIce = 0xF8A
  PyrAbbotStand = 0xF8B
  PyrQMStand = 0xF8C
  PyrMagisterStand = 0xF8D
  PyrAdilaWait = 0xF8E
  PyrAdilaCreep = 0xF8F
  PyrAdilaRun = 0xF90
  PyrAct = 0xF91
  PyrTrigger = 0xF92
  PyrTriggerLip = 0xF93
  PyrBranch = 0xF94
  PyrTopic1 = 0xF95; PyrInfo1 = 0xF96
  PyrTopic2 = 0xF97; PyrInfo2 = 0xF98
  PyrTopic3 = 0xF99; PyrInfo3 = 0xF9A
  PyrTopic4 = 0xF9B; PyrInfo4 = 0xF9C
  PyrTopic5 = 0xF9D; PyrInfo5 = 0xF9E
  PyrTopic6 = 0xF9F; PyrInfo6 = 0xFA0
  PyrTopic7 = 0xFA1; PyrInfo7 = 0xFA2
  PyrTopic8 = 0xFA3; PyrInfo8 = 0xFA4
  PyrTopic9 = 0xFA5; PyrInfo9 = 0xFA6
  PyrTopic10 = 0xFA7; PyrInfo10 = 0xFA8
  PyrTopic11 = 0xFA9; PyrInfo11 = 0xFAA
  PyrTopic12 = 0xFAB; PyrInfo12 = 0xFAC
  PyrTopic13 = 0xFAD; PyrInfo13 = 0xFAE
  PyrTopic14 = 0xFAF; PyrInfo14 = 0xFB0
  # --- FB1-FE3: the ruins under the Dock Tower, "The End of the Kalpa" (25)
  KalQuest = 0xFB1
  KalAbbot = 0xFB2
  KalAbbotRef = 0xFB3
  KalQM = 0xFB4
  KalQMRef = 0xFB5
  KalMagister = 0xFB6
  KalMagisterRef = 0xFB7
  KalVisionRefs = 0xFB8
  KalAbbotMark = 0xFB9
  KalQMMark = 0xFBA
  KalMagisterMark = 0xFBB
  KalQMAltar = 0xFBC
  KalMagisterAltar = 0xFBD
  KalExit = 0xFBE
  KalPlayerSpot = 0xFBF
  KalLookDragon = 0xFC0
  KalLookToy = 0xFC1
  KalLookLetter = 0xFC2
  KalLookDark = 0xFC3
  KalAbbotPackage = 0xFC4
  KalQMPackage = 0xFC5
  KalMagisterPackage = 0xFC6
  KalBranch = 0xFC7
  KalTopic1 = 0xFC8; KalInfo1 = 0xFC9
  KalTopic2 = 0xFCA; KalInfo2 = 0xFCB
  KalTopic3 = 0xFCC; KalInfo3 = 0xFCD
  KalTopic4 = 0xFCE; KalInfo4 = 0xFCF
  KalTopic5 = 0xFD0; KalInfo5 = 0xFD1
  KalTopic6 = 0xFD2; KalInfo6 = 0xFD3
  KalTopic7 = 0xFD4; KalInfo7 = 0xFD5
  KalTopic8 = 0xFD6; KalInfo8 = 0xFD7
  KalTopic9 = 0xFD8; KalInfo9 = 0xFD9
  KalTopic10 = 0xFDA; KalInfo10 = 0xFDB
  KalTopic11 = 0xFDC; KalInfo11 = 0xFDD
  KalTopic12 = 0xFDE; KalInfo12 = 0xFDF
  KalTopic13 = 0xFE0; KalInfo13 = 0xFE1
  KalTopic14 = 0xFE2; KalInfo14 = 0xFE3
  # --- FE4-FFD: Maren's room in the dormitory, "My Sister Might" (26)
  MarQuest = 0xFE4
  MarDalRan = 0xFE5
  MarDalRanRef = 0xFE6
  MarMaren = 0xFE7
  MarMarenRef = 0xFE8
  MarBranch = 0xFE9
  MarTopic1 = 0xFEA; MarInfo1 = 0xFEB
  MarTopic2 = 0xFEC; MarInfo2 = 0xFED
  MarTopic3 = 0xFEE; MarInfo3 = 0xFEF
  MarTopic4 = 0xFF0; MarInfo4 = 0xFF1
  MarTopic5 = 0xFF2; MarInfo5 = 0xFF3
  MarTopic6 = 0xFF4; MarInfo6 = 0xFF5
  MarTopic7 = 0xFF6; MarInfo7 = 0xFF7
  MarTopic8 = 0xFF8; MarInfo8 = 0xFF9
  MarTopic9 = 0xFFA; MarInfo9 = 0xFFB
  MarTopic10 = 0xFFC; MarInfo10 = 0xFFD
  # EB9, EBD, EC0 burned: the novice's Global, package and marker behind him, for the one test round in which she got up
  # E0C burned: the place the player was moved to, until the user had that removed
  # E20-E22 burned: activators over EAM's bloody cleavers, the trigger for one test round
  # DDF burned: REFR _TWW_MarenGate, the enable parent of Maren's body until 2026-12-26 (the body did not load)
  # DD5, DD6 burned: waypoints on the Ancient Chamber's ledge and step, which the engine could not route to
}
$BURNED = @(0xD6D, 0xDBE, 0xDBF, 0xDC2, 0xDC3, 0xD72, 0xD77, 0xD76, 0xDD4, 0xDD5, 0xDD6, 0xDDF, 0xDF9, 0xE0C, 0xE20, 0xE21, 0xE22, 0xEB9, 0xEBD, 0xEC0, 0xEEF)
foreach ($n in $BURNED) { if ($ID.Values -contains $n) { throw ('{0:X3} is burned and back in the table' -f $n) } }
$seen = @{}
foreach ($k in $ID.Keys) {
  if ($ID[$k] -lt 0xD60 -or $ID[$k] -gt 0xFFF) { throw "$k is outside D60-FFF" }
  if ($seen.ContainsKey($ID[$k])) { throw ('{0} and {1} share {2:X3}' -f $k, $seen[$ID[$k]], $ID[$k]) }
  $seen[$ID[$k]] = $k
}

# Records of other plugins that both generators name.
$fkTalia      = '0F770C:Skyrim.esm'     # _00E_Suntemple_TaliaFlammentrunk
$fkTaliaRef   = '0F83F2:Skyrim.esm'
$fkShopCell   = '0BCB8D:Skyrim.esm'     # SuntempleAlchemy
$fkMQ06       = '02EBA4:Skyrim.esm'     # stage 52 = inducted into the Holy Order
$fkMQ11b      = '02EBAB:Skyrim.esm'     # "All the Dead Souls"; stage 250 completes it
$fkMQ17       = '07FA93:Skyrim.esm'     # the purge of the temple; she is dumped at its stage 95
$fkOrderDebug = '{0:X6}:{1}' -f $ID.OrderDebug, $ESP   # _TWW_DebugOrderMember
$fkPlayer     = '000014:Skyrim.esm'

function Read-Text([string]$p) { if (-not (Test-Path -LiteralPath $p)) { throw "missing: $p" }; ([IO.File]::ReadAllText($p)) -replace "`r`n", "`n" }
function Write-Text([string]$p, [string]$t) {
  $d = Split-Path -Parent $p; if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Force -Path $d | Out-Null }
  [IO.File]::WriteAllText($p, $t, $enc)
}
function Fk([int]$n) { '{0:X6}:{1}' -f $n, $ESP }
function Sub([string]$t, [string]$pattern, [string]$with, [int]$expect = 1) {
  $n = ([regex]::Matches($t, $pattern, 'Multiline')).Count
  if ($n -ne $expect) { throw "expected $expect match(es) of /$pattern/, found $n" }
  # $with may use $1 backreferences; no value substituted here contains a literal '$'.
  if ($with -match '\$(?![1-9])') { throw "replacement contains a literal '$': $with" }
  [regex]::Replace($t, $pattern, $with, 'Multiline')
}
function English([string]$s, [string]$indent) {
  if ($s.Contains('\')) { throw "backslash in text: $s" }
  "${indent}TargetLanguage: English`n${indent}Values:`n${indent}- Language: English`n${indent}  String: `"$($s.Replace('"', '\"'))`"`n"
}
function Find-Record([string]$root, [string]$group, [string]$hex) {
  # The one file of a record in a serialized tree, by group folder and FormID.
  $hits = @(Get-ChildItem -LiteralPath (Join-Path $root $group) -Filter "*${hex}_*" -File)
  if ($hits.Count -ne 1) { throw "expected one $group record $hex under $root, found $($hits.Count)" }
  $hits[0].FullName
}
function Assert-NotOverridden([string]$hex, [string]$master, [string[]]$except = @()) {
  # Guardrail 5: the copy must come from the WINNING plugin. Fails if FS or any serialized mod
  # (other than those named) also carries the record.
  $roots = @((Join-Path $ref 'EnderalFS')) + @(Get-ChildItem (Join-Path $repo 'reference\mods') -Directory | Where-Object { $except -notcontains $_.Name } | ForEach-Object { $_.FullName })
  foreach ($r in $roots) {
    $hit = @(Get-ChildItem -LiteralPath $r -Recurse -Filter "*${hex}_${master}*" -ErrorAction SilentlyContinue)
    if ($hit.Count) { throw "$hex`:$master is also carried by $r ($($hit[0].Name)): build from that copy instead" }
  }
}

# ---------------------------------------------------------------- conditions
# One condition, in the key order Spriggit writes. $lines are the Data block's own fields.
# An EqualTo operator and a ComparisonValue of 0 are omitted, as Spriggit omits them.
function Cond([string]$type, [string[]]$lines, [string]$op, [double]$value, [bool]$or = $false) {
  $t = "- MutagenObjectType: ConditionFloat`n"
  if ($op -and $op -ne 'EqualTo') { $t += "  CompareOperator: $op`n" }
  if ($or) { $t += "  Flags:`n  - OR`n" }
  $t += "  Data:`n    MutagenObjectType: $type`n"
  foreach ($l in $lines) { if ($l) { $t += "    $l`n" } }
  if ($value -ne 0) { $t += "  ComparisonValue: $($value.ToString($inv))`n" }
  $t
}
function Cond-Stage([string]$quest, [string]$op, [int]$v, [bool]$or = $false) { Cond 'GetStageConditionData' @("Quest: $quest") $op $v $or }
function Cond-Global([string]$glob, [int]$v, [bool]$or = $false) { Cond 'GetGlobalValueConditionData' @("Global: $glob") '' $v $or }
function Cond-PlayerHas([string]$item, [string]$op, [int]$v) { Cond 'GetItemCountConditionData' @('RunOnType: Reference', "Reference: $fkPlayer", "ItemOrList: $item") $op $v }

$isTalia     = Cond 'GetIsIDConditionData' @("Object: $fkTalia") '' 1
# "MQ06 >= 52 OR the test switch == 1", and its inverse. The OR flag joins a condition to the NEXT
# one, so each pair is one group between the ANDed conditions around it.
$inducted    = (Cond-Stage $fkMQ06 'GreaterThanOrEqualTo' 52 $true) + (Cond-Global $fkOrderDebug 1)
$notInducted = (Cond-Stage $fkMQ06 'LessThan' 52) + (Cond-Global $fkOrderDebug 0)
# The same pattern for "All the Dead Souls", with a test switch of its own.
$mq11bDone   = (Cond-Stage $fkMQ11b 'GreaterThanOrEqualTo' 250 $true) + (Cond-Global (Fk $ID.DebugMQ11b) 1)
$mq11bOpen   = (Cond-Stage $fkMQ11b 'LessThan' 250) + (Cond-Global (Fk $ID.DebugMQ11b) 0)
# Her ordinary topics are hidden while she works at the table (quest stages 45 to 49).
$notWorking  = (Cond-Stage (Fk $ID.Quest) 'LessThan' 45 $true) + (Cond-Stage (Fk $ID.Quest) 'GreaterThanOrEqualTo' 50)

# ---------------------------------------------------------------- dialogue records
# Shapes read off SureAI's records (asserted in 08): quest FS_MerchantDialogue 02A5C9, branch
# ArkGenericDialogue_Barter 14CEC1, topic 14CA43 and its info 14CB30, GenericDialogueHello 0727A6.
function Responses-Block([string[]]$lines) {
  $resp = "Responses:`n"; $num = 0
  foreach ($line in $lines) {
    $num++
    $resp += "- EmotionValue: 50`n  ResponseNumber: $num`n  Unknown2: 0x000000`n  Flags:`n  - UseEmotionAnimation`n  Unknown3: 0x000000`n  Text:`n$(English $line '    ')  ScriptNotes: ''`n  Edits: ''`n"
  }
  $resp
}
# $fragment: @{ Script = '_TWW_TIF_x'; When = 'OnEnd' | 'OnBegin'; Props = @( @{Name=..; Object=..}, ... ) }
function Fragment-Block($fragment) {
  if (-not $fragment) { return '' }
  $pex = Join-Path $repo "src\WritingOnTheWall\Scripts\compiled\$($fragment.Script).pex"
  if (-not (Test-Path -LiteralPath $pex)) { throw "compile $($fragment.Script).psc first: $pex" }
  $t = "VirtualMachineAdapter:`n  Scripts:`n  - Name: $($fragment.Script)`n"
  if ($fragment.ContainsKey('Props') -and $fragment.Props.Count) {
    $t += "    Properties:`n"
    foreach ($p in $fragment.Props) { $t += "    - MutagenObjectType: ScriptObjectProperty`n      Name: $($p.Name)`n      Object: $($p.Object)`n" }
  }
  $t + "  ScriptFragments:`n    MutagenObjectType: ScriptFragments`n    FileName: $($fragment.Script)`n    $($fragment.When):`n      ExtraBindDataVersion: 1`n      ScriptName: $($fragment.Script)`n      FragmentName: Fragment_0`n"
}
function Info-Text([int]$id, [string[]]$lines, [string]$conds, [string]$prev = 'Null', [string]$flags = '', [int[]]$links = @(), $fragment = $null) {
  if (-not $conds.StartsWith('- MutagenObjectType: ConditionFloat')) { throw ('info {0:X3} has no conditions' -f $id) }
  $t = "FormKey: $(Fk $id)`n" + (Fragment-Block $fragment)
  if ($flags) { $t += "Flags:`n  Flags:`n" + (($flags -split ',' | ForEach-Object { "  - $($_.Trim())`n" }) -join '') } else { $t += "Flags: {}`n" }
  $t += "PreviousDialog: $prev`nFavorLevel: None`n"
  if ($links.Count) { $t += "LinkTo:`n" + (($links | ForEach-Object { "- $(Fk $_)`n" }) -join '') }
  $t + (Responses-Block $lines) + "Conditions:`n" + $conds
}
function Topic-Dir([int]$id, [string]$edid) { Join-Path $tree ('DialogTopics\{0} - {1:X6}_{2}' -f $edid, $id, $ESP) }
function Write-Info([string]$dir, [int]$id, [string]$text) { Write-Text (Join-Path $dir ('Responses\{0:X6}_{1}.yaml' -f $id, $ESP)) $text }
# A player line: a topic in a branch. Top-level topics are their branch's StartingTopic; a choice
# is a further topic in the same branch that an info's LinkTo names.
# An empty $prompt writes no Name: the starting topic of a force greet, where the NPC speaks first
# (SureAI's GuardDialogue_Guard_BlockingTopic 14C9EC has none either).
function Write-PlayerTopic([int]$id, [string]$edid, [string]$prompt, [int]$branch, [int]$quest) {
  $dir = Topic-Dir $id $edid
  if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
  $nameBlock = ''; if ($prompt) { $nameBlock = "Name:`n$(English $prompt '  ')" }
  Write-Text (Join-Path $dir 'RecordData.yaml') ("FormKey: $(Fk $id)`nEditorID: $edid`n${nameBlock}Branch: $(Fk $branch)`nQuest: $(Fk $quest)`nSubtypeName: CUST`n")
  $dir
}
# $flag: TopLevel for a topic the player can pick; Blocking for a force greet, as SureAI's
# GuardDialogue_Guard_Blocking 14CF14 is.
function Write-Branch([int]$id, [string]$edid, [int]$quest, [int]$topic, [string]$flag = 'TopLevel') {
  Write-Text (Join-Path $tree ('DialogBranches\{0} - {1:X6}_{2}.yaml' -f $edid, $id, $ESP)) "FormKey: $(Fk $id)`nEditorID: $edid`nQuest: $(Fk $quest)`nCategory: Player`nFlags:`n- $flag`nStartingTopic: $(Fk $topic)`n"
}
# Remove what an earlier version of the generators wrote and this one no longer does.
function Remove-Stale([string]$group, [string]$pattern) {
  foreach ($e in @(Get-ChildItem -LiteralPath (Join-Path $tree $group) -Filter $pattern -ErrorAction SilentlyContinue)) { Remove-Item -LiteralPath $e.FullName -Recurse -Force }
}
# A line the NPC says unprompted: no branch, no prompt. ONE topic per subtype per quest; a second
# Hello topic on a quest crashed the game at load (2026-12-04), so more lines are more infos.
function Write-BarkTopic([int]$id, [string]$edid, [int]$quest, [string]$category, [string]$subtype, [string]$subtypeName) {
  $dir = Topic-Dir $id $edid
  if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
  Write-Text (Join-Path $dir 'RecordData.yaml') "FormKey: $(Fk $id)`nEditorID: $edid`nQuest: $(Fk $quest)`nCategory: $category`nSubtype: $subtype`nSubtypeName: $subtypeName`n"
  $dir
}

# ---------------------------------------------------------------- cells of other plugins
# An override that adds refs to somebody else's interior cell: that cell's header from the
# winning plugin, without its NavigationMeshes, and only our own refs (CLAUDE.md, Gotchas).
function Cell-Header([string]$cellFile) {
  $t = Read-Text $cellFile
  $m = [regex]::Match($t, '(?m)^(NavigationMeshes|Persistent|Temporary):\n')
  if (-not $m.Success) { throw "no child data in $cellFile" }
  $h = $t.Substring(0, $m.Index)
  if ($h -notmatch '(?m)^- IsInteriorCell$') { throw "$cellFile is not an interior cell" }
  $h
}
# Whether (x, y) lies on the cell's navmesh, and the mesh height there (if floors stack, the lowest, or the one nearest to $near).
function Navmesh-Height([string]$cellFile, [double]$x, [double]$y, [double]$near = -1e6) {
  $t = Read-Text $cellFile
  $best = $null
  foreach ($blk in [regex]::Matches($t, '(?s)\n    Vertices:\n(.*?)\n    Triangles:\n(.*?)\n    [A-Z]\w*:')) {
    $v = @([regex]::Matches($blk.Groups[1].Value, '(?m)^    - ([^,]+), ([^,]+), ([^\n]+)$') | ForEach-Object { ,@([double]::Parse($_.Groups[1].Value, $inv), [double]::Parse($_.Groups[2].Value, $inv), [double]::Parse($_.Groups[3].Value, $inv)) })
    foreach ($tm in [regex]::Matches($blk.Groups[2].Value, '(?m)^    - Vertices: (\d+), (\d+), (\d+)$')) {
      $a = $v[[int]$tm.Groups[1].Value]; $b = $v[[int]$tm.Groups[2].Value]; $c = $v[[int]$tm.Groups[3].Value]
      $d = ($b[1] - $c[1]) * ($a[0] - $c[0]) + ($c[0] - $b[0]) * ($a[1] - $c[1]); if ([Math]::Abs($d) -lt 1e-9) { continue }
      $l0 = (($b[1] - $c[1]) * ($x - $c[0]) + ($c[0] - $b[0]) * ($y - $c[1])) / $d
      $l1 = (($c[1] - $a[1]) * ($x - $c[0]) + ($a[0] - $c[0]) * ($y - $c[1])) / $d
      $l2 = 1 - $l0 - $l1
      if ($l0 -ge 0 -and $l1 -ge 0 -and $l2 -ge 0) { $z = $l0 * $a[2] + $l1 * $b[2] + $l2 * $c[2]; if ($null -eq $best -or [Math]::Abs($z - $near) -lt [Math]::Abs($best - $near)) { $best = $z } }
    }
  }
  $best
}
# Shared by the visions (13, 14).
function Path-Of([string]$group, [string]$edid, [int]$id) { Join-Path $tree ('{0}\{1} - {2:X6}_{3}.yaml' -f $group, $edid, $id, $ESP) }
function Placed([int]$id, [string]$edid, [string]$base, [string]$pos, [string]$rot, [bool]$off = $false, [bool]$npc = $false, [int]$parent = 0) {
  $raw = 1024; if ($off) { $raw = 3072 }
  $type = 'PlacedObject'; if ($npc) { $type = 'PlacedNpc' }
  $t = "- MutagenObjectType: $type`n  FormKey: $(Fk $id)`n  MajorRecordFlagsRaw: $raw`n  EditorID: $edid`n  SkyrimMajorRecordFlags:`n  - 0x400`n"
  if ($off) { $t += "  - InitiallyDisabled`n" }
  $t += "  Base: $base`n"
  if ($parent) { $t += "  EnableParent:`n    Reference: $(Fk $parent)`n" }
  $t += "  Placement:`n    Position: $pos`n"
  if ($rot) { $t += "    Rotation: $rot`n" }
  $t += "  MajorFlags:`n  - Persistent`n"
  if ($off) { $t += "  - InitiallyDisabled`n" }
  $t
}
# Our refs for a cell that 09 writes: an earlier run's are taken out, 09's stay. $keys are names in $ID.
function Merge-Refs([string]$cellOut, [string[]]$keys, [string]$refs) {
  $cell = Read-Text $cellOut
  foreach ($k in $keys) { $cell = [regex]::Replace($cell, "(?m)^- MutagenObjectType: \w+\n  FormKey: $([regex]::Escape((Fk $ID[$k])))\n(?:  [^\n]*\n)*", '') }
  Write-Text $cellOut (Sub $cell '^Persistent:\n' "Persistent:`n$refs")
}
function F([double]$v) { $v.ToString('0.####', $inv) }

# ---------------------------------------------------------------- the SEQ file
# One uint32 per StartGameEnabled quest: its FormID as the plugin sees it, so the high byte is the
# plugin's own index in its master list = its master count. Every generator that adds such a quest
# calls this with the full list, so whichever ran last leaves the file complete.
function Write-Seq {
  $quests = @(Get-ChildItem -LiteralPath (Join-Path $tree 'Quests') -Filter '*.yaml' | Where-Object { (Read-Text $_.FullName) -match '(?m)^- StartGameEnabled$' } | ForEach-Object { [Convert]::ToInt32([regex]::Match($_.Name, ' - ([0-9A-F]{6})_').Groups[1].Value, 16) } | Sort-Object)
  $masters = ([regex]::Matches((Read-Text (Join-Path $tree 'RecordData.yaml')), '(?m)^  - Master: ')).Count
  if ($masters -ne 3) { throw "expected 3 masters in the header (Skyrim, FS, EAM), found $masters" }
  $bytes = @(); foreach ($q in $quests) { $bytes += [BitConverter]::GetBytes([uint32](($masters -shl 24) -bor $q)) }
  $seqDir = Join-Path $repo 'src\WritingOnTheWall\SEQ'
  [IO.File]::WriteAllBytes((Join-Path $seqDir ($ESP -replace '\.esp$', '.seq')), [byte[]]$bytes)
  "SEQ lists $(($quests | ForEach-Object { '{0:X3}' -f $_ }) -join ', ') with plugin index $masters"
}
