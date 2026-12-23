"""Shared helpers for the SWF generators: decompile with JPEXS FFDec, apply anchored text edits to
AS2 scripts, re-import, and verify the result changed exactly the scripts we meant to change.

Needs tools.json key "ffdec" (path to ffdec-cli.jar) and Java on PATH.
"""
import hashlib
import json
import pathlib
import re
import subprocess
import sys
import shutil
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
MOD = HERE.parent
REPO = MOD.parent.parent


def die(msg):
    print("FAIL: " + msg)
    sys.exit(1)


def tools(*keys):
    cfg = json.loads((REPO / ".claude/config/tools.json").read_text(encoding="utf-8"))
    for k in ("ffdec",) + keys:
        if not cfg.get(k):
            die(f"tools.json has no '{k}'")
    return cfg


def ffdec(cfg, *args):
    r = subprocess.run(["java", "-jar", cfg["ffdec"], *args], capture_output=True, text=True)
    if r.returncode != 0:
        die("ffdec " + args[0] + " failed:\n" + r.stdout[-2000:] + r.stderr[-2000:])
    return r.stdout


def export(cfg, swf, dest):
    ffdec(cfg, "-export", "script", str(dest), str(swf))
    if not (dest / "scripts").is_dir():
        die(f"no scripts exported from {swf}")


def read(p):
    return p.read_text(encoding="utf-8").replace("\r\n", "\n")


def write(p, text):
    p.write_text(text.replace("\n", "\r\n"), encoding="utf-8", newline="")


def replace_once(text, old, new, what, count=1):
    """Replace `old`, which must occur exactly `count` times (once unless told otherwise)."""
    n = text.count(old)
    if n != count:
        die(f"{what}: anchor matched {n} times, expected {count}")
    return text.replace(old, new)


def apply_edits(text, edits, prefix):
    """edits: [(what, old, new)], each applied with replace_once."""
    for what, old, new in edits:
        text = replace_once(text, old, new, f"{prefix} {what}")
    return text


def as2_functions(methods):
    """The signatures of the AS2 methods in `methods`, as must_have needles: each must survive the import."""
    return re.findall(r"^\s*(function \w+\(.*\))\s*$", methods, re.M)


def translation_lines(path):
    """The lines of a Scaleform translation file (UTF-16LE with a BOM)."""
    raw = path.read_bytes()
    if raw[:2] != b"\xff\xfe":
        die(f"{path.name}: not UTF-16LE with a BOM")
    return raw.decode("utf-16").splitlines()


def translation_table(path):
    """{key: text} of a Scaleform translation file."""
    return dict(ln.split("\t", 1) for ln in translation_lines(path) if "\t" in ln)


def pin_source(src, pin_file):
    """Fail if the source SWF is not the one the anchors were written against."""
    sha = hashlib.sha256(src.read_bytes()).hexdigest()
    if pin_file.exists():
        if pin_file.read_text().strip() != sha:
            die(f"{src.name} changed (sha256 {sha}). Re-check the anchors against the new "
                f"decompile, then delete {pin_file.name} to re-pin.")
    else:
        pin_file.write_text(sha + "\n")
        print(f"pinned {src.name} sha256 {sha}")


def _code(p):
    # A bare "var x;" class member emits no AS2 bytecode: the decompiler infers those lines from
    # usage, and its inference shifts when the movie is rebuilt. Ignore them when comparing.
    return [ln for ln in read(p).split("\n") if not re.fullmatch(r"\s*var \w+;", ln)]


def _names(tag):
    return [x.text for x in tag.find("names")]


def _sprite(root, sprite_id):
    for t in root.iter("item"):
        if t.get("type") == "DefineSpriteTag" and t.get("spriteId") == sprite_id:
            return t
    die(f"no sprite {sprite_id}")


def _add_label_sprite(root, font_name, linkage):
    """Add an exported sprite holding one text field ("label") bound BY ID to the imported font
    font_name, for attachMovie. A text field made at runtime with createTextField finds its font by
    name, and in game that drew boxes (2026-12-21); a field defined in the SWF is bound by ID."""
    import xml.etree.ElementTree as ET
    tags_el = root.find("tags")
    tags = tags_el.findall("item")
    imp = [i for i, t in enumerate(tags) if t.get("type", "").startswith("ImportAssets")
           and _names(t) == [font_name]]
    if len(imp) != 1:
        die(f"{len(imp)} imports of {font_name}, expected 1")
    font_id = tags[imp[0]].find("tags").find("item").text
    if any(t.get("type") == "ExportAssetsTag" and linkage in _names(t) for t in tags):
        die(f"linkage {linkage} already exported")
    used = [int(v) for t in root.iter("item") for k in ("characterID", "spriteId", "shapeId", "fontId",
            "fontID", "buttonId", "characterId") for v in [t.get(k)] if v and v.isdigit()]
    edit_id, sprite_id = max(used) + 1, max(used) + 2
    edit = ET.fromstring(
        f'<item type="DefineEditTextTag" align="0" autoSize="false" border="false" characterID="{edit_id}" '
        f'fontHeight="600" fontId="{font_id}" forceWriteAsLong="true" hasFont="true" hasFontClass="false" '
        'hasLayout="true" hasMaxLength="false" hasText="true" hasTextColor="true" html="false" indent="0" '
        'initialText="" leading="40" leftMargin="0" multiline="false" noSelect="true" password="false" '
        'readOnly="true" rightMargin="0" useOutlines="true" variableName="" wasStatic="false" wordWrap="false">'
        '<bounds type="RECT" Xmax="6000" Xmin="-40" Ymax="900" Ymin="-40" nbits="14" />'
        '<textColor type="RGBA" alpha="255" blue="255" green="255" red="255" /></item>')
    sprite = ET.fromstring(
        f'<item type="DefineSpriteTag" forceWriteAsLong="true" frameCount="1" hasEndTag="true" spriteId="{sprite_id}">'
        f'<subTags><item type="PlaceObject2Tag" characterId="{edit_id}" depth="1" forceWriteAsLong="false" '
        'name="label" placeFlagHasCharacter="true" placeFlagHasClipActions="false" placeFlagHasClipDepth="false" '
        'placeFlagHasColorTransform="false" placeFlagHasMatrix="true" placeFlagHasName="true" '
        'placeFlagHasRatio="false" placeFlagMove="false">'
        '<matrix type="MATRIX" hasRotate="false" hasScale="false" nRotateBits="0" nScaleBits="0" '
        'nTranslateBits="0" translateX="0" translateY="0" /></item>'
        '<item type="ShowFrameTag" forceWriteAsLong="false" /></subTags></item>')
    export = ET.fromstring(f'<item type="ExportAssetsTag" forceWriteAsLong="true"><tags><item>{sprite_id}</item>'
                           f'</tags><names><item>{linkage}</item></names></item>')
    at = list(tags_el).index(tags[imp[0]]) + 1
    for k, el in enumerate((edit, sprite, export)):
        tags_el.insert(at + k, el)
    return sprite_id


_MULTS = ("redMultTerm", "greenMultTerm", "blueMultTerm", "alphaMultTerm")


def _mults(place):
    """(r, g, b, a) multiply terms of a placement's colour transform; 256 each when it has none."""
    ct = place.find("colorTransform")
    if ct is None or ct.get("hasMultTerms") != "true":
        return (256, 256, 256, 256)
    return tuple(int(ct.get(k)) for k in _MULTS)


def _matrix(place):
    """(scaleX, scaleY, translateX, translateY) of a placement with no rotation; scale 1 when unscaled."""
    m = place.find("matrix")
    if m is None or m.get("hasRotate") == "true":
        die("placement has no matrix, or a rotated one")
    sx, sy = ((float(m.get("scaleX")), float(m.get("scaleY"))) if m.get("hasScale") == "true" else (1.0, 1.0))
    return (round(sx, 4), round(sy, 4), int(m.get("translateX")), int(m.get("translateY")))


def move(place, dx=0, dy=0):
    """Shift a placement by whole or part pixels."""
    m = place.find("matrix")
    x, y = int(m.get("translateX")) + round(dx * 20), int(m.get("translateY")) + round(dy * 20)
    m.set("translateX", str(x))
    m.set("translateY", str(y))
    m.set("nTranslateBits", str(max(abs(x), abs(y)).bit_length() + 1))


def _frame_placement(root, sprite_id, frame, depth, char_id):
    """The one PlaceObject tag in sprite `sprite_id` on `frame` (1-based) at `depth` placing `char_id`;
    a char_id of None means a move, which places no character."""
    hits, f = [], 1
    want = None if char_id is None else str(char_id)
    for x in _sprite(root, sprite_id).find("subTags").findall("item"):
        ty = x.get("type", "")
        if ty == "ShowFrameTag":
            f += 1
        elif f == frame and ty.startswith("PlaceObject") and x.get("depth") == str(depth) \
                and x.get("characterId") == want:
            hits.append(x)
    if len(hits) != 1:
        die(f"sprite {sprite_id} frame {frame} depth {depth} char {char_id}: {len(hits)} placements, expected 1")
    return hits[0]


def edit_tags(cfg, src, dst, tmp, instance_names=(), label_sprites=(), field_texts=(), frame_colors=(),
              csm_settings=(), frame_matrices=(), character_swaps=(), frame_offsets=(), tag_fn=None):
    """Edit the SWF's tags (not its scripts), each edit checked before and after FFDec's round trip.

    instance_names: [(sprite id, depth, character id, new name)] gives unnamed placed objects instance
    names, so scripts can reach them. Each placement must exist exactly once in that
    sprite at that depth, place that character, and be unnamed; anything else fails. A new name of None
    REMOVES the placement instead: a shape cannot be named (AS2 cannot reach it), so a stock shape that
    must go is taken out of its single-frame sprite.
    label_sprites: [(imported font name, linkage)], see _add_label_sprite().
    field_texts, frame_colors, frame_matrices, frame_offsets, csm_settings, character_swaps: described where they are
    applied below.
    tag_fn: called with the XML root after them, for edits only one generator needs; it checks its own.
    The SWF goes through FFDec's XML round trip (-swf2xml / -xml2swf); nothing else in it is touched.
    """
    import xml.etree.ElementTree as ET
    xml_in = tmp / (src.stem + ".xml")
    ffdec(cfg, "-swf2xml", str(src), str(xml_in))
    tree = ET.parse(xml_in)
    for sprite_id, depth, char_id, new_name in instance_names:
        hits = [p for p in _sprite(tree.getroot(), sprite_id).find("subTags").findall("item")
                if p.get("type", "").startswith("PlaceObject") and p.get("depth") == str(depth)
                and p.get("characterId")]
        if len(hits) != 1:
            die(f"sprite {sprite_id} depth {depth}: {len(hits)} placements, expected 1")
        p = hits[0]
        if p.get("characterId") != str(char_id):
            die(f"sprite {sprite_id} depth {depth} places character {p.get('characterId')}, expected {char_id}")
        if p.get("placeFlagHasName") == "true":
            die(f"sprite {sprite_id} depth {depth} is already named {p.get('name')!r}")
        if new_name is None:
            sprite = _sprite(tree.getroot(), sprite_id)
            if sprite.get("frameCount") != "1":
                die(f"sprite {sprite_id} has {sprite.get('frameCount')} frames; removal is only safe in one")
            sprite.find("subTags").remove(p)
            continue
        p.set("placeFlagHasName", "true")
        p.set("name", new_name)
    # character_swaps: [(sprite id, depth, instance name, old character id, new character id)] makes a
    # named placement show another character, keeping its matrix; it must exist exactly once and place
    # `old`. (The Misc screen's backgroundKnot was QJO's private copy of the endpieces, without our frames.)
    for sprite_id, depth, name, old_id, new_id in character_swaps:
        hits = [p for p in _sprite(tree.getroot(), sprite_id).find("subTags").findall("item")
                if p.get("type", "").startswith("PlaceObject") and p.get("depth") == str(depth)
                and p.get("name") == name]
        if len(hits) != 1 or hits[0].get("characterId") != str(old_id):
            die(f"sprite {sprite_id} depth {depth} {name!r}: {[h.get('characterId') for h in hits]}, expected [{old_id}]")
        hits[0].set("characterId", str(new_id))
    # field_texts: [(old, new, count)] replaced inside DefineEditText initialText (the HTML a field
    # shows before any script sets it); each must match exactly `count` times across the SWF.
    fields = [t for t in tree.getroot().iter("item") if t.get("type") == "DefineEditTextTag"]
    for old, new, count in field_texts:
        hits = [f for f in fields if old in (f.get("initialText") or "")]
        n = sum((f.get("initialText") or "").count(old) for f in hits)
        if n != count:
            die(f"field text {old!r}: {n} matches, expected {count}")
        for f in hits:
            f.set("initialText", f.get("initialText").replace(old, new))
    # frame_colors: [(sprite id, frame, depth, character id, old (r,g,b,a), new (r,g,b,a))] - set the
    # colour transform's multiply terms (256 = x1) on that one placement in that frame of a multi-frame
    # sprite. The current terms must be `old`, so a changed upstream SWF fails here instead of drifting.
    for sprite_id, frame, depth, char_id, old, new in frame_colors:
        p = _frame_placement(tree.getroot(), sprite_id, frame, depth, char_id)
        if _mults(p) != tuple(old):
            die(f"sprite {sprite_id} frame {frame} depth {depth}: colour {_mults(p)}, expected {tuple(old)}")
        ct = p.find("colorTransform")
        if ct is None:
            ct = ET.SubElement(p, "colorTransform", {"type": "CXFORMWITHALPHA", "hasAddTerms": "false"})
        p.set("placeFlagHasColorTransform", "true")
        ct.set("hasMultTerms", "true")
        ct.set("nbits", "10")
        for k, v in zip(_MULTS, new):
            ct.set(k, str(v))
    # frame_matrices: [(sprite id, frame, depth, character id, old (sx,sy,tx,ty), new (sx,sy,tx,ty))] -
    # rescale and move that one placement (translate in twips); `old` must match as frame_colors' does.
    for sprite_id, frame, depth, char_id, old, new in frame_matrices:
        p = _frame_placement(tree.getroot(), sprite_id, frame, depth, char_id)
        if _matrix(p) != tuple(old):
            die(f"sprite {sprite_id} frame {frame} depth {depth}: matrix {_matrix(p)}, expected {tuple(old)}")
        m = p.find("matrix")
        m.set("hasScale", "true")
        m.set("nScaleBits", "20")
        m.set("scaleX", repr(float(new[0])))
        m.set("scaleY", repr(float(new[1])))
        m.set("nTranslateBits", str(max(12, max(abs(int(new[2])), abs(int(new[3]))).bit_length() + 1)))
        m.set("translateX", str(new[2]))
        m.set("translateY", str(new[3]))
    # frame_offsets: [(sprite id, frame, depth, character id or None for a move, old (tx,ty), new (tx,ty))]
    # - move that one placement (twips), leaving its scale and rotation alone; `old` must match.
    for sprite_id, frame, depth, char_id, old, new in frame_offsets:
        m = _frame_placement(tree.getroot(), sprite_id, frame, depth, char_id).find("matrix")
        got = (int(m.get("translateX")), int(m.get("translateY")))
        if got != tuple(old):
            die(f"sprite {sprite_id} frame {frame} depth {depth}: at {got}, expected {tuple(old)}")
        m.set("nTranslateBits", str(max(int(m.get("nTranslateBits")), max(abs(int(new[0])), abs(int(new[1]))).bit_length() + 1)))
        m.set("translateX", str(new[0]))
        m.set("translateY", str(new[1]))
    # csm_settings: [(text field id, gridFit)] - give a text field a CSMSettings tag (how the renderer
    # anti-aliases and pixel-snaps its glyphs; 1 = snap to pixels, 2 = to sub-pixels), right after its
    # definition, as Flash writes it. The field must not have one already.
    top = tree.getroot().find("tags")
    for text_id, grid_fit in csm_settings:
        tl = list(top)
        if any(t.get("type") == "CSMSettingsTag" and t.get("textID") == str(text_id) for t in tl):
            die(f"text field {text_id} already has CSMSettings")
        at = [i for i, t in enumerate(tl) if t.get("type") == "DefineEditTextTag" and t.get("characterID") == str(text_id)]
        if len(at) != 1:
            die(f"text field {text_id}: {len(at)} definitions, expected 1")
        top.insert(at[0] + 1, ET.fromstring(
            f'<item type="CSMSettingsTag" forceWriteAsLong="true" gridFit="{grid_fit}" reserved="0" reserved2="0" '
            f'sharpness="0.0" textID="{text_id}" thickness="0.0" useFlashType="1"/>'))
    added = {linkage: _add_label_sprite(tree.getroot(), font_name, linkage) for font_name, linkage in label_sprites}
    if tag_fn:
        tag_fn(tree.getroot())
    xml_out = tmp / (src.stem + ".named.xml")
    tree.write(xml_out, encoding="utf-8", xml_declaration=True)
    ffdec(cfg, "-xml2swf", str(xml_out), str(dst))
    # prove the names landed
    check = tmp / (src.stem + ".check.xml")
    ffdec(cfg, "-swf2xml", str(dst), str(check))
    croot = ET.parse(check).getroot()
    for sprite_id, depth, _char, new_name in instance_names:
        got = [p.get("name") for p in _sprite(croot, sprite_id).find("subTags").findall("item")
               if p.get("type", "").startswith("PlaceObject") and p.get("depth") == str(depth)]
        if got != ([] if new_name is None else [new_name]):
            die(f"sprite {sprite_id} depth {depth}: names after round trip {got}, expected [{new_name!r}]")
    for linkage, sprite_id in added.items():
        exp = [t for t in croot.iter("item") if t.get("type") == "ExportAssetsTag"
               and _names(t) == [linkage]]
        if len(exp) != 1 or [x.text for x in exp[0].find("tags")] != [str(sprite_id)]:
            die(f"export {linkage} -> {sprite_id} missing after round trip")
    for sprite_id, frame, depth, char_id, _old, new in frame_colors:
        got = _mults(_frame_placement(croot, sprite_id, frame, depth, char_id))
        if got != tuple(new):
            die(f"sprite {sprite_id} frame {frame} depth {depth}: colour after round trip {got}, expected {tuple(new)}")
    for sprite_id, frame, depth, char_id, _old, new in frame_matrices:
        got = _matrix(_frame_placement(croot, sprite_id, frame, depth, char_id))
        if any(abs(a - b) > 0.001 for a, b in zip(got, new)):
            die(f"sprite {sprite_id} frame {frame} depth {depth}: matrix after round trip {got}, expected {tuple(new)}")
    for sprite_id, frame, depth, char_id, _old, new in frame_offsets:
        m = _frame_placement(croot, sprite_id, frame, depth, char_id).find("matrix")
        if (int(m.get("translateX")), int(m.get("translateY"))) != tuple(new):
            die(f"sprite {sprite_id} frame {frame} depth {depth}: not at {tuple(new)} after round trip")
    for text_id, grid_fit in csm_settings:
        got = [t.get("gridFit") for t in croot.find("tags") if t.get("type") == "CSMSettingsTag"
               and t.get("textID") == str(text_id)]
        if got != [str(grid_fit)]:
            die(f"text field {text_id}: CSMSettings after round trip {got}, expected gridFit {grid_fit}")
    texts = "".join(t.get("initialText") or "" for t in croot.iter("item") if t.get("type") == "DefineEditTextTag")
    for old, new, _count in field_texts:
        if old in texts or new not in texts:
            die(f"field text {old!r} -> {new!r} did not land")


def patch_swf(cfg, src, out, pin_file, edits, must_have=None, must_not_have=None, **tag_edits):
    """edits: {script path relative to the export root (e.g. 'scripts/__Packages/X.as'): fn(text) -> text}
    tag_edits: edit_tags()'s keyword arguments, applied to the source before the scripts are imported.
    pin_file: None for a source this repo generates, whose anchors are its only pin."""
    if pin_file:
        pin_source(src, pin_file)
    with tempfile.TemporaryDirectory(prefix="qjo-swf-") as tmp:
        tmp = pathlib.Path(tmp)
        stock = tmp / "stock"
        export(cfg, src, stock)
        base = src
        if any(tag_edits.values()):
            base = tmp / ("named-" + src.name)
            edit_tags(cfg, src, base, tmp, **tag_edits)

        imp = tmp / "import"
        for rel, fn in edits.items():
            text = fn(read(stock / rel))
            dst = imp / rel
            dst.parent.mkdir(parents=True, exist_ok=True)
            write(dst, text)

        # import into a temporary file and replace `out` only once every check passes, so a failed run
        # never leaves a broken SWF where the build would ship it (it did, 2026-12-21)
        built = tmp / ("built-" + out.name)
        ffdec(cfg, "-importScript", str(base), str(built), str(imp / "scripts"))

        check = tmp / "check"
        export(cfg, built, check)
        for rel, needles in (must_have or {}).items():
            t = read(check / rel)
            for n in needles:
                if n not in t:
                    die(f"{rel}: '{n}' missing after import")
        for rel, needles in (must_not_have or {}).items():
            t = read(check / rel)
            for n in needles:
                if n in t:
                    die(f"{rel}: '{n}' still present after import")

        before = {p.relative_to(stock).as_posix() for p in stock.rglob("*.as")}
        after = {p.relative_to(check).as_posix() for p in check.rglob("*.as")}
        if before != after:
            die(f"script set changed: +{sorted(after - before)} -{sorted(before - after)}")
        changed = sorted(r for r in before if _code(stock / r) != _code(check / r))
        if changed != sorted(edits):
            die(f"changed scripts {changed}, expected exactly {sorted(edits)}")
        if built.read_bytes()[:3] != src.read_bytes()[:3]:
            die(f"{out.name}: compression changed ({built.read_bytes()[:3]} vs {src.read_bytes()[:3]})")
        out.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(built, out)

    print(f"OK  {out.relative_to(REPO)}  ({out.stat().st_size} bytes); changed: {', '.join(changed)}")
