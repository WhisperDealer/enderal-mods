"""Work out what a Bestiary page lists as loot, from the game's own records.

For each NPC: its death item, its inventory and its outfit, through every leveled list, as the
chance that the body holds the item. What nobody can take is left out: unplayable and nameless
items, summoned creatures (they vanish), and bodies a script empties, locks or removes.

The items become at most eight rows. An item keeps its own name when it is what the page is about
(a wolf's pelt, a boss's own weapon); a shelf of alike items becomes one row ("weapons", "gems"),
the way the original mod writes its people and undead.
"""
import collections
import re

import records

MAX_ROWS = 8
# The same list holds different things at different player levels: take the best of these.
LEVELS = (5, 15, 25, 35, 50)
RARE = 0.03             # below this chance (average over the page's NPCs) an item is not mentioned
SELDOM = 0.1            # a row below this is shown only on a page with fewer than FEW better ones
FEW = 3
ONE_OFF = 0.1           # what fewer of a page's NPCs than this can hold is one body's, not the creature's
LONGEST = 34            # a longer item name is replaced by its kind (the menu shrinks text to fit)
SURE = 0.9              # an item this certain, on few bodies in the whole game, is the NPC's own

# Scripts that leave the player nothing to take. _00E_MQ07a_EnemySC locks the body ("not
# lootable"), the other two empty and remove it.
NO_LOOT_SCRIPTS = {'_00E_MQ07a_EnemySC', '_00E_FS_RemoveAllItemsOnDeathSC', '_00E_FS_NQ02_PhasmalistScript'}

# group -> (row text when several different items share the row, most items named one by one,
#           place in the list)
GROUPS = {
    'hide': ('hides', 3, 1), 'part': ('animal parts', 4, 2), 'food': ('food', 3, 3),
    'dwarven': ('starling scrap', 3, 2), 'ingredient': ('ingredients', 4, 4),
    'pennies': ('pennies', 0, 5), 'gem': ('gems', 2, 6), 'soulgem': ('soul gems', 1, 7),
    'weapon': ('weapons', 2, 8), 'staff': ('staves', 1, 8), 'arrow': ('arrows', 1, 10),
    'armor': ('armor', 2, 9), 'shield': ('shields', 1, 9), 'clothes': ('clothes', 1, 15),
    'jewelry': ('jewelry', 2, 7), 'potion': ('potions', 1, 11), 'poison': ('poisons', 1, 11),
    'scroll': ('scrolls', 1, 12), 'tome': ('spell tomes', 1, 12), 'learning': ('learning books', 1, 12),
    'book': ('books', 1, 14), 'blueprint': ('blueprints', 1, 12), 'ore': ('ore and ingots', 2, 10),
    'key': ('keys', 2, 13), 'lockpick': ('lockpicks', 0, 13), 'torch': ('torches', 0, 16),
    'tool': ('tools', 1, 14), 'clutter': ('odds and ends', 1, 17),
}
# Kinds a page names one by one when they are the NPC's own, in this order.
OWN = ['part', 'weapon', 'staff', 'shield', 'jewelry', 'armor', 'clothes', 'key', 'clutter']
# Pieces of one thing, and a misspelling in the game's own text.
ALIAS = {'bloody skull': 'skull', 'bloody arm bone': 'bloody bones', 'bloody leg bone': 'bloody bones',
         'bloody ribs': 'bloody bones', 'scrap metal of an ancient nation': 'starling scrap',
         'elegant wild mage robe of enropy': 'elegant wild mage robe of entropy'}
# Seen on a body but never worth a row: candlesticks, cups, pipes.
SILENT = {'clutter'}
ICONS = {'hide': 'hide', 'part': 'ingredient', 'food': 'food', 'dwarven': 'dwarven', 'ingredient': 'ingredient',
         'pennies': 'gold', 'gem': 'gem', 'soulgem': 'soulgem', 'weapon': 'slash', 'staff': 'staff',
         'arrow': 'pierce', 'armor': 'armor', 'shield': 'shield', 'clothes': 'pants', 'jewelry': 'amulet',
         'potion': 'potionhealth', 'poison': 'poison', 'scroll': 'scroll', 'tome': 'book', 'learning': 'book',
         'book': 'book', 'blueprint': 'scroll', 'ore': 'ore', 'key': 'key', 'lockpick': 'key', 'torch': 'fire',
         'tool': 'pickaxe', 'clutter': 'empty'}


def classify(data, fk):
    """(group, icon) of an item. Raises KeyError for a kind of item nobody has decided on."""
    item = data['items'][fk]
    words = {data['keywords'].get(k, {}).get('EditorID', k) for k in item['Keywords']}
    kind, name, eid = item['Group'], item['Name'].lower(), item['EditorID'].lower()

    def pick(group, icon=None):
        return group, icon or ICONS[group]

    if fk == '00000F:Skyrim.esm':
        return pick('pennies')
    if kind == 'Weapons':
        if item['Animation'] == 'Staff' or words & {'WeapTypeStaff', 'VendorItemStaff'}:
            return pick('staff')
        if item['Animation'] == 'Bow':
            return pick('weapon', 'pierce')
        if words & {'WeapTypeMace', 'WeapTypeWarhammer'} or re.search(r'hammer|mace|club', name):
            return pick('weapon', 'bludgeon')
        return pick('weapon')
    if kind == 'Ammunitions':
        return pick('arrow', 'bolt' if 'bolt' in name else None)
    if kind == 'Armors':
        if words & {'ArmorShield'}:
            return pick('shield')
        if words & {'ArmorJewelry', 'VendorItemJewelry', 'ClothingRing', 'ClothingNecklace', 'ClothingCirclet'}:
            return pick('jewelry')
        if words & {'VendorItemAnimalHide'} and not words & {'VendorItemArmor'}:
            return pick('hide')
        icon = {'Gauntlets': 'glove', 'Hands': 'glove', 'Boots': 'shoes', 'Feet': 'shoes'}
        part = next((i for k, i in icon.items() if {'Armor' + k, 'Clothing' + k} & words), None)
        if words & {'ArmorClothing', 'VendorItemClothing', 'ClothingBody', 'ClothingHead', 'ClothingFeet', 'ClothingHands'}:
            return pick('clothes', part)
        return pick('armor', part)
    if kind == 'SoulGems':
        return pick('soulgem', 'soulgembig' if 'grand' in name or 'black' in name else None)
    if kind == 'Scrolls':
        return pick('scroll')
    if kind == 'Keys':
        return pick('key')
    if kind == 'Lights':
        return pick('torch')
    if kind == 'Books':
        if 'blueprint' in name or words & {'VendorItemFSBlueprintContainer'}:
            return pick('blueprint')
        return pick('tome' if 'VendorItemSpellTome' in words else 'book')
    if kind == 'Ingestibles':
        if 'Lehrbuch' in words or 'lehrbuch' in eid:
            return pick('learning')
        if 'VendorItemPoison' in words:
            return pick('poison')
        if words & {'VendorItemFood', 'VendorItemFoodRaw'}:
            return pick('food')
        return pick('potion')
    if kind == 'Ingredients':
        if 'VendorItemFoodRaw' in words and 'VendorItemIngredient' not in words:
            return pick('food')
        if re.search(r'\bmeat$', name):
            return pick('food')
        if re.search(r'\b(skin|hide|pelt)$', name):
            return pick('hide')
        if 'skull' in name:
            return pick('part', 'skull')
        return pick('part' if 'VendorItemAnimalPart' in words else 'ingredient', 'mushroom' if 'mushroom' in name else None)
    if kind == 'MiscItems':
        if words & {'Blueprint', 'VendorItemFSBlueprintContainer'} or 'blueprint' in name:
            return pick('blueprint')
        if 'soul gem' in name:
            return pick('soulgem')
        if name == 'lockpick':
            return pick('lockpick')
        if 'VendorItemGem' in words:
            return pick('gem')
        if 'VendorItemAnimalHide' in words:
            return pick('hide', 'hideblack' if 'black' in name else 'hidewhite' if re.search(r'\b(ice|snow)', name) else None)
        if re.search(r'starling|dynamo|gyro|cogwheel|ancient nation', name):
            return pick('dwarven')
        if 'skull' in name:
            return pick('part', 'skull')
        if 'VendorItemAnimalPart' in words or re.search(r'teeth|tooth|claw|bone\b', name):
            return pick('part')
        if 'VendorItemOreIngot' in words:
            return pick('ore', 'silver' if 'silver' in name else None)
        if 'VendorItemTool' in words:
            return pick('tool')
        return pick('clutter', 'silver' if 'silver' in name else 'gold' if 'gold' in name else None)
    raise KeyError(f'{item["Name"]} ({kind})')


def _chances(data, fk, level, memo):
    """{item: chance} of one draw from an item or a leveled list, at a player level."""
    if fk not in data['leveled_items']:
        return {fk: 1.0} if fk in data['items'] else {}
    if (fk, level) in memo:
        return memo[fk, level]
    memo[fk, level] = {}                                # a list inside itself adds nothing
    lst = data['leveled_items'][fk]
    open_ = [(ref, lv) for ref, lv in lst['Entries'] if lv <= level]
    every = 'UseAll' in lst['Flags']
    if open_ and not every and 'CalculateFromAllLevelsLessThanOrEqualPlayer' not in lst['Flags']:
        top = max(lv for _, lv in open_)
        open_ = [e for e in open_ if e[1] == top]
    out = collections.defaultdict(float)
    for ref, _ in open_:
        for item, p in _chances(data, ref, level, memo).items():
            out[item] = 1 - (1 - out[item]) * (1 - p) if every else out[item] + p / len(open_)
    memo[fk, level] = {k: p * (1 - lst['None']) for k, p in out.items()}
    return memo[fk, level]


_memo = {}


def npc_chances(data, fk):
    """{item FormKey: chance that this NPC's body holds it}, for what a player can take."""
    npc = data['npcs'][fk]
    if 'Summonable' in npc['Flags'] or NO_LOOT_SCRIPTS & set(npc['Scripts']):
        return {}
    sources = list(records.resolved(data, fk, 'Items') or [])
    sources += data['outfits'].get(records.resolved(data, fk, 'DefaultOutfit') or '', [])
    if npc['DeathItem']:
        sources.append(npc['DeathItem'])
    best = {}
    for level in LEVELS:
        miss = collections.defaultdict(lambda: 1.0)
        for s in sources:
            for item, p in _chances(data, s, level, _memo).items():
                miss[item] *= 1 - p
        for item, m in miss.items():
            best[item] = max(best.get(item, 0), 1 - m)
    return {i: p for i, p in best.items()
            if p > 0 and data['items'][i]['Name'] and not data['items'][i]['NonPlayable']}


def owners(data):
    """How many NPCs of the whole game can carry each item."""
    count = collections.Counter()
    for fk in data['npcs']:
        count.update(npc_chances(data, fk).keys())
    return count


def label(name):
    """An item's name as a row shows it: lower case, without a rank or a fill in brackets."""
    name = re.sub(r'\s+', ' ', re.sub(r'\s*\([^)]*\)', '', name)).strip().lower()
    return ALIAS.get(name, name)


def rows(data, npcs, carried_by):
    """The page's loot rows, [(text, icon, chance)], best first, plus everything left out."""
    lootable = [c for c in (npc_chances(data, fk) for fk in npcs) if c]
    if not lootable:
        return [], []
    total, holders = collections.defaultdict(float), collections.Counter()
    for c in lootable:
        for item, p in c.items():
            total[item] += p / len(lootable)
            holders[item] += 1
    total = {i: p for i, p in total.items() if holders[i] >= ONE_OFF * len(lootable)}

    own, shelf = [], collections.defaultdict(dict)
    for item, p in total.items():
        group, icon = classify(data, item)
        info = data['items'][item]
        special = info['Enchanted'] or group in ('part', 'key', 'clutter') or carried_by[item] <= 2
        name = label(info['Name'])
        if len(lootable) <= 2 and p >= 0.5 and special and group in OWN and (group != 'clutter' or carried_by[item] <= 2):
            own.append((name, icon, p, OWN.index(group) / 100))
        elif group in SILENT:
            continue
        else:
            was = shelf[group].get(name)
            shelf[group][name] = (icon, 1 - (1 - p) * (1 - (was[1] if was else 0)))

    found = {n: (n, i, p, o) for n, i, p, o in own}

    def add(name, icon, p, group):
        text, _, order = GROUPS[group]
        if len(name) > LONGEST:
            name = {'learning': 'learning book', 'blueprint': 'blueprint', 'tome': 'spell tome', 'book': 'book'}.get(group, name)
        found[name] = (name, icon, p, order)

    for group, items in shelf.items():
        text, limit, order = GROUPS[group]
        items = {n: v for n, v in items.items() if n not in found}
        seen = {n: v for n, v in items.items() if v[1] >= RARE}
        if not items:
            continue
        if seen and len(items) <= limit:
            for n, (icon, p) in seen.items():
                add(n, icon, p, group)
            continue
        miss = 1.0
        for _, p in items.values():
            miss *= 1 - p
        if 1 - miss < RARE:
            continue
        # A kind of item that is nearly always the same thing is called by that thing.
        main = [n for n, v in items.items() if v[1] >= 0.25]
        if limit and main and len(main) <= limit and sum(items[n][1] for n in main) >= 0.8 * sum(v[1] for v in items.values()):
            for n in main:
                add(n, items[n][0], items[n][1], group)
        else:
            icons = collections.Counter()
            for icon, p in items.values():
                icons[icon] += p
            found[text] = (text, ICONS[group] if group != 'weapon' else icons.most_common(1)[0][0], 1 - miss, order)
    ranked = sorted(found.values(), key=lambda r: (r[2] < SELDOM, r[3], -r[2], r[0]))
    often = sum(r[2] >= SELDOM for r in ranked)
    if often >= FEW:
        ranked = ranked[:often]
    return [r[:3] for r in ranked[:MAX_ROWS]], [r[:3] for r in ranked[MAX_ROWS:]]
