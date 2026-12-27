#requires -Version 5.1
# Shared by 11-voice-files.ps1 and 12-verify-voice.ps1: the plugin's lines, their file names, and
# the record of what each take was made from (Voice/<VoiceType>.takes.tsv: Line ID, SHA-256 of the
# take, text). Dot-source it, with $Mod set to the folder under src/ (SunfiresLight, WritingOnTheWall).
# The tables here and in 11 are keyed by line ID; the two mods' IDs do not overlap.
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$modDir = Join-Path $repoRoot "src\$Mod"
$espTree = Join-Path $modDir "${Mod}ESP"
if (-not (Test-Path -LiteralPath $espTree)) { throw "no plugin tree at $espTree" }
$esp = [regex]::Match([IO.File]::ReadAllText((Join-Path $espTree 'RecordData.yaml')), '(?m)^ModKey: (.+?)\r?$').Groups[1].Value
if (-not $esp) { throw "no ModKey in $espTree" }
$voiceSrc = Join-Path $modDir 'Voice\source'
$soundDir = Join-Path $modDir "Sound\Voice\$esp"
$utf8 = [Text.UTF8Encoding]::new($false)

# lines that share another line's recording (VOICE-SCRIPT.md, "reused"); the text must be the same
$reuse = @{
  'A6E_4' = 'A6C_1'; 'A5D_1' = 'A5B_1'; 'A5F_1' = 'A5B_1'; 'A61_1' = 'A5B_1'; 'A63_1' = 'A5B_1'   # Adrian
  'DD3_1' = 'DB5_1'; 'DD3_2' = 'DB5_2'; 'DD3_3' = 'DB5_3'; 'DCC_1' = 'DCA_1'; 'DCE_1' = 'DCA_1'   # Talia
  'B86_3' = 'B84_2'; 'B88_3' = 'B84_2'; 'B96_1' = 'B94_1'; 'B98_1' = 'B94_1'; 'BC7_2' = 'BC5_2'; 'BC7_3' = 'BC5_3'   # Isra
}

function Read-Utf8([string]$Path) { [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8) }
function Get-Field([string]$Text, [string]$Name) {
  $m = [regex]::Match($Text, "(?m)^${Name}: (.+?)\r?$"); if (-not $m.Success) { throw "no $Name field" }
  $m.Groups[1].Value
}

# Line ID ("A46_1") -> every response in the plugin
function Get-PluginLines {
  $quests = @{}
  foreach ($f in Get-ChildItem -LiteralPath (Join-Path $espTree 'Quests') -Filter *.yaml -Recurse) {
    $t = Read-Utf8 $f.FullName
    if ($t -match '(?m)^FormKey: ' -and $t -match '(?m)^EditorID: ') { $quests[(Get-Field $t 'FormKey')] = Get-Field $t 'EditorID' }
  }
  $all = @{}
  foreach ($d in Get-ChildItem -LiteralPath (Join-Path $espTree 'DialogTopics') -Directory) {
    $dir = Join-Path $d.FullName 'Responses'; if (-not (Test-Path -LiteralPath $dir)) { continue }
    $topic = Read-Utf8 (Join-Path $d.FullName 'RecordData.yaml')
    $te = Get-Field $topic 'EditorID'; $q = $quests[(Get-Field $topic 'Quest')]
    if (-not $q) { throw "$te names an unknown quest" }
    foreach ($f in Get-ChildItem -LiteralPath $dir -Filter "000*_$esp.yaml") {
      $body = Read-Utf8 $f.FullName; $id = $f.Name.Substring(3, 3)
      $npcs = @([regex]::Matches($body, 'MutagenObjectType: GetIsIDConditionData\r?\n\s+Object: (\S.*?)\r?\n') | ForEach-Object { $_.Groups[1].Value })
      # the English text: a line copied from SureAI holds every language, Chinese first
      $found = [regex]::Matches($body, '(?ms)^  ResponseNumber: (\d+)\r?$.*?^    - Language: English\r?\n      String: (.+?)\r?$')
      if ($found.Count -ne [regex]::Matches($body, '(?m)^  ResponseNumber: ').Count) { throw "$($f.Name): a response has no text this script can read" }
      foreach ($m in $found) {
        $line = $m.Groups[2].Value.Trim()
        if ($line -match '^[|>]') { throw "$($f.Name): block-style text is not supported" }
        if ($line[0] -eq '"') { $line = $line.Substring(1, $line.Length - 2).Replace('\"', '"') }
        elseif ($line[0] -eq "'") { $line = $line.Substring(1, $line.Length - 2).Replace("''", "'") }
        $num = $m.Groups[1].Value
        $all["${id}_$num"] = [pscustomobject]@{
          LineId = "${id}_$num"; Id = $id; Text = $line; Npcs = $npcs; Idle = ($topic -match '(?m)^Subtype: Idle\r?$')
          # 14 letters with a longer quest: SureAI's NQ10_Elfride + NQ10_ElfridePA is nq10_elfri_nq10_elfridepa (2 files).
          # Not proven: a pair of 25 letters or fewer keeps the whole quest name (banditdialogue_targetlost).
          NameProven = ($q.Length -ge 10 -and ($te.Length -ge 15 -or ($te.Length -eq 14 -and $q.Length -ge 12)))
          Name = '{0}_{1}_00000{2}_{3}' -f $q.Substring(0, [Math]::Min(10, $q.Length)), $te.Substring(0, [Math]::Min(15, $te.Length)), $id, $num
        }
      }
    }
  }
  $all
}

# Line ID -> take file, for one voice type, reused lines included
function Get-Takes([string]$VoiceType) {
  $takes = @{}
  foreach ($f in Get-ChildItem -LiteralPath (Join-Path $voiceSrc $VoiceType) -File) {
    if ($f.Name -notmatch '^[0-9A-F]{3}_\d+\.(mp3|wav)$') { throw "$($f.Name) is not named by its Line ID" }
    if ($takes.ContainsKey($f.BaseName)) { throw "two takes for $($f.BaseName)" }
    $takes[$f.BaseName] = [pscustomobject]@{ LineId = $f.BaseName; Path = $f.FullName; Hash = (Get-FileHash -LiteralPath $f.FullName).Hash }
  }
  foreach ($k in $reuse.Keys) {
    if ($takes.ContainsKey($reuse[$k]) -and -not $takes.ContainsKey($k)) {
      $s = $takes[$reuse[$k]]; $takes[$k] = [pscustomobject]@{ LineId = $k; Path = $s.Path; Hash = $s.Hash }
    }
  }
  $takes
}

function Get-RecordPath([string]$VoiceType) { Join-Path $modDir "Voice\$VoiceType.takes.tsv" }
function Read-Record([string]$VoiceType) {
  $r = @{}; $p = Get-RecordPath $VoiceType
  if (Test-Path -LiteralPath $p) {
    foreach ($l in [IO.File]::ReadAllLines($p, $utf8)) { if ($l) { $c = $l.Split("`t"); $r[$c[0]] = [pscustomobject]@{ Hash = $c[1]; Text = $c[2] } } }
  }
  $r
}
function Write-Record([string]$VoiceType, [hashtable]$Record) {
  [IO.File]::WriteAllLines((Get-RecordPath $VoiceType), [string[]]@($Record.Keys | Sort-Object | ForEach-Object { "$_`t$($Record[$_].Hash)`t$($Record[$_].Text)" }), $utf8)
}
