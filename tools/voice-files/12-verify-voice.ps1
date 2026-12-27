#requires -Version 5.1
<#
.SYNOPSIS
  Fail if a voiced NPC's audio no longer matches the plugin. Read-only, a few seconds. Run after any
  dialogue change and before a release.
.DESCRIPTION
  For every voice type with takes in Voice/source: the text each take was recorded from is still the
  plugin's; the game file was made from the current take; every line of the NPCs it speaks for has a
  take; and no game file is left over from a line that is gone.
#>
[CmdletBinding()] param([Parameter(Mandatory)][string]$Mod)
. (Join-Path $PSScriptRoot 'voice-common.ps1')
$lines = Get-PluginLines
$bad = @(); $checked = 0
$types = @(Get-ChildItem -LiteralPath $voiceSrc -Directory); if ($types.Count -eq 0) { throw 'no voice types to check' }
foreach ($vt in $types) {
  $takes = Get-Takes $vt.Name; $record = Read-Record $vt.Name; $want = @{}; $npcs = @{}
  foreach ($k in @($takes.Keys | Sort-Object)) {
    if (-not $lines.ContainsKey($k)) { $bad += "$k has a take, but the plugin has no such line"; continue }
    $l = $lines[$k]; $want["$($l.Name).fuz"] = $true; $checked++
    foreach ($n in $l.Npcs) { $npcs[$n] = $true }
    if (-not $record.ContainsKey($k)) { $bad += "$k has a take that was never converted: run 11-voice-files.ps1"; continue }
    if ($record[$k].Text -cne $l.Text) { $bad += "$k was recorded as `"$($record[$k].Text)`" but the plugin now says `"$($l.Text)`"" }
    if ($record[$k].Hash -ne $takes[$k].Hash) { $bad += "$k has a newer take than its game file: run 11-voice-files.ps1" }
    if (-not (Test-Path -LiteralPath (Join-Path $soundDir "$($vt.Name)\$($l.Name).fuz"))) { $bad += "$k has no game file: run 11-voice-files.ps1" }
  }
  foreach ($l in @($lines.Values | Sort-Object LineId)) {
    if (-not $takes.ContainsKey($l.LineId) -and @($l.Npcs | Where-Object { $npcs.ContainsKey($_) }).Count) { $bad += "$($l.LineId) has no recording: `"$($l.Text)`"" }
  }
  $dir = Join-Path $soundDir $vt.Name
  if (Test-Path -LiteralPath $dir) { foreach ($f in Get-ChildItem -LiteralPath $dir -File) { if (-not $want.ContainsKey($f.Name)) { $bad += "left-over game file $($f.Name)" } } }
}
if ($bad.Count) { $bad | ForEach-Object { "FAIL $_" }; "$($bad.Count) problem(s) in $checked voiced lines"; exit 1 }
"OK: $checked voiced lines match the plugin"
