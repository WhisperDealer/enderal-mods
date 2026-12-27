#requires -Version 5.1
<#
.SYNOPSIS
  The fifth vision of the monastery's last days: three survivors at the locked secret cabinet in the
  dormitory's cellar (EAMdormitory 00220A). It starts when the player comes near their bodies.
  Run after 17 (16's ghost is the pattern) and before 11. Run it again after 09, which writes the cell.

.DESCRIPTION
  A quest of its own, so a save that already runs the other visions is untouched. What it writes:
    three ghosts with the faces, voice types and clothes of EAM's own three bodies there (Traits templates):
      the jealous novice 02E614 (her head has possessed eyes; the script gives her sane ones until she turns),
      the novice who saw Adila 027E94, and the Apothecarius 027E92
    places swapped by two Globals
    twelve topics that are never offered to the player
    a trigger box around the bodies. It only wakes the quest script, which waits until the player is close.
#>
[CmdletBinding()] param()
. (Join-Path $PSScriptRoot 'tww-common.ps1')
$esc = [regex]::Escape($EAM)
foreach ($s in '_TWW_CellarVision', '_TWW_CellarTrigger') { if (-not (Test-Path (Join-Path $repo "src\WritingOnTheWall\Scripts\compiled\$s.pex"))) { throw "compile $s.psc first" } }

$LINES = @(
  @('Apo', "It won't move. Are you certain it was this one?"),
  @('Man', 'I saw her. Adila opened it, stepped inside, and it closed behind her.'),
  @('Woman', 'You never told me that.'),
  @('Man', "It was one time. I thought she'd be in trouble if I said anything."),
  @('Woman', 'I sat beside her for two years. She never showed me anything. Why you?'),
  @('Man', "She didn't show me! I was on the stairs. She never even knew I was there."),
  @('Apo', "Quiet, both of you! They'll hear us."),
  @('Woman', "You're lying. She chose you. They always choose you."),
  @('Man', "Your eyes... Gods, no. Please, it's me!"),
  @('Woman', 'I know who it is.'),
  @('Apo', 'No! Stay back! Stay...'),
  @('Woman', "Adila? It's only me now. You can show me."))

# ---------------------------------------------------------------- the room, asserted
$cellFile = Join-Path $eamTree "Cells\4\1\EAMdormitory - 00220A_$EAM\RecordData.yaml"
Assert-NotOverridden '00220A' $EAM @('EAM')
$room = Read-Text $cellFile
foreach ($b in @(@('03FCBC', '027E94'), @('03FCBD', '02E614'), @('03FCBF', '027E92'))) {
  if ($room -notmatch "(?m)^  FormKey: $($b[0]):$esc\n(?:  [^\n]*\n)*?  Base: $($b[1]):$esc\n(?:  [^\n]*\n)*?  - StartsDead\n") { throw "the body $($b[0]) changed" }
}
if ($room -notmatch "(?m)^  FormKey: 0148CA:$esc\n(?:  [^\n]*\n)*?    Position: 2176, 720\.\d+, -264\.") { throw 'the secret cabinet moved' }

function Heading([double]$x, [double]$y, [double]$tx, [double]$ty) { $h = [Math]::Atan2($tx - $x, $ty - $y); if ($h -lt 0) { $h += 2 * [Math]::PI }; $h }
# where each stands: x, y and what they face
$SPOTS = @(
  @('ApoMarker', $ID.CelApoMarker, 2176, 618, 2176, 720),
  @('ManStart', $ID.CelManStart, 2108, 560, 2176, 680),
  @('ManMeet', $ID.CelManMeet, 2135, 420, 2212, 392),
  @('WomanStart', $ID.CelWomanStart, 2385, 330, 2176, 640),
  @('WomanMeet', $ID.CelWomanMeet, 2212, 392, 2135, 420))
$at = @{}
foreach ($s in $SPOTS) {
  $z = Navmesh-Height $cellFile $s[2] $s[3]; if ($null -eq $z -or $z -gt -200) { throw "the $($s[0]) marker is off the cellar's navmesh" }
  $at[$s[0]] = @("$(F $s[2]), $(F $s[3]), $(F $z)", "0, 0, $(F (Heading $s[2] $s[3] $s[4] $s[5]))")
}

# ---------------------------------------------------------------- packages
foreach ($g in @(@('_TWW_CellarManPlace', $ID.CelManPlace), @('_TWW_CellarWomanPlace', $ID.CelWomanPlace))) { Write-Text (Path-Of 'Globals' $g[0] $g[1]) "MutagenObjectType: GlobalShort`nFormKey: $(Fk $g[1])`nEditorID: $($g[0])`nData: 0`n" }
$walk = Read-Text (Path-Of 'Packages' '_TWW_KitchenQMWait' $ID.KitWaitPackage)
foreach ($p in @(
    @('_TWW_CellarApoStand', $ID.CelApoPackage, $ID.CelApoMarker, 0, -1),
    @('_TWW_CellarManWait', $ID.CelManWaitPackage, $ID.CelManStart, $ID.CelManPlace, 0), @('_TWW_CellarManMeet', $ID.CelManMeetPackage, $ID.CelManMeet, $ID.CelManPlace, 1),
    @('_TWW_CellarWomanWait', $ID.CelWomanWaitPackage, $ID.CelWomanStart, $ID.CelWomanPlace, 0), @('_TWW_CellarWomanMeet', $ID.CelWomanMeetPackage, $ID.CelWomanMeet, $ID.CelWomanPlace, 1),
    @('_TWW_CellarWomanDoor', $ID.CelWomanDoorPackage, $ID.CelApoMarker, $ID.CelWomanPlace, 2),
    @('_TWW_CellarWomanArmed', $ID.CelWomanArmedPackage, $ID.CelWomanMeet, $ID.CelWomanPlace, 3), @('_TWW_CellarWomanHunt', $ID.CelWomanHuntPackage, $ID.CelApoMarker, $ID.CelWomanPlace, 4))) {
  $t = Sub $walk '^FormKey: .+$' "FormKey: $(Fk $p[1])"
  $t = Sub $t '^EditorID: .+$' "EditorID: $($p[0])"
  $t = Sub $t '^        Link: .+$' "        Link: $(Fk $p[2])"
  if ($p[4] -ge 3) { $t = Sub $t '^- PreferredSpeed$' "- PreferredSpeed`n- WeaponDrawn" }   # without it she puts the dagger away again (user, 2026-12-26)
  $cut = $t.IndexOf("`nConditions:`n"); if ($cut -lt 0) { throw 'the travel package has no conditions' }
  $t = $t.Substring(0, $cut + 1)
  if ($p[4] -ge 0) { $t += "Conditions:`n" + (Cond-Global (Fk $p[3]) $p[4]) }
  Write-Text (Path-Of 'Packages' $p[0] $p[1]) $t
}

# ---------------------------------------------------------------- the ghosts: EAM's own bodies, standing
$dagger = '07C9A8:Skyrim.esm'
$pattern = Read-Text (Path-Of 'Npcs' '_TWW_AbbotGhost' $ID.AbbGhost)
foreach ($n in @(
    @('_TWW_CellarWoman', $ID.CelWoman, '02E614', '_01E_Besessene_EAMdead', $true, 'Novice', @($ID.CelWomanHuntPackage, $ID.CelWomanArmedPackage, $ID.CelWomanDoorPackage, $ID.CelWomanMeetPackage, $ID.CelWomanWaitPackage)),
    @('_TWW_CellarMan', $ID.CelMan, '027E94', '_00E_SuntempleNovize08_EAMdead', $false, 'Novice', @($ID.CelManMeetPackage, $ID.CelManWaitPackage)),
    @('_TWW_CellarApothecarius', $ID.CelApo, '027E92', '_00E_Undercity_Apothekari_Wounded01_EAMdead', $false, 'Apothecarius', @($ID.CelApoPackage)))) {
  Assert-NotOverridden $n[2] $EAM @('EAM')
  $face = Read-Text (Find-Record $eamTree 'Npcs' $n[2])
  if ($face -notmatch "(?m)^EditorID: $($n[3])$" -or ($face -match '(?m)^  - Female$') -ne $n[4] -or $face -match '(?m)^Template: ') { throw "$($n[2]) is not the $($n[3]) this was built from" }
  $t = Sub $pattern '^FormKey: .+$' "FormKey: $(Fk $n[1])"
  $t = Sub $t '^EditorID: .+$' "EditorID: $($n[0])"
  if ($n[4]) { $t = Sub $t '^Configuration:$' "Configuration:`n  Flags:`n  - Female" }
  $t = Sub $t '^Voice: .+$' ([regex]::Match($face, '(?m)^Voice: .+$').Value)
  $t = Sub $t '^Template: .+$' "Template: $($n[2]):$EAM"
  $t = Sub $t '^Race: .+$' ([regex]::Match($face, '(?m)^Race: .+$').Value)
  $t = Sub $t '^DefaultOutfit: .+$' ([regex]::Match($face, '(?m)^DefaultOutfit: .+$').Value)
  $t = Sub $t '^  Value: Abbot$' "  Value: $($n[5])"
  $t = Sub $t '^Packages:\n(?:- .+\n)+' ("Packages:`n" + (($n[6] | ForEach-Object { "- $(Fk $_)`n" }) -join ''))
  if ($n[4]) {
    if ($face -notmatch "(?m)^    Item: $dagger$") { throw 'she no longer carries the dagger' }
    $t = Sub $t '^AIData:$' "Items:`n- Item:`n    Item: $dagger`n    Count: 1`nAIData:"
  }
  Write-Text (Path-Of 'Npcs' $n[0] $n[1]) $t
}
Write-Text (Path-Of 'FormLists' '_TWW_CellarVisionRefs' $ID.CelVisionRefs) "FormKey: $(Fk $ID.CelVisionRefs)`nEditorID: _TWW_CellarVisionRefs`nItems:`n- $(Fk $ID.CelWomanRef)`n- $(Fk $ID.CelManRef)`n- $(Fk $ID.CelApoRef)`n"

# ---------------------------------------------------------------- the trigger: the shape of defaultActivateSelfTRIG 048AC0
Write-Text (Path-Of 'Activators' '_TWW_CellarTrigAct' $ID.CelTrigAct) "FormKey: $(Fk $ID.CelTrigAct)`nEditorID: _TWW_CellarTrigAct`nVirtualMachineAdapter:`n  Scripts:`n  - Name: _TWW_CellarTrigger`n    Properties:`n    - MutagenObjectType: ScriptObjectProperty`n      Name: Vision`n      Object: $(Fk $ID.CelQuest)`nObjectBounds:`n  First: -350, -300, -120`n  Second: 350, 300, 120`nMarkerColor: '#00CC4C33'`nFlags: []`n"

# ---------------------------------------------------------------- the cell: 09's refs stay, ours go in beside them
$refs = (Placed $ID.CelWomanRef '_TWW_CellarWomanREF' (Fk $ID.CelWoman) $at.WomanStart[0] $at.WomanStart[1] $true $true) +
  (Placed $ID.CelManRef '_TWW_CellarManREF' (Fk $ID.CelMan) $at.ManStart[0] $at.ManStart[1] $true $true) +
  (Placed $ID.CelApoRef '_TWW_CellarApothecariusREF' (Fk $ID.CelApo) $at.ApoMarker[0] $at.ApoMarker[1] $true $true)
foreach ($s in $SPOTS) { $refs += Placed $s[1] "_TWW_Cellar$($s[0])" '000034:Skyrim.esm' $at[$s[0]][0] $at[$s[0]][1] }
$refs += Placed $ID.CelLook '_TWW_CellarLookMarker' '000034:Skyrim.esm' '2176, 662, -160' ''   # the cabinet's doors at the height of their eyes
$refs += Sub (Placed $ID.CelTrigger '_TWW_CellarTriggerREF' (Fk $ID.CelTrigAct) '2170, 430, -180' '') '^  Placement:$' "  Primitive:`n    Bounds: 350, 300, 120`n    Color: '#00CC4C33'`n    Unknown: 0.15`n    Type: Box`n  Placement:"
Merge-Refs (Join-Path $tree "Cells\4\1\EAMdormitory - 00220A_$EAM\RecordData.yaml") @('CelWomanRef', 'CelManRef', 'CelApoRef', 'CelApoMarker', 'CelManStart', 'CelManMeet', 'CelWomanStart', 'CelWomanMeet', 'CelLook', 'CelTrigger') $refs

# ---------------------------------------------------------------- the lines
$props = @()
$speaker = @{ Woman = $ID.CelWoman; Man = $ID.CelMan; Apo = $ID.CelApo }
for ($i = 1; $i -le $LINES.Count; $i++) {
  $dir = Write-PlayerTopic $ID["CelTopic$i"] "_TWW_CellarVisionLine$i" '' $ID.CelBranch $ID.CelQuest
  Write-Info $dir $ID["CelInfo$i"] (Info-Text $ID["CelInfo$i"] @($LINES[$i - 1][1]) (Cond 'GetIsIDConditionData' @("Object: $(Fk $speaker[$LINES[$i - 1][0]])") '' 1))
  $props += @{ Name = "Line$i"; Object = (Fk $ID["CelTopic$i"]) }
}
Write-Text (Path-Of 'DialogBranches' '_TWW_CellarVisionBranch' $ID.CelBranch) "FormKey: $(Fk $ID.CelBranch)`nEditorID: _TWW_CellarVisionBranch`nQuest: $(Fk $ID.CelQuest)`nCategory: Player`nFlags: []`nStartingTopic: $(Fk $ID.CelTopic1)`n"

# ---------------------------------------------------------------- the quest
foreach ($o in @(@('Woman', 'CelWomanRef'), @('Man', 'CelManRef'), @('Apothecarius', 'CelApoRef'), @('VisionRefs', 'CelVisionRefs'), @('ManPlace', 'CelManPlace'), @('WomanPlace', 'CelWomanPlace'),
    @('CabinetSpot', 'CelApoMarker'), @('ManStart', 'CelManStart'), @('ManMeet', 'CelManMeet'), @('WomanStart', 'CelWomanStart'), @('LookAtCabinet', 'CelLook'),
    @('Gore', 'KitSndGore'), @('PullOut', 'KitSndPull'))) { $props += @{ Name = $o[0]; Object = (Fk $ID[$o[1]]) } }
# SureAI's records, each checked by EditorID. ExamineWall is 28 s long, which covers his seven lines. DRSLocked 03316D is a silent placeholder: do not use it.
foreach ($o in @(
    @('Dagger', 'Weapons', '07C9A8', '_02E_11_RuneDagger'),
    @('ExamineWall', 'IdleAnimations', '141D7C', '_00E_IdleExamineWall'), @('DoorBang', 'IdleAnimations', '0ABEF2', 'IdleMT_DoorBang'), @('KillMove', 'IdleAnimations', '0F469B', 'pa_1HMKillMoveShortB'),
    @('EyesSane', 'TextureSets', '0242A0', 'EyesMaleHumanHazelBrown'), @('EyesMad', 'TextureSets', '097C1E', '_00E_MaleEyesPosessed'),
    @('MemoryFX', 'VisualEffects', '106ADC', 'MS04MemoryFXBody01VFX'),
    @('FadeOut', 'ImageSpaceAdapters', '0F756D', 'FadeToBlackImod'), @('BlackHold', 'ImageSpaceAdapters', '0F756E', 'FadeToBlackHoldImod'), @('FadeBack', 'ImageSpaceAdapters', '0F756F', 'FadeToBlackBackImod'),
    @('Heartbeat', 'SoundMarkers', '153B51', '_00E_MQ10a_HeartbeatM'), @('Whisper', 'SoundMarkers', '0824AD', '_00E_VisionGlimpseWhisperM'), @('Rattle', 'SoundMarkers', '0C91DF', '_00E_Casket_LockedSound'),
    @('Knock', 'SoundMarkers', '1067E5', '_00E_MQ07a_DoorBangM'), @('Stab', 'SoundMarkers', '0137D4', 'WPNImpactBladeVsFlesh'), @('BodyFall', 'SoundMarkers', '07BB9C', '_00E_NPCKillBodyfall'))) {
  if ((Read-Text (Find-Record (Join-Path $ref 'Skyrim') $o[1] $o[2])) -notmatch "(?m)^EditorID: $($o[3])$") { throw "$($o[2]) is not $($o[3])" }
  $props += @{ Name = $o[0]; Object = "$($o[2]):Skyrim.esm" }
}
$psc = Read-Text (Join-Path $repo 'src\WritingOnTheWall\Scripts\source\_TWW_CellarVision.psc')
$wanted = @([regex]::Matches($psc, '(?m)^\w+ Property (\w+) Auto$') | ForEach-Object { $_.Groups[1].Value } | Sort-Object)
$given = @($props | ForEach-Object { $_.Name } | Sort-Object)
if (($wanted -join ' ') -ne ($given -join ' ')) { throw "script properties '$($wanted -join ' ')' but the quest fills '$($given -join ' ')'" }
$quest = "FormKey: $(Fk $ID.CelQuest)`nEditorID: _TWW_CellarVision`nVirtualMachineAdapter:`n  Scripts:`n  - Name: _TWW_CellarVision`n    Properties:`n"
foreach ($p in ($props | Sort-Object { $_.Name })) { $quest += "    - MutagenObjectType: ScriptObjectProperty`n      Name: $($p.Name)`n      Object: $($p.Object)`n" }
$quest += "Flags:`n- StartGameEnabled`n- 0x10`nPriority: 50`nType: Misc`nFilter: Generic\`nStages:`n- Index: 5`n  Flags:`n  - StartUpStage`n  LogEntries:`n  - Flags: []`nNextAliasID: 0`n"
Write-Text (Path-Of 'Quests' '_TWW_CellarVision' $ID.CelQuest) $quest
Write-Seq
"cellar vision: $($props.Count) properties, $($LINES.Count) lines"
