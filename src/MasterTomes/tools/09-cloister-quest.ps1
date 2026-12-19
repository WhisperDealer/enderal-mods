#requires -Version 5.1
<#
.SYNOPSIS
  Elementalism, part 2: the quest "The Silent Cloister". Run after 08-talia-npc.ps1.
  Design and the verbatim script: arch-docs/MasterTomes/design-elementalism.md.

.DESCRIPTION
  THE QUEST `_TSC_SilentCloister` (StartGameEnabled + SEQ, so its script runs from the start and
  its journal entry appears with stage 10). Logic lives in `_TSC_CloisterQuest`, a second script
  on the quest; `_TSC_QF_SilentCloister` holds the stage fragments, which only move objectives.

    10  Talia sends the player north with paper and charcoal. Objective 10 points at the
        monastery mod's own map marker (0415E4, persistent, so alias 0 can hold it). The quest
        script then checks every 5 seconds whether the player is within 6000 units of it.
    20  Arrived. "Find out what happened." No marker.
    30  Reading "Dal'Ran's Note" (EAM book 0BA76D, overridden here to add `_TSC_DalRanNote`),
        or taking either piece. Two objectives: 30 the inscription (alias 2), 31 the tablet (alias 3).
    40  Both pieces held. Back to Talia (alias 1).
    45  Handed in. She walks to her table; 46 she casts; 48 she speaks first.
    50  One Master tome of three; the eleven go on her shelf. 300 experience, quest complete.

  WHAT KEEPS IT FROM BREAKING
    * The wall and the tablet work at any stage from 10, and either moves the quest to 30.
    * The quest never moves backwards: every script path checks the stage it expects.
    * The note is remembered if read before the quest (arrival then goes straight to 30).
    * The update loop also looks into the player's inventory, so the quest reaches 40 even if
      an OnContainerChanged or OnActivate event were lost.
    * The tablet is our own ref, not loot on the Ancient Lost One, and it is disabled until
      stage 10, so a player who cleared the monastery earlier cannot have carried it off.
    * The hand-in needs both pieces in the inventory and Talia inside her shop, where the
      scene with her table plays.

  IN THE MONASTERY. Each of EAM's cells is overridden with its own header (EAM is the only
  plugin carrying them), no navmesh, and only our ref:
    EAMritual   the activator `_TSC_InscriptionAct` over the broken wall 08C8BC: the same model,
                position and rotation at scale 0.98. The wall is a concave arc around its own
                origin (the cell's navmesh runs across that origin), so shrinking it brings the
                inscribed face about 10 units TOWARDS the player, in front of EAM's static.
    EAMlongtower  the tablet (the small "Ancient Nation" metal plate, DwarvenPlateMetalSmall),
                on the altar between the Ancient Note and the candles
    EAMdockshop the Unsent Letter, on the floor beside the dead Apothecarius 0A228B

  THE SCENE AT HER TABLE reuses Adrian's machinery (packages in 08, script in the quest):
  blocked activation with "This person is busy.", a travel package, a real cast from a UseMagic
  package of a spell whose effect carries RitualSpellEffect, and Activate(player) so that her
  stage-48 Hello opens the conversation. The effect has the look of the fire ritual
  FireDamageFFSelfArea100. There is no lasting visual on the table (the design asks for none).

  NOT BUILT: the MQ14 deadline. Light Magic's quest does not have it either (07, "NOT BUILT YET").

  Idempotent: rewrites its own files.
#>
[CmdletBinding()]
param()
. (Join-Path $PSScriptRoot 'tsc-common.ps1')
if (-not (Test-Path -LiteralPath (Join-Path $tree ('Quests\_TSC_TaliaDialogue - {0:X6}_{1}.yaml' -f $ID.DlgQuest, $ESP)))) { throw 'run 08-talia-npc.ps1 first' }
foreach ($s in '_TSC_QF_SilentCloister', '_TSC_CloisterQuest', '_TSC_DalRanNote', '_TSC_Inscription', '_TSC_Tablet') {
  if (-not (Test-Path -LiteralPath (Join-Path $repo "src\MasterTomes\Scripts\compiled\$s.pex"))) { throw "compile $s.psc first" }
}

# ---------------------------------------------------------------- text (verbatim from the design)
$questName = 'The Silent Cloister'
$journal10 = "Talia Flamedrink, an Apothecarius in the Sun Temple, has had no word from her League's monastery in the Frostcliff Mountains for moons. She asked me to travel there and find out why. Her sister Maren is a novice there. She also gave me paper and charcoal, in case I find old writing beneath the cloister."
$journal20 = "The monastery is dead. I should find out what happened here."
$journal30 = "A note by a Magister Dal'Ran explains the silence: the Red Madness broke out during the snowstorm. Talia asked for a copy of any writing in the older halls beneath the monastery."
$journal40 = "I have a rubbing of the ancient inscription and the tablet that completes it. I should bring both to Talia in the Sun Temple."
$journal50 = "Talia read the inscription as an older people's record of how a dragon makes fire, frost and storm. She gave me a Master tome and now sells the others."
# The design gives the journal, not the objectives; these are ours.
$objective10 = "Travel to the monastery of the Apothecarii in the Frostcliff Mountains"
$objective20 = "Find out what happened at the monastery"
$objective30 = "Take a rubbing of the inscription in the Ancient Chamber"
$objective31 = "Find the missing part of the inscription"
$objective40 = "Bring the rubbing and the tablet to Talia Flamedrink"
$objective48 = "Speak to Talia Flamedrink"

$askPrompt = "Has there been any word from the monastery?"
$askLines = @(
  "None. The traders say the north road is open again, and still nothing comes down it."
  "You have just come back from those mountains. You know how to stay alive up there."
)
$wantPrompt = "What do you want me to do?"
$wantLines = @(
  "Go to the monastery. Find out why they are silent."
  "And if you meet a novice with my face and worse manners, tell Maren she owes me a letter."
  "One more thing. The cloister is built on something older. Older than the Pyreans, the Abbot once wrote to me."
  "The Magisters never let me copy what is carved down there. Take this paper and charcoal. If you find writing, bring me a rubbing of it."
)
$acceptPrompt = "I'll go."
$acceptLines = @("Then walk blessed. And dress warmly.")
$helloAway = "Back already? It is a long road north. I can wait."
$handInPrompt = "I've been to the monastery."
$handInLines = @("And? Tell me plainly.")
$madnessPrompt = "The Red Madness took them during the storm. Almost everyone is dead."
$madnessLines = @(
  "Almost everyone."
  "The Order asked us to take the sick in, and the Abbot never could refuse the Order."
)
$sisterYesPrompt = "I found your sister. She was writing this to you."
$sisterYesLines = @(
  "Give it here."
  "She was always the one who ran towards things. I told her the north would cure her of it."
  "Thank you for bringing it. I would rather know."
)
$sisterNoPrompt = "I didn't find your sister."
$sisterNoLines = @("Then I will keep writing to her.")
$piecesPrompt = "I made the rubbing. And this tablet was lying with the dead."
$piecesLines = @(
  "Let me see."
  "These are not prayers. Look. The same sign, again and again, and beside it a beast with its jaws open."
  "Legend says that dragons linger in the Frostcliff Mountains. These people did not think it a legend. They watched one breathe, and wrote down what the air did."
  "An elementalist searches for the eventuality in which the air burns. A dragon lives in it. Give me a moment at the table."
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
  "The sick ones the Order sent us broke loose in the storm. Magister Dal'Ran got four of us down the tower to the docks. We barred the door. He stopped answering me this morning."
  "There are halls under the tower older than anything in your books, with beasts carved on the walls. You would have loved them. Something down there still breathes frost."
  "I am cold, and I am writing badly. Do not come north."
  "Maren"
)
# Names the design leaves open.
$paperName = 'Paper and Charcoal'
$rubbingName = 'Rubbing of an Ancient Inscription'
$tabletName = 'Inscribed Tablet'
$wallName = 'Ancient Inscription'
$wallVerb = 'Take a rubbing'

# No Elder Scrolls term may reach the player (the wall is "the inscription").
$allText = @($questName, $journal10, $journal20, $journal30, $journal40, $journal50, $objective10, $objective20, $objective30, $objective31, $objective40, $objective48, $askPrompt, $wantPrompt, $acceptPrompt, $helloAway, $handInPrompt, $madnessPrompt, $sisterYesPrompt, $sisterNoPrompt, $piecesPrompt, $helloDone, $resultPrompt, $letterName, $paperName, $rubbingName, $tabletName, $wallName, $wallVerb) + $askLines + $wantLines + $acceptLines + $handInLines + $madnessLines + $sisterYesLines + $sisterNoLines + $piecesLines + $resultLines + $rewardLines + $letterParagraphs
foreach ($s in $allText) { if ($s -match "(?i)\b(shout|thu'?um|draugr|dragon priest|word wall|dovah|nord|dwemer|daedr|tamriel|skyrim)") { throw "Elder Scrolls term in: $s" } }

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
      Name: MonasteryMarker
      Object: $fkMonastery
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
$(English $objective20 '    ')- Index: 30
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
NextAliasID: 4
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

"@ -replace "`r`n", "`n"
# Same skeleton as Light Magic's quest, which is the one seen working in game.
$sfl = Read-Text (Join-Path $tree "Quests\_SFL_SunfiresLight - 000A47_$ESP.yaml")
foreach ($key in 'VirtualMachineAdapter', 'Name', 'Flags', 'Priority', 'Filter', 'Stages', 'Objectives', 'NextAliasID', 'Aliases') {
  if (($sfl -match "(?m)^${key}:") -ne ($quest -match "(?m)^${key}:")) { throw "the quest and _SFL_SunfiresLight differ in key $key" }
}
Write-Text (Join-Path $tree ('Quests\_TSC_SilentCloister - {0:X6}_{1}.yaml' -f $q, $ESP)) ($quest.TrimEnd("`n") + "`n")

# ---------------------------------------------------------------- the ask
# Shown once the player is inducted AND "All the Dead Souls" is done (each with its test switch),
# while the quest is below stage 10. No refusal: leaving the conversation is one.
$stage = { param([string]$op, [int]$v) Cond-Stage $tsc $op $v }
Write-Branch $ID.AskBranch '_TSC_Cloister_Ask' $q $ID.AskTopic
Write-Info (Write-PlayerTopic $ID.AskTopic '_TSC_Cloister_AskTopic' $askPrompt $ID.AskBranch $q) $ID.AskInfo (Info-Text $ID.AskInfo $askLines ($isTalia + $inducted + $mq11bDone + (& $stage 'LessThan' 10)) 'Null' '' @($ID.WantTopic))
Write-Info (Write-PlayerTopic $ID.WantTopic '_TSC_Cloister_WantTopic' $wantPrompt $ID.AskBranch $q) $ID.WantInfo (Info-Text $ID.WantInfo $wantLines $isTalia 'Null' '' @($ID.AcceptTopic))
Write-Info (Write-PlayerTopic $ID.AcceptTopic '_TSC_Cloister_AcceptTopic' $acceptPrompt $ID.AskBranch $q) $ID.AcceptInfo (Info-Text $ID.AcceptInfo $acceptLines ($isTalia + (& $stage 'LessThan' 10)) 'Null' '' @() @{ Script = '_TSC_TIF_CloisterAccept'; When = 'OnEnd'; Props = @(@{ Name = 'Paper'; Object = (Fk $ID.Paper) }) })

# ---------------------------------------------------------------- the quest's Hellos (one topic)
$qHello = Write-BarkTopic $ID.QuestHello '_TSC_Cloister_Hello' $q 'Misc' 'Hello' 'HELO'
Write-Info $qHello $ID.HelloAway (Info-Text $ID.HelloAway @($helloAway) ($isTalia + (& $stage 'GreaterThanOrEqualTo' 10) + (& $stage 'LessThan' 40)))
Write-Info $qHello $ID.HelloDone (Info-Text $ID.HelloDone @($helloDone) ($isTalia + (& $stage '' 48)) (Fk $ID.HelloAway))

# ---------------------------------------------------------------- the hand-in (stage 40)
# "I've been to the monastery." -> "The Red Madness..." -> one of the two lines about her sister
# -> "I made the rubbing...". The sister lines set _TSC_SisterBeatDone as they BEGIN; from then on
# only the last choice is offered, also to a player who left the conversation half way.
Write-Text (Join-Path $tree ('Globals\_TSC_SisterBeatDone - {0:X6}_{1}.yaml' -f $ID.SisterBeat, $ESP)) "MutagenObjectType: GlobalShort`nFormKey: $(Fk $ID.SisterBeat)`nEditorID: _TSC_SisterBeatDone`nData: 0`n"
$beat = Fk $ID.SisterBeat
$at40 = $isTalia + (& $stage '' 40)
$inShop = Cond 'GetInCellConditionData' @("Cell: $fkShopCell") '' 1
$hasPieces = (Cond-PlayerHas (Fk $ID.Rubbing) 'GreaterThanOrEqualTo' 1) + (Cond-PlayerHas (Fk $ID.Tablet) 'GreaterThanOrEqualTo' 1)
$sisterProps = @(@{ Name = 'SisterBeatDone'; Object = $beat })
Write-Branch $ID.HandInBranch '_TSC_Cloister_HandIn' $q $ID.HandInTopic
Write-Info (Write-PlayerTopic $ID.HandInTopic '_TSC_Cloister_HandInTopic' $handInPrompt $ID.HandInBranch $q) $ID.HandInInfo (Info-Text $ID.HandInInfo $handInLines ($at40 + $inShop + $hasPieces) 'Null' '' @($ID.MadnessTopic))
Write-Info (Write-PlayerTopic $ID.MadnessTopic '_TSC_Cloister_MadnessTopic' $madnessPrompt $ID.HandInBranch $q) $ID.MadnessInfo (Info-Text $ID.MadnessInfo $madnessLines $at40 'Null' '' @($ID.SisterYesTopic, $ID.SisterNoTopic, $ID.PiecesTopic))
Write-Info (Write-PlayerTopic $ID.SisterYesTopic '_TSC_Cloister_SisterFoundTopic' $sisterYesPrompt $ID.HandInBranch $q) $ID.SisterYesInfo (Info-Text $ID.SisterYesInfo $sisterYesLines ($at40 + (Cond-Global $beat 0) + (Cond-PlayerHas (Fk $ID.Letter) 'GreaterThanOrEqualTo' 1)) 'Null' '' @($ID.PiecesTopic) @{ Script = '_TSC_TIF_CloisterSister'; When = 'OnBegin'; Props = @(@{ Name = 'Letter'; Object = (Fk $ID.Letter) }) + $sisterProps })
Write-Info (Write-PlayerTopic $ID.SisterNoTopic '_TSC_Cloister_SisterNotFoundTopic' $sisterNoPrompt $ID.HandInBranch $q) $ID.SisterNoInfo (Info-Text $ID.SisterNoInfo $sisterNoLines ($at40 + (Cond-Global $beat 0) + (Cond-PlayerHas (Fk $ID.Letter) '' 0)) 'Null' '' @($ID.PiecesTopic) @{ Script = '_TSC_TIF_CloisterSister'; When = 'OnBegin'; Props = $sisterProps })
Write-Info (Write-PlayerTopic $ID.PiecesTopic '_TSC_Cloister_PiecesTopic' $piecesPrompt $ID.HandInBranch $q) $ID.PiecesInfo (Info-Text $ID.PiecesInfo $piecesLines ($at40 + (Cond-Global $beat 1) + $hasPieces) 'Null' '' @() @{ Script = '_TSC_TIF_CloisterHandIn'; When = 'OnEnd'; Props = @(@{ Name = 'Rubbing'; Object = (Fk $ID.Rubbing) }, @{ Name = 'Tablet'; Object = (Fk $ID.Tablet) }) })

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
Write-Text (Join-Path $tree ('Books\_TSC_UnsentLetter - {0:X6}_{1}.yaml' -f $ID.Letter, $ESP)) $letter

# Dal'Ran's Note itself: EAM's record whole, plus the script that tells the quest it was read.
foreach ($m in (Get-ChildItem (Join-Path $repo 'reference\mods') -Directory | Where-Object { $_.Name -ne 'EAM' })) {
  if (Get-ChildItem -LiteralPath $m.FullName -Recurse -Filter "*0BA76D_$EAM*" -ErrorAction SilentlyContinue) { throw "$($m.Name) also carries Dal'Ran's Note" }
}
$note = Sub $noteSrc '^(EditorID: _00E_Notizblatt_EAMdocksnote\n)' "`$1VirtualMachineAdapter:`n  Scripts:`n  - Name: _TSC_DalRanNote`n    Properties:`n    - MutagenObjectType: ScriptObjectProperty`n      Name: CloisterQuest`n      Object: $tsc`n"
if (($note -replace '(?ms)^VirtualMachineAdapter:\n.*?(?=^ObjectBounds:)', '') -ne $noteSrc) { throw "the override changes more of Dal'Ran's Note than its script" }
Write-Text (Join-Path $tree "Books\_00E_Notizblatt_EAMdocksnote - 0BA76D_$EAM.yaml") $note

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
Temporary:
- MutagenObjectType: PlacedObject
  FormKey: $(Fk $ID.LetterRef)
  Base: $(Fk $ID.Letter)
  Placement:
    Position: $(F $lx), $(F $ly), $(F ($lz + 0.8))
    Rotation: 0, 0, 0.6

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
"quest $tsc; objective 10 points at EAM's map marker $fkMonastery"
"wall activator $(Fk $ID.WallRef) over 08C8BC at ($($wall.Pos)), scale $WALLSCALE"
"tablet $(Fk $ID.TabletRef) at ($(F $tx), $(F $ty), $(F $tz)): $(F $noteDist) from the Ancient Note, $(F ([Math]::Sqrt([Math]::Pow($lostOne.X - $tx, 2) + [Math]::Pow($lostOne.Y - $ty, 2)))) from the Ancient Lost One"
"letter $(Fk $ID.LetterRef) at ($(F $lx), $(F $ly), $(F ($lz + 0.8))), beside the corpse at ($($corpse.Pos))"
"reward tomes: $(($rewards | ForEach-Object { "$($_.Prompt) $($_.Tome)" }) -join '  ')"
