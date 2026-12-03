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
    000A04 ACHR  Adrian, persistent, in _SFL_SunwrightWorkshop, at the user's chosen spot
                 (-1149.44, -1933.67, -11.15), facing the entrance
    000A05 REFR  the merchant chest, persistent, under the floor below him
    000A06 LVLI  _SFL_Sunwright_LightMagicTomes
  RECORDS (block A40-BFF):
    000A40 QUST  _SFL_SunwrightDialogue
    000A41 DLBR  _SFL_Sunwright_Barter
    000A42 DIAL  _SFL_Sunwright_BarterTopic
    000A43 INFO  the barter line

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
$hookT += "Entries:`n- Data:`n    Level: 1`n    Reference: $STOCK_FK`n    Count: 1`n"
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
if ($masters -ne 2) { throw "expected 2 masters in the header, found $masters" }
$seqDir = Join-Path $repo 'src\SunfiresLight\SEQ'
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
$info = Sub $info '(?s)^  Text:\n.*?(?=^  ScriptNotes:)' "  Text:`n    TargetLanguage: English`n    Values:`n    - Language: English`n      String: Tomes of Light Magic, for those the Order trusts with them. Look for yourself.`n"
$info = Sub $info '(?s)^Conditions:\n.*\z' "Conditions:`n- MutagenObjectType: ConditionFloat`n  Data:`n    MutagenObjectType: GetIsIDConditionData`n    Object: $fkNpc`n  ComparisonValue: 1`n"
Write-Text (Join-Path $topicDir "Responses\000A43_$ESP.yaml") $info
# ---------------------------------------------------------------- "Who are you?"
# A second top-level branch on the same quest: branch A44, topic A45, one info A46 of several
# responses and no script. Built from the barter records above.
$whoLines = @(
  "Adrian Sunwright, Magister of the Holy Order. Most keepers have forgotten this room exists, and I would thank you not to remind them."
  "My field is Light Magic. Healing, warding, the mending of flesh. The Order teaches it as a craft. I study where it comes from."
  "That question led me to the Sunfire. In 6136 a Keeper named Dal'Marak woke a Pyrean device near Thalgard. He called it the Sunwheel, and it was meant to make barren land bear fruit. It has burned ever since."
  "Everyone agrees it was a catastrophe. Nobody asks what kind of light burns for two thousand years. I do."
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
if ($whoInfo -match 'SunwrightBarter') { throw 'the Who line kept the barter fragment' }
Write-Text (Join-Path $whoDir "Responses\000A46_$ESP.yaml") $whoInfo

$pex = Join-Path $repo 'src\SunfiresLight\Scripts\compiled\_SFL_TIF_SunwrightBarter.pex'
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
