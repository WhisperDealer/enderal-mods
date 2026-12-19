#requires -Version 5.1
<#
.SYNOPSIS
  Elementalism, part 2: the quest "The Silent Cloister". Run after 08-talia-npc.ps1.
  Design and the verbatim script: arch-docs/MasterTomes/design-elementalism.md.

.DESCRIPTION
  THE QUEST `_TSC_SilentCloister` (StartGameEnabled + SEQ, so its script runs from the start and
  its journal entry appears with stage 10). Logic lives in `_TSC_CloisterQuest`, a second script
  on the quest; `_TSC_QF_SilentCloister` holds the stage fragments, which only move objectives.
  The quest is about finding Talia's sister; the ruins come out of the sister's letter.

    --  THE FORCE GREET. Once the player is inducted and back from "All the Dead Souls", Talia
        walks up in her shop and asks for help (package `_TSC_TaliaForceGreet`, 08). Her opening
        line is the starting topic of a Blocking branch, as SureAI's Duneville gate guard has it
        (GuardDialogue_Guard_Blocking 14CF14); as it begins, `_TSC_TaliaAsked` goes to 1, which
        switches the package off for good and shows "You asked for my help." instead, for a
        player who declined or walked away.
    10  "I'll find her." Objective 10 points at the monastery mod's own map marker (0415E4,
        persistent, so alias 0 can hold it). The quest script then checks every 5 seconds
        whether the player is within 6000 units of it.
    20  Arrived. "Find Talia's sister Maren": the marker is on the Unsent Letter beside her body
        (alias 4).
    30  The player reads OR takes the letter (script `_TSC_Letter` on the book; at stage 10 this
        skips 20). A letter read where it lay is put in the inventory, and Maren's paper and
        charcoal come with it. Objective 30 the inscription (alias 2), 31 the tablet (alias 3).
    40  Rubbing and tablet held. Back to Talia (alias 1).
    45  Handed in. She walks to her table; 46 she casts; 48 she speaks first.
    50  One Master tome of three; the eleven go on her shelf. 300 experience, quest complete.

  WHAT KEEPS IT FROM BREAKING
    * The letter is held by alias 4 as a quest object: it cannot be dropped or sold, so it is
      there at the hand-in. `GiveLetter` clears the alias before taking it.
    * The wall gives a rubbing from stage 30 on, whether or not the paper is still held. Before
      that it says there is nothing to copy it with.
    * The tablet is our own ref, not loot on the Ancient Lost One. It is disabled until stage 10
      and can be taken from then; it counts once the letter is found.
    * A letter taken BEFORE the quest (a player who cleared the monastery earlier) is picked up
      from the inventory by the update loop once the quest starts: stage 10 goes to 30.
    * The update loop looks into the inventory every 5 seconds from stage 10 to 39, so the quest
      moves on even if an OnRead, OnContainerChanged or OnActivate event were lost.
    * The quest never moves backwards: every script path checks the stage it expects.
    * The hand-in needs both pieces in the inventory and Talia inside her shop, where the
      scene with her table plays. A player who leaves half way is offered only what is left.

  IN THE MONASTERY. Each of EAM's cells is overridden with its own header (EAM is the only
  plugin carrying them), no navmesh, and only our ref:
    EAMritual   the activator `_TSC_InscriptionAct` over the broken wall 08C8BC: the same model,
                position and rotation at scale 0.98. The wall is a concave arc around its own
                origin (the cell's navmesh runs across that origin), so shrinking it brings the
                inscribed face about 10 units TOWARDS the player, in front of EAM's static.
    EAMlongtower  the tablet (the small "Ancient Nation" metal plate, DwarvenPlateMetalSmall),
                on the altar between the Ancient Note and the candles
    EAMdockshop the Unsent Letter, persistent, on the floor beside the dead Apothecarius 0A228B
  EAM's own records are no longer overridden: the first version hung a script on its book
  "Dal'Ran's Note" 0BA76D, and that override and `_TSC_DalRanNote` are gone.

  THE SCENE AT HER TABLE reuses Adrian's machinery (packages in 08, script in the quest):
  blocked activation with "This person is busy.", a travel package, a real cast from a UseMagic
  package of a spell whose effect carries RitualSpellEffect, and Activate(player) so that her
  stage-48 Hello opens the conversation. The effect has the look of the fire ritual
  FireDamageFFSelfArea100. There is no lasting visual on the table (the design asks for none).

  NOT BUILT: the MQ14 deadline. Light Magic's quest does not have it either (07, "NOT BUILT YET").

  Idempotent: rewrites its own files, and removes those of the first version (Remove-Stale).
#>
[CmdletBinding()]
param()
. (Join-Path $PSScriptRoot 'tsc-common.ps1')
if (-not (Test-Path -LiteralPath (Join-Path $tree ('Quests\_TSC_TaliaDialogue - {0:X6}_{1}.yaml' -f $ID.DlgQuest, $ESP)))) { throw 'run 08-talia-npc.ps1 first' }
foreach ($s in '_TSC_QF_SilentCloister', '_TSC_CloisterQuest', '_TSC_Letter', '_TSC_Inscription', '_TSC_Tablet') {
  if (-not (Test-Path -LiteralPath (Join-Path $repo "src\MasterTomes\Scripts\compiled\$s.pex"))) { throw "compile $s.psc first" }
}
foreach ($s in '_TSC_DalRanNote', '_TSC_TIF_CloisterSister') {
  foreach ($f in "source\$s.psc", "compiled\$s.pex") { if (Test-Path -LiteralPath (Join-Path $repo "src\MasterTomes\Scripts\$f")) { throw "retired script still present: $f" } }
}

# ---------------------------------------------------------------- text (verbatim from the user, 2026-12-19)
$questName = 'The Silent Cloister'
$journal10 = "Talia Flamedrink, an Apothecarius in the Sun Temple, has had no letter from her sister Maren in three moons. Maren is a novice at the League's monastery in the Frostcliff Mountains. Talia asked me to travel there and find her."
$journal20 = "The monastery is dead. I should look for Maren."
$journal30 = "I found Maren dead in the dock storage, with a letter to her sister. She and Adila Dal'Varek had been copying an inscription in ruins beneath the monastery, older than anything known. Maren asked that her work be finished: the inscription is in the deepest chamber, and its missing piece lies in the old halls under the dock tower."
$journal40 = "I have a rubbing of the inscription and the tablet that completes it. I should bring them and Maren's letter to Talia in the Sun Temple."
$journal50 = "Talia read the inscription as an older people's record of how a dragon makes fire, frost and storm. She gave me a Master tome and now sells the others."
$objective10 = "Travel to the monastery of the Apothecarii in the Frostcliff Mountains"
$objective20 = "Find Talia's sister Maren"
$objective30 = "Copy the inscription in the Ancient Chamber"
$objective31 = "Find the missing part of the inscription beneath the Dock Tower"
$objective40 = "Bring Maren's letter and her work to Talia Flamedrink"
$objective48 = "Speak to Talia Flamedrink"

$greetLines = @("Prophet. A moment, please. I need your help, and I do not ask that lightly.")
$wantPrompt = "What is it?"
$reaskPrompt = "You asked for my help."
$wantLines = @(
  "My sister Maren is a novice at our monastery, in the north of the Frostcliff Mountains. I have not had a letter from her in three moons."
  "The road was snowed in, so I told myself that was the reason. Now the traders say it is open again, and still nothing comes down it."
  "Will you go there and find her for me?"
)
$acceptPrompt = "I'll find her."
$acceptLines = @(
  "Thank you. She has my face and worse manners. You will know her."
  "Walk blessed. And dress warmly."
)
$declinePrompt = "I can't promise that now."
$declineLines = @("Then I will ask again.")
$helloAway = "Back already? It is a long road north. I can wait."
$handInPrompt = "I've been to the monastery."
$handInLines = @("You are back. And you are not smiling. Tell me plainly.")
$sisterYesPrompt = "Maren is dead. The Red Madness broke out during the storm. She wrote you this."
$sisterYesLines = @(
  "Give it here."
  "She was always the one who ran towards things. I told her the north would cure her of it."
  "Thank you for bringing it. I would rather know."
)
$piecesPrompt = "She asked for her work to be finished. This is the inscription, and the piece that was missing."
$piecesLines = @(
  "Let me see."
  "She was right. These are not prayers. Look. The same sign, again and again, and beside it a beast with its jaws open."
  "Legend says that dragons linger in the Frostcliff Mountains. These people did not think it a legend. They watched one breathe, and wrote down what the air did."
  "An elementalist searches for the eventuality in which the air burns. A dragon lives in it. Give me a moment at the table. Maren would not forgive me if I left it unread."
)
$helloDone = "There. Did you see how little that cost me?"
$resultPrompt = "Did it work?"
$resultLines = @(
  "It worked. Fire, frost and storm, each written the way a dragon makes it."
  "I can teach you one of them now. The rest I will write out for sale once my hand stops shaking. Which will it be?"
)
$rewardLines = @("Then take it. And mind where you point it.")
$rewards = @(
  @{ Topic = $ID.FireTopic;  Info = $ID.FireInfo;  Edid = '_TSC_Cloister_RewardFire';      Prompt = 'Fire.';      TomeEdid = '_44E_SpellBookFireBall' }
  @{ Topic = $ID.FrostTopic; Info = $ID.FrostInfo; Edid = '_TSC_Cloister_RewardFrost';     Prompt = 'Frost.';     TomeEdid = '_44E_SpellBookFrostwind' }
  @{ Topic = $ID.ShockTopic; Info = $ID.ShockInfo; Edid = '_TSC_Cloister_RewardLightning'; Prompt = 'Lightning.'; TomeEdid = '_44E_SpellBookChainLightning' }
)
$letterName = 'Unsent Letter'
$letterParagraphs = @(
  "Talia,"
  "You were right about the cold and wrong about everything else. I like it here. Or I did."
  "I never told you what I was working on. The monastery stands on ruins older than anything in your books. Another novice, Adila Dal'Varek, found the way down, and for a year the two of us copied what is carved there. In the deepest chamber there is a wall of writing, with a beast beside every line, its jaws open. Adila believed it was a record of how they made fire and frost. Then she left without a word, and I went on alone."
  "I never finished. The wall is broken, and the piece that is missing lies in the old halls under the dock tower, where something still breathes frost. My paper and charcoal are with me. Whoever finds this: finish the copy and take it to my sister in the Sun Temple. She will know what to do with it."
  "The sick ones the Order sent us broke loose in the storm. Magister Dal'Ran got four of us down the tower to the docks. We barred the door. He stopped answering me this morning."
  "I am cold, and I am writing badly. Do not come north."
  "Maren"
)
$paperName = "Maren's Paper and Charcoal"
# Names the design leaves open.
$rubbingName = 'Rubbing of an Ancient Inscription'
$tabletName = 'Inscribed Tablet'
$wallName = 'Ancient Inscription'
$wallVerb = 'Take a rubbing'

# No Elder Scrolls term may reach the player (the wall is "the inscription" or "a wall of writing").
$allText = @($questName, $journal10, $journal20, $journal30, $journal40, $journal50, $objective10, $objective20, $objective30, $objective31, $objective40, $objective48, $wantPrompt, $reaskPrompt, $acceptPrompt, $declinePrompt, $helloAway, $handInPrompt, $sisterYesPrompt, $piecesPrompt, $helloDone, $resultPrompt, $letterName, $paperName, $rubbingName, $tabletName, $wallName, $wallVerb) + $greetLines + $wantLines + $acceptLines + $declineLines + $handInLines + $sisterYesLines + $piecesLines + $resultLines + $rewardLines + $letterParagraphs
foreach ($s in $allText) { if ($s -match "(?i)\b(shout|thu'?um|draugr|dragon priest|word wall|dovah|nord|dwemer|daedr|tamriel|skyrim)") { throw "Elder Scrolls term in: $s" } }

# What the first version wrote and this one does not.
Remove-Stale 'DialogTopics' '_TSC_Cloister_MadnessTopic - *'
Remove-Stale 'DialogTopics' '_TSC_Cloister_SisterFoundTopic - *'
Remove-Stale 'DialogTopics' '_TSC_Cloister_SisterNotFoundTopic - *'
Remove-Stale 'Globals' '_TSC_SisterBeatDone - *'
Remove-Stale 'Books' "_00E_Notizblatt_EAMdocksnote - 0BA76D_*"

$tsc = Fk $ID.Quest; $q = $ID.Quest

# ---------------------------------------------------------------- the monastery's own records
$eamRecord = Read-Text (Join-Path $eamTree 'RecordData.yaml')
if ($eamRecord -notmatch [regex]::Escape("ModKey: $EAM")) { throw 'reference/mods/EAM/esp is not the monastery mod' }
$eamVyn = Read-Text (Join-Path $eamTree 'Worldspaces\Vyn - 001D3C_Skyrim.esm\RecordData.yaml')
# Its map marker: a persistent ref in Vyn's persistent cell, which is what a quest alias needs.
$mk = [regex]::Match($eamVyn, "(?m)^  - MutagenObjectType: PlacedObject\n    FormKey: 0415E4:$([regex]::Escape($EAM))\n    MajorRecordFlagsRaw: 1024\n    SkyrimMajorRecordFlags:\n    - 0x400\n    Base: 000010:Skyrim\.esm\n    MapMarker:\n      Name:\n        TargetLanguage: English\n        Value: Apothecarii Monastery\n")
if (-not $mk.Success -or $mk.Index -lt $eamVyn.IndexOf("`n  Persistent:`n")) { throw "EAM's map marker 0415E4 is missing, renamed or no longer persistent" }
$fkMonastery = "0415E4:$EAM"

# ---------------------------------------------------------------- quest
$quest = @"
FormKey: $tsc
EditorID: _TSC_SilentCloister
VirtualMachineAdapter:
  Scripts:
  - Name: _TSC_QF_SilentCloister
  - Name: _TSC_CloisterQuest
    Properties:
    - MutagenObjectType: ScriptObjectProperty
      Name: CastTarget
      Object: $(Fk $ID.CastTarget)
    - MutagenObjectType: ScriptObjectProperty
      Name: Letter
      Object: $(Fk $ID.Letter)
    - MutagenObjectType: ScriptObjectProperty
      Name: LetterAlias
      Object: $tsc
      Alias: 4
    - MutagenObjectType: ScriptObjectProperty
      Name: MonasteryMarker
      Object: $fkMonastery
    - MutagenObjectType: ScriptObjectProperty
      Name: Paper
      Object: $(Fk $ID.Paper)
    - MutagenObjectType: ScriptObjectProperty
      Name: Rubbing
      Object: $(Fk $ID.Rubbing)
    - MutagenObjectType: ScriptObjectProperty
      Name: StandMarker
      Object: $(Fk $ID.StandMarker)
    - MutagenObjectType: ScriptObjectProperty
      Name: Tablet
      Object: $(Fk $ID.Tablet)
    - MutagenObjectType: ScriptObjectProperty
      Name: TabletRef
      Object: $(Fk $ID.TabletRef)
    - MutagenObjectType: ScriptObjectProperty
      Name: TaliaRef
      Object: $fkTaliaRef
    - MutagenObjectType: ScriptObjectProperty
      Name: Vyn
      Object: 001D3C:Skyrim.esm
  FileName: _TSC_QF_SilentCloister
  Fragments:
  - Stage: 10
    Unknown2: 1
    ScriptName: _TSC_QF_SilentCloister
    FragmentName: Fragment_0
  - Stage: 20
    Unknown2: 1
    ScriptName: _TSC_QF_SilentCloister
    FragmentName: Fragment_1
  - Stage: 30
    Unknown2: 1
    ScriptName: _TSC_QF_SilentCloister
    FragmentName: Fragment_2
  - Stage: 40
    Unknown2: 1
    ScriptName: _TSC_QF_SilentCloister
    FragmentName: Fragment_3
  - Stage: 45
    Unknown2: 1
    ScriptName: _TSC_QF_SilentCloister
    FragmentName: Fragment_4
  - Stage: 48
    Unknown2: 1
    ScriptName: _TSC_QF_SilentCloister
    FragmentName: Fragment_5
  - Stage: 50
    Unknown2: 1
    ScriptName: _TSC_QF_SilentCloister
    FragmentName: Fragment_6
Name:
$(English $questName '  ')Flags:
- StartGameEnabled
- 0x10
Priority: 50
Filter: Side Quests\Ark\
Stages:
- Index: 10
  LogEntries:
  - Flags: []
    Entry:
$(English $journal10 '      ')- Index: 20
  LogEntries:
  - Flags: []
    Entry:
$(English $journal20 '      ')- Index: 30
  LogEntries:
  - Flags: []
    Entry:
$(English $journal30 '      ')- Index: 40
  LogEntries:
  - Flags: []
    Entry:
$(English $journal40 '      ')- Index: 45
  LogEntries:
  - Flags: []
- Index: 46
- Index: 48
  LogEntries:
  - Flags: []
- Index: 50
  LogEntries:
  - Flags:
    - CompleteQuest
    Entry:
$(English $journal50 '      ')Objectives:
- Index: 10
  Flags: []
  DisplayText:
$(English $objective10 '    ')  Targets:
  - {}
- Index: 20
  Flags: []
  DisplayText:
$(English $objective20 '    ')  Targets:
  - AliasID: 4
- Index: 30
  Flags: []
  DisplayText:
$(English $objective30 '    ')  Targets:
  - AliasID: 2
- Index: 31
  Flags: []
  DisplayText:
$(English $objective31 '    ')  Targets:
  - AliasID: 3
- Index: 40
  Flags: []
  DisplayText:
$(English $objective40 '    ')  Targets:
  - AliasID: 1
- Index: 48
  Flags: []
  DisplayText:
$(English $objective48 '    ')  Targets:
  - AliasID: 1
NextAliasID: 5
Aliases:
- Name: Monastery
  Flags:
  - AllowDisabled
  ForcedReference: $fkMonastery
  VoiceTypes: Null
- ID: 1
  Name: Talia
  Flags:
  - AllowDisabled
  ForcedReference: $fkTaliaRef
  VoiceTypes: Null
- ID: 2
  Name: Inscription
  Flags:
  - AllowDisabled
  ForcedReference: $(Fk $ID.WallRef)
  VoiceTypes: Null
- ID: 3
  Name: Tablet
  Flags:
  - AllowDisabled
  ForcedReference: $(Fk $ID.TabletRef)
  VoiceTypes: Null
- ID: 4
  Name: Letter
  Flags:
  - QuestObject
  ForcedReference: $(Fk $ID.LetterRef)
  VoiceTypes: Null

"@ -replace "`r`n", "`n"
# The alias property and the quest-object alias have the shape SureAI's MQ11b uses.
$mq11b = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Quests' '02EBAB')
if ($mq11b -notmatch '(?m)^      Object: 02EBAB:Skyrim\.esm\n      Alias: \d+$' -or $mq11b -notmatch '(?m)^  Flags:\n  - QuestObject$') { throw 'MQ11b no longer shows the alias property or QuestObject shape' }
# Same skeleton as Light Magic's quest, which is the one seen working in game.
$sfl = Read-Text (Join-Path $tree "Quests\_SFL_SunfiresLight - 000A47_$ESP.yaml")
foreach ($key in 'VirtualMachineAdapter', 'Name', 'Flags', 'Priority', 'Filter', 'Stages', 'Objectives', 'NextAliasID', 'Aliases') {
  if (($sfl -match "(?m)^${key}:") -ne ($quest -match "(?m)^${key}:")) { throw "the quest and _SFL_SunfiresLight differ in key $key" }
}
Write-Text (Join-Path $tree ('Quests\_TSC_SilentCloister - {0:X6}_{1}.yaml' -f $q, $ESP)) ($quest.TrimEnd("`n") + "`n")

# ---------------------------------------------------------------- the ask: she speaks first
# SureAI's force-greet archetype (the Duneville gate guard): a Blocking branch whose starting
# topic has no prompt and is named by the ForceGreet package (08); its infos carry the Global the
# package is conditioned on and IsInDialogueWithPlayer, and a fragment sets the Global
# (GuardDialogue_Guard_Blocking 14CF14, topic 14C9EC, infos 14CB63/14CB64, _00E_Duenenhaim_GuardFG_Done).
# Here the Global goes to 1 as her line BEGINS. From then on the Blocking branch is dead and the
# top-level "You asked for my help." re-opens the same ask, for a player who walked away or declined.
$stage = { param([string]$op, [int]$v) Cond-Stage $tsc $op $v }
$guardBranch = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'DialogBranches' '14CF14')
if (($guardBranch -replace '(?m)^(FormKey|EditorID|Version2|Quest|StartingTopic): .*\n', '') -ne "Category: Player`nFlags:`n- Blocking`n") { throw 'GuardDialogue_Guard_Blocking changed shape' }
$guardTopicDir = Join-Path $ref 'Skyrim\DialogTopics\GuardDialogue_Guard_BlockingTopic - 14C9EC_Skyrim.esm'
if (((Read-Text (Join-Path $guardTopicDir 'RecordData.yaml')) -replace '(?m)^(FormKey|EditorID|Version2|Branch|Quest): .*\n', '') -ne "SubtypeName: CUST`n") { throw 'GuardDialogue_Guard_BlockingTopic changed shape' }
if ((Read-Text (Join-Path $guardTopicDir 'Responses\14CB63_Skyrim.esm.yaml')) -notmatch 'MutagenObjectType: IsInDialogueWithPlayerConditionData\n  ComparisonValue: 1\n') { throw 'the guard force-greet info no longer checks IsInDialogueWithPlayer' }
$asked = Fk $ID.AskedGlobal
$askOpen = $isTalia + $inducted + $mq11bDone + (& $stage 'LessThan' 10)
$notPurge = Cond 'GetQuestRunningConditionData' @("Quest: $fkMQ17") '' 0
$inDialogue = Cond 'IsInDialogueWithPlayerConditionData' @() '' 1
Write-Branch $ID.AskBranch '_TSC_Cloister_Ask' $q $ID.AskTopic 'Blocking'
Write-Info (Write-PlayerTopic $ID.AskTopic '_TSC_Cloister_AskTopic' '' $ID.AskBranch $q) $ID.AskInfo (Info-Text $ID.AskInfo $greetLines ($askOpen + (Cond-Global $asked 0) + $notPurge + $inDialogue) 'Null' '' @($ID.WantTopic) @{ Script = '_TSC_TIF_CloisterAsked'; When = 'OnBegin'; Props = @(@{ Name = 'Asked'; Object = $asked }) })
Write-Info (Write-PlayerTopic $ID.WantTopic '_TSC_Cloister_WantTopic' $wantPrompt $ID.AskBranch $q) $ID.WantInfo (Info-Text $ID.WantInfo $wantLines ($isTalia + (& $stage 'LessThan' 10)) 'Null' '' @($ID.AcceptTopic, $ID.DeclineTopic))
Write-Info (Write-PlayerTopic $ID.AcceptTopic '_TSC_Cloister_AcceptTopic' $acceptPrompt $ID.AskBranch $q) $ID.AcceptInfo (Info-Text $ID.AcceptInfo $acceptLines ($isTalia + (& $stage 'LessThan' 10)) 'Null' '' @() @{ Script = '_TSC_TIF_CloisterAccept'; When = 'OnEnd' })
Write-Info (Write-PlayerTopic $ID.DeclineTopic '_TSC_Cloister_DeclineTopic' $declinePrompt $ID.AskBranch $q) $ID.DeclineInfo (Info-Text $ID.DeclineInfo $declineLines ($isTalia + (& $stage 'LessThan' 10)))
# The same three lines under a prompt of their own, once she has asked.
Write-Branch $ID.ReaskBranch '_TSC_Cloister_Reask' $q $ID.ReaskTopic
Write-Info (Write-PlayerTopic $ID.ReaskTopic '_TSC_Cloister_ReaskTopic' $reaskPrompt $ID.ReaskBranch $q) $ID.ReaskInfo (Info-Text $ID.ReaskInfo $wantLines ($askOpen + (Cond-Global $asked 1)) 'Null' '' @($ID.AcceptTopic, $ID.DeclineTopic))

# ---------------------------------------------------------------- the quest's Hellos (one topic)
$qHello = Write-BarkTopic $ID.QuestHello '_TSC_Cloister_Hello' $q 'Misc' 'Hello' 'HELO'
Write-Info $qHello $ID.HelloAway (Info-Text $ID.HelloAway @($helloAway) ($isTalia + (& $stage 'GreaterThanOrEqualTo' 10) + (& $stage 'LessThan' 40)))
Write-Info $qHello $ID.HelloDone (Info-Text $ID.HelloDone @($helloDone) ($isTalia + (& $stage '' 48)) (Fk $ID.HelloAway))

# ---------------------------------------------------------------- the hand-in (stage 40)
# "I've been to the monastery." -> "Maren is dead. ... She wrote you this." (she takes the letter
# as the line BEGINS) -> "She asked for her work to be finished. ..." (she takes both pieces; the
# scene). The two choices are told apart by whether the player still holds the letter, so one who
# left half way is offered only the second.
$at40 = $isTalia + (& $stage '' 40)
$inShop = Cond 'GetInCellConditionData' @("Cell: $fkShopCell") '' 1
$hasPieces = (Cond-PlayerHas (Fk $ID.Rubbing) 'GreaterThanOrEqualTo' 1) + (Cond-PlayerHas (Fk $ID.Tablet) 'GreaterThanOrEqualTo' 1)
Write-Branch $ID.HandInBranch '_TSC_Cloister_HandIn' $q $ID.HandInTopic
Write-Info (Write-PlayerTopic $ID.HandInTopic '_TSC_Cloister_HandInTopic' $handInPrompt $ID.HandInBranch $q) $ID.HandInInfo (Info-Text $ID.HandInInfo $handInLines ($at40 + $inShop + $hasPieces) 'Null' '' @($ID.SisterYesTopic, $ID.PiecesTopic))
Write-Info (Write-PlayerTopic $ID.SisterYesTopic '_TSC_Cloister_LetterTopic' $sisterYesPrompt $ID.HandInBranch $q) $ID.SisterYesInfo (Info-Text $ID.SisterYesInfo $sisterYesLines ($at40 + (Cond-PlayerHas (Fk $ID.Letter) 'GreaterThanOrEqualTo' 1)) 'Null' '' @($ID.PiecesTopic) @{ Script = '_TSC_TIF_CloisterLetter'; When = 'OnBegin' })
Write-Info (Write-PlayerTopic $ID.PiecesTopic '_TSC_Cloister_PiecesTopic' $piecesPrompt $ID.HandInBranch $q) $ID.PiecesInfo (Info-Text $ID.PiecesInfo $piecesLines ($at40 + (Cond-PlayerHas (Fk $ID.Letter) '' 0) + $hasPieces) 'Null' '' @() @{ Script = '_TSC_TIF_CloisterHandIn'; When = 'OnEnd'; Props = @(@{ Name = 'Rubbing'; Object = (Fk $ID.Rubbing) }, @{ Name = 'Tablet'; Object = (Fk $ID.Tablet) }) })

# ---------------------------------------------------------------- "Did it work?" and the three tomes
$at48 = $isTalia + (& $stage '' 48)
Write-Branch $ID.ResultBranch '_TSC_Cloister_Result' $q $ID.ResultTopic
Write-Info (Write-PlayerTopic $ID.ResultTopic '_TSC_Cloister_ResultTopic' $resultPrompt $ID.ResultBranch $q) $ID.ResultInfo (Info-Text $ID.ResultInfo $resultLines $at48 'Null' '' @($rewards | ForEach-Object { $_.Topic }))
$masterList = Read-Text (Join-Path $tree ('LeveledItems\_TSC_Talia_MasterTomes - {0:X6}_{1}.yaml' -f $ID.MasterStock, $ESP))
foreach ($rw in $rewards) {
  $book = @(Get-ChildItem -LiteralPath (Join-Path $ref 'Skyrim\Books') -Filter "$($rw.TomeEdid) - *"); if ($book.Count -ne 1) { throw "no single Book $($rw.TomeEdid)" }
  $rw.Tome = [regex]::Match($book[0].Name, ' - ([0-9A-F]{6})_').Groups[1].Value + ':Skyrim.esm'
  if (-not $masterList.Contains("Reference: $($rw.Tome)`n")) { throw "$($rw.TomeEdid) is not one of the eleven Master tomes on her shelf" }
  $props = @(@{ Name = 'MasterStockChanceNone'; Object = (Fk $ID.MasterGlobal) }, @{ Name = 'MasterTomes'; Object = (Fk $ID.MasterStock) }, @{ Name = 'MerchantChest'; Object = (Fk $ID.ChestRef) }, @{ Name = 'Tome'; Object = $rw.Tome })
  Write-Info (Write-PlayerTopic $rw.Topic $rw.Edid $rw.Prompt $ID.ResultBranch $q) $rw.Info (Info-Text $rw.Info $rewardLines $at48 'Null' '' @() @{ Script = '_TSC_TIF_CloisterReward'; When = 'OnEnd'; Props = $props })
}

# ---------------------------------------------------------------- what the player carries
function Misc-Item([string]$srcHex, [string]$srcEdid, [int]$id, [string]$edid, [string]$name, [string]$script) {
  # A NEW record on the template of Enderal's own, so who else overrides the template is no matter.
  $t = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'MiscItems' $srcHex)
  $t = Sub $t "^FormKey: ${srcHex}:Skyrim\.esm$" "FormKey: $(Fk $id)"
  $t = Sub $t "^EditorID: ${srcEdid}$" "EditorID: $edid"
  $t = Sub $t '^Version2: \d+\n' ''
  $t = [regex]::Replace($t, '(?ms)^VirtualMachineAdapter:\n.*?(?=^ObjectBounds:)', '')
  $t = Sub $t '(?s)^Name:\n(?:  [^\n]*\n)*' "Name:`n$(English $name '  ')"
  $t = [regex]::Replace($t, '(?m)^Value: \d+\n', '')          # worth nothing to a merchant
  if ($script) { $t = Sub $t "^(EditorID: ${edid}\n)" "`$1VirtualMachineAdapter:`n  Scripts:`n  - Name: $script`n    Properties:`n    - MutagenObjectType: ScriptObjectProperty`n      Name: CloisterQuest`n      Object: $tsc`n" }
  if ($t -notmatch '(?m)^Model:\n  File: \S') { throw "$srcEdid has no model" }
  Write-Text (Join-Path $tree ('MiscItems\{0} - {1:X6}_{2}.yaml' -f $edid, $id, $ESP)) $t
}
# Given with the letter (the quest script), no longer by Talia.
Misc-Item '033761' 'PaperRoll' $ID.Paper '_TSC_PaperAndCharcoal' $paperName ''
# SureAI's own "Old Parchment" of MQ07b: the rubbing model. Its quest-shader script is dropped.
Misc-Item '0A8E93' '_00E_MQ07AlteSteintafel' $ID.Rubbing '_TSC_InscriptionRubbing' $rubbingName ''
# Enderal shows the Dwemer clutter as relics "of an Ancient Nation"; the small plate is the tablet.
Misc-Item '0C8866' 'DwarvenPlateMetalSmall' $ID.Tablet '_TSC_InscriptionTablet' $tabletName '_TSC_Tablet'

# The Unsent Letter: the shape of EAM's own notes (its "Dal'Ran's Note" 0BA76D).
$noteSrc = Read-Text (Find-Record $eamTree 'Books' '0BA76D')
if ($noteSrc -notmatch "(?m)^  Value: Dal'Ran's Note$" -or $noteSrc -match '(?m)^VirtualMachineAdapter:') { throw "EAM's 0BA76D is no longer the scriptless Dal'Ran's Note" }
$letter = Sub $noteSrc "^FormKey: 0BA76D:$([regex]::Escape($EAM))$" "FormKey: $(Fk $ID.Letter)"
$letter = Sub $letter '^EditorID: _00E_Notizblatt_EAMdocksnote$' 'EditorID: _TSC_UnsentLetter'
$letter = Sub $letter "^  Value: Dal'Ran's Note$" "  Value: $letterName"
foreach ($p in $letterParagraphs) { if ($p -match '["\\]') { throw "quote or backslash in the letter: $p" } }
$letter = Sub $letter '^  Value: "Magisters and novices went mad[^\n]*"$' ('  Value: "' + ($letterParagraphs -join '\r\n\r\n') + '"')
# `_TSC_Letter` reports a read or a pick-up to the quest (the archetype is SureAI's
# _00E_SetStageOnRead, an ObjectReference script on the book itself).
$letter = Sub $letter '^(EditorID: _TSC_UnsentLetter\n)' "`$1VirtualMachineAdapter:`n  Scripts:`n  - Name: _TSC_Letter`n    Properties:`n    - MutagenObjectType: ScriptObjectProperty`n      Name: CloisterQuest`n      Object: $tsc`n"
Write-Text (Join-Path $tree ('Books\_TSC_UnsentLetter - {0:X6}_{1}.yaml' -f $ID.Letter, $ESP)) $letter
if (Test-Path -LiteralPath (Join-Path $tree "Books\_00E_Notizblatt_EAMdocksnote - 0BA76D_$EAM.yaml")) { throw "the override of Dal'Ran's Note is still in the tree" }

# ---------------------------------------------------------------- the inscription
$wallBase = Read-Text (Find-Record $eamTree 'Statics' '096F60')
$wb = [regex]::Match($wallBase, '(?m)^ObjectBounds:\n  First: [^\n]+\n  Second: [^\n]+\n'); $wm = [regex]::Match($wallBase, '(?m)^Model:\n  File: [^\n]+\n  Data: [^\n]+\n')
if (-not $wb.Success -or -not $wm.Success) { throw "EAM's wall static 096F60 changed shape" }
$acti = @"
FormKey: $(Fk $ID.WallAct)
EditorID: _TSC_InscriptionAct
VirtualMachineAdapter:
  Scripts:
  - Name: _TSC_Inscription
    Properties:
    - MutagenObjectType: ScriptObjectProperty
      Name: CloisterQuest
      Object: $tsc
    - MutagenObjectType: ScriptObjectProperty
      Name: Paper
      Object: $(Fk $ID.Paper)
    - MutagenObjectType: ScriptObjectProperty
      Name: Rubbing
      Object: $(Fk $ID.Rubbing)
$($wb.Value)Name:
$(English $wallName '  ')$($wm.Value)MarkerColor: '#00CC4C33'
ActivateTextOverride:
$(English $wallVerb '  ')Flags: []

"@ -replace "`r`n", "`n"
$sflActi = Read-Text (Join-Path $tree "Activators\_SFL_SunfireCrystalAct - 000A4F_$ESP.yaml")
$keysOf = { param([string]$t) @([regex]::Matches($t, '(?m)^([A-Za-z0-9]+):') | ForEach-Object { $_.Groups[1].Value }) -join ' ' }
if ((& $keysOf $acti) -ne (& $keysOf $sflActi)) { throw 'the activator and _SFL_SunfireCrystalAct differ in shape' }
Write-Text (Join-Path $tree ('Activators\_TSC_InscriptionAct - {0:X6}_{1}.yaml' -f $ID.WallAct, $ESP)) ($acti.TrimEnd("`n") + "`n")

# ---------------------------------------------------------------- refs in EAM's cells
function Eam-Cell([string]$edid) {
  $d = @(Get-ChildItem -LiteralPath (Join-Path $eamTree 'Cells') -Recurse -Directory -Filter "$edid - *"); if ($d.Count -ne 1) { throw "no single EAM cell $edid" }
  $hex = [regex]::Match($d[0].Name, ' - ([0-9A-F]{6})_').Groups[1].Value
  foreach ($m in (Get-ChildItem (Join-Path $repo 'reference\mods') -Directory | Where-Object { $_.Name -ne 'EAM' })) {
    if (Get-ChildItem -LiteralPath $m.FullName -Recurse -Directory -Filter "*${hex}_$EAM*" -ErrorAction SilentlyContinue) { throw "$($m.Name) also carries cell $edid" }
  }
  @{ File = (Join-Path $d[0].FullName 'RecordData.yaml'); Out = (Join-Path $tree ($d[0].FullName.Substring($eamTree.Length + 1) + '\RecordData.yaml')) }
}
function Ref-Of([string]$cellText, [string]$hex) {
  $m = [regex]::Match($cellText, "(?m)^- MutagenObjectType: \w+\n  FormKey: ${hex}:$([regex]::Escape($EAM))\n(?:  [^\n]*\n|    [^\n]*\n)*?  Placement:\n    Position: ([^,]+), ([^,]+), ([^\n]+)\n(?:    Rotation: ([^\n]+)\n)?(?:  MajorFlags:\n(?:  - [^\n]+\n)+)?")
  if (-not $m.Success) { throw "EAM ref $hex not found" }
  @{ Text = $m.Value; X = [double]::Parse($m.Groups[1].Value, $inv); Y = [double]::Parse($m.Groups[2].Value, $inv); Z = [double]::Parse($m.Groups[3].Value, $inv); Pos = "$($m.Groups[1].Value), $($m.Groups[2].Value), $($m.Groups[3].Value)"; Rot = $m.Groups[4].Value }
}

# -- the wall, in the Ancient Chamber
$ritual = Eam-Cell 'EAMritual'; $ritualText = Read-Text $ritual.File
$wall = Ref-Of $ritualText '08C8BC'
if ($wall.Text -notmatch "(?m)^  Base: 096F60:$([regex]::Escape($EAM))$" -or $wall.Text -match '(?m)^  Scale:') { throw 'EAM wall 08C8BC changed base or gained a scale' }
# The origin must be on the side the player stands on, or a smaller copy would sit BEHIND the static.
if ($null -eq (Navmesh-Height $ritual.File $wall.X $wall.Y)) { throw "the wall's origin is not on the chamber's navmesh: check which way a scaled copy moves" }
$WALLSCALE = 0.98
Write-Text $ritual.Out ((Cell-Header $ritual.File) + @"
Persistent:
- MutagenObjectType: PlacedObject
  FormKey: $(Fk $ID.WallRef)
  MajorRecordFlagsRaw: 1024
  EditorID: _TSC_InscriptionREF
  SkyrimMajorRecordFlags:
  - 0x400
  Base: $(Fk $ID.WallAct)
  Scale: $WALLSCALE
  Placement:
    Position: $($wall.Pos)
    Rotation: $($wall.Rot)
  MajorFlags:
  - Persistent

"@ -replace "`r`n", "`n")

# -- the tablet, on the altar in the Dock Tower
$tower = Eam-Cell 'EAMlongtower'; $towerText = Read-Text $tower.File
$ancientNote = Ref-Of $towerText '0A6D58'
# What lies on the altar's surface around the spot (read 2026-12-19): the Ancient Note, a pile
# of glimmerdust, an empty flask, a ring and a candle lamp. The tablet goes in the gap between
# them; its 30 x 30 plate must clear each, and it rests on the surface the lamp stands on.
$on = @{ Glimmer = (Ref-Of $towerText '08960E'); Flask = (Ref-Of $towerText '089614'); Ring = (Ref-Of $towerText '0B754E'); Lamp = (Ref-Of $towerText '07FCA0'); Toy = (Ref-Of $towerText '0B754F') }
$tx = $ancientNote.X + 5.5; $ty = $ancientNote.Y - 27.2
foreach ($k in $on.Keys) {
  $dist = [Math]::Sqrt([Math]::Pow($on[$k].X - $tx, 2) + [Math]::Pow($on[$k].Y - $ty, 2))
  if ($dist -lt 22) { throw "the tablet would sit $(F $dist) from the $k" }
  if ([Math]::Abs($on[$k].Z - $ancientNote.Z) -gt 4) { throw "the $k is no longer on the altar's surface" }
}
$noteDist = [Math]::Sqrt([Math]::Pow($ancientNote.X - $tx, 2) + [Math]::Pow($ancientNote.Y - $ty, 2))
if ($noteDist -lt 22 -or $noteDist -gt 60) { throw "the tablet is $(F $noteDist) from the Ancient Note" }
$tz = $on.Lamp.Z + 3 + 1.2       # the lamp's base is the surface; the plate is 3 thick each way
$lostOne = Ref-Of $towerText '0895F3'
Write-Text $tower.Out ((Cell-Header $tower.File) + @"
Persistent:
- MutagenObjectType: PlacedObject
  FormKey: $(Fk $ID.TabletRef)
  MajorRecordFlagsRaw: 3072
  EditorID: _TSC_InscriptionTabletREF
  SkyrimMajorRecordFlags:
  - 0x400
  - InitiallyDisabled
  Base: $(Fk $ID.Tablet)
  Placement:
    Position: $(F $tx), $(F $ty), $(F $tz)
    Rotation: 0, 0, 0.4
  MajorFlags:
  - Persistent
  - InitiallyDisabled

"@ -replace "`r`n", "`n")

# -- the letter, beside her sister in the Dock Storage
$dock = Eam-Cell 'EAMdockshop'; $dockText = Read-Text $dock.File
$corpse = Ref-Of $dockText '0A228B'
if ($corpse.Text -notmatch "(?m)^  Base: 0A228A:$([regex]::Escape($EAM))$" -or $corpse.Text -notmatch '(?m)^  - StartsDead$') { throw 'EAM ref 0A228B is no longer the dead Apothecarius' }
$lx = $corpse.X - 29; $ly = $corpse.Y + 24
$lz = Navmesh-Height $dock.File $lx $ly
if ($null -eq $lz) { throw "the letter's spot ($(F $lx), $(F $ly)) is not open floor (not on the navmesh)" }
Write-Text $dock.Out ((Cell-Header $dock.File) + @"
Persistent:
- MutagenObjectType: PlacedObject
  FormKey: $(Fk $ID.LetterRef)
  MajorRecordFlagsRaw: 1024
  EditorID: _TSC_UnsentLetterREF
  SkyrimMajorRecordFlags:
  - 0x400
  Base: $(Fk $ID.Letter)
  Placement:
    Position: $(F $lx), $(F $ly), $(F ($lz + 0.8))
    Rotation: 0, 0, 0.6
  MajorFlags:
  - Persistent

"@ -replace "`r`n", "`n")

# ---------------------------------------------------------------- the ritual spell she casts
# As Adrian's (07): SureAI's scriptless scene effect _00E_MQ11a_DalGalarRitual, which carries the
# keyword RitualSpellEffect (the two-handed charge and release), here with the hand art, casting
# light and equip ability of the fire ritual FireDamageFFSelfArea100 07A82A.
$look = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'MagicEffects' '07A82A')
$mgef = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'MagicEffects' '0EAD88')
if ($mgef -notmatch '(?m)^- 0806E1:Skyrim\.esm$' -or $mgef -match '(?m)^VirtualMachineAdapter:' -or $mgef -notmatch '(?m)^Projectile: 06F793:Skyrim\.esm$') { throw '_00E_MQ11a_DalGalarRitual is no longer a scriptless ritual effect with the empty projectile' }
if ($look -notmatch '(?m)^- 0806E1:Skyrim\.esm$' -or $look -notmatch '(?m)^EditorID: FireDamageFFSelfArea100$') { throw '07A82A is no longer the fire ritual' }
$mgef = Sub $mgef '^FormKey: 0EAD88:Skyrim\.esm$' "FormKey: $(Fk $ID.SpellEffect)"
$mgef = Sub $mgef '^EditorID: _00E_MQ11a_DalGalarRitual$' 'EditorID: _TSC_WrittenFireME'
$mgef = [regex]::Replace($mgef, '(?m)^Version2: \d+\n', '')
$mgef = Sub $mgef '(?s)^Name:\n(?:  [^\n]*\n)*' "Name:`n$(English 'Written Fire' '  ')"
foreach ($key in 'CastingArt', 'CastingLight', 'EquipAbility') {
  $lm = [regex]::Match($look, "(?m)^${key}: ([0-9A-F]{6}:Skyrim\.esm)$"); if (-not $lm.Success) { throw "FireDamageFFSelfArea100 has no $key" }
  $mgef = Sub $mgef "^${key}: [0-9A-F]{6}:Skyrim\.esm$" "${key}: $($lm.Groups[1].Value)"
}
Write-Text (Join-Path $tree ('MagicEffects\_TSC_WrittenFireME - {0:X6}_{1}.yaml' -f $ID.SpellEffect, $ESP)) $mgef
$spell = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Spells' '0EAECD')
$spell = Sub $spell '^FormKey: 0EAECD:Skyrim\.esm$' "FormKey: $(Fk $ID.Spell)"
$spell = Sub $spell '^EditorID: _00E_MQ11a_DalGalarRitualSpell$' 'EditorID: _TSC_WrittenFire'
$spell = [regex]::Replace($spell, '(?m)^Version2: \d+\n', '')
$spell = Sub $spell '^ChargeTime: 6$' 'ChargeTime: 3'
$spell = Sub $spell '^- BaseEffect: 0EAD88:Skyrim\.esm$' "- BaseEffect: $(Fk $ID.SpellEffect)"
Write-Text (Join-Path $tree ('Spells\_TSC_WrittenFire - {0:X6}_{1}.yaml' -f $ID.Spell, $ESP)) $spell

Write-Seq
"quest $tsc; objective 10 points at EAM's map marker $fkMonastery, objective 20 at the letter"
"force greet: package $(Fk $ID.GreetPackage) names topic $(Fk $ID.AskTopic), spent by Global $asked"
"wall activator $(Fk $ID.WallRef) over 08C8BC at ($($wall.Pos)), scale $WALLSCALE"
"tablet $(Fk $ID.TabletRef) at ($(F $tx), $(F $ty), $(F $tz)): $(F $noteDist) from the Ancient Note, $(F ([Math]::Sqrt([Math]::Pow($lostOne.X - $tx, 2) + [Math]::Pow($lostOne.Y - $ty, 2)))) from the Ancient Lost One"
"letter $(Fk $ID.LetterRef) at ($(F $lx), $(F $ly), $(F ($lz + 0.8))), beside the corpse at ($($corpse.Pos))"
"reward tomes: $(($rewards | ForEach-Object { "$($_.Prompt) $($_.Tome)" }) -join '  ')"
