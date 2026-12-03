<#
.SYNOPSIS
  Show the lines of the newest Papyrus log that matter to one mod: its own Debug.Trace tag, plus
  any error/warning line that names one of the mod's scripts.
.EXAMPLE
  .claude/skills/mod-test-loop/scripts/papyrus-log.ps1 -Tag SunfiresLight -ScriptPrefix _SFL_
#>
param(
  [Parameter(Mandatory)][string]$Tag,
  [string]$ScriptPrefix = '',
  [int]$Last = 80
)
# The game writes the log to SKYRIM's Documents folder, not Enderal's (CLAUDE.md, Papyrus logging).
$log = Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'My Games\Skyrim Special Edition\Logs\Script\Papyrus.0.log'
if (-not (Test-Path $log)) { throw "no log at $log - is bEnableLogging=1 (and bEnableTrace=1) set in the MO2 PROFILE's Enderal.ini?" }
"log: $log  (written $((Get-Item $log).LastWriteTime))"
$pattern = [regex]::Escape("[$Tag]")
if ($ScriptPrefix) { $pattern += '|' + [regex]::Escape($ScriptPrefix) }
Get-Content $log | Select-String -Pattern $pattern | Select-Object -Last $Last | ForEach-Object { $_.Line }
