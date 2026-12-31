# Quest Journal Overhaul - Enderal Conversion, Knotwork version

**Quest Journal Overhaul - Enderal Conversion** with the knotwork beside each quest's title chosen through
Jelidity's **Knotwork**. Which quest draws which piece is a list in an INI file that you can edit. Everything
else is the same as in the ordinary version, whose page describes it.

## Install

1. Install **Knotwork** (https://www.nexusmods.com/skyrimspecialedition/mods/128235), 2.1.2 or later.
2. Install this **instead of** the ordinary version, and let it win over Knotwork, which has an
   `interface/quest_journal.swf` of its own.

- Do not install the original Quest Journal Overhaul, or any version of Enderal Knotworks except its Vel'dun
  patch (see below).
- **Knotwork for Enderal** is not needed. If you have it, this mod's choices win.
- **Playing with Vel'dun UI?** Add Quest Journal Overhaul's Vel'dun UI patch on top. It works with this
  version or the ordinary one.

## Changing a quest's knotwork

Open `SKSE/Plugins/Knotwork/enderal-knotworks.ini` and change the number after the quest's FormID, then
restart the game. Keep comments on lines of their own.

- 37 to 45 are Enderal's new pieces, listed at the top of the file.
- 1 to 36 are Knotwork's own.
- The section a quest is listed under does not change with its knotwork.
- A quest that no INI lists shows the piece its own mod chose for Quest Journal Overhaul, or a plain one. To
  change one, add its plugin and FormID to the file.

## Credits

- **jpsteel**, author of **Quest Journal Overhaul** (https://www.nexusmods.com/skyrimspecialedition/mods/141295).
- **Jelidity** for **Knotwork**, and **SeaSparrow** for its DLL. None of their files or art are included.
- **SureAI** for Enderal and the emblems the art is drawn after, and the **SkyUI** team.
- The knotworks and difficulty shields were made with Artlist's image generator and traced to vector.

## Licence

Quest Journal Overhaul is licensed under the **GNU General Public License v3.0** (`LICENSE`), and so is this
conversion. The source of the rebuilt plugin, and the scripts that produce every changed file, are at
https://github.com/whisperdealer/enderal-mods (folder `src/QuestJournalOverhaul`).
