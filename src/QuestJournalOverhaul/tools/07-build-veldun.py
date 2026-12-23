r"""The conversion dressed for Vel'dun UI Enderal (Nexus Enderal SE 1098, version 1.7): two files that
win over both mods.

  quest_journal.swf  Vel'dun's OWN journal, its look untouched, with the hooks QJO's DLL calls: the Quests
                     tab opens QJO's page, LB/RB switch tabs, the XP bar shows Enderal's experience, no
                     "4E" in the date, and the Tavern Games stats (all as in 01, on Vel'dun's scripts)
  questjournal.swf   QJO's quest page (02's output) inside Vel'dun's frame: its tabs, XP bar, date and key
                     icons where Vel'dun's journal has them, its parchment for QJO's greys

The quest page holds none of Vel'dun's art: it loads the frame, tab and bar SWFs from the installed mod
at runtime (deardiary_dm/quest_journal/), as Vel'dun's journal does, and imports skyui/buttonArtDD.swf.

Layout, in stage pixels (1280x720). Vel'dun's frame is x 144-1136, y 25-631. QJO's page is drawn at SCALE
and its right side moved RIGHT_SHIFT left, into the gap its double gutter filled. Vel'dun's divider is
part of the frame picture, at x 453, too far left for QJO's list: QJO_BuildFrame shows the picture in
vertical strips, hiding the divider there and showing it at DIVIDER instead.

Sources: <modsDir>/Vel'dun UI Enderal/Interface/quest_journal.swf, as installed; interface/questjournal.swf.
Output:  veldun/interface/ (gitignored: the journal is Vel'dun's; never commit or release it here)
Run:     py -I src/QuestJournalOverhaul/tools/07-build-veldun.py   (after 02)
"""
import importlib.util
import pathlib
import re
import sys
import xml.etree.ElementTree as ET

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))  # py -I drops the script dir
from swfpatch import HERE, MOD, REPO, _frame_placement, _sprite, apply_edits, as2_functions, die, patch_swf, replace_once, tools  # noqa: E402

_spec = importlib.util.spec_from_file_location("journal01", HERE / "01-patch-quest-journal.py")
j01 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(j01)

OUT = MOD / "veldun" / "interface"
PKG = "scripts/__Packages"
# the same source file as the Enderal Knotworks patch, so the same pin
PIN = REPO / "src" / "EnderalKnotworks" / "tools" / "quest_journal.veldun.sha256"


def replace_function(text, name, new):
    """Replace the whole AS2 method `name` (as FFDec indents it) with `new`."""
    hits = list(re.finditer(r"^   function %s\(.*?^   \}\n" % re.escape(name), text, re.M | re.S))
    if len(hits) != 1:
        die(f"function {name}: {len(hits)} matches, expected 1")
    return text[:hits[0].start()] + new + text[hits[0].end():]


# ---------------------------------------------------------------------------------------------
# Vel'dun's journal
# ---------------------------------------------------------------------------------------------
def quests_page(t):
    t = apply_edits(t, [
        ("misc quests present", "      this.bHasMiscQuests = false;\n", "      this.bHasMiscQuests = true;\n"),
        ("startPage: the DLL requests the data",
         '         gfx.io.GameDelegate.call("RequestQuestsData",[this.TitleList],this,"onQuestsDataComplete");\n', ""),
        ("the functions the DLL calls", "   function startPage()\n",
         "   function QJO_LoadQuests()\n   {\n"
         '      gfx.io.GameDelegate.call("RequestQuestsData",[this.TitleList],this,"onQuestsDataComplete");\n'
         '      gfx.io.GameDelegate.call("ToggleShowMiscObjectives",[true]);\n'
         "   }\n"
         "   function QJO_EndPage()\n   {\n"
         '      skse.CloseMenu("Journal Menu");\n'
         '      skse.OpenMenu("QuestMenu");\n'
         "   }\n"
         "   function QJO_ShowOnMap(questTargetID)\n   {\n"
         '      skse.CloseMenu("Journal Menu");\n'
         '      gfx.io.GameDelegate.call("ShowTargetOnMap",[questTargetID]);\n'
         "   }\n"
         "   function startPage()\n")], "Vel'dun QuestsPage")
    return replace_function(t, "onQuestsDataComplete", j01.QP_DATA_NEW)


SHIFT_TAB = r'''   function QJO_ShiftTab(aiStep)
   {
      if(this.bTabsDisabled)
      {
         return undefined;
      }
      this.PageArray[this.iCurrentTab].endPage();
      this.iCurrentTab = (this.iCurrentTab + aiStep + this.TabButtonGroup.length) % this.TabButtonGroup.length;
      if(this.iCurrentTab == 0)
      {
         this.QJO_OpenQuestMenu();
         return undefined;
      }
      this.SwitchPageToFront(this.iCurrentTab,false);
      this.TabButtonGroup.setSelectedButton(this.TabButtonGroup.getButtonAt(this.iCurrentTab));
   }
   function QJO_OpenQuestMenu()
   {
      skse.CloseMenu("Journal Menu");
      skse.OpenMenu("QuestMenu");
   }
'''


def quest_journal(t):
    edits = {what: (what, old, new) for what, old, new in j01.QJ_EDITS}
    pending = edits["RestoreSavedSettings: a tab handed over from QJO's menu wins over the saved one"]
    t = apply_edits(t, [
        pending,
        edits["QJO_OpenTab: the DLL's half of the hand-over"],
        ("the tab helpers", "   function SwitchPageToFront(aiTab, abForceFade)\n",
         SHIFT_TAB + "   function SwitchPageToFront(aiTab, abForceFade)\n"),
        ("onTabClick: the Quests tab opens QJO's menu",
         "      if(event.item == this.QuestsTab)\n      {\n         this.iCurrentTab = 0;\n      }\n",
         "      if(event.item == this.QuestsTab)\n      {\n         this.QJO_OpenQuestMenu();\n"
         "         return undefined;\n      }\n"),
        ("CloseMenu: silent when handing over", "      if(abForceClose != true)\n",
         "      if(abForceClose != true && this.iCurrentTab != 0)\n"),
        # LB/RB, which switch tabs on QJO's page too; LT/RT still work here
        ("the tab hints show LB", "         this.previousTabButton.gotoAndStop(280);\n",
         "         this.previousTabButton.gotoAndStop(274);\n"),
        ("the tab hints show RB", "         this.nextTabButton.gotoAndStop(281);\n",
         "         this.nextTabButton.gotoAndStop(275);\n"),
    ], "Vel'dun Quest_Journal")
    # Vel'dun's two trigger branches are one block repeated
    a = t.find("         else if(details.navEquivalent === _loc3_)\n")
    b = t.find("      }\n      return true;\n   }\n   function CloseMenu(")
    if a < 0 or b < a or t.count("details.navEquivalent === _loc3_") != 1:
        die("Vel'dun handleInput: the tab branches are not where they were")
    return (t[:a]
            + "         else if(details.navEquivalent === _loc3_ || details.navEquivalent === gfx.ui.NavigationCode.GAMEPAD_L1)\n"
              "         {\n            this.QJO_ShiftTab(-1);\n         }\n"
              "         else if(details.navEquivalent === _loc5_ || details.navEquivalent === gfx.ui.NavigationCode.GAMEPAD_R1)\n"
              "         {\n            this.QJO_ShiftTab(1);\n         }\n" + t[b:])


def stats_page(t):
    category, _populate, helpers = j01.SP_EDITS
    return apply_edits(t, [
        category, helpers,
        ("PopulateStatsList: Enderal's tavern rows go to Tavern Games, dead rows go",
         "         this.CategoryList.entryList[arguments[_loc3_ + _loc7_]].stats.push(_loc4_);\n",
         "         if(this.QJO_IsDeadStat(arguments[_loc3_ + _loc10_]))\n         {\n         }\n"
         "         else if(this.QJO_TavernRank(arguments[_loc3_ + _loc10_]) >= 0)\n         {\n"
         "            this.QJO_AddTavernStat(arguments[_loc3_ + _loc10_],arguments[_loc3_ + _loc9_]);\n"
         "         }\n         else\n         {\n"
         "            this.CategoryList.entryList[arguments[_loc3_ + _loc7_]].stats.push(_loc4_);\n"
         "         }\n")], "Vel'dun StatsPage")


def bottom_bar(t):
    # three values Vel'dun's build left on the stack; they do nothing
    t = replace_once(t, "      arguments[0]; //unpopped\n      1; //unpopped\n      this.DateText; //unpopped\n", "",
                     "Vel'dun JournalBottomBar stray pushes")
    return apply_edits(t, j01.BB_EDITS, "Vel'dun JournalBottomBar")


def build_journal(cfg):
    src = pathlib.Path(cfg["modsDir"]) / "Vel'dun UI Enderal" / "Interface" / "quest_journal.swf"
    if not src.is_file():
        die(f"no {src}")
    have = {k + ".as": v for k, v in {
        "QuestsPage": j01.MUST_HAVE["QuestsPage.as"],
        "StatsPage": j01.MUST_HAVE["StatsPage.as"],
        "JournalBottomBar": j01.MUST_HAVE["JournalBottomBar.as"],
        "Quest_Journal": as2_functions(SHIFT_TAB) + [
            "function QJO_OpenTab(aiTab)", "this.iCurrentTab = _root.QJO_PendingTab;", "this.QJO_ShiftTab(-1);",
            "this.QJO_ShiftTab(1);", "this.iCurrentTab != 0", "gotoAndStop(274)", "gotoAndStop(275)"]}.items()}
    patch_swf(cfg, src, OUT / "quest_journal.swf", PIN,
              {f"{PKG}/QuestsPage.as": quests_page, f"{PKG}/Quest_Journal.as": quest_journal,
               f"{PKG}/StatsPage.as": stats_page, f"{PKG}/JournalBottomBar.as": bottom_bar},
              must_have={f"{PKG}/{k}": v for k, v in have.items()},
              must_not_have={f"{PKG}/{k}": v for k, v in j01.MUST_NOT_HAVE.items()})


# ---------------------------------------------------------------------------------------------
# QJO's quest page
# ---------------------------------------------------------------------------------------------
SCALE = 0.88
LEFT, TOP = 125.4, 22.6            # where QJO's own (0, 0) lands
RIGHT_SHIFT = 66                   # QJO px, before SCALE
DIVIDER, DIVIDER_ART, STRIP = 556, 453, 7
PARCHMENT, TITLE = 0xD1C7AE, 0xAAA07A  # Vel'dun's ornament and quest-title colours
TINT = (1.0, 199 / 209, 174 / 209)     # parchment's hue, at full brightness
ORNAMENT = tuple(c / 153 for c in (209, 199, 174))  # QJO's grey 153 -> parchment
PANEL = (29, 26, 23)               # Vel'dun's frame fill

# (left, right, how far the picture is moved) - see the docstring
STRIPS = [(0, DIVIDER_ART - STRIP, 0), (DIVIDER_ART - STRIP, DIVIDER_ART + STRIP, 34),
          (DIVIDER_ART + STRIP, DIVIDER - STRIP, 0), (DIVIDER - STRIP, DIVIDER + STRIP, DIVIDER - DIVIDER_ART),
          (DIVIDER + STRIP, 1280, 0)]

METHODS = r'''   function QJO_StageClip(asName, aiDepth)
   {
      var at = this.QJO_ToLocal(this,0,0);
      var clip = this.createEmptyMovieClip(asName,this.getNextHighestDepth());
      clip._x = at.x;
      clip._y = at.y;
      clip._xscale = 10000 / this._xscale;
      clip._yscale = 10000 / this._yscale;
      if(aiDepth != undefined)
      {
         clip.swapDepths(aiDepth);
      }
      return clip;
   }
   function QJO_Art(aParent, asName, aiDepth, asFile, aX, aY, aScale)
   {
      var clip = aParent.createEmptyMovieClip(asName,aiDepth);
      clip._x = aX;
      clip._y = aY;
      clip._xscale = aScale;
      clip._yscale = aScale;
      clip.createEmptyMovieClip("art",1).loadMovie("deardiary_dm/quest_journal/quest_journal_" + asFile + ".swf");
      return clip;
   }
   function QJO_RectClip(aParent, asName, aiDepth, aX1, aY1, aX2, aY2, aiAlpha)
   {
      var clip = aParent.createEmptyMovieClip(asName,aiDepth);
      clip.beginFill(0,aiAlpha);
      clip.moveTo(aX1,aY1);
      clip.lineTo(aX2,aY1);
      clip.lineTo(aX2,aY2);
      clip.lineTo(aX1,aY2);
      clip.lineTo(aX1,aY1);
      clip.endFill();
      return clip;
   }
   function QJO_Label(aParent, asName, aiDepth, aX, aY, aScale)
   {
      var tag = aParent.attachMovie("QJO_TabLabel",asName,aiDepth);
      tag._x = aX;
      tag._y = aY;
      tag._xscale = aScale;
      tag._yscale = aScale;
      tag.label.autoSize = "left";
      return tag;
   }
   function QJO_BuildFrame()
   {
      var frame = this.QJO_StageClip("QJO_Frame_mc",-16384);
      var strips = [%STRIPS%];
      var i = 0;
      var s;
      while(i < strips.length)
      {
         s = strips[i];
         this.QJO_Art(frame,"bg" + i,i * 2 + 1,"BG",157.1 + s[2],31.3,100).setMask(this.QJO_RectClip(frame,"bgMask" + i,i * 2 + 2,s[0],0,s[1],720,100));
         i += 1;
      }
      this.QJO_Art(frame,"bar",20,"expbar",0,-15,100);
      this.QJO_Art(frame,"fill",21,"expbar_fill",223.4,685.4,54.93).setMask(this.QJO_RectClip(frame,"fillMask",22,0,0,199.4,20,100));
      frame.fillMask._x = 223.4;
      frame.fillMask._y = 682;
      this.QJO_Label(frame,"level",23,202,681,56);
      this.QJO_Label(frame,"date",24,195,656,51);
      this.QJO_Frame = frame;
      this.BackgroundKnotwork.setMask(this.QJO_RectClip(this.QJO_StageClip("QJO_KnotMask_mc"),"box",1,DIVIDER_X,92,1132,604,100));
   }
   function QJO_PaintHeader()
   {
      if(this.QJO_Frame == undefined || this.QJO_aHeader == undefined)
      {
         return undefined;
      }
      this.QJO_Frame.level.label.text = this.QJO_aHeader[0];
      this.QJO_Frame.level._x = 202 - this.QJO_Frame.level._width / 2;
      this.QJO_Frame.date.label.text = this.QJO_aHeader[2];
      this.QJO_Frame.date._xscale = 51;
      this.QJO_Frame.date._xscale = Math.min(51,51 * 228 / this.QJO_Frame.date._width);
      this.QJO_Frame.date._yscale = this.QJO_Frame.date._xscale;
      this.QJO_Frame.date._y = 666 - this.QJO_Frame.date._height / 2;
      this.QJO_Frame.fillMask._xscale = Math.max(0,Math.min(100,this.QJO_aHeader[1] / 1.4));
   }
   function QJO_LayoutButtons()
   {
      var row = [[this.toggleActiveButton,this.toggleActiveText],[this.showMapButton,this.showMapText],[this.showMiscButton,this.showMiscText],[this.hideCompleteButton,this.hideCompletedTextField]];
      var x = 487;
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
            at = this.QJO_ToLocal(this,x,680.5);
            icon._x = at.x;
            icon._y = at.y;
            icon._xscale = 7630 / this._xscale;
            icon._yscale = 7630 / this._yscale;
            x += (icon._currentframe != 28 ? 26 : 42) * 0.763 + 5;
            at = this.QJO_ToLocal(this,x,679);
            tag._x = at.x;
            tag._y = at.y;
            tag._xscale = 9560 / this._xscale;
            tag._yscale = 9560 / this._yscale;
            tag.textColor = 14540253;
            x += tag.textWidth * 0.956 + 24;
         }
         i += 1;
      }
   }
'''.replace("%STRIPS%", ",".join("[%d,%d,%d]" % s for s in STRIPS)).replace("DIVIDER_X", str(DIVIDER + STRIP))

BUILD_TABS = r'''   function QJO_BuildTabs(aContainer, aiActive)
   {
      var keys = ["$QUESTS","$GENERAL STATS","$SYSTEM"];
      var centers = [456.6,642.6,826.6];
      var row = this.QJO_StageClip("QJO_Tabs_mc");
      var i = 0;
      var tab;
      while(i < 3)
      {
         tab = row.createEmptyMovieClip("tab" + i,i + 1);
         tab._x = centers[i];
         this.QJO_RectClip(tab,"hit",1,-85,50,85,90,0);
         this.QJO_Art(tab,"current",2,"menu_push",-126.6,42.5,65.61);
         this.QJO_Art(tab,"over",3,"menu_cov",-126.6,42.5,65.61);
         this.QJO_Label(tab,"tag",4,0,58,67);
         tab.tag.label.text = keys[i];
         tab.tag._x = (- tab.tag._width) / 2;
         tab.tabIndex = i;
         tab.owner = this;
         tab.onRollOver = function()
         {
            if(this.owner.QJO_TabClickable(this.tabIndex))
            {
               this.over._visible = true;
               this.tag._alpha = 80;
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
         tab.current._visible = i == aiActive;
         tab.over._visible = false;
         tab.tag._alpha = i != aiActive ? 40 : 100;
         i += 1;
      }
   }
'''
ON_LOAD = r'''   function onLoad()
   {
      this.MenuHeader_mc._visible = false;
      this.MiscQuestsOverlayBackground_mc._xscale = 150;
      this.QJO_BuildFrame();
      this.QJO_BuildTabs(this,0);
      var hints = [this.QJO_HintLB,this.QJO_HintRB];
      var i = 0;
      var at;
      while(i < 2)
      {
         hints[i].gotoAndStop(274 + i);
         at = this.QJO_ToLocal(this,i != 0 ? 1075 : 179.9,55);
         hints[i]._x = at.x;
         hints[i]._y = at.y;
         hints[i]._xscale = 10000 / this._xscale;
         hints[i]._yscale = 10000 / this._yscale;
         i += 1;
      }
      this.QJO_ShowHints();
      this.QuestsList_mc._y += 5;
      this.QuestTitle.textField.textColor = TITLE;
      this.MiscQuestsScreen.textField.textColor = TITLE;
      this.LocationText.textField.textColor = PARCHMENT;
      var headers = [this.MainQuestHeader,this.CompanionQuestHeader,this.GuildQuestHeader,this.SideQuestHeader,this.CompletedQuestHeader,this.FailedQuestHeader];
      i = 0;
      while(i < headers.length)
      {
         headers[i].QuestHeaderText.textField.textColor = PARCHMENT;
         i += 1;
      }
      this.QJO_PaintHeader();
      this.QJO_LayoutButtons();
   }
'''.replace("TITLE", str(TITLE)).replace("PARCHMENT", str(PARCHMENT))
SET_HEADER = r'''   function SetHeaderInfo(playerLevel, xpProgress, datetime)
   {
      this.QJO_aHeader = [playerLevel,xpProgress,datetime];
      this.QJO_PaintHeader();
   }
'''


def menu_script(t):
    # QJO starts its list 5 px lower (02's LIST_DROP), which this onLoad has to repeat
    if t.count("this.QuestsList_mc._y += 5;") != 1:
        die("02's onLoad no longer drops the quest list by 5")
    for name, new in (("onLoad", METHODS + ON_LOAD), ("QJO_BuildTabs", BUILD_TABS), ("QJO_PaintTabs", PAINT_TABS),
                      ("SetHeaderInfo", SET_HEADER)):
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


def set_color(place, mult, add=(0, 0, 0)):
    """Give a placement a colour transform: rgb multipliers (1.0 = unchanged) and what is added, keeping its
    own multipliers underneath."""
    ct = place.find("colorTransform")
    old = [256, 256, 256, 256]
    if ct is not None:
        if ct.get("hasAddTerms") == "true":
            die("the placement already adds colour")
        if ct.get("hasMultTerms") == "true":
            old = [int(ct.get(k)) for k in ("redMultTerm", "greenMultTerm", "blueMultTerm", "alphaMultTerm")]
        place.remove(ct)
    new = [round(o * m) for o, m in zip(old, mult)] + [old[3]]
    place.set("placeFlagHasColorTransform", "true")
    at = {"type": "CXFORMWITHALPHA", "hasMultTerms": "true", "hasAddTerms": "true", "nbits": "11"}
    at.update(zip(("redMultTerm", "greenMultTerm", "blueMultTerm", "alphaMultTerm"), map(str, new)))
    at.update(zip(("redAddTerm", "greenAddTerm", "blueAddTerm", "alphaAddTerm"), map(str, (*add, 0))))
    ET.SubElement(place, "colorTransform", at)


def move(place, dx=0, dy=0):
    m = place.find("matrix")
    x, y = int(m.get("translateX")) + round(dx * 20), int(m.get("translateY")) + round(dy * 20)
    m.set("translateX", str(x))
    m.set("translateY", str(y))
    m.set("nTranslateBits", str(max(abs(x), abs(y)).bit_length() + 1))


PAGE = "278"
RIGHT_SIDE = [(6, 49), (8, 4), (9, 43), (11, 41), (19, 4), (20, 50), (49, 52), (51, 65), (53, 67), (55, 68), (56, 70),
              (58, 70), (60, 50)]
# the black backdrop, both double gutters, the fade over the list's top, the bottom band
GONE = [(2, 46), (4, 47), (5, 47), (45, 62), (70, 71)]
KEYS = [(71, "hideCompleteButton"), (93, "showMapButton"), (102, "showMiscButton"), (111, "toggleActiveButton")]


def menu_tags(root):
    top = root.find("tags")
    page = _sprite(root, PAGE)
    for depth, char in GONE:
        page.find("subTags").remove(_frame_placement(root, PAGE, 1, depth, char))
    for depth, char in RIGHT_SIDE:
        move(_frame_placement(root, PAGE, 1, depth, char), dx=-RIGHT_SHIFT)
    move(_frame_placement(root, PAGE, 1, 82, 274), dx=-54.7)  # the misc card: centred in the frame
    label = _frame_placement(root, PAGE, 1, 119, 277)
    if label.get("placeFlagHasName") == "true":
        die("the Toggle Active text is already named")
    label.set("placeFlagHasName", "true")
    label.set("name", "toggleActiveText")

    # Vel'dun's key icons (the same frames as QJO's: frame = key code)
    used = [int(v) for t in root.iter("item") for k, v in t.attrib.items()
            if k.lower() in ("shapeid", "spriteid", "characterid", "fontid", "buttonid") and v.isdigit()]
    used += [int(x.text) for t in top if t.get("type", "").startswith("ImportAssets") for x in t.find("tags")]
    keys = max(used) + 1
    imports = [t for t in top if t.get("type", "").startswith("ImportAssets")]
    tag = ET.fromstring(ET.tostring(imports[0]))
    tag.set("url", "skyui\\\\buttonArtDD.swf" if "\\\\" in imports[1].get("url") else "skyui\\buttonArtDD.swf")
    tag.find("tags").find("item").text = str(keys)
    tag.find("names").find("item").text = "ButtonArt"
    top.insert(list(top).index(imports[0]), tag)
    for depth, name in KEYS:
        p = _frame_placement(root, PAGE, 1, depth, 242)
        if p.get("name") != name:
            die(f"depth {depth} is {p.get('name')}, expected {name}")
        p.set("characterId", str(keys))
    # the LB/RB hints are placed here: 02 clones a key icon for them at runtime, which an imported one may not
    # survive (it blanked the page in Ruffle)
    subs = page.find("subTags")
    for depth, name in ((112, "QJO_HintLB"), (113, "QJO_HintRB")):
        if any(x.get("depth") == str(depth) for x in subs):
            die(f"sprite {PAGE} depth {depth} is taken")
        hint = ET.fromstring(ET.tostring(p))
        hint.set("depth", str(depth))
        hint.set("name", name)
        subs.insert(list(subs).index(p) + 1, hint)

    # colours: knotwork, headers and rules in parchment, the quest rows' bars and caps in its hue
    knots = [(PAGE, 20), (PAGE, 60), ("59", 3), ("274", 3), ("274", 7)]
    for sprite, depth in knots:
        set_color(_frame_placement(root, sprite, 1, depth, 50), ORNAMENT)
    for sprite, depth in ((PAGE, 8), (PAGE, 19), ("274", 4)):
        set_color(_frame_placement(root, sprite, 1, depth, 4), TINT)
    boxes = tuple((c - p) / 153 for c, p in zip((209, 199, 174), PANEL))  # black -> the frame's fill
    set_color(_frame_placement(root, "55", 1, 1, 54), boxes, PANEL)
    set_color(_frame_placement(root, "274", 1, 1, 245), boxes, PANEL)
    for frame, depth, char in ((1, 1, 1), (2, 1, None), (7, 1, 7), (8, 1, None), (1, 3, 4), (7, 3, 9)):
        set_color(_frame_placement(root, "10", frame, depth, char), TINT)
    set_color(_frame_placement(root, PAGE, 1, 53, 67), tuple(c / 153 for c in (125, 119, 103)))  # the ribbon
    set_color(_frame_placement(root, PAGE, 1, 55, 68), TINT)

    # the whole page, scaled into the frame
    m = [t for t in top if t.get("type", "").startswith("PlaceObject") and t.get("name") == "QuestJournal_mc"][0].find("matrix")
    if (m.get("translateX"), m.get("translateY"), m.get("hasScale")) != ("13549", "6814", "false"):
        die("QuestJournal_mc is not where it was")
    x, y = round((LEFT + SCALE * 13549 / 20) * 20), round((TOP + SCALE * 6814 / 20) * 20)
    for k, v in (("hasScale", "true"), ("scaleX", str(SCALE)), ("scaleY", str(SCALE)), ("nScaleBits", "18"),
                 ("translateX", str(x)), ("translateY", str(y)), ("nTranslateBits", "16")):
        m.set(k, v)


def build_menu(cfg):
    patch_swf(cfg, MOD / "interface" / "questjournal.swf", OUT / "questjournal.swf", None,
              {f"{PKG}/QuestJournal.as": menu_script}, tag_fn=menu_tags,
              must_have={f"{PKG}/QuestJournal.as": as2_functions(METHODS + BUILD_TABS + PAINT_TABS + ON_LOAD)
                         + ['"deardiary_dm/quest_journal/quest_journal_"', "this.QJO_aHeader = [playerLevel,xpProgress,datetime];"]},
              must_not_have={f"{PKG}/QuestJournal.as": ["this.QJO_PlaceHeader("]})


if __name__ == "__main__":
    config = tools("modsDir", "gameDataDir")
    build_journal(config)
    build_menu(config)
