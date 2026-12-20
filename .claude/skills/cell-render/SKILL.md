---
name: cell-render
description: See an interior cell without the Creation Kit or a game launch — render it from its Spriggit YAML in headless Blender (section plan with a game-coordinate grid, cut-away views, navmesh overlay, hand-aimed close-ups), open it in Blender to fly around, and measure placed refs against their real meshes and collision. Use before shipping any placement change, when the user asks to see or open a room, or when something is reported floating, buried, blocking, unreachable or in the wrong spot.
---

# Look at a cell

Tools: `tools/cell-render/` (README there). Needs Blender with the PyNifly add-on
(`tools.json` key `blender`) and `bsab` for the archives. Everything it writes lands under
`reference/` (gitignored).

Run every command **from the repo root**. Blender prints a lot at startup, so filter its output
with `grep '^\[shot\]'` or `grep '^\[inspect\]'`.

**Rendering is cheap; launching the game is not.** Render after every placement change and look
at the pictures before you tell the user anything is placed. Say which you have done: *rendered*
is not *seen in game*.

## 1. Render the cell

```
py tools/cell-render/render_cell.py "<cell RecordData.yaml>" [--cut Z] [--look-at REF ...] [--show-disabled] [--show-fx]
```

- Pass the cell file from **your plugin**. If it's an override cell, the renderer merges in every
  master's copy (`layers:` in the output), so you see the whole room, not only your refs.
- Meshes come from Enderal's BSAs, loose `Data` files, and the MO2 mod folder of any non-Enderal
  master (EAM's monastery, say). The first run extracts; later runs take seconds.
- Output in `reference/renders/<cell EditorID>/`:

  | File | What it shows |
  |---|---|
  | `plan.png` | the floor seen from above, cut at `--cut`, with a grid every 256 units |
  | `navmesh.png` | the same, with the cell's NAVM in green |
  | `iso_NE/NW/SE/SW.png` | dollhouse views from the corners, near walls and ceiling removed |
  | `look_<hex>.png` and `_top.png` | a view of the ref, and a close plan cut 150 above it |
  | `scene.blend` | the whole room |
  | `scene.json` | every ref resolved. `missing_meshes` lists real holes (a mesh no archive holds), so report them. `unresolved` lists refs whose base has no model, mostly by design (lights, markers, decal TextureSets): check only the ones that should be objects |
- **`--cut` matters.** The default is about 230 above the floor, under a Sun Temple loft. For an
  upper floor or a shelf, set it above that level (the dormitory's upper rooms needed 420).
- The plan is a square round the whole cell. In a long, narrow building (or one with a cellar)
  the room fills only a thin band, so use `shot.py --ortho` for detail.
- Labels mark only your plugin's refs. Disabled refs (including through an enable parent) and
  effect meshes are hidden unless you ask for them.

## 2. Aim a shot by hand

The automatic `look_*` views often end up against a wall. Aim them yourself:

```
blender --background <out>/scene.blend --python tools/cell-render/shot.py -- <out dir> NAME@TX,TY,TZ@DX,DY,DZ [...] [--lens 35] [--ortho SIZE] [--navmesh]
```

- Put the camera on the **room side** of the target. Read the plan to see which side that is.
- Use three shots of one spot (front, front-left, front-right) at about 70 to 110 units out. In
  the first, a key in a shelf panel was hidden behind a post; only the right-hand shot showed it.
- `--ortho` applies to every shot in one call, so take perspective shots and close plans in two
  separate runs.
- For a top-down close plan use `@0,0,H --ortho 80`. **Keep H below whatever is overhead**:
  everything between the camera and the target still hides it. Use 20 for an item on a shelf
  board.

Then **Read the PNGs**. You can see images; looking at them is the point.

## 3. Measure, don't eyeball

```
blender --background <out>/scene.blend --python tools/cell-render/inspect_refs.py -- boxes FK [FK ...]
blender --background <out>/scene.blend --python tools/cell-render/inspect_refs.py -- column X,Y
blender --background <out>/scene.blend --python tools/cell-render/inspect_refs.py -- near X,Y,Z R
```

- `boxes` gives each ref's world box, for the visible mesh and for its collision.
- `column` lists every surface a ray straight down meets: height, which way it faces, and which
  ref owns it.
- `near` lists the refs within R of a point, with group, box, and whether the mesh has collision.
- A ref may be given as its bare hex FormID (`000D7D`). A full FormKey has spaces in it, so quote
  it.

**Worked example (2026-12-20).** A generator put a key "beside the diary, on the shelf board".
Its check used the shelf's `ObjectBounds` (±67), and those include the shelf's solid end panels.
`boxes` showed the board ends at x 1654 and the key at x 1661–1667: buried in the panel. The fix
put the key on the diary's cover: diary top (from `boxes`) + the key's origin-to-underside
offset + 0.5. **A placement check must use the mesh, not `ObjectBounds`.** Write the measured
numbers into the generator with a guard that throws if the anchor moves.

## 4. Open it for the user

`Start-Process` the PNG, or open `scene.blend` in the Blender GUI. Its viewport is set up for
game units, and the grid/labels and the navmesh are collections hidden in the Outliner. Objects
are named by FormKey. If they ask how to move around in Blender:
- middle mouse to orbit, Shift+middle to pan, the scroll wheel to zoom, Home to frame the room;
- Shift+` to walk (WASD, E/Q up and down, the scroll wheel for speed, Tab for gravity);
- ` for a pie menu of views, or numpad 7/1/3 for top/front/side;
- without a middle button, the gizmo at top right, or Preferences → Input → Emulate 3 Button
  Mouse.

## Traps (all hit once)

- **Blender caps names at 63 characters.** A collection named after a long mesh path is
  truncated, and a lookup by name silently misses it. The tools name collections `M:0012`/`K:0012`
  and keep the path in a `model` property. Look collections up by that property.
- **The `K:` (collision) collections are in no view layer, so they are never evaluated.** Their
  `matrix_world` stays at identity. Use `matrix_basis`; they have no parent.
- **Plugin names contain ` - `** (`EAM SE - Enderal Apothecarii Monastery.esp`). Take a
  FormKey from a folder or file name with the `<6 hex>_<plugin>` regex, never by splitting on the
  last ` - `.
- **`bsab` won't create its destination folder**, and several `-f` filters narrow each other.
  Use one `--regex` alternation.
- **`--factory-startup --addons io_scene_nifly` registers PyNifly without its preferences**, and
  every import fails. Enable it in the script with
  `addon_utils.enable('io_scene_nifly', default_set=True)`.
- Workbench lighting is flat, so this checks layout, not mood. Glow and dust effect meshes come
  out as solid sheets.
