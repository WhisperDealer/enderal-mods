#requires -Version 5.1
<#
.SYNOPSIS
  The sixth vision of the monastery's last days, and the first on the quest's way: the last song, in the
  dormitory's fireside room (EAMdormitory 00220A). It starts when the player comes into the room.
  Run after 18 and before 11. Run it again after 09, which writes the cell.

.DESCRIPTION
  A quest of its own, so a save that already runs the other visions is untouched. What it writes:
    two ghosts: the Apothecarius with the face of EAM's own body there (03FCB5), and a novice. Her body has the
      face of the jealous novice in the cellar (both are 02E614), so her ghost borrows another novice's
    a voice type on EAM's NPC 03FCB5: it has none, and a ghost takes its template's (as 09 does for the Arcanist)
    a persistent twin of the bench she sits on, a fire over the dead hearth, his two places swapped by a Global
    nine topics that are never offered to the player
    the song: a descriptor and marker for Sound/FX/MasterTomes/TWW_WinterSky.wav, which 19a makes (gitignored)
    a trigger box over the room. It only wakes the quest script, which waits until the player is close enough.
#>
[CmdletBinding()] param()
. (Join-Path $PSScriptRoot 'tww-common.ps1')
$esc = [regex]::Escape($EAM)
foreach ($s in '_TWW_SongVision', '_TWW_SongTrigger') { if (-not (Test-Path (Join-Path $repo "src\WritingOnTheWall\Scripts\compiled\$s.pex"))) { throw "compile $s.psc first" } }
if (-not (Test-Path (Join-Path $repo 'src\WritingOnTheWall\Sound\FX\MasterTomes\TWW_WinterSky.wav'))) { Write-Warning 'the song is not there: run 19a-winter-sky.py, or the scene plays without music' }

$LINES = @(
  @('Man', "There. Now we needn't listen to them."),
  @('Woman', "That's Henrik out there. He lent me his gloves yesterday."),
  @('Man', "That is the Red Madness, child. It isn't Henrik. Listen to the music."),
  @('Woman', 'My mother used to sing this one. The Winter Sky.'),
  @('Man', "When the pass clears in spring, I'll take you home to her myself."),
  @('Woman', "She'll have planted the beans by then. She always plants them too early."),
  @('Man', "Then you'll be there in time to scold her."),
  @('Man', 'Shall I wind it again?'),
  @('Man', '...Child?'))

# ---------------------------------------------------------------- the room, asserted
$cellFile = Join-Path $eamTree "Cells\4\1\EAMdormitory - 00220A_$EAM\RecordData.yaml"
Assert-NotOverridden '00220A' $EAM @('EAM')
$room = Read-Text $cellFile
foreach ($b in @(@('03FCB6', '03FCB5'), @('03FCB7', '02E614'))) {
  if ($room -notmatch "(?m)^  FormKey: $($b[0]):$esc\n(?:  [^\n]*\n)*?  Base: $($b[1]):$esc\n(?:  [^\n]*\n)*?  - StartsDead\n") { throw "the body $($b[0]) changed" }
}
if ([regex]::Matches($room, "(?m)^  Base: 03FCB5:$esc$").Count -ne 1) { throw 'the Apothecarius 03FCB5 is not placed exactly once' }
foreach ($r in @(@('037283', '06EF4B', '3352\.77\d*, 703\.16\d*, -107\.93\d*'), @('01D899', '0C2A00', '3581\.85\d*, 1218\.08\d*, -255\.4'), @('0155E2', '035F4D', '3393\.08\d*, 1025\.01\d*, -234\.05\d*'))) {
  if ($room -notmatch "(?m)^  FormKey: $($r[0]):$esc\n(?:  [^\n]*\n)*?  Base: $($r[1]):Skyrim\.esm\n(?:  [^\n]*\n)*?    Position: $($r[2])\n") { throw "the Koppophon, the bench or the hearth ($($r[0])) moved" }
}

function Heading([double]$x, [double]$y, [double]$tx, [double]$ty) { $h = [Math]::Atan2($tx - $x, $ty - $y); if ($h -lt 0) { $h += 2 * [Math]::PI }; $h }
# where each stands: x, y and what they face
$SPOTS = @(
  @('ManWind', $ID.SonManWind, 3458, 672, 3353, 703),   # clear of the chair at 3408, 735, which pushed him off his mark
  @('ManHearth', $ID.SonManHearth, 3482, 1065, 3393, 1025))   # a step from where he lies (3487, 1105)
$at = @{}
foreach ($s in $SPOTS) {
  $z = Navmesh-Height $cellFile $s[2] $s[3]; if ($null -eq $z -or $z -gt -200) { throw "the $($s[0]) marker is off the room's navmesh" }
  $at[$s[0]] = @("$(F $s[2]), $(F $s[3]), $(F $z)", "0, 0, $(F (Heading $s[2] $s[3] $s[4] $s[5]))")
}

# ---------------------------------------------------------------- packages
foreach ($g in @(,@('_TWW_SongManPlace', $ID.SonManPlace))) { Write-Text (Path-Of 'Globals' $g[0] $g[1]) "MutagenObjectType: GlobalShort`nFormKey: $(Fk $g[1])`nEditorID: $($g[0])`nData: 0`n" }
$walk = Read-Text (Path-Of 'Packages' '_TWW_KitchenQMWait' $ID.KitWaitPackage)
foreach ($p in @(
    @('_TWW_SongManWind', $ID.SonManWindPackage, $ID.SonManWind, $ID.SonManPlace, 0), @('_TWW_SongManHearth', $ID.SonManHearthPackage, $ID.SonManHearth, $ID.SonManPlace, 1))) {
  $t = Sub $walk '^FormKey: .+$' "FormKey: $(Fk $p[1])"
  $t = Sub $t '^EditorID: .+$' "EditorID: $($p[0])"
  $t = Sub $t '^        Link: .+$' "        Link: $(Fk $p[2])"
  $cut = $t.IndexOf("`nConditions:`n"); if ($cut -lt 0) { throw 'the travel package has no conditions' }
  Write-Text (Path-Of 'Packages' $p[0] $p[1]) ($t.Substring(0, $cut + 1) + "Conditions:`n" + (Cond-Global (Fk $p[3]) $p[4]))
}
# on the bench: the Abbot's supper package. She never leaves it (user, 2026-12-26).
$sit = Read-Text (Path-Of 'Packages' '_TWW_AbbotSit' $ID.AbbSitPackage)
$sit = Sub $sit '^FormKey: .+$' "FormKey: $(Fk $ID.SonWomanSitPackage)"
$sit = Sub $sit '^EditorID: .+$' 'EditorID: _TWW_SongWomanSit'
$sit = Sub $sit '^      Reference: .+$' "      Reference: $(Fk $ID.SonBench)"
Write-Text (Path-Of 'Packages' '_TWW_SongWomanSit' $ID.SonWomanSitPackage) $sit

# ---------------------------------------------------------------- the ghosts
# EAM's dead Apothecarius gets SureAI's Apothecarius voice type; nothing else on him changes.
Assert-NotOverridden '03FCB5' $EAM @('EAM')
$body = Read-Text (Find-Record $eamTree 'Npcs' '03FCB5')
if ($body -match '(?m)^(VirtualMachineAdapter|Voice|Template):' -or $body -notmatch '(?m)^  Value: Apothecarius$') { throw 'the Apothecarius 03FCB5 is not as he was' }
$voices = @{ Man = '0D8F6D:Skyrim.esm'; Woman = '14CEFF:Skyrim.esm' }   # VT_Male_Apothecarius01, VT_Female_Generic_Novice_02
Write-Text (Join-Path $tree ('Npcs\' + [IO.Path]::GetFileName((Find-Record $eamTree 'Npcs' '03FCB5')))) (Sub $body '^Race:' "Voice: $($voices.Man)`nRace:")
$novice = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Npcs' '1496F2')
if ($novice -notmatch '(?m)^EditorID: _00E_SuntempleTrainingNovice02$' -or $novice -notmatch '(?m)^  - Female$' -or $novice -match '(?m)^Template: ' -or $novice -notmatch "(?m)^Voice: $($voices.Woman)$") { throw '1496F2 is not the novice this was built from' }
$herBody = Read-Text (Find-Record $eamTree 'Npcs' '02E614')
$pattern = Read-Text (Path-Of 'Npcs' '_TWW_AbbotGhost' $ID.AbbGhost)
foreach ($n in @(
    @('_TWW_SongMan', $ID.SonMan, "03FCB5:$EAM", $body, $body, $voices.Man, 'Apothecarius', @($ID.SonManHearthPackage, $ID.SonManWindPackage)),
    @('_TWW_SongWoman', $ID.SonWoman, '1496F2:Skyrim.esm', $novice, $herBody, $voices.Woman, 'Novice', @($ID.SonWomanSitPackage)))) {
  $t = Sub $pattern '^FormKey: .+$' "FormKey: $(Fk $n[1])"
  $t = Sub $t '^EditorID: .+$' "EditorID: $($n[0])"
  if ($n[3] -match '(?m)^  - Female$') { $t = Sub $t '^Configuration:$' "Configuration:`n  Flags:`n  - Female" }
  $t = Sub $t '^Voice: .+$' "Voice: $($n[5])"
  $t = Sub $t '^Template: .+$' "Template: $($n[2])"
  $t = Sub $t '^Race: .+$' ([regex]::Match($n[3], '(?m)^Race: .+$').Value)
  $t = Sub $t '^DefaultOutfit: .+$' ([regex]::Match($n[4], '(?m)^DefaultOutfit: .+$').Value)   # the clothes the body lies in
  $t = Sub $t '^  Value: Abbot$' "  Value: $($n[6])"
  $t = Sub $t '^Packages:\n(?:- .+\n)+' ("Packages:`n" + (($n[7] | ForEach-Object { "- $(Fk $_)`n" }) -join ''))
  Write-Text (Path-Of 'Npcs' $n[0] $n[1]) $t
}
Write-Text (Path-Of 'FormLists' '_TWW_SongVisionRefs' $ID.SonVisionRefs) "FormKey: $(Fk $ID.SonVisionRefs)`nEditorID: _TWW_SongVisionRefs`nItems:`n- $(Fk $ID.SonManRef)`n- $(Fk $ID.SonWomanRef)`n"

# ---------------------------------------------------------------- the song: SureAI's bard instrumental with our file
$snd = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'SoundDescriptors' '1495AB')
$snd = Sub $snd '^FormKey: .+$' "FormKey: $(Fk $ID.SonSongDesc)"
$snd = Sub $snd '^EditorID: _00E_BardInstrumentalLastSunset$' 'EditorID: _TWW_WinterSky'
$snd = Sub $snd '^- data\\sound\\.+\.wav$' '- data\sound\FX\MasterTomes\TWW_WinterSky.wav'
Write-Text (Path-Of 'SoundDescriptors' '_TWW_WinterSky' $ID.SonSongDesc) $snd
Write-Text (Path-Of 'SoundMarkers' '_TWW_WinterSkyM' $ID.SonSong) "FormKey: $(Fk $ID.SonSong)`nEditorID: _TWW_WinterSkyM`nSoundDescriptor: $(Fk $ID.SonSongDesc)`n"

# ---------------------------------------------------------------- the trigger: the shape of defaultActivateSelfTRIG 048AC0
Write-Text (Path-Of 'Activators' '_TWW_SongTrigAct' $ID.SonTrigAct) "FormKey: $(Fk $ID.SonTrigAct)`nEditorID: _TWW_SongTrigAct`nVirtualMachineAdapter:`n  Scripts:`n  - Name: _TWW_SongTrigger`n    Properties:`n    - MutagenObjectType: ScriptObjectProperty`n      Name: Vision`n      Object: $(Fk $ID.SonQuest)`nObjectBounds:`n  First: -330, -390, -120`n  Second: 330, 390, 120`nMarkerColor: '#00CC4C33'`nFlags: []`n"

# ---------------------------------------------------------------- the cell: 09's and 18's refs stay, ours go in beside them
$bench = @('3581.8547, 1218.0823, -255.4', '0, -0, 3.1415927')
$refs = (Placed $ID.SonManRef '_TWW_SongManREF' (Fk $ID.SonMan) $at.ManWind[0] $at.ManWind[1] $true $true) +
  (Placed $ID.SonWomanRef '_TWW_SongWomanREF' (Fk $ID.SonWoman) $bench[0] $bench[1] $true $true) +
  (Placed $ID.SonBench '_TWW_SongBench' '0C2A00:Skyrim.esm' $bench[0] $bench[1] $true) +
  (Placed $ID.SonFireParent '_TWW_SongFireParent' '000034:Skyrim.esm' '3393.086, 1025.0132, -234' '' $true) +
  (Placed $ID.SonFire '_TWW_SongFire' '04318B:Skyrim.esm' '3393.086, 1025.0132, -234.05862' '' $false $false $ID.SonFireParent) +
  (Placed $ID.SonFireLight '_TWW_SongFireLight' '0CB92C:Skyrim.esm' '3440, 1025, -190' '' $false $false $ID.SonFireParent) +
  (Placed $ID.SonLookFire '_TWW_SongLookFire' '000034:Skyrim.esm' '3393, 1025, -190' '') +
  (Placed $ID.SonLookDoor '_TWW_SongLookDoor' '000034:Skyrim.esm' '3985, 508, -150' '') +
  (Placed $ID.SonKoppophon '_TWW_SongKoppophon' '000034:Skyrim.esm' '3353, 703, -90' '')
foreach ($s in $SPOTS) { $refs += Placed $s[1] "_TWW_Song$($s[0])" '000034:Skyrim.esm' $at[$s[0]][0] $at[$s[0]][1] }
$refs += Sub (Placed $ID.SonTrigger '_TWW_SongTriggerREF' (Fk $ID.SonTrigAct) '3650, 890, -180' '') '^  Placement:$' "  Primitive:`n    Bounds: 330, 390, 120`n    Color: '#00CC4C33'`n    Unknown: 0.15`n    Type: Box`n  Placement:"
Merge-Refs (Join-Path $tree "Cells\4\1\EAMdormitory - 00220A_$EAM\RecordData.yaml") @('SonManRef', 'SonWomanRef', 'SonBench', 'SonFireParent', 'SonFire', 'SonFireLight', 'SonLookFire', 'SonLookDoor', 'SonKoppophon', 'SonManWind', 'SonManHearth', 'SonTrigger') $refs

# ---------------------------------------------------------------- the lines
$props = @()
$speaker = @{ Man = $ID.SonMan; Woman = $ID.SonWoman }
for ($i = 1; $i -le $LINES.Count; $i++) {
  $dir = Write-PlayerTopic $ID["SonTopic$i"] "_TWW_SongVisionLine$i" '' $ID.SonBranch $ID.SonQuest
  Write-Info $dir $ID["SonInfo$i"] (Info-Text $ID["SonInfo$i"] @($LINES[$i - 1][1]) (Cond 'GetIsIDConditionData' @("Object: $(Fk $speaker[$LINES[$i - 1][0]])") '' 1))
  $props += @{ Name = "Line$i"; Object = (Fk $ID["SonTopic$i"]) }
}
Write-Text (Path-Of 'DialogBranches' '_TWW_SongVisionBranch' $ID.SonBranch) "FormKey: $(Fk $ID.SonBranch)`nEditorID: _TWW_SongVisionBranch`nQuest: $(Fk $ID.SonQuest)`nCategory: Player`nFlags: []`nStartingTopic: $(Fk $ID.SonTopic1)`n"

# ---------------------------------------------------------------- the quest
foreach ($o in @(@('Man', 'SonManRef'), @('Woman', 'SonWomanRef'), @('VisionRefs', 'SonVisionRefs'), @('ManPlace', 'SonManPlace'),
    @('ManWind', 'SonManWind'), @('ManHearth', 'SonManHearth'), @('Bench', 'SonBench'), @('FireParent', 'SonFireParent'),
    @('LookAtFire', 'SonLookFire'), @('LookAtDoor', 'SonLookDoor'), @('Koppophon', 'SonKoppophon'), @('Song', 'SonSong'))) { $props += @{ Name = $o[0]; Object = (Fk $ID[$o[1]]) } }
# SureAI's records, each checked by EditorID
foreach ($o in @(
    @('EyesMad', 'TextureSets', '097C1E', '_00E_MaleEyesPosessed'),
    @('Screams', 'SoundMarkers', '148977', '_00E_MQ16_EchoScreamsM'), @('Wind', 'SoundMarkers', '02246F', 'AMBWindloopMountainsALP'), @('Embers', 'SoundMarkers', '137223', '_00E_FXFireEmbers01_indoorQuiet'))) {
  if ((Read-Text (Find-Record (Join-Path $ref 'Skyrim') $o[1] $o[2])) -notmatch "(?m)^EditorID: $($o[3])$") { throw "$($o[2]) is not $($o[3])" }
  $props += @{ Name = $o[0]; Object = "$($o[2]):Skyrim.esm" }
}
$psc = Read-Text (Join-Path $repo 'src\WritingOnTheWall\Scripts\source\_TWW_SongVision.psc')
$wanted = @([regex]::Matches($psc, '(?m)^\w+ Property (\w+) Auto$') | ForEach-Object { $_.Groups[1].Value } | Sort-Object)
$given = @($props | ForEach-Object { $_.Name } | Sort-Object)
if (($wanted -join ' ') -ne ($given -join ' ')) { throw "script properties '$($wanted -join ' ')' but the quest fills '$($given -join ' ')'" }
$quest = "FormKey: $(Fk $ID.SonQuest)`nEditorID: _TWW_SongVision`nVirtualMachineAdapter:`n  Scripts:`n  - Name: _TWW_SongVision`n    Properties:`n"
foreach ($p in ($props | Sort-Object { $_.Name })) { $quest += "    - MutagenObjectType: ScriptObjectProperty`n      Name: $($p.Name)`n      Object: $($p.Object)`n" }
$quest += "Flags:`n- StartGameEnabled`n- 0x10`nPriority: 50`nType: Misc`nFilter: Generic\`nStages:`n- Index: 5`n  Flags:`n  - StartUpStage`n  LogEntries:`n  - Flags: []`nNextAliasID: 0`n"
Write-Text (Path-Of 'Quests' '_TWW_SongVision' $ID.SonQuest) $quest
Write-Seq
"song vision: $($props.Count) properties, $($LINES.Count) lines"
