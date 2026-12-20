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
$expectOverrides = @('00145F', '00220A', '0074E7', '043BE5', '063AF7', '0647F3', '066ED3', '0A228A', '0BE5E0') | Sort-Object
if (($eamOverrides -join ' ') -ne ($expectOverrides -join ' ')) { $fail += "EAM records overridden: $($eamOverrides -join ' '); expected $($expectOverrides -join ' ')" }
$own = { param([string]$group, [string]$hex) Read-Text (Find-Record $tree $group $hex) }
$src = { param([string]$group, [string]$hex) Read-Text (Find-Record $eamTree $group $hex) }
$keyLine = { param([string]$hex) "- Item:`n    Item: ${hex}:$EAM`n    Count: 1`n" }
if ((& $own 'Npcs' '0BE5E0') -ne ((& $src 'Npcs' '0BE5E0').Replace("Items:`n" + (& $keyLine '02B32A'), ''))) { $fail += 'the Arcanist 0BE5E0 differs from EAM by more than losing the Abbot''s Room Key' }
if ((& $own 'Npcs' '0A228A') -ne ((& $src 'Npcs' '0A228A').Replace("Items:`n", "Items:`n" + (& $keyLine '043BE5')))) { $fail += 'Maren''s body 0A228A differs from EAM by more than gaining the cabinet key' }
if ((& $own 'Keys' '043BE5') -ne ((& $src 'Keys' '043BE5').Replace('  Value: Unknown Key', "  Value: Maren's Key"))) { $fail += 'the key 043BE5 differs from EAM by more than its name' }
$libOurs = Read-Text (Join-Path $tree "Cells\7\2\EAMsmallhouse1 - 0074E7_$EAM\RecordData.yaml")
if (([regex]::Matches($libOurs, '(?m)^  FormKey: ')).Count -ne 1 -or $libOurs -notmatch "(?m)^  FormKey: 043BE6:$([regex]::Escape($EAM))\n(?:  [^\n]*\n)*?  Base: 02B32A:$([regex]::Escape($EAM))\n") { $fail += 'the Library override is not exactly ref 043BE6 re-based to the Abbot''s Room Key' }
# every other EAM cell override carries only refs of our own
foreach ($f in ($files | Where-Object { $_.Name -eq 'RecordData.yaml' -and $_.FullName -match [regex]::Escape("_$EAM") -and $_.FullName -notmatch 'EAMsmallhouse1' })) {
  $body = (Read-Text $f.FullName); $cut = [regex]::Match($body, '(?m)^(Persistent|Temporary):\n')
  foreach ($m in [regex]::Matches($body.Substring($cut.Index), '(?m)^  FormKey: ([0-9A-F]{6}:.+)$')) { if (-not $m.Groups[1].Value.EndsWith(":$ESP")) { $fail += "$($f.Directory.Name) re-lists EAM's ref $($m.Groups[1].Value)" } }
}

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
