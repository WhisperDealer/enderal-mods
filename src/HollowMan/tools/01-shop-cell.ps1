#requires -Version 5.1
<#
.SYNOPSIS
  Isra Candlewick's shop: the room of "Barnabas the Mechanic", with the mechanic taken out.
.DESCRIPTION
  SOURCE. UndercityBarracks2Barnabas 0CEB84, a shop off the same marketplace; FS does not override it.
  Kept: the shell (planks, beams, floors, stairs, windows, the bed nook's railing), its lamps and
  haze, and what reads as a bookseller's: shelves, book stacks, scrolls, desk, lectern, globe, rugs,
  bed. Dropped: machines, pipes, tools, crystals, cages, weapons and clothes, his chest and sign, the
  toy ship (Corvan has one, and it matters), and The Butcher of Ark 5, which is a quest collectible.
  Nothing is moved, so whatever was standing on kept furniture still stands on it, and $FLOATING names
  the pieces whose support is gone.
  Not carried: the navmesh (06 bakes a new one) and his faction as the owner: it is hers now.
  An owned PublicArea cell is no trespass; _THM_ShopHours (04) takes the flag away from 20 to 8.
  OUTPUT. Cell 800, exit door 801, refs 802.. in source order. Idempotent.
#>
. (Join-Path $PSScriptRoot 'thm-common.ps1')

$srcPath = Join-Path $ref 'Skyrim\Cells\4\2\UndercityBarracks2Barnabas - 0CEB84_Skyrim.esm\RecordData.yaml'
if (Test-Path (Join-Path $ref 'EnderalFS\Cells\4\2\UndercityBarracks2Barnabas - 0CEB84_Skyrim.esm')) { throw 'FS now overrides the source room' }
$src = Read-Text $srcPath
$index = Build-Index @('Statics','MoveableStatics','Lights','Doors','Containers','Furniture','Books','Activators')

$KEEP = '^(' + ((
  'Statics/(StockadeScaffold\w+|SMDEFloSol03|ImpWoodbeam\d+|WHIntStairs01|RifRmSmFirstWallWin01Alt|RiftenRWWoodplanks02|_00E_Tropical_Fence03|CollisionMarker|BlackPlane\d+)',
  'Statics/(CommonShelf\d+|NobleShelf\d+|NobleDesk01|NobleLectern01|NobleSideBoard01|OrcShelf01|OrcTable01|CommonChair01Static|WRMarketDisplayShelf02|RTWallShelf01)',
  'Statics/(Rug\d+|ImpCandle01|_00E_ScrollStack\d+|_00E_ScrollChest\d+|_00E_StaticBook_\w+|_00E_VynWorldMapGlobe|_00E_Scale|_00E_DesertChestStatic|_00E_PlanterBucketSnowberries)',
  'Statics/(DweWallSconceCover01|_00E_SullevanPalaceChain|FXGlowFillRoundXBrt|WHIntFloorDebris\d+)',
  'Lights/_00E_(BrightCandle|UndercityFireS|UndercityMuddbyBlueFadeNS|UndercityMuddbyBlueBrightS)',
  'MoveableStatics/FX\w+', 'Doors/WHgrayquarterdoor01', 'Containers/_00E_BookStack\w+',
  'Containers/00E_(Barrel01EMPTY|Barrel03Empty)', 'Statics/_00E_Crate0[14]',
  'Furniture/(CommonChair02R|_00E_DungeonBedSingleL)') -join '|') + ')$'
$FLOATING = @{   # source FormKey -> why it goes, although its base is kept
  '0CF93C:Skyrim.esm' = 'a chair the mechanic kept on top of a shelf (z 233)'
  '0CF8F9:Skyrim.esm' = 'a crate on the wall shelf'
  '0CF8A8:Skyrim.esm' = 'a crate on top of a book shelf'
}
# The mechanic's things on a shelf, replaced by books at the same place: source ref -> new base
$SWAP = @{
  '0CF836:Skyrim.esm' = '_00E_BookStack09'   # a chest on the east shelf
  '0CF8B5:Skyrim.esm' = '_00E_BookStack05'   # powder crates on the north-east shelf
  '0CF8AB:Skyrim.esm' = '_00E_BookStack13'
  '0CF820:Skyrim.esm' = '00E_Barrel01EMPTY'  # his barrel of parts, by the east wall: it hides the gap at the floor
  '0CF861:Skyrim.esm' = '_00E_BookStack07'   # a toolbox on the shelf by the lamp
}
$swapped = 0
# Taken out after a build had been played: each keeps its FormID slot, so nothing after it is renumbered.
$RETIRED = @{
  '0CF93B:Skyrim.esm' = 'a chair at the mouth of the bed nook, in her way to the desk (2026-12-27)'
  # 2026-12-31: the gap between desk and bed was 46 units and she is 44 wide, so she could not get into bed
  '0CF847:Skyrim.esm' = 'the small desk'   # was 853
  '0CF8FF:Skyrim.esm' = 'a candle on that desk'   # was 87B
  '0CF900:Skyrim.esm' = 'a candle on that desk'   # was 87C
  '0CF901:Skyrim.esm' = 'a candle on that desk'   # was 87D
  '0CF902:Skyrim.esm' = 'a candle on that desk'   # was 87E
  '0CF903:Skyrim.esm' = 'a candle on that desk'   # was 87F
  '0CF904:Skyrim.esm' = 'a candle on that desk'   # was 880
  '0CF905:Skyrim.esm' = 'the book on that desk'   # was 881
}
$burned = 0
$DOOR = '0CF7C0:Skyrim.esm'

$header = Cell-Header $src
$header = Sub $header '^FormKey: 0CEB84:Skyrim\.esm$' "FormKey: $(Fk $ID.ShopCell)"
$header = Sub $header '^EditorID: UndercityBarracks2Barnabas$' 'EditorID: _THM_IsraShop'
$header = Sub $header '^Version2: \d+\n' ''
$header = Sub $header '^Owner: 138246:Skyrim\.esm$' "Owner: $(Fk $ID.VendorFaction)"
if ($header -notmatch '(?m)^- PublicArea$') { throw 'the source room is not public any more' }
$header = Name-Block $header 'The Hollow Man'

$iP = $src.IndexOf("`nPersistent:`n"); $all = @(Split-Refs $src.Substring($iP + 1))
$next = $ID.ShopDoor + 1; $persist = ''; $temp = New-Object Text.StringBuilder; $kept = 0; $dropped = @{}; $floated = 0
# Outside: 45 units in front of the stall's door. Inside: SureAI's own arrival point for this door.
$outX = $STALL_POS[0] + 45 * [Math]::Sin($STALL_ROT); $outY = $STALL_POS[1] + 45 * [Math]::Cos($STALL_ROT)
foreach ($r in $all) {
  $r = $r.TrimEnd("`n") + "`n"
  $srcFk = [regex]::Match($r, '(?m)^  FormKey: (.+)$').Groups[1].Value
  $bm = [regex]::Match($r, '(?m)^  Base: (.+)$'); $name = if ($bm.Success -and $index.ContainsKey($bm.Groups[1].Value)) { $index[$bm.Groups[1].Value] } else { "?/$($bm.Groups[1].Value)" }
  if ($RETIRED.ContainsKey($srcFk)) { $next++; $burned++; continue }
  if ($FLOATING.ContainsKey($srcFk)) { $floated++; continue }
  if ($SWAP.ContainsKey($srcFk)) {
    $hit = @($index.GetEnumerator() | Where-Object { $_.Value -eq "Containers/$($SWAP[$srcFk])" }); if ($hit.Count -ne 1) { throw "no single base $($SWAP[$srcFk])" }
    $r = Sub $r '^  Base: .+$' "  Base: $($hit[0].Key)"; $name = "Containers/$($SWAP[$srcFk])"; $swapped++
  }
  if ($name -notmatch $KEEP) { $dropped[$name] = 1 + $(if ($dropped.ContainsKey($name)) { $dropped[$name] } else { 0 }); continue }
  $r = [regex]::Replace($r, '(?m)^  (EditorID|Version2): .+\n', '')
  $r = [regex]::Replace($r, '(?m)^  Owner: .+\n', '')
  if ($srcFk -eq $DOOR) {
    $r = [regex]::Replace($r, '(?m)^  (TeleportDestination|Lock|NavigationDoorLink):\n(?:    [^\n]*\n)+', '')
    $r = Sub $r '^  FormKey: .+$' "  FormKey: $(Fk $ID.ShopDoor)"
    $r = Sub $r '^(  Base: 0D18AB:Skyrim\.esm\n)' "`$1  TeleportDestination:`n    Door: $STALL_DOOR`n    Position: $(F $outX), $(F $outY), $(F $STALL_POS[2])`n    Rotation: 0, 0, $(F $STALL_ROT)`n"
    $persist += $r; $kept++; continue
  }
  if ($r -match '(?m)^  (VirtualMachineAdapter|LinkedReferences|EnableParent|LocationReference|ActivateParents|TeleportDestination):') { throw "kept ref $srcFk ($name) carries $($matches[1])" }
  $r = Sub $r '^  FormKey: .+$' "  FormKey: $(Fk $next)"; $next++; $kept++
  if ($r -match '(?m)^  - 0x400$') { $persist += $r } else { [void]$temp.Append($r) }
}
if (-not $persist.Contains((Fk $ID.ShopDoor))) { throw 'the exit door was not found' }
if ($burned -ne $RETIRED.Count) { throw "retired $burned of $($RETIRED.Count)" }
if ($swapped -ne $SWAP.Count) { throw "swapped $swapped of $($SWAP.Count)" }
if ($floated -ne $FLOATING.Count) { throw "dropped $floated of the $($FLOATING.Count) refs named in FLOATING" }
if ($kept -lt 120 -or $next -gt 0x9FF) { throw "kept $kept refs, up to $($next.ToString('X')): the KEEP list or the source changed" }

$dir = Join-Path $tree "Cells\8\4\_THM_IsraShop - $('{0:X6}' -f $ID.ShopCell)_$ESP"
Write-Text (Join-Path $dir 'RecordData.yaml') ($header + "Persistent:`n" + $persist + "Temporary:`n" + $temp.ToString())
"shop: kept $kept of $($all.Count) refs (801-$(($next-1).ToString('X'))), dropped $(($dropped.Values | Measure-Object -Sum).Sum)"
"dropped: " + (($dropped.Keys | Sort-Object | ForEach-Object { "$($dropped[$_])x $($_ -replace '^\w+/','')" }) -join ', ')
