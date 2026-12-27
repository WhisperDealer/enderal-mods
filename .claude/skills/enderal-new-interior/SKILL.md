---
name: enderal-new-interior
description: Build a new interior room for Enderal SE in the Spriggit YAML without the Creation Kit — clone (and optionally mirror) a SureAI room's shell, dress it by transplanting SureAI's own furniture clusters, wire a load door to an existing door (including the Sun Temple's sealed fake doors), build a tiny room from kit pieces, and cover a hole in an existing cell. Use when the user wants a new room, house, workshop, cellar or closet, wants to furnish one, or wants a door to lead somewhere new.
---

# A new interior without the Creation Kit

Worked example: **The Sunfire's Light** workshop and closet behind the Sun Temple's sealed doors.
Each step is a generator in `src/SunfiresLight/tools/`, and each one is the recipe:

| Step | Generator | What it does |
|---|---|---|
| Shell | `01-workshop-cell.ps1` | copies a SureAI room's structure, mirrored, and wires the exit door |
| Dressing | `03-workshop-dressing.ps1` | transplants furniture clusters from SureAI rooms, with overlap checks |
| Hole cover | `04-temple-doorway.ps1` | planks over a disabled fake door's opening (exterior-cell override) |
| Small room | `05-closet-cell.ps1` | a room built from four kit walls, a floor, a ceiling, a door and a light |
| Navmesh | `06-navmesh.ps1` | see the `enderal-navmesh` skill. **Run it last**, after any step above |

Copy a generator and change its constants. Don't write a new one from a blank page. Every fact
below is in CLAUDE.md's Gotchas with its evidence.

## 1. The shell: clone a room SureAI built

- Pick the source room with the user (`coc <EditorID>` lets them look at it). Copy the cell
  header from the **winning** plugin (usually FS) for lighting, imagespace, acoustics and location.
- Keep the structure: kit walls, floors, ceilings, columns, windows, lights, void blockers,
  collision markers. Drop the clutter through an explicit `$KEEP` regex, and drop every quest ref
  FS adds. Show the user and expect a second pass that keeps back named refs (`$KEEP_REFS`).
- **Drop the source navmesh** and generate a new one.
- **Lock the fake doors** you copy (`SHouseDoor01` without a `Lock` opens onto the void).
- Refs go in `Temporary:` in source order. Cap the block and assert it.

### Mirroring (only if the user wants the room flipped)

Reflect positions across a plane, and set rotations to `R' = M * R * F`, choosing F from the
base's `ObjectBounds` symmetry. A placed ref cannot carry a negative scale. Use the rotation
order **`R = Rx(-rx) * Ry(-ry) * Rz(-rz)`**. The reverse order looked fine on level pieces and
broke the tilted ones in game: the loft fascias and a stair riser. Assert that every piece's
mirrored world box matches.

## 2. Doors

- A door's `TeleportDestination` is **where the player arrives, in front of the PARTNER door**.
  `SHouseDoor01`: heading = door rot + 3π/2, about 55 out, z taken from a neighbouring arrival on
  the same floor (about 110 below the door's origin). Derive it from the partner's placement, and
  assert the z lies on that floor.
- Turning an existing fake door into a load door is an override of that ref. If it is persistent,
  as the Sun Temple's `12965D/E/F` are, the override carries the persistent cell copied from FS.
  Keep it in its form lists (e.g. `MQ17_SC09_DoorsFRMLST`), so it dies with the others.
- **The Sun Temple's fake doors cover real holes.** Disabling one shows the void. Cover the
  opening (planks, `04`) or keep the door.
- The navmesh needs a door triangle and a `NavigationDoorLink` on the door ref (`06` writes both).

## 3. Dressing: transplant SureAI's clusters

- Lift an **anchor** (table, shelf, desk) plus everything standing on it (and its chairs) from a
  dressed SureAI room. Move the cluster rigidly: turn it about the vertical, then translate it.
  Donor rooms used: `SuntempleAlchemy 0BCB8D`, `SuntempleChronikumBasement 0EB581`.
- Facing: `Noble*`/`Orc*` shelves, desks, cupboards and lecterns have their **back at local +y**,
  so heading = the direction of the wall. Exceptions: hutch desk `0F8382` (-y), beds (head at
  -y), crafting benches (origin = where the user stands, table behind at +y; an enchanter needs
  about 160 clear).
- **Test every anchor's world box** against walls, pilasters (they stick out 8 units), columns,
  stairs and each other, and fail the run on any overlap. The first layout had 16.
- **Chairs near where an NPC works** get sat in (see `enderal-npc-scene`). To drop a ref after
  the fact, burn its FormID (`$DROPPED`), so later IDs and the user's console notes stay valid.

## 4. Exterior cells (planks in the temple hall, objects in Vyn)

You need the WRLD record, two `GroupRecordData.yaml` files (block and sub-block) and the cell.
Without them Spriggit silently builds nothing. Cut the WRLD before `TopCell:` unless you mean to
override the persistent cell. Exact layout is in CLAUDE.md.

## 5. Record it, build, look

Record every ID block in the mod's allocation row (CLAUDE.md, or the allocation doc that row links to, such as `arch-docs/MasterTomes/formid-allocations.md`). Build and deploy with `mod-test-loop`,
then have the user walk the room. Things to ask them to look for: gaps (wrong rotation order or a
dropped piece), floating clutter (a cluster moved without its anchor), furniture facing a wall,
and the void behind doors.
