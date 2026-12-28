# How Enderal differs from Skyrim (and what that breaks in a port)

> Moved out of [`CLAUDE.md`](../../CLAUDE.md) on 2026-12-20 to keep that file short; the text is
> unchanged. "Above", "below" and "guardrail N" refer to `CLAUDE.md`, which keeps a
> one-line summary of each rule here.

This is the section to read before assuming a Skyrim mod "just works". Each entry is a verified
mechanism plus the class of patch it invalidates.

> **Porting a Skyrim mod? Use the `skyrim-to-enderal-porter` subagent first**, before planning or
> authoring anything. It runs the kill-checks in order — form version, load-proof, SKSE build,
> masters, distribution, override collisions — and decides whether the mod is portable at all and
> whether it needs a *patch* or a *replacement plugin*. The first two checks take minutes and both
> have already cost this repo a full build-and-debug cycle when skipped.
>
> **For a spell or magic mod, follow it with `enderal-magic-porter`.** That one carries everything the
> Apocalypse port cost: the five renamed schools (Alteration is *Mentalism*, Illusion is *Psionics* —
> the intuitive pairing is wrong), rebuilding distribution when Enderal has no spell tomes at all,
> repricing onto a 20–350 range, making self-heals pay Arcane Fever, renaming the Elder Scrolls gods
> out of every string, and renaming the Daedra and Dwemer summons into Enderal's own vocabulary.

**Progression is not Skyrim's.** There is no learn-by-doing and no vanilla perk tree UI. Enderal's
*talents* are three-tier **Perks** paired with **WordOfPower** unlocks, read back via
`_00E_TalentLibrary.GetPlayerTalentLevel(Perk01, Perk02, Perk03)` and
`GetTalentLevel(Word01, Word02, Word03)`. **[verified]** The character sheet is a **custom menu** (**2.1.4.4:** `_00E_Game_SkillmenuSC` is removed and affinities moved to `_00E_AffinityControl`; the menu is presumably drawn by `EnderalSE.dll`, unverified) —
`_00E_Game_SkillmenuSC`, a script on a ReferenceAlias that registers for `"Journal Menu"` and draws
Enderal's own UI. **[verified]**

> **Consequence.** A combat mod that adds perks to vanilla perk trees puts them somewhere the player
> can never see or buy. Combat patches must hang new behaviour off Enderal's own perks/talents, or
> off keywords and combat styles, not off the vanilla progression UI.

**Lighting is wholly replaced.** SureAI's own readme: *"since Enderal changes all light settings, no
ENB preset made for Skyrim would produce adequate lighting in Enderal. Furthermore, ENB mods may
deactivate fadeouts in cutscenes, leading to visual bugs."* **[verified — quoted from
`enderal readme.txt`]**

> **Consequence.** For the visuals pillar, a Skyrim ENB/weather/lighting mod is a starting point, not
> a drop-in. Budget for an Enderal-specific reconciliation pass, and watch cutscene fades — they are
> a known ENB casualty and they are everywhere in Enderal's story.

**Skyrim mods need conversion, by the author's own statement.** *"Enderal uses its own master file
(ESM). Mods that were developed for Skyrim must be adjusted to it before they can safely be used in
Enderal."* **[verified — `enderal readme.txt`]** In practice a Skyrim mod that only edits
`Skyrim.esm` records may load, but Enderal has usually already overridden the record you care about,
and Enderal's copy wins or loses purely on load order.

**The five magic schools are renamed, not replaced.** Enderal keeps all five vanilla magic
ActorValues and only changes what they are *called*. **[verified]** — read off the `AlchFortify*`
magic effects' display strings in `reference/base/Skyrim/MagicEffects/`, and corroborated by
`_00E_BookMagicDisciplines*` and the `_00E_MagicSchool*` load screens:

| Vanilla `MagicSkill` | Enderal discipline | Higher school |
|---|---|---|
| Destruction | **Elementalism** | (an art of its own) |
| Conjuration | **Entropy** | Sinistra |
| Restoration | **Light Magic** | Thaumaturgy |
| Alteration | **Mentalism** | Thaumaturgy |
| Illusion | **Psionics** | Sinistra |

> Note the last two: **Alteration is Mentalism and Illusion is Psionics.** The intuitive pairing
> (Illusion→Mentalism) is wrong, and getting it backwards mis-files every spell in a magic patch.

> **Keep a ported spell's `HalfCostPerk` — it is the hook Enderal's talents already read.**
> **[verified 2026-08-24]** Enderal reuses **all 25 vanilla school perks** (`AlterationNovice00` …
> `RestorationMaster100`) as tier tags, and **14 of its own talent perks** — the Elementalist,
> Sinistrope, Thaumaturge and Affinity lines — key off them with
> `SpellHasCastingPerkConditionData`, the condition that asks *"is this spell's `HalfCostPerk` X?"*.
> `_00E_Class_Thaumaturge_P02_MentalNovice` is the worked example: `ModSpellCost × 0.7` for any
> spell tagged `AlterationNovice00`/`Apprentice25` or `RestorationNovice00`/`Apprentice25`.
>
> So the vanilla field a porter is most tempted to strip as "Skyrim progression cruft" is in fact
> what makes an Enderal mage's talent discounts apply to the ported spell. Set it to the right tier
> and leave it. All 126 of Triumvirate's `HalfCostPerk` references resolve untouched.

> **A ported spell's MANA COST is computed by the engine unless `ManualCostCalc` is set — and the
> formula punishes duration, not power.** **[verified 2026-09-01]** A `SPELL` record's stored
> `BaseCost` is only used when the flag is on. Without it the engine derives the cost at runtime:
>
> ```
> cost = sum over effects of  MGEF.BaseCost * magnitude^1.1 * (duration / 10)^1.1
> ```
>
> **Enderal never relies on that: 271 of the 274 spells its own tomes teach carry `ManualCostCalc`,**
> so every SureAI cost is a number a designer typed. The three that do not are
> `_00E_SpellFireExtinguisherMQ04` and the two ranks of Silence — and Silence Rank II at **309** is
> the most expensive Apprentice-tier spell in the game, which is the tell.
>
> **Neither Apocalypse nor Triumvirate sets the flag on a single player spell**, so all 250 of their
> costs were whatever the Creation Kit's formula produced. The duration term is what wrecks it:
> Conjure Battlemage is a 50-cost effect with a 180 s duration, so `(180/10)^1.1 = 23.9` and the
> spell billed **1201**. A long buff or summon is charged for being long.
>
> Enderal's authored bands, from its own tome-taught spells (`reference/base/*/Books` →
> `Teaches.Spell`, joined to `Spells/`, `ManualCostCalc` only):
>
> | Tier | n | min | p25 | med | p75 | max |
> |---|---|---|---|---|---|---|
> | Novice | 51 | 6 | 14 | 21 | 38 | 140 |
> | Apprentice | 52 | 12 | 27 | 40 | 55 | 140 |
> | Adept | 51 | 10 | 34 | 55 | 80 | 200 |
> | Expert | 57 | 29 | 49 | 65 | 110 | 260 |
> | Master | 38 | 38 | 68 | 80 | 170 | **310** |
>
> Against that, Apocalypse ran 50 / 80 / 170 / 361 / 689 with a **1607** ceiling and Triumvirate
> 50 / 66 / 168 / 323 / 1189 with a **1484** ceiling — the gap widening with tier, because that is
> where the long durations live. **310 is the whole-game ceiling and it is not negotiable**, because
> Enderal's mana pool is small and fixed: the player gains **+8 max mana per level and only when
> they spend that level's attribute choice on it** (`_00e_epupdatefunctions.psc`), so a mage who
> never picks anything else ends a playthrough near 400–500. A 700-mana spell is uncastable by any
> character the game can produce — which is exactly what Apocalypse's mod page reported.
>
> **The fix is to set `ManualCostCalc` and author the number**, matching the host's archetype
> (guardrail 3), not to edit magnitudes or durations. For the cost, freezing is a no-op — the value
> the engine was computing is the value already sitting in the record — so the flag and the rescale
> are one edit. **For the charge time it is not; see the next block.** Use a per-tier ratio so the author's ordering inside each tier survives, and floor at
> Enderal's p25 for the tier so a cheap high-tier utility does not fall to single digits.
> `src/Apocalypse/tools/14-magicka-costs.ps1` and `src/Triumvirate/tools/18-magicka-costs.ps1` are
> the worked examples; each has a `verify-magicka-costs.ps1` beside it that re-asserts the flag and
> the band over the built tree.
>
> **EGO makes this worse, and it makes it worse proportionally.** Its `XionManaTweaks 00081F`–`5`
> perks on the `Player` record apply a flat `ModSpellCost` of **×2.08–×2.26** by spell tier, plus
> `XionManaSkillScaling 001ED5`–`5` for casting above your skill (see
> [`arch-docs/EGO/magic-and-talents.md`](../EGO/magic-and-talents.md)). Those key off the
> **casting perk**, i.e. the same `HalfCostPerk` tier tag, so they hit Enderal's spells and a ported
> mod's identically — which is why rescaling onto Enderal's band is the right fix rather than picking
> absolute numbers: the relationship survives whether or not EGO is installed.
>
> Three traps inside the fix. **Scope it to spells the player can actually hold** — the tome-taught
> set, plus variants that share a taught spell's EditorID prefix, its exact cost *and* a
> `HalfCostPerk` of their own (that last test is what separates a player-equippable variant from the
> procs and hazards a script fires, which bill nothing). **A tome can teach something that is not a
> spell**: Apocalypse's Enslave the Weak ships a `LesserPower` with no `BaseCost` line at all.
> And **`ManualCostCalc` also stops the Creation Kit inflating a cost on save**, which is what made
> Apocalypse's Arcane-Fever'd self-heals dangerous to open in the CK; they are now safe.

> **`ManualCostCalc` ALSO switches off the derived CHARGE TIME. Write `ChargeTime` with it.**
>
> An auto-calculated spell takes its charge time from its effects: the longest
> `SpellmakingCastingTime` among them. With the flag set, the engine reads the `SPEL` record's own
> `ChargeTime`, and a blank one means **0: the spell casts instantly**. Authors leave it blank
> because it works for them. Bethesda's own `FireStorm 07A82B` stores none, has 3.0 s on its
> effects and carries no flag. UESP's `SPEL` format notes and the CK wiki's Spell page both say
> auto-calc covers the charge time as well as the cost.
>
> Our cost fix of 2026-09-01 set the flag alone. That made **33 Apocalypse and 24 Triumvirate
> spells** lose their charge, and it shipped until a player reported Forbidden Sun (5 s, 100 damage
> over a 30 area) as spammable (found 2026-12-28). A blank field is invisible in the YAML, so the
> `verify-magicka-costs.ps1` scripts now check it. The evidence is from records and documentation;
> the restored charge times have **not yet been seen in game**.

The consequence is good news for ported spell mods: a Skyrim spell's `MagicSkill` and skill scaling
work unchanged in Enderal, and so does the magicka-cost *formula* — but not the numbers it produces,
which is the block above. What does *not* carry over is anything user-visible
that names a school — spell tomes, load screens, descriptions — because the player has never heard
of "the School of Conjuration". Enderal's own magic metaphysics vocabulary, for rewriting those
strings, is the **Sea of Eventualities** (mages "manifest an eventuality"), **Lost Ones** (its
undead), and the two higher schools above. All from `_00E_BookMagicDisciplines*`.

**Enderal-only systems to look for** before touching anything nearby (script names verified in
`ScriptsEnderal.zip`): Arcane Fever (`_00E_FS_AlchAddArcaneFever`), Phasmalism/Apparitions
(`_fs_phasmalist_controlquest`, `_00E_Phasmalist_*`), the affinity system inside
`_00E_Game_SkillmenuSC`, memory/learning points (`_00E_Lehrbuch_Plus1MemoryPointSC`,
`_00E_Lehrbuch_Plus2SkillPointsScript`), crafting books (`_00E_Handwerksbuch*`), and the
talent cooldown/control quests (`_00E_Game_TalentControlSC`, `_00E_Game_TalentCooldownSC`).

> **Enderal taxes healing MAGIC, not healing — so a ported healing spell is free money unless you tax
> it.** **[verified 2026-08-03]** Only 11 of base Enderal's 837 spells raise Arcane Fever and every
> one is a self-heal (the `_NNE_SpellBoon` and `_NNE_SpellFlashHeal` lines), plus FS's Mystical
> Panacea and two Boon scrolls. Nothing else in the game raises it — a master-tier damage spell costs
> zero, so a ported one costing zero is *correct*.
>
> **Enderal DOES have healing potions**, and none of them costs Fever: five tiers of
> `_NNE_Genesungstrank` (`01E` `0028C8` → `05E` `0028C9`, 36 → 160 HP over 4 s, 25 → 190 gold) plus
> `_00E_Medicine` `07071F`. **[verified]** So the design is a trade — potions are the finite,
> gold-priced heal and magic is the renewable one that costs Fever instead. This repo asserted the
> opposite ("Enderal has no healing potions") for a while, from an English-only name search;
> Enderal's EditorIDs are German and `Genesungstrank` displays as *"Health Potion (Cheap)"*. **Search
> `reference/base/Skyrim/Ingestibles/` by effect FormKey, not by English name.**
> **2.1.4.4 recipe:** attach **both** `11A4B6` (magnitude M) and `0493DF:Skyrim.esm` (`…_MentalExpert`, 0.67×M), the way Enderal's own heals now do. `11A4B6` alone charges a Mental Expert player nothing. The 2.0.12.4 recipe follows.
>
> Attach `11A4B6:Skyrim.esm` (`_00E_IncreaseArcaneFeverFFSelf`, FireAndForget/**Self**) as an extra
> effect item with `Magnitude` + `Duration: 1`; its script applies the Mental Expert reduction for
> you. Concentration casts need `106EA4` paired with FS's `02F42E` instead. Price against Enderal's
> own ceilings — **26 HP per fever point burst, 78 over-time** — and note that Enderal charges a
> *flat* cost per line, so HP-per-point improves with tier. **`11A4B6` is Self-delivery and has zero
> precedent on an Aimed spell across 370 non-Self spells**, so leech/drain heals cannot be taxed this
> way. Full mechanism and the worked example in
> [`crafting-alchemy-economy.md`](crafting-alchemy-economy.md#arcane-fever) and
> `src/Apocalypse/tools/09-arcane-fever-heals.ps1`.

**A ported Skyrim gear mod's recipes are the part most likely to be silently inert.** Enderal keeps
the crafting *plumbing* (bench keywords are vanilla — see
[`crafting-alchemy-economy.md`](crafting-alchemy-economy.md)) but not everything
around it. Two concrete traps, both found in Relentless Sword **[verified]**:

| Vanilla FormID | In Enderal | Consequence |
|---|---|---|
| `0F46CE` `CraftingSmithingSkyforge`, `0F46D1` (Companions global) | **Do not exist** — no record at either ID in `Skyrim.esm`, `Update.esm` or the FS ESM | A Skyforge recipe can never appear. Repoint to `CraftingSmithingForge` `088105`. |
| `05218E` — vanilla's Arcane Blacksmith | `_00E_Class_Phasmalist_P04_B_ArcaneSmith`, *"You can improve enchanted armors and weapons"* | A **false friend that happens to be correct**: the standard temper condition means in Enderal exactly what it meant in Skyrim. Leave it alone. |

Enderal's own forge recipes gate on **`GetActorValue Smithing >= N`** (`RunOnType: Reference`,
`Reference: 000014:Skyrim.esm`) plus, usually, owning a `_00E_CraftingPlan_*` blueprint — **not** on
smithing perks. The vanilla smithing perks `0CB40D–0CB414` all still exist, but Enderal's `Player`
NPC record **grants every one of them at rank 1 from the start** **[verified]**, so `HasPerk
EbonySmithing` is a condition that is always true and gates nothing. Copy **both** conditions from
`_03E_RecipeWeapon_27_SwordOfTheRighteousPathForged` (`148A89:Skyrim.esm`) instead — the AV check and
the `GetItemCount <blueprint> >= 1` that follows it. Shipping only the first is the easy mistake:
the recipe works, but the item unlocks on level alone, unlike every one of its tier peers.

**Blueprints are `MiscItem`s, not Books** **[verified]** — `_00E_CraftingPlan_*`, model
`Enderal\books\Craftingplans\Craftingplan.nif` with an `AlternateTextures` entry selecting a
per-weapon-type TextureSet (`_00E_CraftingPlan_OneHandedSword` `09D079`, `…TwoHandedSword` `09D07A`,
and 22 more). Keywords `VendorItemClutter` + `VendorItemTool` + `Blueprint` (`0493B5`), `Value: 150`,
`Weight: 0.1`. Their in-game names read **`Blueprint: <item> (Handicraft <N>)`** — note **Enderal
displays the `Smithing` AV as "Handicraft"** (`_00E_Levelsystem_sSkillNameSmithing`), so a blueprint
naming the vanilla skill will look wrong to a player. Vendors stock them through three level-tiered
leveled lists — `_00ETraderCraftingPlans` `137A06` (level 1), `…PlansB` `148ABD` (10+), `…PlansC`
`148ABE` (19–30). A Handicraft-50 blueprint belongs in **C at Level 30**, where the Righteous Path
and Aeterna plans sit.

For weapon balance, Enderal's scale runs ~1.6× Skyrim's: its shadowsteel (ebony) tier sword is
**23 damage / crit 6** and its greatsword **37 / crit 11** **[verified]**. Note also that
`05AD9D:Skyrim.esm` is **`IngotShadowsteel`** here, Enderal's rename of ebony — so an ebony-tier
Skyrim recipe's *materials* usually port across unchanged even when its gating does not.

**A ported mod's DISTRIBUTION is the most likely thing to be silently dead — check it first.**
**[verified]** on Apocalypse — Magic of Skyrim, whose entire loot/vendor system is inert in Enderal.
It runs a `StartGameEnabled` quest (`WB_PopulateLists_Quest`) that copies three FormLists into **54
vanilla Skyrim vendor and loot leveled lists** — and **not one of those 54 exists in Enderal**.
Neither do the five College-of-Winterhold ritual globals it gates on (`0FDE72`–`0FDE76`), nor the
`Tamriel` worldspace it places its containers in. The mod loads, its 373 spells are all present and
mechanically fine, and the player can never obtain a single one.

This generalises: **Enderal's `Skyrim.esm` is Enderal**, so a vanilla FormID is only present if
Enderal happened to keep it. Bethesda's leveled-list IDs largely did *not* survive. So for any mod
that distributes items, the port checklist is: resolve its leveled-list targets against
`reference/base/Skyrim/` **before** assuming anything else about it — a dead distribution makes every
other consideration moot. The same applies to `MenuDisplayObject`, `LoadingScreenNif`,
`FirstPersonModel` and script `Object` properties, all of which are commonly vanilla FormIDs that
Enderal lacks.

> **Audit the WHOLE tree against Enderal, not just your diff — and key the index by
> `<hex>:<master>`.** **[verified 2026-08-07]** A check that only reports what *you* newly broke
> relative to upstream will read zero forever while the mod ships thousands of inherited dead
> references. `src/Apocalypse/tools/verify-missing-refs.ps1` is the absolute version; on the shipped
> Apocalypse tree it found **4,077 missing-reference occurrences across 617 FormKeys in 261 records**
> where the diff-based check read 0. Two things it has to do:
>
> 1. **Key by `<hex>:<master>`, never by hex alone.** Hex-only keying lets any hex that appears
>    anywhere in `reference/base/Skyrim` count as "defined by `Skyrim.esm`" — it inflates that index
>    from ~87k real records to **786k** and silently resolves references that are in fact dead.
> 2. **Resolve the survivors to their Enderal group + EditorID.** "Present" is not "correct"; the
>    interesting failures are the FormIDs Enderal kept as something else.
>
> And **do not read the count as a severity ranking**: 3,498 of those 4,077 were one deletable NAVI
> record that probably cost the player nothing, while *Locate Potion* is broken by **seven**. Full
> worked example in [`arch-docs/Apocalypse/enderal-gap-audit.md`](../Apocalypse/enderal-gap-audit.md).

> **A MISSING-reference count tells you what is dead, never what dying costs — so write an INVARIANT
> check per subsystem, not one aggregate number.** **[verified 2026-09-01]** A player reported that
> Apocalypse's Conjure Herne "has no arrow ammunition so he doesn't use his bow". The summon spawns,
> is levelled, is equipped, has 65 Archery, and stands there — everything about it says combat style
> or AI package. The cause was one inventory line: `0139C0:Skyrim.esm`, vanilla's `DaedricArrow`,
> which Enderal does not have. `WB_Con_Dremora_Actor_ConjureDremoraAssassin` had the same defect via
> `037C14` (`BaseArrowDaedric75`) and nobody had noticed.
>
> Both were sitting in `verify-missing-refs.ps1`'s CSV the whole time, as 2 lines out of 269 — visually
> identical to the 267 that genuinely cost nothing. The aggregate had even been *falling*, which reads
> as progress. What catches this is a check that asserts the thing the player experiences:
> `verify-summon-ammo.ps1` ignores the reference count entirely and asserts that **no NPC holding a
> bow lacks resolvable ammunition**. Look for the equivalent per subsystem — an equipped weapon with
> no strike data, an outfit whose entries all died, a merchant whose stock list is empty.
>
> Two smaller lessons from the same fix. **Reach for the mod's own solution before inventing one**:
> Enai had already shipped `WB_ConjureBearTotem_Ammo` for his other archer summon and it resolves in
> Enderal untouched, which is what made "substitute an existing arrow" obviously right and "mint a new
> Ammunition record" obviously not. And **arrows do not follow the 1.6x melee ratio** — Enderal's
> whole arrow ladder tops out at **10 damage** (`_30E_AeternaArrow 13E219`) against vanilla Daedric's
> 24, so a ported quiver carried across at face value is 2.4x the host's ceiling.

> **And "the FormID exists" is only half a substitution check — every record type has a second
> condition that decides whether it does anything.** **[verified 2026-09-01]** The same summon audit
> found `WB_ConjureCraftlord_Outfit` dressing its wearer in vanilla Dwarven cuirass, boots and
> gauntlets (`01394D`/`01394C`/`01394E`), none of which Enderal has, against a race whose Skin is
> `SkinNaked` — so the Craftlord arrived hooded, cloaked and otherwise naked.
>
> The trap is in the fix, not the finding. **An `ARMO` renders on an actor only if one of its `ARMA`
> armatures covers that actor's race's `ArmorRace`**, and `WB_ConjureCraftlord_Race` sets
> `ArmorRace: 013743` (HighElfRace), not the `DefaultRace 000019` most gear is keyed to. A substitute
> that resolves perfectly and whose armature omits `013743` builds clean, passes every audit, and puts
> an invisible cuirass on the summon. Enderal's `_04E_30_EndreleanPlate*` set is safe — its armatures
> are vanilla's Daedric ones, 27 races including `013743`, which is also why the ARMA EditorIDs still
> say Daedric — but that had to be read to know it.
>
> The general form: after proving a substitute exists, prove the **second** condition its record type
> carries. An armature's race coverage here; a `LeveledItem`'s `Global` in the tier-gating case above;
> an MGEF's `TargetType` in the Arcane Fever case. `src/Apocalypse/tools/16-craftlord-outfit.ps1`
> asserts both before writing.
>
> **A verifier for this must assert the objective thing, not the tasteful one.** Its first draft
> demanded Body, Hands and Feet on every summon and produced **14** failures that were all design —
> Dremora and Xivilai go barehanded and barefoot, and Apocalypse's Deadeye Captain has no body armour
> because his race skin *is* the body. Slot coverage is an aesthetic judgement; a dead reference is
> not. Scope by a flag the record actually carries (`Summonable`) rather than by an exception list.

> **RENAME a ported mod's un-Enderal creatures; do not withhold them. Cutting content to avoid a
> naming problem is the expensive way to solve a cheap one.** **[verified 2026-09-01]** Enderal has no
> Dremora, Xivilai, Daedra, Dwemer or Atronachs, so Apocalypse's 15 summons built on them were never
> added to any vendor or loot list — **15 tomes and 14 scrolls, a sixth of the mod's spellbook, that
> no player could obtain**. Enderal has an equivalent for every one of those families, and two are
> exact rather than approximate:
>
> | Ported | Enderal | Why it is the host's own answer |
> |---|---|---|
> | Atronach | **Elemental** | Enderal ships Fire/Ice/Mud/Soil Elementals and tomes that summon them |
> | Dwemer | **Starling** | Enderal's `Dwarven*Race`s **are** the Starling constructs; its `DwemerRuin` map markers are Starling ruins |
> | Dremora | **Entropic** | Entropy is Enderal's Conjuration, and *entropists* are a real Rhalâta enemy type |
> | Xivilai | **Sinistran** | Sinistra is the higher school above Entropy — the greater beings take the higher-school word |
>
> Keep the rank words: Churl, Pit Fighter, Champion, Honor Guard, Mentor, Assassin, Sorcerer and Lord
> are ordinary English, not Elder Scrolls proper nouns. Only the race word has to go — which is why
> this is a table of ~50 keys rather than a redesign.
>
> Three traps in the execution. **Articles**: *Entropic* takes **an**, so `'a Dremora Champion'` needs
> its own key ahead of the bare one or you ship "Summons a Entropic Champion" — the same trap the
> `Binds a Daedric Crescent` key already documents. **Never use a bare race or school word as a rename
> key**: these tables do plain substring replacement over the whole record, and `Conjuration` appears
> inside `WB_Conjuration_ConjureDremoraAssassin_Global_Health`, which a description names in a live
> `<Global=…>` lookup — rewrite that and the game reads nothing. Anchor to the field instead
> (`'    Value: Alteration'`). And **a rename does not touch the meshes** — these are still Bethesda's
> red horned Dremora — so weigh that per mod; it is the one honest argument left for cutting.
>
> **The corollary matters more than the rename, and it splits the decision in two.** *A dangling
> reference on an unreachable record is harmless only while the record stays unreachable.* These
> summons had been dormant, so nobody had ever looked at them — and when the first three were finally
> examined, **two were broken**: Herne's missing quiver and the Craftlord's missing armour, both
> invisible for as long as the spells stayed unobtainable.
>
> So renaming and shipping are separate calls with very different risk. **Renaming is free** — display
> strings, nothing to break, and it stops a half-renamed vocabulary. **Shipping is not**: a 2-in-3
> defect rate on inspection is the real prior for the ones nobody has cast. Rename the lot, ship what
> you have actually tested, and keep the withheld list as a *testing* backlog rather than a lore
> judgement — one definition in one file (`00-cut-summons.ps1`), dot-sourced by every step that needs
> it, each asserting an exact total so a half-done release fails loudly. Apocalypse ships 3 of its 15
> on that basis. Note this also means the per-subsystem invariant checks above stop being optional the
> moment dormant content wakes up.

> **Never ship a `NAVI` record built against a different `Skyrim.esm`.** **[verified 2026-08-07]**
> Add one navmesh — even in your own interior cell — and the Creation Kit regenerates the plugin's
> whole NavigationMeshInfoMap, stamping Bethesda's navigation map into it. Apocalypse's was 6,633
> lines: 10 vanilla exterior `MapInfos` entries with thousands of merge FormIDs, plus a
> `PreferredPathing` block of 6,312 references, **none** of them the mod's own. Its entries even name
> `ParentWorldspace: 00003C:Skyrim.esm` — Tamriel in Skyrim, **`MQP01Home`** in Enderal. Note
> Enderal's `Skyrim.esm` NAVI has a **null FormKey** (Spriggit writes `Null.yaml`) and the real map is
> `000802:Enderal - Forgotten Stories.esm`, so a plugin NAVI at a vanilla ID is injecting, not
> overriding. Keep only the entries whose `NavigationMesh` FormKey is your own plugin's and delete the
> rest — `src/Apocalypse/tools/10-strip-vanilla-navi.ps1` does exactly that.

> **2.1.4.4 correction:** Enderal's records attach `_00E_DGIntimidate*` scripts (extending `ReferenceAlias`), and **already did in 2.0.12.4**. So a ported BSA's vanilla-named `dgintimidate*` copies were never on Enderal's live path, and in 2.1.4.4 Enderal does not ship those names at all. The check below still finds real collisions, but this example was dead code, not a revived brawl system.
>
> **A ported mod's BSA can silently overwrite Enderal's own scripts — check it.** **[verified
> 2026-08-07]** Enderal replaces 55 vanilla script names, and a mod's archive loads *after* Enderal's
> because its plugin does. Apocalypse's BSA ships `dgintimidateplayerscript.pex` and
> `dgintimidatealiasscript.pex` — the full vanilla brawl scripts, from Brawl Bugs Patch — over
> Enderal's deliberate 4-line `; DUMMY, DO NOTHING` stubs, which are in `E - Misc.bsa`. So Skyrim's
> brawl system comes back on a game that removed it, reaching for `dgintimidatequestscript`,
> `DGIntimidateFaction` and `CR04Running`, none of which exist.
>
> The check is one command — list the mod's archive and intersect the script names with
> `reference/base/EnderalScripts/source/scripts/`. The fix is to **ship Enderal's stubs loose**, since
> loose files beat any BSA, and to say on the mod page that your mod must sit below the ported one in
> MO2's file order. Compile with **Enderal's tree first** on `-i`, or you rebuild the very script you
> are trying to suppress.
>
> **Assume every Enairim port does this.** **[verified 2026-08-24]** Triumvirate ships the identical
> pair — 2425 and 1983 bytes, decompiling to 59 and 47 lines, with a Champollion header reading
> `User: Maximilian` and a 2016 date. That is the Brawl Bugs Patch in both mods. Two for two, so run
> the intersection on any Enai mod before anything else. A correct rebuild of Enderal's stubs is
> **480 and 482 bytes** in both releases — byte-identical output is the cheapest proof the `-i` order
> was right, because vanilla's copy compiles to ~2 KB. Note `bsab`'s list output ends in a blank
> line: count with `grep -c .`, not `wc -l`, or every archive reports one phantom hit.

> **A vanilla FormID that survived may be a completely different record — check what a ported mod
> OVERRIDES, not just what it references.** **[verified]** Apocalypse overrides exactly one Enderal
> record, and it is worldspace **`00003C`**. In Skyrim that is `Tamriel`; **in Enderal it is
> `MQP01Home`**, the prologue house. Its override stamps Tamriel's `MaxHeight` grid and map bounds
> over a `SmallWorld` interior-ish worldspace, drops `Parent: Vyn`, `Location` and the
> `SmallWorld`/`CannotFastTravel` flags, and gives the persistent cell a `Regions` list of five
> FormIDs — **four absent from Enderal, and the fifth (`041449`) is `_00E_Ark_1024WallRound01`, a
> Static.** Our rebuilt `Apocalypse - Magic of Skyrim.esp` forwards Enderal's own record back (from
> **Forgotten Stories**, which also overrides it — guardrail 5).
>
> Generalise the *check*, not the fix: for any ported mod, list every record it overrides whose
> FormKey suffix is `:Skyrim.esm` / `:Update.esm` and confirm the Enderal record at that ID is the
> same record type **and the same thing**. A script that maps FormID → record group for both trees
> does this in seconds. **Run it on every port — it has now caught two.** Triumvirate ships the
> identical `Tamriel` override at `00003C` **[verified 2026-08-24]**, found in the first minutes of
> its ingest by listing 36 override FormKeys rather than by debugging anything. Note this override was **not** the crash it looked like — it is a real
> defect, found while chasing an unrelated bug, and worth fixing on its own merits.
>
> **And check what it REFERENCES, not only what it overrides — a surviving ID inside a condition is
> the nastier case.** **[verified 2026-08-05]** Biggie Traits gates two traits on an OR-group of the
> nine Amulets of the Divines. Eight of the nine FormIDs resolve to nothing in Enderal, but
> `0C891B` is `_04E_30_Unique_SongOfTheWinter` — an unrelated Enderal unique weapon. Left alone, the
> group is not merely dead: equipping that one weapon fires effects meant for a Divine amulet. A
> dangling reference is inert and safe to ignore; a reference that *resolves to the wrong record* is
> a live bug, and only resolving every external FormKey against `reference/base/` tells them apart.
>
> **`0C891B` has now caught three mods.** **[verified 2026-08-24]** Triumvirate stocks it as an
> `Item` in its own Maramal merchant chest — vanilla's Amulet of Mara, Enderal's unique weapon,
> again. Check it by name on any port that touches the Divines. And note the ratio that makes this
> worth automating: of Triumvirate's **1462** surviving `:Skyrim.esm` references, **1402 are exact
> matches** and only **15** drifted — the signal is rare, uniform-looking, and invisible to every
> check except a vanilla-vs-Enderal comparison.

**Enderal's own distribution slots**, for re-homing a ported mod's items **[verified]**
(`reference/base/Skyrim/LeveledItems/`). Note Enderal has **no spell tomes at all** — it teaches
spells from `_01E_SpellBook*` Books:

| Purpose | Lists | Level bands |
|---|---|---|
| Spell books, vendor | `_00ETraderSpellBooksLevelA/B/C/D` = `118209` / `11820A` / `1376C8` / `14479B` | 1–12 / 1–18 / 14–40 / 30–55 |
| Spell books, loot | `_00E_SpellBooksLootA/B/C/D` = `13798C` / `13798D` / `1447A2` / `1447A3` | 1–7 / 10–18 / 18–33 / 30–55 |
| Scrolls, loot | `00E_ScrollsLowChance` = `0905A5` | 1+, `ChanceNone: 0.5` |
| Crafting blueprints, vendor | `_00ETraderCraftingPlans` / `…PlansB` / `…PlansC` = `137A06` / `148ABD` / `148ABE` | 1 / 10+ / 19–30 |

> **`(Rank N)` on an Enderal spell tome is an upgrade chain, not a power tier — do not add it to a
> ported mod's tomes.** **[verified]** Enderal ships the *same spell* at six strengths, and the record
> prefix is the **player level** each unlocks at: `_01E_SpellBookFireBolt` = *Spell Tome: Firebolt
> (Rank I)* at level 1, then `_10E_` (II), `_18E_` (III), `_28E_` (IV), `_38E_` (V), `_48E_` (VI) at
> levels 10/18/28/38/48. So "(Rank I)" promises the player a Rank II of that exact spell exists.
>
> Enderal follows its own rule: **13 of its 201 spell tomes carry no suffix** — Clairvoyance, Mark,
> Return, Telekinesis, Detect Life, Detect Dead, the three Wall spells, the ghostly summons, Death
> Storm — precisely the spells that exist at one strength only. A ported spell with a single version
> therefore belongs in that group, unsuffixed. Apocalypse's tomes ship as `Spell Tome: <name>` for
> this reason; it looks inconsistent next to Enderal's and is in fact the consistent choice.

> **A ported spell mod's high-tier tomes are gated on globals Enderal never sets — grep the
> leveled lists for `Global:` before trusting distribution.** **[verified 2026-08-26]** Vanilla
> gates spell-tome availability by player skill: the Adept/Expert/Master `LeveledItem`s carry
> `Global: PC<School><Tier>`, and **when a leveled list names a Global that global's value IS the
> chance-none percentage** — the `ChanceNone` byte beside it is ignored. All 15 of those globals
> exist in Enderal at `Data: 100` (100% chance of nothing) and **nothing ever lowers them**:
> vanilla zeroes them from `WISkillIncrease02`, a quest present in `reference/base/SkyrimReal/`
> and in **neither** `reference/base/Skyrim/` nor FS; no Enderal script mentions them; and the
> only file in Enderal's whole tree matching `0F2584:Skyrim.esm` is the global's own record.
>
> On Triumvirate this left **45 of 75 tomes unobtainable after the distribution rebuild had already
> shipped**. The fix is one line per record — delete `Global:` and let the authored `ChanceNone`
> stand (`src/Triumvirate/tools/17-tier-gating.ps1`).
>
> Two lessons beyond the fix. **This is invisible to a missing-reference audit** — `PCAlterationAdept`
> resolves perfectly well, it just never changes; it is the "present but inert" class, a cousin of
> the drifted-FormID bug above. And **a structural reachability proof is not a reachability proof**:
> `15-distribution.ps1` walked chest → bundle → tome reading only `Reference:`, and reported a
> confident *"75/75 tomes at >=3 vendors"* on a mod that could sell 30. If a check asserts an item
> is obtainable, it must read the fields that decide whether the list yields at all.

**Inject, don't rewrite.** Add entries to the host list pointing at your own sublist, and carry
every existing entry through untouched (guardrail 5). One new LeveledItem per tier keeps the diff
readable and leaves Enderal's own list contents byte-identical.

> **But one entry is not enough — weight it, or your items are statistically invisible.**
> **[verified in-game 2026-08-02]** A host list picks **one entry per draw**, so a single injected
> entry gives your entire sublist the same odds as one of Enderal's individual books, no matter how
> many items are behind it. Apocalypse's 160 tomes sat behind one slot in `_00ETraderSpellBooksLevelA`
> (15 entries): even Tarhutie, the richest spell vendor at 8+10+10 draws, worked out to **~1 Apocalypse
> tome out of ~28 books**, and Milbert at 3+4 draws expected **0.3** — i.e. usually none. The
> distribution was correct and looked completely broken.
>
> Do the arithmetic before shipping: `draws x (your entries / entries at or below player level)`.
> Duplicating the injected entry — same `Level`, same `Reference` — is the lever, because it still
> touches none of Enderal's own entries. `src/Apocalypse/tools/06-weight-distribution.ps1` tops each
> injection up to a target multiplicity and is idempotent.
>
> Two traps when picking that multiplicity, both found by measuring rather than reasoning:
> **`ChanceNone` does not dilute your share** — it gates whether the list yields anything at all, so
> a loot list does *not* need a higher weight to compensate. And **a list whose band takes only one
> of your sublists ends up on half the share of its neighbours**, so weight per *list*, not per
> injection: Enderal's `…LevelB` / `…LootB` bands admit one Apocalypse rank where A/C/D admit two.
>
> Two things that make this look like a bug when it is not: vendor stock is **cached in the save**
> (`iDaysToRespawnVendor: 2`, so a merchant only re-rolls every 2 in-game days), and
> `player.additem <LVLI FormID> 1` **resolves a leveled list on the spot** — that command is the way
> to prove distribution works without waiting or starting a new game.

> **Weighting has a ceiling: a leveled list makes an item AVAILABLE, never FINDABLE.** **[verified
> in-game 2026-08-02]** A list is rolled per draw, so *which* of your items a shop has is random
> every restock. With 160 tomes behind one sublist, even at a healthy 38% share of a big vendor's
> spell stock, most of the 160 were purchasable **nowhere**, and a player hunting one named spell had
> no route to it at all. Two rounds of weighting did not fix that, because it is not a weighting
> problem.
>
> ### Place it directly — but write into `<Merchant>_CustomMerchandise`, NOT the chest
>
> **[verified 2026-08-26]** Enderal ships **67 LeveledItems named `<Merchant>_CustomMerchandise`**,
> one per merchant, and **every single one is empty** — `UseAll`, no entries, no `ChanceNone`, no
> `Global`. Each merchant's chest already contains its own. They are an extension point SureAI
> built and never filled, and they are the correct place to add vendor stock:
>
> - **`UseAll` with no `ChanceNone`** means everything you put in is yielded, in full, every
>   restock — the same determinism as writing into the chest.
> - **You override a `LeveledItem` instead of a `CONT`**, so you do not touch the merchant's
>   record at all.
>
> That second point is the whole prize, because the chests are heavily contested and the hooks
> are not. **No third-party plugin in `reference/mods/` overrides any of the 67** — EGO,
> `EGO SE - Leveling Redone`, KataPUMB, KataEmberlord and xxOpenSpells included. Compare with the
> chests: EGO owns essentially all of Ark's commerce (of the capital's **55** merchant chests only
> **six** are EGO-clear, and all six are 250–405 gold; every Ark chest at 900+ is EGO's), and
> **`EGO SE - Leveling Redone` overrides 50 containers**, among them every one of Apocalypse's six.
>
> **The critical property is that every one of those mods KEEPS the hook in the chests it
> rewrites** **[verified 2026-08-27]**, so a hook stays reachable whoever wins the container. That
> is what makes the technique safe rather than merely tidy, and it is worth re-checking per mod
> rather than assuming — a chest override that dropped the hook would silence your stock with
> no error, the "present but inert" class again.
>
> Both releases here have now moved. Triumvirate originally overrode ten chests and collided with
> EGO on three; Apocalypse overrode six and collided with all five of the mods above. Each is now
> at **zero merchant-container overrides** — ten `LeveledItem`s and six respectively (Triumvirate
> has since gone to four hooks plus one non-merchant stash chest and one cell that places its own) — and both sets of
> vendor picks stopped having to dodge anybody. Apocalypse's Apprentice tier moved **back** to
> Tarhutie (630 gold) from the Maxus Tabbakus stand-in as a direct result. Note Maxus is one of the
> merchants SureAI left **without** a hook, so not every chest has this escape route.
>
> Two practical notes. The empty records have **no `Entries:` key at all** — Spriggit omits an
> empty collection — so you create the key rather than append to it. And **map hook → merchant by
> reading the chest's own `Items:` list, never by the name**: Adreyo's hook is `Vexin_`, the Ark
> guard smith's is `ArkHofSchmied_`.
>
> Writing into the `Container` still works, and it is what both releases here did first; **prefer
> the hook** and migrate anything that does not. Enderal's spell merchants, ranked by the gold in
> their chest (the natural wealth ladder for tiering what each one sells), with the hook that
> stocks each one **[verified]**:
>
> | Chest | Gold | Shop | Hook (write HERE) |
> |---|---|---|---|
> | `_00E_Merchant_CCFunkentanz` `102AD5` | 1800 | Ark, Emberlord and Fireflash (`coc CapitalCityMagierkram`) | `GabrielleFunkenfrst_` `0302D5` |
> | `_00E_Merchant_STTurious` `118050` | 1430 | Sun Temple, Torius Flameling (`coc SuntempleAlchemy`) | `TuriousFlammentrunk_` `0302FE` |
> | `_00E_Merchant_UC_Barnabas` `13824A` | 1050 | Undercity, Barnabas (`coc UndercityBarracks2Barnabas`) | `Barnabas_` `030302` |
> | `_00E_Merchant_CCSteinschlag` `0F9320` | 980 | Ark, Ora Stonehand | `OraSteinschlag_` `0302E3` |
> | `_00E_Merchant_FlusshaimTarhutieContainer` `05BCD6` | 630 | Riverville, Tarhutie | `Tarhutie_` `0302F7` |
> | `_00E_Merchant_MaxusTabbakus02` `022BF2` | 620 | Duneville, Maxus Tabbakus | **none** |
> | `_00E_Merchant_CCMilbert` `127928` | 530 | Ark, Milbert Foxhand | `MilbertFuchshand_` `0302DE` |
>
> Richer merchants exist (`Nordwind_Traveller_01` 3700, `Rhalata_SisterEnvy` 2700, `DunenhaimKarymea`
> 2700) but draw from only 1–2 spell lists, so they read as incidental rather than as mage shops.
>
> **Reprice what you distribute — Enderal's gold scale is much flatter than Skyrim's.** **[verified]**
> Enderal's *entire* spell-tome range is **20–350**, with two outliers (Paralyze Rank II 400, the
> unique Death Storm 600); scrolls run **10–100** with two at 500. Vanilla Skyrim's tome ladder is
> ~50/175/330/700/1300, and a ported mod carries it in silently — Apocalypse's masters sat at a 1407
> median, 5.6x Enderal's dearest tome, and its X-school scrolls at 2500. For scale, Enderal's
> *unique weapons and armour* run 1100–4000, so a Skyrim-priced master tome costs about what a unique
> greataxe does. Rescale by a **per-tier ratio** rather than a flat value so the author's ordering
> inside each tier survives, and let tiers overlap at the edges — Enderal's own do.
> **Forgotten Stories overrides all of these**, so copy the FS record, not base Enderal's (guardrail 5).
>
> **If you do claim a chest, check what else overrides it first.** `KataPUMBSpellPack.esp` adds the
> same 15 staves to `CCFunkentanz`, `STTurious` and `FlusshaimTarhutieContainer`, and those three
> shops are their only vendor. **[verified]** A plugin loading after it that overrides one of those
> chests without mastering it silently deletes them. Where a mod repeats an identical set across
> several chests, **sparing one chest preserves the whole set** — which is how `Apocalypse` used to
> protect them, leaving Tarhutie alone and hosting its Apprentice tier at Maxus Tabbakus (620 gold
> vs Tarhutie's 630) instead. **That workaround is now history**: on the hooks it claims no chest at
> all, KataPUMB's staves are safe everywhere, and the Apprentice tier is back with Tarhutie. Keep
> the reasoning for the cases the hooks cannot reach — a merchant without one, or a non-merchant
> container.
