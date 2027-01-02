---
name: bestiary-entry
description: Add or change a creature entry in the Enderal conversion of The Dragonborn's Bestiary (src/Bestiary) end to end - pick the NPCs from Enderal's records, write the SPID and KID filters, loot and text in data/entries.json, build and check with 01-build-entries.py, render the picture, deploy to Basenderal, hand the user the console commands to test, and read the SKSE, SPID and KID logs when a kill or a cast unlocks nothing. Use when the user wants a creature, variant or category added to the bestiary, says a kill, summon or book "did nothing", or an entry shows the wrong text, loot or resistances.
---

# A Bestiary entry, from record to in-game

Everything under `src/Bestiary/interface/creatures/`, the SPID file and the KID file are
**generated**. Edit `src/Bestiary/data/entries.json` and re-run the tools; never edit the output.
Run every command from the repo root. README: `src/Bestiary/README.md`.

## How the mod works (read once)

- An entry is a **variant** inside a **creature** folder inside a **category**:
  `interface/creatures/<category>/<creature>/<variant>.json`, `_LOOT.json`, `_RESIST.json`, `.dds`.
- The menu's left list shows the **creature** (its name comes from `<creature>/<creature>.json`).
  Variants are pages inside it; the arrows beside the title (Q/R, LB/RB) appear only when two or
  more variants of that creature are unlocked **in the same save**. The "entry added" popup names
  the variant. This confuses people: a Coastal Deerstalker unlocking "Wolf" is correct.
- A variant unlocks through the keyword `Bestiary<Variant>` (`snow wolf` -> `BestiarySnow Wolf`) on
  what the player kills, looks at closely (peaceful animals), casts, learns or reads. SPID puts it on
  NPCs; KID on spells, scrolls, staff enchantments and books. Two pages have no keyword to read and are
  unlocked by name in the DLL: Apparition and Lycanthrope.
- The DLL keys entries by variant id alone, so an id can be used once (`01` checks).
- A family whose members have their own names (Bear: Brown, Black, Ice) has no variant with the
  family's id. Its list name goes in `"families"` in `entries.json`; `01` writes a `list_only` file,
  which our DLL skips.
- A new category also needs a line in `"categories"` in `entries.json`; `01` refuses one with no
  entry.
- The mod is **standalone** since 2027-01-01 (WD-143): the original must be disabled in MO2.

## 1. Find the creature in the records

Names in the records are English; **EditorIDs are German** (`Schneewolf`, `Hoehlentroll`,
`Mooskrabbler`). Search by display name, then read the EditorIDs off the result:

```python
import sys; sys.path.insert(0, 'src/Bestiary/tools'); import records, collections
d = records.load()
c = collections.Counter()
for fk, n in d['npcs'].items():
    if 'wolf' in n['EditorID'].lower():                 # or test records.resolved(d, fk, 'Name')
        c[records.resolved(d, fk, 'Name')] += 1
print(c)
```

Or print the census, one line per display name with levels, XP, and how often it is placed:
`py -I src/Bestiary/tools/00-census.py`.

`records.resolved()` follows template chains; about a fifth of NPCs inherit name, factions or
inventory. `arch-docs/enderal/bestiary.md` lists the families and the `Creature_*Faction` records.
Rebuild the cache with `--rebuild-cache` on `01` after the reference trees change.

## 2. Write the entry

```json
{
  "category": "beasts", "creature": "wolf", "variant": "snow wolf", "name": "SNOW WOLF",
  "description": "Two or three short paragraphs, separated by \n\n.",
  "names": ["Snow Wolf", "Young Snow Wolf"],
  "kid": {"Spell": ["_10E_SpellSummonMudElemental"]},
  "render": "_35E_Schneewolf"
}
```

- **`names`** is the list of English display names the entry covers, and is all it takes to select
  the creatures. `01` works out the SPID filters from it and checks them against every NPC in the
  game. Add `"eids": ["text"]` to keep only NPCs whose EditorID contains one of the texts (the
  Servants of one castle, not every servant).
- NPCs that are neither placed nor used by any record are left out; `00-census.py` decides that.
- Filters are always wildcards (`*Hoehlentroll`). In game a plain EditorID (`_10E_Wolf`) tagged
  nothing.
- **SPID matches a filter against an NPC's templates too, not only its own EditorID.** Seen in
  game: `_10E_Wolf` is templated on `_03E_Coastprawler`, so `*Coastprawler` tagged every wolf. `01`
  emulates this: one `ExclusiveGroup` over all keywords (an NPC keeps the first that matches), and
  the entry naming the NPC itself comes first. `--report` lists the few NPCs no entry names that are
  tagged this way; read that list after a change.
- **`"unique": true`** for a boss or named enemy. `01` puts its keyword in the
  `RPGUI_BestiaryAddEntryOnDeathUnique` faction line, so the page unlocks even when a companion
  lands the last blow, or nobody does. `"any_killer": true` does the same for an ordinary creature
  that its own script finishes off (`Kill(None)`: the Perversions). Creatures go in their family (Momog under `troll`), named people in
  `outlaw`, `bandit leader`, `renegade mage`, `pit fighter`, named undead in `darkhand`, `revenant`, and people a
  quest turns on the player in the `story` category. Quest scripts start such fights
  (`grep StartCombat` in the Enderal scripts); the records do not show them.
- **Check the creature is ever alive**: `00-census.py` counts bodies placed dead apart (`corpses`).
- **Ids** are plain letters, spaces and hyphens (`ygnrok`); the display name keeps its accents.
- **`kid`**: `Spell`, `Scroll`, `Book` or `Enchantment` EditorIDs. Use the spells the player casts, not
  the `_NPC` / `_NPCRightHand` copies. A summoning staff is an `Enchantment` (`StaffEnchConjure...`).
  Apparitions have none: the DLL hears the mod event `Phasmalist_ApparationSummon`.
  Map a `Book` only if it describes the creature, not if it just names it, and list every copy of it
  (open and closed tomes are separate records). Spell tomes need no `Book` line: they open no book
  menu, and the DLL reads the keywords of the player's learned spells whenever one is learned.
- **`race`** in place of `names` and `render`: a form only the player takes (the Lycanthrope, counted
  through the mod event `Theriantrophist_Transformed`). No SPID line, no loot.
- **`"peaceful": true`** lets the player unlock the page by pressing Activate at a calm, living one
  (the game's activate event, and `ExamineAnimalInView` in the DLL for one slightly out of its reach).
- **`also`**: EditorIDs of single creatures named otherwise (the dog Strietzl on the Dog page).
- **Loot is not typed in** (since WD-136). `loot.py` reads it from the death item, inventory and
  outfit through every leveled list. To change how an item is filed or iconed, edit `classify`,
  `GROUPS`, `ICONS` or `ALIAS` there, never the output. A script that empties, locks or removes a
  body goes in `NO_LOOT_SCRIPTS`. Icons are the library names in `interface/bestiarymenu.swf`.
- **Resistances are not typed in either.** `01` reads them from the abilities on the NPCs and their
  race (15+ shows, 100+ is "immune"), taking what more than half of the matched NPCs have, and
  lists the pages whose NPCs differ. **A weakness is a positive number on an effect flagged
  `Detrimental`**: read that flag, or every weakness turns into a resistance. Silver is a weakness
  of anything with the undead or ghost keyword (`SilverPerk`, given by the silver weapons).
- Text that says what hurts a creature must match its built `_RESIST.json`.
- **`render`** is the EditorID of one matched NPC, the one pictured.
- Text: use the `bestiary-lore-writer` agent, or follow its rules. Look at the render before
  describing what a creature looks like (the Vatyr is a goat, not a wolf).

## 3. Build, render, deploy

```
py -I src/Bestiary/tools/01-build-entries.py --report
py -I src/Bestiary/tools/02-render-creatures.py "<variant>"      # see the creature-render skill
./build/build.ps1
.claude/skills/mod-test-loop/scripts/deploy.ps1 -Release "The Dragonborn's Bestiary - Enderal Conversion"
```

Then check the result a second way (5 seconds, shares no code with `01`'s matching):

```
py -I src/Bestiary/tools/04-check-entries.py
```

It fails on a wrong keyword, loot nobody carries, or a resistance with no ability behind it, and
lists every sentence about what hurts a creature beside what was built: read that list.

`--report` prints, per entry, the NPCs matched, the resistances read and the loot with
its chances. Deploy fails if the game holds a file: the game must be closed. **SPID and KID read their
files at game start**, so a changed filter needs a restart; a changed picture or text does not
need a new kill, only a relaunch.

## 4. Hand over the test

Give the user console commands, with the FormID taken from the record (a `:Skyrim.esm` FormKey
`07B30B` is `0007B30B`; a Forgotten Stories one is `07xxxxxx` on Basenderal):

- kill: `player.placeatme 0007B30B`
- summon: `player.addspell 0011C382`, then cast it
- everything at once, for looking only: `set rpgui_devmode to 1`

- read: `player.additem <book FormID> 1`, then read it
- wolf form: `player.addperk 07029BCD`, `player.additem 0702EE24 1`, drink it outside any town

**Test with a page this save does not have yet.** `check-logs.ps1` lists the pages in the save last loaded.
A Ghostly Wolf tome "worked" once only because that page was already there; the log held nothing, and
the feature was broken. Learning also does nothing for a spell the character already knows.

The user's test save is usually reloaded each time, so earlier unlocks are gone: to show variant
arrows, both variants must be unlocked in one session. Say what is *built* and what is *seen in
game*.

## 5. When it does nothing in game

```
powershell -File .claude/skills/bestiary-entry/scripts/check-logs.ps1 [-Npc _10E_Wolf]
```

It reads the four logs of the last run (all under `Documents\My Games\Skyrim Special Edition\SKSE`,
shared with other modlists, so it prints their times). Read them in this order:

| Log says | Meaning |
|---|---|
| `skse64.log`: DragonbornsBestiary not "loaded correctly" | wrong DLL, or the mod is not enabled in MO2 |
| Bestiary log: no `Added variant <NAME>` for the entry | its JSON is not where the DLL looks: wrong folder, or our mod loses to another in MO2 |
| Bestiary log: `Blocked attempt to open Bestiary during intro quest` | the **original mod is enabled** and its DLL is winning; ours removes that lock (Enderal keeps `MQ101` running) |
| Bestiary log: nothing at all for what the player did | the event never came, or does not say what the code expects: the `skse-plugin` skill |
| The game crashed | the `crash-dump` skill, before blaming the last change |
| Bestiary log: `Player killed X` but no `added to Bestiary` | the NPC has no keyword: go to the SPID log |
| SPID log: `Distribution for ... (Base: <EditorID>)` then `Nothing` | no filter matched that EditorID |
| SPID log: one actor gets **two** Bestiary keywords, or a kill raises two counters | a filter reached it through its template; the `ExclusiveGroup` line is missing or the file is stale |
| Bestiary log: `failed to open .../<CREATURE>/undefined.json` | harmless: the menu asks for the neighbour of the last variant when drawing the arrows |
| KID log: `_KID INI(s) in Data not loaded` | a `_KID.ini` sits in `Data`; KID 5.0.1 reads only `Data\KeywordItemDistributor` and shows a main-menu warning. The original mod ships one there: disable that mod |
| Entry opens with an empty picture frame | the DDS header; see the creature-render skill |

The user's screenshots land in `<modlistRoot>/overwrite/Root/ScreenShotNNN.png`; read the newest.

## Rules

- Display names come from the record's English `Name`, never from the EditorID.
- One NPC belongs to one entry; `01` fails on an overlap.
- A creature with no entry is silent by design. Do not call that a bug; add the entry.
- The DLL is committed like a `.pex`; how to change it is the `skse-plugin` skill. After any change under `cpp/`, run `cpp/build.cmd`, and
  `py -I src/Bestiary/tools/03-dll-provenance.py` before a commit.
- Jira: epic WD-131. Note new findings on the ticket they belong to.
