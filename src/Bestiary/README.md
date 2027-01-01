# The Dragonborn's Bestiary - Enderal Conversion

A conversion of [The Dragonborn's Bestiary](https://www.nexusmods.com/skyrimspecialedition/mods/123521)
by jpsteel for Enderal: a menu that records the creatures you have met, with what they carry,
what they resist, and how many you have killed or summoned.

**Status: an MVP for testing, with nine entries.** Not released.

## Requirements

- Keyword Item Distributor (KID) and Spell Perk Item Distributor (SPID), in builds for Enderal's
  game version (1.7.104)
- powerofthree's Tweaks and Address Library for SKSE Plugins

**The original mod is not needed. Do not enable it beside this one:** its Skyrim entries would
appear in the game's files again, and Keyword Item Distributor 5.0.1 shows a warning on the main
menu for the `_KID.ini` it puts in `Data`.

Press K to open the menu. The key and the popup are set in `Dragonborns Bestiary.ini`.

## What comes from the original

| Part | Here |
|---|---|
| `interface/bestiarymenu.swf`, `bestiarywidget.swf`, `translations/`, `tweenoptions/`, `Dragonborns Bestiary.ini`, `Scripts/` | jpsteel's 1.6.0 files, unchanged |
| `Dragonborns Bestiary.esp` (`BestiaryESP/`) | his plugin under its own name and FormIDs; plugin version 1.70, and the DLC masters dropped (no record used them) |
| `SKSE/Plugins/DragonbornsBestiary.dll` | rebuilt from his source (`cpp/`, upstream commit in `cpp/UPSTREAM`) with one check removed: it waits for Skyrim's intro quest `MQ101` to finish, and Enderal keeps that quest running for the whole game, so the menu never opened |
| Creature entries, pictures, SPID and KID files | new, for Enderal |

## What is in it

| Entry | Category | Unlocks on |
|---|---|---|
| Wolf, Snow Wolf, Coastal Deerstalker (three variants) | Beasts | kill |
| Bear | Beasts | kill |
| Cave Troll | Monsters | kill |
| Vatyr | Monsters | kill |
| Lost One | Undead | kill |
| Moss Crawler | Insectoids | kill |
| Mud Elemental | Elementals (new) | kill, or casting Summon Mud Elemental |

## How it is built

Everything under `interface/creatures/` and both INIs are generated. Edit `data/entries.json`,
then:

```powershell
py src/Bestiary/tools/01-build-entries.py --report   # JSON + INIs, checked against Enderal's records
py src/Bestiary/tools/02-render-creatures.py         # images, from Enderal's meshes in Blender
```

- `01` refuses to write unless each entry's SPID filters match exactly the creatures it names,
  its loot is something those creatures can carry, and its icons exist in the menu. Resistances
  are read from the creatures' abilities, not typed in.
- `02` renders the creature's body meshes on a transparent background at 720x720 and saves them
  as DXT5, the format of the original's images. It needs Blender with PyNifly, and writes a
  contact sheet to `reference/renders/bestiary/contact-sheet.png`.
- The record cache (`reference/render-cache/bestiary-records.json`) is rebuilt with
  `--rebuild-cache` after the reference trees change.

An entry's variant id is its keyword: `snow wolf` is distributed as `BestiarySnow Wolf`. The DLL
keys entries by variant id alone, so each id can be used once. Every category in
`entries.json` needs at least one entry; the menu shows a category once something in it is unlocked.

## Credits

The Dragonborn's Bestiary is by jpsteel (GPL-3.0, https://github.com/jpsteel/skyrimbestiary).
This conversion contains his work, changed as listed above, and is under the same licence (`LICENSE`
in the archive; our source is `src/Bestiary/cpp` in https://github.com/whisperdealer/enderal-mods).
The creature images are renders of Enderal's own models.
