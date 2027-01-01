"""Find dialogue infos that name a previous info stored after them (the Creation Kit: "Could not find previous info").

    py .claude/skills/ck-check/scripts/info-order.py [<mod folder under src> ...]      # default: every mod

Spriggit writes a topic's infos in file-name order, so PreviousDialog must name an info that sorts earlier.
Only links inside one topic folder are judged. Exit code 1 when something is found.
"""
import pathlib
import re
import sys

sys.stdout.reconfigure(encoding='utf-8')
src = pathlib.Path(__file__).resolve().parents[4] / 'src'
mods = [src / m for m in sys.argv[1:]] or sorted(p for p in src.iterdir() if p.is_dir())
topics = bad = 0
for mod in mods:
    if not mod.is_dir():
        sys.exit(f'no such mod folder: {mod}')
    for folder in sorted(mod.glob('*ESP/DialogTopics/*/Responses')):
        topics += 1
        place, prev = {}, {}
        for n, f in enumerate(sorted(folder.glob('*.yaml'), key=lambda p: p.name.lower())):
            text = f.read_text(encoding='utf-8-sig')
            key = re.search(r'^FormKey: (.+?)\r?$', text, re.M).group(1)
            m = re.search(r'^PreviousDialog: (.+?)\r?$', text, re.M)
            place[key], prev[key] = n, m.group(1) if m else 'Null'
        for key, before in prev.items():
            if before in place and place[before] >= place[key]:
                bad += 1
                print(f'{mod.name}: {folder.parent.name.split(" - ")[0]}: {key[:6]} names {before[:6]}, which is stored after it')
print(f'{topics} topics, {bad} out of order')
sys.exit(1 if bad else 0)
