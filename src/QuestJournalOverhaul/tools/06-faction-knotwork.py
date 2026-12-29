"""Faction, main, side, misc, Guilds-header and bounty knotworks for the quest title (user, 2026-12-21): one endpiece each for
the Golden Sickle, the Rhalata, the Holy Order (the main questline), Calia, Jespar, the side quests and
the collection (misc) quests, and the Guilds header, added to QJO's knotwork_endpieces.swf as frames labelled GoldenSickle,
Rhalata, HolyOrder, Calia, Jespar, Enderal, EnderalMisc, Guilds, Bounty, Hourglass, HourglassBroken, Fellowship, DustPit, HolyOrderQuest and EnderalQuest (the main and side quests' own compact pieces, 2026-12-23; the wide HolyOrder and Enderal stay on the headers). 03 points each questline's quests, every
Main-section and Side-section quest and the misc quests at its label, the bounty quests at Bounty's frame (the menu calls
gotoAndStop(quest.type)); 02 points the Main, Companions, Side, Guilds, Bounties, Completed and Failed headers at theirs.

Art: art/knotwork-golden-sickle.png, -rhalata, -holy-order, -calia, -jespar, -enderal, -enderal-misc, -guilds, -bounty, -hourglass, -hourglass-broken, -fellowship, -dust-pit, -holy-order-quest and -enderal-quest.png,
generated with Artlist (Nano Banana 3) on 2026-12-21 from QJO's own endpieces and the emblems (Calia's face
mark; Jespar's two daggers; the Golden Sickle's sickle and wheat bound by the knot's cords, a few gold coins
spilling from it to the left (reworked 2026-12-22, on Calia's centre); Calia's mark with dark smoke pouring off it, her second soul (reworked 2026-12-22: the knot's
cords lace through a larger mark set closer to the bracket, the smoke half as long, after Skyrim's Daedric piece); Jespar's crossed daggers
bound by the knot's cords, which cross once more to the left and thin to a curl (reworked 2026-12-22; until then
they lay over split firewood trailing embers), the blades' crossing in line with the centre of Calia's mark; the Rhalata's emblem as SureAI draws it (an almond eye with a
triangular iris under a fan of spines, a fringe of rays below, hooked dripping wings) with branches
budding eyeballs to its left, as on the walls of the faction's last-mission temple, and the knot's ribbons turning
into bare branches on its right, one continuous branch behind the emblem (reworked 2026-12-22, on Calia's centre); the Enderal logo for side quests; for misc an open
book, loose knotwork strands running into its page edges from the right and its pages blowing away to the left (2026-12-22; the logo cut
through the orb until then); for Guilds a hanging swallowtail banner on a ribbon that starts as knotwork at the bracket (2026-12-29)
with a ring and dot, the orbit glyph of FS's MysticRune.png; for Bounty a coin purse stabbed through by a dagger, the cords tying its neck and crossing over purse and blade (reworked 2026-12-22, on Calia's centre); for Completed an hourglass between two streams of sand, for Failed the same one
shattered, its left stream snapped off short; for the Companions header two ravens face to face
around a heart, their wings spread to both sides, the right one growing out of knotwork (2026-12-29); for Blood and Dust, 2026-12-23, the barred gate of the Dust Pit,
cords laced through its bars and dust rolling out under it): ink on
white, a tapering tail at the left, the emblem, then Celtic knotwork ending in the square bracket
that every stock endpiece ends in.

The journal draws the same frame twice: small as the title knotwork and very large (alpha 10) as the
page background, so a bitmap would blur. This script traces each image to vector outlines (potrace,
the pure-Python `potracer` package) and imports them into placeholder shapes as SVG, filled with the
stock pieces' grey 0x999999.

Fit, measured on the stock shapes (1-13): every one ends at x = -2348 twips, and its bracket runs
y = 198..489. Each new piece is scaled so its bracket is that tall and sits there. Scaled that way the
art runs ~600-800 twips longer than the longest stock piece (2958 wide), so the thin tail at its left
(the given fraction of the width) is compressed horizontally, easing in, until the piece is MAX_W
(3300) wide; the emblem, the knot and the tail's tip are kept as drawn. Trimming the tail instead cut
off the sickle's hook and the Rhalata's flame tip.

Source: upstream/interface/resources/knotwork_endpieces.swf (QJO 1.3 as shipped).
Output: interface/resources/knotwork_endpieces.swf (build/manifest.json ships it instead of upstream's).
Run:  py -I src/QuestJournalOverhaul/tools/06-faction-knotwork.py
"""
import pathlib
import shutil
import sys
import tempfile
import xml.etree.ElementTree as ET

import numpy as np
import potrace
from PIL import Image

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))  # py -I drops the script dir
from emblems import BOUNTY_KNOTWORK, COMPANION_KNOTWORK, COMPLETED_KNOTWORK, FACTION_KNOTWORK, FAILED_KNOTWORK, GUILD_KNOTWORK, MAIN_KNOTWORK, MAIN_QUEST_KNOTWORK, MISC_KNOTWORK, SIDE_KNOTWORK, SIDE_QUEST_KNOTWORK  # noqa: E402
from swfpatch import HERE, MOD, REPO, die, ffdec, pin_source, tools  # noqa: E402

SRC = MOD / "upstream" / "interface" / "resources" / "knotwork_endpieces.swf"
OUT = MOD / "interface" / "resources" / "knotwork_endpieces.swf"
PIN = HERE / "knotwork_endpieces.upstream.sha256"
SPRITE = "17"            # KnotworkQuestTitleEndpieces
TEMPLATE_SHAPE = "8"     # the plain Misc endpiece, copied as the placeholder each SVG replaces
LAST_LABEL = "Factions"  # the sprite's 16th and last stock frame
RIGHT = -2348            # twips: where every stock endpiece ends
BRACKET = (198, 489)     # twips: the bracket's top and bottom in every stock endpiece
MAX_W = 3300             # twips: the longest stock piece is 2958 (frame 11); 3000 would squash a tail 4x
BRACKET_PX = 160         # the bracket's height in the bitmap that is traced
GREY = "#999999"

# label -> (art file, the fraction of the ink's width, from the left, that is thin tail[, scale]).
# (2026-12-21: every emblem now sits where the Holy Order eye does, ~5 bracket heights from the right edge;
# the Enderal side piece dropped its 0.8 scale, which would pull the orb off that line.)
# scale < 1 draws a piece whose bracket is small beside its emblem smaller than the stock bracket,
# centred on it, instead of crushing its tail: the Enderal side piece at full size is 2659 px against
# the 1814 that fit, which would squash the braid 3x
ART = {
    "GoldenSickle": ("knotwork-golden-sickle.png", 0.3),  # compact like Calia: nothing is compressed
    "Rhalata": ("knotwork-rhalata.png", 0.3),  # compact like Calia: nothing is compressed
    "HolyOrder": ("knotwork-holy-order.png", 0.35),
    "Calia": ("knotwork-calia.png", 0.3),  # a compact piece, under MAX_W: nothing is compressed
    "Jespar": ("knotwork-jespar.png", 0.3),  # compact like Calia: nothing is compressed
    "Enderal": ("knotwork-enderal.png", 0.45),
    "EnderalMisc": ("knotwork-enderal-misc.png", 0.48),  # 0.48: the flying pages, not the book; the art has the book drawn at 75%
    "Guilds": ("knotwork-guilds.png", 0.5),  # 0.5: the whole streamer
    "Bounty": ("knotwork-bounty.png", 0.3),  # compact like Calia: nothing is compressed
    "Hourglass": ("knotwork-hourglass.png", 0.5),  # 0.5: the whole left sand stream
    "HourglassBroken": ("knotwork-hourglass-broken.png", 0.3),
    "Fellowship": ("knotwork-fellowship.png", 0.45),  # 0.45: the tail feathers, not the wing
    "DustPit": ("knotwork-dust-pit.png", 0.3),  # compact like Calia: nothing is compressed
    "HolyOrderQuest": ("knotwork-holy-order-quest.png", 0.3),  # compact like Calia: nothing is compressed
    "EnderalQuest": ("knotwork-enderal-quest.png", 0.3),  # compact like Calia: nothing is compressed
}


def ink(path):
    """The art as a boolean ink mask cropped to the ink, and the bracket's top and bottom row."""
    a = np.asarray(Image.open(path).convert("L")) < 128
    ys, xs = np.where(a)
    a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    rows = np.where(a[:, int(a.shape[1] * 0.99):].any(axis=1))[0]
    # 0.75: the Bounty purse sits inside the knot's band, so its bracket spans 0.68 of the piece
    if not 0.25 < (rows[-1] - rows[0]) / a.shape[0] < 0.75:
        die(f"{path.name}: the rightmost ink is not a bracket (rows {rows[0]}..{rows[-1]} of {a.shape[0]})")
    return a, rows[0], rows[-1]


def fitted(path, tail, scale=1.0):
    """The mask resampled so its bracket is BRACKET_PX * scale tall, with the tail compressed to fit
    MAX_W; returns (mask, twips per pixel, the row that sits on the stock bracket's top)."""
    a, top, bot = ink(path)
    s = BRACKET_PX * scale / (bot - top + 1)
    a = np.asarray(Image.fromarray(a.astype(np.uint8) * 255).resize(
        (round(a.shape[1] * s), round(a.shape[0] * s)), Image.LANCZOS)) >= 128
    top = round(top * s - (1 - scale) * BRACKET_PX / 2)  # a smaller bracket is centred on the stock one
    k = (BRACKET[1] - BRACKET[0]) / BRACKET_PX  # twips per pixel
    w = a.shape[1]
    want = int(MAX_W / k)
    if w > want:
        # output column -> source column: 1:1 right of the tail, compressed by f inside it, with a
        # smooth (cosine) ease between them over the tail's right half
        t0 = tail * w
        need = w - want
        # the tail [0, t0] must lose `need` px; its scale runs f at the tip to 1 at t0, eased over
        # [t0/2, t0]: width kept = t0/2*f + t0/2*(1+f)/2
        f = (t0 - need - t0 / 4) / (3 * t0 / 4)
        if not 0.3 < f <= 1:
            die(f"{path.name}: compressing the tail to fit needs factor {f:.2f}")
        x = np.arange(w + 1, dtype=np.float64)
        ease = np.clip((x - t0 / 2) / (t0 / 2), 0, 1)
        scale = np.where(x >= t0, 1.0, f + (1 - f) * (1 - np.cos(np.pi * ease)) / 2)
        out_x = np.concatenate([[0], np.cumsum(scale[:-1])])  # source col -> output position
        n_out = int(np.ceil(out_x[-1]))
        src = np.interp(np.arange(n_out) + 0.5, out_x, x)
        a = a[:, np.clip(src.astype(int), 0, w - 1)]
    return a, k, top


def svg(mask):
    """Trace the mask to one SVG path (even-odd fill), coordinates in mask pixels."""
    bm = potrace.Bitmap(~mask)  # potracer traces the DARK pixels, i.e. False
    path = bm.trace(turdsize=8, alphamax=1.0, opticurve=True, opttolerance=0.2)
    d = []
    for c in path:
        p = c.start_point
        d.append(f"M{p.x:.2f},{p.y:.2f}")
        for seg in c.segments:
            if seg.is_corner:
                d.append(f"L{seg.c.x:.2f},{seg.c.y:.2f}L{seg.end_point.x:.2f},{seg.end_point.y:.2f}")
            else:
                d.append(f"C{seg.c1.x:.2f},{seg.c1.y:.2f} {seg.c2.x:.2f},{seg.c2.y:.2f} "
                         f"{seg.end_point.x:.2f},{seg.end_point.y:.2f}")
        d.append("Z")
    h, w = mask.shape
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">'
            f'<path fill="{GREY}" fill-rule="evenodd" d="{"".join(d)}"/></svg>'), len(path)


def _sbits(*vals):
    return max(abs(int(v)) for v in vals).bit_length() + 1


def placeholders_and_frames(xml_in, xml_out, labels, targets):
    """One placeholder shape per label, its bounds already the target box (FFDec fits an imported SVG
    into the bounds of the shape it replaces), and the labelled frames that place them."""
    tree = ET.parse(xml_in)
    top = tree.getroot().find("tags")
    tags = list(top)
    used = [int(v) for t in tree.getroot().iter("item") for k in ("shapeId", "spriteId", "characterId", "characterID")
            for v in [t.get(k)] if v and v.isdigit()]
    first = max(used) + 1
    tpl = [t for t in tags if t.get("type") == "DefineShapeTag" and t.get("shapeId") == TEMPLATE_SHAPE]
    sprite = [t for t in tags if t.get("type") == "DefineSpriteTag" and t.get("spriteId") == SPRITE]
    if len(tpl) != 1 or len(sprite) != 1:
        die("knotwork_endpieces.swf: template shape or the endpiece sprite not found")
    sprite = sprite[0]
    sub = sprite.find("subTags")
    have = [x.get("name") for x in sub if x.get("type") == "FrameLabelTag"]
    if len(have) != 16 or have[-1] != LAST_LABEL or set(labels) & set(have):
        die(f"the endpiece sprite's frames changed: {have}")
    at = tags.index(sprite)
    ids = []
    for n, box in enumerate(targets):
        shape = ET.fromstring(ET.tostring(tpl[0]))
        shape.set("shapeId", str(first + n))
        b = shape.find("shapeBounds")
        for key, v in zip(("Xmin", "Ymin", "Xmax", "Ymax"), box):
            b.set(key, str(v))
        b.set("nbits", str(_sbits(*box)))
        top.insert(at + n, shape)
        ids.append(first + n)
    end = [x for x in sub if x.get("type") == "EndTag"]
    for x in end:
        sub.remove(x)
    for label, sid in zip(labels, ids):
        # the stock frames replace depth 1 by placing a new character on it; do the same
        sub.append(ET.fromstring('<item type="RemoveObject2Tag" depth="1" forceWriteAsLong="false"/>'))
        sub.append(ET.fromstring(f'<item type="FrameLabelTag" forceWriteAsLong="false" name="{label}" namedAnchor="false"/>'))
        sub.append(ET.fromstring(
            f'<item type="PlaceObject2Tag" characterId="{sid}" depth="1" forceWriteAsLong="false" '
            'placeFlagHasCharacter="true" placeFlagHasClipActions="false" placeFlagHasClipDepth="false" '
            'placeFlagHasColorTransform="false" placeFlagHasMatrix="true" placeFlagHasName="false" '
            'placeFlagHasRatio="false" placeFlagMove="false">'
            '<matrix type="MATRIX" hasRotate="false" hasScale="false" nRotateBits="0" nScaleBits="0" '
            'nTranslateBits="0" translateX="0" translateY="0"/></item>'))
        sub.append(ET.fromstring('<item type="ShowFrameTag" forceWriteAsLong="false"/>'))
    for x in end:
        sub.append(x)
    sprite.set("frameCount", str(int(sprite.get("frameCount")) + len(labels)))
    tree.write(xml_out, encoding="utf-8", xml_declaration=True)
    return ids


def edge_box(shape):
    """The box of a shape's edge anchor points, walked from its records (twips)."""
    x = y = 0
    xs, ys = [], []
    for r in shape.find("shapes").find("shapeRecords"):
        t = r.get("type")
        if t == "StyleChangeRecord" and r.get("stateMoveTo") == "true":
            x, y = int(r.get("moveDeltaX")), int(r.get("moveDeltaY"))
        elif t == "StraightEdgeRecord":
            if r.get("generalLineFlag") == "true" or r.get("vertLineFlag") == "false":
                x += int(r.get("deltaX", 0))
            if r.get("generalLineFlag") == "true" or r.get("vertLineFlag") == "true":
                y += int(r.get("deltaY", 0))
        elif t == "CurvedEdgeRecord":
            x += int(r.get("controlDeltaX")) + int(r.get("anchorDeltaX"))
            y += int(r.get("controlDeltaY")) + int(r.get("anchorDeltaY"))
        else:
            continue
        xs.append(x)
        ys.append(y)
    return min(xs), min(ys), max(xs), max(ys)


def main():
    cfg = tools()
    pin_source(SRC, PIN)
    labels = list(ART)
    knots = sorted(list(FACTION_KNOTWORK.values()) + [MAIN_KNOTWORK, SIDE_KNOTWORK, MISC_KNOTWORK, GUILD_KNOTWORK, BOUNTY_KNOTWORK,
                                                     COMPLETED_KNOTWORK, FAILED_KNOTWORK, COMPANION_KNOTWORK, MAIN_QUEST_KNOTWORK, SIDE_QUEST_KNOTWORK])
    if labels != [label for _, label in knots]:
        die(f"ART labels {labels} do not match the knotworks in emblems.py")
    with tempfile.TemporaryDirectory(prefix="qjo-knot-") as tmp:
        tmp = pathlib.Path(tmp)
        svgs, targets = [], []
        for label, (name, tail, *scale) in ART.items():
            art = MOD / "art" / name
            if not art.is_file():
                die(f"no {art.relative_to(REPO)}")
            mask, k, top = fitted(art, tail, *scale)
            text, n = svg(mask)
            p = tmp / f"{label}.svg"
            p.write_text(text, encoding="utf-8")
            svgs.append(p)
            h, w = mask.shape
            y0 = BRACKET[0] - top * k
            targets.append(tuple(round(v) for v in (RIGHT - w * k, y0, RIGHT, y0 + h * k)))
            print(f"    {label}: {n} outlines, {w * k:.0f} x {h * k:.0f} twips")
        ffdec(cfg, "-swf2xml", str(SRC), str(tmp / "a.xml"))
        ids = placeholders_and_frames(tmp / "a.xml", tmp / "b.xml", labels, targets)
        ffdec(cfg, "-xml2swf", str(tmp / "b.xml"), str(tmp / "b.swf"))
        args = []
        for sid, p in zip(ids, svgs):
            args += [str(sid), str(p)]
        ffdec(cfg, "-replace", str(tmp / "b.swf"), str(tmp / "d.swf"), *args)

        # verify: the stock labels then ours, each new shape filled grey and placed on its box, every
        # stock shape untouched, no bitmap anywhere, the compression kept
        ffdec(cfg, "-swf2xml", str(tmp / "d.swf"), str(tmp / "check.xml"))
        numbers = [n for n, _ in knots]
        if numbers != list(range(17, 17 + len(labels))):
            die(f"emblems knotwork frame numbers {numbers} are not the frames after the stock 16")
        ffdec(cfg, "-swf2xml", str(SRC), str(tmp / "stock.xml"))
        root = ET.parse(tmp / "check.xml").getroot()
        stock = ET.parse(tmp / "stock.xml").getroot()

        def sprite_labels(r):
            return [x.get("name") for t in r.find("tags") if t.get("type") == "DefineSpriteTag"
                    and t.get("spriteId") == SPRITE for x in t.find("subTags") if x.get("type") == "FrameLabelTag"]
        if sprite_labels(root) != sprite_labels(stock) + labels:
            die(f"endpiece labels after build: {sprite_labels(root)}")
        if any(t.get("type", "").startswith("DefineBits") for t in root.find("tags")):
            die("a bitmap got into the knotwork movie")
        shapes = {t.get("shapeId"): t for t in root.find("tags") if t.get("type", "").startswith("DefineShape")}
        old = {t.get("shapeId"): ET.tostring(t) for t in stock.find("tags") if t.get("type", "").startswith("DefineShape")}
        for sid, xml in old.items():
            if ET.tostring(shapes[sid]) != xml:
                die(f"stock shape {sid} changed")
        for sid in ids:
            cols = {(c.get("red"), c.get("green"), c.get("blue")) for c in shapes[str(sid)].iter("color")}
            if cols != {("153", "153", "153")}:
                die(f"shape {sid}: fill colours {cols}, expected the stock grey only")
            n = sum(1 for r in shapes[str(sid)].iter("item") if r.get("type") in ("CurvedEdgeRecord", "StraightEdgeRecord"))
            if n < 200:
                die(f"shape {sid}: only {n} edges: the SVG did not import")
        for sid, box in zip(ids, targets):
            got = edge_box(shapes[str(sid)])
            if max(abs(a - b) for a, b in zip(got, box)) > 25:  # a curve's anchors can sit inside its box
                die(f"shape {sid}: edges span {got}, target box {box}")
        built = (tmp / "d.swf").read_bytes()
        if built[:3] != SRC.read_bytes()[:3]:
            die(f"compression changed ({built[:3]} vs {SRC.read_bytes()[:3]})")
        OUT.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(tmp / "d.swf", OUT)
    print(f"OK  {OUT.relative_to(REPO)}  ({OUT.stat().st_size} bytes); frames {labels} -> shapes {ids}")


if __name__ == "__main__":
    main()
