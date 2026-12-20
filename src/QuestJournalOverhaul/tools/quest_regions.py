"""Assign every Enderal journal quest to one of Enderal's map regions.

Run from anywhere:  py -I src/QuestJournalOverhaul/tools/quest_regions.py

Reads the gitignored Spriggit reference trees (reference/base/Skyrim = base Enderal,
reference/base/EnderalFS = Forgotten Stories, which wins where it overrides) and writes:

  src/QuestJournalOverhaul/tools/quest-regions-review.csv   (one row per quest, with evidence)
  src/QuestJournalOverhaul/interface/quests/enderal.json    (QJO's location file)

Method
------
1. Index every placed reference -> the cell (or worldspace persistent cell) it sits in.
2. Exterior cells of Vyn carry a `Regions:` list; the 22 map-named regions are mapped to QJO
   keys (REGION_KEYS). A Vyn cell without a named region takes the majority of the nearest
   ring of cells that has one ("near").
3. Interior cells and the small worldspaces are walked through their load doors
   (TeleportDestination.Door -> partner ref -> partner's cell) breadth-first until a Vyn
   exterior or an Ark worldspace is reached. Unreachable cells fall back to the cell's
   SkyAndWeatherFromRegion when that is a named region, then to the majority region of
   linked cells sharing the EditorID's leading word ("prefix"). Each step is labelled.
4. A quest votes with its aliases (ForcedReference; UniqueActor -> that NPC's single placed
   ref; CreateReferenceToObject -> the alias it is created in) and its objective conditions
   (GetInCell). An alias that is an objective target weighs 3, a GetInCell cell 2, any other
   alias 1. The player is ignored.
5. MANUAL_OVERRIDES holds the few verdicts a human made; each carries its reason, which is
   written into the evidence column.

The script asserts its invariants and exits non-zero on any failure.
"""
import collections
import csv
import json
import math
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, '..', '..', '..'))
BASE = os.path.join(REPO, 'reference', 'base')
TREES = [('Skyrim', os.path.join(BASE, 'Skyrim')), ('EnderalFS', os.path.join(BASE, 'EnderalFS'))]
OUT_CSV = os.path.join(HERE, 'quest-regions-review.csv')
OUT_JSON = os.path.join(REPO, 'src', 'QuestJournalOverhaul', 'interface', 'quests', 'enderal.json')

FS = 'Enderal - Forgotten Stories.esm'
PLAYER_REFS = {'000014:Skyrim.esm', '000007:Skyrim.esm'}

ALLOWED = {
    'heartlandRegion', 'sunCoastRegion', 'frostcliffRegion', 'powderDesertRegion',
    'darkValleyRegion', 'farmersCoastRegion', 'whisperwoodsRegion', 'goldenforstRegion',
    'silvergroveRegion', 'thalgardRegion', 'arkRegion', 'none',
}

# The 22 map-named REGN records (arch-docs/enderal/world-and-dungeons.md) -> QJO key.
# FOG / WEST are resolved geometrically to the nearest primary region (see resolve_minor).
# Knotwork. QJO draws a quest's title knotwork from the frame numbered by its quest TYPE: 4 is the
# Dark Brotherhood skull, 5 the Companions wolf, 9 the Imperial dragon. Enderal uses those types for
# Calia and Rhalata (4), Jespar (5) and the bounties (9), so point their knotwork at the plain side-
# quest frame. A JSON "type" changes only the drawing: categories are decided from the real type
# before the DLL applies it. Type 3 (the guild, a key) and 1 (main, a dragon knot) are left alone.
NEUTRAL_KNOTWORK_TYPES = {'DarkBrotherhood', 'CompanionQuests', 'CivilWar'}
NEUTRAL_KNOTWORK_FRAME = 8

REGION_KEYS = {
    '0020F3:Skyrim.esm': 'heartlandRegion',        # oJohannes, Heartland
    '037B8B:Skyrim.esm': 'sunCoastRegion',         # NicoSonnenkueste, Sun Coast
    '0133E0:' + FS: 'sunCoastRegion',              # NicoSonnenkuesteTemple, Sun Coast (FS)
    '0823E4:Skyrim.esm': 'frostcliffRegion',       # Nordwindgebirge, Frostcliff Mountains
    '10D11A:Skyrim.esm': 'frostcliffRegion',       # Schneepass, Frostcliff
    '139C4D:Skyrim.esm': 'powderDesertRegion',     # Wueste, Powder Desert
    '043C5D:Skyrim.esm': 'powderDesertRegion',     # Desert (its EN map name wrongly says Ark, Marketplace)
    '0023A3:Skyrim.esm': 'darkValleyRegion',       # Jonas, Dark Valley
    '074543:Skyrim.esm': 'farmersCoastRegion',     # Bauernkueste, Farmers Coast
    '00703D:Skyrim.esm': 'whisperwoodsRegion',     # PilzwaldRegion, Whisperwoods
    '035CCA:Skyrim.esm': 'goldenforstRegion',      # QuellwachtRegion, Goldenforst
    '08B19D:Skyrim.esm': 'silvergroveRegion',      # SilberhainRegion, Silvergrove
    '0022AB:Skyrim.esm': 'thalgardRegion',         # eThalgardRegion, Thalgard
    '039293:Skyrim.esm': 'heartlandRegion',        # oJohannesBergpass, Mountain Pass -> Heartland
    '0CE136:Skyrim.esm': 'arkRegion',              # Templeregion, Sun Temple (Ark)
    '139A24:Skyrim.esm': 'arkRegion',              # Ark, Barrack Quarter
    '139A21:Skyrim.esm': 'arkRegion',              # Ark, Foreign Quarter
    '139A20:Skyrim.esm': 'arkRegion',              # Ark, Marketplace
    '139A23:Skyrim.esm': 'arkRegion',              # Ark, Nobles Quarter
    '139A22:Skyrim.esm': 'arkRegion',              # Ark, South Quarter
    '10A875:Skyrim.esm': 'FOG',                    # Nebelhaim, Cliff of Fogville -> nearest
    '048089:Skyrim.esm': 'WEST',                   # WesternCliff -> nearest
}

# Worldspaces that are not Vyn. Ark's quarters are arkRegion; the rest are walked through
# their doors, and if that fails they are reported under their own tag.
ARK_WORLDSPACE_PREFIX = ('CapitalCity',)

# Human verdicts. Keyed by quest EditorID: (region, reason). Keep this short and justified.
MANUAL_OVERRIDES = {
    'NQ_Bounty02': ('arkRegion', 'bounty board is in Ark and the title names Ark; its siblings '
                    'NQ_Bounty01/03 resolve to their board towns, while the targets of this one '
                    'are spread over 7 regions'),
}

POS_RE = re.compile(r'(-?[\d.E+-]+),\s*(-?[\d.E+-]+),\s*(-?[\d.E+-]+)')


def fail(msg):
    print('INVARIANT FAILED: ' + msg, file=sys.stderr)
    sys.exit(1)


def read_lines(path):
    with open(path, encoding='utf-8') as fh:
        return fh.read().splitlines()


def english(lines, i):
    """Given the index of a `Name:`-style key, return its English string (or Value)."""
    ind = len(lines[i]) - len(lines[i].lstrip())
    j = i + 1
    while j < len(lines):
        ln = lines[j]
        if ln.strip() and (len(ln) - len(ln.lstrip())) <= ind:
            break
        s = ln.strip()
        if s == '- Language: English' and j + 1 < len(lines):
            return lines[j + 1].split('String:', 1)[1].strip().strip("'\"")
        if s.startswith('Value:'):
            return s[6:].strip().strip("'\"")
        j += 1
    return ''


# ---------------------------------------------------------------- placed references

class Cell:
    __slots__ = ('key', 'kind', 'ws', 'grid', 'regions', 'edid', 'name', 'sky', 'refs')

    def __init__(self, key, kind, ws=None):
        self.key, self.kind, self.ws = key, kind, ws
        self.grid, self.regions, self.edid, self.name, self.sky = None, [], '', '', None
        self.refs = []


REFS = {}     # ref FormKey -> dict(cell, base, pos, door)
CELLS = {}    # cell key -> Cell
WS = {}       # worldspace FormKey -> dict(edid, name, parent)


def parse_cell_file(path, cell, top_level_cell=True):
    lines = read_lines(path)
    cur = None
    ref_ind = None
    sub = None
    for i, ln in enumerate(lines):
        stripped = ln.lstrip()
        ind = len(ln) - len(stripped)
        m = re.match(r'- MutagenObjectType: (Placed\w+)$', stripped)
        if m:
            cur = {'fk': None, 'base': None, 'pos': None, 'door': None, 'type': m.group(1)}
            ref_ind = ind + 2
            sub = None
            cell.refs.append(cur)
            continue
        if cur is not None:
            if stripped and ind < ref_ind:
                cur, sub = None, None
            else:
                if ind == ref_ind:
                    sub = None
                    if stripped.startswith('FormKey:'):
                        cur['fk'] = stripped[8:].strip()
                    elif stripped.startswith('Base:'):
                        cur['base'] = stripped[5:].strip()
                    elif stripped.startswith('Placement:'):
                        sub = 'pl'
                    elif stripped.startswith('TeleportDestination:'):
                        sub = 'td'
                elif ind == ref_ind + 2 and sub == 'pl' and stripped.startswith('Position:'):
                    pm = POS_RE.search(stripped)
                    if pm:
                        cur['pos'] = tuple(float(v) for v in pm.groups())
                elif ind == ref_ind + 2 and sub == 'td' and stripped.startswith('Door:'):
                    cur['door'] = stripped[5:].strip()
                continue
        if not top_level_cell or ind != 0:
            continue
        if stripped.startswith('EditorID:'):
            cell.edid = stripped[9:].strip()
        elif stripped == 'Name:':
            cell.name = english(lines, i)
        elif stripped.startswith('SkyAndWeatherFromRegion:'):
            cell.sky = stripped.split(':', 1)[1].strip()
        elif stripped == 'Grid:':
            pm = re.search(r'Point:\s*(-?\d+),\s*(-?\d+)', lines[i + 1])
            if pm:
                cell.grid = (int(pm.group(1)), int(pm.group(2)))
        elif stripped == 'Regions:':
            j = i + 1
            regs = []
            while j < len(lines) and lines[j].startswith('- '):
                regs.append(lines[j][2:].strip())
                j += 1
            cell.regions = regs


def register(cell):
    old = CELLS.get(cell.key)
    if old is not None:
        # FS override: header fields win when present, refs merge (FS ref wins per FormKey).
        if cell.regions:
            old.regions = cell.regions
        for attr in ('edid', 'name', 'sky', 'grid'):
            if getattr(cell, attr):
                setattr(old, attr, getattr(cell, attr))
        old.refs.extend(cell.refs)
        cell = old
    else:
        CELLS[cell.key] = cell
    for r in cell.refs:
        if r['fk']:
            prev = REFS.get(r['fk'], {})
            REFS[r['fk']] = {'cell': cell.key, 'base': r['base'] or prev.get('base'),
                             'pos': r['pos'] or prev.get('pos'), 'door': r['door'] or prev.get('door'),
                             'type': r['type']}


def fk_from_file(path):
    with open(path, encoding='utf-8') as fh:
        first = fh.readline()
    if not first.startswith('FormKey:'):
        fail('%s does not start with a FormKey line' % path)
    return first[8:].strip()


def load_world():
    for tree, root in TREES:
        cells_root = os.path.join(root, 'Cells')
        for dp, dn, fn in os.walk(cells_root):
            if 'RecordData.yaml' in fn:
                key = fk_from_file(os.path.join(dp, 'RecordData.yaml'))
                c = Cell(key, 'interior')
                parse_cell_file(os.path.join(dp, 'RecordData.yaml'), c)
                register(c)
        ws_root = os.path.join(root, 'Worldspaces')
        if not os.path.isdir(ws_root):
            continue
        for wsdir in os.listdir(ws_root):
            wpath = os.path.join(ws_root, wsdir)
            wsfk = fk_from_file(os.path.join(wpath, 'RecordData.yaml'))
            lines = read_lines(os.path.join(wpath, 'RecordData.yaml'))
            info = WS.setdefault(wsfk, {'edid': '', 'name': '', 'parent': None})
            for i, ln in enumerate(lines):
                if ln.startswith('EditorID:'):
                    info['edid'] = ln[9:].strip()
                elif ln == 'Name:':
                    info['name'] = english(lines, i)
                elif ln == 'Parent:':
                    for k in range(i + 1, min(i + 6, len(lines))):
                        if lines[k].strip().startswith('Worldspace:'):
                            info['parent'] = lines[k].split(':', 1)[1].strip()
                elif ln == 'TopCell:':
                    break
            top = Cell('top:' + wsfk, 'top', wsfk)
            parse_cell_file(os.path.join(wpath, 'RecordData.yaml'), top, top_level_cell=False)
            register(top)
            for dp, dn, fn in os.walk(wpath):
                if dp == wpath or 'RecordData.yaml' not in fn:
                    continue
                key = fk_from_file(os.path.join(dp, 'RecordData.yaml'))
                c = Cell(key, 'exterior', wsfk)
                parse_cell_file(os.path.join(dp, 'RecordData.yaml'), c)
                register(c)


# ---------------------------------------------------------------- region resolution

VYN = '001D3C:Skyrim.esm'
GRID = {}          # (ws, x, y) -> primary key (after FOG/WEST resolution)
RAW_GRID = {}      # (ws, x, y) -> key incl. FOG/WEST


def build_grid():
    for c in CELLS.values():
        if c.kind != 'exterior' or c.grid is None:
            continue
        keys = [REGION_KEYS[r] for r in c.regions if r in REGION_KEYS]
        if keys:
            primary = [k for k in keys if k not in ('FOG', 'WEST')]
            RAW_GRID[(c.ws, c.grid[0], c.grid[1])] = primary[0] if primary else keys[0]
    # Resolve FOG / WEST to the nearest cell carrying a primary region.
    prim = [(k, v) for k, v in RAW_GRID.items() if v not in ('FOG', 'WEST')]
    for k, v in RAW_GRID.items():
        if v in ('FOG', 'WEST'):
            best = min(((p[1] - k[1]) ** 2 + (p[2] - k[2]) ** 2, pv) for p, pv in prim if p[0] == k[0]) if any(p[0] == k[0] for p, _ in prim) else None
            GRID[k] = best[1] if best else None
            MINOR_RESOLUTION.setdefault(v, collections.Counter())[GRID[k]] += 1
        else:
            GRID[k] = v


MINOR_RESOLUTION = {}


def grid_region(ws, x, y):
    k = GRID.get((ws, x, y))
    if k:
        return k, 'cell'
    for r in range(1, 6):
        votes = collections.Counter()
        for dx in range(-r, r + 1):
            for dy in range(-r, r + 1):
                if max(abs(dx), abs(dy)) != r:
                    continue
                v = GRID.get((ws, x + dx, y + dy))
                if v:
                    votes[v] += 1
        if votes:
            return votes.most_common(1)[0][0], 'near%d' % r
    return None, 'nogrid'


def ws_tag(wsfk):
    info = WS.get(wsfk, {})
    edid = info.get('edid', wsfk)
    if edid.startswith(ARK_WORLDSPACE_PREFIX):
        return 'arkRegion'
    return None


def pos_region(wsfk, pos):
    """Region for a position in an exterior worldspace."""
    t = ws_tag(wsfk)
    if t:
        return t, 'ws:' + WS[wsfk]['edid']
    if wsfk == VYN and pos:
        x, y = int(math.floor(pos[0] / 4096.0)), int(math.floor(pos[1] / 4096.0))
        k, how = grid_region(VYN, x, y)
        if k:
            return k, 'Vyn(%d,%d)%s' % (x, y, '' if how == 'cell' else '~' + how)
    return None, None


def node_of(cellkey):
    """Graph node for door walking: interior cell key, or 'ws:<fk>' for a non-Vyn worldspace."""
    c = CELLS[cellkey]
    if c.kind == 'interior':
        return cellkey
    return 'ws:' + c.ws


def node_label(node):
    if node.startswith('ws:'):
        return WS.get(node[3:], {}).get('edid', node)
    return CELLS[node].edid or node


NODE_REFS = collections.defaultdict(list)


def build_nodes():
    for c in CELLS.values():
        if c.kind == 'exterior' and c.ws == VYN:
            continue
        if c.kind == 'top' and c.ws == VYN:
            continue
        n = node_of(c.key)
        NODE_REFS[n].extend(r['fk'] for r in c.refs if r['fk'])


NODE_CACHE = {}


def walk_node(node):
    """BFS through load doors from a node to the outside world. Returns (key, method)."""
    if node in NODE_CACHE:
        return NODE_CACHE[node]
    if node.startswith('ws:') and ws_tag(node[3:]):
        res = (ws_tag(node[3:]), 'ws:' + node_label(node))
        NODE_CACHE[node] = res
        return res
    seen = {node}
    frontier = [node]
    depth = 0
    result = None
    while frontier and depth < 8 and result is None:
        depth += 1
        votes = collections.Counter()
        exits = []
        nxt = []
        for n in frontier:
            for rfk in NODE_REFS.get(n, ()):
                door = REFS.get(rfk, {}).get('door')
                if not door or door not in REFS:
                    continue
                partner = REFS[door]
                pc = CELLS[partner['cell']]
                if pc.ws == VYN and pc.kind in ('exterior', 'top'):
                    k, lab = pos_region(VYN, partner['pos'])
                    if k:
                        votes[k] += 1
                        exits.append(lab)
                    continue
                pn = node_of(pc.key)
                if pn.startswith('ws:') and ws_tag(pn[3:]):
                    votes[ws_tag(pn[3:])] += 1
                    exits.append(node_label(pn))
                    continue
                if pn not in seen:
                    seen.add(pn)
                    nxt.append(pn)
        if votes:
            k = votes.most_common(1)[0][0]
            result = (k, 'door(d%d)->%s' % (depth, exits[0]))
        frontier = nxt
    if result is None:
        result = fallback_node(node)
    NODE_CACHE[node] = result
    return result


PREFIX_MAJORITY = {}


def prefix_of(edid):
    m = re.match(r'_?\d*E?_?([A-Z][a-z]+|[A-Z]+(?=[A-Z][a-z])|[a-z]+)', edid or '')
    return m.group(1) if m else ''


def build_prefix_majority():
    votes = collections.defaultdict(collections.Counter)
    for c in CELLS.values():
        if c.kind != 'interior' or not c.edid:
            continue
        k, how = walk_node_doors_only(c.key)
        if k:
            votes[prefix_of(c.edid)][k] += 1
    for p, cnt in votes.items():
        k, n = cnt.most_common(1)[0]
        if p and n >= 2 and n / sum(cnt.values()) >= 0.7:
            PREFIX_MAJORITY[p] = (k, n, sum(cnt.values()))


def walk_node_doors_only(node):
    r = walk_node(node)
    if r[1].startswith('door') or r[1].startswith('ws:'):
        return r
    return (None, r[1])


def fallback_node(node):
    if node.startswith('ws:'):
        return (None, 'unlinked-ws:' + node_label(node))
    c = CELLS[node]
    if c.sky and REGION_KEYS.get(c.sky) not in (None, 'FOG', 'WEST'):
        return (REGION_KEYS[c.sky], 'skyRegion:' + (c.edid or node))
    p = prefix_of(c.edid)
    if p in PREFIX_MAJORITY:
        return (PREFIX_MAJORITY[p][0], 'prefix(%s %d/%d):%s' % (p, PREFIX_MAJORITY[p][1], PREFIX_MAJORITY[p][2], c.edid))
    return (None, 'unlinked:' + (c.edid or node))


def ref_region(rfk):
    r = REFS.get(rfk)
    if not r:
        return None, 'unknownRef:' + rfk
    c = CELLS[r['cell']]
    if c.kind in ('exterior', 'top') and c.ws == VYN:
        if not r['pos']:
            return None, 'nopos'
        k, lab = pos_region(VYN, r['pos'])
        return k, lab or 'offgrid'
    return walk_node(node_of(c.key))


# ---------------------------------------------------------------- quests

def parse_quest(path):
    lines = read_lines(path)
    q = {'fk': None, 'edid': '', 'name': '', 'type': '', 'filter': '', 'has_obj': False,
         'aliases': {}, 'targets': collections.Counter(), 'cells': [], 'worlds': [], 'props': []}
    section = None
    alias = None
    in_targets = False
    for i, ln in enumerate(lines):
        stripped = ln.lstrip()
        ind = len(ln) - len(stripped)
        if ind == 0 and stripped and not stripped.startswith('- '):
            section = stripped.split(':', 1)[0]
            alias = None
            in_targets = False
            if stripped.startswith('FormKey:'):
                q['fk'] = stripped[8:].strip()
            elif stripped.startswith('EditorID:'):
                q['edid'] = stripped[9:].strip()
            elif stripped == 'Name:':
                q['name'] = english(lines, i)
            elif stripped.startswith('Type:'):
                q['type'] = stripped[5:].strip()
            elif stripped.startswith('Filter:'):
                q['filter'] = stripped[7:].strip().strip("'\"")
            elif stripped == 'Objectives:':
                q['has_obj'] = True
            continue
        if ind == 0 and stripped.startswith('- '):
            in_targets = False
            if section == 'Aliases':
                alias = {'id': 0, 'name': '', 'forced': None, 'unique': None, 'create_in': None}
                q['aliases'][len(q['aliases'])] = alias
            stripped = stripped[2:]
            ind = 2
        if section == 'VirtualMachineAdapter' and stripped.startswith('Object:'):
            q['props'].append(stripped[7:].strip())
        if section == 'Aliases' and alias is not None and ind == 2:
            if stripped.startswith('ID:'):
                alias['id'] = int(stripped[3:])
            elif stripped.startswith('Name:'):
                alias['name'] = stripped[5:].strip()
            elif stripped.startswith('ForcedReference:'):
                alias['forced'] = stripped.split(':', 1)[1].strip()
            elif stripped.startswith('UniqueActor:'):
                alias['unique'] = stripped.split(':', 1)[1].strip()
        if section == 'Aliases' and alias is not None and ind == 4 and stripped.startswith('AliasID:'):
            alias['create_in'] = int(stripped[8:])
        if section == 'Objectives':
            if ind == 2 and stripped.startswith('Targets:'):
                in_targets = True
                continue
            if ind <= 2 and stripped and not stripped.startswith('- ') and not stripped.startswith('Targets'):
                in_targets = False
            if in_targets and ind == 2 and stripped.startswith('- '):
                if stripped.startswith('- AliasID:'):
                    q['targets'][int(stripped.split(':', 1)[1])] += 1
                else:
                    q['targets'][0] += 1
            if stripped.startswith('Cell:'):
                q['cells'].append(stripped[5:].strip())
            if stripped.startswith('World:') or stripped.startswith('Worldspace:'):
                q['worlds'].append(stripped.split(':', 1)[1].strip())
    # re-key aliases by their ID
    q['aliases'] = {a['id']: a for a in q['aliases'].values()}
    return q


NPC_REFS = None


def npc_ref(npcfk):
    global NPC_REFS
    if NPC_REFS is None:
        NPC_REFS = collections.defaultdict(list)
        for fk, r in REFS.items():
            if r['type'] == 'PlacedNpc' and r['base']:
                NPC_REFS[r['base']].append(fk)
    refs = NPC_REFS.get(npcfk, [])
    return refs[0] if len(refs) == 1 else None


def alias_ref(q, aid, depth=0):
    a = q['aliases'].get(aid)
    if not a or depth > 4:
        return None, None
    if a['forced'] and a['forced'] != 'Null':
        return a['forced'], 'ref'
    if a['unique'] and a['unique'] != 'Null':
        r = npc_ref(a['unique'])
        return (r, 'unique') if r else (None, None)
    if a['create_in'] is not None:
        return alias_ref(q, a['create_in'], depth + 1)
    return None, None


def assess(q):
    votes = collections.Counter()
    ev = collections.defaultdict(list)
    unresolved = collections.Counter()
    for aid, a in q['aliases'].items():
        rfk, how = alias_ref(q, aid)
        if not rfk or rfk in PLAYER_REFS:
            continue
        w = 3 if aid in q['targets'] else 1
        k, lab = ref_region(rfk)
        if k:
            votes[k] += w
            ev[k].append('%s%s@%s' % (a['name'] or aid, '*' if w == 3 else '', lab))
        else:
            unresolved[lab] += w
    if not votes:
        # Fallback only: references named by the quest's own script properties.
        for rfk in dict.fromkeys(q['props']):
            if rfk in PLAYER_REFS or rfk not in REFS:
                continue
            k, lab = ref_region(rfk)
            if k:
                votes[k] += 1
                ev[k].append('scriptProp@%s' % lab)
    for cfk in q['cells']:
        if cfk not in CELLS:
            continue
        k, lab = walk_node(node_of(cfk)) if CELLS[cfk].kind == 'interior' else (None, None)
        if k:
            votes[k] += 2
            ev[k].append('GetInCell:%s' % (CELLS[cfk].edid or cfk))
        elif lab:
            unresolved[lab] += 2
    return votes, ev, unresolved


# SureAI's own journal Filter folders. A place folder is a strong vote; "Ark" marks where a
# quest is given, not where it is played (NQ13, NQ19, NQ23, NQ26 all leave the city), so it
# only weighs a little. Riverville and Duneville are checked against the cell prefixes.
FILTER_PLACES = {
    'Side Quests\\Riverville\\': ('sunCoastRegion', 6),      # asserted == prefix Flusshaim
    'Side Quests\\Duneville\\': ('powderDesertRegion', 6),   # asserted == prefix Duenenhaim
    'Side Quests\\Sun Coast\\': ('sunCoastRegion', 6),
    'Side Quests\\Powder Desert\\': ('powderDesertRegion', 6),
    'Side Quests\\FarmersCoast\\': ('farmersCoastRegion', 6),
    'Side Quests\\Goldenforst\\': ('goldenforstRegion', 6),
    'Side Quests\\Undercity\\': ('arkRegion', 6),            # the Undercity lies under Ark
    'Side Quests\\Ark\\': ('arkRegion', 2),
}
SPREAD_FILTERS = ('Side Quests\\Collectibles\\',)


def decide(q, votes, ev, unresolved):
    votes = collections.Counter(votes)
    notes = []
    fp = FILTER_PLACES.get(q['filter'])
    if fp:
        votes[fp[0]] += fp[1]
        ev[fp[0]].insert(0, 'Filter:%s' % q['filter'])
    total = sum(votes.values())
    unres = sum(unresolved.values())
    if q['filter'] in SPREAD_FILTERS:
        return 'none', 'medium', 'Filter %s: collectible quest spread over the map | %s' % (
            q['filter'], describe(votes, ev, unresolved))
    if total == 0:
        return 'none', 'low', 'no region evidence' + ('; unplaced ' + summarise_unres(unresolved) if unresolved else ' (no located aliases or script refs)')
    top, n = votes.most_common(1)[0]
    share = n / float(total + unres)
    share_res = n / float(total)
    if len(votes) >= 4 and share_res < 0.4:
        return 'none', 'low', 'spread over %d regions, best %s at %.0f%% | %s' % (
            len(votes), top, 100 * share_res, describe(votes, ev, unresolved))
    if share_res >= 0.75 and n >= 3 and share >= 0.5:
        conf = 'high'
    elif share_res >= 0.55 and n >= 2:
        conf = 'medium'
    else:
        conf = 'low'
    if unres > total:
        conf = 'low'
        notes.append('more evidence sits in unlinked places than in regions')
    fallback_only = all(re.search(r'@(skyRegion|prefix|scriptProp)', e) or e.startswith('Filter:') for e in ev[top])
    if fallback_only and conf == 'high' and not (fp and fp[1] >= 6):
        conf = 'medium'
        notes.append('top region rests on fallbacks only')
    if fp and fp[0] != top:
        notes.append('Filter says %s' % fp[0])
        if conf == 'high':
            conf = 'medium'
    return top, conf, ' | '.join(notes + [describe(votes, ev, unresolved)])


def describe(votes, ev, unresolved):
    parts = ['votes ' + (', '.join('%s=%d' % kv for kv in votes.most_common()) or '-')]
    for k, _ in votes.most_common(3):
        items = ev[k]
        parts.append('%s<-%s%s' % (k, '; '.join(items[:4]), ' (+%d)' % (len(items) - 4) if len(items) > 4 else ''))
    if unresolved:
        parts.append('unplaced ' + summarise_unres(unresolved))
    return ' | '.join(parts)


def summarise_unres(u):
    return ', '.join('%s=%d' % kv for kv in u.most_common(4)) + (' (+%d more)' % (len(u) - 4) if len(u) > 4 else '')


def main():
    if not os.path.isdir(BASE):
        fail('reference/base not found at ' + BASE)
    load_world()
    build_grid()
    build_nodes()
    build_prefix_majority()
    NODE_CACHE.clear()  # fallbacks computed before prefix table existed must be recomputed
    for p, want in (('Flusshaim', 'sunCoastRegion'), ('Duenenhaim', 'powderDesertRegion')):
        got = PREFIX_MAJORITY.get(p, (None,))[0]
        if got != want:
            fail('cell prefix %s resolves to %s, FILTER_PLACES assumes %s' % (p, got, want))

    quests = {}
    for tree, root in TREES:
        qdir = os.path.join(root, 'Quests')
        for fn in sorted(os.listdir(qdir)):
            q = parse_quest(os.path.join(qdir, fn))
            quests[q['fk']] = q  # FS (second tree) overrides base

    rows = []
    for fk, q in sorted(quests.items(), key=lambda kv: kv[1]['edid'].lower()):
        if not q['has_obj']:
            continue
        plugin = fk.split(':', 1)[1]
        votes, ev, unres = assess(q)
        region, conf, evidence = decide(q, votes, ev, unres)
        if not q['name']:
            region, conf, evidence = 'none', 'high', 'control quest: no Name, so no journal entry | ' + evidence
        if q['edid'] in MANUAL_OVERRIDES:
            mreg, why = MANUAL_OVERRIDES[q['edid']]
            evidence = 'MANUAL (%s; generator said %s/%s) | %s' % (why, region, conf, evidence)
            region, conf = mreg, 'medium'
        rows.append({'editorID': q['edid'], 'definingPlugin': plugin, 'questName': q['name'],
                     'questType': q['type'] or 'None', 'suggestedRegion': region,
                     'confidence': conf, 'evidence': evidence})

    # ---- invariants
    seen = collections.Counter(r['editorID'] for r in rows)
    dup = [e for e, n in seen.items() if n != 1]
    if dup:
        fail('quests listed more than once: %s' % dup)
    expected = {q['edid'] for q in quests.values() if q['has_obj']}
    if expected != set(seen):
        fail('quest set mismatch: %s' % (expected ^ set(seen)))
    for r in rows:
        if r['suggestedRegion'] not in ALLOWED:
            fail('%s has region %r outside the allowed set' % (r['editorID'], r['suggestedRegion']))
        if r['definingPlugin'] not in ('Skyrim.esm', FS):
            fail('%s has unexpected defining plugin %s' % (r['editorID'], r['definingPlugin']))
        if r['confidence'] not in ('high', 'medium', 'low'):
            fail('bad confidence on ' + r['editorID'])
    for k in MANUAL_OVERRIDES:
        if k not in seen:
            fail('manual override for unknown quest ' + k)
    if len(rows) < 100:
        fail('only %d quests with objectives found; reference tree incomplete?' % len(rows))

    with open(OUT_CSV, 'w', encoding='utf-8', newline='') as fh:
        w = csv.DictWriter(fh, fieldnames=['editorID', 'definingPlugin', 'questName', 'questType',
                                           'suggestedRegion', 'confidence', 'evidence'])
        w.writeheader()
        w.writerows(rows)
    out = {'Skyrim.esm': {}, FS: {}}
    for r in rows:
        entry = {'location': r['suggestedRegion']}
        if r['questType'] in NEUTRAL_KNOTWORK_TYPES:
            entry['type'] = NEUTRAL_KNOTWORK_FRAME
        out[r['definingPlugin']][r['editorID']] = entry
    os.makedirs(os.path.dirname(OUT_JSON), exist_ok=True)
    with open(OUT_JSON, 'w', encoding='utf-8', newline='\n') as fh:
        json.dump(out, fh, indent=2, ensure_ascii=False)
        fh.write('\n')

    # re-read and re-check what was written
    back = json.load(open(OUT_JSON, encoding='utf-8'))
    n = sum(len(v) for v in back.values())
    if n != len(rows):
        fail('JSON has %d quests, expected %d' % (n, len(rows)))
    for plugin, qs in back.items():
        for e, v in qs.items():
            if v.get('location') not in ALLOWED:
                fail('JSON %s/%s location %r' % (plugin, e, v.get('location')))

    counts = collections.Counter(r['suggestedRegion'] for r in rows)
    confs = collections.Counter(r['confidence'] for r in rows)
    print('cells %d, refs %d, Vyn region cells %d' % (len(CELLS), len(REFS), len(GRID)))
    print('FOG/WEST resolved to: %s' % {k: dict(v) for k, v in MINOR_RESOLUTION.items()})
    print('quests %d  regions %s' % (len(rows), dict(counts.most_common())))
    print('confidence %s' % dict(confs))
    print('wrote ' + os.path.relpath(OUT_CSV, REPO))
    print('wrote ' + os.path.relpath(OUT_JSON, REPO))


if __name__ == '__main__':
    main()
