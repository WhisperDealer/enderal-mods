---
name: mod-test-loop
description: The edit → regenerate → compile → build → deploy → test-in-game → read-the-log loop for a mod in this repo that has generators and Papyrus scripts. Use when the user says "build and deploy", "let me test it", reports what happened in game, or after any change that needs an in-game test. Wraps the compile, the release build, a verified copy into the MO2 modlist, and a filtered Papyrus log read.
---

# The in-game test loop

Every change goes through the whole loop; the user tests in game and reports back. Say which
stage you have actually reached (guardrail 8): *built* is not *deployed*, and *deployed* is not
*seen working*.

## 1. Regenerate

Run the mod's generators **in order** (later ones read what earlier ones wrote). For The Sunfire's
Light: `02-sunwright-npc.ps1` then `07-sunfire-quest.ps1` (07 depends on 02; 03 for dressing,
06 for the navmesh). After `01-workshop-cell.ps1` rebuilds the room, the order is
**01, 03, 02, 06, 07**. Each generator asserts its own counts; a throw is a real failure.

**Check `git status` after regenerating, and explain every file that changed.** A generator that
writes a shared file from its own partial view silently drops what another wrote: `07` once
rewrote the SEQ with its two quests only and dropped Talia's two, in a build that would have
shipped. Shared outputs (the SEQ, a cell several generators write into) must be built from the
whole tree, and you should diff them after every run. For a cell, compare the refs record by
record against `HEAD` rather than reading a 60,000-line diff.

**Render before you deploy a placement change** (`cell-render` skill). A picture costs seconds,
and a test round costs the user a game launch.

For edits to a long generator, prefer an exact-string block patch over regex surgery:
`.claude/scripts/patch-blocks.ps1 -Path <file> -Edits <edits.txt>`, where the edits file holds
blocks of `old` / `====` / `new` separated by `@@@@` lines. Each `old` must occur exactly once.
(A `sed` that un-doubled quotes once half-wrote a generator.)

## 2. Compile Papyrus (whenever any .psc changed — guardrail 9)

```powershell
.claude/skills/mod-test-loop/scripts/compile.ps1 -Mod SunfiresLight
```

It compiles every script but replaces only the `.pex` files whose code really differs (`pex-sync.py`), so
**every `.pex` that `git status` shows is a real change: commit it with its `.psc`.** A plain compiler run
restamps and reshuffles all of them, and writes your Windows user and PC name into each. On a compile
error nothing is replaced.

## 2b. Voice files (whenever a voiced NPC's dialogue changed)

```powershell
tools/voice-files/12-verify-voice.ps1 -Mod SunfiresLight    # under a second, read-only
```

The build ships whatever audio is there, so a text edit alone goes out with the old recording. The
check fails if a line's text differs from what was recorded, a line has no recording, or a new take
was never converted. Fix it with the `enderal-voice-lines` skill.

## 2c. Dialogue order (whenever an info was added)

```bash
py .claude/skills/ck-check/scripts/info-order.py SunfiresLight    # under a second, read-only
```

## 3. Build

```powershell
./build/build.ps1          # all releases -> build/staging/<release>/ and build/dist/*.7z
```

Read the tail: it lists each release's files. A missing `.pex` fails the build; a stale one does
not, so step 2 is not optional.

## 4. Deploy (and prove it landed)

```powershell
.claude/skills/mod-test-loop/scripts/deploy.ps1 -Release "Master Tomes - Sunfire's Light"   # -Modlist Basenderal by default
```

To put a build in another list, pass `-Modlist <name>`, and only when the user asks. A new mod folder must also
be ticked in that MO2, plugin included, and an ESL's `FE` prefix differs from list to list.

**"creating NEW mod folder" for a mod that was tested before means an older copy has another name**, such as the Nexus install
(`The Hollow Man`, 2027-01-01). The user would test that one. Look for the plugin in the other mod folders, leave the old copy alone,
and tell the user which to tick and which to untick.

If it fails with *"being used by another process"* / *"Device or resource busy"*, **the game is
running and the user will test the OLD plugin.** Tell them to close it, and re-run. This happened
once and cost a test round: the user tested a stale build.

## 5. Tell the user what to test, and from which save

- Name the exact steps and what they should see.
- **Check that the test can fail.** If the save already holds what the test should produce (a page
  unlocked, a spell known, an item owned), it passes whether or not the change works. Look in the log of the
  last run for what the save holds, and choose something it does not.
- Say whether they need an **older save**: a quest that is already running keeps its old aliases,
  script properties and package conditions in the save. Changes to a StartGameEnabled quest need
  a save from before the plugin was first loaded, or before the stage in question.
- Console shortcuts: `setstage <quest EditorID> <n>`, `player.additem <FormID> 1`,
  `coc <cell EditorID>`, `prid <refID>` + `moveto player`. Runtime FormIDs of an ESL show as
  `FE<slot><3 hex>` (e.g. `FE165A04`), so give the user the local id and let them read the prefix.

## 6. Read the log after the user's test

```powershell
.claude/skills/mod-test-loop/scripts/papyrus-log.ps1 -Tag SunfiresLight -ScriptPrefix _SFL_
```

Read it **also when the user says it worked**, and match each step to a line. A step with no line was not
shown to work: say so, and keep its ticket open.

Put `Debug.Trace("[<Tag>] ...")` at every decision point of a scene script (current package, sit
state, distance), so one test answers what the NPC actually did. Logging must be on in the **MO2
profile's** `Enderal.ini` (`bEnableLogging=1`, `bEnableTrace=1`), and the log is in **Skyrim
SE's** Documents folder. Both are in CLAUDE.md.

A DLL writes its own log in `Documents\My Games\Skyrim Special Edition\SKSE`. If the DLL stayed silent,
use the `skse-plugin` skill; if the game crashed, `crash-dump`.

## 7. Record what you learned

When a test proves or disproves something, write it into the mod's allocation row (CLAUDE.md, or the allocation doc that row links to, such as `arch-docs/MasterTomes/formid-allocations.md`) or
Gotchas with **[verified in game <date>]**. Commit only when the user asks.
