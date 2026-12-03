param([string]$path)
$inv = [Globalization.CultureInfo]::InvariantCulture
$text = [IO.File]::ReadAllText($path) -replace "`r", ''
$nav = $text.Substring($text.IndexOf('NavigationMeshes:'), $text.IndexOf("`nPersistent:") - $text.IndexOf('NavigationMeshes:'))
$blocks = [regex]::Split($nav, '(?m)^    - Vertices: (?=\d+, \d+, \d+\n)') | Select-Object -Skip 1
$tris = @(); $flagCount = @{}; $extra = @{}
foreach ($b in $blocks) {
  $m0 = [regex]::Match($b, '^(\d+), (\d+), (\d+)\n'); $lk = @(0, 0, 0); $ei = 0; foreach ($en in 'EdgeLink_0_1', 'EdgeLink_1_2', 'EdgeLink_2_0') { $em = [regex]::Match($b, "(?m)^      ${en}: (-?\d+)$"); if ($em.Success) { $lk[$ei] = [int]$em.Groups[1].Value }; $ei++ }
  $tris += ,@([int]$m0.Groups[1].Value, [int]$m0.Groups[2].Value, [int]$m0.Groups[3].Value, $lk[0], $lk[1], $lk[2])
  $fl = (([regex]::Matches(($b -split "\n    [A-Z]")[0], '(?m)^\s+- (\w+)$') | ForEach-Object { $_.Groups[1].Value }) -join '+'); $flagCount[$fl] = 1 + [int]$flagCount[$fl]
  foreach ($k in [regex]::Matches(($b -split "\n    [A-Z]")[0], '(?m)^      (\w+):')) { $extra[$k.Groups[1].Value] = 1 + [int]$extra[$k.Groups[1].Value] }
}
"triangles $($tris.Count)"
"flags: " + (($flagCount.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join '  ')
"fields: " + (($extra.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join '  ')
$good = 0; $bad = 0; $asym = 0; $open = 0
for ($i = 0; $i -lt $tris.Count; $i++) { $t = $tris[$i]
  for ($e = 0; $e -lt 3; $e++) { $nb = $t[3 + $e]; if ($nb -lt 0) { $open++; continue }
    $a = $t[$e]; $b2 = $t[($e + 1) % 3]; $n = $tris[$nb]
    if (($n[0], $n[1], $n[2]) -contains $a -and ($n[0], $n[1], $n[2]) -contains $b2) { $good++ } else { $bad++ }
    if (-not (($n[3], $n[4], $n[5]) -contains $i)) { $asym++ } } }
"edge links: $good share the edge's two vertices, $bad do not, $asym not linked back, $open open"
