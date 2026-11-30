# Light Magic (Restoration) Master/Expert inventory — research for a quest-gated Master Light vendor

**Status:** research only, 2026-11-30. Read from the Spriggit trees on disk: `reference/base/Skyrim`
(base Enderal), `reference/base/EnderalFS` (Forgotten Stories, **wins**), `reference/base/Update`,
`src/Apocalypse/ApocalypseESP`, `src/Triumvirate/TriumvirateESP`. Load order assumed
`Skyrim → Update → FS → Apocalypse → Triumvirate`. Everything here is **[verified from the YAML]**
unless marked **[unverified]**; nothing was checked in game.

Method: a Node script indexed every Spell, MagicEffect, Book, LeveledItem, Container, Faction and
NPC in those five trees (last override wins), picked every Spell whose `HalfCostPerk` is one of
the three tier tags below, joined each to the Book that teaches it (`Teaches.Spell`, **or** the
`spellToTeach` script property used by FS's Mythical tomes), then walked every LeveledItem /
Container upward to the chests. Merchant names come from chest → placed REFR → Faction
`MerchantContainer` → NPC with that faction → English `Name`.
The script and raw dumps are in the session scratchpad (not committed).

| Tier tag (`HalfCostPerk`) | FormKey |
|---|---|
| `RestorationMaster100` — Master Light Magic | `0C44CA:Skyrim.esm` |
| `RestorationExpert75` — Expert Light Magic | `0C44C9:Skyrim.esm` |
| `DestructionMaster100` — Master Elementalism | `0C44C2:Skyrim.esm` |

Arcane Fever effects looked for: `11A4B6:Skyrim.esm` (`_00E_IncreaseArcaneFeverFFSelf`),
`0493DF:Skyrim.esm` (Mental Expert 0.67× variant), `106EA4:Skyrim.esm` + `02F42E:FS` (concentration
pair), and FS's `_00E_IncreaseArcaneFeverFFTarget` (on Second Breath).

---

## 1. Enderal (base + FS) — Light Magic

### 1a. Master Light Magic spells (`RestorationMaster100`)

| EditorID | FormKey | English name | Mana | ManualCostCalc | Cast / target | Effects | Heals | Arcane Fever |
|---|---|---|---|---|---|---|---|---|
| `_40E_SpellBoon` | `12E165:Skyrim.esm` (FS overrides) | Boon (Rank VI) | 53 | yes | Concentration / Self | Restore Health 39/s; Restore Stamina 7 (cond. perk `069D05`) | **self** | `106EA4` 0.5 + `02F42E` 0.34 (cond.) — the concentration pair |
| `_40E_SpellLifeAbsorption` | `12E175:Skyrim.esm` | Life Absorption (Rank VI) | 40 | yes | Concentration / Aimed | Absorb Health 24 | drain (self via absorb) | none |
| `_50E_SpellBlessingOfLife` | `04623D:Skyrim.esm` | Blessing of Life (Rank V) | **310** | yes | FF / Self | Fortify Health +105 for 360 s; `_00E_DispelMagicBlessing` | self (max-HP buff, not a heal) | none |
| `_55E_SpellFlashHeal` | `12E168:Skyrim.esm` | Flash Heal (Rank V) | 170 | yes | FF / Self | Restore Health 130; Restore Stamina 20 (cond.) | **self** | `11A4B6` 5 + `0493DF` 3.35 |
| `_55E_SecondBreath` | `01F0D2:FS` | Second Breath (Rank V) | 148 | yes | FF / TargetActor | Restore Health 130 + Stamina 33 (cond.) | **other actor** | FS `_00E_IncreaseArcaneFeverFFTarget` 2 (on target) |
| `_60E_FS_Mystical_Panacea` | `01EC3A:FS` | Panacea (Mythical) | 150 | yes | FF / Self | `_60E_FS_Mystical_PanaceaCastME` M50 D30 (scripted) | self (scripted, not an AV heal) | `11A4B6` 10 + `0493DF` 6.7 |
| `_FS_NQR05_SC17_TharaelTrapSP` | `02A064:FS` | Tharael Trap | 988 | no | — | Turn Greater Undead area | — | quest NPC spell (cast by package `02A053`), **not player content** |

### 1b. Expert Light Magic spells (`RestorationExpert75`)

| EditorID | FormKey | English name | Mana | MCC | Cast / target | Effects | Heals | Fever |
|---|---|---|---|---|---|---|---|---|
| `_25E_SpellProtectionFromMagic` | `135736:Skyrim.esm` | Protection from Magic (Rank III) | 80 | yes | FF / Self | Resist Magic 20 for 240 s | — | — |
| `_30E_SpellCircleOfProtection` | `135733:Skyrim.esm` | Circle of Protection (Rank IV) | 50 | yes | FF / Self | Circle of Protection 32, 25 s | — | — |
| `_31E_SpellLifeAbsorption` | `12E174:Skyrim.esm` | Life Absorption (Rank V) | 36 | yes | Conc / Aimed | Absorb Health 18 | drain | — |
| `_32E_SpellBoon` | `12E164:Skyrim.esm` (FS overrides) | Boon (Rank V) | 43 | yes | Conc / Self | Restore Health 31; Stamina 6 (cond.) | self | `106EA4` + `02F42E` |
| `_32E_SpellFlashHeal` | `12E167:Skyrim.esm` | Flash Heal (Rank IV) | 140 | yes | FF / Self | Restore Health 90; Stamina 15 (cond.) | self | `11A4B6` 5 + `0493DF` 3.35 |
| `_35E_SpellTurnUndead` | `13572E:Skyrim.esm` | Turn Undead (Rank IV) | 65 | yes | FF / Aimed | Turn Greater Undead 35, 35 s; push | — | — |
| `_40E_SpellBlessingOfLife` | `12E169:Skyrim.esm` | Blessing of Life (Rank IV) | 260 | yes | FF / Self | Fortify Health +85, 360 s | self (buff) | — |
| `_32E_SecondBreath` | `01F0D6:FS` | Second Breath (Rank IV) | 98 | yes | FF / TargetActor | Restore Health 90, Stamina 25 | other | `…FFTarget` 2 |
| `_40E_Elixir` | `01FEAE:FS` | Elixir (Rank IV) | 100 | yes | FF / Aimed | Elixir: Health 60 + Stamina 80 over 40 s | other (aimed) | **none** |

### 1c. Tomes for the Master/Expert spells, and where they are sold

All prices are the Book `Value`. "LevelD" = `_00ETraderSpellBooksLevelD 14479B:Skyrim.esm`
(FS version: flags `CalculateFromAllLevelsLessThanOrEqualPlayer` + `CalculateForEachItemInCount`,
no ChanceNone, 40 entries). "LevelC" = `_00ETraderSpellBooksLevelC 1376C8`. "LootD" =
`_00E_SpellBooksLootD 1447A3` (Apocalypse's override wins: ChanceNone 0.7, 69 entries). L = the
entry's level inside the list (the player level at which it can appear).

| Tome EditorID | FormKey | Value | Teaches | Vendor list (L) | Loot list (L) |
|---|---|---|---|---|---|
| `_40E_SpellBookBoon` | `12E16E` | 250 | Boon VI (Master) | LevelD L35 | LootD L40 |
| `_40E_SpellBookLifeAbsorption` | `12E179` | 220 | Life Absorption VI (Master) | LevelD L35 | LootD L40 |
| `_55E_SpellBookFlashHeal` | `12E171` | 220 | Flash Heal V (Master) | LevelD L51 | LootD L55 |
| `_55E_FS_SpellSecondBreath` | `01F0DB:FS` | 220 | Second Breath V (Master) | LevelD L50 | LootD L54 |
| `_50E_SpellBookBlessingOfLife` | `04623C` | 200 | Blessing of Life V (Master) | **none** | **none** — only in `_00E_Test_Container_Book 0465AE` |
| `_60E_FS_Spellbook_Mystical_Panacea` | `01EFE2:FS` | **1600** | Panacea (Mythical) | `_00E_FS_MysticalSpellBooks 01EC56` **L60**, ChanceNone 0.33 | crate `_01E_CrateWeathered_Fill_Mystical 01EC5A` only holds Blizzard |
| `_25E_SpellBookProtectionFromMagic` | `135729` | 70 | PfM III (Expert) | LevelC L24 | LootC L25 |
| `_30E_SpellBookCircleOfProtection` | `13572C` | 115 | CoP IV (Expert) | LevelC L28 | LootC L30 |
| `_31E_SpellBookLifeAbsorption` | `12E178` | 180 | LA V (Expert) | LevelD L27 | LootD L31 |
| `_32E_SpellBookBoon` | `12E16D` | 180 | Boon V (Expert) | LevelD L28 | LootD L32 |
| `_32E_SpellBookFlashHeal` | `12E170` | 150 | Flash Heal IV (Expert) | LevelD L28 | LootD L32 |
| `_35E_SpellBookTurnUndead` | `135725` | 65 | Turn Undead IV (Expert) | LevelD L30 | LootD L35 |
| `_40E_SpellBookBlessingOfLife` | `12E16A` | 200 | BoL IV (Expert) | LevelD L35 | LootD L40 |
| `_32E_FS_SpellSecondBreath` | `01F0DA:FS` | 140 | Second Breath IV (Expert) | LevelD L32 | LootD L32 |
| `_40E_FS_Spell_Elixir` | `01FEB2:FS` | 220 | Elixir IV (Expert) | LevelD L40 | LootD L40 |

The Mythical tome is script-taught (`_00E_FS_MysticalSpellBookSC`) and has `requiredPerk`
`069D0A:Skyrim.esm` = `_00E_Class_Thaumaturge_P09_MentalMaster` — the player cannot learn Panacea
without that talent. `_00E_FS_MysticalSpellBooks` carries **no** `CalculateFromAll…` flag and every
entry is Level 60, so in stock FS it should yield nothing below player level 60 **[unverified in
game]**. EGO rewrites it to Level 20 / ChanceNone 0.35 (see §5).

`_00E_Test_Container_Book 0465AE` is a dev test container holding every tome; its placement in a
reachable cell was **not checked** **[unverified]** — treat `_50E_SpellBookBlessingOfLife` as
unobtainable in normal play until proven otherwise. The same is true of `_50E_SpellBookFireCloak`
and `_50E_SpellBookWinterSkin` (§2).

#### Chests that draw LevelD / LevelC / the Mythical list (FS versions)

| Chest | FormKey | Merchant (resolved NPC name) | LevelD draws | LevelC draws | Mythical draws |
|---|---|---|---|---|---|
| `_00E_Merchant_CCFunkentanz` | `102AD5` | Gabrielle / Merrel Emberlord (Ark, *Emberlord and Fireflash*) | **70** | 60 | — |
| `_00E_Merchant_STTurious` | `118050` | Torius Flamedrink, Talia Flamedrink, Archmagister Lexil Merrâyil (Sun Temple alchemy faction) | **40** | 45 | 1 |
| `_00E_Merchant_CCMirellasAlchemy` | `106EA7` | Mirella Godshand (Ark) | 10 | — | — |
| `_00E_FS_NQ07_Merchant_Aurora` | `024A7C:FS` | Aurora Leklerk | 10 | — | — |
| `_00E_Merchant_Nordwind_Traveller_01` | `0375C8` | Traveler (Nordwind camp) | 7 | 8 | — |
| `_00E_Merchant_UC_Barnabas` | `13824A` | Barnabas (Undercity) | 5 | 2 | — |
| `_00E_Merchant_MaxusTabbakus02` | `022BF2` | Maxus Tabbakus (Duneville) — *faction link not resolved by the script* | 1 | 1 | 1 |
| `_00E_Merchant_CCSteinschlag` | `0F9320` | Ora Stonehand (Ark) | — | 20 | 1 |
| `_00E_Merchant_FlusshaimTarhutieContainer` | `05BCD6` | Tarhutie Leklerk | — | 10 | — |

LevelD has 40 entries, so even Funkentanz's 70 draws give any one named Master Light tome a low,
random chance per restock — Master Light is **available at random, never findable on demand**.

### 1d. Rank chains (Light Magic)

The prefix is the player level the rank unlocks at (CLAUDE.md "Rank N is an upgrade chain").

| Line | Ranks (book prefix) | Master rank(s) |
|---|---|---|
| Boon (self heal, conc.) | `_05E` I, `_10E` II, `_17E` III, `_24E` IV, `_32E` V (Expert), `_40E` VI | VI |
| Flash Heal (self heal, burst) | `_07E` I, `_14E` II, `_22E` III, `_32E` IV (Expert), `_55E` V | V |
| Life Absorption | `_01E`, `_10E`, `_16E`, `_22E`, `_31E` V (Expert), `_40E` VI | VI |
| Blessing of Life | `_01E`, `_15E`, `_30E`, `_40E` IV (Expert), `_50E` V | V (test container only) |
| Second Breath (FS, heal other) | `_07E`, `_14E`, `_22E`, `_32E` IV (Expert), `_55E` V | V |
| Elixir (FS) | `_10E`, `_20E`, `_30E`, `_40E` IV (Expert) | — |
| Protection from Magic | `_05E`, `_15E`, `_25E` III (Expert) | — |
| Circle of Protection | `_05E`, `_10E`, `_20E`, `_30E` IV (Expert) | — |
| Turn Undead | `_05E`, `_15E`, `_25E`, `_35E` IV (Expert) | — |
| Panacea (Mythical) | single, `_60E` | Mythical |

---

## 2. Enderal — Master Elementalism (`DestructionMaster100`)

| EditorID | FormKey | Name | Mana | MCC | Tome (Value) | Distribution |
|---|---|---|---|---|---|---|
| `_44E_SpellChainLightning` | `12E15D` | Chain Lightning (Rank V) | 70 | yes | `134822` (150) | LevelD L44, LootD L44 |
| `_44E_SpellFireBall` | `12E158` | Fireball (Rank V) | 66 | yes | `13E3CD` (170) | LevelD L44, LootD L42 |
| `_44E_SpellFrostwind` | `12E160` | Frostwind (Rank V) | 60 | yes | `14485B` (70) | LevelD L42 only |
| `_48E_SpellBlazingSpark` | `12E148` | Blazing Spark (Rank VI) | 80 | yes | `12E150` (320) | LevelD L45, LootD L48 |
| `_48E_SpellFireBolt` | `12E140` | Firebolt (Rank VI) | 68 | yes | `12E14C` (350) | LevelD L45, LootD L48 |
| `_48E_SpellIceSpike` | `12E144` | Ice Spike (Rank VI) | 54 | yes | `12E155` (280) | LevelD L45, LootD L48 |
| `_54E_SpellChainLightning` | `12E15E` | Chain Lightning (Rank VI) | 80 | yes | `134821` (180) | LevelD L50, LootD L54 |
| `_54E_SpellFireBall` | `12E159` | Fireball (Rank VI) | 78 | yes | `13E3CE` (200) | LevelD L50, LootD L54 |
| `_54E_SpellFrostwind` | `12E161` | Frostwind (Rank VI) | 70 | yes | `14485C` (75) | LevelD L50, LootD L50 |
| `_50E_SpellFireCloak` | `03AE9F` | Fire Cloak (Rank II) | 270 | yes | `045DC3` (52) | **test container only** |
| `_50E_SpellWinterSkin` | `03AEA2` | Winter Skin (Rank II) | 270 | yes | `045DC4` (52) | **test container only** |
| `_60E_FS_Mystical_Blizzard` | `07E8E4` | Blizzard (Mythical) | 300 | yes | `01EC53:FS` (1600) | Mythical list L60; also `_01E_CrateWeathered_Fill_Mystical 01EC5A` |
| `_60E_FS_Mystical_Canonade` | `01EC36:FS` | Cannonade (Mythical) | 110 | yes | `01EC50:FS` (1600) | Mythical list L60 |
| `_60E_FS_Mystical_Eletrocution` | `01EC37:FS` | Thunderclap (Mythical) | 75 | yes | `01EC54:FS` (1600) | Mythical list L60 |

Elementalism Mythicals require `069D1D` `_00E_Class_Elementalist_P09_UnleashedMight`. The fifth
entry of the Mythical list is `_60E_FS_Spellbook_Mystical_Accelerate 01EC52:FS` (Mentalism, needs
`069D0A`). A separate `_00E_FS_MysticalSpellBooks_Forbidden 01EC55` holds Summon Atrocity and
Thought Implosion (need `069D2C`). No Enderal damage spell carries Arcane Fever (correct per CLAUDE.md).

---

## 3. Our mods

### 3a. Apocalypse — Master Light Magic (10 tomes, all **loot-only**)

| Tome | FormKey | Value | Spell | Spell FormKey | Mana | MCC | Effect summary | Heals | Fever |
|---|---|---|---|---|---|---|---|---|---|
| `WB_R100_Bloodseeker_Book` | `047343` | 505 | Bloodseeker | `048398` | 115 | yes | Aimed, 30 s mark | — | — |
| `WB_R100_BreathOfArkay_Book` | `03EB8F` | 380 | Breath of Tyr | `12B063` | 68 | yes | Conc. self charge; releases `_Level0`–`_Level9` procs (Restore Health 50–500) | self (via procs) | each proc carries `11A4B6` + `0493DF` (5→19) |
| `WB_R100_CircleOfDeath_Book` | `03EB90` | 385 | Circle of Death | `01220F` | 130 | yes | self aura 30 s | — | — |
| `WB_R100_DustToDust_Book` | `03EB92` | 350 | Dust To Dust | `11122C` | 240 | yes | self area 50, anti-undead | — | — |
| `WB_R100_InfiniteLight_Book` | `03EB93` | 485 | Infinite Light | `02F66E` | 68 | yes | Conc. **Aimed** area 60 heal 150 + Stamina | **others/area** | **none** (Aimed — `11A4B6` cannot be used, per CLAUDE.md) |
| `WB_R100_KingsHeart_Book` | `03EB94` | 325 | King's Heart | `033CCA` | 120 | yes | self buff 60 s (+ ability `0BA3A2` Health 15) | self (max HP) | `11A4B6` 12 + `0493DF` 8.04 |
| `WB_R100_LifesFinale_Book` | `089711` | 450 | Life's Finale | `083FA8` | 195 | yes | self area 35 damage aura | — | — |
| `WB_R100_MeridiasWrath_Book` | `05E218` | 340 | Malphas' Wrath | `0362C7` | 225 | yes | self 30 s, spawns `Starstorm` | — | — |
| `WB_R100_Transcendence_Book` | `089710` | 395 | Transcendence | `086B2E` | 240 | yes | Magicka buff + self-harm 20 s | — | — |
| `WB_R100_WormShroud_Book` | `03EB91` | 315 | Worm Shroud | `12CB8D` | 275 | yes | self cloak 120 s | — | — |

Distribution: every one sits in `ZP_Apoc_Tomes_R100 1C1E75` (47 Master tomes of all five schools,
`CalculateFromAll…`, no ChanceNone), which is injected **4×** at Level 40 into `_00E_SpellBooksLootD`
(69 entries, ChanceNone 0.7) — so loot chests (`04E_ChestLarge01Beute01Gross` and kin via
`04E_BeuteGro`/`04E_BeuteMittel`). They also appear in Enai's `WB_Restoration_Chest 0B57A9` and the
dead `WB_MGRitualRestorationBooks 118987` (missing Global), neither reachable — no placed reference to
`WB_Restoration_Chest` exists in Apocalypse's Cells/Worldspaces.

This is deliberate and explicitly provisional: `src/Apocalypse/tools/07-place-vendor-tomes.ps1`
sets `$PENDING = '^WB_[ADRCI]100_'` ("every Master tome: loot-only", decided 2026-11-26) and notes
on the Emberlord vendor: *"Its Master tomes are being re-homed (see $PENDING below) and are
loot-only until then."* It asserts `$LOOT_ONLY = 47`. **A Master Light vendor is that re-homing.**

Anomaly: `WB_Res_HealMana2_Spell_MysticWind 0E8B77` (Mystic Wind, 68 mana) carries
`RestorationMaster100` but is taught by an **Apprentice** tome `WB_R025_MysticWind_Book 03EB80`
(value 90, sold by Kurro). Enai's tag, probably a slip; it means Enderal's Master-tier talent
discounts/EGO's Master multiplier apply to an Apprentice spell **[unverified intent]**.

### 3b. Apocalypse — Expert Light Magic (9 tomes, all at **Emberlord and Fireflash**)

All via the hook `GabrielleFunkenfrst_CustomMerchandise 0302D5:FS` (UseAll) → chest
`_00E_Merchant_CCFunkentanz 102AD5`. Also in `ZP_Apoc_Tomes_R075 1C1E74` loot.

| Tome | FormKey | Value | Spell (as taught) | Mana | Heals / Fever |
|---|---|---|---|---|---|
| `WB_R075_BloodBoil_Book` | `03EB8A` | 300 | `WB_Res_Blood4_Spell_BloodBoil` | 49 | — |
| `WB_R075_Decompose_Book` | `03EB8E` | 280 | `WB_Res_Necro4_Spell_Decompose` | 95 | — |
| `WB_R075_HealingBlossom_Book` | `03EB8D` | 280 | `WB_Res_HealRegen4_Spell_HealingBlossom` | 110 | self heal, `11A4B6` 8 + `0493DF` 5.36 |
| `WB_R075_NaturesBalance_Book` | `03EB8C` | 315 | `WB_Res_Peace4_Spell_NaturesBalance` | 225 | — |
| `WB_R075_PoisonedChalice_Book` | `15E723` | 265 | `WB_Res_HealCurse4_Spell_PoisonedChalice` | 75 | — |
| `WB_R075_Resurgence_Book` | `03EB8B` | 280 | `WB_Res_Heal4_Spell_Resurgence_NPC` | 125 | self heal, `11A4B6` 5 + `0493DF` 3.35 (cond.) |
| `WB_R075_SerpentsScale_Book` | `15E719` | 285 | `WB_Res_Disease4_Spell_SerpentsScale` | 120 | — |
| `WB_R075_TreeRings_Book` | `03EB86` | 275 | `WB_Res_Buff4_Spell_TreeRings_NPC` | 100 | — |
| `WB_R075_Willpower_Book` | `15E71F` | 285 | `WB_Res_Arcane4_Spell_Willpower` | 49 | — |

### 3c. Apocalypse — Master Elementalism (10 tomes, all loot-only, same `ZP_Apoc_Tomes_R100`)

`WB_D100_Apocalypse_Book 03E095` (425), `…CyclonicRift 03E099` (360), `…FingersOfTheMountain 03E096`
(395), `…Flamestrike 03E097` (300), `…ForbiddenSun 05E219` (400), `…FrozenOrb 03E098` (380),
`…HowlingBlast 08970A` (415), `…StaticDome 08970B` (365), `…Twister 03E09A` (355), `…Volcano 047345`
(420). Spell mana 68–150, all `ManualCostCalc`.

### 3d. Triumvirate — Master and Expert Light Magic

All sold deterministically at **Torius** via `TuriousFlammentrunk_CustomMerchandise 0302FE:FS`
(UseAll) → `_00E_Merchant_STTurious 118050`, through per-line sublists. Also in the unplaced
`TVR_Any_Container_CheatChest 41EC95` (debug). FormKeys are `:Triumvirate - Mage Archetypes.esp`.

| Tier | Tome | FormKey | Value | Spell | Spell FormKey | Mana | MCC | Effect | Heals | Fever |
|---|---|---|---|---|---|---|---|---|---|---|
| **Master** | `TVR_Cleric_R100_Book_MassImmortality` | `41EC75` | 345 | Mass Immortality | `1EC531` | 180 | yes | Regenerate Health M2500, 30 s, area 50 | **self + area** | **none** |
| **Master** | `TVR_Druid_R100_Book_SpiritOfTheSun` | `41EC89` | 317 | Spirit of the Sun | `27F3B6` | 220 | yes | self spirit/cloak 120 s; cloak proc `2C115A` heals | self (proc) | **none** |
| **Master** | `TVR_Shaman_R100_Book_ShieldOfAwe` | `414A04` | 285 | Shield of Awe | `3AF461` | 170 | yes | self ward 60 s, hazard drains MR | — | — |
| Expert | `TVR_Cleric_R075_Book_Aura_3` | `41EC74` | 239 | Aura of Thorns | `1E742B` | 49 | yes | Conc. self aura; proc `1F675D` heals 100 area | self (proc) | none |
| Expert | `TVR_Druid_R075_Book_BrambleGrowth` | `41EC88` | 229 | Bramble Growth | `27F3B4` | 49 | yes | Conc. aimed hazard | — | — |
| Expert | `TVR_Shaman_R075_Book_SpiritStorm` | `414A01` | 239 | Spirit Storm | `3B9685` | 49 | yes | Conc. aimed drain | — | — |

(The Shaman totem sub-spell `Grand Healing 3BE7AF` is Expert-tagged and heals 150 self+area with no
Fever, but has no tome.) **Triumvirate's tools contain no Arcane Fever step at all** — grep of
`src/Triumvirate/tools` for `arcane|fever|11A4B6` finds nothing — so its Light-Magic heals are
untaxed, unlike Apocalypse's (`09-arcane-fever-heals.ps1`). Worth a decision before a Master Light
vendor puts Mass Immortality next to Enderal's taxed Boon/Flash Heal.

Triumvirate Master Elementalism (for completeness): `TVR_Cleric_D100_Book_StormOfVengeance 41EC70`
(323) at Torius; `TVR_Shadow_D100_Book_DrainingMist 419B24` (315) at Sister Envy
(`SisterEnvy_CustomMerchandise 0302ED` → `_00E_Merchant_Rhalata_SisterEnvyContainer 01E893:FS`);
`TVR_Warlock_D100_Book_HurlIntoOblivion 419B57` (302) at Tarhutie (`Tarhutie_CustomMerchandise 0302F7`).

---

## 4. Summary

| Source | Master Light tomes | Expert Light tomes | Master Elementalism tomes |
|---|---|---|---|
| Enderal base + FS | 6 (Boon VI, Life Absorption VI, Flash Heal V, Second Breath V, Blessing of Life V\*, Panacea Mythical) | 9 | 14 (9 ranked, 2 cloaks\*, 3 Mythical) |
| Apocalypse | 10 | 9 | 10 |
| Triumvirate | 3 | 3 | 3 |
| **Total** | **19** | **21** | **27** |

\* reachable only through `_00E_Test_Container_Book` **[unverified whether placed]**.

**Who sells Master Light Magic today (stock FS + our two mods, no EGO):**

| Vendor | What | How |
|---|---|---|
| Torius (Sun Temple, `118050`) | Triumvirate's 3 Master Light tomes, **guaranteed every restock** | `TuriousFlammentrunk_CustomMerchandise 0302FE` (Triumvirate owns this hook) |
| Torius | Enderal's Boon VI / Life Abs. VI (L35+), Second Breath V (L50+), Flash Heal V (L51+) — **random** | 40 LevelD draws |
| Emberlord and Fireflash (Ark, `102AD5`) | same 4 Enderal Master tomes — random | 70 LevelD draws (the best odds) |
| Mirella Godshand, Aurora Leklerk, Nordwind Traveler, Barnabas, Maxus Tabbakus | same 4 — random | 10 / 10 / 7 / 5 / 1 LevelD draws |
| Torius, Ora Stonehand, Maxus Tabbakus | Panacea (Mythical) — random, ChanceNone 0.33, Level 60 entry | 1 draw each of `_00E_FS_MysticalSpellBooks` |
| *nobody* | **all 10 Apocalypse Master Light tomes** | loot-only, `ZP_Apoc_Tomes_R100` 4× in `LootD` (L40, CN 0.7, 10 of 47 tomes behind the sublist) |
| *nobody* | Blessing of Life (Rank V) | test container only |

Implications for a quest-gated Master Light vendor:

- The natural payload is **Apocalypse's 10 Master Light tomes** — the one set with no vendor, and
  the re-homing `tools/07` is already waiting for (`$PENDING`). Wiring them in means narrowing
  `$PENDING` and updating `$LOOT_ONLY = 47` and `verify-vendor-reachability.ps1`'s "47 Master
  loot-only" expectation.
- Torius's hook is **Triumvirate's**; Apocalypse's verifier fails if a hook is shared. A new NPC
  with its own chest (like Apocalypse's Riverville Shrouded Mage, `18-shrouded-mage-riverville.ps1`)
  avoids hook contention entirely, and a quest stage/global can gate it.
- Unpriced-by-Enderal outliers to weigh: Apocalypse Master tome values 315–505 sit above Enderal's
  Master Light tomes (200–250) and Enderal's 350 tome ceiling outside uniques; FS Mythicals are 1600.
- Self-heal tax is inconsistent across sources (Enderal + Apocalypse taxed; Triumvirate and
  Infinite Light untaxed).

## 5. EGO note **[verified from `reference/mods/EGO`, not in game]**

EGO overrides `_00ETraderSpellBooksLevelD` (25 entries, ChanceNone 0.15; Boon VI, Flash Heal V,
Second Breath V and **Blessing of Life V** all at Level 15), `_00E_SpellBooksLootD`, and
`_00E_FS_MysticalSpellBooks` (Level 20, ChanceNone 0.35), plus the Funkentanz and Torius chests
(as do KataPUMB, KataEmberlord, LevelingRedoneEGO, xxOpenSpells). Under EGO, Enderal's Master Light
becomes reachable much earlier and Blessing of Life V becomes obtainable. Apocalypse's LootD override
was built from FS, so whichever of EGO/Apocalypse loads later wins that list (guardrail 5) — not
re-checked here.
