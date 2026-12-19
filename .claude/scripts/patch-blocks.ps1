<#
.SYNOPSIS
  Apply exact-string replacements to a file. Safer than regex for editing long generators.
.DESCRIPTION
  The edits file holds one or more blocks separated by a line '@@@@'. Each block is the old text,
  a line '====', then the new text. Every old text must occur EXACTLY once in the file (as it
  stands after the previous edits), or nothing is written. Line endings are normalised to LF
  for matching and the file is written back as UTF-8 without a BOM.
.EXAMPLE
  .claude/scripts/patch-blocks.ps1 -Path src/X/tools/07.ps1 -Edits $env:TEMP/edits.txt
#>
param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][string]$Edits)
$ErrorActionPreference = 'Stop'
$t = [IO.File]::ReadAllText((Resolve-Path $Path)) -replace "`r`n", "`n"
$spec = [IO.File]::ReadAllText((Resolve-Path $Edits)) -replace "`r`n", "`n"
$n = 0
foreach ($block in ($spec -split "(?m)^@@@@\n")) {
  if (-not $block.Trim()) { continue }
  $parts = $block -split "(?m)^====\n"
  if ($parts.Count -ne 2) { throw "malformed block: $($block.Substring(0, [Math]::Min(60, $block.Length)))" }
  $old = $parts[0].TrimEnd("`n"); $new = $parts[1].TrimEnd("`n")
  $i = $t.IndexOf($old)
  if ($i -lt 0) { throw "not found: $($old.Substring(0, [Math]::Min(80, $old.Length)))" }
  if ($t.IndexOf($old, $i + 1) -ge 0) { throw "not unique: $($old.Substring(0, [Math]::Min(80, $old.Length)))" }
  $t = $t.Remove($i, $old.Length).Insert($i, $new)
  $n++
}
[IO.File]::WriteAllText((Resolve-Path $Path), $t, (New-Object System.Text.UTF8Encoding($false)))
"applied $n edit(s) to $Path"
