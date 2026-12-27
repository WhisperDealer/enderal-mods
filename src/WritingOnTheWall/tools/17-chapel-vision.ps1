#requires -Version 5.1
<#
.SYNOPSIS
  The fourth vision of the monastery's last days: how the Abbot changed (EAMchapel 00145F). It starts when
  the player closes a container in the chapel with the Dock Tower Key taken from the dead Abbot.
  Run after 16 (its ghost is the pattern) and before 11. Run it again after 09, which writes the cell.

.DESCRIPTION
  A quest of its own, so a save that already runs the other visions is untouched. What it writes:
    three ghosts: the Abbot as at supper; a Magister with an Apothecarius' face; and the monster, with the
      body of the boss the player fought (Traits from the same template) and none of his factions, scripts or AI
    the Magister's two places, swapped by a Global: the foot of the stairs, and before the Abbot
    eight topics that are never offered to the player. The Abbot speaks all of his, unseen for the last.
  No trigger record: the quest script listens for the container menu. EAM's five bodies beside the pulpit
  (020BC2, 020BC3, 0B68D2-4) are hidden by the script until after the burning.
#>
[CmdletBinding()] param()
. (Join-Path $PSScriptRoot 'tww-common.ps1')
$esc = [regex]::Escape($EAM)
if (-not (Test-Path (Join-Path $repo 'src\WritingOnTheWall\Scripts\compiled\_TWW_ChapelVision.pex'))) { throw 'compile _TWW_ChapelVision.psc first' }

$LINES = @(
  @('Magister', 'Abbot, please. The Monastery is lost, we need to leave!'),
  @('Abbot', 'Nobody is leaving.'),
  @('Magister', 'They are dying out there!'),
  @('Abbot', 'The girl took back her stone. But I still hear it.'),
  @('Magister', 'Abbot... your hands.'),
  @('Abbot', "It burns. And then... it doesn't."),
  @('Abbot', 'Those from before, they knew a way. The stone showed me. The gifts from the winged ones.'),
  @('Abbot', 'Come closer, all of you. Let me cure you.'))

# ---------------------------------------------------------------- the room, asserted
$cellFile = Join-Path $eamTree "Cells\5\1\EAMchapel - 00145F_$EAM\RecordData.yaml"
Assert-NotOverridden '00145F' $EAM @('EAM')
$room = Read-Text $cellFile
if ($room -notmatch "(?m)^  FormKey: 042F60:$esc\n  Base: 042F5F:$esc\n(?:  [^\n]*\n)*?    Position: 508\.\d+, 187[01]\.\d+, 6[12]\.") { throw 'the Abbot does not stand at the pulpit' }
foreach ($h in '020BC2', '020BC3', '0B68D2', '0B68D3', '0B68D4', '0358EE') { if ($room -notmatch "(?m)^  FormKey: ${h}:$esc\n") { throw "$h is gone from the chapel" } }
$boss = Read-Text (Find-Record $eamTree 'Npcs' '042F5F')
if ($boss -notmatch '(?m)^Template: 13E805:Skyrim\.esm$' -or $boss -notmatch '(?m)^DefaultOutfit: 05F281:Skyrim\.esm$') { throw "the Abbot's body changed" }
if ($boss -notmatch "(?m)^    Item: 06D586:$esc$") { throw 'the Abbot no longer carries the Dock Tower Key' }

function Heading([double]$x, [double]$y, [double]$tx, [double]$ty) { $h = [Math]::Atan2($tx - $x, $ty - $y); if ($h -lt 0) { $h += 2 * [Math]::PI }; $h }
# where each stands: x, y and what he faces. The Abbot is turned between his book and the Magister.
$SPOTS = @(
  @('Abbot', $ID.ChaAbbotMarker, 508, 1871, 560, 1770),
  @('MagStart', $ID.ChaMagStart, 700, 1590, 620, 1790),
  @('MagUp', $ID.ChaMagUp, 608, 1800, 508, 1871),
  @('Monster', $ID.ChaMonsterMarker, 515, 1916, 580, 1800))
$at = @{}
foreach ($s in $SPOTS) {
  $z = Navmesh-Height $cellFile $s[2] $s[3]; if ($null -eq $z) { throw "the $($s[0]) marker is off the navmesh" }
  $at[$s[0]] = @("$(F $s[2]), $(F $s[3]), $(F $z)", "0, 0, $(F (Heading $s[2] $s[3] $s[4] $s[5]))")
}

# ---------------------------------------------------------------- packages
Write-Text (Path-Of 'Globals' '_TWW_ChapelMagisterPlace' $ID.ChaMagPlace) "MutagenObjectType: GlobalShort`nFormKey: $(Fk $ID.ChaMagPlace)`nEditorID: _TWW_ChapelMagisterPlace`nData: 0`n"
$walk = Read-Text (Path-Of 'Packages' '_TWW_KitchenQMWait' $ID.KitWaitPackage)
foreach ($p in @(@('_TWW_ChapelAbbotStand', $ID.ChaStandPackage, $ID.ChaAbbotMarker, -1), @('_TWW_ChapelMagisterWait', $ID.ChaMagWaitPackage, $ID.ChaMagStart, 0),
    @('_TWW_ChapelMagisterUp', $ID.ChaMagUpPackage, $ID.ChaMagUp, 1), @('_TWW_ChapelMonsterStand', $ID.ChaMonsterPackage, $ID.ChaMonsterMarker, -1))) {
  $t = Sub $walk '^FormKey: .+$' "FormKey: $(Fk $p[1])"
  $t = Sub $t '^EditorID: .+$' "EditorID: $($p[0])"
  $t = Sub $t '^        Link: .+$' "        Link: $(Fk $p[2])"
  $t = Sub $t '^PreferredSpeed: Walk$' 'PreferredSpeed: FastWalk'
  $cut = $t.IndexOf("`nConditions:`n"); if ($cut -lt 0) { throw 'the travel package has no conditions' }
  $t = $t.Substring(0, $cut + 1)
  if ($p[3] -ge 0) { $t += "Conditions:`n" + (Cond-Global (Fk $ID.ChaMagPlace) $p[3]) }
  Write-Text (Path-Of 'Packages' $p[0] $p[1]) $t
}

# ---------------------------------------------------------------- the ghosts
$pattern = Read-Text (Path-Of 'Npcs' '_TWW_AbbotGhost' $ID.AbbGhost)
foreach ($n in @(
    @('_TWW_ChapelAbbot', $ID.ChaAbbot, '1458AC', '_00E_MQ15_ExecutioneeOldGuy', '0812B5', 'Abbot', @($ID.ChaStandPackage)),
    @('_TWW_ChapelMagister', $ID.ChaMagister, '133D3A', '_00E_MQ12b_SC14_Apothekarius', '0812B5', 'Magister', @($ID.ChaMagUpPackage, $ID.ChaMagWaitPackage)),
    @('_TWW_ChapelMonster', $ID.ChaMonster, '13E805', '_38E_Boss_MustokDunkelhand', '05F281', 'Abbot', @($ID.ChaMonsterPackage)))) {
  Assert-NotOverridden $n[2] 'Skyrim.esm' @('EGO', 'LevelingRedoneEGO')   # referred to, not copied: only his body and voice are taken
  $face = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Npcs' $n[2])
  if ($face -notmatch "(?m)^EditorID: $($n[3])$" -or $face -match '(?m)^  - Female$' -or $face -match '(?m)^Template: ') { throw "$($n[2]) is not $($n[3]) with a body of his own" }
  $t = Sub $pattern '^FormKey: .+$' "FormKey: $(Fk $n[1])"
  $t = Sub $t '^EditorID: .+$' "EditorID: $($n[0])"
  $t = Sub $t '^Voice: .+$' ([regex]::Match($face, '(?m)^Voice: .+$').Value)
  $t = Sub $t '^Template: .+$' "Template: $($n[2]):Skyrim.esm"
  $race = [regex]::Match($face, '(?m)^Race: .+$').Value
  $skin = [regex]::Match($face, '(?m)^WornArmor: .+$').Value; if ($skin) { $race += "`n$skin" }
  $t = Sub $t '^Race: .+$' $race
  $t = Sub $t '^DefaultOutfit: .+$' "DefaultOutfit: $($n[4]):Skyrim.esm"
  $t = Sub $t '^  Value: Abbot$' "  Value: $($n[5])"
  $t = Sub $t '^Packages:\n(?:- .+\n)+' ("Packages:`n" + (($n[6] | ForEach-Object { "- $(Fk $_)`n" }) -join ''))
  Write-Text (Path-Of 'Npcs' $n[0] $n[1]) $t
}
Write-Text (Path-Of 'FormLists' '_TWW_ChapelVisionRefs' $ID.ChaVisionRefs) "FormKey: $(Fk $ID.ChaVisionRefs)`nEditorID: _TWW_ChapelVisionRefs`nItems:`n- $(Fk $ID.ChaAbbotRef)`n- $(Fk $ID.ChaMagisterRef)`n"

# ---------------------------------------------------------------- the cell: 09's refs stay, ours go in beside them
$refs = (Placed $ID.ChaAbbotRef '_TWW_ChapelAbbotREF' (Fk $ID.ChaAbbot) $at.Abbot[0] $at.Abbot[1] $true $true) +
  (Placed $ID.ChaMagisterRef '_TWW_ChapelMagisterREF' (Fk $ID.ChaMagister) $at.MagStart[0] $at.MagStart[1] $true $true) +
  (Placed $ID.ChaMonsterRef '_TWW_ChapelMonsterREF' (Fk $ID.ChaMonster) $at.Monster[0] $at.Monster[1] $true $true)
foreach ($s in $SPOTS) { $refs += Placed $s[1] "_TWW_Chapel$($s[0])Marker" '000034:Skyrim.esm' $at[$s[0]][0] $at[$s[0]][1] }
$refs += Placed $ID.ChaBook '_TWW_ChapelBookMarker' '000034:Skyrim.esm' '511, 1690, 146' ''   # The Path, open on the pulpit
Merge-Refs (Join-Path $tree "Cells\5\1\EAMchapel - 00145F_$EAM\RecordData.yaml") @('ChaAbbotRef', 'ChaMagisterRef', 'ChaMonsterRef', 'ChaAbbotMarker', 'ChaMagStart', 'ChaMagUp', 'ChaMonsterMarker', 'ChaBook') $refs

# ---------------------------------------------------------------- the lines
$props = @()
for ($i = 1; $i -le $LINES.Count; $i++) {
  $who = $ID.ChaAbbot; if ($LINES[$i - 1][0] -eq 'Magister') { $who = $ID.ChaMagister }
  $dir = Write-PlayerTopic $ID["ChaTopic$i"] "_TWW_ChapelVisionLine$i" '' $ID.ChaBranch $ID.ChaQuest
  Write-Info $dir $ID["ChaInfo$i"] (Info-Text $ID["ChaInfo$i"] @($LINES[$i - 1][1]) (Cond 'GetIsIDConditionData' @("Object: $(Fk $who)") '' 1))
  $props += @{ Name = "Line$i"; Object = (Fk $ID["ChaTopic$i"]) }
}
Write-Text (Path-Of 'DialogBranches' '_TWW_ChapelVisionBranch' $ID.ChaBranch) "FormKey: $(Fk $ID.ChaBranch)`nEditorID: _TWW_ChapelVisionBranch`nQuest: $(Fk $ID.ChaQuest)`nCategory: Player`nFlags: []`nStartingTopic: $(Fk $ID.ChaTopic1)`n"

# ---------------------------------------------------------------- the quest
foreach ($o in @(@('Abbot', 'ChaAbbotRef'), @('Magister', 'ChaMagisterRef'), @('Monster', 'ChaMonsterRef'), @('VisionRefs', 'ChaVisionRefs'), @('MagisterPlace', 'ChaMagPlace'),
    @('AbbotMarker', 'ChaAbbotMarker'), @('MagisterStart', 'ChaMagStart'), @('MonsterMarker', 'ChaMonsterMarker'), @('BookMarker', 'ChaBook'))) { $props += @{ Name = $o[0]; Object = (Fk $ID[$o[1]]) } }
# SureAI's records, each checked by EditorID. Every sound was measured: none is longer than 6 s but the heartbeat (17 s). 14892F, Calia's transformation, has no audio file in the game.
foreach ($o in @(
    @('Pain', 'IdleAnimations', '0D8735', 'IdleBracedPain'), @('Cower', 'IdleAnimations', '0EF94C', 'IdleCowerEnter'),
    @('RedShader', 'EffectShaders', '141D5C', '_00E_MQ14_SC03_MageRedPosessionShader'), @('FireShader', 'EffectShaders', '01B212', 'FireFXShader'), @('MemoryFX', 'VisualEffects', '106ADC', 'MS04MemoryFXBody01VFX'),
    @('BlackHold', 'ImageSpaceAdapters', '0F756E', 'FadeToBlackHoldImod'), @('FadeBack', 'ImageSpaceAdapters', '0F756F', 'FadeToBlackBackImod'),
    @('Heartbeat', 'SoundMarkers', '153B51', '_00E_MQ10a_HeartbeatM'), @('Whisper', 'SoundMarkers', '0824AD', '_00E_VisionGlimpseWhisperM'), @('ChangeSound', 'SoundMarkers', '0FF9E9', 'MAGVampireTransform01'),
    @('DustSound', 'SoundMarkers', '0EAEC2', 'NPCDragonPriestDeathDustBM'), @('FireBlast', 'SoundMarkers', '0ACE42', 'MAGDestructionFireballExplosionM'), @('FireStorm', 'SoundMarkers', '1496ED', 'FXExplosionFirestormNearM'),
    @('ManScream', 'SoundMarkers', '150105', '_00E_MQ11a_SC25_DalGalarScreamM'), @('FarScreams', 'SoundMarkers', '148977', '_00E_MQ16_EchoScreamsM'))) {
  if ((Read-Text (Find-Record (Join-Path $ref 'Skyrim') $o[1] $o[2])) -notmatch "(?m)^EditorID: $($o[3])$") { throw "$($o[2]) is not $($o[3])" }
  $props += @{ Name = $o[0]; Object = "$($o[2]):Skyrim.esm" }
}
$psc = Read-Text (Join-Path $repo 'src\WritingOnTheWall\Scripts\source\_TWW_ChapelVision.psc')
$wanted = @([regex]::Matches($psc, '(?m)^\w+ Property (\w+) Auto$') | ForEach-Object { $_.Groups[1].Value } | Sort-Object)
$given = @($props | ForEach-Object { $_.Name } | Sort-Object)
if (($wanted -join ' ') -ne ($given -join ' ')) { throw "script properties '$($wanted -join ' ')' but the quest fills '$($given -join ' ')'" }
$quest = "FormKey: $(Fk $ID.ChaQuest)`nEditorID: _TWW_ChapelVision`nVirtualMachineAdapter:`n  Scripts:`n  - Name: _TWW_ChapelVision`n    Properties:`n"
foreach ($p in ($props | Sort-Object { $_.Name })) { $quest += "    - MutagenObjectType: ScriptObjectProperty`n      Name: $($p.Name)`n      Object: $($p.Object)`n" }
$quest += "Flags:`n- StartGameEnabled`n- 0x10`nPriority: 50`nType: Misc`nFilter: Generic\`nStages:`n- Index: 5`n  Flags:`n  - StartUpStage`n  LogEntries:`n  - Flags: []`nNextAliasID: 0`n"
Write-Text (Path-Of 'Quests' '_TWW_ChapelVision' $ID.ChaQuest) $quest
Write-Seq
"chapel vision: $($props.Count) properties, $($LINES.Count) lines"
