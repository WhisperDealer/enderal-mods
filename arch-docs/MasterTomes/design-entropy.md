# The Hollow Man: Entropy design

The **Entropy** discipline of **Master Tomes** (see [`README.md`](README.md)). Jira epic **WD-113**. Plugin
`Master Tomes - The Hollow Man.esp` (ESL, masters Skyrim and FS only), source in `src/HollowMan/`, prefix `_THM_`.

**State, 2026-12-27: built, checked by script and in renders. In game so far (2026-12-27): the stall, the
way into the shop, and the whole quest work. The dictation plays at the long table. All seen in game.**

## Decided by the user

| Decision | When |
|---|---|
| The shop is behind the closed stall in the Undercity's marketplace (sign `0EEDA4`); the quest goes to Fortress Rockwatch | 2026-12-27 |
| What comes back is the Experimenter's **soul, in a stone** | 2026-12-27 |
| The merchant is his **former apprentice, a woman**, late thirties to early forties | 2026-12-27 |
| The way in is **one counter section removed** | 2026-12-27 |
| **No start gate** | 2026-12-27 |
| Her face is `_00E_MQ16_SC01_Mother 14712C` | 2026-12-27 |

The names Isra Candlewick and Corvan, the title, and the toy ship as the place his soul goes to are Claude's.

## Story

Entropy "draws upon the arcanist's life force" (`04C9F0`). Corvan reasoned that a mage without a body has nothing
left to be drawn on. At Rockwatch he tried it on prisoners, then on himself. Isra, his apprentice, drew the circles.
She ran, and has sat behind a "closed" sign for six years. The master spells exist only in him, so she wants what is
left of him in a stone, where he has nothing to do but tell her.

**SureAI's:** the Experimenter `03D7D0` is a level 50 shade (`WispShadeRace`) who turns to ash; his room has a bed
with a **toy ship** beside it, an enchanter, a throne and a caged corpse; soul gems are Pyrean crystals (`01E973`).
No quest or book names the fortress. **Ours:** his name, his boy, the reason, and Isra.

## The places

- **The stall** (`UndercityBarracks2 0813CC`). SureAI's door `0CC545` in its back wall led nowhere; it is the shop's
  door now. The counter's left end (`0CC03C`, `0CC03D`) and the board over it (`0CC52D`) are disabled. The signs
  `0EEDA4` and `0EEDA5` hang on our XMarker `D40`, which the quest disables at its end. No navmesh behind the counter.
- **The shop** is `UndercityBarracks2Barnabas 0CEB84` without the mechanic. His posts stay:
  the first build left five out and added one lying across the stairs, because the renderer drew upright logs lying
  down (seen in game 2026-12-27; fixed in `tools/cell-render`).
- **Rockwatch** (`Felsenwacht 0375C5`): refs of ours only. An activator lies over the toy ship `03CFD0`, 3% larger,
  off until he is dead, so a player who killed him before the quest is covered.
- **Late in the main quest** nothing disables the Undercity's people, as far as records and scripts show. Not
  checked: quest stage fragments. She has no enable parent.

## Quest

Stages and their triggers are in the header of `_THM_HollowQuest.psc`: 10 on the way, 20 in the fortress, 30 he is
dead, 40 the stone is filled, 50 the dictation, 60 the choice, 70 decided, 100 done. The script shows the objectives,
so `setstage` alone does not. The Global `_THM_CorvanFate` is 1 when he is kept and 2 when the stone is broken;
stock and reward are the same. The lines are in `tools/05-hollow-quest.ps1`.

**She stays at her long table**, where the dictation plays too (user, 2026-12-27). It was at the desk by her bed first. **A save
keeps the position of a ref it has seen** [seen in game 2026-12-27]: moved in the plugin, the marker stayed at the old desk for the
script (`GetDistance`, `MoveTo`) while her package went to the new place. So a ref that moves gets a new FormID, looked up by number.

**She has to be talked round** (user, 2026-12-27). The Global `_THM_IsraTrust` is 0 on arrival, when "What is this place?"
is all there is to ask; 1 opens her shop; 2, set by opening the shop, brings up the question that starts the quest.

**Stock:** 53 Entropy tomes below Master from the start, each at its EditorID's level; the 12 Master tomes after the
quest. The Mythical Summon Abomination is left a rare find. Apocalypse has 7 more Master Conjuration tomes and
Triumvirate 3; patches would hang them on `_THM_Isra_CustomMerchandise` (`B03`).

## Open

- Voices for Isra and Corvan.
- MQ14 stage 20 closes travel; no deadline is built, as in the two mods before.
- EGO overrides the Rockwatch cell and six of its refs, none of which we use. Not tested together.

## Regenerating

`01`, `02`, `03`, `04`, `05`, then **`06` last** (01, 03 and 04 rewrite the shop). `verify-thm.ps1` after a build.
