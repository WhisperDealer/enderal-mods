#requires -Version 5.1
<#
.SYNOPSIS
  The eighth vision of the monastery's last days: "Ten Steps", in the locked steam bath of the bathhouse (EAMbathhouse
  00671D). It starts when the player walks in. Run after 22a and before 11.

.DESCRIPTION
  A couple listens to the Red Madness through a shut door. All of it is only heard.
  EAM's: the two bodies 027F66 and 027F68, their clothes across the corridor, the big bath boarded up from outside with an
  oil barrel and burnt bodies in it, and a dead woman there (051CF8) with nearly the same face: her sister, says the vision.
    three ghosts with the faces of those three bodies. The sister stays unseen behind the door, for her voice and subtitle
    the poses and the pinning of the Warden's tower (21)
    fists on the door: our own wav (22a), because the wav SureAI's knock names is in no archive
    a trigger box over the room. It only wakes the quest script, which sets the player down behind the couple, facing
    the door, and lets them only look (user, 2026-12-27).
#>
[CmdletBinding()] param()
. (Join-Path $PSScriptRoot 'tww-common.ps1')
$esc = [regex]::Escape($EAM)
foreach ($s in '_TWW_BathVision', '_TWW_BathTrigger') { if (-not (Test-Path (Join-Path $repo "src\WritingOnTheWall\Scripts\compiled\$s.pex"))) { throw "compile $s.psc first" } }
if (-not (Test-Path (Join-Path $repo 'src\WritingOnTheWall\Sound\FX\MasterTomes\TWW_DoorFists.wav'))) { throw 'run 22a-door-fists.py first' }

$LINES = @(
  @('Man', "There. Somebody's dropped a tray."),
  @('Woman', 'A very large tray.'),
  @('Sister', "Open the door! Please, it's me!"),
  @('Woman', "That's my sister."),
  @('Man', '...It sounds like her.'),
  @('Sister', "They're coming. Please!"),
  @('Woman', "She's stopped."),
  @('Man', "Then she's found somewhere better. More wine?"),
  @('Woman', "They're nailing the big bath shut. There are people in there."),
  @('Man', "It's the carpenter. He's been promising to fix that door since autumn."),
  @('Woman', "Tell me that's a tray, too."),
  @('Man', "Don't listen. One more hour, and then we'll go."),
  @('Woman', 'Our clothes are out there.'),
  @('Man', "Ten steps. As soon as it's quiet."),
  @('Woman', 'It is quiet.'),
  @('Man', '...One more hour.'))

# ---------------------------------------------------------------- the room, asserted
$cellFile = Join-Path $eamTree "Cells\7\9\EAMbathhouse - 00671D_$EAM\RecordData.yaml"
Assert-NotOverridden '00671D' $EAM @('EAM')
$room = Read-Text $cellFile
foreach ($b in @(@('027F66', '027F64', '844\.5\d*, 192\.4\d*, 14\.2\d*'), @('027F68', '027F67', '910\.4\d*, 158\.3\d*, 12\.9\d*'), @('051CF8', '027F65', '[^\n]*'))) {
  if ($room -notmatch "(?m)^  FormKey: $($b[0]):$esc\n(?:  [^\n]*\n)*?  Base: $($b[1]):$esc\n(?:  [^\n]*\n)*?    Position: $($b[2])\n(?:  [^\n]*\n)*?  - StartsDead\n") { throw "the body $($b[0]) changed" }
}
if ($room -notmatch "(?m)^  FormKey: 015536:$esc\n(?:  [^\n]*\n)*?  Base: 093A78:Skyrim\.esm\n(?:  [^\n]*\n)*?    Level: Adept\n") { throw 'the locked door 015536 changed' }

# The room's own axes: the door's line runs through 816, 64; $in is into the room, to the window, $side along the door's wall.
# They sit on the grate with their backs to the window. Checked by drawing the poses' bones into a render (2026-12-27).
# The grate's collision is at 3.6 (inspect_refs.py).
$floor = 3.6; $h = 210.0 * [Math]::PI / 180
$rot = "0, 0, $(F $h)"
function At([double]$deep, [double]$along, [double]$up) { "$(F (816 + 0.5 * $deep + 0.866 * $along)), $(F (64 + 0.866 * $deep - 0.5 * $along)), $(F ($floor + $up))" }
$manPos = At 133 -27 0; $womanPos = At 133 27 0

# ---------------------------------------------------------------- packages: SureAI's DoNothing, without its condition
$idle = Read-Text (Path-Of 'Packages' '_TWW_WardenManStay' $ID.WarManPackage)
if ($idle -notmatch '(?m)^PackageTemplate: 0654E2:Skyrim\.esm$' -or $idle -match '(?m)^Conditions:') { throw 'the Warden''s package is not the one 21 writes' }
foreach ($p in @(@('_TWW_BathManStay', $ID.BatManPackage), @('_TWW_BathWomanStay', $ID.BatWomanPackage), @('_TWW_BathSisterStay', $ID.BatSisterPackage))) {
  $t = Sub $idle '^FormKey: .+$' "FormKey: $(Fk $p[1])"
  Write-Text (Path-Of 'Packages' $p[0] $p[1]) (Sub $t '^EditorID: .+$' "EditorID: $($p[0])")
}

# ---------------------------------------------------------------- the ghosts, undressed as the bodies are: no outfit
$voices = @{ Man = '1485DD:Skyrim.esm'; Woman = '06A207:Skyrim.esm' }   # VT_Male_Nobleman01, VT_Female_GossipWoman02 (both women)
$pattern = Read-Text (Path-Of 'Npcs' '_TWW_AbbotGhost' $ID.AbbGhost)
foreach ($n in @(
    @('_TWW_BathMan', $ID.BatMan, '027F67', $voices.Man, 'Apothecarius', $ID.BatManPackage),
    @('_TWW_BathWoman', $ID.BatWoman, '027F64', $voices.Woman, 'Apothecarius', $ID.BatWomanPackage),
    @('_TWW_BathSister', $ID.BatSister, '027F65', $voices.Woman, 'Woman at the Door', $ID.BatSisterPackage))) {
  $theirs = Read-Text (Find-Record $eamTree 'Npcs' $n[2])
  if ($theirs -match '(?m)^(Template|DefaultOutfit|Items):' -or $theirs -notmatch "(?m)^Voice: $($n[3])$") { throw "$($n[2]) is not the body this was built from" }
  $t = Sub $pattern '^FormKey: .+$' "FormKey: $(Fk $n[1])"
  $t = Sub $t '^EditorID: .+$' "EditorID: $($n[0])"
  if ($theirs -match '(?m)^  - Female$') { $t = Sub $t '^Configuration:$' "Configuration:`n  Flags:`n  - Female" }
  $t = Sub $t '^Voice: .+$' "Voice: $($n[3])"
  $t = Sub $t '^Template: .+$' "Template: $($n[2]):$EAM"
  $t = Sub $t '^Race: .+$' ([regex]::Match($theirs, '(?m)^Race: .+$').Value)
  $t = Sub $t '^DefaultOutfit: .+\n?' ''
  $t = Sub $t '^  Value: Abbot$' "  Value: $($n[4])"
  $t = Sub $t '^Packages:\n(?:- .+\n)+' "Packages:`n- $(Fk $n[5])`n"
  Write-Text (Path-Of 'Npcs' $n[0] $n[1]) $t
}
Write-Text (Path-Of 'FormLists' '_TWW_BathVisionRefs' $ID.BatVisionRefs) "FormKey: $(Fk $ID.BatVisionRefs)`nEditorID: _TWW_BathVisionRefs`nItems:`n- $(Fk $ID.BatManRef)`n- $(Fk $ID.BatWomanRef)`n"

# ---------------------------------------------------------------- two sounds: our fists, and a marker for the game's dropped pans
$snd = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'SoundDescriptors' '1067E4')
$snd = Sub $snd '^FormKey: .+$' "FormKey: $(Fk $ID.BatFistsDesc)"
$snd = Sub $snd '^EditorID: _00E_MQ07a_DoorBang$' 'EditorID: _TWW_DoorFists'
$snd = Sub $snd '^- data\\Sound\\.+\.wav$' '- data\Sound\FX\MasterTomes\TWW_DoorFists.wav'
Write-Text (Path-Of 'SoundDescriptors' '_TWW_DoorFists' $ID.BatFistsDesc) $snd
Write-Text (Path-Of 'SoundMarkers' '_TWW_DoorFistsM' $ID.BatFists) "FormKey: $(Fk $ID.BatFists)`nEditorID: _TWW_DoorFistsM`nSoundDescriptor: $(Fk $ID.BatFistsDesc)`n"
if ((Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'SoundDescriptors' '050AF4')) -notmatch '(?m)^EditorID: PHYPotsPansHSD$') { throw '050AF4 is not the dropped pans' }
Write-Text (Path-Of 'SoundMarkers' '_TWW_DroppedTrayM' $ID.BatTray) "FormKey: $(Fk $ID.BatTray)`nEditorID: _TWW_DroppedTrayM`nSoundDescriptor: 050AF4:Skyrim.esm`n"

# ---------------------------------------------------------------- the trigger
Write-Text (Path-Of 'Activators' '_TWW_BathTrigAct' $ID.BatTrigAct) "FormKey: $(Fk $ID.BatTrigAct)`nEditorID: _TWW_BathTrigAct`nVirtualMachineAdapter:`n  Scripts:`n  - Name: _TWW_BathTrigger`n    Properties:`n    - MutagenObjectType: ScriptObjectProperty`n      Name: Vision`n      Object: $(Fk $ID.BatQuest)`nObjectBounds:`n  First: -110, -100, -90`n  Second: 110, 100, 90`nMarkerColor: '#00CC4C33'`nFlags: []`n"

# ---------------------------------------------------------------- the cell
$refs = (Placed $ID.BatManRef '_TWW_BathManREF' (Fk $ID.BatMan) $manPos $rot $true $true) +
  (Placed $ID.BatWomanRef '_TWW_BathWomanREF' (Fk $ID.BatWoman) $womanPos $rot $true $true) +
  (Placed $ID.BatSisterRef '_TWW_BathSisterREF' (Fk $ID.BatSister) (At -70 0 0) "0, 0, $(F ($h - [Math]::PI))" $true $true) +
  (Placed $ID.BatManMarker '_TWW_BathManMarker' '000034:Skyrim.esm' $manPos $rot) +
  (Placed $ID.BatWomanMarker '_TWW_BathWomanMarker' '000034:Skyrim.esm' $womanPos $rot) +
  (Placed $ID.BatSisterMarker '_TWW_BathSisterMarker' '000034:Skyrim.esm' (At -70 0 0) "0, 0, $(F ($h - [Math]::PI))") +
  (Placed $ID.BatPlayerSpot '_TWW_BathPlayerSpot' '000034:Skyrim.esm' (At 200 0 6.4) $rot) +
  (Placed $ID.BatFireLight '_TWW_BathFireLight' '0CB92C:Skyrim.esm' (At 110 0 26) '' $true) +
  (Sub (Placed $ID.BatSteam '_TWW_BathSteam' '0B944B:Skyrim.esm' (At 120 0 30) '' $true) '^  Placement:$' "  Scale: 0.4`n  Placement:") +
  (Placed $ID.BatLookDoor '_TWW_BathLookDoor' '000034:Skyrim.esm' (At 0 0 55) '') +
  (Placed $ID.BatCorridor '_TWW_BathCorridor' '000034:Skyrim.esm' (At -110 -190 60) '') +
  (Sub (Placed $ID.BatTrigger '_TWW_BathTriggerREF' (Fk $ID.BatTrigAct) (At 115 0 80) $rot) '^  Placement:$' "  Primitive:`n    Bounds: 110, 100, 90`n    Color: '#00CC4C33'`n    Unknown: 0.15`n    Type: Box`n  Placement:")
if ((Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'MoveableStatics' '0B944B')) -notmatch '(?m)^EditorID: FXMistLowWet01HalfVis$') { throw '0B944B is not the mist' }
Write-Text (Join-Path $tree "Cells\7\9\EAMbathhouse - 00671D_$EAM\RecordData.yaml") ((Cell-Header $cellFile) + "Persistent:`n" + $refs)

# ---------------------------------------------------------------- the lines
$props = @()
$speaker = @{ Man = $ID.BatMan; Woman = $ID.BatWoman; Sister = $ID.BatSister }
for ($i = 1; $i -le $LINES.Count; $i++) {
  $dir = Write-PlayerTopic $ID["BatTopic$i"] "_TWW_BathVisionLine$i" '' $ID.BatBranch $ID.BatQuest
  Write-Info $dir $ID["BatInfo$i"] (Info-Text $ID["BatInfo$i"] @($LINES[$i - 1][1]) (Cond 'GetIsIDConditionData' @("Object: $(Fk $speaker[$LINES[$i - 1][0]])") '' 1))
  $props += @{ Name = "Line$i"; Object = (Fk $ID["BatTopic$i"]) }
}
Write-Text (Path-Of 'DialogBranches' '_TWW_BathVisionBranch' $ID.BatBranch) "FormKey: $(Fk $ID.BatBranch)`nEditorID: _TWW_BathVisionBranch`nQuest: $(Fk $ID.BatQuest)`nCategory: Player`nFlags: []`nStartingTopic: $(Fk $ID.BatTopic1)`n"

# ---------------------------------------------------------------- the quest
foreach ($o in @(@('Man', 'BatManRef'), @('Woman', 'BatWomanRef'), @('Sister', 'BatSisterRef'), @('VisionRefs', 'BatVisionRefs'), @('ManMarker', 'BatManMarker'), @('WomanMarker', 'BatWomanMarker'),
    @('SisterMarker', 'BatSisterMarker'), @('PlayerSpot', 'BatPlayerSpot'), @('FireLight', 'BatFireLight'), @('Mist', 'BatSteam'), @('LookDoor', 'BatLookDoor'), @('Corridor', 'BatCorridor'),
    @('Fists', 'BatFists'), @('Tray', 'BatTray'))) { $props += @{ Name = $o[0]; Object = (Fk $ID[$o[1]]) } }
# SureAI's records, each checked by EditorID
foreach ($o in @(
    @('SitPropped', 'IdleAnimations', '0B8F19', 'IdleWounded_01'), @('SitHuddled', 'IdleAnimations', '0B8F1B', 'IdleWounded_03'),
    @('Hammer', 'SoundMarkers', '0EA51D', 'NPCHumanBlacksmithRepairHammer'), @('Ignite', 'SoundMarkers', '0A5EE0', '_00E_MAGFXFireOilIgniteLow'), @('Blaze', 'SoundMarkers', '1496ED', 'FXExplosionFirestormNearM'),
    @('Screams', 'SoundMarkers', '148977', '_00E_MQ16_EchoScreamsM'), @('SteamLoop', 'SoundMarkers', '0F9B47', 'AMBWaterSteamPools2DLP'), @('FireOut', 'SoundMarkers', '1080CD', 'FXFireOut'),
    @('BodyFall', 'SoundMarkers', '07BB9C', '_00E_NPCKillBodyfall'))) {
  if ((Read-Text (Find-Record (Join-Path $ref 'Skyrim') $o[1] $o[2])) -notmatch "(?m)^EditorID: $($o[3])$") { throw "$($o[2]) is not $($o[3])" }
  $props += @{ Name = $o[0]; Object = "$($o[2]):Skyrim.esm" }
}
$psc = Read-Text (Join-Path $repo 'src\WritingOnTheWall\Scripts\source\_TWW_BathVision.psc')
$wanted = @([regex]::Matches($psc, '(?m)^\w+ Property (\w+) Auto$') | ForEach-Object { $_.Groups[1].Value } | Sort-Object)
$given = @($props | ForEach-Object { $_.Name } | Sort-Object)
if (($wanted -join ' ') -ne ($given -join ' ')) { throw "script properties '$($wanted -join ' ')' but the quest fills '$($given -join ' ')'" }
$quest = "FormKey: $(Fk $ID.BatQuest)`nEditorID: _TWW_BathVision`nVirtualMachineAdapter:`n  Scripts:`n  - Name: _TWW_BathVision`n    Properties:`n"
foreach ($p in ($props | Sort-Object { $_.Name })) { $quest += "    - MutagenObjectType: ScriptObjectProperty`n      Name: $($p.Name)`n      Object: $($p.Object)`n" }
$quest += "Flags:`n- StartGameEnabled`n- 0x10`nPriority: 50`nType: Misc`nFilter: Generic\`nStages:`n- Index: 5`n  Flags:`n  - StartUpStage`n  LogEntries:`n  - Flags: []`nNextAliasID: 0`n"
Write-Text (Path-Of 'Quests' '_TWW_BathVision' $ID.BatQuest) $quest
Write-Seq
"bathhouse vision: $($props.Count) properties, $($LINES.Count) lines"
