# Enderal Knotworks - for UI mods that support Knotwork

The knotworks of **Enderal Knotworks** for a UI mod whose journal supports Jelidity's **Knotwork**. It
does not replace the journal, so it works beside such a UI instead of competing with it.

**Playing with Enderal's own journal? Use the main file, not this one.** Enderal's journal does not
support Knotwork, and this file alone changes nothing there.

## Install

1. Install **Knotwork** (https://www.nexusmods.com/skyrimspecialedition/mods/128235), 2.1.2 or later.
2. Install your UI mod with its Knotwork version or patch, and let it win over Knotwork.
3. Install this, and let it win over both.

- Do not install the main Enderal Knotworks file with this one, or Quest Journal Overhaul.
- The pieces are the grey of Enderal's own journal and are drawn at both ends of the title. A UI that
  recolours the knotwork, or draws one end only, needs a version of its own.
- **Knotwork for Enderal** is not needed. If you have it, this file's choices win.
- Knotwork's own pieces 12 to 36 are not included: a quest that another mod gives one of those shows
  Enderal's plain piece.

## Changing a quest's knotwork

Open `SKSE/Plugins/Knotwork/enderal-knotworks.ini` and change the number after the quest's FormID. The
new pieces are 37 to 45, listed at the top of the file; 1 to 11 are Enderal's own. Keep comments on lines
of their own.

## Credits

- **Jelidity** for **Knotwork**, which this works through, and **SeaSparrow** for its DLL. None of their
  files or art are included.
- **SureAI** for Enderal, its journal's pieces and the emblems the art is drawn after.
- The knotworks were made with Artlist's image generator and traced to vector.

The script that builds the files is at https://github.com/whisperdealer/enderal-mods (folder
`src/EnderalKnotworks`).
