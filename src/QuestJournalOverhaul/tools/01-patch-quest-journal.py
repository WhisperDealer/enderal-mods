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

The pages keep Enderal's own look (user, 2026-12-23; until then General Stats and System wore QJO's black
page). Only the level bar moves, and the stats list has a row more, for Tavern Games.

Every edit is anchored on Enderal's decompiled text and must match exactly once. After the import
the result is re-exported and every other script is checked to be byte-identical to stock.

Run:  py -I src/QuestJournalOverhaul/tools/01-patch-quest-journal.py
Needs tools.json keys: ffdec (ffdec-cli.jar), gameDataDir.
"""
import pathlib
import sys
import xml.etree.ElementTree as ET

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))  # py -I drops the script dir
from questpage import FRAME_COLOR, FRAME_STOCK, METER_BAR, METER_X  # noqa: E402
from swfpatch import HERE, MOD, _frame_placement, _sprite, apply_edits, as2_functions, die, move, patch_swf, tools, translation_table  # noqa: E402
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
QJ_EDITS = [
    ("ShiftTab: landing on the Quests tab opens QJO's menu",
     "      if(this.iCurrentTab >= this.TabButtonGroup.length)\n      {\n"
     "         this.iCurrentTab = 0;\n      }\n"
     "      this.SwitchPageToFront(this.iCurrentTab,false);\n",
     "      if(this.iCurrentTab >= this.TabButtonGroup.length)\n      {\n"
     "         this.iCurrentTab = 0;\n      }\n"
     "      if(this.iCurrentTab == 0)\n      {\n"
     "         this.QJO_OpenQuestMenu();\n"
     "      }\n"
     "      this.SwitchPageToFront(this.iCurrentTab,false);\n"),

    ("onTabClick: the Quests tab opens QJO's menu",
     "         if(event.item == this.QuestsTab)\n         {\n"
     "            this.iCurrentTab = 0;\n         }\n",
     "         if(event.item == this.QuestsTab)\n         {\n"
     "            this.QJO_OpenQuestMenu();\n"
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

    ("QJO_OpenQuestMenu",
     "   function SwitchPageToFront(aiTab, abForceFade)\n",
     "   function QJO_OpenQuestMenu()\n   {\n"
     '      skse.CloseMenu("Journal Menu");\n'
     '      skse.OpenMenu("QuestMenu");\n'
     "   }\n"
     "   function SwitchPageToFront(aiTab, abForceFade)\n"),

    ("CloseMenu: silent when handing over to QJO's menu",
     "      if(abForceClose != true)\n      {\n"
     '         gfx.io.GameDelegate.call("PlaySound",["UIJournalClose"]);\n',
     "      if(abForceClose != true && this.iCurrentTab != 0)\n      {\n"
     '         gfx.io.GameDelegate.call("PlaySound",["UIJournalClose"]);\n'),
]

# Strings the re-exported result must contain, per file.
MUST_HAVE = {
    "StatsPage.as": [f'text:this.QJO_TavernSplit("${tavern.STATS[0]}").prefix', "function QJO_TavernRank(aName)",
                     "function QJO_IndexOf(aList, aValue)",
                     "function QJO_TavernSplit(aKey)", "function QJO_IsDeadStat(aName)",
                     '"Standing Stones Found"', '"Dragon Souls Collected"',
                     "function QJO_AddTavernStat(aName, aValue)", "this.QJO_AddTavernStat(",
                     f'"{tavern.STATS[-1]}"'],
    "QuestsPage.as": ["function QJO_LoadQuests()", "function QJO_EndPage()", "function QJO_ShowOnMap(",
                      'skse.OpenMenu("QuestMenu")', 'GameDelegate.call("RequestObjectivesData",[])'],
    "Quest_Journal.as": ['skse.OpenMenu("QuestMenu")', "this.iCurrentTab != 0", "function QJO_OpenTab(aiTab)",
                         "this.iCurrentTab = _root.QJO_PendingTab;", "case gfx.ui.NavigationCode.GAMEPAD_R1:",
                         "function QJO_OpenQuestMenu()", "this.QJO_OpenQuestMenu();"],
    "JournalBottomBar.as": ["function QJO_NoEra(aDate)", 'lastIndexOf(", 4E ")',
                            "this.DateText.SetText(this.QJO_NoEra(String(arguments[0])));",
                            "this.LevelMeterRect.LevelNumberLabel.SetText(arguments[1]);",
                            "function QJO_SetXP(aPercent)", "this.LevelMeter_mc.SetPercent(this.QJO_XP);"],
}
MUST_NOT_HAVE = {
    "QuestsPage.as": ["completedQuestSort);", "toUpperCase()"],
}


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
    table = translation_table(pathlib.Path(tools("gameDataDir")["gameDataDir"]) / "interface" / "translate_english.txt")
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
     "   function QJO_IndexOf(aList, aValue)\n   {\n"
     "      var i = 0;\n"
     "      while(i < aList.length)\n      {\n"
     "         if(aList[i] == aValue)\n         {\n            return i;\n         }\n"
     "         i += 1;\n      }\n"
     "      return -1;\n   }\n"
     "   function QJO_IsDeadStat(aName)\n   {\n"
     "      return this.QJO_IndexOf([" + ",".join(f'"{k}"' for k in DEAD_STATS) + "],aName) >= 0;\n   }\n"
     "   function QJO_TavernRank(aName)\n   {\n"
     "      return this.QJO_IndexOf([" + ",".join(f'"{k}"' for k in tavern.STATS) + "],aName);\n   }\n"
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


def patch_quests_page(qp):
    qp = apply_edits(qp, QP_EDITS, "QuestsPage")
    a = qp.find(QP_DATA_OLD_START)
    b = qp.find(QP_DATA_OLD_END)
    if a < 0 or b < a or qp.count(QP_DATA_OLD_START) != 1:
        die("QuestsPage onQuestsDataComplete: anchors not found once")
    return qp[:a] + QP_DATA_NEW + qp[b:]


# The engine writes the date as "..., 17. of the Summer Night, 4E 8234": SkyrimSE.exe appends the
# literal ", 4E %d" after its format (read off the 1.7.104 exe, 2026-12-21), and Enderal has no eras.
# Drop the "4E " where the journal shows the date (General Stats, System); the DLL does the same for
# QJO's quest page (StripEra in EventProcessor.cpp).
# A method, not inline: SetPlayerInfo takes no parameters and reads `arguments`, and FFDec's import put
# an inline local in the register `arguments` lives in, which broke the level number (caught by the
# must_have check, 2026-12-21).
# The level meter: the engine's arguments[2] is skill-XP progress, which Enderal never earns, so the
# bar stayed empty on General Stats and System (user, 2026-12-22). The DLL sends Enderal's PlayerExp
# progress (0-100) to QJO_SetXP when the journal opens; SetPlayerInfo, whichever arrives last, then
# lays it over the engine's value.
BB_EDITS = [
    ("level meter: Enderal's experience",
     "      this.LevelMeter_mc.SetPercent(arguments[2]);\n",
     "      this.LevelMeter_mc.SetPercent(arguments[2]);\n"
     "      if(this.QJO_XP != undefined)\n      {\n         this.LevelMeter_mc.SetPercent(this.QJO_XP);\n      }\n"),
    ("date without the era",
     "      this.DateText.SetText(arguments[0]);\n",
     "      this.DateText.SetText(this.QJO_NoEra(String(arguments[0])));\n"),
    ("QJO_NoEra",
     "   function SetPlayerInfo()\n",
     "   function QJO_SetXP(aPercent)\n   {\n"
     "      this.QJO_XP = aPercent;\n"
     "      this.LevelMeter_mc.SetPercent(aPercent);\n"
     "   }\n"
     "   function QJO_NoEra(aDate)\n   {\n"
     '      var _loc2_ = aDate.lastIndexOf(", 4E ");\n'
     "      if(_loc2_ < 0)\n      {\n         return aDate;\n      }\n"
     '      return aDate.substring(0,_loc2_) + ", " + aDate.substring(_loc2_ + 5);\n'
     "   }\n"
     "   function SetPlayerInfo()\n"),
]


# ---------------------------------------------------------------------------------------------
# Tags: the look is Enderal's own, but for these
# ---------------------------------------------------------------------------------------------
def add_category_row(root):
    """The stats page's category list has room for five rows below the current one, enough for the six stock
    categories; Tavern Games is a seventh, and did not show from General. Add a row (08 uses this too)."""
    ids = [i.text for t in root.iter("item") if t.get("type") == "ExportAssetsTag"
           for i, n in zip(t.find("tags"), t.find("names")) if n.text == "StatsCategoryList"]
    if len(ids) != 1:
        die(f"{len(ids)} StatsCategoryList exports, expected 1")
    subs = _sprite(root, ids[0]).find("subTags")
    named = {x.get("name"): x for x in subs if x.get("type", "").startswith("PlaceObject")}
    if "Entry10" not in named or "Entry11" in named or any(x.get("depth") == "47" for x in subs):
        die("the category list no longer ends with Entry10")
    row = ET.fromstring(ET.tostring(named["Entry10"]))
    row.set("depth", "47")
    row.set("name", "Entry11")
    move(row, dy=25)
    subs.insert(list(subs).index(named["Entry10"]) + 1, row)
    # the list draws rows down to its border's height; one row more
    m = named["border"].find("matrix")
    if m.get("scaleY") != "3.0500336":
        die(f"the category list's border changed: {m.get('scaleY')}")
    m.set("scaleY", "3.4")


def journal_tags(root):
    # the tab hint shows LB/RB, which switch tabs on QJO's page too (there LT/RT scroll the objectives);
    # LT/RT still work here
    exports = {n.text: i.text for t in root.iter("item") if t.get("type") == "ExportAssetsTag"
               for i, n in zip(t.find("tags"), t.find("names"))}
    for frame, pad in ((2, "360_"), (4, "PS3_")):
        for depth, old, new in ((1, "LT", "LB"), (8, "RT", "RB")):
            _frame_placement(root, "631", frame, depth, exports[pad + old]).set("characterId", exports[pad + new])
    add_category_row(root)


def main():
    cfg = tools("gameDataDir")
    stock = pathlib.Path(cfg["gameDataDir"]) / "interface" / "quest_journal.swf"
    if not stock.is_file():
        die(f"no stock journal at {stock}")
    patch_swf(cfg, stock, OUT_SWF, HERE / "quest_journal.stock.sha256",
              {f"{PKG}/QuestsPage.as": patch_quests_page,
               f"{PKG}/Quest_Journal.as": lambda t: apply_edits(t, QJ_EDITS, "Quest_Journal"),
               f"{PKG}/StatsPage.as": lambda t: apply_edits(t, SP_EDITS, "StatsPage"),
               f"{PKG}/JournalBottomBar.as": lambda t: apply_edits(t, BB_EDITS, "JournalBottomBar")},
              must_have={f"{PKG}/{k}": v for k, v in MUST_HAVE.items()},
              must_not_have={f"{PKG}/{k}": v for k, v in MUST_NOT_HAVE.items()},
              # the level bar moves right of its stock place (x 600): QJO's page needs the room for its four buttons
              frame_offsets=[("622", 1, 25, 621, (12000, -1110), (METER_X * 20, -1110)),
                             ("621", 1, 1, 618, *METER_BAR)],
              frame_colors=[("635", 1, 1, 630, FRAME_STOCK, FRAME_COLOR)], tag_fn=journal_tags)


if __name__ == "__main__":
    main()
