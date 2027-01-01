#requires -Version 5.1
<#
.SYNOPSIS
  Checks that need no game (after build/build.ps1): every FormKey resolves, none is defined twice, new IDs are in
  thm-common.ps1's table, the built plugin's header fits the SEQ, and the overrides are the ones we decided on.
#>
[CmdletBinding()] param()
. (Join-Path $PSScriptRoot 'thm-common.ps1')
$fail = @()

# ---------------------------------------------------------------- 1. definitions and references
$files = @(Get-ChildItem -LiteralPath $tree -Recurse -Filter '*.yaml' | Where-Object { $_.Name -ne 'RecordData.yaml' -or $_.Directory.FullName -ne $tree })
$defined = @{}; $used = @{}
$fkRx = [regex]'\b([0-9A-F]{6}):((?:Skyrim|Update)\.esm|Enderal - Forgotten Stories\.esm|Master Tomes - The Hollow Man\.esp)'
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
foreach ($k in $ours) {
  $n = [Convert]::ToInt32($k.Substring(0, 6), 16)
  if ($n -lt 0x800 -or $n -gt 0xFFF) { $fail += "$k is outside the ESL range 800-FFF" }
  if (-not $seenId.ContainsKey($n) -and ($n -lt 0x802 -or $n -gt 0x9FF)) { $fail += "$k is not in thm-common.ps1's table" }
}
foreach ($k in $ID.Keys) { if (-not $defined.ContainsKey((Fk $ID[$k]))) { $fail += ('{0} ({1:X3}) is in the table and not in the tree' -f $k, $ID[$k]) } }

$roots = @{
  'Skyrim.esm' = @((Join-Path $ref 'Skyrim'))
  'Update.esm' = @((Join-Path $ref 'Update'))
  'Enderal - Forgotten Stories.esm' = @((Join-Path $ref 'EnderalFS'))
}
$names = @{}     # master -> set of hex found in file or folder names
foreach ($mst in $roots.Keys) {
  $set = New-Object 'System.Collections.Generic.HashSet[string]'
  foreach ($r in $roots[$mst]) { foreach ($e in [IO.Directory]::EnumerateFileSystemEntries($r, '*', 'AllDirectories')) { $m = [regex]::Match([IO.Path]::GetFileName($e), '(?:^| - )([0-9A-F]{6})_' + [regex]::Escape($mst)); if ($m.Success) { [void]$set.Add($m.Groups[1].Value) } } }
  $names[$mst] = $set
}
# A record keeps its defining master's suffix wherever it is overridden, so 0F770C:Skyrim.esm is
# looked for by that name in every tree that can hold Skyrim.esm records.
$holders = @{ 'Skyrim.esm' = @('Skyrim.esm', 'Update.esm', 'Enderal - Forgotten Stories.esm'); 'Update.esm' = @('Update.esm'); 'Enderal - Forgotten Stories.esm' = @('Enderal - Forgotten Stories.esm') }
$unresolved = @()
foreach ($k in $used.Keys) {
  if ($k -eq $fkPlayer -or $k -eq '000000:Skyrim.esm') { continue }      # the second is NAVI, whose FormID is 0 (06)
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
$builtPlugin = Join-Path $repo "build\staging\Master Tomes - The Hollow Man\$ESP"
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
if (($masters -join '|') -ne 'Skyrim.esm|Enderal - Forgotten Stories.esm') { $fail += "masters: $($masters -join ', ')" }
$seq = [IO.File]::ReadAllBytes((Join-Path $repo "build\staging\Master Tomes - The Hollow Man\SEQ\$($ESP -replace '\.esp$', '.seq')"))
$seqIds = @()
for ($i = 0; $i -lt $seq.Length; $i += 4) {
  $v = [BitConverter]::ToUInt32($seq, $i)
  if (($v -shr 24) -ne $masters.Count) { $fail += ('SEQ entry {0:X8} has plugin index {1}, the built plugin has {2} masters' -f $v, ($v -shr 24), $masters.Count) }
  $seqIds += ('{0:X3}' -f ($v -band 0xFFFFFF))
}
$sge = @(Get-ChildItem -LiteralPath (Join-Path $tree 'Quests') -Filter '*.yaml' | Where-Object { (Read-Text $_.FullName) -match '(?m)^- StartGameEnabled$' } | ForEach-Object { [regex]::Match($_.Name, ' - 000([0-9A-F]{3})_').Groups[1].Value } | Sort-Object)
if (($seqIds -join ' ') -ne ($sge -join ' ')) { $fail += "SEQ lists $($seqIds -join ' '), the StartGameEnabled quests are $($sge -join ' ')" }

# ---------------------------------------------------------------- overrides, and the late generators' work
$over = @($defined.Keys | Where-Object { -not $_.EndsWith(":$ESP") } | Sort-Object)
$expect = @('000000', '0375C5', '0813CC', '0CC03C', '0CC03D', '0CC52D', '0CC545', '0EEDA4', '0EEDA5' | ForEach-Object { "${_}:Skyrim.esm" })
if (($over -join ' ') -ne ($expect -join ' ')) { $fail += "overrides: $($over -join ' ')" }
$shopText = Read-Text $shopFile
if ($shopText -notmatch 'NavigationMeshes:' -or $shopText -notmatch 'NavigationDoorLink:') { $fail += 'the shop has no navmesh: run 06 last' }
foreach ($k in 'StoneRef', 'Enchanter', 'IsraRef', 'ChestRef', 'ShopHours') { if (-not $shopText.Contains("FormKey: $(Fk $ID[$k])")) { $fail += "$k is missing from the shop" } }
if (-not $shopText.Contains("`nOwner: $(Fk $ID.VendorFaction)`n") -or $shopText -notmatch '(?m)^- PublicArea$' -or -not $shopText.Contains('- Name: _THM_ShopHours')) { $fail += 'the shop needs an owner, PublicArea and _THM_ShopHours, or nobody can trespass at night' }
if ($fail.Count) { $fail | ForEach-Object { "FAIL  $_" }; throw "$($fail.Count) check(s) failed" }
"ok: $($ours.Count) records of ours, $($over.Count) overrides, $($used.Count) FormKeys resolve, SEQ $($seqIds -join ' ')"
