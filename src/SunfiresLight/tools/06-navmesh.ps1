#requires -Version 5.1
<#
.SYNOPSIS
  Give the two new rooms a navmesh without the Creation Kit: the workshop (cell 000800, NAVM
  00093F) and the closet (cell 000D40, NAVM 000D5F). RUN LAST: after 01, 02, 03 and 05. Any of
  those rewrites its cell, so run this again afterwards.

.DESCRIPTION
  A navmesh here is a regular lattice of $STEP-unit squares, each cut into two triangles.

  GROUND FLOOR, from scratch. A square is walkable when all four corners stand on a floor tile
  (a kit `*Flo*` piece or `_00E_Woodfloor` lying flat at the floor's height) and the square,
  grown by $CLEAR (an actor's half-width), touches neither structure (walls, columns, steps,
  loft braces, the bedroom's grates) nor furniture from the dressing pass. Chairs and benches
  are not obstacles, and things standing ON furniture are ignored.

  LOFT AND STAIRS (workshop only), from SureAI. The warehouse's own navmesh `03DA8E` is mirrored
  with the room (y -> 2 * -1048 - y) and SAMPLED: a square belongs to the upper layer when all
  four corners lie inside that mesh, at least one of them above the floor, and the square does
  not span a drop. Corner heights are interpolated from it, so the stairs keep their slope.
  Where the mesh comes down to the floor its corners are the ground lattice's own, which is
  what joins the two layers. SureAI's GROUND triangles also count as walkable (minus our
  furniture): they carry the mesh across the foot of the stairs, where the steps' bounding box
  would otherwise cut it off. Its old holes (the warehouse's crates) are filled by the lattice.

  Only what can be reached from the door is kept. Floor tiles overhang the walls, so squares
  outside the room exist until this step drops them.

  EACH DOOR gets its `DoorTriangles` entry on the triangle the player arrives on, the `Door`
  flag on that triangle, and a `NavigationDoorLink` on the door ref, as the warehouse door has.

  THE GRID (`NavmeshGrid`): divisor N, then N x N lists of the triangles whose bounding box
  touches each grid square, each as a uint32 count and uint16 indices. The cell order and the
  overlap rule are CHECKED by rebuilding the warehouse's own grid from its triangles and
  comparing it with the bytes SureAI's Creation Kit wrote.

  THE NAVI RECORD registers both meshes with the game. Every other navmesh in the load order has
  an entry; ours had none until 2026-12-30, and Adrian walked straight into the enchanter and the
  miniature's table although the mesh goes round both. It has Enderal's own null FormID and lists
  only our meshes.

  NOT DONE: cover edges (none are written).

  NOT YET SEEN IN GAME.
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
$STEP = 32.0; $CLEAR = 10.0; $GRID_N = 5      # CLEAR 14 closed the 86-unit gap Adrian stands in
$MIRROR_Y = -1048.0
$DOOR_UNKNOWN = -460622861          # the same on all 34 door triangles in the Sun Temple's cells
$DRESS_FIRST = 0x940; $DRESS_LAST = 0x9DF

function Read-Text([string]$path) { if (-not (Test-Path -LiteralPath $path)) { throw "missing: $path" }; ([IO.File]::ReadAllText($path)) -replace "`r`n", "`n" }
function Fk([int]$num) { '{0:X6}:{1}' -f $num, $ESP }
function F([double]$val) { if ([Math]::Abs($val) -lt 1e-7) { $val = 0 }; $val.ToString('0.######', $inv) }
function D([string]$str) { [double]::Parse($str.Trim(), $inv) }

function MatMul($ma, $mb) { $mc = @(@(0.0,0.0,0.0), @(0.0,0.0,0.0), @(0.0,0.0,0.0)); for ($i=0;$i -lt 3;$i++){ for ($j=0;$j -lt 3;$j++){ $acc=0.0; for ($k=0;$k -lt 3;$k++){ $acc += $ma[$i][$k]*$mb[$k][$j] }; $mc[$i][$j]=$acc } }; ,$mc }
function RotX([double]$ang) { $co=[Math]::Cos($ang); $si=[Math]::Sin($ang); ,@(@(1.0,0.0,0.0), @(0.0,$co,(-$si)), @(0.0,$si,$co)) }
function RotY([double]$ang) { $co=[Math]::Cos($ang); $si=[Math]::Sin($ang); ,@(@($co,0.0,$si), @(0.0,1.0,0.0), @((-$si),0.0,$co)) }
function RotZ([double]$ang) { $co=[Math]::Cos($ang); $si=[Math]::Sin($ang); ,@(@($co,(-$si),0.0), @($si,$co,0.0), @(0.0,0.0,1.0)) }
function World-Box($pos, $ang, $bb, [double]$sc) {
  $rm = MatMul (MatMul (RotX (-$ang[0])) (RotY (-$ang[1]))) (RotZ (-$ang[2])); $mn = @(1e9,1e9,1e9); $mx = @(-1e9,-1e9,-1e9)
  foreach ($cx in $bb[0],$bb[3]) { foreach ($cy in $bb[1],$bb[4]) { foreach ($cz in $bb[2],$bb[5]) {
    for ($i=0; $i -lt 3; $i++) { $w = $pos[$i] + $sc*($rm[$i][0]*$cx + $rm[$i][1]*$cy + $rm[$i][2]*$cz); if ($w -lt $mn[$i]) { $mn[$i] = $w }; if ($w -gt $mx[$i]) { $mx[$i] = $w } } } } }
  @($mn[0], $mn[1], $mn[2], $mx[0], $mx[1], $mx[2])
}

# ---------------------------------------------------------------- base records (name + bounds)
$recIndex = @{}
Get-ChildItem (Join-Path $ref 'Skyrim') -Directory | Where-Object { $_.Name -in 'Statics','Furniture','Containers','Activators','MoveableStatics','Doors','MiscItems','Books','Lights' } | ForEach-Object {
  $grp = $_.Name
  Get-ChildItem $_.FullName -Filter *.yaml | ForEach-Object { if ($_.BaseName -match '^(.+) - ([0-9A-F]{6})_Skyrim\.esm$') { $recIndex["$($matches[2]):Skyrim.esm"] = @{ Name = "$grp/$($matches[1])"; Path = $_.FullName } } }
}
$boundsCache = @{}
function Get-Bounds([string]$baseFk) {
  if ($boundsCache.ContainsKey($baseFk)) { return ,$boundsCache[$baseFk] }
  $val = $null; $rec = $recIndex[$baseFk]
  if ($rec) { $bm = [regex]::Match((Read-Text $rec.Path), '(?m)^ObjectBounds:\n  First: (-?\d+), (-?\d+), (-?\d+)\n  Second: (-?\d+), (-?\d+), (-?\d+)'); if ($bm.Success) { $val = @(1..6 | ForEach-Object { [double]$bm.Groups[$_].Value }) } }
  $boundsCache[$baseFk] = $val; ,$val
}
function Parse-Refs([string]$text) {
  foreach ($chunk in ([regex]::Split($text, '(?m)^(?=- MutagenObjectType: )') | Where-Object { $_ -match '^- MutagenObjectType: PlacedObject' })) {
    $pm = [regex]::Match($chunk, '(?m)^  Placement:\n    Position: ([^,]+), ([^,]+), ([^\n]+)\n(?:    Rotation: ([^,]+), ([^,]+), ([^\n]+)\n)?')
    if (-not $pm.Success) { continue }
    $ang = if ($pm.Groups[4].Success) { @((D $pm.Groups[4].Value), (D $pm.Groups[5].Value), (D $pm.Groups[6].Value)) } else { @(0.0, 0.0, 0.0) }
    $sc = 1.0; $sm = [regex]::Match($chunk, '(?m)^  Scale: (.+)$'); if ($sm.Success) { $sc = D $sm.Groups[1].Value }
    $fk = [regex]::Match($chunk, '(?m)^  FormKey: (.+)$').Groups[1].Value
    $own = 0; if ($fk -match "^([0-9A-F]{6}):$([regex]::Escape($ESP))$") { $own = [Convert]::ToInt32($matches[1], 16) }
    [pscustomobject]@{ Fk = $fk; Own = $own; Base = [regex]::Match($chunk, '(?m)^  Base: (.+)$').Groups[1].Value; Pos = @((D $pm.Groups[1].Value), (D $pm.Groups[2].Value), (D $pm.Groups[3].Value)); Ang = $ang; Scale = $sc }
  }
}

# ---------------------------------------------------------------- triangles
function Tri-Z($px, $py, $va, $vb, $vc) {     # height of the triangle's plane over (px, py); $null when outside
  $den = ($vb[1]-$vc[1])*($va[0]-$vc[0]) + ($vc[0]-$vb[0])*($va[1]-$vc[1]); if ([Math]::Abs($den) -lt 1e-9) { return $null }
  $l1 = (($vb[1]-$vc[1])*($px-$vc[0]) + ($vc[0]-$vb[0])*($py-$vc[1])) / $den
  $l2 = (($vc[1]-$va[1])*($px-$vc[0]) + ($va[0]-$vc[0])*($py-$vc[1])) / $den
  $l3 = 1 - $l1 - $l2
  if ($l1 -lt -1e-6 -or $l2 -lt -1e-6 -or $l3 -lt -1e-6) { return $null }
  $l1*$va[2] + $l2*$vb[2] + $l3*$vc[2]
}
function Read-Navmesh([string]$cellText) {
  $s0 = $cellText.IndexOf("NavigationMeshes:`n"); if ($s0 -lt 0) { throw 'no navmesh in the source cell' }
  $nav = $cellText.Substring($s0, [regex]::Match($cellText.Substring($s0), '(?m)^(Persistent|Temporary):').Index)
  if (([regex]::Matches($nav, '(?m)^- FormKey: ')).Count -ne 1) { throw 'the source cell does not have exactly one navmesh' }
  $vtext = [regex]::Match($nav, '(?s)    Vertices:\n(.*?)\n    Triangles:').Groups[1].Value
  $verts = @([regex]::Matches($vtext, '(?m)^    - ([^,]+), ([^,]+), ([^\n]+)$') | ForEach-Object { ,@((D $_.Groups[1].Value), (D $_.Groups[2].Value), (D $_.Groups[3].Value)) })
  $tris = @([regex]::Matches($nav, '(?m)^    - Vertices: (\d+), (\d+), (\d+)$') | ForEach-Object { ,@([int]$_.Groups[1].Value, [int]$_.Groups[2].Value, [int]$_.Groups[3].Value) })
  @{ Verts = $verts; Tris = $tris; Divisor = [int][regex]::Match($nav, 'NavmeshGridDivisor: (\d+)').Groups[1].Value; Grid = [regex]::Match($nav, 'NavmeshGrid: 0x([0-9A-F]+)').Groups[1].Value
     Unknown = [regex]::Match($nav, '(?s)DoorTriangles:\n.*?Unknown: (-?\d+)').Groups[1].Value }
}

# ---------------------------------------------------------------- the search grid
function Build-Grid($verts, $tris, [int]$div) {
  $mn = @(1e9,1e9,1e9); $mx = @(-1e9,-1e9,-1e9)
  foreach ($vv in $verts) { for ($i=0; $i -lt 3; $i++) { if ($vv[$i] -lt $mn[$i]) { $mn[$i] = $vv[$i] }; if ($vv[$i] -gt $mx[$i]) { $mx[$i] = $vv[$i] } } }
  $sx = ($mx[0] - $mn[0]) / $div; $sy = ($mx[1] - $mn[1]) / $div
  $lists = New-Object 'System.Collections.Generic.List[int][]' ($div * $div)
  for ($i = 0; $i -lt $div * $div; $i++) { $lists[$i] = New-Object 'System.Collections.Generic.List[int]' }
  for ($ti = 0; $ti -lt $tris.Count; $ti++) {
    $tv = $tris[$ti]; $pa = $verts[$tv[0]]; $pb = $verts[$tv[1]]; $pc = $verts[$tv[2]]
    $x0 = [Math]::Min($pa[0], [Math]::Min($pb[0], $pc[0])); $x1 = [Math]::Max($pa[0], [Math]::Max($pb[0], $pc[0]))
    $y0 = [Math]::Min($pa[1], [Math]::Min($pb[1], $pc[1])); $y1 = [Math]::Max($pa[1], [Math]::Max($pb[1], $pc[1]))
    $c0 = [Math]::Max(0, [Math]::Min($div - 1, [int][Math]::Floor(($x0 - $mn[0]) / $sx))); $c1 = [Math]::Max(0, [Math]::Min($div - 1, [int][Math]::Floor(($x1 - $mn[0]) / $sx)))
    $r0 = [Math]::Max(0, [Math]::Min($div - 1, [int][Math]::Floor(($y0 - $mn[1]) / $sy))); $r1 = [Math]::Max(0, [Math]::Min($div - 1, [int][Math]::Floor(($y1 - $mn[1]) / $sy)))
    for ($row = $r0; $row -le $r1; $row++) { for ($col = $c0; $col -le $c1; $col++) { $lists[$row * $div + $col].Add($ti) } }
  }
  $hex = New-Object Text.StringBuilder
  foreach ($lst in $lists) {
    [void]$hex.Append(([BitConverter]::ToString([BitConverter]::GetBytes([uint32]$lst.Count))).Replace('-', ''))
    foreach ($ti in $lst) { [void]$hex.Append(([BitConverter]::ToString([BitConverter]::GetBytes([uint16]$ti))).Replace('-', '')) }
  }
  @{ Min = $mn; Max = $mx; StepX = $sx; StepY = $sy; Lists = $lists; Hex = $hex.ToString() }
}
function Decode-Grid([string]$hex, [int]$div) {
  $bytes = New-Object byte[] ($hex.Length / 2); for ($i = 0; $i -lt $bytes.Length; $i++) { $bytes[$i] = [Convert]::ToByte($hex.Substring(2 * $i, 2), 16) }
  $off = 0; $outLists = @()
  for ($ci = 0; $ci -lt $div * $div; $ci++) {
    $cnt = [BitConverter]::ToUInt32($bytes, $off); $off += 4; $one = @(); for ($k = 0; $k -lt $cnt; $k++) { $one += [int][BitConverter]::ToUInt16($bytes, $off); $off += 2 }
    $outLists += ,$one
  }
  if ($off -ne $bytes.Length) { throw "the source grid is not $div x $div counted uint16 lists ($off of $($bytes.Length) bytes read)" }
  ,$outLists
}

# ---------------------------------------------------------------- SureAI's warehouse mesh: the grid check, and the upper layer
$srcMesh = Read-Navmesh (Read-Text (Join-Path $ref 'Skyrim\Cells\1\4\SuntempleStorage - 03D825_Skyrim.esm\RecordData.yaml'))
if ($srcMesh.Unknown -ne "$DOOR_UNKNOWN") { throw "the warehouse's door triangle carries $($srcMesh.Unknown), not $DOOR_UNKNOWN" }
$theirs = Decode-Grid $srcMesh.Grid $srcMesh.Divisor
$mine = Build-Grid $srcMesh.Verts $srcMesh.Tris $srcMesh.Divisor
$same = 0; $extra = 0; $missing = 0
for ($ci = 0; $ci -lt $theirs.Count; $ci++) {
  $a1 = @($theirs[$ci] | Sort-Object); $b1 = @($mine.Lists[$ci] | Sort-Object)
  if (($a1 -join ',') -eq ($b1 -join ',')) { $same++ }
  $extra += @($b1 | Where-Object { $a1 -notcontains $_ }).Count; $missing += @($a1 | Where-Object { $b1 -notcontains $_ }).Count
}
"grid check on the warehouse's own mesh: $same of $($theirs.Count) squares identical to the Creation Kit's; $extra triangle entries more than it lists, $missing fewer"
if ($missing -gt 0) { throw "the grid rule leaves out $missing triangle entries the Creation Kit lists - a lookup there would miss walkable ground" }
# The Creation Kit tests the triangle itself against a square; this tests its bounding box, so it
# lists a few triangles more (4 on the warehouse). A superset only costs the lookup a few
# extra candidates. A wrong square order would show as many missing and many extra.
$listed = 0; foreach ($one in $theirs) { $listed += $one.Count }
if ($extra -gt 0.1 * $listed) { throw "the grid rule lists $extra entries more than the Creation Kit's $listed - the square order is probably wrong" }
$s0v = $srcMesh.Verts[$srcMesh.Tris[0][0]]; $s1v = $srcMesh.Verts[$srcMesh.Tris[0][1]]; $s2v = $srcMesh.Verts[$srcMesh.Tris[0][2]]
$WIND = [Math]::Sign(($s1v[0]-$s0v[0])*($s2v[1]-$s0v[1]) - ($s1v[1]-$s0v[1])*($s2v[0]-$s0v[0]))      # the game's winding, seen from above
foreach ($tv in $srcMesh.Tris) { $pa = $srcMesh.Verts[$tv[0]]; $pb = $srcMesh.Verts[$tv[1]]; $pc = $srcMesh.Verts[$tv[2]]; if ([Math]::Sign(($pb[0]-$pa[0])*($pc[1]-$pa[1]) - ($pb[1]-$pa[1])*($pc[0]-$pa[0])) -ne $WIND) { throw 'the warehouse mesh is not wound one way throughout' } }
$mirVerts = @($srcMesh.Verts | ForEach-Object { ,@($_[0], (2 * $MIRROR_Y - $_[1]), $_[2]) })

# ---------------------------------------------------------------- one room
function Build-Room([string]$label, [string]$cellText, [double]$floor, $upper, $doorPoint, $mustReach) {
  $refs = @(Parse-Refs $cellText)
  $tiles = New-Object System.Collections.ArrayList; $hard = New-Object System.Collections.ArrayList; $soft = New-Object System.Collections.ArrayList
  foreach ($one in $refs) {
    $rec = $recIndex[$one.Base]; if (-not $rec) { continue }
    $bb = Get-Bounds $one.Base; if (-not $bb) { continue }
    $nm = $rec.Name; $box = World-Box $one.Pos $one.Ang $bb $one.Scale
    if ($nm -match '^Statics/(S(Md|MD)\w*Flo\w*|_00E_Woodfloor)$' -and [Math]::Abs($one.Pos[2] - $floor) -lt 1 -and [Math]::Abs($one.Ang[0]) -lt 1e-3 -and [Math]::Abs($one.Ang[1]) -lt 1e-3) { [void]$tiles.Add($box); continue }
    $inDress = ($one.Own -ge $DRESS_FIRST -and $one.Own -le $DRESS_LAST)
    if ($inDress) {
      if ($nm -match '^Furniture/\w*(Chair|Bench)') { continue }
      if ($box[2] -gt $floor + 15 -or $box[5] - $box[2] -lt 25) { continue }      # standing on something, or a rug
      [void]$soft.Add(@{ Name = $nm; Box = $box }); continue
    }
    if ($nm -match '^Statics/(S(Md|MD|Lg|LG)\w*(Wal|Col)\w*|SMdASteps\w*|ImpWoodbeam03)$' -and $box[2] -lt $floor + 110 -and $box[5] -gt $floor + 10) { [void]$hard.Add(@{ Name = $nm; Box = $box }) }
  }
  if ($tiles.Count -lt 1) { throw "${label}: no floor tiles at z $floor" }
  $fx0 = 1e9; $fy0 = 1e9; $fx1 = -1e9; $fy1 = -1e9
  foreach ($tb in $tiles) { if ($tb[0] -lt $fx0) { $fx0 = $tb[0] }; if ($tb[1] -lt $fy0) { $fy0 = $tb[1] }; if ($tb[3] -gt $fx1) { $fx1 = $tb[3] }; if ($tb[4] -gt $fy1) { $fy1 = $tb[4] } }
  $ox = [Math]::Floor($fx0 / $STEP) * $STEP; $oy = [Math]::Floor($fy0 / $STEP) * $STEP
  $nx = [int][Math]::Ceiling(($fx1 - $ox) / $STEP); $ny = [int][Math]::Ceiling(($fy1 - $oy) / $STEP)

  # per lattice point: on a floor tile? height on SureAI's ground mesh / upper mesh?
  $onFloor = New-Object 'bool[,]' ($nx + 1), ($ny + 1); $upZ = New-Object 'object[,]' ($nx + 1), ($ny + 1); $loZ = New-Object 'bool[,]' ($nx + 1), ($ny + 1)
  for ($i = 0; $i -le $nx; $i++) { for ($j = 0; $j -le $ny; $j++) {
    $px = $ox + $i * $STEP; $py = $oy + $j * $STEP
    foreach ($tb in $tiles) { if ($px -ge $tb[0] - 0.5 -and $px -le $tb[3] + 0.5 -and $py -ge $tb[1] - 0.5 -and $py -le $tb[4] + 0.5) { $onFloor[$i, $j] = $true; break } }
    if ($upper) {
      $best = $null
      foreach ($tv in $upper.Tris) {
        $zz = Tri-Z $px $py $upper.Verts[$tv[0]] $upper.Verts[$tv[1]] $upper.Verts[$tv[2]]
        if ($null -eq $zz) { continue }
        if ($zz -lt $floor + 5) { $loZ[$i, $j] = $true }
        if ($null -eq $best -or $zz -gt $best) { $best = $zz }
      }
      $upZ[$i, $j] = $best
    }
  } }

  # squares
  $ground = New-Object 'bool[,]' $nx, $ny; $up = New-Object 'bool[,]' $nx, $ny; $nGround = 0; $nUp = 0; $nSureAI = 0
  for ($i = 0; $i -lt $nx; $i++) { for ($j = 0; $j -lt $ny; $j++) {
    $qx0 = $ox + $i * $STEP - $CLEAR; $qx1 = $ox + ($i + 1) * $STEP + $CLEAR; $qy0 = $oy + $j * $STEP - $CLEAR; $qy1 = $oy + ($j + 1) * $STEP + $CLEAR
    $hitSoft = $false; foreach ($ob in $soft) { $bx = $ob.Box; if ($qx0 -lt $bx[3] -and $qx1 -gt $bx[0] -and $qy0 -lt $bx[4] -and $qy1 -gt $bx[1]) { $hitSoft = $true; break } }
    if (-not $hitSoft) {
      $ok = $false
      if ($onFloor[$i, $j] -and $onFloor[($i+1), $j] -and $onFloor[$i, ($j+1)] -and $onFloor[($i+1), ($j+1)]) {
        $ok = $true; foreach ($ob in $hard) { $bx = $ob.Box; if ($qx0 -lt $bx[3] -and $qx1 -gt $bx[0] -and $qy0 -lt $bx[4] -and $qy1 -gt $bx[1]) { $ok = $false; break } }
      }
      if (-not $ok -and $upper -and $loZ[$i, $j] -and $loZ[($i+1), $j] -and $loZ[$i, ($j+1)] -and $loZ[($i+1), ($j+1)]) { $ok = $true; $nSureAI++ }
      if ($ok) { $ground[$i, $j] = $true }
    }
    if ($upper) {
      $zs = @($upZ[$i, $j], $upZ[($i+1), $j], $upZ[$i, ($j+1)], $upZ[($i+1), ($j+1)])
      if (@($zs | Where-Object { $null -eq $_ }).Count -eq 0) {
        $zmax = ($zs | Measure-Object -Maximum).Maximum; $zmin = ($zs | Measure-Object -Minimum).Minimum
        if ($zmax -gt $floor + 5 -and $zmax - $zmin -le 56) {
          $up[$i, $j] = $true
          if ($zmin -lt $floor + 110) { $ground[$i, $j] = $false }       # no headroom under the low end of the stairs
        }
      }
    }
  } }

  # vertices and triangles
  $verts = New-Object System.Collections.ArrayList; $vid = @{}; $tris = New-Object System.Collections.ArrayList
  $corner = {
    param([int]$ci, [int]$cj, [bool]$isUp)
    $zz = $floor; $key = "g:${ci}:${cj}"
    if ($isUp) { $zz = [double]$upZ[$ci, $cj]; if ($zz -gt $floor + 12) { $key = "u:${ci}:${cj}" } else { $zz = $floor } }
    if (-not $vid.ContainsKey($key)) { $vid[$key] = $verts.Count; [void]$verts.Add(@(($ox + $ci * $STEP), ($oy + $cj * $STEP), $zz)) }
    $vid[$key]
  }
  for ($i = 0; $i -lt $nx; $i++) { for ($j = 0; $j -lt $ny; $j++) {
    foreach ($layer in $false, $true) {
      if ($layer) { if (-not $up[$i, $j]) { continue } } else { if (-not $ground[$i, $j]) { continue } }
      $c00 = & $corner $i $j $layer; $c10 = & $corner ($i+1) $j $layer; $c11 = & $corner ($i+1) ($j+1) $layer; $c01 = & $corner $i ($j+1) $layer
      if ($WIND -gt 0) { [void]$tris.Add(@($c00, $c10, $c11)); [void]$tris.Add(@($c00, $c11, $c01)) }
      else             { [void]$tris.Add(@($c00, $c11, $c10)); [void]$tris.Add(@($c00, $c01, $c11)) }
    }
  } }

  # edge links
  $edges = @{}
  for ($ti = 0; $ti -lt $tris.Count; $ti++) { $tv = $tris[$ti]; for ($e = 0; $e -lt 3; $e++) {
    $va = $tv[$e]; $vb = $tv[($e + 1) % 3]; $key = if ($va -lt $vb) { "$va-$vb" } else { "$vb-$va" }
    if (-not $edges.ContainsKey($key)) { $edges[$key] = New-Object System.Collections.ArrayList }
    [void]$edges[$key].Add(@($ti, $e))
  } }
  $links = New-Object 'int[,]' $tris.Count, 3
  for ($ti = 0; $ti -lt $tris.Count; $ti++) { for ($e = 0; $e -lt 3; $e++) { $links[$ti, $e] = -1 } }
  foreach ($pair in $edges.Values) {
    if ($pair.Count -gt 2) { throw "${label}: an edge is shared by $($pair.Count) triangles" }
    if ($pair.Count -eq 2) { $links[$pair[0][0], $pair[0][1]] = $pair[1][0]; $links[$pair[1][0], $pair[1][1]] = $pair[0][0] }
  }

  # keep what the door reaches
  $find = {
    param($pt)
    for ($ti = 0; $ti -lt $tris.Count; $ti++) { $tv = $tris[$ti]; $zz = Tri-Z $pt[0] $pt[1] $verts[$tv[0]] $verts[$tv[1]] $verts[$tv[2]]; if ($null -ne $zz -and [Math]::Abs($zz - $pt[2]) -lt 40) { return $ti } }
    -1
  }
  $doorTri = & $find $doorPoint
  if ($doorTri -lt 0) { throw "${label}: no navmesh under the door's arrival point ($($doorPoint -join ', '))" }
  $seen = New-Object 'bool[]' $tris.Count; $queue = New-Object 'System.Collections.Generic.Queue[int]'; $queue.Enqueue($doorTri); $seen[$doorTri] = $true
  while ($queue.Count) { $cur = $queue.Dequeue(); for ($e = 0; $e -lt 3; $e++) { $nb = $links[$cur, $e]; if ($nb -ge 0 -and -not $seen[$nb]) { $seen[$nb] = $true; $queue.Enqueue($nb) } } }
  foreach ($want in $mustReach) {
    $ti = & $find $want.At
    if ($ti -lt 0) { throw "${label}: no navmesh at $($want.What) ($($want.At -join ', '))" }
    if ($seen[$ti]) { continue }
    if (-not $want.ContainsKey('Island')) { throw "${label}: $($want.What) is on the navmesh but cut off from the door" }
    # an NPC who is fenced in by furniture on purpose still gets ground under his feet
    $before = @($seen | Where-Object { $_ }).Count; $queue.Enqueue($ti); $seen[$ti] = $true
    while ($queue.Count) { $cur = $queue.Dequeue(); for ($e = 0; $e -lt 3; $e++) { $nb = $links[$cur, $e]; if ($nb -ge 0 -and -not $seen[$nb]) { $seen[$nb] = $true; $queue.Enqueue($nb) } } }
    $isle = @($seen | Where-Object { $_ }).Count - $before
    if ($isle -gt 60) { throw "${label}: $($want.What) is on a separate piece of $isle triangles - that is a second room, not a fenced-in spot" }
    Write-Host "${label}: $($want.What) stands on an island of $isle triangles, cut off from the door by furniture"
  }
  $newT = @{}; $outT = New-Object System.Collections.ArrayList
  for ($ti = 0; $ti -lt $tris.Count; $ti++) { if ($seen[$ti]) { $newT[$ti] = $outT.Count; [void]$outT.Add($ti) } }
  $newV = @{}; $outV = New-Object System.Collections.ArrayList; $finalT = New-Object System.Collections.ArrayList; $finalL = New-Object System.Collections.ArrayList
  foreach ($ti in $outT) {
    $tv = $tris[$ti]; $nv = @(0, 0, 0)
    for ($e = 0; $e -lt 3; $e++) { if (-not $newV.ContainsKey($tv[$e])) { $newV[$tv[$e]] = $outV.Count; [void]$outV.Add($verts[$tv[$e]]) }; $nv[$e] = $newV[$tv[$e]] }
    $nl = @(0, 0, 0); for ($e = 0; $e -lt 3; $e++) { $nb = $links[$ti, $e]; $nl[$e] = if ($nb -ge 0) { $newT[$nb] } else { -1 } }
    [void]$finalT.Add($nv); [void]$finalL.Add($nl)
  }
  if ($outV.Count -gt 65000 -or $finalT.Count -gt 32000) { throw "${label}: the mesh is too large for 16-bit indices" }
  $upKept = 0; foreach ($nv in $finalT) { if (($outV[$nv[0]][2] + $outV[$nv[1]][2] + $outV[$nv[2]][2]) / 3 -gt $floor + 5) { $upKept++ } }
  Write-Host "${label}: $($finalT.Count) triangles on $($outV.Count) vertices ($upKept on the loft and stairs); $($tris.Count - $finalT.Count) unreachable triangles dropped; $($tiles.Count) floor tiles, $($hard.Count) structural and $($soft.Count) furniture obstacles; $nSureAI squares taken on SureAI's word"
  @{ Verts = $outV; Tris = $finalT; Links = $finalL; DoorTri = $newT[$doorTri] }
}

function Navmesh-Yaml($mesh, [string]$navFk, [string]$cellFk, [string]$doorFk) {
  $grid = Build-Grid $mesh.Verts $mesh.Tris $GRID_N
  $sb = New-Object Text.StringBuilder
  [void]$sb.Append("NavigationMeshes:`n- FormKey: $navFk`n  Data:`n    Parent:`n      MutagenObjectType: CellNavmeshParent`n      Parent: $cellFk`n    Vertices:`n")
  foreach ($vv in $mesh.Verts) { [void]$sb.Append("    - $(F $vv[0]), $(F $vv[1]), $(F $vv[2])`n") }
  [void]$sb.Append("    Triangles:`n")
  for ($ti = 0; $ti -lt $mesh.Tris.Count; $ti++) {
    $tv = $mesh.Tris[$ti]; $tl = $mesh.Links[$ti]
    [void]$sb.Append("    - Vertices: $($tv[0]), $($tv[1]), $($tv[2])`n      EdgeLink_0_1: $($tl[0])`n      EdgeLink_1_2: $($tl[1])`n      EdgeLink_2_0: $($tl[2])`n      Flags:`n")
    if ($ti -eq $mesh.DoorTri) { [void]$sb.Append("      - Door`n") }
    [void]$sb.Append("      - Found`n")
  }
  [void]$sb.Append("    DoorTriangles:`n    - TriangleBeforeDoor: $($mesh.DoorTri)`n      Unknown: $DOOR_UNKNOWN`n      Door: $doorFk`n")
  [void]$sb.Append("    NavmeshGridDivisor: $GRID_N`n    MaxDistanceX: $(F $grid.StepX)`n    MaxDistanceY: $(F $grid.StepY)`n    Min: $(F $grid.Min[0]), $(F $grid.Min[1]), $(F $grid.Min[2])`n    Max: $(F $grid.Max[0]), $(F $grid.Max[1]), $(F $grid.Max[2])`n    NavmeshGrid: 0x$($grid.Hex)`n")
  $sb.ToString()
}

function Install-Navmesh([string]$cellPath, [string]$yaml, [string]$navFk, [string]$doorFk, [int]$doorTri) {
  $text = Read-Text $cellPath
  $old = [regex]::Match($text, '(?ms)^NavigationMeshes:\n.*?(?=^(Persistent|Temporary):)'); if ($old.Success) { $text = $text.Remove($old.Index, $old.Length) }
  $at = [regex]::Match($text, '(?m)^Persistent:\n'); if (-not $at.Success) { throw "$cellPath has no Persistent group" }
  $text = $text.Insert($at.Index, $yaml)
  $text = [regex]::Replace($text, '(?m)^  NavigationDoorLink:\n(?:    [^\n]*\n)+', '')
  $dm = [regex]::Match($text, "(?m)^  FormKey: $([regex]::Escape($doorFk))\n(?:  [^\n]*\n)*?  TeleportDestination:\n(?:    [^\n]*\n)+")
  if (-not $dm.Success) { throw "door $doorFk with a teleport not found in $cellPath" }
  $text = $text.Insert($dm.Index + $dm.Length, "  NavigationDoorLink:`n    NavMesh: $navFk`n    TeleportMarkerTriangle: $doorTri`n")
  if (([regex]::Matches($text, 'NavigationDoorLink:')).Count -ne 1 -or ([regex]::Matches($text, '(?m)^NavigationMeshes:')).Count -ne 1) { throw "$cellPath did not end up with exactly one navmesh and one door link" }
  [IO.File]::WriteAllText($cellPath, $text, $enc)
}

# ---------------------------------------------------------------- the workshop
$shopPath = Join-Path $tree "Cells\8\4\_SFL_SunwrightWorkshop - 000800_$ESP\RecordData.yaml"
$shopText = Read-Text $shopPath
if ($shopText -notmatch 'FormKey: 000A04:' -or $shopText -notmatch 'FormKey: 000940:') { throw 'run 01, 02 and 03 first: the workshop has no Adrian or no dressing yet' }
$wrld = Read-Text (Join-Path $tree 'Worldspaces\CapitalCityUpperTemple - 07BBD0_Skyrim.esm\RecordData.yaml')
function Arrival([string]$templeDoor, [string]$ourDoor) {
  $am = [regex]::Match($wrld, "(?s)FormKey: ${templeDoor}:Skyrim\.esm\n(?:(?!FormKey:).)*?TeleportDestination:\n\s*Door: $([regex]::Escape($ourDoor))\n\s*Position: ([^,]+), ([^,]+), ([^\n]+)")
  if (-not $am.Success) { throw "$templeDoor does not teleport to $ourDoor in the tree" }
  ,@((D $am.Groups[1].Value), (D $am.Groups[2].Value), (D $am.Groups[3].Value))
}
# The workshop's mesh is made in the Creation Kit and kept in workshop-navmesh.json: large triangles,
# like SureAI's. The baked one (tools/navmesh-gen/navmesh_gen.py) had 7,936 tiny ones, and Adrian
# walked in straight lines into walls and furniture on it (2026-12-30). IF THE ROOM'S LAYOUT CHANGES,
# remake it in the Creation Kit and replace the JSON; it does not follow the furniture by itself.
& py -u (Join-Path $repo 'tools\navmesh-gen\import_navmesh.py') $shopPath (Join-Path $PSScriptRoot 'workshop-navmesh.json') --navmesh 93F --door 801
if ($LASTEXITCODE -ne 0) { throw "importing the workshop's navmesh failed (exit $LASTEXITCODE)" }

# ---------------------------------------------------------------- the closet
$closetPath = Join-Path $tree "Cells\2\9\_SFL_TempleCloset - 000D40_$ESP\RecordData.yaml"
$closetMesh = Build-Room 'closet' (Read-Text $closetPath) -8.0 $null (Arrival '12965D' (Fk 0xD41)) @(@{ What = 'the far end'; At = @(-1416.0, -2240.0, -8.0) })
Install-Navmesh $closetPath (Navmesh-Yaml $closetMesh (Fk 0xD5F) (Fk 0xD40) (Fk 0xD41)) (Fk 0xD5F) (Fk 0xD41) $closetMesh.DoorTri

# ---------------------------------------------------------------- the cells' block and sub-block
# Without these files Spriggit writes both groups with type 0 (top level) in place of 2 and 3. The
# room still loads, so nothing looks wrong. The numbers are the last two decimal digits of the
# cell's FormID: 0x800 = 2048 is block 8, sub-block 4.
foreach ($cellId in 0x800, 0xD40) {
  $blockNo = $cellId % 10; $subNo = [Math]::Floor($cellId / 10) % 10
  $blockDir = Join-Path $tree "Cells\$blockNo"; $subDir = Join-Path $blockDir "$subNo"
  if (-not (Get-ChildItem -LiteralPath $subDir -Directory | Where-Object { $_.Name -like ('* - {0:X6}_*' -f $cellId) })) { throw ('cell {0:X6} is not in Cells\{1}\{2}' -f $cellId, $blockNo, $subNo) }
  foreach ($grp in @(@{ Dir = $blockDir; No = $blockNo; Type = 'InteriorCellBlock' }, @{ Dir = $subDir; No = $subNo; Type = 'InteriorCellSubBlock' })) {
    $num = if ($grp.No) { "BlockNumber: $($grp.No)`n" } else { '' }      # Spriggit leaves out a zero
    [IO.File]::WriteAllText((Join-Path $grp.Dir 'GroupRecordData.yaml'), "$($num)GroupType: $($grp.Type)`n", $enc)
  }
}

# ---------------------------------------------------------------- register both meshes (NAVI)
# As in the 569 interior entries of Enderal, EAM SE and Apocalypse: Point is the average of the
# mesh's vertices, the load doors are listed, Unknown2 is always the same. Spriggit needs the null
# FormKey spelled out; without the line it fails.
$NAVI_UNKNOWN2 = -1511415748
$navi = New-Object Text.StringBuilder
[void]$navi.Append("FormKey: 000000:Skyrim.esm`nVersion2: 1`nNavMeshVersion: 12`nMapInfos:`n")
foreach ($room in @(@{ Path = $shopPath; Cell = 0x800; Nav = 0x93F; Door = 0x801 }, @{ Path = $closetPath; Cell = 0xD40; Nav = 0xD5F; Door = 0xD41 })) {
  $made = Read-Navmesh (Read-Text $room.Path)
  $sum = @(0.0, 0.0, 0.0); foreach ($vv in $made.Verts) { for ($i = 0; $i -lt 3; $i++) { $sum[$i] += $vv[$i] } }
  $cnt = $made.Verts.Count
  [void]$navi.Append("- NavigationMesh: $(Fk $room.Nav)`n  Point: $(F ($sum[0]/$cnt)), $(F ($sum[1]/$cnt)), $(F ($sum[2]/$cnt))`n")
  [void]$navi.Append("  LinkedDoors:`n  - Unknown: $DOOR_UNKNOWN`n    Door: $(Fk $room.Door)`n  Unknown2: $NAVI_UNKNOWN2`n")
  [void]$navi.Append("  Parent:`n    MutagenObjectType: NavigationMapInfoCellParent`n    ParentCell: $(Fk $room.Cell)`n")
}
# The Creation Kit ends every NAVI with this block, copied from Enderal's own.
[void]$navi.Append("PreferredPathing:`n  NavmeshSets:`n  - Navmeshes:`n    - 07BC48:Skyrim.esm`n  NavmeshTree:`n  - NavMesh: 07BC48:Skyrim.esm`n")
$naviDir = Join-Path $tree 'NavigationMeshInfoMaps'
New-Item -ItemType Directory -Force $naviDir | Out-Null
[IO.File]::WriteAllText((Join-Path $naviDir 'Null.yaml'), $navi.ToString(), $enc)
'written: NAVM 00093F in the workshop and NAVM 000D5F in the closet, each with its door link, and the NAVI record that registers them'
