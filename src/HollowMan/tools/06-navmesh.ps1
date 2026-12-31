#requires -Version 5.1
<#
.SYNOPSIS
  The shop's navmesh, made in the Creation Kit and kept in shop-navmesh.json, and the records that go with it.
  Run after 01, 03 and 04: they rewrite the cell.
.DESCRIPTION
  53 large triangles. The baked mesh before it had about 1,600 tiny ones, none beside her chair, and stopped
  short of the bed, and she stuck on her way there. IF THE ROOM'S LAYOUT CHANGES, remake it in the Creation Kit
  and replace the JSON; it does not follow the furniture by itself.
  Also written, as for Sunwright's workshop: the types of the interior cell groups, without which Spriggit
  writes them as top-level groups, and the NAVI record that registers the mesh.
#>
. (Join-Path $PSScriptRoot 'thm-common.ps1')
if (-not (Read-Text $shopFile).Contains("FormKey: $(Fk $ID.IsraRef)")) { throw 'run 01, 03 and 04 first' }
$meshFile = Join-Path $PSScriptRoot 'shop-navmesh.json'
& py -u (Join-Path $repo 'tools\navmesh-gen\import_navmesh.py') $shopFile $meshFile --navmesh ('{0:X}' -f $ID.Navmesh) --door ('{0:X}' -f $ID.ShopDoor)
if ($LASTEXITCODE -ne 0) { throw "importing the shop's navmesh failed (exit $LASTEXITCODE)" }

# The numbers are the last two decimal digits of the cell's object ID: 0x800 = 2048 is block 8, sub-block 4.
foreach ($blockDir in Get-ChildItem -LiteralPath (Join-Path $tree 'Cells') -Directory) {
  foreach ($subDir in Get-ChildItem -LiteralPath $blockDir.FullName -Directory) {
    foreach ($cellDir in Get-ChildItem -LiteralPath $subDir.FullName -Directory) {
      $cellId = [Convert]::ToInt32([regex]::Match($cellDir.Name, ' - ([0-9A-F]{6})_').Groups[1].Value, 16)
      if ("$($cellId % 10)\$([Math]::Floor($cellId / 10) % 10)" -ne "$($blockDir.Name)\$($subDir.Name)") { throw "$($cellDir.Name) is in the wrong block" }
    }
    $num = if ([int]$subDir.Name) { "BlockNumber: $($subDir.Name)`n" } else { '' }      # Spriggit leaves out a zero
    Write-Text (Join-Path $subDir.FullName 'GroupRecordData.yaml') "$($num)GroupType: InteriorCellSubBlock`n"
  }
  $num = if ([int]$blockDir.Name) { "BlockNumber: $($blockDir.Name)`n" } else { '' }
  Write-Text (Join-Path $blockDir.FullName 'GroupRecordData.yaml') "$($num)GroupType: InteriorCellBlock`n"
}

# NAVI: Point is the average of the mesh's vertices; the unknowns are the same in all of Enderal's interior entries.
$sum = @(0.0, 0.0, 0.0); $verts = (Get-Content -LiteralPath $meshFile -Raw | ConvertFrom-Json).vertices
foreach ($vv in $verts) { for ($i = 0; $i -lt 3; $i++) { $sum[$i] += $vv[$i] } }
$cnt = $verts.Count
$navi = "FormKey: 000000:Skyrim.esm`nVersion2: 1`nNavMeshVersion: 12`nMapInfos:`n" +
  "- NavigationMesh: $(Fk $ID.Navmesh)`n  Point: $(F ($sum[0]/$cnt)), $(F ($sum[1]/$cnt)), $(F ($sum[2]/$cnt))`n" +
  "  LinkedDoors:`n  - Unknown: -460622861`n    Door: $(Fk $ID.ShopDoor)`n  Unknown2: -1511415748`n" +
  "  Parent:`n    MutagenObjectType: NavigationMapInfoCellParent`n    ParentCell: $(Fk $ID.ShopCell)`n" +
  "PreferredPathing:`n  NavmeshSets:`n  - Navmeshes:`n    - 07BC48:Skyrim.esm`n  NavmeshTree:`n  - NavMesh: 07BC48:Skyrim.esm`n"      # copied from Enderal's own
Write-Text (Join-Path $tree 'NavigationMeshInfoMaps\Null.yaml') $navi
"navmesh: $cnt vertices, registered in NAVI, interior groups labelled"
