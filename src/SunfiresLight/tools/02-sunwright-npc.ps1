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
    * the MQ17 dump package 14BD8B removed, leaving NO packages, so he stands where he is placed.
      The workshop is a bare shell for now, with no furniture to sit in and no navmesh to walk
      (WD-116). Give him a package once the room is dressed and navmeshed in the Creation Kit.

  THE SHOP. A copy of Torius Flamedrink's vendor faction `SuntempleAlchemyFaction 0F76C8`. It sells
  through `VendorItemsSpells 0937A1` instead of the alchemy list, and its VendorLocation is his
  cell. The merchant chest is a copy of Torius's `_00E_Merchant_STTurious 118050`, but holds only
  1500 gold and one entry: his own `_SFL_Sunwright_CustomMerchandise`. That LeveledItem has the
  same shape as SureAI's 67 empty `*_CustomMerchandise` hooks (UseAll, no entries). WD-118/WD-119
  fill it once the quest is done, and the compatibility patches add to it. Nothing opens a barter
  menu yet: that dialogue belongs to the quest (WD-118).

  THE PURGE. His ref has enable parent `MQ17_Temple_Destruction_marker 14BDAD` with
  SetEnableStateToOppositeOfParent. The marker is initially disabled, and MQ17 stage 105 enables it,
  so he disappears with the other keepers. No Enderal list is overridden.

  RECORDS (block A00-A3F):
    000A00 NPC_  _SFL_AdrianSunwright
    000A01 FACT  _SFL_SunwrightVendorFaction
    000A02 CONT  _SFL_Merchant_Sunwright
    000A03 LVLI  _SFL_Sunwright_CustomMerchandise
    000A04 ACHR  Adrian, persistent, in _SFL_SunwrightWorkshop, at the user's chosen spot
                 (-1149.44, -1933.67, -11.15), facing the entrance
    000A05 REFR  the merchant chest, persistent, under the floor below him

  Idempotent: rewrites its own four record files, and replaces its two refs in the cell.
#>
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repo = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSCommandPath)))
$ref  = Join-Path $repo 'reference\base'
$tree = Join-Path $repo 'src\SunfiresLight\SunfiresLightESP'
$enc  = New-Object System.Text.UTF8Encoding($false)
$ESP  = "The Sunfire's Light.esp"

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
$fkCell = Fk 0x800

# ---------------------------------------------------------------- NPC
foreach ($t in 'Npcs','Factions','Containers') {
  if (Get-ChildItem (Join-Path $ref "EnderalFS\$t") -Filter '*0FE20E_Skyrim.esm*' -ErrorAction SilentlyContinue) { throw "FS now overrides 0FE20E" }
}
$npc = Read-Text (Join-Path $ref 'Skyrim\Npcs\_00E_MQ06SuntempleArkanist01 - 0FE20E_Skyrim.esm.yaml')
$npc = Sub $npc '^FormKey: 0FE20E:Skyrim\.esm$' "FormKey: $fkNpc"
$npc = Sub $npc '^EditorID: _00E_MQ06SuntempleArkanist01$' 'EditorID: _SFL_AdrianSunwright'
$npc = Sub $npc '^Version2: \d+\n' ''
$npc = Sub $npc '^(  DispositionBase: \d+\n)' "`$1  TemplateFlags:`n  - Traits`n"
$npc = Sub $npc '^(- Faction: 14863D:Skyrim\.esm\n  Fluff: 0x000000\n)' "`$1- Faction: $fkFac`n  Fluff: 0x000000`n"
$npc = Sub $npc '^(Voice: 14861B:Skyrim\.esm\n)' "`$1Template: 0FE20E:Skyrim.esm`n"
$npc = Sub $npc '^Packages:\n- 14BD8B:Skyrim\.esm\n' ''   # an empty collection is DELETED, never left bare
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
Write-Text (Join-Path $tree "LeveledItems\_SFL_Sunwright_CustomMerchandise - 000A03_$ESP.yaml") $hookT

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
# Where he stands: chosen by the user in game (2026-11-30), the first stand point put him inside
# a pillar. He faces the entrance door (-2656, -1048).
$inv = [Globalization.CultureInfo]::InvariantCulture
$sx = -1149.44; $sy = -1933.67; $sz = -11.15
$face = [Math]::Atan2(-2656 - $sx, -1048 - $sy); if ($face -lt 0) { $face += 2 * [Math]::PI }   # heading: (sin r, cos r)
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
