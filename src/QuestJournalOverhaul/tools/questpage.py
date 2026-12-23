"""What the two looks of QJO's quest page share: 08 dresses 02's page as Enderal's own journal, 07 as Vel'dun UI's.

QJO's quest page and the journal (General Stats, System) are two menus that hand over to each other, so the
page must carry the journal's tabs, level bar and date in the very same places, or they jump on a tab switch.
"""
import pathlib
import re
import tempfile
import xml.etree.ElementTree as ET

from emblems import MAIN_QUEST_KNOTWORK, SIDE_QUEST_KNOTWORK
from swfpatch import MOD, _frame_placement, _sprite, die, ffdec, move, replace_once

# "Level N" and its bar in the bottom bar, on all three pages of the Enderal look (stock: 600). They sit
# clear of the date, and the bar is METER_NUDGE nearer the number than stock, so it reads as the level's and
# not the date's (user, 2026-12-23). No nearer: the number is left-aligned and grows towards the bar.
METER_X = 725
METER_NUDGE = 3
METER_BAR = ((844, 338), (844 - METER_NUDGE * 20, 338))  # the bar inside that clip, stock and ours, in twips

# The frame's colour multipliers (r, g, b, a; 256 = x1), the same on all three pages of the Enderal look.
# Stock draws it at alpha 159 (62%), which was too see-through behind QJO's page (user, 2026-12-23); this is
# the 85% of QJO's own backdrop. The grey lines are darkened to match, so only the black gets denser.
FRAME_STOCK = (256, 256, 256, 159)
FRAME_COLOR = (187, 187, 187, 218)

PAGE = "278"
RIGHT_SIDE = [(6, 49), (8, 4), (9, 43), (11, 41), (19, 4), (20, 50), (49, 52), (51, 65), (53, 67), (55, 68), (56, 70),
              (58, 70), (60, 50)]
# the black backdrop, both double gutters, the fade over the list's top, the bottom band
GONE = [(2, 46), (4, 47), (5, 47), (45, 62), (70, 71)]

# every tab label comes from the journal's own translation keys (the stock JournalTab labelIDs)
COMMON_METHODS = r'''   function QJO_ToLocal(aClip, aX, aY)
   {
      var _loc1_ = {x:aX,y:aY};
      aClip.globalToLocal(_loc1_);
      return _loc1_;
   }
   function QJO_TabClickable(aiTab)
   {
      if(aiTab == this.QJO_iActiveTab)
      {
         return false;
      }
      return !(this.bTabsDisabled == true && aiTab != 2);
   }
'''


def replace_function(text, name, new):
    """Replace the whole AS2 method `name` (as FFDec indents it) with `new`."""
    hits = list(re.finditer(r"^   function %s\(.*?^   \}\n" % re.escape(name), text, re.M | re.S))
    if len(hits) != 1:
        die(f"function {name}: {len(hits)} matches, expected 1")
    return text[:hits[0].start()] + new + text[hits[0].end():]


def dress_script(t, functions):
    """Replace 02's methods with `functions` [(name, new text)], and lay the buttons out whenever they change.
    The onLoad text carries the look's own methods too: QJO_LayoutButtons, QJO_BuildTabs, QJO_PaintTabs."""
    # QJO starts its list 5 px lower (02's LIST_DROP), which this onLoad has to repeat
    if t.count("this.QuestsList_mc._y += 5;") != 1:
        die("02's onLoad no longer drops the quest list by 5")
    for name, new in functions:
        t = replace_function(t, name, new)
    layout = "      this.QJO_LayoutButtons();\n"
    for text in ("Return to Quests", "Misc Objectives"):
        line = f'            this.showMiscText.text = "{text}";\n'
        t = replace_once(t, line, line + "      " + layout, f"lay the buttons out again: {text}")
    for name in ("SetQuests", "SetGamepad", "SetHideCompletedText"):
        body = re.search(r"^   function %s\(.*?^   \}\n" % name, t, re.M | re.S)
        if not body:
            die(f"no {name}")
        t = replace_function(t, name, body[0][:-len("   }\n")] + layout + "   }\n")
    return t


def widen_text(root, px):
    """Start the quest's description, its two rules and its objectives `px` page pixels further left, their right
    edges staying put: QJO left a wide gap beside the divider, and its description shrinks when it does not fit
    (user, 2026-12-23). The objectives are single lines, so they gain the same length at their end."""
    twips = round(px * 20)
    for depth, char, want in ((20, 50, KNOT_X), (6, 49, TITLE_X)):
        if _frame_placement(root, PAGE, 1, depth, char).find("matrix").get("translateX") != str(want):
            die(f"the title or its knotwork is not at {want}")

    def stretch(place, xmin, xmax):  # widen a placed shape to the left
        m = place.find("matrix")
        x, s = int(m.get("translateX")), float(m.get("scaleX"))
        new = s + twips / (xmax - xmin)
        left = x + s * xmin - twips
        m.set("scaleX", repr(round(new, 6)))
        m.set("nScaleBits", "19")
        m.set("translateX", str(round(left - new * xmin)))
        m.set("nTranslateBits", "16")

    def bounds(kind, key, char, tag):
        hits = [t for t in root.iter("item") if t.get("type", "").startswith(kind) and t.get(key) == char]
        if len(hits) != 1:
            die(f"{kind} {char}: {len(hits)} found")
        return hits[0].find(tag)

    rule = bounds("DefineShape", "shapeId", "4", "shapeBounds")
    for depth in (8, 19):
        stretch(_frame_placement(root, PAGE, 1, depth, 4), int(rule.get("Xmin")), int(rule.get("Xmax")))
    mask = bounds("DefineShape", "shapeId", "51", "shapeBounds")
    stretch(_frame_placement(root, PAGE, 1, 49, 52), int(mask.get("Xmin")), int(mask.get("Xmax")))
    move(_frame_placement(root, PAGE, 1, 51, 65), dx=-px)
    if sum(x.get("characterId") == "42" for x in root.iter("item")) != 1:
        die("the description's field (42) is not placed exactly once")
    move(_frame_placement(root, "43", 1, 1, 42), dx=-px)
    field = bounds("DefineEditText", "characterID", "42", "bounds")
    if field.get("Xmax") != "8720":
        die(f"the description's field changed: {field.attrib}")
    field.set("Xmax", str(8720 + twips))
    field.set("nbits", "15")


KNOTS = MOD / "interface" / "resources" / "knotwork_endpieces.swf"  # 06's output: run 06 before 07 and 08
KNOT_SCALE = 1.4078979             # QJO's own scale for the title knotwork
KNOT_X, TITLE_X = 4523, 1420       # where 02 leaves it and the title, once shifted (RIGHT_SHIFT, the same in both looks)
TEXT_START = -2224                 # the description's left edge in the page before widen_text, in twips

# The title knotwork starts in line with the text below, whatever its width, and the title follows its bracket
# (user, 2026-12-23): the pieces are 2035-3300 twips wide, and the widest, the collection quests' book, would
# otherwise cross the divider. The title's field keeps ending at TITLE_RIGHT, so a long title shrinks to fit.
PLACE_TITLE = r'''   function QJO_PlaceTitle()
   {
      var xs = [KNOT_XS];
      var x = xs[this.TitleKnotwork._currentframe - 1];
      if(x == undefined)
      {
         return undefined;
      }
      this.TitleKnotwork._x = x;
      this.QuestTitle._x = x - TITLE_GAP;
      this.QuestTitle.textField._width = FIELD_END - this.QuestTitle._x;
   }
'''


def knot_xs(cfg, tmp, text_x):
    """The page x, in px, that starts each frame of the endpiece sprite at `text_x` (twips), from the art's own left edge."""
    ffdec(cfg, "-swf2xml", str(KNOTS), str(tmp / "knots.xml"))
    root = ET.parse(tmp / "knots.xml").getroot()
    shapes = {t.get("shapeId"): t.find("shapeBounds") for t in root.find("tags") if t.get("type", "").startswith("DefineShape")}
    out = []
    left = None
    for x in _sprite(root, "17").find("subTags"):
        if x.get("type", "").startswith("PlaceObject") and x.get("characterId") in shapes:
            m = x.find("matrix")
            if m is not None and m.get("hasScale") == "true":
                die("an endpiece is placed scaled")
            left = int(shapes[x.get("characterId")].get("Xmin")) + (int(m.get("translateX")) if m is not None else 0)
        elif x.get("type") == "ShowFrameTag":
            out.append(round((text_x - KNOT_SCALE * left) / 20, 2))
    if len(out) != SIDE_QUEST_KNOTWORK[0]:
        die(f"{len(out)} endpiece frames, expected {SIDE_QUEST_KNOTWORK[0]}")
    return out


def place_title_method(cfg, text_left, field_end):
    """QJO_PlaceTitle for a page whose text widen_text moved `text_left` px, its title's field ending at page x `field_end`."""
    with tempfile.TemporaryDirectory(prefix="qjo-knots-") as tmp:
        xs = knot_xs(cfg, pathlib.Path(tmp), TEXT_START - text_left * 20)
    # the field's box starts 3 px left of the title clip
    return (PLACE_TITLE.replace("KNOT_XS", ",".join(map(str, xs))).replace("TITLE_GAP", str((KNOT_X - TITLE_X) / 20))
            .replace("FIELD_END", str(round(field_end + 3, 2))))


def title_script(t):
    """Call QJO_PlaceTitle whenever the title's knotwork changes."""
    # Only once the DLL has answered RequestQuestLocation: that call is what writes enderal.json's "type" onto the quest,
    # so choosing the piece any earlier draws Skyrim's own on the first look at each quest (in game, 2026-12-23).
    # The title is written again, to shrink to its field's new width.
    show = "      this.TitleKnotwork.gotoAndStop(quest.type);\n"
    t = replace_once(t, show, show + "      this.QJO_PlaceTitle();\n      this.QuestTitle.textField.text = quest.title.toUpperCase();\n",
                     "place the title")
    if not 0 < t.find('call("RequestQuestLocation"') < t.find(show):
        die("the title knotwork is chosen before the DLL has given the quest its type")
    empty = '            this.TitleKnotwork.gotoAndStop("%s");\n' % MAIN_QUEST_KNOTWORK[1]
    return replace_once(t, empty, empty + "            this.QJO_PlaceTitle();\n", "place the empty journal's knotwork")


def name_toggle_text(root):
    label = _frame_placement(root, PAGE, 1, 119, 277)
    if label.get("placeFlagHasName") == "true":
        die("the Toggle Active text is already named")
    label.set("placeFlagHasName", "true")
    label.set("name", "toggleActiveText")


def next_id(root):
    used = [int(v) for t in root.iter("item") for k, v in t.attrib.items()
            if k.lower() in ("shapeid", "spriteid", "characterid", "fontid", "buttonid") and v.isdigit()]
    used += [int(x.text) for t in root.find("tags") if t.get("type", "").startswith("ImportAssets") for x in t.find("tags")]
    return max(used) + 1


def add_hints(root, key):
    """Place the LB/RB hints, copies of the key icon `key`, here: 02 clones one at runtime, which an imported
    icon may not survive (it blanked the page in Ruffle)."""
    subs = _sprite(root, PAGE).find("subTags")
    for depth, name in ((112, "QJO_HintLB"), (113, "QJO_HintRB")):
        if any(x.get("depth") == str(depth) for x in subs):
            die(f"sprite {PAGE} depth {depth} is taken")
        hint = ET.fromstring(ET.tostring(key))
        hint.set("depth", str(depth))
        hint.set("name", name)
        subs.insert(list(subs).index(key) + 1, hint)


def scale_page(root, scale, origin):
    """Draw the whole quest page at `scale` with its own (0, 0) at stage `origin`."""
    m = [t for t in root.find("tags") if t.get("type", "").startswith("PlaceObject") and t.get("name") == "QuestJournal_mc"][0].find("matrix")
    if (m.get("translateX"), m.get("translateY"), m.get("hasScale")) != ("13549", "6814", "false"):
        die("QuestJournal_mc is not where it was")
    for k, v in (("hasScale", "true"), ("scaleX", str(scale)), ("scaleY", str(scale)), ("nScaleBits", "18"),
                 ("translateX", str(round(origin[0] * 20))), ("translateY", str(round(origin[1] * 20))), ("nTranslateBits", "16")):
        m.set(k, v)
