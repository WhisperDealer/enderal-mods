#requires -Version 5.1
<#
.SYNOPSIS
  Visions of the monastery's last days. First one: the dead Arcanist in EAM's Warmth Room
  (EAMwarmthroom 002F9F), played when the player touches his body. Run after 09 (which puts the
  script and the voice type on the body's NPC record) and before 11.

.DESCRIPTION
  The effect is SureAI's: _00E_VisionControl.VisionEffectNoTimestop, called from
  _TSC_ArcanistVision.psc. This script writes what the scene needs:
    the quest that owns script and lines (StartGameEnabled, so Say() has a running quest)
    the ghost: his own face through a Traits template on EAM's NPC 0BE5E0, placed initially disabled
    two packages, one at the fire and one that walks him to where he dies, swapped by a Global
    three burning fires over EAM's three dead ones, under an initially disabled enable parent
    five topics without a TopLevel branch (never offered to the player), as MQ17's vision branch is
  The cell override carries the cell's header and our refs only.
#>
[CmdletBinding()] param()
. (Join-Path $PSScriptRoot 'tsc-common.ps1')
$esc = [regex]::Escape($EAM)
function Path-Of([string]$group, [string]$edid, [int]$id) { Join-Path $tree ('{0}\{1} - {2:X6}_{3}.yaml' -f $group, $edid, $id, $ESP) }
foreach ($s in '_TSC_ArcanistVision', '_TSC_ArcanistBody') { if (-not (Test-Path (Join-Path $repo "src\MasterTomes\Scripts\compiled\$s.pex"))) { throw "compile $s.psc first" } }

# ---------------------------------------------------------------- the lines (Otto, one continuous read)
$LINES = @(
  'Forty-one logs. I can still count them. So I am still myself.',
  'I warned the Abbot... letting them in was a bad idea.',
  'Thirty-eight... thirty-nine... No. No, there were forty-one.',
  'An hour ago I was afraid of them. Now I only want to open the door.',
  'Forty-one. Let it be now, while I still know the number.')

# ---------------------------------------------------------------- the room, asserted
$cellFile = Join-Path $eamTree "Cells\1\9\EAMwarmthroom - 002F9F_$EAM\RecordData.yaml"
Assert-NotOverridden '002F9F' $EAM @('EAM')
$room = Read-Text $cellFile
if ($room -notmatch "(?m)^  FormKey: 003137:$esc\n(?:  [^\n]*\n)*?  Base: 037E41:Skyrim\.esm\n(?:  [^\n]*\n|    [^\n]*\n)*?    Position: 256, 192, ") { throw 'the Warmth Room door 003137 moved' }
$dead = @([regex]::Matches($room, "(?m)^  Base: 03BD2E:Skyrim\.esm\n  Scale: [^\n]+\n  Placement:\n    Position: ([^\n]+)\n(?:    Rotation: ([^\n]+)\n)?"))
if ($dead.Count -ne 3) { throw "expected 3 burnt-out fires, found $($dead.Count)" }
$body = [regex]::Match($room, "(?m)^  Base: 0BE5E0:$esc\n(?:  [^\n]*\n)*?    Position: ([^,]+), ([^,]+), ")
if (-not $body.Success) { throw 'the Arcanist is not in the Warmth Room' }

# On the south platform, between the benches (front edge y -320) and the fire pit, level with the
# one fire that still burns (-60, -130) and about 140 units from the body, off the player's way in.
$gx = -60.0; $gy = -284.0; $gz = 34.0
if ($null -eq (Navmesh-Height $cellFile $gx $gy)) { throw 'the ghost stands off the navmesh' }
$toBody = [Math]::Sqrt([Math]::Pow($gx - [double]::Parse($body.Groups[1].Value, $inv), 2) + [Math]::Pow($gy - [double]::Parse($body.Groups[2].Value, $inv), 2))
if ($toBody -lt 100 -or $toBody -gt 250) { throw "the ghost is $toBody units from the body" }
# Where he walks to and dies: the corpse. The script moves this marker to the corpse's feet as they
# really lie; this is the place it falls back on. Clockwise from +y, facing the door.
$bx = [double]::Parse($body.Groups[1].Value, $inv); $by = [double]::Parse($body.Groups[2].Value, $inv)
$bz = Navmesh-Height $cellFile $bx $by; if ($null -eq $bz) { throw 'the corpse is off the navmesh' }
$toDoor = [Math]::Atan2(256 - $bx, 192 - $by)
# The player's place if he stands in the way: open floor north-east of the corpse, facing it.
$vx = 175.0; $vy = -110.0; $vz = Navmesh-Height $cellFile $vx $vy; if ($null -eq $vz) { throw 'the view marker is off the navmesh' }
$toCorpse = [Math]::Atan2($bx - $vx, $by - $vy); if ($toCorpse -lt 0) { $toCorpse += 2 * [Math]::PI }

# ---------------------------------------------------------------- small records
Write-Text (Path-Of 'VoiceTypes' '_TSC_VT_Arcanist' $ID.ArcVoice) "FormKey: $(Fk $ID.ArcVoice)`nEditorID: _TSC_VT_Arcanist`n"
Write-Text (Path-Of 'Globals' '_TSC_ArcanistTurned' $ID.ArcTurned) "MutagenObjectType: GlobalShort`nFormKey: $(Fk $ID.ArcTurned)`nEditorID: _TSC_ArcanistTurned`nData: 0`n"
Write-Text (Path-Of 'FormLists' '_TSC_ArcanistVisionRefs' $ID.ArcVisionRefs) "FormKey: $(Fk $ID.ArcVisionRefs)`nEditorID: _TSC_ArcanistVisionRefs`nItems:`n- $(Fk $ID.ArcGhostRef)`n"

# ---------------------------------------------------------------- packages: Talia's travel package (08, itself SureAI's)
$walk = Read-Text (Path-Of 'Packages' '_TSC_TaliaWalkToTable' $ID.WalkPackage)
foreach ($p in @(@('_TSC_ArcanistFaceFire', $ID.ArcFacePackage, $ID.ArcFireMarker, 0), @('_TSC_ArcanistFaceDoor', $ID.ArcDoorPackage, $ID.ArcDoorMarker, 1))) {
  $t = Sub $walk '^FormKey: .+$' "FormKey: $(Fk $p[1])"
  $t = Sub $t '^EditorID: .+$' "EditorID: $($p[0])"
  $t = Sub $t '^        Link: .+$' "        Link: $(Fk $p[2])"
  $t = Sub $t '^PreferredSpeed: .+$' 'PreferredSpeed: Walk'
  $t = Sub $t '^- HellosToPlayer\n' ''
  $cut = $t.IndexOf("`nConditions:`n"); if ($cut -lt 0) { throw 'the travel package has no conditions' }
  $t = $t.Substring(0, $cut + 1) + "Conditions:`n" + (Cond-Global (Fk $ID.ArcTurned) $p[3])
  Write-Text (Path-Of 'Packages' $p[0] $p[1]) $t
}

# ---------------------------------------------------------------- the ghost
$bodyOverride = Read-Text (Find-Record $tree 'Npcs' '0BE5E0')
if ($bodyOverride -notmatch "(?m)^Voice: $([regex]::Escape((Fk $ID.ArcVoice)))$" -or $bodyOverride -notmatch '(?m)^  - Name: _TSC_ArcanistBody$') { throw 'run 09-cloister-quest.ps1 first' }
$ghost = $bodyOverride
$ghost = Sub $ghost '^FormKey: .+$' "FormKey: $(Fk $ID.ArcGhost)"
$ghost = Sub $ghost '^IsCompressed: True\nMajorRecordFlagsRaw: 262144\n' ''
$ghost = Sub $ghost '^EditorID: .+$' 'EditorID: _TSC_ArcanistGhost'
$ghost = Sub $ghost '^SkyrimMajorRecordFlags:\n- Compressed\n' ''
$ghost = Sub $ghost '^VirtualMachineAdapter:\n(?:  [^\n]*\n)+' ''
$ghost = Sub $ghost '^  DispositionBase: 35\n' "  DispositionBase: 35`n  TemplateFlags:`n  - Traits`n"
$ghost = Sub $ghost '^Race:' "Template: 0BE5E0:$EAM`nRace:"
$ghost = Sub $ghost '^Class:' "Packages:`n- $(Fk $ID.ArcDoorPackage)`n- $(Fk $ID.ArcFacePackage)`nClass:"
$ghost = Sub $ghost '^MajorFlags:\n- 0x40000\n?' ''
Write-Text (Path-Of 'Npcs' '_TSC_ArcanistGhost' $ID.ArcGhost) $ghost

# ---------------------------------------------------------------- the cell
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
$spot = "$(F $gx), $(F $gy), $(F $gz)"
$refs = (Placed $ID.ArcGhostRef '_TSC_ArcanistGhostREF' (Fk $ID.ArcGhost) $spot '' $true $true) +
  (Placed $ID.ArcFireMarker '_TSC_ArcanistFireMarker' '000034:Skyrim.esm' $spot '') +
  (Placed $ID.ArcDoorMarker '_TSC_ArcanistDoorMarker' '000034:Skyrim.esm' "$(F $bx), $(F $by), $(F $bz)" "0, 0, $(F $toDoor)") +
  (Placed $ID.ArcViewMarker '_TSC_ArcanistViewMarker' '000034:Skyrim.esm' "$(F $vx), $(F $vy), $(F $vz)" "0, 0, $(F $toCorpse)") +
  (Placed $ID.ArcWarmParent '_TSC_ArcanistWarmParent' '00003B:Skyrim.esm' '-60, -130, 45' '' $true)
$fires = @($ID.ArcFire1, $ID.ArcFire2, $ID.ArcFire3)
for ($i = 0; $i -lt 3; $i++) { $refs += Placed $fires[$i] "_TSC_ArcanistFire$($i + 1)" '04318B:Skyrim.esm' $dead[$i].Groups[1].Value $dead[$i].Groups[2].Value $false $false $ID.ArcWarmParent }
Write-Text (Join-Path $tree "Cells\1\9\EAMwarmthroom - 002F9F_$EAM\RecordData.yaml") ((Cell-Header $cellFile) + "Persistent:`n" + $refs)

# ---------------------------------------------------------------- the lines
$branchLinks = @()
for ($i = 1; $i -le 5; $i++) {
  $dir = Write-PlayerTopic $ID["ArcTopic$i"] "_TSC_ArcanistVisionLine$i" '' $ID.ArcBranch $ID.Visions
  Write-Info $dir $ID["ArcInfo$i"] (Info-Text $ID["ArcInfo$i"] @($LINES[$i - 1]) (Cond 'GetIsIDConditionData' @("Object: $(Fk $ID.ArcGhost)") '' 1))
  $branchLinks += @{ Name = "Line$i"; Object = (Fk $ID["ArcTopic$i"]) }
}
Write-Text (Path-Of 'DialogBranches' '_TSC_ArcanistBranch' $ID.ArcBranch) "FormKey: $(Fk $ID.ArcBranch)`nEditorID: _TSC_ArcanistBranch`nQuest: $(Fk $ID.Visions)`nCategory: Player`nFlags: []`nStartingTopic: $(Fk $ID.ArcTopic1)`n"

# ---------------------------------------------------------------- the quest
# SureAI's records, each checked by EditorID
$outside = @(
  @('IdleWarmHandsCrouched', 'IdleAnimations', '0E8643', 'IdleWarmHandsCrouched'), @('IdleStop_Loose', 'IdleAnimations', '10D9EE', 'IdleStop_Loose'),
  @('IdleDrinkPotion', 'IdleAnimations', '0D33B0', 'IdleDrinkPotion'), @('MemoryFX', 'VisualEffects', '106ADC', 'MS04MemoryFXBody01VFX'),
  @('WindLoop', 'SoundMarkers', '0DCE88', 'AMBWindSnowBlowingLP'), @('Scream', 'SoundMarkers', '148977', '_00E_MQ16_EchoScreamsM'),
  @('Knock', 'SoundMarkers', '1067E5', '_00E_MQ07a_DoorBangM'), @('Drink', 'SoundMarkers', '0813BB', '_00E_NPCUncorkPotionAndDrinkM'),
  @('BottleBreak', 'SoundMarkers', '0A5EDF', '_00E_MAGBottleBreak'))
$props = @($branchLinks) + @(
  @{ Name = 'Ghost'; Object = (Fk $ID.ArcGhostRef) }, @{ Name = 'VisionRefs'; Object = (Fk $ID.ArcVisionRefs) },
  @{ Name = 'WarmParent'; Object = (Fk $ID.ArcWarmParent) }, @{ Name = 'Turned'; Object = (Fk $ID.ArcTurned) }, @{ Name = 'DoorRef'; Object = "003137:$EAM" })
foreach ($o in $outside) {
  if ((Read-Text (Find-Record (Join-Path $ref 'Skyrim') $o[1] $o[2])) -notmatch "(?m)^EditorID: $($o[3])$") { throw "$($o[2]) is not $($o[3])" }
  $props += @{ Name = $o[0]; Object = "$($o[2]):Skyrim.esm" }
}
$psc = Read-Text (Join-Path $repo 'src\MasterTomes\Scripts\source\_TSC_ArcanistVision.psc')
$wanted = @([regex]::Matches($psc, '(?m)^\w+(?: \w+)? Property (\w+) Auto$') | ForEach-Object { $_.Groups[1].Value } | Sort-Object)
$given = @($props | ForEach-Object { $_.Name } | Sort-Object)
if (($wanted -join ' ') -ne ($given -join ' ')) { throw "script properties '$($wanted -join ' ')' but the quest fills '$($given -join ' ')'" }
$quest = "FormKey: $(Fk $ID.Visions)`nEditorID: _TSC_MonasteryVisions`nVirtualMachineAdapter:`n  Scripts:`n  - Name: _TSC_ArcanistVision`n    Properties:`n"
foreach ($p in ($props | Sort-Object { $_.Name })) { $quest += "    - MutagenObjectType: ScriptObjectProperty`n      Name: $($p.Name)`n      Object: $($p.Object)`n" }
$quest += "Flags:`n- StartGameEnabled`n- 0x10`nPriority: 50`nType: Misc`nFilter: Generic\`nStages:`n- Index: 5`n  Flags:`n  - StartUpStage`n  LogEntries:`n  - Flags: []`nNextAliasID: 0`n"
Write-Text (Path-Of 'Quests' '_TSC_MonasteryVisions' $ID.Visions) $quest
Write-Seq
"ghost at $spot, $([Math]::Round($toBody)) units from the body, door at $([Math]::Round($toDoor * 180 / [Math]::PI)) degrees; $($props.Count) properties"
