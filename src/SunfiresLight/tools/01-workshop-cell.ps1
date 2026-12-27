#requires -Version 5.1
<#
.SYNOPSIS
  Build Magister Adrian Sunwright's workshop (WD-116): the BARE SHELL of the Sun Temple's storage
  room, MIRRORED, reached through the sealed temple door 12965E.

.DESCRIPTION
  THE SOURCE ROOM. `SuntempleStorage 03D825:Skyrim.esm` ("Sun Temple, Warehouse"), chosen by the
  user. Only its structure is copied:
    * Kept: kit pieces (walls, floors, ceilings, columns, arches, transitions, steps); windows,
      wooden floors and beams; loft rails and scaffold; the log partitions; void blockers and
      collision markers; base Enderal's lights and the window dust beams; and its one door,
      which becomes our exit.
    * Dropped: every piece of clutter, as listed by $KEEP below. Also dropped: all 34 refs
      Forgotten Stories adds to the room (NQ03 and MQ07a quest content, braziers, sound markers).
    * Dropped: the NAVMESH. Mirroring one means rebuilding its triangle winding, edge links and
      search grid, and without the clutter it would have holes. The room gets a fresh navmesh
      in the Creation Kit once it is dressed (WD-116).
  The cell HEADER (lighting, imagespace, acoustics, music, location) is Forgotten Stories'
  override of the room, because FS wins.

  THE MIRROR. On entry the player faces +x, and the room extends mostly to +y, the player's
  LEFT. The user wants the space on the RIGHT, so everything is reflected across the vertical
  plane through the door along the entry direction (y = door y). The door sits on that plane
  and stays put. Each ref is mirrored by
      position:  p' = reflect(p)
      rotation:  R' = M * R * F
  where M is the world reflection and F is a reflection in the piece's OWN axes. A placed
  object cannot carry a negative scale, so R' has to be a proper rotation. That makes the
  result a true mirror image only when the mesh is symmetric under F. F is chosen from the
  base record's ObjectBounds, in this order:
    1. local x, if the bounds are symmetric in x
    2. local y, if symmetric in y
    3. the x=y diagonal, if the box is symmetric under swapping x and y (corner pieces)
    4. the x=-y diagonal
    5. local z
    6. otherwise local x, and the ref is reported as ASYMMETRIC: check it in the CK
  Euler convention: R = Rx(-rx) * Ry(-ry) * Rz(-rz), with Skyrim's clockwise angles, so heading
  r points along (sin r, cos r). [verified 2026-11-30, two ways]
    * The heading: every door pair in base Enderal agrees with it.
    * The ORDER: the warehouse's tilted loft-edge fascias (`SMDACeiCon01`) land exactly in the
      z 216..249 band between the loft floor's underside and its top, edge-aligned with the
      loft tiles, ONLY under this order. Under Rz*Ry*Rx, the first draft's order, they float at
      the ceiling.
    The first draft used Rz*Ry*Rx. The user saw it in game as a gap under the loft rails and in
    the stairs, which are the tilted pieces.

  THE DOORS. The source door `03D880` (`_00E_FS_NQ03_SC02_StorageDoor`) becomes our exit door
  000801, with its EditorID and navmesh door link stripped and a teleport to 12965E. The
  arrival point inside is the one Bethesda placed for the original temple door 0F7950,
  mirrored. The temple side is unchanged: the arrival point in front of 12965E, derived as
  before.

  ALSO DROPPED, by the user after the first look in game: every wooden beam, log and scaffold
  (`ImpWoodbeam*`, `WHIntWoodLog*`, `Stockade*`) and the jail-bar tops (`ImpJailTop*`). The loft
  guard rails (`WRIntCHLoftRail*`) stay.

  KEPT BACK BY NAME ($KEEP_REFS), by the user on the second look:
    * (the three `ImpWoodbeam03` logs 03D936, 03D937, 03D93D were kept here until 2026-12-20, as
      braces holding up the loft. They hold nothing up: each is a log lying across the floor on
      blocks at waist height, one in front of the alchemy lab, one behind the miniature's table.
      Adrian walked into them in game, and the collision-baked navmesh could not reach the alchemy
      lab or the reading table's chair past them. Removed by the user; see $RETIRED_REFS.)
    * the five upright `WHIntWoodLogVerticalThinShort01` posts on the loft rails: 03D949, 03D94A,
      03D94B, 03D94C, 03D9ED. These are all of that base standing at z 220; the other eight
      lie on their side, stacked into a wall.

  OUTPUT. The cell 000800 and refs 000801.. in source order, door first.

  Idempotent: rebuilt from reference/base on every run.
#>
[CmdletBinding()]
param(
  # List which reflection each kept base piece received (for checking the mirror in the CK).
  [switch]$ReportFlips
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repo = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSCommandPath)))
$ref  = Join-Path $repo 'reference\base'
$tree = Join-Path $repo 'src\SunfiresLight\SunfiresLightESP'
$enc  = New-Object System.Text.UTF8Encoding($false)
$ESP  = "Master Tomes - Sunfire's Light.esp"
$inv  = [Globalization.CultureInfo]::InvariantCulture

function Read-Text([string]$p) { if (-not (Test-Path -LiteralPath $p)) { throw "missing: $p" }; ([IO.File]::ReadAllText($p)) -replace "`r`n", "`n" }
function Write-Text([string]$p, [string]$t) {
  $d = Split-Path -Parent $p; if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Force -Path $d | Out-Null }
  [IO.File]::WriteAllText($p, $t, $enc)
}
function Fk([int]$n) { '{0:X6}:{1}' -f $n, $ESP }
function F([double]$v) { if ([Math]::Abs($v) -lt 1e-7) { $v = 0 }; $v.ToString('0.######', $inv) }
function D([string]$s) { [double]::Parse($s.Trim(), $inv) }

# ---------------------------------------------------------------- record lookup (bounds, names)
$recIndex = @{}
foreach ($root in 'Skyrim', 'EnderalFS') {   # FS second, so FS copies win
  foreach ($dir in 'Statics','MoveableStatics','Lights','Doors','Containers','Furniture','MiscItems','Books','Florae','Npcs','Activators','SoundMarkers','Ingestibles','Armors','Weapons','IdleMarkers','Flora','TextureSets') {
    $p = Join-Path $ref "$root\$dir"; if (-not (Test-Path $p)) { continue }
    Get-ChildItem $p -Filter *.yaml | ForEach-Object {
      if ($_.BaseName -match '^(.+) - ([0-9A-F]{6})_(.+)$') { $recIndex["$($matches[2]):$($matches[3])"] = @{ Name = "$dir/$($matches[1])"; Path = $_.FullName } }
    }
  }
}

# Structure is kept; everything else is clutter. Keyed on "<group>/<EditorID>" of the base record.
$KEEP = '^(Statics/(S(Md|MD|Lg|LG)\w+|_00E_Woodfloor|_00E_Ark_Temple_Window\d+|WRIntCeilMid\d+|WRIntCHLoftRail\w+|BlackPlane\d+|CollisionMarker)|Lights/.+|MoveableStatics/FX\w+|Doors/SHouseDoor01)$'
# Individual source refs kept although their base is otherwise dropped (see KEPT BACK BY NAME).
$KEEP_REFS = @{
  '03D949:Skyrim.esm' = 'WHIntWoodLogVerticalThinShort01'; '03D94A:Skyrim.esm' = 'WHIntWoodLogVerticalThinShort01'
  '03D94B:Skyrim.esm' = 'WHIntWoodLogVerticalThinShort01'; '03D94C:Skyrim.esm' = 'WHIntWoodLogVerticalThinShort01'
  '03D9ED:Skyrim.esm' = 'WHIntWoodLogVerticalThinShort01'
}

# Refs that once had a FormID here and were removed later. Each still takes its slot in the 801..
# sequence, so no ref after it is renumbered (a renumbered ref breaks other generators' FormKeys
# and existing saves); the slot is burned. Source FormKey -> base, and the FormID it held.
$RETIRED_REFS = @{
  '03D936:Skyrim.esm' = @{ Base = 'ImpWoodbeam03'; Was = 0x8A2 }
  '03D937:Skyrim.esm' = @{ Base = 'ImpWoodbeam03'; Was = 0x8A3 }
  '03D93D:Skyrim.esm' = @{ Base = 'ImpWoodbeam03'; Was = 0x8A4 }
}

# The warehouse's own dressing that the user asked to have mirrored across (2026-12-01): the
# window drapery, the tall banners, the chandelier, and what stands on the loft and the stair
# landing. These are mirrored with a local-x flip (furniture is left-right symmetric by design;
# choosing the flip from the bounds could turn a chair to face backwards) and are left out of
# the box invariant, which is about kit pieces.
$CLUTTER_REFS = @{
  '03D9FC:Skyrim.esm' = 'Statics/WRIntCastleWallStrWin01Drapery01A'; '03D9F7:Skyrim.esm' = 'Statics/WRIntCastleWallStrWin01Drapery01A'; '03D9FA:Skyrim.esm' = 'Statics/WRIntCastleWallStrWin01Drapery01A'
  '03D9F6:Skyrim.esm' = 'Statics/SBannerlTall01'; '03D9FD:Skyrim.esm' = 'Statics/SBannerlTall01'; '03D9FE:Skyrim.esm' = 'Statics/SBannerlTall01'
  '03DA32:Skyrim.esm' = 'Statics/ImpChandellierCandle01'
  # loft: the low table by the rail with its chair, rug, candles and writing things
  '03DA22:Skyrim.esm' = 'Statics/NobleTableLow02'; '03DA27:Skyrim.esm' = 'Furniture/NobleChair02R'; '03D9F8:Skyrim.esm' = 'Statics/WRRugSmall03'
  '03DA24:Skyrim.esm' = 'MiscItems/Quill01'; '03DA25:Skyrim.esm' = 'Statics/SilverCandleStick03'; '03DA26:Skyrim.esm' = 'Statics/SilverCandleStick03'
  '03DA23:Skyrim.esm' = 'Books/_00E_Notizblatt'; '03DA28:Skyrim.esm' = 'MiscItems/Inkwell01'
  # loft and landing: planters and rugs
  '03DA61:Skyrim.esm' = 'Statics/_00E_Planter03Lavender'; '03DA64:Skyrim.esm' = 'Statics/WRRugSmall02'
  '03DA62:Skyrim.esm' = 'Statics/_00E_Planter01Vinemaple'; '03DA63:Skyrim.esm' = 'Statics/WRRugSmall04'
}

# ---------------------------------------------------------------- source
$srcPath = Join-Path $ref 'Skyrim\Cells\1\4\SuntempleStorage - 03D825_Skyrim.esm\RecordData.yaml'
$fsPath  = Join-Path $ref 'EnderalFS\Cells\1\4\SuntempleStorage - 03D825_Skyrim.esm\RecordData.yaml'
$src = Read-Text $srcPath; $fs = Read-Text $fsPath

# Header from the FS override (the winning cell record), cut before its child groups.
$hEnd = [regex]::Match($fs, '(?m)^(NavigationMeshes|Persistent|Temporary):')
if (-not $hEnd.Success) { throw 'FS storage cell: no child groups found' }
$header = $fs.Substring(0, $hEnd.Index)
$header = $header -replace '(?m)^FormKey: 03D825:Skyrim\.esm$', "FormKey: $(Fk 0x800)"
$header = $header -replace '(?m)^EditorID: SuntempleStorage$', 'EditorID: _SFL_SunwrightWorkshop'
$header = $header -replace '(?m)^Version2: \d+\n', ''
$header = [regex]::Replace($header, '(?m)^Name:\n(?:  [^\n]*\n)*', "Name:`n  TargetLanguage: English`n  Values:`n  - Language: English`n    String: Sun Temple, Sunwright's Workshop`n")
if ($header -notmatch "(?m)^FormKey: 000800:" -or $header -notmatch "Sunwright's Workshop" -or $header -notmatch '(?m)^EditorID: _SFL_') { throw 'header rewrite failed' }
if ($header -match '(?m)^Owner: (.+)$') { $header = $header -replace '(?m)^Owner: .+$', 'Owner: 0F76BD:Skyrim.esm' }
elseif ($header -match '(?m)^Location: ') { $header = $header -replace '(?m)^(Location: [^\n]+\n)', "`$1Owner: 0F76BD:Skyrim.esm`n" }
else { throw 'no Location/Owner line to anchor the owner' }
# An owned cell without PublicArea is a trespass zone: the player is never in SuntempleFaction, so
# walking in earns a bounty (seen in game 2026-12-19). SureAI's owned temple rooms (Emporium,
# Chronikum, ...) all carry PublicArea; the storage room we clone has no owner and so no flag.
$header = $header -replace '(?m)^(Flags:\n- IsInteriorCell\n)', "`$1- PublicArea`n"
if ($header -notmatch '(?m)^- PublicArea$') { throw 'PublicArea flag not added' }

# Refs: base Enderal's only.
$iNav = $src.IndexOf("`nNavigationMeshes:`n"); $iP = $src.IndexOf("`nPersistent:`n"); $iT = $src.IndexOf("`nTemporary:`n")
if ($iP -lt 0 -or $iT -lt $iP) { throw 'storage layout changed' }
function Split-Refs([string]$block) { [regex]::Split($block, '(?m)^(?=- MutagenObjectType: )') | Where-Object { $_ -match '^- MutagenObjectType: ' } }
$all = @(Split-Refs $src.Substring($iP + 13, $iT - $iP - 12)) + @(Split-Refs $src.Substring($iT + 12))
"source refs: $($all.Count)"

# ---------------------------------------------------------------- the mirror
$DOOR = '03D880:Skyrim.esm'
$doorRef = $all | Where-Object { $_ -match "(?m)^  FormKey: $([regex]::Escape($DOOR))$" }
if (@($doorRef).Count -ne 1 -or $doorRef -notmatch 'Base: 0368CE:Skyrim\.esm' -or $doorRef -notmatch 'Position: -2656, -1048, 376' -or $doorRef -notmatch 'Rotation: 0, 0, 3\.1415927') { throw 'storage door moved' }
$oX = -2656.0; $oY = -1048.0
$hEntry = (3.1415927 + 3 * [Math]::PI / 2) % (2 * [Math]::PI)     # SHouseDoor01: arrival heading = rot + 3pi/2  (= pi/2, +x)
$dX = [Math]::Sin($hEntry); $dY = [Math]::Cos($hEntry)            # mirror-plane direction
$nX = $dY; $nY = -$dX                                             # its horizontal normal
function Mirror-Point([double]$x, [double]$y) { $k = 2 * (($x - $oX) * $nX + ($y - $oY) * $nY); @(($x - $k * $nX), ($y - $k * $nY)) }
$M = @(@((1 - 2*$nX*$nX), (-2*$nX*$nY), 0.0), @((-2*$nX*$nY), (1 - 2*$nY*$nY), 0.0), @(0.0, 0.0, 1.0))

function MatMul($A, $B) { $C = @(@(0.0,0.0,0.0), @(0.0,0.0,0.0), @(0.0,0.0,0.0)); for ($i=0;$i -lt 3;$i++){ for ($j=0;$j -lt 3;$j++){ $s=0.0; for ($k=0;$k -lt 3;$k++){ $s += $A[$i][$k]*$B[$k][$j] }; $C[$i][$j]=$s } }; ,$C }
function Rx([double]$a) { $c=[Math]::Cos($a); $s=[Math]::Sin($a); ,@(@(1.0,0.0,0.0), @(0.0,$c,(-$s)), @(0.0,$s,$c)) }
function Ry([double]$a) { $c=[Math]::Cos($a); $s=[Math]::Sin($a); ,@(@($c,0.0,$s), @(0.0,1.0,0.0), @((-$s),0.0,$c)) }
function Rz([double]$a) { $c=[Math]::Cos($a); $s=[Math]::Sin($a); ,@(@($c,(-$s),0.0), @($s,$c,0.0), @(0.0,0.0,1.0)) }
function To-Matrix([double]$rx, [double]$ry, [double]$rz) { MatMul (MatMul (Rx (-$rx)) (Ry (-$ry))) (Rz (-$rz)) }
function From-Matrix($R) {
  # R = Rx(a) * Ry(b) * Rz(c):  R[0][2] = sin b;  R[1][2] = -sin a cos b;  R[2][2] = cos a cos b;
  #                             R[0][1] = -cos b sin c;  R[0][0] = cos b cos c
  $sb = $R[0][2]; if ($sb -gt 1) { $sb = 1 }; if ($sb -lt -1) { $sb = -1 }
  $b = [Math]::Asin($sb)
  if ([Math]::Abs([Math]::Cos($b)) -gt 1e-6) { $a = [Math]::Atan2(-$R[1][2], $R[2][2]); $c = [Math]::Atan2(-$R[0][1], $R[0][0]) }
  else { $c = 0.0; $a = [Math]::Atan2($R[2][1], $R[1][1]) }
  $norm = { param($v) $v = (-$v) % (2*[Math]::PI); if ($v -lt 0) { $v += 2*[Math]::PI }; if ([Math]::Abs($v - 2*[Math]::PI) -lt 1e-6) { 0.0 } else { $v } }
  @((& $norm $a), (& $norm $b), (& $norm $c))   # rx, ry, rz
}
$FLIPS = @{
  X    = @(@(-1.0,0.0,0.0), @(0.0,1.0,0.0), @(0.0,0.0,1.0))
  Y    = @(@(1.0,0.0,0.0), @(0.0,-1.0,0.0), @(0.0,0.0,1.0))
  XY   = @(@(0.0,1.0,0.0), @(1.0,0.0,0.0), @(0.0,0.0,1.0))
  XnY  = @(@(0.0,-1.0,0.0), @(-1.0,0.0,0.0), @(0.0,0.0,1.0))
  Z    = @(@(1.0,0.0,0.0), @(0.0,1.0,0.0), @(0.0,0.0,-1.0))
}
# Self-test: an untilted x-symmetric piece must come out at heading 2h - r, and a round trip through
# To-Matrix/From-Matrix must be exact.
foreach ($r in 0.3, 1.9, 4.4) {
  $o = From-Matrix (MatMul (MatMul $M (To-Matrix 0 0 $r)) $FLIPS.X)
  $want = (2*$hEntry - $r) % (2*[Math]::PI); if ($want -lt 0) { $want += 2*[Math]::PI }
  if ([Math]::Abs($o[2] - $want) -gt 1e-6 -or [Math]::Abs($o[0]) -gt 1e-6 -or [Math]::Abs($o[1]) -gt 1e-6) { throw "mirror self-test failed for r=$r : got $($o -join ',') want 0,0,$want" }
  $rt = From-Matrix (To-Matrix 0.4 -0.7 $r); if ([Math]::Abs($rt[0]-0.4) -gt 1e-6 -or [Math]::Abs($rt[1]-(2*[Math]::PI-0.7)) -gt 1e-6) { throw 'euler round-trip failed' }
}

$rawBounds = @{}
function Get-Bounds([string]$baseFk) {
  # ObjectBounds of a base record as 6 doubles (min xyz, max xyz), or $null if it has none.
  if ($rawBounds.ContainsKey($baseFk)) { return ,$rawBounds[$baseFk] }
  $v = $null; $rec = $recIndex[$baseFk]
  if ($rec) {
    $b = [regex]::Match((Read-Text $rec.Path), '(?m)^ObjectBounds:\n  First: (-?\d+), (-?\d+), (-?\d+)\n  Second: (-?\d+), (-?\d+), (-?\d+)')
    if ($b.Success) { $v = @(1..6 | ForEach-Object { [double]$b.Groups[$_].Value }) }
  }
  $rawBounds[$baseFk] = $v; ,$v
}
$boundsCache = @{}
function Pick-Flip([string]$baseFk) {
  if ($boundsCache.ContainsKey($baseFk)) { return $boundsCache[$baseFk] }
  $rec = $recIndex[$baseFk]; $res = @{ Flip = 'X'; Asym = $true }
  if ($rec) {
    $t = Read-Text $rec.Path
    $b = [regex]::Match($t, '(?m)^ObjectBounds:\n  First: (-?\d+), (-?\d+), (-?\d+)\n  Second: (-?\d+), (-?\d+), (-?\d+)')
    if ($b.Success) {
      $v = 1..6 | ForEach-Object { [int]$b.Groups[$_].Value }
      $tol = { param($a, $bb) [Math]::Abs($a) -le [Math]::Max(2, 0.03 * $bb) }
      $sx = $v[3]-$v[0]; $sy = $v[4]-$v[1]; $sz = $v[5]-$v[2]
      if     (& $tol ($v[0]+$v[3]) $sx) { $res = @{ Flip = 'X';   Asym = $false } }
      elseif (& $tol ($v[1]+$v[4]) $sy) { $res = @{ Flip = 'Y';   Asym = $false } }
      elseif ((& $tol ($v[0]-$v[1]) $sx) -and (& $tol ($v[3]-$v[4]) $sx)) { $res = @{ Flip = 'XY';  Asym = $false } }
      elseif ((& $tol ($v[0]+$v[4]) $sx) -and (& $tol ($v[3]+$v[1]) $sx)) { $res = @{ Flip = 'XnY'; Asym = $false } }
      elseif (& $tol ($v[2]+$v[5]) $sz) { $res = @{ Flip = 'Z';   Asym = $false } }
    } else { $res = @{ Flip = 'X'; Asym = $false } }   # no bounds (lights, markers): a point, any flip is exact
  }
  $boundsCache[$baseFk] = $res; $res
}

# ---------------------------------------------------------------- arrival points
# Inside: Bethesda's own arrival point for this room's door, stored on its partner 0F7950.
$wrldBase = Read-Text (Join-Path $ref 'Skyrim\Worldspaces\CapitalCityUpperTemple - 07BBD0_Skyrim.esm\RecordData.yaml')
$p = [regex]::Match($wrldBase, '(?s)FormKey: 0F7950:Skyrim\.esm\n(?:(?!\n  - Mutagen).)*?TeleportDestination:\n\s*Door: 03D880:Skyrim\.esm\n\s*Position: ([^,]+), ([^,]+), ([^\n]+)\n\s*Rotation: [^,]+, [^,]+, ([^\n]+)')
if (-not $p.Success) { throw '0F7950 -> 03D880 arrival point not found' }
$inXY = Mirror-Point (D $p.Groups[1].Value) (D $p.Groups[2].Value); $inZ = D $p.Groups[3].Value
$inR = (2*$hEntry - (D $p.Groups[4].Value)) % (2*[Math]::PI); if ($inR -lt 0) { $inR += 2*[Math]::PI }

# Temple side: in front of 12965E (unchanged from the first version; see CLAUDE.md, door pairs).
$doorM = [regex]::Match($wrldBase, '(?s)  - MutagenObjectType: PlacedObject\n    FormKey: 12965E:Skyrim\.esm\n.*?(?=\n  - MutagenObjectType: )')
$door12965E = $doorM.Value + "`n"
if ($door12965E -notmatch 'Position: 279\.54736, -2077\.897, 8824\.036' -or $door12965E -notmatch 'Rotation: 0, 0, 2\.577993' -or $door12965E -match 'TeleportDestination') { throw '12965E changed shape' }
$outR = (2.577993 + 3 * [Math]::PI / 2) % (2 * [Math]::PI)
$outX = 279.54736 + 55 * [Math]::Sin($outR); $outY = -2077.897 + 55 * [Math]::Cos($outR)
$cellarT = Read-Text (Join-Path $ref 'Skyrim\Cells\2\7\SuntempleEmporiumCellar - 0AECC4_Skyrim.esm\RecordData.yaml')
$bz = [regex]::Match($cellarT, '(?s)FormKey: 14DBF9:Skyrim\.esm\n(?:(?!\n- Mutagen).)*?TeleportDestination:\n\s*Door: 12965B:Skyrim\.esm\n\s*Position: [^,]+, [^,]+, ([^\n]+)')
$outZ = D $bz.Groups[1].Value
if ($outZ -lt 8600 -or $outZ -gt 8824) { throw "temple arrival z $outZ is not on the temple floor" }

# ---------------------------------------------------------------- write the refs
$next = 0x802; $exitFk = Fk 0x801
$persist = New-Object Text.StringBuilder; $temp = New-Object Text.StringBuilder
$stats = @{ Kept = 0; Dropped = 0; Tilted = 0 }; $asym = @{}; $dropped = @{}
$boxPairs = New-Object System.Collections.ArrayList
$keptByName = 0; $keptClutter = 0; $retired = 0
$ordered = @($doorRef) + @($all | Where-Object { $_ -ne $doorRef })
foreach ($r in $ordered) {
  $srcRef = $r
  $baseFk = [regex]::Match($r, '(?m)^  Base: (.+)$').Groups[1].Value
  $name = if ($recIndex[$baseFk]) { $recIndex[$baseFk].Name } else { "?/$baseFk" }
  $srcFk = [regex]::Match($r, '(?m)^  FormKey: (.+)$').Groups[1].Value
  if ($RETIRED_REFS.ContainsKey($srcFk)) {
    $rt = $RETIRED_REFS[$srcFk]
    if ($name -ne "Statics/$($rt.Base)") { throw "retired ref $srcFk is $name, expected $($rt.Base)" }
    if ($next -ne $rt.Was) { throw ('retired ref {0} would have been {1:X3}, not {2:X3}: the sequence before it changed' -f $srcFk, $next, $rt.Was) }
    $next++; $retired++; continue
  }
  $byName = $KEEP_REFS.ContainsKey($srcFk)
  $isClutter = $CLUTTER_REFS.ContainsKey($srcFk)
  if ($byName) {
    if ($name -ne "Statics/$($KEEP_REFS[$srcFk])") { throw "kept-by-name ref $srcFk is $name, expected $($KEEP_REFS[$srcFk])" }
    $keptByName++
  }
  elseif ($isClutter) { if ($name -ne $CLUTTER_REFS[$srcFk]) { throw "clutter ref $srcFk is $name, expected $($CLUTTER_REFS[$srcFk])" }; $keptClutter++ }
  elseif ($name -notmatch $KEEP) { $stats.Dropped++; $dropped[$name]++; continue }
  if ($r -match '(?m)^  (VirtualMachineAdapter|LinkedReferences|EnableParent|LocationReference|ActivateParents):' ) { throw "kept ref $baseFk ($name) carries $($matches[1])" }
  $isDoor = ($r -eq $doorRef)
  $fk = if ($isDoor) { $exitFk } else { Fk $next }; if (-not $isDoor) { $next++ }
  $r = [regex]::Replace($r, '(?m)^  FormKey: .+$', "  FormKey: $fk")
  $r = [regex]::Replace($r, '(?m)^  (EditorID|Version2): .+\n', '')
  $pm = [regex]::Match($r, '(?m)^  Placement:\n    Position: ([^,]+), ([^,]+), ([^\n]+)\n(?:    Rotation: ([^,]+), ([^,]+), ([^\n]+)\n)?')
  if (-not $pm.Success) { throw "no placement on $fk" }
  $xy = Mirror-Point (D $pm.Groups[1].Value) (D $pm.Groups[2].Value)
  $rx = 0.0; $ry = 0.0; $rz = 0.0
  if ($pm.Groups[4].Success) { $rx = D $pm.Groups[4].Value; $ry = D $pm.Groups[5].Value; $rz = D $pm.Groups[6].Value }
  if ([Math]::Abs($rx) -gt 1e-3 -or [Math]::Abs($ry) -gt 1e-3) { $stats.Tilted++ }
  if ($isDoor) { $rot = @($rx, $ry, $rz) }   # on the mirror plane: the door stays exactly where it is
  else {
    $pf = if ($isClutter) { @{ Flip = 'X'; Asym = $false } } else { Pick-Flip $baseFk }; if ($pf.Asym) { $asym[$name]++ }
    $rot = From-Matrix (MatMul (MatMul $M (To-Matrix $rx $ry $rz)) $FLIPS[$pf.Flip])
  }
  $place = "  Placement:`n    Position: $(F $xy[0]), $(F $xy[1]), $($pm.Groups[3].Value)`n    Rotation: $(F $rot[0]), $(F $rot[1]), $(F $rot[2])`n"
  $r = $r.Remove($pm.Index, $pm.Length).Insert($pm.Index, $place)
  if ($isDoor) {
    $r = [regex]::Replace($r, '(?ms)^  TeleportDestination:\n(?:    [^\n]*\n)+', '')
    $r = [regex]::Replace($r, '(?ms)^  NavigationDoorLink:\n(?:    [^\n]*\n)+', '')
    $tp = "  TeleportDestination:`n    Door: 12965E:Skyrim.esm`n    Position: $(F $outX), $(F $outY), $(F $outZ)`n    Rotation: 0, 0, $(F $outR)`n"
    $r = $r -replace '(?m)^(  Placement:)', ($tp + '$1')
    if ($r -match 'NavigationDoorLink|0F7950' -or $r -notmatch 'Door: 12965E') { throw 'exit door rewrite failed' }
  }
  $isPersistent = $r -match '(?m)^  - 0x400$'
  if ($isPersistent) { [void]$persist.Append($r) } else { [void]$temp.Append($r) }
  if (-not $isDoor -and -not $isClutter) { [void]$boxPairs.Add(@{ Fk = $fk; Src = $srcRef; Name = $name; Bounds = (Get-Bounds $baseFk) }) }
  $stats.Kept++
}
if ($next - 1 -gt 0x93E) { throw 'the room overflowed 801-93E (93F is its navmesh, 940.. the dressing refs)' }
if ($keptClutter -ne $CLUTTER_REFS.Count) { throw "kept $keptClutter of the $($CLUTTER_REFS.Count) refs named in CLUTTER_REFS - one moved or vanished" }
if ($retired -ne $RETIRED_REFS.Count) { throw "met $retired of the $($RETIRED_REFS.Count) retired refs" }
if ($keptByName -ne $KEEP_REFS.Count) { throw "kept $keptByName of the $($KEEP_REFS.Count) refs named in KEEP_REFS - one moved or vanished" }
if ($stats.Kept -lt 250) { throw "only $($stats.Kept) structural refs kept - the KEEP list is probably wrong" }

$cell = $header + "Persistent:`n" + $persist.ToString() + "Temporary:`n" + $temp.ToString()
$cellDir = Join-Path $tree "Cells\8\4\_SFL_SunwrightWorkshop - 000800_$ESP"
Write-Text (Join-Path $cellDir 'RecordData.yaml') $cell

# ---------------------------------------------------------------- the temple door (WRLD override)
$fsW = Read-Text (Join-Path $ref 'EnderalFS\Worldspaces\CapitalCityUpperTemple - 07BBD0_Skyrim.esm\RecordData.yaml')
$cut = $fsW.IndexOf("`n  Persistent:`n")
if ($cut -lt 0 -or $fsW.Substring(0, $cut) -notmatch 'TopCell:\n  FormKey: 07BBD1:Skyrim\.esm' -or $fsW -match '12965E') { throw 'FS WRLD layout changed' }
$tpIn = "    TeleportDestination:`n      Door: $exitFk`n      Position: $(F $inXY[0]), $(F $inXY[1]), $(F $inZ)`n      Rotation: 0, 0, $(F $inR)`n"
$newDoor = $door12965E -replace '(?m)^    Lock:\n(      .*\n)+', ''
$newDoor = $newDoor -replace '(?m)^(    Scale: )', ($tpIn + '$1')
if ($newDoor -match 'Lock:' -or $newDoor -notmatch [regex]::Escape("Door: $exitFk")) { throw '12965E rewrite failed' }
# The other two sealed doors. The temple's single wall mesh (_00E_Ark_Temple_Base 0984CC) has
# open doorways behind them, so removing a door shows the void (tried on both and reverted,
# 2026-12-01). Then, at the user's explicit request:
#   * 12965F is DISABLED, and 04-temple-doorway.ps1 leans planks over the opening.
#   * 12965D opens onto a very small, narrow, empty room (user, 2026-12-01). The room itself is
#     built by 05-closet-cell.ps1, which checks that the link written here matches its door.
# Initially Disabled rather than deleted, because both are in MQ17_SC09_DoorsFRMLST and the purge
# calls BlockActivation on every entry, which is harmless on a disabled ref.
$CLOSET_DOOR = Fk 0xD41; $CLOSET_ARRIVE = '-1416, -1998, -8'; $CLOSET_FACING = [Math]::PI     # must match 05-closet-cell.ps1
$cm = [regex]::Match($wrldBase, '(?s)  - MutagenObjectType: PlacedObject\n    FormKey: 12965D:Skyrim\.esm\n.*?(?=\n  - MutagenObjectType: )')
if (-not $cm.Success) { throw '12965D not found in the base WRLD' }
$closetDoor = $cm.Value + "`n"
if ($closetDoor -notmatch 'Base: 0368CE:Skyrim\.esm' -or $closetDoor -notmatch 'Position: 372\.8541, -2457\.624, 8824\.302' -or $closetDoor -notmatch 'Rotation: 0, 0, 3\.3633914' -or $closetDoor -match 'TeleportDestination|EnableParent') { throw '12965D changed shape' }
if ($fsW -match 'FormKey: 12965D:') { throw 'FS now overrides 12965D - build from its copy' }
$closetDoor = $closetDoor -replace '(?m)^    Lock:\n(      .*\n)+', ''
$closetDoor = $closetDoor -replace '(?m)^(    Scale: )', ("    TeleportDestination:`n      Door: $CLOSET_DOOR`n      Position: $CLOSET_ARRIVE`n      Rotation: 0, 0, $(F $CLOSET_FACING)`n" + '$1')
if ($closetDoor -match 'Lock:' -or $closetDoor -notmatch [regex]::Escape("Door: $CLOSET_DOOR")) { throw '12965D rewrite failed' }
$disabled = New-Object Text.StringBuilder
foreach ($id in @('12965F')) {
  $dm = [regex]::Match($wrldBase, "(?s)  - MutagenObjectType: PlacedObject\n    FormKey: ${id}:Skyrim\.esm\n.*?(?=\n  - MutagenObjectType: )")
  if (-not $dm.Success) { throw "$id not found in the base WRLD" }
  $d = $dm.Value + "`n"
  if ($d -notmatch 'Base: 0368CE:Skyrim\.esm' -or $d -match 'TeleportDestination|InitiallyDisabled|EnableParent|MajorFlags:') { throw "$id changed shape" }
  if ($fsW -match "FormKey: ${id}:") { throw "FS now overrides $id - build from its copy" }
  $raw = [int]([regex]::Match($d, '(?m)^    MajorRecordFlagsRaw: (\d+)$').Groups[1].Value)
  if (($raw -band 0x400) -eq 0) { throw "$id is not persistent" }
  $d = $d -replace '(?m)^    MajorRecordFlagsRaw: \d+$', "    MajorRecordFlagsRaw: $($raw -bor 0x800)"
  $d = $d -replace '(?m)^(    - 0x400\n)', "`$1    - InitiallyDisabled`n"
  $d = $d.TrimEnd("`n") + "`n    MajorFlags:`n    - Persistent`n    - InitiallyDisabled`n"
  if (([regex]::Matches($d, 'InitiallyDisabled')).Count -ne 2) { throw "$id disable rewrite failed" }
  [void]$disabled.Append($d)
}
Write-Text (Join-Path $tree 'Worldspaces\CapitalCityUpperTemple - 07BBD0_Skyrim.esm\RecordData.yaml') ($fsW.Substring(0, $cut + 1) + "  Persistent:`n" + $newDoor + $closetDoor + $disabled.ToString())

# ---------------------------------------------------------------- regression check: the loft-edge fascias
# Every SMDACeiCon01 (06C96A) must still close the band between the loft floor's underside (216)
# and its top (248), as in the warehouse. This is what the first draft's wrong Euler order broke.
$fasciaBounds = @(-128.0, 127.0, 255.0, 128.0, 160.0, 256.0)
$nFascia = 0
foreach ($m in [regex]::Matches($cell, '(?ms)^  Base: 06C96A:Skyrim\.esm\n(?:(?!^- Mutagen).)*?Placement:\n    Position: ([^,]+), ([^,]+), ([^\n]+)\n    Rotation: ([^,]+), ([^,]+), ([^\n]+)\n')) {
  $P = @((D $m.Groups[1].Value), (D $m.Groups[2].Value), (D $m.Groups[3].Value))
  $R = To-Matrix (D $m.Groups[4].Value) (D $m.Groups[5].Value) (D $m.Groups[6].Value)
  $zs = foreach ($cx in $fasciaBounds[0], $fasciaBounds[3]) { foreach ($cy in $fasciaBounds[1], $fasciaBounds[4]) { foreach ($cz in $fasciaBounds[2], $fasciaBounds[5]) { $P[2] + $R[2][0]*$cx + $R[2][1]*$cy + $R[2][2]*$cz } } }
  $lo = ($zs | Measure-Object -Minimum).Minimum; $hi = ($zs | Measure-Object -Maximum).Maximum
  if ($lo -lt 214 -or $hi -gt 251) { throw "fascia at $($P -join ',') spans z $lo..$hi - not the loft-edge band 216..249" }
  $nFascia++
}
if ($nFascia -ne 6) { throw "expected the warehouse's 6 loft-edge fascias, found $nFascia" }
# ---------------------------------------------------------------- invariant: every piece is the mirror image of its original
# For each kept ref with known bounds, the output's world-space box must equal the mirror of the
# source ref's world-space box (same Euler convention for both). This is the whole-room form of the
# fascia check, so it covers the stair risers and anything else that is tilted.
function World-Box($P, $A, $bb) {
  $R = To-Matrix $A[0] $A[1] $A[2]; $mn = @(1e9,1e9,1e9); $mx = @(-1e9,-1e9,-1e9)
  foreach ($cx in $bb[0],$bb[3]) { foreach ($cy in $bb[1],$bb[4]) { foreach ($cz in $bb[2],$bb[5]) {
    for ($i=0; $i -lt 3; $i++) { $w = $P[$i] + $R[$i][0]*$cx + $R[$i][1]*$cy + $R[$i][2]*$cz; if ($w -lt $mn[$i]) { $mn[$i] = $w }; if ($w -gt $mx[$i]) { $mx[$i] = $w } } } } }
  @($mn[0], $mn[1], $mn[2], $mx[0], $mx[1], $mx[2])
}
function Read-Place([string]$r) {
  $m = [regex]::Match($r, '(?m)^  Placement:\n    Position: ([^,]+), ([^,]+), ([^\n]+)\n(?:    Rotation: ([^,]+), ([^,]+), ([^\n]+)\n)?')
  $A = if ($m.Groups[4].Success) { @((D $m.Groups[4].Value), (D $m.Groups[5].Value), (D $m.Groups[6].Value)) } else { @(0.0, 0.0, 0.0) }
  @{ P = @((D $m.Groups[1].Value), (D $m.Groups[2].Value), (D $m.Groups[3].Value)); A = $A }
}
$outRefs = @{}; foreach ($r in (Split-Refs $cell)) { $outRefs[[regex]::Match($r, '(?m)^  FormKey: (.+)$').Groups[1].Value] = $r }
$checked = 0; $worst = 0.0
foreach ($pair in $boxPairs) {
  $bb = $pair.Bounds; if (-not $bb) { continue }
  # A ref with a Primitive (collision markers) has its own centred box; its base bounds mean nothing.
  if ($pair.Src -match '(?m)^  Primitive:') { continue }
  $s = Read-Place $pair.Src; $o = Read-Place $outRefs[$pair.Fk]
  $sb = World-Box $s.P $s.A $bb; $ob = World-Box $o.P $o.A $bb
  # mirror the source box across y = $oY (the plane runs along x)
  $want = @($sb[0], (2*$oY - $sb[4]), $sb[2], $sb[3], (2*$oY - $sb[1]), $sb[5])
  for ($i=0; $i -lt 6; $i++) { $d = [Math]::Abs($want[$i] - $ob[$i]); if ($d -gt $worst) { $worst = $d }; if ($d -gt 2.5) { throw "$($pair.Fk) ($($pair.Name)) is not the mirror of its original: box $($ob -join ',') vs $($want -join ',')" } }
  $checked++
}
if ([Math]::Abs($nY) -lt 0.999) { throw 'the box invariant assumes the mirror plane runs along x' }
if ($checked -lt 200) { throw "box invariant only covered $checked refs" }

"kept $($stats.Kept) refs, $keptClutter of them the warehouse's own dressing (000801-$('{0:X6}' -f ($next-1))), dropped $($stats.Dropped) clutter refs, $($stats.Tilted) tilted"
"exit door $exitFk -> temple ($(F $outX), $(F $outY), $(F $outZ)); 12965E -> workshop ($(F $inXY[0]), $(F $inXY[1]), $(F $inZ)) facing $(F $inR)"
"loft-edge fascias: all $nFascia in the 216..249 band; mirror-image box invariant holds for $checked refs (worst deviation $([Math]::Round($worst,3)) units)"
if ($ReportFlips) {
  $boundsCache.GetEnumerator() | ForEach-Object { [pscustomobject]@{ Base = ($recIndex[$_.Key].Name -replace '^\w+/', ''); Flip = $_.Value.Flip } } |
    Group-Object Flip | Sort-Object Name | ForEach-Object { "flip $($_.Name): " + (($_.Group.Base | Sort-Object) -join ', ') }
}
if ($asym.Count) { "ASYMMETRIC pieces (mirrored as rotations; check them in the CK):"; $asym.GetEnumerator() | Sort-Object Name | ForEach-Object { "  $($_.Value)x $($_.Name)" } }
