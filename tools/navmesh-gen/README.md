# navmesh-gen: a navmesh from the room's collision

Builds an interior's NAVM from the Havok collision of everything placed in it, the way the
Creation Kit's own generator works, and writes it into the cell's Spriggit YAML. First used on
the Master Tomes workshop (2026-12-20), where it replaced a lattice built from floor-tile names
and furniture bounding boxes: 9460 triangles covering the floor, both stairs, the loft, the east
study and the bedroom as one piece, where the old mesh left most of the north hall and the space
under the loft out.

```powershell
py tools/navmesh-gen/navmesh_gen.py "<cell RecordData.yaml>" --navmesh 93F --door 801 `
   --arrival=-2601.4,-1052.6,248 --reach "Adrian=-2264,-1770,-8" ... --write
```

For the workshop, `src/SunfiresLight/tools/06-navmesh.ps1` makes that call with the door's arrival
point and its named spots, so regenerating the mod reproduces the mesh (byte-identical on a
re-run). Needs Blender with PyNifly (`tools.json` `blender`) and Enderal's BSAs.

## How it works

1. `tools/cell-render` builds the cell in Blender. Each mesh's collision (`bhk*` objects from
   PyNifly) goes into a `K:` collection that is never rendered.
2. `bake_navmesh.py` collects the collision of every static, furniture, container, door and
   activator ref. Loose clutter (misc items, books, ingredients...) is dynamic and left out.
3. Every 8 units a ray goes straight down through the room. Every surface it crosses that is
   flat enough (`--max_slope` 50) and has `--height` (110) of head room becomes a sample.
4. Hairline cracks between kit floor pieces are closed: an empty sample with floor at the same
   height on both sides gets one too.
5. Neighbouring samples link when the step is at most `--step` (30) and nothing stands between
   them at 34, 60 and 100 units up (a thin wall has no thickness to sample).
6. Samples within `--radius` (12) of an unwalkable one are dropped (ledges, unlinked edges).
   Then the **body test**: every remaining sample casts 16 horizontal rays of `--body` (24, about
   a human NPC's collision capsule) at 40, 52, 64, 76 and 90 units above it. Anything they meet
   rules the sample out. This catches what vertical rays and grid-line rays miss: a table top
   overhanging the floor, a log lying diagonally at waist height. Nothing below 40, or a stair
   tread's ray meets the riser after next and the stairs close. **Furniture records are exempt**
   (chairs, beds, benches, crafting stations): NPCs walk up to them, and a body-width ring round
   them cut Adrian off from the alchemy lab and a chair. They still block head room and links.
   `--furniture-body 24` gives them a ring too, narrowed to 16 within 80 units of each `--approach`
   spot (where an NPC uses the piece). In SureAI's rooms the mesh starts 45-56 units from a double
   bed's sleeping marker and about 30 from a chair's; a flat 24 falls outside that.
7. A 16-unit lattice of squares (two triangles each, counter-clockwise like SureAI's) covers
   the samples that are all linked. Only what the door's arrival point reaches is kept, and
   every `--reach` spot must lie within 40 units of it, or nothing is written.
8. The writer emits the same YAML shape as `06-navmesh.ps1`: `Found` on every triangle,
   `Door`+`Found` on the door triangle, one `DoorTriangles` entry, the `NavmeshGrid`, and the
   door ref's `NavigationDoorLink`.

Work files go to `reference/navmesh/<cell>/`. `debug_view.py` draws every separate piece in its
own colour (the door's in green) at chosen section heights. It is the quickest way to see why
two parts of a room do not join:

```
blender --background reference/navmesh/<cell>/before/scene.blend --python tools/navmesh-gen/debug_view.py -- reference/navmesh/<cell>/navmesh-all.json <out dir> 150 400
```

## Traps hit building it

- **Blender names are capped at 63 characters.** `K:meshes\architecture\...\smdaflosol04alternate3.nif`
  was truncated, so the whole ground floor came back with no collision. Collections are now
  `M:0012` / `K:0012`, each with a `model` property.
- **Objects in a collection outside the view layer are never evaluated**, so their
  `matrix_world` stays at identity. Read `matrix_basis` (they have no parent). Every rotated
  floor strip had come in unrotated.
- **Kit floor pieces leave cracks** a few units wide between their collision (floor tiles
  against `SMDAFloCon03` strips under the dividing wall's doorways). The game's character
  controller steps over them, but an 8-unit sampler falls in. That is why step 4 exists.
- A 32-unit lattice gives about the old triangle count (1870), but it pulls the mesh 60–70 units
  back from the alchemy lab and the reading table.

## Calibration

`measure_clearance.py` measures how far a cell's existing navmesh keeps from collision. SureAI's
`SuntempleStorage` mesh (Creation Kit): median 8.8, min 0. Without the body test, the first
workshop bake had median 19.2 and min 0, and in game Adrian walked into the miniature's table and
snagged on waist-high logs. With it: median 30.7, min 6.1 (the closest points are furniture,
which is exempt).

**The body test also finds problems in the room itself.** Its reach check failed at the alchemy
lab and the reading table because three `ImpWoodbeam03` logs lay across the floor at waist height.
They were removed from the room (`01-workshop-cell.ps1`, slots `8A2–8A4` burned).

The 2026-12-20 test in game only covered the few steps from the enchanter to the miniature's table.
No bake is proven in game yet: until 2026-12-30 no NAVI record registered the mesh (see the
`enderal-navmesh` skill).
