#requires -Version 5.1
<#
.SYNOPSIS
  The closed stall in "Undercity, Marketplace" (0813CC): a way in. Run after 01.
.DESCRIPTION
  The cell record is FS's (it wins), without a navmesh, and carries six refs of SureAI's and one of ours:
    0CC545           the dead door in the stall's back wall becomes a load door into the shop
    0CC03C, 0CC03D   the counter's left end (96 units), disabled: the gap one walks through
    0CC52D           the board nailed across that end from the floor to z -290, disabled
    0EEDA4, 0EEDA5   the two "closed" signs, tied to our XMarker D40; the quest disables it at the
                     end and both come down
  The next board, 0CC52C, starts where the remaining counter does to within 40 units, and the
  counter has a front of its own, so nothing replaces 0CC52D.
#>
. (Join-Path $PSScriptRoot 'thm-common.ps1')
$rel = 'Cells\6\5\UndercityBarracks2 - 0813CC_Skyrim.esm\RecordData.yaml'
$fsCell = Read-Text (Join-Path $ref "EnderalFS\$rel"); $base = Read-Text (Join-Path $ref "Skyrim\$rel")
foreach ($h in '0CC545','0CC03C','0CC03D','0CC52D','0EEDA4','0EEDA5') { if ($fsCell -match "(?m)^  FormKey: ${h}:Skyrim") { throw "FS now overrides $h - build from its copy" } }

# Inside, one arrives where SureAI put the visitors of Barnabas: the partner door's own destination.
$partner = Get-Ref $base '0CF94B:Skyrim.esm'
$am = [regex]::Match($partner, 'TeleportDestination:\n    Door: 0CF7C0:Skyrim\.esm\n    Position: ([^\n]+)\n    Rotation: ([^\n]+)\n')
if (-not $am.Success) { throw "Barnabas's street door changed shape" }
$door = Get-Ref $base $STALL_DOOR
if ($door -notmatch 'Position: 2509\.729, 1496\.1332, -370\.44235' -or $door -notmatch 'Rotation: 0, -0, 4\.285401' -or $door -match 'TeleportDestination|Lock:|EnableParent') { throw '0CC545 changed shape' }
$door = Sub $door '^(  Base: 04D6ED:Skyrim\.esm\n)' "`$1  TeleportDestination:`n    Door: $(Fk $ID.ShopDoor)`n    Position: $($am.Groups[1].Value)`n    Rotation: $($am.Groups[2].Value)`n"

function Disable-Ref([string]$r) {
  if ($r -match 'MajorRecordFlagsRaw|MajorFlags|EnableParent') { throw "ref already carries flags: $r" }
  $r = Sub $r '^(  FormKey: .+\n)' "`$1  MajorRecordFlagsRaw: 2048`n  SkyrimMajorRecordFlags:`n  - InitiallyDisabled`n"
  $r + "  MajorFlags:`n  - InitiallyDisabled`n"
}
$temp = ''
foreach ($h in '0CC03C','0CC03D','0CC52D') { $temp += Disable-Ref (Get-Ref $base "${h}:Skyrim.esm") }
$parent = Fk $ID.SignParent
foreach ($h in '0EEDA4','0EEDA5') {
  $r = Get-Ref $base "${h}:Skyrim.esm"
  if ($r -match 'EnableParent' -or $r -notmatch 'Base: 06C75C:') { throw "$h changed shape" }
  $temp += Sub $r '^(  Placement:\n)' "  EnableParent:`n    Reference: $parent`n    Unknown: 0x000000`n`$1"
}
$marker = "- MutagenObjectType: PlacedObject`n  FormKey: $parent`n  MajorRecordFlagsRaw: 1024`n  EditorID: _THM_ClosedSignsParent`n  SkyrimMajorRecordFlags:`n  - 0x400`n  Base: 00003B:Skyrim.esm`n  Placement:`n    Position: 2282, 1309, -245`n"
$out = (Cell-Header $fsCell) + "Persistent:`n" + $door + $marker + "Temporary:`n" + $temp
if ($out -match 'NavigationMeshes:') { throw 'the navmesh came along' }
if (@(Split-Refs $out).Count -ne 7) { throw 'expected 7 refs' }
Write-Text (Join-Path $tree $rel) $out
"stall: door 0CC545 -> shop, 3 pieces disabled, 2 signs on $parent"
