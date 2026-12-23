r"""Enderal's own quest_journal.swf with our questline knotworks on it: no QJO, no DLL, no plugin.

The art and the tracing are Quest Journal Overhaul's (src/QuestJournalOverhaul: art/, tools/06, swfpatch,
interface/quests/enderal.json), READ from there and never written, so a knotwork redrawn or a quest
re-pointed there reaches this mod on the next run. What differs is the stock journal:

  frames  sprite 492 (questTitleEndpieces) draws the LEFT and RIGHT ends of the title in one frame,
          where QJO's endpieces are the left one only. Each piece is traced together with its mirror
          image, the same gap between them as in the stock pairs, and added as a labelled frame after
          the stock 11. The scale is the stock one. The widest pair spans x 6303..17597 of the page,
          inside the description column (5976..18027), so nothing is clipped.
  script  QuestsPage.onQuestHighlight() picks the frame from the quest's TYPE. EKN_Knotwork() looks the
          quest's formID up first (every TitleList entry carries it) and falls back to the stock choice,
          so a quest another mod adds keeps its stock emblem.

FormIDs: Skyrim.esm is always load index 00, so its quests are matched on the whole ID. Forgotten Stories'
index is not fixed, so its quests are matched on the low six digits of any full (non-light) plugin's.

Output: src/EnderalKnotworks/interface/quest_journal.swf
Run:    py -I src/EnderalKnotworks/tools/01-build-journal.py   (about a minute)
Needs tools.json keys ffdec and gameDataDir, and reference/base/ (for the quests' FormIDs).
"""
import pathlib
import sys

import numpy as np

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))  # py -I drops the script dir
from knotworks import HERE, MOD, QJO, Journal, build, knot, tools  # noqa: E402


def pair(label):
    """(mask, target box in twips) of a piece and its mirror image."""
    name, tail, *scale = knot.ART[label]
    mask, k, top = knot.fitted(QJO / "art" / name, tail, *scale)
    h, w = mask.shape
    gap = round(-2 * knot.RIGHT / k)
    both = np.hstack([mask, np.zeros((h, gap), dtype=bool), mask[:, ::-1]])
    x = (w + gap / 2) * k
    y = knot.BRACKET[0] - top * k
    return both, tuple(round(v) for v in (-x, y, x, y + h * k))


if __name__ == "__main__":
    cfg = tools("gameDataDir")
    build(cfg, Journal(src=pathlib.Path(cfg["gameDataDir"]) / "interface" / "quest_journal.swf",
                       out=MOD / "interface" / "quest_journal.swf", pin=HERE / "quest_journal.stock.sha256",
                       sprite="492", template_shape="488", colour="#999999", piece=pair))
