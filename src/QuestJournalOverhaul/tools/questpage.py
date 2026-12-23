"""What the two looks of QJO's quest page share: 08 dresses 02's page as Enderal's own journal, 07 as Vel'dun UI's.

QJO's quest page and the journal (General Stats, System) are two menus that hand over to each other, so the
page must carry the journal's tabs, level bar and date in the very same places, or they jump on a tab switch.
"""
import re
import xml.etree.ElementTree as ET

from swfpatch import _frame_placement, _sprite, die, move, replace_once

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
