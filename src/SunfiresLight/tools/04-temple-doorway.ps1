#requires -Version 5.1
<#
.SYNOPSIS
  Cover the open doorway left in the Sun Temple hall by the disabled door 12965F with wooden
  planks stood against the wall. Independent of the other generators' output files, but 01 must
  have run (it is what disables the door).

.DESCRIPTION
  The temple interior is one mesh with a real hole behind each sealed door (see CLAUDE.md), so
  with 12965F disabled the hall shows the void. The user's choice (2026-12-01, after rejecting a
  bookcase with a banner above it): planks stacked up against the wall where the door was.

  THE PLANKS are SureAI's loose boards `_00E_Mine_WoodenPlank01..08` (about 340 x 62 x 14, long
  along local x; Enderal places them at scale 0.2-0.6). Each stands on end and leans back onto
  the wall: local x up, local y along the wall, local z (its thickness) out into the hall.
    * a BACK row of four, edge to edge, wider than the doorway by a plank's width in total;
    * a FRONT row of three leaning on those, one over each seam of the back row.
  Every plank is taller than the opening. Lean, a slight sideways tilt and the plank model vary
  so the stack does not look ruled.

  GEOMETRY, all read from the door ref. `SHouseDoor01` is 112 wide (local y), 190 tall, at
  scale 0.85: an opening about 95 wide and 162 tall on a floor at z 8715. The door's local +x
  points INTO the wall, so the hall is on the local -x side.

  NOT KNOWN: how far the wall's face is from the door's origin. The back row's tops are put
  $WALL_GAP out from it. Look at it in game.

  WRITES the exterior cell `07BC00` (grid 0,-1 of `CapitalCityUpperTemple`) as an override with
  only these refs under Temporary, plus the two GroupRecordData.yaml files Spriggit needs for an
  exterior cell. Nothing else overrides that cell (not FS, not any mod in reference/mods).

  IDs: 0009E0-0009FF (03 stops at 0009DF). Idempotent: the cell file is rewritten whole.
#>
[CmdletBinding()]
param([switch]$DryRun)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repo = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSCommandPath)))
$ref  = Join-Path $repo 'reference\base'
$tree = Join-Path $repo 'src\SunfiresLight\SunfiresLightESP'
$enc  = New-Object System.Text.UTF8Encoding($false)
$ESP  = "Master Tomes - Sunfire's Light.esp"
$inv  = [Globalization.CultureInfo]::InvariantCulture
$FIRST = 0x9E0; $LAST = 0x9FF
$PI = [Math]::PI
$WS = 'Worldspaces\CapitalCityUpperTemple - 07BBD0_Skyrim.esm'
$SCALE = 0.7
$WALL_GAP = 4.0        # back row: the wall-side face of a plank's top, out from the door's origin
$STEP = 41.0           # centre to centre along the wall (a plank is 43 wide at this scale)
# Off = along the wall from the doorway's centre; Lean = degrees back from upright; Roll = degrees sideways
$PLANKS = @(
  @{ Row='back';  Base='0B3600:Skyrim.esm'; Is='_00E_Mine_WoodenPlank01'; Off=-61.5; Lean=4.0; Roll= 0.6 }
  @{ Row='back';  Base='0B3602:Skyrim.esm'; Is='_00E_Mine_WoodenPlank03'; Off=-20.5; Lean=3.5; Roll=-0.4 }
  @{ Row='back';  Base='0B3604:Skyrim.esm'; Is='_00E_Mine_WoodenPlank05'; Off= 20.5; Lean=4.5; Roll= 0.3 }
  @{ Row='back';  Base='0B3606:Skyrim.esm'; Is='_00E_Mine_WoodenPlank07'; Off= 61.5; Lean=4.0; Roll=-0.7 }
  @{ Row='front'; Base='0B3601:Skyrim.esm'; Is='_00E_Mine_WoodenPlank02'; Off=-41.0; Lean=6.5; Roll=-1.2 }
  @{ Row='front'; Base='0B3605:Skyrim.esm'; Is='_00E_Mine_WoodenPlank06'; Off=  0.0; Lean=5.5; Roll= 0.8 }
  @{ Row='front'; Base='0B3607:Skyrim.esm'; Is='_00E_Mine_WoodenPlank08'; Off= 41.0; Lean=7.0; Roll= 1.5 }
)

function Read-Text([string]$p) { if (-not (Test-Path -LiteralPath $p)) { throw "missing: $p" }; ([IO.File]::ReadAllText($p)) -replace "`r`n", "`n" }
function Write-Text([string]$p, [string]$t) { $d = Split-Path -Parent $p; if (-not (Test-Path -LiteralPath $d)) { [void](New-Item -ItemType Directory -Force $d) }; [IO.File]::WriteAllText($p, $t, $enc) }
function Fk([int]$n) { '{0:X6}:{1}' -f $n, $ESP }
function F([double]$v) { if ([Math]::Abs($v) -lt 1e-7) { $v = 0 }; $v.ToString('0.######', $inv) }
function D([string]$s) { [double]::Parse($s.Trim(), $inv) }

# ---------------------------------------------------------------- rotation maths (same convention as 01 and 03)
function MatMul($A, $B) { $C = @(@(0.0,0.0,0.0), @(0.0,0.0,0.0), @(0.0,0.0,0.0)); for ($i=0;$i -lt 3;$i++){ for ($j=0;$j -lt 3;$j++){ $s=0.0; for ($k=0;$k -lt 3;$k++){ $s += $A[$i][$k]*$B[$k][$j] }; $C[$i][$j]=$s } }; ,$C }
function Rx([double]$a) { $c=[Math]::Cos($a); $s=[Math]::Sin($a); ,@(@(1.0,0.0,0.0), @(0.0,$c,(-$s)), @(0.0,$s,$c)) }
function Ry([double]$a) { $c=[Math]::Cos($a); $s=[Math]::Sin($a); ,@(@($c,0.0,$s), @(0.0,1.0,0.0), @((-$s),0.0,$c)) }
function Rz([double]$a) { $c=[Math]::Cos($a); $s=[Math]::Sin($a); ,@(@($c,(-$s),0.0), @($s,$c,0.0), @(0.0,0.0,1.0)) }
function To-Matrix([double]$rx, [double]$ry, [double]$rz) { MatMul (MatMul (Rx (-$rx)) (Ry (-$ry))) (Rz (-$rz)) }
function From-Matrix($R) {
  $sb = $R[0][2]; if ($sb -gt 1) { $sb = 1 }; if ($sb -lt -1) { $sb = -1 }
  $b = [Math]::Asin($sb)
  if ([Math]::Abs([Math]::Cos($b)) -gt 1e-6) { $a = [Math]::Atan2(-$R[1][2], $R[2][2]); $c = [Math]::Atan2(-$R[0][1], $R[0][0]) }
  else { $c = 0.0; $a = [Math]::Atan2($R[2][1], $R[1][1]) }
  $norm = { param($v) $v = (-$v) % (2*[Math]::PI); if ($v -lt 0) { $v += 2*[Math]::PI }; if ([Math]::Abs($v - 2*[Math]::PI) -lt 1e-6) { 0.0 } else { $v } }
  @((& $norm $a), (& $norm $b), (& $norm $c))
}
function Cross($a, $b) { @(($a[1]*$b[2] - $a[2]*$b[1]), ($a[2]*$b[0] - $a[0]*$b[2]), ($a[0]*$b[1] - $a[1]*$b[0])) }
function World-Box($P, $A, $bb, [double]$sc) {
  $R = To-Matrix $A[0] $A[1] $A[2]; $mn = @(1e9,1e9,1e9); $mx = @(-1e9,-1e9,-1e9)
  foreach ($cx in $bb[0],$bb[3]) { foreach ($cy in $bb[1],$bb[4]) { foreach ($cz in $bb[2],$bb[5]) {
    for ($i=0; $i -lt 3; $i++) { $w = $P[$i] + $sc*($R[$i][0]*$cx + $R[$i][1]*$cy + $R[$i][2]*$cz); if ($w -lt $mn[$i]) { $mn[$i] = $w }; if ($w -gt $mx[$i]) { $mx[$i] = $w } } } } }
  @($mn[0], $mn[1], $mn[2], $mx[0], $mx[1], $mx[2])
}
function Get-Bounds([string]$baseFk, [string]$name) {   # name = '<group>\<EditorID>'; a wrong name or id fails on the missing file
  $p = Join-Path $ref "Skyrim\$name - $($baseFk.Substring(0, 6))_Skyrim.esm.yaml"
  $b = [regex]::Match((Read-Text $p), '(?m)^ObjectBounds:\n  First: (-?\d+), (-?\d+), (-?\d+)\n  Second: (-?\d+), (-?\d+), (-?\d+)'); if (-not $b.Success) { throw "$name has no bounds" }
  ,@(1..6 | ForEach-Object { [double]$b.Groups[$_].Value })
}

# ---------------------------------------------------------------- the doorway, read off the door
$ours = Read-Text (Join-Path $tree "$WS\RecordData.yaml")
if ($ours -notmatch '(?s)FormKey: 12965F:Skyrim\.esm\n(?:(?!FormKey:).)*?- InitiallyDisabled') { throw '12965F is not disabled in the tree: run 01-workshop-cell.ps1 first (and if the door is back, this cover is not wanted)' }
$wrldBase = Read-Text (Join-Path $ref "Skyrim\$WS\RecordData.yaml")
$dm = [regex]::Match($wrldBase, '(?s)FormKey: 12965F:Skyrim\.esm\n(?:(?!\n  - MutagenObjectType: ).)*?Base: 0368CE:Skyrim\.esm\n(?:(?!\n  - MutagenObjectType: ).)*?Scale: ([^\n]+)\n(?:(?!\n  - MutagenObjectType: ).)*?Position: ([^,]+), ([^,]+), ([^\n]+)\n\s*Rotation: ([^,]+), ([^,]+), ([^\n]+)')
if (-not $dm.Success) { throw '12965F: door ref not found or changed shape' }
$dS = D $dm.Groups[1].Value; $dP = @((D $dm.Groups[2].Value), (D $dm.Groups[3].Value), (D $dm.Groups[4].Value)); $dRz = D $dm.Groups[7].Value
if ([Math]::Abs((D $dm.Groups[5].Value)) -gt 1e-3 -or [Math]::Abs((D $dm.Groups[6].Value)) -gt 1e-3) { throw 'the door is tilted' }
$dbb = Get-Bounds '0368CE:Skyrim.esm' 'Doors\SHouseDoor01'
if (($dbb[4] - $dbb[1]) -lt 3 * ($dbb[3] - $dbb[0])) { throw 'SHouseDoor01 is no longer a slab across local y' }
$sill = $dP[2] + $dbb[2] * $dS; $doorTop = $dP[2] + $dbb[5] * $dS; $doorW = ($dbb[4] - $dbb[1]) * $dS
# the hall's own rails stand on this floor; the door's sill must agree with them
$railZ = @([regex]::Matches($wrldBase + (Read-Text (Join-Path $ref "Skyrim\$WS\0, -1\0, -1\07BC00_Skyrim.esm\RecordData.yaml")), '(?s)Base: 0A5887:Skyrim\.esm\n(?:(?!MutagenObjectType).)*?Position: [^,]+, [^,]+, ([^\n]+)') | ForEach-Object { D $_.Groups[1].Value } | Where-Object { [Math]::Abs($_ - $sill) -lt 40 })
if ($railZ.Count -lt 1) { throw "no hall rail near the door's sill height $sill - the floor level is a guess" }
$floor = ($railZ | Measure-Object -Average).Average + 2      # rails at 8713, floor debris at 8715
$H = ($dRz + $PI / 2) % (2 * $PI)                            # heading of something backed onto the doorway
$out = @((-[Math]::Sin($H)), (-[Math]::Cos($H)), 0.0)        # unit vector from the wall into the hall
$along = @([Math]::Cos($H), (-[Math]::Sin($H)), 0.0)         # unit vector along the wall
$up = @(0.0, 0.0, 1.0)
# the player arrives at a SHouseDoor01 along heading rot + 3pi/2 (CLAUDE.md, door pairs): that must be the hall side
$arr = $dRz + 3 * $PI / 2
if (([Math]::Sin($arr) * $out[0] + [Math]::Cos($arr) * $out[1]) -lt 0.99) { throw 'the hall side of the door is not where the arrival rule puts it' }

# ---------------------------------------------------------------- the planks
$next = $FIRST; $sb = New-Object Text.StringBuilder; $placed = New-Object System.Collections.ArrayList
$thick = 0.0
foreach ($pl in $PLANKS) {
  $bb = Get-Bounds $pl.Base "Statics\$($pl.Is)"
  $len = ($bb[3] - $bb[0]) * $SCALE; $wid = ($bb[4] - $bb[1]) * $SCALE; $th = ($bb[5] - $bb[2]) * $SCALE
  if ($len -lt 200 -or $wid -lt 35 -or $wid -gt 50 -or $th -gt 14) { throw "$($pl.Is) is no longer a long thin board along local x ($len x $wid x $th)" }
  if ($th -gt $thick) { $thick = $th }
  $lean = [double]$pl.Lean * $PI / 180; $roll = [double]$pl.Roll * $PI / 180
  # local axes in the world: x runs up the plank, y across it along the wall, z through it
  $u = @(0.0,0.0,0.0); $ay = @(0.0,0.0,0.0); $ax = @(0.0,0.0,0.0)
  for ($i=0; $i -lt 3; $i++) { $u[$i] = $up[$i]*[Math]::Cos($roll) + $along[$i]*[Math]::Sin($roll); $ay[$i] = $along[$i]*[Math]::Cos($roll) - $up[$i]*[Math]::Sin($roll) }
  for ($i=0; $i -lt 3; $i++) { $ax[$i] = $u[$i]*[Math]::Cos($lean) - $out[$i]*[Math]::Sin($lean) }      # the top leans back, toward the wall
  $az = Cross $ax $ay
  $R = @(@($ax[0],$ay[0],$az[0]), @($ax[1],$ay[1],$az[1]), @($ax[2],$ay[2],$az[2]))
  $A = From-Matrix $R
  $chk = To-Matrix $A[0] $A[1] $A[2]
  for ($i=0; $i -lt 3; $i++) { for ($j=0; $j -lt 3; $j++) { if ([Math]::Abs($chk[$i][$j] - $R[$i][$j]) -gt 1e-6) { throw "$($pl.Is): the rotation does not survive the Euler round trip" } } }
  # the top's wall-side face sits `gap` out from the wall; the front row rests on the back row
  $gap = $WALL_GAP; if ($pl.Row -eq 'front') { $gap = $WALL_GAP + $thick + 3 }
  $footOut = $gap + $th / 2 + $len * [Math]::Sin($lean)
  $foot = @(($dP[0] + $out[0]*$footOut + $along[0]*$pl.Off), ($dP[1] + $out[1]*$footOut + $along[1]*$pl.Off), $floor)
  $P = @(0.0,0.0,0.0); for ($i=0; $i -lt 3; $i++) { $P[$i] = $foot[$i] - $ax[$i] * $bb[0] * $SCALE - $ay[$i] * (($bb[1] + $bb[4]) / 2) * $SCALE - $az[$i] * (($bb[2] + $bb[5]) / 2) * $SCALE }
  if ($P[0] -lt 0 -or $P[0] -ge 4096 -or $P[1] -lt -4096 -or $P[1] -ge 0) { throw "a plank at ($($P[0]), $($P[1])) is outside cell 0,-1" }
  $box = World-Box $P $A $bb $SCALE
  if ($next -gt $LAST) { throw 'the doorway cover overflowed the 9E0-9FF block' }
  [void]$sb.Append("- MutagenObjectType: PlacedObject`n  FormKey: $(Fk $next)`n  Base: $($pl.Base)`n  Scale: $(F $SCALE)`n  Placement:`n    Position: $(F $P[0]), $(F $P[1]), $(F $P[2])`n    Rotation: $(F $A[0]), $(F $A[1]), $(F $A[2])`n")
  [void]$placed.Add(@{ Row = $pl.Row; Off = [double]$pl.Off; Wid = $wid; Top = $box[5]; Bottom = $box[2]; FootOut = $footOut; Is = $pl.Is })
  $next++
}

# ---------------------------------------------------------------- does it cover the hole?
$back = @($placed | Where-Object { $_.Row -eq 'back' } | Sort-Object { $_.Off }); $front = @($placed | Where-Object { $_.Row -eq 'front' })
foreach ($q in $placed) {
  if ($q.Top -lt $doorTop + 40) { throw "$($q.Is) reaches only $([int]($q.Top - $floor)) up - not clear of the doorway's top" }
  if ($q.Top - $floor -gt 300) { throw "$($q.Is) stands $([int]($q.Top - $floor)) tall - too tall for a board leant on a wall" }
  if ([Math]::Abs($q.Bottom - $floor) -gt 4) { throw "$($q.Is) does not stand on the floor (bottom at $($q.Bottom), floor $floor)" }
}
$left = $back[0].Off - $back[0].Wid / 2; $right = $back[-1].Off + $back[-1].Wid / 2
$overhang = [Math]::Min((-$doorW / 2 - $left), ($right - $doorW / 2))
if ($overhang -lt 25) { throw "the back row overhangs the doorway by only $overhang a side" }
for ($i = 0; $i -lt $back.Count - 1; $i++) {
  $gapAlong = ($back[$i+1].Off - $back[$i+1].Wid / 2) - ($back[$i].Off + $back[$i].Wid / 2)
  $seam = ($back[$i].Off + $back[$i+1].Off) / 2
  if ($gapAlong -gt 0.5) { throw "the back row has a $gapAlong gap at $seam" }
  if (@($front | Where-Object { [Math]::Abs($_.Off - $seam) -lt $_.Wid / 2 - 10 }).Count -lt 1) { throw "no front plank covers the back row's seam at $seam" }
}
$maxFoot = ($placed | ForEach-Object { $_.FootOut } | Measure-Object -Maximum).Maximum

"doorway 12965F: $([int]$doorW) wide, $([int]($doorTop - $sill)) tall, floor z $(F $floor)"
"planks: $($back.Count) in the back row + $($front.Count) leaning on them, x$SCALE, $([int](($placed | ForEach-Object { $_.Top - $floor } | Measure-Object -Minimum).Minimum))-$([int](($placed | ForEach-Object { $_.Top - $floor } | Measure-Object -Maximum).Maximum)) tall; they overhang the doorway by $([int]$overhang) a side and their feet stand up to $([int]$maxFoot) out from the wall"
"refs $('{0:X6}' -f $FIRST)-$('{0:X6}' -f ($next - 1)) ($($next - $FIRST))"
if ($DryRun) { 'dry run: nothing written'; return }

# ---------------------------------------------------------------- write the exterior cell override
$srcDir = Join-Path $ref "Skyrim\$WS\0, -1"
foreach ($other in 'EnderalFS', 'Update') { if (Test-Path -LiteralPath (Join-Path $ref "$other\$WS\0, -1\0, -1\07BC00_Skyrim.esm")) { throw "$other now overrides cell 07BC00 - build from its copy" } }
$cellSrc = Read-Text (Join-Path $srcDir '0, -1\07BC00_Skyrim.esm\RecordData.yaml')
$cut = [regex]::Match($cellSrc, '(?m)^(NavigationMeshes|Persistent|Temporary):')
if (-not $cut.Success) { throw 'cell 07BC00: no child groups found' }
$header = $cellSrc.Substring(0, $cut.Index)
if ($header -notmatch '(?m)^FormKey: 07BC00:Skyrim\.esm$' -or $header -notmatch '(?m)^  Point: 0, -1$') { throw 'cell 07BC00 header changed shape' }
$dst = Join-Path $tree "$WS\0, -1"
foreach ($g in 'GroupRecordData.yaml', '0, -1\GroupRecordData.yaml') {
  $gt = Read-Text (Join-Path $srcDir $g); if ($gt -notmatch 'GroupType: ExteriorCell(Sub)?Block') { throw "$g is not an exterior group file" }
  Write-Text (Join-Path $dst $g) $gt
}
Write-Text (Join-Path $dst '0, -1\07BC00_Skyrim.esm\RecordData.yaml') ($header + "Temporary:`n" + $sb.ToString())
'written: cell 07BC00 override with its block and sub-block group files'
