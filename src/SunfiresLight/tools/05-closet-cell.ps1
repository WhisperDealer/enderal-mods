#requires -Version 5.1
<#
.SYNOPSIS
  Build the very small, narrow, empty room behind the Sun Temple's sealed door 12965D (user,
  2026-12-01). Run after 01-workshop-cell.ps1, which writes the temple side of the link.

.DESCRIPTION
  THE ROOM is the workshop's own south-east alcove, doubled in length and closed with a fourth
  wall: 176 wide (x -1504..-1328), 352 long (y -2288..-1936), 240 high. The alcove is three
  `SMdFWalSol02` walls round one `_00E_Woodfloor` tile under one `SMDECeiSol03` ceiling tile,
  so the closet is those same pieces, read from the built workshop cell and copied in the same
  coordinates:
    * floor and ceiling tiles: the alcove's, and a copy one module (176) further north
    * side walls: the alcove's two, and a copy of each one module further north
    * end wall: the alcove's south wall
    * door wall: that wall turned round onto the north end (heading + pi, origin mirrored
      through the room's middle), which is how the south wall relates to the alcove
  It holds nothing else but its door and one candle-coloured light without a source
  (`_00E_CandleWarmFlickerNS`), so the room is not black. No navmesh: no NPC ever enters.

  THE DOOR `000D41` is an `SHouseDoor01` at the temple doors' scale (0.85), set 7 units inside
  the north wall with its local +x into the wall, as the temple's own doors sit. It teleports
  to 12965D; the player arrives 55 in front of that door along heading rot + 3pi/2 (CLAUDE.md,
  door pairs), at the z the workshop's exit uses for the same temple floor. Coming in, the
  player arrives 55 inside this door, facing down the room. That inbound point is written on
  12965D by 01, and this script fails if the two disagree.

  The cell header is the workshop's (the warehouse's lighting, acoustics, owner, location).

  IDs: 000D40 the cell, 000D41 its door, 000D42.. the pieces (block D40-D5F).
  Idempotent: the cell file is rewritten whole.
#>
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repo = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSCommandPath)))
$ref  = Join-Path $repo 'reference\base'
$tree = Join-Path $repo 'src\SunfiresLight\SunfiresLightESP'
$enc  = New-Object System.Text.UTF8Encoding($false)
$ESP  = "Master Tomes - Sunfire's Light.esp"
$inv  = [Globalization.CultureInfo]::InvariantCulture
$PI = [Math]::PI
$CELL = 0xD40; $DOOR = 0xD41; $FIRST = 0xD42; $LAST = 0xD5E      # D5F is the navmesh (06-navmesh.ps1)
$WS = 'Worldspaces\CapitalCityUpperTemple - 07BBD0_Skyrim.esm'
$MODULE = 176.0
$X0 = -1504.0; $X1 = -1328.0; $Y0 = -2288.0; $FLOOR = -8.0      # the alcove; the closet runs one module further north
$Y1 = $Y0 + 2 * $MODULE
$DOOR_SCALE = 0.85; $DOOR_INSET = 7.0; $ARRIVE = 55.0
$LIGHT = '07B8C5:Skyrim.esm'      # _00E_CandleWarmFlickerNS, radius 256

function Read-Text([string]$p) { if (-not (Test-Path -LiteralPath $p)) { throw "missing: $p" }; ([IO.File]::ReadAllText($p)) -replace "`r`n", "`n" }
function Write-Text([string]$p, [string]$t) { $d = Split-Path -Parent $p; if (-not (Test-Path -LiteralPath $d)) { [void](New-Item -ItemType Directory -Force $d) }; [IO.File]::WriteAllText($p, $t, $enc) }
function Fk([int]$n) { '{0:X6}:{1}' -f $n, $ESP }
function F([double]$v) { if ([Math]::Abs($v) -lt 1e-7) { $v = 0 }; $v.ToString('0.######', $inv) }
function D([string]$s) { [double]::Parse($s.Trim(), $inv) }
function Bounds([string]$rel) {
  $b = [regex]::Match((Read-Text (Join-Path $ref "Skyrim\$rel")), '(?m)^ObjectBounds:\n  First: (-?\d+), (-?\d+), (-?\d+)\n  Second: (-?\d+), (-?\d+), (-?\d+)'); if (-not $b.Success) { throw "$rel has no bounds" }
  ,@(1..6 | ForEach-Object { [double]$b.Groups[$_].Value })
}

# ---------------------------------------------------------------- the alcove's pieces, from the built workshop
$shop = Read-Text (Join-Path $tree "Cells\8\4\_SFL_SunwrightWorkshop - 000800_$ESP\RecordData.yaml")
# the header ends where the child groups start (the workshop may already carry its navmesh)
$hEndM = [regex]::Match($shop, '(?m)^(NavigationMeshes|Persistent):\n'); if (-not $hEndM.Success) { throw 'workshop cell: no Persistent group - run 01-workshop-cell.ps1 first' }
$header = $shop.Substring(0, $hEndM.Index)
$WALL = '07494E:Skyrim.esm'; $TILE = '03867A:Skyrim.esm'; $CEIL = '063E74:Skyrim.esm'
$wb = Bounds 'Statics\SMdFWalSol02 - 07494E_Skyrim.esm.yaml'
if ($wb[1] -ne -128 -or $wb[4] -ne -127 -or ($wb[3] - $wb[0]) -ne $MODULE -or $wb[5] -lt 250) { throw 'SMdFWalSol02 is no longer a 176-wide wall plane at local y = -128' }
$tb = Bounds 'Statics\_00E_Woodfloor - 03867A_Skyrim.esm.yaml'; $cb = Bounds 'Statics\SMDECeiSol03 - 063E74_Skyrim.esm.yaml'
if (($tb[3] - $tb[0]) -lt 2 * ($X1 - $X0) - 100 -or ($cb[3] - $cb[0]) -lt 250) { throw 'the floor or ceiling tile is no longer 256 square' }
$found = New-Object System.Collections.ArrayList
foreach ($m in [regex]::Matches($shop, '(?m)^- MutagenObjectType: PlacedObject\n  FormKey: [^\n]+\n  Base: (07494E|03867A|063E74):Skyrim\.esm\n  Placement:\n    Position: ([^,]+), ([^,]+), ([^\n]+)\n    Rotation: 0, 0, ([^\n]+)\n')) {
  $x = D $m.Groups[2].Value; $y = D $m.Groups[3].Value
  if ($x -lt $X0 - 1 -or $x -gt $X1 + 1 -or $y -lt $Y0 - 1 -or $y -gt $Y0 + $MODULE + 1) { continue }
  [void]$found.Add(@{ Base = "$($m.Groups[1].Value):Skyrim.esm"; P = @($x, $y, (D $m.Groups[4].Value)); H = (D $m.Groups[5].Value) })
}
function Plane($w) { @(($w.P[0] - 128 * [Math]::Sin($w.H)), ($w.P[1] - 128 * [Math]::Cos($w.H))) }      # where a wall's face is
$walls = @($found | Where-Object { $_.Base -eq $WALL }); $tiles = @($found | Where-Object { $_.Base -eq $TILE }); $ceils = @($found | Where-Object { $_.Base -eq $CEIL })
if ($walls.Count -ne 3 -or $tiles.Count -ne 1 -or $ceils.Count -ne 1) { throw "the alcove has $($walls.Count) walls, $($tiles.Count) floor and $($ceils.Count) ceiling tiles - expected 3, 1, 1" }
$west  = @($walls | Where-Object { [Math]::Abs((Plane $_)[0] - $X0) -lt 1 -and [Math]::Abs([Math]::Cos($_.H)) -lt 1e-3 })
$east  = @($walls | Where-Object { [Math]::Abs((Plane $_)[0] - $X1) -lt 1 -and [Math]::Abs([Math]::Cos($_.H)) -lt 1e-3 })
$south = @($walls | Where-Object { [Math]::Abs((Plane $_)[1] - $Y0) -lt 1 -and [Math]::Abs([Math]::Sin($_.H)) -lt 1e-3 })
if ($west.Count -ne 1 -or $east.Count -ne 1 -or $south.Count -ne 1) { throw 'the alcove walls are not where they were (west x -1504, east x -1328, south y -2288)' }
if ([Math]::Abs($tiles[0].P[2] - $FLOOR) -gt 0.01 -or [Math]::Abs($walls[0].P[2] - $FLOOR) -gt 0.01) { throw 'the alcove floor is not at z -8' }
$ceilZ = $ceils[0].P[2] + $cb[2]
if ($ceilZ - $FLOOR -lt 200 -or $ceilZ -gt $FLOOR + $wb[5]) { throw "the ceiling's underside at $ceilZ is not inside the walls' height" }

# ---------------------------------------------------------------- the temple side of the link
$wrldBase = Read-Text (Join-Path $ref "Skyrim\$WS\RecordData.yaml")
$dm = [regex]::Match($wrldBase, '(?s)FormKey: 12965D:Skyrim\.esm\n(?:(?!\n  - MutagenObjectType: ).)*?Base: 0368CE:Skyrim\.esm\n(?:(?!\n  - MutagenObjectType: ).)*?Scale: ([^\n]+)\n(?:(?!\n  - MutagenObjectType: ).)*?Position: ([^,]+), ([^,]+), ([^\n]+)\n\s*Rotation: 0, 0, ([^\n]+)')
if (-not $dm.Success) { throw '12965D: door ref not found or changed shape' }
if ([Math]::Abs((D $dm.Groups[1].Value) - $DOOR_SCALE) -gt 1e-6) { throw '12965D is no longer at scale 0.85' }
$tP = @((D $dm.Groups[2].Value), (D $dm.Groups[3].Value), (D $dm.Groups[4].Value)); $tR = D $dm.Groups[5].Value
$outR = ($tR + 3 * $PI / 2) % (2 * $PI); $dir = @([Math]::Sin($outR), [Math]::Cos($outR))
$outX = $tP[0] + $ARRIVE * $dir[0]; $outY = $tP[1] + $ARRIVE * $dir[1]
# The hall is a ring of straight wall segments, each with a gallery rail running parallel to it
# (rail heading = door rotation + pi/2; 12965F's rails stand 222 out from it). The rails of THIS
# door's segment must lie on the side the player arrives on. Rails of the neighbouring segments
# have other headings and are ignored.
$railText = $wrldBase; foreach ($f in [IO.Directory]::GetFiles((Join-Path $ref "Skyrim\$WS"), 'RecordData.yaml', 'AllDirectories')) { $railText += (Read-Text $f) }
$railH = ($tR + $PI / 2) % (2 * $PI)
$side = @([regex]::Matches($railText, '(?s)Base: (?:0A5887|0A5881):Skyrim\.esm\n(?:(?!MutagenObjectType).)*?Position: ([^,]+), ([^,]+), ([^\n]+)\n\s*Rotation: [^,]+, [^,]+, ([^\n]+)') | ForEach-Object {
  $rx = (D $_.Groups[1].Value) - $tP[0]; $ry = (D $_.Groups[2].Value) - $tP[1]
  if ([Math]::Sqrt($rx*$rx + $ry*$ry) -lt 700 -and [Math]::Abs((D $_.Groups[3].Value) - $tP[2]) -lt 200 -and [Math]::Abs((D $_.Groups[4].Value) - $railH) -lt 0.01) { $rx * $dir[0] + $ry * $dir[1] } })
if ($side.Count -lt 1) { throw 'no gallery rail parallel to 12965D to tell which side of it the hall is on' }
if (@($side | Where-Object { $_ -lt 20 }).Count -gt 0) { throw "a hall rail lies behind 12965D's arrival side (offsets $(($side | ForEach-Object { [int]$_ }) -join ', ')) - the arrival point may be inside the wall" }
$tz = [regex]::Match($shop, '(?s)FormKey: 000801:.*?TeleportDestination:\n    Door: 12965E:Skyrim\.esm\n    Position: [^,]+, [^,]+, ([^\n]+)')
if (-not $tz.Success) { throw "the workshop's exit door has no temple arrival point to take the floor height from" }
$outZ = D $tz.Groups[1].Value
if ($outZ -gt $tP[2] - 60 -or $outZ -lt $tP[2] - 160) { throw "temple arrival z $outZ does not sit a door's height below 12965D" }

# ---------------------------------------------------------------- write the room
$db = Bounds 'Doors\SHouseDoor01 - 0368CE_Skyrim.esm.yaml'
$doorW = ($db[4] - $db[1]) * $DOOR_SCALE
if ($doorW -gt ($X1 - $X0) - 40) { throw "the door ($doorW wide) does not fit the $($X1 - $X0)-wide room" }
if ($db[3] * $DOOR_SCALE -ge $DOOR_INSET) { throw 'the door would poke through the wall behind it' }
$cx = ($X0 + $X1) / 2
$doorH = 3 * $PI / 2                                   # local +x (the door's back) points +y, into the north wall
$doorP = @($cx, ($Y1 - $DOOR_INSET), ($FLOOR - $db[2] * $DOOR_SCALE))
$inFacing = ($doorH + 3 * $PI / 2) % (2 * $PI)         # the same arrival rule, on this side
if ([Math]::Abs($inFacing - $PI) -gt 1e-6) { throw 'the closet door does not face down the room' }
$inP = @($cx, ($doorP[1] - $ARRIVE), $FLOOR)
$inText = "$(F $inP[0]), $(F $inP[1]), $(F $inP[2])"
$ours = Read-Text (Join-Path $tree "$WS\RecordData.yaml")
$link = [regex]::Match($ours, '(?s)FormKey: 12965D:Skyrim\.esm\n(?:(?!FormKey:).)*?TeleportDestination:\n\s*Door: ([^\n]+)\n\s*Position: ([^\n]+)\n\s*Rotation: 0, 0, ([^\n]+)')
if (-not $link.Success) { throw '12965D carries no teleport in the tree - run 01-workshop-cell.ps1 first' }
if ($link.Groups[1].Value -ne (Fk $DOOR) -or $link.Groups[2].Value -ne $inText -or [Math]::Abs((D $link.Groups[3].Value) - $inFacing) -gt 1e-5) { throw "01 links 12965D to $($link.Groups[1].Value) at ($($link.Groups[2].Value)); this room's door is $(Fk $DOOR) and its arrival point ($inText)" }

$header = $header -replace '(?m)^FormKey: 000800:.+$', "FormKey: $(Fk $CELL)"
$header = $header -replace '(?m)^EditorID: _SFL_SunwrightWorkshop$', 'EditorID: _SFL_TempleCloset'
$header = $header -replace "(?m)^    String: Sun Temple, Sunwright's Workshop$", '    String: Sun Temple, Closet'
if ($header -notmatch '(?m)^FormKey: 000D40:' -or $header -notmatch '(?m)^EditorID: _SFL_TempleCloset$' -or $header -notmatch 'String: Sun Temple, Closet' -or $header -match 'Sunwright') { throw 'header rewrite failed' }

$next = $FIRST; $sb = New-Object Text.StringBuilder
function Emit([string]$base, $P, [double]$h) {
  if ($script:next -gt $LAST) { throw 'the closet overflowed the D40-D5F block' }
  $h = $h % (2 * $PI); if ($h -lt 0) { $h += 2 * $PI }
  [void]$script:sb.Append("- MutagenObjectType: PlacedObject`n  FormKey: $(Fk $script:next)`n  Base: $base`n  Placement:`n    Position: $(F $P[0]), $(F $P[1]), $(F $P[2])`n    Rotation: 0, 0, $(F $h)`n")
  $script:next++
}
foreach ($k in 0, 1) {
  foreach ($piece in @($tiles[0], $ceils[0], $west[0], $east[0])) { Emit $piece.Base @($piece.P[0], ($piece.P[1] + $k * $MODULE), $piece.P[2]) $piece.H }
}
Emit $WALL $south[0].P $south[0].H
$north = @{ P = @((2 * $cx - $south[0].P[0]), ($Y0 + $Y1 - $south[0].P[1]), $south[0].P[2]); H = ($south[0].H + $PI) }
if ([Math]::Abs((Plane $north)[1] - $Y1) -gt 0.01) { throw "the door wall's face is at y $((Plane $north)[1]), not $Y1" }
Emit $WALL $north.P $north.H
Emit $LIGHT @($cx, (($Y0 + $Y1) / 2), ($ceilZ - 40)) 0

$doorRef = "- MutagenObjectType: PlacedObject`n  FormKey: $(Fk $DOOR)`n  MajorRecordFlagsRaw: 1024`n  SkyrimMajorRecordFlags:`n  - 0x400`n  Base: 0368CE:Skyrim.esm`n" +
        "  TeleportDestination:`n    Door: 12965D:Skyrim.esm`n    Position: $(F $outX), $(F $outY), $(F $outZ)`n    Rotation: 0, 0, $(F $outR)`n" +
        "  Scale: $(F $DOOR_SCALE)`n  Placement:`n    Position: $(F $doorP[0]), $(F $doorP[1]), $(F $doorP[2])`n    Rotation: 0, 0, $(F $doorH)`n"
$id = $CELL; $dir1 = $id % 10; $dir2 = [Math]::Floor($id / 10) % 10       # Spriggit's interior cell block / sub-block
$cellPath = Join-Path $tree "Cells\$dir1\$dir2\_SFL_TempleCloset - $('{0:X6}' -f $CELL)_$ESP\RecordData.yaml"
Write-Text $cellPath ($header + "Persistent:`n" + $doorRef + "Temporary:`n" + $sb.ToString())

"closet $(Fk $CELL): $([int]($X1 - $X0)) wide, $([int]($Y1 - $Y0)) long, $([int]($ceilZ - $FLOOR)) high; $($next - $FIRST) pieces (000D42-$('{0:X6}' -f ($next - 1)))"
"door $(Fk $DOOR) at ($(F $doorP[0]), $(F $doorP[1]), $(F $doorP[2])) -> temple ($(F $outX), $(F $outY), $(F $outZ)) facing $(F $outR); 12965D -> ($inText) facing $(F $inFacing)"
"written: Cells\$dir1\$dir2\_SFL_TempleCloset"
