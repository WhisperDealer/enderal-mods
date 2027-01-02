# The Dragonborn's Bestiary - Enderal Conversion

A conversion of [The Dragonborn's Bestiary](https://www.nexusmods.com/skyrimspecialedition/mods/123521)
by jpsteel for Enderal: a menu that records the creatures you have met, with what they carry,
what they resist, and how many you have killed or summoned.

**Status: full roster, in testing.** Not released.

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
| `SKSE/Plugins/DragonbornsBestiary.dll` | rebuilt from his source (`cpp/`, upstream commit in `cpp/UPSTREAM`) with three changes. It skips the files that only name a family in the list; it counts a boss's death when
no killer is recorded; and one check is removed: it waits for Skyrim's intro quest `MQ101` to finish, and Enderal keeps that quest running for the whole game, so the menu never opened |
| Creature entries, pictures, SPID and KID files | new, for Enderal |

## What is in it

250 pages in 12 categories. A family (Bear) is one line in the menu; its members (Brown, Black and Ice
Bear) are pages inside it.

| Category | Pages |
|---|---|
| Animals (27) | Stag, Elk, Rabbit, Fox, Snow Fox, Rabid Fox, Goat, Cow, Pig, Chicken, Horse, Donkey, Dog, Sparrow, Firefinch, Pheasant, Seagull, Kingfisher, Oystercatcher, Magpie, Crow, Raven, Pigeon, Wood Grouse, Myrad, Black Myrad, Y'Gnrok |
| Beasts (24) | Wolf, Starving Wolf, Snow Wolf, Coastal Deerstalker, Brown Bear, Black Bear, Panda, Ice Bear, Mountain Deerstalker, Shadow Deerstalker, Lion, Lioness, Leopard, Panther, Tiger, Four Tusk, Tyarge, Steppe Crusher, Glacier Hound, Rat, Pit Rat, Sewer Rat, Desert Rat, Mad Rat |
| Aquatic (4) | River Crab, King Crab, Bonefish, Gareasnake |
| Insectoids (7) | Moss Crawler, Frost Crawler, Tunnel Spider, Sand Spider, Desert Spider, Princess Aïsolôn, Pus Beetle |
| Undead (37) | Lost One, Fleshless Lost One, Awoken Lost One, Withered Lost One, Decayed Lost One, Rotting Lost One, Plated Lost One, Grotesque Lost One, Controlled Lost One, Lost Fleshmaggot Sufferer, Lord of the Lost Ones, Servant, Krustis Darkhand, Sabat Darkhand, Mustok Darkhand, Enma Darkhand, Eschtak Darkhand, Maruk Darkhand, Modruk Darkhand, Zu-Sherath, Bandur, Gorgosch, Belosh the Searcher, Lost Mage, Lost Embalmer, Captain Plumb, Ulvar, Murath the Faceless, Miskahmur, Ishmartep, Lost Fire Mage, The Archivist, Sister Deyna, Sister Korrie, Sister Celea, The Manhunter, Lost One From the Wardrobe |
| Spirits (25) | Ancestral Spirit, Ea, Yogosh, The Experimenter, Seducer, Specter, Crystal Specter, Ghostly Wolf, Ghostly Black Bear, Spirit Piglet Cuthbert, Wisp, Mighty Wisp, Magic Anomaly, Oorbâya, Rynéus, Spectral Apothecarius, Monk, Conjured Guardian, Echo of the Cleansing, Forsaken One, Ishyian Ghost, Aura Thief, Dohra Dal'Goldenford, Lost Wild Mage, Apparition |
| Elementals (10) | Fire Elemental, Frost Elemental, Ice Elemental, Crystal Elemental, Mud Elemental, Soil Elemental, Elemental Ghost, Wood Elemental, Goldenforst Matriarch, Elemental Wolf |
| Monsters (24) | Cave Troll, Frost Troll, Gnarldalf, Mugmug, Kartosh, Pakpak, Momog, Grodok, Vatyr, Vatyr Leader, Vadim, Sixhoof, Arp, Arp Shaman, Tomb Guardian, Boneripper, Boneshredder, Dragon, Perversion, Mutated Perversion, Burned Flesh, Flesh Construct, Abomination, Crystal Widow |
| Constructs (8) | Starling Spider, Starling Guardian, Starling Centurion, The Navigator, The Mechanist, Horst, Magic Construction, The Colossus |
| People (63) | Highwayman, Vagrant, Marauder, Plunderer, Smuggler, Cutthroat, Desert Bandit, Poacher, Treasure Hunter, Runaway Prisoner, Mercenary, Kiléan Mercenary, Endralean Mercenary, Wild Mage, Entropist, Dustmixer, Nehrimese Soldier, Nehrimese Infiltrator, Nehrimese Scientist, Expedition Leader Melren, Commander Silvas, Skaragg Soldier, Skaragg Witcher, Sunborn One, Urtas, Possessed Person, Megran Ironford, Phasmalist Guardian, Redrick Borecut, Pyalas Nay'Darim, Bertulus the Ripper, Maulus Pawdance, Ora Millendance, Gagantua, Poldir, Ralaf Crocco, Leader Helene, Galgart, Kritos, Innkeeper Asire, Grupub the Bone Breaker, Leader Baldor, Kartis, Podrim, Esartira, Anthal, Gildaumier the Mad One, Nasina, Bodumir Shadowdance, Bethula, Bentelor, Thordem, Mogar Bitterstone, Malgor, Bordam, Kata Tannerdaughter, Simael Roth, Tamas Sha'Gar, The Twins, Gur Hal'Nan, Raga Shadowclaw, The Beast, Jakal's Soldier |
| Legends (5) | The Blind Miner, Arveldhiin the Wanderer, The Ash Widow, The Steel Warden, Triceratops |
| Story (16) | Riq, Sebald, Constantine Firespark, Adila Dal'Varek, Andrasta Braveblood, Mirell Hoofbeat, Silia Foxhand, Duncan, Yuslan Sha'Rim, Devra, Alyx, Mendelus Pennypouches, Dijaam Onêlys, Tharaêl Narys, Renegade Keeper, Daddy |

Every page unlocks on a kill. The Mud Elemental also unlocks on casting Summon Mud Elemental; the
other summons do not yet (WD-139). Until then the pages for creatures that exist only as summons
(Ghostly Wolf, Ghostly Black Bear, Panda, Spirit Piglet Cuthbert, Apparition, Abomination) will
hardly ever unlock.

Bosses, named enemies and the people of the story (110 of them) unlock on any death, by a companion, a
summon or a fall, since they die only once. A body placed dead from the start does not count.

Not covered yet: unlocking by summoning (WD-139) and unlocking harmless animals without killing them
(WD-142). People have pages only if they are enemies: guards, Keepers and townsfolk
have none, and neither do companions and story characters the player never fights.

**Only nine pages have pictures so far**; the rest carry a transparent placeholder (WD-150 to WD-161, one ticket per section).

## How it is built

Everything under `interface/creatures/` and both INIs are generated. Edit `data/entries.json`,
then:

```powershell
py src/Bestiary/tools/01-build-entries.py --report   # JSON + INIs, checked against Enderal's records
py src/Bestiary/tools/02-render-creatures.py         # images, from Enderal's meshes in Blender
```

- `00-census.py` lists every NPC in the game by display name, with its level, kill XP, and where it
  is placed. Use it to see what is not covered. `01` reads its cache.
- `01` works out the SPID filters from the creatures' display names, and refuses to write unless they
  match exactly those creatures and every icon exists in the menu.
- **Loot** (`loot.py`) is read from each creature's death item, inventory and outfit, through every
  leveled list, with its chance. Items nobody can take are left out: unplayable ones, and those of
  summoned creatures or of bodies a script empties or locks. At most eight rows show; alike items
  share one ("weapons", "gems"), and a boss's own pieces keep their names.
- **Summoning** (`kid` in `entries.json`) puts the page's keyword on the player's summon spells and on
  the enchantments of the three summoning staves. An apparition has no such spell: the DLL listens
  for the mod event SureAI's script sends, and leaves out the Phasmalist's workbench.
- **Peaceful animals** (`"peaceful": true`) unlock when the player presses Activate while looking at a
  living, calm one from close by. The game's own activate event does this too; the DLL's check also
  reaches an animal that is a little too far off for it. `also` adds single animals with a name of their own, by EditorID.
- **Resistances and weaknesses** are read from the abilities of the creature and its race, from 15%
  up, and 100% is immunity. A weakness is an effect flagged `Detrimental` with a positive number.
  Silver comes from the perk a silver weapon gives its wielder (+20 damage to undead and ghosts).
  Where a page's creatures differ, more than half decides, and `01` lists those pages.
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
