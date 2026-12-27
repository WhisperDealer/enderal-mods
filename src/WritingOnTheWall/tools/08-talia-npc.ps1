#requires -Version 5.1
<#
.SYNOPSIS
  Elementalism, part 1: Talia Flamedrink gets a voice of her own, a shop of her own and her
  standing dialogue. Run first, before 09. Design: arch-docs/MasterTomes/design-elementalism.md.

.DESCRIPTION
  THE MASTER. The quest (09) sends the player to the monastery of "EAM SE - Enderal Apothecarii
  Monastery.esp", so that plugin becomes a master. This script adds it to the header; the SEQ
  file's plugin index follows the master count (Write-Seq in tww-common.ps1).

  TALIA. `_00E_Suntemple_TaliaFlammentrunk 0F770C:Skyrim.esm` is overridden (no other plugin
  carries her; asserted). The copy is verbatim except for:
    * Voice: her own VoiceType `_TWW_VT_Talia` (a copy of VT_Female_Noblewoman01 1485C4), so her
      recorded lines get a folder of their own
    * out of `IsVoiceActorGenericFemaleNoblewoman01 1485C9`. All 13 lines she says today are
      conditioned on that faction, so she then says only what this plugin gives her
    * into `_TWW_TaliaVendorFaction`, listed FIRST (see THE SHOP)
    * without SureAI's bath house package 0F775A, so that she stays in the shop
    * three packages ahead of her remaining four: two for the quest's stages 45 to 49, and the force
      greet with which she asks for the player's help (see THE FORCE GREET in the code)
    * the script `_TWW_TaliaBusy` ("This person is busy." while her activation is blocked)
  Her own packages, inventory, outfit and face are untouched.

  HER 13 LINES, RE-MADE. Each is SureAI's info copied whole, every language, with a new FormKey,
  and its voice gate (the faction, or the OR-list of voice factions on the grunts) replaced by
  GetIsID Talia. What else an original carries is kept: the assault line's Confidence < 3 and
  IsActorAVictim, the trespass line's IsTrespassing on the target. The two Hellos also get
  "not yet inducted" (MQ06 < 52 and the test switch off), which is when the design shows them.

  THE SHOP. `_TWW_TaliaVendorFaction` is a copy of `SuntempleAlchemyFaction 0F76C8` that sells
  spell tomes from her own chest. She STAYS in 0F76C8 as well: it owns the shop cell (and so her
  bed), and its chest is Torius's. That puts her in two Vendor factions. SureAI has exactly one
  such NPC, Seletha Hafner (07F728: _00E_BHafnerFamily + _00E_BSelethaHafnerVendor), and the
  records do not say which chest she opens. Ours is listed first in her faction list on the
  assumption that the engine takes the first Vendor faction it finds. UNTESTED: if her barter
  menu shows Torius's potions, this is the cause.
  The chest holds 1500 gold and her hook `_TWW_Talia_CustomMerchandise` (UseAll, the shape of
  SureAI's 67 hooks; compatibility patches add to it). On the hook: the 58 Elementalism tomes
  below Master, each at the player level in its EditorID, and the 11 Master tomes behind the
  Global `_TWW_MasterStockChanceNone` (100 until the quest's reward sets it to 0).

  HER STANDING DIALOGUE (quest `_TWW_TaliaDialogue`, StartGameEnabled + SEQ):
    Hello    before induction her two old lines; after it two new ones (quest stage below 10, or
             40); after the quest one more. The quest's own Hellos (09) cover stages 10-39, 42, 44 and 48.
    Idle     two mutters, after induction; the one about letters stops at stage 28 (Maren found)
    barks    trespass, corpse, assault, 3 attack, 3 hit, 2 death
    topics   "Who are you?" -> "An Apothecarius who teaches Elementalism?", "What do you have
             for sale?" (barter), "Tell me about your monastery." (until MQ11b is complete)
  All three topics need the induction and are hidden while she works at her table (45-49).

  IN THE SHOP CELL `SuntempleAlchemy 0BCB8D` (header from Skyrim.esm, the only plugin carrying
  it; no navmesh; only our refs): her chest, the marker she stands on to cast (40 behind her
  place at the alchemy table 0F83FE, asserted to lie on the navmesh) and the marker she casts at.

  Idempotent: rewrites its own files.
#>
[CmdletBinding()]
param()
. (Join-Path $PSScriptRoot 'tww-common.ps1')

# ---------------------------------------------------------------- text
$helloNew = @(
  "Walk blessed, Prophet. Mind the retorts, they're hot."
  "If it's potions you want, Torius keeps the ledger. If it's fire, ask me."
)
$helloAfter = "Walk blessed, my friend. I put Maren's name in the front of every copy."
$idles = @(
  "Hm. Too much glimmerdust again."
  "Three moons, and not one letter."
)
$whoPrompt = "Who are you?"
$whoLines = @(
  "Talia Flamedrink, Apothecarius. I mend what the arcanists break, which is mostly themselves."
  "Before I came to Ark I taught Elementalism to the League's novices. Most of them thought fire was a toy."
)
$teachPrompt = "An Apothecarius who teaches Elementalism?"
$teachLines = @(
  "Half of healing is heat and cold. You close a wound with one and slow a fever with the other."
  "The League has always kept elementalists. We just don't boast of it."
)
$barterPrompt = "What do you have for sale?"
$barterLines = @("Tomes, mostly. Look for yourself.")
$monasteryPrompt = "Tell me about your monastery."
$monasteryLines = @(
  "It stands at the northern end of the Frostcliff Mountains. A hard place, and a quiet one. My sister Maren is a novice there."
  "The road has been snowed in for moons, and the Myrad has stopped flying. Nobody here will admit that it worries them."
)

# ---------------------------------------------------------------- the master
$hdrPath = Join-Path $tree 'RecordData.yaml'
$hdr = Read-Text $hdrPath
if ($hdr -notmatch [regex]::Escape("  - Master: $EAM`n")) {
  $hdr = Sub $hdr '^(  - Master: Enderal - Forgotten Stories\.esm\n    FileSize: 0\n)' "`$1  - Master: $EAM`n    FileSize: 0`n"
  Write-Text $hdrPath $hdr
}
$masterList = @([regex]::Matches($hdr, '(?m)^  - Master: (.+)$') | ForEach-Object { $_.Groups[1].Value })
if (($masterList -join '|') -ne "Skyrim.esm|Enderal - Forgotten Stories.esm|$EAM") { throw "unexpected master list: $($masterList -join ', ')" }
if ($hdr -notmatch '(?m)^  - Small$' -or $hdr -notmatch '(?m)^    Version: 1\.7$') { throw 'the header lost its ESL flag or its 1.7 form version' }

# ---------------------------------------------------------------- voice type
Assert-NotOverridden '1485C4' 'Skyrim.esm'
$vt = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'VoiceTypes' '1485C4')
$vt = Sub $vt '^FormKey: 1485C4:Skyrim\.esm$' "FormKey: $(Fk $ID.VoiceType)"
$vt = Sub $vt '^EditorID: VT_Female_Noblewoman01$' 'EditorID: _TWW_VT_Talia'
$vt = Sub $vt '^Version2: \d+\n' ''
if ($vt -notmatch '(?m)^- Female$') { throw 'the voice type is no longer flagged Female' }
Write-Text (Join-Path $tree ('VoiceTypes\_TWW_VT_Talia - {0:X6}_{1}.yaml' -f $ID.VoiceType, $ESP)) $vt

# ---------------------------------------------------------------- Talia
Assert-NotOverridden '0F770C' 'Skyrim.esm'
$npc = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Npcs' '0F770C')
if ($npc -match '(?m)^VirtualMachineAdapter:') { throw 'Talia now carries a script of her own' }
$packagesBefore = [regex]::Match($npc, '(?m)^Packages:\n((?:- [^\n]+\n)+)').Groups[1].Value
$itemsBefore = [regex]::Match($npc, '(?ms)^Items:\n.*?(?=^[A-Z])').Value
if (([regex]::Matches($packagesBefore, '(?m)^- ')).Count -ne 5) { throw 'Talia no longer has five packages' }
# SHE STAYS IN HER SHOP (user, 2026-12-24). Of SureAI's five, only the bath house visit (0F775A, 13 to
# 15 o'clock) sends her to another building; it is dropped. But her work 0F7762 (7 to 20) is a PATROL along linked
# refs, and three of its five stops are in the temple outside (seen in game 2026-12-26: on the bench
# 0E91ED); the loop is closed inside the shop below, HER ROUND. Left are her work, the evening upstairs (20 to 24, around 0BD889) and her bed 0BD901
# upstairs (0 to 7, when work begins), all in the shop cell, and the MQ17 purge.
$packagesBefore = Sub $packagesBefore '^- 0F775A:Skyrim\.esm\n' ''
$npc = Sub $npc '^- 0F775A:Skyrim\.esm\n' ''
if ($packagesBefore -ne "- 14BD8B:Skyrim.esm`n- 0F7762:Skyrim.esm`n- 047E7F:Skyrim.esm`n- 047E80:Skyrim.esm`n") { throw 'her daily packages are not the ones known to keep her in the shop' }
$shopText = Read-Text (Join-Path $ref 'Skyrim\Cells\5\0\SuntempleAlchemy - 0BCB8D_Skyrim.esm\RecordData.yaml')
foreach ($spot in '0F83FE', '0BD901', '0BD889') { if ($shopText -notmatch "(?m)^  FormKey: ${spot}:Skyrim\.esm$") { throw "$spot is not in her shop" } }
$npc = Sub $npc '^(EditorID: _00E_Suntemple_TaliaFlammentrunk\n)' "`$1VirtualMachineAdapter:`n  Scripts:`n  - Name: _TWW_TaliaBusy`n"
$npc = Sub $npc '^- Faction: 1485C9:Skyrim\.esm\n  Fluff: 0x000000\n' ''
$npc = Sub $npc '^Factions:\n' "Factions:`n- Faction: $(Fk $ID.VendorFaction)`n  Fluff: 0x000000`n"
if ($npc -notmatch '(?m)^- Faction: 0F76C8:Skyrim\.esm$') { throw 'Talia is no longer in SuntempleAlchemyFaction' }
$npc = Sub $npc '^Voice: 1485C4:Skyrim\.esm$' "Voice: $(Fk $ID.VoiceType)"
$npc = Sub $npc '^Packages:\n' "Packages:`n- $(Fk $ID.CastPackage)`n- $(Fk $ID.WalkPackage)`n- $(Fk $ID.GreetPackage)`n"
if (-not $npc.Contains($packagesBefore) -or -not $npc.Contains($itemsBefore)) { throw 'her own packages or inventory changed' }
if (-not (Test-Path -LiteralPath (Join-Path $repo 'src\WritingOnTheWall\Scripts\compiled\_TWW_TaliaBusy.pex'))) { throw 'compile _TWW_TaliaBusy.psc first' }
Write-Text (Join-Path $tree 'Npcs\_00E_Suntemple_TaliaFlammentrunk - 0F770C_Skyrim.esm.yaml') $npc

function Write-Global([int]$id, [string]$edid, [int]$value) { Write-Text (Join-Path $tree ('Globals\{0} - {1:X6}_{2}.yaml' -f $edid, $id, $ESP)) "MutagenObjectType: GlobalShort`nFormKey: $(Fk $id)`nEditorID: $edid`nData: $value`n" }

# ---------------------------------------------------------------- packages (copies of SureAI's, as Adrian's are)
# Stage 46: cast the ritual spell (09) at the marker on her table. First in her list.
$cst = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Packages' '0EADC3')
$cst = Sub $cst '^FormKey: 0EADC3:Skyrim\.esm$' "FormKey: $(Fk $ID.CastPackage)"
$cst = Sub $cst '^EditorID: MQ11a_SC25_DalGalarUseSpell$' 'EditorID: _TWW_TaliaCastAtTable'
$cst = [regex]::Replace($cst, '(?m)^Version2: \d+\n', '')
$cst = Sub $cst '^OwnerQuest: 02EBA2:Skyrim\.esm\n' ''
$cst = Sub $cst '^      Reference: 0EAECD:Skyrim\.esm$' "      Reference: $(Fk $ID.Spell)"
$cst = Sub $cst '^      Reference: 0EAE01:Skyrim\.esm$' "      Reference: $(Fk $ID.CastTarget)"
if ($cst -match '(?m)^Conditions:') { throw 'MQ11a_SC25_DalGalarUseSpell now has conditions of its own' }
$cst = $cst.TrimEnd("`n") + "`nConditions:`n" + (Cond-Stage (Fk $ID.Quest) '' 46)
Write-Text (Join-Path $tree ('Packages\_TWW_TaliaCastAtTable - {0:X6}_{1}.yaml' -f $ID.CastPackage, $ESP)) $cst
# Stages 45 to 49: walk to the stand marker and stay. With its OwnerQuest, or valid for one stage
# only, Adrian's never ran (2026-12-03); below 45 and from 50 her own four packages apply.
$trv = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Packages' '13C401')
$trv = Sub $trv '^FormKey: 13C401:Skyrim\.esm$' "FormKey: $(Fk $ID.WalkPackage)"
$trv = Sub $trv '^EditorID: _00E_DijaamWalkToDesk_Pkg$' 'EditorID: _TWW_TaliaWalkToTable'
$trv = [regex]::Replace($trv, '(?m)^Version2: \d+\n', '')
$trv = Sub $trv '^OwnerQuest: 139DE0:Skyrim\.esm\n' ''
$trv = Sub $trv '^        Link: 13C3FE:Skyrim\.esm$' "        Link: $(Fk $ID.StandMarker)"
if ($trv -match '(?m)^Conditions:') { throw '_00E_DijaamWalkToDesk_Pkg now has conditions of its own' }
$trv = $trv.TrimEnd("`n") + "`nConditions:`n" + (Cond-Stage (Fk $ID.Quest) 'GreaterThanOrEqualTo' 45) + (Cond-Stage (Fk $ID.Quest) 'LessThan' 50)
Write-Text (Join-Path $tree ('Packages\_TWW_TaliaWalkToTable - {0:X6}_{1}.yaml' -f $ID.WalkPackage, $ESP)) $trv

# THE FORCE GREET. SureAI's own archetype, the Duneville gate guard: package
# _00E_Duenenhaim_Guard_Entrance_Forcegreet 03672E (template ForceGreet 03C1C4, no OwnerQuest),
# conditioned on a Global that the greeting's info sets, with its topic the starting topic of a
# Blocking branch (GuardDialogue_Guard_Blocking 14CF14). Ours: the topic is the quest's ask (09),
# the Global is _TWW_TaliaAsked, and the trigger area is 800 around her alchemy table. Without
# OncePerDay (most of SureAI's force greets have none): the Global is what makes it fire once.
# It runs only while she is awake in her shop with the player there, the quest has not begun, the
# player is inducted and back from "All the Dead Souls", and the purge (MQ17) is not running.
$fg = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Packages' '03672E')
if ($fg -notmatch '(?m)^PackageTemplate: 03C1C4:Skyrim\.esm$' -or $fg -match '(?m)^OwnerQuest:') { throw '03672E is no longer an ownerless ForceGreet package' }
$fg = Sub $fg '^FormKey: 03672E:Skyrim\.esm$' "FormKey: $(Fk $ID.GreetPackage)"
$fg = Sub $fg '^EditorID: _00E_Duenenhaim_Guard_Entrance_Forcegreet$' 'EditorID: _TWW_TaliaForceGreet'
$fg = Sub $fg '^Version2: \d+\n' ''
$fg = Sub $fg '^- OncePerDay\n' ''
$fg = Sub $fg '^      Reference: 14C9EC:Skyrim\.esm$' "      Reference: $(Fk $ID.AskTopic)"
$fg = Sub $fg '^        Link: 14CF17:Skyrim\.esm\n      Radius: 500$' "        Link: 0F83FE:Skyrim.esm`n      Radius: 800"
$playerInShop = Cond 'GetInCellConditionData' @('RunOnType: Reference', "Reference: $fkPlayer", "Cell: $fkShopCell") '' 1
$greetConds = $inducted + $mq11bDone + (Cond-Stage (Fk $ID.Quest) 'LessThan' 10) + (Cond-Global (Fk $ID.AskedGlobal) 0) +
              (Cond 'GetQuestRunningConditionData' @("Quest: $fkMQ17") '' 0) + (Cond 'GetInCellConditionData' @("Cell: $fkShopCell") '' 1) + $playerInShop + (Cond 'GetSleepingConditionData' @() '' 0)
$fg = Sub $fg '(?s)^Conditions:\n.*?(?=^PackageTemplate:)' ("Conditions:`n" + $greetConds)
Write-Text (Join-Path $tree ('Packages\_TWW_TaliaForceGreet - {0:X6}_{1}.yaml' -f $ID.GreetPackage, $ESP)) $fg
Write-Global $ID.AskedGlobal '_TWW_TaliaAsked' 0

# ---------------------------------------------------------------- vendor faction, chest, hook, stock
Assert-NotOverridden '0F76C8' 'Skyrim.esm'
$fac = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'Factions' '0F76C8')
if ($fac -notmatch '(?m)^- Vendor$' -or $fac -notmatch '(?m)^MerchantContainer: 11804F:Skyrim\.esm$') { throw 'SuntempleAlchemyFaction is no longer the Vendor faction of chest 11804F' }
$fac = Sub $fac '^FormKey: 0F76C8:Skyrim\.esm$' "FormKey: $(Fk $ID.VendorFaction)"
$fac = Sub $fac '^EditorID: SuntempleAlchemyFaction$' 'EditorID: _TWW_TaliaVendorFaction'
$fac = Sub $fac '^Version2: \d+\n' ''
$fac = Sub $fac '^- CanBeOwner\n' ''                # it owns nothing; 0F76C8 stays the shop's owner
$fac = Sub $fac '^VendorBuySellList: 118053:Skyrim\.esm$' 'VendorBuySellList: 0937A1:Skyrim.esm'   # VendorItemsSpells
$fac = Sub $fac '^MerchantContainer: 11804F:Skyrim\.esm$' "MerchantContainer: $(Fk $ID.ChestRef)"
$fac = Sub $fac '(?s)^VendorLocation:\n.*\z' "VendorLocation:`n  Target:`n    MutagenObjectType: LocationCell`n    Link: $fkShopCell`n"
Write-Text (Join-Path $tree ('Factions\_TWW_TaliaVendorFaction - {0:X6}_{1}.yaml' -f $ID.VendorFaction, $ESP)) $fac

# Every Book teaching a spell whose HalfCostPerk is a Destruction tier perk. FS second, so its
# overrides win. Level = the number in the tome's EditorID, SureAI's own unlock level.
$spellFiles = @{}; $bookFiles = @{}
foreach ($d in 'Skyrim', 'EnderalFS') {
  foreach ($f in [IO.Directory]::GetFiles((Join-Path $ref "$d\Spells"))) { $m = [regex]::Match([IO.Path]::GetFileName($f), ' - ([0-9A-F]{6})_(.+?)\.yaml$'); if ($m.Success) { $spellFiles["$($m.Groups[1].Value):$($m.Groups[2].Value)"] = $f } }
  foreach ($f in [IO.Directory]::GetFiles((Join-Path $ref "$d\Books")))  { $m = [regex]::Match([IO.Path]::GetFileName($f), '^(.*) - ([0-9A-F]{6})_(.+?)\.yaml$'); if ($m.Success) { $bookFiles["$($m.Groups[2].Value):$($m.Groups[3].Value)"] = @{ File = $f; Edid = $m.Groups[1].Value } } }
}
$tierPerks = @{}
foreach ($f in [IO.Directory]::GetFiles((Join-Path $ref 'Skyrim\Perks'), 'Destruction*')) { $m = [regex]::Match([IO.Path]::GetFileName($f), '^(Destruction(?:Novice00|Apprentice25|Adept50|Expert75|Master100)) - ([0-9A-F]{6})_Skyrim\.esm\.yaml$'); if ($m.Success) { $tierPerks["$($m.Groups[2].Value):Skyrim.esm"] = $m.Groups[1].Value } }
if ($tierPerks.Count -ne 5) { throw "expected the 5 Destruction tier perks, found $($tierPerks.Count)" }
$tomes = @()
foreach ($k in $bookFiles.Keys) {
  $m = [regex]::Match((Read-Text $bookFiles[$k].File), '(?m)^\s*Spell: ([0-9A-F]{6}:.+)$'); if (-not $m.Success) { continue }
  $sf = $spellFiles[$m.Groups[1].Value]; if (-not $sf) { continue }
  $hp = [regex]::Match((Read-Text $sf), '(?m)^\s*HalfCostPerk: ([0-9A-F]{6}:.+)$'); if (-not $hp.Success -or -not $tierPerks.ContainsKey($hp.Groups[1].Value)) { continue }
  $lv = [regex]::Match($bookFiles[$k].Edid, '^_(\d+)E_'); if (-not $lv.Success) { throw "no level prefix on $($bookFiles[$k].Edid)" }
  $tomes += [pscustomobject]@{ Key = $k; Edid = $bookFiles[$k].Edid; Level = [int]$lv.Groups[1].Value; Tier = $tierPerks[$hp.Groups[1].Value] }
}
$lower = @($tomes | Where-Object { $_.Tier -ne 'DestructionMaster100' } | Sort-Object Level, Edid)
$masterTomes = @($tomes | Where-Object { $_.Tier -eq 'DestructionMaster100' } | Sort-Object Level, Edid)
if ($lower.Count -ne 58) { throw "expected 58 Elementalism tomes below Master, found $($lower.Count)" }
$expectMaster = '_44E_SpellBookChainLightning _44E_SpellBookFireBall _44E_SpellBookFrostwind _48E_SpellBookBlazingSpark _48E_SpellBookFireBolt _48E_SpellBookIceSpike _50E_SpellBookFireCloak _50E_SpellBookWinterSkin _54E_SpellBookChainLightning _54E_SpellBookFireBall _54E_SpellBookFrostwind'
if ((($masterTomes | ForEach-Object { $_.Edid }) -join ' ') -ne $expectMaster) { throw "the Master Elementalism tomes are not the design's eleven: $(($masterTomes | ForEach-Object { $_.Edid }) -join ' ')" }
$stockT = "FormKey: $(Fk $ID.Stock)`nEditorID: _TWW_Talia_ElementalismTomes`nFlags:`n- CalculateFromAllLevelsLessThanOrEqualPlayer`n- UseAll`nEntries:`n"
foreach ($one in $lower) { $stockT += "- Data:`n    Level: $($one.Level)`n    Reference: $($one.Key)`n    Count: 1`n" }
Write-Text (Join-Path $tree ('LeveledItems\_TWW_Talia_ElementalismTomes - {0:X6}_{1}.yaml' -f $ID.Stock, $ESP)) $stockT
# A leveled list that names a Global takes its VALUE as the chance of yielding nothing.
$masterT = "FormKey: $(Fk $ID.MasterStock)`nEditorID: _TWW_Talia_MasterTomes`nGlobal: $(Fk $ID.MasterGlobal)`nFlags:`n- UseAll`nEntries:`n"
foreach ($one in $masterTomes) { $masterT += "- Data:`n    Level: 1`n    Reference: $($one.Key)`n    Count: 1`n" }
Write-Text (Join-Path $tree ('LeveledItems\_TWW_Talia_MasterTomes - {0:X6}_{1}.yaml' -f $ID.MasterStock, $ESP)) $masterT

Write-Global $ID.MasterGlobal '_TWW_MasterStockChanceNone' 100
# TEST SWITCHES for "All the Dead Souls" and for joining the Order: never setstage a main quest the
# save has not reached (CLAUDE.md). In game: set _TWW_DebugMQ11bDone to 1, set _TWW_DebugOrderMember to 1.
Write-Global $ID.OrderDebug '_TWW_DebugOrderMember' 0
Write-Global $ID.DebugMQ11b '_TWW_DebugMQ11bDone' 0
$hookT = "FormKey: $(Fk $ID.Hook)`nEditorID: _TWW_Talia_CustomMerchandise`nFlags:`n- UseAll`n"
$fsHook = Read-Text (Find-Record (Join-Path $ref 'EnderalFS') 'LeveledItems' '0302FE')
if (($fsHook -replace '(?m)^(FormKey|EditorID): .*\n', '') -ne ($hookT -replace '(?m)^(FormKey|EditorID): .*\n', '')) { throw 'SureAI hook shape changed' }
$hookT += "Entries:`n- Data:`n    Level: 1`n    Reference: $(Fk $ID.Stock)`n    Count: 1`n- Data:`n    Level: 1`n    Reference: $(Fk $ID.MasterStock)`n    Count: 1`n"
Write-Text (Join-Path $tree ('LeveledItems\_TWW_Talia_CustomMerchandise - {0:X6}_{1}.yaml' -f $ID.Hook, $ESP)) $hookT

$chest = Read-Text (Find-Record (Join-Path $ref 'EnderalFS') 'Containers' '118050')
$chest = Sub $chest '^FormKey: 118050:Skyrim\.esm$' "FormKey: $(Fk $ID.Chest)"
$chest = Sub $chest '^EditorID: _00E_Merchant_STTurious$' 'EditorID: _TWW_Merchant_Talia'
$chest = Sub $chest '^Version2: \d+\n' ''
$chest = Sub $chest '(?s)^Items:\n.*?(?=^[A-Z])' "Items:`n- Item:`n    Item: 00000F:Skyrim.esm`n    Count: 1500`n- Item:`n    Item: $(Fk $ID.Hook)`n    Count: 1`n"
Write-Text (Join-Path $tree ('Containers\_TWW_Merchant_Talia - {0:X6}_{1}.yaml' -f $ID.Chest, $ESP)) $chest

# ---------------------------------------------------------------- the dialogue quest
$fsQuest = Read-Text (Find-Record (Join-Path $ref 'EnderalFS') 'Quests' '02A5C9')
$quest = Sub $fsQuest '^FormKey: 02A5C9:Enderal - Forgotten Stories\.esm$' "FormKey: $(Fk $ID.DlgQuest)"
$quest = Sub $quest '^EditorID: FS_MerchantDialogue$' 'EditorID: _TWW_TaliaDialogue'
if ($quest -match '(?m)^(Flags|VirtualMachineAdapter|Aliases):') { throw 'FS_MerchantDialogue is no longer a bare dialogue quest' }
# StartGameEnabled + 0x10 and a SEQ entry: without them no topic shows in game (2026-12-03).
$quest = Sub $quest '^(EditorID: _TWW_TaliaDialogue\n)' "`$1Flags:`n- StartGameEnabled`n- 0x10`n"
if ($quest -notmatch '(?m)^Priority: 50$') { throw 'the dialogue quest is not priority 50' }
Write-Text (Join-Path $tree ('Quests\_TWW_TaliaDialogue - {0:X6}_{1}.yaml' -f $ID.DlgQuest, $ESP)) $quest

# Shape checks against the SureAI records the helpers in tww-common.ps1 reproduce.
$srcBranch = Read-Text (Find-Record (Join-Path $ref 'Skyrim') 'DialogBranches' '14CEC1')
if (($srcBranch -replace '(?m)^(FormKey|EditorID|Version2|Quest|StartingTopic): .*\n', '') -ne "Category: Player`nFlags:`n- TopLevel`n") { throw 'ArkGenericDialogue_Barter changed shape' }
$srcTopicDir = Join-Path $ref 'Skyrim\DialogTopics\ArkGenericDialogue_BarterTopic - 14CA43_Skyrim.esm'
$srcTopic = Read-Text (Join-Path $srcTopicDir 'RecordData.yaml')
if ((($srcTopic -replace '(?ms)^Name:\n(?:  [^\n]*\n)*', '') -replace '(?m)^(FormKey|EditorID|Version2|Branch|Quest): .*\n', '') -ne "SubtypeName: CUST`n") { throw 'ArkGenericDialogue_BarterTopic changed shape' }
$srcInfo = Read-Text (Join-Path $srcTopicDir 'Responses\14CB30_Skyrim.esm.yaml')
$srcKeys = @([regex]::Matches($srcInfo, '(?m)^([A-Za-z0-9]+):') | ForEach-Object { $_.Groups[1].Value }) -join ' '
if ($srcKeys -ne 'FormKey Version2 VirtualMachineAdapter Flags PreviousDialog FavorLevel Responses Conditions') { throw "barter info 14CB30 changed shape: $srcKeys" }
$mine = Info-Text $ID.BarterInfo $barterLines ($isTalia + $inducted + $notWorking) 'Null' '' @() @{ Script = '_TWW_TIF_TaliaBarter'; When = 'OnEnd' }
$mineKeys = @([regex]::Matches($mine, '(?m)^([A-Za-z0-9]+):') | ForEach-Object { $_.Groups[1].Value }) -join ' '
if ($mineKeys -ne ($srcKeys -replace 'Version2 ', '')) { throw "the info helper writes $mineKeys" }
$srcFrag = [regex]::Match($srcInfo, '(?ms)^VirtualMachineAdapter:\n.*?(?=^Flags:)').Value -replace 'TIF__0014CB30', '_TWW_TIF_TaliaBarter'
if ($srcFrag -ne (Fragment-Block @{ Script = '_TWW_TIF_TaliaBarter'; When = 'OnEnd' })) { throw 'the fragment helper no longer matches SureAI barter info 14CB30' }

# ---- Hello: ONE topic; its infos chained by PreviousDialog and flagged Random.
$gd = Join-Path $ref 'Skyrim\DialogTopics'
function Sure-Topic([string]$hex) { $d = @(Get-ChildItem -LiteralPath $gd -Directory -Filter "* - ${hex}_Skyrim.esm"); if ($d.Count -ne 1) { throw "no SureAI topic $hex" }; $d[0].FullName }
# One of SureAI's infos for her voice faction, re-made for her alone. Returns the info text.
function Remade-Info([string]$topicHex, [string]$infoHex, [int]$id, [string]$prev, [string]$extraConds, [string]$expectText) {
  $t = Read-Text (Join-Path (Sure-Topic $topicHex) "Responses\${infoHex}_Skyrim.esm.yaml")
  if ($t -notmatch [regex]::Escape("- Language: English`n      String: $expectText`n")) { throw "$infoHex no longer reads: $expectText" }
  $t = Sub $t "^FormKey: ${infoHex}:Skyrim\.esm$" "FormKey: $(Fk $id)"
  $t = [regex]::Replace($t, '(?m)^Version2: \d+\n', '')
  $t = Sub $t '^PreviousDialog: .*$' "PreviousDialog: $prev"
  $ci = $t.IndexOf("`nConditions:`n"); if ($ci -lt 0) { throw "$infoHex has no conditions" }
  $kept = ''; $gate = 0; $hers = $false
  foreach ($c in ([regex]::Split($t.Substring($ci + 13), '(?m)(?=^- MutagenObjectType: ConditionFloat\n)') | Where-Object { $_ })) {
    if ($c -match 'MutagenObjectType: (GetInFactionConditionData|GetIsVoiceTypeConditionData|GetIsIDConditionData)') {
      $gate++; if ($c -match 'Faction: 1485C9:Skyrim\.esm') { $hers = $true }
    } else {
      if ($c -match '(?m)^  - OR$') { throw "$infoHex ORs a condition that is not a voice gate" }
      $kept += $c
    }
  }
  if (-not $hers) { throw "$infoHex is not conditioned on IsVoiceActorGenericFemaleNoblewoman01" }
  $t.Substring(0, $ci + 13) + $isTalia + $kept + $extraConds
}
$dlg = $ID.DlgQuest
$gh = Read-Text (Join-Path (Sure-Topic '0727A6') 'RecordData.yaml')
if (($gh -replace '(?m)^(FormKey|EditorID|Version2|Quest): .*\n', '') -ne "Category: Misc`nSubtype: Hello`nSubtypeName: HELO`n") { throw 'GenericDialogueHello changed shape' }
$helloDir = Write-BarkTopic $ID.HelloTopic '_TWW_Talia_Hello' $dlg 'Misc' 'Hello' 'HELO'
Write-Info $helloDir $ID.HelloOld1 (Remade-Info '0727A6' '14BC77' $ID.HelloOld1 'Null' $notInducted "An Outlander... What are you doing in this part of the city? Shouldn't you be... I don't know somewhere else?")
Write-Info $helloDir $ID.HelloOld2 (Remade-Info '0727A6' '14BC78' $ID.HelloOld2 (Fk $ID.HelloOld1) $notInducted 'Keep walking.')
# After induction: ordinary at quest stages below 10 and at 40 (back with both pieces); the
# quest's own Hellos take 10-39, 42, 44 and 48, and she cannot be spoken to at 45-47.
$tww = Fk $ID.Quest
$ordinary = $isTalia + $inducted + (Cond-Stage $tww 'LessThan' 10 $true) + (Cond-Stage $tww '' 40)
Write-Info $helloDir $ID.HelloNew1 (Info-Text $ID.HelloNew1 @($helloNew[0]) $ordinary (Fk $ID.HelloOld2) 'Random')
Write-Info $helloDir $ID.HelloNew2 (Info-Text $ID.HelloNew2 @($helloNew[1]) $ordinary (Fk $ID.HelloNew1) 'Random')
Write-Info $helloDir $ID.HelloAfter (Info-Text $ID.HelloAfter @($helloAfter) ($isTalia + $inducted + (Cond-Stage $tww 'GreaterThanOrEqualTo' 50)) (Fk $ID.HelloNew2) 'Random')

# ---- Idle: Random, reset after 12 hours, as SureAI's GenericDialogueIdle lines are.
$idleDir = Write-BarkTopic $ID.IdleTopic '_TWW_Talia_Idle' $dlg 'Misc' 'Idle' 'IDLE'
$idleFlags = "Flags:`n  Flags:`n  - Random`n  ResetHours: 12`n"
$i1 = Info-Text $ID.Idle1 @($idles[0]) ($isTalia + $inducted + $notWorking) 'Null' 'Random'
$i2 = Info-Text $ID.Idle2 @($idles[1]) ($isTalia + $inducted + (Cond-Stage $tww 'LessThan' 28)) (Fk $ID.Idle1) 'Random'
Write-Info $idleDir $ID.Idle1 (Sub $i1 '^Flags:\n  Flags:\n  - Random\n' $idleFlags)
Write-Info $idleDir $ID.Idle2 (Sub $i2 '^Flags:\n  Flags:\n  - Random\n' $idleFlags)

# ---- Her crime and combat barks: a topic per subtype, shaped as SureAI's, infos re-made.
$barks = @(
  @{ Src = '139556'; Topic = $ID.TrespassTopic; Edid = '_TWW_Talia_Trespass'; Infos = @(@{ Src = '14BC5C'; Id = $ID.Trespass; Text = "Hey, what are you doing in here? Get out of here, right now, or I'll call the guards!" }) }
  @{ Src = '14BC0F'; Topic = $ID.CorpseTopic;   Edid = '_TWW_Talia_NoticeCorpse'; Infos = @(@{ Src = '14BC7E'; Id = $ID.Corpse; Text = 'By the righteous path... Guards!!!' }) }
  @{ Src = '13E8F3'; Topic = $ID.AssaultTopic;  Edid = '_TWW_Talia_Assault'; Infos = @(@{ Src = '14BC60'; Id = $ID.Assault; Text = 'Ahhhh!' }) }
  @{ Src = '096831'; Topic = $ID.AttackTopic;   Edid = '_TWW_Talia_Attack'; Infos = @(@{ Src = '096841'; Id = $ID.Attack1; Text = 'Ghhhhh!' }, @{ Src = '096842'; Id = $ID.Attack2; Text = 'Gah!' }, @{ Src = '096843'; Id = $ID.Attack3; Text = 'Gph!' }) }
  @{ Src = '09682D'; Topic = $ID.HitTopic;      Edid = '_TWW_Talia_Hit'; Infos = @(@{ Src = '09683D'; Id = $ID.Hit1; Text = 'Ugh!' }, @{ Src = '09683E'; Id = $ID.Hit2; Text = 'Ah!' }, @{ Src = '09683F'; Id = $ID.Hit3; Text = 'Ph!' }) }
  @{ Src = '09682F'; Topic = $ID.DeathTopic;    Edid = '_TWW_Talia_Death'; Infos = @(@{ Src = '09684A'; Id = $ID.Death1; Text = 'Uph....' }, @{ Src = '09684B'; Id = $ID.Death2; Text = 'Gah...' }) }
)
$remade = 2
foreach ($b in $barks) {
  $st = Read-Text (Join-Path (Sure-Topic $b.Src) 'RecordData.yaml')
  $shape = [regex]::Match($st, '(?m)^Category: (\w+)\nSubtype: (\w+)\nSubtypeName: (\S+)\n\z')
  if (-not $shape.Success) { throw "SureAI topic $($b.Src) changed shape" }
  $bdir = Write-BarkTopic $b.Topic $b.Edid $dlg $shape.Groups[1].Value $shape.Groups[2].Value $shape.Groups[3].Value
  $prev = 'Null'
  foreach ($one in $b.Infos) { Write-Info $bdir $one.Id (Remade-Info $b.Src $one.Src $one.Id $prev '' $one.Text); $prev = Fk $one.Id; $remade++ }
}
if ($remade -ne 13) { throw "re-made $remade of her 13 lines" }
# Every info SureAI conditions on her old voice faction must be one of the 13 just re-made.
$onFaction = @(Get-ChildItem -LiteralPath $gd -Recurse -Filter '*.yaml' | Where-Object { $_.Directory.Name -eq 'Responses' } | Where-Object { [IO.File]::ReadAllText($_.FullName).Contains('Faction: 1485C9:Skyrim.esm') }).Count
foreach ($fsRoot in @((Join-Path $ref 'EnderalFS\DialogTopics'))) { if (Test-Path -LiteralPath $fsRoot) { $onFaction += @(Get-ChildItem -LiteralPath $fsRoot -Recurse -Filter '*.yaml' | Where-Object { [IO.File]::ReadAllText($_.FullName).Contains('Faction: 1485C9:Skyrim.esm') }).Count } }
if ($onFaction -ne 13) { throw "SureAI conditions $onFaction infos on faction 1485C9, not 13" }

# ---- Her three topics
$common = $isTalia + $inducted + $notWorking
Write-Branch $ID.WhoBranch '_TWW_Talia_Who' $dlg $ID.WhoTopic
Write-Info (Write-PlayerTopic $ID.WhoTopic '_TWW_Talia_WhoTopic' $whoPrompt $ID.WhoBranch $dlg) $ID.WhoInfo (Info-Text $ID.WhoInfo $whoLines $common 'Null' '' @($ID.TeachTopic))
Write-Info (Write-PlayerTopic $ID.TeachTopic '_TWW_Talia_TeachTopic' $teachPrompt $ID.WhoBranch $dlg) $ID.TeachInfo (Info-Text $ID.TeachInfo $teachLines $isTalia)
Write-Branch $ID.BarterBranch '_TWW_Talia_Barter' $dlg $ID.BarterTopic
Write-Info (Write-PlayerTopic $ID.BarterTopic '_TWW_Talia_BarterTopic' $barterPrompt $ID.BarterBranch $dlg) $ID.BarterInfo $mine
# Until "All the Dead Souls" is done; from then on she asks for help herself (the force greet, 09).
Write-Branch $ID.MonasteryBranch '_TWW_Talia_Monastery' $dlg $ID.MonasteryTopic
Write-Info (Write-PlayerTopic $ID.MonasteryTopic '_TWW_Talia_MonasteryTopic' $monasteryPrompt $ID.MonasteryBranch $dlg) $ID.MonasteryInfo (Info-Text $ID.MonasteryInfo $monasteryLines ($common + $mq11bOpen + (Cond-Stage $tww 'LessThan' 10)))

# ---------------------------------------------------------------- refs in the shop
Assert-NotOverridden '0BCB8D' 'Skyrim.esm'
$shopSrc = Join-Path $ref 'Skyrim\Cells\5\0\SuntempleAlchemy - 0BCB8D_Skyrim.esm\RecordData.yaml'
$shopHeader = Cell-Header $shopSrc
if ($shopHeader -notmatch '(?m)^Owner: 0F76C8:Skyrim\.esm$') { throw 'the shop is no longer owned by SuntempleAlchemyFaction' }
$shopText = Read-Text $shopSrc
# Her place at the alchemy table: a crafting bench's origin is where its user stands, facing its
# heading; the tabletop lies ahead at local +y (bounds y -10..82).
$bench = [regex]::Match($shopText, '(?m)^  FormKey: 0F83FE:Skyrim\.esm\n(?:  [^\n]*\n)*?  Base: 0D54FF:Skyrim\.esm\n(?:  [^\n]*\n|    [^\n]*\n)*?  Placement:\n    Position: ([^,]+), ([^,]+), ([^\n]+)\n    Rotation: 0, -?0, ([^\n]+)\n')
if (-not $bench.Success) { throw 'alchemy table 0F83FE not found or changed shape' }
if ($shopText -notmatch '(?m)^  FormKey: 0F83F2:Skyrim\.esm\n(?:  [^\n]*\n)*?  Base: 0F770C:Skyrim\.esm\n(?:  [^\n]*\n|    [^\n]*\n)*?    Reference: 0F83FE:Skyrim\.esm\n') { throw "Talia's ref 0F83F2 no longer links to table 0F83FE" }
$bx = [double]::Parse($bench.Groups[1].Value, $inv); $by = [double]::Parse($bench.Groups[2].Value, $inv); $face = [double]::Parse($bench.Groups[4].Value, $inv)
$dirX = [Math]::Sin($face); $dirY = [Math]::Cos($face)          # heading: clockwise from +y
$floor = Navmesh-Height $shopSrc $bx $by
if ($null -eq $floor) { throw 'her place at the table is not on the navmesh' }
$standX = $bx - 40 * $dirX; $standY = $by - 40 * $dirY
$standZ = Navmesh-Height $shopSrc $standX $standY
if ($null -eq $standZ -or [Math]::Abs($standZ - $floor) -gt 1) { throw "the stand point ($(F $standX), $(F $standY)) is not on the floor's navmesh" }
if ($null -ne (Navmesh-Height $shopSrc ($bx + 40 * $dirX) ($by + 40 * $dirY)) -and (Navmesh-Height $shopSrc ($bx + 40 * $dirX) ($by + 40 * $dirY)) -lt $floor + 50) { throw 'there is walkable floor where the tabletop should be: the table faces the other way' }
$targetX = $bx + 40 * $dirX; $targetY = $by + 40 * $dirY; $targetZ = $floor + 95
$torius = [regex]::Match($shopText, '(?m)^  FormKey: 11804F:Skyrim\.esm\n(?:  [^\n]*\n)*?  Placement:\n    Position: ([^,]+), ([^,]+), ([^\n]+)\n')
if (-not $torius.Success) { throw "Torius's chest ref 11804F not found" }
# Her chest: beside Torius's, which SureAI keeps out of reach in a corner of the cell.
$chestPos = '{0}, {1}, {2}' -f $torius.Groups[1].Value, (F ([double]::Parse($torius.Groups[2].Value, $inv) - 150)), $torius.Groups[3].Value
# HER ROUND. SureAI's: table 0F83FE -> enchanter 0BD8B0 -> sweep 0F794E, meditate 0F794D, bench 0E91ED
# (all three in CapitalCityUpperTemple) -> table. Ours: table -> enchanter -> table.
$round = [regex]::Match($shopText, '(?m)^- MutagenObjectType: PlacedObject\n  FormKey: 0BD8B0:Skyrim\.esm\n(?:  [^\n]*\n)+').Value
if (([regex]::Matches($shopText, '(?m)^\s*(?:- )?Reference: 0BD8B0:Skyrim\.esm$')).Count -ne 1) { throw 'the enchanter 0BD8B0 is on more rounds than hers' }
$round = Sub $round '^  - Reference: 0F794E:Skyrim\.esm$' '  - Reference: 0F83FE:Skyrim.esm'
$round = Sub $round '^  Version2: \d+\n' ''
$refs = @"
Persistent:
- MutagenObjectType: PlacedObject
  FormKey: $(Fk $ID.ChestRef)
  MajorRecordFlagsRaw: 1024
  SkyrimMajorRecordFlags:
  - 0x400
  Base: $(Fk $ID.Chest)
  Placement:
    Position: $chestPos
  MajorFlags:
  - Persistent
- MutagenObjectType: PlacedObject
  FormKey: $(Fk $ID.StandMarker)
  MajorRecordFlagsRaw: 1024
  EditorID: _TWW_TaliaStandMarker
  SkyrimMajorRecordFlags:
  - 0x400
  Base: 000034:Skyrim.esm
  Placement:
    Position: $(F $standX), $(F $standY), $(F $standZ)
    Rotation: 0, 0, $(F $face)
  MajorFlags:
  - Persistent
- MutagenObjectType: PlacedObject
  FormKey: $(Fk $ID.CastTarget)
  MajorRecordFlagsRaw: 1024
  EditorID: _TWW_TaliaCastTarget
  SkyrimMajorRecordFlags:
  - 0x400
  Base: 00003B:Skyrim.esm
  Placement:
    Position: $(F $targetX), $(F $targetY), $(F $targetZ)
  MajorFlags:
  - Persistent

"@ -replace "`r`n", "`n"
Write-Text (Join-Path $tree 'Cells\5\0\SuntempleAlchemy - 0BCB8D_Skyrim.esm\RecordData.yaml') ($shopHeader + $refs.TrimEnd("`n") + "`n" + $round)

Write-Seq
"Talia ${fkTalia}: voice $(Fk $ID.VoiceType), vendor faction $(Fk $ID.VendorFaction) listed first, chest $(Fk $ID.Chest) (ref $(Fk $ID.ChestRef) at $chestPos)"
"stock: $($lower.Count) tomes below Master, $($masterTomes.Count) Master tomes behind $(Fk $ID.MasterGlobal)"
"13 of her lines re-made; stand marker ($(F $standX), $(F $standY), $(F $standZ)), cast target ($(F $targetX), $(F $targetY), $(F $targetZ))"
