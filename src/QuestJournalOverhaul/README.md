# Quest Journal Overhaul - Enderal Conversion

A conversion of **Quest Journal Overhaul** by **jpsteel** for **Enderal: Forgotten Stories (Special
Edition) 2.1.4.4**. All credit for the mod goes to jpsteel. The original's permissions are open; the
author is also being asked directly before this is uploaded to Nexus.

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
  hooks are ported into Enderal's file. The original's full-screen black page is not used either: the quest
  page sits inside Enderal's own journal frame, with its tabs, so all three pages look like Enderal's.
- **General Stats and System.** The level bar shows Enderal's experience (it moves a little to the right, to
  make room for the quest page's buttons), the date no longer reads "4E", Enderal's two tavern games have a
  stats category of their own, and LT/RT switch tabs on every page, as in the
  stock journal (LB/RB scroll a long quest's objectives, which the original does with LT/RT).
- **Enderal's quests.** Quests are sorted into Main Quests, Companions (Jespar and
  Calia), Guilds (the Golden Sickle, Dijaam, the Rhalâta arena, Tharael) and Side Quests (the "Wanted"
  bounty quests among them), each with its own knotwork in place of Skyrim's faction emblems. The main
  questline carries a new Holy Order knotwork (the order's eye and sword, with sun-flames), the
  Golden Sickle's quests a sickle and wheat bound by the knotwork, spilling a few gold coins, "Blood and Dust" the barred gate of the Dust Pit with dust rolling out under it, the Rhalâta's (from the second quest on,
  and Tharael's "Brothers") the faction's own eye-and-wings symbol, the knotwork turning into branches that bud eyes, Calia's her face mark trailing dark smoke (her second soul) and Jespar's his two
  iron daggers, crossed and bound by the knotwork. Side quests carry the Enderal logo (the torn arc over the crumbling orb), and the
  collection quests and the Misc Objectives screen an open book, knotwork running into it from the right and its pages blowing away to the left. The Guilds header
  carries a hanging guild banner, the knotwork at its right turning into the ribbon that streams out at its left, deliberately naming no faction so that any guild fits under it,
  and the bounty quests a coin purse stabbed through by a dagger, both bound by the knotwork. The
  Companions header carries two ravens face to face around a heart, their wings spread to both sides and the right one growing out of the knotwork, the Completed header an hourglass between two streams of sand, and the Failed header the same hourglass shattered, its left stream snapped off short.
  All are drawn after
  the emblems with
  Artlist's image generator. Skyrim's quest data and its hold/province locations are removed:
  Enderal's regions are not holds.
- **Difficulty in the banner.** Where QJO showed the hold, the quest's difficulty is shown instead:
  a chess shield (pawn, rook, knight, queen) with VERY EASY, EASY, NORMAL or HARD beneath it,
  read from Enderal's own (*) to (****) objective marks: the hardest open objective, or once none is
  open, the hardest the quest had. The shields were made with Artlist's image generator. Quests
  Enderal never marked (the companions, the late main quest) show a blank shield.
  **For mod authors:** end a quest objective's text in `(*****)` and the banner shows a fifth tier, a king
  with VERY HARD beneath it. No quest of Enderal's own uses it.
- **Collections on the Miscellaneous Objectives screen.** Enderal has no miscellaneous objectives of
  its own, so the screen would always be empty. The open objectives of Enderal's collection quests
  (Strange Horizons, Myths and Legends, Lost Hearts, The Butcher of Ark) are listed there instead of
  under Side Quests; once finished they move to Completed as usual. The quests themselves are not
  changed. The screen's button only shows while it has something to list.
- **Finished quests are not shown as failed.** The original files a finished quest under *Failed*
  whenever its last objective is still open. Enderal finishes many quests with optional or
  alternative objectives open, so here only a quest whose last objective actually failed goes there.
- **Failed quests are listed.** Skyrim's journal drops a quest once it fails, so in the original a
  failed Enderal quest (a companion quest, Brothers, ...) simply disappeared. Here it is listed under
  *Failed*, with its last journal entry and the objectives you were shown.
- The "Stay at the System Page" part of the original is left out: Enderal SE already does exactly that.

## Install

Install with your mod manager. **Do not install the original Quest Journal Overhaul as well.** If
another mod also ships `interface/quest_journal.swf` (a SkyUI copy, for example), let this one win.

Requires nothing beyond Enderal SE 2.1.4.4 itself, which ships SKSE.

To choose each quest's knotwork yourself, install the **Knotwork version** instead. It needs Jelidity's Knotwork
and reads the choices from an INI file.

## Licence

Quest Journal Overhaul is licensed under the **GNU General Public License v3.0** (`LICENSE`), and so is this
conversion. The source of the rebuilt plugin, and the scripts that produce every changed file,
are at https://github.com/whisperdealer/enderal-mods (folder `src/QuestJournalOverhaul`).
