#requires -Version 5.1
<#
.SYNOPSIS
  The shop's navmesh, baked from its collision by tools/navmesh-gen. Run LAST: 01, 03 and 04 rewrite the cell.
.DESCRIPTION
  The door's arrival point is Barnabas's (see 02). Nothing is written unless every spot below can be reached.
#>
. (Join-Path $PSScriptRoot 'thm-common.ps1')
if (-not (Read-Text $shopFile).Contains("FormKey: $(Fk $ID.IsraRef)")) { throw 'run 01, 03 and 04 first' }
$gen = @((Join-Path $repo 'tools\navmesh-gen\navmesh_gen.py'), $shopFile, '--navmesh', 'AFF', '--door', '801', '--arrival=8.232386,-494.78824,-60.81503', '--write', '--reach',
  'Isra=177,243,0', 'the rug before the table=110,20,0', 'the enchanter=262,-190,0', 'her place before the stone=225,240,0', 'beside the bed=240,-440,0', 'the lectern=350,60,0')
& py -u @gen
if ($LASTEXITCODE -ne 0) { throw "navmesh-gen failed (exit $LASTEXITCODE)" }
