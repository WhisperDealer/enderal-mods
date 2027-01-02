"""Build the Bestiary's entry files and its SPID/KID distribution from data/entries.json.

Writes, under src/Bestiary/:
    interface/creatures/categories.json
    interface/creatures/<category>/<creature>/<variant>.json, _LOOT.json, _RESIST.json
    Dragonborns Bestiary_DISTR.ini      (SPID: keywords onto NPCs)
    KeywordItemDistributor/Dragonborns Bestiary_KID.ini
                                        (KID: keywords onto spells, scrolls and books)

The SPID file keeps the original mod's file name, so that if both mods are ever installed ours
replaces its Skyrim distribution, whose filters would unlock Skyrim entries on Enderal's creatures.

An entry names its creatures by their English display names (`names`; `eids` narrows them to
EditorIDs containing one of the given texts). The SPID filters are worked out from that, against
every NPC in the game, so they match those NPCs and no others. Loot (loot.py), resistances and
weaknesses are read from the same NPCs' records; nothing about them is typed in.

    py src/Bestiary/tools/01-build-entries.py            build
    py src/Bestiary/tools/01-build-entries.py --report   also list each entry's NPCs and loot
"""
import argparse
import collections
import json
import pathlib
import re
import struct
import sys
import zlib

sys.path.insert(0, str(pathlib.Path(__file__).parent))
import loot  # noqa: E402
import records  # noqa: E402

sys.dont_write_bytecode = True
census = __import__('importlib').import_module('00-census')  # noqa: E402

MOD = pathlib.Path(__file__).resolve().parents[1]
DATA = MOD / 'data' / 'entries.json'
MENU = MOD / 'interface' / 'bestiarymenu.swf'      # its library names are the icons an entry can use
CREATURES = MOD / 'interface' / 'creatures'
DISTR = MOD / 'Dragonborns Bestiary_DISTR.ini'
# KID 5.0.1 reads configs only from Data\KeywordItemDistributor; one in Data itself is ignored
# and raises a warning box on the main menu.
KID = MOD / 'KeywordItemDistributor' / 'Dragonborns Bestiary_KID.ini'

# Resistance sets the menu can pick; the DLL falls back to "vanilla" when none of four Skyrim
# mods is loaded, which is always the case on Enderal. All four get the same values.
RESIST_SETS = ['r&w', 'kye2', 'req', 'vanilla']
RESIST_AV = {'ResistFire': 'fire', 'ResistFrost': 'frost', 'ResistShock': 'shock',
             'ResistMagic': 'magic', 'PoisonResist': 'poison'}
RESIST_FROM = 15        # an ability of at least this much is worth showing
# A silver weapon gives whoever wields it SilverPerk 10D685: +20 damage against these.
SILVER = {'013796:Skyrim.esm', '03346E:Skyrim.esm', '0D205E:Skyrim.esm'}   # undead, undead humanoid, ghost
IMMUNE_FROM = 100
KID_TYPES = {'Spell': 'spells', 'Scroll': 'scrolls', 'Book': 'books', 'Enchantment': 'enchantments'}


def fail(msg):
    sys.exit('ERROR: ' + msg)


def swf_exports(path):
    """Linkage names of the menu's library symbols: what a loot or resistance icon can be."""
    raw = path.read_bytes()
    body = zlib.decompress(raw[8:]) if raw[:3] == b'CWS' else raw[8:]
    pos = (5 + 4 * (body[0] >> 3) + 7) // 8 + 4
    names = []
    while pos < len(body):
        head = struct.unpack_from('<H', body, pos)[0]
        pos += 2
        code, size = head >> 6, head & 63
        if size == 63:
            size = struct.unpack_from('<I', body, pos)[0]
            pos += 4
        if code == 56:                                  # ExportAssets
            q = pos + 2
            for _ in range(struct.unpack_from('<H', body, pos)[0]):
                end = body.index(b'\0', q + 2)
                names.append(body[q + 2:end].decode('latin1'))
                q = end + 1
        if code == 0:
            break
        pos += size
    # Class packages and list/scrollbar parts are not icons.
    return sorted(n for n in names if n == n.lower() and not n.startswith('__'))


def spid_match(filters, editor_id):
    """SPID string filters as this mod uses them: `*text` contains, plain text is exact."""
    eid = editor_id.lower()
    for f in filters:
        f = f.lower()
        if (f.startswith('*') and f[1:] in eid) or f == eid:
            return True
    return False


def pieces(editor_id):
    """Substrings of an EditorID that start and end on a word, number or underscore boundary."""
    cuts = sorted({0, len(editor_id)} | {m.start() for m in re.finditer(r'_|(?<=_)|(?<=[a-z])(?=[A-Z0-9])|(?<=[0-9])(?=[A-Za-z])',
                                                                      editor_id)})
    return {editor_id[a:b].lower() for a in cuts for b in cuts if b - a >= 5}


def derive_filters(targets, others, texts):
    """The fewest `*text` filters that match every EditorID in `targets` and nothing in `others`.

    Only the wildcard form is used: seen in game (SPID 7.3.3, 2027-01-01), `*Hoehlentroll` tagged
    its trolls while the plain EditorIDs `_10E_Wolf,_18E_Wolf` tagged nothing. A full EditorID
    that is part of a stranger's cannot be told apart; the caller sees it as a stray.
    `texts` is every other text SPID compares a filter with (display names)."""
    options = collections.defaultdict(set)
    for eid in targets:
        for piece in pieces(eid):
            options[piece].add(eid)
    blob = '\n'.join(o.lower() for o in others) + '\n' + '\n'.join(x.lower() for x in texts)
    options = {p: hit for p, hit in options.items() if p not in blob}
    filters, left = [], set(targets)
    while left:
        best = max(options, key=lambda p: (len(options[p] & left), len(p), p), default=None)
        if best is None or not options[best] & left:
            filters += ['*' + e for e in sorted(left)]
            break
        at = next(e for e in sorted(options[best]) if best in e.lower())
        k = at.lower().index(best)
        filters.append('*' + at[k:k + len(best)])
        left -= options[best]
    return sorted(filters)


def template_ids(data, fk):
    """EditorIDs of every template above this NPC. SPID's string filters match those too:
    `_10E_Wolf` is templated on `_03E_Coastprawler`, and in game `*Coastprawler` tagged it."""
    out, seen = [], {fk}
    tpl = data['npcs'][fk].get('Template')
    while tpl and tpl in data['npcs'] and tpl not in seen:
        seen.add(tpl)
        out.append(data['npcs'][tpl]['EditorID'])
        tpl = data['npcs'][tpl].get('Template')
    return out


def npc_resists(data, fk):
    """{token: magnitude} from the abilities on the NPC and on its race, below zero for a weakness.

    The records give a weakness as a positive magnitude on an effect flagged Detrimental. Spells
    the NPC casts (a ward) are not its nature and do not count."""
    out = {}
    race = data['races'].get(records.resolved(data, fk, 'Race') or '', {})
    for spell in (records.resolved(data, fk, 'ActorEffect') or []) + race.get('ActorEffect', []):
        if data['spells'].get(spell, {}).get('Type') != 'Ability':
            continue
        for effect, magnitude in data['spells'][spell]['Effects']:
            effect = data['magic_effects'].get(effect, {})
            av = (effect.get('Archetype') or {}).get('ActorValue')
            if av in RESIST_AV and magnitude:
                token = RESIST_AV[av]
                out[token] = out.get(token, 0) + (-magnitude if effect['Detrimental'] else magnitude)
    if SILVER & set((records.resolved(data, fk, 'Keywords') or []) + race.get('Keywords', [])):
        out['silver'] = -IMMUNE_FROM
    return out


def grade(value):
    return ('immune' if value >= IMMUNE_FROM else 'resist' if value >= RESIST_FROM
            else 'weak' if value <= -RESIST_FROM else '')


def entry_resists(data, npcs):
    """(resistances, weaknesses, [what the NPCs do not agree on]). More than half decides."""
    per = [npc_resists(data, fk) for fk in npcs]
    resist, weak, split = [], [], []
    for token in [*RESIST_AV.values(), 'silver']:
        votes = collections.Counter(grade(p.get(token, 0)) for p in per)
        if votes['immune'] * 2 > len(per):
            resist.append('immune ' + token)
        elif (votes['immune'] + votes['resist']) * 2 > len(per):
            resist.append(token)
        elif votes['weak'] * 2 > len(per):
            weak.append(token)
        if len(votes) > 1:
            split.append(f"{token} {' / '.join(f'{n} {g or chr(45)}' for g, n in votes.most_common())}")
    return resist, weak, split


BLANK_SIZE = 128 + 16 * 16 * 16          # 64x64 DXT5


def blank_dds():
    """A transparent 64x64 DXT5 picture with the header fields of the original mod's images."""
    head = struct.pack('<4s7I44x', b'DDS ', 124, 0xA1007, 64, 64, BLANK_SIZE - 128, 1, 1)
    head += struct.pack('<2I4s5I', 32, 4, b'DXT5', 0, 0, 0, 0, 0) + struct.pack('<5I', 0x1000, 0, 0, 0, 0)
    return head + bytes(BLANK_SIZE - 128)


def dump(path, obj):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(obj, indent=2, ensure_ascii=False) + '\n', encoding='utf-8')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--report', action='store_true')
    ap.add_argument('--rebuild-cache', action='store_true')
    args = ap.parse_args()

    spec = json.loads(DATA.read_text(encoding='utf-8'))
    data = records.load(rebuild=args.rebuild_cache)
    met = census.load(rebuild=args.rebuild_cache)
    full_name = {fk: records.resolved(data, fk, 'Name') or '' for fk in data['npcs']}
    carried_by = loot.owners(data)
    families = spec['families']
    icons = set(swf_exports(MENU))
    by_editor = {kind: {v['EditorID'].lower(): v['EditorID'] for v in data[group].values()}
                 for kind, group in KID_TYPES.items()}

    categories = spec['categories']
    unused = set(categories) - {e['category'] for e in spec['entries']}
    if unused:
        fail(f'categories with no entry: {sorted(unused)}')

    seen_variants, claimed = {}, {}
    kid_lines, outputs, no_loot, unlike = [], [], 0, []
    peaceful = set()
    keywords, own, allowed, unique = {}, {}, {}, set()
    for e in spec['entries']:
        variant, where = e['variant'], f"{e['category']}/{e['creature']}/{e['variant']}"
        if variant != variant.lower() or e['creature'] != e['creature'].lower():
            fail(f'{where}: folder and variant ids are lower case')
        # The menu splits its lists on these characters, and SPID its lines on some of them.
        if not re.fullmatch(r"[a-z][a-z -]*[a-z]", variant) or not re.fullmatch(r"[a-z][a-z -]*[a-z]", e['creature']):
            fail(f"{where}: ids may hold only plain letters, spaces and hyphens")
        # The DLL keys entries by variant id alone, so an id can be used once.
        if variant in seen_variants:
            fail(f'{where}: variant id already used by {seen_variants[variant]}')
        seen_variants[variant] = where
        if e['category'] not in categories:
            fail(f"{where}: category '{e['category']}' is not in the categories of entries.json")

        # `race`: a form only the player takes (the Lycanthrope). No NPC has it, so it has no SPID
        # line and no loot; the DLL unlocks it by id, and books can.
        form = None
        if 'race' in e:
            form = next((r for r in data['races'].values() if r['EditorID'] == e['race']), None)
            if not form or {'names', 'render', 'also', 'eids'} & set(e):
                fail(f"{where}: 'race' must be a real race, and stands in place of names and render")

        # `also`: single creatures with a name of their own (a farmer's dog), by EditorID.
        also = {fk for fk, n in data['npcs'].items() if n['EditorID'] in e.get('also', [])}
        if len(also) != len(e.get('also', [])):
            fail(f"{where}: 'also' names an EditorID that does not exist")
        named = [fk for fk in data['npcs'] if fk in also or full_name[fk] in e.get('names', [])
                 and (not e.get('eids') or any(x.lower() in data['npcs'][fk]['EditorID'].lower()
                                               for x in e['eids']))]
        absent = set(e.get('names', [])) - {full_name[fk] for fk in named}
        if absent:
            fail(f'{where}: no NPC is called {sorted(absent)}')
        # An NPC that is neither placed nor used by anything (a template, cut content) is left out.
        npcs = [fk for fk in named if met[fk]['placed'] or met[fk]['named']]
        if not npcs and not form:
            fail(f'{where}: none of its NPCs appears in the game')
        for fk in npcs:
            if fk in claimed:
                fail(f"{where}: {data['npcs'][fk]['EditorID']} is also matched by {claimed[fk]}")
            claimed[fk] = where
        if not form and e['render'] not in {data['npcs'][fk]['EditorID'] for fk in named}:
            fail(f"{where}: render NPC {e['render']} is not one of the entry's NPCs")

        try:
            carried, more = loot.rows(data, npcs, carried_by)
        except KeyError as err:
            fail(f'{where}: loot.py does not know what kind of item this is: {err}')
        for item, icon, _ in carried:
            if icon not in icons:
                fail(f"{where}: loot icon '{icon}' ({item}) is not in bestiarymenu.swf")
        no_loot += not carried

        resist, weak, split = ([], [], []) if form else entry_resists(data, npcs)
        if split:
            unlike.append(f"{variant}: {'; '.join(split)}")
        for token in resist + weak:
            if token.replace('immune ', '') not in icons:
                fail(f"{where}: resistance icon '{token}' is not in bestiarymenu.swf")

        keyword = 'Bestiary' + variant.title()
        keywords[where] = keyword
        if e.get('unique') or e.get('any_killer'):
            unique.add(where)
        if e.get('peaceful'):
            peaceful.add(where)
        if not form:
            own[where], allowed[where] = set(npcs), set(named)
        for kind, ids in (e.get('kid') or {}).items():
            for i in ids:
                if i.lower() not in by_editor[kind]:
                    fail(f"{where}: no {kind} with EditorID '{i}'")
            kid_lines.append(f"Keyword = {keyword}|{kind}|{','.join(ids)}")

        folder = CREATURES / e['category'] / e['creature']
        outputs.append((folder / f'{variant}.json',
                        {'id': variant, 'name': e['name'], 'description': e['description']}))
        outputs.append((folder / f'{variant}_LOOT.json', {'loot': [[item, icon] for item, icon, _ in carried]}))
        outputs.append((folder / f'{variant}_RESIST.json',
                        {'resistance': {s: resist for s in RESIST_SETS},
                         'weakness': {s: weak for s in RESIST_SETS}}))
        if args.report:
            names = collections.Counter(full_name[fk] for fk in npcs)
            print(f'== {where}  keyword "{keyword}"  {len(npcs)} NPCs {dict(names)}')
            print(f'   resist {resist}  weak {weak}' + (f"  not all alike: {'; '.join(split)}" if split else ''))
            print('   loot ' + (', '.join(f'{n} {p:.0%}' for n, _, p in carried) or 'none')
                  + (f"  (no room: {', '.join(r[0] for r in more)})" if more else ''))

    # SPID also matches a filter against an NPC's templates and its display name, so one NPC can
    # be hit by two entries. All keywords share one ExclusiveGroup (an NPC keeps the first that
    # matches) and the lines are ordered so that the entry naming the NPC itself comes first.
    eid = {fk: n['EditorID'] for fk, n in data['npcs'].items()}
    texts = {fk: [eid[fk], full_name[fk]] + template_ids(data, fk) for fk in eid}
    filters, before, stray = {}, {w: set() for w in own}, []
    for w in own:
        filters[w] = derive_filters({eid[fk] for fk in own[w]}, [eid[fk] for fk in eid if fk not in allowed[w]],
                                    {full_name[fk] for fk in eid if fk not in allowed[w]})
        hit = {fk for fk in eid if any(spid_match(filters[w], x) for x in texts[fk])}
        if own[w] - hit:
            fail(f'{w}: filters miss {[eid[fk] for fk in own[w] - hit]}')
        for fk in hit - allowed[w]:
            if fk in claimed:
                before[w].add(claimed[fk])
            elif met[fk]['placed'] or met[fk]['named']:
                stray.append((w, full_name[fk] or '(unnamed)', eid[fk]))
    order, placed = [], set()
    while len(order) < len(own):
        ready = [w for w in own if w not in placed and before[w] <= placed]
        if not ready:
            fail(f'SPID order: entries reach each other through templates: '
                 f'{sorted(w for w in own if w not in placed)}')
        order.append(ready[0])
        placed.add(ready[0])
    spid_lines = ['ExclusiveGroup = BestiaryEntries|' + ','.join(keywords[w] for w in order)]
    spid_lines += [f"Keyword = {keywords[w]}|{','.join(filters[w])}|NONE|NONE|NONE|NONE|NONE" for w in order]

    # A unique creature dies once, and its entry would be lost if a companion landed the last blow.
    # The same goes for a creature that a script finishes off (`any_killer`: the Perversions).
    # The DLL counts a death by anyone's hand, or by nobody's, for members of this faction; the original mod hands it
    # out by its own keywords in the same way.
    once = [keywords[w] for w in order if w in unique]
    if once:
        spid_lines.append(f"Faction = RPGUI_BestiaryAddEntryOnDeathUnique|{','.join(once)}|NONE|NONE|NONE|NONE|NONE")

    # The DLL unlocks these when the player examines or activates a living, calm one.
    calm = [keywords[w] for w in order if w in peaceful]
    spid_lines.append(f"Faction = RPGUI_BestiaryAddEntryOnTalkFaction|{','.join(calm)}|NONE|NONE|NONE|NONE|NONE")

    # The menu reads a creature's list name from <creature>/<creature>.json. Where no variant has
    # that id, the file is written from "families" and marked so that the DLL skips it.
    for cat, creature in sorted({(e['category'], e['creature']) for e in spec['entries']}):
        if creature in seen_variants:
            if seen_variants[creature] != f'{cat}/{creature}/{creature}' or creature in families:
                fail(f'{cat}/{creature}: "{creature}" is both a creature and a variant elsewhere')
        elif creature not in families:
            fail(f'{cat}/{creature}: no variant named "{creature}", so "families" must give its list name')
        else:
            dump_later = {'id': creature, 'name': families[creature], 'list_only': True}
            outputs.append((CREATURES / cat / creature / f'{creature}.json', dump_later))
    unused = set(families) - {e['creature'] for e in spec['entries']}
    if unused:
        fail(f'families with no entry: {sorted(unused)}')

    # Wipe what the last run wrote, so a removed entry leaves nothing behind. Images stay.
    if CREATURES.exists():
        for p in CREATURES.rglob('*.json'):
            p.unlink()
    dump(CREATURES / 'categories.json', {'categories': categories})
    for path, obj in outputs:
        dump(path, obj)

    head = (';The Dragonborn\'s Bestiary - Enderal Conversion\n'
            ';Generated by src/Bestiary/tools/01-build-entries.py from data/entries.json.\n')
    DISTR.write_text(head + '\n'.join(spid_lines) + '\n', encoding='utf-8', newline='\r\n')
    KID.parent.mkdir(exist_ok=True)
    KID.write_text(head + '\n'.join(kid_lines) + '\n', encoding='utf-8', newline='\r\n')

    # A variant with no picture yet gets a small transparent one, or the menu may leave the last
    # creature's picture standing. 02-render-creatures.py replaces it.
    want = {CREATURES / e['category'] / e['creature'] / f"{e['variant']}.dds" for e in spec['entries']}
    for p in CREATURES.rglob('*.dds'):
        if p not in want:
            if p.stat().st_size > BLANK_SIZE:
                fail(f'{p.relative_to(MOD)} is a picture of no entry: move or delete it')
            p.unlink()
    for p in want:
        if not p.exists():
            p.write_bytes(blank_dds())
    for d in sorted((d for d in CREATURES.rglob('*') if d.is_dir()), reverse=True):
        if not any(d.iterdir()):
            d.rmdir()
    blanks = sum(p.stat().st_size == BLANK_SIZE for p in want)
    print(f"{len(spec['entries'])} entries, {len(order)} SPID keywords, {len(once)} of them counted whoever kills, {len(calm)} unlocked by examining, {len(kid_lines)} KID lines,"
          f" {len(claimed)} NPCs tagged, {no_loot} entries with no loot, {blanks} without a picture")
    if unlike:
        print(f'{len(unlike)} entries whose NPCs differ in a resistance; more than half decides:')
        print('\n'.join('   ' + u for u in unlike))
    if stray:
        print(f'{len(stray)} NPCs no entry names are tagged through their template or a shared EditorID'
              + ('' if args.report else ' (--report lists them)'))
        for w, name, e in sorted(stray) if args.report else []:
            print(f'   {w}: {name} ({e})')


if __name__ == '__main__':
    main()
