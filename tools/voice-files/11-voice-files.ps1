#requires -Version 5.1
<#
.SYNOPSIS
  For one mod (-Mod SunfiresLight or WritingOnTheWall): turn the approved voice takes in Voice/source/<VoiceType>/<Line ID>.mp3|wav into the game's .fuz
  files under Sound/Voice/<plugin>/<VoiceType>/. Re-run after adding or replacing a take.

.DESCRIPTION
  Per take: trim the ends to ~0.2 s, bring it to SureAI's loudness, encode 48 kbps 44.1 kHz mono
  xWMA, generate the lip-sync from the line's text as the plugin has it, and fuze the two.
  Format and loudness were measured on SureAI's own VT_Male_Magister lines in `L - Voices.bsa`
  (spoken lines sit around -14 LUFS). Idle mutters are kept quieter.
  xwmaencode, LipGenerator and LIPFuzer come from the Skyrim SE Creation Kit; ffmpeg from PATH.

  Only new or replaced takes are converted; -Force redoes all (after changing a level or a table
  below). It refuses a take whose text changed since it was recorded: record the line again, or, if
  the change is not audible (a comma), pass the Line ID to -AcceptText.

  FILE NAME: <quest, 10 chars>_<topic, 15 chars>_<FormID, 8 hex>_<response>.fuz, the FormID of a
  light plugin written with its load index zeroed (seen working in game 2026-12-24).
#>
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Mod, [double]$SpokenLufs = -14, [double]$IdleLufs = -20, [double]$HushedLufs = -18, [switch]$Force, [string[]]$AcceptText = @())
. (Join-Path $PSScriptRoot 'voice-common.ps1')
. (Join-Path $repoRoot '.claude\config\tools.ps1')

$oneRead = @('A74', 'D9D', 'D9F', 'DA5', 'DB5', 'DD3', 'DB7', 'DC1', 'DC5', 'DDC', 'DDE', 'DC8')      # responses cut from one continuous read: one gain for all, or its build is flattened
$oneReadAcross = @(@('DF0', 'DF2', 'DF4', 'DF6', 'DF8'), @('E11', 'E15', 'E17'), @('E13', 'E19'), @('E31', 'E32'), @('E36', 'E37', 'E39'), @('ECE', 'ED2', 'ED6'), @('EDA', 'EDC', 'EDE'), @('ED0', 'ED4'), @('EF5', 'EF9', 'EFD', 'F01', 'F05', 'F09'), @('EF7', 'EFB', 'EFF', 'F03', 'F07'), @('F24', 'F2C', 'F32', 'F36', 'F3A', 'F3E', 'F42'), @('F26', 'F2A', 'F30', 'F34', 'F38', 'F3C', 'F40'), @('F28', 'F2E'), @('F62', 'F66', 'F6A', 'F6C', 'F70', 'F76', 'F78'), @('F60', 'F64', 'F68'), @('F6E', 'F72', 'F74'), @('F9A', 'FA2', 'FA6', 'FB0'), @('F96', 'F9E', 'FAA', 'FAC'), @('F98', 'F9C', 'FA0', 'FA4', 'FA8', 'FAE'), @('FCB', 'FD3', 'FDB', 'FDF', 'FE3'), @('FCF', 'FD7', 'FE1'), @('FC9', 'FCD', 'FD1', 'FD5', 'FD9', 'FDD'), @('FEB', 'FEF', 'FF3', 'FF7', 'FFB'), @('FED', 'FF1', 'FF5', 'FF9', 'FFD'), @('C6B', 'C6F', 'C73', 'C75', 'C79', 'C7B'), @('C69', 'C6D', 'C71', 'C77'), @('C31', 'C35', 'C39', 'C3D', 'C3F'), @('C49', 'C4D', 'C51', 'C55', 'C57'), @('C5B', 'C5F', 'C63', 'C65'), @('C33', 'C37', 'C3B'), @('C47', 'C4B', 'C4F', 'C53'), @('C59', 'C5D', 'C61', 'C67'), @('B43', 'BB3', 'BB5', 'BB7'), @('BB9', 'BBB', 'BBD'), @('B44', 'B5A', 'B6E', 'B45'), @('B62', 'B64', 'BC1'), @('BC3', 'BC3'), @('BC5', 'BC7'), @('B6A', 'B6C', 'B72'), @('B46', 'B7A', 'B7C', 'B7E'), @('BCB', 'BCF'), @('BA2', 'BA6', 'BAA'), @('B47', 'B82', 'B84'), @('B86', 'B88', 'B92', 'B94', 'B96', 'B98', 'B48'), @('B49', 'B4A', 'B4B', 'B4C'), @('BA4', 'BA8', 'BAC'), @('BD5', 'BD6', 'BD7'), @('BD8', 'BD9', 'BDA'))      # one continuous read spread over several infos: the Arcanist; the Quartermaster; the cook; the Mad Cook's hits and grunts
$hushed = @('A53_2', 'D99_1', 'D9A_1', 'E78_1', 'EAF_1', 'BC9_1')     # spoken almost in a whisper: not raised to full level
$spokenAs = @{ '6136' = 'sixty-one thirty-six'; 'Pyrean' = 'Pie-ree-an'; 'Apothecarius' = 'Apothecairius'; 'Myrad' = 'My-red'; 'Torius' = 'Tour-ree-us' }  # what the voice says where the subtitle differs (lip-sync)

$ckTools = Join-Path $Tools.skyrimSeRoot 'Tools'
$xwma = Assert-Tool (Join-Path $ckTools 'Audio\xwmaencode.exe') 'xwmaencode'
$lipGen = Assert-Tool (Join-Path $ckTools 'LipGen\LipGenerator\LipGenerator.exe') 'LipGenerator'
$fuzer = Assert-Tool (Join-Path $ckTools 'LipGen\LipFuzer\LIPFuzer.exe') 'LIPFuzer'
$ffmpeg = (Get-Command ffmpeg -ErrorAction Stop).Source

# ffmpeg reports on stderr, which PowerShell 5.1 turns into errors: go through cmd.
function Get-Lufs([string]$Path) {
  $out = cmd /c "`"`"$ffmpeg`" -hide_banner -nostats -i `"$Path`" -af ebur128 -f null - 2>&1`"" | Out-String
  $m = [regex]::Matches($out, 'I:\s+(-?[\d.]+) LUFS'); if ($m.Count -eq 0) { throw "no loudness for $Path" }
  [double]::Parse($m[$m.Count - 1].Groups[1].Value, [Globalization.CultureInfo]::InvariantCulture)
}

$lines = Get-PluginLines
$done = 0; $same = 0
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('mt-voice-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp | Out-Null
try {
  foreach ($vt in Get-ChildItem -LiteralPath $voiceSrc -Directory) {
    $dest = Join-Path $soundDir $vt.Name; New-Item -ItemType Directory -Force -Path $dest | Out-Null
    $takes = Get-Takes $vt.Name; $record = Read-Record $vt.Name; $todo = @{}; $want = @{}
    # everything that can be refused is refused before anything is written
    foreach ($k in $takes.Keys) {
      if (-not $lines.ContainsKey($k)) { throw "$k has a take, but the plugin has no such line" }
      $l = $lines[$k]; $want["$($l.Name).fuz"] = $true
      if (-not $l.NameProven) { throw "${k}: short EditorID, naming rule not proven for it" }
      if ($reuse.ContainsKey($k) -and $l.Text -cne $lines[$reuse[$k]].Text) { throw "$k no longer has the text of $($reuse[$k])" }
      $old = $record[$k]
      if ($old -and $old.Hash -eq $takes[$k].Hash -and $old.Text -cne $l.Text -and $AcceptText -notcontains $k) {
        throw "$k was recorded as `"$($old.Text)`" but the plugin now says `"$($l.Text)`": record it again, or pass -AcceptText $k"
      }
      if ($Force -or -not $old -or $old.Hash -ne $takes[$k].Hash -or $old.Text -cne $l.Text -or -not (Test-Path -LiteralPath (Join-Path $dest "$($l.Name).fuz"))) { $todo[$k] = $true }
    }
    $groupLufs = @{}
    foreach ($g in $oneRead) {
      $members = @($takes.Keys | Where-Object { $_ -like "${g}_*" })
      if (@($members | Where-Object { $todo.ContainsKey($_) }).Count -eq 0) { continue }
      foreach ($k in $members) { $todo[$k] = $true }
      $power = @($members | ForEach-Object { [Math]::Pow(10, (Get-Lufs $takes[$_].Path) / 10) })
      $groupLufs[$g] = 10 * [Math]::Log10(($power | Measure-Object -Average).Average)
    }
    foreach ($set in $oneReadAcross) {
      $members = @($takes.Keys | Where-Object { $set -contains $lines[$_].Id })
      if (@($members | Where-Object { $todo.ContainsKey($_) }).Count -eq 0) { continue }
      foreach ($k in $members) { $todo[$k] = $true }
      $power = @($members | ForEach-Object { [Math]::Pow(10, (Get-Lufs $takes[$_].Path) / 10) })
      foreach ($g in $set) { $groupLufs[$g] = 10 * [Math]::Log10(($power | Measure-Object -Average).Average) }
    }
    foreach ($k in @($todo.Keys | Sort-Object)) {
      $l = $lines[$k]; $name = $l.Name
      $target = if ($l.Idle) { $IdleLufs } elseif ($hushed -contains $k) { $HushedLufs } else { $SpokenLufs }
      $said = $l.Text; foreach ($w in $spokenAs.Keys) { $said = $said.Replace($w, $spokenAs[$w]) }
      $said = $said.Replace('"', '')
      # one folder per line: LIPFuzer's -i filter matched nothing on a full file name
      $work = Join-Path $tmp $name; New-Item -ItemType Directory -Path $work | Out-Null
      $trim = Join-Path $work 'trim.wav'; $wav = Join-Path $work "$name.wav"
      $cut = 'silenceremove=start_periods=1:start_threshold=-50dB:start_silence=0.2'
      & $ffmpeg -loglevel error -y -i $takes[$k].Path -af "$cut,areverse,$cut,areverse" -ar 44100 -ac 1 $trim
      if ($LASTEXITCODE) { throw "ffmpeg trim failed: $k" }
      $level = if ($groupLufs.ContainsKey($l.Id)) { $groupLufs[$l.Id] } else { Get-Lufs $trim }
      $gain = ($target - $level).ToString('0.00', [Globalization.CultureInfo]::InvariantCulture)
      & $ffmpeg -loglevel error -y -i $trim -af "volume=${gain}dB,alimiter=limit=0.89:level=false" -ar 44100 -ac 1 -c:a pcm_s16le $wav
      if ($LASTEXITCODE) { throw "ffmpeg gain failed: $k" }
      Remove-Item -LiteralPath $trim

      & $xwma -b 48000 $wav (Join-Path $work "$name.xwm") | Out-Null
      if ($LASTEXITCODE) { throw "xwmaencode failed: $k" }
      Push-Location (Split-Path -Parent $lipGen)
      try { $lipOut = & $lipGen $wav $said | Out-String } finally { Pop-Location }
      $lip = Join-Path $work "$name.lip"
      if (-not (Test-Path -LiteralPath $lip) -or (Get-Item -LiteralPath $lip).Length -lt 100) { throw "no lip-sync for ${k}: $lipOut" }
      $fuz = Join-Path $dest "$name.fuz"
      if (Test-Path -LiteralPath $fuz) { Remove-Item -LiteralPath $fuz }
      & $fuzer -s $work -d $dest --norec -v 1
      if (-not (Test-Path -LiteralPath $fuz)) { throw "LIPFuzer wrote nothing for $k" }
      '{0,-6} {1,7} dB  {2:0.0} LUFS  "{3}"' -f $k, $gain, (Get-Lufs $wav), $l.Text
      $record[$k] = [pscustomobject]@{ Hash = $takes[$k].Hash; Text = $l.Text }; Write-Record $vt.Name $record
      $done++
    }
    $same += $takes.Count - $todo.Count
    foreach ($k in @($record.Keys)) { if (-not $takes.ContainsKey($k)) { $record.Remove($k) } }
    Write-Record $vt.Name $record
    foreach ($f in Get-ChildItem -LiteralPath $dest -File) { if (-not $want.ContainsKey($f.Name)) { Remove-Item -LiteralPath $f.FullName; "removed left-over $($f.Name)" } }
  }
} finally { Remove-Item -LiteralPath $tmp -Recurse -Force }
"$done voice files written, $same unchanged"
