---
name: skse-plugin
description: Change, rebuild or debug an SKSE plugin's C++ in this repo (the Bestiary's or Quest Journal Overhaul's DLL, or a new one) for Enderal SE 1.7.104 - find the event or hook that really fires for what the player did, write the handler so its log explains a failed test, build with build.cmd, prove the committed DLL matches its source, and check in the game's own code what an event or function really does. Use when a mod's DLL needs new behaviour or a rebuild, when something done in game "did nothing" and the DLL should have reacted, when a check in C++ always answers the same, or when the user asks what calls or sends something in SkyrimSE.exe. For a crash, use crash-dump.
---

# An SKSE plugin for Enderal, from event to proven DLL

Background and evidence: `arch-docs/enderal/skse-and-scaleform.md`. Source lives in
`src/<Mod>/cpp/`, the built DLL in `src/<Mod>/SKSE/Plugins/`, committed like a `.pex`.

## 1. Find out how Enderal does it before choosing an event

Enderal scripts much of what Skyrim's engine does, so the event you would use in Skyrim may never
name the player's action. Read SureAI's script first (`reference/base/EnderalScripts/source/scripts`,
grep for the feature and for `SendModEvent`), then pick:

| The player... | What reaches a DLL |
|---|---|
| casts a spell, scroll or staff | `TESSpellCastEvent`. A staff reports its **enchantment**, so look the form up as a `MagicItem`, not a `SpellItem` |
| summons a Phasmalist's apparition | no spell: mod events `Phasmalist_ApparationSummon` / `...UnSummon`, also sent by the workbench (`_00E_Phasmalist_TankMode` is then not 0) |
| takes the Lycanthrope's wolf form | the potion's script casts it: mod event `Theriantrophist_Transformed` |
| reads a book | `MenuOpenCloseEvent` for `BookMenu`, then `BookMenu::GetTargetForm()` |
| learns from a spell tome | opens **no** book menu. `RE::SpellsLearned` fires, but its `spell` is never filled in: use it as a signal and read the player's `addedSpells` |
| activates an animal | `TESActivateEvent` does fire, within the game's short reach |
| kills something | `TESDeathEvent`. The killer is null for a script's `Kill(None)` and for falls; it is raised twice, told apart by `dead` |

Mod events arrive through `SKSE::GetModCallbackEventSource()`, on a script thread.

## 2. Write the handler

- Move the work to `SKSE::GetTaskInterface()->AddTask`, and menu work to `AddUITask`.
- **Log every try, not only each success**: what arrived, and each value the decision used. "Cow did
  nothing" took two test rounds until the log showed every animal as dead.
- **Do not trust a CommonLib event struct you have not seen used.** Check who fills it (step 4).
- **`ENABLE_SKYRIM_VR ON` in `CMakeLists.txt`**, as EnderalSE.dll has. With it off, `IsDead()` and
  `IsInFaction()` said true for everyone, with no warning. Suspect this when a check never varies.
- Read EnderalSE.dll's source (`Data/SKSE/Plugins/fs_src.zip`) before adding a hook: it may already
  be there.

## 3. Build and prove

```powershell
& src/Bestiary/cpp/build.cmd        # by its path; the first configure takes minutes, later ones seconds
py -I src/Bestiary/tools/03-dll-provenance.py      # QuestJournalOverhaul's is 04-dll-provenance.py
```

`cmd //c build.cmd` from Git Bash does not find it; call it from PowerShell. Edit first, then build in
a later call: two calls in one message run at the same time. The game must be closed to deploy, and
must be restarted to load a new DLL.

## 4. Ask the game itself

```
py .claude/skills/skse-plugin/scripts/engine.py where   38874          # is this id in the library?
py .claude/skills/skse-plugin/scripts/engine.py callers 38874          # who calls it
py .claude/skills/skse-plugin/scripts/engine.py disasm  38716 0x200    # its code, calls named by id
py .claude/skills/skse-plugin/scripts/engine.py at      0x6d3f30
```

Ids are the **second** number of `RELOCATION_ID(SE, AE)`. Run `where` on every id a new call brings
in: a missing one stops the game at start. The script matches the library to the exe's version by
itself; Basenderal carries a 1.7.99 library too, and its offsets are wrong for 1.7.104.
`callers` shows direct calls only, never one through a vtable.

Worked example: `SpellsLearned`'s source is 38874. `callers` names 38716, `Actor::AddSpell`, and
`disasm` shows it passing `[rsp+68h]` without ever writing there. So the event's spell is junk, and
no amount of retesting would have shown why.

## 5. Test and record

Deploy and hand over with the `mod-test-loop` skill, and read the DLL's log after the test even when
the user says it worked. Put a new engine fact in `skse-and-scaleform.md`, and the rule in
`CLAUDE.md` if it would bite another mod.
