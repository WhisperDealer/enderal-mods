---
name: ck-check
description: Check an installed Enderal SE plugin in the real Creation Kit through the ck-agent tools, without changing anything - confirm a room still has its intended navmesh and nothing lost it, look at the mesh in the room, test whether an NPC can walk from chair to bed, confirm an NPC still has their schedule, and read the Creation Kit's own load warnings for our records. Use when the user says "use ck agent", asks whether a navmesh or schedule survived a change, wants a room examined in the CK, or before releasing a mod whose cell, NPC or dialogue generators were re-run. To build or repair a mesh, use enderal-navmesh instead.
---

# Checking a plugin in the Creation Kit (read-only)

Worked example: Isra's shop, 2027-01-01. Driving the CK, its keys and mesh repair are in
`C:/dev/tools/mcp-creationkit/skills/creation-kit/SKILL.md`; this is only the check.

The ck-agent tools are deferred. Load them in one `ToolSearch` call:

```
select:mcp__ck-agent__set_mo2_instance,mcp__ck-agent__ck_status,mcp__ck-agent__find_cell,mcp__ck-agent__diagnose_navmesh,mcp__ck-agent__get_navmesh,mcp__ck-agent__launch_ck,mcp__ck-agent__load_cell,mcp__ck-agent__look_at,mcp__ck-agent__test_path,mcp__ck-agent__close_ck
```

If they don't exist in this session, do steps 1 and 2 and say that the CK part was not done.

## 1. The files: did anything change?

Often this answers the question by itself. Pick the last commit known to be good.

- **Navmesh:** compare the cell's `NavigationMeshes:` block between that commit and `HEAD`. A mesh kept as JSON
  (`src/<Mod>/tools/*-navmesh.json`) must also be unchanged. Re-running a cell generator removes the mesh until `06` runs again.
- **Schedule:** `git diff --stat <commit> HEAD -- <Mod>ESP/Packages <Mod>ESP/Npcs <Mod>ESP/NavigationMeshInfoMaps`, then read the
  NPC's `Packages:` list (order is priority) and each package's `ScheduleHour` and `ScheduleDurationInMinutes`. Give the user
  the result as a table of hours.

## 2. The scripts: seconds, no CK

```bash
py .claude/skills/ck-check/scripts/info-order.py HollowMan      # greetings that name one stored after them
py .claude/skills/ck-check/scripts/mesh-route.py "<cell RecordData.yaml>" chair=289.9,235.2,0 bed=270,-430,0 door=-22.9,-470,-63.7
```

Take the spots from the refs the NPC's packages name. A chair or bed is a little off the mesh (23.6 for Isra's chair).
Leave out the centre of a sandbox area, which need not be on the mesh, and the door ref itself: use the point where the player arrives.
`mesh-route` shows that the mesh is joined; its width is only an upper limit.

## 3. The installed plugin: no CK window yet

The tools read **what is deployed in MO2**, not the repo. Deploy first, or compare the plugin's hash with `build/staging`.

1. `set_mo2_instance` with the list's folder (`C:\modding\modlists\Basenderal`). In its plugin list, check the `source` of ours:
   it names the mod folder that wins, which shows up an old second copy.
2. `find_cell`, `diagnose_navmesh`, `get_navmesh` (without geometry). Compare the triangle count with the intended mesh.

## 4. The Creation Kit

1. `ck_status` first. If a CK is open that we did not start, stop and ask the user.
2. `launch_ck` with the plugin. Tell the user it opens a window, and not to type while the camera moves.
3. **Read the warnings in its result.** Ours are those that name our EditorIDs; `_00E_` and the harbour office are
   Enderal's. **Only the first warning of each kind is shown.** One of ours can hide another: after a fix, build, deploy and launch again until
   none of ours is left. (Fixing Isra's `B43` uncovered `B4B`, 2027-01-01.) The full list is in `overwrite/Root/EditorWarnings.txt` of the
   MO2 instance: grep it for our prefix. Harmless there: a form count that differs by a few (plugins with worldspace groups,
   Apocalypse too), a vendor faction that is a one-sided ally of the temple (SureAI's own shape), and an EditorID shared by a marker and a package.
4. `load_cell`. The view from above usually shows only the ceiling. That is no fault.
5. `look_at` a marker or a piece of furniture **with `zoom_out` -3 or -4 and `tilt` 50 to 60**. At 1 or more the camera is outside
   the walls of a small room. A picture of planks only: change `turn` by 180. Red ground is mesh; yellow lines are open edges.
6. `test_path` between two floor points of the latest picture, for each spot that matters. Both ends must be in one view. For a
   longer route than one view can show, use `mesh-route` and say that it was traced, not walked.
7. `close_ck`. It never saves. Do this even when a step failed.

## Report

Say for each claim what it rests on: files compared, installed plugin read, CK picture, path test, or seen in game. None of this proves
what the NPC does in game. Give the user the test for that: wait in the room until just after the hour a package starts.

**Never here:** `save_navmesh`, `generate_navmesh`, or any tool that edits the mesh. A fault is reported, then fixed in the
generator with `enderal-navmesh`.
