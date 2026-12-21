"""Port Quest Journal Overhaul's hooks into ENDERAL's own quest_journal.swf.

QJO ships a quest_journal.swf built on SkyUI 5.2. Enderal 2.1.4.4 ships its own loose copy, which
is SkyUI 6.11 SE with Enderal changes to SystemPage and OptionStepper. Shipping QJO's would revert
all of that, so this script transplants QJO's edits into Enderal's movie instead:

  QuestsPage   - QJO_LoadQuests / QJO_EndPage / QJO_ShowOnMap, the three functions the DLL invokes
                 at _root.QuestJournalFader.Menu_mc.QuestsFader.Page_mc.*
               - onQuestsDataComplete: QJO's body (misc quest always active, request every
                 quest's objectives so the DLL can read them out of TitleList.entryList; no
                 sort, divider or upper-casing, which would hand the DLL a different list)
               - startPage no longer requests the quest data itself (the DLL does, via
                 QJO_LoadQuests); the title-list listeners move to onLoad as in QJO
  StatsPage    - a Tavern Games category for the rows Enderal's Papyrus adds (tavern.py)
  Quest_Journal - switching to the Quests tab (mouse, LT/RT, tab focus) closes the journal and
                 opens QJO's "QuestMenu" instead; no close sound when leaving from that tab
               - QJO_OpenTab / RestoreSavedSettings: QJO's menu hands back to General Stats or
                 System through _root.QJO_PendingTab (the DLL's SwitchJournalTab)
               - LB/RB switch tabs too, as they do in QJO's menu

Every edit is anchored on Enderal's decompiled text and must match exactly once. After the import
the result is re-exported and every other script is checked to be byte-identical to stock.

Run:  py -I src/QuestJournalOverhaul/tools/01-patch-quest-journal.py
Needs tools.json keys: ffdec (ffdec-cli.jar), gameDataDir.
"""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))  # py -I drops the script dir
from swfpatch import HERE, MOD, die, patch_swf, replace_once, tools  # noqa: E402
import journalheader  # noqa: E402
import tavern  # noqa: E402

OUT_SWF = MOD / "interface" / "quest_journal.swf"
PKG = "scripts/__Packages"


# ---------------------------------------------------------------------------------------------
# QuestsPage
# ---------------------------------------------------------------------------------------------
QP_EDITS = [
    ("constructor: misc quests present",
     "      this.bHasMiscQuests = false;\n      this.bUpdated = false;\n",
     "      this.bHasMiscQuests = true;\n      this.bUpdated = false;\n"),

    ("onLoad: title-list listeners registered once, input off until the page starts",
     '      this.ObjectiveList.addEventListener("itemPress",this,"onObjectiveListSelect");\n'
     '      this.ObjectiveList.addEventListener("selectionChange",this,"onObjectiveListHighlight");\n'
     "   }\n   function startPage()\n",
     '      this.TitleList.addEventListener("itemPress",this,"onTitleListSelect");\n'
     '      this.TitleList.addEventListener("listMovedUp",this,"onTitleListMoveUp");\n'
     '      this.TitleList.addEventListener("listMovedDown",this,"onTitleListMoveDown");\n'
     '      this.TitleList.addEventListener("selectionChange",this,"onTitleListMouseSelectionChange");\n'
     "      this.TitleList.disableInput = true;\n"
     '      this.ObjectiveList.addEventListener("itemPress",this,"onObjectiveListSelect");\n'
     '      this.ObjectiveList.addEventListener("selectionChange",this,"onObjectiveListHighlight");\n'
     "   }\n"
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
     "   function startPage()\n"),

    ("startPage: no data request of its own, no per-start listeners",
     "      if(!this.bUpdated)\n      {\n"
     '         gfx.io.GameDelegate.call("RequestQuestsData",[this.TitleList],this,"onQuestsDataComplete");\n'
     "         this.ToggleActiveButton = this.BottomBar_mc.Buttons[0];\n",
     "      if(!this.bUpdated)\n      {\n"
     "         this.ToggleActiveButton = this.BottomBar_mc.Buttons[0];\n"),

    ("startPage: listeners moved to onLoad",
     "      this.onQuestHighlight();\n"
     '      this.TitleList.addEventListener("itemPress",this,"onTitleListSelect");\n'
     '      this.TitleList.addEventListener("listMovedUp",this,"onTitleListMoveUp");\n'
     '      this.TitleList.addEventListener("listMovedDown",this,"onTitleListMoveDown");\n'
     '      this.TitleList.addEventListener("selectionChange",this,"onTitleListMouseSelectionChange");\n'
     "      this.SwitchFocusToTitles();\n",
     "      this.onQuestHighlight();\n"
     "      this.TitleList.disableInput = false;\n"
     "      this.SwitchFocusToTitles();\n"),

    ("endPage: keep the onLoad listeners, disable input",
     "   function endPage()\n   {\n"
     '      this.TitleList.removeEventListener("itemPress",this,"onTitleListSelect");\n'
     '      this.TitleList.removeEventListener("listMovedUp",this,"onTitleListMoveUp");\n'
     '      this.TitleList.removeEventListener("listMovedDown",this,"onTitleListMoveDown");\n'
     '      this.TitleList.removeEventListener("selectionChange",this,"onTitleListMouseSelectionChange");\n'
     "      this.BottomBar_mc.removeAllEventListeners();\n",
     "   function endPage()\n   {\n"
     "      this.TitleList.disableInput = true;\n"
     "      this.BottomBar_mc.removeAllEventListeners();\n"),
]

QP_DATA_OLD_START = "   function onQuestsDataComplete(auiSavedFormID, auiSavedInstance, abAddMiscQuest, abMiscQuestActive, abAllowShowOnMap)\n"
QP_DATA_OLD_END = "   function completedQuestSort(aObj1, aObj2)\n"
QP_DATA_NEW = (
    QP_DATA_OLD_START
    + "   {\n"
    "      this.bAllowShowOnMap = abAllowShowOnMap;\n"
    "      abMiscQuestActive = true;\n"
    "      if(abAddMiscQuest)\n      {\n"
    '         this.TitleList.entryList.push({text:"$MISCELLANEOUS",formID:0,instance:0,active:true,completed:false,type:0});\n'
    "         this.bHasMiscQuests = true;\n"
    "      }\n"
    "      var _loc7_ = 0;\n"
    "      while(_loc7_ < this.TitleList.entryList.length)\n      {\n"
    "         this.TitleList.iSelectedIndex = _loc7_;\n"
    "         if(this.TitleList.selectedEntry.description == undefined)\n         {\n"
    '            gfx.io.GameDelegate.call("RequestObjectivesData",[]);\n'
    "         }\n"
    "         _loc7_ += 1;\n"
    "      }\n"
    "   }\n"
)

# ---------------------------------------------------------------------------------------------
# Quest_Journal
# ---------------------------------------------------------------------------------------------
# The General Stats and System layouts, in STAGE coordinates taken from QJO's quest page: the list's
# rows end at x 453 (QJO's selector bar), 40 apart, the block centred between the rules (y 351.5; the
# user's call, 2026-12-21: it started at y 120), with QJO's two gutter rules at x 510 and
# 570 (drawn in QJO_BuildChrome). The right-hand content (the stat rows, every System panel) moves
# 140 right, so it starts past the gutter where QJO's quest text does (x ~627), and General Stats gets
# QJO's section title and rule above its rows. The stock double divider goes, and with it the stats
# page's glow behind the carousel (both unnamed in the SWF; see INSTANCE_NAMES).
SYSTEM_PANELS = ("ConfirmPanel", "SettingsPanel", "OptionsListsPanel", "InputMappingPanel", "PCQuitPanel",
                 "SaveLoadPanel", "ErrorText", "HelpListPanel", "HelpTextPanel", "CreationListPanel",
                 "CreationTextPanel", "PanelRect")

LIST_METHODS = r'''   function QJO_LayoutPages()
   {
      var stats = this.PageArray[1];
      var sys = this.PageArray[2];
      stats.QJO_Glow_mc._visible = false;
      stats.StatsList_mc._x += 140;
      sys.SystemDivider._visible = false;
      var panels = [''' + ",".join(f'"{p}"' for p in SYSTEM_PANELS) + r'''];
      var i = 0;
      while(i < panels.length)
      {
         sys[panels[i]]._x += 140;
         i += 1;
      }
      this.QJO_AttachPills(stats,true);
      this.QJO_AttachPills(sys,false);
   }
   function QJO_AttachPills(aPage, abTitle)
   {
      var list = aPage.CategoryList;
      aPage.CategoryList_mc._x = -4000;
      list.QJO_Owner = this;
      list.QJO_Page = aPage;
      list.QJO_UpdateList = list.UpdateList;
      list.UpdateList = function()
      {
         this.bPointerHighlight = true;
         this.QJO_UpdateList();
         this.QJO_Owner.QJO_PaintPills(this);
      };
      if(abTitle)
      {
         var title = aPage.attachMovie("QJO_TabLabel","QJO_Title_mc",15991);
         var at = this.QJO_ToLocal(aPage,625,96);
         title._x = at.x;
         title._y = at.y;
         title.label.autoSize = "left";
         title.label.textColor = 16777215;
         var rule = aPage.createEmptyMovieClip("QJO_Rule_mc",15992);
         var a = this.QJO_ToLocal(aPage,625,140);
         var b = this.QJO_ToLocal(aPage,1189,142);
         rule.beginFill(10066329,99);
         rule.moveTo(a.x,a.y);
         rule.lineTo(b.x,a.y);
         rule.lineTo(b.x,b.y);
         rule.lineTo(a.x,b.y);
         rule.lineTo(a.x,a.y);
         rule.endFill();
      }
      list.UpdateList();
   }
   function QJO_BuildPills(aList)
   {
      var page = aList.QJO_Page;
      page.QJO_Pills_mc.removeMovieClip();
      var box = page.createEmptyMovieClip("QJO_Pills_mc",15990);
      box.count = aList.entryList.length;
      var at = this.QJO_ToLocal(page,453,Math.max(80,351.5 - ((box.count - 1) * 40 + 27) / 2));
      box._x = at.x;
      box._y = at.y;
      box._visible = this.PageArray[this.iCurrentTab] == page;
      var i = 0;
      var row;
      var hit;
      var bar;
      while(i < box.count)
      {
         row = box.createEmptyMovieClip("row" + i,i + 1);
         row._y = i * 40;
         hit = row.createEmptyMovieClip("hit",1);
         hit.beginFill(0,0);
         hit.moveTo(-330,0);
         hit.lineTo(0,0);
         hit.lineTo(0,27);
         hit.lineTo(-330,27);
         hit.lineTo(-330,0);
         hit.endFill();
         bar = row.createEmptyMovieClip("bar",2);
         bar.beginGradientFill("linear",[16777215,16777215],[0,55],[0,255],{matrixType:"box",x:-330,y:0,w:327,h:27,r:0});
         bar.moveTo(-330,0);
         bar.lineTo(-3,0);
         bar.lineTo(-3,27);
         bar.lineTo(-330,27);
         bar.lineTo(-330,0);
         bar.endFill();
         bar.beginFill(16777215,100);
         bar.moveTo(-3,0);
         bar.lineTo(0,0);
         bar.lineTo(0,27);
         bar.lineTo(-3,27);
         bar.lineTo(-3,0);
         bar.endFill();
         row.tag = row.attachMovie("QJO_TabLabel","tag",3);
         row.tag._xscale = 67;
         row.tag._yscale = 67;
         row.tag._x = -221;
         row.tag._y = 1;
         row.tag.label.autoSize = "right";
         row.owner = this;
         row.list = aList;
         row.index = i;
         row.onRollOver = function()
         {
            this.hover = true;
            if(!this.list.bDisableInput && !this.list.entryList[this.index].disabled && this.index != this.list.iScrollPosition)
            {
               gfx.io.GameDelegate.call("PlaySound",["UIMenuFocus"]);
            }
            this.owner.QJO_PaintPills(this.list);
         };
         row.onRollOut = function()
         {
            this.hover = false;
            this.owner.QJO_PaintPills(this.list);
         };
         row.onReleaseOutside = row.onRollOut;
         row.onRelease = function()
         {
            this.owner.QJO_PillPress(this.list,this.index);
         };
         i += 1;
      }
      return box;
   }
   function QJO_PaintPills(aList)
   {
      var page = aList.QJO_Page;
      var n = aList.entryList.length;
      var box = page.QJO_Pills_mc;
      if(box == undefined || box.count != n)
      {
         box = this.QJO_BuildPills(aList);
      }
      var sel = aList.iScrollPosition;
      var idle = aList.bDisableInput == true;
      var i = 0;
      var row;
      var entry;
      var color;
      while(i < n)
      {
         row = box["row" + i];
         entry = aList.entryList[i];
         if(row.key != entry.text)
         {
            row.key = entry.text;
            row.tag.label.text = entry.text;
            row.tag.label.text = row.tag.label.text.toUpperCase();
         }
         row.bar._visible = i == sel;
         row.bar._alpha = !idle ? 100 : 45;
         color = 10066329;
         if(entry.disabled)
         {
            color = 5592405;
         }
         else if(i == sel || row.hover && !idle)
         {
            color = 16777215;
         }
         row.tag.label.textColor = color;
         i += 1;
      }
      if(page.QJO_Title_mc != undefined && aList.entryList[sel] != undefined)
      {
         page.QJO_Title_mc.label.text = aList.entryList[sel].text;
         page.QJO_Title_mc.label.text = page.QJO_Title_mc.label.text.toUpperCase();
      }
   }
   function QJO_PillPress(aList, aiIndex)
   {
      if(this.PageArray[this.iCurrentTab] != aList.QJO_Page || aList.bDisableInput || aList.bDisableSelection)
      {
         return undefined;
      }
      if(aList.entryList[aiIndex].disabled)
      {
         gfx.io.GameDelegate.call("PlaySound",["UIMenuCancel"]);
         return undefined;
      }
      gfx.managers.FocusHandler.instance.setFocus(aList,0);
      if(aList.iScrollPosition != aiIndex)
      {
         aList.iScrollPosition = aiIndex;
         aList.UpdateList();
         aList.dispatchEvent({type:"listMovedDown",index:aList.iSelectedIndex,scrollChanged:false});
      }
      aList.dispatchEvent({type:"itemPress",index:aList.iSelectedIndex,entry:aList.entryList[aList.iSelectedIndex],keyboardOrMouse:0});
   }
   function QJO_ShowPills()
   {
      this.PageArray[1].QJO_Pills_mc._visible = this.iCurrentTab == 1;
      this.PageArray[2].QJO_Pills_mc._visible = this.iCurrentTab == 2;
   }
'''

LIST_MUST_HAVE = ["function QJO_LayoutPages()", "function QJO_AttachPills(aPage, abTitle)",
                  "function QJO_BuildPills(aList)", "function QJO_PaintPills(aList)",
                  "function QJO_PillPress(aList, aiIndex)", "function QJO_ShowPills()",
                  "this.QJO_LayoutPages();", "this.QJO_ShowPills();", "beginGradientFill("]

QJ_EDITS = [
    ("ShiftTab: landing on the Quests tab opens QJO's menu",
     "      if(this.iCurrentTab >= this.TabButtonGroup.length)\n      {\n"
     "         this.iCurrentTab = 0;\n      }\n"
     "      this.SwitchPageToFront(this.iCurrentTab,false);\n",
     "      if(this.iCurrentTab >= this.TabButtonGroup.length)\n      {\n"
     "         this.iCurrentTab = 0;\n      }\n"
     "      if(this.iCurrentTab == 0)\n      {\n"
     '         skse.CloseMenu("Journal Menu");\n'
     '         skse.OpenMenu("QuestMenu");\n'
     "      }\n"
     "      this.SwitchPageToFront(this.iCurrentTab,false);\n"),

    ("onTabClick: the Quests tab opens QJO's menu",
     "         if(event.item == this.QuestsTab)\n         {\n"
     "            this.iCurrentTab = 0;\n         }\n",
     "         if(event.item == this.QuestsTab)\n         {\n"
     '            skse.CloseMenu("Journal Menu");\n'
     '            skse.OpenMenu("QuestMenu");\n'
     "            return undefined;\n"
     "         }\n"),

    # Handing back from QJO's menu (decided 2026-12-20). The DLL opens the journal and calls
    # QJO_OpenTab(n); the engine separately calls RestoreSavedSettings with the tab the journal last
    # closed on. Their order is not known, so both go through _root.QJO_PendingTab: whichever runs
    # second applies it. iCurrentTab is undefined until RestoreSavedSettings has run.
    ("RestoreSavedSettings: a tab handed over from QJO's menu wins over the saved one",
     "      this.bTabsDisabled = abTabsDisabled;\n"
     "      if(this.bTabsDisabled)\n",
     "      this.bTabsDisabled = abTabsDisabled;\n"
     "      if(_root.QJO_PendingTab != undefined && !abTabsDisabled)\n      {\n"
     "         this.iCurrentTab = _root.QJO_PendingTab;\n"
     "      }\n"
     "      delete _root.QJO_PendingTab;\n"
     "      if(this.bTabsDisabled)\n"),

    ("QJO_OpenTab: the DLL's half of the hand-over",
     "   function SwitchPageToFront(aiTab, abForceFade)\n",
     "   function QJO_OpenTab(aiTab)\n   {\n"
     "      _root.QJO_PendingTab = aiTab;\n"
     "      if(this.iCurrentTab == undefined)\n      {\n"
     "         return undefined;\n      }\n"
     "      delete _root.QJO_PendingTab;\n"
     "      if(this.bTabsDisabled || this.iCurrentTab == aiTab)\n      {\n"
     "         return undefined;\n      }\n"
     "      this.PageArray[this.iCurrentTab].endPage();\n"
     "      this.iCurrentTab = aiTab;\n"
     "      this.SwitchPageToFront(this.iCurrentTab,true);\n"
     "      this.TabButtonGroup.setSelectedButton(this.TabButtonGroup.getButtonAt(this.iCurrentTab));\n"
     "   }\n"
     "   function SwitchPageToFront(aiTab, abForceFade)\n"),

    # LB/RB switch tabs on every page, as they do in QJO's menu (where LT/RT scroll the objectives).
    # The journal keeps LT/RT; on a remote device it already uses LB/RB.
    ("handleInput: LB/RB also switch tabs",
     "            case _loc5_:\n            case _loc6_:\n"
     "               this.ShiftTab(details.navEquivalent != _loc5_ ? 1 : -1);\n",
     "            case _loc5_:\n            case _loc6_:\n"
     "               this.ShiftTab(details.navEquivalent != _loc5_ ? 1 : -1);\n"
     "               break;\n"
     "            case gfx.ui.NavigationCode.GAMEPAD_L1:\n"
     "            case gfx.ui.NavigationCode.GAMEPAD_R1:\n"
     "               this.ShiftTab(details.navEquivalent != gfx.ui.NavigationCode.GAMEPAD_L1 ? 1 : -1);\n"),

    # The header (decided 2026-12-21): General Stats and System wear QJO's look. The bevelled frame
    # (unnamed in the SWF; INSTANCE_NAMES calls it JournalFrame_mc), the stock tab buttons and their
    # LT/RT hint are hidden - the ButtonGroup behind the buttons still drives the pages - and
    # QJO_BuildChrome draws QJO's backdrop (black 85%) and top band (black 60%, grey rule at y 71),
    # builds the shared tabs (journalheader.py), moves the level meter and date up into the band, and
    # raises the bottom bar so its rule sits where QJO's does (y 631, from 663).
    ("declare the header's members",
     "class Quest_Journal extends MovieClip\n{\n",
     "class Quest_Journal extends MovieClip\n{\n   var QJO_Tabs;\n   var QJO_iActiveTab;\n   var JournalFrame_mc;\n"),
    ("QJO_BuildChrome and the shared header methods",
     "   function SwitchPageToFront(aiTab, abForceFade)\n",
     journalheader.AS2_METHODS
     + "   function QJO_SelectTab(aiTab)\n   {\n"
     "      if(aiTab == 0)\n      {\n"
     "         this.PageArray[this.iCurrentTab].endPage();\n"
     "         this.iCurrentTab = 0;\n"
     '         skse.CloseMenu("Journal Menu");\n'
     '         skse.OpenMenu("QuestMenu");\n'
     "         return undefined;\n      }\n"
     "      this.QJO_OpenTab(aiTab);\n"
     "   }\n"
     "   function QJO_Rect(aClip, aX1, aY1, aX2, aY2, aColor, aAlpha)\n   {\n"
     "      var _loc2_ = this.QJO_ToLocal(this,aX1,aY1);\n"
     "      var _loc3_ = this.QJO_ToLocal(this,aX2,aY2);\n"
     "      aClip.beginFill(aColor,aAlpha);\n"
     "      aClip.moveTo(_loc2_.x,_loc2_.y);\n"
     "      aClip.lineTo(_loc3_.x,_loc2_.y);\n"
     "      aClip.lineTo(_loc3_.x,_loc3_.y);\n"
     "      aClip.lineTo(_loc2_.x,_loc3_.y);\n"
     "      aClip.lineTo(_loc2_.x,_loc2_.y);\n"
     "      aClip.endFill();\n"
     "   }\n"
     # a gutter rule as QJO's quest page draws it (its shape 47): grey 153, full at the top rule and
     # fading to nothing by y 560 (measured off the user's screenshots, 2026-12-21)
     "   function QJO_Gutter(aClip, aX1, aX2)\n   {\n"
     "      var _loc2_ = this.QJO_ToLocal(this,aX1,73);\n"
     "      var _loc3_ = this.QJO_ToLocal(this,aX2,560);\n"
     '      aClip.beginGradientFill("linear",[10066329,10066329],[100,0],[0,255],{matrixType:"box",x:_loc2_.x,y:_loc2_.y,w:_loc3_.x - _loc2_.x,h:_loc3_.y - _loc2_.y,r:1.5707963267948966});\n'
     "      aClip.moveTo(_loc2_.x,_loc2_.y);\n"
     "      aClip.lineTo(_loc3_.x,_loc2_.y);\n"
     "      aClip.lineTo(_loc3_.x,_loc3_.y);\n"
     "      aClip.lineTo(_loc2_.x,_loc3_.y);\n"
     "      aClip.lineTo(_loc2_.x,_loc2_.y);\n"
     "      aClip.endFill();\n"
     "   }\n"
     "   function QJO_BuildChrome()\n   {\n"
     "      this.JournalFrame_mc._visible = false;\n"
     "      this.TabButtonHelp._visible = false;\n"
     "      this.QuestsTab._visible = false;\n"
     "      this.StatsTab._visible = false;\n"
     "      this.SystemTab._visible = false;\n"
     '      var _loc2_ = this.createEmptyMovieClip("QJO_Chrome_mc",this.getNextHighestDepth());\n'
     "      _loc2_.swapDepths(-16384);\n"
     "      this.QJO_Rect(_loc2_,-1000,-1000,2280,1720,0,85);\n"
     "      this.QJO_Rect(_loc2_,-1000,-1000,2280,71,0,60);\n"
     "      this.QJO_Rect(_loc2_,-1000,71,2280,73,10066329,99);\n"
     # gutters and bottom rule as on QJO's quest page (user, 2026-12-21): fading gutters at its x
     # (509-511, 570-572), and its bottom rule at 630-632, the top rule's twin, over a 60% black band;
     # the journal's own bottom-bar art (shape 606: a dimmer, thicker rule 3 px lower) is removed by
     # INSTANCE_NAMES
     "      this.QJO_Gutter(_loc2_,509,511);\n"
     "      this.QJO_Gutter(_loc2_,570,572);\n"
     "      this.QJO_Rect(_loc2_,-1000,630,2280,632,10066329,99);\n"
     "      this.QJO_Rect(_loc2_,-1000,632,2280,1720,0,60);\n"
     "      this.QJO_LayoutPages();\n"
     "      this.BottomBar_mc._y -= 32;\n"
     "      this.QJO_TabsRight = this.QJO_BuildTabs(this,this.iCurrentTab);\n"
     "      this.QJO_PlaceHeader(this.BottomBar_mc.LevelMeterRect,this.BottomBar_mc.DateText,this.QJO_TabsRight);\n"
     "      this.QJO_SetHints();\n"
     "   }\n"
     # the LB/RB hint (journalheader.py): this movie's own 360_/PS3_/PS5_ shoulder-button art, shown
     # only on a gamepad platform (0 is keyboard and mouse); SetPlatform may come before or after
     # QJO_BuildChrome, so both call it
     "   function QJO_SetHints(aiPlatform)\n   {\n"
     "      if(aiPlatform != undefined)\n      {\n         this.QJO_iPlatform = aiPlatform;\n      }\n"
     "      if(this.QJO_TabsRight == undefined)\n      {\n         return undefined;\n      }\n"
     '      var prefix = "360_";\n'
     "      if(this.QJO_iPlatform == 3)\n      {\n"
     '         prefix = "PS3_";\n'
     "      }\n"
     "      else if(this.QJO_iPlatform == 5)\n      {\n"
     '         prefix = "PS5_";\n'
     "      }\n"
     '      var lb = this.attachMovie(prefix + "LB","QJO_HintLB",16001);\n'
     '      var rb = this.attachMovie(prefix + "RB","QJO_HintRB",16002);\n'
     "      this.QJO_PlaceHints(lb,rb,this.QJO_TabsRight);\n"
     "      lb._visible = this.QJO_iPlatform != undefined && this.QJO_iPlatform != 0;\n"
     "      rb._visible = lb._visible;\n"
     "   }\n"
     "   function SwitchPageToFront(aiTab, abForceFade)\n"),
    # The left lists (decided 2026-12-21): the stat categories and the System entries wear QJO's quest
    # rows - right-aligned capitals, the current one white on QJO's selector bar (a gradient with a
    # white end-cap), the rest grey, disabled ones dark. The stock carousel is NOT replaced: it is
    # moved off screen and keeps driving keyboard, gamepad, Enderal's PopulateStatsList and every
    # SystemPage state; its UpdateList is wrapped per instance so each change repaints the rows, and
    # it is held in "pointer highlight" mode so the selected entry is always the centred one (the
    # mouse can no longer reach it). A click on a row centres that entry and raises the list's own
    # listMovedDown and itemPress events, which is what the stock pages already answer.
    # Each row label is SCALED to 67%, and right-aligned by autoSize "right" (its 300-wide field keeps its
    # right edge, 20 short of the bar's end-cap); placing it from textWidth ran long labels into the
    # end-cap. No TextFormat: on the test list a size set on a field given a $key was ignored while
    # ScaleformTranslationPP was enabled and applied without it (2026-12-21), so a size plus the scale
    # drew the rows tiny on plain Enderal. Only textColor is set, which works either way.
    ("the left-list methods",
     "   function SwitchPageToFront(aiTab, abForceFade)\n",
     LIST_METHODS + "   function SwitchPageToFront(aiTab, abForceFade)\n"),
    ("SetPlatform: the LB/RB hint follows the input device",
     "      this.TabButtonHelp.gotoAndStop(aiPlatform + 1);\n",
     "      this.TabButtonHelp.gotoAndStop(aiPlatform + 1);\n      this.QJO_SetHints(aiPlatform);\n"),
    ("InitExtensions: build the header",
     "      this.InitSkyUIExtensions();\n",
     "      this.InitSkyUIExtensions();\n      this.QJO_BuildChrome();\n"),
    ("SwitchPageToFront: repaint the tabs",
     "      this.BottomBar_mc.SetMode(this.iCurrentTab);\n      this.UpdateFocusVisuals();\n",
     "      this.BottomBar_mc.SetMode(this.iCurrentTab);\n      this.UpdateFocusVisuals();\n"
     "      this.QJO_PaintTabs(this.iCurrentTab);\n"
     "      this.QJO_ShowPills();\n"),

    ("CloseMenu: silent when handing over to QJO's menu",
     "      if(abForceClose != true)\n      {\n"
     '         gfx.io.GameDelegate.call("PlaySound",["UIJournalClose"]);\n',
     "      if(abForceClose != true && this.iCurrentTab != 0)\n      {\n"
     '         gfx.io.GameDelegate.call("PlaySound",["UIJournalClose"]);\n'),
]

# Strings the re-exported result must contain, per file.
MUST_HAVE = {
    "StatsPage.as": [f'text:this.QJO_TavernSplit("${tavern.STATS[0]}").prefix', "function QJO_TavernRank(aName)",
                     "function QJO_TavernSplit(aKey)", "function QJO_IsDeadStat(aName)",
                     '"Standing Stones Found"', '"Dragon Souls Collected"',
                     "function QJO_AddTavernStat(aName, aValue)", "this.QJO_AddTavernStat(",
                     f'"{tavern.STATS[-1]}"'],
    "QuestsPage.as": ["function QJO_LoadQuests()", "function QJO_EndPage()", "function QJO_ShowOnMap(",
                      'skse.OpenMenu("QuestMenu")', 'GameDelegate.call("RequestObjectivesData",[])'],
    "Quest_Journal.as": ['skse.OpenMenu("QuestMenu")', "this.iCurrentTab != 0", "function QJO_OpenTab(aiTab)",
                         "this.iCurrentTab = _root.QJO_PendingTab;", "case gfx.ui.NavigationCode.GAMEPAD_R1:",
                         "this.QJO_BuildChrome();", "this.QJO_PaintTabs(this.iCurrentTab);",
                         "this.JournalFrame_mc._visible = false;", "function QJO_SelectTab(aiTab)",
                         "function QJO_SetHints(aiPlatform)", "this.QJO_SetHints(aiPlatform);",
                         'this.attachMovie(prefix + "LB","QJO_HintLB",16001);']
                        + journalheader.MUST_HAVE + LIST_MUST_HAVE,
}
MUST_NOT_HAVE = {
    "QuestsPage.as": ["completedQuestSort);", "toUpperCase()"],
}

# The journal base sprite (635) places its bevelled frame (630) unnamed.
# The stats page (508) places its double divider (shape 474, which no script can reach, so it is
# removed) and the glow behind the carousel (sprite 506, named so it can be hidden) unnamed.
INSTANCE_NAMES = [("635", 1, 630, "JournalFrame_mc"),
                  ("508", 3, 474, None), ("508", 4, 506, "QJO_Glow_mc"),
                  ("622", 1, 606, None)]


# ---------------------------------------------------------------------------------------------
# StatsPage: the Tavern Games category (see tavern.py)
# ---------------------------------------------------------------------------------------------
TAVERN_INDEX = 6  # after the six stock categories

# Rows that can never count (decided 2026-12-21: hide only provably dead rows). Every key SureAI's own
# translate_english.txt labels "Not in use" (Dragon Souls Collected and the ten Skyrim hold bounties),
# plus two it left with their vanilla names: "Standing Stones Found", counted in vanilla only by
# dunStoneFoundSCRIPT, which Enderal neither ships nor attaches to any record, and "Misc Objectives
# Completed" (Enderal has no misc objectives; no script of its increments either).
DEAD_EXTRA = ("Standing Stones Found", "Misc Objectives Completed")


def dead_stats():
    raw = (pathlib.Path(tools("gameDataDir")["gameDataDir"]) / "interface" / "translate_english.txt").read_bytes()
    table = dict(ln.split("\t", 1) for ln in raw.decode("utf-16").splitlines() if "\t" in ln)
    unused = sorted(k[1:] for k, v in table.items() if v.strip() == "Not in use")
    if len(unused) != 11 or "Dragon Souls Collected" not in unused:
        die(f"Enderal's 'Not in use' stats changed: {unused}")
    for k in DEAD_EXTRA:
        if "$" + k not in table:
            die(f"no ${k} in translate_english.txt")
    return unused + list(DEAD_EXTRA)


DEAD_STATS = dead_stats()
SP_EDITS = [
    ("onLoad: a seventh category, Tavern Games",
     '      this.CategoryList.entryList.push({text:"$CRIME",stats:new Array(),savedHighlight:0});\n',
     '      this.CategoryList.entryList.push({text:"$CRIME",stats:new Array(),savedHighlight:0});\n'
     f'      this.CategoryList.entryList.push({{text:this.QJO_TavernSplit("${tavern.STATS[0]}").prefix,stats:new Array(),savedHighlight:0}});\n'),
    ("PopulateStatsList: Enderal's tavern rows go to Tavern Games",
     "         this.CategoryList.entryList[arguments[_loc8_ + _loc5_]].stats.push(_loc9_);\n",
     "         if(this.QJO_IsDeadStat(arguments[_loc8_ + _loc3_]))\n         {\n"
     "         }\n"
     "         else if(this.QJO_TavernRank(arguments[_loc8_ + _loc3_]) >= 0)\n         {\n"
     "            this.QJO_AddTavernStat(arguments[_loc8_ + _loc3_],arguments[_loc8_ + _loc4_]);\n"
     "         }\n         else\n         {\n"
     "            this.CategoryList.entryList[arguments[_loc8_ + _loc5_]].stats.push(_loc9_);\n"
     "         }\n"),
    ("the tavern helpers",
     "   function onCategoryHighlight()\n",
     "   function QJO_IsDeadStat(aName)\n   {\n"
     "      var dead = [" + ",".join(f'"{k}"' for k in DEAD_STATS) + "];\n"
     "      var i = 0;\n"
     "      while(i < dead.length)\n      {\n"
     "         if(dead[i] == aName)\n         {\n            return true;\n         }\n"
     "         i += 1;\n      }\n"
     "      return false;\n   }\n"
     "   function QJO_TavernRank(aName)\n   {\n"
     "      var order = [" + ",".join(f'"{k}"' for k in tavern.STATS) + "];\n"
     "      var i = 0;\n"
     "      while(i < order.length)\n      {\n"
     "         if(order[i] == aName)\n         {\n            return i;\n         }\n"
     "         i += 1;\n      }\n"
     "      return -1;\n   }\n"
     # Enderal's translated text, "<prefix> - <rest>", read back off a hidden field (assigning a $key
     # to a text field translates it; reading the field returns the translation)
     "   function QJO_TavernSplit(aKey)\n   {\n"
     "      if(this.QJO_Probe == undefined)\n      {\n"
     '         this.createTextField("QJO_Probe",this.getNextHighestDepth(),0,0,10,10);\n'
     "         this.QJO_Probe._visible = false;\n"
     "      }\n"
     "      this.QJO_Probe.text = aKey;\n"
     "      var text = this.QJO_Probe.text;\n"
     '      var at = text.indexOf(" - ");\n'
     "      var skip = 3;\n"
     "      if(at < 0)\n      {\n"
     '         at = text.indexOf("-");\n'
     "         skip = 1;\n"
     "      }\n"
     "      if(at <= 0)\n      {\n"
     f'         return {{prefix:"{tavern.FALLBACK_TITLE}",rest:text}};\n'
     "      }\n"
     "      return {prefix:text.substr(0,at),rest:text.substr(at + skip)};\n"
     "   }\n"
     "   function QJO_AddTavernStat(aName, aValue)\n   {\n"
     f"      var stats = this.CategoryList.entryList[{TAVERN_INDEX}].stats;\n"
     "      var rank = this.QJO_TavernRank(aName);\n"
     "      var i = 0;\n"
     "      while(i < stats.length && stats[i].qjoRank <= rank)\n      {\n         i += 1;\n      }\n"
     '      stats.splice(i,0,{text:this.QJO_TavernSplit("$" + aName).rest,value:aValue,qjoRank:rank});\n'
     "   }\n"
     "   function onCategoryHighlight()\n"),
]


def patch_stats_page(sp):
    for what, old, new in SP_EDITS:
        sp = replace_once(sp, old, new, "StatsPage " + what)
    return sp


def patch_quests_page(qp):
    for what, old, new in QP_EDITS:
        qp = replace_once(qp, old, new, "QuestsPage " + what)
    a = qp.find(QP_DATA_OLD_START)
    b = qp.find(QP_DATA_OLD_END)
    if a < 0 or b < a or qp.count(QP_DATA_OLD_START) != 1:
        die("QuestsPage onQuestsDataComplete: anchors not found once")
    return qp[:a] + QP_DATA_NEW + qp[b:]


def patch_quest_journal(qj):
    for what, old, new in QJ_EDITS:
        qj = replace_once(qj, old, new, "Quest_Journal " + what)
    return qj


# The engine writes the date as "..., 17. of the Summer Night, 4E 8234": SkyrimSE.exe appends the
# literal ", 4E %d" after its format (read off the 1.7.104 exe, 2026-12-21), and Enderal has no eras.
# Drop the "4E " where the journal shows the date (General Stats, System); the DLL does the same for
# QJO's quest page (StripEra in EventProcessor.cpp).
# A method, not inline: SetPlayerInfo takes no parameters and reads `arguments`, and FFDec's import put
# an inline local in the register `arguments` lives in, which broke the level number (caught by the
# must_have check, 2026-12-21).
BB_DATE_OLD = "      this.DateText.SetText(arguments[0]);\n"
BB_DATE_NEW = "      this.DateText.SetText(this.QJO_NoEra(String(arguments[0])));\n"
BB_METHOD_OLD = "   function SetPlayerInfo()\n"
BB_METHOD_NEW = ("   function QJO_NoEra(aDate)\n   {\n"
                 '      var _loc2_ = aDate.lastIndexOf(", 4E ");\n'
                 "      if(_loc2_ < 0)\n      {\n         return aDate;\n      }\n"
                 '      return aDate.substring(0,_loc2_) + ", " + aDate.substring(_loc2_ + 5);\n'
                 "   }\n" + BB_METHOD_OLD)


def patch_bottom_bar(bb):
    bb = replace_once(bb, BB_DATE_OLD, BB_DATE_NEW, "JournalBottomBar date without the era")
    return replace_once(bb, BB_METHOD_OLD, BB_METHOD_NEW, "JournalBottomBar QJO_NoEra")


def main():
    cfg = tools("gameDataDir")
    stock = pathlib.Path(cfg["gameDataDir"]) / "interface" / "quest_journal.swf"
    if not stock.is_file():
        die(f"no stock journal at {stock}")
    patch_swf(cfg, stock, OUT_SWF, HERE / "quest_journal.stock.sha256",
              {f"{PKG}/QuestsPage.as": patch_quests_page,
               f"{PKG}/Quest_Journal.as": patch_quest_journal,
               f"{PKG}/StatsPage.as": patch_stats_page,
               f"{PKG}/JournalBottomBar.as": patch_bottom_bar},
              must_have=dict({f"{PKG}/{k}": v for k, v in MUST_HAVE.items()},
                             **{f"{PKG}/JournalBottomBar.as": ["function QJO_NoEra(aDate)", 'lastIndexOf(", 4E ")',
                                                                 "this.DateText.SetText(this.QJO_NoEra(String(arguments[0])));",
                                                                 "this.LevelMeterRect.LevelNumberLabel.SetText(arguments[1]);"]}),
              must_not_have={f"{PKG}/{k}": v for k, v in MUST_NOT_HAVE.items()},
              instance_names=INSTANCE_NAMES, label_sprites=[journalheader.LABEL_SPRITE])


if __name__ == "__main__":
    main()
