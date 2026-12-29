r"""Vel'dun's end for our knotworks (Nithog, 2026-12-29): no upright bracket. On every piece of Vel'dun's the
cords arch up, then run down to a stepped edge cut on the slant, the uppermost reaching furthest right.

slanted(label, mask, top) takes a piece as knot.fitted() makes it and redraws only its right end:
  - HolyOrderQuest's knot already fans out like that before its bracket, so it loses the bracket and is
    eased right and down onto Vel'dun's line.
  - The others end in a three-cord plait. It is cut one crossing early and its cords drawn on as the fan:
    the rising cord passes under the upper one and becomes the top arc, the upper one runs down to the
    slanted bar, the lower one ends in a corner, and a fourth forks off the rising cord.
Everything left of the cut, the emblem included, keeps its pixels.

Coordinates: units of 2.5 twips in Vel'dun's movie; x is 968 at the piece's right edge, y is 181.5 at the
middle of our old bracket, which was 122.2 tall. The fan's corners are measured on Vel'dun's frame 20, the
shapes are drawn here.
"""
import numpy as np
from PIL import Image, ImageDraw

from swfpatch import die

EDGE, MIDDLE, BRACKET = 968.0, 181.5, 122.2
W, GAP, SS = 12.5, 5.0, 4     # cord width, the gap where one passes under another, supersampling
REACH = 19.0                  # how far past the old bracket the fan's tip lands
ACROSS, DROP = 1.0 + REACH, 7.0  # from Vel'dun's frame 20, as measured, to these units


def _v(*pts):
    return tuple((x + ACROSS - 1, y + DROP) for x, y in pts)


TOP, TOP_HOOK = _v((957, 177), (939, 194))
BAR = _v((879, 205), (922, 162))
LOW, LOW_HOOK = _v((894, 233), (917, 209))
LAST, LAST_HOOK = _v((849, 247), (866, 224))
APEX, = _v((862, 119))
UPPER, = _v((898, 183))

# A point on the rising cord, the upper cord and the lower cord, where each is taken over; then where the
# fourth cord forks off the rising one (x), and a point and heading it passes through, if it needs one to
# stay clear of the lower cord
PLAIT = {
    "EnderalQuest": ((775, 178), (795, 157), (799, 203), 700, (800, 227, 14)),
    "GoldenSickle": ((765, 178), (785, 157), (789, 203), 690, (800, 226, 14)),
    "Calia": ((787, 180), (812, 156), (818, 202), 700, None),
    "Jespar": ((735, 180), (755, 157), (754, 203), 655, (775, 223, 10)),
    "Bounty": ((777, 180), (798, 157), (801, 203), 692, (806, 226, 12)),
    "EnderalMiscQuest": ((785, 180), (806, 157), (810, 203), 690, (812, 226, 12)),
    "DustPit": ((783, 180), (804, 157), (808, 203), 695, (810, 226, 12)),
}


def curve(p, a, q, b, pull=0.4):
    """A cubic from p, heading a degrees (down is positive), to q, heading b."""
    p, q = np.array(p, float), np.array(q, float)
    n = np.hypot(*(q - p)) * pull
    c1 = p + n * np.array([np.cos(np.radians(a)), np.sin(np.radians(a))])
    c2 = q - n * np.array([np.cos(np.radians(b)), np.sin(np.radians(b))])
    t = np.linspace(0, 1, 60)[:, None]
    return (1 - t) ** 3 * p + 3 * (1 - t) ** 2 * t * c1 + 3 * (1 - t) * t * t * c2 + t ** 3 * q


class Canvas:
    def __init__(self, mask, top, bracket_px):
        self.u = bracket_px / BRACKET                    # mask pixels per unit
        self.h, self.w = mask.shape
        self.edge = EDGE
        self.y0 = top + bracket_px / 2 - MIDDLE * self.u  # the row of y = 0

    def grid(self):
        """x and y of every pixel's middle."""
        return (np.broadcast_to((np.arange(self.w) + 0.5 - self.w) / self.u + self.edge, (self.h, self.w)),
                np.broadcast_to(((np.arange(self.h) + 0.5 - self.y0) / self.u)[:, None], (self.h, self.w)))

    def px(self, pts):
        pts = np.asarray(pts, float)
        return np.stack([self.w - (self.edge - pts[:, 0]) * self.u, self.y0 + pts[:, 1] * self.u], 1)

    def stroke(self, pts, width=W, extend=0.0):
        """A cord along pts: square ends, mitred corners."""
        p = np.asarray(pts, float)
        p = p[np.r_[True, np.hypot(*np.diff(p, axis=0).T) > 1e-6]]
        d = np.diff(p, axis=0)
        d /= np.hypot(*d.T)[:, None]
        p[0] -= d[0] * extend
        p[-1] += d[-1] * extend
        n = np.stack([-d[:, 1], d[:, 0]], 1)
        m = np.r_[n[:1], n[:-1] + n[1:], n[-1:]]
        m /= np.hypot(*m.T)[:, None]
        m /= np.r_[1.0, (m[1:-1] * n[1:]).sum(1), 1.0][:, None]
        poly = self.px(np.r_[p + m * width / 2, (p - m * width / 2)[::-1]])
        im = Image.new("L", (self.w * SS, self.h * SS))
        ImageDraw.Draw(im).polygon([tuple(v) for v in poly * SS], fill=255)
        return np.asarray(im.resize((self.w, self.h), Image.BOX)) >= 128

    def halo(self, pts):
        return self.stroke(pts, W + 2 * GAP, GAP)


def blobs(mask):
    """4-connected components, as an int array."""
    lab = np.zeros(mask.shape, int)
    n = 0
    for r, c in zip(*np.where(mask)):
        if lab[r, c]:
            continue
        n += 1
        lab[r, c] = n
        todo = [(r, c)]
        while todo:
            y, x = todo.pop()
            for v, w in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                if 0 <= v < mask.shape[0] and 0 <= w < mask.shape[1] and mask[v, w] and not lab[v, w]:
                    lab[v, w] = n
                    todo.append((v, w))
    return lab


def at(cv, blob, x, near=None):
    """The cord's middle (units) and heading (degrees) at column x of one blob."""
    def mid(x):
        col = np.flatnonzero(blob[:, int(round(cv.px([(x, 0)])[0, 0]))])
        runs = np.split(col, np.flatnonzero(np.diff(col) > 1) + 1)
        mids = [((r[0] + r[-1] + 1) / 2 - cv.y0) / cv.u for r in runs if len(r)]
        if not mids:
            die(f"slant: no cord at x {x}")
        return min(mids, key=lambda y: abs(y - near)) if near is not None else mids[-1]
    return (x, mid(x)), float(np.degrees(np.arctan2(mid(x) - mid(x - 8), 8)))


def slanted(label, mask, top, bracket_px):
    """(mask, the row of the old bracket's top) with the new end; the right edge moves REACH further right."""
    pad, grow = round(0.15 * bracket_px), round(REACH * bracket_px / BRACKET)
    mask = np.pad(mask, ((pad, pad), (0, 0)))
    top += pad
    cv = Canvas(mask, top, bracket_px)
    lab = blobs(mask)
    bracket = lab == lab[:, -1].max()
    lab, mask, bracket = (np.pad(v, ((0, 0), (0, grow))) for v in (lab, mask, bracket))
    cv.w += grow
    cv.edge += REACH
    if label == "HolyOrderQuest":
        out = eased(cv, mask & ~bracket)
    elif label == "Rhalata":
        out = branches(cv, mask, lab)
    else:
        out = plait(cv, mask, lab, *PLAIT[label])
    rows = np.flatnonzero(out.any(axis=1))
    return out[rows[0]:rows[-1] + 1], top - rows[0]


def eased(cv, mask):
    """Slide the knot onto Vel'dun's line: nothing moves left of x 700, its tip lands on the fan's."""
    x = np.arange(cv.w) / cv.u + cv.edge - cv.w / cv.u
    tip = (np.flatnonzero(mask.any(axis=0))[-1] + 1) / cv.u + cv.edge - cv.w / cv.u
    row = np.flatnonzero(mask[:, np.flatnonzero(mask.any(axis=0))[-1]]).mean()
    dy = TOP[1] - (row - cv.y0) / cv.u
    s = np.linspace(700, tip, 400)
    t = (s - 700) / (tip - 700)
    ease = t * t * (2 - t)
    src = np.interp(x, s + (cv.edge - tip) * ease, s, right=cv.edge + 50)
    src[x < 700] = x[x < 700]
    down = dy * np.interp(src, s, ease)
    big = Image.fromarray(mask.astype(np.uint8) * 255).resize((cv.w * SS, cv.h * SS), Image.BICUBIC)
    big = np.asarray(big) >= 128
    r = np.arange(cv.h)[:, None] - down[None] * cv.u
    c = np.broadcast_to((src - cv.edge) * cv.u + cv.w, r.shape)
    ok = (r >= 0) & (r < cv.h - 1) & (c < cv.w - 1)
    out = np.zeros(mask.shape, bool)
    ri, ci = (np.clip((v + 0.5) * SS, 0, None).astype(int) for v in (r, c))
    out[ok] = big[ri[ok], np.clip(ci, 0, cv.w * SS - 1)[ok]]
    left = x < 700
    out[:, left] = mask[:, left]
    return out


def fan(cv, keep, start, rise, last):
    """Draw the cords and the bar over `keep`. start: the three taken-over cords' (point, heading)."""
    (r0, ra), (a0, aa), (l0, la) = start
    arc = np.r_[curve(r0, ra, APEX, 0), curve(APEX, 0, TOP, 43), [TOP_HOOK]]
    up = curve(a0, aa, UPPER, 34)
    low = np.r_[curve(l0, la, LOW, 48), [LOW_HOOK]]
    # the top arc shows only once it has passed under the upper cord
    x, y = cv.grid()
    above = y < np.interp(x, up[:, 0], up[:, 1], left=-1e9, right=1e9)
    low_h, bar_h, up_h = cv.halo(low), cv.halo(BAR), cv.halo(up)
    out = (keep & ~(rise & up_h & (x > a0[0]))) | (cv.stroke(arc) & above & ~up_h)
    out |= cv.stroke(up, extend=3) & ~bar_h
    out |= cv.stroke(BAR) & ~low_h & ~cv.halo(arc)
    out |= cv.stroke(last) & ~(low_h & (x > l0[0]))
    return out | cv.stroke(low, extend=3)


def plait(cv, mask, lab, rise, upper, lower, fork, via):
    def blob(p):
        c, r = np.round(cv.px([p])[0]).astype(int)
        if not lab[r, c]:
            die(f"slant: no cord at {p}")
        return lab == lab[r, c]
    R, A, L = blob(rise), blob(upper), blob(lower)
    x, _ = cv.grid()
    keep = R | (A & (x < upper[0])) | (L & (x < lower[0])) | (mask & ~R & ~A & ~L & (x < rise[0]))
    f0, fa = at(cv, R, fork)
    if via:
        last = np.r_[curve(f0, fa, via[:2], via[2]), curve(via[:2], via[2], LAST, 48), [LAST_HOOK]]
    else:
        last = np.r_[curve(f0, fa, LAST, 50), [LAST_HOOK]]
    return fan(cv, keep, (at(cv, R, *rise), at(cv, A, *upper), at(cv, L, *lower)), R, last)


def branches(cv, mask, lab):
    """Rhalata: branches run into the knot instead of cords. The upper one becomes the upper cord, the lower
    one the lower cord; the twigs that the fan now crosses go, the upper one tapered off instead of cut."""
    x, y = cv.grid()
    rise = mask & (y > 168.5) & (y < 200) & (x >= 780) & (x < 822)
    keep = mask & (x < np.where(y > 200, 790, 800))
    keep |= rise | (mask & (y < 132) & (x < 828))
    keep |= cv.stroke([(826, 119.2), (834, 118)], 5) | cv.stroke([(832, 118.4), (840, 115.5)], 2.5)
    start = ((806, 177), -28), ((800, 155.5), 21), ((790, 217), -8)
    return fan(cv, keep, start, rise, np.r_[curve((772, 218), 16, (815, 234), 18), curve((815, 234), 18, LAST, 46), [LAST_HOOK]])
