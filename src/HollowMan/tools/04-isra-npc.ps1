#requires -Version 5.1
<#
.SYNOPSIS
  Isra Candlewick: the woman, her shop and its stock, and Corvan's voice. After 01 and 03, before 05.
.DESCRIPTION
  FACE AND VOICE. A Traits template on _00E_MQ16_SC01_Mother 14712C (user, 2026-12-27), seen in one scene of
  MQ16. The record is hers, without the vision script and the frightened mood. Voice type VT_Visions comes with
  the template; nothing of ours is recorded yet.
  SHOP. Faction and chest in the shape of Torius's. Two lists on her own hook: every Entropy tome below Master,
  each from the level in its EditorID, and the 12 Master tomes behind a Global (the chance of nothing: 100 until
  the quest ends). The Mythical Summon Abomination stays a rare find elsewhere.
  CORVAN is never placed. The scene makes him, unseen, and deletes him, so that a load cannot leave him behind.
#>
. (Join-Path $PSScriptRoot 'thm-common.ps1')
$sky = Join-Path $ref 'Skyrim'; $fsTree = Join-Path $ref 'EnderalFS'
if (@(Get-ChildItem (Join-Path $fsTree 'Npcs') -Filter '*14712C_*').Count) { throw 'FS now overrides 14712C' }
$who = Read-Text (Find-Record $sky 'Npcs' '14712C')
$who = Sub $who '^FormKey: .+$' "FormKey: $(Fk $ID.Isra)"
$who = Sub $who '^EditorID: .+$' 'EditorID: _THM_IsraCandlewick'
$who = Sub $who '^Version2: \d+\n' ''
$who = Sub $who '(?s)^VirtualMachineAdapter:\n.*?(?=^ObjectBounds:)' ''
$who = Sub $who '^  - Female\n' "  - Female`n  - Essential`n  - Unique`n"
$who = Sub $who '^    Level: 1$' '    Level: 30'
$who = Sub $who '^(  DispositionBase: 35\n)' "`$1  TemplateFlags:`n  - Traits`nFactions:`n- Faction: $(Fk $ID.VendorFaction)`n  Fluff: 0x000000`n"
$who = Sub $who '^(Voice: .+\n)' "`$1Template: 14712C:Skyrim.esm`n"
$who = Sub $who '^  Mood: Fear\n' ''
$who = Sub $who '^(Class: .+\n)' "Packages:`n- $(Fk $ID.WalkPackage)`n- $(Fk $ID.SleepPackage)`n- $(Fk $ID.SitPackage)`n- $(Fk $ID.CounterPackage)`n`$1"
$who = Name-Block $who 'Isra Candlewick'
$who = Sub $who '^DefaultOutfit: .+$' 'DefaultOutfit: 0D93ED:Skyrim.esm'       # 03E_Wildmagieroutfit
Write-Text (Path-Of 'Npcs' '_THM_IsraCandlewick' $ID.Isra) $who

# Corvan: a voice. 0230C1's Arcanist voice, no outfit, no package that moves him.
$cv = Read-Text (Find-Record $sky 'Npcs' '14712C')
$donor = Read-Text (Find-Record $sky 'Npcs' '0230C1'); if ($donor -match '(?m)^  - Female$' -or $donor -match '(?m)^Template: ') { throw '0230C1 changed' }
$cv = Sub $cv '^FormKey: .+$' "FormKey: $(Fk $ID.Corvan)"; $cv = Sub $cv '^EditorID: .+$' 'EditorID: _THM_CorvanVoice'
$cv = Sub $cv '^Version2: \d+\n' ''; $cv = Sub $cv '(?s)^VirtualMachineAdapter:\n.*?(?=^ObjectBounds:)' ''
$cv = Sub $cv '^  Flags:\n  - Female\n' ''; $cv = Sub $cv '^(  DispositionBase: 35\n)' "`$1  TemplateFlags:`n  - Traits`n"
foreach ($k in 'Voice', 'Race') { $cv = Sub $cv "^${k}: .+$" ([regex]::Match($donor, "(?m)^${k}: .+$").Value) }
$cv = Sub $cv '^(Voice: .+\n)' "`$1Template: 0230C1:Skyrim.esm`n"; $cv = Sub $cv '^  Mood: Fear\n' ''
$cv = Sub $cv '^DefaultOutfit: .+\n' ''
$cv = Sub $cv '(?s)^HeadParts:\n.*?(?=^NAM5:)' ''; $cv = [regex]::Replace($cv, '(?ms)^HeadTexture: .*\z', '')
$cv = Name-Block $cv 'Corvan'
Write-Text (Path-Of 'Npcs' '_THM_CorvanVoice' $ID.Corvan) $cv

# ---------------------------------------------------------------- packages
# SandboxInCellWandering, but round her table: she stays within 120 units of the marker behind it.
$ct = Read-Text (Find-Record $sky 'Packages' '14BF14')
$ct = Sub $ct '^FormKey: .+$' "FormKey: $(Fk $ID.CounterPackage)"; $ct = Sub $ct '^EditorID: .+$' 'EditorID: _THM_IsraKeepShop'; $ct = Sub $ct '^Version2: \d+\n' ''
$ct = Sub $ct '^        MutagenObjectType: LocationFallback\n        Type: NearSelf\n      Radius: 4096$' "        MutagenObjectType: LocationTarget`n        Link: $(Fk $ID.Counter)`n      Radius: 120"
if ($ct -match '(?m)^Conditions:') { throw '14BF14 has conditions now' }
Write-Text (Path-Of 'Packages' '_THM_IsraKeepShop' $ID.CounterPackage) $ct
$pk = Read-Text (Find-Record $sky 'Packages' '13C401')     # _00E_DijaamWalkToDesk_Pkg; without its OwnerQuest, as Adrian's
$pk = Sub $pk '^FormKey: .+$' "FormKey: $(Fk $ID.WalkPackage)"; $pk = Sub $pk '^EditorID: .+$' 'EditorID: _THM_IsraWalkToDesk'
$pk = [regex]::Replace($pk, '(?m)^Version2: \d+\n', ''); $pk = Sub $pk '^OwnerQuest: .+\n' ''; $pk = Sub $pk '^PreferredSpeed: FastWalk$' 'PreferredSpeed: Walk'
$pk = Sub $pk '^        Link: 13C3FE:Skyrim\.esm$' "        Link: $(Fk $ID.Stand)"
if ($pk -match '(?m)^Conditions:') { throw '13C401 has conditions now' }
$pk = $pk.TrimEnd("`n") + "`nConditions:`n" + (Cond-Stage (Fk $ID.Quest) 'GreaterThanOrEqualTo' 50) + (Cond-Stage (Fk $ID.Quest) 'LessThan' 100)
Write-Text (Path-Of 'Packages' '_THM_IsraWalkToDesk' $ID.WalkPackage) $pk

# Her day: in her chair at the long table from 8 to 22, in bed from 22 to 8. The quest's walk comes first in her
# list, and _THM_IsraKeepShop last, for when the chair is taken. Both are SureAI's own, with other targets and hours.
$WAKE = 8; $BED = 22
$st = Read-Text (Find-Record $sky 'Packages' '07DBED')     # _00E_Bauernkueste_Kath_Sit1
$st = Sub $st '^FormKey: .+$' "FormKey: $(Fk $ID.SitPackage)"; $st = Sub $st '^EditorID: .+$' 'EditorID: _THM_IsraSitAtDesk8x14'; $st = Sub $st '^Version2: \d+\n' ''
$st = Sub $st '^PreferredSpeed: Run$' 'PreferredSpeed: Walk'
$st = Sub $st '^ScheduleHour: 20$' "ScheduleHour: $WAKE"; $st = Sub $st '^ScheduleDurationInMinutes: 240$' "ScheduleDurationInMinutes: $(($BED - $WAKE) * 60)"
$st = Sub $st '^      Reference: 07E97F:Skyrim\.esm$' "      Reference: $(Fk $ID.Chair)"
if ($st -match '(?m)^Conditions:') { throw '07DBED has conditions now' }
Write-Text (Path-Of 'Packages' '_THM_IsraSitAtDesk8x14' $ID.SitPackage) $st
$sl = Read-Text (Find-Record $sky 'Packages' '047E7F')     # SuntempleTaliaSleep0x8, as Adrian's: the doors stay unlocked
$sl = Sub $sl '^FormKey: .+$' "FormKey: $(Fk $ID.SleepPackage)"; $sl = Sub $sl '^EditorID: .+$' 'EditorID: _THM_IsraSleep22x10'; $sl = [regex]::Replace($sl, '(?m)^Version2: \d+\n', '')
$sl = Sub $sl '^PreferredSpeed: Run$' 'PreferredSpeed: Walk'
$sl = Sub $sl '^- AllowIdleChatter\n' ''                   # Adrian talks in his sleep
$sl = Sub $sl '^ScheduleDayOfWeek: Any$' "ScheduleDayOfWeek: Any`nScheduleHour: $BED"
$sl = Sub $sl '^ScheduleDurationInMinutes: 480$' "ScheduleDurationInMinutes: $((24 - $BED + $WAKE) * 60)"
$sl = Sub $sl '^        MutagenObjectType: LocationKeyword\n        Link: 05D5E7:Skyrim\.esm\n      Radius: 500$' "        MutagenObjectType: LocationTarget`n        Link: $(Fk $ID.BedMarker)`n      Radius: 256"
if ($sl -match '(?m)^Conditions:') { throw '047E7F has conditions now' }
if ($sl -notmatch '(?m)^- Key: 15\n  Value:\n    MutagenObjectType: PackageDataBool\n-') { throw 'the sleep package now locks doors' }
Write-Text (Path-Of 'Packages' '_THM_IsraSleep22x10' $ID.SleepPackage) $sl

# ---------------------------------------------------------------- shop
$fa = Read-Text (Find-Record $sky 'Factions' '0F76C8')
$fa = Sub $fa '^FormKey: .+$' "FormKey: $(Fk $ID.VendorFaction)"; $fa = Sub $fa '^EditorID: .+$' 'EditorID: _THM_IsraVendorFaction'; $fa = [regex]::Replace($fa, '(?m)^Version2: \d+\n', '')
$fa = Sub $fa '(?s)^Relations:\n.*?(?=^Flags:)' ''
$fa = Sub $fa '^VendorBuySellList: .+$' 'VendorBuySellList: 0E7621:Skyrim.esm'      # VendorMagicStuff, as the Shrouded Mages
$fa = Sub $fa '^MerchantContainer: .+$' "MerchantContainer: $(Fk $ID.ChestRef)"
$fa = Sub $fa '^  StartHour: .+\n' ''; $fa = Sub $fa '^  EndHour: .+$' '  EndHour: 24'
$fa = Sub $fa '(?s)^VendorLocation:\n.*\z' "VendorLocation:`n  Target:`n    MutagenObjectType: LocationCell`n    Link: $(Fk $ID.ShopCell)`n"
Write-Text (Path-Of 'Factions' '_THM_IsraVendorFaction' $ID.VendorFaction) $fa

$spells = @{}; $books = @{}
foreach ($d in $sky, $fsTree) { foreach ($g in 'Spells', 'Books') { foreach ($f in [IO.Directory]::GetFiles((Join-Path $d $g))) {
  $m = [regex]::Match([IO.Path]::GetFileName($f), '^(.*) - ([0-9A-F]{6})_(.+?)\.yaml$'); if (-not $m.Success) { continue }
  $key = "$($m.Groups[2].Value):$($m.Groups[3].Value)"; if ($g -eq 'Spells') { $spells[$key] = $f } else { $books[$key] = @{ File = $f; Edid = $m.Groups[1].Value } } } } }
$tier = @{}
foreach ($f in [IO.Directory]::GetFiles((Join-Path $sky 'Perks'), 'Conjuration*')) { $m = [regex]::Match([IO.Path]::GetFileName($f), '^Conjuration(Novice00|Apprentice25|Adept50|Expert75|Master100) - ([0-9A-F]{6})_Skyrim'); if ($m.Success) { $tier["$($m.Groups[2].Value):Skyrim.esm"] = $m.Groups[1].Value } }
if ($tier.Count -ne 5) { throw "expected 5 Conjuration tier perks, found $($tier.Count)" }
# One-of-a-kind finds she must not undercut: the piglet is the reward of "Cuthbert's Legacy" (FS_NQ07), the panda lies only in the
# Sun Temple storage's secret chest (02E3B3). Nothing else in the game has either.
$uniqueTomes = @('01C910:Enderal - Forgotten Stories.esm', '02E3B2:Enderal - Forgotten Stories.esm'); $rewardsLeftOut = @()
$tomes = @()
foreach ($k in $books.Keys) {
  $m = [regex]::Match((Read-Text $books[$k].File), '(?m)^\s*Spell: ([0-9A-F]{6}:.+)$'); if (-not $m.Success -or -not $spells.ContainsKey($m.Groups[1].Value)) { continue }
  $h = [regex]::Match((Read-Text $spells[$m.Groups[1].Value]), '(?m)^\s*HalfCostPerk: ([0-9A-F]{6}:.+)$'); if (-not $h.Success -or -not $tier.ContainsKey($h.Groups[1].Value)) { continue }
  $lv = [regex]::Match($books[$k].Edid, '^_(\d+)E_'); if (-not $lv.Success) { "  no level prefix, left out: $($books[$k].Edid)"; continue }
  if ($books[$k].Edid -match 'Mystical') { "  Mythical, left out: $($books[$k].Edid)"; continue }
  if ($uniqueTomes -contains $k) { "  one of a kind, left out: $($books[$k].Edid)"; $rewardsLeftOut += $k; continue }
  $tomes += [pscustomobject]@{ Key = $k; Edid = $books[$k].Edid; Level = [int]$lv.Groups[1].Value; Tier = $tier[$h.Groups[1].Value] }
}
$master = @($tomes | Where-Object { $_.Tier -eq 'Master100' } | Sort-Object Level, Edid); $lower = @($tomes | Where-Object { $_.Tier -ne 'Master100' } | Sort-Object Level, Edid)
if ($master.Count -ne 12) { throw "expected 12 Master tomes, found $($master.Count): $($master.Edid -join ', ')" }
if ($rewardsLeftOut.Count -ne $uniqueTomes.Count) { throw "left out $($rewardsLeftOut.Count) one-of-a-kind tomes, expected $($uniqueTomes.Count)" }
if ($lower.Count -lt 45) { throw "only $($lower.Count) tomes below Master" }
$t = "FormKey: $(Fk $ID.Stock)`nEditorID: _THM_Isra_EntropyTomes`nFlags:`n- CalculateFromAllLevelsLessThanOrEqualPlayer`n- UseAll`nEntries:`n"
foreach ($o in $lower) { $t += "- Data:`n    Level: $($o.Level)`n    Reference: $($o.Key)`n    Count: 1`n" }
Write-Text (Path-Of 'LeveledItems' '_THM_Isra_EntropyTomes' $ID.Stock) $t
$t = "FormKey: $(Fk $ID.MasterStock)`nEditorID: _THM_Isra_MasterTomes`nGlobal: $(Fk $ID.MasterGlobal)`nFlags:`n- UseAll`nEntries:`n"
foreach ($o in $master) { $t += "- Data:`n    Level: 1`n    Reference: $($o.Key)`n    Count: 1`n" }
Write-Text (Path-Of 'LeveledItems' '_THM_Isra_MasterTomes' $ID.MasterStock) $t
Write-Text (Path-Of 'Globals' '_THM_MasterStockChanceNone' $ID.MasterGlobal) "MutagenObjectType: GlobalShort`nFormKey: $(Fk $ID.MasterGlobal)`nEditorID: _THM_MasterStockChanceNone`nData: 100`n"
$t = "FormKey: $(Fk $ID.Hook)`nEditorID: _THM_Isra_CustomMerchandise`nFlags:`n- UseAll`nEntries:`n"
foreach ($n in $ID.Stock, $ID.MasterStock) { $t += "- Data:`n    Level: 1`n    Reference: $(Fk $n)`n    Count: 1`n" }
Write-Text (Path-Of 'LeveledItems' '_THM_Isra_CustomMerchandise' $ID.Hook) $t
$ch = Read-Text (Find-Record $fsTree 'Containers' '118050')
$ch = Sub $ch '^FormKey: .+$' "FormKey: $(Fk $ID.Chest)"; $ch = Sub $ch '^EditorID: .+$' 'EditorID: _THM_Merchant_Isra'; $ch = Sub $ch '^Version2: \d+\n' ''
$ch = Name-Block $ch 'Chest'
$ch = Sub $ch '(?s)^Items:\n.*?(?=^[A-Z])' "Items:`n- Item:`n    Item: 00000F:Skyrim.esm`n    Count: 900`n- Item:`n    Item: $(Fk $ID.Hook)`n    Count: 1`n"
Write-Text (Path-Of 'Containers' '_THM_Merchant_Isra' $ID.Chest) $ch

# behind the long table, where Barnabas stood; the chest under the floor
# the chair as 01 wrote it, made persistent; and the floor beside the bed
$seat = Get-Ref (Read-Text $shopFile) (Fk $ID.Chair)
if ($seat -notmatch '(?m)^  Base: 0B9E01:Skyrim\.esm$') { throw 'ref 84E is not her chair any more: 01 numbers it' }
$seatRef = Placed $ID.Chair '_THM_IsraChairREF' '0B9E01:Skyrim.esm' ([regex]::Match($seat, '(?m)^    Position: (.+)$').Groups[1].Value) ([regex]::Match($seat, '(?m)^    Rotation: (.+)$').Groups[1].Value)
# Opening hours: the script on this marker makes the shop public from 8 to 20 and a trespass the rest of the day (user, 2027-01-01)
$hoursRef = Placed $ID.ShopHours '_THM_ShopHoursREF' '000034:Skyrim.esm' '177, 243, 2' ''
$hoursVm = "  VirtualMachineAdapter:`n    Scripts:`n    - Name: _THM_ShopHours`n      Properties:`n"
foreach ($pr in @(@('GameHour', '000038:Skyrim.esm'), @('HollowQuest', (Fk $ID.Quest)), @('Shop', (Fk $ID.ShopCell)))) { $hoursVm += "      - MutagenObjectType: ScriptObjectProperty`n        Name: $($pr[0])`n        Object: $($pr[1])`n" }
$hoursRef = Sub $hoursRef '^  Base: ' "$hoursVm  Base: "
Merge-Refs $shopFile @('ShopHours') $hoursRef
Merge-Refs $shopFile @('IsraRef', 'ChestRef', 'Counter', 'Chair', 'BedMarker') ($seatRef + (Placed $ID.BedMarker '_THM_IsraBedMarker' '000034:Skyrim.esm' '270, -430, 0' '') + (Placed $ID.Counter '_THM_IsraCounterMarker' '000034:Skyrim.esm' '177, 243, 0' '0, 0, 3.1415927') + (Placed $ID.IsraRef '_THM_IsraREF' (Fk $ID.Isra) '177, 243, 2' '0, 0, 3.1415927' $false $true) + (Placed $ID.ChestRef '_THM_IsraChestREF' (Fk $ID.Chest) '177, 243, -130' ''))
"Isra: $($lower.Count) tomes below Master, $($master.Count) Master: $(($master.Edid -replace '^_\d+E_(FS_)?Spell(book|Book)?_?','') -join ', ')"
