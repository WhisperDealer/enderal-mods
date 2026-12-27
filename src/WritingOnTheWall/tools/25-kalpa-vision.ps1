#requires -Version 5.1
<#
.SYNOPSIS
  The eleventh vision, "The End of the Kalpa": the old hall under the Dock Tower (EAMlongtower 0647F3), before the outbreak.
  It starts when the player closes the Ancient Note on the altar. Run after 24 (its three men are the patterns), and before 11.

.DESCRIPTION
  The Abbot, the Quartermaster and the Magister of the Curarium look at the throne with the dragon round it. The Magister thinks the hall is
  older than the Pyreans, and that its people worshipped dragons. He reads "kalpa" in a letter and cannot translate it: it is what Enderal
  calls the Cycle, and none of them knows. Something moves behind the throne, and the Abbot has the gates closed.
  EAM's: the note 0A6D58, the throne 07FC9A, the dragon 089600, the toy dragon 0B754F on the altar, the gates closed after miners were lost
  (its book 0A6D59), and the Ancient Lost One 0895F3, who is what moved.
    three ghosts, a mark each; the script moves the marks to where they go next
    no trigger record: the quest script listens for the book menu, as in the Warden's tower (21)
#>
[CmdletBinding()] param()
. (Join-Path $PSScriptRoot 'tww-common.ps1')
$esc = [regex]::Escape($EAM)
if (-not (Test-Path (Join-Path $repo 'src\WritingOnTheWall\Scripts\compiled\_TWW_KalpaVision.pex'))) { throw 'compile _TWW_KalpaVision.psc first' }

$LINES = @(
  @('Magister', 'Look at the stonework, Abbot. The Pyreans never built like this.'),
  @('Abbot', 'You think it is older?'),
  @('Magister', 'Much older. The Pyreans only found it. Some of the writing here is theirs. The rest is in a language I have never seen.'),
  @('QM', 'And what is that thing supposed to be?'),
  @('Magister', 'A dragon. Coiled around the throne, where a king would have put his own face.'),
  @('Abbot', 'The shepherds say there are still dragons in these mountains. I always took it for a tale.'),
  @('Magister', 'These people did not. I believe they worshipped them.'),
  @('QM', 'Even their children did. Look. Someone carved a little one, for a toy.'),
  @('Magister', 'This letter speaks of the end of the kalpa.'),
  @('Abbot', 'Kalpa?'),
  @('Magister', "I can't translate it. An age, perhaps. A world that ends, and then begins again."),
  @('Abbot', 'Then their dragons did not save them.'),
  @('QM', 'Abbot. Something moved, behind the throne.'),
  @('Abbot', 'We have seen enough. Come, both of you. And have the gates closed behind us.'))

# ---------------------------------------------------------------- the hall, asserted
$cellFile = Join-Path $eamTree "Cells\5\3\EAMlongtower - 0647F3_$EAM\RecordData.yaml"
Assert-NotOverridden '0647F3' $EAM @('EAM')
$room = Read-Text $cellFile
foreach ($r in @(@('0A6D58', "0A6D57:$esc", '4589\.4893, -274\.8181, '), @('07FC9A', '[0-9A-F]{6}:Skyrim\.esm', '4820\.\d+, -11\.\d+, '), @('089600', '[0-9A-F]{6}:.+', '4852\.\d+, 81\.\d+, '), @('0B754F', '[0-9A-F]{6}:.+', '4562\.\d+, -287\.\d+, '), @('0895F3', "0895F2:$esc", '4765\.\d+, 78\.\d+, '))) {
  if ($room -notmatch "(?m)^  FormKey: $($r[0]):$esc\n(?:  [^\n]*\n)*?  Base: $($r[1])\n(?:  [^\n]*\n)*?    Position: $($r[2])") { throw "$($r[0]) is gone or has moved" }
}
$script = Read-Text (Join-Path $repo 'src\WritingOnTheWall\Scripts\source\_TWW_KalpaVision.psc')
# the other two books in the hall, which must not start it
foreach ($b in @(@('0895F4', '01F0D9:Enderal - Forgotten Stories\.esm'), @('0A6D30', '1379E3:Skyrim\.esm'))) {
  if ($room -notmatch "(?m)^  FormKey: $($b[0]):$esc\n(?:  [^\n]*\n)*?  Base: $($b[1])\n" -or -not $script.Contains("0x$($b[0])")) { throw "the spell book $($b[0]) changed, or the script does not know it" }
}

function Heading([double]$x, [double]$y, [double]$tx, [double]$ty) { $h = [Math]::Atan2($tx - $x, $ty - $y); if ($h -lt 0) { $h += 2 * [Math]::PI }; $h }
# where each stands: x, y and what they face. The dragon's head hangs over the throne's near end, at 4755, -145.
$SPOTS = @(
  @('AbbotMark', $ID.KalAbbotMark, 4715, -130, 4820, -30),
  @('MagisterMark', $ID.KalMagisterMark, 4745, -195, 4790, -70),
  @('QMMark', $ID.KalQMMark, 4800, -240, 4765, -130),
  @('QMAltar', $ID.KalQMAltar, 4705, -255, 4562, -288),
  @('MagisterAltar', $ID.KalMagisterAltar, 4662, -205, 4580, -285),
  @('Exit', $ID.KalExit, 4330, -60, 4000, 0),
  @('PlayerSpot', $ID.KalPlayerSpot, 4560, -190, 4745, -120))
$at = @{}
foreach ($s in $SPOTS) {
  $z = Navmesh-Height $cellFile $s[2] $s[3] -2540; if ($null -eq $z -or [Math]::Abs($z + 2540) -gt 20) { throw "the $($s[0]) marker is off the hall's navmesh ($z)" }
  $at[$s[0]] = @("$(F $s[2]), $(F $s[3]), $(F $z)", "0, 0, $(F (Heading $s[2] $s[3] $s[4] $s[5]))")
}

# ---------------------------------------------------------------- packages and ghosts
$stand = Read-Text (Path-Of 'Packages' '_TWW_PyreanQMStand' $ID.PyrQMStand)
foreach ($n in @(
    @('Abbot', $ID.KalAbbot, $ID.PyrAbbot, $ID.KalAbbotPackage, $ID.KalAbbotMark), @('QM', $ID.KalQM, $ID.PyrQM, $ID.KalQMPackage, $ID.KalQMMark),
    @('Magister', $ID.KalMagister, $ID.PyrMagister, $ID.KalMagisterPackage, $ID.KalMagisterMark))) {
  $t = Sub $stand '^FormKey: .+$' "FormKey: $(Fk $n[3])"
  $t = Sub $t '^EditorID: .+$' "EditorID: _TWW_Kalpa$($n[0])Stand"
  Write-Text (Path-Of 'Packages' "_TWW_Kalpa$($n[0])Stand" $n[3]) (Sub $t '^        Link: .+$' "        Link: $(Fk $n[4])")
  $t = Sub (Read-Text (Path-Of 'Npcs' "_TWW_Pyrean$($n[0])" $n[2])) '^FormKey: .+$' "FormKey: $(Fk $n[1])"
  $t = Sub $t '^EditorID: .+$' "EditorID: _TWW_Kalpa$($n[0])"
  Write-Text (Path-Of 'Npcs' "_TWW_Kalpa$($n[0])" $n[1]) (Sub $t '^Packages:\n(?:- .+\n)+' "Packages:`n- $(Fk $n[3])`n")
}
Write-Text (Path-Of 'FormLists' '_TWW_KalpaVisionRefs' $ID.KalVisionRefs) "FormKey: $(Fk $ID.KalVisionRefs)`nEditorID: _TWW_KalpaVisionRefs`nItems:`n- $(Fk $ID.KalAbbotRef)`n- $(Fk $ID.KalQMRef)`n- $(Fk $ID.KalMagisterRef)`n"

# ---------------------------------------------------------------- the cell
$refs = (Placed $ID.KalAbbotRef '_TWW_KalpaAbbotREF' (Fk $ID.KalAbbot) $at.AbbotMark[0] $at.AbbotMark[1] $true $true) +
  (Placed $ID.KalQMRef '_TWW_KalpaQMREF' (Fk $ID.KalQM) $at.QMMark[0] $at.QMMark[1] $true $true) +
  (Placed $ID.KalMagisterRef '_TWW_KalpaMagisterREF' (Fk $ID.KalMagister) $at.MagisterMark[0] $at.MagisterMark[1] $true $true)
foreach ($l in @(@('Dragon', '4790, -90, -2425'), @('Toy', '4561, -288, -2476'), @('Letter', '4589, -275, -2484'), @('Dark', '4850, 150, -2420'))) { $refs += Placed $ID["KalLook$($l[0])"] "_TWW_KalpaLook$($l[0])" '000034:Skyrim.esm' $l[1] '' }
foreach ($s in $SPOTS) { $refs += Placed $s[1] "_TWW_Kalpa$($s[0])" '000034:Skyrim.esm' $at[$s[0]][0] $at[$s[0]][1] }
Write-Text (Join-Path $tree "Cells\5\3\EAMlongtower - 0647F3_$EAM\RecordData.yaml") ((Cell-Header $cellFile) + "Persistent:`n" + $refs)

# ---------------------------------------------------------------- the lines
$props = @()
$speaker = @{ Abbot = $ID.KalAbbot; QM = $ID.KalQM; Magister = $ID.KalMagister }
for ($i = 1; $i -le $LINES.Count; $i++) {
  $dir = Write-PlayerTopic $ID["KalTopic$i"] "_TWW_KalpaVisionLine$i" '' $ID.KalBranch $ID.KalQuest
  Write-Info $dir $ID["KalInfo$i"] (Info-Text $ID["KalInfo$i"] @($LINES[$i - 1][1]) (Cond 'GetIsIDConditionData' @("Object: $(Fk $speaker[$LINES[$i - 1][0]])") '' 1))
  $props += @{ Name = "Line$i"; Object = (Fk $ID["KalTopic$i"]) }
}
Write-Text (Path-Of 'DialogBranches' '_TWW_KalpaVisionBranch' $ID.KalBranch) "FormKey: $(Fk $ID.KalBranch)`nEditorID: _TWW_KalpaVisionBranch`nQuest: $(Fk $ID.KalQuest)`nCategory: Player`nFlags: []`nStartingTopic: $(Fk $ID.KalTopic1)`n"

# ---------------------------------------------------------------- the quest
foreach ($o in @(@('Abbot', 'KalAbbotRef'), @('Quartermaster', 'KalQMRef'), @('Magister', 'KalMagisterRef'), @('VisionRefs', 'KalVisionRefs'), @('AbbotMark', 'KalAbbotMark'), @('QMMark', 'KalQMMark'),
    @('MagisterMark', 'KalMagisterMark'), @('QMAltar', 'KalQMAltar'), @('MagisterAltar', 'KalMagisterAltar'), @('ExitMark', 'KalExit'), @('PlayerSpot', 'KalPlayerSpot'),
    @('LookDragon', 'KalLookDragon'), @('LookToy', 'KalLookToy'), @('LookLetter', 'KalLookLetter'), @('LookDark', 'KalLookDark'))) { $props += @{ Name = $o[0]; Object = (Fk $ID[$o[1]]) } }
if ((Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'SoundMarkers' '0824AD')) -notmatch '(?m)^EditorID: _00E_VisionGlimpseWhisperM$') { throw '0824AD is not the whisper' }
$props += @{ Name = 'Whisper'; Object = '0824AD:Skyrim.esm' }
$wanted = @([regex]::Matches($script, '(?m)^\w+ Property (\w+) Auto$') | ForEach-Object { $_.Groups[1].Value } | Sort-Object)
$given = @($props | ForEach-Object { $_.Name } | Sort-Object)
if (($wanted -join ' ') -ne ($given -join ' ')) { throw "script properties '$($wanted -join ' ')' but the quest fills '$($given -join ' ')'" }
$quest = "FormKey: $(Fk $ID.KalQuest)`nEditorID: _TWW_KalpaVision`nVirtualMachineAdapter:`n  Scripts:`n  - Name: _TWW_KalpaVision`n    Properties:`n"
foreach ($p in ($props | Sort-Object { $_.Name })) { $quest += "    - MutagenObjectType: ScriptObjectProperty`n      Name: $($p.Name)`n      Object: $($p.Object)`n" }
$quest += "Flags:`n- StartGameEnabled`n- 0x10`nPriority: 50`nType: Misc`nFilter: Generic\`nStages:`n- Index: 5`n  Flags:`n  - StartUpStage`n  LogEntries:`n  - Flags: []`nNextAliasID: 0`n"
Write-Text (Path-Of 'Quests' '_TWW_KalpaVision' $ID.KalQuest) $quest
Write-Seq
"kalpa vision: $($props.Count) properties, $($LINES.Count) lines"
