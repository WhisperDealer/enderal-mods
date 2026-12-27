#requires -Version 5.1
<#
.SYNOPSIS
  The seventh vision of the monastery's last days: "Warm", in the Myrad Warden's tower (EAMexstudy 11A53F, in Vyn).
  It starts when the player closes his diary up there. Run after 20 and before 11.

.DESCRIPTION
  An exterior, so the refs are persistent and live in Vyn's persistent cell 001D40, in this mod's own override of it (Sunfire's Light has another, for its crystal): no exterior cell
  is overridden, and EAM's own refs (the couple 020BE9, the diary 0271FB) are only read or switched by the script.
  The tower's room has no navmesh, and the engine carries an actor there to the nearest one (first test, 2026-12-26).
  So their package is DoNothing, and the script pins them, sitting on the floor in SureAI's wounded poses.
    his face and voice type are one of SureAI's Myrad wardens (137A2D), hers a wild mage's (0E0494)
    two lights, off until the scene (the user had the flame itself removed), and eleven topics that are never offered to the player
#>
[CmdletBinding()] param()
. (Join-Path $PSScriptRoot 'tww-common.ps1')
$esc = [regex]::Escape($EAM)
if (-not (Test-Path (Join-Path $repo 'src\WritingOnTheWall\Scripts\compiled\_TWW_WardenVision.pex'))) { throw 'compile _TWW_WardenVision.psc first' }

$LINES = @(
  @('Man', 'They killed her. My Myrad. All of them fighting over one saddle, and then someone drew a knife.'),
  @('Woman', "So nobody's coming. And nobody's leaving."),
  @('Man', 'The storm will break. It always does.'),
  @('Woman', 'You could be down there in a warm bed. The Abbot offered you one.'),
  @('Man', 'One. For me. So I told him I liked my little tower.'),
  @('Woman', 'Every winter I knocked at that gate. And every winter they left me out in the cold.'),
  @('Man', 'I never did. I... I never would.'),
  @('Woman', "You're shivering. Come here."),
  @('Man', "That's better. That's... that's enough now."),
  @('Woman', "No. You're still so cold. And I won't leave you in the cold."),
  @('Man', "...I know you won't. Hold me tighter."))

# ---------------------------------------------------------------- the tower, asserted
$room = Read-Text (Join-Path $eamTree 'Worldspaces\Vyn - 001D3C_Skyrim.esm\-1, 1\-3, 4\EAMexstudy - 11A53F_Skyrim.esm\RecordData.yaml')
foreach ($r in @(@('020BE9', '075830:Skyrim\.esm', '-85577\.37\d*, 151984\.67\d*, 36854\.9\d*'), @('0271FB', "0271FA:$esc", '-85654\.14\d*, 152182\.53\d*, 36922\.3\d*'), @('00A81B', '08109B:Skyrim\.esm', '-856\d\d[^\n]*'))) {
  if ($room -notmatch "(?m)^  FormKey: $($r[0]):$esc\n(?:  [^\n]*\n)*?  Base: $($r[1])\n(?:  [^\n]*\n)*?    Position: $($r[2])\n") { throw "the couple, the diary or the tower ($($r[0])) moved" }
}
function Heading([double]$x, [double]$y, [double]$tx, [double]$ty) { $h = [Math]::Atan2($tx - $x, $ty - $y); if ($h -lt 0) { $h += 2 * [Math]::PI }; $h }
# Beside where the couple lies, sitting face to face, as the user saw and approved them (2026-12-26).
# The floor's collision is at 36863.9.
$floor = 36864.0; $cx = -85575.0; $cy = 152038.0; $half = 25.5
$manAt = @(($cx - $half), ($cy - $half)); $womanAt = @(($cx + $half), ($cy + $half))

# ---------------------------------------------------------------- packages: SureAI's DoNothing, without its condition
$idle = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Packages' '13C405')
if ($idle -notmatch '(?m)^PackageTemplate: 0654E2:Skyrim\.esm$') { throw '13C405 is no longer a DoNothing package' }
$idle = Sub $idle '^Conditions:\n(?:(?:- |  )[^\n]*\n)+' ''
foreach ($p in @(@('_TWW_WardenManStay', $ID.WarManPackage), @('_TWW_WardenWomanStay', $ID.WarWomanPackage))) {
  $t = Sub $idle '^FormKey: .+$' "FormKey: $(Fk $p[1])"
  Write-Text (Path-Of 'Packages' $p[0] $p[1]) (Sub $t '^EditorID: .+$' "EditorID: $($p[0])")
}

# ---------------------------------------------------------------- the ghosts
$voices = @{ Man = '14CF40:Skyrim.esm'; Woman = '150106:Skyrim.esm' }   # VT_Male_MyradWarden, VT_Female_Bandit_01
$warden = Read-Text (Find-Record (Join-Path $ref 'EnderalFS') 'Npcs' '137A2D')
if ($warden -notmatch '(?m)^EditorID: _00E_Ark_Myradwarden_ArkSchneefels$' -or $warden -match '(?m)^  - Female$|^Template: ' -or $warden -notmatch "(?m)^Voice: $($voices.Man)$") { throw '137A2D is not the warden this was built from' }
$mage = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Npcs' '0E0494')
if ($mage -notmatch '(?m)^EditorID: _12E_Magier04_Aggressive$' -or $mage -notmatch '(?m)^  - Female$' -or $mage -match '(?m)^Template: ' -or $mage -notmatch "(?m)^Voice: $($voices.Woman)$") { throw '0E0494 is not the wild mage this was built from' }
$pattern = Read-Text (Path-Of 'Npcs' '_TWW_AbbotGhost' $ID.AbbGhost)
foreach ($n in @(
    @('_TWW_WardenMan', $ID.WarMan, '137A2D:Skyrim.esm', $warden, $voices.Man, 'Myrad Warden', $ID.WarManPackage),
    @('_TWW_WardenWoman', $ID.WarWoman, '0E0494:Skyrim.esm', $mage, $voices.Woman, 'Woman', $ID.WarWomanPackage))) {
  $t = Sub $pattern '^FormKey: .+$' "FormKey: $(Fk $n[1])"
  $t = Sub $t '^EditorID: .+$' "EditorID: $($n[0])"
  if ($n[3] -match '(?m)^  - Female$') { $t = Sub $t '^Configuration:$' "Configuration:`n  Flags:`n  - Female" }
  $t = Sub $t '^Voice: .+$' "Voice: $($n[4])"
  $t = Sub $t '^Template: .+$' "Template: $($n[2])"
  $t = Sub $t '^Race: .+$' ([regex]::Match($n[3], '(?m)^Race: .+$').Value)
  $t = Sub $t '^DefaultOutfit: .+$' ([regex]::Match($n[3], '(?m)^DefaultOutfit: .+$').Value)
  $t = Sub $t '^  Value: Abbot$' "  Value: $($n[5])"
  $t = Sub $t '^Packages:\n(?:- .+\n)+' "Packages:`n- $(Fk $n[6])`n"
  Write-Text (Path-Of 'Npcs' $n[0] $n[1]) $t
}
Write-Text (Path-Of 'FormLists' '_TWW_WardenVisionRefs' $ID.WarVisionRefs) "FormKey: $(Fk $ID.WarVisionRefs)`nEditorID: _TWW_WardenVisionRefs`nItems:`n- $(Fk $ID.WarManRef)`n- $(Fk $ID.WarWomanRef)`n"

# ---------------------------------------------------------------- the refs, in Vyn's persistent cell
$pos = { param([double]$x, [double]$y, [double]$up) "$(F $x), $(F $y), $(F ($floor + $up))" }
$manPos = & $pos $manAt[0] $manAt[1] 0; $womanPos = & $pos $womanAt[0] $womanAt[1] 0
$manRot = "0, 0, $(F (Heading $manAt[0] $manAt[1] $cx $cy))"; $womanRot = "0, 0, $(F (Heading $womanAt[0] $womanAt[1] $cx $cy))"
$spot = @(-85690.0, 152085.0)
$refs = (Placed $ID.WarManRef '_TWW_WardenManREF' (Fk $ID.WarMan) $manPos $manRot $true $true) +
  (Placed $ID.WarWomanRef '_TWW_WardenWomanREF' (Fk $ID.WarWoman) $womanPos $womanRot $true $true) +
  (Placed $ID.WarManMarker '_TWW_WardenManMarker' '000034:Skyrim.esm' $manPos $manRot) +
  (Placed $ID.WarWomanMarker '_TWW_WardenWomanMarker' '000034:Skyrim.esm' $womanPos $womanRot) +
  (Placed $ID.WarPlayerSpot '_TWW_WardenPlayerSpot' '000034:Skyrim.esm' (& $pos $spot[0] $spot[1] 2) "0, 0, $(F (Heading $spot[0] $spot[1] $cx $cy))") +
  (Placed $ID.WarFlame '_TWW_WardenFlame' '000034:Skyrim.esm' (& $pos $cx $cy 25) '') +
  (Placed $ID.WarLight '_TWW_WardenLight' '0CB92C:Skyrim.esm' (& $pos $cx $cy 40) '' $true) +
  (Placed $ID.WarLightBig '_TWW_WardenLightBig' '0CB92C:Skyrim.esm' (& $pos $cx $cy 50) '' $true) +
  (Placed $ID.WarBelow '_TWW_WardenBelow' '000034:Skyrim.esm' (& $pos -86300 151600 -500) '')
$vynFile = Join-Path $tree 'Worldspaces\Vyn - 001D3C_Skyrim.esm\RecordData.yaml'
# The WRLD from FS with its persistent cell's header and our refs only, as Sunfire's Light's 07 does for its crystal
$vyn = Read-Text (Join-Path $ref 'EnderalFS\Worldspaces\Vyn - 001D3C_Skyrim.esm\RecordData.yaml')
$cut = $vyn.IndexOf("`n  Persistent:`n")
if ($cut -lt 0 -or $vyn.Substring(0, $cut) -notmatch '(?m)^TopCell:\n  FormKey: 001D40:Skyrim\.esm$') { throw 'Vyn WRLD layout changed' }
if (-not $vyn.EndsWith("`n  MajorFlags:`n  - Persistent`n")) { throw 'Vyn TopCell no longer ends in its MajorFlags' }
Write-Text $vynFile ($vyn.Substring(0, $cut + 1) + "  Persistent:`n" + [regex]::Replace($refs, '(?m)^(?=.)', '  ') + "  MajorFlags:`n  - Persistent`n")

# ---------------------------------------------------------------- the lines
$props = @()
$speaker = @{ Man = $ID.WarMan; Woman = $ID.WarWoman }
for ($i = 1; $i -le $LINES.Count; $i++) {
  $dir = Write-PlayerTopic $ID["WarTopic$i"] "_TWW_WardenVisionLine$i" '' $ID.WarBranch $ID.WarQuest
  Write-Info $dir $ID["WarInfo$i"] (Info-Text $ID["WarInfo$i"] @($LINES[$i - 1][1]) (Cond 'GetIsIDConditionData' @("Object: $(Fk $speaker[$LINES[$i - 1][0]])") '' 1))
  $props += @{ Name = "Line$i"; Object = (Fk $ID["WarTopic$i"]) }
}
Write-Text (Path-Of 'DialogBranches' '_TWW_WardenVisionBranch' $ID.WarBranch) "FormKey: $(Fk $ID.WarBranch)`nEditorID: _TWW_WardenVisionBranch`nQuest: $(Fk $ID.WarQuest)`nCategory: Player`nFlags: []`nStartingTopic: $(Fk $ID.WarTopic1)`n"

# ---------------------------------------------------------------- the quest
foreach ($o in @(@('Man', 'WarManRef'), @('Woman', 'WarWomanRef'), @('VisionRefs', 'WarVisionRefs'), @('ManMarker', 'WarManMarker'), @('WomanMarker', 'WarWomanMarker'),
    @('PlayerSpot', 'WarPlayerSpot'), @('Flame', 'WarFlame'), @('FlameLight', 'WarLight'), @('FlameLightBig', 'WarLightBig'), @('Below', 'WarBelow'))) { $props += @{ Name = $o[0]; Object = (Fk $ID[$o[1]]) } }
# SureAI's records, each checked by EditorID
foreach ($o in @(
    @('EyesMad', 'TextureSets', '097C1E', '_00E_MaleEyesPosessed'), @('FireShader', 'EffectShaders', '01B212', 'FireFXShader'), @('Storm', 'Weathers', '0C8221', 'SkyrimStormSnow'),
    @('Flare', 'ImageSpaceAdapters', '0439C1', 'MAGFireBallExpImod'), @('BlackHold', 'ImageSpaceAdapters', '0F756E', 'FadeToBlackHoldImod'), @('FadeBack', 'ImageSpaceAdapters', '0F756F', 'FadeToBlackBackImod'),
    @('Screams', 'SoundMarkers', '148977', '_00E_MQ16_EchoScreamsM'), @('Wind', 'SoundMarkers', '02246F', 'AMBWindloopMountainsALP'), @('Embers', 'SoundMarkers', '137223', '_00E_FXFireEmbers01_indoorQuiet'),
    @('Heartbeat', 'SoundMarkers', '153B51', '_00E_MQ10a_HeartbeatM'), @('Ignite', 'SoundMarkers', '0A5EE0', '_00E_MAGFXFireOilIgniteLow'))) {
  if ((Read-Text (Find-Record (Join-Path $ref 'Skyrim') $o[1] $o[2])) -notmatch "(?m)^EditorID: $($o[3])$") { throw "$($o[2]) is not $($o[3])" }
  $props += @{ Name = $o[0]; Object = "$($o[2]):Skyrim.esm" }
}
foreach ($o in @(@('0B8F19', 'IdleWounded_01'), @('0B8F1B', 'IdleWounded_03'))) { if ((Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'IdleAnimations' $o[0])) -notmatch "(?m)^EditorID: $($o[1])$") { throw "$($o[0]) is not $($o[1])" } }   # the script looks them up
$psc = Read-Text (Join-Path $repo 'src\WritingOnTheWall\Scripts\source\_TWW_WardenVision.psc')
$wanted = @([regex]::Matches($psc, '(?m)^\w+ Property (\w+) Auto$') | ForEach-Object { $_.Groups[1].Value } | Sort-Object)
$given = @($props | ForEach-Object { $_.Name } | Sort-Object)
if (($wanted -join ' ') -ne ($given -join ' ')) { throw "script properties '$($wanted -join ' ')' but the quest fills '$($given -join ' ')'" }
$quest = "FormKey: $(Fk $ID.WarQuest)`nEditorID: _TWW_WardenVision`nVirtualMachineAdapter:`n  Scripts:`n  - Name: _TWW_WardenVision`n    Properties:`n"
foreach ($p in ($props | Sort-Object { $_.Name })) { $quest += "    - MutagenObjectType: ScriptObjectProperty`n      Name: $($p.Name)`n      Object: $($p.Object)`n" }
$quest += "Flags:`n- StartGameEnabled`n- 0x10`nPriority: 50`nType: Misc`nFilter: Generic\`nStages:`n- Index: 5`n  Flags:`n  - StartUpStage`n  LogEntries:`n  - Flags: []`nNextAliasID: 0`n"
Write-Text (Path-Of 'Quests' '_TWW_WardenVision' $ID.WarQuest) $quest
Write-Seq
"warden vision: $($props.Count) properties, $($LINES.Count) lines"
