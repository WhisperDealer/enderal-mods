"""Shared by 01, 02 and 03: which quest draws which knotwork, and putting the pieces on a quest_journal.swf.

Each script describes its journal as a Journal and calls build(), which adds a labelled frame per piece
after the journal's own 11, patches QuestsPage to choose by formID, and checks nothing else changed.
QJO's folder is only read.
"""
import dataclasses
import importlib.util
import json
import pathlib
import re
import shutil
import sys
import tempfile
import xml.etree.ElementTree as ET

HERE = pathlib.Path(__file__).resolve().parent
MOD = HERE.parent
REPO = MOD.parent.parent
QJO = REPO / "src" / "QuestJournalOverhaul"
sys.dont_write_bytecode = True  # leave nothing behind in QJO's folder
sys.path.insert(0, str(QJO / "tools"))
from emblems import BOUNTY_KNOTWORK, KNOTWORK_FIRST_ID, KNOTWORK_LABELS  # noqa: E402
from swfpatch import _code, die, export, ffdec, pin_source, read, replace_once, tools, write  # noqa: E402

_spec = importlib.util.spec_from_file_location("qjo_knotwork", QJO / "tools" / "06-faction-knotwork.py")
knot = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(knot)

SCRIPT = "scripts/__Packages/QuestsPage.as"
STOCK_LABELS = ["Main", "MagesGuild", "ThievesGuild", "DarkBrotherhood", "Companion", "Favor", "Daedric",
                "Misc", "CivilWar", "DLC01", "DLC02"]
# The quests' pieces. QJO's others (Guilds, Fellowship, the hourglasses) sit on its section headers only.
LABELS = ["HolyOrderQuest", "EnderalQuest", "GoldenSickle", "Rhalata", "Calia", "Jespar", "Bounty", "EnderalMiscQuest",
          "DustPit"]
# All compact, one width (user, 2026-12-23). The collection quests' book is compact here only: QJO keeps the wide
# one, which its Misc screen draws too.
OWN_ART = {"EnderalMiscQuest": (MOD / "art" / "knotwork-enderal-misc-quest.png", 0.3)}
QUESTS = 111            # Enderal SE 2.1.4.4: a change means the game data or QJO's rules moved
FS = "Enderal - Forgotten Stories.esm"

# 02 and 03: the pieces' IDs in Knotwork's jelidity/knotwork.swf. 1-36 are its own, 57-61 its QJO patch's
FIRST_ID = 37
IDS = {label: FIRST_ID + n for n, label in enumerate(LABELS)}
if FIRST_ID != KNOTWORK_FIRST_ID or [x.replace("EnderalMiscQuest", "EnderalMisc") for x in LABELS] != KNOTWORK_LABELS:
    die("the IDs differ from KNOTWORK_LABELS in QJO's emblems.py, which reads this mod's INI")
NAMES = {"HolyOrderQuest": "Main quest (Holy Order)", "EnderalQuest": "Side quests (Enderal logo)",
         "GoldenSickle": "Golden Sickle", "Rhalata": "Rhalata", "Calia": "Calia", "Jespar": "Jespar",
         "Bounty": "Bounties", "EnderalMiscQuest": "Collection quests (book)", "DustPit": "Blood and Dust"}


@dataclasses.dataclass
class Journal:
    """One quest_journal.swf to put the knotworks on."""
    src: pathlib.Path
    out: pathlib.Path
    pin: pathlib.Path
    sprite: str           # questTitleEndpieces
    template_shape: str   # its plain Misc piece, copied as the placeholder each SVG replaces
    colour: str           # the fill, "#rrggbb"
    piece: object         # label -> (mask, target box in twips)


def art(label):
    """(image, tail fraction[, scale]) of a piece: this mod's own, or QJO's."""
    if label in OWN_ART:
        return OWN_ART[label]
    name, *rest = knot.ART[label]
    return (QJO / "art" / name, *rest)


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
            label = "EnderalMiscQuest" if label == "EnderalMisc" else label
            if label not in table:
                die(f"{edid}: knotwork {label!r} is not one this mod ships")
            if (plugin, edid) not in ids:
                die(f"{edid}: no such quest in {plugin}")
            table[label][plugin == FS].append(ids[(plugin, edid)])
    every = [(k, i) for pair in table.values() for k in (0, 1) for i in pair[k]]
    if len(every) != QUESTS or len(set(every)) != QUESTS or not all(a or b for a, b in table.values()):
        die(f"{len(every)} quests ({len(set(every))} distinct), expected {QUESTS}, every knotwork used")
    return table


def ini_text(table):
    # comments on lines of their own: SimpleIni does not strip one after a value, which then reads as 0
    out = ["; Enderal Knotworks. quest FormID = knotwork ID in jelidity\\knotwork.swf",
           "; To change a quest's knotwork, change its number, or list it in an INI that sorts after this one.", ";"]
    out += [f";   {IDS[label]} = {NAMES[label]}" for label in LABELS]
    for k, plugin in enumerate(("Skyrim.esm", FS)):
        out += ["", f"[{plugin}]"]
        for label in LABELS:
            if table[label][k]:
                out += [f"; {NAMES[label]}"] + [f"0x{i:06X} = {IDS[label]}" for i in sorted(table[label][k])]
    return "\r\n".join(out) + "\r\n"


def read_ini(text):
    """{(plugin, id): knotwork} the way Knotwork.dll reads it."""
    got, section = {}, None
    for ln in text.splitlines():
        if ln.startswith("["):
            section = ln[1:-1]
        elif ln and not ln.startswith(";"):
            key, value = ln.split(" = ")
            if (section, int(key, 16)) in got:
                die(f"the INI lists {key} twice")
            got[(section, int(key, 16))] = int(value)
    return got


def write_ini(path, table):
    """Write the table as Knotwork's INI, checked by reading it back; returns the number of quests."""
    text = ini_text(table)
    want = {(p, i): IDS[label] for label in LABELS for k, p in enumerate(("Skyrim.esm", FS)) for i in table[label][k]}
    if read_ini(text) != want:
        die("the INI does not read back as the quest table")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="ascii", newline="")
    return len(want)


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


def add_frames(jr, xml_in, xml_out, boxes):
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
    tpl = [t for t in tags if t.get("type", "").startswith("DefineShape") and t.get("shapeId") == jr.template_shape]
    sprite = [t for t in tags if t.get("type") == "DefineSpriteTag" and t.get("spriteId") == jr.sprite]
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
        m = frame[1].find("matrix")  # a skin nudges each of its pieces into place; ours are traced in place
        if m is not None:
            m.set("translateX", "0")
            m.set("translateY", "0")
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


def _values(tag):
    """A tag's content without the bit widths its numbers are stored in: FFDec picks its own (it wrote
    0 for Flash's 1 all through Vel'dun's embedded font), and the numbers themselves are compared."""
    return [(x.tag, (x.text or "").strip(), sorted((k, v) for k, v in x.attrib.items() if not k.lower().endswith("bits")))
            for x in tag.iter()]


def verify(cfg, jr, built, tmp, ids, boxes):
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
    # every value must match; scripts are compared as source below, since recompiling shifts their bytes
    changed = [(a.get("type"), a.get("spriteId")) for a, b in zip(old, rest)
               if _values(a) != _values(b) and not a.get("type").startswith("DoInitAction")]
    if changed != [("DefineSpriteTag", jr.sprite)]:
        die(f"tags changed: {changed}")
    sprite = [t for t in rest if t.get("spriteId") == jr.sprite and t.get("type") == "DefineSpriteTag"][0]
    stock = [t for t in old if t.get("spriteId") == jr.sprite and t.get("type") == "DefineSpriteTag"][0]
    if frames_of(sprite) != frames_of(stock) + list(zip(LABELS, map(str, ids))) \
            or sprite.get("frameCount") != str(len(STOCK_LABELS) + len(LABELS)):
        die(f"endpiece frames after the build: {frames_of(sprite)}")
    for sid, box in zip(ids, boxes):
        s = shapes[str(sid)]
        cols = {(c.get("red"), c.get("green"), c.get("blue")) for c in s.iter("color")}
        if cols != {tuple(str(int(jr.colour[i:i + 2], 16)) for i in (1, 3, 5))}:
            die(f"shape {sid}: fill colours {cols}, expected {jr.colour} only")
        got = knot.edge_box(s)
        if max(abs(a - b) for a, b in zip(got, box)) > 25:  # a curve's anchors can sit inside its box
            die(f"shape {sid}: edges span {got}, target box {box}")
    if built.read_bytes()[:3] != jr.src.read_bytes()[:3]:
        die("the compression changed")


def build(cfg, jr):
    src = jr.src
    if not src.is_file():
        die(f"no {src}")
    pin_source(src, jr.pin)
    knot.GREY = jr.colour
    table = quest_table()
    with tempfile.TemporaryDirectory(prefix="ekn-") as tmp:
        tmp = pathlib.Path(tmp)
        boxes, svgs = [], []
        for label in LABELS:
            mask, box = jr.piece(label)
            text, _ = knot.svg(mask)
            (tmp / f"{label}.svg").write_text(text, encoding="utf-8")
            svgs.append(tmp / f"{label}.svg")
            boxes.append(box)
            print(f"    {label}: {sum(map(len, table[label]))} quests, box {box}")
        ffdec(cfg, "-swf2xml", str(src), str(tmp / "a.xml"))
        ids = add_frames(jr, tmp / "a.xml", tmp / "b.xml", boxes)
        ffdec(cfg, "-xml2swf", str(tmp / "b.xml"), str(tmp / "b.swf"))
        ffdec(cfg, "-replace", str(tmp / "b.swf"), str(tmp / "c.swf"),
              *[a for sid, p in zip(ids, svgs) for a in (str(sid), str(p))])

        export(cfg, src, tmp / "stock")
        dst = tmp / "import" / SCRIPT
        dst.parent.mkdir(parents=True)
        write(dst, patch_script(read(tmp / "stock" / SCRIPT), table))
        built = tmp / "built.swf"
        ffdec(cfg, "-importScript", str(tmp / "c.swf"), str(built), str(tmp / "import" / "scripts"))

        verify(cfg, jr, built, tmp, ids, boxes)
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
        jr.out.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(built, jr.out)
    print(f"OK  {jr.out.relative_to(REPO)}  ({jr.out.stat().st_size} bytes); {QUESTS} quests, frames {LABELS}")

