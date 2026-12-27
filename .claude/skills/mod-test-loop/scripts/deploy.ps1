<#
.SYNOPSIS
  Copy a built release from build/staging/<Release>/ into <modlistsRoot>/<Modlist>/mods/<Release>/
  and verify every file landed byte-identical. Fails loudly if a file is locked (game running).
.EXAMPLE
  .claude/skills/mod-test-loop/scripts/deploy.ps1 -Release "Master Tomes - Sunfire's Light"
#>
param(
  [Parameter(Mandatory)][string]$Release,
  [string]$Modlist = 'Basenderal'
)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..\..')).Path
Set-Location $repo
. ".claude/config/tools.ps1"
$from = Join-Path $repo "build\staging\$Release"
if (-not (Test-Path $from)) { throw "not built: $from (run build/build.ps1 first)" }
$modsDir = Join-Path $Tools.modlistsRoot "$Modlist\mods"
if (-not (Test-Path $modsDir)) { throw "no mods folder at $modsDir - check the modlist name" }
$to = Join-Path $modsDir $Release
if (-not (Test-Path $to)) { Write-Warning "creating NEW mod folder '$Release' - it must also be ticked in MO2's left pane" }
$files = Get-ChildItem $from -Recurse -File | Where-Object { $_.FullName -notmatch '\\fomod\\' }
$bad = @()
foreach ($f in $files) {
  $rel = $f.FullName.Substring($from.Length + 1)
  $dest = Join-Path $to $rel
  New-Item -ItemType Directory -Force (Split-Path $dest) | Out-Null
  try { Copy-Item $f.FullName $dest -Force }
  catch { $bad += "$rel : $($_.Exception.Message)"; continue }
  if ((Get-FileHash $f.FullName).Hash -ne (Get-FileHash $dest).Hash) { $bad += "$rel : hash differs after copy" }
}
if ($bad) {
  $bad | ForEach-Object { Write-Host "FAILED $_" }
  throw "deploy incomplete - if 'being used by another process', the game or MO2 is holding the file: close it and re-run"
}
"deployed $($files.Count) files to $to, all hashes match"
