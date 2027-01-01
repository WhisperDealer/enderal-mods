---
name: enderal-navmesh
description: Build, repair and verify a navmesh (NAVM) for an Enderal SE interior without the Creation Kit — bake it from the room's real Havok collision (floors, stairs, lofts, doorways, an NPC-body margin, furniture reachable), write it into the Spriggit YAML with its door link and search grid, debug why two parts of a room don't join, check it structurally, and prove it in game with a wander test switch. Use when a new or changed room needs NPCs to walk in it, when an NPC walks into things, gets stuck, won't move or teleports, or after any change to a room's layout or furniture.
---

# Navmesh without the Creation Kit

Tool: `tools/navmesh-gen/`. Its README has the algorithm and its calibration. This file is the
workflow. It builds on the `cell-render` skill, which renders the cell with its collision.

**For a room NPCs must live in, make the mesh in the Creation Kit** (guide:
`C:/dev/tools/mcp-creationkit/skills/creation-kit/SKILL.md`). The baker below has never been seen working in
game, though it was only tried before the block labels were fixed. The 2026-12-20 test only had Adrian walk from the enchanter to the
miniature's table, a few steps. On 2026-12-30, wandering, he walked into both. The mesh was right
in the Creation Kit, but the plugin had no NAVI record registering it.

**The workshop no longer uses the baked mesh (2026-12-30).** With the NAVI record in place Adrian
still walked straight into a wall. SureAI's warehouse has 89 large triangles and the bake had 7,936
tiny ones, so the mesh was remade in the Creation Kit: 226 triangles, kept in
`src/SunfiresLight/tools/workshop-navmesh.json` and written by `tools/navmesh-gen/import_navmesh.py`.
**Seen working in game 2026-12-31:** Adrian followed the player round the room, up the stairs and
into the bedroom. A build without block labels and without the NAVI's `PreferredPathing` block failed on
the same mesh. The two were added together, so we don't know which one mattered: **give every new
interior both** (`06-navmesh.ps1` writes them). Isra's shop has had a Creation Kit mesh
(53 triangles, `src/HollowMan/tools/shop-navmesh.json`) and a NAVI record since 2026-12-31. Never ship the
plugin as the Creation Kit saves it: it gave the mesh an ID above FFF, which an ESL-flagged plugin
cannot use, and rewrote about 60 unrelated records.

**The `ck-agent` tools drive the Creation Kit from here**: generate, close gaps, test a path, get the mesh out as JSON. The guide above
gives the order. `save_navmesh` needs the user's approval. To check a finished mesh without changing it, use the `ck-check` skill.

## Run it LAST

Every generator that rewrites the cell (shell, dressing, NPC placement, markers) invalidates the
mesh. Bake after all of them, every time. For the workshop after `01-workshop-cell.ps1` the
order is **01, 03, 02, 06, 07, 08**. `06-navmesh.ps1` calls the baker.

## 1. Bake

```
py tools/navmesh-gen/navmesh_gen.py "<cell RecordData.yaml>" --navmesh <hex> --door <hex> \
   --arrival=X,Y,Z --reach "name=X,Y,Z" ... [--write]
```

- **`--arrival`** is where the player lands coming in: the *other* door's
  `TeleportDestination` (see "Wiring a new load door" in CLAUDE.md). The mesh keeps only what is
  reachable from there.
- **`--reach`** lists every spot an NPC must get to: its furniture origins, scene markers, a
  spot in each room. Nothing is written unless each lies within 40 units of the mesh. **This
  check is what catches a room that's wrong, not only a mesh that's wrong**, so list generously.
- Without `--write` it's a dry run. With it, the NAVM, its `DoorTriangles` entry, the grid and the
  door ref's `NavigationDoorLink` go into the cell, and the cell is rendered again to
  `reference/navmesh/<cell>/after/`.
- **Put the call in the mod's navmesh generator** (as `06-navmesh.ps1` does), never just run it
  by hand. Re-run the generator and confirm the cell's hash doesn't change: the bake is
  deterministic.

Defaults that worked: 8-unit sampling, a 16-unit lattice, 110 head room, a 30 step, a 12 ledge
margin, and a 24 body radius (knee to chest, rays at 40–90). A 32-unit lattice matches the old
triangle count but pulls the mesh 60–70 units back from benches.

## 2. When parts don't join, look

```
blender --background reference/navmesh/<cell>/before/scene.blend --python tools/navmesh-gen/debug_view.py -- reference/navmesh/<cell>/navmesh-all.json <out dir> 150 400
```

This colours every separate piece (the door's in green), cut at each height you give. Read the
PNGs. Then probe the gap with `cell-render`'s `inspect_refs.py column X,Y` to find which
surfaces a column has and which ref owns them. Causes found so far:

| Symptom | Cause |
|---|---|
| a whole floor missing | that floor's collision never loaded: a truncated Blender name, or `matrix_world` read on an unevaluated `K:` object |
| a doorway is a one-sample gap along a wall | a hairline crack between kit floor pieces; the baker closes these, so check it ran |
| stairs cut off | the body test's lowest ray was under step height (the riser after next); keep it at 40+ |
| a bench or chair unreachable | a body-width ring round furniture; Furniture records are exempt for that reason |
| a spot unreachable for real | **something in the room is in the way**: three waist-high logs blocked the alchemy lab and the reading table. Fix the room, not the mesh |

## 3. Check it

```powershell
.claude/skills/enderal-navmesh/scripts/navmesh-check.ps1 "<cell RecordData.yaml>"
```

Good means 0 links that don't share their edge's two vertices, 0 not linked back, and exactly one
`Door+Found` per door. Spriggit omits `EdgeLink_*: 0`, so a missing key means triangle 0. Then
measure how close the mesh comes to collision:

```
blender --background reference/navmesh/<cell>/after/scene.blend --python tools/navmesh-gen/measure_clearance.py
```

- SureAI's Creation Kit mesh in `SuntempleStorage`: median 8.8, min 0.
- The workshop before the body test: median 19.2 and **min 0**, and Adrian walked into things.
- After it: median 30.7, min 6.1, the closest points being furniture.

A min of 0 on a mesh of ours means some edge touches collision.

## 4. Prove it in game: make the NPC wander

Recipe in `enderal-npc-scene` ("Test switch: make an NPC wander"): a copy of
`SandboxInCellWandering` behind a debug Global, first in the NPC's package list. The user runs
`set <Global> to 1`, clicks the NPC, runs `evp`, and watches. A sandbox walks to furniture and
idles, so a loft with nothing on it may go untested.

## Rules learned

- **Use collision, not visible meshes, and not names or `ObjectBounds`.** NPCs walk through
  banners, which have no collision, and into what does. The first, tile-name lattice left most
  of the hall and the space under the loft out.
- **Loose clutter is left out** (MiscItems, Books, Ingredients, Weapons...): it's dynamic. NPCs
  and markers have no collision.
- **Removing a ref from a room that numbers its refs in sequence: burn its slot.** Renumbering
  every later ref breaks other generators' FormKeys and existing saves (`$RETIRED_REFS` in
  `01-workshop-cell.ps1`).
- **Register every navmesh in a NAVI record.** Write `NavigationMeshInfoMaps/Null.yaml` with
  `FormKey: 000000:Skyrim.esm` (Spriggit fails without the line) and one entry for each of our own
  meshes. `src/SunfiresLight/tools/06-navmesh.ps1` does it. All 6,895 navmeshes of Enderal, EAM SE
  and Apocalypse have an entry. On its own it did not make Adrian use the mesh (2026-12-30).

## The older lattice builder (the closet still uses it)

`06-navmesh.ps1`'s `Build-Room` makes 32-unit squares on floor tiles, minus bounding boxes of
structure and furniture, with upper floors sampled from a mirrored SureAI mesh. It was seen
working on 2026-12-03, but it can't see stairs, overhangs or diagonal pieces. Use the baker for
anything new.

## When an NPC still won't walk

- Rule out the packages first (`enderal-npc-scene`). Trace `GetCurrentPackage()` and
  `GetSitState()`.
- Check where the NPC **starts**: a ref on an island the door can't reach has no path, and
  `PathToReference` hangs.
- Render the spot (`cell-render`) and look at what's actually there.
