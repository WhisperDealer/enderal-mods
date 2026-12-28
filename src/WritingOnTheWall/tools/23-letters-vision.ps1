#requires -Version 5.1
<#
.SYNOPSIS
  The ninth vision of the monastery's last days: "Letters Home", upstairs in the Administration (EAMsmallhouse2 00C194).
  It starts when the player comes near the hearth. Run after 18, 19 and 22, and before 11.

.DESCRIPTION
  Before the outbreak: he writes to the families of the dead while she cooks, reads the letters out, and turns. The pages are blank.
  He kills her where her body lies (user, 2026-12-27), and goes down for more paper to where his own does.
  EAM's: the two bodies 03FCD6 (upstairs, an Apothecarius) and 03FCD4 (downstairs, a Mad Apothecarius), the four blank sheets and
  three inkwells on the table, the steaming pot, his overturned chair downstairs.
    two ghosts with the faces and clothes of those bodies; the woman's NPC gains a voice type, as 19 did for 03FCB5
    SureAI's writing chair (the kind that can talk sitting) at the table's end, and an invisible cooking pot, only while it lasts
    places swapped by two Globals; a trigger box that only wakes the quest script
#>
[CmdletBinding()] param()
. (Join-Path $PSScriptRoot 'tww-common.ps1')
$esc = [regex]::Escape($EAM)
foreach ($s in '_TWW_LettersVision', '_TWW_LettersTrigger') { if (-not (Test-Path (Join-Path $repo "src\WritingOnTheWall\Scripts\compiled\$s.pex"))) { throw "compile $s.psc first" } }

$LINES = @(
  @('Woman', 'The Abbot wants those sent before the storm closes the road.'),
  @('Man', '"To the wife of Joren Hale, in Duneville. Your husband came to us with the Red Madness. We could not save him. He felt no pain."'),
  @('Woman', 'He screamed for two days.'),
  @('Man', 'She need not know that. "To the miller, in Riverville. Your son was calm at the end. He spoke of you."'),
  @('Woman', "That's kind. Did he?"),
  @('Man', "He said he would open his father's throat. I left that out."),
  @('Man', '"To the parents of Apothecarius Brandt. A patient broke his restraints. Your daughter was... warm. She was so warm, all over my hands."'),
  @('Woman', "You told me you weren't there."),
  @('Man', 'The fourth is mine. "Dear brother. I died at the monastery this winter. It was quick. She was very brave about it."'),
  @('Woman', 'Who was?'),
  @('Woman', "These are blank. There's nothing on any of them."),
  @('Man', 'Yours will be the best of them.'),
  @('Man', "But I am out of paper. Wait here. I'll fetch some."))

# ---------------------------------------------------------------- the room, asserted
$cellFile = Join-Path $eamTree "Cells\6\5\EAMsmallhouse2 - 00C194_$EAM\RecordData.yaml"
Assert-NotOverridden '00C194' $EAM @('EAM')
$room = Read-Text $cellFile
foreach ($b in @(@('03FCD6', '03FCC6'), @('03FCD4', '02BFBC'))) {
  if ($room -notmatch "(?m)^  FormKey: $($b[0]):$esc\n(?:  [^\n]*\n)*?  Base: $($b[1]):$esc\n(?:  [^\n]*\n)*?  - StartsDead\n") { throw "the body $($b[0]) changed" }
}
if ($room -notmatch "(?m)^  FormKey: 01A344:$esc\n  Base: 0C84D9:Skyrim\.esm\n  Placement:\n    Position: 161\.23857, -942\.734, 256\n    Rotation: 0, -0, 5\.883189\n") { throw 'the table moved' }
if ($room -notmatch "(?m)^  FormKey: 01A360:$esc\n(?:  [^\n]*\n)*?    Position: 278\.94525, -620\.2676, ") { throw 'the pot moved' }

function Heading([double]$x, [double]$y, [double]$tx, [double]$ty) { $h = [Math]::Atan2($tx - $x, $ty - $y); if ($h -lt 0) { $h += 2 * [Math]::PI }; $h }
# The chair at the table's free west end, facing along it. SureAI keep it about 30 behind the edge (26 of theirs measured), and the end is 82 from the middle.
$ax = [Math]::Cos(5.883189); $ay = -[Math]::Sin(5.883189)
$chairX = 161.24 - 112 * $ax; $chairY = -942.73 - 112 * $ay
$chairPos = "$(F $chairX), $(F $chairY), 256"; $chairRot = "0, 0, $(F (Heading 0 0 $ax $ay))"
$sheetPos = "$(F ($chairX + 48 * $ax)), $(F ($chairY + 48 * $ay)), 320.55"
# the pot is 45 in front of the furniture's origin (14)
$stoveHead = 1.05
$stovePos = "$(F (278.95 - 45 * [Math]::Sin($stoveHead))), $(F (-620.27 - 45 * [Math]::Cos($stoveHead))), 256"
# where each stands: x, y, what they face, and the floor it is on
$SPOTS = @(
  @('WomanTable', $ID.LetWomanTable, 130, -806, 110, -960, 256),
  @('WomanBack', $ID.LetWomanBack, 173, -716, 145, -780, 256),   # the script moves these two to her body's hips
  @('ManKill', $ID.LetManKill, 145, -780, 173, -716, 256),
  @('ManDesk', $ID.LetManDesk, 60, -1130, 344, -1138, 0))   # the hall outside his office: the offices have no navmesh
$at = @{}
foreach ($s in $SPOTS) {
  $z = Navmesh-Height $cellFile $s[2] $s[3] $s[6]; if ($null -eq $z -or [Math]::Abs($z - $s[6]) -gt 20) { throw "the $($s[0]) marker is off its floor's navmesh ($z)" }
  $at[$s[0]] = @("$(F $s[2]), $(F $s[3]), $(F $z)", "0, 0, $(F (Heading $s[2] $s[3] $s[4] $s[5]))")
}

# ---------------------------------------------------------------- packages
foreach ($g in @(@('_TWW_LettersManPlace', $ID.LetManPlace), @('_TWW_LettersWomanPlace', $ID.LetWomanPlace))) { Write-Text (Path-Of 'Globals' $g[0] $g[1]) "MutagenObjectType: GlobalShort`nFormKey: $(Fk $g[1])`nEditorID: $($g[0])`nData: 0`n" }
$walk = Read-Text (Path-Of 'Packages' '_TWW_KitchenQMWait' $ID.KitWaitPackage)
foreach ($p in @(
    @('_TWW_LettersManKill', $ID.LetManKillPackage, $ID.LetManKill, $ID.LetManPlace, 1), @('_TWW_LettersManGo', $ID.LetManGoPackage, $ID.LetManDesk, $ID.LetManPlace, 2),
    @('_TWW_LettersWomanTable', $ID.LetWomanTablePackage, $ID.LetWomanTable, $ID.LetWomanPlace, 1), @('_TWW_LettersWomanBack', $ID.LetWomanBackPackage, $ID.LetWomanBack, $ID.LetWomanPlace, 2))) {
  $t = Sub $walk '^FormKey: .+$' "FormKey: $(Fk $p[1])"
  $t = Sub $t '^EditorID: .+$' "EditorID: $($p[0])"
  $t = Sub $t '^        Link: .+$' "        Link: $(Fk $p[2])"
  if ($p[0] -like '*Man[GK]*') { $t = Sub $t '^PreferredSpeed: Walk$' 'PreferredSpeed: FastWalk' }
  if ($p[0] -like '*ManKill') { $t = Sub $t '^- PreferredSpeed$' "- PreferredSpeed`n- WeaponDrawn" }
  $cut = $t.IndexOf("`nConditions:`n"); if ($cut -lt 0) { throw 'the travel package has no conditions' }
  Write-Text (Path-Of 'Packages' $p[0] $p[1]) ($t.Substring(0, $cut + 1) + "Conditions:`n" + (Cond-Global (Fk $p[3]) $p[4]))
}
# at the pot and in the chair: SureAI's furniture package, with a Global to condition it on
$use = Sub (Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Packages' '141D7B')) '^Version2: \d+\n' ''
if ($use -match '(?m)^Conditions:') { throw 'the furniture package has conditions' }
$use = $use.TrimEnd("`n") + "`nConditions:`n" + (Cond-Global (Fk $ID.LetManPlace) 0)
foreach ($p in @(@('_TWW_LettersManWrite', $ID.LetManWritePackage, $ID.LetChair, $ID.LetManPlace), @('_TWW_LettersWomanStir', $ID.LetWomanStirPackage, $ID.LetStove, $ID.LetWomanPlace))) {
  $t = Sub $use '^FormKey: .+$' "FormKey: $(Fk $p[1])"
  $t = Sub $t '^EditorID: .+$' "EditorID: $($p[0])"
  $t = Sub $t '^      Reference: .+$' "      Reference: $(Fk $p[2])"
  Write-Text (Path-Of 'Packages' $p[0] $p[1]) (Sub $t '^    Global: .+$' "    Global: $(Fk $p[3])")
}

# ---------------------------------------------------------------- the ghosts
Assert-NotOverridden '03FCC6' $EAM @('EAM'); Assert-NotOverridden '02BFBC' $EAM @('EAM')
$her = Read-Text (Find-Record $eamTree 'Npcs' '03FCC6'); $his = Read-Text (Find-Record $eamTree 'Npcs' '02BFBC')
if ($her -match '(?m)^(VirtualMachineAdapter|Voice|Template):' -or $her -notmatch '(?m)^  - Female$' -or $her -notmatch '(?m)^  Value: Apothecarius$') { throw 'the Apothecarius 03FCC6 is not as she was' }
if ($his -notmatch '(?m)^  Value: Mad Apothecarius$' -or $his -notmatch '(?m)^Template: 1357B7:Skyrim\.esm$' -or (Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Npcs' '1357B7')) -match '(?m)^  - Female$') { throw 'the Mad Apothecarius 02BFBC is not as he was' }
$voices = @{ Man = '07BBC6:Skyrim.esm'; Woman = '0D8F57:Skyrim.esm' }   # VT_Male_Brigand01, VT_Female_Apothecarius01
if ($his -notmatch "(?m)^Voice: $($voices.Man)$") { throw 'his voice type changed' }
Write-Text (Join-Path $tree ('Npcs\' + [IO.Path]::GetFileName((Find-Record $eamTree 'Npcs' '03FCC6')))) (Sub $her '^Race:' "Voice: $($voices.Woman)`nRace:")
$knife = '0028CD:Skyrim.esm'
$pattern = Read-Text (Path-Of 'Npcs' '_TWW_AbbotGhost' $ID.AbbGhost)
foreach ($n in @(
    @('_TWW_LettersMan', $ID.LetMan, '02BFBC', $his, $voices.Man, @($ID.LetManGoPackage, $ID.LetManKillPackage, $ID.LetManWritePackage)),
    @('_TWW_LettersWoman', $ID.LetWoman, '03FCC6', $her, $voices.Woman, @($ID.LetWomanBackPackage, $ID.LetWomanTablePackage, $ID.LetWomanStirPackage)))) {
  $t = Sub $pattern '^FormKey: .+$' "FormKey: $(Fk $n[1])"
  $t = Sub $t '^EditorID: .+$' "EditorID: $($n[0])"
  if ($n[3] -match '(?m)^  - Female$') { $t = Sub $t '^Configuration:$' "Configuration:`n  Flags:`n  - Female" } else { $t = Sub $t '^AIData:$' "Items:`n- Item:`n    Item: $knife`n    Count: 1`nAIData:" }
  $t = Sub $t '^Voice: .+$' "Voice: $($n[4])"
  $t = Sub $t '^Template: .+$' "Template: $($n[2]):$EAM"
  $t = Sub $t '^Race: .+$' ([regex]::Match($n[3], '(?m)^Race: .+$').Value)
  $t = Sub $t '^DefaultOutfit: .+$' ([regex]::Match($n[3], '(?m)^DefaultOutfit: .+$').Value)
  $t = Sub $t '^  Value: Abbot$' '  Value: Apothecarius'
  $t = Sub $t '^Packages:\n(?:- .+\n)+' ("Packages:`n" + (($n[5] | ForEach-Object { "- $(Fk $_)`n" }) -join ''))
  Write-Text (Path-Of 'Npcs' $n[0] $n[1]) $t
}
Write-Text (Path-Of 'FormLists' '_TWW_LettersVisionRefs' $ID.LetVisionRefs) "FormKey: $(Fk $ID.LetVisionRefs)`nEditorID: _TWW_LettersVisionRefs`nItems:`n- $(Fk $ID.LetManRef)`n- $(Fk $ID.LetWomanRef)`n"

# ---------------------------------------------------------------- the trigger
Write-Text (Path-Of 'Activators' '_TWW_LettersTrigAct' $ID.LetTrigAct) "FormKey: $(Fk $ID.LetTrigAct)`nEditorID: _TWW_LettersTrigAct`nVirtualMachineAdapter:`n  Scripts:`n  - Name: _TWW_LettersTrigger`n    Properties:`n    - MutagenObjectType: ScriptObjectProperty`n      Name: Vision`n      Object: $(Fk $ID.LetQuest)`nObjectBounds:`n  First: -260, -340, -80`n  Second: 260, 340, 80`nMarkerColor: '#00CC4C33'`nFlags: []`n"

# ---------------------------------------------------------------- the cell
foreach ($f in @(@('Furniture', '139DF8', '_00E_NobleWritingChair01LRTalkSitting'), @('Furniture', '10BFE3', 'CraftingCookingPotInvisible'), @('Books', '090440', '_00E_BlankPaper'))) {
  if ((Read-Text (Find-Record (Join-Path $ref 'Skyrim') $f[0] $f[1])) -notmatch "(?m)^EditorID: $($f[2])$") { throw "$($f[1]) is not $($f[2])" }
}
$refs = (Placed $ID.LetManRef '_TWW_LettersManREF' (Fk $ID.LetMan) $chairPos $chairRot $true $true) +
  (Placed $ID.LetWomanRef '_TWW_LettersWomanREF' (Fk $ID.LetWoman) $stovePos "0, 0, $(F $stoveHead)" $true $true) +
  (Placed $ID.LetChair '_TWW_LettersChair' '139DF8:Skyrim.esm' $chairPos $chairRot $true) +
  (Placed $ID.LetStove '_TWW_LettersStove' '10BFE3:Skyrim.esm' $stovePos "0, 0, $(F $stoveHead)" $true) +
  (Placed $ID.LetSheet '_TWW_LettersSheet' '090440:Skyrim.esm' $sheetPos $chairRot $true) +
  (Placed $ID.LetLookPages '_TWW_LettersLookPages' '000034:Skyrim.esm' '136, -927, 322' '') +
  (Placed $ID.LetLookPot '_TWW_LettersLookPot' '000034:Skyrim.esm' '279, -620, 305' '') +
  (Placed $ID.LetLookStairs '_TWW_LettersLookStairs' '000034:Skyrim.esm' '110, -100, 350' '')
foreach ($s in $SPOTS) { $refs += Placed $s[1] "_TWW_Letters$($s[0])" '000034:Skyrim.esm' $at[$s[0]][0] $at[$s[0]][1] }
$refs += Sub (Placed $ID.LetTrigger '_TWW_LettersTriggerREF' (Fk $ID.LetTrigAct) '100, -680, 330' '') '^  Placement:$' "  Primitive:`n    Bounds: 260, 340, 80`n    Color: '#00CC4C33'`n    Unknown: 0.15`n    Type: Box`n  Placement:"
Write-Text (Join-Path $tree "Cells\6\5\EAMsmallhouse2 - 00C194_$EAM\RecordData.yaml") ((Cell-Header $cellFile) + "Persistent:`n" + $refs)

# ---------------------------------------------------------------- the lines
$props = @()
$speaker = @{ Man = $ID.LetMan; Woman = $ID.LetWoman }
for ($i = 1; $i -le $LINES.Count; $i++) {
  $dir = Write-PlayerTopic $ID["LetTopic$i"] "_TWW_LettersVisionLine$i" '' $ID.LetBranch $ID.LetQuest
  Write-Info $dir $ID["LetInfo$i"] (Info-Text $ID["LetInfo$i"] @($LINES[$i - 1][1]) (Cond 'GetIsIDConditionData' @("Object: $(Fk $speaker[$LINES[$i - 1][0]])") '' 1))
  $props += @{ Name = "Line$i"; Object = (Fk $ID["LetTopic$i"]) }
}
Write-Text (Path-Of 'DialogBranches' '_TWW_LettersVisionBranch' $ID.LetBranch) "FormKey: $(Fk $ID.LetBranch)`nEditorID: _TWW_LettersVisionBranch`nQuest: $(Fk $ID.LetQuest)`nCategory: Player`nFlags: []`nStartingTopic: $(Fk $ID.LetTopic1)`n"

# ---------------------------------------------------------------- the quest
foreach ($o in @(@('Man', 'LetManRef'), @('Woman', 'LetWomanRef'), @('VisionRefs', 'LetVisionRefs'), @('ManPlace', 'LetManPlace'), @('WomanPlace', 'LetWomanPlace'), @('Chair', 'LetChair'), @('Stove', 'LetStove'),
    @('Sheet', 'LetSheet'), @('WomanTable', 'LetWomanTable'), @('LookPages', 'LetLookPages'), @('LookPot', 'LetLookPot'), @('LookStairs', 'LetLookStairs'))) { $props += @{ Name = $o[0]; Object = (Fk $ID[$o[1]]) } }
# SureAI's records, each checked by EditorID
foreach ($o in @(
    @('Knife', 'Weapons', '0028CD', '_01E_01_Knife'), @('EyesMad', 'TextureSets', '097C1E', '_00E_MaleEyesPosessed'),
    @('Wind', 'SoundMarkers', '02246F', 'AMBWindloopMountainsALP'), @('Heartbeat', 'SoundMarkers', '153B51', '_00E_MQ10a_HeartbeatM'))) {
  if ((Read-Text (Find-Record (Join-Path $ref 'Skyrim') $o[1] $o[2])) -notmatch "(?m)^EditorID: $($o[3])$") { throw "$($o[2]) is not $($o[3])" }
  $props += @{ Name = $o[0]; Object = "$($o[2]):Skyrim.esm" }
}
$psc = Read-Text (Join-Path $repo 'src\WritingOnTheWall\Scripts\source\_TWW_LettersVision.psc')
$wanted = @([regex]::Matches($psc, '(?m)^\w+ Property (\w+) Auto$') | ForEach-Object { $_.Groups[1].Value } | Sort-Object)
$given = @($props | ForEach-Object { $_.Name } | Sort-Object)
if (($wanted -join ' ') -ne ($given -join ' ')) { throw "script properties '$($wanted -join ' ')' but the quest fills '$($given -join ' ')'" }
$quest = "FormKey: $(Fk $ID.LetQuest)`nEditorID: _TWW_LettersVision`nVirtualMachineAdapter:`n  Scripts:`n  - Name: _TWW_LettersVision`n    Properties:`n"
foreach ($p in ($props | Sort-Object { $_.Name })) { $quest += "    - MutagenObjectType: ScriptObjectProperty`n      Name: $($p.Name)`n      Object: $($p.Object)`n" }
$quest += "Flags:`n- StartGameEnabled`n- 0x10`nPriority: 50`nType: Misc`nFilter: Generic\`nStages:`n- Index: 5`n  Flags:`n  - StartUpStage`n  LogEntries:`n  - Flags: []`nNextAliasID: 0`n"
Write-Text (Path-Of 'Quests' '_TWW_LettersVision' $ID.LetQuest) $quest
Write-Seq
"letters vision: $($props.Count) properties, $($LINES.Count) lines"
