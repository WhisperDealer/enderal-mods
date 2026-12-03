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
    000A49 DIAL  _SFL_Sunfire_AskTopic  "I'm looking for more powerful Light Magic."
    000A4A INFO  his answer, which links to the two player choices below
    000A4B DIAL  _SFL_Sunfire_AcceptTopic  "I'll bring you your sample."
    000A4C INFO  its end fragment `_SFL_TIF_SunfireStart` sets stage 10
    000A4D DIAL  _SFL_Sunfire_RejectTopic  "That is too dangerous for me."
    000A4E INFO  nothing changes, so the player can ask again later

  The topic shows only on Adrian, once MQ06 has reached stage 52 (the player is inducted into the
  Holy Order), and only while this quest is below stage 10.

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
    000A53 INFO  fragment `_SFL_TIF_SunfireHandIn` takes the lantern and sets stage 30
  Stage 30 completes the quest and gives 300 experience (FS's side quests give 150 to 300).
  Objective 20 points at Adrian through alias 1.

  NOT BUILT YET: the Master tome unlock (WD-119) and the MQ14 deadline.

  The SEQ file lists both StartGameEnabled quests (A40 and A47); this script rewrites it.

  Idempotent: rewrites its own files.
#>
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repo = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSCommandPath)))
$tree = Join-Path $repo 'src\SunfiresLight\SunfiresLightESP'
$enc  = New-Object System.Text.UTF8Encoding($false)
$ESP  = "The Sunfire's Light.esp"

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
foreach ($s in '_SFL_QF_SunfiresLight', '_SFL_TIF_SunfireAccept', '_SFL_TIF_SunfireHandIn', '_SFL_SunfireCrystal') {
  if (-not (Test-Path -LiteralPath (Join-Path $repo "src\SunfiresLight\Scripts\compiled\$s.pex"))) { throw "compile $s.psc first" }
}

# ---------------------------------------------------------------- text
$questName = "The Sunfire's Light"
$journal10 = "Magister Adrian Sunwright studies the Sunfire, the Pyrean device that has burned east of Thalgard since the Keeper Dal'Marak woke it. He believes its light is the key to Light Magic no Magister has yet written down, and I agreed to bring him a sample from the crystals that grow around it. He warned me that the place breeds Arcane Fever and that something lives among the crystals. There is no hurry."
$objective10 = "Fill the lantern at a crystal of the Sunfire, east of Thalgard"
$journal20 = "I held Magister Sunwright's lantern to one of the crystals at the Sunfire, and it filled with a light that does not flicker. I should bring it back to him in the Sun Temple."
$objective20 = "Bring the lantern to Magister Sunwright"
$journal30 = "I brought Magister Sunwright a sample of the Sunfire's light. He means to write down what no Magister has written before, and promised I would be the first to read it."
$lanternName = "Sunwright's Lantern"
$filledName = "Lantern of Sunfire Light"
$crystalName = "Sunfire Crystal"
$crystalVerb = "Fill the lantern"
$handInPrompt = "I have your sample of the Sunfire's light."
$handInLines = @(
  "You have... Give it here. Carefully."
  "Look at it. Two thousand years, and it has not dimmed by a breath. Every text I own says this cannot be carried."
  "I have more work now than I have had in years. Whatever I write from this, you will read it first. You have my word."
  "And thank you. I did not expect to see you again."
)
$askPrompt = "I'm looking for more powerful Light Magic."
$askLines = @(
  "Powerful? The tomes on that shelf are everything the Order lets me sell. The rest has not been written yet."
  "What I lack is the source. I mean the Sunfire. The place east of Thalgard, not the curse. Dal'Marak's Sunwheel still burns there, and the crystals around it have drunk its light for two thousand years."
  "Bring me a sample of that light and I can finish work no Magister has attempted. You would be the first to read the result."
  "But understand what I am asking. The air there breeds Arcane Fever with every breath, and something lives among the crystals. Stronger people than you have not come back. So. Will you go?"
)
$acceptPrompt = "I'll bring you your sample."
$acceptLines = @(
  "Good. Take this lantern. Hold it to one of the crystals and it will drink its fill. Do not ask me how long I spent on it."
  "Go when you are ready, and not before. Take ambrosia with you, more than you think you need."
  "I would rather wait a year for that light than hear you died fetching it."
)
$rejectPrompt = "That is too dangerous for me."
$rejectLines = @(
  "Then you have more sense than most who walk through that door. The offer stands, should you change your mind."
)

# ---------------------------------------------------------------- quest
$quest = @"
FormKey: $fkQuest
EditorID: _SFL_SunfiresLight
VirtualMachineAdapter:
  Scripts:
  - Name: _SFL_QF_SunfiresLight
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
$(English $journal20 '      ')- Index: 30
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
$info = Sub $info '^(FavorLevel: None\n)' "`$1LinkTo:`n- $(Fk 0xA4B)`n- $(Fk 0xA4D)`n"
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
  Data:
    MutagenObjectType: GetStageConditionData
    Quest: $MQ06
  ComparisonValue: 52
- MutagenObjectType: ConditionFloat
  CompareOperator: LessThan
  Data:
    MutagenObjectType: GetStageConditionData
    Quest: $fkQuest
  ComparisonValue: 10

"@ -replace "`r`n", "`n"
$info = Sub $info '(?s)^Conditions:\n.*\z' ($cond.TrimEnd("`n") + "`n")
Write-Text (Join-Path $dir "Responses\000A4A_$ESP.yaml") $info

# The two choices: topics in the same branch that only the line above links to. Accepting runs
# the fragment; refusing changes nothing, so the player can ask again.
$choices = @(
  @{ Topic = 0xA4B; Info = 0xA4C; Edid = '_SFL_Sunfire_AcceptTopic'; Prompt = $acceptPrompt; Lines = $acceptLines; Starts = $true }
  @{ Topic = 0xA4D; Info = 0xA4E; Edid = '_SFL_Sunfire_RejectTopic'; Prompt = $rejectPrompt; Lines = $rejectLines; Starts = $false }
)
foreach ($c in $choices) {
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

# ---------------------------------------------------------------- SEQ: both StartGameEnabled quests
$masters = ([regex]::Matches((Read-Text (Join-Path $tree 'RecordData.yaml')), '(?m)^  - Master: ')).Count
if ($masters -ne 2) { throw "expected 2 masters in the header, found $masters" }
$bytes = @(); foreach ($id in 0xA40, 0xA47) { $bytes += [BitConverter]::GetBytes([uint32](($masters -shl 24) -bor $id)) }
[IO.File]::WriteAllBytes((Join-Path $repo "src\SunfiresLight\SEQ\$($ESP -replace '\.esp$', '.seq')"), [byte[]]$bytes)

"quest $fkQuest, branch $fkBranch, topic $fkTopic, info $fkInfo; SEQ lists A40 and A47"
""; "PLAYER: $askPrompt"; foreach ($line in $askLines) { "ADRIAN: $line" }
foreach ($c in $choices) { ""; "PLAYER: $($c.Prompt)"; foreach ($line in $c.Lines) { "ADRIAN: $line" } }
""; "PLAYER: $handInPrompt"; foreach ($line in $handInLines) { "ADRIAN: $line" }
"crystal $fkCrystalRef over 1048E6 at ($($sm.Groups[2].Value)), scale $scale"
