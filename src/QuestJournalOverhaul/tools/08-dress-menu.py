r"""QJO's quest page in ENDERAL's own journal look (user, 2026-12-23; until then QJO's black full-screen page):
02's half-made page inside the stock frame, with the stock tab bar, body, bottom band and tab arrows, beside the
General Stats and System pages that 01 leaves in Enderal's look.

The frame, band, arrow and tab label are Enderal's own, copied out of its quest_journal.swf by tag, so nothing
is redrawn and nothing is loaded at runtime. The two menus hand over to each other on a tab switch, so whatever
both show must sit in the same place to the pixel (user, 2026-12-23: a rebuilt tab label and a date placed from
script were 2-4 px off): use the stock text fields and stock coordinates, placed in the SWF. Never place a text
field with _x/_y from script; that aligns its box, whose corner is 2 px up and left of its origin.

Layout, in stage pixels (1280x720): the stock body is x 164-1116, y 101-592, with its two top corners cut
(down to y 175), so QJO's page is drawn at SCALE and starts lower. Its right side moves RIGHT_SHIFT left,
into the gap its double gutter filled (as in 07). The stock quests tab has no level bar; to fit one beside
QJO's four buttons it sits at METER_X on all three pages.

Sources: base/questjournal.swf (02); <gameDataDir>/interface/quest_journal.swf (01's pin).
Output:  interface/questjournal.swf
         interface/resources/knotwork_endpieces.swf (06), for where each knotwork begins.
Run:     py -I src/QuestJournalOverhaul/tools/08-dress-menu.py   (after 02, and after 06)
"""
import pathlib
import sys
import tempfile
import xml.etree.ElementTree as ET

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))  # py -I drops the script dir
from emblems import MAIN_QUEST_KNOTWORK, SIDE_QUEST_KNOTWORK  # noqa: E402
from questpage import (FRAME_COLOR, GONE, METER_NUDGE, METER_X, PAGE, RIGHT_SIDE, add_hints, dress_script, name_toggle_text, next_id,  # noqa: E402
                       scale_page, widen_text)
from swfpatch import (HERE, MOD, _frame_placement, _sprite, as2_functions, die, ffdec, move, patch_swf, pin_source, replace_once,  # noqa: E402
                      tools)

QJ = "scripts/__Packages/QuestJournal.as"
KNOT_SCALE = 1.4078979             # QJO's own scale for the title knotwork
KNOT_X, TITLE_X = 4523, 1420       # where 02 leaves it and the title, once shifted (RIGHT_SHIFT)

SCALE = 0.84
LEFT, TOP = 160, 48                # where QJO's own (0, 0) lands
RIGHT_SHIFT = 66                   # QJO px, before SCALE
TEXT_LEFT = 34                     # QJO px: the quest text starts this much nearer the divider, so the gap between them is
                                   # the one between an active quest's border and the divider, 59 px at 1080p
                                   # (user, 2026-12-23; 60 was too close to the line)
TEXT_X = -2224 - TEXT_LEFT * 20    # the description's left edge in the page, in twips
KNOTS = MOD / "interface" / "resources" / "knotwork_endpieces.swf"  # 06's output: run 06 before this
ORIGIN = (LEFT + SCALE * 13549 / 20, TOP + SCALE * 6814 / 20)  # the page sprite's own (0, 0)
DIVIDER = 562
TITLE_RIGHT = 1062                 # where the quest title's field ends: clear of the frame's cut corner
BAR_Y = 732                        # the stock bottom bar's y once the menu has locked it to the edge



METHODS = r'''   function QJO_StageClip(asName, aiDepth)
   {
      var at = this.QJO_ToLocal(this,0,0);
      var clip = this.createEmptyMovieClip(asName,aiDepth);
      clip._x = at.x;
      clip._y = at.y;
      clip._xscale = 10000 / this._xscale;
      clip._yscale = 10000 / this._yscale;
      return clip;
   }
   function QJO_Poly(aClip, aPoints, aiColor, aiAlpha)
   {
      aClip.beginFill(aiColor,aiAlpha);
      aClip.moveTo(aPoints[0],aPoints[1]);
      var i = 2;
      while(i < aPoints.length)
      {
         aClip.lineTo(aPoints[i],aPoints[i + 1]);
         i += 2;
      }
      aClip.endFill();
   }
   function QJO_BuildFrame()
   {
      var line = this.QJO_StageClip("QJO_Divider_mc",-16380);
      this.QJO_Poly(line,[DIV,104,DIV2,104,DIV2,591,DIV,591],10066329,50);
      this.QJO_Poly(line,[DIV3,104,DIV4,104,DIV4,591,DIV3,591],10066329,50);
      var mask = this.QJO_StageClip("QJO_KnotMask_mc",this.getNextHighestDepth());
      this.QJO_Poly(mask,[DIV4,104,1041,104,1113,176,1113,575,1097,590,DIV4,590],0,100);
      this.BackgroundKnotwork.setMask(mask);
      var list = this.QJO_StageClip("QJO_ListMask_mc",this.getNextHighestDepth());
      this.QJO_Poly(list,[LIST_MASK],0,100);
      this.QuestsList_mc.setMask(list);
   }
   function QJO_LayoutButtons()
   {
      var row = [[this.toggleActiveButton,this.toggleActiveText],[this.showMapButton,this.showMapText],[this.showMiscButton,this.showMiscText],[this.hideCompleteButton,this.hideCompletedTextField]];
      var x = 56;
      var i = 0;
      var icon;
      var tag;
      var at;
      while(i < row.length)
      {
         icon = row[i][0];
         tag = row[i][1];
         if(icon._visible)
         {
            at = this.QJO_ToLocal(this,x,681);
            icon._x = at.x;
            icon._y = at.y;
            icon._xscale = 9000 / this._xscale;
            icon._yscale = 9000 / this._yscale;
            x += (icon._currentframe != 28 ? 26 : 42) * 0.9 + 4;
            at = this.QJO_ToLocal(this,x,681);
            tag._x = at.x;
            tag._y = at.y;
            tag._xscale = 10000 / this._xscale;
            tag._yscale = 10000 / this._yscale;
            x += tag.textWidth + 18;
         }
         i += 1;
      }
   }
'''
# The scrolling list's mask: QJO's own rectangle (QuestsScrollMask_mc, as it lands on the stage) less the
# frame's cut top-left corner, which a scrolled section header drew over (user, 2026-12-23). QJO's clip stays:
# its scrolling is reckoned from it.
METHODS = METHODS.replace("LIST_MASK", "219,124,576.2,124,576.2,577.7,200.7,577.7,200.7,142.3")
for _k, _v in (("DIV4", DIVIDER + 6), ("DIV3", DIVIDER + 4), ("DIV2", DIVIDER + 2), ("DIV", DIVIDER)):
    METHODS = METHODS.replace(_k, str(_v))

# the stock tabs (sprite 605) as they settle: each at its own x, its label the stock text field, the current one
# between two arrows (y is 53.5 in stock; inside the scaled page it draws 0.2 px lower. The second x is 566.05
# in stock, a hair past where its text snaps to the next pixel; 566 drew it 1 px left in game), at the opacities Quest_Journal.UpdateTabVisuals gives them. Depth -16318 is timeline depth
# 66: under the Misc screen's overlay (80), which dims them with the rest.
BUILD_TABS = r'''   function QJO_BuildTabs(aContainer, aiActive)
   {
      var keys = ["$QUESTS","$GENERAL STATS","$SYSTEM"];
      var lefts = [300,566.15,830];
      var row = this.QJO_StageClip("QJO_Tabs_mc",-16318);
      var i = 0;
      var tab;
      while(i < 3)
      {
         tab = row.attachMovie("QJO_StockTab","tab" + i,i + 1);
         tab._x = lefts[i];
         tab._y = 53.35;
         tab.textField.text = keys[i];
         this.QJO_Poly(tab.createEmptyMovieClip("hit",10),[-18,-3,173,-3,173,35,-18,35],0,0);
         tab.tabIndex = i;
         tab.owner = this;
         tab.onRollOver = function()
         {
            if(this.owner.QJO_TabClickable(this.tabIndex))
            {
               this._alpha = 100;
               gfx.io.GameDelegate.call("PlaySound",["UIMenuFocus"]);
            }
         };
         tab.onRollOut = function()
         {
            this.owner.QJO_PaintTabs(this.owner.QJO_iActiveTab);
         };
         tab.onReleaseOutside = tab.onRollOut;
         tab.onRelease = function()
         {
            if(this.owner.QJO_TabClickable(this.tabIndex))
            {
               this.owner.QJO_SelectTab(this.tabIndex);
            }
         };
         i += 1;
      }
      this.QJO_Tabs = row;
      this.QJO_PaintTabs(aiActive);
   }
'''
PAINT_TABS = r'''   function QJO_PaintTabs(aiActive)
   {
      this.QJO_iActiveTab = aiActive;
      var i = 0;
      var tab;
      while(i < 3)
      {
         tab = this.QJO_Tabs["tab" + i];
         tab.arrowL._visible = i == aiActive;
         tab.arrowR._visible = i == aiActive;
         tab._alpha = i != aiActive ? 60 : 85;
         i += 1;
      }
   }
'''
ON_LOAD = r'''   function onLoad()
   {
      this.QJO_PlaceTitle();
      this.MenuHeader_mc.PageTitle._visible = false;
      this.MenuHeader_mc.PageIcon._visible = false;
      this.MiscQuestsOverlayBackground_mc._xscale = 150;
      this.MiscQuestsOverlayBackground_mc._yscale = 150;
      this.QJO_BuildFrame();
      this.QJO_BuildTabs(this,0);
      var hints = [this.QJO_HintLB,this.QJO_HintRB];
      var i = 0;
      var at;
      while(i < 2)
      {
         hints[i].gotoAndStop(274 + i);
         at = this.QJO_ToLocal(this,i != 0 ? 1075 : 180,55);
         hints[i]._x = at.x;
         hints[i]._y = at.y;
         hints[i]._xscale = 10000 / this._xscale;
         hints[i]._yscale = 10000 / this._yscale;
         i += 1;
      }
      this.QJO_ShowHints();
      this.QuestsList_mc._y += 5;
      this.QJO_LayoutButtons();
   }
'''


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


def knot_xs(cfg, tmp):
    """The page x, in px, that starts each frame of the endpiece sprite at TEXT_X, from the art's own left edge."""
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
            out.append(round((TEXT_X - KNOT_SCALE * left) / 20, 2))
    if len(out) != SIDE_QUEST_KNOTWORK[0]:
        die(f"{len(out)} endpiece frames, expected {SIDE_QUEST_KNOTWORK[0]}")
    return out


def menu_script(t, place_title):
    t = dress_script(t, [("onLoad", METHODS + BUILD_TABS + PAINT_TABS + place_title + ON_LOAD)])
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


def stage_matrix(x, y):
    """A matrix that draws something at stage (x, y), unscaled, from inside the scaled page."""
    tx, ty = round((x - ORIGIN[0]) / SCALE * 20), round((y - ORIGIN[1]) / SCALE * 20)
    return ('<matrix type="MATRIX" hasRotate="false" hasScale="true" nRotateBits="0" nScaleBits="19" nTranslateBits="17" '
            f'scaleX="{1 / SCALE}" scaleY="{1 / SCALE}" translateX="{tx}" translateY="{ty}" />')


def plain_matrix(x, y, flip=False):
    return (f'<matrix type="MATRIX" hasRotate="false" hasScale="{"true" if flip else "false"}" nRotateBits="0" nScaleBits="18" '
            f'nTranslateBits="14" scaleX="-1.0" scaleY="1.0" translateX="{x}" translateY="{y}" />')


def place(char, depth, matrix, mults=None, name=None):
    colour = "" if mults is None else (
        '<colorTransform type="CXFORMWITHALPHA" hasMultTerms="true" hasAddTerms="false" nbits="10" '
        + 'redMultTerm="%d" greenMultTerm="%d" blueMultTerm="%d" alphaMultTerm="%d" />' % tuple(mults))
    return ET.fromstring(
        f'<item type="PlaceObject2Tag" characterId="{char}" depth="{depth}" forceWriteAsLong="false" '
        'placeFlagHasCharacter="true" placeFlagHasClipActions="false" placeFlagHasClipDepth="false" '
        f'placeFlagHasColorTransform="{"true" if colour else "false"}" placeFlagHasMatrix="true" placeFlagHasName="{"true" if name else "false"}" '
        + (f'name="{name}" ' if name else "") +
        f'placeFlagHasRatio="false" placeFlagMove="false">{matrix}{colour}</item>')


def menu_tags(root, stock):
    top = root.find("tags")
    page = _sprite(root, PAGE)
    subs = page.find("subTags")
    for depth, char in GONE:
        subs.remove(_frame_placement(root, PAGE, 1, depth, char))
    for depth, char in RIGHT_SIDE:
        move(_frame_placement(root, PAGE, 1, depth, char), dx=-RIGHT_SHIFT)
    widen_text(root, TEXT_LEFT)
    for depth, char, want in ((20, 50, KNOT_X), (6, 49, TITLE_X)):
        if _frame_placement(root, PAGE, 1, depth, char).find("matrix").get("translateX") != str(want):
            die(f"the title or its knotwork is not at {want}")
    # The quest title shrinks to fit its field, but the field ended at stage x 1090, behind the frame's cut corner
    # (x ~1073 at the title's top), so a long title ran onto the border (user, ScreenShot112, 2026-12-23).
    if sum(x.get("characterId") == "48" for x in root.iter("item")) != 1:
        die("the quest title's field (48) is not placed exactly once")
    left = sum(int(_frame_placement(root, s, 1, d, c).find("matrix").get("translateX")) for s, d, c in ((PAGE, 6, 49), ("49", 1, 48)))
    bounds = [t for t in root.iter("item") if t.get("type") == "DefineEditTextTag" and t.get("characterID") == "48"][0].find("bounds")
    if bounds.get("Xmax") != "7200":
        die(f"the quest title's field changed: {bounds.attrib}")
    bounds.set("Xmax", str(round((TITLE_RIGHT - ORIGIN[0]) / SCALE * 20) - left))
    move(_frame_placement(root, PAGE, 1, 82, 274), dx=(640 - ORIGIN[0]) / SCALE + 37.6)  # the misc card: centred
    name_toggle_text(root)
    add_hints(root, _frame_placement(root, PAGE, 1, 111, 242))

    # Enderal's own art: the frame, the bottom band, the tab arrow and the tab label
    free = next_id(root)
    at = list(top).index(_sprite(root, PAGE))
    new = {}

    def stock_tag(kind, key, char):
        hits = [t for t in stock.iter("item") if t.get("type", "").startswith(kind) and t.get(key) == char]
        if len(hits) != 1 or any("itmap" in (x.get("type") or "") for x in hits[0].iter()):
            die(f"stock {kind} {char}: not the one plain tag expected")
        return ET.fromstring(ET.tostring(hits[0]))

    for char in ("629", "606", "602"):
        tag = stock_tag("DefineShape", "shapeId", char)
        tag.set("shapeId", str(free))
        top.insert(at, tag)
        new[char], free, at = free, free + 1, at + 1
    label, csm = stock_tag("DefineEditText", "characterID", "600"), stock_tag("CSMSettings", "textID", "600")
    font = [t.find("tags").find("item").text for t in top if t.get("type", "").startswith("ImportAssets")
            and [n.text for n in t.find("names")] == ["$EverywhereMediumFont"]]
    if len(font) != 1 or "$EverywhereMediumFont" not in label.get("initialText"):
        die("the stock tab label's font is not the one medium font here")
    label.set("fontId", font[0])
    label.set("characterID", str(free))
    csm.set("textID", str(free))

    def sprite(char):
        return ET.fromstring(f'<item type="DefineSpriteTag" forceWriteAsLong="true" frameCount="1" hasEndTag="true" spriteId="{char}">'
                             '<subTags><item type="ShowFrameTag" forceWriteAsLong="false" /></subTags></item>')

    # the arrow in a sprite of its own, as in stock: a name on a bare shape resolves to the clip around it, so
    # hiding "arrowL" hid the whole tab
    arrow, tab = sprite(free + 1), sprite(free + 2)
    arrow.find("subTags").insert(0, place(new["602"], 1, plain_matrix(0, 0)))
    # the positions sprite 605 ends on (frame 50), in twips
    for i, p in enumerate((place(free + 1, 1, plain_matrix(3200, 140, flip=True), name="arrowR"),
                           place(free + 1, 3, plain_matrix(-100, 140), name="arrowL"),
                           place(free, 5, plain_matrix(40, 40), name="textField"))):
        tab.find("subTags").insert(i, p)
    export = ET.fromstring(f'<item type="ExportAssetsTag" forceWriteAsLong="true"><tags><item>{free + 2}</item></tags>'
                           '<names><item>QJO_StockTab</item></names></item>')
    for tag in (label, csm, arrow, tab, export):
        top.insert(at, tag)
        at += 1
    first = [i for i, x in enumerate(subs) if x.get("type", "").startswith("PlaceObject") and x.get("depth") == "1"][0]
    subs.insert(first + 1, place(new["629"], 2, stage_matrix(157.1, 46.3), FRAME_COLOR))
    band = place(new["606"], 3, stage_matrix(-640, BAR_Y))
    m = band.find("matrix")
    m.set("scaleX", str(2 / SCALE))
    subs.insert(first + 2, band)

    # the date field as wide as the stock one, so it is right-aligned to the same place
    width = {i: [t for t in tree.iter("item") if t.get("type") == "DefineEditTextTag" and t.get("characterID") == i][0].find("bounds")
             for tree, i in ((stock, "607"), (root, "75"))}
    width["75"].set("Xmax", width["607"].get("Xmax"))
    width["75"].set("nbits", "15")

    # the level bar and date where the stock bottom bar has them, without the header's own band
    header = _sprite(root, "89").find("subTags")
    header.remove(_frame_placement(root, "89", 1, 1, 71))
    p = _frame_placement(root, PAGE, 1, 61, 89)
    p.remove(p.find("matrix"))
    p.insert(0, ET.fromstring(stage_matrix(0, BAR_Y)))
    for depth, char, x, y in ((7, 75, 16900, -1016), (8, 88, METER_X * 20, -1110)):
        m = _frame_placement(root, "89", 1, depth, char).find("matrix")
        m.set("translateX", str(x))
        m.set("translateY", str(y))
        m.set("nTranslateBits", "16")
    move(_frame_placement(root, "88", 1, 1, 85), dx=-METER_NUDGE)
    scale_page(root, SCALE, ORIGIN)


def main():
    cfg = tools("gameDataDir")
    stock_swf = pathlib.Path(cfg["gameDataDir"]) / "interface" / "quest_journal.swf"
    pin_source(stock_swf, HERE / "quest_journal.stock.sha256")
    with tempfile.TemporaryDirectory(prefix="qjo-stock-") as tmp:
        ffdec(cfg, "-swf2xml", str(stock_swf), str(pathlib.Path(tmp) / "stock.xml"))
        stock = ET.parse(pathlib.Path(tmp) / "stock.xml").getroot()
        place_title = PLACE_TITLE.replace("KNOT_XS", ",".join(map(str, knot_xs(cfg, pathlib.Path(tmp)))))
    # the field's box starts 3 px left of the title clip
    end = (TITLE_RIGHT - ORIGIN[0]) / SCALE + 3
    place_title = place_title.replace("TITLE_GAP", str((KNOT_X - TITLE_X) / 20)).replace("FIELD_END", str(round(end, 2)))
    patch_swf(cfg, MOD / "base" / "questjournal.swf", MOD / "interface" / "questjournal.swf", None,
              {QJ: lambda t: menu_script(t, place_title)}, tag_fn=lambda root: menu_tags(root, stock),
              must_have={QJ: as2_functions(METHODS + BUILD_TABS + PAINT_TABS + place_title + ON_LOAD)
                         + ['attachMovie("QJO_StockTab",', "this.QJO_LayoutButtons();"]})


if __name__ == "__main__":
    main()
