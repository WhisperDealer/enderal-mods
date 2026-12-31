#requires -Version 5.1
<#
.SYNOPSIS
  Dress Magister Adrian Sunwright's workshop (WD-116): shelves, books, tables, an enchanting
  table and storage. Run after 01-workshop-cell.ps1 and 02-sunwright-npc.ps1.

.DESCRIPTION
  NOTHING HERE IS INVENTED FURNITURE. Each dressed piece is either
    * a CLUSTER lifted from a room SureAI dressed: an anchor (a table, a shelf) plus everything
      standing on it and, for tables, its chairs. The cluster is moved rigidly (turned about
      the vertical, then translated), so every book and inkwell keeps its exact place relative
      to the surface it rests on; or
    * a SINGLE floor-standing piece (bookshelf, wardrobe, barrel, rug) placed on the floor.
  Donor rooms: `SuntempleAlchemy 0BCB8D` (Torius's shop) and `SuntempleChronikumBasement 0EB581`.

  WHICH WAY FURNITURE FACES [verified 2026-12-01, from how SureAI backed 80-odd pieces against
  walls in those two rooms]: Noble* and Orc* shelves, desks, cupboards, wardrobes and lecterns
  have their BACK at local +y. A ref with heading h has local +y along (sin h, cos h), so h is
  the direction of the wall the piece backs onto. Exceptions, each seen in game or read off a
  donor: the hutch desk `0F8382` backs onto local -y; a bed's HEAD is at local -y; and a crafting
  bench's origin is its user's standing spot, with the table behind it at local +y.

  THE THREE AREAS (user, 2026-12-01): the WORKSHOP is the west hall by the stairs (enchanter,
  alchemy lab, library); the BEDROOM is the north half of the east hall, gated off from the
  workshop; Adrian WORKS in the south half of the east hall, the only way into the bedroom.

  THE ROOM (mirrored warehouse, ground floor at z = -8):
    * west hall, stone floor: x -2624..-1936, y -2064..-976. The loft covers its north strip and
      north-west corner; the stairs run down the west wall and along the south wall.
    * east hall, wood floor: x -1776..-1296, y -2030..-976, behind a row of pillars.
    * two niches east of that: y -1752..-1576 and y -2040..-1864 (Adrian stands in the second).
    * a small alcove off the south-east corner: x -1504..-1328, y -2288..-2112.

  CHECKED: every anchor and single is tested against the room's walls, columns, stairs and
  braces, and against each other. An overlap fails the run.

  IDs: 000940.. (01 keeps the room itself below that and fails if it grows past 00093F). Idempotent: any ref already in the
  dressing range is removed first.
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
$FIRST = 0x940; $LAST = 0x9DF      # 9E0-9FF belong to 04-temple-doorway.ps1
$FLOOR = -8.0
$PI = [Math]::PI
$N = 0.0; $E = $PI / 2; $S = $PI; $W = 3 * $PI / 2      # the wall a piece backs onto

function Read-Text([string]$p) { if (-not (Test-Path -LiteralPath $p)) { throw "missing: $p" }; ([IO.File]::ReadAllText($p)) -replace "`r`n", "`n" }
function Fk([int]$n) { '{0:X6}:{1}' -f $n, $ESP }
function F([double]$v) { if ([Math]::Abs($v) -lt 1e-7) { $v = 0 }; $v.ToString('0.######', $inv) }
function D([string]$s) { [double]::Parse($s.Trim(), $inv) }

# ---------------------------------------------------------------- rotation maths (same convention as 01)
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
function Turn([double]$dx, [double]$dy, [double]$t) { @(($dx*[Math]::Cos($t) + $dy*[Math]::Sin($t)), (-$dx*[Math]::Sin($t) + $dy*[Math]::Cos($t))) }   # turn a vector clockwise by t
function World-Box($P, $A, $bb, [double]$sc) {
  $R = To-Matrix $A[0] $A[1] $A[2]; $mn = @(1e9,1e9,1e9); $mx = @(-1e9,-1e9,-1e9)
  foreach ($cx in $bb[0],$bb[3]) { foreach ($cy in $bb[1],$bb[4]) { foreach ($cz in $bb[2],$bb[5]) {
    for ($i=0; $i -lt 3; $i++) { $w = $P[$i] + $sc*($R[$i][0]*$cx + $R[$i][1]*$cy + $R[$i][2]*$cz); if ($w -lt $mn[$i]) { $mn[$i] = $w }; if ($w -gt $mx[$i]) { $mx[$i] = $w } } } } }
  @($mn[0], $mn[1], $mn[2], $mx[0], $mx[1], $mx[2])
}

# ---------------------------------------------------------------- base record index (name + bounds)
$recIndex = @{}
foreach ($root in 'Skyrim', 'EnderalFS') {
  Get-ChildItem (Join-Path $ref $root) -Directory | Where-Object { $_.Name -notin 'Cells','Worldspaces','DialogTopics','Quests','NavigationMeshInfoMaps' } | ForEach-Object {
    $g = $_.Name
    Get-ChildItem $_.FullName -Filter *.yaml | ForEach-Object { if ($_.BaseName -match '^(.+) - ([0-9A-F]{6})_(.+)$') { $recIndex["$($matches[2]):$($matches[3])"] = @{ Name = "$g/$($matches[1])"; Path = $_.FullName } } }
  }
}
$boundsCache = @{}
function Get-Bounds([string]$baseFk) {
  if ($boundsCache.ContainsKey($baseFk)) { return ,$boundsCache[$baseFk] }
  $v = $null; $rec = $recIndex[$baseFk]
  if ($rec) { $b = [regex]::Match((Read-Text $rec.Path), '(?m)^ObjectBounds:\n  First: (-?\d+), (-?\d+), (-?\d+)\n  Second: (-?\d+), (-?\d+), (-?\d+)'); if ($b.Success) { $v = @(1..6 | ForEach-Object { [double]$b.Groups[$_].Value }) } }
  $boundsCache[$baseFk] = $v; ,$v
}
function Name-Of([string]$baseFk) { if ($recIndex[$baseFk]) { $recIndex[$baseFk].Name } else { "?/$baseFk" } }

# ---------------------------------------------------------------- reading placed refs
function Parse-Refs([string]$text) {
  foreach ($r in ([regex]::Split($text, '(?m)^(?=- MutagenObjectType: )') | Where-Object { $_ -match '^- MutagenObjectType: Placed' })) {
    $m = [regex]::Match($r, '(?m)^  Placement:\n    Position: ([^,]+), ([^,]+), ([^\n]+)\n(?:    Rotation: ([^,]+), ([^,]+), ([^\n]+)\n)?')
    if (-not $m.Success) { continue }
    $A = if ($m.Groups[4].Success) { @((D $m.Groups[4].Value), (D $m.Groups[5].Value), (D $m.Groups[6].Value)) } else { @(0.0, 0.0, 0.0) }
    $sc = 1.0; $sm = [regex]::Match($r, '(?m)^  Scale: (.+)$'); if ($sm.Success) { $sc = D $sm.Groups[1].Value }
    $raw = 0; $fm = [regex]::Match($r, '(?m)^  MajorRecordFlagsRaw: (\d+)$'); if ($fm.Success) { $raw = [long]$fm.Groups[1].Value }
    [pscustomobject]@{
      Fk = [regex]::Match($r, '(?m)^  FormKey: (.+)$').Groups[1].Value
      Base = [regex]::Match($r, '(?m)^  Base: (.+)$').Groups[1].Value
      P = @((D $m.Groups[1].Value), (D $m.Groups[2].Value), (D $m.Groups[3].Value)); A = $A; S = $sc; Raw = $raw
    }
  }
}
$DONORS = @{
  Alchemy   = Parse-Refs (Read-Text (Join-Path $ref 'Skyrim\Cells\5\0\SuntempleAlchemy - 0BCB8D_Skyrim.esm\RecordData.yaml'))
  Chronicum = Parse-Refs (Read-Text (Join-Path $ref 'Skyrim\Cells\9\6\SuntempleChronikumBasement - 0EB581_Skyrim.esm\RecordData.yaml'))
}

# ---------------------------------------------------------------- the layout
# Members of a cluster are never structure, markers, lights or actors.
$NOT_CLUTTER = '^(Statics/(S(Md|MD|Lg|LG|Sm|SM)[A-Z]\w*|_00E_Ark_Temple\w*|WRInt\w*|BlackPlane\d+|CollisionMarker|PlaneMarker|\w*Marker\w*|SBannerlTall01|_00E_Alchemy_IngredientPoster\d+)|Lights/.+|MoveableStatics/.+|Npcs/.+|IdleMarkers/.+|Activators/.+|TextureSets/.+|Doors/.+)$'

# Clusters. Anchor = donor ref. X/Y = where the anchor's origin goes; H = its new heading.
#   Chairs  radius within which chairs/benches at the anchor's floor level join the cluster
#   Only    if set, the ONLY members taken (donor refs)
#   Swap    donor ref -> a different base record
$CLUSTERS = @(
  # ============ THE WORKSHOP: the west hall, by and under the stairs ============
  # -- the library: three bookcases in the north wall's bays (between its pilasters)
  @{ Donor='Chronicum'; Anchor='0EB807'; Is='OrcShelf01';       X=-2408; Y=-990;  H=$N }
  @{ Donor='Chronicum'; Anchor='0EB7F9'; Is='OrcShelf01';       X=-2200; Y=-990;  H=$N }
  @{ Donor='Chronicum'; Anchor='0EB808'; Is='OrcShelf01';       X=-2000; Y=-990;  H=$N }
  # -- against the side of the upper stair flight, where the enchanter stood until 2026-12-30: a writing desk with its hutch. THIS desk backs onto local -y
  #    (its hutch is on that side), so its heading points into the room. [seen in game]
  @{ Donor='Chronicum'; Anchor='0F8382'; Is='NobleDesk02';      X=-2372; Y=-1768; H=$E }
  # -- open floor: the reading table. Its Mentalism primer becomes the Light Magic one.
  @{ Donor='Chronicum'; Anchor='0EB804'; Is='CommonTable01';    X=-2170; Y=-1560; H=$N; Chairs=110
     Swap=@{ '0F8354'='0672AC:Skyrim.esm' }
     # the middle of the tabletop is cleared for the miniature Sunfire ($MINI below)
     Clear=@{ X=-2183; Y=-1560; HX=41; HY=60 } }
  # -- west wall, beside the alchemy lab: a shelf of reagent jars
  @{ Donor='Alchemy';   Anchor='0BD920'; Is='NobleShelf02';     X=-2613; Y=-1625; H=$W }
  # ============ THE BEDROOM: the north half of the east hall ============
  @{ Donor='Chronicum'; Anchor='0F837B'; Is='NobleShelf04';     X=-1307; Y=-1420; H=$E }
  # ============ WHERE ADRIAN WORKS: the south half of the east hall and his niche ============
  # -- ONE table: his work table (notes, quill, a soul gem shard), its chair on the east side
  #    so whoever sits there faces the hall. A bookcase between the south wall's columns.
  @{ Donor='Alchemy';   Anchor='0BD7A9'; Is='NobleTableLong04'; X=-1460; Y=-1690; H=$E; Chairs=110 }
  @{ Donor='Chronicum'; Anchor='0EB7E9'; Is='OrcShelf01';       X=-1704; Y=-2022; H=$S }
  # -- his niche: a lectern with an open book in front of him, two bookshelves behind
  @{ Donor='Alchemy';   Anchor='0BD8DE'; Is='NobleLectern01';   X=-1225; Y=-1933; H=$W; Only=@('0BD8DF') }
  @{ Donor='Alchemy';   Anchor='0BD91A'; Is='NobleShelf02';     X=-1099; Y=-1909; H=$E }
  @{ Donor='Alchemy';   Anchor='0BD91B'; Is='NobleShelf02';     X=-1099; Y=-1995; H=$E }
)
# Singles. Base = the record placed; Z defaults to the floor.
#   Flat    no overlap check: rugs, things standing ON furniture, things hung on a wall
#   Up      height of the piece's underside above the floor (a tabletop is 63)
#   Panel   an upright ImpJailTop01 grate; X/Y is the CENTRE of the grate, H the way it faces
$SINGLES = @(
  # ============ THE WORKSHOP ============
  # -- the arcane enchanter in the corner under the entrance door (swapped with the writing desk 2026-12-30), and the alchemy lab
  #    on the west wall. A crafting bench's ORIGIN IS WHERE ITS USER STANDS: the table lies
  #    behind it at local +y (out to 160 for the enchanter, 123 for the alchemy bench), so the
  #    origin goes that far out from the wall and the heading is the wall's direction.
  @{ Base='0BAD0D:Skyrim.esm'; Is='Furniture/CraftingEnchantingWorkbench';  X=-2468; Y=-1075; H=$W }
  @{ Base='0BAD0C:Skyrim.esm'; Is='Furniture/CraftingAlchemyWorkbench';     X=-2507; Y=-1470; H=$W }
  # -- more of the library: a full bookshelf on the west wall (a container that rolls its own books)
  @{ Base='147157:Skyrim.esm'; Is='Containers/_00E_BookShelf';              X=-2605; Y=-1256; H=$W }
  @{ Base='0B7E3E:Skyrim.esm'; Is='Statics/Rug09';                          X=-2170; Y=-1560; H=$E; Flat=$true }
  # -- two barrels in the side store (they stood behind Adrian at the enchanter and boxed him in), one at the stair's foot
  @{ Base='07BB9F:Skyrim.esm'; Is='Statics/_00E_Barrel03Static';            X=-1278; Y=-1616; H=0 }
  @{ Base='10C0E3:Skyrim.esm'; Is='Statics/Barrel02Static';                 X=-1212; Y=-1670; H=0 }
  @{ Base='07BB9F:Skyrim.esm'; Is='Statics/_00E_Barrel03Static';            X=-2148; Y=-2044; H=0 }
  # -- THE SUNFIRE RESEARCH. Enderal's Pyrean relics are the "... of an Ancient Nation" items
  #    (the NQ19 "Pyrean Urn" is the same urn model), and the Sunfire cell (Vyn 14,9) is built
  #    from `_00E_CrystalGreen_01/_04`, so a small green crystal is a piece of the Sunfire.
  #    Research table 1, on the south wall: urn, amphora, the open book on the Pyreans, a crystal
  @{ Base='0C4D58:Skyrim.esm'; Is='Statics/NobleTableThin01';               X=-2004; Y=-2061; H=$S }
  @{ Base='025D7C:Skyrim.esm'; Is='MiscItems/DwarvenUrn01';                 X=-2060; Y=-2062; H=0.6; Up=64; Flat=$true }
  @{ Base='025CFE:Skyrim.esm'; Is='MiscItems/DwarvenPot01';                 X=-2022; Y=-2064; H=2.2; Up=64; Flat=$true }
  @{ Base='0CE12D:Skyrim.esm'; Is='Books/_00E_BookPyraeansOpen';            X=-1982; Y=-2060; H=$S;  Up=66; Flat=$true }
  @{ Base='085A56:Skyrim.esm'; Is='Statics/_00E_CrystalGreen_04';           X=-1940; Y=-2062; H=0.9; Up=63.5; Flat=$true; Scale=0.18 }
  #    ... and above it the two maps, hung on the wall: Vyn below, Enderal above
  @{ Base='085A4C:Skyrim.esm'; Is='Statics/_00E_VynWorldMapFramed';         X=-2004; Y=-2076.5; H=$S; Up=91;  Flat=$true; Scale=0.62 }
  @{ Base='143471:Skyrim.esm'; Is='Statics/_00E_EnderalWorldMapFramed';     X=-2004; Y=-2079;   H=$S; Up=182; Flat=$true; Scale=0.62 }
  #    Research table 2, on the open floor: the table map of Enderal, a larger crystal, relics
  @{ Base='024CB9:Skyrim.esm'; Is='Statics/CommonTable01';                  X=-2150; Y=-1300; H=$N }
  @{ Base='15036C:Skyrim.esm'; Is='Statics/_00E_EnderalWorldMapTable';      X=-2180; Y=-1300; H=$S;  Up=63.5; Flat=$true }   # read from the north side (user, 2026-12-01)
  @{ Base='085A56:Skyrim.esm'; Is='Statics/_00E_CrystalGreen_04';           X=-2085; Y=-1300; H=2.4; Up=63.5; Flat=$true; Scale=0.4 }
  @{ Base='025C68:Skyrim.esm'; Is='MiscItems/DwarvenBowl03';                X=-2232; Y=-1268; H=0;   Up=69; Flat=$true }
  @{ Base='0AEBF1:Skyrim.esm'; Is='MiscItems/DwarvenCog';                   X=-2140; Y=-1326; H=1.1; Up=69; Flat=$true }
  #    ... and a Pyrean statue (Ishyian) standing by the pillars
  @{ Base='0EEE93:Skyrim.esm'; Is='Statics/_00E_PyreanIshyian_Statue_HighPoly'; X=-1982; Y=-1232; H=$E }
  # ============ THE BEDROOM ============
  # -- closed off from the workshop: a jail grate in each of its two west arches, and a folding
  #    screen just inside each, so it is entered only from the south, where Adrian works
  @{ Base='040BAE:Skyrim.esm'; Is='Statics/ImpJailTop01';                   X=-1810; Y=-1088; H=$E; Panel=$true }
  @{ Base='040BAE:Skyrim.esm'; Is='Statics/ImpJailTop01';                   X=-1810; Y=-1376; H=$E; Panel=$true }
  @{ Base='0C84BE:Skyrim.esm'; Is='Statics/NobleDivider01';                 X=-1775; Y=-1048; H=$E; Slack=25 }
  @{ Base='0C84BE:Skyrim.esm'; Is='Statics/NobleDivider01';                 X=-1775; Y=-1336; H=$E; Slack=25 }
  # -- a double bed, head to the east wall (a bed's head is at local -y), with a nightstand
  @{ Base='0F50FB:Skyrim.esm'; Is='Furniture/NobleBedDouble02L';            X=-1433; Y=-1101; H=$W }
  @{ Base='0D5AD1:Skyrim.esm'; Is='Statics/NobleEndTable04';                X=-1368; Y=-990;  H=$N }
  # -- a wardrobe on the north wall, a cupboard on the east wall, a rug
  @{ Base='06B303:Skyrim.esm'; Is='Containers/NobleWardrobe01EMPTY';        X=-1704; Y=-975;  H=$N }
  @{ Base='0C4D4E:Skyrim.esm'; Is='Containers/NobleCupboard01EMPTY';        X=-1301; Y=-1335; H=$E }
  @{ Base='0B7E40:Skyrim.esm'; Is='Statics/Rug10';                          X=-1620; Y=-1230; H=$N; Flat=$true }
  # ============ WHERE ADRIAN WORKS ============
  # -- where the second table stood: a rug with the globe of Vyn on a small table, book piles,
  #    and a scroll chest (the fern that stood here was removed at the user's request)
  @{ Base='093D43:Skyrim.esm'; Is='Statics/Rug06';                          X=-1640; Y=-1850; H=$E; Flat=$true; Scale=1.12 }
  @{ Base='0D5AD1:Skyrim.esm'; Is='Statics/NobleEndTable04';                X=-1640; Y=-1850; H=$N }
  @{ Base='086711:Skyrim.esm'; Is='Statics/_00E_VynWorldMapGlobe';          X=-1640; Y=-1850; H=0.6; Up=42; Flat=$true }
  @{ Base='056506:Skyrim.esm'; Is='Containers/_00E_BookStackTower';         X=-1596; Y=-1878; H=0.3 }
  @{ Base='056505:Skyrim.esm'; Is='Containers/_00E_BookStackTowerSmall';    X=-1588; Y=-1842; H=1.9 }
  @{ Base='033CF5:Skyrim.esm'; Is='Statics/_00E_ScrollChest02';             X=-1560; Y=-1992; H=$S }
  # -- the storage niche: wardrobe, cupboard, a barrel
  @{ Base='06B303:Skyrim.esm'; Is='Containers/NobleWardrobe01EMPTY';        X=-1159; Y=-1620; H=$E }
  @{ Base='0C4D4E:Skyrim.esm'; Is='Containers/NobleCupboard01EMPTY';        X=-1157; Y=-1706; H=$E }
  @{ Base='07BB9F:Skyrim.esm'; Is='Statics/_00E_Barrel03Static';            X=-1222; Y=-1612; H=0 }
  # -- the south-east alcove: barrels
  @{ Base='10C0E3:Skyrim.esm'; Is='Statics/Barrel02Static';                 X=-1466; Y=-2252; H=0 }
  @{ Base='07BB9F:Skyrim.esm'; Is='Statics/_00E_Barrel03Static';            X=-1404; Y=-2256; H=0 }
  @{ Base='10C0E3:Skyrim.esm'; Is='Statics/Barrel02Static';                 X=-1362; Y=-2196; H=0 }
)

# ---------------------------------------------------------------- the room, for the overlap check
$cellPath = Join-Path $tree "Cells\8\4\_SFL_SunwrightWorkshop - 000800_$ESP\RecordData.yaml"
$cell = Read-Text $cellPath
# Adrian (A04, from 02) is optional: 02 places him at the enchanter this script places, so after 01
# rebuilds the cell the order is 01, 03, 02, 06, 07, and he is not here yet (2026-12-20).
if ($cell -notmatch '(?m)^Temporary:\n') { throw 'run 01-workshop-cell.ps1 first' }
# drop a previous dressing pass
$kept = New-Object Text.StringBuilder; $removed = 0
$parts = [regex]::Split($cell, '(?m)^(?=- MutagenObjectType: )')
foreach ($part in $parts) {
  $m = [regex]::Match($part, "(?m)^  FormKey: ([0-9A-F]{6}):$([regex]::Escape($ESP))$")
  if ($m.Success) { $id = [Convert]::ToInt32($m.Groups[1].Value, 16); if ($id -ge $FIRST -and $id -le $LAST) { $removed++; continue } }
  [void]$kept.Append($part)
}
$cell = $kept.ToString()
$solid = New-Object System.Collections.ArrayList
foreach ($r in (Parse-Refs $cell)) {
  $nm = Name-Of $r.Base
  if ($nm -notmatch '^Statics/(S(Md|MD|Lg|LG)\w*(Wal|Col)\w*|SMdASteps|ImpWoodbeam03)$') { continue }
  $bb = Get-Bounds $r.Base; if (-not $bb) { continue }
  [void]$solid.Add(@{ Name = $nm; Box = (World-Box $r.P $r.A $bb $r.S) })
}
if ($solid.Count -lt 100) { throw "only $($solid.Count) solid pieces found in the room - the overlap check would be blind" }
$adrian = [regex]::Match($cell, '(?s)FormKey: 000A04:.*?Position: ([^,]+), ([^,]+), ([^\n]+)')
$placedBoxes = New-Object System.Collections.ArrayList
if ($adrian.Success) {
  [void]$placedBoxes.Add(@{ What = 'Adrian'; Box = @(((D $adrian.Groups[1].Value) - 18), ((D $adrian.Groups[2].Value) - 18), $FLOOR, ((D $adrian.Groups[1].Value) + 18), ((D $adrian.Groups[2].Value) + 18), 120.0) })
}

function Overlap($a, $b, [double]$slack) {
  ($a[0] + $slack -lt $b[3]) -and ($a[3] - $slack -gt $b[0]) -and ($a[1] + $slack -lt $b[4]) -and ($a[4] - $slack -gt $b[1]) -and ($a[2] + 2 -lt $b[5]) -and ($a[5] - 2 -gt $b[2])
}
$problems = New-Object System.Collections.ArrayList
function Check-Box([string]$what, $box, [double]$slack, [bool]$flat) {
  if (-not $flat) {
    foreach ($s in $solid) { if (Overlap $box $s.Box $slack) { [void]$problems.Add("$what overlaps $($s.Name) at ($([int]$s.Box[0])..$([int]$s.Box[3]), $([int]$s.Box[1])..$([int]$s.Box[4]))") } }
    foreach ($p in $placedBoxes) { if (Overlap $box $p.Box 2) { [void]$problems.Add("$what overlaps $($p.What)") } }
    [void]$placedBoxes.Add(@{ What = $what; Box = $box })
  }
}

# ---------------------------------------------------------------- emit
$next = $FIRST; $out = New-Object Text.StringBuilder; $count = @{ Clusters = 0; Members = 0; Singles = 0 }
# Refs taken out after they were seen in game. The ID stays burnt, so every later ref keeps its
# FormID (the enchanter 00098F and the miniature 9B8-9D2 are referred to by other generators).
#   00095B  the reading table's south chair: Adrian sat down in it on his way to cast (2026-12-03)
$DROPPED = @{ 0x95B = '08B2D4:Skyrim.esm' }
$script:droppedSeen = 0
function Emit([string]$base, $P, $A, [double]$sc, [long]$raw) {
  $script:next++
  if ($script:next - 1 -gt $LAST) { throw 'the dressing overflowed the 940-9DF block' }
  if ($DROPPED.ContainsKey($script:next - 1)) {
    if ($DROPPED[$script:next - 1] -ne $base) { throw ('dropped ref {0:X6} is now {1}, not {2}: the layout shifted' -f ($script:next - 1), $base, $DROPPED[$script:next - 1]) }
    $script:droppedSeen++; return
  }
  $t = "- MutagenObjectType: PlacedObject`n  FormKey: $(Fk ($script:next - 1))`n"
  if ($raw -band 0x20000000) { $t += "  MajorRecordFlagsRaw: 536870912`n  SkyrimMajorRecordFlags:`n  - 0x20000000`n" }   # don't-havok-settle: tilted books stay put
  $t += "  Base: $base`n"
  if ([Math]::Abs($sc - 1) -gt 1e-6) { $t += "  Scale: $(F $sc)`n" }
  $t += "  Placement:`n    Position: $(F $P[0]), $(F $P[1]), $(F $P[2])`n    Rotation: $(F $A[0]), $(F $A[1]), $(F $A[2])`n"
  [void]$out.Append($t)
}

foreach ($c in $CLUSTERS) {
  $rows = $DONORS[$c.Donor]
  $an = @($rows | Where-Object { $_.Fk -eq "$($c.Anchor):Skyrim.esm" })
  if ($an.Count -ne 1) { throw "anchor $($c.Anchor) not found in $($c.Donor)" }
  $an = $an[0]; $anName = Name-Of $an.Base
  if ($anName -notmatch "/$([regex]::Escape($c.Is))$") { throw "anchor $($c.Anchor) is $anName, expected $($c.Is)" }
  if ([Math]::Abs($an.A[0]) -gt 1e-3 -or [Math]::Abs($an.A[1]) -gt 1e-3) { throw "anchor $($c.Anchor) is tilted" }
  $bb = Get-Bounds $an.Base; $wb = World-Box $an.P $an.A $bb $an.S
  $dT = $c.H - $an.A[2]
  $T = @([double]$c.X, [double]$c.Y, ($FLOOR - $bb[2] * $an.S))
  $label = "$($c.Is) at ($($c.X), $($c.Y))"
  Check-Box $label (World-Box $T @(0.0, 0.0, $c.H) $bb $an.S) 5 $false
  Emit $an.Base $T @(0.0, 0.0, ($c.H % (2*$PI))) $an.S 0
  $count.Clusters++
  $chairR = 0.0; if ($c.ContainsKey('Chairs')) { $chairR = [double]$c.Chairs }
  $taken = 0; $cleared = 0
  foreach ($r in $rows) {
    if ($r.Fk -eq $an.Fk) { continue }
    $short = $r.Fk.Substring(0, 6)
    if ($c.ContainsKey('Only')) { if ($c.Only -notcontains $short) { continue } }
    else {
      $nm = Name-Of $r.Base; if ($nm -match $NOT_CLUTTER -or $nm -like '?/*') { continue }
      $on = ($r.P[0] -ge $wb[0]-8 -and $r.P[0] -le $wb[3]+8 -and $r.P[1] -ge $wb[1]-8 -and $r.P[1] -le $wb[4]+8 -and $r.P[2] -ge $wb[2]-2 -and $r.P[2] -le $wb[5]+60)
      $seat = $false
      if ($chairR -gt 0 -and $nm -match '^Furniture/\w*(Chair|Bench)') { $dx = $r.P[0]-$an.P[0]; $dy = $r.P[1]-$an.P[1]; $seat = ([Math]::Sqrt($dx*$dx+$dy*$dy) -lt $chairR -and [Math]::Abs($r.P[2]-$an.P[2]) -lt 20) }
      if (-not ($on -or $seat)) { continue }
    }
    $d = Turn ($r.P[0]-$an.P[0]) ($r.P[1]-$an.P[1]) $dT
    $P = @(($T[0] + $d[0]), ($T[1] + $d[1]), ($T[2] + ($r.P[2] - $an.P[2])))
    $A = From-Matrix (MatMul (Rz (-$dT)) (To-Matrix $r.A[0] $r.A[1] $r.A[2]))
    if ($c.ContainsKey('Clear') -and $P[2] -gt $T[2] + 30 -and [Math]::Abs($P[0] - $c.Clear.X) -lt $c.Clear.HX -and [Math]::Abs($P[1] - $c.Clear.Y) -lt $c.Clear.HY) { $cleared++; continue }
    $base = $r.Base; if ($c.ContainsKey('Swap') -and $c.Swap.ContainsKey($short)) { $base = $c.Swap[$short]; if (-not $recIndex[$base]) { throw "swap target $base does not exist" } }
    Emit $base $P $A $r.S $r.Raw
    $taken++; $count.Members++
  }
  if ($c.ContainsKey('Only') -and $taken -ne $c.Only.Count) { throw "${label}: took $taken of $($c.Only.Count) named members" }
  if ($c.ContainsKey('Swap') -and -not ($out.ToString() -match [regex]::Escape(@($c.Swap.Values)[0]))) { throw "${label}: swap did not land" }
  if ($c.ContainsKey('Clear')) { if ($cleared -eq 0) { throw "${label}: Clear removed nothing" }; "${label}: cleared $cleared items for the miniature" }
  if (-not $c.ContainsKey('Only') -and $taken -eq 0) { throw "${label}: an empty cluster - the donor moved" }
}
foreach ($s in $SINGLES) {
  if ((Name-Of $s.Base) -ne $s.Is) { throw "$($s.Base) is $(Name-Of $s.Base), expected $($s.Is)" }
  $bb = Get-Bounds $s.Base; if (-not $bb) { throw "$($s.Is) has no bounds" }
  $sc = 1.0; if ($s.ContainsKey('Scale')) { $sc = [double]$s.Scale }
  if ($s.ContainsKey('Panel')) {
    # ImpJailTop01 is a flat grate lying 246 above its origin. Tipped up by rx = pi/2 it stands as
    # a gate (this is how the warehouse uses it). Put its CENTRE at (X, Y), feet on the floor.
    $ctr = @((($bb[0]+$bb[3])/2), (($bb[1]+$bb[4])/2), (($bb[2]+$bb[5])/2))
    $R = MatMul (Rz (-[double]$s.H)) (To-Matrix ($PI/2) 0 0)
    $C = @([double]$s.X, [double]$s.Y, ($FLOOR + ($bb[4]-$bb[1])/2))
    $P = @(0.0, 0.0, 0.0); for ($i=0; $i -lt 3; $i++) { $P[$i] = $C[$i] - ($R[$i][0]*$ctr[0] + $R[$i][1]*$ctr[1] + $R[$i][2]*$ctr[2]) }
    $A = From-Matrix $R
    $pb = World-Box $P $A $bb 1
    if ([Math]::Abs($pb[2] - $FLOOR) -gt 3 -or ($pb[5] - $pb[2]) -lt 200 -or ($pb[3] - $pb[0]) -gt 10) { throw "$($s.Is) at ($($s.X), $($s.Y)) does not stand as a gate across the arch: box $(($pb | ForEach-Object { [int]$_ }) -join ',')" }
    Emit $s.Base $P $A 1 0
    $count.Singles++
    continue
  }
  $flat = $s.ContainsKey('Flat')
  $bench = $s.Is -match 'Workbench'
  $zOff = if ($bench) { 0.0 } elseif ($s.ContainsKey('Up')) { [double]$s.Up - $bb[2] * $sc } elseif ($flat) { 0.0 } else { -$bb[2] * $sc }
  $P = @([double]$s.X, [double]$s.Y, ($FLOOR + $zOff)); $A = @(0.0, 0.0, [double]$s.H)
  $slack = 5.0; if ($s.ContainsKey('Slack')) { $slack = [double]$s.Slack }
  $cb = $bb; if ($bench) { $cb = @($bb[0], 50.0, 0.0, $bb[3], $bb[4], $bb[5]) }   # check the table (behind the origin), not the user's spot
  $box = World-Box $P $A $cb $sc
  Check-Box "$($s.Is) at ($($s.X), $($s.Y))" $box $slack $flat
  Emit $s.Base $P $A $sc 0
  $count.Singles++
}
# ---------------------------------------------------------------- the miniature Sunfire
# A scale model of the real thing in the Sunfire cell (Vyn, 001E1A), every piece kept in its
# place, tilt and relative size and shrunk by K onto the reading table (ref 00095A, user,
# 2026-12-01). The Sunfire is SureAI's kitbash, and all of it is copied:
#   the tower   a broken Pyrean column `DweRubbleColumn01` with six `MrkMillGearAssembly01` up it
#   the dome    two upturned `DweWallSconceCover01` on top
#   the ground  16 green crystals and two rubble piles
# Left out: `FXDweCenterLightBeamObservatory`, the beam into the sky. Even at this scale it is
# about 3,000 units tall and would go through the ceiling.
# It is meant to become a quest piece (the master tomes are made with it), so it is emitted
# LAST: its refs are the final ones of the block and easy to gate with an enable parent.
$MINI = @{ X = -2183; Y = -1560; Up = 62.5; K = 0.07 }
$MINI_PARTS = @{ '085A56:Skyrim.esm' = 12; '0813C2:Skyrim.esm' = 4; '058FF9:Skyrim.esm' = 1; '01F7D1:Skyrim.esm' = 6; '05ADE3:Skyrim.esm' = 2; '036AC2:Skyrim.esm' = 1; '036AC5:Skyrim.esm' = 1 }
$all = @(Parse-Refs (Read-Text (Join-Path $ref 'Skyrim\Worldspaces\Vyn - 001D3C_Skyrim.esm\0, 0\1, 1\M - 001E1A_Skyrim.esm\RecordData.yaml')) | Where-Object { $MINI_PARTS.ContainsKey($_.Base) })
foreach ($k in $MINI_PARTS.Keys) { $n = @($all | Where-Object { $_.Base -eq $k }).Count; if ($n -ne $MINI_PARTS[$k]) { throw "the Sunfire has $n of $k, expected $($MINI_PARTS[$k])" } }
$sun = @($all | Where-Object { $_.Base -eq '085A56:Skyrim.esm' -or $_.Base -eq '0813C2:Skyrim.esm' })   # the crystals fix the centre and the ground level
$sx = $sun | ForEach-Object { $_.P[0] } | Measure-Object -Minimum -Maximum
$sy = $sun | ForEach-Object { $_.P[1] } | Measure-Object -Minimum -Maximum
$sz = $sun | ForEach-Object { $_.P[2] } | Measure-Object -Minimum
$miniFirst = $next
foreach ($r in $all) {
  $P = @(($MINI.X + ($r.P[0] - ($sx.Minimum + $sx.Maximum) / 2) * $MINI.K), ($MINI.Y + ($r.P[1] - ($sy.Minimum + $sy.Maximum) / 2) * $MINI.K), ($FLOOR + $MINI.Up + ($r.P[2] - $sz.Minimum) * $MINI.K))
  if ([Math]::Abs($P[0] - $MINI.X) -gt 30 -or [Math]::Abs($P[1] - $MINI.Y) -gt 30) { throw 'the miniature Sunfire does not fit the space cleared for it' }
  Emit $r.Base $P $r.A ($r.S * $MINI.K) 0
  $count.Singles++
}
"miniature Sunfire: $($all.Count) pieces (tower, dome, crystals, rubble) at 1:$([int](1 / $MINI.K)), refs $('{0:X6}' -f $miniFirst)-$('{0:X6}' -f ($next - 1))"

if ($problems.Count) { $problems | ForEach-Object { "OVERLAP: $_" }; throw "$($problems.Count) overlap(s) - move the pieces above" }

[IO.File]::WriteAllText($cellPath, ($cell.TrimEnd("`n") + "`n" + $out.ToString()), $enc)
$total = $next - $FIRST
"dressing: $($count.Clusters) clusters with $($count.Members) items on them, $($count.Singles) single pieces = $total refs (000940-$('{0:X6}' -f ($next-1))); replaced $removed from a previous pass"
"overlap check: clean against $($solid.Count) walls, columns, stairs and braces"
