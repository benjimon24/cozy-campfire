"""Waterline stones for Riverbend: bank slabs, loose boulders, low rocks and lily pads.

Runs inside village.py. Models use the lawn as y = 0. The water lies at SEA.
Reference: references/drafts/village/01-riverbend-village.png and references/concepts/world/terrace-study.png.
"""
SEA = -.61
BOULDER, FOAM = 23, 24
GRANITE = ["88838c", "918678", "7b7984", "968b84"]


def gauge(planes, p, power=13.):
    """Below 1 inside the stone. A high power keeps flat faces with rounded edges."""
    return sum(max(0., p.dot(n) / h) ** power for n, h in planes) ** (1 / power)


def rock(k, at, size, color, sides=7, slab=False, foam=True):
    """Rounded stone cut by a few random planes. Size is half width, top, half depth."""
    at = V(at)
    wide, top, deep = size
    # The stone runs down past the sea bed, so it can stand on land or in water.
    base = SEA - .75
    middle = base + (top - base) * .45
    planes = []
    turn = k.jig(.5)
    for i in range(sides):
        a = turn + math.tau * i / sides + k.jig(.22)
        n = V((math.cos(a), k.rng.uniform(.02, .16) if slab else k.rng.uniform(.08, .24), math.sin(a))).normalized()
        h = 1 / math.sqrt((n.x / wide) ** 2 + (n.z / deep) ** 2 + 1e-6)
        planes.append((n, h * k.rng.uniform(.86, 1.02)))
        if i % 2 == 0:
            m = V((math.cos(a + .3), k.rng.uniform(.75, 1.15), math.sin(a + .3))).normalized()
            planes.append((m, (h * .74 + (top - middle) * .74) * k.rng.uniform(.88, 1.)))
    planes.append((V((k.jig(.16), 1, k.jig(.12) + .05)).normalized(), top - middle))
    planes.append((-UP, middle - base))
    heart = V((0, middle, 0))
    around, up = 30, 20
    phase = k.rng.random() * 9
    rows = []
    for j in range(up + 1):
        t = -math.pi / 2 + math.pi * j / up
        row = []
        for i in range(around):
            a = math.tau * i / around
            d = V((math.cos(t) * math.cos(a), math.sin(t), math.cos(t) * math.sin(a)))
            r = 1 / gauge(planes, d)
            r *= 1 + .02 * math.sin(d.x * 17 + d.y * 13 + phase) * math.sin(d.z * 15 - phase) + .014 * math.sin(d.x * 7 + phase) + .012 * math.sin(d.y * 9 - phase) + .01 * math.sin(d.z * 11 + phase * 2)
            row.append(at + heart + d * r)
        rows.append(row)

    def shade(p):
        # Neighbouring slabs and the water keep the sides and foot in shadow.
        q = p - at
        side = min(1, abs(q.x) / wide)
        low = max(0, min(1, (top - q.y) / (top - SEA)))
        v = 1 - (.62 * side ** 4 if slab else .12 * side ** 4) - (.10 if slab else .16) * low
        return (v, v, v, 1)
    k.grid(rows, color, BOULDER, True, False, shade)
    if foam:
        inner, ring = [], []
        for i in range(around + 1):
            a = math.tau * i / around
            d = V((math.cos(a), 0, math.sin(a)))
            lo, hi = 0., 3.
            for _ in range(24):
                r = (lo + hi) / 2
                if gauge(planes, d * r + V((0, SEA - middle, 0))) < 1:
                    lo = r
                else:
                    hi = r
            inner.append((d, lo))
        for step in range(6):
            e = step / 5
            ring.append([at + V((0, SEA + .022, 0)) + d * (r * .97 + e * .46) for d, r in inner])
        foot = at
        # Red runs from 0 at the stone to 1 at the outer ripple.
        reach = [r for _, r in inner]

        def edge(p):
            q = p - foot
            a = math.atan2(q.z, q.x) % math.tau
            i = min(around - 1, int(a / math.tau * around + .5) % around)
            e = max(0, min(1, (math.hypot(q.x, q.z) - reach[i] * .97) / .46))
            v = e ** (1 / 2.2)
            return (v, v, v, 1)
        for f in k.grid(ring, "ffffff", FOAM, False, False, edge):
            if f.normal.y < 0:
                f.normal_flip()


def bank_stone(seed, wide, top, deep, color):
    k = Kit("BankStone", seed)
    rock(k, (0, 0, -deep * .62), (wide, top, deep), color, 7, True)
    return k


def bank_a(): return bank_stone(201, .70, .04, .64, GRANITE[0])
def bank_b(): return bank_stone(202, .50, -.22, .58, GRANITE[1])
def bank_c(): return bank_stone(203, .84, -.07, .66, GRANITE[2])
def bank_d(): return bank_stone(204, .46, .17, .56, GRANITE[3])


def boulder():
    """Large rounded rock with a smaller one leaning on it."""
    k = Kit("Boulder", 211)
    rock(k, (-.12, 0, 0), (.94, .20, .74), GRANITE[0])
    rock(k, (.88, 0, .3), (.46, -.24, .40), GRANITE[1], 6)
    return k


def tall_boulder():
    k = Kit("TallBoulder", 212)
    rock(k, (0, 0, 0), (.84, .34, .68), GRANITE[2], 7)
    return k


def river_rocks():
    """Three low stones that only just clear the water."""
    k = Kit("RiverRocks", 213)
    rock(k, (-.4, 0, .02), (.46, -.30, .38), GRANITE[0])
    rock(k, (.36, 0, .16), (.31, -.33, .27), GRANITE[3], 6)
    rock(k, (.2, 0, -.42), (.24, -.38, .22), GRANITE[1], 6)
    return k


def lily_pads():
    """Three notched pads and one open flower."""
    k = Kit("LilyPads", 214)
    for x, z, r, color, turn in ((-.36, .06, .34, "8fae3c", .4), (.3, .2, .28, "9dba45", 2.6), (.16, -.38, .23, "83a338", 4.4)):
        rows, normals = [], []
        for t in (.02, .35, .7, .9, 1.):
            row = []
            for i in range(29):
                a = turn + .22 + (math.tau - .44) * i / 28
                lift = .012 + .03 * t ** 6 + .006 * math.sin(a * 7) * t
                row.append(V((x + math.cos(a) * r * t, SEA + .03 + lift, z + math.sin(a) * r * t)))
            rows.append(row)
            normals.append([UP] * 29)
        k.slab(rows, normals, .022, color, FELT)
        for i in range(7):
            a = turn + .5 + (math.tau - 1.) * i / 6
            k.tube([V((x + math.cos(a) * r * t, SEA + .047 + .03 * t ** 6, z + math.sin(a) * r * t)) for t in (.06, .4, .8)], .005, "a6bb55", FELT, 4)
    o = V((-.42, SEA + .06, -.02))
    for ring, (n, size, high) in enumerate(((8, .15, .35), (7, .12, .9), (5, .08, 1.8))):
        for i in range(n):
            a = math.tau * i / n + ring * .4
            k.leaf(o, V((math.cos(a), high, math.sin(a))), size, ["f2b3c4", "f7cbd6", "fbdfe4"][ring], UP, .5)
    k.ball(o + UP * .045, .032, "f3c04a", FELT)
    return k
