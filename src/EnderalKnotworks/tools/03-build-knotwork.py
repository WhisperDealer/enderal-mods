r"""The optional file: our knotworks for any UI mod whose journal supports Jelidity's Knotwork (Nexus SSE
128235), which draws the title ornament from interface/jelidity/knotwork.swf (see 02 for how it works).

Made from nothing of Jelidity's: the mod page asks for permission before generative AI is used on its
files, and our art is generated. This is a new movie that only answers to the same names: one exported
sprite "Knotwork" with 61 frames under the labels its journals call.

  1-11    Enderal's own pieces, as in its stock journal; "Side" and "Misc" both draw its plain one
  37-45   ours, the same IDs as the Vel'dun patch, so the INI is the same too
  others  Enderal's plain piece: a journal sent to a frame that is not there plays through all of them

The shapes are lifted from 01's quest_journal.swf, both ends of the title in the stock grey, so RUN 01 FIRST
after redrawing a knotwork.

Source: src/EnderalKnotworks/interface/quest_journal.swf (01's output)
Output: src/EnderalKnotworks/knotwork/interface/jelidity/knotwork.swf
        src/EnderalKnotworks/knotwork/SKSE/Plugins/Knotwork/enderal-knotworks.ini
Run:    py -I src/EnderalKnotworks/tools/03-build-knotwork.py   (seconds)
"""
import pathlib
import shutil
import sys
import tempfile
import xml.etree.ElementTree as ET

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))  # py -I drops the script dir
from knotworks import IDS, LABELS, MOD, REPO, STOCK_LABELS, _values, die, ffdec, frames_of, quest_table, tools, write_ini  # noqa: E402

SRC = MOD / "interface" / "quest_journal.swf"
SWF = MOD / "knotwork" / "interface" / "jelidity" / "knotwork.swf"
INI = MOD / "knotwork" / "SKSE" / "Plugins" / "Knotwork" / "enderal-knotworks.ini"
SPRITE = "492"
# the labels a Knotwork journal calls for quest types 0-11, in its movie's frame order, then "12".."61"
NAMED = ["Main", "MagesGuild", "ThievesGuild", "DarkBrotherhood", "Companion", "Misc", "Daedric", "Side",
         "CivilWar", "DLC01", "DLC02"]
FRAMES = NAMED + [str(n) for n in range(len(NAMED) + 1, 62)]


def sprite_of(root, sid):
    got = [t for t in root.find("tags") if t.get("type") == "DefineSpriteTag" and t.get("spriteId") == sid]
    if len(got) != 1:
        die(f"sprite {sid} not found")
    return got[0]


def shapes_of(root):
    return {t.get("shapeId"): t for t in root.find("tags") if t.get("type", "").startswith("DefineShape")}


def main():
    cfg = tools()
    with tempfile.TemporaryDirectory(prefix="ekn-") as tmp:
        tmp = pathlib.Path(tmp)
        ffdec(cfg, "-swf2xml", str(SRC), str(tmp / "a.xml"))
        tree = ET.parse(tmp / "a.xml")
        root = tree.getroot()
        sprite, shapes = sprite_of(root, SPRITE), shapes_of(root)
        chars = dict(frames_of(sprite))
        if list(chars) != STOCK_LABELS + LABELS:
            die(f"run 01 first: its journal has frames {list(chars)}")
        for x in sprite.iter("matrix"):
            if x.get("translateX") != "0" or x.get("translateY") != "0" or x.get("hasScale") == "true":
                die("a stock piece is placed off the origin")
        ours = {str(n): label for label, n in IDS.items()}
        want = [(f, chars[ours.get(f, f if f in chars else "Misc")]) for f in FRAMES]

        subs = list(sprite.find("subTags"))
        first, move = subs[:3], subs[3:6]  # label, place, show; every later frame replaces the character
        if [x.get("type") for x in first + move] != ["FrameLabelTag", "PlaceObject2Tag", "ShowFrameTag"] * 2 \
                or move[1].get("placeFlagMove") != "true":
            die("the stock sprite's frames are not label, place, show")
        new = ET.fromstring(ET.tostring(sprite))
        new.set("frameCount", str(len(FRAMES)))
        body = new.find("subTags")
        for x in list(body):
            body.remove(x)
        for n, (label, char) in enumerate(want):
            frame = [ET.fromstring(ET.tostring(x)) for x in (move if n else first)]
            frame[0].set("name", label)
            frame[1].set("characterId", char)
            body.extend(frame)

        tags = root.find("tags")
        head = [t for t in tags if t.get("type") in ("FileAttributesTag", "SetBackgroundColorTag")]
        head[0].set("hasMetadata", "false")
        used = sorted({c for _, c in want}, key=int)
        export = ET.fromstring('<item type="ExportAssetsTag" forceWriteAsLong="true"><tags><item>' + SPRITE +
                               "</item></tags><names><item>Knotwork</item></names></item>")
        for t in list(tags):
            tags.remove(t)
        tags.extend(head + [shapes[c] for c in used] + [new, export] +
                    [ET.fromstring('<item type="ShowFrameTag" forceWriteAsLong="false" />')])
        root.set("compression", "NONE")
        tree.write(tmp / "b.xml", encoding="utf-8", xml_declaration=True)
        ffdec(cfg, "-xml2swf", str(tmp / "b.xml"), str(tmp / "b.swf"))

        ffdec(cfg, "-swf2xml", str(tmp / "b.swf"), str(tmp / "check.xml"))
        built = ET.parse(tmp / "check.xml").getroot()
        if frames_of(sprite_of(built, SPRITE)) != want:
            die("the frames changed in the build")
        got = shapes_of(built)
        if sorted(got, key=int) != used or any(_values(got[c]) != _values(shapes[c]) for c in used):
            die("a shape changed in the build")
        exports = [[x.text for part in t for x in part] for t in built.find("tags") if t.get("type") == "ExportAssetsTag"]
        if exports != [[SPRITE, "Knotwork"]]:
            die(f"exports {exports}")
        SWF.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(tmp / "b.swf", SWF)
    count = write_ini(INI, quest_table())
    print(f"OK  {SWF.relative_to(REPO)} ({SWF.stat().st_size} bytes, {len(used)} shapes), {INI.name}: {count} quests")


if __name__ == "__main__":
    main()
