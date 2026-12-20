"""Translation strings and quest-category mapping for the Enderal conversion.

translations/Quest Journal Overhaul_ENGLISH.txt  <- upstream file, with:
  - "$FACTIONS" retitled COMPANIONS & GUILDS (decided 2026-12-20)
  - the Skyrim / Morrowind / Cyrodiil / Oblivion place keys removed
  - $ENDERAL plus one $<KEY>_REGION per region in REGIONS below
quests/categories/mapping.json  <- quest TYPE numbers per category:
  main    = 1 MainQuest
  faction = 2 MagesGuild, 3 ThievesGuild (Enderal: the guild, NQ_G_*), 4 DarkBrotherhood
            (Calia CQC*, Rhalata FS_NQR*), 5 CompanionQuests (Jespar CQJ*), 9 CivilWar (bounties)
  everything else falls to SIDE QUESTS (0 and 6 are folded into 8 by the menu itself)

The region keys must match REGION_KEYS in quest_regions.py (asserted against enderal.json).
Run:  py -I src/QuestJournalOverhaul/tools/03-text-and-categories.py
"""
import json
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from swfpatch import MOD, die  # noqa: E402

SRC = MOD / "upstream" / "interface" / "translations" / "Quest Journal Overhaul_ENGLISH.txt"
OUT = MOD / "interface" / "translations" / "Quest Journal Overhaul_ENGLISH.txt"
MAPPING = MOD / "interface" / "quests" / "categories" / "mapping.json"
ENDERAL_JSON = MOD / "interface" / "quests" / "enderal.json"

# location key in enderal.json -> banner text. The menu upper-cases the key and strips "Region",
# so "sunCoastRegion" looks up "$SUNCOAST_REGION". Trailing comma as in QJO's own strings
# ("WHITERUN HOLD," above "SKYRIM").
REGIONS = {
    "heartlandRegion": "THE HEARTLAND,",
    "sunCoastRegion": "THE SUN COAST,",
    "frostcliffRegion": "THE FROSTCLIFF MOUNTAINS,",
    "powderDesertRegion": "THE POWDER DESERT,",
    "darkValleyRegion": "THE DARK VALLEY,",
    "farmersCoastRegion": "THE FARMERS COAST,",
    "whisperwoodsRegion": "THE WHISPERWOODS,",
    "goldenforstRegion": "GOLDENFORST,",
    "silvergroveRegion": "SILVERGROVE,",
    "thalgardRegion": "THALGARD,",
    "arkRegion": "ARK,",
}
DROP_PREFIXES = ("$SKYRIM", "$MORROWIND", "$CYRODIIL", "$OBLIVION")
DROP_SUFFIXES = ("_HOLD", "_TERRITORIES", "_COUNTY", "_PLANE")


def key_for(loc):
    assert loc.endswith("Region"), loc
    return "$" + loc[: -len("Region")].upper() + "_REGION"


def main():
    raw = SRC.read_bytes()
    if raw[:2] != b"\xff\xfe":
        die("upstream translation is not UTF-16LE with BOM")
    lines = raw.decode("utf-16").split("\r\n")
    out, dropped, retitled = [], 0, 0
    for ln in lines:
        k = ln.split("\t", 1)[0]
        if k.startswith(DROP_PREFIXES) or k.endswith(DROP_SUFFIXES):
            dropped += 1
            continue
        if k == "$FACTIONS":
            ln = "$FACTIONS\tCOMPANIONS & GUILDS"
            retitled += 1
        out.append(ln)
    if retitled != 1 or dropped < 15:
        die(f"unexpected upstream file: retitled {retitled}, dropped {dropped}")
    while out and out[-1] == "":
        out.pop()
    out.append("$ENDERAL\tENDERAL")
    out += [f"{key_for(k)}\t{v}" for k, v in REGIONS.items()]
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(("\r\n".join(out) + "\r\n").encode("utf-16"))  # utf-16 codec writes the LE BOM

    MAPPING.parent.mkdir(parents=True, exist_ok=True)
    MAPPING.write_text(json.dumps({"main": [1], "faction": [2, 3, 4, 5, 9]}, indent="\t") + "\n",
                       encoding="utf-8")

    # every location enderal.json uses must have a string
    if ENDERAL_JSON.exists():
        data = json.loads(ENDERAL_JSON.read_text(encoding="utf-8"))
        used = {q["location"] for p in data.values() for q in p.values() if q.get("location", "none") != "none"}
        missing = sorted(used - REGIONS.keys())
        if missing:
            die(f"enderal.json uses locations with no string: {missing}")
    else:
        print("note: enderal.json not generated yet; location keys not cross-checked")
    print(f"OK  translations: dropped {dropped} Skyrim keys, +{1 + len(REGIONS)} Enderal; mapping.json written")


if __name__ == "__main__":
    main()
