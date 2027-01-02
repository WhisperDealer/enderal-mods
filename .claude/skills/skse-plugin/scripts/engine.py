"""Look inside the installed SkyrimSE.exe by Address Library id. Read-only.

    py engine.py where 38716              id -> offset in the exe
    py engine.py at 0x6d3f30              offset -> the id it falls in
    py engine.py callers 38874            which functions call this one
    py engine.py disasm 38716 0x200       its machine code (needs Visual Studio's dumpbin)

Ids are the AE ones: the second number in RELOCATION_ID(SE, AE). A script here is evidence about
the installed version only (1.7.104 when written).
"""
import bisect
import json
import pathlib
import re
import struct
import subprocess
import sys

REPO = pathlib.Path(__file__).resolve().parents[4]


def tools():
    return json.loads((REPO / '.claude/config/tools.json').read_text(encoding='utf-8-sig'))


class Image:
    """A PE file on disk, read by offset from its base."""
    def __init__(self, path):
        self.path, self.raw = pathlib.Path(path), pathlib.Path(path).read_bytes()
        pe = struct.unpack_from('<I', self.raw, 60)[0]
        self.timestamp = struct.unpack_from('<I', self.raw, pe + 8)[0]
        count = struct.unpack_from('<H', self.raw, pe + 6)[0]
        first = pe + 24 + struct.unpack_from('<H', self.raw, pe + 20)[0]
        self.base = struct.unpack_from('<Q', self.raw, pe + 48)[0]
        self.sections = [(self.raw[first + 40 * i:first + 40 * i + 8].rstrip(b'\0').decode('latin1'),
                          *struct.unpack_from('<4I', self.raw, first + 40 * i + 8)) for i in range(count)]
        self.code = [(s[2], s[2] + s[1]) for i, s in enumerate(self.sections)
                     if struct.unpack_from('<I', self.raw, first + 40 * i + 36)[0] & 0x20000000]
        mark = self.raw.find(b'\xbd\x04\xef\xfe')        # the version resource
        hi, lo = struct.unpack_from('<2I', self.raw, mark + 8) if mark > 0 else (0, 0)
        self.version = f'{hi >> 16}.{hi & 0xFFFF}.{lo >> 16}.{lo & 0xFFFF}'

    def runs(self, offset):
        return any(a <= offset < b for a, b in self.code)


class AddressLibrary:
    """versionlib-1-7-*.bin, format 5: a header of 96 bytes, then one 32-bit offset per id."""
    def __init__(self, path):
        raw = pathlib.Path(path).read_bytes()
        kind, *version = struct.unpack_from('<5i', raw, 0)
        if kind != 5:
            sys.exit(f'{path}: address library format {kind}; only format 5 (game 1.7) is read here')
        self.version = '.'.join(map(str, version))
        count = struct.unpack_from('<3i', raw, 84)[2]
        self.offset = dict((i, v) for i, v in enumerate(struct.unpack_from(f'<{count}I', raw, 96)) if v)
        self.order = sorted((v, i) for i, v in self.offset.items())

    def owner(self, offset):
        """(id, distance into it) of the last id at or before an offset."""
        k = bisect.bisect(self.order, (offset, 1 << 40)) - 1
        return (self.order[k][1], offset - self.order[k][0]) if k >= 0 else (None, offset)


def library(exe):
    """The library for exactly this game version: a list carries several side by side."""
    root = pathlib.Path(tools()['modlistRoot'])
    name = f"versionlib-{exe.version.replace('.', '-')}.bin"
    found = list((root / 'mods').glob(f'*/SKSE/Plugins/{name}'))
    if not found:
        sys.exit(f'no {name} in a mod of {root}; the game is {exe.version}')
    lib = AddressLibrary(found[0])
    if lib.version != exe.version:
        sys.exit(f'{found[0]} says it is for {lib.version}')
    return lib


def callers(exe, lib, target):
    """Direct calls and tail jumps only: a call through a vtable does not show."""
    out = []
    name, _, va, size, pos = next(s for s in exe.sections if s[0] == '.text')
    text = exe.raw[pos:pos + size]
    for m in re.finditer(rb'[\xe8\xe9]', text):
        k = m.start()
        if k + 5 <= len(text) and va + k + 5 + struct.unpack_from('<i', text, k + 1)[0] == target:
            out.append(va + k)
    return out


def dumpbin():
    where = r'C:\Program Files (x86)\Microsoft Visual Studio\Installer\vswhere.exe'
    vs = subprocess.run([where, '-latest', '-products', '*', '-property', 'installationPath'],
                        capture_output=True, text=True).stdout.strip()
    found = sorted(pathlib.Path(vs).glob('VC/Tools/MSVC/*/bin/Hostx64/x64/dumpbin.exe'))
    if not found:
        sys.exit('dumpbin.exe not found: it comes with the Visual Studio C++ tools')
    return str(found[-1])


def disasm(image, offset, size):
    lo = image.base + offset
    out = subprocess.run([dumpbin(), '/disasm:nobytes', f'/range:0x{lo:X},0x{lo + size:X}', str(image.path)],
                         capture_output=True, text=True, errors='replace').stdout
    return [line.strip() for line in out.splitlines() if re.match(r'\s+[0-9A-F]{16}:', line)]


def main():
    if len(sys.argv) < 3 or sys.argv[1] not in ('where', 'at', 'callers', 'disasm'):
        sys.exit(__doc__)
    what, value = sys.argv[1], int(sys.argv[2], 0)
    exe = Image(pathlib.Path(tools()['gameRoot']) / 'SkyrimSE.exe')
    lib = library(exe)
    print(f'Address Library {lib.version}, {exe.path}')
    if what == 'at':
        i, k = lib.owner(value)
        print(f'offset {value:#x} is id {i} + {k:#x}')
        return
    if value not in lib.offset:
        sys.exit(f'id {value} is not in this library: a plugin that uses it stops at load')
    offset = lib.offset[value]
    print(f'id {value} is at offset {offset:#x}')
    if what == 'callers':
        for c in callers(exe, lib, offset):
            i, k = lib.owner(c)
            print(f'   called from id {i} + {k:#x}  (offset {c:#x})')
    if what == 'disasm':
        for line in disasm(exe, offset, int(sys.argv[3], 0) if len(sys.argv) > 3 else 0x100):
            at, _, code = line.partition(':')
            m = re.search(r'(?:call|jmp)\s+([0-9A-F]{16})$', code)
            note = ''
            if m:
                i, k = lib.owner(int(m[1], 16) - exe.base)
                note = f'    ; id {i}' + (f' + {k:#x}' if k else '')
            print(f'{int(at, 16) - exe.base:#x}:{code}{note}')


if __name__ == '__main__':
    main()
