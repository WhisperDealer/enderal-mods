<#
.SYNOPSIS
  Summarise the last game run for the Bestiary conversion: did the DLL load, which entries it
  found, what the player killed and unlocked, and what SPID and KID distributed.
.EXAMPLE
  powershell -File .claude/skills/bestiary-entry/scripts/check-logs.ps1 -Npc _10E_Wolf
#>
param(
  [string]$Npc = ''
)
$ErrorActionPreference = 'Stop'
$dir = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'My Games\Skyrim Special Edition\SKSE'
if (-not (Test-Path -LiteralPath $dir)) { throw "no SKSE log folder at $dir" }

function Show-Log {
  param([string]$Name, [string]$Pattern, [int]$Last = 15, [string]$NotPattern = '')
  $path = Join-Path $dir $Name
  "== $Name"
  if (-not (Test-Path -LiteralPath $path)) { "   (missing)"; return }
  "   written $((Get-Item -LiteralPath $path).LastWriteTime)"
  $lines = @(Get-Content -LiteralPath $path -Encoding UTF8 | Where-Object { $_ -match $Pattern })
  if ($NotPattern) { $lines = @($lines | Where-Object { $_ -notmatch $NotPattern }) }
  if ($lines.Count -eq 0) { "   (no matching lines)"; return }
  $lines | Select-Object -Last $Last | ForEach-Object { "   $_" }
}

"Logs in this folder are shared by every modlist: check the times are this run's."
""
Show-Log -Name 'skse64.log' -Pattern 'DragonbornsBestiary|po3_KeywordItemDistributor|po3_SpellPerkItemDistributor|plugin directory' -Last 8

$bestiary = Join-Path $dir 'DragonbornsBestiary.log'
if (Test-Path -LiteralPath $bestiary) {
  $variants = @(Get-Content -LiteralPath $bestiary -Encoding UTF8 | Where-Object { $_ -match 'Added variant' })
  ""
  "== DragonbornsBestiary.log: $($variants.Count) variants found on disk"
  # Unlocks the save already had prove nothing when they show up in the menu again.
  $loads = @(Select-String -LiteralPath $bestiary -Pattern 'Deserializing BestiaryDataMap|Deserialized creature: (.+)$')
  $had = @()
  foreach ($l in $loads) {
    if ($l.Line -match 'Deserialized creature: (.+)$') { $had += $Matches[1] } else { $had = @() }
  }
  "   already unlocked in the save last loaded: $(if ($had.Count) { $had -join ', ' } else { '(none)' })"
}
Show-Log -Name 'DragonbornsBestiary.log' -Pattern 'Player (killed|cast|read|learned|activated|examined|summoned|took)|Examine:|added to Bestiary|Incremented|Blocked|error|Failed' -Last 30 -NotPattern 'ccBGSSSE001_Crab_MQ4'
""
Show-Log -Name 'po3_KeywordItemDistributor.log' -Pattern 'INI|not loaded|skipped|added to|Bestiary' -Last 12
""
Show-Log -Name 'po3_SpellPerkItemDistributor.log' -Pattern 'INI :|Registered \d+/\d+ Keywords|Bestiary' -Last 20

if ($Npc) {
  ""
  "== SPID: distribution for '$Npc'"
  $path = Join-Path $dir 'po3_SpellPerkItemDistributor.log'
  $all = @(Get-Content -LiteralPath $path -Encoding UTF8)
  $found = $false
  for ($i = 0; $i -lt $all.Count; $i++) {
    if ($all[$i] -match 'Distribution for' -and $all[$i] -match [regex]::Escape($Npc)) {
      $found = $true
      "   $($all[$i])"
      for ($j = $i + 1; $j -lt [Math]::Min($i + 4, $all.Count); $j++) {
        if ($all[$j] -match 'Distribution for') { break }
        "   $($all[$j])"
      }
    }
  }
  if (-not $found) { "   (SPID never saw an actor with that base this run)" }
}
