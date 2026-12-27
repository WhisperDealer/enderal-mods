# The Sunfire's Light — design (WD-114)

The **Light Magic** discipline of **Master Tomes** (see [`README.md`](README.md)). Jira epic
**WD-113**. Plugin `Master Tomes - Sunfire's Light.esp` (ESL), source in `src/SunfiresLight/`. This was the whole
mod, under the name *The Sunfire's Light*, until 2026-12-19.

The research behind this document is in two companion files:

- [`research-lore.md`](research-lore.md): the Twelfth World novels, the Sunfire, and the overlap
  with FS_NQ01
- [`research-light-magic-inventory.md`](research-light-magic-inventory.md): every Master and
  Expert Light tome, and who sells it

Facts below were read from the 2.1.4.4 trees and are **[verified]**. **Nothing has been tested in
game.**

## Premise

A Light Magic master works in a new workshop behind one of the Sun Temple's sealed doors.
The mage sends the player to **the Sunfire**, Dal'Marak's ruined Pyrean device east of
Thalgard, to bring back a sample of its light. With it the mage produces Master-tier Light
Magic, and from then on sells it.

## Decided

| Decision | Source |
|---|---|
| The plugin is ESL, with its own release; the Apocalypse and Triumvirate patches ship inside that release | user, 2026-11-30 |
| The mod is renamed **Master Tomes** (`Master Tomes.esp`); this quest becomes its Light Magic discipline | user, 2026-12-19 |
| The lore comes from **Enderal's own texts**. The Twelfth World novels were rebuilt into a separate setting, so none of their terms are used | research-lore.md |
| The sample comes from **the Sunfire crystal cluster**, not Dal'Marak's abbey | user |
| **No link to FS_NQ01** (Yuslan). His work is private and has a different goal | user |

## Ground truth that constrains the design [verified]

### The doors

- `12965D/E/F` are fake doors: base `SHouseDoor01 0368CE`, no teleport, lock level 255, no
  enable parent.
- They are **persistent refs** in `CapitalCityUpperTemple 07BBD0`'s persistent cell `07BBD1`.
- No other plugin overrides them.
- Their neighbours `12965B/C` are real load doors into `SuntempleEmporiumCellar 0AECC4`, so this
  wall already leads to rooms.

### Main-quest timeline

| Point in the main quest | What happens |
|---|---|
| **MQ12a/b, the siege of Ark** | The Sun Temple stays the player's base, and some travel is refused |
| **MQ14 stage 20, `LockUpEverything()`** | Blocks the temple's main door and sets `_00E_TeleportGlobal`, so travel is blocked. The player stays inside Ark for the rest of the game. FS force-fails its own Thalgard quest (FS_NQ01 → stage 200) here. **This is the precedent for our quest's deadline** |
| **MQ17 stage 105, the purge** | `BlockAllDoors()` blocks all 26 doors in `MQ17_SC09_DoorsFRMLST`, which includes our three, and **this is never reversed**. 81 keepers plus Torius, Yuslan and the High Mater are disabled, and dead `_Purge` copies are enabled through `MQ17_Temple_Destruction_marker 14BDAD` |
| **Every ending** | Credits, then `Game.QuitToMainMenu()`. **There is no post-game free roam** |

### The Sunfire

- Marker `036C5B` sits in exterior cell **(14, 9)** of Vyn, in region `eThalgardRegion`, about
  3,300 units east of the Thalgard ruins.
- It is an open ruin: no interior, no Location, no EncounterZone, and no quest gates or changes it.
- What is in the cell:
  - the boss **Crystal Widow `147C10`**, level 40, `BanditFaction` (EGO adds +550 HP)
  - a locked chest
  - two Aeterna weapons
  - an **Arcane Fever field**, `146542`: radius about 3,250, +2 fever every 3 s
- The **Sunborn** (`_45E_Sunborn*`, level 45, or level 40 with more HP under EGO) live in the
  Thalgard ruins and halls, **not at the Sunfire**.
- A level-60 Steel Warden (NQ29) is close by.
- So the quest's level floor is about **38–45**.

### Light Magic supply today

- **Torius Flamedrink** (`0F7707`) always stocks Triumvirate's 3 Master Light tomes through
  hook `0302FE`.
- Enderal's own Master Light comes only as **random** draws from `_00ETraderSpellBooksLevelD`.
- **Panacea** is effectively locked behind level 60, and **Blessing of Life V** can be found
  only in a test container.
- **Apocalypse's 10 Master Light tomes have no vendor.** They are loot-only by design, until a
  vendor exists; see `src/Apocalypse/tools/07-place-vendor-tomes.ps1`, `$PENDING`.

## Design consequences

1. **The door:** override one of `12965D/E/F` into a load door. Because it stays in
   `MQ17_SC09_DoorsFRMLST`, it goes dead with every other temple door at the purge, which is
   consistent with the rest of the temple, and the game ends soon after. Do **not** add a new
   door ref, which would stay usable through the purge.
2. **The quest deadline:** the trip to Thalgard must be possible **before MQ14 stage 20**. Do
   what FS does: if the quest is unfinished at that point, fail it or put it on hold.
3. **Thalgard is genuinely dangerous**: a level-40 boss inside an Arcane Fever field. A Light
   Magic quest that asks you to collect light while the Sunfire burns you with Fever fits the
   theme well, but it needs a warning in dialogue.
4. **The quest alias** uses marker `036C5B` or a new collection ref, since there is no Location.
5. **The word "Sunfire" is also a curse** ("burn in the Sunfire"), so dialogue should make clear
   the mage means the place.

## Decisions, round 2 (user, 2026-11-30)

| Decision | Detail |
|---|---|
| **The mage is Magister Adrian Sunwright** | A man. Checked: the name collides with no NPC or book string |
| **At the purge: disabled with the temple** | Give his ref enable parent `MQ17_Temple_Destruction_marker 14BDAD` with the **opposite** flag, so he disappears when the purge enables it. This needs no override of `MQ17_KeepersToDisable` |
| **Stock: existing tomes only** | No new spells. After the quest he sells Enderal's own Master Light tomes as a **guaranteed** stock, and the Apocalypse and Triumvirate patches add theirs. "Crafting from the sample" is story only. This cuts WD-119 down to choosing the stock list and drops its spell-authoring work |
| **Start gate: membership of the Holy Order** | His workshop is open from the start of the game, and he is in it. He does not engage until the player has been inducted at the ceremony in the Sun Temple's Sanctum (**not** the Whisperwood trial) |

### The induction gate [verified]

- The induction quest is **`MQ06` "Part of Something Momentous, Part III" (`02EBA4:Skyrim.esm`)**.
- Objective 20 is *"Take part in the ceremony in the Sanctum"*.
- The stage 52 log is the first to say *"I am now officially part of the Holy Order."*
- So the gate is **`GetStage MQ06 >= 52`** on his quest-giving dialogue. Use `>=` rather than
  `GetStageDone 52`, so variants that jump past stage 52 still count.

### Consequence: the quest's window runs from MQ06 stage 52 to MQ14 stage 20

The player can start the task early in the main quest, while the Sunfire is a level-40 boss
inside an Arcane Fever field. That is acceptable, since nothing in Enderal scales and many
places are dangerous early. But his dialogue should say plainly that the Sunfire is deadly, and
the journal should not push the player to go at once.

## Decisions, round 3 (user, 2026-11-30)

- **Before induction:** spoken to, he gives a **brush-off line** ("I have no time for
  outsiders"). Silence would read as a bug.
- **If MQ14 stage 20 arrives first:** a player who **already carries the sample can still hand it
  in**. If they haven't collected one, the quest **fails**, as FS does with FS_NQ01.
