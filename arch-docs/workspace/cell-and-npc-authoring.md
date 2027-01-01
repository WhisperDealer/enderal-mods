# Cells, refs, doors, rooms and NPCs in the Spriggit YAML

> Moved out of [`CLAUDE.md`](../../CLAUDE.md) on 2026-12-20 to keep that file short; the text is
> unchanged. "Above", "below" and "guardrail N" refer to `CLAUDE.md`, which keeps a
> one-line summary of each rule here.

- **Placed references live inside the cell's single `RecordData.yaml`, not in per-ref files.**
  Interior cells serialize to one file (`Cells/<block>/<sub>/<EditorID> - <hex>_<master>/RecordData.yaml`)
  holding the cell record, its `NavigationMeshes:`, then `Persistent:` and `Temporary:` lists.
  Exterior refs are under `Worldspaces/`. **[verified]** A `find` that turns up only `RecordData.yaml`
  does not mean the refs are missing.
- **To add one object to an existing cell, copy the winning cell record and give it a one-entry
  child group.** **[verified]** — this is exactly what FS does to `FlusshaimTemple`, and what a
  blueprint-placing patch built in this workspace did. Three rules learned building it:
  1. Copy the cell from the **winning** plugin, not from `Skyrim/`. FS overrides many cells and
     changes their data (for `FlusshaimTemple` it rewrites the `Name` from 3 localisations to 10) —
     copying base Enderal's version silently reverts that. Guardrail 5 applies to cells too.
  2. **Delete the `NavigationMeshes:` block.** Those are full NAVM record overrides carrying vertex
     and grid data; carrying them means overriding Enderal's navmesh for no reason.
  3. List **only** your new ref under `Temporary:`. Refs are independent records — omitting the
     hundreds you aren't touching does not remove them, and re-listing them invites conflicts.

  Spriggit 0.40.0 round-trips this correctly, emitting the canonical
  `GRUP CELL → block → sub-block → CELL → GRUP cellchildren → GRUP celltemp → REFR` nesting, and a
  new `REFR` in an ESL-flagged plugin keeps the flag. **[verified]**
- **A new NPC in a plugin that ships no assets: give it a TRAITS template on an existing NPC.**
  **[verified in game 2026-11-25]** A new `NPC_` needs FaceGen files named after its own FormID, and
  without them it gets the dark-face bug. Setting `Configuration.TemplateFlags: [Traits]` plus
  `Template: <existing NPC>` makes it borrow that NPC's race, voice, head parts **and FaceGen**; the
  face renders correctly. The cost is that it looks identical to its template. Factions, packages and
  inventory stay your own (they are separate template flags). Apocalypse's Riverville Shrouded Mage
  (`src/Apocalypse/tools/18-shrouded-mage-riverville.ps1`) is the worked example. Note also that a
  copied FS vendor NPC gets its whole voiced dialogue for free when FS conditions the lines on a
  *faction* (here `FS_IsVoiceActorWildmage`) rather than on the NPC - check the topic's conditions.
- **To move a persistent ref between builds, give it a new FormID.** **[seen in game 2026-12-27]** A save that has seen
  the ref keeps its old position, and a running quest keeps its old script properties. A script then measures to and
  moves to the old place, while an AI package aimed at the same marker goes to the new one. Look the new ref up with
  `GetFormFromFile` (The Hollow Man's `Stand()`), or test on a save from before the plugin.
- **Do not switch a corpse on by script.** **[seen in game 2026-12-26]** A `StartsDead` actor made
  initially disabled, with an enable parent enabled mid-game from another cell, was missing on the
  first visit and naked after a reload. Leave the body in place and gate the way to it (a locked
  door), as Master Tomes does for Maren (works in game). The exact engine cause is not known.
- **An NPC's "work" package may be a patrol that leaves the building.** **[seen in game 2026-12-26]**
  SureAI's `Suntemple*Work*` packages use the Patrol template `017723`: the NPC walks the chain of
  keyword-less `LinkedReferences` from its start ref, across cells. Follow the whole chain before
  saying where an NPC spends the day; to keep one indoors, re-link the last stop you want to the first (works in game).
- **Wiring a new load door: a door's `TeleportDestination` is where the player ARRIVES, by the
  partner door.** **[verified 2026-11-30]**, from all 1124 teleport pairs in base Enderal. So each
  door of a pair carries a point in front of the *other* door. Derive that point from the
  partner's placement instead of guessing; a wrong one drops the player inside a wall:

  | Door base | Arrival heading | Distance | Height |
  |---|---|---|---|
  | `SHouseDoor01 0368CE` | door rot + 3π/2 | ~55 | ~110 below the door's origin; better, copy a neighbour's arrival z on the same floor |
  | `SHouseIntDoor02Load 036165` | door rot + π/2 | 58 | 112 below (one sample only) |

  The trap is reading the wrong record: `12965B`'s *own* `TeleportDestination` is a point in the
  Emporium Basement, and the temple-floor point for it lives on its partner `14DBF9`. The
  workshop generator checks that the z it uses lies on the temple floor. Its first draft used
  the basement z (1056 against 8715).
- **The Sun Temple's fake doors cover REAL HOLES: do not disable them.** **[verified in game
  2026-12-01]** The temple interior is one mesh, `_00E_Ark_Temple_Base 0984CC`
  (`Enderal\architecture\Ark\Suntemple\Base.nif`), and it has open doorways where SureAI placed
  locked `SHouseDoor01`s (`12965D/E/F` and others in `MQ17_SC09_DoorsFRMLST`). With the door
  disabled the player sees straight into the void. No kit piece sits behind them, and Enderal's
  temple kit has no plain wall filler (the `_00E_Ark_Temple_Portal*` pieces are doorways), so
  sealing one needs a filler mesh fitted in the CK.
- **`SuntempleTreasurecamber 14DB0F` ("Sun Temple, Treasury") is a furnished SureAI room that
  nothing in the game links to.** **[verified 2026-11-30]** It has no teleport door, no
  quest/script reference and no navmesh, so players have never seen it. That makes it a clean
  source to clone for a new Sun Temple interior. The Sunfire's Light used it first, then moved
  to a mirrored copy of `SuntempleStorage 03D825` at the user's request.
- **A new interior with an `Owner` needs the `PublicArea` cell flag, or walking in is
  trespassing.** **[verified in game 2026-12-19]** Master Tomes' workshop was cloned from
  `SuntempleStorage`, which has no owner and no flag, and the generator then set
  `Owner: SuntempleFaction 0F76BD`. The player is **never** added to that faction (no script or
  record does it, not even on joining the Order), so an owned, non-public cell gave a bounty on
  arrival. Every owned SureAI temple room (`SuntempleEmporium`, `SuntempleChronikum`, ...)
  carries `PublicArea`. When you set an owner on a cloned cell, copy the flag with it.
- **A shop that is a trespass after hours:** an owned `PublicArea` cell, and a script that calls `Cell.SetPublic` at opening and
  closing time. **[verified in game 2027-01-01]** `_THM_ShopHours.psc` in `src/HollowMan` does it from a marker, with
  `RegisterForSingleUpdateGameTime`. A cell without an owner is never a trespass. The warnings are a `Subtype: Trespass`
  topic with one info per `GetTrespassWarningLevel` (1 to 3).

- **A placed ref's rotation is `R = Rx(-rx) * Ry(-ry) * Rz(-rz)`: X outermost, Z innermost,
  angles clockwise.** **[verified 2026-11-30]** This matters the moment you compute anything
  for a ref tilted off the horizontal. With the order reversed (`Rz*Ry*Rx`, the obvious
  guess), headings still come out right and tilted pieces come out wrong. Two pieces of
  evidence:
  - In the Sun Temple warehouse, the tilted loft-edge fascias (`SMDACeiCon01 06C96A`) land
    exactly in the z 216..249 band between the loft floor's underside and its top, edge-aligned
    with the loft tiles, **only** under this order. Under `Rz*Ry*Rx` they float at the ceiling.
  - In game, a room mirrored with the wrong order showed exactly those pieces as **gaps**: the
    fascias, and a single-sided stair riser turned to face the wall.

  A bounding-box grid-alignment test over 402 tilted kit refs could **not** tell the orders apart
  (55% against 55%). The decisive test was where a known piece lands next to its neighbours.
- **Mirroring a room means reflecting each ref's full rotation, not negating a scale.**
  **[2026-11-30]** A placed ref cannot carry a negative scale. So `01-workshop-cell.ps1`
  reflects positions across the mirror plane and sets `R' = M * R * F`, where F is a reflection
  in the piece's own axes. That is a true mirror only for a mesh symmetric under F, so F is
  chosen from the base record's `ObjectBounds`.
  - On the storage room every kept base was symmetric in local x, in y, or across the diagonal.
  - The generator asserts that **every piece's world box is the mirror of its original's**. A
    ref with a `Primitive:` (collision markers) is exempt, since its own box is centred.
  - That box check is blind to a flat single-sided panel facing the wrong way: same box,
    opposite normal. The stair-riser gap was exactly that, so the rotation order above is what
    protects against it.
  - **Drop the navmesh** and regenerate it in the CK: a mirrored NAVM needs its triangle
    winding, edge links and grid rebuilt.
  - **Lock its fake doors.** Its three `SHouseDoor01`s carry no `Lock`, so an unlocked clone
    swings open onto the void.
  - **Bring a navmesh.** It has none, so it needs a Creation Kit pass before an NPC can walk it.
- **Dressing a room without the Creation Kit: transplant SureAI's own clusters, and know which
  way furniture faces.** **[2026-12-01; built and overlap-checked, not yet seen in game]**
  `src/SunfiresLight/tools/03-workshop-dressing.ps1` lifts an anchor (table, shelf) plus
  everything standing on it from a room SureAI dressed, turns the group about the vertical and
  translates it, so every book keeps its place on its surface. Two facts it rests on:
  - `Noble*` and `Orc*` shelves, desks, cupboards, wardrobes and lecterns have their **back at
    local +y**, so a ref's heading is the direction of the wall it backs onto. Read off 80-odd
    pieces in `SuntempleAlchemy` and `SuntempleChronikumBasement`. **Exceptions:**
    - A crafting bench's **origin is where its user stands**; the table lies behind it at local
      +y (`CraftingEnchantingWorkbench` out to 160, `CraftingAlchemyWorkbench` to 123). So the
      heading is the wall's direction and the origin goes that far out from the wall. Placed
      12 units from a wall it faced the wall in game; SureAI's alchemy bench has its wall at +y.
    - The `NobleDesk02` with a hutch (`0F8382`) backs onto local **-y** (seen in game). The
      wall vote was split for desks, so check where the hutch or chair sits.
    - A bed's **head is at local -y** (all three beds in `SuntempleAlchemy` have the wall there).
    - `ImpJailTop01 040BAE` is a flat grate 246 above its origin; tipped by rx = π/2 it stands
      as a 255 x 237 gate, which is how the warehouse uses it.
  - **Props for Pyrean or Sunfire dressing [verified 2026-12-01]:** Enderal's Pyrean relics are
    the Dwemer clutter `MiscItem`s, displayed as "… of an Ancient Nation" (`DwarvenUrn01
    025D7C`, `DwarvenPot01 025CFE`, `DwarvenCog 0AEBF1`; NQ19's "Pyrean Urn" is the same urn
    model). The Sunfire (Vyn 14,9, `001E1A`) is a kitbash, not one mesh: a tower made of
    `DweRubbleColumn01 058FF9` with six `MrkMillGearAssembly01 01F7D1` up it, a dome of two
    upturned `DweWallSconceCover01 05ADE3`, the sky beam `FXDweCenterLightBeamObservatory`, and
    16 crystals `_00E_CrystalGreen_01 0813C2` / `_04 085A56` on the ground. The first miniature
    copied only the crystals and the user missed the tower at once. Maps: `_00E_VynWorldMapFramed 085A4C`, `_00E_EnderalWorldMapFramed
    143471`, `_00E_EnderalWorldMapTable 15036C`. The only signboard mesh belongs to the bounty
    board **activator** `_00E_NQ_Bounty01_Board 0C3F81`, so a plain board needs a new Static.
  - Kit walls are thin planes, but their pilasters (`SMdFColSol03`) stick out 8 units and the
    `SLg*Col*` columns far more. Test each piece's world box against them. The first layout
    had 16 overlaps, and a rotated piece's box is wider than the piece.
- **A navmesh can be written straight into the Spriggit YAML, without the Creation Kit.**
  **[built 2026-12-01; NOT yet seen in game]** `src/SunfiresLight/tools/06-navmesh.ps1` does it
  for the workshop and the closet. What it rests on:
  - A cell's `NavigationMeshes:` block sits between the header and `Persistent:`. One NAVM is
    `Vertices` (x, y, z), `Triangles` (three vertex indices, `EdgeLink_0_1/1_2/2_0` = the
    neighbouring triangle's index or `-1`, `Flags: [Found]`; cover fields are optional),
    `DoorTriangles`, and the search grid. All triangles wind one way; read the sign off a
    SureAI mesh.
  - A load door needs three things: a `DoorTriangles` entry (`Unknown: -460622861` on all 34
    in the Sun Temple's cells), the `Door` flag on that triangle, and `NavigationDoorLink`
    (`NavMesh` + `TeleportMarkerTriangle`) on the door ref.
  - `NavmeshGrid` is `NavmeshGridDivisor`² lists, row by row from `Min` (row = y, column = x),
    each a uint32 count and uint16 triangle indices; `MaxDistanceX/Y` is the square's size.
    **[verified]** by rebuilding the warehouse's grid from its triangles: no entry missing, 4
    extra (the CK tests the triangle, the script its bounding box).
  - The mesh is a 32-unit lattice of squares cut in two. Ground squares come from floor tiles
    minus structure and furniture; the loft and stairs are sampled from SureAI's mirrored
    warehouse mesh. Only what the door reaches is kept, and named spots are asserted reachable.
  - **A NAVI record registers the mesh.** It carries Enderal's null FormKey, written out as
    `FormKey: 000000:Skyrim.esm`. Without one Adrian walked into things his mesh went round
    (2026-12-30). The record alone did not fix it.
  - **A new interior needs `GroupRecordData.yaml` in its block and sub-block folders**
    (`GroupType: InteriorCellBlock` / `InteriorCellSubBlock`). Without them Spriggit writes type 0.
    NPCs ignored the workshop's navmesh until these files and the NAVI's `PreferredPathing` block were
    added together (2026-12-31), so do both. An override that holds no navmesh works without them: Talia
    and Turious walk normally in `SuntempleAlchemy`.
  - A 14-unit clearance closed the 86-unit gap Adrian stands in; 10 is what the script uses.

- **Placing a ref in an EXTERIOR cell needs three scaffolding files, or Spriggit silently drops the
  whole tree.** **[verified 2026-08-03]** An interior cell is one `RecordData.yaml` (see above), but
  a worldspace cell will not build from the cell file alone — the plugin comes out with **zero**
  `WRLD`/`CELL`/`REFR` records, no error, no warning. The build succeeds and the ref simply is not
  there. Four files are required:

  ```
  Worldspaces/<WS EditorID> - <hex>_<master>/RecordData.yaml   # the WRLD record itself
  Worldspaces/<WS…>/<blockX, blockY>/GroupRecordData.yaml      # GroupType: ExteriorCellBlock
  Worldspaces/<WS…>/<blockX, blockY>/<subX, subY>/GroupRecordData.yaml  # ExteriorCellSubBlock
  Worldspaces/<WS…>/<blockX, blockY>/<subX, subY>/<cell>/RecordData.yaml
  ```

  Folder names are `<X>, <Y>`; block = `floor(coord/32)`, sub-block = `floor(coord/8)`. Inside the
  `GroupRecordData.yaml` the fields are `BlockNumberY` **then** `BlockNumberX` plus `GroupType`, and
  a zero is **omitted** (Spriggit drops defaults) — so folder `0, -1` yields only `BlockNumberY: -1`.
  A cell with no EditorID gets a folder of just `<hex>_<master>` with no `" - "` prefix.

  **Truncate the WRLD record before its `TopCell:` block** unless you actually mean to override the
  worldspace's persistent cell. Copying the master's record whole drags in every persistent ref
  (Ark's market is ~40 of them) as an override you then have to be right about. Header-only builds
  fine and keeps the conflict surface to the WRLD fields. Copy the file and cut it with a script —
  do not retype it (guardrail 4).
