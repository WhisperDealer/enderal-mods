#requires -Version 5.1
<#
.SYNOPSIS
  Four visions in the Experimenter's room in Fortress Rockwatch: "The Name" (the caged corpse), "The Third Circle"
  (the bed), "The Empty Chair" (the throne), "A Lamp" (the toy ship). After 05, which wipes what this writes into dialogue and that cell.
.DESCRIPTION
  They play once he is dead, while the player looks for what is left of him. The ship's is the only one the quest
  needs, and its end fills the stone. The scenes are in _THM_Visions.psc.
  SureAI's: the maimed corpse 01EC0C in the hanging cage 03CFBD, the enchanter with a filled Grand Soul Gem, the bed
  under icicles, the toy ship, the chair by the shelf. The script takes the snow, ice and rubble away for as long as
  a vision lasts; under them the floor is level at about 1066, which is where the marks stand.
  Ours: a living Corvan and Isra (made for each scene), a man in the cage, a boy who is only heard, a lamp, a chair
  by the bed, solid, invisible boxes over the cage, the bed and the throne to touch, a mage, and a harmless copy of
  the boss. The shade has the wisp's body, which has no sitting animation: hence a throne he has no use for.
#>
[CmdletBinding()] param()
. (Join-Path $PSScriptRoot 'thm-common.ps1')
$sky = Join-Path $ref 'Skyrim'; $fsTree = Join-Path $ref 'EnderalFS'
$VQ = Fk $ID.VisQuest
$psc = Read-Text (Join-Path $repo 'src\HollowMan\Scripts\source\_THM_Visions.psc')
foreach ($s in '_THM_Visions', '_THM_VisionTrigger') { if (-not (Test-Path (Join-Path $repo "src\HollowMan\Scripts\compiled\$s.pex"))) { throw "compile $s.psc first" } }

$LINES = [ordered]@{
  Name = @(
    @('Prisoner', '...Senn. Sillas. Merrel.'),
    @('Shade', 'No. Another.'),
    @('Prisoner', "I don't know any more. Please."),
    @('Shade', "A boy's name. It was short. I used to say it every night."),
    @('Prisoner', '...Tavin.'),
    @('Shade', 'Tavin.'),
    @('Shade', 'No. Whose is that?'),
    @('Prisoner', "My son's."),
    @('Shade', "It's a good name. Another."),
    @('Shade', "You're tired. We'll go on in the morning."))
  Circle = @(
    @('Corvan', 'The first circle?'),
    @('Isra', 'Closed.'),
    @('Corvan', 'Second.'),
    @('Isra', 'Closed. ...We could wait. Try it once more.'),
    @('Corvan', 'And the third?'),
    @('Isra', '...Closed.'),
    @('Corvan', "Then wait outside. Don't come in until I call you."),
    @('Corvan', "No. The third one. There's a gap."),
    @('Shade', 'Isra!'),
    @('Shade', 'Isra. You can come in now.'))
  Throne = @(
    @('Mage', 'We carried it up from the hall, Master. For you.'),
    @('Shade', 'What is it for?'),
    @('Mage', "...For sitting, Master. When you're tired."),
    @('Shade', "I don't get tired. Write that down, Isra."),
    @('Mage', "There's no Isra here, Master."),
    @('Shade', "She's outside. I told her to wait until I called."),
    @('Shade', 'There was a boy. He had a ship. Isra will know his name.'),
    @('Mage', '...Yes, Master.'))
  Lamp = @(
    @('Boy', 'Is my ship there?'),
    @('Corvan', "Right beside you. She won't sail without her captain."),
    @('Boy', "I'm not tired. It's only my body that's tired."),
    @('Corvan', '...Then let it rest.'),
    @('Boy', 'Will it be dark?'),
    @('Corvan', "No. I'll leave a lamp on."),
    @('Boy', 'All night?'),
    @('Corvan', 'All night.'),
    @('Corvan', "...It's still on. Look. It's still on."))
}

# ---------------------------------------------------------------- the room, asserted
$cellRel = 'Cells\7\5\Felsenwacht - 0375C5_Skyrim.esm\RecordData.yaml'
$room = Read-Text (Join-Path $sky $cellRel); $fsRoom = Read-Text (Join-Path $fsTree $cellRel)
foreach ($r in @(
    @('03CFBD', '050D03', '-3661\.9'), @('03CFCC', '\w{6}', '-3717\.5'), @('03CFC0', '\w{6}', '-4400\.6'), @('03CFAF', '\w{6}', '-3021\.1'), @('03D7D2', '\w{6}', '-2966'), @('03CFD0', '0DAA86', '-3636\.9'), @('03CF87', '10F636', '-3152\.2'))) {
  if ((Get-Ref $room "$($r[0]):Skyrim.esm") -notmatch "(?m)^  Base: $($r[1]):Skyrim\.esm\n(?:  [^\n]*\n)*?    Position: $($r[2])" -or $fsRoom -match "FormKey: $($r[0]):") { throw "$($r[0]) moved: measure the room again" }
}
if ($fsRoom -notmatch '(?m)^  FormKey: 01EC0C:Enderal - Forgotten Stories\.esm\n(?:  [^\n]*\n)*?  Base: 01EC0B:') { throw 'the corpse in the cage is gone' }
foreach ($m in [regex]::Matches($psc, 'Snow\((0x0(\w{5})), ')) { [void](Get-Ref $room "0$($m.Groups[2].Value):Skyrim.esm") }   # each is there, once

$Z = 1068.0
function Heading([double]$x, [double]$y, [double]$tx, [double]$ty) { $h = [Math]::Atan2($tx - $x, $ty - $y); if ($h -lt 0) { $h += 2 * [Math]::PI }; $h }
# where each stands: x, y, and what they face. A pillar (03A3C3) fills the floor round -3500, -740. The cage and the throne play with the snow in: their marks are clear of it
$SPOTS = @(
  @('VisShadeCage', -3795, -620, -3662, -601), @('VisManCage', -3627.4, -596, -3795, -620), @('VisCorvanBed', -3745, -1000, -3900, -945),
  @('VisIsraBed', -3900, -945, -3745, -1000),
  @('VisIsraOut', -4790, -600, -5080, -560),
  @('VisViewCage', -3850, -450, -3720, -610), @('VisViewBed', -3640, -880, -3830, -980), @('VisViewShip', -3740, -960, -3790, -1180),
  @('VisShadeThrone', -3440, -500, -3200, -434), @('VisShadeShip', -3600, -330, -3637, -1059), @('VisMageThrone', -3360, -350, -3440, -500),
  @('VisMageOut', -4300, -350, -4800, -350), @('VisViewThrone', -3570, -470, -3300, -420))
$refs = ''
# he sits on the cage's own floor, where he came to stand in game
foreach ($s in $SPOTS) { $h = $Z; if ($s[0] -eq 'VisManCage') { $h = 1074.5 }; $refs += Placed $ID[$s[0]] "_THM_$($s[0])" '000034:Skyrim.esm' "$($s[1]), $($s[2]), $(F $h)" "0, 0, $(F (Heading $s[1] $s[2] $s[3] $s[4]))" }

# ---------------------------------------------------------------- packages
Write-Text (Path-Of 'Globals' '_THM_VisionPlace' $ID.VisPlace) "MutagenObjectType: GlobalShort`nFormKey: $(Fk $ID.VisPlace)`nEditorID: _THM_VisionPlace`nData: 0`n"
function At([string]$op, [int]$v) { Cond 'GetGlobalValueConditionData' @("Global: $(Fk $ID.VisPlace)") $op $v }
$walk = Read-Text (Path-Of 'Packages' '_THM_IsraWalkToDesk' $ID.WalkPackage)
$cut = $walk.IndexOf("`nConditions:`n"); if ($cut -lt 0) { throw 'the walking package has no conditions' }
$walk = Sub $walk.Substring(0, $cut + 1) '^- HellosToPlayer\n' ''
foreach ($p in @(
    @('VisPkShadeCage', 'VisShadeCage', 'Walk', (At 'EqualTo' 1)), @('VisPkCorvanBed', 'VisCorvanBed', 'Walk', ((At 'GreaterThanOrEqualTo' 2) + (At 'LessThan' 5))),
    @('VisPkIsraBed', 'VisIsraBed', 'Walk', (At 'EqualTo' 2)),
    @('VisPkIsraOut', 'VisIsraOut', 'FastWalk', (At 'EqualTo' 4)),
    @('VisPkShadeBed', 'VisCorvanBed', 'Walk', (At 'EqualTo' 4)), @('VisPkShadeThrone', 'VisShadeThrone', 'Walk', (At 'EqualTo' 6)), @('VisPkShadeShip', 'VisShadeShip', 'Walk', (At 'GreaterThanOrEqualTo' 7)),
    @('VisPkMage', 'VisMageThrone', 'Walk', (At 'LessThan' 8)), @('VisPkMageOut', 'VisMageOut', 'FastWalk', (At 'EqualTo' 8)))) {
  $t = Sub $walk '^FormKey: .+$' "FormKey: $(Fk $ID[$p[0]])"; $t = Sub $t '^EditorID: .+$' "EditorID: _THM_$($p[0])"
  $t = Sub $t '^        Link: .+$' "        Link: $(Fk $ID[$p[1]])"; $t = Sub $t '^PreferredSpeed: Walk$' "PreferredSpeed: $($p[2])"
  Write-Text (Path-Of 'Packages' "_THM_$($p[0])" $ID[$p[0]]) ($t + "Conditions:`n" + $p[3])
}
$sit = Read-Text (Find-Record $sky 'Packages' '141D7B')
if ($sit -match '(?m)^Conditions:' -or $sit -notmatch '(?m)^EditorID: UseFurnitureNoIdleChatter$') { throw '141D7B changed' }
$sit = Sub $sit '^Version2: \d+\n' ''; $sit = Sub $sit '^FormKey: .+$' "FormKey: $(Fk $ID.VisPkCorvanSit)"; $sit = Sub $sit '^EditorID: .+$' 'EditorID: _THM_VisPkCorvanSit'
$sit = Sub $sit '^      Reference: .+$' "      Reference: $(Fk $ID.VisChair)"
Write-Text (Path-Of 'Packages' '_THM_VisPkCorvanSit' $ID.VisPkCorvanSit) ($sit.TrimEnd("`n") + "`nConditions:`n" + (At 'EqualTo' 5))

# the man in the cage: SureAI's DoNothing, without its condition
$idle = Read-Text (Find-Record $sky 'Packages' '13C405'); if ($idle -notmatch '(?m)^PackageTemplate: 0654E2:Skyrim\.esm$') { throw '13C405 is no longer a DoNothing package' }
$idle = Sub $idle '^Conditions:\n(?:(?:- |  )[^\n]*\n)+' ''; $idle = Sub $idle '^FormKey: .+$' "FormKey: $(Fk $ID.VisPkManCage)"
Write-Text (Path-Of 'Packages' '_THM_VisPkManCage' $ID.VisPkManCage) (Sub $idle '^EditorID: .+$' 'EditorID: _THM_VisPkManCage')

# ---------------------------------------------------------------- the people
function Pk([string[]]$names) { "Packages:`n" + (($names | ForEach-Object { "- $(Fk $ID[$_])`n" }) -join '') }
if ((Read-Text (Find-Record $sky 'Outfits' '091ECF')) -notmatch '(?m)^- 091EC5:Skyrim\.esm$') { throw '091ECF is not the Entropy robe' }
$voice = Read-Text (Path-Of 'Npcs' '_THM_CorvanVoice' $ID.Corvan)      # the face and voice type of the man in the stone
$cv = Sub $voice '^FormKey: .+$' "FormKey: $(Fk $ID.VisCorvan)"; $cv = Sub $cv '^EditorID: .+$' 'EditorID: _THM_VisCorvan'
$cv = Sub $cv '^(Class: .+\n)' "$(Pk @('VisPkCorvanBed', 'VisPkCorvanSit'))`$1"
Write-Text (Path-Of 'Npcs' '_THM_VisCorvan' $ID.VisCorvan) ($cv.TrimEnd("`n") + "`nDefaultOutfit: 091ECF:Skyrim.esm`n")
$is = Read-Text (Path-Of 'Npcs' '_THM_IsraCandlewick' $ID.Isra)
$is = Sub $is '^FormKey: .+$' "FormKey: $(Fk $ID.VisIsra)"; $is = Sub $is '^EditorID: .+$' 'EditorID: _THM_VisIsra'
$is = Sub $is '^  - Essential\n  - Unique\n' ''; $is = Sub $is '^Factions:\n- Faction: .+\n  Fluff: .+\n' ''
$is = Sub $is '^Packages:\n(?:- .+\n)+' (Pk @('VisPkIsraBed', 'VisPkIsraOut'))
Write-Text (Path-Of 'Npcs' '_THM_VisIsra' $ID.VisIsra) $is
foreach ($n in @(@('VisPrisoner', 'Prisoner', '15035C', '_00E_CapitalCityJail_Prisoner_01'), @('VisBoy', 'Boy', '0228E9', '_00E_Silberhain_Junge'))) {
  # the winning record: FS gives the jail's prisoner another voice type, and a Traits template takes that one
  $from = $sky; if (@(Get-ChildItem -LiteralPath (Join-Path $fsTree 'Npcs') -Filter "*$($n[2])_*").Count) { $from = $fsTree }
  $who = Read-Text (Find-Record $from 'Npcs' $n[2]); if ($who -notmatch "(?m)^EditorID: $($n[3])$" -or $who -match '(?m)^(Template: |  - Female$)') { throw "$($n[2]) is not $($n[3])" }
  $t = Sub $voice '^FormKey: .+$' "FormKey: $(Fk $ID[$n[0]])"; $t = Sub $t '^EditorID: .+$' "EditorID: _THM_$($n[0])"
  $t = Sub $t '^Template: .+$' "Template: $($n[2]):Skyrim.esm"
  foreach ($k in 'Voice', 'Race') { $t = Sub $t "^${k}: .+$" ([regex]::Match($who, "(?m)^${k}: .+$").Value) }
  $t = Name-Block $t $n[1]
  # the hood and rags of the corpse he will be, so his face does not matter
  if ($n[0] -eq 'VisPrisoner') { $t = Sub $t '^(Class: .+\n)' "$(Pk @('VisPkManCage'))`$1"; $t = $t.TrimEnd("`n") + "`nDefaultOutfit: 01EC0A:Enderal - Forgotten Stories.esm`n" }
  Write-Text (Path-Of 'Npcs' "_THM_$($n[0])" $ID[$n[0]]) $t
}

# the mage: one of Rockwatch's own wild mages, hooded
$who = Read-Text (Find-Record $sky 'Npcs' '1357B7'); if ($who -notmatch '(?m)^EditorID: _30E_Magier03_Range1200$' -or $who -match '(?m)^(Template: |  - Female$)') { throw '1357B7 changed' }
$t = Sub $voice '^FormKey: .+$' "FormKey: $(Fk $ID.VisMage)"; $t = Sub $t '^EditorID: .+$' 'EditorID: _THM_VisMage'; $t = Sub $t '^Template: .+$' 'Template: 1357B7:Skyrim.esm'
foreach ($k in 'Voice', 'Race') { $t = Sub $t "^${k}: .+$" ([regex]::Match($who, "(?m)^${k}: .+$").Value) }
$t = Sub $t '^(Class: .+\n)' "$(Pk @('VisPkMage', 'VisPkMageOut'))`$1"
Write-Text (Path-Of 'Npcs' '_THM_VisMage' $ID.VisMage) ((Name-Block $t 'Wild Mage').TrimEnd("`n") + "`nDefaultOutfit: 0D93EF:Skyrim.esm`n")
# the shade: the boss's record as FS has it, without its scripts, spells, factions, loot and temper
$t = Read-Text (Find-Record $fsTree 'Npcs' '03D7D0')
$t = Sub $t '^FormKey: .+$' "FormKey: $(Fk $ID.VisShade)"; $t = Sub $t '^EditorID: _70E_Experimentator$' 'EditorID: _THM_VisShade'
$t = [regex]::Replace($t, '(?m)^Version2: \d+\n', '')
$t = Sub $t '(?s)^VirtualMachineAdapter:\n.*?(?=^ObjectBounds:)' ''
foreach ($k in 'Factions', 'ActorEffect', 'Items', 'Keywords') { $t = Sub $t "^${k}:\n(?:(?:- |  )[^\n]*\n)+" '' }
foreach ($k in 'DeathItem', 'CombatStyle', 'DefaultPackageList') { $t = Sub $t "^${k}: .+\n" '' }
$t = Sub $t '^AIData:\n(?:  [^\n]*\n)+' "AIData:`n  Confidence: Average`n  EnergyLevel: 50`n  Responsibility: NoCrime`n"
$t = Sub $t '^(Class: .+\n)' "$(Pk @('VisPkShadeCage', 'VisPkShadeBed', 'VisPkShadeThrone', 'VisPkShadeShip'))`$1"
Write-Text (Path-Of 'Npcs' '_THM_VisShade' $ID.VisShade) (Name-Block $t 'Corvan')
if ((Read-Text (Find-Record $sky 'VisualEffects' '092A96')) -notmatch '(?m)^EditorID: _00E_FXShadowWispParticleAttach$') { throw "092A96 is not the shade's smoke" }
# her steps: SureAI's running on stone, moved out of the footsteps' category, which the vision effect mutes, and heard from further off
foreach ($o in @(@('Left', '060DC7', 'FSTPlayerStoneSolidRunLSD'), @('Right', '060DCE', 'FSTPlayerStoneSolidRunRSD'))) {
  $t = Read-Text (Find-Record $sky 'SoundDescriptors' $o[1]); if ($t -notmatch "(?m)^EditorID: $($o[2])$") { throw "$($o[1]) is not $($o[2])" }
  $sd = $ID["VisStep$($o[0])SD"]; $sm = $ID["VisStep$($o[0])"]
  $t = Sub $t '^FormKey: .+$' "FormKey: $(Fk $sd)"; $t = Sub $t '^EditorID: .+$' "EditorID: _THM_VisStep$($o[0])SD"; $t = [regex]::Replace($t, '(?m)^Version2: \d+\n', '')
  $t = Sub $t '^Category: .+$' 'Category: 07F80B:Skyrim.esm'; $t = Sub $t '^OutputModel: .+$' 'OutputModel: 0ABEF3:Skyrim.esm'
  Write-Text (Path-Of 'SoundDescriptors' "_THM_VisStep$($o[0])SD" $sd) $t
  Write-Text (Path-Of 'SoundMarkers' "_THM_VisStep$($o[0])" $sm) "FormKey: $(Fk $sm)`nEditorID: _THM_VisStep$($o[0])`nSoundDescriptor: $(Fk $sd)`n"
}

# ---------------------------------------------------------------- what is touched: the invisible box of 07400C, 28 x 16 x 40 with its face at y 0
$rack = Read-Text (Find-Record $sky 'Activators' '07400C')
$shape = [regex]::Match($rack, '(?m)^ObjectBounds:\n  First: -14, 0, -20\n  Second: 14, 16, 20\n').Value
$model = [regex]::Match($rack, '(?m)^Model:\n  File: Clutter\\WeaponRack\\WRPlaqueShieldTrigger01\.nif\n  Data: [^\n]+\n').Value
if (-not $shape -or -not $model) { throw 'the invisible rack trigger 07400C changed' }
foreach ($a in @(@('VisCageAct', 1, 'Maimed Corpse'), @('VisBedAct', 2, 'Bed'), @('VisThroneAct', 4, 'Throne'))) {
  Write-Text (Path-Of 'Activators' "_THM_$($a[0])" $ID[$a[0]]) ("FormKey: $(Fk $ID[$a[0]])`nEditorID: _THM_$($a[0])`nVirtualMachineAdapter:`n  Scripts:`n  - Name: _THM_VisionTrigger`n    Properties:`n    - MutagenObjectType: ScriptIntProperty`n      Name: Which`n      Data: $($a[1])`n    - MutagenObjectType: ScriptObjectProperty`n      Name: Visions`n      Object: $VQ`n" + $shape + "Name:`n" + (English $a[2] '  ') + $model + "MarkerColor: '#00CC4C33'`nActivateTextOverride:`n" + (English 'Examine' '  ') + "Flags: []`n")
}
function Scaled([string]$t, [double]$k) { Sub $t '^  Placement:$' "  Scale: $(F $k)`n  Placement:" }
function Lit([string]$t, [int]$radius) { $at = '^  EnableParent:$'; if ($t -notmatch "(?m)$at") { $at = '^  Placement:$' }; Sub $t $at "  Radius: $radius`n$($at.Trim('^', '$'))" }
# the cage is 96 wide and 176 high about 1152: two boxes, back to back. The bed is 170 x 194: one, lying on its back.
$refs += Scaled (Placed $ID.VisCageCover '_THM_VisCageCover' (Fk $ID.VisCageAct) '-3661.93, -601.32, 1152' '' $true) 4.4
$refs += Scaled (Placed $ID.VisCageCoverBack '_THM_VisCageCoverBack' (Fk $ID.VisCageAct) '-3661.93, -601.32, 1152' '0, 0, 3.141593' $true) 4.4
$refs += Scaled (Placed $ID.VisBedCover '_THM_VisBedCover' (Fk $ID.VisBedAct) '-3718, -1180, 1136' '1.570796, 0, 0' $true) 4.8
# the throne's front is at x -3278 and it is 308 wide: a box standing before it, reaching back into it
$refs += Scaled (Placed $ID.VisThroneCover '_THM_VisThroneCover' (Fk $ID.VisThroneAct) '-3285, -431, 1230' '0, 0, 1.570796' $true) 11

# ---------------------------------------------------------------- the chair, the lamps, the lights, and what they look at
if ((Read-Text (Find-Record $sky 'Furniture' '036340')) -notmatch '(?m)^EditorID: WoodenChair01$') { throw '036340 is not the wooden chair' }
$refs += Placed $ID.VisChair '_THM_VisChair' '036340:Skyrim.esm' "-3870, -1150, $(F 1063)" '0, 0, 1.570796' $true
foreach ($l in @(,@('VisBedLamp', -3598, -1000))) {
  $refs += Placed $ID[$l[0]] "_THM_$($l[0])" '02D847:Skyrim.esm' "$($l[1]), $($l[2]), $(F 1065)" '' $true
  $refs += Placed $ID["$($l[0])Light"] "_THM_$($l[0])Light" '0D22D3:Skyrim.esm' "$($l[1]), $($l[2]), $(F 1105)" '' $true $false $ID[$l[0]]
}
$refs += Placed $ID.VisRoomLight '_THM_VisRoomLight' '0D22D3:Skyrim.esm' '-3850, -900, 1230' '' $true $false $ID.VisBedLamp
$refs += Lit (Placed $ID.VisCageFlash '_THM_VisCageFlash' '11E2E4:Skyrim.esm' '-3661.93, -601.32, 1130' '' $true) -900
$refs += Lit (Placed $ID.VisGemGlow '_THM_VisGemGlow' '11E2E4:Skyrim.esm' '-2966, -1177, 1165' '' $true) -1340
$refs += Lit (Placed $ID.VisChange '_THM_VisChange' '11E2E4:Skyrim.esm' '-3745, -1000, 1085' '' $true) -1200
$refs += Lit (Placed $ID.VisChangeFlash '_THM_VisChangeFlash' '11E2E4:Skyrim.esm' '-3745, -1000, 1140' '' $true) -600
$refs += (Placed $ID.VisChangeMist '_THM_VisChangeMist' '077775:Skyrim.esm' '-3745, -1000, 1070' '' $true $false $ID.VisChange).Replace("  Placement:`n", "  Scale: 0.6`n  Placement:`n")
foreach ($l in @(@('VisSteps', '-4450, -720, 1080'), @('VisSeat', '-3190, -434, 1130'), @('VisLookPillow', '-3702, -1205, 1125'), @('VisLookShip', '-3636.9, -1059.5, 1140'))) { $refs += Placed $ID[$l[0]] "_THM_$($l[0])" '000034:Skyrim.esm' $l[1] '' }
$keys = @([regex]::Matches($refs, '(?m)^  EditorID: _THM_(\w+)$') | ForEach-Object { $_.Groups[1].Value })
Merge-Refs (Join-Path $tree $cellRel) $keys $refs

# ---------------------------------------------------------------- lines
$props = @{}
foreach ($sc in $LINES.Keys) { for ($i = 1; $i -le $LINES[$sc].Count; $i++) {
  $ln = $LINES[$sc][$i - 1]
  $dir = Write-PlayerTopic $ID["Vis$sc$i"] "_THM_Vision$sc$i" '' $ID.VisBranch $ID.VisQuest
  Write-Info $dir $ID["Vis${sc}Info$i"] (Info-Text $ID["Vis${sc}Info$i"] @($ln[1]) (Cond 'GetIsIDConditionData' @("Object: $(Fk $ID["Vis$($ln[0])"])") '' 1))
  $call = "$sc$i"; if ('Throne', 'Name' -contains $sc) { $call = "${sc}Line\($i\)" } else { $props["$sc$i"] = Fk $ID["Vis$sc$i"] }
  if (@([regex]::Matches($psc, "Speak\($($ln[0].ToLower()), $call, ")).Count -ne 1) { throw "the script does not have $($ln[0]) say $sc$i" }
} }
Write-Text (Path-Of 'DialogBranches' '_THM_VisionBranch' $ID.VisBranch) "FormKey: $(Fk $ID.VisBranch)`nEditorID: _THM_VisionBranch`nQuest: $VQ`nCategory: Player`nFlags: []`nStartingTopic: $(Fk $ID.VisName1)`n"

# what the script looks up by number
foreach ($k in 'SeenThrone', 'VisThroneCover', 'VisChange', 'VisShade', 'VisMage', 'VisStepLeft', 'VisStepRight', 'VisSteps', 'VisShadeThrone', 'VisShadeShip', 'VisMageThrone', 'VisMageOut', 'VisViewThrone', 'VisSeat', 'VisChangeFlash', 'VisThrone1', 'VisShadeCage', 'VisManCage', 'VisName1') {
  if ($psc -notmatch ('Ours\(0x{0:X3}\b' -f $ID[$k])) { throw "the script does not look up $k" }
}
if (@([regex]::Matches($psc, 'Ours\(0x(\w{3})') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique).Count -ne 19) { throw 'the script looks up something this list does not have' }

# ---------------------------------------------------------------- the quest
foreach ($k in 'CageCover', 'CageCoverBack', 'BedCover', 'CorvanBed', 'IsraBed', 'IsraOut', 'Chair', 'LookPillow', 'LookShip', 'BedLamp', 'CageFlash', 'GemGlow', 'ViewCage', 'ViewBed', 'ViewShip', 'Place') { $props[$k] = Fk $ID["Vis$k"] }
foreach ($k in 'Corvan', 'Isra', 'Prisoner', 'Boy') { $props["${k}Base"] = Fk $ID["Vis$k"] }
foreach ($k in 'SeenEleventh', 'SeenCircle', 'SeenLamp') { $props[$k] = Fk $ID[$k] }
$props.LookLamp = Fk $ID.VisBedLamp
foreach ($o in @(@('Capture', 'SoundMarkers', '056AC6', 'MAGMysticismSoulTrapCapture'), @('Cold', 'SoundMarkers', '10A6A0', '_00E_A1_ArcticWindFreezeM'), @('BlackHold', 'ImageSpaceAdapters', '0F756E', 'FadeToBlackHoldImod'), @('FadeBack', 'ImageSpaceAdapters', '0F756F', 'FadeToBlackBackImod'))) {
  if ((Read-Text (Find-Record $sky $o[1] $o[2])) -notmatch "(?m)^EditorID: $($o[3])$") { throw "$($o[2]) is not $($o[3])" }
  $props[$o[0]] = "$($o[2]):Skyrim.esm"
}
$want = @([regex]::Matches($psc, '(?m)^\w+ Property (\w+) Auto$') | ForEach-Object { $_.Groups[1].Value } | Sort-Object); $have = @($props.Keys | Sort-Object)
if (($want -join ' ') -ne ($have -join ' ')) { throw "script properties '$($want -join ' ')' but the quest fills '$($have -join ' ')'" }
$quest = "FormKey: $VQ`nEditorID: _THM_Visions`nVirtualMachineAdapter:`n  Scripts:`n  - Name: _THM_Visions`n    Properties:`n"
foreach ($k in $have) { $quest += "    - MutagenObjectType: ScriptObjectProperty`n      Name: $k`n      Object: $($props[$k])`n" }
$quest += "Flags:`n- StartGameEnabled`n- 0x10`nPriority: 50`nType: Misc`nFilter: Generic\`nStages:`n- Index: 5`n  Flags:`n  - StartUpStage`n  LogEntries:`n  - Flags: []`nNextAliasID: 0`n"
Write-Text (Path-Of 'Quests' '_THM_Visions' $ID.VisQuest) $quest
Write-Seq
"visions: $($props.Count) properties, $(($LINES.Keys | ForEach-Object { $LINES[$_].Count }) -join ' + ') lines, $($keys.Count) refs"
