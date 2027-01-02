---
name: creature-render
description: Render an Enderal creature from its own meshes in headless Blender as a bestiary picture - resolve the NPC to its body meshes, pose it out of the bind pose (T-pose) with per-bone turns, aim and zoom the shot, and write the 720x720 DXT5 picture the Bestiary menu can load, centred on its diamond frame. Use when a Bestiary entry needs a picture, when a picture is T-posing, off-centre, too big or small, empty, or missing parts, when the user wants a pose matched to a screenshot, or when another mod needs a cut-out render of a creature.
---

# A creature picture

Tools: `src/Bestiary/tools/02-render-creatures.py` (driver) and `blender_creature.py` (Blender
side). Needs Blender with PyNifly (`tools.json` key `blender`) and `bsab`. Meshes and textures are
extracted once into `reference/render-cache/data/` by `tools/cell-render`'s helpers.

```
py -I src/Bestiary/tools/02-render-creatures.py                 # every entry
py -I src/Bestiary/tools/02-render-creatures.py troll "mud elemental"
```

It writes `interface/creatures/<category>/<creature>/<variant>.dds`, a PNG per creature and a
contact sheet in `reference/renders/bestiary/`. **Read the PNG after every render**, and give the
user the contact sheet's full path: they cannot see your tool output.

Say which you have: *rendered* is not *seen in the menu*.

## What it does

1. The entry's `render` NPC -> its skin (`WornArmor`, else the race's `Skin`) -> the armor addons
   that list its race -> their mesh paths. Enderal's size-variant races are often missing from the
   addon's race list; then the skin's last addon is used and a note is printed.
   An entry with `race` in place of `render` (the Lycanthrope, which only the player becomes) uses
   that race's own skin.
2. Blender imports the meshes with their armature, applies the entry's `pose`, frames the posed
   model, and renders 1440x1440 on a transparent background (EEVEE, three suns).
3. The render is cropped to what was drawn, scaled into the 720 canvas with a margin, and placed
   off the canvas centre by `NUDGE`, so it lands on the menu's diamond.
4. The DDS is written with the **original mod's header**.

## Aim and zoom

In `data/entries.json`, per entry:

```json
"shot": {"azimuth": -35, "elevation": 8, "zoom": 1.0}
```

An actor faces +y. `azimuth` 0 looks at it head on; negative moves the camera to its left.
Default is -35 / 8. The crop makes `zoom` matter little; use it only when the creature should
not fill the frame.

## Pose

A creature with arms is stored in a T-pose. Pose it with turns about **world** axes, each
through the bone's own head, applied in order, **parents first**:

```json
"pose": [["NPC Spine", "x", -22], ["NPC UpperArm.R", "y", 82], ["NPC UpperArm.L", "y", -82]]
```

With the actor facing +y and its right arm along +x:

| To do this | Turn |
|---|---|
| lower a sideways arm | `y`: **+** for the right arm, **-** for the left |
| swing a hanging arm or a leg forward | `x` **+** (back is **-**) |
| lean the torso forward | `x` **-** on the spine bones, spread over `NPC Spine`, `Spine1`, `Spine2` |
| lift the head back up after a lean | `x` **+** on `NPC Head` |
| bend a knee | thigh `x` +, calf `x` -, then foot `x` + to flatten it |

A bone's children follow it. A name that matches no bone is reported in the output, not fatal.
To list a model's bones, import it in Blender and print `armature.data.bones` (the troll and the
mud elemental share one skeleton: `NPC Spine`..`Spine2`, `NPC Head`, `NPC UpperArm.R/L`,
`NPC Forearm.R/L`, `NPC Thigh.R/L`, `NPC Calf.R/L`, `NPC Foot.R/L`).

**Matching a pose to a screenshot:** read the user's screenshot, name what differs in plain
terms (torso lean, where the hands hang, knee bend, how front-on the view is), set the turns,
render, read the PNG, adjust. Two or three rounds is normal. The mud elemental's pose in
`entries.json` is the worked example (a hunched stance copied from an in-game screenshot).

This is a hand-set pose. Each section of the bestiary has its own picture ticket (WD-150 to WD-161).

## Things that went wrong, and why

| Symptom | Cause |
|---|---|
| The entry opens with an **empty frame** | Pillow's DDS header (no mipmap count, a row pitch where the data size goes, a bit count on a compressed format). `write_dds()` rewrites it to match the original's; compare the first 128 bytes with one of the original mod's images if this returns |
| The picture is **1400x1200** | the NIF import resets the scene's render size; it is set again before each render |
| The creature sits **right of the diamond** | two causes: perspective draws the near side larger (fixed by the crop), and the menu draws the canvas 30 px right of and 18 px below the diamond's centre (fixed by `NUDGE`, measured on Basenderal at 1920x1080) |
| Fur or hair looks thin or sorts badly | materials are switched to dithered alpha and two-sided; check nothing reset that |
| "Snow Wolf" is grey | correct: the record uses the plain wolf skin. Render what the game shows, and do not describe a look the model does not have |
| Parts missing (no head, no weapon) | only the skin's armor addons are rendered: no outfit, no weapons, no head parts for humanoids. Say so; humanoids need more work (WD-159, People) |
| A creature made of effects renders as a plain shell | shaders and particles are not rendered; use an in-game screenshot cut out instead |

## Measuring where the menu draws the picture

If pictures look off-centre on another resolution or UI: take a screenshot of an entry, find the
creature's bounding box in it (threshold, then a `MinFilter` to drop the thin frame lines; crop
to the picture area first, or the text panel's border is picked up), find the same box in the
DDS, and solve for the canvas origin and scale. The diamond's centre at 1080p is (918, 447).
Change `NUDGE` in `02-render-creatures.py`, with the measurement in its comment.

## Rules

- Never hand-edit a DDS; change `entries.json` or the tools and re-render.
- After changing the renderer itself, re-render **every** entry so the set stays consistent.
- The pictures are committed (about 0.5 MB each). How to store the full set is WD-147. An entry with no picture
  has a transparent 64x64 placeholder, and `01`'s last line counts them.
