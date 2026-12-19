# Master Tomes

Jira epic **WD-113**. Plugin `Master Tomes.esp` (ESL), source in `src/MasterTomes/`, release
`Master Tomes` in `build/manifest.json`.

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
| Elementalism | Talia Flamedrink, Sun Temple alchemy shop, Ark | *The Silent Cloister* (working title) | designed 2026-12-19, not built; requires the EAM monastery mod | [`design-elementalism.md`](design-elementalism.md) |
| Entropy, Mentalism, Psionics | — | — | not planned yet | — |

Enderal's names for the schools: Destruction is Elementalism, Conjuration is Entropy,
Restoration is Light Magic, Alteration is Mentalism, Illusion is Psionics (see CLAUDE.md).

## Conventions

- **One ESL plugin for now.** The Light Magic discipline used 542 of the 2048 new FormIDs an
  ESL allows, most of them the workshop's placed refs. A second discipline fits; all five at
  that size would not. Revisit (drop the ESL flag, or one plugin per discipline) before a third.
- **FormID blocks.** Everything below `D60` belongs to Light Magic; `D60–FFF` is reserved for
  Elementalism. The live map is the allocation row in CLAUDE.md.
- **EditorID and script prefixes are per discipline.** Light Magic keeps `_SFL_`. Give each new
  discipline its own, so a FormID or script name says which discipline it belongs to.
- **Generators are per discipline** in `src/MasterTomes/tools/`. The `01`–`07` scripts are
  Light Magic's; number a new discipline's after them.
- The new-content skills (`enderal-new-interior`, `enderal-new-npc`, `enderal-dialogue`,
  `enderal-npc-scene`, `enderal-navmesh`) and the `enderal-quest-author` agent use the Light
  Magic discipline as their worked example.
