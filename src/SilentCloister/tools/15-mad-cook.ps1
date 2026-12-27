#requires -Version 5.1
<#
.SYNOPSIS
  Lines for the LIVING Mad Cook in EAM's kitchen (NPC 03FCA7), in the voice he has in the vision
  (14-kitchen-vision.ps1). Run before 11. Text and choice of lines: the user, 2026-12-26.

.DESCRIPTION
  EAM gives him no dialogue. He is in the bandit faction with VT_Male_Brigand01, but fails the
  conditions of nearly every line of SureAI's BanditDialogue (0668A1, priority 99), so he fought almost
  silently. A dialogue quest of our own at priority 100 is asked first. Nothing of EAM's is
  overridden: every line is conditioned on his NPC record, and the recordings go under
  VT_Male_Brigand01, the voice type of the NPC his face comes from.
  One topic per subtype: a second one on a quest crashed the game (tsc-common, Write-BarkTopic).
#>
[CmdletBinding()] param()
. (Join-Path $PSScriptRoot 'tsc-common.ps1')
if ((Read-Text (Find-Record $eamTree 'Npcs' '03FCA7')) -notmatch '(?m)^  Value: Mad Cook$') { throw '03FCA7 is not the Mad Cook' }
$isCook = Cond 'GetIsIDConditionData' @("Object: 03FCA7:$EAM") '' 1
$q = $ID.CookQuest
Write-Text (Path-Of 'Quests' '_TSC_MadCook' $q) "FormKey: $(Fk $q)`nEditorID: _TSC_MadCook`nFlags:`n- StartGameEnabled`n- 0x10`nPriority: 100`nType: Misc`nFilter: Generic\`nStages:`n- Index: 5`n  Flags:`n  - StartUpStage`n  LogEntries:`n  - Flags: []`nNextAliasID: 0`n"

# SureAI's topic of the same subtype gives category and subtype
$barks = @(
  @{ Src = '0F8597'; Topic = $ID.CookIdle;   Edid = '_TSC_MadCook_Idle';   Lines = @('A little salt, Quartermaster. You were always so bland.') }
  @{ Src = '139E08'; Topic = $ID.CookSpot;   Edid = '_TSC_MadCook_Spot';   Lines = @("Ah! A new face. We're just about to eat.") }
  @{ Src = '06680F'; Topic = $ID.CookTaunt;  Edid = '_TSC_MadCook_Taunt';  Lines = @("Hold still! You'll spoil the meat!", "Waste nothing. That's what he told me. Waste nothing!") }
  @{ Src = '06680B'; Topic = $ID.CookHit;    Edid = '_TSC_MadCook_Hit';    Lines = @('Ungrateful!', 'Not in my kitchen!') }
  @{ Src = '066809'; Topic = $ID.CookDeath;  Edid = '_TSC_MadCook_Death';  Lines = @('The soup... someone must... stir...') }
  @{ Src = '06680A'; Topic = $ID.CookAttack; Edid = '_TSC_MadCook_Attack'; Lines = @('Hah!', 'Hngh!') }
  @{ Src = '06680C'; Topic = $ID.CookPower;  Edid = '_TSC_MadCook_Power';  Lines = @('Raaagh!') }
)
$n = 0
foreach ($b in $barks) {
  $src = @(Get-ChildItem -LiteralPath (Join-Path $ref 'Skyrim\DialogTopics') -Directory -Filter "*$($b.Src)_*"); if ($src.Count -ne 1) { throw "topic $($b.Src)?" }
  $shape = [regex]::Match((Read-Text (Join-Path $src[0].FullName 'RecordData.yaml')), '(?m)^Category: (\w+)\nSubtype: (\w+)\nSubtypeName: (\S+)$')
  if (-not $shape.Success) { throw "SureAI's topic $($b.Src) changed shape" }
  $dir = Write-BarkTopic $b.Topic $b.Edid $q $shape.Groups[1].Value $shape.Groups[2].Value $shape.Groups[3].Value
  $prev = 'Null'; $infoId = $b.Topic
  foreach ($line in $b.Lines) {
    $infoId++                      # each topic's infos are the IDs right after it
    $t = Info-Text $infoId @($line) $isCook $prev 'Random'
    # muttered once an hour of game time, or a single line would repeat all the time he is watched
    if ($shape.Groups[2].Value -eq 'Idle') { $t = Sub $t '^Flags:\n  Flags:\n  - Random\n' "Flags:`n  Flags:`n  - Random`n  ResetHours: 1`n" }
    Write-Info $dir $infoId $t
    $prev = Fk $infoId; $n++
  }
}
if ($n -ne 10) { throw "wrote $n of his 10 lines" }
Write-Seq
"the Mad Cook: $n lines in $($barks.Count) topics"
