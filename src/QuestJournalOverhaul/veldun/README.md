# Quest Journal Overhaul - Vel'dun UI Patch

**Quest Journal Overhaul - Enderal Conversion** in the look of **Vel'dun UI Enderal 1.7**. The quest page
sits in Vel'dun's frame, with its tabs, experience bar, key icons and parchment colours, and the General
Stats and System pages are Vel'dun's own. Each quest's knotwork comes from **Enderal Knotworks - Vel'dun UI Patch**,
so which quest draws which piece is a list in an INI file that you can edit.

## Install

1. Install **Knotwork** (https://www.nexusmods.com/skyrimspecialedition/mods/128235), 2.1.2 or later.
2. Install Vel'dun UI Enderal **1.7**, and let it win over Knotwork. Its "Quest Journal Knotwork" option is not
   needed: this patch and Enderal Knotworks' replace those files.
3. Install Quest Journal Overhaul - Enderal Conversion, the ordinary or the Knotwork version.
4. Install **Enderal Knotworks - Vel'dun UI Patch**, an optional file of Enderal Knotworks
   (https://www.nexusmods.com/enderalspecialedition/mods/1229), and let it win over all of them.
5. Install this patch, and let it win over all of them, and over anything else that has
   `interface/quest_journal.swf` or `interface/questjournal.swf`.

- All of them are needed: the patch loads the frame, tabs and bar from Vel'dun's files, the quests' knotworks
  from Enderal Knotworks' Vel'dun patch, and the section headers' and the plugin from Quest Journal
  Overhaul's.
- If the journal closes as soon as you open it, Quest Journal Overhaul is not installed or is switched off.
- Do not install Enderal Knotworks' main file or its Knotwork version.
- After an update of either mod that changes the journal, wait for a new version of this patch.

## Changing a quest's knotwork

Open `SKSE/Plugins/Knotwork/enderal-knotworks.ini` in Enderal Knotworks' Vel'dun patch and change the number
after the quest's FormID, then restart the game. 37 to 45 are the Enderal pieces, 1 to 36 Knotwork's own.

## Credits

- **Nithog**, author of **Vel'dun UI Enderal** (https://www.nexusmods.com/enderalspecialedition/mods/1098), whose
  journal and art these are, and those credited on that page.
- **jpsteel**, author of **Quest Journal Overhaul** (https://www.nexusmods.com/skyrimspecialedition/mods/141295,
  GPL-3.0).
- **Jelidity** for **Knotwork**, and **SeaSparrow** for its DLL.
- **SureAI** for Enderal, and the **SkyUI** team.

The script that builds the files is at https://github.com/whisperdealer/enderal-mods
(`src/QuestJournalOverhaul/tools/07-build-veldun.py`).
