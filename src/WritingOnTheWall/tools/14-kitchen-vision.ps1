#requires -Version 5.1
<#
.SYNOPSIS
  The second vision of the monastery's last days: the cook and the Quartermaster in EAM's kitchen
  (EAMkitchen 0022B0), played when the player touches the cooking pot after killing the Mad Cook.
  Run after 13 (its ghost and package are the patterns) and before 11.

.DESCRIPTION
  A quest of its own, so a save that already runs the Arcanist's vision is untouched. What it writes:
    two ghosts, each with a face and a VOICE TYPE through a Traits template: the cook's is the one
      EAM's Mad Cook takes his face from (VT_Male_Brigand01), the Quartermaster's a grey-haired
      citizen of Ark (VT_Male_Nobleman01). Neither template is ours, so the recordings go under
      those voice types' folders.
    packages swapped by two Globals; at the pot the cook's does nothing, and the script pins him to a
      marker there and plays the stirring on him (told to use a pot, he came up in the garden)
    eight topics that are never offered to the player
  The trigger is an activator with the invisible pot's model over EAM's cooking pot 003DD6, on the front of
  the hearth (03194A in the big fireplace is an ordinary one). A script on EAM's OWN ref worked in old
  saves, but in a new game the pot did not appear. The cell override carries our refs only.
  EAM's leg and hand in the pot (04EB1D, 04EB1F) are hidden by the script until after the murder.
#>
[CmdletBinding()] param()
. (Join-Path $PSScriptRoot 'tww-common.ps1')
$esc = [regex]::Escape($EAM)
$FS = 'Enderal - Forgotten Stories.esm'
foreach ($s in '_TWW_KitchenVision', '_TWW_KitchenPot') { if (-not (Test-Path (Join-Path $repo "src\WritingOnTheWall\Scripts\compiled\$s.pex"))) { throw "compile $s.psc first" } }

# ---------------------------------------------------------------- the lines
$LINES = @(
  @('QM', 'Water and turnips. Is this what you call supper?'),
  @('Cook', 'You told the Abbot I wasted the food. I warned him in autumn. You both laughed.'),
  @('QM', 'Someone has to take the blame. Better a cook than me.'),
  @('QM', 'You want to be useful? Then find more meat.'),
  @('Cook', 'More meat. Yes... yes, of course.'),
  @('QM', "What was that, cook? Wait... your eyes, they're-"),
  @('Cook', 'There. Plenty for everyone.'),
  @('Cook', 'And you said I was wasteful.'))

# ---------------------------------------------------------------- the room, asserted
$cellFile = Join-Path $eamTree "Cells\0\8\EAMkitchen - 0022B0_$EAM\RecordData.yaml"
Assert-NotOverridden '0022B0' $EAM @('EAM')
$room = Read-Text $cellFile
$potRef = [regex]::Match($room, "(?m)^- MutagenObjectType: PlacedObject\n  FormKey: 003DD6:$esc\n  Base: 108230:Skyrim\.esm\n  Placement:\n    Position: ([^,]+), ([^,]+), ([^\n]+)\n    Rotation: ([^\n]+)\n")
if (-not $potRef.Success) { throw 'the cooking pot 003DD6 moved' }
foreach ($o in @(@('03FCA8', "03FCA7:$esc", 'the Mad Cook'), @('04EB1D', '097D3C:Skyrim\.esm', 'the leg'), @('003DAD', '[0-9A-F]{6}:Skyrim\.esm', 'the inner door'))) {
  if ($room -notmatch "(?m)^  FormKey: $($o[0]):$esc\n(?:  [^\n]*\n)*?  Base: $($o[1])\n") { throw "$($o[2]) $($o[0]) is not in the kitchen" }
}
if ($room -notmatch "(?m)^  FormKey: 04EB1F:$esc\n") { throw 'the hand 04EB1F is not in the kitchen' }
if ((Read-Text (Find-Record $eamTree 'Npcs' '03FCA7')) -notmatch '(?m)^Template: 0450AC:Skyrim\.esm$') { throw "the Mad Cook's face no longer comes from 0450AC" }
$px = [double]::Parse($potRef.Groups[1].Value, $inv); $py = [double]::Parse($potRef.Groups[2].Value, $inv)

# Where everyone stands: x, y and what he faces. The Quartermaster comes from the inner door (0, -384).
function Heading([double]$x, [double]$y, [double]$tx, [double]$ty) { $h = [Math]::Atan2($tx - $x, $ty - $y); if ($h -lt 0) { $h += 2 * [Math]::PI }; $h }
$SPOTS = @(
  @('Wait', $ID.KitWaitMarker, 0, -335, $px, $py),
  @('Pot', $ID.KitPotMarker, -22, -118, $px, ($py + 20)),
  @('Leave', $ID.KitLeaveMarker, 0, -310, 0, -450),
  @('Turn', $ID.KitTurnMarker, 0, -320, 14, -250),
  @('Stalk', $ID.KitStalkMarker, 10, -245, 0, -320))   # Turn and Stalk are moved by the script to wherever he has got to
$at = @{}
foreach ($s in $SPOTS) {
  $z = Navmesh-Height $cellFile $s[2] $s[3]; if ($null -eq $z) { throw "the $($s[0]) marker is off the navmesh" }
  $at[$s[0]] = @("$(F $s[2]), $(F $s[3]), $(F $z)", "0, 0, $(F (Heading $s[2] $s[3] $s[4] $s[5]))")
}
$cookZ = Navmesh-Height $cellFile $px ($py - 30); if ($null -eq $cookZ) { throw 'the cook starts off the navmesh' }

# ---------------------------------------------------------------- small records
foreach ($g in @(@('_TWW_KitchenCookPlace', $ID.KitCookPlace), @('_TWW_KitchenQMPlace', $ID.KitQMPlace))) { Write-Text (Path-Of 'Globals' $g[0] $g[1]) "MutagenObjectType: GlobalShort`nFormKey: $(Fk $g[1])`nEditorID: $($g[0])`nData: 0`n" }
Write-Text (Path-Of 'FormLists' '_TWW_KitchenVisionRefs' $ID.KitVisionRefs) "FormKey: $(Fk $ID.KitVisionRefs)`nEditorID: _TWW_KitchenVisionRefs`nItems:`n- $(Fk $ID.KitCookRef)`n- $(Fk $ID.KitQMRef)`n"

# the game's own kill-scene sounds have no marker a script can play
foreach ($s in @(@('_TWW_KitchenChopM', $ID.KitSndChop, '0E8E8B', 'NPCKillChop'), @('_TWW_KitchenGoreM', $ID.KitSndGore, '0DAB82', 'NPCKillGore'), @('_TWW_KitchenBonesM', $ID.KitSndBones, '0F7B61', 'PHYBodyBonesH'), @('_TWW_KitchenPullM', $ID.KitSndPull, '0DAB7F', 'NPCKillStabOut'))) {
  if ((Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'SoundDescriptors' $s[2])) -notmatch "(?m)^EditorID: $($s[3])$") { throw "$($s[2]) is not $($s[3])" }
  Write-Text (Path-Of 'SoundMarkers' $s[0] $s[1]) "FormKey: $(Fk $s[1])`nEditorID: $($s[0])`nSoundDescriptor: $($s[2]):Skyrim.esm`n"
}

# ---------------------------------------------------------------- packages
$walk = Read-Text (Path-Of 'Packages' '_TWW_ArcanistFaceDoor' $ID.ArcDoorPackage)
foreach ($p in @(
    @('_TWW_KitchenQMWait', $ID.KitWaitPackage, $ID.KitWaitMarker, $ID.KitQMPlace, 0), @('_TWW_KitchenQMToPot', $ID.KitPotPackage, $ID.KitPotMarker, $ID.KitQMPlace, 1),
    @('_TWW_KitchenQMLeave', $ID.KitLeavePackage, $ID.KitLeaveMarker, $ID.KitQMPlace, 2), @('_TWW_KitchenQMTurn', $ID.KitTurnPackage, $ID.KitTurnMarker, $ID.KitQMPlace, 3),
    @('_TWW_KitchenCookStalk', $ID.KitStalkPackage, $ID.KitStalkMarker, $ID.KitCookPlace, 1))) {
  $t = Sub $walk '^FormKey: .+$' "FormKey: $(Fk $p[1])"
  $t = Sub $t '^EditorID: .+$' "EditorID: $($p[0])"
  $t = Sub $t '^        Link: .+$' "        Link: $(Fk $p[2])"
  if ($p[0] -like '*Stalk') { $t = Sub $t '^- PreferredSpeed$' "- PreferredSpeed`n- WeaponDrawn"; $t = Sub $t '^PreferredSpeed: Walk$' 'PreferredSpeed: FastWalk' }
  $cut = $t.IndexOf("`nConditions:`n"); if ($cut -lt 0) { throw 'the travel package has no conditions' }
  Write-Text (Path-Of 'Packages' $p[0] $p[1]) ($t.Substring(0, $cut + 1) + "Conditions:`n" + (Cond-Global (Fk $p[3]) $p[4]))
}
# at the pot: SureAI's DoNothing, as in the Warden's tower (21). He must have a package: without one he gets the game's
# default, a sandbox that sends a man to furniture (2026-12-28).
$stir = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Packages' '13C405')
if ($stir -notmatch '(?m)^PackageTemplate: 0654E2:Skyrim\.esm$') { throw '13C405 is no longer a DoNothing package' }
$stir = Sub $stir '^Conditions:\n(?:(?:- |  )[^\n]*\n)+' ''
# no chatter and nothing that interrupts him, as in SureAI's UseFurnitureNoIdleChatter
$stir = Sub $stir '^Unknown: 120\nInteruptFlags:\n(?:- [^\n]+\n)+' ''
$stir = Sub $stir '^Type: Package$' "Flags:`n- IgnoreCombat`n- NoCombatAlert`nType: Package"
$stir = Sub $stir '^FormKey: .+$' "FormKey: $(Fk $ID.KitStirPackage)"
$stir = Sub $stir '^EditorID: .+$' 'EditorID: _TWW_KitchenCookStir'
$stir = Sub $stir '^Version2: \d+\n' ''
Write-Text (Path-Of 'Packages' '_TWW_KitchenCookStir' $ID.KitStirPackage) ($stir.TrimEnd("`n") + "`nConditions:`n" + (Cond-Global (Fk $ID.KitCookPlace) 0))

# ---------------------------------------------------------------- the ghosts: the Arcanist's, with another face
$cleaver = "01C742:$FS"
if ((Read-Text (Find-Record (Join-Path $ref 'EnderalFS') 'Weapons' '01C742')) -notmatch '(?m)^EditorID: _05E_45_Unique_BloodyCleaver$') { throw '01C742 is not the cleaver' }
$pattern = Read-Text (Path-Of 'Npcs' '_TWW_ArcanistGhost' $ID.ArcGhost)
foreach ($n in @(
    @('_TWW_KitchenCookGhost', $ID.KitCookGhost, '0450AC', 'BarkeepClothes01', 'Cook', @($ID.KitStalkPackage, $ID.KitStirPackage), $cleaver),
    @('_TWW_KitchenQMGhost', $ID.KitQMGhost, '0E95D2', 'FineClothesOutfit02', 'Quartermaster', @($ID.KitTurnPackage, $ID.KitLeavePackage, $ID.KitPotPackage, $ID.KitWaitPackage), ''))) {
  $root = 'Skyrim'; if (@(Get-ChildItem -LiteralPath (Join-Path $ref 'EnderalFS\Npcs') -Filter "*$($n[2])_*").Count) { $root = 'EnderalFS' }   # the winning copy
  $face = Read-Text (Find-Record (Join-Path $ref $root) 'Npcs' $n[2])
  if ($face -match '(?m)^  - Female$' -or $face -match '(?m)^Template: ') { throw "$($n[2]) is a woman or takes his face from someone else" }
  $race = [regex]::Match($face, '(?m)^Race: (.+)$').Groups[1].Value; $voice = [regex]::Match($face, '(?m)^Voice: (.+)$').Groups[1].Value
  $outfit = @(Get-ChildItem -LiteralPath (Join-Path $ref 'Skyrim\Outfits') -Filter "$($n[3]) - *"); if ($outfit.Count -ne 1) { throw "outfit $($n[3])?" }
  $t = Sub $pattern '^FormKey: .+$' "FormKey: $(Fk $n[1])"
  $t = Sub $t '^EditorID: .+$' "EditorID: $($n[0])"
  $t = Sub $t '^Voice: .+$' "Voice: $voice"
  $t = Sub $t '^Template: .+$' "Template: $($n[2]):Skyrim.esm"
  $t = Sub $t '^Race: .+$' "Race: $race"
  $t = Sub $t '^AttackRace: .+\n' ''
  $t = Sub $t '^Packages:\n(?:- .+\n)+' ("Packages:`n" + (($n[5] | ForEach-Object { "- $(Fk $_)`n" }) -join ''))
  $t = Sub $t '^  Value: Arcanist$' "  Value: $($n[4])"
  $t = Sub $t '^DefaultOutfit: .+$' "DefaultOutfit: $([regex]::Match($outfit[0].Name, ' - ([0-9A-F]{6})_').Groups[1].Value):Skyrim.esm"
  # the template gives the face; the Arcanist's own features go
  $t = Sub $t '^HeadParts:\n(?:- .+\n)+HairColor: .+\n' ''
  $t = Sub $t '^HeadTexture: .+\n(?:.*\n)*\z' ''
  if ($n[6]) { $t = Sub $t '^AIData:$' "Items:`n- Item:`n    Item: $($n[6])`n    Count: 1`nAIData:" }
  Write-Text (Path-Of 'Npcs' $n[0] $n[1]) $t
}

# ---------------------------------------------------------------- the cell
if ((Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Furniture' '10BFE3')) -notmatch '(?m)^EditorID: CraftingCookingPotInvisible$') { throw '10BFE3 is not the invisible pot' }
$refs = (Placed $ID.KitCookRef '_TWW_KitchenCookREF' (Fk $ID.KitCookGhost) "$(F $px), $(F ($py - 30)), $(F $cookZ)" $potRef.Groups[4].Value $true $true) +
  (Placed $ID.KitQMRef '_TWW_KitchenQMREF' (Fk $ID.KitQMGhost) $at.Wait[0] $at.Wait[1] $true $true) +
  (Placed $ID.KitStove '_TWW_KitchenStove' '000034:Skyrim.esm' "$($potRef.Groups[1].Value), $($potRef.Groups[2].Value), $($potRef.Groups[3].Value)" $potRef.Groups[4].Value $true)
foreach ($s in $SPOTS) { $refs += Placed $s[1] "_TWW_Kitchen$($s[0])Marker" '000034:Skyrim.esm' $at[$s[0]][0] $at[$s[0]][1] }
# the pot in front of the furniture's origin, where the soup is
$rot = [double]::Parse($potRef.Groups[4].Value.Split(',')[2], $inv)
$refs += Placed $ID.KitSoupMarker '_TWW_KitchenSoupMarker' '000034:Skyrim.esm' "$(F ($px + 45 * [Math]::Sin($rot))), $(F ($py + 45 * [Math]::Cos($rot))), 88" ''
# Larger than the pot by 15 per cent AROUND THE POT'S OWN MIDDLE, so that the crosshair meets it first from every side. Until
# 2026-12-27 it was scaled about the furniture's origin near the floor, which lifted it, and a third of the lines of sight met the
# real pot first: the player stirred it (seen in game). The middle is that of the pot's collision, measured in a cell render.
$pz = [double]::Parse($potRef.Groups[3].Value, $inv); $grow = 1.15; $mx = 50.0; $my = -53.9; $mz = 62.0
if ([Math]::Abs($px - 58.15136) -gt 0.01 -or [Math]::Abs($py + 99.625824) -gt 0.01 -or [Math]::Abs($pz - 6.3680243) -gt 0.01) { throw 'the pot moved: measure its middle again' }
$pot = Placed $ID.KitPotTrigger '_TWW_KitchenPotTrigger' (Fk $ID.KitPotAct) "$(F ($mx - $grow * ($mx - $px))), $(F ($my - $grow * ($my - $py))), $(F ($mz - $grow * ($mz - $pz)))" $potRef.Groups[4].Value
$refs += Sub $pot '^  Placement:$' "  Scale: $(F $grow)`n  Placement:"
$inv10 = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Furniture' '10BFE3')
$shape = [regex]::Match($inv10, '(?m)^ObjectBounds:\n  First: [^\n]+\n  Second: [^\n]+\n').Value; $model = [regex]::Match($inv10, '(?m)^Model:\n  File: [^\n]+\n  Data: [^\n]+\n').Value
if (-not $shape -or -not $model) { throw 'the invisible pot has no bounds or model' }
Write-Text (Path-Of 'Activators' '_TWW_KitchenPotAct' $ID.KitPotAct) ("FormKey: $(Fk $ID.KitPotAct)`nEditorID: _TWW_KitchenPotAct`nVirtualMachineAdapter:`n  Scripts:`n  - Name: _TWW_KitchenPot`n    Properties:`n    - MutagenObjectType: ScriptObjectProperty`n      Name: Vision`n      Object: $(Fk $ID.KitQuest)`n" + $shape + "Name:`n" + (English 'Cooking Pot' '  ') + $model + "MarkerColor: '#00CC4C33'`nActivateTextOverride:`n" + (English 'Examine' '  ') + "Flags: []`n")
Write-Text (Join-Path $tree "Cells\0\8\EAMkitchen - 0022B0_$EAM\RecordData.yaml") ((Cell-Header $cellFile) + "Persistent:`n" + $refs)

# ---------------------------------------------------------------- the lines
$props = @()
for ($i = 1; $i -le $LINES.Count; $i++) {
  $who = $ID.KitCookGhost; if ($LINES[$i - 1][0] -eq 'QM') { $who = $ID.KitQMGhost }
  $dir = Write-PlayerTopic $ID["KitTopic$i"] "_TWW_KitchenVisionLine$i" '' $ID.KitBranch $ID.KitQuest
  Write-Info $dir $ID["KitInfo$i"] (Info-Text $ID["KitInfo$i"] @($LINES[$i - 1][1]) (Cond 'GetIsIDConditionData' @("Object: $(Fk $who)") '' 1))
  $props += @{ Name = "Line$i"; Object = (Fk $ID["KitTopic$i"]) }
}
Write-Text (Path-Of 'DialogBranches' '_TWW_KitchenVisionBranch' $ID.KitBranch) "FormKey: $(Fk $ID.KitBranch)`nEditorID: _TWW_KitchenVisionBranch`nQuest: $(Fk $ID.KitQuest)`nCategory: Player`nFlags: []`nStartingTopic: $(Fk $ID.KitTopic1)`n"

# ---------------------------------------------------------------- the quest
$props += @(
  @{ Name = 'Cook'; Object = (Fk $ID.KitCookRef) }, @{ Name = 'Quartermaster'; Object = (Fk $ID.KitQMRef) }, @{ Name = 'VisionRefs'; Object = (Fk $ID.KitVisionRefs) },
  @{ Name = 'Stove'; Object = (Fk $ID.KitStove) }, @{ Name = 'TurnMarker'; Object = (Fk $ID.KitTurnMarker) },
  @{ Name = 'StalkMarker'; Object = (Fk $ID.KitStalkMarker) }, @{ Name = 'CookPlace'; Object = (Fk $ID.KitCookPlace) }, @{ Name = 'QuartermasterPlace'; Object = (Fk $ID.KitQMPlace) },
  @{ Name = 'Cleaver'; Object = $cleaver })
# SureAI's records, each checked by EditorID
foreach ($o in @(
    @('AddIngredient', 'IdleAnimations', '103278', 'IdleCraftingCookingPotAddIngredient'), @('MemoryFX', 'VisualEffects', '106ADC', 'MS04MemoryFXBody01VFX'),
    @('FadeOut', 'ImageSpaceAdapters', '0F756D', 'FadeToBlackImod'), @('BlackHold', 'ImageSpaceAdapters', '0F756E', 'FadeToBlackHoldImod'), @('FadeBack', 'ImageSpaceAdapters', '0F756F', 'FadeToBlackBackImod'),
    @('Heartbeat', 'SoundMarkers', '153B51', '_00E_MQ10a_HeartbeatM'), @('Whisper', 'SoundMarkers', '0824AD', '_00E_VisionGlimpseWhisperM'), @('AxeFlesh', 'SoundMarkers', '01939D', 'WPNImpactAxeVsFlesh'),
    @('BodyFall', 'SoundMarkers', '07BB9C', '_00E_NPCKillBodyfall'))) {
  if ((Read-Text (Find-Record (Join-Path $ref 'Skyrim') $o[1] $o[2])) -notmatch "(?m)^EditorID: $($o[3])$") { throw "$($o[2]) is not $($o[3])" }
  $props += @{ Name = $o[0]; Object = "$($o[2]):Skyrim.esm" }
}
$psc = Read-Text (Join-Path $repo 'src\WritingOnTheWall\Scripts\source\_TWW_KitchenVision.psc')
$wanted = @([regex]::Matches($psc, '(?m)^\w+(?: \w+)? Property (\w+) Auto$') | ForEach-Object { $_.Groups[1].Value } | Sort-Object)
$given = @($props | ForEach-Object { $_.Name } | Sort-Object)
if (($wanted -join ' ') -ne ($given -join ' ')) { throw "script properties '$($wanted -join ' ')' but the quest fills '$($given -join ' ')'" }
$quest = "FormKey: $(Fk $ID.KitQuest)`nEditorID: _TWW_KitchenVision`nVirtualMachineAdapter:`n  Scripts:`n  - Name: _TWW_KitchenVision`n    Properties:`n"
foreach ($p in ($props | Sort-Object { $_.Name })) { $quest += "    - MutagenObjectType: ScriptObjectProperty`n      Name: $($p.Name)`n      Object: $($p.Object)`n" }
$quest += "Flags:`n- StartGameEnabled`n- 0x10`nPriority: 50`nType: Misc`nFilter: Generic\`nStages:`n- Index: 5`n  Flags:`n  - StartUpStage`n  LogEntries:`n  - Flags: []`nNextAliasID: 0`n"
Write-Text (Path-Of 'Quests' '_TWW_KitchenVision' $ID.KitQuest) $quest
Write-Seq
"kitchen vision: $($props.Count) properties, $($LINES.Count) lines, pot at $($potRef.Groups[1].Value), $($potRef.Groups[2].Value)"
