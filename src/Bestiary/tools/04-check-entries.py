"""Check the built Bestiary a second way, sharing no code with what built it. Read-only.

01 works out filters, loot and resistances; this reads the files it wrote and Enderal's raw YAML:
    - every living NPC an entry names gets that entry's keyword first, the way SPID 7.3.3 matches
      (its EditorID, its display name, and its templates' EditorIDs)
    - every loot row with an item's own name is something those NPCs can carry, eight rows at most
    - every resistance and weakness has an ability behind it, with the right sign
    - no Elder Scrolls nouns and no main-quest names in the text
It also lists, for a person to read, each sentence about what hurts or spares a creature beside
what was built. That list is not a failure.

    py -I src/Bestiary/tools/04-check-entries.py         about 20 seconds; fails on any fault
"""
import collections
import json
import pathlib
import re
import sys

import yaml

sys.path.insert(0, str(pathlib.Path(__file__).parent))
import loot  # noqa: E402  only for the names of its shared rows

REPO = pathlib.Path(__file__).resolve().parents[3]
MOD = REPO / 'src' / 'Bestiary'
BASE = REPO / 'reference' / 'base'
AV = {'ResistFire': 'fire', 'ResistFrost': 'frost', 'ResistShock': 'shock', 'ResistMagic': 'magic', 'PoisonResist': 'poison'}
BANNED = re.compile(r'tamriel|skyrim|nirn|daedra|dwemer|atronach|draugr|divines|dragonborn|high ones?\b|black stone', re.I)
HURTS = re.compile(r'[^.]*\b(?:silver|frost|fire|poison|lightning|shock|cold|flame)[^.]*\.', re.I)
VERDICT = re.compile(r'weak|fear|hate|harm|immune|resist|hurt|burn|nothing|vulnerab', re.I)

index, cache = {}, {}


def rec(key):
    if key not in cache:
        cache[key] = yaml.load(index[key].read_text(encoding='utf-8'), Loader=yaml.CSafeLoader) if key in index else {}
    return cache[key]


def english(r):
    n = r.get('Name') or {}
    return next((v.get('String') for v in n.get('Values', []) if v['Language'] == 'English'), n.get('Value')) or ''


def through(r, flag):
    """The record that really supplies a template-flagged part of this NPC."""
    seen = set()
    while flag in ((r.get('Configuration') or {}).get('TemplateFlags') or []) and r.get('Template') in index \
            and r['FormKey'] not in seen:
        seen.add(r['FormKey'])
        r = rec(r['Template'])
    return r


def items(key, seen):
    if key in seen:
        return set()
    seen.add(key)
    if key in index and index[key].parent.name == 'LeveledItems':
        return set().union(*(items(e['Data']['Reference'], seen) for e in rec(key).get('Entries') or [] if 'Data' in e))
    return {key}


def main():
    for tree in ('Skyrim', 'EnderalFS'):        # Forgotten Stories' copy comes last and wins
        for p in (BASE / tree).glob('*/*.yaml'):
            m = re.search(r'([0-9A-F]{6})_(Skyrim|Enderal - Forgotten Stories)\.esm\.yaml$', p.name)
            if m:
                index[f'{m[1]}:{m[2]}.esm'] = p
    entries = json.loads((MOD / 'data' / 'entries.json').read_text(encoding='utf-8'))['entries']
    census = json.loads((REPO / 'reference/render-cache/bestiary-census.json').read_text(encoding='utf-8'))
    npcs = [k for k, p in index.items() if p.parent.name == 'Npcs']
    called = collections.defaultdict(list)
    for k in npcs:
        called[english(through(rec(k), 'Traits')) or english(through(rec(k), 'BaseData'))].append(k)

    lines = (MOD / 'Dragonborns Bestiary_DISTR.ini').read_text(encoding='utf-8').splitlines()
    spid = [(x.split(' = ')[1].split('|')[0], x.split('|')[1].lower().split(',')) for x in lines if x.startswith('Keyword')]
    shared = {words for g in loot.GROUPS.values() for words in (g[0], g[0].rstrip('s'))} | set(loot.ALIAS.values())
    faults, tagged, named, tokens, notes = [], 0, 0, 0, []
    for e in entries:
        who = e['variant']
        mine = [k for k in npcs if rec(k).get('EditorID') in e.get('also', [])]
        mine += [k for n in e.get('names', []) for k in called[n]
                 if not e.get('eids') or any(x.lower() in rec(k)['EditorID'].lower() for x in e['eids'])]
        if not mine and 'race' not in e:
            faults.append(f'{who}: no NPC')
        for k in mine:
            if not (census[k]['placed'] or census[k]['named']):
                continue
            texts, r, seen = [rec(k)['EditorID'], census[k]['name']], rec(k), set()
            while r.get('Template') in index and r['Template'] not in seen:
                seen.add(r['Template'])
                r = rec(r['Template'])
                texts.append(r.get('EditorID', ''))
            texts = [t.lower() for t in texts]
            first = next((kw for kw, fs in spid if any(f.lstrip('*') in t for f in fs for t in texts)), None)
            tagged += 1
            if first != 'Bestiary' + who.title():
                faults.append(f"{who}: {rec(k)['EditorID']} gets {first}")

        have, signs = set(), collections.defaultdict(set)
        for k in mine:
            r = rec(k)
            bag = through(r, 'Inventory')
            source = [i['Item']['Item'] for i in bag.get('Items') or [] if 'Item' in i]
            source += [r['DeathItem']] if r.get('DeathItem') else []
            source += rec(bag.get('DefaultOutfit')).get('Items') or []
            for s in source:
                have |= items(s, set())
            race = rec(through(r, 'Traits').get('Race'))
            for a in (through(r, 'SpellList').get('ActorEffect') or []) + (race.get('ActorEffect') or []):
                if rec(a).get('Type') != 'Ability':
                    continue
                for x in rec(a).get('Effects') or []:
                    effect = rec(x['BaseEffect'])
                    av = (effect.get('Archetype') or {}).get('ActorValue')
                    if av in AV and ((x.get('Data') or {}).get('Magnitude') or 0) >= 15:
                        signs[AV[av]].add('-' if 'Detrimental' in (effect.get('Flags') or []) else '+')
        carried = {re.sub(r'\s+', ' ', re.sub(r'\s*\([^)]*\)', '', english(rec(k)))).strip().lower() for k in have}

        folder = MOD / 'interface' / 'creatures' / e['category'] / e['creature']
        rows = json.loads((folder / f'{who}_LOOT.json').read_text(encoding='utf-8'))['loot']
        resist = json.loads((folder / f'{who}_RESIST.json').read_text(encoding='utf-8'))
        if len(rows) > 8:
            faults.append(f'{who}: {len(rows)} loot rows')
        for item, _ in rows:
            if item not in shared:
                named += 1
                if item not in carried:
                    faults.append(f'{who}: nobody carries "{item}"')
        for side, sign in (('resistance', '+'), ('weakness', '-')):
            for token in resist[side]['vanilla']:
                token = token.replace('immune ', '')
                if token != 'silver':
                    tokens += 1
                    if sign not in signs[token]:
                        faults.append(f'{who}: {side} {token} has no ability behind it')
        if BANNED.search(e['description']):
            faults.append(f"{who}: the text says '{BANNED.search(e['description'])[0]}'")
        for m in HURTS.finditer(e['description']):
            if VERDICT.search(m[0]):
                notes.append(f"   {who}: {m[0].strip()}\n      built: resists {resist['resistance']['vanilla']}, weak to {resist['weakness']['vanilla']}")

    print('Sentences to read against what was built:')
    print('\n'.join(notes))
    print(f'{len(entries)} entries: {tagged} living NPCs, {named} named loot rows, {tokens} resistances checked, {len(faults)} faults')
    if faults:
        sys.exit('\n'.join('FAULT ' + f for f in faults))


if __name__ == '__main__':
    main()
