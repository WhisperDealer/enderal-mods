# The Sunfire's Light — lore research (WD-114)

Collected 2026-11-30. Game facts were read from `reference/base/` (2.1.4.4) and are marked
**[verified]**. Facts about the novels come from web sources (URLs below) and are marked
**[source]**. The one claim that rests on a search-result snippet alone is marked
**[snippet only]**.

## The Twelfth World novels are not a usable lore source

**[source]** Nicolas Lietzau's novels form a series, *The Twelfth World*:

- Book 1, *Dreams of the Dying* (2020)
- *The Cure for Living*, Parts One and Two (2026)

They follow Jespar, now surnamed *tre Moreste*. The author rebuilt both the magic system and the
gods when he split the books from the game's canon in 2020. A copyright claim in spring 2023 then
moved the books into an author-owned setting of their own, the "Illumined World".

- https://www.nicolaslietzau.com/books
- https://www.tumblr.com/niseamstories/626471199253364736
- https://fafnir.journal.fi/article/download/155825/101840

**Book terms to keep out of the mod.** They belong to that other setting and some contradict
Enderal:

- *dimensionism* / *dimensionalist*. The magic system, per reviewers; the second term is
  **[snippet only]**.
- *Celestials*, the nine-god pantheon that replaced the Light-Born.
- *the Illumined World*
- dates in *P.L.*
- *tre Moreste*
- *yâsh*, *Visionary*, *Makehu*, *Khîra*, *Qurrâb*

The books were searched for the Sunfire, Thalgard, light magic, the Pyreans and an equivalent of
Arcane Fever. **None of these turned up.**

**Consequence:** the NPC's lore comes from **Enderal's own texts**. The novels supply tone at most.
The Sea of Eventualities, manifesting an eventuality, Arcane Fever, Light Magic and Thaumaturgy
are all game vocabulary (`_00E_BookMagicDisciplines*`) and safe to use.

## The Sunfire in the game [verified]

- **Load screen `_00E_History_Thalgard 10AB3B`:** *"Thalgard was polluted 6136 a. St. through an
  irresponsible experiment by a Keeper called Dal'Marak."* The game itself spells it
  **Dal'Marak**, and its date of **6136 a. St.** settles the disagreement between fan sources.
- **Records naming Dal'Marak or the Sunwheel:**
  - Books: `_00E_BookLandscapesEnderal01/02`, `_00E_BookAccountTraveler01`,
    `_00E_BookButcherOfArk05`, `_00E_NQ29_MythsAndLegends_Volume_05`,
    `_00E_NQ31_WanderersTales_04_FarTravelled`, `_00E_ThunderFrostNote01/02`
  - Unique armour: `_03E_25_Unique_DalMaraksPunishment 0295F3`
  - Cells: `DDalMarakFamilienGruft 0C0E37` and `DFestungGoldenforstHoehlenL2 0C0E36`
- **SureAI wiki [source]:**
  - Dal'Marak called the Pyrean device the "Sunwheel". It was meant to make barren land fertile.
  - The flash lit up all of Enderal, and a green fog followed.
  - The survivors became the **Sunborn**.
  - "Burn in the Sunfire!" is a curse.
  - In game the Sun Fire is a small ruin with a crystal cluster that gives Arcane Fever,
    guarded by a level-40 Crystal Widow.

  https://wiki.en.sureai.net/Enderal:The_Sun_Fire

## ⚠ Forgotten Stories already has a Dal'Marak quest: "A Drop in an Ocean" (`FS_NQ01 0438AB`) [verified]

The questline:

1. **Yuslan**, a mage with a laboratory in the Chronicum, talks with the player in the Sun Temple
   about the **Sea of Eventualities**.
2. He sends the player to **Dal'Marak's old abbey in Thalgard** to fight Sunborn and fetch an
   **Aether Crystal** from Dal'Marak's library.
3. Dal'Marak had researched an artifact, the **Planeswalker**. Yuslan rebuilds it and travels with
   the player into another eventuality (an alternate Qyra), where Arcane Fever climbs the whole time.

**The overlap is in theme, not destination.** Both quests have a Sun Temple mage, magic theory and
a trip to Thalgard. But FS_NQ01 goes to **Dal'Marak's abbey and library**, and ours has always
targeted **the Sunfire itself**, the ruin with the crystal cluster where the Sunwheel went off.
**Decision (user, 2026-11-30):** the sample comes from the Sunfire crystal cluster.

**Decision (user, 2026-11-30): no link to FS_NQ01.** Yuslan's expedition is private and has a
different goal, so the mage never mentions it. Our quest does not reference it or depend on it.

Still open: whether the abbey and the Sunfire ruin are really separate places in the game
(`world-and-dungeons.md`, the cells around marker `036C5B`).
