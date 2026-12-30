# Loaded by village.py. Peach stall from the market study, customer side at +Z.
OAKS = ["885634", "94603b", "7a4b2b"]
SOFT = ["b17a49", "bd8854", "a56e40"]
ROPE = "e3c087"
WICK = ["c48b48", "b67c3c", "d29c58"]


def lash(k, at, radius, turns=4):
    for i in range(turns):
        k.hoop(V(at) + V((k.jig(.004), (i - (turns - 1) / 2) * .05, k.jig(.004))), radius, .03, ROPE, FELT, spin(V((1, 0, 0)), k.jig(.06)), 7, 16)


def post(k, a, b, r, color):
    a, b = V(a), V(b)
    k.tube([a.lerp(b, i / 6) + V((k.jig(.006), 0, k.jig(.006))) for i in range(7)], lambda t: r * (1.06 - .12 * t), color, UPRIGHT, 12)


def rail(k, a, b, r, color, sag=0):
    a, b = V(a), V(b)
    k.tube([a.lerp(b, i / 10) - UP * sag * math.sin(math.pi * i / 10) for i in range(11)], r, color, WOOD, 12)
    d = (b - a).normalized()
    for p, s in ((a, -1), (b, 1)):
        q = UP.rotation_difference(d * s).to_matrix()
        k.lathe(p + d * s * .002, [(0, 0), (r * .92, 0), (r * .86, .014), (0, .016)], "dcab70", WOOD, 12, q)


def peach_stall():
    k = Kit("PeachStall", 7)
    # Frame.
    for x in (-1.3, 1.3):
        post(k, (x, 0, .62), (x, 2.7, .62), .115, OAKS[1])
        post(k, (x, 0, -.62), (x, 2.95, -.62), .105, OAKS[0])
        for p in ((x, 1.0, .62), (x, 2.48, .62), (x, 2.6, -.62)):
            lash(k, p, .12)
        rail(k, (x, 2.56, 1.0), (x, 3.06, -.3), .07, OAKS[2])
        rail(k, (x, 3.06, -.28), (x, 2.7, -.98), .07, OAKS[2])
        k.beam((x, 1.78, .64), (x * .56, 2.56, .68), .15, .13, OAKS[1])
        k.beam((x, 1.95, -.55), (x, 2.78, .1), .13, .12, OAKS[1], out=V((1, 0, 0)))
        rail(k, (x * 1.09, 1.62, .95), (x * 1.09, 1.7, -.85), .065, SOFT[0])
        lash(k, (x * 1.01, 1.64, .62), .125, 3)
    for y, z in ((2.6, .7), (3.06, -.3), (2.7, -.7)):
        rail(k, (-1.52, y, z), (1.52, y, z), .078, OAKS[0], .03)
    awning(k)
    cart(k)
    goods(k)
    ground(k)
    return k


DRAPE = [(-1.06, 2.70), (-.72, 2.92), (-.34, 3.18), (-.08, 3.13), (.28, 2.96), (.66, 2.80), (.98, 2.68), (1.08, 2.60)]


def awning(k):
    count, half_all = 5, 1.58
    wide = half_all * 2 / count
    for stripe in range(count):
        color = "ffe4c2" if stripe % 2 == 0 else "ea6d58"
        mid = -half_all + wide * (stripe + .5)
        rows = []
        steps = [i + f for i in range(len(DRAPE) - 1) for f in (0, .5)] + [len(DRAPE) - 1 + math.sin(math.pi / 2 * i / 11) * .985 for i in range(12)]
        for s in steps:
            i = min(int(s), len(DRAPE) - 2)
            hang = max(0, s - (len(DRAPE) - 1))
            z = DRAPE[i][0] + (DRAPE[i + 1][0] - DRAPE[i][0]) * min(1, s - i)
            y = DRAPE[i][1] + (DRAPE[i + 1][1] - DRAPE[i][1]) * min(1, s - i)
            y -= .4 * hang
            z += .03 * math.sin(hang * 2.6)
            round_t = min(1, max(0, (hang - .3) / .7))
            half = wide * .5 * max(.16, math.sqrt(max(0, 1 - round_t ** 2))) * .995
            row = []
            for j in range(9):
                u = j / 4 - 1
                x = mid + half * u
                sag = .055 * math.cos(x / half_all * math.pi / 2)
                ripple = .012 * math.sin(x * 9 + s * 1.3)
                row.append(V((x, y - sag + ripple + .02 * (1 - u * u), z + (.03 * (1 - u * u) if hang else 0))))
            rows.append(row)
        normals = []
        for i in range(len(rows)):
            normals.append([])
            for j in range(9):
                # The centre line gives a steady normal where the tip narrows.
                d = rows[min(i + 1, len(rows) - 1)][4] - rows[max(i - 1, 0)][4]
                n = V((1, 0, 0)).cross(d).normalized()
                normals[-1].append(-n if n.y + n.z < 0 else n)
        k.slab(rows, normals, .085, color, WOOL)
        k.fuzz(rows, normals, 240, color, WOOL, .04, .0028)
        # Rolled hem.
        rim = [rows[i][0] - normals[i][0] * .035 for i in range(len(rows))] + [rows[-1][j] - normals[-1][j] * .035 for j in range(1, 8)] + [rows[i][8] - normals[i][8] * .035 for i in range(len(rows) - 1, -1, -1)]
        k.tube(rim, .044, color, WOOL, 7)
        for p in rim[len(DRAPE):-len(DRAPE)]:
            for _ in range(2):
                way = V((k.jig(1), k.jig(1), k.jig(1))).normalized()
                q = p + way * .036
                k.tube([q, q + way * .009 + V((k.jig(.012), k.jig(.012), k.jig(.012))), q + way * .012 + V((k.jig(.022), k.jig(.022), k.jig(.022)))], .003, color, WOOL, 3, False)


def cart(k):
    k.box((0, .52, 0), (2.3, .5, 1.0), "4d2d19", WOOD, .02)
    for i in range(3):
        y = .33 + i * .185
        for z in (-.55, .55):
            k.box((0, y, z), (2.42, .172, .085), k.pick(OAKS), WOOD, .03, None, 0, .008)
        for x in (-1.2, 1.2):
            k.beam((x, y, -.5), (x, y, .5), .172, .085, k.pick(OAKS), WOOD, .03, .006, V((1, 0, 0)))
    for x in (-1.2, 1.2):
        for z in (-.56, .56):
            k.box((x, .46, z), (.16, .8, .16), OAKS[2], UPRIGHT, .035, None, 0, .01)
    for i in range(4):
        k.box((0, .84 + k.jig(.006), -.49 + i * .327), (2.72 + k.jig(.05), .16, .318), SOFT[i % 3], WOOD, .04, None, 0, .008)
    for x in (-.8, .92):
        for z in (-.74, .74):
            wheel(k, V((x, .44, z)), math.copysign(1, z))
        k.tube([(x, .44, -.74), (x, .44, .74)], .05, OAKS[2], WOOD, 8)


def wheel(k, at, face):
    flat = spin(V((1, 0, 0)), math.pi / 2)
    n = 8
    for i in range(n):
        rows = []
        for j in range(5):
            t = math.tau * (i + .004 + .992 * j / 4) / n
            d = V((math.cos(t), math.sin(t), 0))
            rows.append([at + d * r + V((0, 0, z)) for r, z in ((.31, -.05), (.33, -.07), (.42, -.07), (.44, -.05), (.44, .05), (.42, .07), (.33, .07), (.31, .05))])
        k.grid(rows, OAKS[i % 2], WOOD, True, True)
        t = math.tau * i / n
        d = V((math.cos(t), math.sin(t), 0))
        k.tube([at + d * .06, at + d * .33], lambda u: .042 - .008 * u, SOFT[1], WOOD, 8)
    k.lathe(at - V((0, 0, .1)), [(0, 0), (.1, 0), (.125, .05), (.125, .15), (.1, .2), (0, .2)], OAKS[1], WOOD, 14, flat)
    k.lathe(at + V((0, 0, face * .1)), [(0, -.03), (.055, -.03), (.05, .035), (0, .04)], "5d3a22", WOOD, 10, flat)


def peach(k, at, r, leafy=False):
    turn = facing(k.jig(1.1)) @ spin(V((1, 0, 0)), k.jig(.3)) @ spin(V((0, 0, 1)), k.jig(.35))
    lean = V((k.jig(.5), .75, .5)).normalized()
    rows, sides = [], 20
    for i in range(12):
        t = math.pi * (i + .02) / 11.04 - math.pi / 2
        row = []
        for j in range(sides):
            a = math.tau * j / sides
            near = math.atan2(math.sin(a), math.cos(a))
            crease = 1 - .13 * math.exp(-(near / .2) ** 2) * math.cos(t) ** .6
            dimple = 1 - .2 * max(0, math.sin(t)) ** 14
            row.append(V(at) + turn @ (V((math.cos(t) * math.sin(a), math.sin(t) * .95, math.cos(t) * math.cos(a))) * r * crease * dimple))
        rows.append(row)
    low, high = V((1.0, .55, .16)), V((.95, .15, .09))

    def tint(co, at=V(at)):
        d = (co - at).normalized().dot(lean)
        f = min(1, max(0, (d - .1) / .95))
        f = f * f * (3 - 2 * f)
        # Colour layers hold sRGB values.
        return [max(0, c) ** (1 / 2.2) for c in low.lerp(high, f)] + [1]
    k.grid(rows, "ffffff", FRUIT, True, True, tint)
    if leafy:
        top = V(at) + turn @ V((0, r * .8, 0))
        k.tube([top, top + V((.01, .07, 0))], .014, "6d3d1f", WOOD, 6)
        a = k.rng.random() * 6
        k.leaf(top + UP * .03, V((math.cos(a), .3, .6)), r * 1.5, FERN[0], UP, .34)
        k.leaf(top + UP * .03, V((-math.cos(a), .25, .5)), r * 1.25, FERN[1], UP, .34)


def crate(k, at, size, slats=2):
    at = V(at)
    x, y, z = size
    k.box(at + UP * .03, (x - .04, .05, z - .04), "4d2d19", WOOD, .01)
    for i in range(slats):
        h = y * (i + .5) / slats
        for s in (-1, 1):
            k.box(at + V((0, h, s * z / 2)), (x + .03, y / slats - .03, .06), k.pick(SOFT), WOOD, .022, None, 0, .005)
            k.beam(at + V((s * x / 2, h, -z / 2)), at + V((s * x / 2, h, z / 2)), y / slats - .03, .06, k.pick(SOFT), WOOD, .022, .004, V((1, 0, 0)))
    for a in (-1, 1):
        for b in (-1, 1):
            k.box(at + V((a * x / 2, y * .5, b * z / 2)), (.09, y * 1.06, .09), OAKS[1], UPRIGHT, .025, None, 0, .005)


# Woven sides: strips pass over and under upright stakes.
def basket(k, at, r, high, rows, square=False):
    at = V(at)
    n = 20
    k.lathe(at, [(0, .0), (r * .82, .0), (r * .95, high * .92), (0, high * .9)], "6d421f", WOOD, 18)

    def edge(a, t, push):
        grow = r * (.84 + .2 * math.sin(t * 1.5)) + push
        d = V((math.cos(a), 0, math.sin(a)))
        if square:
            d = d / max(abs(d.x), abs(d.z)) ** .8
        return at + d * grow + UP * high * t
    for row in range(rows):
        t = (row + .5) / rows
        ring = [edge(math.tau * i / (n * 2), t, .02 * math.cos(math.pi * i / 2 * 1 + math.pi * row)) for i in range(n * 2)]
        k.tube(ring + ring[:2], high / rows * .52, WICK[row % 3], WOOD, 6, False)
    for i in range(n):
        k.tube([edge(math.tau * (i + .25) / n, t, .012) for t in (0, .35, .7, 1)], .015, WICK[1], WOOD, 5)
    for lift, push in ((0, .012), (.028, -.006)):
        ring = [edge(math.tau * i / 40, 1, push + .008 * math.sin(i * 1.57 + lift * 60)) + UP * lift for i in range(42)]
        k.tube(ring, .03, WICK[2], WOOD, 7, False)


def berries(k, at, wide, deep, r, kind):
    at = V(at)
    for layer in range(3):
        nx = max(1, int(wide / (r * 2)) - layer)
        nz = max(1, int(deep / (r * 2)) - layer)
        for i in range(nx):
            for j in range(nz):
                p = at + V(((i - (nx - 1) / 2) * r * 2.02, layer * r * 1.35, (j - (nz - 1) / 2) * r * 2.02)) + V((k.jig(.016), k.jig(.012), k.jig(.016)))
                if kind == "blue":
                    k.ball(p, r * .98, k.pick(["3d57a6", "4a67b8", "334a93"]), PLAIN, (1, .94, 1), 10)
                    if layer or j == nz - 1:
                        q = spin(V((1, 0, 0)), .75 + k.jig(.3))
                        k.lathe(p, [(0, r * .86), (r * .16, r * .86), (r * .36, r * 1.0), (r * .3, r * .9), (0, r * .84)], "22305f", PLAIN, 6, q)
                else:
                    tone = k.pick(["d92b45", "e63c50", "c5203a"])
                    k.ball(p, r * .8, "9c1730", PLAIN, (1, 1, 1), 8)
                    for b in range(18):
                        y = 1 - b * 1.6 / 17
                        a = b * 2.4
                        s = math.sqrt(max(0, 1 - y * y))
                        k.ball(p + V((math.cos(a) * s, y, math.sin(a) * s)) * r * .76, r * .31, tone, PLAIN, (1, 1, 1), 6)


def sack(k, at, angle):
    at, turn = V(at), facing(angle)
    paper, fold = "e2a65f", "c98d4c"
    rows = []
    # Pinched top, soft belly and side creases.
    for y, w, d in ((0, .19, .13), (.02, .2, .145), (.16, .205, .15), (.32, .195, .13), (.41, .175, .075), (.47, .17, .05), (.55, .168, .045)):
        ring = []
        for x, z in ((-1, -1), (0, -1.06), (1, -1), (.93, 0), (1, 1), (0, 1.06), (-1, 1), (-.93, 0)):
            ring.append(at + turn @ V((x * w + k.jig(.004), y, z * d + k.jig(.004))))
        rows.append(ring)
    k.grid(rows, paper, FELT, True, True)
    k.box(at + turn @ V((0, .52, .035)), (.35, .1, .05), fold, FELT, .018, turn @ spin(V((0, 0, 1)), k.jig(.05)))
    k.box(at + turn @ V((.02, .535, .075)), (.05, .13, .03), SOFT[1], WOOD, .012, turn)
    k.sprig(at + turn @ V((0, .13, .152)), .13, "8b5426", PLAIN, turn)


def goods(k):
    top = .925
    crate(k, (-.62, top, .16), (1.2, .26, .86))
    r = .21
    for y, xs, zs in ((.2, (-1.0, -.62, -.24), (.38, -.02)), (.47, (-.82, -.43), (.27, -.08)), (.72, (-.62,), (.12,))):
        for i, x in enumerate(xs):
            for j, z in enumerate(zs):
                peach(k, (x + k.jig(.025), top + y + k.jig(.02), z + k.jig(.02)), r * k.rng.uniform(.95, 1.06), (i + j) % 2 == 0 or y > .6)
    k.box((.66, top + .2, -.3), (1.18, .4, .56), OAKS[0], WOOD, .03)
    for x, kind in ((.36, "blue"), (.98, "red")):
        crate(k, (x, top + .4, -.26), (.57, .25, .54))
        berries(k, (x, top + .64, -.28), .54, .5, .086 if kind == "blue" else .098, kind)
    sack(k, (.42, top, .34), .14)
    sack(k, (.88, top, .36), -.12)


def ground(k):
    # Daisy tub.
    tub = V((-1.62, 0, .92))
    n = 13
    for i in range(n):
        a = math.tau * i / n
        d = V((math.sin(a), 0, math.cos(a)))
        q = facing(a) @ spin(V((1, 0, 0)), .13)
        k.box(tub + d * .29 + UP * .22, (.148, .46, .06), SOFT[i % 3], UPRIGHT, .02, q, 0, .003)
    k.lathe(tub, [(0, .02), (.25, .02), (.3, .4), (0, .4)], "4a2c18", PLAIN, 14)
    for y, r in ((.1, .3), (.35, .345)):
        k.hoop(tub + UP * y, r, .026, "8b8a90", METAL, None, 6, 24)
    k.bush(tub + UP * .38, .46, 0, FERN)
    k.bush(tub + UP * .42, .4, 0, FERN)
    k.bush(tub + UP * .5, .36, 0, FERN[1:])
    for i, (x, y, z) in enumerate(((-.26, .30, .12), (.02, .38, .06), (.27, .27, .1), (-.12, .22, .3), (.16, .17, .33), (-.33, .12, .24), (.05, .42, -.18), (.34, .1, .2))):
        p = tub + UP * .46 + V((x, y, z))
        k.tube([tub + UP * .4 + V((x * .3, 0, z * .3)), p], .012, FERN[1], PLAIN, 5)
        k.daisy(p, .145, V((x * .9, .55, .75)))
    # Watering can.
    can = V((-1.0, 0, 1.12))
    tin = "858b92"
    k.lathe(can, [(0, 0), (.2, 0), (.205, .03), (.19, .05), (.175, .3), (.185, .32), (.13, .37), (.11, .36), (0, .33)], tin, METAL, 20)
    k.tube([can + V(p) for p in ((.13, .1, 0), (.25, .2, .02), (.38, .4, .03))], lambda t: .062 - .02 * t, tin, METAL, 10)
    k.lathe(can + V((.39, .42, .03)), [(0, -.02), (.035, -.02), (.09, .05), (.085, .07), (0, .08)], tin, METAL, 14, spin(V((0, 0, 1)), -.75))
    k.tube([can + V((-.03 - .17 * math.cos(math.pi * i / 10), .33 + .2 * math.sin(math.pi * i / 10), 0)) for i in range(11)], .026, tin, METAL, 8)
    # Woven basket of peaches.
    spot = V((1.72, 0, .82))
    basket(k, spot, .3, .27, 5)
    for p in ((-.11, .31, .08), (.12, .3, .07), (0, .32, -.11)):
        peach(k, spot + V(p), .145, p[2] < .075)
    for twist in (-1, 1):
        k.tube([spot + V((math.cos(math.pi * i / 18) * .29, .27 + math.sin(math.pi * i / 18) * .36, 0)) + V((0, math.cos(i * 1.1 + twist * 1.57), math.sin(i * 1.1 + twist * 1.57))) * .02 for i in range(19)], .026, WICK[1 + (twist > 0)], WOOD, 7)
    for x, z, s, c in ((-1.35, -.75, .36, VIOLET), (-.4, -.8, .3, None), (.5, -.8, .3, PINK), (1.42, -.72, .36, None), (1.3, .92, .2, None)):
        k.bush((x, 0, z), s, 6, FERN, c, .11)
