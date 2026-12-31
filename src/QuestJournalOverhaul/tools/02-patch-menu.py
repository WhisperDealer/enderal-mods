"""Fix Quest Journal Overhaul's own menu (questjournal.swf) for Enderal: five quest sections, and
how Enderal finishes quests.

QJO files a completed quest under FAILED when its last objective is failed OR merely not
completed. Enderal finishes quests with optional or alternative-branch objectives still open
(MQ03's "(optional) reach level 6", NQ_G_01's three mutually exclusive hand-ins 115/215/315), so
that rule files correctly finished quests as failed. Only an explicitly FAILED last objective
counts here, or a quest the engine failed, which the DLL adds to the list tagged qjoFailed (the
engine's journal drops failed quests; in game 2026-12-21). Verified in game 2026-12-20.

Main Quests draw the Holy Order knotwork (frame HolyOrder, added by 06; the Dawnguard sun until
2026-12-21) instead of the vanilla dragon, and Companions two ravens around a heart (frame
Fellowship, added by 06; until 2026-12-21 the skull, frame 4, and before it the moon, frame 10,
which shows a vampire's face). Guilds draw a hanging
guild banner (frame Guilds, added by 06; QJO's plain Factions shield until 2026-12-21). Long quest titles shrink to fit instead of being cut off.
The Misc Objectives screen lists the OPEN objectives of Enderal's collection quests (WD-129: NQ02,
NQ25, NQ29, NQ36, by enderal.json "category": "misc"), which then leave Side Quests; the quests
themselves are not retyped. Its button and key stay hidden while the screen would be empty.

Enderal quests carry no location (decided 2026-12-20; Enderal's regions are not holds), so QJO's
own "none" path leaves the location banner empty. It shows the quest's DIFFICULTY instead (user,
2026-12-21): a chess shield and the tier's name beneath it; the province line stays empty (the
stars it showed at first were dropped by the user, 2026-12-21). SureAI ends objectives with a (*)
to (****) mark, in every language, and the menu reads it off the objective text. No DLL or
enderal.json data is involved.

The menu's own strings are written in, not looked up (decided 2026-12-21). QJO names them by
translation key ("$MAIN", "$TOGGLE_ACTIVE", ...) and ships them in Quest Journal Overhaul_ENGLISH.txt,
but SKSE reads Interface/Translations/<name>_<LANGUAGE>.txt only for enabled PLUGINS and this
conversion ships none: the file loaded on the test list only because another plugin there loads
every file. So every key Enderal's own translate_english.txt does not define is replaced by its
English text, taken from the table 03 writes (run 03 first): in the script, and in the HTML of the
text fields that show one before any script runs. $QUESTS, $LEVEL and $MISCELLANEOUS stay keys;
Enderal translates those.

Source: upstream/interface/questjournal.swf (QJO 1.3 as shipped). Output: base/questjournal.swf (gitignored), a
half-made page: its tabs, frame and bottom bar come from 08 (Enderal's look, the released file) or 07 (Vel'dun
UI's), which replace onLoad. Re-run both after this one.
Run:  py -I src/QuestJournalOverhaul/tools/02-patch-menu.py   (after 03)
"""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))  # py -I drops the script dir
from emblems import COMPLETED_KNOTWORK, EMBLEMS, FAILED_KNOTWORK, MAIN_QUEST_KNOTWORK, MISC_KNOTWORK, SIDE_KNOTWORK  # noqa: E402
from questpage import COMMON_METHODS  # noqa: E402
from swfpatch import HERE, MOD, as2_functions, die, patch_swf, replace_once, tools, translation_table  # noqa: E402

SRC = MOD / "upstream" / "interface" / "questjournal.swf"
OUT = MOD / "base" / "questjournal.swf"
QJ = "scripts/__Packages/QuestJournal.as"
HOLY, FELLOWSHIP, SHIELD = (EMBLEMS[k][1] for k in ("main", "companion", "guild"))
ENDERAL, ENDERAL_MISC = SIDE_KNOTWORK[1], MISC_KNOTWORK[1]
HOLY_QUEST = MAIN_QUEST_KNOTWORK[1]  # the empty journal's title and background, sized like every quest's
HOURGLASS, HOURGLASS_BROKEN = COMPLETED_KNOTWORK[1], FAILED_KNOTWORK[1]
LIST_DROP = 5  # px the quest list sits lower (see patch())
STRINGS = MOD / "interface" / "translations" / "Quest Journal Overhaul_ENGLISH.txt"  # written by 03
ENDERAL_KEYS = {"$QUESTS", "$LEVEL", "$MISCELLANEOUS"}  # in Enderal's translate_english.txt
# Each key's uses as a script literal and in field HTML, in the upstream menu (a change fails the run).
USES = {"$MAIN": (1, 0), "$SIDE": (1, 0), "$FACTIONS": (1, 0), "$COMPANIONS": (1, 0), "$GUILDS": (1, 0),
        "$COMPLETED": (1, 0), "$FAILED": (1, 0), "$MISC_TITLE": (0, 1), "$MISC_BUTTON_SHOW": (1, 1),
        "$MISC_BUTTON_HIDE": (1, 0), "$TOGGLE_ACTIVE": (0, 1), "$SHOW_MAP": (0, 1),
        "$HIDE_COMPLETE": (1, 1), "$SHOW_COMPLETE": (1, 0)}


def strings():
    if not STRINGS.is_file():
        die(f"no {STRINGS.name}: run 03 first")
    table = translation_table(STRINGS)
    keys = set(table) - ENDERAL_KEYS
    if keys != set(USES):
        die(f"string table keys {sorted(keys)} != the known uses {sorted(USES)}")
    return table


def bake_strings(t):
    for key, (n_script, _n_field) in USES.items():
        t = replace_once(t, '"%s"' % key, '"%s"' % STRING_TABLE[key], key + " script uses", count=n_script)
    return t


STRING_TABLE = strings()
FIELD_TEXTS = [(f">{k}<", f">{STRING_TABLE[k]}<", n) for k, (_s, n) in USES.items() if n]
# "Level" beside the level meter: QJO letter-spaced it (1.0), the journal's General Stats and System
# do not (0); match the journal so the header reads the same on all three pages (user, 2026-12-21).
FIELD_TEXTS.append(('letterSpacing="1.000000" kerning="1">$LEVEL<', 'letterSpacing="0.000000" kerning="1">$LEVEL<', 1))
# The level NUMBER: QJO's field starts as a bold "10", and a number written into it keeps that bold run;
# the journal's starts empty. Start it empty too, so "1" draws the same on all three pages.
FIELD_TEXTS.append(('<font face="$EverywhereBoldFont" size="24" color="#ffffff" letterSpacing="0.000000" kerning="1"><b>10</b></font>', '', 1))

# The LT/RT hint uses QJO's key-icon sprite (242) on frames 280/281, which no QJO button uses (QJO's own
# take 16, 28, 35, 50, 273, 276, 278, 279), so recolouring those two frames touches nothing else. The
# hint (LB/RB then) looked heavier on the Quests page than the journal's (user, 2026-12-21), and the art
# says why: both rings are placed at alpha 154, but the journal's ring shape (152) also carries alpha 153
# in its own fills, QJO's (92) is opaque, so QJO's border drew at 60% where the journal's draws at 36%.
# Its glyph is a lighter grey (204 against the journal's 187). Both frames keep their drop shadow: the
# journal's glyph shapes have one built in.
GLYPH = (235, 237, 240, 256)  # 187/189/191 over 204, x256
FRAME_COLORS = [("242", 280, 1, 92, (256, 256, 256, 154), (256, 256, 256, 92)),  # 154 * 153/255
                ("242", 280, 3, 226, (256, 256, 256, 256), GLYPH),
                ("242", 281, 3, 227, (256, 256, 256, 256), GLYPH)]
# "Level" (86) and the level number (87) carry no CSMSettings; the journal's (619, 620) do, gridFit 2
# and 1. Without them the number drew 20 px tall on the Quests page against 22 px on General Stats and
# System (measured off the user's screenshots, 2026-12-21). Give QJO's fields the journal's settings.
CSM_SETTINGS = [(86, 2), (87, 1)]
# The letters were still smaller than the journal's (user, 2026-12-21): QJO draws its glyph at 0.93,
# the journal's sit unscaled in their shapes. Fit QJO's glyph (226 is 203 x 256 twips, 227 225 x 256)
# to the journal's letter box, read off its shapes' edges in twips: LT (627) 202 x 283 at (171, 135),
# RT (625) 249 x 283 at (150, 136); and put the shadow at the journal's offset (15, 9).
LT_FIT, RT_FIT = (round(202 / 203, 4), round(283 / 256, 4)), (round(249 / 225, 4), round(283 / 256, 4))
QJO_SCALE = (0.9293, 0.9326)
FRAME_MATRICES = [("242", 280, 3, 226, QJO_SCALE + (166, 149), LT_FIT + (171, 135)),
                  ("242", 280, 2, 226, QJO_SCALE + (182, 161), LT_FIT + (186, 144)),
                  ("242", 281, 3, 227, QJO_SCALE + (156, 149), RT_FIT + (150, 136)),
                  ("242", 281, 2, 227, QJO_SCALE + (172, 161), RT_FIT + (165, 145))]

# Quest rows (questSelector, sprite 10) all end at one right edge (user, ScreenShot88-89, 2026-12-21).
# QJO drew a TRACKED quest's row 430 twips right of an untracked one ("active", frame 7) and slid a
# hovered row further ("inactiveHover" frame 2 +129, "activeHover" frame 8 +190; frames 3-6 continue a
# slide no script reaches), and a hover outlives the cursor when the list loses focus
# (onQuestRollOut returns early), so rows ended at three different right edges. Every frame now puts
# the bar (depth 1), title (2), end-cap (3, its own rotated line; leaving it behind split it off the
# bar) and new-quest marker (4) where "inactive" (frame 1) does. Only positions change: the tracked
# bar and cap keep their own look. Each (frame, depth): stock (x, y) -> new (x, y), in twips.
ROW_FRAME1 = {1: (7, 6), 2: (-1414, -208), 3: (4329, -307), 4: (-1288, -85)}
ROW_STOCK = {2: {1: (136, 2), 2: (-1285, -212), 3: (4458, -311), 4: (-1159, -89)},
             3: {1: (265, -2), 2: (-1156, -216), 3: (4587, -315), 4: (-1030, -93)},
             4: {1: (393, -5), 2: (-1028, -219), 3: (4715, -318), 4: (-902, -96)},
             5: {1: (522, -9), 2: (-899, -223), 3: (4844, -322), 4: (-773, -100)},
             6: {1: (650, -12), 2: (-771, -226), 3: (4972, -325), 4: (-645, -103)},
             7: {1: (437, 6), 2: (-984, -208), 3: (3144, 328)},
             8: {1: (627, 6), 2: (-794, -208), 3: (3334, 328)}}
ROW_PLACES = {(7, 1): 7, (7, 2): 8, (7, 3): 9}  # frame 7 places the tracked pieces; the rest are moves
# the tracked cap (shape 9) keeps its stock offset from its bar: 3144 - (437 - 7)
ROW_TRACKED_CAP = (3144 - (437 - 7), 328)
FRAME_OFFSETS_ROWS = [("10", f, d, ROW_PLACES.get((f, d)), xy,
                       ROW_TRACKED_CAP if (f >= 7 and d == 3) else ROW_FRAME1[d])
                      for f, row in ROW_STOCK.items() for d, xy in row.items()]

# The row the quest page is showing has a lighter bar (user, 2026-12-23), so the list shows where you
# are. An untracked bar (shape 1) peaks at grey 107 and a tracked one (7) at 240, both at alpha 114:
# the current untracked row takes the grey halfway between (x1.6 = 171), and the current tracked row,
# already near white, a denser bar (alpha x1.3 = 148). Only the bar changes, in the hover frames, so
# titles keep their colours (a gold tint over the whole row was turned down the same day). The plain
# frames state x1 outright, so going back to one is sure to clear the hover's colour.
# QJO dropped the hover frame when the cursor left the list; QJO_MarkRow gives it to the row of
# iCurrentQuestIndex instead (-1 is an empty list).
PLAIN = (256, 256, 256, 256)
# A quest neither tracked nor current has no bar at all (user, 2026-12-23): transparent, not removed, so the
# row keeps its bounds.
FRAME_COLORS_ROWS = [("10", 1, 1, 1, PLAIN, (256, 256, 256, 0)), ("10", 2, 1, None, PLAIN, (410, 410, 410, 256)),
                     ("10", 7, 1, 7, PLAIN, PLAIN), ("10", 8, 1, None, PLAIN, (256, 256, 256, 333))]
# Only a tracked row shows its right border, the end-cap at depth 3 (user, 2026-12-23: active quests were
# hard to spot). The untracked cap is made transparent, not removed, so every row keeps its bounds and
# place; frames 2-6 inherit that, so frame 7 has to state x1 for the tracked cap.
FRAME_COLORS_ROWS += [("10", 1, 3, 4, PLAIN, (256, 256, 256, 0)), ("10", 7, 3, 9, PLAIN, PLAIN)]
MARK_METHODS = r"""   function QJO_MarkRow()
   {
      var cur = this.iCurrentQuestIndex < 0 ? 0 : this.iCurrentQuestIndex;
      var i = 0;
      var row;
      var frame;
      while(i < this.aQuestClipsContainer.length)
      {
         row = this.aQuestClipsContainer[i];
         frame = row.quest.active == "true" && row.quest.category != "completed" ? 7 : 1;
         if(i == cur)
         {
            frame += 1;
         }
         if(row._currentframe != frame)
         {
            row.gotoAndStop(frame);
            row.newQuestIndicator._visible = row.viewed == 0;
         }
         i += 1;
      }
   }
"""

# WD-129: the Misc screen's helpers (see patch()). Objective fields arrive as strings ("0"/"1",
# "true"/"false"; onQuestsDataComplete converts every one).
MISC_METHODS = r'''   function QJO_TakeMisc(quest)
   {
      var open = [];
      var i = 0;
      var o;
      while(i < quest.objectives.length)
      {
         o = quest.objectives[i];
         if(o.completed == "0" && o.failed == "0")
         {
            o.formID = quest.formID;
            o.active = quest.active;
            open.push(o);
         }
         i += 1;
      }
      if(open.length == 0)
      {
         return false;
      }
      this.QJO_aMisc = this.QJO_aMisc.concat(open);
      return true;
   }
   function QJO_SyncMiscActive(objective)
   {
      var i = 0;
      var row;
      while(i < this.aMiscQuestClipsContainer.length)
      {
         row = this.aMiscQuestClipsContainer[i];
         if(row.objective != objective && row.objective.formID == objective.formID)
         {
            row.objective.active = objective.active;
            row.ObjectiveStatus.gotoAndStop(objective.active == "true" ? "miscActive" : "displayed");
         }
         i += 1;
      }
      i = 0;
      while(i < this.QuestsList.length)
      {
         if(this.QuestsList[i].formID == objective.formID)
         {
            this.QuestsList[i].active = objective.active;
         }
         i += 1;
      }
   }
'''

# Difficulty banner (user, 2026-12-21). SureAI marks objectives, not quests: 175 of 744 objectives in
# Skyrim.esm + FS end in (*) to (****), across 49 quests, and in 9 of those the mark changes from
# step to step (NQ_Bounty02 runs (**) to (****), one per contract). So the banner shows the HIGHEST
# mark among the OPEN objectives (what lies ahead), or, once none is open, the highest the quest
# carried. A quest with no mark (62 have none: the companions, MQ12 onwards) shows a blank shield
# (difficulty0; user, 2026-12-21) and no text.
# The tier names come from the community's reading of the marks; the game never explains them,
# so no level range is shown. The big icon shows a chess shield per tier (pawn, rook, knight,
# queen, king; user, 2026-12-23), frames difficulty0-5 that 05 adds to location_icons.swf.
# (*****) is ours, not SureAI's: no Enderal quest carries it. Another mod's quest that ends an objective in it
# gets the king and VERY HARD (user, 2026-12-23).
DIFFICULTY_TIERS = ("VERY EASY", "EASY", "NORMAL", "HARD", "VERY HARD")
DIFFICULTY_METHODS = r"""   function QJO_Stars(text)
   {
      var s = String(text);
      var e = s.length;
      while(e > 0 && s.charAt(e - 1) == " ")
      {
         e -= 1;
      }
      if(e < 3 || s.charAt(e - 1) != ")")
      {
         return 0;
      }
      var b = s.lastIndexOf("(",e - 1);
      var n = e - b - 2;
      if(b < 0 || n < 1 || n > 5 || s.substring(b + 1,e - 1) != "*****".substr(0,n))
      {
         return 0;
      }
      return n;
   }
   function QJO_ShowDifficulty(quest)
   {
      var open = 0;
      var all = 0;
      var i = 0;
      var n;
      var o;
      while(i < quest.objectives.length)
      {
         o = quest.objectives[i];
         n = this.QJO_Stars(o.text);
         if(n > all)
         {
            all = n;
         }
         if(n > open && o.completed == "0" && o.failed == "0")
         {
            open = n;
         }
         i += 1;
      }
      if(open > 0)
      {
         all = open;
      }
      this.LocationIconLarge_mc.gotoAndStop("difficulty" + all);
      if(all == 0)
      {
         return undefined;
      }
      this.LocationText.textField.text = [%s][all - 1];
      this.LocationText.textField.textAutoSize = "shrink";
   }
""" % ",".join('"%s"' % s for s in DIFFICULTY_TIERS)


def patch(t):
    t = replace_once(
        t,
        "if(_loc2_.objectives[_loc2_.objectives.length - 1].failed == 1 || "
        "_loc2_.objectives[_loc2_.objectives.length - 1].completed == 0)",
        "if(this.QuestsList[_loc3_].qjoFailed == true || _loc2_.objectives[_loc2_.objectives.length - 1].failed == 1)",
        "SetQuests: failed when the quest failed or its last objective is failed")
    # qjoFailed: the DLL adds the engine's FAILED quests (which its journal leaves out) as completed
    # entries tagged qjoFailed (EventProcessor.cpp, AddFailedQuests; user 2026-12-21).

    # --- Sections (decided 2026-12-20). Order on screen:
    #     Main -> Companions -> Guilds -> Side -> Completed -> Failed
    # QJO's own Factions header is hidden and never filled: the bounty quests ("Wanted in ...!") sit
    # in Side Quests (user, 2026-12-22; a Bounties section of their own until then), each keeping its
    # stabbed coin purse knotwork from enderal.json (03). Completed follows Side. The header itself
    # stays in the movie because COMPANIONS and GUILDS are duplicates of it (the movie has no linkage
    # ID to attach a new header). Quests are routed by the DLL's per-quest
    # "qjoCategory" (ApplyCategoryOverrides in cpp/src/Utility.cpp), checked before the type rules,
    # because quest TYPE cannot separate Calia and the Rhalata arena (both DarkBrotherhood).
    # A quest with no override falls back by type: main IDs -> Main, types 2-5 (guild-like) ->
    # Guilds, everything else (mapping.json's "faction" IDs, 9 CivilWar, included) -> Side.
    t = replace_once(t, "   var FactionQuestHeader;\n",
                     "   var CompanionQuestHeader;\n   var GuildQuestHeader;\n   var FactionQuestHeader;\n",
                     "declare the new headers")
    t = replace_once(t, "   var aFactionQuests = new Array();\n",
                     "   var aCompanionQuests = new Array();\n   var aGuildQuests = new Array();\n"
                     "   var aFactionQuests = new Array();\n",
                     "declare the new lists")
    t = replace_once(
        t,
        '      this.FactionQuestHeader.QuestHeaderText.textField.text = "$FACTIONS";\n',
        '      this.FactionQuestHeader.QuestHeaderText.textField.text = "$FACTIONS";\n'
        '      this.CompanionQuestHeader = this.FactionQuestHeader.duplicateMovieClip('
        '"CompanionQuestHeader_mc",this.QuestsList_mc.getNextHighestDepth());\n'
        '      this.CompanionQuestHeader.QuestHeaderKnotwork.gotoAndStop("%s");\n' % FELLOWSHIP +
        '      this.CompanionQuestHeader.QuestHeaderText.textField.text = "$COMPANIONS";\n'
        '      this.GuildQuestHeader = this.FactionQuestHeader.duplicateMovieClip('
        '"GuildQuestHeader_mc",this.QuestsList_mc.getNextHighestDepth());\n'
        '      this.GuildQuestHeader.QuestHeaderKnotwork.gotoAndStop("%s");\n' % SHIELD +
        '      this.GuildQuestHeader.QuestHeaderText.textField.text = "$GUILDS";\n',
        "constructor: Companions and Guilds headers")

    def branch(cat, category, lst):
        return ('               else if(this.QuestsList[_loc3_].qjoCategory == "%s")\n'
                "               {\n"
                '                  _loc2_.category = "%s";\n'
                "                  this.%s.push(_loc2_);\n"
                '                  this.%s.sortOn("timeIndex");\n'
                "               }\n") % (cat, category, lst, lst)
    t = replace_once(
        t,
        '                  _loc2_.category = "misc";\n'
        "                  this.SetMiscObjectives(_loc2_);\n"
        "               }\n",
        '                  _loc2_.category = "misc";\n'
        "                  this.SetMiscObjectives(_loc2_);\n"
        "               }\n"
        + branch("main", "main", "aMainQuests")
        + branch("companion", "companion", "aCompanionQuests")
        + branch("guild", "guild", "aGuildQuests")
        + branch("side", "side", "aSideQuests").replace(
            '.qjoCategory == "side")', '.qjoCategory == "side" || this.QuestsList[_loc3_].qjoCategory == "misc")'),
        "SetQuests: per-quest category override")
    t = replace_once(
        t,
        "               else if(this.containsElement(this.aFactionIDs,_loc2_.type))\n",
        '               else if(this.containsElement(["2","3","4","5"],String(_loc2_.type)))\n'
        "               {\n"
        '                  _loc2_.category = "guild";\n'
        "                  this.aGuildQuests.push(_loc2_);\n"
        '                  this.aGuildQuests.sortOn("timeIndex");\n'
        "               }\n"
        "               else if(this.containsElement(this.aFactionIDs,_loc2_.type))\n",
        "SetQuests: guild-like types fall back to Guilds")
    t = replace_once(
        t,
        '                  _loc2_.category = "faction";\n'
        "                  this.aFactionQuests.push(_loc2_);\n"
        '                  this.aFactionQuests.sortOn("timeIndex");\n',
        '                  _loc2_.category = "side";\n'
        "                  this.aSideQuests.push(_loc2_);\n"
        '                  this.aSideQuests.sortOn("timeIndex");\n',
        "SetQuests: faction types go to Side")
    t = replace_once(
        t,
        "      this.PopulateQuestCategory(this.SideQuestHeader,this.aSideQuests,this.MainQuestHeader,this.aMainQuests,false);\n",
        "      this.PopulateQuestCategory(this.CompanionQuestHeader,this.aCompanionQuests,this.MainQuestHeader,this.aMainQuests,false);\n"
        "      this.PopulateQuestCategory(this.GuildQuestHeader,this.aGuildQuests,this.CompanionQuestHeader,this.aCompanionQuests,false);\n"
        "      this.PopulateQuestCategory(this.SideQuestHeader,this.aSideQuests,this.GuildQuestHeader,this.aGuildQuests,false);\n",
        "SetQuests: Companions and Guilds between Main and Side")

    # --- Main Quests emblem: the vanilla dragon is Skyrim's. The Holy Order's eye and sword (frame
    # HolyOrder, added by 06; user 2026-12-21; the Dawnguard sun until then). The header points at it
    # and the empty-journal default at the quests' compact one (2026-12-23) here; each main quest's own title knotwork comes from
    # enderal.json ("type": "HolyOrderQuest", 03-text-and-categories.py).
    for old_line, what in (
            ('this.MainQuestHeader.QuestHeaderKnotwork.gotoAndStop("Main");', "Main header"),
            ('this.TitleKnotwork.gotoAndStop("main");', "title default"),
            ('this.BackgroundKnotwork.gotoAndStop("main");', "background default"),
            ('this.TitleKnotwork.gotoAndStop("Main");', "title, no quests"),
            ('this.BackgroundKnotwork.gotoAndStop("Main");', "background, no quests")):
        piece = HOLY if what == "Main header" else HOLY_QUEST
        t = replace_once(t, old_line, old_line.replace('("Main")', '("%s")' % piece)
                         .replace('("main")', '("%s")' % piece), "Holy Order knotwork: " + what)
    # Completed and Failed: an hourglass, whole and shattered (the Cycle's time run out); QJO's stock
    # Completed and Failed frames until 2026-12-21. Each finished quest keeps its own section's knotwork.
    t = replace_once(t, 'this.CompletedQuestHeader.QuestHeaderKnotwork.gotoAndStop("Completed");',
                     'this.CompletedQuestHeader.QuestHeaderKnotwork.gotoAndStop("%s");' % HOURGLASS,
                     "hourglass knotwork: Completed header")
    t = replace_once(t, 'this.FailedQuestHeader.QuestHeaderKnotwork.gotoAndStop("Failed");',
                     'this.FailedQuestHeader.QuestHeaderKnotwork.gotoAndStop("%s");' % HOURGLASS_BROKEN,
                     "broken hourglass knotwork: Failed header")
    # Side Quests: the Enderal logo (frame Enderal, added by 06; user 2026-12-21), in place of the plain
    # stock endpiece; each side quest's own knotwork comes from enderal.json (03).
    t = replace_once(t, 'this.SideQuestHeader.QuestHeaderKnotwork.gotoAndStop("Misc");',
                     'this.SideQuestHeader.QuestHeaderKnotwork.gotoAndStop("%s");' % ENDERAL,
                     "Enderal knotwork: Side header")
    # Misc Objectives screen (X): its header and faded background knot drew the stock "Favor"
    # scrollwork; now the open book, as on the collection quests themselves (user 2026-12-21).
    for part in ("header", "backgroundKnot"):
        t = replace_once(t, 'this.MiscQuestsScreen.%s.gotoAndStop("Favor");' % part,
                         'this.MiscQuestsScreen.%s.gotoAndStop("%s");' % (part, ENDERAL_MISC),
                         "EnderalMisc knotwork: Misc screen " + part)

    # --- Long titles (seen in game 2026-12-20): the list's title field (~625 px) and the selected
    # quest's title (~360 px) are single-line with no shrink, so "ASK FOR WORK AT THE GOLDEN
    # SICKLE" showed as "...SICKL" and "...SI". Enderal has many titles that long ("Part of
    # Something Momentous, Part III", "Every Day like the Last, Part III"). Scaleform's
    # textAutoSize "shrink" scales the font down to fit, as QJO already does for the description.
    # --- Quest rows under Companions and Guilds ended ~57 px (1920 wide) left of those under Main and
    # Side (user, ScreenShot88-90, 2026-12-21; untracked Arcane Fever sat with tracked The Void). Rows
    # are placed at questHeader._x - 50, and those two headers are duplicateMovieClip copies of the
    # (now hidden) Factions header, whose _x reads short in game although they draw in line. Every header sits at
    # x 788 twips in the timeline, so all rows take Main's.
    # --- Mouse wheel (user, ScreenShot91, 2026-12-22): with completed/failed quests hidden, the wheel
    # would not scroll down to the one quest below the fold (then under Bounties), though it scrolled up. QJO
    # refuses a scroll down when questsListHeight - mask height < 0.1, but the list's top position is
    # mask y + 160 and its bottom one mask y + mask height - questsListHeight, so any overflow under
    # 160 px could never be reached (shown, the completed list overflows by far more). Refuse only
    # when the list is already at its bottom position.
    t = replace_once(t, "this.questsListHeight - this.QuestsScrollMask_mc._height < _loc5_ && delta < 0",
                     "this.QuestsList_mc._y <= _loc3_ + _loc5_ && delta < 0",
                     "wheel: scroll down until the list's bottom position")
    t = replace_once(t, "{_x:questHeader._x - 50,_y:questHeader._y + 45 + _loc4_}",
                     "{_x:this.MainQuestHeader._x - 50,_y:questHeader._y + 45 + _loc4_}",
                     "quest rows share the Main header's x")
    t = replace_once(t, "      this.QuestTitle.textField.text = quest.title.toUpperCase();\n",
                     '      this.QuestTitle.textField.textAutoSize = "shrink";\n'
                     "      this.QuestTitle.textField.text = quest.title.toUpperCase();\n",
                     "shrink the selected quest's title to fit")
    t = replace_once(t, "         _loc2_.textField.text = _loc5_;\n",
                     '         _loc2_.textField.textAutoSize = "shrink";\n'
                     "         _loc2_.textField.text = _loc5_;\n",
                     "shrink list titles to fit")

    # --- Misc Objectives. The screen lists the "Miscellaneous" entry, which the engine fills from
    # Misc-typed quests. None of Enderal's 23 Misc quests (nor FS's, ours, or the Enderal mods in
    # reference/mods/) has objectives, so in stock Enderal it is always empty.
    # WD-129 (user, 2026-12-21): Enderal's collection quests (enderal.json "category": "misc", from 03)
    # list their OPEN objectives here instead of appearing under Side Quests. A collection quest with
    # no open objective goes to Side, so a running quest never vanishes;
    # a finished one goes to Completed as before. SetMiscObjectives rebuilds the screen from ONE
    # quest, so the rows are gathered during the loop (the engine's own Miscellaneous entry too) and
    # the screen is built once after it. Each row carries its quest's formID and active state, which
    # the screen's toggle sends to ToggleQuestActive; toggling one row updates its siblings.
    # The engine lists quests newest first; the rows are reversed so the oldest is at the top
    # (user, after testing in game 2026-12-21).
    t = replace_once(t, "   var aMiscQuestClipsContainer = new Array();\n",
                     "   var aMiscQuestClipsContainer = new Array();\n   var QJO_aMisc = new Array();\n",
                     "declare the gathered misc rows")
    t = replace_once(t, "                  this.SetMiscObjectives(_loc2_);\n",
                     "                  this.QJO_aMisc = this.QJO_aMisc.concat(_loc2_.objectives);\n",
                     "SetQuests: gather the engine's misc rows")
    t = replace_once(
        t,
        '               else if(this.QuestsList[_loc3_].qjoCategory == "main")\n',
        '               else if(this.QuestsList[_loc3_].qjoCategory == "misc" && this.QJO_TakeMisc(_loc2_))\n'
        "               {\n"
        '                  _loc2_.category = "misc";\n'
        "               }\n"
        '               else if(this.QuestsList[_loc3_].qjoCategory == "main")\n',
        "SetQuests: collection quests go to the Misc screen")
    t = replace_once(
        t,
        "            _loc3_ = _loc3_ + 1;\n         }\n      }\n"
        "      this.PopulateQuestCategory(this.MainQuestHeader,this.aMainQuests,undefined,undefined,false);\n",
        "            _loc3_ = _loc3_ + 1;\n         }\n"
        "         if(this.QJO_aMisc.length > 0)\n         {\n"
        "            this.QJO_aMisc.reverse();\n"
        "            this.SetMiscObjectives({objectives:this.QJO_aMisc});\n"
        "         }\n      }\n"
        "      this.PopulateQuestCategory(this.MainQuestHeader,this.aMainQuests,undefined,undefined,false);\n",
        "SetQuests: build the Misc screen once")
    t = replace_once(
        t,
        "   function SetMiscObjectives(quest)\n",
        MISC_METHODS + "   function SetMiscObjectives(quest)\n",
        "the misc helpers")
    t = replace_once(
        t,
        '      gfx.io.GameDelegate.call("ToggleQuestActive",[objective.formID]);\n   }\n',
        '      gfx.io.GameDelegate.call("ToggleQuestActive",[objective.formID]);\n'
        "      this.QJO_SyncMiscActive(objective);\n   }\n",
        "OnMiscObjectiveSelected: keep the quest's other rows in step")
    t = replace_once(
        t,
        "      this.PopulateQuestCategory(this.FactionQuestHeader,this.aFactionQuests,this.SideQuestHeader,this.aSideQuests,false);\n",
        "      this.FactionQuestHeader._visible = false;\n"
        "      this.showMiscButton._visible = this.aMiscQuestClipsContainer.length > 0;\n"
        "      this.showMiscText._visible = this.aMiscQuestClipsContainer.length > 0;\n",
        "hide the Misc Objectives button while the list is empty; no Factions section")
    # Completed follows Side, with the Factions header gone (and so does the list height when it is hidden).
    t = replace_once(
        t,
        "this.PopulateQuestCategory(this.CompletedQuestHeader,this.aCompletedQuests,this.FactionQuestHeader,this.aFactionQuests,true);",
        "this.PopulateQuestCategory(this.CompletedQuestHeader,this.aCompletedQuests,this.SideQuestHeader,this.aSideQuests,true);",
        "Completed follows Side", count=2)
    t = replace_once(
        t,
        "this.questsListHeight = this.FactionQuestHeader._y + this.FactionQuestHeader._height + this.aFactionQuests.length * 40",
        "this.questsListHeight = this.SideQuestHeader._y + this.SideQuestHeader._height + this.aSideQuests.length * 40",
        "list height ends at Side while Completed is hidden")
    t = replace_once(
        t,
        "         else if((details.code == 81 || details.navEquivalent == gfx.ui.NavigationCode.GAMEPAD_X) && this.MiscQuestsScreen._visible == false)\n",
        "         else if((details.code == 81 || details.navEquivalent == gfx.ui.NavigationCode.GAMEPAD_X) && this.MiscQuestsScreen._visible == false && this.aMiscQuestClipsContainer.length > 0)\n",
        "ignore the Misc Objectives key while the list is empty")

    # --- Empty sections are hidden (user, 2026-12-29): a section with no quest in it shows no header, and
    # the next one takes its place. A hidden header still gets the _y it would have had, adding nothing
    # below it, so the chain of "previous" headers holds through any run of empty sections.
    t = replace_once(
        t,
        "         questHeader._y = previousCategoryHeader._y + 50 + 40 * previousQuestsList.length;\n      }\n",
        "         questHeader._y = previousCategoryHeader._y + (previousQuestsList.length <= 0 ? 0 : 50 + 40 * previousQuestsList.length);\n      }\n"
        "      questHeader._visible = questsList.length > 0;\n",
        "PopulateQuestCategory: hide an empty section")
    # The list's height is measured from its last header; when that one is hidden, take its 50 px step back,
    # or the wheel scrolls past the end. (Failed is only the last header when it has quests.)
    for header, lst in (("SideQuestHeader", "aSideQuests"), ("CompletedQuestHeader", "aCompletedQuests")):
        old = "this.%s._height + this.%s.length * 40" % (header, lst)
        t = replace_once(t, old, old + " - (this.%s.length <= 0 ? 50 : 0)" % lst,
                         "list height without an empty last section: " + header)

    # --- The level bar (user, 2026-12-29: it filled differently here than on General Stats and System). Its clip
    # runs from frame 1 (full) to 140 (empty). QJO's 140 - xpProgress asked for frame 0 on a full bar, which is
    # what a level-up still waiting to fire gives, and this clip has no stop() to hold it. Use the journal
    # meter's own formula (Components.Meter), so both pages land on the same frame.
    t = replace_once(t, "LevelProgressBar.gotoAndStop(140 - xpProgress);",
                     "LevelProgressBar.gotoAndStop(Math.floor(140 - xpProgress * 139 / 140));",
                     "level bar: the journal meter's frame")

    # --- Tabs (decided 2026-12-20): QJO's menu is a separate menu from the journal, and it had no way
    # back to General Stats or System. LT/RT, the stock journal's tab buttons (user, 2026-12-29; it was LB/RB
    # until then), hand over to the journal at the neighbouring tab: RT -> General Stats (1), LT -> System (2), the same
    # order the journal's own tab row cycles in. The DLL's SwitchJournalTab saves this menu's state,
    # closes it and opens the journal on that page.
    t = replace_once(
        t,
        "         else if(details.navEquivalent == gfx.ui.NavigationCode.UP)\n",
        "         else if((details.navEquivalent == gfx.ui.NavigationCode.GAMEPAD_L2 || details.navEquivalent == gfx.ui.NavigationCode.GAMEPAD_R2) && this.MiscQuestsScreen._visible == false)\n"
        "         {\n"
        '            gfx.io.GameDelegate.call("SwitchJournalTab",[details.navEquivalent != gfx.ui.NavigationCode.GAMEPAD_L2 ? 1 : 2]);\n'
        "            _loc3_ = true;\n"
        "         }\n"
        "         else if(details.navEquivalent == gfx.ui.NavigationCode.UP)\n",
        "LT/RT hand over to the journal's other tabs")
    # QJO scrolled a long quest's objectives with LT/RT; LB/RB do that now
    for old, new in (("L2", "L1"), ("R2", "R1")):
        t = replace_once(
            t,
            "         else if(details.navEquivalent == gfx.ui.NavigationCode.GAMEPAD_%s)\n" % old,
            "         else if(details.navEquivalent == gfx.ui.NavigationCode.GAMEPAD_%s)\n" % new,
            "LB/RB scroll the objectives")

    # --- With no quest remembered (the first open after starting the game, or the remembered quest is gone), QJO
    # shows the first quest but left the index at -1, so the first tap down "moved" to the quest already shown
    # (user, 2026-12-29). Start on row 0. That tap also cleared the row's "new" marker, so clear it here.
    t = replace_once(
        t,
        "         this.currentQuest = this.aQuestClipsContainer[0].quest;\n         this.iCurrentQuestIndex = -1;\n",
        "         this.currentQuest = this.aQuestClipsContainer[0].quest;\n         this.iCurrentQuestIndex = 0;\n"
        "         if(this.aQuestClipsContainer[0].viewed == 0)\n         {\n"
        "            this.aQuestClipsContainer[0].viewed = 1;\n"
        "            this.aQuestClipsContainer[0].newQuestIndicator._visible = false;\n"
        "            this.aViewedQuests.push(this.currentQuest.title);\n"
        "         }\n",
        "a fresh page starts on the first quest")

    # --- The header: QJO's own "QUESTS" title and quest-marker icon, unnamed in the SWF, are named PageTitle and
    # PageIcon by INSTANCE_NAMES so 07 and 08 can hide them. Those two replace this onLoad with one that
    # builds the look's tabs and frame; what both share is here.
    t = replace_once(t, "class QuestJournal extends MovieClip\n{\n",
                     "class QuestJournal extends MovieClip\n{\n"
                     "   var QJO_Tabs;\n   var QJO_iActiveTab;\n   var bTabsDisabled;\n",
                     "declare the header's members")
    t = replace_once(
        t,
        "   function onLoad()\n   {\n   }\n",
        COMMON_METHODS
        + "   function QJO_SelectTab(aiTab)\n   {\n"
        "      if(aiTab != 0 && this.MiscQuestsScreen._visible == false)\n      {\n"
        '         gfx.io.GameDelegate.call("SwitchJournalTab",[aiTab]);\n'
        "      }\n   }\n"
        "   function onLoad()\n   {\n"
        "      this.QuestsList_mc._y += %d;\n" % LIST_DROP +
        "   }\n"
        "   function QJO_ShowHints()\n   {\n"
        "      this.QJO_HintLT._visible = this.bGamepad == true;\n"
        "      this.QJO_HintRT._visible = this.bGamepad == true;\n"
        "   }\n",
        "onLoad and the shared header methods")

    # --- Hide Completed (in game 2026-12-21): the toggle removes every clip in QuestsList_mc before
    # rebuilding, and the Companions and Guilds headers are runtime duplicates living there (QJO's own
    # headers are timeline-placed, which removeMovieClip cannot remove), so toggling took both
    # sections away for good. Spare them.
    t = replace_once(
        t,
        "            for(var _loc4_ in this.QuestsList_mc)\n            {\n"
        "               this.QuestsList_mc[_loc4_].removeMovieClip();\n            }\n",
        "            for(var _loc4_ in this.QuestsList_mc)\n            {\n"
        "               if(this.QuestsList_mc[_loc4_] != this.CompanionQuestHeader && this.QuestsList_mc[_loc4_] != this.GuildQuestHeader)\n"
        "               {\n"
        "                  this.QuestsList_mc[_loc4_].removeMovieClip();\n"
        "               }\n            }\n",
        "Hide Completed keeps the Companions and Guilds headers")
    t = replace_once(
        t,
        "   function SetGamepad(gamepad)\n   {\n      this.bGamepad = gamepad;\n",
        "   function SetGamepad(gamepad)\n   {\n      this.bGamepad = gamepad;\n"
        "      this.QJO_ShowHints();\n",
        "SetGamepad: the LT/RT hint shows for a gamepad only")

    # --- The quest list sits LIST_DROP px lower (user, 2026-12-21): its top edge lay on the scroll mask's
    # edge, so the MAIN QUESTS box lost its top border (it drew at 15 against Companions' 120). QJO
    # hard-codes where the list rests (-50 = the mask's top + 155) and where scrolling pins the current
    # row at the top (-210, -236); move all of them, and the placed list itself in onLoad (above). The bottom
    # pins (260, 264) keep the last row inside the mask and stay.
    for old, new, count in ((" = -50;", " = %d;" % (-50 + LIST_DROP), 1),
                            ("this.QuestsScrollMask_mc._y + 155", "this.QuestsScrollMask_mc._y + %d" % (155 + LIST_DROP), 3),
                            ("this.QuestsList_mc._y < -210)", "this.QuestsList_mc._y < %d)" % (-210 + LIST_DROP), 1),
                            ("this.QuestsList_mc._y = -210 - ", "this.QuestsList_mc._y = %d - " % (-210 + LIST_DROP), 1),
                            ("this.QuestsList_mc._y < -236)", "this.QuestsList_mc._y < %d)" % (-236 + LIST_DROP), 3),
                            ("this.QuestsList_mc._y = -236 - ", "this.QuestsList_mc._y = %d - " % (-236 + LIST_DROP), 3)):
        t = replace_once(t, old, new, "quest list drop", count=count)
    # --- The current row's lighter bar (see MARK_METHODS): set whenever a quest is shown, when the
    # cursor leaves a row, and after the rows are rebuilt (Hide Completed).
    t = replace_once(t, "   function DisplayQuestData(quest)\n   {\n",
                     MARK_METHODS + "   function DisplayQuestData(quest)\n   {\n      this.QJO_MarkRow();\n",
                     "DisplayQuestData: mark the current row")
    t = replace_once(t, "      this.bInitQuestsLoad = false;\n",
                     "      this.bInitQuestsLoad = false;\n      this.QJO_MarkRow();\n",
                     "SetQuests: mark the current row again")
    t = replace_once(t, "            this._parent._parent.onQuestRollOut(this,this.quest);\n",
                     "            this._parent._parent.onQuestRollOut(this,this.quest);\n"
                     "            this._parent._parent.QJO_MarkRow();\n",
                     "row rollout: the shown quest stays marked")
    # --- Difficulty in the empty location banner (see DIFFICULTY_METHODS).
    t = replace_once(t, "      this.SetLocationText(quest.location);\n",
                     "      this.SetLocationText(quest.location);\n      this.QJO_ShowDifficulty(quest);\n",
                     "DisplayQuestData: difficulty banner")
    t = replace_once(t, "   function SetLocationText(location)\n",
                     DIFFICULTY_METHODS + "   function SetLocationText(location)\n",
                     "the difficulty helpers")
    return bake_strings(t)


# The Misc Objectives screen (sprite 274) draws its faded backgroundKnot from QJO's private copy of
# the endpieces (sprite 272: the stock frames only, so gotoAndStop("EnderalMisc") missed and it played
# through every frame, flickering; seen in game 2026-12-21). Point it at the shared imported endpiece
# sprite (50), as the header beside it and the quest page's BackgroundKnotwork already are; the pieces
# share one coordinate system (the plain Misc shape is identical in both).
CHARACTER_SWAPS = [("274", 7, "backgroundKnot", 272, 50)]
# ...and fit it inside the card (user, screenshots 2026-12-21). The card does NOT clip it: at stock size
# (1271 px) its tail showed over the quest list and the arc's claws hung below the card. Scaled to 85%
# (~1080 px), centred across the card (x 419-1499 of its inside 399-1519 at 1920x1080) and low, the
# claws' tips at y ~850 just above the bottom border (860). Measured on ScreenShot86: one screen pixel
# is ~13.4 twips in this sprite; the piece's right end sat at x 1487, its top at y 688.
# Raised 456 twips (~34 px) for the open book (ScreenShot97, 2026-12-22): it hangs lower than the cut-off
# logo did, and even shrunk its cover crossed the bottom border.
FRAME_MATRICES_MISC = [("274", 1, 7, 50, (5.1687, 5.1687, 19657, -1422), (4.392, 4.392, 17514, 1107))]

# The section headers' knotwork (sprite 59) fits inside the list's scroll mask (user, ScreenShot111,
# 2026-12-23): our pieces run to x -5647, 365 twips past the mask's left edge, so every tail was cut square.
# Drawn at HEADER_KNOT about the bracket (its right end x -2348, its middle y 343), which stays where it was.
HEADER_KNOT = 0.88
FRAME_MATRICES_HEADER = [("59", 1, 3, 50, (1.0, 1.0, 258, -302),
                          (HEADER_KNOT, HEADER_KNOT, round(258 - 2348 * (1 - HEADER_KNOT)), round(-302 + 343 * (1 - HEADER_KNOT))))]

# QJO's header sprite (89) places its "$QUESTS" title and the quest icon unnamed.
INSTANCE_NAMES = [("89", 4, 72, "PageTitle"), ("89", 5, 74, "PageIcon")]


def main():
    cfg = tools()
    patch_swf(cfg, SRC, OUT, HERE / "questjournal.upstream.sha256", {QJ: patch},
              instance_names=INSTANCE_NAMES, field_texts=FIELD_TEXTS, frame_colors=FRAME_COLORS + FRAME_COLORS_ROWS,
              csm_settings=CSM_SETTINGS, frame_matrices=FRAME_MATRICES + FRAME_MATRICES_MISC + FRAME_MATRICES_HEADER, character_swaps=CHARACTER_SWAPS, frame_offsets=FRAME_OFFSETS_ROWS,
              must_have={QJ: ["if(this.QuestsList[_loc3_].qjoFailed == true || _loc2_.objectives[_loc2_.objectives.length - 1].failed == 1)",
                              '"COMPANIONS"', '"GUILDS"', 'CompanionQuestHeader.QuestHeaderKnotwork.gotoAndStop("%s")' % FELLOWSHIP,
                              'CompletedQuestHeader.QuestHeaderKnotwork.gotoAndStop("%s")' % HOURGLASS,
                              'FailedQuestHeader.QuestHeaderKnotwork.gotoAndStop("%s")' % HOURGLASS_BROKEN,
                              'SideQuestHeader.QuestHeaderKnotwork.gotoAndStop("%s")' % ENDERAL,
                              'MiscQuestsScreen.header.gotoAndStop("%s")' % ENDERAL_MISC,
                              'MiscQuestsScreen.backgroundKnot.gotoAndStop("%s")' % ENDERAL_MISC,
                              'this.QuestTitle.textField.textAutoSize = "shrink";',
                              '_loc2_.textField.textAutoSize = "shrink";',
                              "this.showMiscButton._visible = this.aMiscQuestClipsContainer.length > 0;",
                              "this.MiscQuestsScreen._visible == false && this.aMiscQuestClipsContainer.length > 0)", 'qjoCategory == "companion"',
                              'qjoCategory == "guild"', "this.FactionQuestHeader._visible = false;",
                              "PopulateQuestCategory(this.CompanionQuestHeader,this.aCompanionQuests,this.MainQuestHeader",
                              "PopulateQuestCategory(this.GuildQuestHeader,this.aGuildQuests,this.CompanionQuestHeader",
                              "PopulateQuestCategory(this.SideQuestHeader,this.aSideQuests,this.GuildQuestHeader",
                              "PopulateQuestCategory(this.CompletedQuestHeader,this.aCompletedQuests,this.SideQuestHeader",
                              'GameDelegate.call("SwitchJournalTab",[details.navEquivalent != gfx.ui.NavigationCode.GAMEPAD_L2 ? 1 : 2]',
                              "         else if(details.navEquivalent == gfx.ui.NavigationCode.GAMEPAD_L1)",
                              "         else if(details.navEquivalent == gfx.ui.NavigationCode.GAMEPAD_R1)",
                              "function QJO_SelectTab(aiTab)",
                              "this.QuestsList_mc[_loc4_] != this.CompanionQuestHeader && this.QuestsList_mc[_loc4_] != this.GuildQuestHeader",
                              "this.iCurrentQuestIndex = 0;", "this.aViewedQuests.push(this.currentQuest.title);",
                              "function QJO_ShowHints()", "this.QJO_ShowHints();",
                              'qjoCategory == "misc" && this.QJO_TakeMisc(_loc2_))',
                              "this.QJO_aMisc.reverse();", "this.SetMiscObjectives({objectives:this.QJO_aMisc});", "this.QJO_SyncMiscActive(objective);",
                              "this.QJO_ShowDifficulty(quest);", "this.QJO_MarkRow();", "this._parent._parent.QJO_MarkRow();", "{_x:this.MainQuestHeader._x - 50,", "this.QuestsList_mc._y <= _loc3_ + _loc5_ && delta < 0",
                              'this.LocationIconLarge_mc.gotoAndStop("difficulty" + all);']
                             + as2_functions(MARK_METHODS) + as2_functions(MISC_METHODS) + as2_functions(DIFFICULTY_METHODS) + as2_functions(COMMON_METHODS)},
              must_not_have={QJ: [".completed == 0)", "this.SetMiscObjectives(_loc2_);", '"$ENDERAL"', '_REGION"', *('"%s"' % k for k in USES),
                                  'Knotwork.gotoAndStop("Main")', 'Knotwork.gotoAndStop("main")', '"BOUNTIES"', 'qjoCategory == "bounty"',
                                  "this.PopulateQuestCategory(this.FactionQuestHeader", "this.aFactionQuests.push(", "this.FactionQuestHeader._y"]})


if __name__ == "__main__":
    main()
