#requires -Version 5.1
<#
.SYNOPSIS
  What Isra added to the room: an arcane enchanter where the brewing vat stood, one of the posters that
  hang all over Fortress Rockwatch, and the desk where the stone will sit. After 01.
.DESCRIPTION
  The stone (a static of the black soul gem) and its light are off until the hand-in. The desk top is z 63.3
  (measured on its collision) and the gem's origin is 11 above its foot.
#>
. (Join-Path $PSScriptRoot 'thm-common.ps1')
$gem = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'SoulGems' '02E504')
$model = [regex]::Match($gem, '(?m)^Model:\n(?:  [^\n]*\n)+').Value; if ($model -notmatch 'SoulGemBlack01') { throw 'black soul gem changed' }
Write-Text (Path-Of 'Statics' '_THM_HollowStoneStatic' $ID.StoneStatic) "FormKey: $(Fk $ID.StoneStatic)`nEditorID: _THM_HollowStoneStatic`nObjectBounds:`n  First: -3, -3, -11`n  Second: 3, 3, 11`n${model}MaxAngle: 90`nUnused: 0x000000`n"
$refs  = Placed $ID.StoneRef '_THM_StoneOnDeskREF' (Fk $ID.StoneStatic) '146, -447, 74.5' '0, 0, 0.6' $true
$refs += Placed $ID.StoneGlow '_THM_StoneGlowREF' '11E2E4:Skyrim.esm' '150, -446, 96' '' $true $false $ID.StoneRef
$refs = $refs.Replace("  Base: 11E2E4:Skyrim.esm`n", "  Base: 11E2E4:Skyrim.esm`n  Radius: -1380`n")      # 1500 down to 120
$refs += Placed $ID.Stand '_THM_IsraDeskMarker' '000034:Skyrim.esm' '232, -455, 0' '0, 0, 4.712389'
$refs += Placed $ID.Enchanter '_THM_EnchanterREF' (([regex]::Match((Split-Path -Leaf (Get-ChildItem (Join-Path $ref 'Skyrim\Furniture') -Filter 'CraftingEnchantingWorkbench - *').FullName), '[0-9A-F]{6}_').Value.Substring(0,6)) + ':Skyrim.esm') '262, -190, 0' '0, 0, 1.570796'
# on the west wall, where Barnabas had his notice
function Poster-Base([string]$n) { ([regex]::Match((Get-ChildItem (Join-Path $ref 'Skyrim\Statics') -Filter "_00E_Alchemy_IngredientPoster$n - *").Name, ' - ([0-9A-F]{6})_').Groups[1].Value) + ':Skyrim.esm' }
$refs += Placed $ID.Poster2 '_THM_Poster2' (Poster-Base '04') '-119, 18, 112' '0, 0, 4.712389'
Merge-Refs $shopFile @('StoneRef','StoneGlow','Stand','Enchanter','Poster2') $refs
'dressing: stone, glow, marker, enchanter, poster'
