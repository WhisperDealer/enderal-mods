"""Tie the committed DLL to the C++ source it was built from.

CI cannot build the SKSE plugin, so SKSE/Plugins/QuestJournalOverhaul.dll is committed, like a
.pex. That makes a stale DLL possible: a change to cpp/src that was never rebuilt. This script
records (--record, run by cpp/build.cmd after a successful build) or checks (default) a hash of
every input that affects the DLL, next to the DLL's own SHA-256, in dll-provenance.json.

Run:  py -I src/QuestJournalOverhaul/tools/04-dll-provenance.py           (check; exit 1 if stale)
      py -I src/QuestJournalOverhaul/tools/04-dll-provenance.py --record  (after a build)
"""
import hashlib
import json
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from swfpatch import HERE, MOD, die  # noqa: E402

CPP = MOD / "cpp"
DLL = MOD / "SKSE" / "Plugins" / "QuestJournalOverhaul.dll"
RECORD = HERE / "dll-provenance.json"


def inputs():
    files = sorted(p for p in (CPP / "src").rglob("*") if p.is_file())
    files += [CPP / n for n in ("CMakeLists.txt", "CMakePresets.json")]
    files += sorted((CPP / "cmake").glob("*"))
    return files


def source_hash():
    h = hashlib.sha256()
    for p in inputs():
        h.update(p.relative_to(CPP).as_posix().encode() + b"\0")
        h.update(p.read_bytes().replace(b"\r\n", b"\n") + b"\0")  # line-ending neutral (git autocrlf)
    return h.hexdigest()


def main():
    if not DLL.is_file():
        die(f"no DLL at {DLL}; run cpp/build.cmd")
    now = {"source": source_hash(), "dll": hashlib.sha256(DLL.read_bytes()).hexdigest()}
    if "--record" in sys.argv:
        RECORD.write_text(json.dumps(now, indent=2) + "\n", encoding="utf-8")
        print(f"recorded {RECORD.name}: source {now['source'][:12]}  dll {now['dll'][:12]}")
        return
    if not RECORD.exists():
        die(f"{RECORD.name} missing; rebuild with cpp/build.cmd")
    rec = json.loads(RECORD.read_text(encoding="utf-8"))
    if rec["source"] != now["source"]:
        die("cpp/ source changed since the DLL was built: run cpp/build.cmd and commit the DLL")
    if rec["dll"] != now["dll"]:
        die("the DLL is not the one built from this source: run cpp/build.cmd")
    print("OK  DLL matches its source")


if __name__ == "__main__":
    main()
