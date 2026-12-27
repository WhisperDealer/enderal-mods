# cell-render: look at a cell without the Creation Kit

Renders an interior cell straight from its Spriggit YAML, in headless Blender, so a layout can be
checked from pictures before anyone builds, deploys and launches the game.

```powershell
py tools/cell-render/render_cell.py "src/SunfiresLight/SunfiresLightESP/Cells/8/4/_SFL_SunwrightWorkshop - 000800_Master Tomes - Sunfire's Light.esp/RecordData.yaml" --look-at _SFL_AdrianSunwrightREF
```

Output lands in `reference/renders/<cell EditorID>/` (gitignored):

| File | What it shows |
|---|---|
| `plan.png` | top-down section; everything above `--cut` is clipped off. Grid every 256 units, labelled in game coordinates, so a spot in the picture reads straight back into a `Position:` |
| `navmesh.png` | the plan with the cell's NAVM triangles drawn over it in green |
| `iso_NE/NW/SE/SW.png` | cut-away views from the four diagonals: back faces culled (so the near walls vanish), refs whose origin is above `--cut` hidden |
| `look_<hex>.png`, `look_<hex>_top.png` | for each `--look-at` ref: a view from 250 units in front of it, and a close plan around it |
| `scene.blend` | the whole scene, to open in Blender and fly around. Grid/labels and navmesh are collections hidden in the viewport; toggle them in the outliner |
| `scene.json`, `blender.log` | what was resolved, what was not, and Blender's output |

Options: `--cut Z` (section height; default 230 above the floor, under the Sun Temple's lofts; raise
it past a loft to see the upper floor), `--show-disabled`, `--show-fx`, `--no-textures`, `--res N`.

## Close-ups and measurements

- `shot.py`: hand-aimed camera shots on a rendered `scene.blend` (`NAME@target@offset`,
  perspective or `--ortho`).
- `inspect_refs.py`: `boxes` (each ref's world box, visible and collision), `column X,Y` (every
  surface a ray straight down meets, and its owner), `near X,Y,Z R`.

The workflow is in `.claude/skills/cell-render/SKILL.md`.

## How it works

1. Parses every ref in the cell's `Persistent:` and `Temporary:` lists. A ref follows its enable
   parent's initial state (inverted with `SetEnableStateToOppositeOfParent`); disabled ones are left
   out by default.
2. Resolves each `Base:` against the plugin's own tree and its masters' serialized trees
   (`reference/base/Skyrim`, `Update`, `EnderalFS`, then any `reference/mods/*` whose
   `spriggit-meta.json` names a master), later trees winning, and reads `Model.File`.
3. Extracts each mesh and the diffuse textures it names from Enderal's BSAs (and the MO2 folders
   of the plugin's non-Enderal masters) into
   `reference/render-cache/data/` with `bsab`, highest-precedence archive winning (`E - *` over
   `Skyrim - *`, loose `Data` files over both). Each file is extracted once.
4. Blender imports each mesh once with PyNifly, then places every ref as a collection instance with
   `T * Rx(-rx) * Ry(-ry) * Rz(-rz) * S`, the rotation order in CLAUDE.md. It renders with
   Workbench (texture colour, studio light, cavity), not with the game's lighting.

## What it does not show

- **Lighting.** Workbench is flat studio light. This is a layout check, not a mood check.
- **Effects.** `effects\*` and `fx*.nif` meshes render as opaque sheets, so they are hidden unless
  `--show-fx`.
- **NPCs.** An actor is a red cylinder with a nose on its +y (facing) side.
- **Markers** (`marker*` models) are skipped; refs without any model are listed in `scene.json`.
- **Assets from MO2 mods** are found only for the plugin's own non-Enderal masters (the MO2 folder
  that holds that plugin; loose files, not their BSAs). Any other mod's meshes come out as holes,
  listed in the renderer's output.

## Gotchas found building it

- `bsab` combines several `-f` filters so that each narrows the last, so a batch of paths matches
  nothing. Use one `--regex` alternation. It also fails with "Destination directory not found"
  (and no exit code) unless the folder exists.
- Blender's `--factory-startup --addons io_scene_nifly` registers PyNifly without its entry in
  `preferences.addons`, and PyNifly reads its texture paths from there, so every import fails with
  `KeyError`. `addon_utils.enable('io_scene_nifly', default_set=True)` inside the script fixes it.
- **The game ignores the transform of a nif's root node; PyNifly applies it.** `ImpWoodbeam01/02/04` have a quarter turn there,
  so upright posts were drawn (and baked into navmeshes) lying down until 2026-12-27. The renderer now takes it out.
  If a piece looks turned, compare its box with the record's `ObjectBounds`.
