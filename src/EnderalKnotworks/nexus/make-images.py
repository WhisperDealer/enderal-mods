"""The Nexus page images: cover.png (1920x1080), header.png (1300x372) and one 800x400 tile per knotwork
(tiles/, for the grid in the description), drawn from the shipped knotwork art.

Run: py -I src/EnderalKnotworks/nexus/make-images.py
The header carries no title, because the mod page writes the mod's name over it.
"""
import pathlib

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = pathlib.Path(__file__).resolve().parent
QJO = HERE.parents[1] / "QuestJournalOverhaul" / "art"
S = 2  # supersampling
ART = {k: QJO / f"knotwork-{v}.png" for k, v in {
    "main": "holy-order-quest", "side": "enderal-quest", "sickle": "golden-sickle", "rhalata": "rhalata",
    "calia": "calia", "jespar": "jespar", "bounty": "bounty", "pit": "dust-pit"}.items()}
ART["book"] = HERE.parent / "art" / "knotwork-enderal-misc-quest.png"
BRACKET = 300  # px between a bracket's top and bottom in the art
BONE, GOLD = (236, 226, 204), (201, 164, 98)


def piece(name, scale, flip=False):
    """(alpha mask cut to its ink, the bracket's middle row in it). All art shares one canvas scale."""
    a = 255 - np.asarray(Image.open(ART[name]).convert("L")).astype(int)
    a = np.where(a < 40, 0, a).astype(np.uint8)
    ys, xs = np.nonzero(a > 128)
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    col = np.nonzero(a[:, x1 - 12] > 128)[0]
    mid = (col.min() + col.max()) / 2 - y0
    m = Image.fromarray(a[y0:y1, x0:x1])
    m = m.resize((round(m.width * scale * S), round(m.height * scale * S)), Image.LANCZOS)
    return (m.transpose(Image.FLIP_LEFT_RIGHT) if flip else m), mid * scale * S


def noise(rng, w, h, cell):
    n = Image.fromarray(rng.integers(0, 256, (h // cell + 3, w // cell + 3), dtype=np.uint8))
    return np.asarray(n.resize((w, h), Image.BICUBIC)).astype(float) / 255 - 0.5


def backdrop(w, h, cy):
    """Dark weathered leather with a warm light behind the middle."""
    w, h, rng = w * S, h * S, np.random.default_rng(7)
    y, x = np.mgrid[0:h, 0:w]
    d = np.hypot((x / w - 0.5) / 0.62, (y / h - cy) / 0.75)
    light = np.clip(1 - d, 0, 1) ** 1.3
    tex = sum(noise(rng, w, h, c * S) * g for c, g in ((220, .5), (70, .35), (18, .2), (5, .12), (1, .1)))
    v = (0.35 + light) * (1 + 0.55 * tex)
    return Image.fromarray(np.clip(v[..., None] * np.array([50, 39, 31]) + [7, 7, 9], 0, 255).astype(np.uint8))


def ink(img, mask, xy, colour):
    """Paint a mask with a soft shadow and a faint glow, shaded light to dark from top to bottom."""
    layer = Image.new("L", img.size)
    layer.paste(mask, (round(xy[0]), round(xy[1])))
    img.paste((0, 0, 0), (0, 0), layer.filter(ImageFilter.GaussianBlur(7 * S)).point(lambda v: min(255, int(v * .9))))
    img.paste(GOLD, (0, 0), layer.filter(ImageFilter.GaussianBlur(14 * S)).point(lambda v: int(v * .16)))
    t = np.linspace(1.06, 0.74, mask.height)[:, None, None]
    grad = np.clip(np.broadcast_to(np.array(colour) * t, (mask.height, mask.width, 3)), 0, 255).astype(np.uint8)
    img.paste(Image.fromarray(grad), (round(xy[0]), round(xy[1])), mask)


def place(img, name, scale, bracket_x, y, flip=False, colour=BONE):
    """Bracket's outer edge at bracket_x, its middle at y; flip draws the right-hand end of a title."""
    m, mid = piece(name, scale, flip)
    ink(img, m, (bracket_x * S - (0 if flip else m.width), y * S - mid), colour)


def text(img, s, cx, y, size, colour, weight=500, track=0.0):
    f = ImageFont.truetype(str(HERE / "fonts" / "Cinzel.ttf"), size * S)
    f.set_variation_by_axes([weight])
    gap = track * size * S
    w = sum(f.getlength(c) + gap for c in s) - gap
    m = Image.new("L", (round(w) + 8 * S, size * 2 * S))
    d, x = ImageDraw.Draw(m), 4 * S
    for c in s:
        d.text((x, size * S), c, font=f, fill=255, anchor="lm")
        x += f.getlength(c) + gap
    ink(img, m, (cx * S - m.width / 2, (y - size) * S), colour)


def save(img, name):
    img = img.resize((img.width // S, img.height // S), Image.LANCZOS)
    img.save(HERE / name, optimize=True)
    print(HERE / name, img.size)


def cover():
    img = backdrop(1920, 1080, 0.3)
    text(img, "ENDERAL", 960, 172, 104, BONE, 600, .1)
    text(img, "KNOTWORKS", 960, 286, 72, GOLD, 500, .13)
    place(img, "main", .25, 610, 222, colour=GOLD)
    place(img, "main", .25, 1310, 222, True, colour=GOLD)
    rows = [("side", "Side Quests", "Collections", "book"), ("calia", "Calia", "Jespar", "jespar"),
            ("rhalata", "The Rhalâta", "Golden Sickle", "sickle"), ("pit", "Dust Pit", "Bounties", "bounty")]
    for i, (a, la, lb, b) in enumerate(rows):
        y = 468 + i * 164
        place(img, a, .18, 655, y)
        place(img, b, .18, 1265, y, True)
        text(img, la, 812, y, 34, BONE)
        text(img, lb, 1108, y, 34, BONE)
    save(img, "cover.png")


def tiles():
    """Each piece alone, all at one scale, centred on its ink."""
    (HERE / "tiles").mkdir(exist_ok=True)
    names = ["main", "side", "calia", "jespar", "rhalata", "sickle", "pit", "bounty", "book"]
    for n, name in enumerate(names, 1):
        img = backdrop(800, 400, 0.5)
        m, _ = piece(name, .31)
        ink(img, m, ((img.width - m.width) / 2, (img.height - m.height) / 2), GOLD if name == "main" else BONE)
        save(img, f"tiles/knotwork-{n}-{name}.png")


def header():
    img = backdrop(1300, 372, 0.5)
    rows = [("calia", "side", "jespar"), ("rhalata", "main", "sickle"), ("pit", "book", "bounty")]
    for i, (a, mid, b) in enumerate(rows):
        y = 68 + i * 118
        place(img, a, .132, 405, y)
        place(img, b, .132, 895, y, True)
        width = piece(mid, .132)[0].width / S
        place(img, mid, .132, 650 + width / 2, y, colour=GOLD if mid == "main" else BONE)
    save(img, "header.png")


if __name__ == "__main__":
    cover()
    header()
    tiles()
