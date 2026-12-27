# Master Tomes

Jira epic **WD-113**. A series of independent mods, one per discipline. Neither needs the other:

| Mod | Plugin and release name | Source | Needs |
|---|---|---|---|
| Master Tomes: Sunfire's Light | `Master Tomes - Sunfire's Light` | `src/SunfiresLight/` | Enderal SE |
| Master Tomes: The Writing on the Wall | `Master Tomes - The Writing on the Wall` | `src/WritingOnTheWall/` | Enderal SE, EAM monastery mod |
| Master Tomes: The Hollow Man | `Master Tomes - The Hollow Man` | `src/HollowMan/` | Enderal SE |

They were one plugin, `Master Tomes.esp`, until 2026-12-27, and were split before any public
release. FormIDs were kept, so a note about `A47` or `DB0` in these documents is still right. Both quests start in game as separate
mods (user, 2026-12-27).

## Premise

Enderal's Master-tier spell tomes are rare and scattered. In Master Tomes, each magic discipline
has a master: a character the player meets, helps through a quest, and who from then on sells
that discipline's Master tomes.

The mod was called *The Sunfire's Light* until 2026-12-19, when it held only the Light Magic
master. It was renamed for this direction before its first release, so no player save carries
the old plugin name.

## Disciplines

| Discipline | Master | Quest | State | Design |
|---|---|---|---|---|
| Light Magic | Magister Adrian Sunwright, Sun Temple workshop, Ark | *The Sunfire's Light* | built, seen working in game | [`design.md`](design.md) |
| Elementalism | Talia Flamedrink, Sun Temple alchemy shop, Ark | *The Writing on the Wall* (*The Silent Cloister* until 2026-12-27) | designed 2026-12-19, not built; requires the EAM monastery mod | [`design-elementalism.md`](design-elementalism.md) |
| Entropy | Isra Candlewick, behind the closed stall in the Undercity's marketplace | *The Hollow Man* | built, works in game 2026-12-27, not voiced | [`design-entropy.md`](design-entropy.md) |
| Mentalism, Psionics | — | — | not planned yet | — |

Enderal's names for the schools: Destruction is Elementalism, Conjuration is Entropy,
Restoration is Light Magic, Alteration is Mentalism, Illusion is Psionics (see CLAUDE.md).

## Conventions

- **One ESL plugin per discipline** (user, 2026-12-27), so each has 2048 FormIDs of its own and only
  the players who want the monastery quest need the monastery mod.
- **FormID blocks.** Sunfire's Light uses `800–D5F`, The Writing on the Wall `D60–FFF`; the rest of each
  plugin's range is free. The live map is [`formid-allocations.md`](formid-allocations.md).
- **EditorID and script prefixes are per discipline.** Light Magic keeps `_SFL_`. Give each new
  discipline its own, so a FormID or script name says which discipline it belongs to.
- **Generators are per discipline** in its mod's `tools/`: `01`–`07` are Sunfire's Light's, `08`–`26` The
  Writing on the Wall's. The voice tools `11` and `12` are shared, in `tools/voice-files/`, and take `-Mod`.
- The new-content skills (`enderal-new-interior`, `enderal-new-npc`, `enderal-dialogue`,
  `enderal-npc-scene`, `enderal-navmesh`) and the `enderal-quest-author` agent use the Light
  Magic discipline as their worked example.
