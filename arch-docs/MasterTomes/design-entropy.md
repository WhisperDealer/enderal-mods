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

**Opening hours** (user, 2027-01-01): from 20:00 to 8:00 the player is trespassing in her shop. The cell is owned by her vendor
faction, and `_THM_ShopHours` on a marker in the shop (`A18`) calls `Cell.SetPublic` at each opening and closing. From stage 50 to
100 the player is a guest at any hour, since the dictation moves the clock on by four hours. She has no crime faction, so no bounty
is set up. Works in game (user, 2027-01-01). Her six trespass lines (`BD4`-`BDA`: the engine's three warnings, before and after
her quest) never mention calling guards as a threat she could carry out. Voiced, and heard in game (user, 2027-01-01). Spoken to while the
player trespasses, she gives the first warning again and ends the conversation (`BDB`, `BDC`), so the stone cannot be handed in at
night either (user, 2027-01-01; not yet seen in game).

**Stock:** 51 Entropy tomes below Master from the start (not Summon Cuthbert, the reward of "Cuthbert's Legacy", nor Summon Panda, found only in the Sun Temple's secret chest), each at its EditorID's level; the 12 Master tomes after the
quest. The Mythical Summon Abomination is left a rare find. Apocalypse has 7 more Master Conjuration tomes and
Triumvirate 3; patches would hang them on `_THM_Isra_CustomMerchandise` (`B03`).

## The visions in his room

Four, all in the boss room, all after he is dead (user, 2026-12-27). **State, 2026-12-27: built and voiced, checked by script and in renders. The Third Circle, The Empty Chair and A Lamp
have played to their ends in game (log); The Name works in game (user), with the man sitting in the cage.**
Generator `07-visions.ps1` (after every run of 05), quest `_THM_Visions` (`C00`), triggers `_THM_VisionTrigger.psc` and the ship.

| Vision | Touch | What happens |
|---|---|---|
| **The Name** | the caged corpse | After the change: the shade has the man in the cage recite boys' names, looking for his son's. The man gives up his own son's name; it is not the one. "It's a good name. Another." (user's choice; it replaced The Eleventh, the last prisoner's soul in the stone, which is in the history at `a2b7595`) |
| **The Third Circle** | the bed | Isra says all three circles are closed, the third a beat too late. He sends her out until he calls. Alone, in the light, he sees a gap in the third, and becomes the shade. It shouts for her; she runs, only heard. "Isra. You can come in now." (user's outline) |
| **The Empty Chair** | the throne | Later, in the frozen room: a wild mage has brought him a throne. "I don't get tired." He thinks Isra is still outside, waiting to be called, and he has lost his boy's name. |
| **A Lamp** | the toy ship | Years before: Corvan by his dying boy, who is only heard. "It's only my body that's tired" is where the whole theory comes from. |

- **Whether Isra meant to leave the circle open is never settled** (user). "I've had six years to make up my mind. I still change it."
- **The shade cannot sit:** it has the wisp's skeleton and behaviour. It is a copy of the boss without scripts, spells or factions, and its smoke
  (`092A96`) is played by our script. Smoke ignores alpha, so the shade is made only at the moment it is to be seen.
- **Only the ship is needed.** Its vision ends by filling the stone. The cage, the bed and the throne can be passed by, or seen afterwards.
- **SureAI's:** the Maimed Corpse `01EC0C` in the cage `03CFBD` with a Phasmalist's soul, the filled Grand Soul Gem on the enchanter, the bed under
  icicles, the ship, the workbench on the way out. **Ours:** everything said, the boy, and who the dead man in the cage was. The boy is never named.
- The script hides 17 refs of snow, ice and rubble for as long as The Third Circle or A Lamp lasts; the other two are set in the frozen room. The floor under them is level at about 1066, so the marks
  stand there and not on the navmesh, which runs over the drifts. Afterwards the player is put back by `SetPosition`, on top of the snow.
- Isra has new answers, each behind a Global set when its vision starts: `_THM_SeenCircle`, `_THM_SeenLamp`. She no longer says anything about the prisoner (user).
- **Fading a light with `Disable(True)` holds the script up**: six seconds in The Eleventh (log, 2026-12-27). `DisableNoWait(True)` does not wait.
- Saves have run `_THM_Visions` since the first build, so it takes no new properties; later things go through `Ours()`.
- The circles are not drawn on the floor: SureAI has no chalk circle to place.

## Open

- The boy's breathing in A Lamp is not recorded. Voices are AI-made and must be disclosed as such on the mod page.
- MQ14 stage 20 closes travel; no deadline is built, as in the two mods before.
- EGO overrides the Rockwatch cell and six of its refs, none of which we use. Not tested together.

## Regenerating

`01`, `02`, `03`, `04`, `05`, `07`, then **`06` last** (01, 03 and 04 rewrite the shop; 05 wipes what 07 writes). `verify-thm.ps1` after a build.
