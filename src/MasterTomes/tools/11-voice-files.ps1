#requires -Version 5.1
<#
.SYNOPSIS
  Turn the approved voice takes in Voice/source/<VoiceType>/<Line ID>.mp3|wav into the game's .fuz
  files under Sound/Voice/Master Tomes.esp/<VoiceType>/. Re-run after adding a take.

.DESCRIPTION
  Per take: trim the ends to ~0.2 s, bring it to SureAI's loudness, encode 48 kbps 44.1 kHz mono
  xWMA, generate the lip-sync from the line's text as the plugin has it, and fuze the two.
  Format and loudness were measured on SureAI's own VT_Male_Magister lines in `L - Voices.bsa`
  (spoken lines sit around -14 LUFS). Idle mutters are kept quieter.
  xwmaencode, LipGenerator and LIPFuzer come from the Skyrim SE Creation Kit; ffmpeg from PATH.

  FILE NAME: <quest, 10 chars>_<topic, 15 chars>_<FormID, 8 hex>_<response>.fuz, the FormID of a
  light plugin written with its load index zeroed.
#>
[CmdletBinding()]
param([double]$SpokenLufs = -14, [double]$IdleLufs = -20, [double]$HushedLufs = -18)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$modDir = Split-Path -Parent $PSScriptRoot
$repo = Split-Path -Parent (Split-Path -Parent $modDir)
. (Join-Path $repo '.claude\config\tools.ps1')
$esp = 'Master Tomes.esp'
# lines that share another line's recording (VOICE-SCRIPT.md, "reused"); the text must be the same
$reuse = @{ 'A6E_4' = 'A6C_1'; 'A5D_1' = 'A5B_1'; 'A5F_1' = 'A5B_1'; 'A61_1' = 'A5B_1'; 'A63_1' = 'A5B_1' }
$oneRead = @('A74')                              # responses cut from one continuous read: one gain for all, or its build is flattened
$hushed = @('A53_2')                              # spoken almost in a whisper: not raised to full level
$spokenAs = @{ '6136' = 'sixty-one thirty-six'; 'Pyrean' = 'Pie-ree-an' }  # what the voice says where the subtitle differs (lip-sync)
$ckTools = Join-Path $Tools.skyrimSeRoot 'Tools'
$xwma = Assert-Tool (Join-Path $ckTools 'Audio\xwmaencode.exe') 'xwmaencode'
$lipGen = Assert-Tool (Join-Path $ckTools 'LipGen\LipGenerator\LipGenerator.exe') 'LipGenerator'
$fuzer = Assert-Tool (Join-Path $ckTools 'LipGen\LipFuzer\LIPFuzer.exe') 'LIPFuzer'
$ffmpeg = (Get-Command ffmpeg -ErrorAction Stop).Source

function Read-Utf8([string]$Path) { [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8) }
function Get-Field([string]$Text, [string]$Name) {
  $m = [regex]::Match($Text, "(?m)^${Name}: (.+?)\r?$"); if (-not $m.Success) { throw "no $Name field" }
  $m.Groups[1].Value
}
# ffmpeg reports on stderr, which PowerShell 5.1 turns into errors: go through cmd.
function Get-Lufs([string]$Path) {
  $out = cmd /c "`"`"$ffmpeg`" -hide_banner -nostats -i `"$Path`" -af ebur128 -f null - 2>&1`"" | Out-String
  $m = [regex]::Matches($out, 'I:\s+(-?[\d.]+) LUFS'); if ($m.Count -eq 0) { throw "no loudness for $Path" }
  [double]::Parse($m[$m.Count - 1].Groups[1].Value, [Globalization.CultureInfo]::InvariantCulture)
}

$quests = @{}
foreach ($f in Get-ChildItem -LiteralPath (Join-Path $modDir 'MasterTomesESP\Quests') -Filter *.yaml -Recurse) {
  $t = Read-Utf8 $f.FullName
  if ($t -match '(?m)^FormKey: ' -and $t -match '(?m)^EditorID: ') { $quests[(Get-Field $t 'FormKey')] = Get-Field $t 'EditorID' }
}

$tmp = Join-Path ([IO.Path]::GetTempPath()) ('mt-voice-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp | Out-Null
$count = 0
try {
  foreach ($vt in Get-ChildItem -LiteralPath (Join-Path $modDir 'Voice\source') -Directory) {
    $dest = Join-Path $modDir "Sound\Voice\$esp\$($vt.Name)"
    if (Test-Path -LiteralPath $dest) { Remove-Item -LiteralPath $dest -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $dest | Out-Null
    $work1 = @(); $textOf = @{}
    foreach ($f in Get-ChildItem -LiteralPath $vt.FullName -File) { $work1 += [pscustomobject]@{ LineId = $f.BaseName; Name = $f.Name; FullName = $f.FullName } }
    foreach ($k in @($reuse.Keys | Sort-Object)) {
      $src = @($work1 | Where-Object { $_.LineId -eq $reuse[$k] })
      if ($src.Count -eq 1) { $work1 += [pscustomobject]@{ LineId = $k; Name = "$k (from $($src[0].Name))"; FullName = $src[0].FullName } }
    }
    $groupLufs = @{}
    foreach ($g in $oneRead) {
      $power = @($work1 | Where-Object { $_.LineId -like "${g}_*" } | ForEach-Object { [Math]::Pow(10, (Get-Lufs $_.FullName) / 10) })
      if ($power.Count) { $groupLufs[$g] = 10 * [Math]::Log10(($power | Measure-Object -Average).Average) }
    }
    foreach ($take in $work1) {
      if ($take.LineId -notmatch '^([0-9A-F]{3})_(\d+)$') { throw "$($take.Name) is not named by its Line ID" }
      $id = $Matches[1]; $num = $Matches[2]
      $info = @(Get-ChildItem -LiteralPath (Join-Path $modDir 'MasterTomesESP\DialogTopics') -Recurse -Filter "000${id}_$esp.yaml")
      if ($info.Count -ne 1) { throw "$($take.Name): $($info.Count) infos with that FormID" }
      $body = Read-Utf8 $info[0].FullName
      $m = [regex]::Match($body, "(?ms)^  ResponseNumber: $num\r?$.*?^      String: (.+?)\r?$")
      if (-not $m.Success) { throw "$($take.Name): response $num not found" }
      $line = $m.Groups[1].Value.Trim()
      if ($line[0] -eq '"') { $line = $line.Substring(1, $line.Length - 2).Replace('\"', '') }
      elseif ($line[0] -eq "'") { $line = $line.Substring(1, $line.Length - 2).Replace("''", "'") }
      $textOf[$take.LineId] = $line
      if ($reuse.ContainsKey($take.LineId) -and $textOf[$reuse[$take.LineId]] -cne $line) { throw "$($take.LineId) no longer has the text of $($reuse[$take.LineId])" }
      $said = $line; foreach ($k in $spokenAs.Keys) { $said = $said.Replace($k, $spokenAs[$k]) }
      $topic = Read-Utf8 (Join-Path (Split-Path -Parent (Split-Path -Parent $info[0].FullName)) 'RecordData.yaml')
      $q = $quests[(Get-Field $topic 'Quest')]; if (-not $q) { throw "$($take.Name): unknown quest" }
      $te = Get-Field $topic 'EditorID'
      if ($q.Length -lt 10 -or $te.Length -lt 15) { throw "$($take.Name): short EditorID, naming rule not proven for it" }
      $name = '{0}_{1}_00000{2}_{3}' -f $q.Substring(0, 10), $te.Substring(0, 15), $id, $num
      $target = $SpokenLufs; if ($topic -match '(?m)^Subtype: Idle\r?$') { $target = $IdleLufs } elseif ($hushed -contains $take.LineId) { $target = $HushedLufs }

      # one folder per line: LIPFuzer's -i filter matched nothing on a full file name
      $work = Join-Path $tmp $name; New-Item -ItemType Directory -Path $work | Out-Null
      $trim = Join-Path $work 'trim.wav'; $wav = Join-Path $work "$name.wav"
      $cut = 'silenceremove=start_periods=1:start_threshold=-50dB:start_silence=0.2'
      & $ffmpeg -loglevel error -y -i $take.FullName -af "$cut,areverse,$cut,areverse" -ar 44100 -ac 1 $trim
      if ($LASTEXITCODE) { throw "ffmpeg trim failed: $($take.Name)" }
      $level = if ($groupLufs.ContainsKey($id)) { $groupLufs[$id] } else { Get-Lufs $trim }
      $gain = ($target - $level).ToString('0.00', [Globalization.CultureInfo]::InvariantCulture)
      & $ffmpeg -loglevel error -y -i $trim -af "volume=${gain}dB,alimiter=limit=0.89:level=false" -ar 44100 -ac 1 -c:a pcm_s16le $wav
      if ($LASTEXITCODE) { throw "ffmpeg gain failed: $($take.Name)" }
      Remove-Item -LiteralPath $trim

      & $xwma -b 48000 $wav (Join-Path $work "$name.xwm") | Out-Null
      if ($LASTEXITCODE) { throw "xwmaencode failed: $($take.Name)" }
      Push-Location (Split-Path -Parent $lipGen)
      try { $lipOut = & $lipGen $wav $said | Out-String } finally { Pop-Location }
      $lip = Join-Path $work "$name.lip"
      if (-not (Test-Path -LiteralPath $lip) -or (Get-Item -LiteralPath $lip).Length -lt 100) { throw "no lip-sync for $($take.Name): $lipOut" }
      & $fuzer -s $work -d $dest --norec -v 1
      $fuz = Get-Item -LiteralPath (Join-Path $dest "$name.fuz")
      '{0,-6} {1,7} dB  {2:0.0} LUFS  lip {3} B  {4}  "{5}"' -f $take.LineId, $gain, (Get-Lufs $wav), (Get-Item -LiteralPath $lip).Length, $fuz.Name, $line
      $count++
    }
  }
} finally { Remove-Item -LiteralPath $tmp -Recurse -Force }
if ($count -eq 0) { throw 'no takes found' }
"$count voice files written"
