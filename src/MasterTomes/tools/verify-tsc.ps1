#requires -Version 5.1
<#
.SYNOPSIS
  Checks on the Elementalism content (08, 09) that need no game: every FormKey the tree names
  resolves, no FormID is defined twice, the block is respected, and the BUILT plugin has the
  header the SEQ file assumes. Run after build/build.ps1. Throws on the first failed check.

.DESCRIPTION
  1. FormKeys. Every `<hex>:<plugin>` in src/MasterTomes/MasterTomesESP is resolved, keyed by
     hex AND master (hex alone would let any hex anywhere count): our own keys against the tree,
     the rest against reference/base (Skyrim, Update, EnderalFS) and reference/mods/EAM/esp.
     Top-level records resolve by file name; placed refs, infos and navmeshes by a text search
     of that master's Cells, Worldspaces and DialogTopics. `000014:Skyrim.esm` (PlayerRef) is
     allow-listed: it is absent from the serialized tree and valid (CLAUDE.md, guardrail 11).
  2. Definitions. No FormKey is defined twice; every `_TSC_` record sits in D60-FFF and every
     other new record below D60.
  3. The built plugin (build\staging\Master Tomes\Master Tomes.esp): ESL flag, HEDR 1.70, the
     master list, and that each SEQ entry's high byte equals the master count.
  4. Player-visible text of the `_TSC_` records carries no Elder Scrolls term.
#>
[CmdletBinding()]
param()
. (Join-Path $PSScriptRoot 'tsc-common.ps1')
$fail = @()

# ---------------------------------------------------------------- 1. definitions and references
$files = @(Get-ChildItem -LiteralPath $tree -Recurse -Filter '*.yaml' | Where-Object { $_.Name -ne 'RecordData.yaml' -or $_.Directory.FullName -ne $tree })
$defined = @{}; $used = @{}
$fkRx = [regex]'\b([0-9A-F]{6}):((?:Skyrim|Update)\.esm|Enderal - Forgotten Stories\.esm|Master Tomes\.esp|EAM SE - Enderal Apothecarii Monastery\.esp)'
foreach ($f in $files) {
  $t = Read-Text $f.FullName
  foreach ($m in [regex]::Matches($t, '(?m)^\s*(?:- )?FormKey: ([0-9A-F]{6}:[^\n]+)$')) {
    $k = $m.Groups[1].Value
    if ($defined.ContainsKey($k)) { $fail += "$k is defined twice: $($defined[$k]) and $($f.FullName.Substring($tree.Length + 1))" } else { $defined[$k] = $f.FullName.Substring($tree.Length + 1) }
  }
  foreach ($m in $fkRx.Matches($t)) { $k = "$($m.Groups[1].Value):$($m.Groups[2].Value)"; if (-not $used.ContainsKey($k)) { $used[$k] = $f.FullName.Substring($tree.Length + 1) } }
}
# any FormKey-looking token the pattern above does not know is a master we never declared
foreach ($f in $files) { foreach ($m in [regex]::Matches((Read-Text $f.FullName), '\b[0-9A-F]{6}:([^\n:]+?\.es[pml])')) { if ($fkRx.Match($m.Value).Value -ne $m.Value) { $fail += "undeclared master in $($f.Name): $($m.Value)" } } }

$ours = @($defined.Keys | Where-Object { $_.EndsWith(":$ESP") })
$tscCount = 0
foreach ($k in $ours) {
  $n = [Convert]::ToInt32($k.Substring(0, 6), 16)
  if ($n -lt 0x800 -or $n -gt 0xFFF) { $fail += "$k is outside the ESL range 800-FFF" }
  $isTsc = ($defined[$k] -match '_TSC_') -or ($seen.ContainsKey($n))
  if ($n -ge 0xD60) { $tscCount++; if (-not $seen.ContainsKey($n)) { $fail += "$k is in the Elementalism block but not in tsc-common.ps1's table" } }
  elseif ($isTsc) { $fail += "$k looks like an Elementalism record below D60" }
}
foreach ($k in $ID.Keys) { if (-not $defined.ContainsKey((Fk $ID[$k]))) { $fail += ('{0} ({1:X3}) is in the table and not in the tree' -f $k, $ID[$k]) } }

$roots = @{
  'Skyrim.esm' = @((Join-Path $ref 'Skyrim'))
  'Update.esm' = @((Join-Path $ref 'Update'))
  'Enderal - Forgotten Stories.esm' = @((Join-Path $ref 'EnderalFS'))
  $EAM = @($eamTree)
}
$names = @{}     # master -> set of hex found in file or folder names
foreach ($mst in $roots.Keys) {
  $set = New-Object 'System.Collections.Generic.HashSet[string]'
  foreach ($r in $roots[$mst]) { foreach ($e in [IO.Directory]::EnumerateFileSystemEntries($r, '*', 'AllDirectories')) { $m = [regex]::Match([IO.Path]::GetFileName($e), '(?:^| - )([0-9A-F]{6})_' + [regex]::Escape($mst)); if ($m.Success) { [void]$set.Add($m.Groups[1].Value) } } }
  $names[$mst] = $set
}
# A record keeps its defining master's suffix wherever it is overridden, so 0F770C:Skyrim.esm is
# looked for by that name in every tree that can hold Skyrim.esm records.
$holders = @{ 'Skyrim.esm' = @('Skyrim.esm', 'Update.esm', 'Enderal - Forgotten Stories.esm'); 'Update.esm' = @('Update.esm'); 'Enderal - Forgotten Stories.esm' = @('Enderal - Forgotten Stories.esm'); $EAM = @($EAM) }
$unresolved = @()
foreach ($k in $used.Keys) {
  if ($k -eq $fkPlayer) { continue }
  $hex = $k.Substring(0, 6); $mst = $k.Substring(7)
  if ($mst -eq $ESP) { if (-not $defined.ContainsKey($k)) { $fail += "$k is used in $($used[$k]) and defined nowhere in the tree" }; continue }
  if ($names[$mst].Contains($hex)) { continue }
  $unresolved += $k
}
# Nested records (placed refs, infos): search the text of the trees that can define them.
if ($unresolved.Count) {
  $left = New-Object 'System.Collections.Generic.HashSet[string]'; foreach ($k in $unresolved) { [void]$left.Add($k) }
  $scan = @()
  foreach ($mst in @($unresolved | ForEach-Object { $_.Substring(7) } | Sort-Object -Unique)) { foreach ($r in $roots[$mst]) { foreach ($g in 'Cells', 'Worldspaces', 'DialogTopics') { $p = Join-Path $r $g; if (Test-Path -LiteralPath $p) { $scan += $p } } } }
  foreach ($p in ($scan | Sort-Object -Unique)) {
    if (-not $left.Count) { break }
    foreach ($e in [IO.Directory]::EnumerateFiles($p, '*.yaml', 'AllDirectories')) {
      $t = [IO.File]::ReadAllText($e)
      foreach ($k in @($left)) { if ($t.Contains("FormKey: $k")) { [void]$left.Remove($k) } }
      if (-not $left.Count) { break }
    }
  }
  foreach ($k in $left) { $fail += "$k (used in $($used[$k])) resolves to nothing in reference/" }
}

# ---------------------------------------------------------------- 3. the built plugin
$builtPlugin = Join-Path $repo "build\staging\Master Tomes\$ESP"
if (-not (Test-Path -LiteralPath $builtPlugin)) { throw "not built: $builtPlugin (run build/build.ps1)" }
$b = [IO.File]::ReadAllBytes($builtPlugin)
if ([Text.Encoding]::ASCII.GetString($b, 0, 4) -ne 'TES4') { throw 'not a plugin' }
$size = [BitConverter]::ToUInt32($b, 4); $flags = [BitConverter]::ToUInt32($b, 8)
$hedr = [BitConverter]::ToSingle($b, 30)
$masters = @(); $o = 24
while ($o -lt 24 + $size) {
  $sig = [Text.Encoding]::ASCII.GetString($b, $o, 4); $len = [BitConverter]::ToUInt16($b, $o + 4)
  if ($sig -eq 'MAST') { $masters += [Text.Encoding]::ASCII.GetString($b, $o + 6, $len - 1) }
  $o += 6 + $len
}
if (-not ($flags -band 0x200)) { $fail += 'the built plugin is not ESL-flagged' }
if ([Math]::Abs($hedr - 1.7) -gt 0.0001) { $fail += "the built plugin's HEDR version is $hedr, not 1.70" }
if ($masters -notcontains $EAM) { $fail += "the built plugin does not master $EAM" }
if ($masters[-1] -ne $EAM) { $fail += "$EAM is not the last master: $($masters -join ', ')" }
$seq = [IO.File]::ReadAllBytes((Join-Path $repo "build\staging\Master Tomes\SEQ\$($ESP -replace '\.esp$', '.seq')"))
$seqIds = @()
for ($i = 0; $i -lt $seq.Length; $i += 4) {
  $v = [BitConverter]::ToUInt32($seq, $i)
  if (($v -shr 24) -ne $masters.Count) { $fail += ('SEQ entry {0:X8} has plugin index {1}, the built plugin has {2} masters' -f $v, ($v -shr 24), $masters.Count) }
  $seqIds += ('{0:X3}' -f ($v -band 0xFFFFFF))
}
$sge = @(Get-ChildItem -LiteralPath (Join-Path $tree 'Quests') -Filter '*.yaml' | Where-Object { (Read-Text $_.FullName) -match '(?m)^- StartGameEnabled$' } | ForEach-Object { [regex]::Match($_.Name, ' - 000([0-9A-F]{3})_').Groups[1].Value } | Sort-Object)
if (($seqIds -join ' ') -ne ($sge -join ' ')) { $fail += "SEQ lists $($seqIds -join ' '), the StartGameEnabled quests are $($sge -join ' ')" }

# ---------------------------------------------------------------- 3b. what is overridden in EAM
# Exactly these, and each with exactly its one change (09, THE KEY ORDER, and the cells we place
# refs in). Anything else under an EAM FormKey is an override nobody decided on.
$eamOverrides = @($files | Where-Object { $_.FullName -match [regex]::Escape("_$EAM") } | ForEach-Object { $rel = $_.FullName.Substring($tree.Length + 1); [regex]::Match($rel, '([0-9A-F]{6})_EAM SE').Groups[1].Value } | Sort-Object)
# Cells: Warmth Room (002F9F, the Arcanist's vision), kitchen (0022B0, the cook's vision), chapel, dormitory, Ancient Chamber, Dock Storage, Abbot's Room, Library, bathhouse (00671D), Administration (00C194), Curarium (002FD1), Dock Tower (0647F3).
# Book: Adila's Scribbled Note 0BA76B. NPCs (THE KEY ORDER): the Arcanist 0BE5E0, the Grotesque Apothecarius 042F55, Maren 0A228A. The dead Apothecarius 03FCB5 only gains a voice type (19), and 03FCC6 likewise (23).
$expectOverrides = @('002F9F', '0022B0', '00145F', '00220A', '063AF7', '066ED3', '0022FD', '0074E7', '0BE5E0', '042F55', '0A228A', '0BA76B', '03FCB5', '00671D', '00C194', '03FCC6', '002FD1', '0647F3') | Sort-Object
if (($eamOverrides -join ' ') -ne ($expectOverrides -join ' ')) { $fail += "EAM records overridden: $($eamOverrides -join ' '); expected $($expectOverrides -join ' ')" }
# every EAM cell override carries only refs of our own, except the Library's cabinet key, disabled
foreach ($f in ($files | Where-Object { $_.Name -eq 'RecordData.yaml' -and $_.FullName -match [regex]::Escape("_$EAM") })) {
  $body = (Read-Text $f.FullName); $cut = [regex]::Match($body, '(?m)^(Persistent|Temporary):\n')
  foreach ($m in [regex]::Matches($body.Substring($cut.Index), '(?m)^  FormKey: ([0-9A-F]{6}:.+)$')) {
    if (@("066EDE:$EAM", "01130A:$EAM", "00B516:$EAM", "00F97B:$EAM", "00F97D:$EAM") -contains $m.Groups[1].Value) { continue }   # checked under NO SHORT CUTS
    if ($m.Groups[1].Value -eq "043BE6:$EAM" -and $f.Directory.Name -like 'EAMsmallhouse1 - *') { continue }
    if (-not $m.Groups[1].Value.EndsWith(":$ESP")) { $fail += "$($f.Directory.Name) re-lists EAM's ref $($m.Groups[1].Value)" }
  }
}
# NO SHORT CUTS: four doors behind a key, and the two things that wait for their stage
$cellOf = { param([string]$name) $h = @($files | Where-Object { $_.Name -eq 'RecordData.yaml' -and $_.Directory.Name -like "$name - *" }); if ($h.Count -eq 1) { Read-Text $h[0].FullName } else { '' } }
foreach ($d in @(@('EAMabbotroom', '01130A', '02B32A'), @('EAMabbotroom', '00B516', '02B32A'), @('EAMchapel', '00F97B', '02B330'), @('EAMchapel', '00F97D', '02B330'), @('EAMdockshop', '066EDE', '06D586'))) {
  if ((& $cellOf $d[0]) -notmatch "(?m)^  FormKey: $($d[1]):[^\n]*\n(?:  [^\n]*\n)*?  Lock:\n    Level: 255\n    Unused: [^\n]*\n    Key: $($d[2]):") { $fail += "door $($d[1]) in $($d[0]) is not locked behind key $($d[2])" }
}
foreach ($r in 'MarDalRanRef', 'MarMarenRef') { if (-not (& $cellOf 'EAMdormitory').Contains("  FormKey: $(Fk $ID[$r])`n")) { $fail += "$r is missing from the dormitory: run 26 after 09" } }
# 09 writes the Abbot's room, 16 adds the vision to it: a run of 09 alone drops it
foreach ($r in 'AbbRef', 'AbbQMRef', 'AbbChair', 'AbbQMChair', 'AbbCandle', 'AbbNoteCover') { if (-not (& $cellOf 'EAMabbotroom').Contains("  FormKey: $(Fk $ID[$r])`n")) { $fail += "$r is missing from the Abbot's room: run 16 after 09" } }
foreach ($r in 'ChaAbbotRef', 'ChaMagisterRef', 'ChaMonsterRef', 'ChaAbbotMarker', 'ChaMagStart', 'ChaMagUp', 'ChaMonsterMarker', 'ChaBook') { if (-not (& $cellOf 'EAMchapel').Contains("  FormKey: $(Fk $ID[$r])`n")) { $fail += "$r is missing from the chapel: run 17 after 09" } }
foreach ($r in 'CelWomanRef', 'CelManRef', 'CelApoRef', 'CelApoMarker', 'CelManStart', 'CelManMeet', 'CelWomanStart', 'CelWomanMeet', 'CelLook', 'CelTrigger') { if (-not (& $cellOf 'EAMdormitory').Contains("  FormKey: $(Fk $ID[$r])`n")) { $fail += "$r is missing from the dormitory: run 18 after 09" } }
foreach ($r in 'SonManRef', 'SonWomanRef', 'SonBench', 'SonFireParent', 'SonFire', 'SonFireLight', 'SonLookFire', 'SonLookDoor', 'SonKoppophon', 'SonManWind', 'SonManHearth', 'SonTrigger') { if (-not (& $cellOf 'EAMdormitory').Contains("  FormKey: $(Fk $ID[$r])`n")) { $fail += "$r is missing from the dormitory: run 19 after 09" } }
foreach ($r in 'BatManRef', 'BatWomanRef', 'BatSisterRef', 'BatManMarker', 'BatWomanMarker', 'BatSisterMarker', 'BatPlayerSpot', 'BatFireLight', 'BatSteam', 'BatLookDoor', 'BatCorridor', 'BatTrigger') { if (-not (& $cellOf 'EAMbathhouse').Contains("  FormKey: $(Fk $ID[$r])`n")) { $fail += "$r is missing from the bathhouse: run 22" } }
foreach ($r in 'LetManRef', 'LetWomanRef', 'LetChair', 'LetStove', 'LetSheet', 'LetWomanTable', 'LetWomanBack', 'LetManKill', 'LetManDesk', 'LetTrigger') { if (-not (& $cellOf 'EAMsmallhouse2').Contains("  FormKey: $(Fk $ID[$r])`n")) { $fail += "$r is missing from the Administration: run 23" } }
foreach ($r in 'PyrAbbotRef', 'PyrQMRef', 'PyrMagisterRef', 'PyrAdilaRef', 'PyrAbbotMark', 'PyrQMMark', 'PyrMagisterMark', 'PyrAdilaHide', 'PyrAdilaFar', 'PyrQMStep', 'PyrLookIce', 'PyrTrigger', 'PyrTriggerLip') { if (-not (& $cellOf 'EAMstudyroom').Contains("  FormKey: $(Fk $ID[$r])`n")) { $fail += "$r is missing from the Curarium: run 24" } }
$vyn = & $cellOf 'Vyn'; foreach ($r in 'WarManRef', 'WarWomanRef', 'WarManMarker', 'WarWomanMarker', 'WarPlayerSpot', 'WarFlame', 'WarLight', 'WarLightBig', 'WarBelow') { if (-not $vyn.Contains("    FormKey: $(Fk $ID[$r])`n")) { $fail += "$r is missing from Vyn's persistent cell: run 21 after 07" } }
if ((& $cellOf 'EAMdockshop') -match '0A228B:') { $fail += "Maren's body is overridden: switching it on by script left it missing in game (2026-12-26)" }
if ((& $cellOf 'EAMdormitory') -notmatch "(?m)^  FormKey: 000D7D:[^\n]*\n  MajorRecordFlagsRaw: 3072\n") { $fail += "the Abbot's Room Key in Adila's room is not initially disabled" }
# HER ROUND (08): every stop of Talia's work patrol, ours before SureAI's, is in her shop
$shopOurs = & $cellOf 'SuntempleAlchemy'; $shopBase = Read-Text (Join-Path $ref 'Skyrim\Cells\5\0\SuntempleAlchemy - 0BCB8D_Skyrim.esm\RecordData.yaml')
$stop = '0F83FE'; $walked = @()
while ($walked -notcontains $stop) {
  $walked += $stop; $next = $null
  foreach ($cellText in $shopOurs, $shopBase) {
    $rm = [regex]::Match($cellText, "(?m)^  FormKey: ${stop}:Skyrim\.esm\n(?:  [^\n]*\n)*?  LinkedReferences:\n  - Reference: ([0-9A-F]{6}):")
    if ($rm.Success) { $next = $rm.Groups[1].Value; break }
  }
  if (-not $next) { $fail += "Talia's work round leaves her shop at $stop ($($walked -join ' -> '))"; break }
  $stop = $next
}
"Talia's round: $($walked -join ' -> ') -> $stop"
# THE KEY ORDER, each override with its one change
$npcOf = { param([string]$hex) $h = @($files | Where-Object { $_.FullName -like "*\Npcs\* - ${hex}_$EAM.yaml" }); if ($h.Count -ne 1) { $null } else { Read-Text $h[0].FullName } }
$arcO = & $npcOf '0BE5E0'; $groO = & $npcOf '042F55'; $marO = & $npcOf '0A228A'
if (-not $arcO -or $arcO.Contains("02B32A:$EAM")) { $fail += "the Arcanist 0BE5E0 still carries the Abbot's Room Key" }
if (-not $groO -or $groO.Contains("06D586:$EAM") -or $groO -notmatch '(?m)^Items:') { $fail += 'the Grotesque Apothecarius 042F55 still carries the Dock Tower Key, or lost the rest' }
if (-not $marO -or $marO -notmatch "(?m)^    Item: 043BE5:$([regex]::Escape($EAM))$") { $fail += 'Maren 0A228A does not carry the cabinet key 043BE5' }
if (-not $marO -or $marO -notmatch "(?m)^    Item: 000D73:$([regex]::Escape($ESP))$") { $fail += 'Maren 0A228A does not carry her Unsent Letter' }
foreach ($r in 'KalAbbotRef', 'KalQMRef', 'KalMagisterRef', 'KalAbbotMark', 'KalQMMark', 'KalMagisterMark', 'KalQMAltar', 'KalMagisterAltar', 'KalExit', 'KalPlayerSpot', 'KalLookDragon', 'KalLookToy', 'KalLookLetter', 'KalLookDark') { if (-not (& $cellOf 'EAMlongtower').Contains("  FormKey: $(Fk $ID[$r])`n")) { $fail += "$r is missing from the Dock Tower: run 25" } }
$libO = @($files | Where-Object { $_.Name -eq 'RecordData.yaml' -and $_.Directory.Name -like 'EAMsmallhouse1 - *' })
if ($libO.Count -ne 1 -or (Read-Text $libO[0].FullName) -notmatch "(?m)^  FormKey: 043BE6:[^\n]*\n  MajorRecordFlagsRaw: 536872960\n(?:  [^\n]*\n|    [^\n]*\n)*?  MajorFlags:\n  - InitiallyDisabled\n") { $fail += 'the Library cabinet key 043BE6 is not overridden as initially disabled' }
$caveO = @($files | Where-Object { $_.Name -eq 'RecordData.yaml' -and $_.Directory.Name -eq 'MQ11AdilasCave - 04B25D_Skyrim.esm' })
if ($caveO.Count -ne 1 -or (Read-Text $caveO[0].FullName) -notmatch "(?m)^  FormKey: 042F47:[^\n]*\n  MajorRecordFlagsRaw: 536872960\n(?:  [^\n]*\n|    [^\n]*\n)*?  MajorFlags:\n  - InitiallyDisabled\n" -or ([regex]::Matches((Read-Text $caveO[0].FullName), '(?m)^  FormKey: ')).Count -ne 1) { $fail += "the main gate key 042F47 in Adila's cave is not overridden as initially disabled, alone" }
$dormO = @($files | Where-Object { $_.Name -eq 'RecordData.yaml' -and $_.Directory.Name -like 'EAMdormitory - *' })
if ($dormO.Count -ne 1 -or (Read-Text $dormO[0].FullName) -notmatch "(?m)^  EditorID: _TSC_AbbotRoomKeyREF\n(?:  [^\n]*\n)*?  Base: 02B32A:") { $fail += "the Abbot's Room Key ref of ours is not in the dormitory" }

# ---------------------------------------------------------------- 4. words
$terms = "(?i)\b(shout|thu'?um|draugr|dragon priest|word wall|dovah|nords?|dwemer|dwarven|daedr\w*|tamriel|skyrim|falmer)\b"
foreach ($f in ($files | Where-Object { $_.FullName -match '_TSC_|000D[6-9A-F][0-9A-F]_' })) {
  foreach ($m in [regex]::Matches((Read-Text $f.FullName), '(?m)^\s*(?:String|Value): (.+)$')) { if ($m.Groups[1].Value -match $terms) { $fail += "Elder Scrolls term in $($f.Name): $($m.Groups[1].Value)" } }
}

"FormKeys: $($defined.Count) defined ($($ours.Count) new, $tscCount of them in D60-FFF), $($used.Count) distinct referenced, $($unresolved.Count) resolved by text search"
"built plugin: flags 0x$('{0:X}' -f $flags), HEDR $hedr, masters: $($masters -join ' | ')"
"SEQ: $($seqIds -join ' ') at plugin index $($masters.Count)"
"EAM records overridden: $($eamOverrides -join ' ')"
if ($fail.Count) { $fail | ForEach-Object { "FAIL $_" }; throw "$($fail.Count) check(s) failed" }
'all checks passed'
