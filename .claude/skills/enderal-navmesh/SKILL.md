---
name: enderal-navmesh
description: Generate a navmesh (NAVM) for a new interior directly in the Spriggit YAML, without the Creation Kit — a walkable lattice from the floor tiles minus walls and furniture, upper floors and stairs sampled from a SureAI mesh, door triangles and door links, and the search grid — then check it structurally. Use when a new or changed room needs NPCs to walk in it, when an NPC won't move or teleports, or after any change to a room's layout or furniture.
---

# Navmesh without the Creation Kit

**Prefer the collision baker for any real room: `tools/navmesh-gen/` (see its README).** It
samples the Havok collision of everything placed in the cell, so the stairs, lofts, doorways and
furniture come out as the game's actors meet them, with no per-room regexes. The workshop's mesh
has come from it since 2026-12-20 (not yet seen in game), called from `06-navmesh.ps1`.

The lattice builder below is what made the first workshop mesh and still makes the closet
(`000D40`, NAVM `000D5F`). Generator: `src/MasterTomes/tools/06-navmesh.ps1`.

**Seen working in game on 2026-12-03.** Adrian walked from the arcane enchanter to the reading
table on it. The log shows him 8.8 units from his marker after 2.5 s on his travel package.

## Run it LAST

Every generator that rewrites the cell (shell, dressing, NPC placement, markers) wipes or
invalidates the mesh. Run the navmesh after all of them, every time.

## How it is built

1. **Lattice.** 32-unit squares, each cut into two triangles wound the same way as SureAI's.
2. **Ground.** A square is walkable when all four corners stand on a floor tile (`*Flo*` kit or
   `_00E_Woodfloor`, flat at floor height) and the square, grown by the clearance (10; 14
   closed an 86-unit gap an NPC needed), touches no structure (walls, columns, steps, braces,
   grates) and no furniture. Chairs and benches don't count as obstacles. Clutter standing on
   furniture is ignored.
   *Known trap:* the obstacle regex matches `Bench`, so crafting **workbenches** count as
   walkable too. That has been harmless so far, because the NPC stands at the bench's origin.
3. **Upper floors and stairs.** Sample the source room's SureAI mesh (mirrored, if the room
   was). A square joins the upper layer when its corners lie inside that mesh, at least one
   is above the floor, and it spans no drop. Corner heights are interpolated, so the stairs
   keep their slope.
4. **Reachability.** Keep only what the door reaches, and assert that named spots are
   reachable (the NPC's furniture, scene markers). This also drops squares outside the walls,
   since floor tiles overhang them.
5. **Doors.** Add a `DoorTriangles` entry (`Unknown: -460622861`, as on all 34 in the Sun
   Temple's cells), the `Door` flag on that triangle, and `NavigationDoorLink` (`NavMesh` +
   `TeleportMarkerTriangle`) on the door ref.
6. **Grid.** `NavmeshGridDivisor`² lists, row = y and column = x from `Min`, each holding the
   triangles whose bounding box touches the square. Verified by rebuilding the warehouse's own
   grid byte for byte (4 extra entries, harmless).

No NAVI entry is written, because Enderal's NAVI has a null FormKey. NPCs inside the room path
fine without one. Nothing paths in from outside.

## Check it

```powershell
.claude/skills/enderal-navmesh/scripts/navmesh-check.ps1 "<cell RecordData.yaml>"
```

The check is good when every link shares its edge's two vertices, every link is linked back,
and exactly one triangle per door carries `Door+Found`. Workshop reference result: 1988
triangles, 5456 good links, 0 bad, 0 not linked back. Spriggit omits `EdgeLink_*: 0`, so a
missing key means triangle 0.

## When an NPC still won't walk

- Rule out the packages first (`enderal-npc-scene`). Trace `GetCurrentPackage()` and
  `GetSitState()`.
- Check where the NPC **starts**: a ref placed on an island the door can't reach (Adrian's old
  alcove) has no path, and `PathToReference` hangs.
- Check what is in the way of the route: a chair next to the target catches him.
