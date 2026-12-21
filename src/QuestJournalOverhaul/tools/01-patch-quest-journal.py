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

    ("CloseMenu: silent when handing over to QJO's menu",
     "      if(abForceClose != true)\n      {\n"
     '         gfx.io.GameDelegate.call("PlaySound",["UIJournalClose"]);\n',
     "      if(abForceClose != true && this.iCurrentTab != 0)\n      {\n"
     '         gfx.io.GameDelegate.call("PlaySound",["UIJournalClose"]);\n'),
]

# Strings the re-exported result must contain, per file.
MUST_HAVE = {
    "QuestsPage.as": ["function QJO_LoadQuests()", "function QJO_EndPage()", "function QJO_ShowOnMap(",
                      'skse.OpenMenu("QuestMenu")', 'GameDelegate.call("RequestObjectivesData",[])'],
    "Quest_Journal.as": ['skse.OpenMenu("QuestMenu")', "this.iCurrentTab != 0", "function QJO_OpenTab(aiTab)",
                         "this.iCurrentTab = _root.QJO_PendingTab;", "case gfx.ui.NavigationCode.GAMEPAD_R1:"],
}
MUST_NOT_HAVE = {
    "QuestsPage.as": ["completedQuestSort);", "toUpperCase()"],
}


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


def main():
    cfg = tools("gameDataDir")
    stock = pathlib.Path(cfg["gameDataDir"]) / "interface" / "quest_journal.swf"
    if not stock.is_file():
        die(f"no stock journal at {stock}")
    patch_swf(cfg, stock, OUT_SWF, HERE / "quest_journal.stock.sha256",
              {f"{PKG}/QuestsPage.as": patch_quests_page,
               f"{PKG}/Quest_Journal.as": patch_quest_journal},
              must_have={f"{PKG}/{k}": v for k, v in MUST_HAVE.items()},
              must_not_have={f"{PKG}/{k}": v for k, v in MUST_NOT_HAVE.items()})


if __name__ == "__main__":
    main()
