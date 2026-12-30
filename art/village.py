"""Build Riverbend's town hall, peach stall, square furniture, shops, homes, shore stones and street furniture. Run from the project root:

blender -b --factory-startup --python-exit-code 1 -P art/village.py

This replaces art/Village.blend and its models. Export hand edits with art/export.py instead.
Reference: references/drafts/village/02-town-hall-square.png, 03-market-and-shops.png and 04-lantern-lane.png.
"""
import bpy, math, sys
from pathlib import Path
from mathutils import Vector as V, Matrix
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from village_kit import *

GREENS = ["527448", "5c7f4f", "4b6b43", "668956"]
RIM = ["86a26e", "91ab76", "7c9866"]
VEIN = "7a965c"
OAK = ["7d4e2d", "885634", "734526"]
HONEY = ["b9804c", "c48d58", "ae7543"]
PLASTER = "f6d9b2"
ROCK = ["bda69a", "ae9b98", "c9ae98", "b1a0a4", "d0b7a2"]
CORAL = ["d2553d", "cb4d37", "d95e45"]
GOLD = "e0a63c"
IRON = "231f24"
FERN = ["557f2c", "6b9636", "47702a", "7da544"]
VIOLET = ["a884dc", "b795e6", "9873cf"]
PINK = ["f0a5b4", "f6bcc4"]


# Plaster shares the plain finish. Kept named so its look can change in one place.
WALL = LIME
FLOOR = .72
# Straight part of the door, below its arch.
SPRING = 1.0


def town_hall():
    k = Kit("TownHall", 21)
    EAVE, RIDGE = 3.2, 5.62
    # Main walls and stone footing.
    k.box((0, 1.75, 0), (10.9, 3.3, 5.4), PLASTER, WALL, .12, None, 0, .0)
    k.box((0, 1.95, 2.6), (4.55, 3.0, 1.15), PLASTER, WALL, .06)
    for z, a, b in ((2.8, -5.6, -2.3), (2.8, 2.3, 5.6), (-2.8, -5.6, 5.6)):
        course(k, V((a, 0, z)), V((b, 0, z)), .58, ROCK)
    for x in (-5.55, 5.55):
        course(k, V((x, 0, -2.8)), V((x, 0, 2.8)), .58, ROCK)
    # Heavy frame.
    for x in (-5.3, 5.3):
        for z in (-2.62, 2.62):
            k.box((x, 1.9, z), (.5, 2.7, .5), k.pick(OAK), UPRIGHT, .05, None, 0, .018)
        k.box((x, 3.0, 2.86), (.46, .42, .34), HONEY[2], WOOD, .05, None, 0, .01)
    for z in (2.78, -2.78):
        k.box((-3.75, 3.02, z), (3.3, .26, .24), OAK[1], WOOD, .04, None, 0, .014)
        k.box((3.75, 3.02, z), (3.3, .26, .24), OAK[0], WOOD, .04, None, 0, .014)
        for s in (-1, 1):
            k.box((s * 3.75, .72, z), (3.2, .22, .2), OAK[2], WOOD, .04, None, 0, .012)
            k.box((s * 2.62, 1.85, z), (.42, 2.3, .2), k.pick(OAK), UPRIGHT, .04, None, 0, .014)
            k.beam((s * 5.05, 2.2, z), (s * 3.98, 2.9, z), .22, .16, OAK[1])
            k.beam((s * 2.8, 2.24, z), (s * 3.7, 2.9, z), .22, .16, OAK[0])
    for x in (-5.48, 5.48):
        for y, w in ((3.02, .26), (.72, .22)):
            k.beam((x, y, -2.5), (x, y, 2.5), w, .2, OAK[1], out=V((1, 0, 0)))
        for s in (-1, 1):
            k.beam((x, 2.1, s * 2.35), (x, 2.9, s * 1.3), .2, .15, OAK[0], out=V((1, 0, 0)))
        window(k, V((x + math.copysign(.02, x), 1.42, 0)), .4, .5, facing(math.copysign(math.pi / 2, x)))
    # Bowed roof over a rounded plan.
    roof = Roof(3.45, 6.05, .3, 3.3, RIDGE, EAVE - .02)
    deck = [[roof.at(a / 48, t) - V((0, .07, 0)) for a in range(48)] for t in [i / 12 for i in range(13)]]
    k.grid(deck, "3b5134", FELT, True, True)
    soffit = [[V((p.x * s, EAVE - .11 + h, p.z * s)) for p in deck[-1]] for s, h in ((.995, .08), (.985, -.02), (.9, -.02), (.89, .08))]
    k.grid(soffit, OAK[2], WOOD, True, True)
    rows = 6
    pitch = roof.length / (rows + .1)
    for row in range(rows):
        top = roof.length - pitch * (rows - row) - .1
        t_mid = (top + pitch) / roof.length
        around = roof.around(t_mid)
        count = max(6, round(around / .80))
        for i in range(count):
            a = (i + .5 * (row % 2) + .25) / count
            wide = around / count * .54 * k.rng.uniform(.95, 1.05)
            drop = pitch * 1.6 * k.rng.uniform(.96, 1.04)
            here = roof.at(a, min(1, t_mid))
            # The front gable covers this stretch of the main roof.
            if here.z > .6 and abs(here.x) < 2.55 and here.y < gable(here.x) + .22:
                continue
            place = roof.patch(a, top, wide, drop)
            k.shingle(place, .11, .13, k.pick(GREENS), FELT, VEIN if k.rng.random() < .22 else None)
    for i in range(9):
        x = -3.5 + i * 7 / 8
        k.box((x, RIDGE + .06, 0), (.84, .2, .62), k.pick(RIM), FELT, .09, spin(V((0, 0, 1)), k.jig(.04)), 0, .014)
    front_gable(k)
    for s in (-1, 1):
        dormer(k, V((s * 3.2, 3.36, 2.86)))
        chimney(k, V((s * 4.05, 3.9, -.75)), 3.05)
        window(k, V((s * 3.85, 1.35, 2.74)), .4, .52, None, True)
        vine(k, V((s * 2.62, .7, 2.94)), 2.2, .3)
        vine(k, V((s * 5.26, .7, 2.96)), 1.5, .26)
        lamp(k, V((s * 2.02, 2.5, 3.24)))
        urn(k, V((s * 2.78, 0, 3.86)))
        for i in range(4):
            x = s * (3.25 + i * .72)
            kind = i % 3
            k.bush((x, 0, 3.16 + k.jig(.08)), .42 + k.rng.random() * .12, 5, FERN, (VIOLET if s > 0 else PINK) if kind == 1 else None, .17)
    belfry(k)
    steps(k, FLOOR)
    return k


# Height of the clock face. It nests in the peak of the front gable.
DIAL = 4.35


def gable(x):
    return 5.42 - abs(x) * .88


class Roof:
    """Convex roof. a runs round the plan, t runs from ridge to eave by true length."""

    def __init__(self, l0, l1, d0, d1, top, low):
        self.span = (l0, l1, d0, d1, top, low)
        pts = [self.profile(i / 200) for i in range(201)]
        self.run = [0]
        for p, q in zip(pts, pts[1:]):
            self.run.append(self.run[-1] + math.hypot(q[1] - p[1], q[2] - p[2]))
        self.length = self.run[-1]

    def profile(self, h):
        l0, l1, d0, d1, top, low = self.span
        s = h ** .64
        return l0 + (l1 - l0) * s, d0 + (d1 - d0) * s, top + (low - top) * h

    def shape(self, t):
        want = t * self.length
        if want <= 0:
            return self.profile(0)
        if want >= self.length:
            # Continue past the eave, turning slightly outward.
            l, d, y = self.profile(1)
            extra = want - self.length
            return l + extra * .25, d + extra * .25, y - extra * .95
        i = next(i for i, r in enumerate(self.run) if r >= want)
        f = (want - self.run[i - 1]) / (self.run[i] - self.run[i - 1])
        return self.profile((i - 1 + f) / 200)

    def loop(self, t):
        l, d, y = self.shape(t)
        r = min(d * .92, .28 + 1.0 * max(0, t))
        n = 10
        ring = []
        for cx, cz, start in ((l - r, d - r, 0), (-l + r, d - r, 1), (-l + r, -d + r, 2), (l - r, -d + r, 3)):
            for i in range(n + 1):
                ang = math.pi / 2 * (start + i / n)
                ring.append(V((cx + r * math.cos(ang), y, cz + r * math.sin(ang))))
        run = [0]
        for p, q in zip(ring, ring[1:] + ring[:1]):
            run.append(run[-1] + (q - p).length)
        return ring, run

    def around(self, t):
        return self.loop(t)[1][-1]

    def at(self, a, t):
        ring, run = self.loop(t)
        want = (a % 1) * run[-1]
        for i in range(len(ring)):
            if run[i + 1] >= want:
                f = (want - run[i]) / max(1e-9, run[i + 1] - run[i])
                return ring[i].lerp(ring[(i + 1) % len(ring)], f)
        return ring[0].copy()

    def patch(self, a, top, wide, drop):
        # Straight across, curved down the slope.
        mid = self.at(a, max(0, top + drop * .5) / self.length)
        level = self.shape(max(0, top + drop * .5) / self.length)[1]
        side = (self.at(a + .004, (top + drop * .5) / self.length) - self.at(a - .004, (top + drop * .5) / self.length)).normalized()
        out = V((side.z, 0, -side.x)).normalized()
        if out.dot(V((mid.x, 0, mid.z))) < 0:
            out = -out
        cache = {}

        def place(u, v):
            key = round(v, 5)
            if key not in cache:
                # Straight down the slope. Following a would slide the tile sideways.
                l, d, y = self.shape((top + drop * v) / self.length)
                p = mid + out * (d - level)
                cache[key] = V((p.x, y, p.z))
            return cache[key] + side * u * wide
        place.out = V((mid.x * .2, 1.2, mid.z))
        return place


def course(k, a, b, high, colors):
    along = (b - a).normalized()
    turn = facing(math.atan2(-along.z, along.x))
    for row in range(2):
        x = -k.rng.random() * .25
        end = (b - a).length
        while x < end:
            w = k.rng.uniform(.42, .74)
            c = min(end, x + w)
            s = max(0, x)
            if c - s > .16:
                k.box(a + along * (s + c) * .5 + UP * (high * (row + .5) / 2), (c - s - .02, high / 2 - .015, .34 + k.jig(.03)), k.pick(colors), CARVED, .07, turn, 0, .012)
            x = c


def window(k, at, half, spring, turn=None, box=False):
    turn = turn or Matrix.Identity(3)
    k.arch_solid(at + turn @ V((0, 0, .03)), half, spring, .1, "3b2417", PLAIN, turn)
    panes(k, at + turn @ V((0, 0, .042)), half, spring, turn)
    k.box(at + turn @ V((0, (spring + half) * .5, .07)), (.085, spring + half, .08), OAK[1], UPRIGHT, .02, turn)
    k.box(at + turn @ V((0, spring * .86, .07)), (half * 2, .08, .08), OAK[1], WOOD, .02, turn)
    k.arch_frame(at + turn @ V((0, 0, .06)), half, spring, .17, .26, HONEY[2:] + OAK[1:2], 7, 1, None, turn)
    k.box(at + turn @ V((0, -.05, .1)), (half * 2 + .44, .13, .3), HONEY[0], WOOD, .03, turn, 0, .006)
    if box:
        flower_box(k, at + V((0, -.14, .3)), half * 2 + .3)


def panes(k, at, half, spring, turn):
    """Four lit panes, each set in a dark reveal."""
    bar, low, gap = .05, spring * .86, .04
    for s in (-1, 1):
        lower = [(bar + .015, gap + .02), (half - gap - .03, gap + .02), (half - gap - .03, low - .07), (bar + .015, low - .07)]
        r = half - gap - .035
        rise = low + .055
        upper = [(bar + .015, rise)] + [(math.cos(a) * r, spring + math.sin(a) * r) for a in [math.pi / 2 * i / 7 for i in range(8)] if math.cos(a) * r > bar + .02 and spring + math.sin(a) * r > rise]
        upper += [(bar + .015, spring + math.sqrt(r * r - (bar + .015) ** 2))]
        if upper[1][1] > rise + .02:
            upper.insert(1, (r, rise))
        for shape in (lower, upper):
            mid = sum((V((s * x, y, 0)) for x, y in shape), V((0, 0, 0))) / len(shape)
            rows = [[at + turn @ (mid + (V((s * x, y, 0)) - mid) * f + V((0, 0, z))) for x, y in shape] for f, z in ((1, 0), (.93, .008))]
            k.grid(rows, "c8791f", PANE, True, True)


def flower_box(k, at, wide):
    k.box(at + V((0, -.05, 0)), (wide, .22, .3), OAK[1], WOOD, .035, None, 0, .01)
    n = max(3, round(wide / .4))
    for i in range(n * 8):
        x = (k.rng.random() - .5) * wide * 1.02
        k.leaf(at + V((x, .03, .02 + k.jig(.08))), V((k.jig(.8), k.rng.uniform(-.1, .9), k.rng.uniform(.3, 1))), k.rng.uniform(.2, .32), k.pick(FERN))
    for i in range(n):
        x = ((i + .5) / n - .5) * wide * .95
        k.daisy(at + V((x, .2 + k.jig(.03), .2 + k.jig(.03))), .185, V((k.jig(.3), .5, 1)), "fff6e4")


def vine(k, foot, high, wide):
    p, n = V(foot), int(high * 15)
    for i in range(n):
        t = i / n
        c = p + V((math.sin(t * 6 + foot.x) * wide * .3 + k.jig(wide * .4), high * t, .02 + k.rng.random() * .05))
        k.leaf(c, V((k.jig(1), k.rng.uniform(-.7, .5), .25)), k.rng.uniform(.22, .33), k.pick(FERN), V((0, .2, 1)), .42)
        if i % 11 == 5:
            k.daisy(c + V((0, 0, .12)), .175, V((k.jig(.3), .1, 1)))


def lamp(k, at):
    g = 1.45
    k.tube([at + V((0, .6, -.12)), at + V((0, .72, .08)), at + V((0, .68, .26)), at + V((0, .5, .3))], .04, IRON, METAL, 7)
    c = at + V((0, -.04, .3))
    k.lathe(c, [(r * g, h * g) for r, h in ((.02, .36), (.05, .33), (.06, .27), (.25, .15), (.26, .12), (.0, .12))], IRON, METAL, 12)
    k.lathe(c, [(r * g, h * g) for r, h in ((.0, .13), (.145, .125), (.105, -.24), (.0, -.245))], "ffc65a", GLOW, 6)
    for i in range(6):
        d = V((math.cos(math.tau * i / 6), 0, math.sin(math.tau * i / 6)))
        k.tube([c + (d * .16 + UP * .13) * g, c + (d * .115 - UP * .24) * g], .022, IRON, METAL, 5)
    k.lathe(c, [(r * g, h * g) for r, h in ((.0, -.23), (.145, -.235), (.12, -.29), (.03, -.31), (.035, -.36), (.0, -.38))], IRON, METAL, 8)
    k.ball(c + UP * .38 * g, .055, IRON, METAL)


def urn(k, at):
    k.lathe(at, [(.0, 0), (.26, 0), (.27, .09), (.17, .15), (.16, .2), (.33, .36), (.43, .58), (.47, .62), (.47, .69), (.38, .7), (.36, .62), (0, .6)], "d8bfa4", LIME, 18)
    k.bush(at + UP * .6, .42, 0, FERN)
    for i in range(9):
        a = i * 2.4
        r = .4 * math.sqrt((i + .3) / 9)
        k.head(at + V((math.cos(a) * r * 1.15, 1.1 - r * .5, math.sin(a) * r * 1.15)), .21, VIOLET)


def front_gable(k):
    face = 3.18
    # Plaster triangle and its frame.
    k.grid([[V((-2.35, 3.2, z)), V((-.5, gable(.5) - .12, z)), V((.5, gable(.5) - .12, z)), V((2.35, 3.2, z))] for z in (face, face - 1.2)], PLASTER, WALL, True, True)
    for s in (-1, 1):
        k.beam((s * 2.42, gable(2.42) - .22, face + .1), (s * .45, gable(.45) - .22, face + .1), .27, .24, OAK[1])
        k.box((s * .95, 3.85, face + .05), (.2, .95, .16), OAK[2], UPRIGHT, .03, None, 0, .012)
        k.box((s * 2.03, 3.05, face + .12), (.48, .46, .42), HONEY[2], WOOD, .06, None, 0, .012)
        k.box((s * 2.08, 1.75, face + .0), (.34, 2.3, .2), OAK[0], UPRIGHT, .04, None, 0, .014)
        # Shingles run back to the main ridge.
        slope = V((s * 1, -.88, 0)).normalized()
        out = V((s * .88, 1, 0)).normalized()
        run = 2.72 / abs(slope.x)
        for row in range(5):
            for col in range(4):
                start = V((0, gable(0) + .02, 0)) + slope * (.62 + row * (run - .62) / 5)
                z = 2.92 - col * .74 - .37 * (row % 2)

                def place(u, v, start=start, z=z):
                    return start + slope * v * run / 5 * 1.7 + V((0, 0, z + u * .41))
                place.out = out
                k.shingle(place, .09, .09, k.pick(GREENS), FELT)
    eaves_edge(k, face)
    k.box((0, 3.25, face + .1), (4.2, .26, .24), OAK[0], WOOD, .04, None, 0, .014)
    clock(k, V((0, DIAL, face + .2)), .87)
    # Door.
    door = V((0, FLOOR, face))
    k.arch_solid(door + V((0, 0, .02)), 1.24, SPRING, .3, "4b2516", PLAIN)
    for i in range(8):
        x0, x1 = -1.2 + i * .3 + .009, -1.2 + (i + 1) * .3 - .009
        edge = [V((x0, .01, 0))] + [V((x0 + (x1 - x0) * j / 6, SPRING + math.sqrt(max(0, 1.215 ** 2 - (x0 + (x1 - x0) * j / 6) ** 2)), 0)) for j in range(7)] + [V((x1, .01, 0))]
        mid = sum(edge, V()) / len(edge)
        rows = [[door + mid + (p - mid) * s + V((0, 0, z)) for p in edge] for s, z in ((1, -.02), (1, .085), (.985, .1))]
        k.grid(rows, CORAL[i % 3], UPRIGHT, True, True)
    k.arch_frame(door + V((0, 0, .1)), 1.24, SPRING, .42, .36, HONEY, 8, 2, "d79a5e")
    for s in (-1, 1):
        k.sprig(door + V((s * .52, 1.14, .13)), .47, "d9a953", PLAIN, spin(V((0, 0, 1)), s * .5))
        k.ball(door + V((s * .2, .72, .11)), .15, GOLD, METAL, (.68, 1, .3), 12)
        k.ball(door + V((s * .2, .72, .19)), .075, GOLD, METAL, (1, 1, 1), 10)


def clock(k, at, m=1.):
    flat = spin(V((1, 0, 0)), math.pi / 2)
    k.lathe(at, [(0, -.1), (.74 * m, -.1), (.74 * m, .06), (0, .07)], "fbe6c2", PLAIN, 32, flat)
    k.hoop(at + V((0, 0, .05)), .82 * m, .135 * m, OAK[1], WOOD, flat, 10, 32)
    k.hoop(at + V((0, 0, .11)), .72 * m, .03 * m, OAK[2], WOOD, flat, 6, 32)
    for i in range(12):
        a = math.tau * i / 12
        long = (.15 if i % 3 == 0 else .1) * m
        k.box(at + V((math.sin(a) * .57 * m, math.cos(a) * .57 * m, .085)), (.075 if i % 3 == 0 else .04, long, .03), "6b3a1c", PLAIN, .012, spin(V((0, 0, 1)), -a))
    for a, length, w in ((math.tau * .115, .5, .06), (math.tau * -.02, .36, .075)):
        length *= m
        d = V((math.sin(a), math.cos(a), 0))
        k.box(at + d * length * .5 + V((0, 0, .12)), (w, length, .035), "6b3a1c", PLAIN, .015, spin(V((0, 0, 1)), -a))
    acorn(k, at + V((0, -.1, .17)), .13 * m, OAK[1], OAK[0], PLAIN)


def eaves_edge(k, face):
    """One line of padded tiles: up the slope, close round the clock, and down again.

    The straight runs meet the arc where it already leans at the roof's own angle,
    so there is no step between them.
    """
    slope = math.atan(.88)
    hub, reach = V((0, DIAL, 0)), .955
    turn = reach * slope
    total = turn + 2.86

    def at(s):
        side = 1 if s > 0 else -1
        a = min(abs(s), turn) / reach
        out = V((side * math.sin(a), math.cos(a), 0))
        along = V((side * math.cos(a), -math.sin(a), 0))
        return hub + out * reach + along * max(0, abs(s) - turn), out

    def tile(s0, s1, z, deep, color, thick=.115):
        rows = []
        n = 6
        for i in range(n + 1):
            t = i / n
            mid, out = at(s0 + (s1 - s0) * t)
            # Soft shoulders at each end leave a thin seam between tiles.
            plump = .80 if i in (0, n) else 1.
            ring = []
            for j in range(16):
                c, q = math.cos(math.tau * j / 16), math.sin(math.tau * j / 16)
                x = math.copysign(abs(c) ** .5, c) * deep * .5 * (plump + 1) * .5
                y = math.copysign(abs(q) ** .55, q) * thick * plump
                ring.append(mid + out * y + V((0, 0, z + x)))
            rows.append(ring)
        k.grid(rows, color, FELT, True, True)

    edges = [turn * f for f in (-1, -.36, .36, 1)]
    for a, b in zip(edges, edges[1:]):
        tile(a + .006, b - .006, face + .22, .46, k.pick(RIM))
    for side in (-1, 1):
        for i in range(5):
            a = turn + (total - turn) * i / 5
            b = turn + (total - turn) * (i + 1) / 5
            tile(side * (a + .006), side * (b - .006), face + .22, .46, k.pick(RIM))
    # The ridge behind keeps the same round back, tile by tile, to the bell tower.
    for row in range(3):
        for a, b in zip(edges, edges[1:]):
            tile(a * 1.04 + .006, b * 1.04 - .006, face - .33 - row * .62, .64, k.pick(GREENS), .085)


def acorn(k, at, r, nut, cap, finish):
    k.lathe(at, [(0, -1.15 * r), (.18 * r, -1.0 * r), (.72 * r, -.6 * r), (.95 * r, 0), (.95 * r, .25 * r), (0, .3 * r)], nut, finish, 16)
    k.lathe(at, [(0, .16 * r), (1.08 * r, .16 * r), (1.12 * r, .32 * r), (.85 * r, .75 * r), (.3 * r, .98 * r), (.13 * r, 1.05 * r), (.11 * r, 1.4 * r), (0, 1.42 * r)], cap, finish, 16)


def dormer(k, at):
    half, spring = .68, .72
    k.arch_solid(at, half, spring, 2.2, PLASTER, WALL)
    window(k, at + V((0, .36, .06)), .27, .36)
    flower_box(k, at + V((0, .2, .34)), 1.2)
    k.arch_frame(at + V((0, .1, .2)), half + .02, spring - .08, .11, .3, OAK[:2], 7, 1)
    # Tiled hood, flaring at the feet.
    n = 9
    for i in range(n):
        for depth in range(3):
            rows = []
            a, b = -.28 + i * (math.pi + .56) / n, -.28 + (i + .97) * (math.pi + .56) / n
            for j in range(4):
                t = a + (b - a) * j / 3
                low = max(0, -math.sin(t))
                d = V((-math.cos(t) * (1 + low * .35), math.sin(t) * (1 - low * .6), 0))
                c = at + V((0, spring + .02, .3 - depth * .62))
                r0, r1 = half + .11, half + .36 - depth * .02
                rows.append([c + d * r + V((0, 0, z)) for r, z in ((r0, 0), (r1 - .05, .02), (r1, -.06), (r1, -.55), (r1 - .06, -.64), (r0, -.62))])
            k.grid(rows, k.pick(RIM if depth == 0 else GREENS), FELT, True, True)
    k.box(at + V((0, spring + half + .1, .33)), (.17, .2, .14), HONEY[0], WOOD, .03)


def chimney(k, at, high):
    rows = 8
    for row in range(rows):
        y = at.y + (row + .5) * high / rows
        for face in range(4):
            turn = facing(math.pi / 2 * face)
            split = .5 + .12 * (1 if (row + face) % 2 else -1)
            for lo, hi in ((0, split), (split, 1)):
                w = (hi - lo) * .84
                k.box(V((at.x, y, at.z)) + turn @ V((-.42 + (lo + hi) * .42 + .06, 0, .4)), (w - .012, high / rows - .014, .26), k.pick(ROCK), CARVED, .06, turn, 0, .012)
    top = at.y + high
    k.box((at.x, top - .1, at.z), (.7, .2, .7), "5b5048", STONE, .05)
    for x in (-1, 1):
        for z in (-1, 1):
            k.box((at.x + x * .32, top + .13, at.z + z * .32), (.62, .3, .62), k.pick(ROCK), CARVED, .09, None, 0, .015)
    k.box((at.x, top + .33, at.z), (.62, .14, .62), ROCK[2], STONE, .06, None, 0, .012)


def belfry(k):
    c = V((0, 0, .95))
    k.box(c + UP * 5.2, (1.75, 1.1, 1.75), PLASTER, WALL, .05)
    for x in (-1, 1):
        for z in (-1, 1):
            k.box(c + V((x * .88, 5.75, z * .88)), (.25, 2.0, .25), k.pick(OAK), UPRIGHT, .035, None, 0, .01)
    for turn in [facing(math.pi / 2 * i) for i in range(4)]:
        k.box(c + UP * 5.76 + turn @ V((0, 0, .95)), (2.16, .2, .2), HONEY[2], WOOD, .04, turn, 0, .01)
        # Plaster around an arched opening.
        half, high = .5, .92
        inner = k.arch(half, .4, 10)
        outer = [V((-.78, 0, 0))] + [V((-.78 + 1.56 * i / 10, high, 0)) for i in range(11)] + [V((.78, 0, 0))]
        rows = [[c + UP * 5.84 + turn @ (p + V((0, 0, z))) for p in edge] for edge, z in ((inner, .92), (outer, .92), (outer, .78), (inner, .78), (inner, .92))]
        k.grid(rows, PLASTER, WALL)
        k.arch_frame(c + UP * 5.84 + turn @ V((0, 0, .9)), .42, .4, .09, .16, OAK[:2], 7, 1, None, turn)
    k.lathe(c + UP * 6.72, [(0, 0), (1.12, 0), (1.32, .03), (1.35, .1), (1.3, .17), (0, .18)], HONEY[2], WOOD, 28)
    # Dome of overlapping copper scales.
    base = c + UP * 6.88
    k.lathe(base, [(1.12 * math.cos(t), .74 * math.sin(t)) for t in [math.pi / 2 * i / 8 for i in range(9)]], "8a5038", FELT, 24)
    for row in range(4):
        n = (14, 12, 9, 6)[row]
        for i in range(n):
            a = math.tau * (i + .5 * (row % 2)) / n
            top, low = .30 + row * .31 + .16, -.02 + row * .31

            def place(u, v, a=a, top=top, low=low, n=n):
                t = min(math.pi / 2 - .02, top + (low - top) * v)
                b = a + u * math.pi / n * 1.08
                return base + V((1.13 * math.cos(t) * math.sin(b), .75 * math.sin(t), 1.13 * math.cos(t) * math.cos(b)))
            place.out = V((math.sin(a), .8, math.cos(a)))
            k.shingle(place, .035, .035, k.pick(["8b5743", "97614b", "7e4c3b"]), FELT)
    k.lathe(base + UP * .7, [(0, 0), (.26, 0), (.24, .07), (.12, .12), (0, .13)], GOLD, METAL, 16)
    acorn(k, base + UP * 1.12, .29, "e79a1e", "d98c18", BRASS)
    # Bell on its yoke.
    k.box(c + UP * 6.6, (1.5, .1, .12), OAK[2], WOOD, .02)
    k.lathe(c + UP * 5.98, [(0, 0), (.36, 0), (.38, .04), (.3, .12), (.24, .3), (.2, .44), (.1, .52), (.0, .54)], "e2921a", BRASS, 20)
    k.ball(c + UP * 5.96, .07, "8a5a1c", METAL)
    k.hoop(c + UP * 6.56, .05, .018, GOLD, METAL, spin(V((1, 0, 0)), math.pi / 2), 6, 12)


def steps(k, floor):
    count = 5
    for i in range(count):
        top = floor - i * floor / count
        front = 3.75 + i * .3
        x = -1.62
        while x < 1.6:
            w = k.rng.uniform(.6, .95)
            e = min(1.62, x + w)
            if 1.62 - e < .35:
                e = 1.62
            k.box(((x + e) / 2, top - .08, front - .3), (e - x - .012, .16, .66), k.pick(ROCK), CARVED, .04, None, 0, .008)
            x = e
        k.box((0, (top - .14) / 2, front - .35), (3.2, max(.02, top - .14), .5), "8f8480", STONE, .01)
    # Side walls slope with the stair and flare toward the square.
    for s in (-1, 1):
        n = 3
        for i in range(n):
            a, b = i / n, (i + .99) / n
            place = lambda t, y: V((s * (1.84 + .32 * t * t), y, 3.3 + 1.82 * t))
            high = lambda t: floor + .2 - (floor - .08) * max(0, t - .16) / .84
            low, up = (place(a, 0) + place(b, 0)) * .5, (high(a) + high(b)) * .5
            yaw = facing(math.atan2(place(b, 0).x - place(a, 0).x, place(b, 0).z - place(a, 0).z))
            k.box(low + UP * (up - .1) * .5, (.36, max(.08, up - .1), (place(b, 0) - place(a, 0)).length), k.pick(ROCK), CARVED, .05, yaw, 0, .01)
            k.beam(place(a, high(a) - .05), place(b, high(b) - .05), .17, .46, k.pick(ROCK), CARVED, .06, .01, V((1, 0, 0)))


for part in ("village_stall.py", "village_fountain.py", "village_square.py", "village_shops.py", "village_homes.py", "village_shore.py", "village_street.py", "village_bridge.py", "village_food.py"):
    exec(compile((HERE / part).read_text(), part, "exec"))

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name, build in (("townhall", town_hall), ("peach_stall", peach_stall), ("fountain", fountain), ("flower_cart", flower_cart), ("notice_board", notice_board), ("bakery", bakery), ("tailor", tailor), ("rabbit_home", rabbit_home), ("lavender_home", lavender_home), ("pip_home", pip_home), ("maple", maple), ("hilltop_home", hilltop_home), ("carrot_bed", carrot_bed), ("mailbox", mailbox), ("lavender_planter", lavender_planter), ("washing_line", washing_line), ("tea_set", tea_set), ("flower_barrel", flower_barrel), ("boulder", boulder), ("tall_boulder", tall_boulder), ("river_rocks", river_rocks), ("lily_pads", lily_pads), ("bank_a", bank_a), ("bank_b", bank_b), ("bank_c", bank_c), ("bank_d", bank_d), ("lamp_post", lamp_post), ("rope_rail", rope_rail), ("post_rail", post_rail), ("hydrangea_bed", hydrangea_bed), ("daisy_bed", daisy_bed), ("daisy_tub", daisy_tub), ("flower_pots", flower_pots), ("round_bush", round_bush), ("little_pine", little_pine), ("handcart", handcart), ("harvest_wagon", harvest_wagon), ("signpost", signpost), ("lane_sign", lane_sign), ("bunting", bunting), ("bridge", bridge), ("umbrella", umbrella), *PANTRY):
        group = bpy.data.collections.new(name)
        bpy.context.scene.collection.children.link(group)
        print("FACES", name, build().finish(group))
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE / "Village.blend"), compress=True)
    exec(compile((HERE / "village_export.py").read_text(), "village_export.py", "exec"))
    export_village(HERE.parent / "game/models/riverbend")
