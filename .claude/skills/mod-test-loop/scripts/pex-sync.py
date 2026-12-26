"""Copy freshly compiled .pex files over the kept ones, only where the code really differs.

  py -I pex-sync.py <fresh dir> <kept dir>

The Papyrus compiler stamps each .pex with the time and shuffles its name table and function order,
so a recompile of unchanged source never gives the same bytes. This parses both files and compares
them with names resolved, order ignored and the stamps left out. Line numbers do count: they show
up in Papyrus stack traces. Files that are written get a neutral user and PC name in place of the
real ones, which the compiler puts in the header.
"""
import os, struct, sys

NEUTRAL = b'enderal-mods'
# arguments per opcode, 0x00 nop to 0x23 array_rfindelement; the three calls also take a counted list
ARGS = [0] + [3] * 9 + [2] * 5 + [3] * 5 + [1, 2, 2, 3, 2, 3, 1, 3, 3, 3, 2, 2, 3, 3, 4, 4]
CALLS = (23, 24, 25)


class Reader:
    def __init__(self, data):
        self.b, self.o, self.names = data, 0, []

    def num(self, fmt):
        v = struct.unpack_from('>' + fmt, self.b, self.o)[0]
        self.o += struct.calcsize('>' + fmt)
        return v

    def text(self):
        n = self.num('H')
        s = self.b[self.o:self.o + n]
        self.o += n
        return s

    def name(self):
        return self.names[self.num('H')]

    def many(self, read):
        return [read() for _ in range(self.num('H'))]

    def value(self):
        t = self.num('B')
        if t == 0:
            return (t,)
        # floats are kept as raw bits, so NaN and -0.0 compare exactly
        return (t, {1: self.name, 2: self.name, 3: lambda: self.num('i'),
                    4: lambda: self.num('I'), 5: lambda: self.num('B')}[t]())

    def instruction(self):
        op = self.num('B')
        args = [self.value() for _ in range(ARGS[op])]
        if op in CALLS:
            count = self.value()
            assert count[0] == 3, 'call without an argument count'
            args += [count] + [self.value() for _ in range(count[1])]
        return op, args

    def pair(self):
        return self.name(), self.name()

    def function(self):
        return (self.name(), self.name(), self.num('I'), self.num('B'),
                self.many(self.pair), sorted(self.many(self.pair)), self.many(self.instruction))

    def variable(self):
        return self.name(), self.name(), self.num('I'), self.value()

    def prop(self):
        head = (self.name(), self.name(), self.name(), self.num('I'), self.num('B'))
        if head[4] & 4:
            return head, self.name()
        return (head, self.function() if head[4] & 1 else None,
                self.function() if head[4] & 2 else None)

    def state(self):
        return self.name(), by_name(self.many(lambda: (self.name(), self.function())))

    def object(self):
        name, _size = self.name(), self.num('I')
        return (name, self.name(), self.name(), self.num('I'), self.name(),
                by_name(self.many(self.variable)), sorted(self.many(self.prop), key=lambda p: p[0][0]),
                by_name(self.many(self.state)))

    def debug_function(self):
        return self.name(), self.name(), self.name(), self.num('B'), self.many(lambda: self.num('H'))


def by_name(items):
    return sorted(items, key=lambda i: i[0])


def header(r):
    """(bytes before the compile time, compile time, source name), leaving r after the header"""
    start = r.b[:8]
    assert start[:4] == b'\xfa\x57\xc0\xde', 'not a Skyrim .pex'
    r.o = 8
    time = r.num('Q')
    source = r.text()
    r.text(), r.text()
    return start, time, source


def meaning(data):
    r = Reader(data)
    start, _time, source = header(r)
    r.names = r.many(r.text)
    debug = None
    if r.num('B'):
        r.num('Q')                      # the source file's modified time
        debug = sorted(r.many(r.debug_function))
    flags = sorted(r.many(lambda: (r.name(), r.num('B'))))
    objects = by_name(r.many(r.object))
    assert r.o == len(data), 'bytes left over: the parser and the file disagree'
    return start, os.path.basename(source.replace(b'\\', b'/')), debug, flags, objects


def scrub(data):
    r = Reader(data)
    start, time, source = header(r)
    text = lambda s: struct.pack('>H', len(s)) + s
    return start + struct.pack('>Q', time) + text(source) + text(NEUTRAL) * 2 + data[r.o:]


def main(fresh, kept):
    # parse everything before writing anything
    todo, same = [], 0
    names = sorted(n for n in os.listdir(fresh) if n.lower().endswith('.pex'))
    for n in names:
        with open(os.path.join(fresh, n), 'rb') as f:
            data = scrub(f.read())
        new, target = meaning(data), os.path.join(kept, n)
        if not os.path.exists(target):
            todo.append(('new', n, data))
            continue
        with open(target, 'rb') as f:
            old = meaning(f.read())
        if old == new:
            same += 1
        else:
            todo.append(('updated', n, data))
    for what, n, data in todo:
        with open(os.path.join(kept, n), 'wb') as f:
            f.write(data)
        print(f'  {what}: {n}')
    print(f'{len(todo)} written, {same} unchanged and left alone')
    have = {n.lower() for n in names}
    for n in sorted(os.listdir(kept)):
        if n.lower().endswith('.pex') and n.lower() not in have:
            print(f'  WARNING: {n} has no source in this mod')


if __name__ == '__main__':
    main(*sys.argv[1:3])
