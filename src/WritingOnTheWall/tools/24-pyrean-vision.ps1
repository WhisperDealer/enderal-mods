#requires -Version 5.1
<#
.SYNOPSIS
  The tenth vision, "Beneath Us": the frozen Pyrean in the Curarium (EAMstudyroom 002FD1), long before the outbreak.
  It starts when the player touches the ice. Run after 17 (its Magister and Abbot are the patterns), and before 11.

.DESCRIPTION
  The Abbot, the Quartermaster and Magister Dal'Ran stand below the ledge and look up at the body the miners brought out of the ruins.
  The writing found with it tells of the Red Madness. Adila listens at the entrance, is seen, and runs.
  EAM's: the ice 02250F, which is the frozen Pyrean of "The Word of the Dead" (_00E_MQ07a_Oetzi); the ruins under the monastery.
    four ghosts: the chapel's Abbot and Magister and the kitchen's Quartermaster, same faces and voices; Adila with SureAI's own face
      (117930, whose eyes are the possessed ones: the script gives her sane ones) in the Order's novice robe. She has no lines
    two invisible activators over the ice and over the edge of the ledge, which is as far as the player reaches from the floor
  The script hides the heaps of burnt bodies and the room's two dead for as long as it lasts: nobody has died yet.
#>
[CmdletBinding()] param()
. (Join-Path $PSScriptRoot 'tww-common.ps1')
$esc = [regex]::Escape($EAM)
foreach ($s in '_TWW_PyreanVision', '_TWW_PyreanTrigger') { if (-not (Test-Path (Join-Path $repo "src\WritingOnTheWall\Scripts\compiled\$s.pex"))) { throw "compile $s.psc first" } }

$LINES = @(
  @('QM', "Nine men to haul him up here, and two of them won't go back down."),
  @('Magister', "I don't blame them. He was lying in the ruins, right beneath the monastery. All this time."),
  @('Abbot', 'And we slept above him, and never knew. A Pyrean?'),
  @('Magister', 'Yes. The Chronicum in Ark has one just like him, frozen in the same way. But this one was not alone. The walls around him were covered in writing.'),
  @('QM', 'What does it say?'),
  @('Magister', 'I can read perhaps half of it. It speaks of a sickness with no fever. Of calm men who rose from their beds and killed their families. Always with red eyes.'),
  @('Abbot', 'The Red Madness.'),
  @('Magister', 'Long before any of us had a name for it. And they kept records, Abbot. Names, days, how long each of them lasted.'),
  @('Abbot', 'Then perhaps they wrote down what helped them, too.'),
  @('Magister', "If they did, I haven't found it. The last entry stops in the middle of a word."),
  @('QM', "Abbot. There's someone at the door."),
  @('QM', 'That was Adila. She must have heard every word.'),
  @('Magister', 'No novice should know about this.'),
  @('Abbot', 'Let her go. She is only curious. I was no better at her age. I will speak with her.'))

# ---------------------------------------------------------------- the room, asserted
$cellFile = Join-Path $eamTree "Cells\1\4\EAMstudyroom - 002FD1_$EAM\RecordData.yaml"
Assert-NotOverridden '002FD1' $EAM @('EAM')
$room = Read-Text $cellFile
if ($room -notmatch "(?m)^  FormKey: 02250F:$esc\n  Base: 0D02C4:Skyrim\.esm\n  Placement:\n    Position: 84\.917496, 3585\.214, -522\.6857\n") { throw 'the frozen Pyrean moved: measure the activators again' }
$script = Read-Text (Join-Path $repo 'src\WritingOnTheWall\Scripts\source\_TWW_PyreanVision.psc')
# all that lies dead in the room, and the script hides each of them
foreach ($h in '030CC3', '030CC4', '030CC2', '030CC0', '030CBF', '030CBE', '030CBB', '030CBA', '042F54', '030C0A', '042F56', '04C590') {
  if ($room -notmatch "(?m)^  FormKey: ${h}:$esc\n") { throw "$h is gone from the Curarium" }
  if (-not $script.Contains("0x$h")) { throw "the script does not hide $h" }
}

function Heading([double]$x, [double]$y, [double]$tx, [double]$ty) { $h = [Math]::Atan2($tx - $x, $ty - $y); if ($h -lt 0) { $h += 2 * [Math]::PI }; $h }
# where each stands: x, y, what they face, and the floor it is on
$SPOTS = @(
  @('AbbotMark', $ID.PyrAbbotMark, 75, 3125, 105, 3560, -730),
  @('MagisterMark', $ID.PyrMagisterMark, 185, 3150, 120, 3400, -730),
  @('QMMark', $ID.PyrQMMark, -25, 3085, 60, 3400, -730),
  @('QMStep', $ID.PyrQMStep, 60, 2985, 0, 2230, -730),
  @('AdilaHide', $ID.PyrAdilaHide, -45, 2222, 80, 3120, -380),
  @('AdilaFar', $ID.PyrAdilaFar, 0, 1720, 0, 2230, -265))
$at = @{}
foreach ($s in $SPOTS) {
  $z = Navmesh-Height $cellFile $s[2] $s[3] $s[6]; if ($null -eq $z -or [Math]::Abs($z - $s[6]) -gt 20) { throw "the $($s[0]) marker is off its floor's navmesh ($z)" }
  $at[$s[0]] = @("$(F $s[2]), $(F $s[3]), $(F $z)", "0, 0, $(F (Heading $s[2] $s[3] $s[4] $s[5]))")
}

# ---------------------------------------------------------------- packages
Write-Text (Path-Of 'Globals' '_TWW_PyreanAdilaPlace' $ID.PyrAdilaPlace) "MutagenObjectType: GlobalShort`nFormKey: $(Fk $ID.PyrAdilaPlace)`nEditorID: _TWW_PyreanAdilaPlace`nData: 0`n"
$walk = Read-Text (Path-Of 'Packages' '_TWW_KitchenQMWait' $ID.KitWaitPackage)
foreach ($p in @(
    @('_TWW_PyreanAbbotStand', $ID.PyrAbbotStand, $ID.PyrAbbotMark, -1, 'Walk'), @('_TWW_PyreanQMStand', $ID.PyrQMStand, $ID.PyrQMMark, -1, 'FastWalk'),
    @('_TWW_PyreanMagisterStand', $ID.PyrMagisterStand, $ID.PyrMagisterMark, -1, 'Walk'), @('_TWW_PyreanAdilaWait', $ID.PyrAdilaWait, $ID.PyrAdilaFar, 0, 'Walk'),
    @('_TWW_PyreanAdilaCreep', $ID.PyrAdilaCreep, $ID.PyrAdilaHide, 1, 'Walk'), @('_TWW_PyreanAdilaRun', $ID.PyrAdilaRun, $ID.PyrAdilaFar, 2, 'Run'))) {
  $t = Sub $walk '^FormKey: .+$' "FormKey: $(Fk $p[1])"
  $t = Sub $t '^EditorID: .+$' "EditorID: $($p[0])"
  $t = Sub $t '^        Link: .+$' "        Link: $(Fk $p[2])"
  $t = Sub $t '^PreferredSpeed: Walk$' "PreferredSpeed: $($p[4])"
  $cut = $t.IndexOf("`nConditions:`n"); if ($cut -lt 0) { throw 'the travel package has no conditions' }
  $t = $t.Substring(0, $cut + 1)
  if ($p[3] -ge 0) { $t += "Conditions:`n" + (Cond-Global (Fk $ID.PyrAdilaPlace) $p[3]) }
  Write-Text (Path-Of 'Packages' $p[0] $p[1]) $t
}

# ---------------------------------------------------------------- the ghosts
foreach ($n in @(
    @('_TWW_PyreanAbbot', $ID.PyrAbbot, '_TWW_ChapelAbbot', $ID.ChaAbbot, $ID.PyrAbbotStand), @('_TWW_PyreanMagister', $ID.PyrMagister, '_TWW_ChapelMagister', $ID.ChaMagister, $ID.PyrMagisterStand),
    @('_TWW_PyreanQM', $ID.PyrQM, '_TWW_AbbotQMGhost', $ID.AbbQMGhost, $ID.PyrQMStand))) {
  $t = Sub (Read-Text (Path-Of 'Npcs' $n[2] $n[3])) '^FormKey: .+$' "FormKey: $(Fk $n[1])"
  $t = Sub $t '^EditorID: .+$' "EditorID: $($n[0])"
  $t = Sub $t '^Packages:\n(?:- .+\n)+' "Packages:`n- $(Fk $n[4])`n"
  if ($n[0] -eq '_TWW_PyreanMagister') {
    # Magister Dal'Ran (user, 2026-12-27): the face, voice type and leather of his body in the Dock Storage. The chapel's Magister dies there and is somebody else.
    $body = Read-Text (Find-Record $eamTree 'Npcs' '0A2291')
    if ($body -notmatch "(?m)^  Value: Magister Dal'Ran$" -or $body -match '(?m)^(Template|WornArmor): ') { throw "0A2291 is not Dal'Ran with a face of his own" }
    $t = Sub $t '^Template: .+$' "Template: 0A2291:$EAM"
    foreach ($k in 'Voice', 'Race', 'DefaultOutfit') { $t = Sub $t "^${k}: .+$" ([regex]::Match($body, "(?m)^${k}: .+$").Value) }
    $t = Sub $t '^  Value: Magister$' "  Value: Magister Dal'Ran"
  }
  Write-Text (Path-Of 'Npcs' $n[0] $n[1]) $t
}
Assert-NotOverridden '117930' 'Skyrim.esm' @('EGO', 'LevelingRedoneEGO')   # referred to, not copied
$face = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Npcs' '117930')
if ($face -notmatch '(?m)^EditorID: _00E_MC_Adila$' -or $face -notmatch '(?m)^  - Female$' -or $face -match '(?m)^Template: ' -or $face -notmatch '(?m)^- 097C22:Skyrim\.esm$') { throw '117930 is not Adila as she was' }
if ((Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Outfits' '03793A')) -notmatch '(?m)^EditorID: _25E_HolyOrder_NoviceOutfitNoHelmet$') { throw '03793A is not the novice robe' }
$t = Sub (Read-Text (Path-Of 'Npcs' '_TWW_AbbotGhost' $ID.AbbGhost)) '^FormKey: .+$' "FormKey: $(Fk $ID.PyrAdila)"
$t = Sub $t '^EditorID: .+$' 'EditorID: _TWW_PyreanAdila'
$t = Sub $t '^Configuration:$' "Configuration:`n  Flags:`n  - Female"
$t = Sub $t '^Voice: .+$' ([regex]::Match($face, '(?m)^Voice: .+$').Value)
$t = Sub $t '^Template: .+$' 'Template: 117930:Skyrim.esm'
$t = Sub $t '^Race: .+$' ([regex]::Match($face, '(?m)^Race: .+$').Value)
$t = Sub $t '^DefaultOutfit: .+$' 'DefaultOutfit: 03793A:Skyrim.esm'
$t = Sub $t '^  Value: Abbot$' "  Value: Adila Dal'Varek"
$t = Sub $t '^Packages:\n(?:- .+\n)+' "Packages:`n- $(Fk $ID.PyrAdilaRun)`n- $(Fk $ID.PyrAdilaCreep)`n- $(Fk $ID.PyrAdilaWait)`n"
Write-Text (Path-Of 'Npcs' '_TWW_PyreanAdila' $ID.PyrAdila) $t
Write-Text (Path-Of 'FormLists' '_TWW_PyreanVisionRefs' $ID.PyrVisionRefs) "FormKey: $(Fk $ID.PyrVisionRefs)`nEditorID: _TWW_PyreanVisionRefs`nItems:`n- $(Fk $ID.PyrAbbotRef)`n- $(Fk $ID.PyrQMRef)`n- $(Fk $ID.PyrMagisterRef)`n- $(Fk $ID.PyrAdilaRef)`n"

# ---------------------------------------------------------------- the trigger: the invisible box of 16, 28 x 16 x 40 with its face at y 0, laid on its side.
# Its collision is solid (layer 1). Over the ice that changes nothing; the lip stands on the ledge's edge. Both go when the vision starts.
$rack = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Activators' '07400C')
$shape = [regex]::Match($rack, '(?m)^ObjectBounds:\n  First: -14, 0, -20\n  Second: 14, 16, 20\n').Value
$model = [regex]::Match($rack, '(?m)^Model:\n  File: Clutter\\WeaponRack\\WRPlaqueShieldTrigger01\.nif\n  Data: [^\n]+\n').Value
if (-not $shape -or -not $model) { throw 'the invisible rack trigger 07400C changed' }
Write-Text (Path-Of 'Activators' '_TWW_PyreanAct' $ID.PyrAct) ("FormKey: $(Fk $ID.PyrAct)`nEditorID: _TWW_PyreanAct`nVirtualMachineAdapter:`n  Scripts:`n  - Name: _TWW_PyreanTrigger`n    Properties:`n    - MutagenObjectType: ScriptObjectProperty`n      Name: Vision`n      Object: $(Fk $ID.PyrQuest)`n" + $shape + "Name:`n" + (English 'Frozen Pyrean' '  ') + $model + "MarkerColor: '#00CC4C33'`nActivateTextOverride:`n" + (English 'Examine' '  ') + "Flags: []`n")

# ---------------------------------------------------------------- the cell
$refs = (Placed $ID.PyrAbbotRef '_TWW_PyreanAbbotREF' (Fk $ID.PyrAbbot) $at.AbbotMark[0] $at.AbbotMark[1] $true $true) +
  (Placed $ID.PyrQMRef '_TWW_PyreanQMREF' (Fk $ID.PyrQM) $at.QMMark[0] $at.QMMark[1] $true $true) +
  (Placed $ID.PyrMagisterRef '_TWW_PyreanMagisterREF' (Fk $ID.PyrMagister) $at.MagisterMark[0] $at.MagisterMark[1] $true $true) +
  (Placed $ID.PyrAdilaRef '_TWW_PyreanAdilaREF' (Fk $ID.PyrAdila) $at.AdilaFar[0] $at.AdilaFar[1] $true $true) +
  (Placed $ID.PyrLookIce '_TWW_PyreanLookIce' '000034:Skyrim.esm' '105, 3560, -430' '') +
  (Sub (Placed $ID.PyrTrigger '_TWW_PyreanTriggerREF' (Fk $ID.PyrAct) '105, 3392, -440' '0, 1.570796, 0') '^  Placement:$' "  Scale: 9`n  Placement:") +
  (Sub (Placed $ID.PyrTriggerLip '_TWW_PyreanTriggerLipREF' (Fk $ID.PyrAct) '105, 3282, -455' '0, 1.570796, 0') '^  Placement:$' "  Scale: 7`n  Placement:")
foreach ($s in $SPOTS) { $refs += Placed $s[1] "_TWW_Pyrean$($s[0])" '000034:Skyrim.esm' $at[$s[0]][0] $at[$s[0]][1] }
Write-Text (Join-Path $tree "Cells\1\4\EAMstudyroom - 002FD1_$EAM\RecordData.yaml") ((Cell-Header $cellFile) + "Persistent:`n" + $refs)

# ---------------------------------------------------------------- the lines
$props = @()
$speaker = @{ Abbot = $ID.PyrAbbot; QM = $ID.PyrQM; Magister = $ID.PyrMagister }
for ($i = 1; $i -le $LINES.Count; $i++) {
  $dir = Write-PlayerTopic $ID["PyrTopic$i"] "_TWW_PyreanVisionLine$i" '' $ID.PyrBranch $ID.PyrQuest
  Write-Info $dir $ID["PyrInfo$i"] (Info-Text $ID["PyrInfo$i"] @($LINES[$i - 1][1]) (Cond 'GetIsIDConditionData' @("Object: $(Fk $speaker[$LINES[$i - 1][0]])") '' 1))
  $props += @{ Name = "Line$i"; Object = (Fk $ID["PyrTopic$i"]) }
}
Write-Text (Path-Of 'DialogBranches' '_TWW_PyreanVisionBranch' $ID.PyrBranch) "FormKey: $(Fk $ID.PyrBranch)`nEditorID: _TWW_PyreanVisionBranch`nQuest: $(Fk $ID.PyrQuest)`nCategory: Player`nFlags: []`nStartingTopic: $(Fk $ID.PyrTopic1)`n"

# ---------------------------------------------------------------- the quest
foreach ($o in @(@('Abbot', 'PyrAbbotRef'), @('Quartermaster', 'PyrQMRef'), @('Magister', 'PyrMagisterRef'), @('Adila', 'PyrAdilaRef'), @('VisionRefs', 'PyrVisionRefs'), @('AdilaPlace', 'PyrAdilaPlace'),
    @('AbbotMark', 'PyrAbbotMark'), @('QMMark', 'PyrQMMark'), @('MagisterMark', 'PyrMagisterMark'), @('QMStep', 'PyrQMStep'), @('AdilaHide', 'PyrAdilaHide'), @('AdilaFar', 'PyrAdilaFar'),
    @('LookIce', 'PyrLookIce'), @('IceCover', 'PyrTrigger'), @('EdgeCover', 'PyrTriggerLip'))) { $props += @{ Name = $o[0]; Object = (Fk $ID[$o[1]]) } }
if ((Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'TextureSets' '0242A0')) -notmatch '(?m)^EditorID: EyesMaleHumanHazelBrown$') { throw '0242A0 is not a sane pair of eyes' }
$props += @{ Name = 'EyesSane'; Object = '0242A0:Skyrim.esm' }
$wanted = @([regex]::Matches($script, '(?m)^\w+ Property (\w+) Auto$') | ForEach-Object { $_.Groups[1].Value } | Sort-Object)
$given = @($props | ForEach-Object { $_.Name } | Sort-Object)
if (($wanted -join ' ') -ne ($given -join ' ')) { throw "script properties '$($wanted -join ' ')' but the quest fills '$($given -join ' ')'" }
$quest = "FormKey: $(Fk $ID.PyrQuest)`nEditorID: _TWW_PyreanVision`nVirtualMachineAdapter:`n  Scripts:`n  - Name: _TWW_PyreanVision`n    Properties:`n"
foreach ($p in ($props | Sort-Object { $_.Name })) { $quest += "    - MutagenObjectType: ScriptObjectProperty`n      Name: $($p.Name)`n      Object: $($p.Object)`n" }
$quest += "Flags:`n- StartGameEnabled`n- 0x10`nPriority: 50`nType: Misc`nFilter: Generic\`nStages:`n- Index: 5`n  Flags:`n  - StartUpStage`n  LogEntries:`n  - Flags: []`nNextAliasID: 0`n"
Write-Text (Path-Of 'Quests' '_TWW_PyreanVision' $ID.PyrQuest) $quest
Write-Seq
"pyrean vision: $($props.Count) properties, $($LINES.Count) lines"
