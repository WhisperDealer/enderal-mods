"""Tie the committed DLL to the C++ source it was built from.

CI cannot build the SKSE plugin, so SKSE/Plugins/DragonbornsBestiary.dll is committed, like a
.pex. That makes a stale DLL possible: a change to cpp/src that was never rebuilt. This script
records (--record, run by cpp/build.cmd after a successful build) or checks (default) a hash of
every input that affects the DLL, next to the DLL's own SHA-256, in dll-provenance.json.

Run:  py -I src/Bestiary/tools/03-dll-provenance.py           (check; exit 1 if stale)
      py -I src/Bestiary/tools/03-dll-provenance.py --record  (after a build)
"""
import hashlib
import json
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent
MOD = HERE.parent
CPP = MOD / "cpp"
DLL = MOD / "SKSE" / "Plugins" / "DragonbornsBestiary.dll"
RECORD = HERE / "dll-provenance.json"


def source_hash():
    files = sorted(p for p in (CPP / "src").rglob("*") if p.is_file())
    files += [CPP / n for n in ("CMakeLists.txt", "CMakePresets.json")]
    files += sorted((CPP / "cmake").glob("*"))
    h = hashlib.sha256()
    for p in files:
        h.update(p.relative_to(CPP).as_posix().encode() + b"\0")
        h.update(p.read_bytes().replace(b"\r\n", b"\n") + b"\0")  # line-ending neutral (git autocrlf)
    return h.hexdigest()


def main():
    if not DLL.is_file():
        sys.exit(f"ERROR: {DLL} is missing; run cpp/build.cmd")
    now = {"source": source_hash(), "dll": hashlib.sha256(DLL.read_bytes()).hexdigest()}
    if "--record" in sys.argv:
        RECORD.write_text(json.dumps(now, indent=2) + "\n", encoding="utf-8")
        print(f"recorded {RECORD.name}")
        return
    was = json.loads(RECORD.read_text(encoding="utf-8")) if RECORD.is_file() else {}
    if was != now:
        sys.exit("ERROR: the DLL does not match cpp/ (source or DLL changed since the last "
                 "build); run cpp/build.cmd")
    print("DLL matches its source")


if __name__ == "__main__":
    main()
