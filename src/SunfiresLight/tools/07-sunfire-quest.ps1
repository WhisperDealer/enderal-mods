#requires -Version 5.1
<#
.SYNOPSIS
  The quest "The Sunfire's Light" (WD-118), first part: the quest record and the dialogue that
  starts it. Run AFTER 02-sunwright-npc.ps1, whose barter records are the templates here.

.DESCRIPTION
  RECORDS (block A40-BFF):
    000A47 QUST  _SFL_SunfiresLight   StartGameEnabled, so it runs unseen from the start. Its
                                      journal entry appears with stage 10. Alias 0 "Sunfire" is
                                      the crystal ref A50, the target of objective 10.
    000A48 DLBR  _SFL_Sunfire_Ask
    000A49 DIAL  _SFL_Sunfire_AskTopic  "What are you working on? That device on the table looks ancient."
    000A4A INFO  his answer, which links to the two story choices below
    000A6B-000A6E  "I heard the story." / "No, I can't say I have." (topic + info each)
    000A6F-000A74  "You're studying the Sunwheel?" -> "Why would you want to recreate that?" -> "How so?"
    000A4B DIAL  _SFL_Sunfire_AcceptTopic  "I'll bring you a sample."
    000A4C INFO  its end fragment `_SFL_TIF_SunfireAccept` gives the lantern and sets stage 10
  (A4D/A4E, the old refusal, are retired; leaving the conversation is the refusal.)

  The topic shows only on Adrian, once MQ06 has reached stage 52 (the player is inducted into the
  Holy Order) and he has introduced himself (`_SFL_AdrianIntroduced` = 1, set in 02), and only
  while this quest is below stage 10.

  THE SAMPLE. Accepting gives the player Adrian's empty lantern (fragment
  `_SFL_TIF_SunfireAccept`). One crystal at the Sunfire is an activator laid exactly over
  SureAI's crystal 1048E6 (same model, position and rotation, 3% larger), so it needs no guess
  about the terrain. Its script `_SFL_SunfireCrystal` swaps the lantern for the filled one and
  sets stage 20. The lantern is not required, so a player who lost it is not stuck.
    000D00 MISC  _SFL_SunfireLantern        the empty lantern (a copy of Lantern01 0318EC)
    000D01 MISC  _SFL_SunfireLanternFilled  the same lantern, holding the light
    000A4F ACTI  _SFL_SunfireCrystalAct
    000A50 REFR  the crystal, persistent, in Vyn's persistent cell 001D40, so that quest alias 0
                 can hold it and objective 10's marker sits on the crystal itself.
  THE HAND-IN. A second top-level branch, shown at stage 20:
    000A51 DLBR  _SFL_Sunfire_HandIn
    000A52 DIAL  _SFL_Sunfire_HandInTopic
    000A53 INFO  fragment `_SFL_TIF_SunfireHandIn` takes the lantern, sets stage 25 and starts
                 `_SFL_SunfireExperiment`, a second script on the quest
  THE EXPERIMENT (stage 25). Adrian works at the arcane enchanter (02-sunwright-npc.ps1). His
  package switches off at stage 25, so he steps back from the bench, walks to the miniature
  Sunfire on the reading table, and at stage 26 really casts a ritual spell at it (package
  `_SFL_SunwrightCastAtModel` in 02): the two-handed charge and release that the keyword
  RitualSpellEffect gives. Played idles (`IdleMagic_01`, `_00E_IdleCastMagicTwoHanded`,
  `IdleRitualStart`) did not look like a cast in game. Then the model lights up, stage 28
  follows, and he greets the player with "Remarkable!" (000A64 DIAL, 000A65 INFO).
    000C00 MGEF  _SFL_SunfireBindingME   000C01 SPEL  _SFL_SunfireBinding
    000A66 REFR  the spell's target, an XMarker inside the model
    000A56 REFR  the light, initially disabled: the real Sunfire's own light base
                 `_00E_GatesOfThalgardRed 063204`
    000A54 REFR  the Sunfire's sky beam at 1:14, enabled with the light (its enable parent).
                 A light alone lit the table and showed nothing over the model (seen in game).
    000A55 REFR  where he stands to cast, south of the table (XMarkerHeading)
  THE WALK is his travel package `_SFL_SunwrightWalkToTable` (02), on at stage 25. The script
  only waits for him to arrive, up to 30 seconds, then places him on the marker. Earlier
  versions drove him with PathToReference: from his old alcove it never returned (a navmesh
  island), and from the enchanter he sat back down at the bench and was then teleported. While
  it runs his activation is blocked ("This person is busy.", script `_SFL_AdrianBusy` on the
  NPC). At stage 28 the script has the player activate him, so his dialogue opens by itself,
  and his other topics are hidden from stage 25 to 29, leaving "Did it work?".
  THE REWARD (stage 28). "Did it work?" links to five choices, one per Master tome of Light
  Magic. Each gives that tome, adds the Master tomes to his merchant chest at once (a chest only
  rolls its lists when it restocks), and sets `_SFL_MasterStockChanceNone` to 0 so his shelf carries the
  Master tomes from the next restock, and sets stage 30 (fragment `_SFL_TIF_SunfireReward`).
    000A57 DLBR, 000A58 DIAL, 000A59 INFO   "Did it work?"
    000A5A-000A63                            five topic + info pairs, one per tome
  Stage 30 completes the quest and gives 300 experience (FS's side quests give 150 to 300).
  Objectives 20 and 28 point at Adrian through alias 1.

  NOT BUILT YET: the MQ14 deadline.

  The SEQ file lists every StartGameEnabled quest in the tree (A40 and A47 are this script's);
  this script rewrites it, as 08 and 09 do.

  Idempotent: rewrites its own files.
#>
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repo = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSCommandPath)))
$tree = Join-Path $repo 'src\SunfiresLight\SunfiresLightESP'
$enc  = New-Object System.Text.UTF8Encoding($false)
$ESP  = "Master Tomes - Sunfire's Light.esp"

function Read-Text([string]$p) { if (-not (Test-Path -LiteralPath $p)) { throw "missing: $p" }; ([IO.File]::ReadAllText($p)) -replace "`r`n", "`n" }
function Write-Text([string]$p, [string]$t) {
  $d = Split-Path -Parent $p; if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Force -Path $d | Out-Null }
  [IO.File]::WriteAllText($p, $t, $enc)
}
function Fk([int]$n) { '{0:X6}:{1}' -f $n, $ESP }
function Sub([string]$t, [string]$pattern, [string]$with, [int]$expect = 1) {
  $n = ([regex]::Matches($t, $pattern, 'Multiline')).Count
  if ($n -ne $expect) { throw "expected $expect match(es) of /$pattern/, found $n" }
  if ($with -match '\$(?![1-9])') { throw "replacement contains a literal '$': $with" }
  [regex]::Replace($t, $pattern, $with, 'Multiline')
}
function English([string]$s, [string]$indent) { "${indent}TargetLanguage: English`n${indent}Values:`n${indent}- Language: English`n${indent}  String: `"$s`"`n" }

$fkNpc = Fk 0xA00; $fkQuest = Fk 0xA47; $fkBranch = Fk 0xA48; $fkTopic = Fk 0xA49; $fkInfo = Fk 0xA4A
$MQ06 = '02EBA4:Skyrim.esm'
$ref = Join-Path $repo 'reference\base'
$fkLantern = Fk 0xD00; $fkFilled = Fk 0xD01; $fkCrystalAct = Fk 0xA4F; $fkCrystalRef = Fk 0xA50; $fkAdrianRef = Fk 0xA04
$fkBeam = Fk 0xA54; $fkStand = Fk 0xA55; $fkLight = Fk 0xA56; $fkMasterGlob = Fk 0xA08
foreach ($s in '_SFL_QF_SunfiresLight', '_SFL_TIF_SunfireAccept', '_SFL_TIF_SunfireHandIn', '_SFL_SunfireCrystal', '_SFL_SunfireExperiment', '_SFL_TIF_SunfireReward') {
  if (-not (Test-Path -LiteralPath (Join-Path $repo "src\SunfiresLight\Scripts\compiled\$s.pex"))) { throw "compile $s.psc first" }
}

# ---------------------------------------------------------------- text
$questName = "The Sunfire's Light"
$journal10 = "Magister Adrian Sunwright studies the Sunfire, the Pyrean device that has burned east of Thalgard since the Keeper Dal'Marak woke it. He believes its light is the key to Light Magic no Magister has yet written down, and I agreed to bring him a sample from the crystals that grow around it. He warned me that the place breeds Arcane Fever and that something lives among the crystals. There is no hurry."
$objective10 = "Fill the lantern at a crystal of the Sunfire, east of Thalgard (****)"
$journal20 = "I held Magister Sunwright's lantern to one of the crystals at the Sunfire, and it filled with a light that does not flicker. I should bring it back to him in the Sun Temple."
$objective20 = "Bring the lantern to Magister Sunwright"
$journal28 = "Magister Sunwright turned the Sunfire's light on the model in his workshop, and the model lit up. I should ask him whether that is what he hoped for."
$objective28 = "Speak to Magister Sunwright"
$journal30 = "I brought Magister Sunwright a sample of the Sunfire's light, and his experiment worked. He gave me a Master tome of Light Magic as thanks, and from now on he sells the others."
$resultPrompt = "Did it work?"
$resultLines = @(
  "It worked. Look at it. The model burns with the same light as the Sunfire itself, and it burns steadily."
  "That is what I could never prove. The light can be bound, and what can be bound can be written down. The Master tomes of Light Magic are no longer beyond me."
  "I will have them on my shelf from now on. But the first one is yours, my new friend, and it costs you nothing."
  "So. Which will it be?"
)
$rewardLines = @(
  "Then it is yours. Use it well. Come back when you want the others. And thank you."
)
$rewards = @(
  @{ Tome = '12E16E:Skyrim.esm'; Prompt = 'Boon (Rank VI).';             Edid = 'Boon' }
  @{ Tome = '12E179:Skyrim.esm'; Prompt = 'Life Absorption (Rank VI).';  Edid = 'LifeAbsorption' }
  @{ Tome = '12E171:Skyrim.esm'; Prompt = 'Flash Heal (Rank V).';        Edid = 'FlashHeal' }
  @{ Tome = '01F0DB:Enderal - Forgotten Stories.esm'; Prompt = 'Second Breath (Rank V).'; Edid = 'SecondBreath' }
  @{ Tome = '04623C:Skyrim.esm'; Prompt = 'Blessing of Life (Rank V).';  Edid = 'BlessingOfLife' }
)
$lanternName = "Sunwright's Lantern"
$filledName = "Lantern of Sunfire Light"
$crystalName = "Sunfire Crystal"
$crystalVerb = "Fill the lantern"
$handInPrompt = "I have your sample of the Sunfire's light."
$handInLines = @(
  "You have... Give it here. Carefully."
  "Look at it. Two thousand years, and it has not dimmed by a breath. Every text I own says this cannot be carried."
  "Now stand back. I have waited years to try this."
)
$askPrompt = "What are you working on? That device on the table looks ancient."
$askLines = @(
  "Huh, oh that? It is a project of mine, a replica of the Sunwheel but much, much smaller. Do you know the story of it?"
)
$everyoneAgrees = "Everyone agrees it was a catastrophe. Nobody asks what kind of light burns for two thousand years. I do."
$acceptPrompt = "I'll bring you a sample."
$acceptLines = @(
  "You would? Well, that would be most helpful."
  "Take this lantern. Hold it to one of the crystals and it will drink its fill."
  "But understand what I am asking. The air there breeds Arcane Fever with every breath, and something lives among the crystals."
  "Stronger people than you have not come back. Take ambrosia with you. If the fever doesn't get you, the Sunborn will."
)
# The chain from "What are you working on?" to the accept line (WD-124). Each step is a topic in
# the Ask branch that only the step before links to; the two story choices both lead on to
# "You're studying the Sunwheel?". There is no refusal: leaving the conversation is one, and
# the topic stays until stage 10.
$chain = @(
  @{ Topic = 0xA6B; Info = 0xA6C; Edid = '_SFL_Sunfire_StoryKnownTopic'; Prompt = "I heard the story."; Links = @(0xA6F)
     Lines = @($everyoneAgrees) }
  @{ Topic = 0xA6D; Info = 0xA6E; Edid = '_SFL_Sunfire_StoryTellTopic'; Prompt = "No, I can't say I have."; Links = @(0xA6F)
     Lines = @(
       "Hmm. Well, the short version is it's a Pyrean device, originally designed to restore fertility to barren lands."
       "In 6136 a Keeper named Dal'Marak woke it, hoping to make it suitable for a new settlement."
       "Instead it malfunctioned, and the land has been permanently contaminated and ruined ever since."
       $everyoneAgrees) }
  @{ Topic = 0xA6F; Info = 0xA70; Edid = '_SFL_Sunfire_StudyingTopic'; Prompt = "You're studying the Sunwheel?"; Links = @(0xA71)
     Lines = @("Yes! Well, actually the region is inaccessible, with Sunborn all over it. That little project there is a rough recreation of it.") }
  @{ Topic = 0xA71; Info = 0xA72; Edid = '_SFL_Sunfire_RecreateTopic'; Prompt = "Why would you want to recreate that? It caused a catastrophe in Thalgard."; Links = @(0xA73)
     Lines = @(
       "I'm not an idiot. My version is significantly smaller in scale."
       "But if I could get it working, even a smaller version like this one would be a gateway to true power in the light.") }
  @{ Topic = 0xA73; Info = 0xA74; Edid = '_SFL_Sunfire_HowSoTopic'; Prompt = "How so?"; Links = @(0xA4B)
     Lines = @(
       "The tomes on that shelf are everything the Order lets me sell."
       "They serve the Order well, but my studies suggest that more powerful tomes of Light Magic could be possible with the right source."
       "Dal'Marak's Sunwheel still burns there, and the crystals around it have drunk its light for two thousand years."
       "If I could get a sample of that light, I could finish work no Magister has attempted.") }
)

# ---------------------------------------------------------------- quest
$quest = @"
FormKey: $fkQuest
EditorID: _SFL_SunfiresLight
VirtualMachineAdapter:
  Scripts:
  - Name: _SFL_QF_SunfiresLight
  - Name: _SFL_SunfireExperiment
    Properties:
    - MutagenObjectType: ScriptObjectProperty
      Name: AdrianRef
      Object: $fkAdrianRef
    - MutagenObjectType: ScriptObjectProperty
      Name: MiniLight
      Object: $fkLight
    - MutagenObjectType: ScriptObjectProperty
      Name: StandMarker
      Object: $fkStand
  FileName: _SFL_QF_SunfiresLight
  Fragments:
  - Stage: 10
    Unknown2: 1
    ScriptName: _SFL_QF_SunfiresLight
    FragmentName: Fragment_0
  - Stage: 20
    Unknown2: 1
    ScriptName: _SFL_QF_SunfiresLight
    FragmentName: Fragment_1
  - Stage: 25
    Unknown2: 1
    ScriptName: _SFL_QF_SunfiresLight
    FragmentName: Fragment_3
  - Stage: 28
    Unknown2: 1
    ScriptName: _SFL_QF_SunfiresLight
    FragmentName: Fragment_4
  - Stage: 30
    Unknown2: 1
    ScriptName: _SFL_QF_SunfiresLight
    FragmentName: Fragment_2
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
$(English $journal20 '      ')- Index: 25
- Index: 26
- Index: 28
  LogEntries:
  - Flags: []
    Entry:
$(English $journal28 '      ')- Index: 30
  LogEntries:
  - Flags:
    - CompleteQuest
    Entry:
$(English $journal30 '      ')Objectives:
- Index: 10
  Flags: []
  DisplayText:
$(English $objective10 '    ')  Targets:
  - {}
- Index: 20
  Flags: []
  DisplayText:
$(English $objective20 '    ')  Targets:
  - AliasID: 1
- Index: 28
  Flags: []
  DisplayText:
$(English $objective28 '    ')  Targets:
  - AliasID: 1
NextAliasID: 2
Aliases:
- Name: Sunfire
  Flags:
  - AllowDisabled
  ForcedReference: $fkCrystalRef
  VoiceTypes: Null
- ID: 1
  Name: Adrian
  Flags:
  - AllowDisabled
  ForcedReference: $fkAdrianRef
  VoiceTypes: Null

"@ -replace "`r`n", "`n"
Write-Text (Join-Path $tree "Quests\_SFL_SunfiresLight - 000A47_$ESP.yaml") ($quest.TrimEnd("`n") + "`n")

# ---------------------------------------------------------------- branch, topic, info (from the barter records)
$branch = Read-Text (Join-Path $tree "DialogBranches\_SFL_Sunwright_Barter - 000A41_$ESP.yaml")
$branch = Sub $branch '^FormKey: 000A41:' 'FormKey: 000A48:'
$branch = Sub $branch '^EditorID: _SFL_Sunwright_Barter$' 'EditorID: _SFL_Sunfire_Ask'
$branch = Sub $branch '^Quest: 000A40:' 'Quest: 000A47:'
$branch = Sub $branch '^StartingTopic: 000A42:' 'StartingTopic: 000A49:'
Write-Text (Join-Path $tree "DialogBranches\_SFL_Sunfire_Ask - 000A48_$ESP.yaml") $branch

$srcDir = Join-Path $tree "DialogTopics\_SFL_Sunwright_BarterTopic - 000A42_$ESP"
$topic = Read-Text (Join-Path $srcDir 'RecordData.yaml')
$topic = Sub $topic '^FormKey: 000A42:' 'FormKey: 000A49:'
$topic = Sub $topic '^EditorID: _SFL_Sunwright_BarterTopic$' 'EditorID: _SFL_Sunfire_AskTopic'
$topic = Sub $topic '^Branch: 000A41:' 'Branch: 000A48:'
$topic = Sub $topic '^Quest: 000A40:' 'Quest: 000A47:'
$topic = Sub $topic '^    String: What do you have for sale\?$' "    String: `"$askPrompt`""
$dir = Join-Path $tree "DialogTopics\_SFL_Sunfire_AskTopic - 000A49_$ESP"
Write-Text (Join-Path $dir 'RecordData.yaml') $topic

$info = Read-Text (Join-Path $srcDir "Responses\000A43_$ESP.yaml")
$info = Sub $info '^FormKey: 000A43:' 'FormKey: 000A4A:'
function Responses-Block([string[]]$lines) {
  $resp = "Responses:`n"; $num = 0
  foreach ($line in $lines) {
    $num++
    $resp += "- EmotionValue: 50`n  ResponseNumber: $num`n  Unknown2: 0x000000`n  Flags:`n  - UseEmotionAnimation`n  Unknown3: 0x000000`n  Text:`n$(English $line '    ')  ScriptNotes: ''`n  Edits: ''`n"
  }
  $resp
}
$barterInfo = $info
$info = Sub $info '(?s)^VirtualMachineAdapter:\n.*?(?=^Flags:)' ''
$info = Sub $info '^(FavorLevel: None\n)' "`$1LinkTo:`n- $(Fk 0xA6B)`n- $(Fk 0xA6D)`n"
$info = Sub $info '(?s)^Responses:\n.*?(?=^Conditions:)' (Responses-Block $askLines)
$cond = @"
Conditions:
- MutagenObjectType: ConditionFloat
  Data:
    MutagenObjectType: GetIsIDConditionData
    Object: $fkNpc
  ComparisonValue: 1
- MutagenObjectType: ConditionFloat
  CompareOperator: GreaterThanOrEqualTo
  Flags:
  - OR
  Data:
    MutagenObjectType: GetStageConditionData
    Quest: $MQ06
  ComparisonValue: 52
- MutagenObjectType: ConditionFloat
  Data:
    MutagenObjectType: GetGlobalValueConditionData
    Global: $(Fk 0xA0D)
  ComparisonValue: 1
- MutagenObjectType: ConditionFloat
  Data:
    MutagenObjectType: GetGlobalValueConditionData
    Global: $(Fk 0xA0C)
  ComparisonValue: 1
- MutagenObjectType: ConditionFloat
  CompareOperator: LessThan
  Data:
    MutagenObjectType: GetStageConditionData
    Quest: $fkQuest
  ComparisonValue: 10

"@ -replace "`r`n", "`n"
$info = Sub $info '(?s)^Conditions:\n.*\z' ($cond.TrimEnd("`n") + "`n")
Write-Text (Join-Path $dir "Responses\000A4A_$ESP.yaml") $info

# The chain and the accept line: topics in the same branch that only the line before links to.
# Accepting runs the fragment. The old refusal (A4D/A4E) is gone; remove its files from earlier runs.
$stale = Join-Path $tree "DialogTopics\_SFL_Sunfire_RejectTopic - 000A4D_$ESP"
if (Test-Path -LiteralPath $stale) { Remove-Item -LiteralPath $stale -Recurse -Force }
$choices = @($chain) + @(@{ Topic = 0xA4B; Info = 0xA4C; Edid = '_SFL_Sunfire_AcceptTopic'; Prompt = $acceptPrompt; Lines = $acceptLines; Starts = $true; Links = @() })
if ($choices.Count -ne 6) { throw "expected 6 linked steps, found $($choices.Count)" }
foreach ($c in $choices) {
  if (-not $c.ContainsKey('Starts')) { $c.Starts = $false }
  $ct = Sub $topic '^FormKey: 000A49:' ('FormKey: {0:X6}:' -f $c.Topic)
  $ct = Sub $ct '^EditorID: _SFL_Sunfire_AskTopic$' "EditorID: $($c.Edid)"
  $ct = Sub $ct '^    String: .*$' "    String: `"$($c.Prompt)`""
  $cdir = Join-Path $tree ('DialogTopics\{0} - {1:X6}_{2}' -f $c.Edid, $c.Topic, $ESP)
  Write-Text (Join-Path $cdir 'RecordData.yaml') $ct
  $ci = Sub $barterInfo '^FormKey: 000A4A:' ('FormKey: {0:X6}:' -f $c.Info)
  if ($c.Starts) {
    $ci = Sub $ci '_SFL_TIF_SunwrightBarter' '_SFL_TIF_SunfireAccept' 3
    $ci = Sub $ci '^(  - Name: _SFL_TIF_SunfireAccept\n)' "`$1    Properties:`n    - MutagenObjectType: ScriptObjectProperty`n      Name: EmptyLantern`n      Object: $fkLantern`n"
  } else { $ci = Sub $ci '(?s)^VirtualMachineAdapter:\n.*?(?=^Flags:)' '' }
  if ($c.Links.Count) { $ci = Sub $ci '^(FavorLevel: None\n)' ("`$1LinkTo:`n" + (($c.Links | ForEach-Object { "- $(Fk $_)`n" }) -join '')) }
  $ci = Sub $ci '(?s)^Responses:\n.*?(?=^Conditions:)' (Responses-Block $c.Lines)
  $ci = Sub $ci '(?s)^Conditions:\n.*\z' "Conditions:`n- MutagenObjectType: ConditionFloat`n  Data:`n    MutagenObjectType: GetIsIDConditionData`n    Object: $fkNpc`n  ComparisonValue: 1`n"
  Write-Text (Join-Path $cdir ('Responses\{0:X6}_{1}.yaml' -f $c.Info, $ESP)) $ci
}

# ---------------------------------------------------------------- the lantern, empty and filled
$lanternSrc = Read-Text (Join-Path $ref 'Skyrim\MiscItems\Lantern01 - 0318EC_Skyrim.esm.yaml')
foreach ($it in @(@{ Fk = $fkLantern; Id = 0xD00; Edid = '_SFL_SunfireLantern'; Name = $lanternName }, @{ Fk = $fkFilled; Id = 0xD01; Edid = '_SFL_SunfireLanternFilled'; Name = $filledName })) {
  $mi = Sub $lanternSrc '^FormKey: 0318EC:Skyrim\.esm$' "FormKey: $($it.Fk)"
  $mi = Sub $mi '^EditorID: Lantern01$' "EditorID: $($it.Edid)"
  $mi = Sub $mi '^Version2: \d+\n' ''
  $mi = Sub $mi '(?s)^Name:\n(?:  [^\n]*\n)*' "Name:`n$(English $it.Name '  ')"
  $mi = Sub $mi '^Value: \d+$' 'Value: 0'
  Write-Text (Join-Path $tree ('MiscItems\{0} - {1:X6}_{2}.yaml' -f $it.Edid, $it.Id, $ESP)) $mi
}

# ---------------------------------------------------------------- the crystal at the Sunfire
$crystalBase = Read-Text (Join-Path $ref 'Skyrim\Statics\_00E_CrystalGreen_04 - 085A56_Skyrim.esm.yaml')
$cb = [regex]::Match($crystalBase, '(?m)^ObjectBounds:\n  First: [^\n]+\n  Second: [^\n]+\n'); $cmod = [regex]::Match($crystalBase, '(?m)^Model:\n  File: [^\n]+\n  Data: [^\n]+\n')
if (-not $cb.Success -or -not $cmod.Success) { throw '_00E_CrystalGreen_04 changed shape' }
$acti = @"
FormKey: $fkCrystalAct
EditorID: _SFL_SunfireCrystalAct
VirtualMachineAdapter:
  Scripts:
  - Name: _SFL_SunfireCrystal
    Properties:
    - MutagenObjectType: ScriptObjectProperty
      Name: EmptyLantern
      Object: $fkLantern
    - MutagenObjectType: ScriptObjectProperty
      Name: FilledLantern
      Object: $fkFilled
    - MutagenObjectType: ScriptObjectProperty
      Name: SunfireQuest
      Object: $fkQuest
$($cb.Value)Name:
$(English $crystalName '  ')$($cmod.Value)MarkerColor: '#00CC4C33'
ActivateTextOverride:
$(English $crystalVerb '  ')Flags: []

"@ -replace "`r`n", "`n"
Write-Text (Join-Path $tree "Activators\_SFL_SunfireCrystalAct - 000A4F_$ESP.yaml") ($acti.TrimEnd("`n") + "`n")

$VYN = 'Worldspaces\Vyn - 001D3C_Skyrim.esm'; $CELLDIR = '0, 0\1, 1\M - 001E1A_Skyrim.esm'
foreach ($m in (Get-ChildItem (Join-Path $repo 'reference\mods') -Directory)) {
  if (Get-ChildItem $m.FullName -Recurse -Directory -Filter '*001E1A_Skyrim.esm' -ErrorAction SilentlyContinue) { throw "$($m.Name) overrides cell 001E1A: build the cell header from it" }
}
if (Test-Path -LiteralPath (Join-Path $ref "EnderalFS\$VYN\$CELLDIR")) { throw 'FS now overrides cell 001E1A' }
# The crystal is PERSISTENT, because a quest alias can only hold a persistent ref, and a persistent
# exterior ref lives in the worldspace's persistent cell (TopCell 001D40). So the override is the
# Vyn WRLD from FS with that cell's header and this one ref; SureAI's 700-odd persistent refs are
# independent records and are not re-listed. No exterior cell is overridden any more.
$fsVyn = Read-Text (Join-Path $ref "EnderalFS\$VYN\RecordData.yaml")
$cut = $fsVyn.IndexOf("`n  Persistent:`n"); if ($cut -lt 0 -or $fsVyn.Substring(0, $cut) -notmatch 'TopCell:\n  FormKey: 001D40:Skyrim\.esm') { throw 'Vyn WRLD layout changed' }
if (-not $fsVyn.EndsWith("`n  MajorFlags:`n  - Persistent`n")) { throw 'Vyn TopCell no longer ends in its MajorFlags' }
$stale = Join-Path $tree "$VYN\0, 0"; if (Test-Path -LiteralPath $stale) { Remove-Item -LiteralPath $stale -Recurse -Force }
$cellSrc = Read-Text (Join-Path $ref "Skyrim\$VYN\$CELLDIR\RecordData.yaml")
$hm = [regex]::Match($cellSrc, '(?m)^(Landscape|NavigationMeshes|Persistent|Temporary):'); if (-not $hm.Success) { throw 'cell 001E1A has no child data' }
$sm = [regex]::Match($cellSrc, '(?m)^- MutagenObjectType: PlacedObject\n  FormKey: 1048E6:Skyrim\.esm\n  Base: 085A56:Skyrim\.esm\n  Scale: ([^\n]+)\n  Placement:\n    Position: ([^\n]+)\n    Rotation: ([^\n]+)\n')
if (-not $sm.Success) { throw 'SureAI crystal 1048E6 not found or changed shape' }
$inv = [Globalization.CultureInfo]::InvariantCulture
$scale = ([double]::Parse($sm.Groups[1].Value, $inv) * 1.03).ToString('0.####', $inv)
$crystalRef = "  Persistent:`n  - MutagenObjectType: PlacedObject`n    FormKey: $fkCrystalRef`n    MajorRecordFlagsRaw: 1024`n    SkyrimMajorRecordFlags:`n    - 0x400`n    Base: $fkCrystalAct`n    Scale: $scale`n    Placement:`n      Position: $($sm.Groups[2].Value)`n      Rotation: $($sm.Groups[3].Value)`n    MajorFlags:`n    - Persistent`n"
Write-Text (Join-Path $tree "$VYN\RecordData.yaml") ($fsVyn.Substring(0, $cut + 1) + $crystalRef + "  MajorFlags:`n  - Persistent`n")

# ---------------------------------------------------------------- the hand-in
$hb = Sub $branch '^FormKey: 000A48:' 'FormKey: 000A51:'
$hb = Sub $hb '^EditorID: _SFL_Sunfire_Ask$' 'EditorID: _SFL_Sunfire_HandIn'
$hb = Sub $hb '^StartingTopic: 000A49:' 'StartingTopic: 000A52:'
Write-Text (Join-Path $tree "DialogBranches\_SFL_Sunfire_HandIn - 000A51_$ESP.yaml") $hb
$ht = Sub $topic '^FormKey: 000A49:' 'FormKey: 000A52:'
$ht = Sub $ht '^EditorID: _SFL_Sunfire_AskTopic$' 'EditorID: _SFL_Sunfire_HandInTopic'
$ht = Sub $ht '^Branch: 000A48:' 'Branch: 000A51:'
$ht = Sub $ht '^    String: .*$' "    String: `"$handInPrompt`""
$hdir = Join-Path $tree "DialogTopics\_SFL_Sunfire_HandInTopic - 000A52_$ESP"
Write-Text (Join-Path $hdir 'RecordData.yaml') $ht
$hi = Sub $barterInfo '^FormKey: 000A4A:' 'FormKey: 000A53:'
$hi = Sub $hi '_SFL_TIF_SunwrightBarter' '_SFL_TIF_SunfireHandIn' 3
$hi = Sub $hi '^(  - Name: _SFL_TIF_SunfireHandIn\n)' "`$1    Properties:`n    - MutagenObjectType: ScriptObjectProperty`n      Name: FilledLantern`n      Object: $fkFilled`n"
$hi = Sub $hi '(?s)^Responses:\n.*?(?=^Conditions:)' (Responses-Block $handInLines)
$hi = Sub $hi '(?s)^Conditions:\n.*\z' "Conditions:`n- MutagenObjectType: ConditionFloat`n  Data:`n    MutagenObjectType: GetIsIDConditionData`n    Object: $fkNpc`n  ComparisonValue: 1`n- MutagenObjectType: ConditionFloat`n  Data:`n    MutagenObjectType: GetStageConditionData`n    Quest: $fkQuest`n  ComparisonValue: 20`n"
Write-Text (Join-Path $hdir "Responses\000A53_$ESP.yaml") $hi

# ---------------------------------------------------------------- "Did it work?" and the five tomes
function Linked-Topic([int]$topicId, [int]$infoId, [string]$edid, [string]$prompt, [string]$infoText) {
  $lt = Sub $topic '^FormKey: 000A49:' ('FormKey: {0:X6}:' -f $topicId)
  $lt = Sub $lt '^EditorID: _SFL_Sunfire_AskTopic$' "EditorID: $edid"
  $lt = Sub $lt '^Branch: 000A48:' 'Branch: 000A57:'
  $lt = Sub $lt '^    String: .*$' "    String: `"$prompt`""
  $ldir = Join-Path $tree ('DialogTopics\{0} - {1:X6}_{2}' -f $edid, $topicId, $ESP)
  Write-Text (Join-Path $ldir 'RecordData.yaml') $lt
  Write-Text (Join-Path $ldir ('Responses\{0:X6}_{1}.yaml' -f $infoId, $ESP)) $infoText
}
function Stage-Cond([int]$stage) { "Conditions:`n- MutagenObjectType: ConditionFloat`n  Data:`n    MutagenObjectType: GetIsIDConditionData`n    Object: $fkNpc`n  ComparisonValue: 1`n- MutagenObjectType: ConditionFloat`n  Data:`n    MutagenObjectType: GetStageConditionData`n    Quest: $fkQuest`n  ComparisonValue: $stage`n" }
$rb = Sub $branch '^FormKey: 000A48:' 'FormKey: 000A57:'
$rb = Sub $rb '^EditorID: _SFL_Sunfire_Ask$' 'EditorID: _SFL_Sunfire_Result'
$rb = Sub $rb '^StartingTopic: 000A49:' 'StartingTopic: 000A58:'
Write-Text (Join-Path $tree "DialogBranches\_SFL_Sunfire_Result - 000A57_$ESP.yaml") $rb
if ($rewards.Count -ne 5) { throw 'five Master tomes expected' }
$links = ''; for ($ri = 0; $ri -lt $rewards.Count; $ri++) { $links += "- $(Fk (0xA5A + 2 * $ri))`n" }
$ri0 = Sub $barterInfo '^FormKey: 000A4A:' 'FormKey: 000A59:'
$ri0 = Sub $ri0 '(?s)^VirtualMachineAdapter:\n.*?(?=^Flags:)' ''
$ri0 = Sub $ri0 '^(FavorLevel: None\n)' "`$1LinkTo:`n$links"
$ri0 = Sub $ri0 '(?s)^Responses:\n.*?(?=^Conditions:)' (Responses-Block $resultLines)
$ri0 = Sub $ri0 '(?s)^Conditions:\n.*\z' (Stage-Cond 28)
Linked-Topic 0xA58 0xA59 '_SFL_Sunfire_ResultTopic' $resultPrompt $ri0
for ($ri = 0; $ri -lt $rewards.Count; $ri++) {
  $rw = $rewards[$ri]
  if (-not (Get-ChildItem (Join-Path $ref 'Skyrim\Books'), (Join-Path $ref 'EnderalFS\Books') -Filter "* - $($rw.Tome.Substring(0, 6))_$($rw.Tome.Substring(7)).yaml")) { throw "no Book $($rw.Tome)" }
  $ci = Sub $barterInfo '^FormKey: 000A4A:' ('FormKey: {0:X6}:' -f (0xA5B + 2 * $ri))
  $ci = Sub $ci '_SFL_TIF_SunwrightBarter' '_SFL_TIF_SunfireReward' 3
  $ci = Sub $ci '^(  - Name: _SFL_TIF_SunfireReward\n)' "`$1    Properties:`n    - MutagenObjectType: ScriptObjectProperty`n      Name: MasterStockChanceNone`n      Object: $fkMasterGlob`n    - MutagenObjectType: ScriptObjectProperty`n      Name: MasterTomes`n      Object: $(Fk 0xA07)`n    - MutagenObjectType: ScriptObjectProperty`n      Name: MerchantChest`n      Object: $(Fk 0xA05)`n    - MutagenObjectType: ScriptObjectProperty`n      Name: Tome`n      Object: $($rw.Tome)`n"
  $ci = Sub $ci '(?s)^Responses:\n.*?(?=^Conditions:)' (Responses-Block $rewardLines)
  $ci = Sub $ci '(?s)^Conditions:\n.*\z' (Stage-Cond 28)
  Linked-Topic (0xA5A + 2 * $ri) (0xA5B + 2 * $ri) "_SFL_Sunfire_Reward$($rw.Edid)" $rw.Prompt $ci
}

# ---------------------------------------------------------------- the ritual spell he casts at the model
# What makes an NPC cast with both hands is the keyword RitualSpellEffect 0806E1 on the spell's
# effect, and only a real cast plays that animation: a UseMagic package (02, stage 26).
# The effect is SureAI's harmless scene effect _00E_MQ11a_DalGalarRitual 0EAD88 (Script archetype
# with no script, an empty projectile), dressed in the hand art, casting light and body effect of
# the Light Magic ritual TurnUndeadFFMassSelfArea 08C1AA. The spell is Dal'Galar's 0EAECD with a
# three-second charge.
$look = Read-Text (Join-Path $ref 'Skyrim\MagicEffects\TurnUndeadFFMassSelfArea - 08C1AA_Skyrim.esm.yaml')
$mgef = Read-Text (Join-Path $ref 'Skyrim\MagicEffects\_00E_MQ11a_DalGalarRitual - 0EAD88_Skyrim.esm.yaml')
if ($mgef -notmatch '(?m)^- 0806E1:Skyrim\.esm$' -or $mgef -match '(?m)^VirtualMachineAdapter:' -or $mgef -notmatch '(?m)^Projectile: 06F793:Skyrim\.esm$') { throw '_00E_MQ11a_DalGalarRitual is no longer a scriptless ritual effect with the empty projectile' }
$mgef = Sub $mgef '^FormKey: 0EAD88:Skyrim\.esm$' "FormKey: $(Fk 0xC00)"
$mgef = Sub $mgef '^EditorID: _00E_MQ11a_DalGalarRitual$' 'EditorID: _SFL_SunfireBindingME'
$mgef = [regex]::Replace($mgef, '(?m)^Version2: \d+\n', '')
$mgef = Sub $mgef '(?s)^Name:\n(?:  [^\n]*\n)*' "Name:`n$(English 'Sunfire Binding' '  ')"
$mgef = Sub $mgef '^MagicSkill: Destruction$' 'MagicSkill: Restoration'
foreach ($key in 'CastingArt', 'CastingLight', 'EquipAbility') {
  $lm = [regex]::Match($look, "(?m)^${key}: ([0-9A-F]{6}:Skyrim\.esm)$"); if (-not $lm.Success) { throw "TurnUndeadFFMassSelfArea has no $key" }
  $mgef = Sub $mgef "^${key}: [0-9A-F]{6}:Skyrim\.esm$" "${key}: $($lm.Groups[1].Value)"
}
Write-Text (Join-Path $tree "MagicEffects\_SFL_SunfireBindingME - 000C00_$ESP.yaml") $mgef
$spell = Read-Text (Join-Path $ref 'Skyrim\Spells\_00E_MQ11a_DalGalarRitualSpell - 0EAECD_Skyrim.esm.yaml')
$spell = Sub $spell '^FormKey: 0EAECD:Skyrim\.esm$' "FormKey: $(Fk 0xC01)"
$spell = Sub $spell '^EditorID: _00E_MQ11a_DalGalarRitualSpell$' 'EditorID: _SFL_SunfireBinding'
$spell = [regex]::Replace($spell, '(?m)^Version2: \d+\n', '')
$spell = Sub $spell '^ChargeTime: 6$' 'ChargeTime: 3'
$spell = Sub $spell '^- BaseEffect: 0EAD88:Skyrim\.esm$' "- BaseEffect: $(Fk 0xC00)"
Write-Text (Join-Path $tree "Spells\_SFL_SunfireBinding - 000C01_$ESP.yaml") $spell

# ---------------------------------------------------------------- "Remarkable!": his hello at stage 28
# When the script has the player activate him, he speaks a Hello before the menu opens. This one
# sits in the Sunfire quest (priority 50; GenericDialogue, whose Magister hellos he otherwise
# uses, has none), so it wins while its conditions hold. The topic has the shape of
# GenericDialogueHello 0727A6: no branch, no prompt, Category Misc, Subtype Hello.
$helloLine = "Remarkable!"
$hello = "FormKey: $(Fk 0xA64)`nEditorID: _SFL_Sunfire_ResultHello`nQuest: $fkQuest`nCategory: Misc`nSubtype: Hello`nSubtypeName: HELO`n"
$gh = Read-Text (Join-Path $ref 'Skyrim\DialogTopics\GenericDialogueHello - 0727A6_Skyrim.esm\RecordData.yaml')
if (($gh -replace '(?m)^(FormKey|EditorID|Version2|Quest): .*\n', '') -ne "Category: Misc`nSubtype: Hello`nSubtypeName: HELO`n") { throw 'GenericDialogueHello changed shape' }
$hdir2 = Join-Path $tree "DialogTopics\_SFL_Sunfire_ResultHello - 000A64_$ESP"
Write-Text (Join-Path $hdir2 'RecordData.yaml') $hello
$hinfo = Sub $barterInfo '^FormKey: 000A4A:' 'FormKey: 000A65:'
$hinfo = Sub $hinfo '(?s)^VirtualMachineAdapter:\n.*?(?=^Flags:)' ''
$hinfo = Sub $hinfo '(?s)^Responses:\n.*?(?=^Conditions:)' (Responses-Block @($helloLine))
$hinfo = Sub $hinfo '(?s)^Conditions:\n.*\z' (Stage-Cond 28)
Write-Text (Join-Path $hdir2 "Responses\000A65_$ESP.yaml") $hinfo

# ---------------------------------------------------------------- the reminder: his hello at stages 10-19
# Between accepting and filling the lantern nothing else he says refers to the quest (WD-124).
# Same shape as "Remarkable!"; his ordinary Hellos (02) exclude these stages.
$reminderLine = "Back so soon? The lantern stays empty until it has seen the Sunfire."
# A second info in the "Remarkable!" topic A64, not a topic of its own: one Hello topic per quest
# (a second one, A7F, crashed the game at load; A7F is retired).
$stale = Join-Path $tree "DialogTopics\_SFL_Sunfire_ReminderHello - 000A7F_$ESP"
if (Test-Path -LiteralPath $stale) { Remove-Item -LiteralPath $stale -Recurse -Force }
$rdir = $hdir2
$rinfo = Sub $barterInfo '^FormKey: 000A4A:' 'FormKey: 000A80:'
$rinfo = Sub $rinfo '^PreviousDialog: .*$' "PreviousDialog: $(Fk 0xA65)"
$rinfo = Sub $rinfo '(?s)^VirtualMachineAdapter:\n.*?(?=^Flags:)' ''
$rinfo = Sub $rinfo '(?s)^Responses:\n.*?(?=^Conditions:)' (Responses-Block @($reminderLine))
$rinfo = Sub $rinfo '(?s)^Conditions:\n.*\z' "Conditions:`n- MutagenObjectType: ConditionFloat`n  Data:`n    MutagenObjectType: GetIsIDConditionData`n    Object: $fkNpc`n  ComparisonValue: 1`n- MutagenObjectType: ConditionFloat`n  CompareOperator: GreaterThanOrEqualTo`n  Data:`n    MutagenObjectType: GetStageConditionData`n    Quest: $fkQuest`n  ComparisonValue: 10`n- MutagenObjectType: ConditionFloat`n  CompareOperator: LessThan`n  Data:`n    MutagenObjectType: GetStageConditionData`n    Quest: $fkQuest`n  ComparisonValue: 20`n"
Write-Text (Join-Path $rdir "Responses\000A80_$ESP.yaml") $rinfo

# ---------------------------------------------------------------- markers and the light, in the workshop
$shopPath = Join-Path $tree "Cells\8\4\_SFL_SunwrightWorkshop - 000800_$ESP\RecordData.yaml"
$shop = Read-Text $shopPath
foreach ($k in $fkBeam, $fkStand, $fkLight, (Fk 0xA66)) { $shop = [regex]::Replace($shop, "(?ms)^- MutagenObjectType: \w+\n  FormKey: $([regex]::Escape($k))\n.*?(?=^- MutagenObjectType: |^Temporary:)", '') }
# the miniature: refs 9B8-9D2 from 03-workshop-dressing.ps1
$mxs = @(); $mys = @(); $mzs = @()
foreach ($mm in [regex]::Matches($shop, '(?m)^  FormKey: 0009(B[89A-F]|C[0-9A-F]|D[0-2]):[^\n]*\n(?:  (?!FormKey)[^\n]*\n|    [^\n]*\n)*?    Position: ([^,]+), ([^,]+), ([^\n]+)\n')) { $mxs += [double]::Parse($mm.Groups[2].Value, $inv); $mys += [double]::Parse($mm.Groups[3].Value, $inv); $mzs += [double]::Parse($mm.Groups[4].Value, $inv) }
if ($mxs.Count -ne 27) { throw "expected the miniature's 27 refs, found $($mxs.Count)" }
$miniX = ($mxs | Measure-Object -Average).Average; $miniY = ($mys | Measure-Object -Average).Average; $miniTop = ($mzs | Measure-Object -Maximum).Maximum
$miniBase = ($mzs | Measure-Object -Minimum).Minimum
# The beam: the real Sunfire's sky beam FXDweCenterLightBeamObservatory 105D2C (ref 1048D4, scale
# 2.79, its origin about 1760 below the crystals), at the miniature's 1:14. It is switched on
# with the light, through its enable parent.
$sunCell = Read-Text (Join-Path $ref 'Skyrim\Worldspaces\Vyn - 001D3C_Skyrim.esm\0, 0\1, 1\M - 001E1A_Skyrim.esm\RecordData.yaml')
$bm = [regex]::Match($sunCell, '(?m)^  FormKey: 1048D4:Skyrim\.esm\n(?:  Version2: \d+\n)?  Base: 105D2C:Skyrim\.esm\n  Scale: ([^\n]+)\n  Placement:\n    Position: [^,]+, [^,]+, ([^\n]+)\n')
if (-not $bm.Success) { throw 'the Sunfire beam 1048D4 changed shape' }
$MINI = 14.0
$beamScale = [double]::Parse($bm.Groups[1].Value, $inv) / $MINI
$beamZ = $miniBase - ([double]::Parse($sm.Groups[2].Value.Split(',')[2], $inv) - [double]::Parse($bm.Groups[2].Value, $inv)) / $MINI
# Where he stands to cast: south of the table, 88 from the model's centre, facing it. The point
# must be surrounded by the ground navmesh that 06-navmesh.ps1 wrote.
$FLOOR = -8.0; $standX = $miniX; $standY = $miniY - 88
$nvt = [regex]::Match($shop, '(?s)\n    Vertices:\n(.*?)\n    Triangles:').Groups[1].Value
$nv = @([regex]::Matches($nvt, '(?m)^    - ([^,]+), ([^,]+), ([^\n]+)$') | ForEach-Object { ,@([double]::Parse($_.Groups[1].Value, $inv), [double]::Parse($_.Groups[2].Value, $inv), [double]::Parse($_.Groups[3].Value, $inv)) })
if ($nv.Count -lt 20) { throw 'the workshop has no navmesh: run 06-navmesh.ps1 first' }
# He and the floor 16 units to each side of him must lie on ground triangles. (Counting vertices
# near him only worked on the old 16-unit lattice; the mesh now has large triangles.)
$nt = @([regex]::Matches($shop, '(?m)^    - Vertices: (\d+), (\d+), (\d+)$') | ForEach-Object { ,@($nv[[int]$_.Groups[1].Value], $nv[[int]$_.Groups[2].Value], $nv[[int]$_.Groups[3].Value]) } | Where-Object { @($_ | Where-Object { [Math]::Abs($_[2] - $FLOOR) -gt 4 }).Count -eq 0 })
function On-Ground([double]$px, [double]$py) {
  foreach ($tv in $nt) {
    $signs = @(for ($k = 0; $k -lt 3; $k++) { $va = $tv[$k]; $vb = $tv[($k + 1) % 3]; ($vb[0] - $va[0]) * ($py - $va[1]) - ($vb[1] - $va[1]) * ($px - $va[0]) })
    if (@($signs | Where-Object { $_ -lt 0 }).Count -eq 0) { return $true }      # every triangle is counter-clockwise
  }
  $false
}
foreach ($off in @(0, 0), @(16, 0), @(-16, 0), @(0, 16), @(0, -16)) {
  if (-not (On-Ground ($standX + $off[0]) ($standY + $off[1]))) { throw "the stand point ($standX, $standY) is not surrounded by ground navmesh: nothing at offset $($off -join ', ')" }
}
function F([double]$v) { $v.ToString('0.####', $inv) }
$markers = @"
- MutagenObjectType: PlacedObject
  FormKey: $(Fk 0xA66)
  MajorRecordFlagsRaw: 1024
  EditorID: _SFL_MiniSunfireTarget
  SkyrimMajorRecordFlags:
  - 0x400
  Base: 00003B:Skyrim.esm
  Placement:
    Position: $(F $miniX), $(F $miniY), $(F (($miniBase + $miniTop) / 2))
  MajorFlags:
  - Persistent
- MutagenObjectType: PlacedObject
  FormKey: $fkStand
  MajorRecordFlagsRaw: 1024
  EditorID: _SFL_AdrianStandMarker
  SkyrimMajorRecordFlags:
  - 0x400
  Base: 000034:Skyrim.esm
  Placement:
    Position: $(F $standX), $(F $standY), $(F $FLOOR)
    Rotation: 0, 0, 0
  MajorFlags:
  - Persistent
- MutagenObjectType: PlacedObject
  FormKey: $fkBeam
  MajorRecordFlagsRaw: 1024
  EditorID: _SFL_MiniSunfireBeam
  SkyrimMajorRecordFlags:
  - 0x400
  Base: 105D2C:Skyrim.esm
  Scale: $(F $beamScale)
  EnableParent:
    Reference: $fkLight
  Placement:
    Position: $(F $miniX), $(F $miniY), $(F $beamZ)
  MajorFlags:
  - Persistent
- MutagenObjectType: PlacedObject
  FormKey: $fkLight
  MajorRecordFlagsRaw: 3072
  EditorID: _SFL_MiniSunfireLight
  SkyrimMajorRecordFlags:
  - 0x400
  - InitiallyDisabled
  Base: 063204:Skyrim.esm
  Radius: 420
  Placement:
    Position: $(F $miniX), $(F $miniY), $(F ($miniTop + 12))
  MajorFlags:
  - Persistent
  - InitiallyDisabled

"@ -replace "`r`n", "`n"
$si = $shop.IndexOf("`nTemporary:`n"); if ($si -lt 0) { throw 'no Temporary: in the workshop' }
Write-Text $shopPath ($shop.Insert($si + 1, $markers.TrimEnd("`n") + "`n"))

# ---------------------------------------------------------------- SEQ: every StartGameEnabled quest
# The SEQ file is shared by the whole plugin, so it lists EVERY StartGameEnabled quest in the tree,
# not just this script's two. Same scan as Write-Seq in The Writing on the Wall's tww-common.ps1.
$masters = ([regex]::Matches((Read-Text (Join-Path $tree 'RecordData.yaml')), '(?m)^  - Master: ')).Count
if ($masters -ne 2) { throw "expected 2 masters in the header (Skyrim, FS), found $masters" }
$seqIds = @(Get-ChildItem -LiteralPath (Join-Path $tree 'Quests') -Filter '*.yaml' |
  Where-Object { (Read-Text $_.FullName) -match '(?m)^- StartGameEnabled$' } |
  ForEach-Object { [Convert]::ToInt32([regex]::Match($_.Name, ' - ([0-9A-F]{6})_').Groups[1].Value, 16) } | Sort-Object)
foreach ($need in 0xA40, 0xA47) { if ($seqIds -notcontains $need) { throw ('quest {0:X3} is not StartGameEnabled in the tree, so the SEQ would leave it out' -f $need) } }
$bytes = @(); foreach ($id in $seqIds) { $bytes += [BitConverter]::GetBytes([uint32](($masters -shl 24) -bor $id)) }
[IO.File]::WriteAllBytes((Join-Path $repo "src\SunfiresLight\SEQ\$($ESP -replace '\.esp$', '.seq')"), [byte[]]$bytes)

"quest $fkQuest, branch $fkBranch, topic $fkTopic, info $fkInfo; SEQ lists $(($seqIds | ForEach-Object { '{0:X3}' -f $_ }) -join ', ') with plugin index $masters"
""; "PLAYER: $askPrompt"; foreach ($line in $askLines) { "ADRIAN: $line" }
foreach ($c in $choices) { ""; "PLAYER: $($c.Prompt)"; foreach ($line in $c.Lines) { "ADRIAN: $line" } }
""; "PLAYER: $handInPrompt"; foreach ($line in $handInLines) { "ADRIAN: $line" }
""; "ADRIAN: $helloLine"; "PLAYER: $resultPrompt"; foreach ($line in $resultLines) { "ADRIAN: $line" }
foreach ($rw in $rewards) { "PLAYER: $($rw.Prompt)" }; foreach ($line in $rewardLines) { "ADRIAN: $line" }
"miniature at ($(F $miniX), $(F $miniY)), z $(F $miniBase)..$(F $miniTop); beam scale $(F $beamScale) from z $(F $beamZ)"
"crystal $fkCrystalRef over 1048E6 at ($($sm.Groups[2].Value)), scale $scale"
