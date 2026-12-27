<#
.SYNOPSIS
  Compile every .psc in src/<Mod>/Scripts/source, with the three source trees in Enderal-first
  order (the -i path is first-wins; see CLAUDE.md), and update src/<Mod>/Scripts/compiled.
.DESCRIPTION
  Everything is compiled, into a temporary folder, because a script can depend on another one.
  pex-sync.py then replaces only the .pex files whose code really differs, so git shows real
  changes only, and keeps the Windows user and PC name out of them. If anything fails to compile,
  nothing is replaced.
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
$fresh = Join-Path ([IO.Path]::GetTempPath()) ("pex-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory $fresh | Out-Null
try {
    # 5.1 turns a native program's stderr into a terminating error under 'Stop', hiding the log
    $ErrorActionPreference = 'Continue'
    $log = & $compiler $src -all -f="$($Tools.papyrusFlags)" -i="$($imports -join ';')" -o="$fresh" -optimize 2>&1 | Out-String
    $ErrorActionPreference = 'Stop'
    $log
    $psc = @(Get-ChildItem $src -Filter *.psc).Count
    $pex = @(Get-ChildItem $fresh -Filter *.pex).Count
    "compiled $pex of $psc scripts"
    if ($pex -ne $psc -or $log -notmatch '(?<!\d)0 failed') { throw 'compile reported failures (see above); no .pex was replaced' }
    & py -I (Join-Path $PSScriptRoot 'pex-sync.py') $fresh $out
    if ($LASTEXITCODE -ne 0) { throw 'pex-sync.py failed (see above)' }
}
finally { Remove-Item -Recurse -Force $fresh }
