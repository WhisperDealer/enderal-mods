"""Difficulty emblems for the quest banner: five chess shields (user, 2026-12-23), one per
difficulty mark: SureAI's (*) to (****), and (*****) for other mods' quests; shown by 02's QJO_ShowDifficulty in the big location icon that
Enderal quests left empty (they carry no location).

Art: art/difficulty-chess-sheet.png, generated with Artlist (Nano Banana 3) on 2026-12-23 in the
style of QJO's hold icons: flat pale-grey shield, black emblem, dark outline. Left to right a pawn, a
rook, a knight and a queen, the pieces SureAI's wiki marks main-quest progress with, under the
torn arc of the Enderal logo. The stone and the arc are less broken the harder the quest. Finished by
hand: the pawn's arc is the queen's cut into six fragments, the rook's base was cracked, and the cracks
were widened to survive at in-game size. art/difficulty-chess-king.png is the fifth, for (*****), which no
Enderal quest uses: a king, whole and flawless, under the same arc mended.
They replaced four fire shields (2026-12-21: candle, torch, blaze, inferno; in git history).

This script crops the shields off the two files, keys out the flat charcoal background, and adds
them to QJO's location_icons.swf as bitmap shapes on new frames of its LocationHolder sprite
(the one the menu imports as LocationIconLarge_mc), labelled difficulty1 to difficulty5, plus
difficulty0: the pawn shield with the pawn painted out, for a quest SureAI never marked. They are
sized like Bethesda's hold shields (42 px tall at scale 100, bottom on the same line, centred), so the
menu's own 250% scale applies to them unchanged.

Source: upstream/interface/resources/location_icons.swf (QJO 1.3 as shipped).
Output: interface/resources/location_icons.swf (build/manifest.json ships it instead of upstream's).
Run:  py -I src/QuestJournalOverhaul/tools/05-difficulty-icons.py
"""
import pathlib
import shutil
import sys
import tempfile
import xml.etree.ElementTree as ET

import numpy as np
from PIL import Image

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))  # py -I drops the script dir
from swfpatch import HERE, MOD, REPO, die, ffdec, pin_source, tools  # noqa: E402

SHEET = MOD / "art" / "difficulty-chess-sheet.png"
KING = MOD / "art" / "difficulty-chess-king.png"
ART = ((SHEET, 4), (KING, 1))    # each file and the shields on it, left to right, easiest first
SRC = MOD / "upstream" / "interface" / "resources" / "location_icons.swf"
OUT = MOD / "interface" / "resources" / "location_icons.swf"
PIN = HERE / "location_icons.upstream.sha256"
HOLDER = "43"            # LocationHolder: one labelled frame per hold, three states each
TEMPLATE_SHAPE = "13"    # whiterunHold's shield, copied as the placeholder each bitmap replaces
TIERS = 5                # the frames are difficulty0 (blank) to difficulty5
FRAMES = TIERS + 1
SHIELD_H = 840           # twips: a hold shield runs y -418..422 (shapes 16-39)
SHIELD_BOTTOM = 422
BITMAP_H = 320           # px of the plain shields' height in the bitmap: ~3x what 250% scale draws at 1080p
BG_TOL = 20              # how far (0-255, per channel) a pixel may sit from the background and still be it


def crop_shields(path, count):
    """The shields on one file as RGBA images, left to right."""
    rgb = np.asarray(Image.open(path).convert("RGB")).astype(np.int16)
    bg = np.median(rgb[:20].reshape(-1, 3), axis=0)
    dist = np.abs(rgb - bg).max(axis=2)
    cols = np.where((dist > BG_TOL).any(axis=0))[0]
    runs = np.split(cols, np.where(np.diff(cols) > 5)[0] + 1)
    if len(runs) != count:
        die(f"{path.name}: found {len(runs)} shields, expected {count}")
    out = []
    for r in runs:
        x0, x1 = r[0] - 4, r[-1] + 5
        rows = np.where((dist[:, x0:x1] > BG_TOL).any(axis=1))[0]
        y0, y1 = rows[0] - 4, rows[-1] + 5
        d = dist[y0:y1, x0:x1]
        # background = near-background pixels reachable from the crop's border (a flood fill by
        # repeated dilation), so a dark pixel INSIDE a shield is never keyed out
        cand = d <= BG_TOL
        bgm = np.zeros_like(cand)
        bgm[0, :], bgm[-1, :], bgm[:, 0], bgm[:, -1] = cand[0, :], cand[-1, :], cand[:, 0], cand[:, -1]
        while True:
            g = bgm.copy()
            g[1:, :] |= bgm[:-1, :]
            g[:-1, :] |= bgm[1:, :]
            g[:, 1:] |= bgm[:, :-1]
            g[:, :-1] |= bgm[:, 1:]
            g &= cand
            if (g == bgm).all():
                break
            bgm = g
        # the background is wholly transparent: a ramp over it (tried first) left its JPEG-like noise
        # as a faint dark box around every shield. The shield's edge is black against charcoal, so the
        # hard cut is softened by the 1/3 downscale below.
        alpha = np.where(bgm, 0.0, 1.0)
        px = rgb[y0:y1, x0:x1].astype(np.float64)
        px[bgm] = 0
        rgba = np.dstack([px, alpha * 255]).round().astype(np.uint8)
        out.append(Image.fromarray(rgba, "RGBA"))
    return out


def shields():
    """The blank shield and the five tiers' at one common scale, and a shield's height in sheet pixels."""
    out = [im for path, count in ART for im in crop_shields(path, count)]
    if len(out) != TIERS:
        die(f"{len(out)} shields for {TIERS} tiers")
    plain = out[0].height
    if any(abs(im.height - plain) > 6 for im in out):
        die("the shields differ in height: the sheet's layout changed")
    return [blank(out[0])] + out, plain


def _grow(m):
    n = m.copy()
    n[1:, :] |= m[:-1, :]
    n[:-1, :] |= m[1:, :]
    n[:, 1:] |= m[:, :-1]
    n[:, :-1] |= m[:, 1:]
    return n


def _flood(seed, allowed):
    m = seed & allowed
    while True:
        n = _grow(m) & allowed
        if (n == m).all():
            return m
        m = n


def blank(im):
    """The pawn shield with its pawn painted out in the shield's own face grey: the shield a quest
    with no difficulty mark shows (user, 2026-12-21), so it matches the others exactly."""
    a = np.asarray(im).astype(np.int16)
    h, w = a.shape[:2]
    grey = (a[..., :3].mean(axis=2) > 150) & (a[..., 3] > 0)
    seed = np.zeros_like(grey)
    seed[h * 4 // 5, w // 2] = True  # the face, below the pawn
    if not grey[h * 4 // 5, w // 2]:
        die("blank shield: no face grey below the pawn")
    face = _flood(seed, grey)
    border = np.zeros_like(grey)
    border[0, :] = border[-1, :] = border[:, 0] = border[:, -1] = True
    emblem = ~face & ~_flood(border, ~face)  # whatever the face encloses
    if not 5000 < emblem.sum() < 60000:
        die(f"blank shield: the pawn is {emblem.sum()} px, not a pawn")
    for _ in range(6):  # take its antialiased edge too
        emblem = _grow(emblem)
    colour = np.median(a[face][:, :3], axis=0)
    a[emblem, :3] = colour
    a[emblem, 3] = 255
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def scaled(images, plain):
    k = BITMAP_H / plain
    return [im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS) for im in images]


def placeholders_and_frames(xml_in, xml_out):
    """Add one placeholder shape per tier and the labelled frames that place them."""
    tree = ET.parse(xml_in)
    top = tree.getroot().find("tags")
    tags = list(top)
    used = [int(v) for t in tree.getroot().iter("item") for k in ("shapeId", "spriteId", "characterId", "characterID")
            for v in [t.get(k)] if v and v.isdigit()]
    first = max(used) + 1
    tpl = [t for t in tags if t.get("type") == "DefineShapeTag" and t.get("shapeId") == TEMPLATE_SHAPE]
    holder = [t for t in tags if t.get("type") == "DefineSpriteTag" and t.get("spriteId") == HOLDER]
    if len(tpl) != 1 or len(holder) != 1:
        die("location_icons.swf: template shape or LocationHolder not found")
    holder = holder[0]
    sub = holder.find("subTags")
    labels = [x.get("name") for x in sub if x.get("type") == "FrameLabelTag"]
    if labels[-1] != "realmOblivionComplete" or any(lb.startswith("difficulty") for lb in labels):
        die(f"LocationHolder's frames changed (last label {labels[-1]!r})")
    at = tags.index(holder)
    ids = []
    for n in range(FRAMES):
        shape = ET.fromstring(ET.tostring(tpl[0]))
        shape.set("shapeId", str(first + n))
        top.insert(at + n, shape)
        ids.append(first + n)
    end = [x for x in sub if x.get("type") == "EndTag"]
    for x in end:
        sub.remove(x)
    for n, sid in enumerate(ids):
        if n > 0:
            sub.append(ET.fromstring('<item type="RemoveObject2Tag" depth="1" forceWriteAsLong="false"/>'))
        sub.append(ET.fromstring(f'<item type="FrameLabelTag" forceWriteAsLong="false" name="difficulty{n}" namedAnchor="false"/>'))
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
    holder.set("frameCount", str(int(holder.get("frameCount")) + FRAMES))
    tree.write(xml_out, encoding="utf-8", xml_declaration=True)
    return ids


def _holder_places(root, ids):
    sub = [t for t in root.find("tags") if t.get("type") == "DefineSpriteTag" and t.get("spriteId") == HOLDER][0].find("subTags")
    return {x.get("characterId"): x for x in sub if x.get("type", "").startswith("PlaceObject")
            and x.get("characterId") in {str(i) for i in ids}}


def _sbits(*vals):
    """Bits a signed SWF field needs to hold every value."""
    return max(abs(int(v)) for v in vals).bit_length() + 1


def place(xml_in, xml_out, ids, images):
    """FFDec's -replace stretches the bitmap over the placeholder's box. Redraw each shape as a
    rectangle the bitmap's own aspect, scaled like the hold shields (a plain shield = SHIELD_H tall),
    bottom on their bottom line and centred, with the bitmap filling it 1:1."""
    tree = ET.parse(xml_in)
    shapes = {t.get("shapeId"): t for t in tree.getroot().find("tags") if t.get("type", "").startswith("DefineShape")}
    k = SHIELD_H / BITMAP_H  # twips per bitmap pixel
    for sid, im in zip(ids, images):
        s = shapes[str(sid)]
        fills = [f for f in s.iter("item") if f.get("type") == "FILLSTYLE" and f.get("bitmapId")]
        if len(fills) != 1:
            die(f"shape {sid}: {len(fills)} bitmap fills after -replace, expected 1")
        w, h = round(im.width * k), round(im.height * k)
        x0, y0 = -(w // 2), SHIELD_BOTTOM - h
        b = s.find("shapeBounds")
        for key, v in (("Xmin", x0), ("Xmax", x0 + w), ("Ymin", y0), ("Ymax", SHIELD_BOTTOM)):
            b.set(key, str(v))
        b.set("nbits", str(_sbits(x0, x0 + w, y0, SHIELD_BOTTOM)))
        m = fills[0].find("bitmapMatrix")
        m.set("scaleX", repr(k))
        m.set("scaleY", repr(k))
        m.set("translateX", str(x0))
        m.set("translateY", str(y0))
        m.set("nScaleBits", "20")
        m.set("nTranslateBits", str(_sbits(x0, y0)))
        recs = s.find("shapes").find("shapeRecords")
        edges = [r for r in recs if r.get("type") == "StraightEdgeRecord"]
        move = [r for r in recs if r.get("type") == "StyleChangeRecord"]
        if len(edges) != 4 or len(move) != 1:
            die(f"shape {sid}: not the rectangle -replace draws")
        move[0].set("moveDeltaX", str(x0))
        move[0].set("moveDeltaY", str(y0))
        move[0].set("moveBits", str(_sbits(x0, y0)))
        for r, (dx, dy) in zip(edges, ((w, None), (None, h), (-w, None), (None, -h))):
            if dx is not None:
                r.set("deltaX", str(dx))
            else:
                r.set("deltaY", str(dy))
            r.set("numBits", str(_sbits(w, h) - 2))
    tree.write(xml_out, encoding="utf-8", xml_declaration=True)


def main():
    cfg = tools()
    for path, _ in ART:
        if not path.is_file():
            die(f"no {path.relative_to(REPO)}")
    pin_source(SRC, PIN)
    images = scaled(*shields())
    with tempfile.TemporaryDirectory(prefix="qjo-icons-") as tmp:
        tmp = pathlib.Path(tmp)
        ffdec(cfg, "-swf2xml", str(SRC), str(tmp / "a.xml"))
        ids = placeholders_and_frames(tmp / "a.xml", tmp / "b.xml")
        ffdec(cfg, "-xml2swf", str(tmp / "b.xml"), str(tmp / "b.swf"))
        args = []
        for sid, im in zip(ids, images):
            png = tmp / f"difficulty{sid}.png"
            im.save(png)
            args += [str(sid), str(png), "lossless2"]
        ffdec(cfg, "-replace", str(tmp / "b.swf"), str(tmp / "c.swf"), *args)
        ffdec(cfg, "-swf2xml", str(tmp / "c.swf"), str(tmp / "c.xml"))
        place(tmp / "c.xml", tmp / "d.xml", ids, images)
        ffdec(cfg, "-xml2swf", str(tmp / "d.xml"), str(tmp / "d.swf"))

        # verify: the labels, each placing a bitmap-filled shape scaled to the shield size,
        # every stock frame untouched, and the compression kept
        ffdec(cfg, "-swf2xml", str(tmp / "d.swf"), str(tmp / "check.xml"))
        ffdec(cfg, "-swf2xml", str(SRC), str(tmp / "stock.xml"))
        root = ET.parse(tmp / "check.xml").getroot()
        stock = ET.parse(tmp / "stock.xml").getroot()

        def labels(r):
            return [x.get("name") for t in r.find("tags") if t.get("type") == "DefineSpriteTag"
                    and t.get("spriteId") == HOLDER for x in t.find("subTags") if x.get("type") == "FrameLabelTag"]
        if labels(root) != labels(stock) + [f"difficulty{n}" for n in range(FRAMES)]:
            die(f"LocationHolder labels after build: {labels(root)[-6:]}")
        shapes = {t.get("shapeId"): t for t in root.find("tags") if t.get("type", "").startswith("DefineShape")}
        bitmaps = {t.get("characterID") for t in root.find("tags") if t.get("type") == "DefineBitsLossless2Tag"}
        if len(bitmaps) != FRAMES:
            die(f"{len(bitmaps)} lossless bitmaps after build, expected {FRAMES}")
        for sid in ids:
            fills = [f for f in shapes[str(sid)].iter("item") if f.get("bitmapId") in bitmaps]
            if not fills:
                die(f"shape {sid} has no bitmap fill")
        for sid, im in zip(ids, images):
            b = shapes[str(sid)].find("shapeBounds")
            h = int(b.get("Ymax")) - int(b.get("Ymin"))
            if int(b.get("Ymax")) != SHIELD_BOTTOM or abs(h - im.height * SHIELD_H / BITMAP_H) > 2:
                die(f"shape {sid}: bounds {b.attrib} after build")
        if len(_holder_places(root, ids)) != FRAMES:
            die("LocationHolder does not place every difficulty shape")
        built = (tmp / "d.swf").read_bytes()
        if built[:3] != SRC.read_bytes()[:3]:
            die(f"compression changed ({built[:3]} vs {SRC.read_bytes()[:3]})")
        OUT.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(tmp / "d.swf", OUT)
    print(f"OK  {OUT.relative_to(REPO)}  ({OUT.stat().st_size} bytes); frames difficulty0-{TIERS} -> shapes {ids}")


if __name__ == "__main__":
    main()
