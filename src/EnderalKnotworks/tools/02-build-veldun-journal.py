r"""The same knotworks on Vel'dun UI Enderal's quest_journal.swf (Nexus Enderal SE 1098, version 1.7).

Vel'dun left-aligns the quest title and draws one plain ornament to its left, the same for every quest.
Its author's optional patch for Jelidity's Knotwork puts an emblem there instead, and this follows that
patch's look: the LEFT piece only, in Vel'dun's parchment colour, ending just before the title. None of
Jelidity's art is used. A quest another mod adds keeps Vel'dun's plain ornament.

The space runs from the description's left edge (page x 5776) to the title (8400), less a small gap.
Every piece is drawn at the SCALE that fits the longest one there, about the stock bracket's middle (the
title's own centre line), so they share one stroke weight and one bracket size.

Source: <modsDir>/Vel'dun UI Enderal/Interface/quest_journal.swf, as installed.
Output: src/EnderalKnotworks/veldun/interface/quest_journal.swf (gitignored: it contains Vel'dun's own
        journal, and goes to Nithog, its author, to ship; never commit or release it here)
Run:    py -I src/EnderalKnotworks/tools/02-build-veldun-journal.py
Needs tools.json keys ffdec and modsDir, and reference/base/.
"""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))  # py -I drops the script dir
from knotworks import HERE, MOD, Journal, art, build, die, knot, tools  # noqa: E402

COLOUR = "#d1c7ae"
RIGHT = -2980          # twips from the sprite's origin (page x 11183): 197 before the title
WIDTH = 2420           # so the longest piece starts at page x 5783, in line with the description
LONGEST = 2303         # twips: the Dust Pit's and the book's (3300 until 2026-12-23, when the wide pieces went)
SCALE = WIDTH / LONGEST  # 1.05


def left(label):
    """(mask, target box in twips) of a piece, left of the title."""
    path, tail, *scale = art(label)
    mask, k, top = knot.fitted(path, tail, *scale)
    h, w = mask.shape
    middle = sum(knot.BRACKET) / 2
    y = middle + (knot.BRACKET[0] - top * k - middle) * SCALE
    k *= SCALE
    if w * k > WIDTH + 10:
        die(f"{label} is {w * k:.0f} twips long: raise LONGEST")
    return mask, tuple(round(v) for v in (RIGHT - w * k, y, RIGHT, y + h * k))


if __name__ == "__main__":
    cfg = tools("modsDir")
    build(cfg, Journal(src=pathlib.Path(cfg["modsDir"]) / "Vel'dun UI Enderal" / "Interface" / "quest_journal.swf",
                       out=MOD / "veldun" / "interface" / "quest_journal.swf", pin=HERE / "quest_journal.veldun.sha256",
                       sprite="182", template_shape="178", colour=COLOUR, piece=left))
