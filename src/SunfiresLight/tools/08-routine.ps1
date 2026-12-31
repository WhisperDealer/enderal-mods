#requires -Version 5.1
<#
.SYNOPSIS
  Adrian's day in the workshop: he works from 8 to 20, spends the evening in the study and the
  bedroom from 20 to 22, and sleeps in his bed from 22 to 8. Run after 02, 06 and 07: 02 rewrites
  his package list and the vendor faction, and 03 rewrites the cell.

.DESCRIPTION
  Packages (first valid one wins): the wander test, the two of the Sunfire experiment (stages 25 to
  29), then sleep, evening, work, and last the old enchanter package as a fallback.
    000A10 sleep    copy of SureAI's SuntempleTaliaSleep0x8 (doors stay unlocked)
    000A11 evening  copy of SandboxInCellWandering 14BF14, 500 round the marker 000A14
    000A12 work     the same, 650 round 000A13: enchanter, alchemy lab, writing chair, loft
    000A13-000A15   the packages' centre markers (persistent)
    000A16-000A1B   idle markers, so that he has something to do between benches
  He trades from 8 to 22: the vendor faction's hours, and two conditions on the barter line, which
  had none.
#>
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSCommandPath)))
$ref  = Join-Path $repo 'reference\base\Skyrim'
$tree = Join-Path $repo 'src\SunfiresLight\SunfiresLightESP'
$ESP  = "Master Tomes - Sunfire's Light.esp"
$enc  = New-Object System.Text.UTF8Encoding($false)
function Fk([int]$num) { '{0:X6}:{1}' -f $num, $ESP }
function Read-Text([string]$path) { if (-not (Test-Path -LiteralPath $path)) { throw "missing: $path" }; ([IO.File]::ReadAllText($path)) -replace "`r`n", "`n" }
function Write-Text([string]$path, [string]$text) { [IO.File]::WriteAllText($path, $text, $enc) }
function Sub([string]$text, [string]$pattern, [string]$with) {      # exactly one match, or the source changed shape
  $found = [regex]::Matches($text, "(?m)$pattern").Count; if ($found -ne 1) { throw "expected one match for '$pattern', found $found" }
  [regex]::Replace($text, "(?m)$pattern", $with.Replace('$', '$$'))
}
$WAKE = 8; $REST = 20; $BED = 22

# ---------------------------------------------------------------- packages
function Sandbox([int]$id, [string]$edid, [int]$hour, [int]$hours, [int]$marker, [int]$radius) {
  $pk = Read-Text (Join-Path $ref 'Packages\SandboxInCellWandering - 14BF14_Skyrim.esm.yaml')
  $pk = Sub $pk '^FormKey: .*$' "FormKey: $(Fk $id)"
  $pk = Sub $pk '^EditorID: .*$' "EditorID: $edid"
  $pk = Sub $pk '^Version2: \d+\n' ''
  $pk = Sub $pk '^ScheduleHour: -1$' "ScheduleHour: $hour"
  $pk = Sub $pk '^Unknown3: 0x000000$' "Unknown3: 0x000000`nScheduleDurationInMinutes: $($hours * 60)"
  $pk = Sub $pk '^        MutagenObjectType: LocationFallback\n        Type: NearSelf\n      Radius: 4096$' "        MutagenObjectType: LocationTarget`n        Link: $(Fk $marker)`n      Radius: $radius"
  $pk = Sub $pk '^- Key: 3\n  Value:\n    MutagenObjectType: PackageDataBool\n    Data: True$' "- Key: 3`n  Value:`n    MutagenObjectType: PackageDataBool"      # Allow Sleeping: only at night
  if ($pk -match '(?m)^Conditions:') { throw 'SandboxInCellWandering now has conditions of its own' }
  Write-Text (Join-Path $tree "Packages\$edid - $('{0:X6}' -f $id)_$ESP.yaml") $pk
}
Sandbox 0xA12 '_SFL_SunwrightWork8x12' $WAKE ($REST - $WAKE) 0xA13 650
Sandbox 0xA11 '_SFL_SunwrightEvening20x2' $REST ($BED - $REST) 0xA14 500

$sl = Read-Text (Join-Path $ref 'Packages\SuntempleTaliaSleep0x8 - 047E7F_Skyrim.esm.yaml')
$sl = Sub $sl '^FormKey: .*$' "FormKey: $(Fk 0xA10)"
$sl = Sub $sl '^EditorID: .*$' 'EditorID: _SFL_SunwrightSleep22x10'
if ($sl -match '(?m)^Version2: ') { $sl = Sub $sl '^Version2: \d+\n' '' }
$sl = Sub $sl '^- AllowIdleChatter\n' ''      # he talked in his sleep
$sl = Sub $sl '^ScheduleDayOfWeek: Any$' "ScheduleDayOfWeek: Any`nScheduleHour: $BED"
$sl = Sub $sl '^ScheduleDurationInMinutes: 480$' "ScheduleDurationInMinutes: $((24 - $BED + $WAKE) * 60)"
$sl = Sub $sl '^        MutagenObjectType: LocationKeyword\n        Link: 05D5E7:Skyrim\.esm\n      Radius: 500$' "        MutagenObjectType: LocationTarget`n        Link: $(Fk 0xA15)`n      Radius: 256"
if ($sl -match '(?m)^Conditions:') { throw 'SuntempleTaliaSleep0x8 now has conditions of its own' }
if ($sl -notmatch '(?m)^- Key: 15\n  Value:\n    MutagenObjectType: PackageDataBool\n-') { throw 'the sleep package now locks doors' }
Write-Text (Join-Path $tree "Packages\_SFL_SunwrightSleep22x10 - 000A10_$ESP.yaml") $sl

$npcPath = Join-Path $tree "Npcs\_SFL_AdrianSunwright - 000A00_$ESP.yaml"
$npc = Read-Text $npcPath
$order = 0xA0F, 0xA0B, 0xA0A, 0xA10, 0xA11, 0xA12, 0xA09
$npc = Sub $npc '^Packages:\n(?:- [^\n]+\n)+' ("Packages:`n" + (($order | ForEach-Object { "- $(Fk $_)`n" }) -join ''))
Write-Text $npcPath $npc

# ---------------------------------------------------------------- trading hours
$facPath = Join-Path $tree "Factions\_SFL_SunwrightVendorFaction - 000A01_$ESP.yaml"
$fac = Read-Text $facPath
$fac = Sub $fac '^  StartHour: \d+\n  EndHour: \d+$' "  StartHour: $WAKE`n  EndHour: $BED"
Write-Text $facPath $fac
$barPath = Join-Path $tree "DialogTopics\_SFL_Sunwright_BarterTopic - 000A42_$ESP\Responses\000A43_$ESP.yaml"
$bar = Read-Text $barPath
$hoursCond = "- MutagenObjectType: ConditionFloat`n  CompareOperator: GreaterThanOrEqualTo`n  Data:`n    MutagenObjectType: GetCurrentTimeConditionData`n  ComparisonValue: $WAKE`n- MutagenObjectType: ConditionFloat`n  CompareOperator: LessThan`n  Data:`n    MutagenObjectType: GetCurrentTimeConditionData`n  ComparisonValue: $BED`n"
if ($bar -match 'GetCurrentTimeConditionData') { if (-not $bar.Contains($hoursCond)) { throw 'the barter line has other hours: run 02 first' } }
else { $bar = Sub $bar '^Conditions:\n' "Conditions:`n$hoursCond" }
Write-Text $barPath $bar

# ---------------------------------------------------------------- markers
# Id, base, x, y, heading in degrees clockwise from north (+y), what he faces. All stand on the mesh.
$FLOOR = -8
$centres = @(
  @{ Id = 0xA13; Base = '00003B:Skyrim.esm'; X = -2330; Y = -1420; Deg = 0;   Edid = '_SFL_AdrianWorkCentre' }
  @{ Id = 0xA14; Base = '00003B:Skyrim.esm'; X = -1600; Y = -1500; Deg = 0;   Edid = '_SFL_AdrianEveningCentre' }
  @{ Id = 0xA15; Base = '00003B:Skyrim.esm'; X = -1425; Y = -1205; Deg = 0;   Edid = '_SFL_AdrianBedMarker' }
)
$idles = @(
  @{ Id = 0xA16; Base = '106A6E:Skyrim.esm'; Is = 'StudyMarker';                    X = -2200; Y = -1065; Deg = 0 }      # the middle bookcase of the library
  @{ Id = 0xA17; Base = '04831A:Skyrim.esm'; Is = 'StudyAndExamineIdleMarker';      X = -2010; Y = -1065; Deg = 0 }      # the east bookcase
  @{ Id = 0xA18; Base = '048319:Skyrim.esm'; Is = 'StudyAndCrossedArmsIdleMarker';  X = -2245; Y = -1655; Deg = 31 }     # the miniature Sunfire
  @{ Id = 0xA19; Base = '10A77C:Skyrim.esm'; Is = 'BookReadingIdleMarker02';        X = -1704; Y = -1950; Deg = 0 }      # reads, his back to the study's bookcase
  @{ Id = 0xA1A; Base = '07B8B5:Skyrim.esm'; Is = 'IdleHandsBehindBackIdleMarker';  X = -1665; Y = -1760; Deg = 170 }    # the globe in the study
  @{ Id = 0xA1B; Base = '10A77C:Skyrim.esm'; Is = 'BookReadingIdleMarker02';        X = -1620; Y = -1250; Deg = 180 }    # reads in the bedroom
)
foreach ($one in $idles) { $hexId = $one.Base.Substring(0, 6); if (-not (Test-Path -LiteralPath (Join-Path $ref "IdleMarkers\$($one.Is) - ${hexId}_Skyrim.esm.yaml"))) { throw "$hexId is not $($one.Is)" } }
$inv = [Globalization.CultureInfo]::InvariantCulture
function Ref-Yaml($one, [bool]$persistent) {
  $keep = if ($persistent) { "  MajorRecordFlagsRaw: 1024`n  EditorID: $($one.Edid)`n  SkyrimMajorRecordFlags:`n  - 0x400`n" } else { '' }
  $turn = if ($one.Deg) { "    Rotation: 0, 0, $([Math]::Round($one.Deg * [Math]::PI / 180, 6).ToString($inv))`n" } else { '' }
  $tail = if ($persistent) { "  MajorFlags:`n  - Persistent`n" } else { '' }
  "- MutagenObjectType: PlacedObject`n  FormKey: $(Fk $one.Id)`n$keep  Base: $($one.Base)`n  Placement:`n    Position: $($one.X), $($one.Y), $FLOOR`n$turn$tail"
}
$cellPath = Join-Path $tree "Cells\8\4\_SFL_SunwrightWorkshop - 000800_$ESP\RecordData.yaml"
$cell = Read-Text $cellPath
foreach ($one in $centres + $idles) { $cell = [regex]::Replace($cell, "(?ms)^- MutagenObjectType: \w+\n  FormKey: $([regex]::Escape((Fk $one.Id)))\n.*?(?=^- MutagenObjectType: |^Temporary:|\z)", '') }
$at = $cell.IndexOf("`nTemporary:`n"); if ($at -lt 0) { throw 'no Temporary: in the workshop' }
$cell = $cell.Insert($at + 1, (($centres | ForEach-Object { Ref-Yaml $_ $true }) -join ''))
$cell = $cell.TrimEnd("`n") + "`n" + (($idles | ForEach-Object { Ref-Yaml $_ $false }) -join '')
Write-Text $cellPath $cell
"routine: work $WAKE-$REST, evening $REST-$BED, sleep $BED-$WAKE; $($idles.Count) idle markers; trades $WAKE-$BED"
