# ui-art

Helpers for drawing UI emblem art with an image generator and fitting it into a Scaleform SWF.
Written for Quest Journal Overhaul's knotworks (2026-12-21); the workflow they belong to is the
`ui-emblem-art` skill (`.claude/skills/ui-emblem-art/SKILL.md`).

Needs Python with `numpy` and `Pillow`; `frames` also needs Java and `ffdec` in `tools.json`.
Run from the repo root with `py -I tools/ui-art/ui_art.py <command> ...`.

| Command | Does |
|---|---|
| `fetch OUTDIR NAME URL...` | Downloads generated images as `NAME-1.png`... and writes a numbered `sheet.png`. Give the user the sheet's full path. |
| `sheet OUT IMG... [--crop x0,y0,x1,y1]` | A numbered contact sheet; `--crop` cuts the same box out of each (a close-up of the emblems). |
| `components IMG X0 Y0 X1 Y1 OUT.npy` | Labels the ink blobs inside a box around the emblem. Prints each blob's size and box (`EDGE` = touches the box, so knot, not emblem) and writes `OUT.png` in colour with each blob's number. |
| `enlarge IMG LAB.npy OUT K X0 Y0 (--cols XL XR \| --keep 1,2,3) [--pad 200]` | Scales the emblem by `K`: the chosen blobs plus their holes, about the largest blob's centre, after whitening the old emblem and cutting a paper halo into the knot. `X0 Y0` are the box's origin from `components`. `--cols` keeps every non-edge blob between two columns; `--keep` names them. `--pad` adds white rows so a spill below the emblem can grow. |
| `align IMG OUT EX0 EX1 SX0 SX1 [--brackets 3.68]` | Puts the emblem's centre a set number of bracket heights from the right edge, so stacked pieces line up. `EX0 EX1` are the emblem's left and right pixels (every part of it: read them off `components`), `SX0 SX1` a stretch of plain plait between emblem and bracket. Everything left of `SX0` moves unchanged; only the plait columns are stretched or squeezed, and it refuses if that would show. |
| `frames SWF SPRITE OUT --frames a,b,c [--scale 4] [--zoom N] [--line TWIPS] [--sheet] [--no-labels]` | Renders a sprite's frames with JPEXS, prints each frame's ink size in twips (always measured on a zoom-8 render, so numbers agree run to run), and stacks them numbered and right-aligned on dark grey at in-game size × `--scale`. `--line 1071` draws a red line that far from the right edge (QJO's compact pieces share that centre). `--sheet --zoom 8 --scale 1 --no-labels` writes black ink on white: a style reference to upload. |
| `diff SWF SPRITE A B OUT [--box x0,y0,x1,y1]` | Overlays two frames of a pair (whole/broken): grey where both have ink, blue only in A, red only in B, with pixel counts. Frames of one sprite share a canvas, so no alignment is needed. |

Blobs are 4-connected pixels darker than 128. Pairs of art (a whole and a broken hourglass)
scale alike because `enlarge` centres on the largest blob, which is the shared frame.
