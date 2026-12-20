"""Teach Quest Journal Overhaul's own menu (questjournal.swf) about Enderal's regions.

QJO's SetLocationText only knows location keys ending in Hold / Territories / County / Oblivion
and draws a province of Skyrim, Morrowind, Cyrodiil or Oblivion. Enderal quests use keys ending
in "Region" (heartlandRegion, arkRegion, ...; see quests/enderal.json), which this adds:

  <x>Region  ->  region "$<X>_REGION", province "$ENDERAL"   (strings in the translation file)

and, because there are no Enderal region icons (decided 2026-12-20: names only), the large
location icon is sent to its "none" frame for those keys. Without that, gotoAndStop on an
unknown label leaves the PREVIOUS quest's hold icon on screen.

Source: upstream/interface/questjournal.swf (QJO 1.3 as shipped). Output: interface/questjournal.swf.
Run:  py -I src/QuestJournalOverhaul/tools/02-patch-menu.py
"""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))  # py -I drops the script dir
from swfpatch import HERE, MOD, patch_swf, replace_once, tools  # noqa: E402

SRC = MOD / "upstream" / "interface" / "questjournal.swf"
OUT = MOD / "interface" / "questjournal.swf"
QJ = "scripts/__Packages/QuestJournal.as"


def patch(t):
    t = replace_once(
        t,
        "      this.LocationIconLarge_mc.gotoAndStop(quest.location);\n"
        "      this.SetLocationText(quest.location);\n",
        "      this.LocationIconLarge_mc.gotoAndStop(quest.location);\n"
        '      if(quest.location.substr(-6,6).toUpperCase() == "REGION")\n'
        "      {\n"
        '         this.LocationIconLarge_mc.gotoAndStop("none");\n'
        "      }\n"
        "      this.SetLocationText(quest.location);\n",
        "DisplayQuestData: no icon for Enderal regions")
    t = replace_once(
        t,
        '         _loc3_ = "$OBLIVION";\n'
        "      }\n"
        "      else\n"
        "      {\n",
        '         _loc3_ = "$OBLIVION";\n'
        "      }\n"
        '      else if(_loc2_.substr(-6,6) == "REGION")\n'
        "      {\n"
        '         _loc4_ = "$" + _loc2_.substr(0,length(_loc2_) - 6) + "_REGION";\n'
        '         _loc3_ = "$ENDERAL";\n'
        "      }\n"
        "      else\n"
        "      {\n",
        "SetLocationText: Enderal region branch")
    # QJO files a completed quest under FAILED when its last objective is failed OR merely not
    # completed. Enderal finishes quests with optional or alternative-branch objectives still open
    # (MQ03's "(optional) reach level 6", NQ_G_01's three mutually exclusive hand-ins 115/215/315),
    # so that rule files correctly finished quests as failed. Only an explicitly FAILED last
    # objective counts here.
    t = replace_once(
        t,
        "if(_loc2_.objectives[_loc2_.objectives.length - 1].failed == 1 || "
        "_loc2_.objectives[_loc2_.objectives.length - 1].completed == 0)",
        "if(_loc2_.objectives[_loc2_.objectives.length - 1].failed == 1)",
        "SetQuests: failed only when the last objective is failed")
    return t


def main():
    cfg = tools()
    patch_swf(cfg, SRC, OUT, HERE / "questjournal.upstream.sha256", {QJ: patch},
              must_have={QJ: ['"$ENDERAL"', '+ "_REGION"', 'gotoAndStop("none")']},
              must_not_have={QJ: [".completed == 0)"]})


if __name__ == "__main__":
    main()
