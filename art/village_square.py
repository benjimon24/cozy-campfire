# Loaded by village.py. Flower cart from the market study and notice board from the square study, fronts at +Z.
TIN = "a5a19d"
MUM = ["cda6f2", "bd92e6", "d8b6f6"]
ROSE = ["f39a92", "f6aaa0", "ec8a86"]
CORK = "bd8650"


def shade(color):
    """Vertex colour for the painted finish."""
    c = [int(color[i:i + 2], 16) / 255 for i in (0, 2, 4)] + [1]
    return lambda co: c


def mum(k, at, size, out, colors, heart="f2c3b4"):
    """Domed bloom with two rings of round petals."""
    q = UP.rotation_difference(V(out).normalized()).to_matrix() @ facing(k.rng.random() * 6)
    for count, reach, r, lift in ((9, .7, .34, 0), (6, .4, .32, .24)):
        for i in range(count):
            turn = q @ facing(math.tau * i / count + reach * 3 + k.jig(.06))
            k.ball(V(at) + turn @ V((size * reach, size * lift, 0)), size * r, k.pick(colors), PLAIN, (1, .72, .92), 10, turn @ spin(V((0, 0, 1)), .3))
    k.ball(V(at) + q @ V((0, size * .46, 0)), size * .17, heart, PLAIN, (1, .8, 1), 8, q)


def sunflower(k, at, size, out):
    q = UP.rotation_difference(V(out).normalized()).to_matrix()
    for ring, (count, reach, color) in enumerate(((13, .72, "f0a70f"), (13, .64, "fbc022"))):
        for i in range(count):
            turn = q @ facing(math.tau * (i + .5 * ring) / count + k.jig(.05)) @ spin(V((0, 0, 1)), .12 + k.jig(.1))
            k.ball(V(at) + turn @ V((size * reach, size * .05 * ring, 0)), size * .34, color, PLAIN, (1, .2, .42), 8, turn)
    k.lathe(V(at), [(0, 0), (size * .4, 0), (size * .42, size * .1), (size * .3, size * .19), (0, size * .22)], "6b3d1c", PLAIN, 16, q)
    for i in range(34):
        r, a = size * .38 * math.sqrt((i + .5) / 34), i * 2.4
        k.ball(V(at) + q @ V((math.cos(a) * r, size * (.21 - .5 * (r / size) ** 2), math.sin(a) * r)), size * .045, "8a5227" if i > 12 else "54300f", PLAIN, (1, 1, 1), 5)


def tub(k, at, r, high, oval=1.):
    """Dented tin tub with a rolled rim and one pressed band."""
    shape = Matrix.Diagonal(V((oval, 1, 1)))
    k.lathe(at, [(0, 0), (r * .8, 0), (r * .83, .015), (r * .93, high * .68), (r * .97, high * .7), (r * .97, high * .75), (r * .95, high * .77), (r, high), (r * .94, high), (r * .9, high * .85), (0, high * .84)], TIN, METAL, 26, shape)
    ring = [V(at) + shape @ V((math.cos(math.tau * i / 26) * r, high, math.sin(math.tau * i / 26) * r)) for i in range(28)]
    k.tube(ring, .018, "bab6b1", METAL, 6, False)


def stems(k, foot, heads, r):
    for p in heads:
        k.tube([foot + V(((p.x - foot.x) * .3, 0, (p.z - foot.z) * .3)), foot.lerp(p, .6) + UP * .03, p - UP * .02], .013, FERN[1], PLAIN, 5)


def leafage(k, at, r, count, length):
    for i in range(count):
        a = math.tau * i / count + k.jig(.3)
        k.leaf(V(at) + V((math.cos(a), 0, math.sin(a))) * r * .5, V((math.cos(a), k.rng.uniform(.25, 1.3), math.sin(a))), length * k.rng.uniform(.75, 1.25), k.pick(FERN), UP, .36)


GABLE = [(-1.0, 2.44), (-.92, 2.6), (-.5, 2.88), (-.09, 3.18), (.09, 3.18), (.48, 2.88), (.84, 2.66), (.96, 2.56)]


def flower_cart():
    k = Kit("FlowerCart", 12)
    # Square posts carry a ridge pole and two eave rails.
    for x in (-1.12, 1.12):
        for z in (-.5, .5):
            timber(k, (x, .1 if x < 0 else .6, z), (x, 2.72, z), .17, OAKS[1 if z > 0 else 0])
        for s in (-1, 1):
            strut(k, (x * 1.13, 2.45, s * .92), (x * 1.13, 3.06, s * .03), .15, SOFT[0])
            strut(k, (x, 2.27, s * .47), (x, 2.72, s * .08), .11, OAKS[1])
        strut(k, (x, 2.5, -.86), (x, 2.5, .9), .14, SOFT[2])
        k.beam((x, 2.14, .5), (x * .66, 2.55, .5), .12, .11, OAKS[1])
    k.tube([(-1.5, 3.04, 0), (0, 3.02, 0), (1.5, 3.04, 0)], .09, OAKS[1], WOOD, 12)
    for s in (-1, 1):
        grain(k, V((s * 1.5, 3.04, 0)), V((s, 0, 0)), .083)
    for z in (-.56, .56):
        strut(k, (-1.42, 2.62, z), (1.42, 2.62, z), .13, OAKS[2])
    awning(k, GABLE, 5, 1.32, ("8fa06e", "ffe4c2"), .33)
    # Plank body with corner posts and a heavy counter lip.
    k.box((0, .53, 0), (2.3, .56, .94), "56351f", WOOD, .02)
    for i in range(3):
        y = .33 + i * .195
        for z in (-.5, .5):
            k.box((0, y, z), (2.4, .184, .07), k.pick(SOFT), WOOD, .025, None, 0, .006)
        for x in (-1.19, 1.19):
            k.beam((x, y, -.48), (x, y, .48), .184, .07, k.pick(OAKS), WOOD, .025, .005, V((1, 0, 0)))
    for x in (-1.17, 1.17):
        for z in (-.5, .5):
            k.box((x, .52, z), (.2, .66, .16), SOFT[0], UPRIGHT, .035, None, 0, .008)
    for z in (-.56, .56):
        k.box((0, .25, z), (2.46, .11, .07), SOFT[2], WOOD, .025, None, 0, .006)
    counter(k, 2.72, 1.14, .9)
    axle(k, .62, .46, .68)
    # Tubs, tallest at the back.
    top = .905
    big = V((-.58, top, .2))
    tub(k, big, .31, .35)
    heads = [big + V(p) for p in ((-.06, .62, .24), (-.33, .6, .04), (.28, .58, .16), (0, .82, -.02), (.3, .76, -.16), (-.3, .8, -.2))]
    leafage(k, big + UP * .33, .28, 22, .3)
    stems(k, big + UP * .3, heads, .2)
    for p in heads:
        mum(k, p, .235, (p - big) * 1.2 + V((0, .1, .35)), MUM)
    small = V((.1, top, .34))
    tub(k, small, .19, .2, 1.25)
    heads = [small + V(p) for p in ((-.15, .34, .09), (.14, .36, .06), (0, .47, -.06))]
    leafage(k, small + UP * .18, .19, 14, .2)
    for p in heads:
        mum(k, p, .18, (p - small) + V((0, .1, .35)), ROSE, "ffd9a8")
    tall = V((.3, top, -.18))
    tub(k, tall, .23, .3)
    leafage(k, tall + UP * .3, .25, 20, .34)
    heads = [tall + V(p) for p in ((-.14, .82, .14), (.27, .66, .24))]
    stems(k, tall + UP * .25, heads, .2)
    for p in heads:
        sunflower(k, p, .31, V(((p.x - tall.x) * .5, .28, 1)))
        for s in (-1, 1):
            k.leaf(tall.lerp(p, .55), V((s, .3, .5)), .3, k.pick(FERN), UP, .4)
    daisies = V((.88, top, .16))
    tub(k, daisies, .21, .3)
    leafage(k, daisies + UP * .28, .22, 18, .27)
    heads = [daisies + V(p) for p in ((-.1, .52, .15), (.13, .46, .16), (.02, .66, 0), (.22, .58, -.08), (-.2, .62, -.12))]
    stems(k, daisies + UP * .25, heads, .15)
    for p in heads:
        k.daisy(p, .175, (p - daisies) + V((0, .05, .4)))
    back = V((-.95, top, -.3))
    for spot, kind in ((back, 0), (V((-.2, top, -.38)), 1), (V((.86, top, -.38)), 2)):
        k.lathe(spot, [(0, 0), (.13, 0), (.18, .22), (.2, .22), (.2, .29), (.17, .29), (0, .25)], "bd6f45", LIME, 16)
        leafage(k, spot + UP * .26, .2, 20, .33)
        for i in range(5):
            a = i * 2.4
            p = spot + V((math.cos(a) * .17, .55 + k.jig(.09), math.sin(a) * .15))
            stems(k, spot + UP * .24, [p], .1)
            if kind == 0:
                k.daisy(p, .13, V((math.cos(a) * .5, .5, .8)))
            else:
                bud(k, p, .1, "f7c437" if kind == 1 else "f08c7e")
    # A slatted crate of daisies waits by the cart.
    spot = V((-.82, 0, .98))
    crate(k, spot, (.66, .3, .42))
    leafage(k, spot + V((-.15, .26, 0)), .2, 16, .27)
    leafage(k, spot + V((.15, .26, 0)), .2, 16, .27)
    for x, y, z in ((-.24, .5, .08), (-.04, .56, .12), (.2, .5, .1), (.08, .6, -.09), (-.17, .6, -.1), (.28, .55, -.1)):
        k.daisy(spot + V((x, y, z)), .135, V((x, .55, .7)))
    for x, z, s, c in ((-1.15, -.72, .3, PINK), (.2, -.76, .26, None), (1.3, -.66, .32, VIOLET)):
        k.bush((x, 0, z), s, 6, FERN, c, .11)
    return k


def bud(k, at, size, color):
    """Closed tulip of three folded petals."""
    for i in range(3):
        turn = facing(math.tau * i / 3 + k.jig(.2))
        k.ball(V(at) + turn @ V((size * .22, size * .5, 0)), size, color, PLAIN, (.38, .8, .5), 8, turn @ spin(V((0, 0, 1)), .12))


def beam_top(x):
    """Middle height of the notice board's three-piece header."""
    x = abs(x)
    if x <= .55:
        return 1.72 + .315 * math.sqrt(1 - (x / .70) ** 2)
    t = min(1, (x - .55) / .45)
    return 1.895 - .195 * t * t * (3 - 2 * t)


def header(k, a, b, high, deep, color):
    rows, n = [], 14
    for i in range(n + 1):
        t = i / n
        x = a + (b - a) * t
        slope = (beam_top(x + .002) - beam_top(x - .002)) / .004 if abs(abs(x) - .55) > .004 else (beam_top(x * .98 + .002) - beam_top(x * .98 - .002)) / .004
        n2 = V((-slope, 1, 0)).normalized()
        # Pull the ends in so each piece has a soft shoulder.
        end = min(t, 1 - t) * n
        h, d = (high / 2 - (.025 if end < .5 else 0)), (deep / 2 - (.02 if end < .5 else 0))
        c = V((x, beam_top(x), 0))
        e = .05
        rows.append([c + n2 * (u + k.jig(.004)) + V((0, 0, w)) for u, w in ((-h, -d + e), (-h, d - e), (-h + e * .3, d - e * .3), (-h + e, d), (h - e, d), (h - e * .3, d - e * .3), (h, d - e), (h, -d + e), (h - e * .3, -d + e * .3), (h - e, -d), (-h + e, -d), (-h + e * .3, -d + e * .3))])
    k.grid(rows, color, WOOD, True, True)


def notice_board():
    k = Kit("NoticeBoard", 4)
    for s in (-1, 1):
        k.box((s * 1.12, .98, 0), (.24, 1.98, .24), OAKS[1], UPRIGHT, .045, None, 0, .008)
        k.box((s * 1.12, 1.7, 0), (.35, .2, .36), SOFT[0], WOOD, .045, None, 0, .008)
        k.ball((s * 1.12, 1.7, .185), .038, GOLD, METAL, (1, 1, .55), 10)
        # A worn footing stone beds each post.
        for i in range(5):
            a = math.tau * i / 5 + s
            k.box((s * 1.12 + math.cos(a) * .2, .03, math.sin(a) * .19), (.2, .13, .17), k.pick(ROCK), CARVED, .055, facing(-a), 0, .01)
    header(k, -1.0, -.545, .23, .23, OAKS[1])
    header(k, .545, 1.0, .23, .23, OAKS[1])
    header(k, -.55, .55, .26, .26, OAKS[1])
    # Cork sheet follows the arch.
    n = 24
    xs = [-1.01 + 2.02 * i / n for i in range(n + 1)]
    rows = [[V((x, y0 + (beam_top(x) - .04 - y0) * t, z)) for x in xs] for y0, t, z in ((.45, 0, -.05), (.45, 0, .035), (.45, .5, .04), (.45, 1, .035), (.45, 1, -.05), (.45, 0, -.05))]
    k.grid(rows, CORK, CORKBOARD)
    for y, h, c in ((.43, .19, OAKS[1]), (.27, .1, OAKS[2])):
        k.box((0, y, .02), (2.06, h, .15), c, WOOD, .035, None, 0, .008)
    # Round maker's mark.
    flat = spin(V((1, 0, 0)), math.pi / 2)
    mark = V((0, 1.99, .15))
    k.lathe(mark, [(0, -.06), (.19, -.06), (.205, -.03), (.205, .015), (.19, .035), (.165, .035), (.155, .022), (0, .022)], SOFT[1], WOOD, 28, flat)
    k.lathe(mark, [(0, .01), (.154, .01), (.154, .024), (0, .026)], OAKS[0], WOOD, 28, flat)
    spray(k, mark + V((0, -.02, .03)), .16, "f3c47a")
    poster(k, V((.05, 1.13, .048)))
    # Reading step.
    for i, z in enumerate((.46, .652)):
        k.box((-.38, .38, z), (1.6, .13, .185), OAKS[i], WOOD, .035, None, 0, .008)
    k.box((-.38, .29, .555), (1.4, .08, .2), OAKS[2], WOOD, .02)
    for x in (-.98, .22):
        for z in (.44, .67):
            k.beam((x, .33, z), (x + math.copysign(.03, x + .3), 0, z + (z - .555) * .25), .17, .14, k.pick(OAKS), UPRIGHT, .03, .006)
    for x in (.02, .12, .24):
        for _ in range(5):
            k.leaf((x + k.jig(.06), .5, .1), V((k.jig(.7), 1.2, .25)), k.rng.uniform(.13, .2), k.pick(FERN), V((0, .2, 1)), .3)
    for x, z, s, c in ((-1.3, .12, .24, None), (1.3, .16, .26, VIOLET), (.62, .2, .2, None), (0, -.26, .26, PINK)):
        k.bush((x, 0, z), s, 5, FERN, c, .1)
    return k


def spray(k, at, size, color):
    """Raised leaf sprig with pointed leaves, facing the viewer."""
    face = V((0, 0, 1))
    k.leaf(at + V((0, size * .1, 0)), V((0, 1, 0)), size * 1.05, color, face, .27)
    for s in (-1, 1):
        k.leaf(at - V((0, size * .08, 0)), V((s, .5, 0)), size * .85, color, face, .27)
        k.leaf(at - V((0, size * .4, 0)), V((s, .25, 0)), size * .6, color, face, .27)
    k.tube([at - V((0, size * .85, 0)), at + V((0, size * .2, .004))], size * .06, color, PLAIN, 6)


def poster(k, at):
    """Fair notice painted as thin layered shapes. All of it shares one vertex-coloured mesh."""
    lean = spin(V((0, 0, 1)), -.02)
    depth = [0]

    def on(x, y):
        # The paper lifts a little at its lower corners.
        curl = .03 * max(0, -y / .45) ** 3 * abs(x / .36) ** 2
        return at + lean @ V((x, y, curl + depth[0]))

    def patch(color, pts, lift=.0016):
        depth[0] += lift
        mid = V((sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts), 0))
        ring = [on(*p) for p in pts]
        rows = [ring, [on(mid.x + (p[0] - mid.x) * .5, mid.y + (p[1] - mid.y) * .5) for p in pts], [on(mid.x + (p[0] - mid.x) * .02, mid.y + (p[1] - mid.y) * .02) for p in pts]]
        k.grid(rows, "ffffff", FRUIT, True, True, shade(color))

    def oval(color, x, y, rx, ry, count=14, lift=.0016):
        patch(color, [(x + rx * math.cos(math.tau * i / count), y + ry * math.sin(math.tau * i / count)) for i in range(count)], lift)

    def sheet(color, x0, x1, y0, y1, n=6, lift=.0016):
        depth[0] += lift
        k.grid([[on(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * j / n) for i in range(n + 1)] for j in range(n + 1)], "ffffff", FRUIT, False, False, shade(color))

    sheet("d8c3ae", -.375, .375, -.455, .455, 8, .002)
    sheet("fbf0e2", -.368, .368, -.445, .452, 8, .006)
    sheet("a9d6ee", -.29, .29, -.05, .31)
    sheet("cfe8f2", -.29, .29, -.05, .1)
    patch("8fb6cf", [(-.29, -.06), (.29, -.06), (.29, .11), (.2, .15), (.1, .1), (0, .17), (-.12, .1), (-.2, .13), (-.29, .08)])
    sheet("a8c868", -.29, .29, -.37, -.05)
    patch("8fb558", [(-.29, -.12), (.29, -.12), (.29, -.03), (.15, -.045), (0, -.02), (-.15, -.045), (-.29, -.02)])
    for x, w, h, c in ((-.2, .07, .24, "5d9250"), (-.245, .045, .17, "6ba35a"), (.2, .075, .26, "548a4b"), (.25, .04, .18, "6ba35a")):
        patch("80563a", [(x - .01, -.12), (x + .01, -.12), (x + .01, -.04), (x - .01, -.04)])
        oval(c, x, -.05 + h * .45, w, h * .5)
    # Striped tent.
    n = 7
    for i in range(n):
        a, b = -1 + 2 * i / n, -1 + 2 * (i + 1) / n
        patch("e96f55" if i % 2 == 0 else "fff1dc", [(a * .13, -.2), (b * .13, -.2), (b * .135, -.055), (a * .135, -.055)], .0012 if i else .0016)
    for i in range(n):
        a, b = -1 + 2 * i / n, -1 + 2 * (i + 1) / n
        patch("e3614a" if i % 2 == 0 else "fff4e2", [(a * .19, -.075), ((a + b) * .095, -.092), (b * .19, -.075), (b * .07, .06), (b * .012, .165), (a * .012, .165), (a * .07, .06)], .0012 if i else .0016)
    patch("5b6470", [(-.04, -.2), (.04, -.2), (.04, -.13), (.028, -.1), (0, -.09), (-.028, -.1), (-.04, -.13)])
    oval("e7a93a", 0, .178, .016, .02, 8)
    for i in range(34):
        x = (-.19 if i % 2 else .19) + k.jig(.085)
        oval(k.pick(["cf8fd0", "f4b3c4", "fff6ea", "b48be6"]), x, -.29 + k.jig(.045), .02, .018, 7, .0006)
    # Bunting between the pins.
    dip = lambda x: .345 - .06 * (1 - (x / .31) ** 2)
    colors = ["f0a53c", "ee7f3f", "f3c64a", "ec7f95", "f2b13f", "7fb7d9"]
    for i in range(6):
        x = -.24 + i * .096
        patch(colors[i], [(x - .037, dip(x - .037)), (x, dip(x) - .1), (x + .037, dip(x + .037))])
    depth[0] += .002
    k.tube([on(-.31 + .62 * i / 12, dip(-.31 + .62 * i / 12)) for i in range(13)], .004, "8b6a4a", PLAIN, 4)
    for x, y, c in ((-.315, .39, "e0a321"), (.315, .385, "cf2f3c"), (-.31, -.39, "cf3f33"), (.31, -.385, "5f9fc4")):
        p = on(x, y)
        k.ball(p + V((0, 0, .022)), .034, c, METAL, (1, 1, .75), 12)
        k.lathe(p, [(0, 0), (.02, 0), (.018, .012), (0, .012)], c, METAL, 8, spin(V((1, 0, 0)), math.pi / 2))
