"""Read a Windows crash dump of SkyrimSE.exe: what failed, on which thread, and the calls behind it.

    py read-dump.py                       the newest dump in %LOCALAPPDATA%\\CrashDumps
    py read-dump.py <file.dmp> [--mine DragonbornsBestiary.dll] [--depth 0x1800]

Read-only. The call list is every address on the crashing thread's stack that points into a
module's code: newest first, with leftovers of finished calls among the real ones. A line marked
"misaligned" cannot be the return address of a correct call (see the skill).
"""
import argparse
import bisect
import datetime
import os
import pathlib
import struct
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[2] / 'skse-plugin' / 'scripts'))
import engine  # noqa: E402

REGISTERS = 'rax rcx rdx rbx rsp rbp rsi rdi r8 r9 r10 r11 r12 r13 r14 r15 rip'.split()
THREADS, MODULES, MEMORY, EXCEPTION, MEMORY64 = 3, 4, 5, 6, 9


class Dump:
    def __init__(self, path):
        self.raw = raw = pathlib.Path(path).read_bytes()
        if raw[:4] != b'MDMP':
            sys.exit(f'{path} is not a minidump')
        count, where = struct.unpack_from('<II', raw, 8)
        self.stream = {}
        for i in range(count):
            kind, _, at = struct.unpack_from('<III', raw, where + 12 * i)
            self.stream.setdefault(kind, at)
        if EXCEPTION not in self.stream:
            sys.exit(f'{path} holds no exception')
        self.modules = []
        at = self.stream[MODULES]
        for i in range(self.u32(at)):
            base, size, _, stamp, name = struct.unpack_from('<QIIII', raw, at + 4 + 108 * i)
            text = raw[name + 4:name + 4 + self.u32(name)].decode('utf-16le')
            self.modules.append((base, size, stamp, text))
        self.modules.sort()
        self.memory = []
        if MEMORY in self.stream:
            at = self.stream[MEMORY]
            self.memory += [struct.unpack_from('<QII', raw, at + 4 + 16 * i) for i in range(self.u32(at))]
        if MEMORY64 in self.stream:
            at = self.stream[MEMORY64]
            count, pos = struct.unpack_from('<QQ', raw, at)
            for i in range(count):
                start, size = struct.unpack_from('<QQ', raw, at + 16 + 16 * i)
                self.memory.append((start, size, pos))
                pos += size
        self.memory.sort()

    def u32(self, at):
        return struct.unpack_from('<I', self.raw, at)[0]

    def module(self, address):
        i = bisect.bisect(self.modules, (address, 1 << 62)) - 1
        if i >= 0 and address < self.modules[i][0] + self.modules[i][1]:
            return self.modules[i]

    def read(self, address, size):
        i = bisect.bisect(self.memory, (address, 1 << 62, 0)) - 1
        if i < 0 or address >= self.memory[i][0] + self.memory[i][1]:
            return b''
        start, length, pos = self.memory[i]
        return self.raw[pos + address - start:][:min(size, start + length - address)]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('dump', nargs='?')
    ap.add_argument('--mine', default='', help='a DLL to look for on every thread')
    ap.add_argument('--depth', type=lambda x: int(x, 0), default=0x1800)
    args = ap.parse_args()
    path = args.dump
    if not path:
        found = sorted((pathlib.Path(os.environ['LOCALAPPDATA']) / 'CrashDumps').glob('SkyrimSE.exe*.dmp'),
                       key=lambda p: p.stat().st_mtime)
        if not found:
            sys.exit('no SkyrimSE.exe dump in %LOCALAPPDATA%\\CrashDumps')
        path = found[-1]
    print(f'{path}\n   written {datetime.datetime.fromtimestamp(pathlib.Path(path).stat().st_mtime):%Y-%m-%d %H:%M:%S}')
    dump = Dump(path)
    game = next((m for m in dump.modules if m[3].lower().endswith('skyrimse.exe')), None)
    images = {}

    def image(m):
        """The module's file, if it is still the one that crashed."""
        if m[0] not in images:
            file = pathlib.Path(m[3])
            found = engine.Image(file) if file.exists() else None
            images[m[0]] = found if found and found.timestamp == m[2] else None
        return images[m[0]]

    if not game or not image(game):
        sys.exit('   the game file of this crash is gone or has been updated since')
    print(f'   game {image(game).version}, {game[3]}')
    lib = engine.library(image(game))

    def name(address):
        m = dump.module(address)
        if not m:
            return None
        short = m[3].rsplit('\\', 1)[-1]
        text = f'{short} + {address - m[0]:#x}'
        if game and m[0] == game[0]:
            i, k = lib.owner(address - m[0])
            text += f'   id {i} + {k:#x}'
        return text

    at = dump.stream[EXCEPTION]
    thread = dump.u32(at)
    code, _, _, address, params = struct.unpack_from('<IIQQI', dump.raw, at + 8)
    first, second = struct.unpack_from('<2Q', dump.raw, at + 40)
    context = struct.unpack_from('<II', dump.raw, at + 160)[1]
    reg = dict(zip(REGISTERS, struct.unpack_from('<17Q', dump.raw, context + 0x78)))
    print(f'\nexception {code:#x} on thread {thread} at {name(address) or hex(address)}')
    if code == 0xC0000005:
        kind = {0: 'reading', 1: 'writing', 8: 'running'}.get(first, first)
        print(f'   {kind} {second:#x}' + ('   (this address means a misaligned SSE access, or a non-canonical pointer)'
                                         if second == 0xFFFFFFFFFFFFFFFF else ''))
    m = dump.module(address)
    if m and image(m):
        line = engine.disasm(image(m), address - m[0], 0x10)[:1]
        print(f'   instruction: {line[0].partition(":")[2].strip() if line else "?"}')
    elif m:
        print(f'   {m[3]} has changed since the crash; its code is not shown')
    print('   ' + '  '.join(f'{k}={v:x}' for k, v in reg.items()))

    print('\ncalls on that stack, newest first:')
    stack = dump.read(reg['rsp'], args.depth)
    for k in range(0, len(stack) - 7, 8):
        value = struct.unpack_from('<Q', stack, k)[0]
        m = dump.module(value)
        if m and (not image(m) or image(m).runs(value - m[0])):
            text = name(value)
            print(f'   +{k:<6x}{"" if (reg["rsp"] + k) % 16 == 8 else "misaligned  "}{text}')

    if args.mine:
        print(f'\nthreads with {args.mine} on their stack:')
        at, hits = dump.stream[THREADS], 0
        for i in range(dump.u32(at)):
            one = at + 4 + 48 * i
            size, pos = struct.unpack_from('<II', dump.raw, one + 32)
            names = [name(struct.unpack_from('<Q', dump.raw, pos + k)[0]) for k in range(0, size - 7, 8)]
            mine = [n for n in names if n and args.mine.lower() in n.lower()]
            if mine:
                hits += 1
                print(f'   {dump.u32(one)}{" (THE CRASHING THREAD)" if dump.u32(one) == thread else ""}: {", ".join(x.split(" + ")[1] for x in mine[:8])}')
        if not hits:
            print('   none')


if __name__ == '__main__':
    main()
