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


def replace_once(text, old, new, what):
    n = text.count(old)
    if n != 1:
        die(f"{what}: anchor matched {n} times, expected 1")
    return text.replace(old, new)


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


def patch_swf(cfg, src, out, pin_file, edits, must_have=None, must_not_have=None):
    """edits: {script path relative to the export root (e.g. 'scripts/__Packages/X.as'): fn(text) -> text}"""
    pin_source(src, pin_file)
    with tempfile.TemporaryDirectory(prefix="qjo-swf-") as tmp:
        tmp = pathlib.Path(tmp)
        stock = tmp / "stock"
        export(cfg, src, stock)

        imp = tmp / "import"
        for rel, fn in edits.items():
            text = fn(read(stock / rel))
            dst = imp / rel
            dst.parent.mkdir(parents=True, exist_ok=True)
            write(dst, text)

        out.parent.mkdir(parents=True, exist_ok=True)
        ffdec(cfg, "-importScript", str(src), str(out), str(imp / "scripts"))

        check = tmp / "check"
        export(cfg, out, check)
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

    if out.read_bytes()[:3] != src.read_bytes()[:3]:
        die(f"{out.name}: compression changed ({out.read_bytes()[:3]} vs {src.read_bytes()[:3]})")
    print(f"OK  {out.relative_to(REPO)}  ({out.stat().st_size} bytes); changed: {', '.join(changed)}")
