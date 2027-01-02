"""Read Enderal's serialized records (reference/base) for the Bestiary generators.

Forgotten Stories overrides base Enderal (`Skyrim.esm`), so its tree is read last and wins.
An NPC that inherits from a template takes the template's factions, keywords, stats or spells
when the matching template flag is set; `resolved()` follows that chain.
"""
import concurrent.futures as cf
import json
import pathlib
import yaml

try:
    from yaml import CSafeLoader as Loader
except ImportError:                                     # pragma: no cover
    from yaml import SafeLoader as Loader

REPO = pathlib.Path(__file__).resolve().parents[3]
TREES = [REPO / 'reference' / 'base' / 'Skyrim', REPO / 'reference' / 'base' / 'EnderalFS']
CACHE = REPO / 'reference' / 'render-cache' / 'bestiary-records.json'

# Template flag -> the record blocks it makes an NPC inherit.
TEMPLATE_BLOCKS = {
    'Traits': ['Race', 'WornArmor', 'Name', 'Height', 'Weight', 'Voice'],
    'Stats': ['Level'],
    'Factions': ['Factions'],
    'SpellList': ['ActorEffect'],
    'Inventory': ['Items', 'DefaultOutfit'],
    'Keywords': ['Keywords'],
    'AttackData': [],
    'BaseData': ['Name'],
}


def english(node):
    """A translated string block, or a plain string, as English text."""
    if isinstance(node, str):
        return node
    if isinstance(node, dict):
        if 'Values' in node:
            for v in node['Values']:
                if v.get('Language') == 'English':
                    return v.get('String') or ''
        return node.get('Value') or ''
    return ''


def _files(group):
    for tree in TREES:
        d = tree / group
        if d.is_dir():
            for p in sorted(d.rglob('*.yaml')):
                if p.name != 'GroupRecordData.yaml':
                    yield p


def _parse(path):
    with open(path, encoding='utf-8') as f:
        return yaml.load(f, Loader=Loader)


_pool = None


def _load(group):
    """Every record of a group by FormKey; Forgotten Stories' copy comes last and wins."""
    out = {}
    for rec in _pool.map(_parse, [str(p) for p in _files(group)], chunksize=40):
        if isinstance(rec, dict) and 'FormKey' in rec:
            out[rec['FormKey']] = rec
    return out


def _npc(rec):
    conf = rec.get('Configuration') or {}
    return {
        'FormKey': rec['FormKey'],
        'EditorID': rec.get('EditorID', ''),
        'Name': english(rec.get('Name')),
        'Level': (conf.get('Level') or {}).get('Level'),
        'Flags': conf.get('Flags') or [],
        'TemplateFlags': conf.get('TemplateFlags') or [],
        'Template': rec.get('Template'),
        'Race': rec.get('Race'),
        'WornArmor': rec.get('WornArmor'),
        'Factions': [f['Faction'] for f in rec.get('Factions') or []],
        'Keywords': rec.get('Keywords') or [],
        'ActorEffect': rec.get('ActorEffect') or [],
        'Items': [i['Item']['Item'] for i in rec.get('Items') or [] if 'Item' in i],
        'DefaultOutfit': rec.get('DefaultOutfit'),
        'Scripts': [s['Name'] for s in (rec.get('VirtualMachineAdapter') or {}).get('Scripts') or []],
        'DeathItem': rec.get('DeathItem'),
    }


def _item(group, v):
    weapon = v.get('Data') or {}
    return {'EditorID': v.get('EditorID', ''), 'Name': english(v.get('Name')), 'Group': group,
            'Keywords': v.get('Keywords') or [], 'Enchanted': bool(v.get('ObjectEffect')),
            'Animation': weapon.get('AnimationType') if isinstance(weapon, dict) else None,
            'NonPlayable': 'NonPlayable' in (v.get('MajorFlags') or []) + (v.get('Flags') or [])}


def _leveled(v):
    return {'EditorID': v.get('EditorID', ''), 'None': v.get('ChanceNone') or 0,
            'Flags': v.get('Flags') or [],
            'Entries': [(e['Data']['Reference'], e['Data'].get('Level') or 1)
                        for e in v.get('Entries') or [] if 'Data' in e]}


def build():
    """Parse the groups the Bestiary needs into one cache file, on eight processes."""
    global _pool
    with cf.ProcessPoolExecutor(8) as _pool:
        data = _build()
    CACHE.parent.mkdir(parents=True, exist_ok=True)
    CACHE.write_text(json.dumps(data), encoding='utf-8')
    return data


def _build():
    data = {'npcs': {k: _npc(v) for k, v in _load('Npcs').items()}}
    for group, key in (('Factions', 'factions'), ('Keywords', 'keywords'), ('Scrolls', 'scrolls'),
                       ('Books', 'books'), ('ObjectEffects', 'enchantments')):
        data[key] = {k: {'EditorID': v.get('EditorID', ''), 'Name': english(v.get('Name'))}
                     for k, v in _load(group).items()}
    data['spells'] = {k: {'EditorID': v.get('EditorID', ''), 'Name': english(v.get('Name')),
                          'Type': v.get('Type'),
                          'Effects': [(e.get('BaseEffect'), (e.get('Data') or {}).get('Magnitude'))
                                      for e in v.get('Effects') or []]}
                      for k, v in _load('Spells').items()}
    data['races'] = {k: {'EditorID': v.get('EditorID', ''), 'Name': english(v.get('Name')),
                         'Keywords': v.get('Keywords') or [],
                         'Skin': v.get('Skin'), 'ActorEffect': v.get('ActorEffect') or [],
                         'Skeleton': ((v.get('SkeletalModel') or {}).get('Male') or {}).get('File')
                         if isinstance(v.get('SkeletalModel'), dict) else None,
                         'Starting': v.get('Starting'), 'raw_keys': sorted(v.keys())}
                     for k, v in _load('Races').items()}
    data['armors'] = {k: {'EditorID': v.get('EditorID', ''), 'Armature': v.get('Armature') or []}
                      for k, v in _load('Armors').items()}
    data['armor_addons'] = {k: {'EditorID': v.get('EditorID', ''),
                                'Model': ((v.get('WorldModel') or {}).get('Male') or {}).get('File'),
                                'Race': v.get('Race'),
                                'AdditionalRaces': v.get('AdditionalRaces') or []}
                            for k, v in _load('ArmorAddons').items()}
    data['magic_effects'] = {k: {'EditorID': v.get('EditorID', ''), 'Name': english(v.get('Name')),
                                 'Archetype': v.get('Archetype'),
                                 'Detrimental': 'Detrimental' in (v.get('Flags') or []),
                                 'ResistValue': v.get('ResistValue')}
                             for k, v in _load('MagicEffects').items()}
    data['leveled_items'] = {k: _leveled(v) for k, v in _load('LeveledItems').items()}
    data['outfits'] = {k: v.get('Items') or [] for k, v in _load('Outfits').items()}
    names = {}
    for group in ('MiscItems', 'Ingredients', 'Ingestibles', 'Weapons', 'Armors', 'SoulGems',
                  'Ammunitions', 'Books', 'Keys', 'Scrolls', 'Lights'):
        for k, v in _load(group).items():
            names[k] = _item(group, v)
    data['items'] = names
    return data


def load(rebuild=False):
    if rebuild or not CACHE.exists():
        return build()
    return json.loads(CACHE.read_text(encoding='utf-8'))


def resolved(data, fk, block):
    """An NPC's value for `block`, following templates whose flags hand that block down."""
    seen = set()
    npc = data['npcs'][fk]
    while True:
        seen.add(npc['FormKey'])
        inherits = any(block in TEMPLATE_BLOCKS.get(flag, []) for flag in npc['TemplateFlags'])
        tpl = npc.get('Template')
        if not (inherits and tpl and tpl in data['npcs'] and tpl not in seen):
            return npc.get(block)
        npc = data['npcs'][tpl]


if __name__ == '__main__':
    d = build()
    print({k: len(v) for k, v in d.items()})
