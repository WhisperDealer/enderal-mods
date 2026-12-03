<#
.SYNOPSIS
  Compile every .psc in src/<Mod>/Scripts/source into src/<Mod>/Scripts/compiled, with the
  three source trees in Enderal-first order (the -i path is first-wins; see CLAUDE.md).
.EXAMPLE
  .claude/skills/mod-test-loop/scripts/compile.ps1 -Mod SunfiresLight
#>
param([Parameter(Mandatory)][string]$Mod)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..\..')).Path
Set-Location $repo
. ".claude/config/tools.ps1"
$compiler = Assert-Tool $Tools.papyrusCompiler 'papyrusCompiler'
$src = "src/$Mod/Scripts/source"
$out = "src/$Mod/Scripts/compiled"
if (-not (Test-Path $src)) { throw "no $src" }
New-Item -ItemType Directory -Force $out | Out-Null
$imports = @($src, $Tools.papyrusSource.enderal, $Tools.papyrusSource.skse, $Tools.papyrusSource.vanilla) + @($Tools.importDirs)
$log = & $compiler $src -all -f="$($Tools.papyrusFlags)" -i="$($imports -join ';')" -o="$out" -optimize 2>&1 | Out-String
$log
$psc = @(Get-ChildItem $src -Filter *.psc).Count
$pex = @(Get-ChildItem $out -Filter *.pex | Where-Object { $_.LastWriteTime -gt (Get-Date).AddMinutes(-2) }).Count
"compiled $pex of $psc scripts just now"
if ($log -match '(?i)\bfailed\b|error\(s\)' -and $log -notmatch '0 failed') { throw 'compile reported failures (see above)' }
