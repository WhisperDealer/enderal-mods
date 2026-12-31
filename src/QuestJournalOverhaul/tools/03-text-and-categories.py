r"""Translation strings, quest-category mapping and per-quest knotwork for the Enderal conversion.

translations/Quest Journal Overhaul_ENGLISH.txt  <- upstream file, with:
  - "$COMPANIONS" and "$GUILDS" added (decided 2026-12-20; the patched menu shows
    Main -> Companions -> Guilds -> Side -> Completed -> Failed; QJO's own Factions header is
    hidden, see 02-patch-menu.py. Until 2026-12-22 it served as BOUNTIES and "$FACTIONS" was
    retitled so; the bounty quests now sit in Side Quests)
  - the Skyrim / Morrowind / Cyrodiil / Oblivion place keys removed. Enderal quests carry no
    location at all (decided 2026-12-20: Enderal's regions are not holds with a capital and a
    ruler, so a "<region>, <province>" banner misdescribes them); QJO then leaves the banner empty.

quests/categories/mapping.json  <- the TYPE fallback for quests with no "category" (other mods):
  main    = 1 MainQuest
  faction = 9 CivilWar, which the patched menu files under SIDE QUESTS (no Factions section)
  types 2-5 (guild-like) go to GUILDS by a rule in the patched menu; everything else to SIDE
  QUESTS (0 and 6 are folded into 8 by the menu itself)

quests/enderal.json  <- per-quest section ("category") and knotwork ("type").
  Section, from SureAI's own journal Filter folder (the field that names a questline), because
  quest TYPE cannot separate them (Calia and the Rhalata arena are both DarkBrotherhood):
    companion = Filter "Characters\..." (Jespar, Calia), EXCEPT Dijaam's CQ_D_01 "From Dust to
                Gold" and Tharael's FS_CQT01 "Brothers", which are guild quests (user's calls,
                2026-12-20 and 2026-12-29)
    guild     = Filter "Side Quests\Golden Sickle\", CQ_D_01, FS_CQT01, and the Rhalata arena line (type
                DarkBrotherhood in the Rhalata folder; user's call). NOT FS_NQR_SQ_01 (Rhalata
                folder, SideQuest).
    bounty    = the "Wanted in ...!" quests (type CivilWar in the Bounty folder). NOT NQ18 "Find
                Max Niceblood!" (Bounty folder but a SideQuest: user's call). Written to the JSON
                as "side" (user, 2026-12-22: no Bounties section); kept apart here only for their
                knotwork.
    side      = NQ31 "The Art of Combat": typed CompanionQuests, filed as a Collectible.
    misc      = the other "Side Quests\Collectibles\" quests (WD-129, user's call 2026-12-21): NQ02
                Strange Horizons, NQ25 The Butcher of Ark, NQ29 Myths and Legends, NQ36 Lost Hearts.
                Their OPEN objectives are listed on the Misc Objectives screen and the quest is left
                out of Side Quests (02-patch-menu.py); the quests' records are not retyped. NOT
                FS_NQ10 "Home of the Forsaken" (user's call)
                nor NQ31.
  The DLL copies "category" onto the journal entry as qjoCategory (cpp/src/Utility.cpp).
  Knotwork: QJO draws a quest's title knotwork from the frame numbered by
  its quest TYPE: 4 is the Dark Brotherhood skull, 5 the Companions wolf, 9 the Imperial dragon.
  Enderal uses those types for Calia/Rhalata, Jespar and the bounties, so their knotwork is pointed
  at the plain side-quest frame 8. A JSON "type" changes only the drawing (the category comes from
  the real type), and an entry with no "location" makes the DLL send "none". MainQuest-typed quests
  are pointed at the HolyOrder frame that 06 adds: the Holy Order's eye and sword, also the Main
  header's emblem (user 2026-12-21; frame 13, the Dawnguard sun, until then). Type 3
  (the guild, a key) is left alone. Every quest in COMPANIONS draws frame 4, the skull, whatever its type
  (every companion comes back from death; frame 10, the moon, shows a vampire's face).
  Every bounty quest draws frame 25 (Bounty, added by 06), the stabbed coin purse (frame 2, the
  eye, until 2026-12-21; the Bounties header drew it too until 2026-12-22), and every quest in GUILDS its section's emblem (the Golden Sickle's ThievesGuild type had drawn a key, the Rhalata arena's
  the plain side-quest piece).
  Faction knotworks (user, 2026-12-21) override the section's emblem, by frame LABEL (06 adds them):
    GoldenSickle = Filter "Side Quests\Golden Sickle\" and Dijaam's CQ_D_01 (a Golden Sickle story)
    Rhalata      = the arena line (FS_NQR01-05) and Tharael's "Brothers" FS_CQT01 (the Rhalata's
                   companion; in GUILDS since 2026-12-29). NOT FS_NQR_SQ_01, which is a side quest.
  So every quest in GUILDS now draws its faction's piece; the Guilds header keeps the shield.
  The Enderal logo (user, 2026-12-21; frames 06 adds): every SIDE QUESTS quest (NQ31, and every
  uncategorised quest of a type the menu files there: SideQuest, None, Misc) draws "Enderal", the whole
  emblem, as the Side header does (02); until then the plain frame 8. The four misc (collection) quests
  draw "EnderalMisc", the open book (the cut-off logo until 2026-12-22).
  Since 2026-12-23 (user) main and side quests draw compact pieces of their own, HolyOrderQuest and
  EnderalQuest; the wide HolyOrder and Enderal are on the section headers only.
  Every quest here carries a "category" (2026-12-31), also where its type would file it right: Jelidity's
  Knotwork writes a knotwork ID over the type, so with it installed the type says nothing about the section.
  Keyed by the DEFINING plugin, because the DLL looks quests up by GetFile(0).
  Read from reference/base/{Skyrim,EnderalFS}/Quests (gitignored; regenerate it with
  /spriggit-decompile-reference if it is missing). FS's copy of an overridden quest wins.

knotwork/interface/quests/enderal.json, veldun/interface/quests/enderal.json  <- the same without "type", for the two
  versions where Knotwork's INI chooses the piece (questpage.py's knotwork part).

Run:  py -I src/QuestJournalOverhaul/tools/03-text-and-categories.py
"""
import glob
import json
import pathlib
import re
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from emblems import BOUNTY_KNOTWORK, EMBLEMS, FACTION_KNOTWORK, MAIN_QUEST_KNOTWORK, MISC_KNOTWORK, PLAIN_FRAME, SIDE_QUEST_KNOTWORK  # noqa: E402
from swfpatch import MOD, REPO, die, translation_lines  # noqa: E402

SRC = MOD / "upstream" / "interface" / "translations" / "Quest Journal Overhaul_ENGLISH.txt"
OUT = MOD / "interface" / "translations" / "Quest Journal Overhaul_ENGLISH.txt"
MAPPING = MOD / "interface" / "quests" / "categories" / "mapping.json"
ENDERAL_JSON = MOD / "interface" / "quests" / "enderal.json"
KNOTWORK_JSONS = [MOD / look / "interface" / "quests" / "enderal.json" for look in ("knotwork", "veldun")]

DROP_PREFIXES = ("$SKYRIM", "$MORROWIND", "$CYRODIIL", "$OBLIVION")
DROP_SUFFIXES = ("_HOLD", "_TERRITORIES", "_COUNTY", "_PLANE")

NEUTRAL_KNOTWORK_TYPES = {"DarkBrotherhood", "CompanionQuests", "CivilWar"}
# Types the menu files under Side Quests when a quest has no category (0 and 6 fold into 8, SideQuest)
SIDE_TYPES = {"None", "SideQuest", "Misc"}
PLUGINS = {"Skyrim.esm", "Enderal - Forgotten Stories.esm"}
# Collectibles that stay quests rather than Misc objectives (WD-129): FS_NQ10 by the user's call,
# NQ31 (already "side" above) is listed too so the rule reads on its own.
NOT_MISC = {"FS_NQ10", "NQ31"}
MISC_QUESTS = {"NQ02", "NQ25", "NQ29", "NQ36"}


def translations():
    out, dropped = [], 0
    for ln in translation_lines(SRC):
        k = ln.split("\t", 1)[0]
        if k.startswith(DROP_PREFIXES) or k.endswith(DROP_SUFFIXES):
            dropped += 1
            continue
        out.append(ln)
    if dropped < 15:
        die(f"unexpected upstream file: dropped {dropped}")
    while out and out[-1] == "":
        out.pop()
    out.append("$COMPANIONS\tCOMPANIONS")
    out.append("$GUILDS\tGUILDS")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(("\r\n".join(out) + "\r\n").encode("utf-16"))  # utf-16 codec writes the LE BOM
    return dropped


def category(edid, ty, fl):
    if edid == "CQ_D_01":  # Dijaam, "From Dust to Gold": a Golden Sickle story, not a companion
        return "guild"
    if edid == "FS_CQT01":  # Tharael, "Brothers": a Rhalata story (user, 2026-12-29)
        return "guild"
    if fl.startswith("Characters\\"):
        return "companion"
    if fl.startswith("Side Quests\\Golden Sickle\\"):
        return "guild"
    if fl.startswith("Side Quests\\Bounty\\") and ty == "CivilWar":
        return "bounty"
    if fl.startswith("Side Quests\\Rhalata\\") and ty == "DarkBrotherhood":
        return "guild"
    if edid == "NQ31":
        return "side"
    if fl.startswith("Side Quests\\Collectibles\\") and edid not in NOT_MISC:
        return "misc"
    return None


def faction(edid, ty, fl):
    """The faction knotwork a quest draws, or None."""
    if fl.startswith("Side Quests\\Golden Sickle\\") or edid == "CQ_D_01":
        return "golden_sickle"
    if edid == "FS_NQR01":  # Blood and Dust: the Rhalata are only named at its end
        return "dust_pit"
    if (fl.startswith("Side Quests\\Rhalata\\") and ty == "DarkBrotherhood") or edid == "FS_CQT01":
        return "rhalata"
    if fl.startswith("Characters\\Calia\\"):
        return "calia"
    if fl.startswith("Characters\\Jespar\\"):
        return "jespar"
    return None


def knotwork():
    quests = {}  # EditorID -> (defining plugin, type); EnderalFS first so its overrides win
    for tree in ("EnderalFS", "Skyrim"):
        files = glob.glob(str(REPO / "reference" / "base" / tree / "Quests" / "*"))
        if not files:
            die(f"reference/base/{tree}/Quests is empty: run /spriggit-decompile-reference")
        for f in files:
            s = open(f, encoding="utf-8").read()
            if "\nObjectives:" not in s:
                continue
            edid = re.search(r"^EditorID: (\S+)", s, re.M).group(1)
            if edid in quests:
                continue
            plugin = re.search(r"^FormKey: [0-9A-F]{6}:(.+?)\s*$", s, re.M).group(1)
            if plugin not in PLUGINS:
                die(f"{edid}: unexpected defining plugin {plugin}")
            ty = re.search(r"^Type: (\S+)", s, re.M)
            fl = re.search(r"^Filter: (.+?)\s*$", s, re.M)
            quests[edid] = (plugin, ty.group(1) if ty else "None", fl.group(1) if fl else "")

    out = {p: {} for p in sorted(PLUGINS)}
    counts = {"companion": 0, "guild": 0, "bounty": 0, "side": 0, "misc": 0, "plain": 0, "main": 0, "enderal": 0}
    factions = {f: set() for f in FACTION_KNOTWORK}
    misc = set()
    for edid, (plugin, ty, fl) in sorted(quests.items()):
        entry = {}
        cat = category(edid, ty, fl)
        if cat:
            entry["category"] = "side" if cat == "bounty" else cat  # no Bounties section (2026-12-22)
            counts[cat] += 1
            if cat == "misc":
                misc.add(edid)
        fac = faction(edid, ty, fl)
        if fac:  # a faction's own piece, whatever the quest's section or type
            entry["type"] = FACTION_KNOTWORK[fac][1]
            factions[fac].add(edid)
        elif cat == "bounty":  # the stabbed coin purse, in Side Quests
            entry["type"] = BOUNTY_KNOTWORK[0]
        elif cat in EMBLEMS:  # a section's own emblem, whatever the quest's type
            entry["type"] = EMBLEMS[cat][0]
        elif cat == "misc":  # the open book
            entry["type"] = MISC_KNOTWORK[1]
        elif cat == "side" or (cat is None and ty in SIDE_TYPES):  # the Enderal logo
            entry["type"] = SIDE_QUEST_KNOTWORK[1]
            entry["category"] = "side"
            counts["enderal"] += 1
        elif ty in NEUTRAL_KNOTWORK_TYPES:
            entry["type"] = PLAIN_FRAME
            counts["plain"] += 1
        elif ty == "MainQuest":  # the Holy Order's compact piece
            entry["type"] = MAIN_QUEST_KNOTWORK[1]
            entry["category"] = "main"
            counts["main"] += 1
        if entry:
            out[plugin][edid] = entry
    # exact totals for Enderal SE 2.1.4.4: a change means the game data or the rules moved
    expected = {"companion": 12, "guild": 16, "bounty": 3, "side": 1, "misc": 4, "plain": 0, "main": 32, "enderal": 44}
    if counts != expected:
        die(f"category/knotwork counts {counts}, expected {expected}")
    want = {
        "golden_sickle": {"NQ_G_00", "NQ_G_01", "NQ_G_02", "NQ_G_03", "NQ_G_04", "NQ_G_05", "NQ_G_06",
                          "NQ_G_07Dijaam", "NQ_G_07Mael", "CQ_D_01"},
        "dust_pit": {"FS_NQR01"},
        "rhalata": {"FS_NQR02", "FS_NQR03", "FS_NQR04", "FS_NQR05", "FS_CQT01"},
        "calia": {f"CQC0{n}" for n in range(1, 7)},
        "jespar": {f"CQJ0{n}" for n in range(1, 7)},
    }
    if factions != want:
        die(f"faction knotworks {factions} != {want}")
    if misc != MISC_QUESTS:
        die(f"misc quests {sorted(misc)} != {sorted(MISC_QUESTS)}")
    n = sum(len(v) for v in out.values())
    if any(set(q) != {"category", "type"} for p in out.values() for q in p.values()):
        die("a quest has no category or no knotwork")
    bare = {p: {e: {"category": q["category"]} for e, q in v.items()} for p, v in out.items()}
    for path, data in [(ENDERAL_JSON, out)] + [(p, bare) for p in KNOTWORK_JSONS]:
        path.parent.mkdir(parents=True, exist_ok=True)
        with open(path, "w", encoding="utf-8", newline="\n") as fh:
            json.dump(data, fh, indent=2)
            fh.write("\n")
    back = json.loads(ENDERAL_JSON.read_text(encoding="utf-8"))
    if any("location" in q for p in back.values() for q in p.values()):
        die("enderal.json must carry no locations")
    return n, len(quests)


def main():
    dropped = translations()
    MAPPING.parent.mkdir(parents=True, exist_ok=True)
    MAPPING.write_text(json.dumps({"main": [1], "faction": [9]}, indent="\t") + "\n",
                       encoding="utf-8")
    n, total = knotwork()
    print(f"OK  translations: dropped {dropped} Skyrim place keys; mapping.json; "
          f"enderal.json: {n} quests with a category or knotwork of {total}, no locations")


if __name__ == "__main__":
    main()
