#requires -Version 5.1
<#
.SYNOPSIS
  A quest whose one alias is the player, with _TWW_LoadGuard on it: after every load it switches the triggers of the
  visions that have not been played back on (the kitchen's pot, the Abbot's note, the two over the frozen Pyrean).
  Run after 14, 16 and 24. The shape is SkyUI's own SKI_PlayerLoadGameAlias quest (000822:SkyUI_SE.esp).
#>
[CmdletBinding()] param()
. (Join-Path $PSScriptRoot 'tww-common.ps1')
if (-not (Test-Path (Join-Path $repo 'src\WritingOnTheWall\Scripts\compiled\_TWW_LoadGuard.pex'))) { throw 'compile _TWW_LoadGuard.psc first' }
foreach ($q in @(@('_TWW_KitchenVision', $ID.KitQuest), @('_TWW_AbbotVision', $ID.AbbQuest), @('_TWW_PyreanVision', $ID.PyrQuest))) {
  if ((Read-Text (Path-Of 'Quests' $q[0] $q[1])) -notmatch "(?m)^  - Name: $($q[0])$") { throw "$($q[0]) has no script of that name" }
}
$t = "FormKey: $(Fk $ID.LoadGuard)`nEditorID: _TWW_LoadGuard`nVirtualMachineAdapter:`n  FileName: ''`n  Aliases:`n  - Property:`n      Name: ''`n      Object: $(Fk $ID.LoadGuard)`n      Alias: 0`n    Scripts:`n    - Name: _TWW_LoadGuard`n      Properties:`n"
foreach ($p in @(@('AbbotRoom', $ID.AbbQuest), @('Curarium', $ID.PyrQuest), @('Kitchen', $ID.KitQuest), @('PotCover', $ID.KitPotTrigger))) {
  $t += "      - MutagenObjectType: ScriptObjectProperty`n        Name: $($p[0])`n        Object: $(Fk $p[1])`n"
}
$t += "Flags:`n- StartGameEnabled`n- 0x10`n- RunOnce`nNextAliasID: 1`nAliases:`n- Name: PlayerAlias`n  Flags: []`n  ForcedReference: 000014:Skyrim.esm`n  VoiceTypes: Null`n"
Write-Text (Path-Of 'Quests' '_TWW_LoadGuard' $ID.LoadGuard) $t
Write-Seq
'load guard: 3 visions, 4 triggers'
