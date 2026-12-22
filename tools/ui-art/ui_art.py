"""Helpers for drawing UI emblem art (knotwork endpieces, header emblems, icons) with an image generator
and fitting it into a Scaleform SWF. Born on Quest Journal Overhaul's knotworks (2026-12-21); see
.claude/skills/ui-emblem-art/SKILL.md for the workflow these steps belong to.

  fetch OUTDIR NAME URL [URL ...]       download generated images as NAME-1.png.. and a numbered sheet.png
  sheet OUT.png IMG [IMG ...] [--crop x0,y0,x1,y1] [--width 1600]
                                        numbered contact sheet (crop: the same box out of every image)
  components IMG X0 Y0 X1 Y1 OUT.npy    label the ink blobs inside a box; prints them, writes OUT.png in colour
                                        with each blob's number, so you can say which blobs are the emblem
  enlarge IMG LAB.npy OUT.png K X0 Y0 (--cols XL XR | --keep 1,2,3) [--pad 200]
                                        scale the emblem (chosen blobs, holes filled) by K about its largest
                                        blob's centre, whiten the old one and cut a paper halo into the knot
  align IMG OUT.png EX0 EX1 SX0 SX1 [--brackets 3.68]
                                        put the emblem's centre (EX0..EX1 = its left and right pixel) that many
                                        bracket heights from the right edge: everything left of SX0 moves
                                        unchanged, the plait columns SX0..SX1 take up the difference
  frames SWF SPRITE OUT.png --frames 19,22,26 [--scale 4] [--zoom N] [--line TWIPS] [--sheet] [--no-labels]
                                        render a sprite's frames with JPEXS (tools.json "ffdec"), print each
                                        frame's ink size in twips (always measured on a zoom-8 render), stack
                                        them right-aligned and numbered at in-game size x --scale (or at render
                                        zoom N); --line draws a red line that far from the right edge, to check
                                        that emblems share a centre; --sheet writes black ink on white (a style reference)
  diff SWF SPRITE A B OUT.png [--box x0,y0,x1,y1]
                                        overlay two frames (a whole/broken pair): grey in both, blue only in A,
                                        red only in B, with pixel counts

Ink is any pixel darker than 128 (the generated art is black ink on white). Run with py -I from the repo root.
"""
import argparse
import json
import pathlib
import subprocess
import sys
import tempfile
import urllib.request
from collections import deque

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

REPO = pathlib.Path(__file__).resolve().parents[2]


def die(msg):
    print("FAIL: " + msg)
    sys.exit(1)


def contact_sheet(images, out, width=1600, crop=None):
    rows = []
    for im in images:
        im = im.convert("RGB")
        if crop:
            im = im.crop(crop)
        rows.append(im.resize((width, max(1, round(im.height * width / im.width))), Image.LANCZOS))
    sheet = Image.new("RGB", (width, sum(r.height + 30 for r in rows)), "white")
    d = ImageDraw.Draw(sheet)
    y = 0
    for i, r in enumerate(rows, 1):
        d.text((6, y + 6), str(i), fill="red")
        sheet.paste(r, (0, y + 25))
        y += r.height + 30
    sheet.save(out)


def cmd_fetch(a):
    out = pathlib.Path(a.outdir)
    out.mkdir(parents=True, exist_ok=True)
    ims = []
    for i, url in enumerate(a.urls, 1):
        p = out / f"{a.name}-{i}.png"
        with urllib.request.urlopen(url) as r:
            p.write_bytes(r.read())
        im = Image.open(p)
        im.load()
        ims.append(im)
        print(f"{p}  {im.size[0]}x{im.size[1]}")
    contact_sheet(ims, out / "sheet.png")
    print(f"sheet: {(out / 'sheet.png').resolve()}")


def cmd_sheet(a):
    crop = tuple(int(v) for v in a.crop.split(",")) if a.crop else None
    contact_sheet([Image.open(p) for p in a.images], a.out, a.width, crop)
    print(pathlib.Path(a.out).resolve())


def label(mask):
    """4-connected labels of a boolean mask (0 = background)."""
    lab = np.zeros(mask.shape, np.int32)
    h, w = mask.shape
    n = 0
    for y, x in zip(*np.nonzero(mask)):
        if lab[y, x]:
            continue
        n += 1
        lab[y, x] = n
        q = deque([(y, x)])
        while q:
            cy, cx = q.popleft()
            for ny, nx in ((cy + 1, cx), (cy - 1, cx), (cy, cx + 1), (cy, cx - 1)):
                if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not lab[ny, nx]:
                    lab[ny, nx] = n
                    q.append((ny, nx))
    return lab


def cmd_components(a):
    g = np.asarray(Image.open(a.image).convert("L"))
    m = g[a.y0:a.y1, a.x0:a.x1] < 128
    lab = label(m)
    h, w = lab.shape
    rng = np.random.default_rng(1)
    cols = rng.integers(40, 220, (lab.max() + 1, 3))
    cols[0] = 255
    img = Image.fromarray(cols[lab].astype(np.uint8))
    d = ImageDraw.Draw(img)
    for i in range(1, lab.max() + 1):
        ys, xs = np.nonzero(lab == i)
        edge = ys.min() == 0 or xs.min() == 0 or ys.max() == h - 1 or xs.max() == w - 1
        if len(ys) >= 200:
            print(f"{i:3d} {len(ys):7d} px  x {xs.min() + a.x0}..{xs.max() + a.x0}  "
                  f"y {ys.min() + a.y0}..{ys.max() + a.y0}{'  EDGE' if edge else ''}")
            d.text((int(xs.mean()), int(ys.mean())), str(i), fill="black")
    np.save(a.out, lab)
    png = pathlib.Path(a.out).with_suffix(".png")
    img.save(png)
    print(f"labels: {pathlib.Path(a.out).resolve()}\nview:   {png.resolve()}")


def cmd_enlarge(a):
    g = np.pad(np.asarray(Image.open(a.image).convert("L")), ((a.pad, a.pad), (0, 0)), constant_values=255)
    x0, y0 = a.x0, a.y0 + a.pad
    lab = np.load(a.labels)
    h, w = lab.shape
    if a.keep:
        keep = [int(c) for c in a.keep.split(",")]
    else:  # every blob not touching the box's edge that lies within columns XL..XR
        keep = []
        for i in range(1, lab.max() + 1):
            ys, xs = np.nonzero(lab == i)
            if len(ys) and not (ys.min() == 0 or xs.min() == 0 or ys.max() == h - 1 or xs.max() == w - 1) \
                    and xs.min() + x0 >= a.cols[0] and xs.max() + x0 <= a.cols[1]:
                keep.append(i)
    emb = np.isin(lab, keep)
    if not emb.any():
        die("no blob chosen")
    # the silhouette: the emblem plus every hole in it (background the box's border cannot reach)
    seen = np.zeros_like(emb)
    q = deque()
    for y in range(h):
        for x in (0, w - 1):
            if not emb[y, x] and not seen[y, x]:
                seen[y, x] = True
                q.append((y, x))
    for x in range(w):
        for y in (0, h - 1):
            if not emb[y, x] and not seen[y, x]:
                seen[y, x] = True
                q.append((y, x))
    while q:
        cy, cx = q.popleft()
        for ny, nx in ((cy + 1, cx), (cy - 1, cx), (cy, cx + 1), (cy, cx - 1)):
            if 0 <= ny < h and 0 <= nx < w and not emb[ny, nx] and not seen[ny, nx]:
                seen[ny, nx] = True
                q.append((ny, nx))
    sil = ~seen
    ys, xs = np.nonzero(sil)
    by0, by1, bx0, bx1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    big = np.bincount(lab[emb]).argmax()  # scale about the largest blob, so paired art scales alike
    fy, fx = np.nonzero(lab == big)
    cy, cx = y0 + (fy.min() + fy.max() + 1) / 2, x0 + (fx.min() + fx.max() + 1) / 2
    patch = g[y0 + by0:y0 + by1, x0 + bx0:x0 + bx1].copy()
    psil = sil[by0:by1, bx0:bx1]
    patch[~psil] = 255
    g[y0:y0 + h, x0:x0 + w][sil] = 255
    nh, nw = round(patch.shape[0] * a.k), round(patch.shape[1] * a.k)
    sp = np.asarray(Image.fromarray(patch).resize((nw, nh), Image.LANCZOS))
    ss = np.asarray(Image.fromarray((psil * 255).astype(np.uint8)).resize((nw, nh), Image.BILINEAR)) > 127
    ty, tx = round(cy + (y0 + by0 - cy) * a.k), round(cx + (x0 + bx0 - cx) * a.k)
    if ty < 0 or ty + nh > g.shape[0] or tx < 0 or tx + nw > g.shape[1]:
        die(f"the scaled emblem leaves the canvas (top {ty}, height {nh}); raise --pad")
    halo = np.asarray(Image.fromarray((ss * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(25))) > 127
    win = g[ty:ty + nh, tx:tx + nw]
    win[halo] = 255
    win[ss] = sp[ss]
    Image.fromarray(g).save(a.out)
    print(f"blobs {keep}: emblem {patch.shape[1]}x{patch.shape[0]} -> {nw}x{nh} px at ({tx}, {ty})")
    print(pathlib.Path(a.out).resolve())


def cmd_align(a):
    ink = np.asarray(Image.open(a.image).convert("L")) < 128
    h, w = ink.shape
    cols = np.nonzero(ink.any(axis=0))[0]
    left, right = cols.min(), cols.max()
    edge = np.nonzero(ink[:, right - max(1, (right - left) // 100):right + 1].any(axis=1))[0]  # as 06 finds the bracket
    bracket = edge.max() - edge.min() + 1
    if not left <= a.ex0 < a.ex1 <= a.sx0 < a.sx1 < right:
        die("want EX0 < EX1 <= SX0 < SX1, all inside the ink: the stretched columns lie between emblem and bracket")
    now = (right - (a.ex0 + a.ex1) / 2) / bracket
    shift = round((a.brackets - now) * bracket)  # > 0: the emblem moves left
    x = np.arange(w, dtype=float)
    ease = np.clip(np.minimum(x - a.sx0, a.sx1 - x) / ((a.sx1 - a.sx0) / 4), 0, 1)
    ease = ease * ease * (3 - 2 * ease)
    step = 1 + ease * shift / ease.sum()
    print(f"bracket {bracket} px; emblem centre {now:.2f} -> {a.brackets} brackets, {shift} px left; plait drawn at up to "
          f"{step.max() if shift > 0 else step.min():.2f}x")
    if not 0.7 < step.min() <= step.max() < 1.35:
        die("the plait would visibly deform: widen SX0..SX1, or redraw the piece")
    if left - shift < 0:
        die(f"the tail would leave the image: add {shift - left} px of white on the left first")
    new_x = np.cumsum(step) - 1
    new_x -= new_x[right] - right
    src = np.interp(x, new_x, x, left=0, right=w - 1)
    lo = src.astype(int)
    f = src - lo
    soft = np.asarray(Image.fromarray((ink * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(1)), float) / 255
    warped = soft[:, lo] * (1 - f) + soft[:, np.minimum(lo + 1, w - 1)] * f > 0.5
    out = np.where(src < a.sx0, np.roll(ink, -shift, axis=1), np.where(src > a.sx1, ink, warped))
    Image.fromarray(np.where(out, 0, 255).astype("uint8")).save(a.out)
    print(pathlib.Path(a.out).resolve())


def tools_cfg():
    p = REPO / ".claude" / "config" / "tools.json"
    cfg = json.loads(p.read_text(encoding="utf-8"))
    if not cfg.get("ffdec"):
        die('tools.json has no "ffdec" (path to ffdec-cli.jar)')
    return cfg


MEASURE_ZOOM = 8  # every size is measured on a render at this zoom (a 1x render rounds by up to ~20 twips)


def render_frames(swf, sprite, frames):
    """{frame: RGBA image} rendered by JPEXS at MEASURE_ZOOM; frames of one sprite share one canvas."""
    cfg = tools_cfg()
    out = {}
    with tempfile.TemporaryDirectory() as tmp:
        r = subprocess.run(["java", "-jar", cfg["ffdec"], "-format", "sprite:png", "-zoom", str(MEASURE_ZOOM),
                            "-select", sprite, "-export", "sprite", tmp, swf], capture_output=True, text=True)
        dirs = [d for d in pathlib.Path(tmp).iterdir() if d.is_dir() and d.name.startswith(f"DefineSprite_{sprite}")]
        if not dirs:
            die(f"sprite {sprite} not exported:\n{r.stdout[-1500:]}{r.stderr[-1500:]}")
        for f in frames:
            p = dirs[0] / f"{f}.png"
            if not p.exists():
                die(f"no frame {f} in sprite {sprite}")
            im = Image.open(p).convert("RGBA")
            im.load()
            out[f] = im
    return out


def ink_box(im):
    alpha = np.asarray(im)[:, :, 3] > 40
    rows = np.nonzero(alpha.any(axis=1))[0]
    cols = np.nonzero(alpha.any(axis=0))[0]
    return cols.min(), rows.min(), cols.max() + 1, rows.max() + 1


def cmd_frames(a):
    frames = [int(f) for f in a.frames.split(",")]
    ims = render_frames(a.swf, a.sprite, frames)
    for f in frames:
        x0, y0, x1, y1 = ink_box(ims[f])
        print(f"frame {f:3d}: ink {round((x1 - x0) * 20 / MEASURE_ZOOM)} x {round((y1 - y0) * 20 / MEASURE_ZOOM)} twips"
              f" (top {round(y0 * 20 / MEASURE_ZOOM)}, right {round(x1 * 20 / MEASURE_ZOOM)} from the canvas origin)")
    # display size: the in-game size (zoom 1) times --scale, or the render zoom with --zoom
    k = (a.zoom or 1) * a.scale / MEASURE_ZOOM
    shown = [ims[f].resize((max(1, round(ims[f].width * k)), max(1, round(ims[f].height * k))), Image.LANCZOS)
             for f in frames]
    w = max(i.width for i in shown) + (0 if a.no_labels else 60)
    h = sum(i.height + 20 for i in shown)
    out = Image.new("RGBA", (w, h), (255, 255, 255, 255) if a.sheet else (40, 40, 40, 255))
    d = ImageDraw.Draw(out)
    y = 0
    for f, im in zip(frames, shown):
        if a.sheet:  # black ink on white: every visible pixel becomes ink
            arr = np.asarray(im).copy()
            arr[arr[:, :, 3] > 40] = (0, 0, 0, 255)
            im = Image.fromarray(arr)
        out.alpha_composite(im, (w - im.width, y + 15))
        if not a.no_labels:
            d.text((3, y + 2), str(f), fill="red" if a.sheet else "yellow")
        y += im.height + 20
    if a.line:
        x = w - shown[0].width + (ink_box(ims[frames[0]])[2] - a.line * MEASURE_ZOOM / 20) * k
        d.line((x, 0, x, h), fill="red", width=2)
    out.convert("RGB").save(a.out)
    print(pathlib.Path(a.out).resolve())


def cmd_diff(a):
    """Two frames of one sprite (a whole/broken pair) overlaid: ink in both grey, only in A blue, only in B red."""
    ims = render_frames(a.swf, a.sprite, [a.a, a.b])
    A = np.asarray(ims[a.a])[:, :, 3] > 40
    B = np.asarray(ims[a.b])[:, :, 3] > 40
    h, w = max(A.shape[0], B.shape[0]), max(A.shape[1], B.shape[1])
    pa = np.zeros((h, w), bool)
    pb = np.zeros((h, w), bool)
    pa[:A.shape[0], :A.shape[1]] = A
    pb[:B.shape[0], :B.shape[1]] = B
    img = np.full((h, w, 3), 255, np.uint8)
    img[pa & pb] = (150, 150, 150)
    img[pa & ~pb] = (30, 80, 220)
    img[~pa & pb] = (220, 40, 40)
    ys, xs = np.nonzero(pa | pb)
    crop = Image.fromarray(img[ys.min():ys.max() + 1, xs.min():xs.max() + 1])
    if a.box:
        x0, y0, x1, y1 = (int(v) * MEASURE_ZOOM // 20 for v in a.box.split(","))
        crop = Image.fromarray(img[y0:y1, x0:x1])
    crop.save(a.out)
    print(f"both {int((pa & pb).sum())} px, only {a.a} {int((pa & ~pb).sum())} px, only {a.b} {int((~pa & pb).sum())} px"
          f" (at zoom {MEASURE_ZOOM})")
    print(pathlib.Path(a.out).resolve())


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    p = sub.add_parser("fetch")
    p.add_argument("outdir")
    p.add_argument("name")
    p.add_argument("urls", nargs="+")
    p.set_defaults(fn=cmd_fetch)
    p = sub.add_parser("sheet")
    p.add_argument("out")
    p.add_argument("images", nargs="+")
    p.add_argument("--crop")
    p.add_argument("--width", type=int, default=1600)
    p.set_defaults(fn=cmd_sheet)
    p = sub.add_parser("components")
    p.add_argument("image")
    for k in ("x0", "y0", "x1", "y1"):
        p.add_argument(k, type=int)
    p.add_argument("out")
    p.set_defaults(fn=cmd_components)
    p = sub.add_parser("enlarge")
    p.add_argument("image")
    p.add_argument("labels")
    p.add_argument("out")
    p.add_argument("k", type=float)
    p.add_argument("x0", type=int)
    p.add_argument("y0", type=int)
    g = p.add_mutually_exclusive_group(required=True)
    g.add_argument("--cols", type=int, nargs=2, metavar=("XL", "XR"))
    g.add_argument("--keep")
    p.add_argument("--pad", type=int, default=200)
    p.set_defaults(fn=cmd_enlarge)
    p = sub.add_parser("align")
    p.add_argument("image")
    p.add_argument("out")
    for k in ("ex0", "ex1", "sx0", "sx1"):
        p.add_argument(k, type=int)
    p.add_argument("--brackets", type=float, default=3.68, help="QJO: 3.68 for a compact quest piece")
    p.set_defaults(fn=cmd_align)
    p = sub.add_parser("frames")
    p.add_argument("swf")
    p.add_argument("sprite")
    p.add_argument("out")
    p.add_argument("--frames", required=True)
    p.add_argument("--scale", type=int, default=4)
    p.add_argument("--zoom", type=int, default=0, help="display at this render zoom instead of in-game size (8 for a style sheet)")
    p.add_argument("--line", type=float, help="red line this many twips from the right edge (QJO compact pieces: 1071)")
    p.add_argument("--sheet", action="store_true")
    p.add_argument("--no-labels", action="store_true", help="no frame numbers (for a sheet to upload)")
    p.set_defaults(fn=cmd_frames)
    p = sub.add_parser("diff")
    p.add_argument("swf")
    p.add_argument("sprite")
    p.add_argument("a", type=int)
    p.add_argument("b", type=int)
    p.add_argument("out")
    p.add_argument("--box", help="x0,y0,x1,y1 in twips from the canvas origin, to crop")
    p.set_defaults(fn=cmd_diff)
    a = ap.parse_args()
    a.fn(a)


if __name__ == "__main__":
    main()
