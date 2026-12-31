r"""The same knotworks for Vel'dun UI Enderal, through Jelidity's Knotwork (Nexus SSE 128235).

Vel'dun's optional "Quest Journal Knotwork" patch draws the title ornament from a shared movie,
interface/jelidity/knotwork.swf: 61 frames, one per knotwork ID. Knotwork.dll reads the INIs in
SKSE/Plugins/Knotwork and writes each listed quest's ID over its quest TYPE as the game loads, and the
journal shows that frame. So this needs no journal edit:

  knotwork.swf           Vel'dun's own, with our nine pieces on IDs 37-45. Frames 37-61 all draw one
                         placeholder there; Knotwork's QJO patch uses 57-61, so those are left alone.
  enderal-knotworks.ini  every quest of QJO's enderal.json -> its ID. INIs apply in byte order, the last
                         one winning, and "_" sorts AFTER capitals: the name must start in lower case to
                         beat _Knotwork.ini (Knotwork's own and Knotwork for Enderal's).

The pieces: the LEFT end only, in Vel'dun's parchment, ending just before the title. The space runs from
the description's left edge (page x 5776) to the title (8400), less a small gap. Every piece is drawn at
the SCALE that fits the longest one there, about the stock bracket's middle (the title's own centre
line), so they share one stroke weight and one bracket size. The bracket itself is then redrawn as
Vel'dun's slanted end (slant.py; Nithog, 2026-12-29), its tip where Vel'dun's own pieces end.

Six of the nine are Nithog's own redrawings of that result (2026-12-31), in nithog/ at the repo root and
listed in REDRAWN: those are placed as drawn, not traced. All six share one canvas, 1310 x 520 at 2 twips
to the unit, which is the space above. Jespar, Bounty and DustPit are still traced.

The compass quest list (Compass Navigation Overhaul in Vel'dun's skin) draws from a SECOND knotwork.swf, under
InfinityUI, with the same frames on the same canvas and a black outline beneath each. Untouched, it shows its
placeholder (a banner) for all of our IDs, so our pieces go on that one too, outlined the same way.

Source: nithog/*.svg (gitignored: Nithog's art, like the SWF; keep a copy)
        <modsDir>/Vel'dun UI Enderal - Quest Journal Knotwork/Interface/jelidity/knotwork.swf (the patch
        folder "Vel'dun Vanilla Quest System Journal Knotwork patch" of Vel'dun UI Enderal 1.7)
        <modlistsRoot>/Zenderal/mods/Vel'dun UI Enderal Default/Interface/<HUD path>/jelidity/knotwork.swf (the
        compass copy: Basenderal's install of Vel'dun has no compass files)
Output: src/EnderalKnotworks/veldun/interface/jelidity/knotwork.swf (gitignored: Nithog's file with our
        pieces on it. On our Nexus page with Nithog's permission; never commit it or release it from here)
        src/EnderalKnotworks/veldun/interface/<HUD path>/jelidity/knotwork.swf (the same, for the compass)
        src/EnderalKnotworks/veldun/SKSE/Plugins/Knotwork/enderal-knotworks.ini (ours, committed)
Run:    py -I src/EnderalKnotworks/tools/02-build-veldun-knotwork.py
Needs the svgelements package (as well as potracer), tools.json keys ffdec, modsDir and modlistsRoot, and reference/base/.
"""
import pathlib
import re
import shutil
import sys
import tempfile
import xml.etree.ElementTree as ET

import numpy as np
import svgelements
from PIL import Image

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))  # py -I drops the script dir
from knotworks import (HERE, IDS, LABELS, MOD, REPO, _values, art, die, ffdec, frames_of, knot, pin_source,  # noqa: E402
                       quest_table, tools, write_ini)
import slant  # noqa: E402  (after knotworks, which puts QJO's tools on the path)

COLOUR = "#d1c7ae"
RIGHT = -2882          # twips from the sprite's origin: where the tips of Vel'dun's own pieces end
WIDTH = 2420           # of a piece with its bracket; slant.py adds 47 and the longest then starts 51 further right
LONGEST = 2303         # twips: the Dust Pit's and the book's
SCALE = WIDTH / LONGEST  # 1.05

# label -> Nithog's drawing of it. The canvas's place was measured on the slanted end, which these share with the
# traced pieces
REDRAWN = {"HolyOrderQuest": "main", "EnderalQuest": "side", "GoldenSickle": "sickle", "Rhalata": "rhalata",
           "Calia": "calia", "EnderalMiscQuest": "misc"}
CANVAS = (0, 0, 1310, 520)
UNIT, ORIGIN = 2, (-5450, -160)  # twips

SPRITE = "182"         # exported as "Knotwork"
PLACEHOLDER = "553"    # the shape on every unused frame
PIN = HERE / "knotwork.veldun.sha256"
SWF = MOD / "veldun" / "interface" / "jelidity" / "knotwork.swf"
HUD = pathlib.PurePath("InfinityUI/HUDMenu/HUDMovieBaseInstance/jelidity/knotwork.swf")
HUD_PIN = HERE / "knotwork.veldun-hud.sha256"
HUD_SWF = MOD / "veldun" / "interface" / HUD
OUTLINE = 30           # twips, measured on Vel'dun's compass pieces
ZOOM = 8               # of the render the outline is traced from: 2.5 twips to the pixel
INI = MOD / "veldun" / "SKSE" / "Plugins" / "Knotwork" / "enderal-knotworks.ini"


def left(label):
    """(mask, target box in twips) of a piece, left of the title."""
    path, tail, *scale = art(label)
    mask, k, top = knot.fitted(path, tail, *scale)
    h, w = mask.shape
    if w * k * SCALE > WIDTH + 10:
        die(f"{label} is {w * k * SCALE:.0f} twips long: raise LONGEST")
    mask, top = slant.slanted(label, mask, top, knot.BRACKET_PX)
    h, w = mask.shape
    middle = sum(knot.BRACKET) / 2
    y = middle + (knot.BRACKET[0] - top * k - middle) * SCALE
    k *= SCALE
    return mask, tuple(round(v) for v in (RIGHT - w * k, y, RIGHT, y + h * k))


def path_data(shape):
    """Absolute commands in plain decimals: FFDec drops the rest of a path at a number like 1e-05."""
    out = []
    for seg in shape:
        if isinstance(seg, svgelements.Close):
            out.append("Z")
            continue
        pts = {svgelements.Move: ("M", "end"), svgelements.Line: ("L", "end"),
               svgelements.QuadraticBezier: ("Q", "control", "end"),
               svgelements.CubicBezier: ("C", "control1", "control2", "end")}.get(type(seg))
        if not pts:
            die(f"path segment {type(seg).__name__} not handled")
        out.append(pts[0] + " ".join(f"{getattr(seg, a).x:.2f},{getattr(seg, a).y:.2f}" for a in pts[1:]))
    return "".join(out)


def redrawn(path):
    """(SVG text cropped to its ink, target box in twips) of one of Nithog's drawings."""
    if not path.is_file():
        die(f"no {path.relative_to(REPO)}: Nithog's drawings are not in git")
    root = ET.parse(path).getroot()
    if tuple(float(v) for v in root.get("viewBox").split()) != CANVAS:
        die(f"{path.name}: canvas {root.get('viewBox')}, expected {CANVAS}")
    tags = [e for e in root.iter() if isinstance(e.tag, str) and e.tag.split("}")[1] not in ("svg", "g")]
    if any(e.tag.split("}")[1] != "path" or e.get("fill") != COLOUR for e in tags) \
            or any(e.get(a) for e in root.iter() for a in ("transform", "style", "class", "stroke")):
        die(f"{path.name}: something other than plain {COLOUR} paths")
    place = svgelements.Matrix(UNIT, 0, 0, UNIT, *ORIGIN)
    shapes = []
    for e in tags:
        shape = svgelements.Path(e.get("d")) * place
        shape.reify()
        box = shape.bbox()
        if box and max(box[2] - box[0], box[3] - box[1]) > 1:  # Illustrator leaves empty paths behind
            shapes.append((shape, e.get("fill-rule", "nonzero"), box))
    x0, y0 = (min(b[i] for *_, b in shapes) for i in (0, 1))
    x1, y1 = (max(b[i] for *_, b in shapes) for i in (2, 3))
    out = []
    for shape, rule, _ in shapes:
        shape *= svgelements.Matrix.translate(-x0, -y0)
        shape.reify()
        out.append(f'<path fill="{COLOUR}" fill-rule="{rule}" d="{path_data(shape)}"/>')
    w, h = x1 - x0, y1 - y0
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w:.2f}" height="{h:.2f}" viewBox="0 0 {w:.2f} {h:.2f}">'
            + "".join(out) + "</svg>"), tuple(round(v) for v in (x0, y0, x1, y1))


def parts(root):
    tags = list(root.find("tags"))
    sprite = [t for t in tags if t.get("type") == "DefineSpriteTag" and t.get("spriteId") == SPRITE]
    if len(sprite) != 1:
        die("knotwork.swf: the Knotwork sprite not found")
    return tags, sprite[0]


def add_pieces(xml_in, xml_out, boxes):
    """A placeholder shape per label with its final bounds (FFDec fits an imported SVG into them), and
    each label's frame pointed at it."""
    tree = ET.parse(xml_in)
    top = tree.getroot().find("tags")
    tags, sprite = parts(tree.getroot())
    used = [int(v) for t in tree.getroot().iter("item") for a, v in t.attrib.items()
            if a.lower() in ("shapeid", "spriteid", "characterid", "fontid", "buttonid", "imageid") and v.isdigit()]
    ids = list(range(max(used) + 1, max(used) + 1 + len(LABELS)))
    tpl = [t for t in tags if t.get("shapeId") == PLACEHOLDER]
    if len(tpl) != 1:
        die("knotwork.swf: placeholder shape not found")
    at = tags.index(sprite)
    subs = list(sprite.find("subTags"))
    for n, (label, sid, box) in enumerate(zip(LABELS, ids, boxes)):
        shape = ET.fromstring(ET.tostring(tpl[0]))
        shape.set("shapeId", str(sid))
        b = shape.find("shapeBounds")
        for key, v in zip(("Xmin", "Ymin", "Xmax", "Ymax"), box):
            b.set(key, str(v))
        b.set("nbits", str(knot._sbits(*box)))
        top.insert(at + n, shape)
        i = [i for i, x in enumerate(subs) if x.get("type") == "FrameLabelTag" and x.get("name") == str(IDS[label])]
        if len(i) != 1 or subs[i[0] + 1].get("characterId") != PLACEHOLDER or subs[i[0] + 1].find("matrix") is not None:
            die(f"knotwork.swf: frame {IDS[label]} is no longer an unused placeholder")
        subs[i[0] + 1].set("characterId", str(sid))
    tree.write(xml_out, encoding="utf-8", xml_declaration=True)
    return ids


def outlined(png, svg_text, box):
    """(SVG text, box) of a piece with the compass copy's black outline beneath it. png is the finished
    journal frame at ZOOM; its ink spans box, which is what places it."""
    px = 20 / ZOOM
    ink = np.array(Image.open(png).convert("RGBA"))[..., 3] > 127
    rows, cols = np.where(ink.any(1))[0], np.where(ink.any(0))[0]
    ink = ink[rows[0]:rows[-1] + 1, cols[0]:cols[-1] + 1]
    w, h = box[2] - box[0], box[3] - box[1]
    if abs(ink.shape[1] * px - w) > 20 or abs(ink.shape[0] * px - h) > 20:
        die(f"{png}: ink of {ink.shape[1] * px:.0f} x {ink.shape[0] * px:.0f} twips, expected {w} x {h}")
    n = round(OUTLINE / px)
    fat = np.zeros((ink.shape[0] + 2 * n, ink.shape[1] + 2 * n), bool)
    for dy in range(-n, n + 1):
        for dx in range(-n, n + 1):
            if dx * dx + dy * dy <= n * n:
                fat[n + dy:n + dy + ink.shape[0], n + dx:n + dx + ink.shape[1]] |= ink
    W, H = w + 2 * OUTLINE, h + 2 * OUTLINE

    def placed(text, x, y, wide, high):
        vw, vh = map(float, re.search(r'viewBox="0 0 (\S+) (\S+)"', text).groups())
        out = ""
        for e in ET.fromstring(text):
            shape = svgelements.Path(e.get("d")) * svgelements.Matrix(wide / vw, 0, 0, high / vh, x, y)
            shape.reify()
            out += f'<path fill="{e.get("fill")}" fill-rule="{e.get("fill-rule")}" d="{path_data(shape)}"/>'
        return out
    black = knot.svg(fat)[0].replace(f'fill="{COLOUR}"', 'fill="#000000"')
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">'
            + placed(black, 0, 0, W, H) + placed(svg_text, OUTLINE, OUTLINE, w, h) + "</svg>",
            (box[0] - OUTLINE, box[1] - OUTLINE, box[2] + OUTLINE, box[3] + OUTLINE))


def verify(old_xml, new_xml, ids, boxes, colours):
    """Only the nine frames' characters and the nine new shapes differ from Vel'dun's movie."""
    old, sp_old = parts(ET.parse(old_xml).getroot())
    new, sp_new = parts(ET.parse(new_xml).getroot())
    ours = {str(i) for i in ids}
    shapes = {t.get("shapeId"): t for t in new if t.get("shapeId") in ours}
    if set(shapes) != ours:
        die(f"new shapes {sorted(shapes)}, expected {sorted(ours)}")
    rest = [t for t in new if t.get("shapeId") not in ours]
    if len(rest) != len(old) or [a.get("spriteId") for a, b in zip(old, rest) if _values(a) != _values(b)] != [SPRITE]:
        die("something besides the Knotwork sprite changed")
    want = {str(IDS[label]): str(i) for label, i in zip(LABELS, ids)}
    if frames_of(sp_new) != [(name, want.get(name, c)) for name, c in frames_of(sp_old)]:
        die(f"frames after the build: {frames_of(sp_new)}")
    names = [name for name, _ in frames_of(sp_new)]
    if any(names[n - 1] != str(n) for n in IDS.values()):
        die("a label does not sit on the frame of its own number")
    rgb = {tuple(str(int(c[i:i + 2], 16)) for i in (1, 3, 5)) for c in colours}
    for sid, box in zip(ids, boxes):
        s = shapes[str(sid)]
        if {(c.get("red"), c.get("green"), c.get("blue")) for c in s.iter("color")} != rgb:
            die(f"shape {sid}: not {colours} only")
        got = knot.edge_box(s)
        if max(abs(a - b) for a, b in zip(got, box)) > 25:  # a curve's anchors can sit inside its box
            die(f"shape {sid}: edges span {got}, target box {box}")


def build(cfg, src, pin, out, pieces, colours, tmp):
    """src with pieces, [(SVG text, box)] in LABELS' order, on their frames, checked and written to out."""
    if not src.is_file():
        die(f"no {src}")
    pin_source(src, pin)
    tmp.mkdir()
    svgs, boxes = [], [box for _, box in pieces]
    for label, (text, _) in zip(LABELS, pieces):
        svgs.append(tmp / f"{label}.svg")
        svgs[-1].write_text(text, encoding="utf-8")
    ffdec(cfg, "-swf2xml", str(src), str(tmp / "a.xml"))
    ids = add_pieces(tmp / "a.xml", tmp / "b.xml", boxes)
    ffdec(cfg, "-xml2swf", str(tmp / "b.xml"), str(tmp / "b.swf"))
    ffdec(cfg, "-replace", str(tmp / "b.swf"), str(tmp / "c.swf"),
          *[a for sid, p in zip(ids, svgs) for a in (str(sid), str(p))])
    ffdec(cfg, "-swf2xml", str(tmp / "c.swf"), str(tmp / "check.xml"))
    verify(tmp / "a.xml", tmp / "check.xml", ids, boxes, colours)
    if (tmp / "c.swf").read_bytes()[:3] != src.read_bytes()[:3]:
        die("the compression changed")
    out.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(tmp / "c.swf", out)
    print(f"OK  {out.relative_to(REPO)} ({out.stat().st_size} bytes)")


def main():
    cfg = tools("modsDir", "modlistsRoot")
    knot.GREY = COLOUR
    table = quest_table()
    pieces = []
    for label in LABELS:
        if label in REDRAWN:
            pieces.append(redrawn(REPO / "nithog" / f"{REDRAWN[label]}.svg"))
        else:
            mask, box = left(label)
            pieces.append((knot.svg(mask)[0], box))
        print(f"    {IDS[label]} {label}: {sum(map(len, table[label]))} quests, box {pieces[-1][1]}")
    with tempfile.TemporaryDirectory(prefix="ekn-") as tmp:
        tmp = pathlib.Path(tmp)
        build(cfg, pathlib.Path(cfg["modsDir"]) / "Vel'dun UI Enderal - Quest Journal Knotwork" / "Interface" / "jelidity"
              / "knotwork.swf", PIN, SWF, pieces, {COLOUR}, tmp / "journal")
        ffdec(cfg, "-zoom", str(ZOOM), "-format", "sprite:png", "-selectid", SPRITE, "-export", "sprite",
              str(tmp / "png"), str(SWF))
        pngs = {int(p.stem): p for p in (tmp / "png").rglob("*.png")}
        build(cfg, pathlib.Path(cfg["modlistsRoot"]) / "Zenderal" / "mods" / "Vel'dun UI Enderal Default" / "Interface" / HUD,
              HUD_PIN, HUD_SWF, [outlined(pngs[IDS[label]], *piece) for label, piece in zip(LABELS, pieces)],
              {COLOUR, "#000000"}, tmp / "compass")
    print(f"OK  {INI.name}: {write_ini(INI, table)} quests")


if __name__ == "__main__":
    main()
