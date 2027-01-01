# The Dragonborn's Bestiary - Enderal Conversion

Enderal's creatures for [The Dragonborn's Bestiary](https://www.nexusmods.com/skyrimspecialedition/mods/123521)
by jpsteel: a menu that records the creatures you have met, with what they carry, what they
resist, and how many you have killed or summoned.

**Status: an MVP for testing, with nine entries.** Not released.

## Requirements

- The Dragonborn's Bestiary 1.6.0 (the original mod: this is an overlay on it)
- Keyword Item Distributor (KID) and Spell Perk Item Distributor (SPID), in builds for Enderal's
  game version (1.7.104)
- powerofthree's Tweaks and Address Library for SKSE Plugins

## Installing

Install this **after** the original and let it overwrite. Two files must win:

- `Dragonborns Bestiary_DISTR.ini`. The original's tags creatures by Skyrim's names, some of
  which Enderal still uses, so without ours a Skyrim entry can unlock on an Enderal creature.
- `SKSE/Plugins/DragonbornsBestiary.dll`. The original's loads on Enderal but never opens the
  menu: it waits for Skyrim's intro quest `MQ101` to finish, and Enderal keeps that quest
  running at stage 10 for the whole game. Ours is the same source with that one check removed
  (`cpp/`, upstream commit in `cpp/UPSTREAM`; `cpp/build.cmd` rebuilds it).

**Hide or delete the original's `Dragonborns Bestiary_KID.ini`.** Keyword Item Distributor 5.0.1
reads configs only from `Data\KeywordItemDistributor\` and shows a warning box on the main menu
for any `_KID.ini` left in `Data` itself. Ours is in the right folder; the original's is not, and
an overlay cannot remove it.

The original's Skyrim entries stay installed and never unlock.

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
- `tools/stock-entries.json` is a snapshot of the original mod's entries, categories and icon
  names. Refresh it after the original updates:
  `py src/Bestiary/tools/01-build-entries.py --snapshot "<original mod folder>"`.
- The record cache (`reference/render-cache/bestiary-records.json`) is rebuilt with
  `--rebuild-cache` after the reference trees change.

An entry's variant id is its keyword: `snow wolf` is distributed as `BestiarySnow Wolf`. The DLL
keys entries by variant id alone, so an id the original already uses must sit at the original's
path (that is how our Wolf, Bear and Troll replace the Skyrim text).

## Credits

The Dragonborn's Bestiary is by jpsteel (GPL-3.0, https://github.com/jpsteel/skyrimbestiary).
The DLL here is built from that source with one change, and is under the same licence (`LICENSE`
in the archive; our source is `src/Bestiary/cpp` in https://github.com/whisperdealer/enderal-mods).
The creature images are renders of Enderal's own models.
