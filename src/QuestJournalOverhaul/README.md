# Quest Journal Overhaul - Enderal Conversion

A conversion of **Quest Journal Overhaul** by **jpsteel** for **Enderal: Forgotten Stories (Special
Edition) 2.1.4.4**. All credit for the mod goes to jpsteel. This conversion was made with the author's
permission (requested on the mod page).

- Original mod: https://www.nexusmods.com/skyrimspecialedition/mods/141295
- Original source: https://github.com/jpsteel/skyrim-questjournal

Quest Journal Overhaul replaces the Quests page of the journal with a modern quest log: quests by
category, a location banner, a "!" marker on new quests, a separate Miscellaneous Objectives screen,
and a key to hide completed and failed quests. The controls are the same as the original's.

## What this conversion changes

- **Rebuilt SKSE plugin.** Enderal SE 2.1.4.4 runs the 1.7.104 engine, and the original DLL fails to load
  with *"must be recompiled for new address library"*. This one is built for 1.7.104.
- **Enderal's own journal is kept.** Instead of replacing Enderal's `quest_journal.swf` with the
  original's (which is built on an older SkyUI and would undo Enderal's System page), the original's
  hooks are ported into Enderal's file.
- **Enderal's quests and places.** Quests are sorted into Main Quests, Side Quests and *Companions &
  Guilds* (Jespar, Calia, Rhalâta, the guild and the bounties), and the banner names the region of
  Enderal a quest takes place in. Skyrim's quest data and hold names are removed.
- The "Stay at the System Page" part of the original is left out: Enderal SE already does exactly that.

## Install

Install with your mod manager. **Do not install the original Quest Journal Overhaul as well.** If
another mod also ships `interface/quest_journal.swf` (a SkyUI copy, for example), let this one win.

Requires nothing beyond Enderal SE 2.1.4.4 itself, which ships SKSE.

## Licence

Quest Journal Overhaul is licensed under the **GNU General Public License v3.0** (`LICENSE`), and so is this
conversion. The source of the rebuilt plugin, and the scripts that produce every changed file,
are at https://github.com/whisperdealer/enderal-mods (folder `src/QuestJournalOverhaul`).
