#requires -Version 5.1
<#
.SYNOPSIS
  The third vision of the monastery's last days: the Abbot and the Quartermaster at supper in the
  Abbot's room (EAMabbotroom 0022FD), played when the player touches the Abbot's Notes about Adila.
  Run after 14 (its ghosts are the patterns) and before 11. Run it again after 09, which writes the cell.

.DESCRIPTION
  A quest of its own, so a save that already runs the other visions is untouched. What it writes:
    two ghosts: the Abbot with the face of SureAI's "Old Man" (VT_Male_Apothecarius01) in an Apothecarius'
      robes; the Quartermaster as in the kitchen (VT_Male_Nobleman01). The Abbot the player fights is a
      Dragon Priest's body, so there is no face of his to match.
    two real chairs, drawn back from the round table. EAM's two are statics pushed in until the table
      would cut through a sitter; the script hides them for the length of the vision.
    nine topics that are never offered to the player
  The trigger is an invisible activator over the note 01D7D4, never a script on EAM's own ref (see 14).
#>
[CmdletBinding()] param()
. (Join-Path $PSScriptRoot 'tsc-common.ps1')
$esc = [regex]::Escape($EAM)
foreach ($s in '_TSC_AbbotVision', '_TSC_AbbotNoteCover') { if (-not (Test-Path (Join-Path $repo "src\MasterTomes\Scripts\compiled\$s.pex"))) { throw "compile $s.psc first" } }

$LINES = @(
  @('Abbot', 'And the ambrosia?'),
  @('QM', 'Every bottle accounted for. I counted twice.'),
  @('Abbot', 'Then how does she do it? Every Magister has felt her power. And not a trace of the Fever.'),
  @('QM', 'Have you asked the girl?'),
  @('Abbot', 'She smiles, and talks of something else. She is hiding it from us. A thing that could help countless mages.'),
  @('QM', "She's a novice, Abbot. She lost her whole family."),
  @('Abbot', 'When she is at her lessons tomorrow, I will search her room.'),
  @('QM', 'And if you find nothing?'),
  @('Abbot', 'Then I will look again.'))

# ---------------------------------------------------------------- the room, asserted
$cellFile = Join-Path $eamTree "Cells\7\5\EAMabbotroom - 0022FD_$EAM\RecordData.yaml"
Assert-NotOverridden '0022FD' $EAM @('EAM')
$room = Read-Text $cellFile
function Where-Is([string]$hex, [string]$base) {
  $m = [regex]::Match($room, "(?m)^  FormKey: ${hex}:$esc\n(?:  [^\n]*\n)*?  Base: ${base}\n(?:  [^\n]*\n)*?  Placement:\n    Position: ([^,]+), ([^,]+), ([^\n]+)\n(?:    Rotation: ([^,]+), ([^,]+), ([^\n]+)\n)?")
  if (-not $m.Success) { throw "$hex with base $base is not in the Abbot's room" }
  1..6 | ForEach-Object { $v = $m.Groups[$_].Value; if ($v) { [double]::Parse($v, $inv) } else { 0.0 } }
}
$note  = @(Where-Is '01D7D4' "01D7D3:$esc")
$table = @(Where-Is '005A3A' '[0-9A-F]{6}:Skyrim\.esm')
$south = @(Where-Is '005A21' '06E0C0:Skyrim\.esm')
$north = @(Where-Is '01E590' '06E0C0:Skyrim\.esm')
$null = Where-Is '03FCB2' "03FCAC:$esc"   # the Mad Magister, who must be dead first
if ([Math]::Abs($note[0] - 265.04) -gt 0.1 -or [Math]::Abs($note[1] - 305.57) -gt 0.1 -or [Math]::Abs($note[2] - 129.23) -gt 0.1) { throw 'the note moved: measure the cover again' }

# ---------------------------------------------------------------- packages and ghosts
$sit = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Packages' '141D7B')
$sit = Sub $sit '^Version2: \d+\n' ''
if ($sit -match '(?m)^Conditions:') { throw 'the furniture package has conditions' }
foreach ($p in @(@('_TSC_AbbotSit', $ID.AbbSitPackage, $ID.AbbChair), @('_TSC_AbbotQMSit', $ID.AbbQMSitPackage, $ID.AbbQMChair))) {
  $t = Sub $sit '^FormKey: .+$' "FormKey: $(Fk $p[1])"
  $t = Sub $t '^EditorID: UseFurnitureNoIdleChatter$' "EditorID: $($p[0])"
  $t = Sub $t '^      Reference: .+$' "      Reference: $(Fk $p[2])"
  Write-Text (Path-Of 'Packages' $p[0] $p[1]) $t
}
$pattern = Read-Text (Path-Of 'Npcs' '_TSC_KitchenQMGhost' $ID.KitQMGhost)
$qm = Sub $pattern '^FormKey: .+$' "FormKey: $(Fk $ID.AbbQMGhost)"
$qm = Sub $qm '^EditorID: .+$' 'EditorID: _TSC_AbbotQMGhost'
$qm = Sub $qm '^Packages:\n(?:- .+\n)+' "Packages:`n- $(Fk $ID.AbbQMSitPackage)`n"
Write-Text (Path-Of 'Npcs' '_TSC_AbbotQMGhost' $ID.AbbQMGhost) $qm
Assert-NotOverridden '1458AC' 'Skyrim.esm'
$face = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Npcs' '1458AC')
if ($face -notmatch '(?m)^EditorID: _00E_MQ15_ExecutioneeOldGuy$' -or $face -match '(?m)^  - Female$' -or $face -match '(?m)^Template: ') { throw '1458AC is not the Old Man with a face of his own' }
$null = Find-Record (Join-Path $ref 'Skyrim') 'VoiceTypes' ([regex]::Match($face, '(?m)^Voice: ([0-9A-F]{6})').Groups[1].Value)
if ((Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Outfits' '0812B5')) -notmatch '(?m)^EditorID: _00E_ApothecariusOutfitNoHood$') { throw '0812B5 is not the robes' }
$ab = Sub $pattern '^FormKey: .+$' "FormKey: $(Fk $ID.AbbGhost)"
$ab = Sub $ab '^EditorID: .+$' 'EditorID: _TSC_AbbotGhost'
$ab = Sub $ab '^Voice: .+$' ([regex]::Match($face, '(?m)^Voice: .+$').Value)
$ab = Sub $ab '^Race: .+$' ([regex]::Match($face, '(?m)^Race: .+$').Value)
$ab = Sub $ab '^Template: .+$' 'Template: 1458AC:Skyrim.esm'
$ab = Sub $ab '^DefaultOutfit: .+$' 'DefaultOutfit: 0812B5:Skyrim.esm'
$ab = Sub $ab '^  Value: Quartermaster$' '  Value: Abbot'
$ab = Sub $ab '^Packages:\n(?:- .+\n)+' "Packages:`n- $(Fk $ID.AbbSitPackage)`n"
Write-Text (Path-Of 'Npcs' '_TSC_AbbotGhost' $ID.AbbGhost) $ab
Write-Text (Path-Of 'FormLists' '_TSC_AbbotVisionRefs' $ID.AbbVisionRefs) "FormKey: $(Fk $ID.AbbVisionRefs)`nEditorID: _TSC_AbbotVisionRefs`nItems:`n- $(Fk $ID.AbbRef)`n- $(Fk $ID.AbbQMRef)`n"

# ---------------------------------------------------------------- the note's cover
$rack = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Activators' '07400C')
$shape = [regex]::Match($rack, '(?m)^ObjectBounds:\n  First: -14, 0, -20\n  Second: 14, 16, 20\n').Value
$model = [regex]::Match($rack, '(?m)^Model:\n  File: Clutter\\WeaponRack\\WRPlaqueShieldTrigger01\.nif\n  Data: [^\n]+\n').Value
if (-not $shape -or -not $model) { throw 'the invisible rack trigger 07400C changed' }
Write-Text (Path-Of 'Activators' '_TSC_AbbotNoteAct' $ID.AbbNoteAct) ("FormKey: $(Fk $ID.AbbNoteAct)`nEditorID: _TSC_AbbotNoteAct`nVirtualMachineAdapter:`n  Scripts:`n  - Name: _TSC_AbbotNoteCover`n    Properties:`n    - MutagenObjectType: ScriptObjectProperty`n      Name: Vision`n      Object: $(Fk $ID.AbbQuest)`n" + $shape + "Name:`n" + (English "Abbot's Notes" '  ') + $model + "MarkerColor: '#00CC4C33'`nActivateTextOverride:`n" + (English 'Read' '  ') + "Flags: []`n")

# ---------------------------------------------------------------- the cell: 09's refs stay, ours go in beside them
$BACK = 26.0   # how far each chair is drawn back, so that the table's edge clears the sitter
function Drawn-Back($chair) { "$(F ($chair[0] - $BACK * [Math]::Sin($chair[5]))), $(F ($chair[1] - $BACK * [Math]::Cos($chair[5]))), $(F $chair[2])" }
$posA = Drawn-Back $north; $posQ = Drawn-Back $south
$rotA = "0, 0, $(F $north[5])"; $rotQ = "0, 0, $(F $south[5])"
$cover = Placed $ID.AbbNoteCover '_TSC_AbbotNoteCoverREF' (Fk $ID.AbbNoteAct) "$(F $note[0]), $(F ($note[1] + 0.3)), 121.5" '0, 4.712389, 4.712389'
$refs = (Placed $ID.AbbRef '_TSC_AbbotGhostREF' (Fk $ID.AbbGhost) $posA $rotA $true $true) +
  (Placed $ID.AbbQMRef '_TSC_AbbotQMGhostREF' (Fk $ID.AbbQMGhost) $posQ $rotQ $true $true) +
  (Placed $ID.AbbChair '_TSC_AbbotChair' '0C8DB9:Skyrim.esm' $posA $rotA $true) +
  (Placed $ID.AbbQMChair '_TSC_AbbotQMChair' '0C8DB9:Skyrim.esm' $posQ $rotQ $true) +
  (Placed $ID.AbbCandle '_TSC_AbbotCandleMarker' '000034:Skyrim.esm' "$(F $table[0]), $(F $table[1]), $(F ($table[2] + 88))" '') +
  (Sub $cover '^  Placement:$' "  Scale: 0.7`n  Placement:")
if ((Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Furniture' '0C8DB9')) -notmatch '(?m)^EditorID: NobleChair02RL$') { throw '0C8DB9 is not the noble chair' }
$out = Join-Path $tree "Cells\7\5\EAMabbotroom - 0022FD_$EAM\RecordData.yaml"
$cell = Read-Text $out
foreach ($k in 'AbbRef', 'AbbQMRef', 'AbbChair', 'AbbQMChair', 'AbbCandle', 'AbbNoteCover') { $cell = [regex]::Replace($cell, "(?m)^- MutagenObjectType: \w+\n  FormKey: $([regex]::Escape((Fk $ID[$k])))\n(?:  [^\n]*\n)*", '') }
foreach ($h in "01130A:$EAM", "00B516:$EAM", (Fk $ID.ChapelKeyMarker)) { if (-not $cell.Contains("  FormKey: $h`n")) { throw "$h is gone from the cell: run 09 first" } }
Write-Text $out (Sub $cell '^Persistent:\n' "Persistent:`n$refs")

# ---------------------------------------------------------------- the lines
$props = @()
for ($i = 1; $i -le $LINES.Count; $i++) {
  $who = $ID.AbbGhost; if ($LINES[$i - 1][0] -eq 'QM') { $who = $ID.AbbQMGhost }
  $dir = Write-PlayerTopic $ID["AbbTopic$i"] "_TSC_AbbotVisionLine$i" '' $ID.AbbBranch $ID.AbbQuest
  Write-Info $dir $ID["AbbInfo$i"] (Info-Text $ID["AbbInfo$i"] @($LINES[$i - 1][1]) (Cond 'GetIsIDConditionData' @("Object: $(Fk $who)") '' 1))
  $props += @{ Name = "Line$i"; Object = (Fk $ID["AbbTopic$i"]) }
}
Write-Text (Path-Of 'DialogBranches' '_TSC_AbbotVisionBranch' $ID.AbbBranch) "FormKey: $(Fk $ID.AbbBranch)`nEditorID: _TSC_AbbotVisionBranch`nQuest: $(Fk $ID.AbbQuest)`nCategory: Player`nFlags: []`nStartingTopic: $(Fk $ID.AbbTopic1)`n"

# ---------------------------------------------------------------- the quest
$props += @(
  @{ Name = 'Abbot'; Object = (Fk $ID.AbbRef) }, @{ Name = 'Quartermaster'; Object = (Fk $ID.AbbQMRef) }, @{ Name = 'VisionRefs'; Object = (Fk $ID.AbbVisionRefs) },
  @{ Name = 'AbbotChair'; Object = (Fk $ID.AbbChair) }, @{ Name = 'QuartermasterChair'; Object = (Fk $ID.AbbQMChair) },
  @{ Name = 'CandleMarker'; Object = (Fk $ID.AbbCandle) }, @{ Name = 'NoteCover'; Object = (Fk $ID.AbbNoteCover) })
foreach ($o in @(@('Heartbeat', '153B51', '_00E_MQ10a_HeartbeatM'), @('Whisper', '0824AD', '_00E_VisionGlimpseWhisperM'))) {
  if ((Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'SoundMarkers' $o[1])) -notmatch "(?m)^EditorID: $($o[2])$") { throw "$($o[1]) is not $($o[2])" }
  $props += @{ Name = $o[0]; Object = "$($o[1]):Skyrim.esm" }
}
$psc = Read-Text (Join-Path $repo 'src\MasterTomes\Scripts\source\_TSC_AbbotVision.psc')
$wanted = @([regex]::Matches($psc, '(?m)^\w+ Property (\w+) Auto$') | ForEach-Object { $_.Groups[1].Value } | Sort-Object)
$given = @($props | ForEach-Object { $_.Name } | Sort-Object)
if (($wanted -join ' ') -ne ($given -join ' ')) { throw "script properties '$($wanted -join ' ')' but the quest fills '$($given -join ' ')'" }
$quest = "FormKey: $(Fk $ID.AbbQuest)`nEditorID: _TSC_AbbotVision`nVirtualMachineAdapter:`n  Scripts:`n  - Name: _TSC_AbbotVision`n    Properties:`n"
foreach ($p in ($props | Sort-Object { $_.Name })) { $quest += "    - MutagenObjectType: ScriptObjectProperty`n      Name: $($p.Name)`n      Object: $($p.Object)`n" }
$quest += "Flags:`n- StartGameEnabled`n- 0x10`nPriority: 50`nType: Misc`nFilter: Generic\`nStages:`n- Index: 5`n  Flags:`n  - StartUpStage`n  LogEntries:`n  - Flags: []`nNextAliasID: 0`n"
Write-Text (Path-Of 'Quests' '_TSC_AbbotVision' $ID.AbbQuest) $quest
Write-Seq
"abbot vision: $($props.Count) properties, $($LINES.Count) lines, chairs at $posA and $posQ"
