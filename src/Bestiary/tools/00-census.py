"""List every NPC of Enderal by display name, to decide what the Bestiary covers.

For each NPC: level, family factions, kill XP (the `_00E_EPOnDeath` script), boss keyword, unique
flag, aggression, how often it is placed and in which cells, and which other records (quests,
summon effects, script properties) name it. An NPC that is neither placed nor named by anything
cannot be met in the game. Bodies placed dead from the start are counted apart (`corpses`).

    py -I src/Bestiary/tools/00-census.py [--rebuild]     prints one line per display name

Writes reference/render-cache/bestiary-census.json.
"""
import argparse
import collections
import concurrent.futures as cf
import json
import pathlib
import re
import sys

import yaml

sys.path.insert(0, str(pathlib.Path(__file__).parent))
import records  # noqa: E402

OUT = records.CACHE.with_name('bestiary-census.json')
FK = re.compile(rb'[0-9A-F]{6}:(?:Skyrim|Enderal - Forgotten Stories)\.esm')
PLACED = re.compile(rb'^( *)- MutagenObjectType: PlacedNpc\r?\n((?:\1  [^\r\n]*\r?\n)*)', re.M)
BASE = re.compile(rb'^ *Base: ([^\r\n]+)', re.M)
BOSS = '090CA9:Skyrim.esm'


def scan_npc(path):
    rec = yaml.load(open(path, encoding='utf-8'), Loader=records.Loader)
    xp = None
    for s in (rec.get('VirtualMachineAdapter') or {}).get('Scripts') or []:
        if s.get('Name') == '_00E_EPOnDeath':
            xp = next((p.get('Data', 0) for p in s.get('Properties') or [] if p.get('Name') == 'RewardExp'), 0)
    return rec['FormKey'], {'xp': xp, 'aggr': (rec.get('AIData') or {}).get('Aggression', 'Unaggressive')}


def scan_world(path):
    raw = open(path, 'rb').read()
    found = []
    for _, body in PLACED.findall(raw):
        base = BASE.search(body)
        if base:
            # A body that lies there dead from the start is kept apart: nobody can kill it.
            found.append((base.group(1).decode(), b'StartsDead' in body))
    return collections.Counter(found)


def scan_refs(path):
    return set(m.decode() for m in FK.findall(open(path, 'rb').read()))


def files(group):
    """Winning file per record: Forgotten Stories replaces base Enderal's copy."""
    for tree in records.TREES:
        d = tree / group
        if d.is_dir():
            yield from (str(p) for p in d.rglob('*.yaml'))


def build():
    data = records.load()
    npcs = data['npcs']
    with cf.ProcessPoolExecutor(8) as ex:
        scripts = dict(ex.map(scan_npc, [f for f in files('Npcs') if 'GroupRecordData' not in f], chunksize=40))
        world = [f for g in ('Cells', 'Worldspaces') for f in files(g)]
        placed, corpses, where = collections.Counter(), collections.Counter(), collections.defaultdict(set)
        for f, found in zip(world, ex.map(scan_world, world, chunksize=60)):
            cell = pathlib.Path(f).parent.name.split(' - ')[0]
            if re.match(r'^[-\d, ]+$', cell) or cell.startswith('['):
                cell = next((p.split(' - ')[0] for p in pathlib.Path(f).parts
                             if ' - ' in p and p.endswith('.esm')), cell)
            for (b, corpse), n in found.items():
                if corpse:
                    corpses[b] += n
                    continue
                placed[b] += n
                where[b].add(cell)
        named = collections.defaultdict(set)
        groups = ['Quests', 'MagicEffects', 'Activators', 'Scenes', 'FormLists', 'DialogTopics', 'Spells',
                  'Packages', 'Cells', 'Books', 'Containers', 'MiscItems', 'Perks', 'Armors', 'Weapons', 'Npcs']
        jobs = [(g, f) for g in groups for f in files(g)]
        for (g, f), found in zip(jobs, ex.map(scan_refs, [f for _, f in jobs], chunksize=60)):
            own = pathlib.Path(f).name
            for k in found & npcs.keys():
                if g != 'Npcs' and not (g == 'Cells' and k in placed):
                    named[k].add(g + '/' + (own if own != 'RecordData.yaml' else pathlib.Path(f).parent.name)[:60])
    out = {}
    for fk, n in npcs.items():
        src, seen = fk, set()
        while 'Script' in npcs[src]['TemplateFlags'] and npcs[src]['Template'] in npcs and src not in seen:
            seen.add(src)
            src = npcs[src]['Template']
        facs = records.resolved(data, fk, 'Factions') or []
        out[fk] = {
            'eid': n['EditorID'], 'name': records.resolved(data, fk, 'Name') or '',
            'level': records.resolved(data, fk, 'Level'),
            'race': data['races'].get(records.resolved(data, fk, 'Race') or '', {}).get('EditorID', ''),
            'factions': [data['factions'].get(f, {}).get('EditorID', f) for f in facs],
            'xp': scripts[src]['xp'], 'aggr': scripts[fk]['aggr'],
            'boss': BOSS in (records.resolved(data, fk, 'Keywords') or []),
            'unique': 'Unique' in n['Flags'],
            'placed': placed[fk], 'corpses': corpses[fk], 'cells': sorted(where[fk]), 'named': sorted(named[fk])}
    OUT.write_text(json.dumps(out), encoding='utf-8')
    return out


def load(rebuild=False):
    if rebuild or not OUT.exists():
        return build()
    return json.loads(OUT.read_text(encoding='utf-8'))


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('--rebuild', action='store_true')
    sys.stdout.reconfigure(encoding='utf-8')
    census = load(ap.parse_args().rebuild)
    groups = collections.defaultdict(list)
    for r in census.values():
        groups[r['name']].append(r)
    for name, rs in sorted(groups.items()):
        lv = [r['level'] or 0 for r in rs]
        print('|'.join([name or '(unnamed)', f'n{len(rs)}', f'L{min(lv)}-{max(lv)}',
                        f"xp{sum(r['xp'] is not None for r in rs)}", f"boss{sum(r['boss'] for r in rs)}",
                        f"uniq{sum(r['unique'] for r in rs)}", f"placed{sum(r['placed'] for r in rs)}",
                        f"named{sum(bool(r['named']) for r in rs)}", rs[0]['race']]))
