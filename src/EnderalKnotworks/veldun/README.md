# Enderal Knotworks - Vel'dun UI Patch

The knotworks of **Enderal Knotworks** for the journal of **Vel'dun UI Enderal 1.7**, in Vel'dun's
colours: each quest's own piece beside its title. It works through Jelidity's **Knotwork**, so which
quest draws which piece is a list in an INI file that you can edit.

## Install

1. Install **Knotwork** (https://www.nexusmods.com/skyrimspecialedition/mods/128235), 2.1.2 or later.
2. Install Vel'dun UI Enderal **1.7** with its **"Quest Journal Knotwork"** option, and let it win over
   Knotwork.
3. Install this patch, and let it win over both.

- The quest list beside the compass (**Compass Navigation Overhaul** in Vel'dun's skin) shows the same pieces, outlined
  in black like Vel'dun's own.
- Enderal Knotworks itself is not needed with this patch, and must not win over Vel'dun's
  `interface/quest_journal.swf`.
- **Knotwork for Enderal** is not needed. If you have it, this patch's choices win.
- With **Quest Journal Overhaul - Enderal Conversion**, also install that mod's own Vel'dun UI patch. It needs
  this one, and must win over it.
- Quests added by other mods keep the piece Knotwork gives them.

## Changing a quest's knotwork

Open `SKSE/Plugins/Knotwork/enderal-knotworks.ini` and change the number after the quest's FormID. This
patch's pieces are 37 to 45, listed at the top of the file; 1 to 36 are Knotwork's own. Keep comments on
lines of their own.

## Credits

- **Nithog**, author of **Vel'dun UI Enderal** (https://www.nexusmods.com/enderalspecialedition/mods/1098), whose
  recoloured `knotwork.swf` this adds to, and those credited on that page. Nithog also redrew six of the nine
  knotworks for it: the main quest, side quests, Golden Sickle, Rhalâta, Calia and collection quests.
- **Jelidity** for **Knotwork** and its art, and **SeaSparrow** for its DLL.
- **SureAI** for Enderal and the emblems the art is drawn after.
- The knotworks were made with Artlist's image generator and traced to vector.

The script that builds the files is at https://github.com/whisperdealer/enderal-mods (folder
`src/EnderalKnotworks`).
