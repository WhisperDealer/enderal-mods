#requires -Version 5.1
<#
.SYNOPSIS
  Add Magister Adrian Sunwright to his workshop (WD-117): NPC, vendor faction, merchant chest,
  an empty stock hook, and his two placed refs. Run AFTER 01-workshop-cell.ps1.

.DESCRIPTION
  THE FACE AND VOICE. A new NPC needs FaceGen named after its own FormID, and this release ships no
  assets, so he carries a TRAITS template. It points at `_00E_MQ06SuntempleArkanist01 0FE20E`, an
  unnamed Imperial Arcanist who is enabled only for the MQ06 ceremony in the Sanctum. From it he
  borrows race, face and voice `VT_Male_Magister 14861B`, which Magister Karus also uses. He stays
  in `IsVoiceActorGenericMaleMagister 14863D`, so he speaks the Magister barks. The record is a
  verbatim copy of 0FE20E, with these changes:
    * a new FormKey, EditorID and name
    * TemplateFlags [Traits] and Template 0FE20E
    * his vendor faction added
    * the MQ17 dump package 14BD8B replaced by one of his own, `_SFL_SunwrightUseEnchanter`
      (000A09): he works at the arcane enchanter, where his ref is also placed.

  THE SHOP. A copy of Torius Flamedrink's vendor faction `SuntempleAlchemyFaction 0F76C8`. It sells
  through `VendorItemsSpells 0937A1` instead of the alchemy list, and its VendorLocation is his
  cell. The merchant chest is a copy of Torius's `_00E_Merchant_STTurious 118050`, but holds only
  1500 gold and one entry: his own `_SFL_Sunwright_CustomMerchandise`. That LeveledItem has the
  shape of SureAI's 67 `*_CustomMerchandise` hooks (UseAll), and the compatibility patches add
  to it. Its one entry is `_SFL_Sunwright_LightMagicTomes`: the 37 Light Magic tomes below Master,
  each at the player level SureAI unlocks that rank at. The Master tomes wait for the quest
  (WD-118/WD-119).

  THE BARTER LINE. "What do you have for sale?" is a top-level topic of his own dialogue quest.
  Its one line ends in the fragment `_SFL_TIF_SunwrightBarter` (ShowBarterMenu), shipped as a loose
  .pex. The line is new text, so it has no voice file.

  THE PURGE. His ref has enable parent `MQ17_Temple_Destruction_marker 14BDAD` with
  SetEnableStateToOppositeOfParent. The marker is initially disabled, and MQ17 stage 105 enables it,
  so he disappears with the other keepers. No Enderal list is overridden.

  RECORDS (block A00-A3F):
    000A00 NPC_  _SFL_AdrianSunwright
    000A01 FACT  _SFL_SunwrightVendorFaction
    000A02 CONT  _SFL_Merchant_Sunwright
    000A03 LVLI  _SFL_Sunwright_CustomMerchandise
    000A04 ACHR  Adrian, persistent, in _SFL_SunwrightWorkshop, at the arcane enchanter 00098F
    000A05 REFR  the merchant chest, persistent, under the floor below him
    000A06 LVLI  _SFL_Sunwright_LightMagicTomes
    000A07 LVLI  _SFL_Sunwright_MasterTomes   the five Master tomes, behind the Global below
    000A08 GLOB  _SFL_MasterStockChanceNone   100 until the quest is done, then 0
    000A09 PACK  _SFL_SunwrightUseEnchanter   his routine (off during quest stages 25 to 29)
    000A0A PACK  _SFL_SunwrightWalkToTable    stages 25 to 29: walk to the marker by the reading table, and stay
    000A0B PACK  _SFL_SunwrightCastAtModel    stage 26 only: cast the ritual spell at the miniature
  The NPC carries the script `_SFL_AdrianBusy`: while the experiment blocks his activation, a
  player who tries to talk to him is told "This person is busy."
  RECORDS (block A40-BFF):
    000A40 QUST  _SFL_SunwrightDialogue
    000A41 DLBR  _SFL_Sunwright_Barter
    000A42 DIAL  _SFL_Sunwright_BarterTopic
    000A43 INFO  the barter line
    000A44-46    "Who are you?" branch, topic, line
    000A67 DIAL  _SFL_Sunwright_BrushOffHello   his Hello before MQ06 stage 52 (Goodbye)
    000A68 INFO  "I have no time for pathless, go bother the Nehrimese mages."
    000A69 DIAL  _SFL_Sunwright_WhyTopic  "Why's that?", linked from the Who line
    000A6A INFO  his answer; fragment `_SFL_TIF_SunwrightIntro` sets the Global below to 1
    000A0C GLOB  _SFL_AdrianIntroduced   0 until he has introduced himself
    000A0E GLOB  _SFL_DebugAdrianWander  TEST SWITCH, 0: set to 1 and he wanders the workshop
    000A0F PACK  _SFL_SunwrightWanderTest  that wander, a copy of SandboxInCellWandering 14BF14
  "Who are you?" needs MQ06 stage 52 (the player inducted into the Order). The shop also needs
  _SFL_AdrianIntroduced = 1, so at first "Who are you?" is the only thing to ask; once he has
  answered "Why's that?" it is hidden for good.

  Idempotent: rewrites its own four record files, and replaces its two refs in the cell.
#>
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repo = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSCommandPath)))
$ref  = Join-Path $repo 'reference\base'
$tree = Join-Path $repo 'src\MasterTomes\MasterTomesESP'
$enc  = New-Object System.Text.UTF8Encoding($false)
$ESP  = "Master Tomes.esp"

function Read-Text([string]$p) { if (-not (Test-Path -LiteralPath $p)) { throw "missing: $p" }; ([IO.File]::ReadAllText($p)) -replace "`r`n", "`n" }
function Write-Text([string]$p, [string]$t) {
  $d = Split-Path -Parent $p; if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Force -Path $d | Out-Null }
  [IO.File]::WriteAllText($p, $t, $enc)
}
function Fk([int]$n) { '{0:X6}:{1}' -f $n, $ESP }
function Sub([string]$t, [string]$pattern, [string]$with, [int]$expect = 1) {
  $n = ([regex]::Matches($t, $pattern, 'Multiline')).Count
  if ($n -ne $expect) { throw "expected $expect match(es) of /$pattern/, found $n" }
  # $with may use $1 backreferences; no value substituted here contains a literal '$'.
  if ($with -match '\$(?![1-9])') { throw "replacement contains a literal '$': $with" }
  [regex]::Replace($t, $pattern, $with, 'Multiline')
}
function English([string]$s) { "Name:`n  TargetLanguage: English`n  Values:`n  - Language: English`n    String: $s`n" }
function Name-Block([string]$t, [string]$s) {
  # Replace a record's whole localized Name block with a single English string.
  $m = [regex]::Match($t, '(?m)^Name:\n(?:  [^\n]*\n)*')
  if (-not $m.Success) { throw 'no Name block' }
  $t.Remove($m.Index, $m.Length).Insert($m.Index, (English $s))
}

# NB: PowerShell variable names are case-insensitive, so these must not share a name with the
# record-text variables below ($npc, $fac, $chest, $cell).
$fkNpc = Fk 0xA00; $fkFac = Fk 0xA01; $fkChest = Fk 0xA02; $HOOK_FK = Fk 0xA03; $NPCREF_FK = Fk 0xA04; $CHESTREF_FK = Fk 0xA05
$fkCell = Fk 0x800; $PACKAGE_FK = Fk 0xA09; $TRAVEL_FK = Fk 0xA0A; $CAST_FK = Fk 0xA0B; $WANDER_FK = Fk 0xA0F; $WANDERGLOB_FK = Fk 0xA0E
$STOCK_FK = Fk 0xA06; $QUEST_FK = Fk 0xA40; $BRANCH_FK = Fk 0xA41; $TOPIC_FK = Fk 0xA42; $INFO_FK = Fk 0xA43

# ---------------------------------------------------------------- NPC
foreach ($t in 'Npcs','Factions','Containers') {
  if (Get-ChildItem (Join-Path $ref "EnderalFS\$t") -Filter '*0FE20E_Skyrim.esm*' -ErrorAction SilentlyContinue) { throw "FS now overrides 0FE20E" }
}
$npc = Read-Text (Join-Path $ref 'Skyrim\Npcs\_00E_MQ06SuntempleArkanist01 - 0FE20E_Skyrim.esm.yaml')
$npc = Sub $npc '^FormKey: 0FE20E:Skyrim\.esm$' "FormKey: $fkNpc"
$npc = Sub $npc '^EditorID: _00E_MQ06SuntempleArkanist01$' 'EditorID: _SFL_AdrianSunwright'
$npc = Sub $npc '^Version2: \d+\n' ''
$npc = Sub $npc '^(  DispositionBase: \d+\n)' "`$1  TemplateFlags:`n  - Traits`n"
# Out of IsVoiceActorGenericMaleMagister 14863D: every one of SureAI's 26 generic Magister lines
# (hellos, idles, combat barks) is conditioned on that faction, none on the voice type, so leaving
# it silences them all and he speaks only his own lines below (WD-124). He keeps the voice type
# VT_Male_Magister from his template, so recorded lines go under that folder name.
$npc = Sub $npc '^- Faction: 14863D:Skyrim\.esm\n  Fluff: 0x000000\n' "- Faction: $fkFac`n  Fluff: 0x000000`n"
$npc = Sub $npc '^(Voice: 14861B:Skyrim\.esm\n)' "`$1Template: 0FE20E:Skyrim.esm`n"
$npc = Sub $npc '^Packages:\n- 14BD8B:Skyrim\.esm\n' "Packages:`n- $WANDER_FK`n- $CAST_FK`n- $TRAVEL_FK`n- $PACKAGE_FK`n"

# Stage 26: cast the ritual spell 000C01 at the miniature (marker 000A66), both from
# 07-sunfire-quest.ps1. A copy of SureAI's UseMagic package MQ11a_SC25_DalGalarUseSpell 0EADC3,
# which has Dal'Galar cast a ritual spell at one reference. First in the list, so it wins over
# the travel package while its condition holds.
$cst = Read-Text (Join-Path $ref 'Skyrim\Packages\MQ11a_SC25_DalGalarUseSpell - 0EADC3_Skyrim.esm.yaml')
$cst = Sub $cst '^FormKey: 0EADC3:Skyrim\.esm$' "FormKey: $CAST_FK"
$cst = Sub $cst '^EditorID: MQ11a_SC25_DalGalarUseSpell$' 'EditorID: _SFL_SunwrightCastAtModel'
$cst = [regex]::Replace($cst, '(?m)^Version2: \d+\n', '')
$cst = Sub $cst '^OwnerQuest: 02EBA2:Skyrim\.esm\n' ''
$cst = Sub $cst '^      Reference: 0EAECD:Skyrim\.esm$' "      Reference: $(Fk 0xC01)"
$cst = Sub $cst '^      Reference: 0EAE01:Skyrim\.esm$' "      Reference: $(Fk 0xA66)"
if ($cst -match '(?m)^Conditions:') { throw 'MQ11a_SC25_DalGalarUseSpell now has conditions of its own' }
$cst = $cst.TrimEnd("`n") + "`nConditions:`n- MutagenObjectType: ConditionFloat`n  Data:`n    MutagenObjectType: GetStageConditionData`n    Quest: $(Fk 0xA47)`n  ComparisonValue: 26`n"
Write-Text (Join-Path $tree "Packages\_SFL_SunwrightCastAtModel - 000A0B_$ESP.yaml") $cst
if ($npc -match '(?m)^VirtualMachineAdapter:') { throw 'the template NPC now carries scripts of its own' }
$npc = Sub $npc '^(EditorID: _SFL_AdrianSunwright\n)' "`$1VirtualMachineAdapter:`n  Scripts:`n  - Name: _SFL_AdrianBusy`n"

# During the experiment (stage 25): walk to the marker by the reading table. A copy of SureAI's
# _00E_DijaamWalkToDesk_Pkg 13C401 (a Travel package to one reference). It comes first in his
# list, so it wins while its condition holds. The marker 000A55 is placed by 07-sunfire-quest.ps1.
$trv = Read-Text (Join-Path $ref 'Skyrim\Packages\_00E_DijaamWalkToDesk_Pkg - 13C401_Skyrim.esm.yaml')
$trv = Sub $trv '^FormKey: 13C401:Skyrim\.esm$' "FormKey: $TRAVEL_FK"
$trv = Sub $trv '^EditorID: _00E_DijaamWalkToDesk_Pkg$' 'EditorID: _SFL_SunwrightWalkToTable'
$trv = [regex]::Replace($trv, '(?m)^Version2: \d+\n', '')
$trv = Sub $trv '^OwnerQuest: 139DE0:Skyrim\.esm\n' ''      # he is in no alias of any quest
$trv = Sub $trv '^        Link: 13C3FE:Skyrim\.esm$' "        Link: $(Fk 0xA55)"
if ($trv -match '(?m)^Conditions:') { throw '_00E_DijaamWalkToDesk_Pkg now has conditions of its own' }
# On for stages 25 to 29, the exact complement of the enchanter package. He must never be without
# a valid package: with the enchanter package as his only one and its conditions false, he went
# and used the enchanter all the same (seen in game 2026-12-03).
$trv = $trv.TrimEnd("`n") + "`nConditions:`n- MutagenObjectType: ConditionFloat`n  CompareOperator: GreaterThanOrEqualTo`n  Data:`n    MutagenObjectType: GetStageConditionData`n    Quest: $(Fk 0xA47)`n  ComparisonValue: 25`n- MutagenObjectType: ConditionFloat`n  CompareOperator: LessThan`n  Data:`n    MutagenObjectType: GetStageConditionData`n    Quest: $(Fk 0xA47)`n  ComparisonValue: 30`n"
Write-Text (Join-Path $tree "Packages\_SFL_SunwrightWalkToTable - 000A0A_$ESP.yaml") $trv

# His one package: work at the arcane enchanter. A copy of SureAI's UseFurnitureNoIdleChatter
# 141D7B, aimed at the workshop's enchanter 00098F. It is switched off while his experiment runs
# (quest stages 25 and 28), so that he can step back from the bench and cast.
$pkg = Read-Text (Join-Path $ref 'Skyrim\Packages\UseFurnitureNoIdleChatter - 141D7B_Skyrim.esm.yaml')
$pkg = Sub $pkg '^FormKey: 141D7B:Skyrim\.esm$' "FormKey: $PACKAGE_FK"
$pkg = Sub $pkg '^EditorID: UseFurnitureNoIdleChatter$' 'EditorID: _SFL_SunwrightUseEnchanter'
$pkg = Sub $pkg '^Version2: \d+\n' ''
$pkg = Sub $pkg '^PreferredSpeed: Run$' 'PreferredSpeed: Walk'
$pkg = Sub $pkg '^      Reference: 141D86:Skyrim\.esm$' "      Reference: $(Fk 0x98F)"
if ($pkg -match '(?m)^Conditions:') { throw 'UseFurnitureNoIdleChatter now has conditions of its own' }
$pkg = $pkg.TrimEnd("`n") + "`nConditions:`n- MutagenObjectType: ConditionFloat`n  CompareOperator: LessThan`n  Flags:`n  - OR`n  Data:`n    MutagenObjectType: GetStageConditionData`n    Quest: $(Fk 0xA47)`n  ComparisonValue: 25`n- MutagenObjectType: ConditionFloat`n  CompareOperator: GreaterThanOrEqualTo`n  Data:`n    MutagenObjectType: GetStageConditionData`n    Quest: $(Fk 0xA47)`n  ComparisonValue: 30`n"
Write-Text (Join-Path $tree "Packages\_SFL_SunwrightUseEnchanter - 000A09_$ESP.yaml") $pkg

# TEST SWITCH for the workshop navmesh: with the Global _SFL_DebugAdrianWander (A0E) at 1 he
# sandboxes the whole workshop (4096 around him: the hall, the loft, the study, the bedroom) instead
# of his routine, which walks him over the mesh. A verbatim copy of SureAI's
# SandboxInCellWandering 14BF14 plus that one condition, first in his package list so it wins while
# it holds. Players never touch the Global, so it changes nothing for them.
# In game: set _SFL_DebugAdrianWander to 1 (then click him and `evp` to make him re-pick at once).
Write-Text (Join-Path $tree "Globals\_SFL_DebugAdrianWander - 000A0E_$ESP.yaml") "MutagenObjectType: GlobalShort`nFormKey: $WANDERGLOB_FK`nEditorID: _SFL_DebugAdrianWander`nData: 0`n"
$wan = Read-Text (Join-Path $ref 'Skyrim\Packages\SandboxInCellWandering - 14BF14_Skyrim.esm.yaml')
$wan = Sub $wan '^FormKey: 14BF14:Skyrim\.esm$' "FormKey: $WANDER_FK"
$wan = Sub $wan '^EditorID: SandboxInCellWandering$' 'EditorID: _SFL_SunwrightWanderTest'
$wan = Sub $wan '^Version2: \d+\n' ''
if ($wan -match '(?m)^Conditions:') { throw 'SandboxInCellWandering now has conditions of its own' }
if ($wan -notmatch '(?m)^      Radius: 4096$') { throw 'SandboxInCellWandering no longer sandboxes 4096 around itself' }
$wan = $wan.TrimEnd("`n") + "`nConditions:`n- MutagenObjectType: ConditionFloat`n  Data:`n    MutagenObjectType: GetGlobalValueConditionData`n    Global: $WANDERGLOB_FK`n  ComparisonValue: 1`n"
Write-Text (Join-Path $tree "Packages\_SFL_SunwrightWanderTest - 000A0F_$ESP.yaml") $wan
$npc = Name-Block $npc 'Magister Adrian Sunwright'
if ($npc -notmatch '(?m)^  - Essential$') { throw 'template lost Essential' }
Write-Text (Join-Path $tree "Npcs\_SFL_AdrianSunwright - 000A00_$ESP.yaml") $npc

# ---------------------------------------------------------------- vendor faction
$fac = Read-Text (Join-Path $ref 'Skyrim\Factions\SuntempleAlchemyFaction - 0F76C8_Skyrim.esm.yaml')
$fac = Sub $fac '^FormKey: 0F76C8:Skyrim\.esm$' "FormKey: $fkFac"
$fac = Sub $fac '^EditorID: SuntempleAlchemyFaction$' 'EditorID: _SFL_SunwrightVendorFaction'
$fac = Sub $fac '^Version2: \d+\n' ''
$fac = Sub $fac '^VendorBuySellList: 118053:Skyrim\.esm$' 'VendorBuySellList: 0937A1:Skyrim.esm'
$fac = Sub $fac '^MerchantContainer: 11804F:Skyrim\.esm$' "MerchantContainer: $CHESTREF_FK"
$fac = Sub $fac '(?s)^VendorLocation:\n.*\z' "VendorLocation:`n  Target:`n    MutagenObjectType: LocationCell`n    Link: $fkCell`n"
if ($fac -match '(?m)^Name:') { $fac = Name-Block $fac "Sunwright's Workshop" }
Write-Text (Join-Path $tree "Factions\_SFL_SunwrightVendorFaction - 000A01_$ESP.yaml") $fac

# ---------------------------------------------------------------- stock hook (empty, like SureAI's 67)
$hookT = "FormKey: $HOOK_FK`nEditorID: _SFL_Sunwright_CustomMerchandise`nFlags:`n- UseAll`n"
$fsHook = Read-Text (Join-Path $ref 'EnderalFS\LeveledItems\TuriousFlammentrunk_CustomMerchandise - 0302FE_Enderal - Forgotten Stories.esm.yaml')
if (($fsHook -replace '(?m)^(FormKey|EditorID): .*\n', '') -ne ($hookT -replace '(?m)^(FormKey|EditorID): .*\n', '')) { throw 'SureAI hook shape changed' }

# ---------------------------------------------------------------- stock: Light Magic tomes below Master
# Every Book that teaches a spell whose HalfCostPerk is a Restoration perk other than Master100.
# Each entry's Level is the number in the tome's EditorID (_22E_ = player level 22), which is
# SureAI's own unlock level for that rank, so his shelf grows with the player.
$spellFiles = @{}; $bookFiles = @{}
foreach ($d in 'Skyrim', 'EnderalFS') {   # FS second, so its overrides win
  foreach ($f in [IO.Directory]::GetFiles((Join-Path $ref "$d\Spells"))) { $m = [regex]::Match([IO.Path]::GetFileName($f), ' - ([0-9A-F]{6})_(.+?)\.yaml$'); if ($m.Success) { $spellFiles["$($m.Groups[1].Value):$($m.Groups[2].Value)"] = $f } }
  foreach ($f in [IO.Directory]::GetFiles((Join-Path $ref "$d\Books")))  { $m = [regex]::Match([IO.Path]::GetFileName($f), '^(.*) - ([0-9A-F]{6})_(.+?)\.yaml$'); if ($m.Success) { $bookFiles["$($m.Groups[2].Value):$($m.Groups[3].Value)"] = @{ File = $f; Edid = $m.Groups[1].Value } } }
}
$tierPerks = @{}
foreach ($f in [IO.Directory]::GetFiles((Join-Path $ref 'Skyrim\Perks'), 'Restoration*')) { $m = [regex]::Match([IO.Path]::GetFileName($f), '^(Restoration(?:Novice00|Apprentice25|Adept50|Expert75)) - ([0-9A-F]{6})_Skyrim\.esm\.yaml$'); if ($m.Success) { $tierPerks["$($m.Groups[2].Value):Skyrim.esm"] = $m.Groups[1].Value } }
if ($tierPerks.Count -ne 4) { throw "expected the 4 non-Master Restoration tier perks, found $($tierPerks.Count)" }
$tomes = @()
foreach ($k in $bookFiles.Keys) {
  $m = [regex]::Match((Read-Text $bookFiles[$k].File), '(?m)^\s*Spell: ([0-9A-F]{6}:.+)$'); if (-not $m.Success) { continue }
  $sf = $spellFiles[$m.Groups[1].Value]; if (-not $sf) { continue }
  $hp = [regex]::Match((Read-Text $sf), '(?m)^\s*HalfCostPerk: ([0-9A-F]{6}:.+)$'); if (-not $hp.Success -or -not $tierPerks.ContainsKey($hp.Groups[1].Value)) { continue }
  $lv = [regex]::Match($bookFiles[$k].Edid, '^_(\d+)E_'); if (-not $lv.Success) { throw "no level prefix on $($bookFiles[$k].Edid)" }
  $tomes += [pscustomobject]@{ Key = $k; Edid = $bookFiles[$k].Edid; Level = [int]$lv.Groups[1].Value; Tier = $tierPerks[$hp.Groups[1].Value] }
}
$tomes = @($tomes | Sort-Object Level, Edid)
if ($tomes.Count -ne 37) { throw "expected 37 non-Master Light Magic tomes, found $($tomes.Count)" }
$stockT = "FormKey: $STOCK_FK`nEditorID: _SFL_Sunwright_LightMagicTomes`nFlags:`n- CalculateFromAllLevelsLessThanOrEqualPlayer`n- UseAll`nEntries:`n"
foreach ($one in $tomes) { $stockT += "- Data:`n    Level: $($one.Level)`n    Reference: $($one.Key)`n    Count: 1`n" }
Write-Text (Join-Path $tree "LeveledItems\_SFL_Sunwright_LightMagicTomes - 000A06_$ESP.yaml") $stockT
# The five Master tomes (Panacea is Mythical, not Master, and stays out). They sit behind a
# Global, and a leveled list that names a Global takes its VALUE as the chance of yielding
# nothing: 100 until the quest's reward line sets it to 0 (07-sunfire-quest.ps1).
$MASTER_FK = Fk 0xA07; $MASTERGLOB_FK = Fk 0xA08
$masterTomes = @('12E16E:Skyrim.esm', '12E179:Skyrim.esm', '12E171:Skyrim.esm', '01F0DB:Enderal - Forgotten Stories.esm', '04623C:Skyrim.esm')
$masterPerk = @([IO.Directory]::GetFiles((Join-Path $ref 'Skyrim\Perks'), 'RestorationMaster100 - *'))
if ($masterPerk.Count -ne 1) { throw 'RestorationMaster100 not found' }
$masterPerkFk = [regex]::Match([IO.Path]::GetFileName($masterPerk[0]), ' - ([0-9A-F]{6})_').Groups[1].Value + ':Skyrim.esm'
$masterT = "FormKey: $MASTER_FK`nEditorID: _SFL_Sunwright_MasterTomes`nGlobal: $MASTERGLOB_FK`nFlags:`n- UseAll`nEntries:`n"
foreach ($mk in $masterTomes) {
  if (-not $bookFiles.ContainsKey($mk)) { throw "no Book $mk" }
  $ms = [regex]::Match((Read-Text $bookFiles[$mk].File), '(?m)^\s*Spell: ([0-9A-F]{6}:.+)$')
  if (-not $ms.Success -or (Read-Text $spellFiles[$ms.Groups[1].Value]) -notmatch [regex]::Escape("HalfCostPerk: $masterPerkFk")) { throw "$mk does not teach a Master Light Magic spell" }
  $masterT += "- Data:`n    Level: 1`n    Reference: $mk`n    Count: 1`n"
}
Write-Text (Join-Path $tree "LeveledItems\_SFL_Sunwright_MasterTomes - 000A07_$ESP.yaml") $masterT
Write-Text (Join-Path $tree "Globals\_SFL_MasterStockChanceNone - 000A08_$ESP.yaml") "MutagenObjectType: GlobalShort`nFormKey: $MASTERGLOB_FK`nEditorID: _SFL_MasterStockChanceNone`nData: 100`n"
$hookT += "Entries:`n- Data:`n    Level: 1`n    Reference: $STOCK_FK`n    Count: 1`n- Data:`n    Level: 1`n    Reference: $MASTER_FK`n    Count: 1`n"
Write-Text (Join-Path $tree "LeveledItems\_SFL_Sunwright_CustomMerchandise - 000A03_$ESP.yaml") $hookT

# ---------------------------------------------------------------- "What do you have for sale?"
# A quest, a top-level branch, a topic and one line whose end fragment opens the barter menu.
# The quest is FS_MerchantDialogue 02A5C9 plus the flags of Bethesda's DialogueGeneric
# (StartGameEnabled, 0x10). Copied without flags, as Enderal's own dialogue quests are, the topic
# never showed in game (2026-12-03). A StartGameEnabled quest in a new plugin also needs a SEQ
# file or its dialogue stays dead: SEQ\<plugin>.seq, one uint32 per such quest, the FormID as
# the plugin sees it (high byte = its master count).
# The line is conditioned on GetIsID alone, as Aaros's barter line 0363DD is.
$fsQuest = Read-Text (Join-Path $ref 'EnderalFS\Quests\FS_MerchantDialogue - 02A5C9_Enderal - Forgotten Stories.esm.yaml')
$quest = Sub $fsQuest '^FormKey: 02A5C9:Enderal - Forgotten Stories\.esm$' "FormKey: $QUEST_FK"
$quest = Sub $quest '^EditorID: FS_MerchantDialogue$' 'EditorID: _SFL_SunwrightDialogue'
if ($quest -match '(?m)^(Flags|VirtualMachineAdapter|Aliases):') { throw 'FS_MerchantDialogue is no longer a bare dialogue quest' }
$quest = Sub $quest '^(EditorID: _SFL_SunwrightDialogue\n)' "`$1Flags:`n- StartGameEnabled`n- 0x10`n"
$masters = ([regex]::Matches((Read-Text (Join-Path $tree 'RecordData.yaml')), '(?m)^  - Master: ')).Count
# 2 for Light Magic alone; 3 once Elementalism (08) has added the monastery mod as a master.
if ($masters -lt 2 -or $masters -gt 3) { throw "expected 2 or 3 masters in the header, found $masters" }
$seqDir = Join-Path $repo 'src\MasterTomes\SEQ'
if (-not (Test-Path -LiteralPath $seqDir)) { New-Item -ItemType Directory -Force -Path $seqDir | Out-Null }
[IO.File]::WriteAllBytes((Join-Path $seqDir ($ESP -replace '\.esp$', '.seq')), [BitConverter]::GetBytes([uint32](($masters -shl 24) -bor 0xA40)))
Write-Text (Join-Path $tree "Quests\_SFL_SunwrightDialogue - 000A40_$ESP.yaml") $quest

$branch = Read-Text (Join-Path $ref 'Skyrim\DialogBranches\ArkGenericDialogue_Barter - 14CEC1_Skyrim.esm.yaml')
$branch = Sub $branch '^FormKey: 14CEC1:Skyrim\.esm$' "FormKey: $BRANCH_FK"
$branch = Sub $branch '^EditorID: ArkGenericDialogue_Barter$' 'EditorID: _SFL_Sunwright_Barter'
$branch = Sub $branch '^Quest: 127DEF:Skyrim\.esm$' "Quest: $QUEST_FK"
$branch = Sub $branch '^StartingTopic: 14CA43:Skyrim\.esm$' "StartingTopic: $TOPIC_FK"
if ($branch -notmatch '(?m)^- TopLevel$') { throw 'branch lost TopLevel' }
Write-Text (Join-Path $tree "DialogBranches\_SFL_Sunwright_Barter - 000A41_$ESP.yaml") $branch

$srcTopic = Join-Path $ref 'Skyrim\DialogTopics\ArkGenericDialogue_BarterTopic - 14CA43_Skyrim.esm'
$topic = Read-Text (Join-Path $srcTopic 'RecordData.yaml')
$topic = Sub $topic '^FormKey: 14CA43:Skyrim\.esm$' "FormKey: $TOPIC_FK"
$topic = Sub $topic '^EditorID: ArkGenericDialogue_BarterTopic$' 'EditorID: _SFL_Sunwright_BarterTopic'
$topic = Sub $topic '^Version2: \d+\n' ''
$topic = Sub $topic '^Branch: 14CEC1:Skyrim\.esm$' "Branch: $BRANCH_FK"
$topic = Sub $topic '^Quest: 127DEF:Skyrim\.esm$' "Quest: $QUEST_FK"
$topic = Name-Block $topic 'What do you have for sale?'
$topicDir = Join-Path $tree "DialogTopics\_SFL_Sunwright_BarterTopic - 000A42_$ESP"
Write-Text (Join-Path $topicDir 'RecordData.yaml') $topic

$info = Read-Text (Join-Path $srcTopic 'Responses\14CB30_Skyrim.esm.yaml')
$info = Sub $info '^FormKey: 14CB30:Skyrim\.esm$' "FormKey: $INFO_FK"
$info = Sub $info '^Version2: \d+\n' ''
$info = Sub $info 'TIF__0014CB30' '_SFL_TIF_SunwrightBarter' 3
$info = Sub $info '^Flags:\n  Flags:\n  - Random\n' "Flags: {}`n"
$info = Sub $info '(?s)^  Text:\n.*?(?=^  ScriptNotes:)' "  Text:`n    TargetLanguage: English`n    Values:`n    - Language: English`n      String: Powerful tomes of Light Magic for the path-abiding Keepers.`n"
# Hidden while his experiment runs and until the player has heard its result (the Sunfire quest's
# stages 25 to 29), so that "Did it work?" is the only thing to say. The "Who are you?" line below
# is built from this one and inherits the conditions.
$notExperiment = "- MutagenObjectType: ConditionFloat`n  CompareOperator: LessThan`n  Flags:`n  - OR`n  Data:`n    MutagenObjectType: GetStageConditionData`n    Quest: $(Fk 0xA47)`n  ComparisonValue: 25`n- MutagenObjectType: ConditionFloat`n  CompareOperator: GreaterThanOrEqualTo`n  Data:`n    MutagenObjectType: GetStageConditionData`n    Quest: $(Fk 0xA47)`n  ComparisonValue: 30`n"
# Also hidden until the player is inducted into the Order (MQ06 stage 52, the gate the Sunfire
# quest uses too). Before that he brushes the player off with the Hello below (WD-124).
$MQ06 = '02EBA4:Skyrim.esm'
# TEST SWITCH: the Global _SFL_DebugOrderMember (A0D, 0 by default) stands in for the induction, as
# "MQ06 >= 52 OR switch == 1". A save that has not played MQ06 cannot reach stage 52 from the
# console: setstage starts the quest, and its startup stage 1 (_00E_MQ06_Functions.SetUp) moves the
# player into the vision, holds a fade to black and strips the inventory (seen 2026-12-19).
# In game: set _SFL_DebugOrderMember to 1. Players never touch it, so it changes nothing for them.
$DEBUG_FK = Fk 0xA0D
Write-Text (Join-Path $tree "Globals\_SFL_DebugOrderMember - 000A0D_$ESP.yaml") "MutagenObjectType: GlobalShort`nFormKey: $DEBUG_FK`nEditorID: _SFL_DebugOrderMember`nData: 0`n"
$inducted = "- MutagenObjectType: ConditionFloat`n  CompareOperator: GreaterThanOrEqualTo`n  Flags:`n  - OR`n  Data:`n    MutagenObjectType: GetStageConditionData`n    Quest: $MQ06`n  ComparisonValue: 52`n" +
            "- MutagenObjectType: ConditionFloat`n  Data:`n    MutagenObjectType: GetGlobalValueConditionData`n    Global: $DEBUG_FK`n  ComparisonValue: 1`n"
# its inverse, for the brush-off: MQ06 < 52 AND switch == 0 (Spriggit omits a ComparisonValue of 0)
$notInducted = "- MutagenObjectType: ConditionFloat`n  CompareOperator: LessThan`n  Data:`n    MutagenObjectType: GetStageConditionData`n    Quest: $MQ06`n  ComparisonValue: 52`n" +
               "- MutagenObjectType: ConditionFloat`n  Data:`n    MutagenObjectType: GetGlobalValueConditionData`n    Global: $DEBUG_FK`n"
# And hidden until he has introduced himself: "Who are you?" -> "Why's that?" sets the Global
# _SFL_AdrianIntroduced (A0C) to 1 (WD-124). The quest's "What are you working on?" waits for it too.
$INTRO_FK = Fk 0xA0C
Write-Text (Join-Path $tree "Globals\_SFL_AdrianIntroduced - 000A0C_$ESP.yaml") "MutagenObjectType: GlobalShort`nFormKey: $INTRO_FK`nEditorID: _SFL_AdrianIntroduced`nData: 0`n"
$introduced = "- MutagenObjectType: ConditionFloat`n  Data:`n    MutagenObjectType: GetGlobalValueConditionData`n    Global: $INTRO_FK`n  ComparisonValue: 1`n"
$isAdrian = "Conditions:`n- MutagenObjectType: ConditionFloat`n  Data:`n    MutagenObjectType: GetIsIDConditionData`n    Object: $fkNpc`n  ComparisonValue: 1`n"
$info = Sub $info '(?s)^Conditions:\n.*\z' "$isAdrian$notExperiment$inducted$introduced"
Write-Text (Join-Path $topicDir "Responses\000A43_$ESP.yaml") $info
# ---------------------------------------------------------------- "Who are you?"
# A second top-level branch on the same quest: branch A44, topic A45, one info A46 of several
# responses and no script. Built from the barter records above.
$whoLines = @(
  "Adrian Sunwright, Magister of the Holy Order. Most keepers have forgotten this room exists, and I would thank you not to remind them."
)
$whyPrompt = "Why's that?"
$whyLines = @(
  "Light Magic. Healing, warding, the mending of flesh. That is my craft, and people mostly keep me from it. I am the Order's foremost authority on the discipline, and its stronger tomes pass through my hands. Come to me if you seek them. Don't waste my time otherwise."
)
$WHOBRANCH_FK = Fk 0xA44; $WHOTOPIC_FK = Fk 0xA45; $WHOINFO_FK = Fk 0xA46
$whoBranch = Sub $branch ([regex]::Escape("FormKey: $BRANCH_FK")) "FormKey: $WHOBRANCH_FK"
$whoBranch = Sub $whoBranch '^EditorID: _SFL_Sunwright_Barter$' 'EditorID: _SFL_Sunwright_Who'
$whoBranch = Sub $whoBranch ([regex]::Escape("StartingTopic: $TOPIC_FK")) "StartingTopic: $WHOTOPIC_FK"
Write-Text (Join-Path $tree "DialogBranches\_SFL_Sunwright_Who - 000A44_$ESP.yaml") $whoBranch

$whoTopic = Sub $topic ([regex]::Escape("FormKey: $TOPIC_FK")) "FormKey: $WHOTOPIC_FK"
$whoTopic = Sub $whoTopic '^EditorID: _SFL_Sunwright_BarterTopic$' 'EditorID: _SFL_Sunwright_WhoTopic'
$whoTopic = Sub $whoTopic ([regex]::Escape("Branch: $BRANCH_FK")) "Branch: $WHOBRANCH_FK"
$whoTopic = Name-Block $whoTopic 'Who are you?'
$whoDir = Join-Path $tree "DialogTopics\_SFL_Sunwright_WhoTopic - 000A45_$ESP"
Write-Text (Join-Path $whoDir 'RecordData.yaml') $whoTopic

$whoInfo = Sub $info ([regex]::Escape("FormKey: $INFO_FK")) "FormKey: $WHOINFO_FK"
$whoInfo = Sub $whoInfo '(?s)^VirtualMachineAdapter:\n.*?(?=^Flags:)' ''
$resp = "Responses:`n"; $num = 0
foreach ($line in $whoLines) {
  $num++
  $resp += "- EmotionValue: 50`n  ResponseNumber: $num`n  Unknown2: 0x000000`n  Flags:`n  - UseEmotionAnimation`n  Unknown3: 0x000000`n  Text:`n    TargetLanguage: English`n    Values:`n    - Language: English`n      String: `"$line`"`n  ScriptNotes: ''`n  Edits: ''`n"
}
$whoInfo = Sub $whoInfo '(?s)^Responses:\n.*?(?=^Conditions:)' $resp
# Shown from the induction on, until he has introduced himself; it leads to "Why's that?", which
# sets _SFL_AdrianIntroduced and so hides this topic for good (user, 2026-12-04).
$notIntroduced = "- MutagenObjectType: ConditionFloat`n  Data:`n    MutagenObjectType: GetGlobalValueConditionData`n    Global: $INTRO_FK`n"
$whoInfo = Sub $whoInfo '(?s)^Conditions:\n.*\z' "$isAdrian$notExperiment$inducted$notIntroduced"
$whoInfo = Sub $whoInfo '^(FavorLevel: None\n)' "`$1LinkTo:`n- $(Fk 0xA69)`n"
if ($whoInfo -match 'SunwrightBarter') { throw 'the Who line kept the barter fragment' }
Write-Text (Join-Path $whoDir "Responses\000A46_$ESP.yaml") $whoInfo

# "Why's that?": a topic in the Who branch that only the Who line links to (A69, info A6A). Its
# end fragment _SFL_TIF_SunwrightIntro sets _SFL_AdrianIntroduced to 1, which opens his shop and
# the quest topic. It links nowhere, so the player is back at his top-level topics.
$whyTopic = Sub $whoTopic ([regex]::Escape("FormKey: $WHOTOPIC_FK")) "FormKey: $(Fk 0xA69)"
$whyTopic = Sub $whyTopic '^EditorID: _SFL_Sunwright_WhoTopic$' 'EditorID: _SFL_Sunwright_WhyTopic'
$whyTopic = Name-Block $whyTopic "`"$whyPrompt`""
$whyDir = Join-Path $tree "DialogTopics\_SFL_Sunwright_WhyTopic - 000A69_$ESP"
Write-Text (Join-Path $whyDir 'RecordData.yaml') $whyTopic
$whyInfo = Sub $info ([regex]::Escape("FormKey: $INFO_FK")) "FormKey: $(Fk 0xA6A)"
$whyInfo = Sub $whyInfo '_SFL_TIF_SunwrightBarter' '_SFL_TIF_SunwrightIntro' 3
$whyInfo = Sub $whyInfo '^(  - Name: _SFL_TIF_SunwrightIntro\n)' "`$1    Properties:`n    - MutagenObjectType: ScriptObjectProperty`n      Name: Introduced`n      Object: $INTRO_FK`n"
$resp = "Responses:`n"; $num = 0
foreach ($line in $whyLines) {
  $num++
  $resp += "- EmotionValue: 50`n  ResponseNumber: $num`n  Unknown2: 0x000000`n  Flags:`n  - UseEmotionAnimation`n  Unknown3: 0x000000`n  Text:`n    TargetLanguage: English`n    Values:`n    - Language: English`n      String: `"$line`"`n  ScriptNotes: ''`n  Edits: ''`n"
}
$whyInfo = Sub $whyInfo '(?s)^Responses:\n.*?(?=^Conditions:)' $resp
$whyInfo = Sub $whyInfo '(?s)^Conditions:\n.*\z' $isAdrian
Write-Text (Join-Path $whyDir "Responses\000A6A_$ESP.yaml") $whyInfo
$pex = Join-Path $repo 'src\MasterTomes\Scripts\compiled\_SFL_TIF_SunwrightIntro.pex'
if (-not (Test-Path -LiteralPath $pex)) { throw "compile _SFL_TIF_SunwrightIntro.psc first: $pex" }

# ---------------------------------------------------------------- the pre-induction brush-off
# Before MQ06 stage 52 his Hello is a brush-off with the Goodbye flag, so the conversation ends
# on it. SureAI does the same: GenericDialogueHello's info 096836 ("Walk blessed.") is a Hello
# with Goodbye. The topic has the shape of GenericDialogueHello 0727A6, as the Sunfire quest's
# "Remarkable!" does, and sits on this quest (priority 50, above GenericDialogue's Magister hellos).
$brushLine = "I have no time for pathless, go bother the Nehrimese mages."
$BRUSHTOPIC_FK = Fk 0xA67; $BRUSHINFO_FK = Fk 0xA68
$gh = Read-Text (Join-Path $ref 'Skyrim\DialogTopics\GenericDialogueHello - 0727A6_Skyrim.esm\RecordData.yaml')
if (($gh -replace '(?m)^(FormKey|EditorID|Version2|Quest): .*\n', '') -ne "Category: Misc`nSubtype: Hello`nSubtypeName: HELO`n") { throw 'GenericDialogueHello changed shape' }
$brushDir = Join-Path $tree "DialogTopics\_SFL_Sunwright_BrushOffHello - 000A67_$ESP"
Write-Text (Join-Path $brushDir 'RecordData.yaml') "FormKey: $BRUSHTOPIC_FK`nEditorID: _SFL_Sunwright_BrushOffHello`nQuest: $QUEST_FK`nCategory: Misc`nSubtype: Hello`nSubtypeName: HELO`n"
$brush = Sub $whoInfo ([regex]::Escape("FormKey: $WHOINFO_FK")) "FormKey: $BRUSHINFO_FK"
$brush = Sub $brush '^Flags: \{\}\n' "Flags:`n  Flags:`n  - Goodbye`n"
$brush = Sub $brush '^LinkTo:\n(?:- [^\n]*\n)+' ''
$brush = Sub $brush '(?s)^Responses:\n.*?(?=^Conditions:)' "Responses:`n- EmotionValue: 50`n  ResponseNumber: 1`n  Unknown2: 0x000000`n  Flags:`n  - UseEmotionAnimation`n  Unknown3: 0x000000`n  Text:`n    TargetLanguage: English`n    Values:`n    - Language: English`n      String: `"$brushLine`"`n  ScriptNotes: ''`n  Edits: ''`n"
$brush = Sub $brush '(?s)^Conditions:\n.*\z' "Conditions:`n- MutagenObjectType: ConditionFloat`n  Data:`n    MutagenObjectType: GetIsIDConditionData`n    Object: $fkNpc`n  ComparisonValue: 1`n$notInducted"
if ($brush -match 'VirtualMachineAdapter|LinkTo') { throw 'the brush-off kept a script or a link' }
Write-Text (Join-Path $brushDir "Responses\000A68_$ESP.yaml") $brush

# ---------------------------------------------------------------- his own greetings and idle lines
# Replacing the generic Magister lines he no longer gets (WD-124). Unvoiced for now. Each topic
# has the shape of SureAI's GenericDialogueHello / GenericDialogueIdle: no branch or prompt, its
# infos flagged Random and chained by PreviousDialog. Idles reset after 12 hours, as SureAI's do.
# The conditions keep every Hello exclusive: brush-off below MQ06 52, the Sunfire quest's own
# Hellos at stages 10-19 and 28, these at stages below 10 or 20 (ordinary) and 30 (after).
function Own-Line([string]$dir, [int]$id, [string]$prev, [string]$flags, [string]$line, [string]$conds) {
  $t = Sub $brush ([regex]::Escape("FormKey: $BRUSHINFO_FK")) ('FormKey: {0}' -f (Fk $id))
  $t = Sub $t '(?s)^Flags:\n.*?(?=^PreviousDialog:)' $flags
  $t = Sub $t '^PreviousDialog: .*$' "PreviousDialog: $prev"
  $t = Sub $t '^      String: .*$' "      String: `"$line`""
  $t = Sub $t '(?s)^Conditions:\n.*\z' $conds
  Write-Text (Join-Path $dir ('Responses\{0:X6}_{1}.yaml' -f $id, $ESP)) $t
}
function Own-Topic([int]$topicId, [string]$edid, [string]$subtype, [string]$flags, [object[]]$lines) {
  $dir = Join-Path $tree ('DialogTopics\{0} - {1:X6}_{2}' -f $edid, $topicId, $ESP)
  if (Test-Path -LiteralPath $dir) { Remove-Item -LiteralPath $dir -Recurse -Force }
  Write-Text (Join-Path $dir 'RecordData.yaml') "FormKey: $(Fk $topicId)`nEditorID: $edid`nQuest: $QUEST_FK`nCategory: Misc`nSubtype: $subtype`nSubtypeName: $($subtype.Substring(0,4).ToUpper())`n"
  $prev = 'Null'
  foreach ($l in $lines) { Own-Line $dir $l.Id $prev $flags $l.Text $l.Cond; $prev = Fk $l.Id }
}
$stageCond = { param([string]$op, [int]$v, [bool]$or)
  $f = ''; if ($or) { $f = "  Flags:`n  - OR`n" }
  $o = ''; if ($op) { $o = "  CompareOperator: $op`n" }
  "- MutagenObjectType: ConditionFloat`n$o$f  Data:`n    MutagenObjectType: GetStageConditionData`n    Quest: $(Fk 0xA47)`n  ComparisonValue: $v`n" }
$ordinary = "$isAdrian$inducted" + (& $stageCond 'LessThan' 10 $true) + (& $stageCond '' 20 $false)
$after = "$isAdrian$inducted" + (& $stageCond 'GreaterThanOrEqualTo' 30 $false)
$helloFlags = "Flags:`n  Flags:`n  - Random`n"
# ONE Hello topic per quest: no quest in Enderal's plugins has two, and a second Hello topic on
# this quest (A75) crashed the game at load (2026-12-04). So these greetings are further infos in
# the brush-off's topic A67, chained after it. A75 is retired.
$stale = Join-Path $tree "DialogTopics\_SFL_Sunwright_Hello - 000A75_$ESP"
if (Test-Path -LiteralPath $stale) { Remove-Item -LiteralPath $stale -Recurse -Force }
$prev = $BRUSHINFO_FK
foreach ($l in @(
  @{ Id = 0xA76; Cond = $ordinary; Text = "Yes? Be quick." }
  @{ Id = 0xA77; Cond = $ordinary; Text = "Mind the bench. Some of what is on it bites." }
  @{ Id = 0xA78; Cond = $ordinary; Text = "Ah. You again." }
  @{ Id = 0xA79; Cond = $after;    Text = "My friend. The shelf is stocked, if it is the tomes you are after." }
  @{ Id = 0xA7A; Cond = $after;    Text = "Still burning. I check on it every morning." }
)) { Own-Line $brushDir $l.Id $prev $helloFlags $l.Text $l.Cond; $prev = Fk $l.Id }
$idleCond = "$isAdrian$notExperiment"
Own-Topic 0xA7B '_SFL_Sunwright_Idle' 'Idle' "Flags:`n  Flags:`n  - Random`n  ResetHours: 12`n" @(
  @{ Id = 0xA7C; Cond = $idleCond; Text = "Binding light... no. The ratio is wrong. Again." }
  @{ Id = 0xA7D; Cond = $idleCond; Text = "Two thousand years, and not a flicker. How?" }
  @{ Id = 0xA7E; Cond = $idleCond; Text = "Where did I put the Dal'Marak notes..." }
)

$pex = Join-Path $repo 'src\MasterTomes\Scripts\compiled\_SFL_TIF_SunwrightBarter.pex'
if (-not (Test-Path -LiteralPath $pex)) { throw "compile _SFL_TIF_SunwrightBarter.psc first: $pex" }

# ---------------------------------------------------------------- merchant chest
$chest = Read-Text (Join-Path $ref 'EnderalFS\Containers\_00E_Merchant_STTurious - 118050_Skyrim.esm.yaml')
$chest = Sub $chest '^FormKey: 118050:Skyrim\.esm$' "FormKey: $fkChest"
$chest = Sub $chest '^EditorID: _00E_Merchant_STTurious$' 'EditorID: _SFL_Merchant_Sunwright'
$chest = Sub $chest '^Version2: \d+\n' ''
$items = "Items:`n- Item:`n    Item: 00000F:Skyrim.esm`n    Count: 1500`n- Item:`n    Item: $HOOK_FK`n    Count: 1`n"
$chest = Sub $chest '(?s)^Items:\n.*?(?=^[A-Z])' $items
Write-Text (Join-Path $tree "Containers\_SFL_Merchant_Sunwright - 000A02_$ESP.yaml") $chest

# ---------------------------------------------------------------- refs in the workshop
$cellPath = Join-Path $tree "Cells\8\4\_SFL_SunwrightWorkshop - 000800_$ESP\RecordData.yaml"
$cell = Read-Text $cellPath
if ($cell -notmatch [regex]::Escape("FormKey: $(Fk 0x801)")) { throw 'run 01-workshop-cell.ps1 first' }
# Drop any refs of ours from an earlier run.
foreach ($k in $NPCREF_FK, $CHESTREF_FK) {
  $cell = [regex]::Replace($cell, "(?ms)^- MutagenObjectType: \w+\n  FormKey: $([regex]::Escape($k))\n.*?(?=^- MutagenObjectType: |^Temporary:)", '')
}
# Where he stands: at the arcane enchanter 00098F (user, 2026-12-03). Before that he stood in the
# south-east alcove behind his lectern, which fences that alcove in. A crafting bench's origin is
# where its user stands, and its heading is the user's.
$inv = [Globalization.CultureInfo]::InvariantCulture
$bench = [regex]::Match($cell, '(?m)^  FormKey: 00098F:[^\n]*\n  Base: ([0-9A-F]{6}):Skyrim\.esm\n  Placement:\n    Position: ([^,]+), ([^,]+), ([^\n]+)\n    Rotation: 0, 0, ([^\n]+)\n')
if (-not $bench.Success) { throw 'the enchanter 00098F is not in the workshop, or changed shape: run 03-workshop-dressing.ps1 first' }
if (-not (Test-Path -LiteralPath (Join-Path $ref "Skyrim\Furniture\CraftingEnchantingWorkbench - $($bench.Groups[1].Value)_Skyrim.esm.yaml"))) { throw '00098F is no longer the enchanting workbench' }
$sx = [double]::Parse($bench.Groups[2].Value, $inv); $sy = [double]::Parse($bench.Groups[3].Value, $inv); $sz = [double]::Parse($bench.Groups[4].Value, $inv)
$face = [double]::Parse($bench.Groups[5].Value, $inv)
$pos = '{0}, {1}, {2}' -f $sx.ToString($inv), $sy.ToString($inv), $sz.ToString($inv)
$chestPos = '{0}, {1}, {2}' -f $sx.ToString($inv), $sy.ToString($inv), ($sz - 66).ToString($inv)
$rot = '0, 0, {0}' -f ([Math]::Round($face, 6)).ToString($inv)

$npcRef = @"
- MutagenObjectType: PlacedNpc
  FormKey: $NPCREF_FK
  MajorRecordFlagsRaw: 1024
  EditorID: _SFL_AdrianSunwrightREF
  SkyrimMajorRecordFlags:
  - 0x400
  Base: $fkNpc
  EnableParent:
    Reference: 14BDAD:Skyrim.esm
    Flags:
    - SetEnableStateToOppositeOfParent
  Placement:
    Position: $pos
    Rotation: $rot
  MajorFlags:
  - Persistent
- MutagenObjectType: PlacedObject
  FormKey: $CHESTREF_FK
  MajorRecordFlagsRaw: 1024
  SkyrimMajorRecordFlags:
  - 0x400
  Base: $fkChest
  Placement:
    Position: $chestPos

"@ -replace "`r`n", "`n"
$i = $cell.IndexOf("`nTemporary:`n"); if ($i -lt 0) { throw 'no Temporary: in the workshop' }
$cell = $cell.Insert($i + 1, $npcRef.TrimEnd("`n") + "`n")
Write-Text $cellPath $cell

"NPC $fkNpc, faction $fkFac, chest $fkChest (ref $CHESTREF_FK), hook $HOOK_FK; Adrian $NPCREF_FK stands at ($pos)"
