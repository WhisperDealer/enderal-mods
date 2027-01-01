"""Build the Bestiary's entry files and its SPID/KID distribution from data/entries.json.

Writes, under src/Bestiary/:
    interface/creatures/categories.json
    interface/creatures/<category>/<creature>/<variant>.json, _LOOT.json, _RESIST.json
    Dragonborns Bestiary_DISTR.ini      (SPID: keywords onto NPCs)
    KeywordItemDistributor/Dragonborns Bestiary_KID.ini
                                        (KID: keywords onto spells, scrolls and books)

The SPID file carries the original mod's file name on purpose: it replaces its Skyrim
distribution, whose EditorID filters would otherwise unlock Skyrim entries on Enderal's creatures.

Every claim in entries.json is checked against Enderal's records before anything is written:
the SPID filters must match exactly the creatures named in `expect_names`, loot must be
something the creature can carry, and resistances are read from its abilities.

    py src/Bestiary/tools/01-build-entries.py            build
    py src/Bestiary/tools/01-build-entries.py --report   also list each entry's NPCs and loot
    py src/Bestiary/tools/01-build-entries.py --snapshot "<original mod folder>"
                                                         refresh stock-entries.json
"""
import argparse
import collections
import json
import pathlib
import struct
import sys
import zlib

sys.path.insert(0, str(pathlib.Path(__file__).parent))
import records  # noqa: E402

MOD = pathlib.Path(__file__).resolve().parents[1]
DATA = MOD / 'data' / 'entries.json'
STOCK = pathlib.Path(__file__).with_name('stock-entries.json')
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
RESIST_FROM = 20        # an ability of at least this much is worth showing
IMMUNE_FROM = 100
KID_TYPES = {'Spell': 'spells', 'Scroll': 'scrolls', 'Book': 'books'}


def fail(msg):
    sys.exit('ERROR: ' + msg)


def snapshot(mod_dir):
    root = pathlib.Path(mod_dir) / 'interface' / 'creatures'
    if not root.is_dir():
        fail(f'no interface/creatures under {mod_dir}')
    variants = sorted(
        p.relative_to(root).with_suffix('').as_posix().lower()
        for p in root.glob('*/*/*.json')
        if not p.stem.endswith(('_LOOT', '_RESIST')) and not p.stem.rstrip().endswith('_LOOT'))
    cats = json.loads((root / 'categories.json').read_text(encoding='utf-8'))['categories']
    icons = swf_exports(pathlib.Path(mod_dir) / 'interface' / 'bestiarymenu.swf')
    STOCK.write_text(json.dumps({'categories': cats, 'icons': icons, 'variants': variants},
                                indent=1) + '\n', encoding='utf-8')
    print(f'stock-entries.json: {len(cats)} categories, {len(icons)} icons, {len(variants)} variants')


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


def reachable_items(data, fk, seen=None):
    seen = set() if seen is None else seen
    if fk in seen:
        return set()
    seen.add(fk)
    if fk in data['leveled_items']:
        out = set()
        for e in data['leveled_items'][fk]['Entries']:
            out |= reachable_items(data, e, seen)
        return out
    item = data['items'].get(fk)
    return {item['Name'].lower()} if item and item['Name'] else set()


def npc_loot(data, fk):
    out = set()
    npc = data['npcs'][fk]
    if npc['DeathItem']:
        out |= reachable_items(data, npc['DeathItem'])
    for item in records.resolved(data, fk, 'Items') or []:
        out |= reachable_items(data, item)
    return out


def npc_resists(data, fk):
    """{token: magnitude} from the abilities on the NPC and on its race."""
    out = {}
    race = data['races'].get(records.resolved(data, fk, 'Race') or '', {})
    for spell in (records.resolved(data, fk, 'ActorEffect') or []) + race.get('ActorEffect', []):
        for effect, magnitude in data['spells'].get(spell, {}).get('Effects', []):
            av = (data['magic_effects'].get(effect, {}).get('Archetype') or {}).get('ActorValue')
            if av in RESIST_AV and magnitude:
                token = RESIST_AV[av]
                out[token] = out.get(token, 0) + magnitude
    return out


def entry_resists(data, npcs):
    """A resistance is shown when more than half of the entry's NPCs have it."""
    per = [npc_resists(data, fk) for fk in npcs]
    resist, weak = [], []
    for token in RESIST_AV.values():
        vals = [p.get(token, 0) for p in per]
        if sum(v >= IMMUNE_FROM for v in vals) * 2 > len(vals):
            resist.append('immune ' + token)
        elif sum(v >= RESIST_FROM for v in vals) * 2 > len(vals):
            resist.append(token)
        elif sum(v <= -RESIST_FROM for v in vals) * 2 > len(vals):
            weak.append(token)
    return resist, weak


def dump(path, obj):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(obj, indent=2, ensure_ascii=False) + '\n', encoding='utf-8')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--report', action='store_true')
    ap.add_argument('--snapshot')
    ap.add_argument('--rebuild-cache', action='store_true')
    args = ap.parse_args()
    if args.snapshot:
        return snapshot(args.snapshot)

    spec = json.loads(DATA.read_text(encoding='utf-8'))
    stock = json.loads(STOCK.read_text(encoding='utf-8'))
    data = records.load(rebuild=args.rebuild_cache)
    icons = set(stock['icons'])
    by_editor = {kind: {v['EditorID'].lower(): v['EditorID'] for v in data[group].values()}
                 for kind, group in KID_TYPES.items()}

    stock_path = {v.rsplit('/', 1)[1]: v for v in stock['variants']}
    categories = dict(stock['categories'])
    categories.update(spec.get('categories', {}))

    seen_variants, claimed = {}, {}
    kid_lines, outputs = [], []
    keywords, spid_line, own, via_template, expect = {}, {}, {}, {}, {}
    for e in spec['entries']:
        variant, where = e['variant'], f"{e['category']}/{e['creature']}/{e['variant']}"
        if variant != variant.lower() or e['creature'] != e['creature'].lower():
            fail(f'{where}: folder and variant ids are lower case')
        if variant in seen_variants:
            fail(f'{where}: variant id already used by {seen_variants[variant]}')
        seen_variants[variant] = where
        # The DLL keys entries by variant id alone, so one id must live at one path.
        if variant in stock_path and stock_path[variant] != where:
            fail(f'{where}: the original mod has this variant at {stock_path[variant]}')
        if e['category'] not in categories:
            fail(f"{where}: category '{e['category']}' is not in categories.json")

        # Seen in game (SPID 7.3.3, 2027-01-01): `*Hoehlentroll` tagged its trolls, while the plain
        # EditorIDs `_10E_Wolf,_18E_Wolf` tagged nothing. Only the wildcard form is proven.
        for f in e['spid']:
            if not f.startswith('*'):
                fail(f"{where}: SPID filter '{f}' must be a *wildcard; a plain EditorID matched nothing in game")
        npcs = [fk for fk, n in data['npcs'].items() if spid_match(e['spid'], n['EditorID'])]
        for f in e['spid']:
            if not any(spid_match([f], data['npcs'][fk]['EditorID']) for fk in npcs):
                fail(f"{where}: SPID filter '{f}' matches no NPC")
        names = collections.Counter(records.resolved(data, fk, 'Name') or '(unnamed)' for fk in npcs)
        if set(names) != set(e['expect_names']):
            fail(f"{where}: filters match {dict(names)}, expected {e['expect_names']}")
        for fk in npcs:
            if fk in claimed:
                fail(f"{where}: {data['npcs'][fk]['EditorID']} is also matched by {claimed[fk]}")
            claimed[fk] = where
        if e['render'] not in {data['npcs'][fk]['EditorID'] for fk in npcs}:
            fail(f"{where}: render NPC {e['render']} is not one of the entry's NPCs")

        carried = set()
        for fk in npcs:
            carried |= npc_loot(data, fk)
        for item, icon in e['loot']:
            if item not in carried:
                fail(f"{where}: no matched NPC can carry '{item}' (they carry {sorted(carried)})")
            if icon not in icons:
                fail(f"{where}: loot icon '{icon}' is not in bestiarymenu.swf")
        if len(e['loot']) > 8:
            fail(f'{where}: the menu shows at most eight loot rows')

        resist, weak = entry_resists(data, npcs)
        for token in resist + weak:
            if token.replace('immune ', '') not in icons:
                fail(f"{where}: resistance icon '{token}' is not in bestiarymenu.swf")

        keyword = 'Bestiary' + variant.title()
        keywords[where] = keyword
        spid_line[where] = f"Keyword = {keyword}|{','.join(e['spid'])}|NONE|NONE|NONE|NONE|NONE"
        own[where] = set(npcs)
        via_template[where] = {fk for fk in data['npcs'] if fk not in own[where]
                               and any(spid_match(e['spid'], t) for t in template_ids(data, fk))}
        expect[where] = set(e['expect_names']) | set(e.get('via_template', []))
        for kind, ids in (e.get('kid') or {}).items():
            for i in ids:
                if i.lower() not in by_editor[kind]:
                    fail(f"{where}: no {kind} with EditorID '{i}'")
            kid_lines.append(f"Keyword = {keyword}|{kind}|{','.join(ids)}")

        folder = CREATURES / e['category'] / e['creature']
        outputs.append((folder / f'{variant}.json',
                        {'id': variant, 'name': e['name'], 'description': e['description']}))
        outputs.append((folder / f'{variant}_LOOT.json', {'loot': e['loot']}))
        outputs.append((folder / f'{variant}_RESIST.json',
                        {'resistance': {s: resist for s in RESIST_SETS},
                         'weakness': {s: weak for s in RESIST_SETS}}))
        if args.report:
            print(f'== {where}  keyword "{keyword}"  {len(npcs)} NPCs {dict(names)}')
            print(f'   resist {resist}  weak {weak}  can carry {sorted(carried)}')

    # SPID also matches a filter against an NPC's templates, so one NPC can be hit by two
    # entries. All keywords share one ExclusiveGroup (an NPC keeps the first that matches) and
    # the lines are ordered so that the entry naming the NPC itself comes first.
    before = {w: set() for w in own}               # before[w]: entries that must precede w
    stray = []
    for w, extra in via_template.items():
        for fk in extra:
            owner = claimed.get(fk)
            name = records.resolved(data, fk, 'Name') or '(unnamed)'
            if owner:
                before[w].add(owner)
            elif name not in expect[w]:
                stray.append(f"{w}: {data['npcs'][fk]['EditorID']} (\"{name}\")")
    if stray:
        fail('filters also reach these NPCs through a template, and no entry names them. If they '
             'belong to the entry, list their names in its "via_template"; if not, narrow the '
             'filter:\n  ' + '\n  '.join(sorted(stray)))
    order, placed = [], set()
    while len(order) < len(own):
        ready = [w for w in own if w not in placed and before[w] <= placed]
        if not ready:
            fail(f'SPID order: entries reach each other through templates: '
                 f'{sorted(w for w in own if w not in placed)}')
        order.append(ready[0])
        placed.add(ready[0])
    spid_lines = ['ExclusiveGroup = BestiaryEntries|' + ','.join(keywords[w] for w in order)]
    spid_lines += [spid_line[w] for w in order]

    # A creature folder needs <creature>.json: the menu reads the list name from it.
    for e in spec['entries']:
        own = f"{e['category']}/{e['creature']}/{e['creature']}"
        if own not in seen_variants.values() and own not in stock['variants']:
            fail(f"{e['category']}/{e['creature']}: no variant named '{e['creature']}' for the list name")

    # Wipe what the last run wrote, so a removed entry leaves nothing behind. Images stay.
    if CREATURES.exists():
        for p in CREATURES.rglob('*.json'):
            p.unlink()
    dump(CREATURES / 'categories.json', {'categories': categories})
    for path, obj in outputs:
        dump(path, obj)

    head = (';The Dragonborn\'s Bestiary - Enderal Conversion\n'
            ';Generated by src/Bestiary/tools/01-build-entries.py from data/entries.json.\n'
            ';Replaces the original mod\'s file of the same name.\n')
    DISTR.write_text(head + '\n'.join(spid_lines) + '\n', encoding='utf-8', newline='\r\n')
    KID.parent.mkdir(exist_ok=True)
    KID.write_text(head + '\n'.join(kid_lines) + '\n', encoding='utf-8', newline='\r\n')

    missing = [str(p.with_suffix('.dds').relative_to(MOD)) for p, _ in outputs
               if p.stem == p.stem.replace('_LOOT', '').replace('_RESIST', '')
               and not p.with_suffix('.dds').exists()]
    print(f"{len(spec['entries'])} entries, {len(spid_lines) - 1} SPID lines, {len(kid_lines)} KID lines,"
          f" {len(claimed)} NPCs tagged")
    if missing:
        print('no image yet (run 02-render-creatures.py):')
        for m in missing:
            print('  ' + m)


if __name__ == '__main__':
    main()
