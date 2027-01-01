r"""The conversion dressed for Vel'dun UI Enderal (Nexus Enderal SE 1098, version 1.7): two files that
win over both mods.

  quest_journal.swf  Vel'dun's OWN journal, its look untouched, with the hooks QJO's DLL calls: the Quests
                     tab opens QJO's page, LT/RT switch tabs, the XP bar shows Enderal's experience, no
                     "4E" in the date, and the Tavern Games stats (all as in 01, on Vel'dun's scripts)
  questjournal.swf   QJO's quest page (02's output) inside Vel'dun's frame: its tabs, XP bar, date and key
                     icons where Vel'dun's journal has them, its parchment for QJO's greys

The quest page holds none of Vel'dun's art: it loads the frame, tab and bar SWFs from the installed mod
at runtime (deardiary_dm/quest_journal/), as Vel'dun's journal does, and imports skyui/buttonArtDD.swf.

Since 2026-12-31 (user) it needs Enderal Knotworks' Vel'dun patch and, through it, Jelidity's Knotwork: the quest page
draws every quest's piece from that patch's jelidity/knotwork.swf (Nithog's redrawn ones among them), by the ID its INI
gives the quest, so players can change it (questpage.py's knotwork part). Section headers, and pieces other mods'
quests/*.json name, still come from QJO's own endpieces. 03 writes the patch's quests/enderal.json.

Layout, in stage pixels (1280x720). Vel'dun's frame is x 144-1136, y 25-631. QJO's page is drawn at SCALE
and its right side moved RIGHT_SHIFT left, into the gap its double gutter filled. Vel'dun's divider is
part of the frame picture, at x 453, too far left for QJO's list: QJO_BuildFrame shows the picture in
vertical strips, hiding the divider there and showing it at DIVIDER instead.
The outer strips run far past the stage (FAR): Vel'dun's "expanded" picture is a plain 2000 px wide backdrop, and a
screen wider than 16:9 shows what lies beside the stage (taller: above and below it). Masks that ended at the
stage's edge cut it off there on the Quests tab alone (user, 2027-01-01).
That picture still ends at x -353 and 1647, short of a 32:9 screen's -640 and 1920, so BOTH files show its plain edge
again past each end (ENDS). Vel'dun's small card falls outside those strips, so they stay empty with it.

Sources: <modsDir>/Vel'dun UI Enderal/Interface/quest_journal.swf, as installed; base/questjournal.swf (02);
         src/EnderalKnotworks/veldun/interface/jelidity/knotwork.swf (that mod's 02), only measured: re-run after redrawing one.
Output:  veldun/interface/ (gitignored: the journal is Vel'dun's; never commit or release it here)
Run:     py -I src/QuestJournalOverhaul/tools/07-build-veldun.py   (after 02, and after 06)
"""
import importlib.util
import pathlib
import sys
import tempfile
import xml.etree.ElementTree as ET

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))  # py -I drops the script dir
from questpage import (GONE, PAGE, RIGHT_SIDE, add_hints, add_knot_clips, dress_script, knot_methods, knot_script,  # noqa: E402
                       name_toggle_text, next_id, replace_function, scale_page, title_script, widen_text)
from swfpatch import (HERE, MOD, REPO, _frame_placement, _sprite, apply_edits, as2_functions, die, ffdec, move, patch_swf, pin_source,  # noqa: E402
                      replace_once, tools)

_spec = importlib.util.spec_from_file_location("journal01", HERE / "01-patch-quest-journal.py")
j01 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(j01)

OUT = MOD / "veldun" / "interface"
PKG = "scripts/__Packages"
PARCHMENT, TITLE = 0xD1C7AE, 0xAAA07A  # Vel'dun's ornament and quest-title colours
PARCHMENT_DIM = 0x9D9583               # parchment at 3/4 brightness: finished objectives
TAB_ALPHA = 50                          # an unselected tab: parchment as bright as Vel'dun's white at 40
# the same source file as the Enderal Knotworks patch, so the same pin
PIN = REPO / "src" / "EnderalKnotworks" / "tools" / "quest_journal.veldun.sha256"


FAR = 2000                         # past every edge a screen can show: 32:9 reaches 640 px beside the stage
# strips of the frame picture past the ends of the expanded one: (left, right, how far the picture is moved)
LEFT_END, RIGHT_END = -352, 1644
ENDS = [(-FAR, LEFT_END, -470), (RIGHT_END, 1280 + FAR, 480)]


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


# Vel'dun's Background clip loads the picture into itself, so it cannot be masked: journal_tags moves it out of sight
# and this shows the picture in strips, under the clip's name, because its scripts set
# Background._alpha from the player's fJournalAlpha. The journal draws 15 px above its own coordinates.
JOURNAL_BACK = r'''   function onLoad()
   {
      var back = this.createEmptyMovieClip("Background",this.getNextHighestDepth());
      back.swapDepths(-16384);
      var strips = [%STRIPS%];
      var i = 0;
      var s;
      var art;
      var box;
      while(i < strips.length)
      {
         s = strips[i];
         art = back.createEmptyMovieClip("bg" + i,i * 2 + 1);
         art._x = 157.1 + s[2];
         art._y = 46.3;
         art.createEmptyMovieClip("art",1).loadMovie("deardiary_dm/quest_journal/quest_journal_BG.swf");
         box = back.createEmptyMovieClip("bgMask" + i,i * 2 + 2);
         box.beginFill(0,100);
         box.moveTo(s[0],%TOP%);
         box.lineTo(s[1],%TOP%);
         box.lineTo(s[1],%BOTTOM%);
         box.lineTo(s[0],%BOTTOM%);
         box.lineTo(s[0],%TOP%);
         box.endFill();
         art.setMask(box);
         i += 1;
      }
   }
'''.replace("%STRIPS%", ",".join("[%d,%d,%d]" % s for s in (ENDS[0], (LEFT_END, RIGHT_END, 0), ENDS[1]))).replace(
    "%TOP%", str(-FAR)).replace("%BOTTOM%", str(720 + FAR))


def quest_journal(t):
    edits = {what: (what, old, new) for what, old, new in j01.QJ_EDITS}
    pending = edits["RestoreSavedSettings: a tab handed over from QJO's menu wins over the saved one"]
    t = apply_edits(t, [
        pending,
        edits["QJO_OpenTab: the DLL's half of the hand-over"],
        ("the tab helpers", "   function SwitchPageToFront(aiTab, abForceFade)\n",
         JOURNAL_BACK + SHIFT_TAB + "   function SwitchPageToFront(aiTab, abForceFade)\n"),
        ("onTabClick: the Quests tab opens QJO's menu",
         "      if(event.item == this.QuestsTab)\n      {\n         this.iCurrentTab = 0;\n      }\n",
         "      if(event.item == this.QuestsTab)\n      {\n         this.QJO_OpenQuestMenu();\n"
         "         return undefined;\n      }\n"),
        ("CloseMenu: silent when handing over", "      if(abForceClose != true)\n",
         "      if(abForceClose != true && this.iCurrentTab != 0)\n"),
    ], "Vel'dun Quest_Journal")
    # Vel'dun's two trigger branches are one block repeated
    a = t.find("         else if(details.navEquivalent === _loc3_)\n")
    b = t.find("      }\n      return true;\n   }\n   function CloseMenu(")
    if a < 0 or b < a or t.count("details.navEquivalent === _loc3_") != 1:
        die("Vel'dun handleInput: the tab branches are not where they were")
    return (t[:a]
            + "         else if(details.navEquivalent === _loc3_)\n"
              "         {\n            this.QJO_ShiftTab(-1);\n         }\n"
              "         else if(details.navEquivalent === _loc5_)\n"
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


def recolour_text(root, char, old):
    """Turn the text field `char`, now `old` ("rrggbb"), parchment: its colour and the one in its initial text."""
    field = [t for t in root.iter("item") if t.get("type") == "DefineEditTextTag" and t.get("characterID") == char][0]
    colour, new = field.find("textColor"), f"{PARCHMENT:06x}"
    if "".join(f"{int(colour.get(k)):02x}" for k in ("red", "green", "blue")) != old:
        die(f"Vel'dun's text field {char} is not #{old}")
    for n, k in enumerate(("red", "green", "blue")):
        colour.set(k, str(int(new[2 * n:2 * n + 2], 16)))
    field.set("initialText", replace_once(field.get("initialText"), f'color="#{old}"', f'color="#{new}"', f"text field {char}"))


def journal_tags(root):
    """The unselected tabs and the date in parchment, as on the quest page, or they would change colour when the
    menus hand over (user, 2026-12-24). The selected tab is a field of its own (280) and stays white."""
    j01.add_category_row(root)
    recolour_text(root, "276", "ffffff")   # up, over
    recolour_text(root, "277", "ffffff")   # disabled
    recolour_text(root, "283", "cccccc")   # the date
    place = _frame_placement(root, "281", 1, 5, 276).find("colorTransform")
    if place.get("alphaMultTerm") != "102":
        die("Vel'dun's unselected tab is not at 40%")
    place.set("alphaMultTerm", str(round(256 * TAB_ALPHA / 100)))
    back = _frame_placement(root, "303", 1, 1, 299)
    m = back.find("matrix")
    if (back.get("name"), m.get("translateX"), m.get("translateY")) != ("Background", "3142", "926"):
        die("Vel'dun's background is not where it was")
    back.set("name", "QJO_StockBack")
    move(back, dx=10000)               # out of sight: JOURNAL_BACK draws it


def journal_source(cfg):
    src = pathlib.Path(cfg["modsDir"]) / "Vel'dun UI Enderal" / "Interface" / "quest_journal.swf"
    if not src.is_file():
        die(f"no {src}")
    pin_source(src, PIN)
    return src


def build_journal(cfg):
    src = journal_source(cfg)
    have = {k + ".as": v for k, v in {
        "QuestsPage": j01.MUST_HAVE["QuestsPage.as"],
        "StatsPage": j01.MUST_HAVE["StatsPage.as"],
        "JournalBottomBar": j01.MUST_HAVE["JournalBottomBar.as"],
        "Quest_Journal": as2_functions(JOURNAL_BACK + SHIFT_TAB) + [
            "function QJO_OpenTab(aiTab)", "this.iCurrentTab = _root.QJO_PendingTab;", "this.QJO_ShiftTab(-1);",
            "this.QJO_ShiftTab(1);", "this.iCurrentTab != 0"]}.items()}
    patch_swf(cfg, src, OUT / "quest_journal.swf", PIN,
              {f"{PKG}/QuestsPage.as": quests_page, f"{PKG}/Quest_Journal.as": quest_journal,
               f"{PKG}/StatsPage.as": stats_page, f"{PKG}/JournalBottomBar.as": bottom_bar},
              must_have={f"{PKG}/{k}": v for k, v in have.items()},
              must_not_have={f"{PKG}/{k}": v for k, v in j01.MUST_NOT_HAVE.items()},
              tag_fn=journal_tags)


# ---------------------------------------------------------------------------------------------
# QJO's quest page
# ---------------------------------------------------------------------------------------------
KNOTWORKS = REPO / "src" / "EnderalKnotworks" / "veldun" / "interface" / "jelidity" / "knotwork.swf"
VELDUN_BRACKET = -2885             # twips: where Vel'dun's pieces end (QJO's: -2348)
SCALE = 0.88
LEFT, TOP = 125.4, 22.6            # where QJO's own (0, 0) lands
RIGHT_SHIFT = 66                   # QJO px, before SCALE
TEXT_LEFT = 18                     # QJO px: the quest text starts this much nearer the divider, so the gap between them is
                                   # the one between an active quest's border and the divider (user, 2026-12-23)
FIELD_END = 430                    # page px: where QJO's own field for the quest title ends; the frame leaves it room
DIVIDER, DIVIDER_ART, STRIP = 556, 453, 7
TINT = (1.0, 199 / 209, 174 / 209)     # parchment's hue, at full brightness
ORNAMENT = tuple(c / 153 for c in (209, 199, 174))  # QJO's grey 153 -> parchment
SHIELD_FACE = 198                       # the pale grey of 05's difficulty shields
PANEL = (29, 26, 23)               # Vel'dun's frame fill

OVERLAY = 250                      # %: the misc screen's dimming, 1532 x 795 px on the stage at 100, covers 32:9 and 16:10
# (left, right, how far the picture is moved) - see the docstring
STRIPS = [ENDS[0], (LEFT_END, DIVIDER_ART - STRIP, 0), (DIVIDER_ART - STRIP, DIVIDER_ART + STRIP, 34),
          (DIVIDER_ART + STRIP, DIVIDER - STRIP, 0), (DIVIDER - STRIP, DIVIDER + STRIP, DIVIDER - DIVIDER_ART),
          (DIVIDER + STRIP, RIGHT_END, 0), ENDS[1]]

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
   function QJO_SetText(aField, aText)
   {
      var format = aField.getTextFormat();
      aField.textAutoSize = "shrink";
      aField.text = aText;
      aField.setTextFormat(format);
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
         this.QJO_Art(frame,"bg" + i,i * 2 + 1,"BG",157.1 + s[2],31.3,100).setMask(this.QJO_RectClip(frame,"bgMask" + i,i * 2 + 2,s[0],%TOP%,s[1],%BOTTOM%,100));
         i += 1;
      }
      this.QJO_Art(frame,"bar",20,"expbar",0,-15,100);
      this.QJO_Art(frame,"fill",21,"expbar_fill",223.4,685.4,54.93).setMask(this.QJO_RectClip(frame,"fillMask",22,0,0,199.4,20,100));
      frame.fillMask._y = 682;
      var level = frame.attachMovie("QJO_StockLevel","level",23);
      level._x = 650;
      level._y = 638.5;
      frame.attachMovie("QJO_StockDate","date",24)._y = 713.5;
      this.QJO_Frame = frame;
      this.BackgroundKnotwork.setMask(this.QJO_RectClip(this.QJO_StageClip("QJO_KnotMask_mc"),"box",1,DIVIDER_X,92,1132,604,100));
      this.QJO_BackJel.setMask(this.QJO_RectClip(this.QJO_StageClip("QJO_KnotMask2_mc"),"box",1,DIVIDER_X,92,1132,604,100));
   }
   function QJO_PaintHeader()
   {
      if(this.QJO_Frame == undefined || this.QJO_aHeader == undefined)
      {
         return undefined;
      }
      this.QJO_SetText(this.QJO_Frame.level.label,String(this.QJO_aHeader[0]));
      this.QJO_SetText(this.QJO_Frame.date.label,String(this.QJO_aHeader[2]));
      var step = Math.floor(Shared.GlobalFunc.Lerp(140,1,0,100,Math.min(100,Math.max(0,this.QJO_aHeader[1] / 1.4))));
      this.QJO_Frame.fillMask._x = 223.4 - (step - 1) * 1.42822;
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
'''.replace("%STRIPS%", ",".join("[%d,%d,%d]" % s for s in STRIPS)).replace("%TOP%", str(-FAR)).replace("%BOTTOM%", str(720 + FAR)).replace("DIVIDER_X", str(DIVIDER + STRIP))

# Vel'dun's own tabs (JournalTab, sprite 281): each at its own x, its label the journal's own text field, or the
# labels shift when the page hands over (user, 2026-12-23: a look-alike label centred by script moved them).
# Its journal draws the tabs at stage y 52.5.
BUILD_TABS = r'''   function QJO_BuildTabs(aContainer, aiActive)
   {
      var keys = ["$QUESTS","$GENERAL STATS","$SYSTEM"];
      var lefts = [380,566.05,750];
      var row = this.QJO_StageClip("QJO_Tabs_mc");
      var i = 0;
      var tab;
      while(i < 3)
      {
         tab = row.createEmptyMovieClip("tab" + i,i + 1);
         tab._x = lefts[i];
         tab._y = 52.5;
         this.QJO_RectClip(tab,"hit",1,-8,-3,162,38,0);
         this.QJO_Art(tab,"current",2,"menu_push",-50,-10,65.61);
         this.QJO_Art(tab,"over",3,"menu_cov",-50,-10,65.61);
         tab.attachMovie("QJO_StockLabel","tag",4).label.text = keys[i];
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
         tab.tag._alpha = i != aiActive ? TAB_ALPHA : 100;
         tab.tag.label.textColor = i != aiActive ? PARCHMENT : 16777215;
         i += 1;
      }
   }
'''.replace("TAB_ALPHA", str(TAB_ALPHA)).replace("PARCHMENT", str(PARCHMENT))
ON_LOAD = r'''   function onLoad()
   {
      this.QJO_PlaceTitle();
      this.MenuHeader_mc._visible = false;
      this.MiscQuestsOverlayBackground_mc._xscale = OVERLAY;
      this.MiscQuestsOverlayBackground_mc._yscale = OVERLAY;
      this.QJO_BuildFrame();
      this.QJO_BuildTabs(this,0);
      var hints = [this.QJO_HintLT,this.QJO_HintRT];
      var i = 0;
      var at;
      while(i < 2)
      {
         hints[i].gotoAndStop(280 + i);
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
'''.replace("TITLE", str(TITLE)).replace("PARCHMENT", str(PARCHMENT)).replace("OVERLAY", str(OVERLAY))
SET_HEADER = r'''   function SetHeaderInfo(playerLevel, xpProgress, datetime)
   {
      this.QJO_aHeader = [playerLevel,xpProgress,datetime];
      this.QJO_PaintHeader();
   }
'''


def objective_colours(t):
    """Objectives in parchment, not QJO's grey, on the frame's dark fill (user, 2026-12-24).
    Misc screen: QJO sets the grey twice, building a row and when the pointer leaves it; hover stays white.
    Quest page: an active quest's open objectives stay white, an inactive one's are parchment, and completed
    and failed ones dim parchment (QJO gave those the inactive grey)."""
    grey, ours = "textColor = 10066329;\n", f"textColor = {PARCHMENT};\n"
    row, count = "_loc2_.ObjectiveText.textField.", "         this.miscObjectivesListHeight += 1;\n"
    out = "   function onMiscObjectiveRollOut(objectiveClip, objective)\n   {\n      objectiveClip.ObjectiveText.textField."
    done = '         if(_loc3_[_loc9_].completed == "1")\n'
    shown = '               _loc2_.ObjectiveStatus.gotoAndStop("displayed");\n'
    return apply_edits(t, [("misc row", row + grey + count, row + ours + count),
                           ("misc row after hover", out + grey, out + ours),
                           ("finished objective", row + grey + done, row + f"textColor = {PARCHMENT_DIM};\n" + done),
                           ("inactive objective", shown, shown + "               " + row + ours)], "objective colours:")


def menu_script(t, place_title):
    t = objective_colours(t)
    t = dress_script(t, [("onLoad", METHODS + BUILD_TABS + PAINT_TABS + place_title + ON_LOAD), ("SetHeaderInfo", SET_HEADER)])
    return knot_script(title_script(t))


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


KEYS = [(71, "hideCompleteButton"), (93, "showMapButton"), (102, "showMiscButton"), (111, "toggleActiveButton")]


def export_sprite(root, label, place, linkage):
    """Export a sprite holding the text field `label`, placed as `place` and named "label"."""
    top = root.find("tags")
    char = next_id(root)
    label, place = (ET.fromstring(ET.tostring(x)) for x in (label, place))
    label.set("characterID", str(char))
    for k, v in (("characterId", str(char)), ("depth", "1"), ("name", "label")):
        place.set(k, v)
    sprite = ET.fromstring(
        f'<item type="DefineSpriteTag" forceWriteAsLong="true" frameCount="1" hasEndTag="true" spriteId="{char + 1}"><subTags>'
        '<item type="ShowFrameTag" forceWriteAsLong="false" /></subTags></item>')
    sprite.find("subTags").insert(0, place)
    export = ET.fromstring(f'<item type="ExportAssetsTag" forceWriteAsLong="true"><tags><item>{char + 1}</item></tags>'
                           f'<names><item>{linkage}</item></names></item>')
    at = list(top).index(_sprite(root, PAGE))
    for n, tag in enumerate((label, sprite, export)):
        top.insert(at + n, tag)


# Vel'dun's date and level number: (linkage, journal sprite, depth, its text field, its place there in twips). The
# journal's bottom bar draws at stage (0, 713.5) and its level clip at (650, 638.5); QJO_BuildFrame puts these there.
BAR_FIELDS = [("QJO_StockDate", "297", 4, "283", ("3160", "-1175")), ("QJO_StockLevel", "296", 14, "295", ("-9163", "813"))]


def stock_bar_text(root, journal, font):
    """Export the bar's two text fields exactly as the journal places them, scale and shadow included. Look-alikes were
    brighter, a different size and 3 px off, which showed on a tab switch (user, 2026-12-23)."""
    for linkage, sprite, depth, field, at in BAR_FIELDS:
        place = _frame_placement(journal, sprite, 1, depth, int(field))
        m = place.find("matrix")
        if (m.get("translateX"), m.get("translateY")) != at:
            die(f"Vel'dun's bar text {field} moved: {m.attrib}")
        label = [t for t in journal.iter("item") if t.get("type") == "DefineEditTextTag" and t.get("characterID") == field][0]
        if "$EverywhereMediumFont" not in label.get("initialText"):
            die(f"Vel'dun's bar text {field} is not in the medium font")
        label.set("fontId", font)
        export_sprite(root, label, place, linkage)
    m = _frame_placement(journal, "297", 1, 5, 296).find("matrix")
    bar = _frame_placement(journal, "303", 1, 6, 297).find("matrix")
    if [x.get(k) for x in (m, bar) for k in ("translateX", "translateY")] != ["13000", "-1500", "0", "14570"]:
        die("Vel'dun's bottom bar moved")


def stock_label(root, journal):
    """Export QJO_StockLabel: the journal's own tab text field, where its tab places it."""
    def field(char):
        return [t for t in journal.iter("item") if t.get("type") == "DefineEditTextTag" and t.get("characterID") == char][0]

    tab = _sprite(journal, "281")
    spots = [(p.get("characterId"), p.find("matrix").get("translateX"), p.find("matrix").get("translateY"))
             for p in tab.find("subTags") if p.get("name") == "textField" and p.get("characterId")]
    if spots != [("276", "-740", "105")] * 2 + [("277", "-740", "105"), ("280", "-740", "105")]:
        die(f"Vel'dun's tab labels moved: {spots}")
    if field("276").get("initialText") != field("280").get("initialText"):
        die("Vel'dun's tab label is not the same in every state")
    top = root.find("tags")
    font = [t.find("tags").find("item").text for t in top if t.get("type", "").startswith("ImportAssets")
            and [n.text for n in t.find("names")] == ["$EverywhereMediumFont"]]
    if len(font) != 1 or "$EverywhereMediumFont" not in field("276").get("initialText"):
        die("Vel'dun's tab label is not in the medium font")
    place = ET.fromstring(
        '<item type="PlaceObject2Tag" characterId="0" depth="1" forceWriteAsLong="false" placeFlagHasCharacter="true" '
        'placeFlagHasClipActions="false" placeFlagHasClipDepth="false" placeFlagHasColorTransform="false" placeFlagHasMatrix="true" '
        'placeFlagHasName="true" name="label" placeFlagHasRatio="false" placeFlagMove="false"><matrix type="MATRIX" hasRotate="false" '
        'hasScale="false" nRotateBits="0" nScaleBits="0" nTranslateBits="11" translateX="-740" translateY="105" /></item>')
    label = field("276")
    label.set("fontId", font[0])
    export_sprite(root, label, place, "QJO_StockLabel")
    stock_bar_text(root, journal, font[0])


def menu_tags(root, journal):
    top = root.find("tags")
    page = _sprite(root, PAGE)
    for depth, char in GONE:
        page.find("subTags").remove(_frame_placement(root, PAGE, 1, depth, char))
    for depth, char in RIGHT_SIDE:
        move(_frame_placement(root, PAGE, 1, depth, char), dx=-RIGHT_SHIFT)
    add_knot_clips(root, VELDUN_BRACKET)  # already parchment, so left out of `knots` below
    widen_text(root, TEXT_LEFT)
    move(_frame_placement(root, PAGE, 1, 82, 274), dx=-54.7)  # the misc card: centred in the frame
    name_toggle_text(root)

    # Vel'dun's key icons (the same frames as QJO's: frame = key code)
    keys = next_id(root)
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
    add_hints(root, p)

    stock_label(root, journal)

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
    # the difficulty shield, inverted: black ink -> parchment, its face grey (SHIELD_FACE) -> the frame's fill,
    # because everything else here is parchment on dark and nothing is black (user, 2026-12-23)
    parchment = (209, 199, 174)
    set_color(_frame_placement(root, PAGE, 1, 55, 68), tuple((p - c) / SHIELD_FACE for c, p in zip(parchment, PANEL)), parchment)

    # the whole page, scaled into the frame
    scale_page(root, SCALE, (LEFT + SCALE * 13549 / 20, TOP + SCALE * 6814 / 20))


def build_menu(cfg):
    if not KNOTWORKS.is_file():
        die(f"no {KNOTWORKS}: run Enderal Knotworks' 02 first")
    place_title = knot_methods(cfg, TEXT_LEFT, FIELD_END, KNOTWORKS, VELDUN_BRACKET, own_ids=False)
    with tempfile.TemporaryDirectory(prefix="qjo-vel-") as tmp:
        ffdec(cfg, "-swf2xml", str(journal_source(cfg)), str(pathlib.Path(tmp) / "j.xml"))
        journal = ET.parse(pathlib.Path(tmp) / "j.xml").getroot()
    recolour_text(journal, "283", "cccccc")  # the date, as in the journal itself
    patch_swf(cfg, MOD / "base" / "questjournal.swf", OUT / "questjournal.swf", None,
              {f"{PKG}/QuestJournal.as": lambda t: menu_script(t, place_title)}, tag_fn=lambda root: menu_tags(root, journal),
              must_have={f"{PKG}/QuestJournal.as": as2_functions(METHODS + BUILD_TABS + PAINT_TABS + place_title + ON_LOAD)
                         + ['"deardiary_dm/quest_journal/quest_journal_"', "this.QJO_ShowKnot(quest);", "this.QJO_InitKnot();",
                            "this.QJO_BackJel.setMask(", "this.QJO_aHeader = [playerLevel,xpProgress,datetime];"]})


if __name__ == "__main__":
    config = tools("modsDir", "gameDataDir")
    build_journal(config)
    build_menu(config)
