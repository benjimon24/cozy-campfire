# Loaded by village.py. Bakery and tailor from the market study, street side at +Z.
FRONT = 2.5
CREAMSTONE = ["e2c3a6", "d9b79b", "ecd0b3", "d6b3a0"]
BASE = ["8f8792", "d3aa7e", "827b8a", "c69b8b", "a99ea6"]
CRUST, SCORE = ["d58a3e", "c97b33", "df9a4c"], "ffecc8"


class Ogee:
    """Gable outline that domes at the ridge, eases at the shoulder and drops at the eave."""

    def __init__(self, half, eave, peak, shape):
        knots = [V((u * half, eave + (peak - eave) * h, 0)) for u, h in shape]
        knots = [V((-knots[1].x, knots[1].y, 0))] + knots + [knots[-1] * 2 - knots[-2]]
        self.pts = []
        for i in range(1, len(knots) - 2):
            a, b, c, d = knots[i - 1:i + 3]
            for j in range(12):
                t = j / 12
                self.pts.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
        self.pts.append(knots[-2])
        self.run = [0]
        for a, b in zip(self.pts, self.pts[1:]):
            self.run.append(self.run[-1] + (b - a).length)
        self.length = self.run[-1]

    def at(self, s):
        """Point at a signed distance from the ridge. Runs straight on past the eave."""
        want, side = abs(s), -1 if s < 0 else 1
        if want >= self.length:
            p = self.pts[-1] + (self.pts[-1] - self.pts[-2]).normalized() * (want - self.length)
        else:
            i = max(1, next(i for i, r in enumerate(self.run) if r >= want))
            p = self.pts[i - 1].lerp(self.pts[i], (want - self.run[i - 1]) / (self.run[i] - self.run[i - 1]))
        return V((p.x * side, p.y, 0))

    def high(self, x):
        x = abs(x)
        for a, b in zip(self.pts, self.pts[1:]):
            if b.x >= x:
                return a.y + (b.y - a.y) * (x - a.x) / max(1e-6, b.x - a.x)
        return self.pts[-1].y


def band(k, at, pts, lo, hi, z0, z1, color, finish=WOOD, edge=.04, turn=None, lift=(0, 0), rough=.004):
    """Rounded strip that follows a path in the facade plane. lo and hi are offsets to its left."""
    turn = turn or Matrix.Identity(3)
    e = min(edge, (hi - lo) * .4, (z1 - z0) * .4)
    rows, n = [], len(pts) - 1
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, n)] - pts[max(i - 1, 0)]).normalized()
        out = V((-d.y, d.x, 0))
        end = e * .45 if i in (0, n) else 0
        a, b, f, g = lo + end, hi - end, z0 + end, z1 - end
        up = lift[0] + (lift[1] - lift[0]) * i / n
        shape = ((a, f + e), (a + e * .3, f + e * .3), (a + e, f), (b - e, f), (b - e * .3, f + e * .3), (b, f + e), (b, g - e), (b - e * .3, g - e * .3), (b - e, g), (a + e, g), (a + e * .3, g - e * .3), (a, g - e))
        rows.append([V(at) + turn @ (p + out * (o + up + k.jig(rough)) + V((0, 0, z))) for o, z in shape])
    k.grid(rows, color, finish, True, True)


def vault(half, spring, rise, count=16):
    """Left foot, over the arch, to the right foot."""
    return [V((-half, spring * i / 3, 0)) for i in range(3)] + \
           [V((-half * math.cos(math.pi * i / count), spring + rise * math.sin(math.pi * i / count), 0)) for i in range(count + 1)] + \
           [V((half, spring * i / 3, 0)) for i in (2, 1, 0)]


def facade(k, z, half, roof, holes, color, deep=.18):
    """Plaster wall under the roofline. Holes are (centre, half, sill, spring, rise)."""
    xs = {round(-half + half * 2 * i / 30, 4) for i in range(31)}
    for c, h, sill, spring, rise in holes:
        xs |= {round(c - h * math.cos(math.pi * i / 16), 4) for i in range(17)}
    xs = sorted(xs)

    def slab(a, b, low, high):
        rows = [[V((a, low(a), y)), V((b, low(b), y)), V((b, high(b), y)), V((a, high(a), y))] for y in (z, z - deep)]
        k.grid(rows, color, WALL, True, True)
    top = lambda x: roof.high(x) - .1
    for a, b in zip(xs, xs[1:]):
        if b - a < .002:
            continue
        hole = next((o for o in holes if abs((a + b) / 2 - o[0]) < o[1]), None)
        if not hole:
            slab(a, b, lambda x: 0, top)
            continue
        c, h, sill, spring, rise = hole
        if sill > .02:
            slab(a, b, lambda x: 0, lambda x: sill)
        slab(a, b, lambda x: sill + spring + rise * math.sqrt(max(0, 1 - ((x - c) / h) ** 2)), top)


def shell(k, roof, half, eave, color, tiles, rim, trim, trim_finish):
    """Side and back walls with the full roof."""
    for s in (-1, 1):
        k.box((s * (half - .09), eave / 2, 0), (.18, eave, FRONT * 2 - .1), color, WALL, .02, None, 0, .002)
    facade(k, -FRONT + .18, half, roof, [], color)
    # Boards under the tiles, in short lengths so they follow the horizon.
    full = [roof.at(-roof.length + roof.length * 2 * i / 40) for i in range(41)]
    back, front = -FRONT - .3, FRONT + .3
    for i in range(8):
        a, b = back + (front - back) * i / 8, back + (front - back) * (i + 1) / 8
        band(k, (0, 0, 0), full, -.09, .0, a, b, OAK[2], WOOD, .01, None, (0, 0), 0)
    rows = 6
    pitch = roof.length / rows
    count = 7
    for s in (-1, 1):
        for row in range(rows):
            for i in range(count + row % 2):
                z = back + .2 + (front - back - .5) * (i + (.5 if row % 2 == 0 else 0)) / count
                wide = (front - back) / count * .53 * k.rng.uniform(.95, 1.04)
                start, drop = row * pitch - .06, pitch * 1.45 * k.rng.uniform(.96, 1.03)

                def place(u, v, s=s, z=z, wide=wide, start=start, drop=drop):
                    p = roof.at(s * max(.001, start + drop * v))
                    return V((p.x, p.y, max(back - .02, min(front - .08, z + u * wide))))
                mid = roof.at(s * (start + drop * .5))
                ahead = roof.at(s * (start + drop * .6))
                d = (ahead - mid).normalized() * s
                place.out = V((-d.y, d.x, 0))
                k.shingle(place, .1, .1, k.pick(tiles), FELT)
    for i in range(8):
        z = back + .3 + (front - back - .7) * i / 7
        k.box((0, roof.at(0).y + .12, z), (.62, .2, .74), k.pick(tiles), FELT, .085, spin(V((1, 0, 0)), k.jig(.03)), 0, .012)
    # Heavy tiles stand along both open edges, with a cap at the ridge.
    n = 13
    reach = roof.length + .1
    for z0, z1 in ((front - .3, front + .24), (back - .1, back + .2)):
        for i in range(n):
            a, b = -reach + reach * 2 * i / n, -reach + reach * 2 * (i + 1.02) / n
            crown = i == n // 2
            pts = [roof.at(a + (b - a) * j / 5) for j in range(6)]
            slope = (0, 0) if crown else ((.05, 0) if i < n // 2 else (0, .05))
            band(k, (0, 0, .03 if crown else k.jig(.015)), pts, -.1, .28 + (.06 if crown else k.jig(.015)), z0, z1, rim[1] if crown else k.pick(rim), FELT, .085, None, slope, .008)
    inside = [roof.at(-roof.length + .12 + (roof.length - .12) * 2 * i / 40) for i in range(41)]
    band(k, (0, 0, 0), inside, -.31, -.08, FRONT - .02, FRONT + .13, trim, trim_finish, .04)


def quoins(k, half, top, colors):
    """Pale corner blocks."""
    for s in (-1, 1):
        n = round(top / .42)
        for i in range(n):
            w = .44 if i % 2 else .34
            k.box((s * (half - w / 2 + .05), .5 + (top - .5) * (i + .5) / n, FRONT - .02), (w, (top - .5) / n - .015, .3), k.pick(colors), CARVED, .055, None, 0, .008)


def alcove(k, x, half, y0, y1, deep, color, floor):
    """Room box behind an opening. Each side is a slab, so it shades correctly."""
    z = FRONT - .12 - deep / 2
    n = max(3, round(half * 2 / .32))
    for i in range(n):
        k.box((x - half + half * 2 * (i + .5) / n, (y0 + y1) / 2, FRONT - .12 - deep), (half * 2 / n - .008, y1 - y0, .08), k.pick(color), UPRIGHT, .015)
    for s in (-1, 1):
        k.box((x + s * (half + .04), (y0 + y1) / 2, z), (.08, y1 - y0, deep), color[0], UPRIGHT, .01)
    k.box((x, y1 + .03, z), (half * 2 + .1, .06, deep), color[0], WOOD, .01)
    for i in range(4):
        k.box((x, y0 - .03, FRONT - .1 - deep * (i + .5) / 4), (half * 2 + .1, .06, deep / 4 - .008), k.pick(floor), WOOD, .012)


def pendant(k, at, drop):
    at = V(at)
    k.tube([at, at - UP * drop], .014, IRON, METAL, 5)
    c = at - UP * drop
    k.lathe(c, [(0, .02), (.05, .02), (.07, -.03), (0, -.03)], "5d3a22", WOOD, 10)
    k.lathe(c, [(0, -.02), (.07, -.03), (.12, -.1), (.17, -.19), (.15, -.19), (0, -.13)], "f7b840", GLOW, 14)
    k.ball(c - UP * .19, .055, "ffe6a0", GLOW, (1, 1, 1), 8)


def round_loaf(k, at, r):
    at = V(at)
    k.lathe(at, [(0, 0), (r * .85, 0), (r, r * .22), (r * .93, r * .5), (r * .66, r * .76), (r * .3, r * .88), (0, r * .9)], k.pick(CRUST), FELT, 18)
    skin = lambda d, t: at + V((math.cos(d) * math.sin(t) * r * .97, math.cos(t) ** .8 * r * .9 + .012, math.sin(d) * math.sin(t) * r * .97))
    for i in range(5):
        a = math.tau * i / 5 + .3
        k.tube([skin(a, t) for t in (.05, .35, .65, .95, 1.2)], lambda t: r * .13 * (1 - .7 * t), SCORE, FELT, 6)


def croissant(k, at, size):
    at = V(at)
    for i in range(7):
        t = i / 6 * 2 - 1
        a = t * 1.15
        p = at + V((math.sin(a) * size, 0, math.cos(a) * size * .75 - size * .6))
        r = size * (.46 - .27 * abs(t) ** 1.5)
        k.ball(p + UP * r * .85, r, CRUST[(i + 1) % 3], FELT, (.72, .95, 1.05), 12, facing(a))
    for i in range(6):
        t = (i + .5) / 6 * 2 - 1
        a = t * 1.15
        p = at + V((math.sin(a) * size, 0, math.cos(a) * size * .75 - size * .6))
        r = size * (.45 - .27 * abs(t) ** 1.5)
        k.tube([p + facing(a) @ V((0, r * .85 + math.sin(b) * r * .94, math.cos(b) * r)) for b in (.1, .7, 1.4, 2.1)], size * .028, "f1bd73", FELT, 5)


def iced_cake(k, at, r):
    at = V(at)
    k.lathe(at, [(0, 0), (r * .78, 0), (r * .92, r * .75), (0, r * .75)], "efb24a", FELT, 18)
    for i in range(18):
        a = math.tau * i / 18
        k.tube([at + V((math.cos(a) * r * s, y, math.sin(a) * r * s)) for s, y in ((.79, .01), (.93, r * .72))], r * .05, "dc9834", FELT, 4)
    rows = []
    for q, y in ((.98, .62), (1.06, .8), (.98, 1.05), (.7, 1.22), (.35, 1.3), (.02, 1.32)):
        rows.append([at + V((math.cos(math.tau * j / 24) * r * q, r * (y - (.12 * max(0, math.sin(j * math.tau / 24 * 7)) if y < .9 else 0)), math.sin(math.tau * j / 24) * r * q)) for j in range(24)])
    k.grid(rows, "fff1e2", FELT, True, True)
    for i in range(9):
        a, q = i * 2.4, .42 + .4 * (i % 2)
        k.ball(at + V((math.cos(a) * r * q, r * (1.28 - .2 * q * q), math.sin(a) * r * q)), r * .1, "d8404c", FELT, (1, .7, 1), 7)
    k.ball(at + UP * r * 1.42, r * .15, "eda52c", FELT, (1, 1, 1), 9)


def baguette(k, foot, head, r, color):
    foot, head = V(foot), V(head)
    d = head - foot
    k.tube([foot.lerp(head, i / 12) for i in range(13)], lambda t: r * max(.2, math.sin(math.pi * (.06 + .88 * t)) ** .45), color, FELT, 12)
    side = d.normalized().cross(V((0, 0, 1))).normalized()
    out = side.cross(d.normalized()).normalized()
    if out.z < 0:
        out = -out
    for i in range(4):
        c = foot.lerp(head, .47 + .125 * i) + out * r * .86
        k.tube([c - side * r * .62 - d.normalized() * r * .4 - out * r * .3, c + out * r * .1, c + side * r * .62 + d.normalized() * r * .4 - out * r * .3], lambda t: r * .2 * math.sin(math.pi * (.15 + .7 * t)), SCORE, FELT, 6)


def staves(k, at, r, high, n=12, flare=.12, metal=False):
    """Wooden tub of upright staves."""
    at = V(at)
    for i in range(n):
        a = math.tau * i / n
        q = facing(a) @ spin(V((1, 0, 0)), flare)
        mid = at + V((math.sin(a), 0, math.cos(a))) * r * (1 + flare * .2) + UP * high * .5
        k.box(mid, (math.tau * r * 1.06 / n, high, .055), SOFT[i % 3], UPRIGHT, .018, q, 0, .003)
    k.lathe(at, [(0, .02), (r * .84, .02), (r * .98, high * .86), (0, high * .86)], "4a2c18", PLAIN, 14)
    for y, s in ((.12, .97), (.94, 1.11)):
        k.hoop(at + UP * high * y, r * s + .02, .028, "8b8a90" if metal else SOFT[1], METAL if metal else WOOD, None, 6, 24)


def daisy_pot(k, at, r, high, blooms=6):
    at = V(at)
    staves(k, at, r, high)
    leafage(k, at + UP * high * .85, r, 22, r * 1.15)
    for i in range(blooms):
        a, q = i * 2.4 + .6, r * 1.05 * math.sqrt((i + .4) / blooms)
        p = at + V((math.cos(a) * q, high + r * (1.05 - .5 * q / r) + k.jig(.02), math.sin(a) * q))
        stems(k, at + UP * high * .8, [p], .1)
        k.daisy(p, r * .46, V((math.cos(a) * .5, .6, .7 + math.sin(a) * .3)))


def plank_door(k, at, turn, half, spring, colors, dressed=True):
    """Arched plank door with a pale emblem and a round brass handle."""
    at = V(at)
    k.arch_solid(at, half + .02, spring, .2, "3b2417", PLAIN, turn)
    n = 5
    for i in range(n):
        x0, x1 = -half + half * 2 * i / n + .007, -half + half * 2 * (i + 1) / n - .007
        edge = [V((x0, .01, 0))] + [V((x0 + (x1 - x0) * j / 5, spring + math.sqrt(max(0, half ** 2 - (x0 + (x1 - x0) * j / 5) ** 2)) - .01, 0)) for j in range(6)] + [V((x1, .01, 0))]
        mid = sum(edge, V((0, 0, 0))) / len(edge)
        rows = [[at + turn @ (mid + (p - mid) * s + V((0, 0, z))) for p in edge] for s, z in ((1, -.02), (1, .06), (.98, .075))]
        k.grid(rows, k.pick(colors), UPRIGHT, True, True)
    if not dressed:
        return
    k.arch_frame(at + turn @ V((0, 0, .05)), half, spring, .2, .26, HONEY, 7, 2, "cf9a62", turn)
    for y in (.35, spring * .95):
        k.box(at + turn @ V((-half * .3, y, .09)), (half * 1.15, .07, .03), IRON, METAL, .012, turn)
    k.ball(at + turn @ V((half * .62, spring * .62, .12)), .06, GOLD, METAL, (1, 1, 1), 10)


def goose_lamp(k, at, side):
    """Lantern on an iron gooseneck, reaching along the wall and out."""
    at = V(at)
    k.box(at + V((0, .05, .03)), (.13, .32, .07), IRON, METAL, .03)
    reach = V((side * .34, 0, .3))
    path = []
    for i in range(11):
        a = math.pi * i / 10
        path.append(at + reach * (1 - math.cos(a)) * .5 + UP * (.1 + .3 * math.sin(a) + .08 * i / 10) + V((0, 0, .05)))
    k.tube(path, .036, IRON, METAL, 8)
    c = path[-1] - UP * .5
    k.tube([path[-1], c + UP * .3], .025, IRON, METAL, 6)
    k.lathe(c, [(0, .34), (.05, .33), (.08, .26), (.23, .17), (.24, .13), (0, .13)], IRON, METAL, 14)
    k.lathe(c, [(0, .135), (.18, .13), (.19, .06), (.14, -.2), (0, -.205)], "ffc65a", GLOW, 12)
    for i in range(4):
        d = V((math.cos(math.tau * (i + .5) / 4), 0, math.sin(math.tau * (i + .5) / 4)))
        k.tube([c + d * .195 + UP * .12, c + d * .15 - UP * .2], .014, IRON, METAL, 5)
    k.lathe(c, [(0, -.19), (.17, -.195), (.16, -.24), (.05, -.27), (.03, -.32), (0, -.33)], IRON, METAL, 12)


def ivy(k, path, count, wide):
    """Trailing vine of three-lobed leaves on a wall."""
    pts = [V(p) for p in path]
    k.tube(pts, .016, FERN[2], PLAIN, 5)
    for i in range(count):
        t = (i + .5) / count * (len(pts) - 1)
        j = min(int(t), len(pts) - 2)
        c = pts[j].lerp(pts[j + 1], t - j) + V(((-1) ** i * wide * k.rng.uniform(.3, 1), k.jig(.05), .05))
        a = k.jig(.8) + (-1) ** i * -.7
        for b in (-.9, 0, .9):
            d = V((math.sin(a + b), math.cos(a + b), .25))
            k.leaf(c, d, k.rng.uniform(.15, .2), ["6b9a38", "5f8d33", "7cac46"][i % 3], V((0, .15, 1)), .62)


def bakery():
    k = Kit("Bakery", 41)
    half, eave = 2.6, 2.9
    roof = Ogee(3.02, eave - .12, 5.35, ((0, 1), (.15, .965), (.29, .83), (.40, .62), (.54, .49), (.72, .395), (.88, .235), (.975, .02), (1, -.14)))
    wall = "f3b96b"
    win = (0, 1.5, .78, .85, 1.08)
    facade(k, FRONT, half, roof, [win], wall)
    shell(k, roof, half, eave, wall, ["cf8472", "c37665", "d9927e", "c87d6b"], ["bd6f60", "b26455", "c67b6a"], "f7dcaa", WALL)
    quoins(k, half, eave, CREAMSTONE)
    for a, b, z in ((-half, half, FRONT + .02),):
        course(k, V((a, 0, z)), V((b, 0, z)), .56, BASE)
    for s in (-1, 1):
        course(k, V((s * (half + .02), 0, -FRONT)), V((s * (half + .02), 0, FRONT if s < 0 else -.95)), .56, BASE)
    # Pale beam between the shop front and the gable.
    k.box((0, 3.1, FRONT + .06), (half * 2 + .06, .2, .2), "e0bb95", WOOD, .05, None, 0, .01)
    # Show window.
    c, h, sill, spring, rise = win
    at = V((c, sill, FRONT))
    arch = vault(h, spring, rise)
    band(k, at, arch, .1, .42, -.02, .09, "f8d48b", WALL, .05)
    band(k, at, arch, -.05, .12, -.1, .13, "583626", WOOD, .04)
    k.box(at + V((0, .03, .02)), (h * 2 + .2, .13, .24), "583626", WOOD, .03)
    k.box(at + V((0, -.09, .1)), (h * 2 + .75, .15, .34), "f5cb7c", WALL, .06, None, 0, .008)
    tall = lambda x: spring + rise * math.sqrt(1 - (x / h) ** 2)
    k.box(at + V((-.62, tall(-.62) / 2, .02)), (.09, tall(-.62), .12), "583626", UPRIGHT, .025)
    shelf = .86
    k.box(at + V((0, shelf - .05, .02)), (h * 2, .08, .1), "583626", WOOD, .02)
    room = 1.0
    alcove(k, c, h + .1, sill, sill + spring + rise + .08, room, ["5f4636", "6a4f3d", "553e30"], SOFT)
    k.box((c, sill + shelf - .04, FRONT - .55), (h * 2 + .1, .07, .72), SOFT[0], WOOD, .02)
    pendant(k, (.38, sill + spring + rise, FRONT - .3), .42)
    for x, y, kind, size in ((-1.04, 0, "round", .33), (-.1, 0, "croissant", .42), (.88, 0, "cake", .37), (-1.02, shelf, "round", .28), (-.08, shelf, "round", .4), (.82, shelf, "croissant", .4)):
        spot = at + V((x, y + .03, -.4))
        k.box(spot + UP * .02, (size * 2.15, .05, .6), k.pick(["d9b98f", "cfa878"]), WOOD, .02)
        spot += UP * .045
        {"round": round_loaf, "croissant": croissant, "cake": iced_cake}[kind](k, spot, size)
    awning(k, [(FRONT + .05, 3.16), (FRONT + .3, 3.04), (FRONT + .62, 2.87), (FRONT + .78, 2.76)], 7, 1.88, ("fff0da", "f2a33e"), .26)
    for s in (-1, 1):
        strut(k, (s * 1.75, 2.7, FRONT), (s * 1.75, 2.74, FRONT + .72), .07, SOFT[0])
    pretzel(k, V((-.02, 4.14, FRONT + .16)), .0044)
    # Flower box on the beam.
    flower_box(k, V((1.45, 3.3, FRONT + .24)), .8)
    leafage(k, V((1.45, 3.38, FRONT + .22)), .3, 18, .34)
    for x, y in ((1.24, 3.62), (1.68, 3.66), (1.46, 3.79)):
        k.daisy(V((x, y, FRONT + .4)), .15, V((k.jig(.2), .3, 1)))
    ivy(k, [(-2.2, .75, FRONT + .12), (-2.08, 1.5, FRONT + .1), (-2.22, 2.2, FRONT + .1), (-2.02, 2.85, FRONT + .16), (-1.95, 3.35, FRONT + .12), (-1.6, 3.6, FRONT + .1), (-1.25, 3.95, FRONT + .1)], 40, .19)
    for s in (-1, 1):
        goose_lamp(k, V((s * (2.02 if s > 0 else 2.3), 2.4, FRONT + .06)), s)
    # Side entrance faces the lane between the shops.
    side = facing(math.pi / 2)
    plank_door(k, V((half + .02, .06, 0)), side, .62, 1.35, ["9a6238", "a86d40", "8f5a33"])
    k.box((half + .16, .03, 0), (.3, .1, 1.5), BASE[1], CARVED, .035, None, 0, .008)
    window(k, V((half + .02, 1.2, -1.55)), .32, .42, side)
    chimney(k, V((1.4, 3.5, -.9)), 2.0)
    # Baguettes, daisies and a small shrub.
    spot = V((-2.0, 0, FRONT + .52))
    staves(k, spot + UP * .1, .33, .56, 14, .1)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        k.box(spot + V((math.cos(a) * .27, .06, math.sin(a) * .27)), (.09, .16, .09), OAKS[0], UPRIGHT, .02)
    for i, (x, z, lean, high) in enumerate(((-.18, .06, -.12, 1.2), (-.05, .12, -.02, 1.42), (.12, .1, .13, 1.4), (.2, -.02, .24, 1.2), (-.04, -.14, .03, 1.3))):
        baguette(k, spot + V((x, .4, z)), spot + V((x + lean, high, z - .02)), .1, CRUST[i % 3])
    daisy_pot(k, (-1.2, 0, FRONT + .62), .28, .36, 7)
    daisy_pot(k, (1.62, 0, FRONT + .55), .28, .38, 7)
    for x, s, tone in ((.4, .24, None), (2.35, .3, PINK)):
        k.bush((x, 0, FRONT + .3), s, 5, FERN, tone, .11)
    for z, tone in ((-1.8, VIOLET), (-.4, None), (1.2, PINK)):
        k.bush((-half - .22, 0, z), .32, 5, FERN, tone, .12)
    return k


def pretzel(k, at, scale):
    """Glazed sign. Points follow the study in pixels from its centre."""
    line = [(-132, -108, 10), (-88, -78, 12), (-30, -36, -4), (24, 12, -14), (44, 66, -4), (22, 112, 14), (-34, 128, 6), (-98, 112, 0), (-150, 64, 0), (-168, -6, 0), (-146, -76, -6), (-92, -124, -10), (-6, -142, -8), (80, -128, -10), (140, -82, -6), (170, -10, 0), (164, 70, 0), (124, 126, 0), (62, 138, -6), (6, 116, -14), (-26, 72, -2), (-18, 24, 14), (32, -20, 18), (84, -58, 14), (134, -98, 12)]
    knots = [V(line[0])] + [V(p) for p in line] + [V(line[-1])]
    path = []
    for i in range(1, len(knots) - 2):
        a, b, c, d = knots[i - 1:i + 3]
        for j in range(4):
            t = j / 4
            path.append(at + scale * .5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    path.append(at + scale * knots[-1])
    fat = lambda t: scale * 31 * (.80 + .24 * math.sin(math.pi * t)) * (min(1, .6 + 14 * min(t, 1 - t)))
    k.tube(path, fat, "b5652a", BREAD, 14)
    for i in range(4, len(path) - 3, 4):
        for s in (-1, 1):
            if k.rng.random() < .72:
                d = (path[i + 1] - path[i - 1]).normalized()
                off = V((-d.y, d.x, 0)) * s * scale * k.rng.uniform(5, 17)
                k.ball(path[i] + off + V((0, 0, fat(i / len(path)) * .9)), .023, "fff3dc", FELT, (1, .8, .6), 6)


def tint_roll(kind):
    """Printed cloth colour by angle round the roll and distance along it."""
    mix = lambda a, b, t: [x + (y - x) * t for x, y in zip(a, b)]
    c = {"navy": shade("4d5a86")(None), "blue": shade("6d9fc4")(None), "teal": shade("5fa3b0")(None), "coral": shade("d9604f")(None), "cream": shade("f6e8cb")(None)}

    def tone(a, y):
        if kind == "gingham":
            u, v = int(a * 1.9 + 40) % 2, int(y * 9 + 40) % 2
            return mix(c["blue"], shade("dcebf0")(None), (u + v) * .5)
        if kind == "navy":
            return mix(c["navy"], shade("a59ac6")(None), .33 * (int(y * 10 + 40) % 2) + .33 * (int(a * 1.9 + 40) % 2))
        return c[kind]
    return tone


def cloth_roll(k, foot, head, r, kind, motif=None):
    """Bolt of printed cloth with a spiral end and raised motifs."""
    foot, head = V(foot), V(head)
    d = (head - foot).normalized()
    side = d.cross(V((0, 0, 1))).normalized()
    out = side.cross(d).normalized()
    if out.z < 0:
        out = -out
    long, n, m = (head - foot).length, 24, 27
    tone = tint_roll(kind)
    bm = k.bm("ffffff", FRUIT)
    layer = bm.loops.layers.color.get("Col") or bm.loops.layers.color.new("Col")
    point = lambda a, y, s=1.: foot + d * y + (side * math.sin(a) + out * math.cos(a)) * r * s
    rows = [(0, .82), (0, .95), (.015, 1)] + [(long * i / m, 1) for i in range(1, m)] + [(long - .015, 1), (long, .95), (long, .82)]
    made = [[bm.verts.new(point(math.tau * i / n, y, s)) for i in range(n)] for y, s in rows]
    for j in range(len(rows) - 1):
        for i in range(n):
            f = bm.faces.new((made[j][i], made[j][(i + 1) % n], made[j + 1][(i + 1) % n], made[j + 1][i]))
            f.smooth = True
            c = tone(math.tau * (i + .5) / n, (rows[j][0] + rows[j + 1][0]) / 2)
            for loop in f.loops:
                loop[layer] = c
    for ring in (made[0], made[-1]):
        f = bm.faces.new(ring)
        for loop in f.loops:
            loop[layer] = tone(0, 0)
    for end, way in ((foot, -1), (head, 1)):
        coil = [end + d * way * .004 + (side * math.sin(a) + out * math.cos(a)) * r * (.12 + .72 * a / 15) for a in [15 * i / 44 for i in range(45)]]
        k.tube(coil, .009, "e8d3b0", FELT, 4)
    if motif:
        for i in range(9):
            a, y = (-.75, .1, .8)[i % 3] + k.jig(.12), long * (.12 + .78 * i / 8)
            c, n2 = point(a, y, 1.005), (side * math.sin(a) + out * math.cos(a))
            t = d.cross(n2)
            turn = k.jig(.9)
            for b in ((-1., 0, 1.) if motif[1] else (0, 1.26, 2.51, 3.77, 5.03)):
                way = d * math.cos(b + turn) + t * math.sin(b + turn)
                k.ball(c + way * .048, .042, motif[0], FELT, (.5, .1, 1), 8, Matrix((n2.cross(way), n2, way)).transposed())
            if motif[1]:
                k.tube([c - (d * math.cos(turn) + t * math.sin(turn)) * .05, c + n2 * .004], .006, motif[0], FELT, 4)


def tailor():
    k = Kit("Tailor", 52)
    half, eave = 2.6, 2.9
    roof = Ogee(3.04, eave - .15, 5.6, ((0, 1), (.13, .955), (.29, .80), (.43, .61), (.57, .49), (.74, .39), (.89, .235), (.975, .02), (1, -.12)))
    wall = "9fc6cb"
    door, small, top = (.8, 1.2, .12, 1.36, 1.17), (-1.55, .5, 1.1, .55, .5), (0, .4, 3.72, .46, .4)
    facade(k, FRONT, half, roof, [door, small], wall)
    shell(k, roof, half, eave, wall, ["6f9a7b", "7ba586", "648f72", "86ae8c"], ["5f8c6d", "578264", "6a9677"], OAKS[1], WOOD)
    quoins(k, half, eave, ["ecd5c0", "e4c9b3", "f0dccb"])
    for a, b in ((-half, -.75),):
        course(k, V((a, 0, FRONT + .02)), V((b, 0, FRONT + .02)), .42, BASE)
    for s in (-1, 1):
        course(k, V((s * (half + .02), 0, -FRONT)), V((s * (half + .02), 0, FRONT)), .5, BASE)
    k.box((0, 3.13, FRONT + .05), (half * 2 + .06, .24, .18), "ecd6bf", WALL, .05, None, 0, .01)
    # Green felt arches round the open door and the lit window.
    c, h, sill, spring, rise = door
    at = V((c, sill, FRONT))
    arch = vault(h, spring, rise, 20)
    band(k, at, arch, .0, .4, -.05, .16, "7fa06d", FELT, .08, None, (0, 0), .006)
    band(k, at, arch, -.1, .02, -.12, .06, "8a5636", WOOD, .03)
    k.box((c, .06, FRONT + .1), (h * 2 + .5, .14, .55), CREAMSTONE[1], CARVED, .04, None, 0, .008)
    c, h, sill, spring, rise = small
    window(k, V((c, sill, FRONT - .03)), h, spring)
    band(k, V((c, sill - .1, FRONT)), vault(h + .14, spring + .1, rise + .14), .0, .27, -.04, .12, "7fa06d", FELT, .07, None, (0, 0), .006)
    # Upper window with dark evening glass.
    c, h, sill, spring, rise = top
    at = V((c, sill, FRONT))
    k.arch_solid(at + V((0, 0, .05)), h, spring, .1, "3c4560", METAL)
    k.box(at + V((0, (spring + rise) / 2, .08)), (.07, spring + rise, .07), HONEY[1], UPRIGHT, .02)
    k.box(at + V((0, spring * .85, .08)), (h * 2, .07, .07), HONEY[1], WOOD, .02)
    band(k, at, vault(h, spring, rise), -.02, .08, .0, .13, HONEY[1], WOOD, .025)
    band(k, at, vault(h, spring, rise), .08, .24, -.02, .1, "f1ddc6", WALL, .05)
    flower_box(k, at + V((0, -.12, .26)), 1.25)
    leafage(k, at + V((-.3, -.05, .24)), .2, 12, .26)
    leafage(k, at + V((.3, -.05, .24)), .2, 12, .26)
    shop_room(k, door)
    spool_sign(k)
    cloth_rack(k, V((-1.55, 0, FRONT + .52)))
    # Leafy planter by the door.
    pot = V((2.38, 0, FRONT + .5))
    k.lathe(pot, [(0, 0), (.27, 0), (.33, .3), (.37, .32), (.37, .44), (.3, .44), (0, .38)], "cdb29b", CARVED, 18)
    for y, r, n in ((.42, .3, 16), (.66, .28, 14), (.9, .22, 12), (1.1, .12, 8)):
        for i in range(n):
            a = math.tau * i / n + y * 3
            k.leaf(pot + V((math.cos(a) * r * .4, y, math.sin(a) * r * .4)), V((math.cos(a), k.rng.uniform(.1, .8), math.sin(a))), k.rng.uniform(.24, .34), ["6f9f34", "82b243", "5d8c2c"][i % 3], UP, .52)
    for x, y, z in ((.12, 1.02, .22), (-.16, .8, .27), (.24, .7, .2)):
        k.daisy(pot + V((x, y, z)), .11, V((x, .4, .9)), "f7d84c", "e09a22")
    ivy(k, [(-2.5, .6, FRONT + .16), (-2.4, 1.3, FRONT + .16), (-2.52, 1.9, FRONT + .16), (-2.4, 2.55, FRONT + .16)], 24, .16)
    chimney(k, V((1.35, 3.7, -1.1)), 1.95)
    for z, s in ((-1.55, -1), (.9, 1), (-1.3, 1)):
        window(k, V((s * (half + .02), 1.25, z)), .34, .44, facing(s * math.pi / 2))
    for z, tone in ((-1.9, PINK), (-.3, None), (1.4, VIOLET)):
        k.bush((half + .22, 0, z), .32, 5, FERN, tone, .12)
    return k


def shop_room(k, door):
    """What shows through the open door: shelves, folded cloth and a vest on a stand."""
    c, h, sill, spring, rise = door
    deep = 1.5
    alcove(k, c, h + .12, sill, sill + spring + rise + .06, deep, ["6a4a38", "765341", "5f4231"], SOFT)
    back = FRONT - .12 - deep
    pendant(k, (c + .05, sill + spring + rise, FRONT - .65), .2)
    # Right shelves hold folded cloth. Left shelves hold thread.
    for y in (.62, 1.2, 1.75):
        k.box((c + .8, sill + y, back + .55), (.86, .09, .84), SOFT[1], WOOD, .018)
        k.box((c - .88, sill + y, back + .4), (.62, .08, .6), SOFT[0], WOOD, .018)
    for x in (c + .38, c + 1.2):
        k.box((x, sill + .95, back + .95), (.07, 1.9, .07), OAKS[0], UPRIGHT, .018)
    tones = [("5f86ab", "e7867b"), ("4f6388", "d9606b"), ("e8a13c", "7da487")]
    for y, pair in zip((.65, 1.23, 1.78), tones):
        for i in range(3):
            t = pair[0] if i == 0 else pair[1]
            if y > 1.7 and i > 1:
                continue
            k.box((c + .8 + k.jig(.02), sill + y + .11 + i * .14, back + .62), (.62, .135, .56), t, WOOL, .05, facing(k.jig(.06)), 0, .006)
    for y in (.65, 1.23, 1.78):
        for i in range(3):
            p = V((c - 1.08 + i * .2, sill + y + .04, back + .52))
            k.lathe(p, [(0, 0), (.09, 0), (.09, .035), (.065, .05), (.065, .21), (.09, .225), (.09, .26), (0, .26)], ["d9604f", "6d9fc4", "f3b552", "7fa06d"][(i + int(y * 10)) % 4], FELT, 10)
    k.box((c + .72, sill + .22, back + 1.12), (.66, .4, .42), SOFT[0], WOOD, .03)
    # Vest on a turned stand.
    spot = V((c - .08, sill, FRONT - .72))
    flat = Matrix.Diagonal(V((1, 1, .72)))
    k.lathe(spot, [(0, 0), (.2, 0), (.2, .03), (.06, .07), (.032, .12), (.032, .62), (0, .62)], OAKS[1], WOOD, 12)
    body = [(0, .56), (.21, .56), (.255, .62), (.245, .72), (.21, .9), (.25, 1.06), (.27, 1.18), (.225, 1.29), (.09, 1.35), (.075, 1.42), (0, 1.42)]
    k.lathe(spot, body, "f2dcc0", FELT, 20, flat)
    k.lathe(spot, [(0, 1.41), (.08, 1.41), (.085, 1.46), (.05, 1.5), (0, 1.5)], HONEY[1], WOOD, 14)
    vest = []
    for r, y in ((.325, .66), (.315, .7), (.28, .84), (.255, .92), (.285, 1.06), (.305, 1.18), (.27, 1.27), (.19, 1.33)):
        ring = []
        for i in range(29):
            a = .004 + (math.tau - .008) * i / 28
            neck = max(0, 1 - abs(math.atan2(math.sin(a), math.cos(a))) / .42) if y > 1.05 else 0
            flare = 1 + (.05 * math.sin(a * 9) if y < .75 else 0)
            ring.append(spot + flat @ V((math.sin(a) * r * flare, y - neck * (y - 1.0), math.cos(a) * r * flare)))
        vest.append(ring)
    normals = [[V((p.x - spot.x, 0, p.z - spot.z)).normalized() for p in row] for row in vest]
    k.slab(vest, normals, .03, "f3b93c", WOOL)
    for y in (.86, .98):
        k.ball(spot + V((.03, y, .2)), .022, "8a5a2c", WOOD, (1, 1, .6), 8)


def spool_sign(k):
    """Coral thread spool hung from a curved oak bracket."""
    z = FRONT + .1
    k.box((-.72, 3.52, z), (.15, 1.0, .13), OAKS[2], UPRIGHT, .05, None, 0, .006)
    for y in (3.14, 3.9):
        k.ball((-.72, y, z + .07), .032, IRON, METAL, (1, 1, .6), 8)
    tip = V((-1.72, 3.72, FRONT + .72))
    path = [V((-.74, 3.2, z + .04)), V((-.86, 3.48, z + .1)), V((-1.08, 3.74, z + .24)), V((-1.4, 3.87, z + .42)), V((-1.68, 3.9, z + .58)), V((-1.84, 3.83, z + .66)), V((-1.86, 3.72, z + .67)), V((-1.77, 3.67, z + .63))]
    k.tube(path, lambda t: .085 - .018 * t, OAKS[1], WOOD, 12)
    for i in range(3):
        q = spin(UP, .6 + (i % 2) * math.pi / 2) @ spin(V((1, 0, 0)), math.pi / 2)
        k.hoop(tip + V((0, -.02 - i * .095, 0)), .055, .017, IRON, METAL, q, 6, 12)
    c = V((-1.72, 2.96, FRONT + .72))
    k.box(c + V((.12, .0, -.24)), (.72, .92, .07), OAKS[2], WOOD, .05, facing(-.18), 0, .006)
    k.tube([c + V((0, .54, -.05)), c + V((.1, .42, -.22))], .02, IRON, METAL, 6)
    for y in (-.42, .33):
        k.lathe(c + UP * y, [(0, 0), (.27, 0), (.3, .025), (.3, .075), (.27, .1), (0, .1)], "f3dcb6", WOOD, 22)
    k.lathe(c, [(0, .43), (.07, .43), (.07, .49), (0, .5)], "d9b98f", WOOD, 12)
    k.lathe(c, [(0, -.33), (.2, -.33), (.215, -.28), (.215, .28), (.2, .33), (0, .33)], "cf5a45", WOOL, 20)
    for i in range(17):
        k.hoop(c + UP * (-.3 + i * .0375), .217, .0205, ["e5705a", "dc654f"][i % 2], WOOL, spin(V((0, 0, 1)), k.jig(.035)), 6, 22)
    for a, b in ((-.2, .16), (.18, -.14)):
        k.tube([c + V((math.sin(t) * .243, a + (b - a) * (t + 1.2) / 2.4, math.cos(t) * .243)) for t in [-1.2 + 2.4 * i / 10 for i in range(11)]], .012, "f6b48e", WOOL, 6)


def cloth_rack(k, at):
    """Slanted display box with four bolts and one length pulled over its edge."""
    wide = 1.78
    for i in range(6):
        k.box(at + V((-wide / 2 + wide * (i + .5) / 6, .3, .3)), (wide / 6 - .01, .42, .07), k.pick(SOFT), UPRIGHT, .02, None, 0, .004)
    for y in (.1, .52):
        k.box(at + V((0, y, .33)), (wide + .1, .12, .09), OAKS[1], WOOD, .03, None, 0, .006)
    for s in (-1, 1):
        for y in (.12, .33, .52):
            k.beam(at + V((s * wide / 2, y, -.36)), at + V((s * wide / 2, y, .32)), .18, .07, SOFT[1], WOOD, .025, .005, V((1, 0, 0)))
        k.box(at + V((s * wide / 2, .28, .33)), (.13, .56, .13), OAKS[0], UPRIGHT, .03, None, 0, .006)
        k.beam(at + V((s * wide / 2, .02, -.1)), at + V((s * wide / 2, 1.6, -.38)), .12, .11, OAKS[1], UPRIGHT, .03, .006, V((1, 0, 0)))
    k.box(at + V((0, 1.52, -.37)), (wide + .16, .11, .1), OAKS[0], WOOD, .03, None, 0, .006)
    k.box(at + V((0, .3, -.02)), (wide - .1, .4, .6), "4d2d19", WOOD, .02)
    for x, lean, kind, motif in ((-.64, .02, "navy", None), (-.26, .02, "gingham", None), (.16, .03, "coral", ("fbe3c4", False)), (.56, .04, "cream", ("6f9340", True))):
        cloth_roll(k, at + V((x - lean, .46, .17)), at + V((x + lean, 1.52, -.2)), .205, kind, motif)
    # The teal length falls forward over the front board.
    rows, normals = [], []
    line = [(1.32, .03), (1.05, .13), (.8, .24), (.64, .36), (.54, .435), (.4, .45), (.22, .455), (.1, .47)]
    for j, (y, z) in enumerate(line):
        t = j / (len(line) - 1)
        row, norm = [], []
        for i in range(9):
            u = i / 4 - 1
            x = -.27 - .16 * t + u * (.19 + .1 * t)
            row.append(at + V((x, y, z + .05 * math.cos(u * 1.5) * (1 - t) + .018 * math.sin(u * 5 + 1) * t)))
            norm.append(V((0, .35 if j < 4 else .05, 1)).normalized())
        rows.append(row)
        normals.append(norm)
    k.slab(rows, normals, .035, "6ba7b5", WOOL)
    for j, i in ((1, 3), (2, 6), (4, 2), (5, 6), (6, 3), (6, 7)):
        c, n2 = rows[j][i] + normals[j][i] * .008, normals[j][i]
        for b in range(5):
            way = V((math.sin(b * 1.257), math.cos(b * 1.257), 0))
            k.ball(c + way * .042, .04, "f3efdc", FELT, (.55, .12, 1), 8, Matrix((n2.cross(way), n2, way)).transposed())
