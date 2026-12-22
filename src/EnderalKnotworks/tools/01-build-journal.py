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
import importlib.util
import json
import pathlib
import re
import shutil
import sys
import tempfile
import xml.etree.ElementTree as ET

import numpy as np

HERE = pathlib.Path(__file__).resolve().parent
MOD = HERE.parent
REPO = MOD.parent.parent
QJO = REPO / "src" / "QuestJournalOverhaul"
sys.dont_write_bytecode = True  # leave nothing behind in QJO's folder
sys.path.insert(0, str(QJO / "tools"))
from emblems import BOUNTY_KNOTWORK  # noqa: E402
from swfpatch import _code, die, export, ffdec, pin_source, read, replace_once, tools, write  # noqa: E402

_spec = importlib.util.spec_from_file_location("qjo_knotwork", QJO / "tools" / "06-faction-knotwork.py")
knot = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(knot)

OUT = MOD / "interface" / "quest_journal.swf"
PIN = HERE / "quest_journal.stock.sha256"
SCRIPT = "scripts/__Packages/QuestsPage.as"
SPRITE = "492"          # questTitleEndpieces
TEMPLATE_SHAPE = "488"  # the plain Misc pair, copied as the placeholder each SVG replaces
STOCK_LABELS = ["Main", "MagesGuild", "ThievesGuild", "DarkBrotherhood", "Companion", "Favor", "Daedric",
                "Misc", "CivilWar", "DLC01", "DLC02"]
# The quests' pieces. QJO's others (Guilds, Fellowship, the hourglasses) sit on its section headers only.
LABELS = ["HolyOrder", "Enderal", "GoldenSickle", "Rhalata", "Calia", "Jespar", "Bounty", "EnderalMisc"]
QUESTS = 111            # Enderal SE 2.1.4.4: a change means the game data or QJO's rules moved
FS = "Enderal - Forgotten Stories.esm"


def quest_table():
    """{label: ([Skyrim.esm ids], [Forgotten Stories ids])} from QJO's enderal.json."""
    ids = {}
    for tree in ("Skyrim", "EnderalFS"):
        for p in (REPO / "reference" / "base" / tree / "Quests").glob("*"):
            m = re.match(r"(\S+) - ([0-9A-F]{6})_(.+?)(?:\.yaml)?$", p.name)
            if m:
                ids[(m[3], m[1])] = int(m[2], 16)
    if not ids:
        die("reference/base has no Quests: run /spriggit-decompile-reference")
    table = {label: ([], []) for label in LABELS}
    data = json.loads((QJO / "interface/quests/enderal.json").read_text(encoding="utf-8"))
    for plugin, quests in data.items():
        if plugin not in ("Skyrim.esm", FS):
            die(f"enderal.json: unexpected plugin {plugin}")
        for edid, entry in quests.items():
            label = BOUNTY_KNOTWORK[1] if entry["type"] == BOUNTY_KNOTWORK[0] else entry["type"]
            if label not in table:
                die(f"{edid}: knotwork {label!r} is not one this mod ships")
            if (plugin, edid) not in ids:
                die(f"{edid}: no such quest in {plugin}")
            table[label][plugin == FS].append(ids[(plugin, edid)])
    every = [(k, i) for pair in table.values() for k in (0, 1) for i in pair[k]]
    if len(every) != QUESTS or len(set(every)) != QUESTS or not all(a or b for a, b in table.values()):
        die(f"{len(every)} quests ({len(set(every))} distinct), expected {QUESTS}, every knotwork used")
    return table


def patch_script(text, table):
    def ids(v):
        return "," + ",".join(str(i) for i in sorted(v)) + ","
    rows = "".join(
        f'      if({"sBase" if k == 0 else "sFS"}.indexOf(sID) >= 0)\n'.replace(
            "sBase", f'nIndex == 0 && "{ids(table[label][0])}"').replace(
            "sFS", f'nIndex > 0 && "{ids(table[label][1])}"')
        + f'      {{\n         return "{label}";\n      }}\n'
        for label in LABELS for k in (0, 1) if table[label][k])
    helper = (
        "   function EKN_Knotwork(aEntry, asStock)\n   {\n"
        "      var nFormID = Number(aEntry.formID);\n"
        # 0 is the Miscellaneous row; 0xFE000000 and up are light plugins and runtime forms
        "      if(!(nFormID > 0 && nFormID < 4261412864))\n      {\n         return asStock;\n      }\n"
        "      var nIndex = Math.floor(nFormID / 16777216);\n"
        '      var sID = "," + String(nFormID - nIndex * 16777216) + ",";\n'
        + rows + "      return asStock;\n   }\n")
    text = replace_once(text, "this.questTitleEndpieces.gotoAndStop(_loc2_[this.TitleList.selectedEntry.type]);",
                        "this.questTitleEndpieces.gotoAndStop(this.EKN_Knotwork(this.TitleList.selectedEntry,"
                        "_loc2_[this.TitleList.selectedEntry.type]));", "knotwork choice")
    return replace_once(text, "   function onQuestHighlight()\n", helper + "   function onQuestHighlight()\n", "helper")


def pair(label):
    """(svg text, target box in twips) of a piece and its mirror image."""
    name, tail, *scale = knot.ART[label]
    mask, k, top = knot.fitted(QJO / "art" / name, tail, *scale)
    h, w = mask.shape
    gap = round(-2 * knot.RIGHT / k)
    both = np.hstack([mask, np.zeros((h, gap), dtype=bool), mask[:, ::-1]])
    text, _ = knot.svg(both)
    x = (w + gap / 2) * k
    y = knot.BRACKET[0] - top * k
    return text, tuple(round(v) for v in (-x, y, x, y + h * k))


def add_frames(xml_in, xml_out, boxes):
    """A placeholder shape per label with its final bounds (FFDec fits an imported SVG into them), and
    the frames that show them, each a copy of the stock last frame's tags."""
    tree = ET.parse(xml_in)
    top = tree.getroot().find("tags")
    tags = list(top)
    used = [int(v) for t in tree.getroot().iter("item") for a, v in t.attrib.items()
            if a.lower() in ("shapeid", "spriteid", "characterid", "fontid", "buttonid", "imageid") and v.isdigit()]
    # imported characters take IDs too, listed as text
    used += [int(x.text) for t in tags if t.get("type", "").startswith("ImportAssets") for x in t.find("tags")]
    first = max(used) + 1
    tpl = [t for t in tags if t.get("type", "").startswith("DefineShape") and t.get("shapeId") == TEMPLATE_SHAPE]
    sprite = [t for t in tags if t.get("type") == "DefineSpriteTag" and t.get("spriteId") == SPRITE]
    if len(tpl) != 1 or len(sprite) != 1:
        die("template shape or the endpiece sprite not found")
    sub = sprite[0].find("subTags")
    if labels_of(sprite[0]) != STOCK_LABELS:
        die(f"the endpiece sprite's frames changed: {labels_of(sprite[0])}")
    last = [x for x in sub if x.get("type") != "EndTag"][-3:]
    if [x.get("type") for x in last] != ["FrameLabelTag", "PlaceObject2Tag", "ShowFrameTag"] \
            or last[1].get("placeFlagMove") != "true":
        die("the last stock frame is not label, replace, show")
    at, end = tags.index(sprite[0]), len([x for x in sub if x.get("type") != "EndTag"])
    ids = list(range(first, first + len(LABELS)))
    for n, (label, sid, box) in enumerate(zip(LABELS, ids, boxes)):
        shape = ET.fromstring(ET.tostring(tpl[0]))
        shape.set("shapeId", str(sid))
        b = shape.find("shapeBounds")
        for key, v in zip(("Xmin", "Ymin", "Xmax", "Ymax"), box):
            b.set(key, str(v))
        b.set("nbits", str(knot._sbits(*box)))
        top.insert(at + n, shape)
        frame = [ET.fromstring(ET.tostring(x)) for x in last]
        frame[0].set("name", label)
        frame[1].set("characterId", str(sid))
        for x in frame:
            sub.insert(end, x)
            end += 1
    sprite[0].set("frameCount", str(len(STOCK_LABELS) + len(LABELS)))
    tree.write(xml_out, encoding="utf-8", xml_declaration=True)
    return ids


def labels_of(sprite):
    return [x.get("name") for x in sprite.find("subTags") if x.get("type") == "FrameLabelTag"]


def frames_of(sprite):
    """[(label, character)] for each frame."""
    subs = sprite.find("subTags")
    return list(zip(labels_of(sprite), [x.get("characterId") for x in subs if x.get("type", "").startswith("PlaceObject")]))


def verify(cfg, src, built, tmp, ids, boxes):
    """Only the endpiece sprite, the new shapes and QuestsPage differ from the stock movie."""
    ffdec(cfg, "-swf2xml", str(built), str(tmp / "check.xml"))
    old = list(ET.parse(tmp / "a.xml").getroot().find("tags"))
    new = list(ET.parse(tmp / "check.xml").getroot().find("tags"))
    ours = {str(i) for i in ids}
    shapes = {t.get("shapeId"): t for t in new if t.get("type", "").startswith("DefineShape") and t.get("shapeId") in ours}
    if set(shapes) != ours:
        die(f"new shapes {sorted(shapes)}, expected {sorted(ours)}")
    rest = [t for t in new if t not in shapes.values()]
    if len(rest) != len(old):
        die(f"{len(rest)} stock tags after the build, {len(old)} before")
    # tostring() must match; scripts are compared as source below, since recompiling shifts their bytes
    changed = [(a.get("type"), a.get("spriteId")) for a, b in zip(old, rest)
               if ET.tostring(a) != ET.tostring(b) and not a.get("type").startswith("DoInitAction")]
    if changed != [("DefineSpriteTag", SPRITE)]:
        die(f"tags changed: {changed}")
    sprite = [t for t in rest if t.get("spriteId") == SPRITE and t.get("type") == "DefineSpriteTag"][0]
    stock = [t for t in old if t.get("spriteId") == SPRITE and t.get("type") == "DefineSpriteTag"][0]
    if frames_of(sprite) != frames_of(stock) + list(zip(LABELS, map(str, ids))) \
            or sprite.get("frameCount") != str(len(STOCK_LABELS) + len(LABELS)):
        die(f"endpiece frames after the build: {frames_of(sprite)}")
    for sid, box in zip(ids, boxes):
        s = shapes[str(sid)]
        cols = {(c.get("red"), c.get("green"), c.get("blue")) for c in s.iter("color")}
        if cols != {("153", "153", "153")}:
            die(f"shape {sid}: fill colours {cols}, expected the stock grey only")
        got = knot.edge_box(s)
        if max(abs(a - b) for a, b in zip(got, box)) > 25:  # a curve's anchors can sit inside its box
            die(f"shape {sid}: edges span {got}, target box {box}")
    if built.read_bytes()[:3] != src.read_bytes()[:3]:
        die("the compression changed")


def main():
    cfg = tools("gameDataDir")
    src = pathlib.Path(cfg["gameDataDir"]) / "interface" / "quest_journal.swf"
    pin_source(src, PIN)
    table = quest_table()
    with tempfile.TemporaryDirectory(prefix="ekn-") as tmp:
        tmp = pathlib.Path(tmp)
        boxes, svgs = [], []
        for label in LABELS:
            text, box = pair(label)
            (tmp / f"{label}.svg").write_text(text, encoding="utf-8")
            svgs.append(tmp / f"{label}.svg")
            boxes.append(box)
            print(f"    {label}: {sum(map(len, table[label]))} quests, box {box}")
        ffdec(cfg, "-swf2xml", str(src), str(tmp / "a.xml"))
        ids = add_frames(tmp / "a.xml", tmp / "b.xml", boxes)
        ffdec(cfg, "-xml2swf", str(tmp / "b.xml"), str(tmp / "b.swf"))
        ffdec(cfg, "-replace", str(tmp / "b.swf"), str(tmp / "c.swf"),
              *[a for sid, p in zip(ids, svgs) for a in (str(sid), str(p))])

        export(cfg, src, tmp / "stock")
        dst = tmp / "import" / SCRIPT
        dst.parent.mkdir(parents=True)
        write(dst, patch_script(read(tmp / "stock" / SCRIPT), table))
        built = tmp / "built.swf"
        ffdec(cfg, "-importScript", str(tmp / "c.swf"), str(built), str(tmp / "import" / "scripts"))

        verify(cfg, src, built, tmp, ids, boxes)
        export(cfg, built, tmp / "check")
        before = {p.relative_to(tmp / "stock").as_posix() for p in (tmp / "stock").rglob("*.as")}
        after = {p.relative_to(tmp / "check").as_posix() for p in (tmp / "check").rglob("*.as")}
        changed = [r for r in sorted(before & after) if _code(tmp / "stock" / r) != _code(tmp / "check" / r)]
        if before != after or changed != [SCRIPT]:
            die(f"scripts changed: {changed}, set difference {before ^ after}")
        got = read(tmp / "check" / SCRIPT)
        for label in LABELS:
            for v in table[label]:
                if v and "," + ",".join(str(i) for i in sorted(v)) + "," not in got:
                    die(f"{label}: its quest list is missing after the import")
        if "this.EKN_Knotwork(" not in got:
            die("the knotwork choice is missing after the import")
        OUT.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(built, OUT)
    print(f"OK  {OUT.relative_to(REPO)}  ({OUT.stat().st_size} bytes); {QUESTS} quests, frames {LABELS}")


if __name__ == "__main__":
    main()
