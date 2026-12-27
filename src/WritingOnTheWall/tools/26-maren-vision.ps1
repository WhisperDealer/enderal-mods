#requires -Version 5.1
<#
.SYNOPSIS
  The twelfth vision, "My Sister Might": Maren's room in the dormitory (EAMdormitory 00220A), the night the sick broke loose.
  It starts when the player closes her journal. Run after 22 (its fists and package are used), after every run of 09, and before 11.

.DESCRIPTION
  Magister Dal'Ran knocks and takes Maren down to the docks; she leaves the journal for her sister. Nobody is seen (user, 2026-12-27).
  EAM's: Dal'Ran fled to the dock tower with some novices who were still well (its note 0BA76D). Ours: that he came for her, and the talk.
    two unseen ghosts, for the voices and their subtitles, with the voice types of the two bodies in the Dock Storage
    no trigger record: _TWW_MarenNote, on the journal, wakes the quest script
#>
[CmdletBinding()] param()
. (Join-Path $PSScriptRoot 'tww-common.ps1')
$esc = [regex]::Escape($EAM)
if (-not (Test-Path (Join-Path $repo 'src\WritingOnTheWall\Scripts\compiled\_TWW_MarenVision.pex'))) { throw 'compile _TWW_MarenVision.psc first' }

$LINES = @(
  @('DalRan', "Maren? It's Dal'Ran. Are you still yourself?"),
  @('Maren', 'I think so. How would I know?'),
  @('DalRan', "You'd have stopped asking. Get your coat. We're going down to the docks."),
  @('Maren', 'In this storm? No boat could leave.'),
  @('DalRan', "No. But there's a door down there, and it locks."),
  @('Maren', "I can't go yet. I haven't finished."),
  @('DalRan', 'Finished what?'),
  @('Maren', "...Nothing. It doesn't matter."),
  @('DalRan', "Leave the book, girl. Nobody's coming back for it."),
  @('Maren', 'My sister might.'))

# ---------------------------------------------------------------- the room, asserted
$cellFile = Join-Path $eamTree "Cells\4\1\EAMdormitory - 00220A_$EAM\RecordData.yaml"
Assert-NotOverridden '00220A' $EAM @('EAM')
if ((Read-Text $cellFile) -notmatch "(?m)^  Base: 093A78:Skyrim\.esm\n(?:  [^\n]*\n)*?    Position: 2690, 768, 40\.\d+\n") { throw 'the door of her room moved' }
$script = Read-Text (Join-Path $repo 'src\WritingOnTheWall\Scripts\source\_TWW_MarenVision.psc')
foreach ($s in @(@(2690, 860), @(2690, 620), @(2690, 720))) {
  $z = Navmesh-Height $cellFile $s[0] $s[1] 0; if ($null -eq $z -or [Math]::Abs($z) -gt 10) { throw "the spot $($s -join ', ') is off the room's navmesh ($z)" }
  if (-not $script.Contains("$($s[0]).0, $($s[1]).0, ")) { throw "the script no longer uses the spot $($s -join ', ')" }
}
if (-not (Read-Text (Join-Path $repo 'src\WritingOnTheWall\Scripts\source\_TWW_MarenNote.psc')).Contains(('GetFormFromFile(0x{0:X3}, "{1}")' -f $ID.MarQuest, $ESP))) { throw 'the journal does not wake this quest' }

# ---------------------------------------------------------------- the ghosts
$pattern = Read-Text (Path-Of 'Npcs' '_TWW_BathSister' $ID.BatSister)   # unseen as well: DoNothing package, no outfit
foreach ($n in @(@('_TWW_MarenDalRan', $ID.MarDalRan, '0A2291', "Magister Dal'Ran"), @('_TWW_MarenMaren', $ID.MarMaren, '0A228A', 'Maren'))) {
  $body = Read-Text (Find-Record $eamTree 'Npcs' $n[2])
  if ($body -match '(?m)^Template: ') { throw "$($n[2]) has a template now" }
  $t = Sub $pattern '^FormKey: .+$' "FormKey: $(Fk $n[1])"
  $t = Sub $t '^EditorID: .+$' "EditorID: $($n[0])"
  if ($body -notmatch '(?m)^  - Female$') { $t = Sub $t '^  Flags:\n  - Female\n' '' }
  $t = Sub $t '^Template: .+$' "Template: $($n[2]):$EAM"
  foreach ($k in 'Voice', 'Race') { $t = Sub $t "^${k}: .+$" ([regex]::Match($body, "(?m)^${k}: .+$").Value) }
  Write-Text (Path-Of 'Npcs' $n[0] $n[1]) (Sub $t '^  Value: Woman at the Door$' "  Value: $($n[3])")
}

# ---------------------------------------------------------------- the cell: the refs of 09, 18 and 19 stay
$refs = (Placed $ID.MarDalRanRef '_TWW_MarenDalRanREF' (Fk $ID.MarDalRan) '2690, 860, 1' '0, 0, 3.1415927' $true $true) +
  (Placed $ID.MarMarenRef '_TWW_MarenMarenREF' (Fk $ID.MarMaren) '2690, 620, 2' '' $true $true)
Merge-Refs (Join-Path $tree "Cells\4\1\EAMdormitory - 00220A_$EAM\RecordData.yaml") @('MarDalRanRef', 'MarMarenRef') $refs

# ---------------------------------------------------------------- the lines
$props = @()
$speaker = @{ DalRan = $ID.MarDalRan; Maren = $ID.MarMaren }
for ($i = 1; $i -le $LINES.Count; $i++) {
  $dir = Write-PlayerTopic $ID["MarTopic$i"] "_TWW_MarenVisionLine$i" '' $ID.MarBranch $ID.MarQuest
  Write-Info $dir $ID["MarInfo$i"] (Info-Text $ID["MarInfo$i"] @($LINES[$i - 1][1]) (Cond 'GetIsIDConditionData' @("Object: $(Fk $speaker[$LINES[$i - 1][0]])") '' 1))
  $props += @{ Name = "Line$i"; Object = (Fk $ID["MarTopic$i"]) }
}
Write-Text (Path-Of 'DialogBranches' '_TWW_MarenVisionBranch' $ID.MarBranch) "FormKey: $(Fk $ID.MarBranch)`nEditorID: _TWW_MarenVisionBranch`nQuest: $(Fk $ID.MarQuest)`nCategory: Player`nFlags: []`nStartingTopic: $(Fk $ID.MarTopic1)`n"

# ---------------------------------------------------------------- the quest
if ((Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'SoundMarkers' '13C409')) -notmatch '(?m)^EditorID: DRSWoodSingleLight02OpenM$') { throw '13C409 is not the door' }
if ((Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'SoundMarkers' '148977')) -notmatch '(?m)^EditorID: _00E_MQ16_EchoScreamsM$') { throw '148977 is not the screams' }
foreach ($o in @(@('DalRan', (Fk $ID.MarDalRanRef)), @('Maren', (Fk $ID.MarMarenRef)), @('Fists', (Fk $ID.BatFists)), @('DoorOpen', '13C409:Skyrim.esm'), @('Screams', '148977:Skyrim.esm'))) { $props += @{ Name = $o[0]; Object = $o[1] } }
$wanted = @([regex]::Matches($script, '(?m)^\w+ Property (\w+) Auto$') | ForEach-Object { $_.Groups[1].Value } | Sort-Object)
$given = @($props | ForEach-Object { $_.Name } | Sort-Object)
if (($wanted -join ' ') -ne ($given -join ' ')) { throw "script properties '$($wanted -join ' ')' but the quest fills '$($given -join ' ')'" }
$quest = "FormKey: $(Fk $ID.MarQuest)`nEditorID: _TWW_MarenVision`nVirtualMachineAdapter:`n  Scripts:`n  - Name: _TWW_MarenVision`n    Properties:`n"
foreach ($p in ($props | Sort-Object { $_.Name })) { $quest += "    - MutagenObjectType: ScriptObjectProperty`n      Name: $($p.Name)`n      Object: $($p.Object)`n" }
$quest += "Flags:`n- StartGameEnabled`n- 0x10`nPriority: 50`nType: Misc`nFilter: Generic\`nStages:`n- Index: 5`n  Flags:`n  - StartUpStage`n  LogEntries:`n  - Flags: []`nNextAliasID: 0`n"
Write-Text (Path-Of 'Quests' '_TWW_MarenVision' $ID.MarQuest) $quest
Write-Seq
"maren vision: $($props.Count) properties, $($LINES.Count) lines"
