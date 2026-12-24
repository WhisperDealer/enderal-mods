#requires -Version 5.1
# Rough offline transcript of voice takes (mp3 or wav): shows a spoken cue or a line cut short, not pronunciation.
param([Parameter(Mandatory)][string]$Dir, [string]$Match = '*')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Speech
$takes = @(Get-ChildItem -LiteralPath $Dir -File | Where-Object { $_.Extension -in '.mp3', '.wav' -and $_.BaseName -like $Match })
if ($takes.Count -eq 0) { throw "no takes match '$Match' in $Dir" }
foreach ($f in $takes) {
  $wav = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString('N') + '.wav')
  & ffmpeg -nostdin -loglevel error -y -i $f.FullName -ar 16000 -ac 1 $wav
  if ($LASTEXITCODE) { throw "ffmpeg failed on $($f.Name)" }
  $r = New-Object System.Speech.Recognition.SpeechRecognitionEngine ([Globalization.CultureInfo]'en-US')
  try {
    $r.LoadGrammar((New-Object System.Speech.Recognition.DictationGrammar)); $r.SetInputToWaveFile($wav)
    $text = @()
    while ($true) { $x = $null; try { $x = $r.Recognize() } catch { }; if (-not $x) { break }; $text += $x.Text }
  } finally { $r.Dispose(); Remove-Item -LiteralPath $wav }
  '{0,-16} {1}' -f $f.BaseName, ($text -join ' / ')
}
