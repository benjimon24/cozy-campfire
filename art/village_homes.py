# Loaded by village.py. Four homes from the Lantern Lane and village studies, lane side at +Z.
LEAVES = ["819c70", "6f8b60", "8fa87c", "647f56"]
VIOLETS = ["a292bd", "9483b0", "b09fc8", "9a88a9"]
RUSTS = ["dd8252", "c4643a", "e8935f", "cf7142"]
CORALS = ["df7a6e", "d06a60", "e88a7e", "d87266"]
FRAME = ["8d5f42", "99694b", "80543a"]
PALE = ["d8bfb2", "c9b0ab", "e0c9b8", "cdb8b6"]
CREAM = "f3d6b0"
POSTS = ["a8744a", "9a6840", "b58156"]
MAPLES = ["e25a50", "cf4650", "ec6e5c", "f0855a", "bf3c4a"]
MARIGOLD = ["f2a92a", "f7bb3c", "e89a20"]


def graft(k, sub, turn=None, at=(0, 0, 0)):
    """Move everything in a second kit into this one."""
    turn = turn or Matrix.Identity(3)
    for key, bm in sub.parts.items():
        color, finish = key.split("_")
        for v in bm.verts:
            v.co = V(at) + turn @ v.co
        mesh = bpy.data.meshes.new("fragment")
        bm.to_mesh(mesh)
        bm.free()
        k.bm(color, int(finish)).from_mesh(mesh)
        bpy.data.meshes.remove(mesh)


def tile_roof(k, roof, back, front, rows, count, tiles, thick=.11, vein=None, droop=0., wide=.55, lap=1.5, ridge=True):
    """Overlapping tiles on a ridge that runs along Z. Droop lowers both ends into a dome."""
    mid, deep = (front + back) / 2, (front - back) / 2
    fall = lambda z: -droop * ((z - mid) / deep) ** 2
    full = [roof.at(-roof.length + roof.length * 2 * i / 40) for i in range(41)]
    for i in range(8):
        a, b = back + (front - back) * i / 8, back + (front - back) * (i + 1) / 8
        band(k, (0, fall((a + b) / 2), 0), full, -.1, .0, a, b, FRAME[2], WOOD, .01, None, (0, 0), 0)
    pitch = roof.length / rows
    # Lay the eaves first and the ridge last, so upper tiles lap over lower ones.
    for s in (-1, 1):
        for row in range(rows):
            n = count + row % 2
            for i in range(n):
                z = back + (front - back) * (i + (.5 if row % 2 == 0 else 0)) / count
                half = (front - back) / count * wide * k.rng.uniform(.96, 1.05)
                start, drop = row * pitch - .05, pitch * lap * k.rng.uniform(.95, 1.04)
                drop = min(drop, roof.length + .16 - start)
                twist = k.jig(.05)

                def place(u, v, s=s, z=z, half=half, start=start, drop=drop, twist=twist):
                    p = roof.at(s * max(.001, start + drop * v))
                    q = max(back - .08, min(front + .1, z + u * half + twist * v))
                    return V((p.x, p.y + fall(q), q))
                a, b = roof.at(s * (start + drop * .5)), roof.at(s * (start + drop * .6))
                d = (b - a).normalized() * s
                place.out = V((-d.y, d.x, 0))
                k.shingle(place, thick, thick * .95, k.pick(tiles), FELT, vein, .12 if vein else .3)
    if ridge:
        n = count + 3
        for i in range(n):
            z = back + .15 + (front - back - .3) * i / (n - 1)
            k.box((0, roof.at(0).y + fall(z) + thick, z), (.62, thick * 2, (front - back) / n * 1.12), k.pick(tiles), FELT, .09, spin(V((1, 0, 0)), k.jig(.03)), 0, .012)
    return fall


def overhang(k, roof, front, n, tiles, thick, reach=.95, curl=.5, vein=None, fall=lambda z: 0, back=.6, out=.06, lap=1.25):
    """Large tiles that curl over the open gable, each lapping the one below it."""
    step = roof.length * 2 / n
    order = sorted(range(n), key=lambda i: -abs(i - (n - 1) / 2))
    for rank, i in enumerate(order):
        mid = -roof.length + step * (i + .5)
        side = (i > (n - 1) / 2) - (i < (n - 1) / 2)
        wide = step * .5 * lap * k.rng.uniform(.97, 1.04)
        long = reach * k.rng.uniform(.94, 1.06)

        def place(u, v, mid=mid, wide=wide, side=side, long=long):
            s0 = mid + u * wide
            p = roof.at(s0)
            a, b = roof.at(s0 - .04), roof.at(s0 + .04)
            d = (b - a).normalized()
            up = V((-d.y, d.x, 0))
            t = v * long / reach
            bend = max(0, (t - .3) / .7)
            # The lower edge of each tile rides up on its neighbour.
            tilt = out + .07 * u * side + .03 * (1 - u * u)
            z = front - back + (back + .3) * math.sin(min(1, t) * math.pi / 2)
            return V((p.x, p.y + fall(min(z, front)), z)) + up * (tilt - curl * bend ** 1.7)
        a, b = roof.at(mid - .05), roof.at(mid + .05)
        d = (b - a).normalized()
        place.out = V((-d.y, d.x, .8))
        k.shingle(place, thick, .05, tiles[(i * 2 + i // 3) % len(tiles)], FELT, vein, .12)


def emblem(k, at, size, color):
    """Three flat leaves on a short stem."""
    at = V(at)
    for angle, long in ((0, 1.), (1.05, .82), (-1.05, .82)):
        k.leaf(at, V((math.sin(angle), math.cos(angle), 0)), size * long, color, V((0, 0, 1)), .2)
    k.box(at - UP * size * .22, (size * .1, size * .5, .03), color, FELT, .01)


def walls(k, roof, half, eave, front, back, color, holes=()):
    for s in (-1, 1):
        k.box((s * (half - .09), eave / 2, (front + back) / 2), (.18, eave, front - back - .1), color, WALL, .02, None, 0, .002)
    facade(k, front, half, roof, list(holes), color)
    facade(k, back + .18, half, roof, [], color)


def oval(hw, hh, count=24):
    return [V((-hw * math.cos(math.tau * i / count), hh * math.sin(math.tau * i / count), 0)) for i in range(count + 1)]


def oval_window(k, at, hw, hh, turn=None, wide=.17):
    """Round window with four lit quarters and a carved ring."""
    turn = turn or Matrix.Identity(3)
    at = V(at)
    for grow, z, color, finish in ((1.04, .0, "4a2c18", PLAIN), (.97, .035, "ffd76a", LAMPLIT)):
        ring = oval(hw * grow, hh * grow)[:-1]
        rows = [[at + turn @ (p + V((0, 0, d))) for p in ring] for d in (z - .08, z)]
        k.grid(rows, color, finish, True, True)
    k.box(at + turn @ V((0, 0, .06)), (.075, hh * 2, .07), HONEY[2], UPRIGHT, .02, turn)
    k.box(at + turn @ V((0, -.02, .06)), (hw * 2, .075, .07), HONEY[2], WOOD, .02, turn)
    # Six separate segments, laid round the opening.
    ring = oval(hw, hh, 36)
    for i in range(6):
        band(k, at, ring[i * 6:i * 6 + 7], -.02, wide, -.06, .17, k.pick(FRAME + HONEY[2:]), WOOD, .05, turn, (0, 0), .004)


def lit_window(k, at, half, spring, turn=None, wide=.17):
    """Arched window in the lane's bright yellow."""
    turn = turn or Matrix.Identity(3)
    at = V(at)
    k.arch_solid(at + turn @ V((0, 0, .02)), half, spring, .1, "4a2c18", PLAIN, turn)
    k.arch_solid(at + turn @ V((0, .03, .05)), half - .03, spring - .03, .05, "ffd76a", LAMPLIT, turn)
    k.box(at + turn @ V((0, (spring + half) * .5, .07)), (.075, spring + half, .07), HONEY[2], UPRIGHT, .02, turn)
    k.box(at + turn @ V((0, spring * .86, .07)), (half * 2, .075, .07), HONEY[2], WOOD, .02, turn)
    k.arch_frame(at + turn @ V((0, 0, .06)), half, spring, wide, .24, FRAME + HONEY[2:], 5, 1, None, turn)
    k.box(at + turn @ V((0, -.05, .09)), (half * 2 + wide * 2 + .06, .12, .28), HONEY[2], WOOD, .03, turn, 0, .006)


def lush_box(k, at, wide, petal="fff6e4", heart="f2ab22", count=3):
    """Window box with broad leaves and a few large flowers."""
    at = V(at)
    k.box(at + V((0, -.04, 0)), (wide, .24, .3), FRAME[1], WOOD, .05, None, -.02, .01)
    for i in range(int(wide * 20)):
        x = (k.rng.random() - .5) * wide * 1.05
        k.leaf(at + V((x, .04, .02 + k.jig(.08))), V((k.jig(1.), k.rng.uniform(-.1, .8), k.rng.uniform(.3, 1))), k.rng.uniform(.2, .31), k.pick(FERN), UP, .42)
    for i in range(count):
        x = ((i + .5) / count - .5) * wide * .92
        k.daisy(at + V((x, .17 + k.jig(.05), .2 + k.jig(.03))), .2, V((k.jig(.35), .4, 1)), petal, heart)


def big_lantern(k, at, s=1.):
    """Wall lantern with a hooded top and a ring."""
    at = V(at)
    k.box(at + V((0, .28, .03)) * s, (.13 * s, .3 * s, .08), IRON, METAL, .03)
    k.tube([at + V((0, .34, .05)) * s, at + V((0, .4, .16)) * s, at + V((0, .36, .28)) * s], .035 * s, IRON, METAL, 7)
    c = at + V((0, 0, .3)) * s
    k.lathe(c, [(r * s, h * s) for r, h in ((0, .5), (.07, .48), (.08, .4), (.13, .37), (.3, .22), (.32, .17), (0, .17))], IRON, METAL, 14)
    k.hoop(c + UP * .56 * s, .06 * s, .022 * s, IRON, METAL, spin(V((1, 0, 0)), math.pi / 2), 6, 12)
    k.lathe(c, [(r * s, h * s) for r, h in ((0, .175), (.24, .17), (.19, -.24), (0, -.245))], "ffd060", GLOW, 12)
    for i in range(6):
        d = V((math.cos(math.tau * i / 6), 0, math.sin(math.tau * i / 6)))
        k.tube([c + (d * .25 + UP * .18) * s, c + (d * .2 - UP * .25) * s], .018 * s, IRON, METAL, 5)
    k.lathe(c, [(r * s, h * s) for r, h in ((0, -.23), (.23, -.235), (.23, -.29), (.08, -.31), (0, -.31))], IRON, METAL, 14)


def post(k, at, high, r=.11):
    """Round fence post with a domed, pale top."""
    at = V(at)
    lean = spin(V((1, 0, 0)), k.jig(.03)) @ spin(V((0, 0, 1)), k.jig(.03))
    k.lathe(at, [(0, 0), (r * 1.04, 0), (r, high * .5), (r * 1.02, high - .04), (r * .85, high), (0, high + .012)], k.pick(POSTS), UPRIGHT, 12, lean)
    k.lathe(at + lean @ V((0, high + .003, 0)), [(0, 0), (r * .72, 0), (r * .6, .014), (0, .02)], "d3a272", WOOD, 12, lean)


def rail_fence(k, points, high=.62, rails=(.24, .46), r=.105):
    points = [V(p) for p in points]
    for p in points:
        post(k, p, high * k.rng.uniform(.95, 1.06), r)
    for a, b in zip(points, points[1:]):
        for y in rails:
            k.tube([a.lerp(b, t) + UP * (y + k.jig(.012)) for t in (0, .33, .66, 1)], .05, k.pick(POSTS), WOOD, 8)


def rope_fence(k, points, high=.7):
    points = [V(p) for p in points]
    for p in points:
        post(k, p, high * k.rng.uniform(.95, 1.06), .125)
    for a, b in zip(points, points[1:]):
        path = [a.lerp(b, i / 10) + UP * (high * .72 - .5 * (a - b).length * .32 * math.sin(math.pi * i / 10)) for i in range(11)]
        twist(k, path, .036)
        for p in (a, b):
            for h in (-.03, .03):
                k.hoop(p + UP * (high * .72 + h), .125, .03, ROPE, FELT, None, 6, 14)


def twist(k, path, r):
    """Two strands wound round each other."""
    fine = []
    for a, b in zip(path, path[1:]):
        fine += [a.lerp(b, i / 4) for i in range(4)]
    fine.append(path[-1])
    for phase in (0, math.pi):
        out = []
        for i, p in enumerate(fine):
            t = phase + i * .9
            along = (fine[min(i + 1, len(fine) - 1)] - fine[max(i - 1, 0)]).normalized()
            side = along.cross(UP).normalized()
            out.append(p + (side * math.cos(t) + side.cross(along) * math.sin(t)) * r * .55)
        k.tube(out, r * .75, ROPE, FELT, 6)


def flagstones(k, x0, x1, z0, z1, high, colors):
    """Rounded step made of two or three stones."""
    x = x0
    while x < x1 - .05:
        w = k.rng.uniform(.5, .72)
        e = x1 if x1 - x - w < .4 else x + w
        k.box(((x + e) / 2, high / 2, (z0 + z1) / 2), (e - x - .015, high, z1 - z0), k.pick(colors), CARVED, .05, None, 0, .01)
        x = e


def carrot(k, at, s):
    at = V(at)
    k.lathe(at, [(0, -.12 * s), (.1 * s, -.1 * s), (.15 * s, 0), (.155 * s, .1 * s), (.11 * s, .17 * s), (0, .19 * s)], "f0801f", FELT, 12)
    for y in (.02, .1):
        k.hoop(at + UP * y * s, .152 * s, .008, "cf6414", FELT, None, 4, 14)
    for i in range(5):
        a = math.tau * i / 5 + k.jig(.3)
        lean = V((math.cos(a) * .35, 1, math.sin(a) * .35)).normalized()
        base, tip = at + UP * .16 * s, at + UP * .16 * s + lean * .34 * s * k.rng.uniform(.85, 1.2)
        k.tube([base, tip], .018 * s, "5f8f33", PLAIN, 5)
        for b in range(3):
            d = V((math.cos(b * 2.1 + a) * .6, .7, math.sin(b * 2.1 + a) * .6))
            k.leaf(tip - lean * .06 * b * s, d, .19 * s, k.pick(["5f9438", "72a644", "4f8230"]), UP, .6)


def watering_can(k, at, s=1.):
    at = V(at)
    tin = "8094a2"
    k.lathe(at, [(r * s, h * s) for r, h in ((0, 0), (.2, 0), (.21, .03), (.18, .28), (.19, .31), (.15, .33), (0, .33))], tin, METAL, 18)
    k.tube([at + V(p) * s for p in ((.15, .08, 0), (.28, .16, 0), (.4, .33, 0))], lambda t: (.045 - .015 * t) * s, tin, METAL, 8)
    k.lathe(at + V((.42, .35, 0)) * s, [(0, 0), (.035 * s, 0), (.075 * s, .06 * s), (0, .07 * s)], tin, METAL, 12, spin(V((0, 0, 1)), -.9))
    k.tube([at + V(p) * s for p in ((-.17, .08, 0), (-.32, .14, 0), (-.33, .3, 0), (-.18, .3, 0))], .022 * s, tin, METAL, 7)
    k.tube([at + V((math.cos(t) * .15, .32 + math.sin(t) * .2, 0)) * s for t in [math.pi * i / 8 for i in range(9)]], .02 * s, tin, METAL, 7)


def bunny_mailbox(k, at):
    at = V(at)
    k.box(at + V((0, .36, 0)), (.13, .72, .13), FRAME[1], UPRIGHT, .03, None, 0, .006)
    k.box(at + V((0, .7, 0)), (.42, .07, .4), FRAME[0], WOOD, .02)
    c = at + V((0, .74, 0))
    k.arch_solid(c + V((0, 0, .27)), .24, .2, .54, "f1dcc0", FELT, None, 14)
    k.arch_solid(c + V((0, .05, .285)), .165, .15, .02, "d95f42", FELT, None, 12)
    k.box(c + V((0, .24, .295)), (.2, .035, .02), "33201a", PLAIN, .006)
    carrot_tag = c + V((.02, .12, .3))
    k.ball(carrot_tag, .045, "f2a92a", FELT, (.6, 1.1, .3), 8, spin(V((0, 0, 1)), -.7))
    head = c + V((-.01, .55, .03))
    k.ball(head, .16, "f7e6cd", FELT, (1.05, .92, .95), 14)
    k.ball(head - UP * .13, .13, "f7e6cd", FELT, (1.15, .6, .9), 12)
    for s in (-1, 1):
        tilt = spin(V((0, 0, 1)), -s * .2)
        k.ball(head + V((s * .08, .23, 0)), .15, "f7e6cd", FELT, (.36, 1, .3), 10, tilt)
        k.ball(head + V((s * .08, .225, .028)), .11, "ee9d92", FELT, (.32, 1, .22), 10, tilt)
        k.ball(head + V((s * .065, .02, .14)), .02, "2a1c18", METAL, (1, 1.1, .6), 8)
    k.ball(head + V((0, -.03, .155)), .028, "f0913a", FELT, (1.2, .8, .8), 8)
    k.leaf(c + V((-.245, .14, .05)), V((0, .5, 1)), .13, "e8a23a", V((-1, 0, 0)), .4)


def barrel(k, at, r, high):
    """Bulging barrel with two hoops."""
    at = V(at)
    n = 13
    for i in range(n):
        rows = []
        for h in (0, .15, .35, .5, .65, .85, 1):
            q = r * (.84 + .16 * math.sin(math.pi * h))
            a, b = math.tau * (i + .03) / n, math.tau * (i + .97) / n
            rows.append([at + V((math.sin(t) * (q + d), h * high, math.cos(t) * (q + d))) for t, d in ((a, -.05), (a, -.008), (a + .06, 0), (b - .06, 0), (b, -.008), (b, -.05))])
        k.grid(rows, SOFT[i % 3], UPRIGHT, True, True)
    k.lathe(at, [(0, high * .88), (r * .82, high * .88), (0, high * .9)], "4a2c18", PLAIN, 14)
    for h in (.22, .76):
        k.lathe(at + UP * high * h, [(r * (.86 + .15 * math.sin(math.pi * h)), -.035), (r * (.9 + .15 * math.sin(math.pi * h)), -.03), (r * (.9 + .15 * math.sin(math.pi * h)), .03), (r * (.86 + .15 * math.sin(math.pi * h)), .035)], "8a6a58", METAL, 26)


def bouquet(k, at, spread, petals, heart, count=11, size=.15):
    """Mound of large flowers over broad leaves."""
    at = V(at)
    for i in range(30):
        a = i * 2.4
        k.leaf(at + V((math.cos(a), 0, math.sin(a))) * spread * .4, V((math.cos(a), k.rng.uniform(-.1, .9), math.sin(a))), spread * k.rng.uniform(.65, .95), k.pick(FERN), UP, .42)
    for i in range(count):
        a, q = i * 2.4, math.sqrt((i + .4) / count)
        k.daisy(at + V((math.cos(a) * q * spread, spread * (.95 - q * q * .5), math.sin(a) * q * spread)), size, V((math.cos(a) * q, .75, .45 + math.sin(a) * q)), k.pick(petals), heart)


def maple_leaf(k, at, out, tip, size, color, thick=.018):
    """Five-lobed leaf with a raised middle."""
    out = V(out).normalized()
    tip = V(tip)
    tip = tip - out * tip.dot(out)
    tip = tip.normalized() if tip.length > .01 else out.orthogonal().normalized()
    side = tip.cross(out)
    shape = [(0, 1.), (12, .72), (20, .74), (29, .42), (43, .62), (55, .95), (66, .64), (75, .66), (86, .36), (103, .52), (114, .7), (127, .45), (150, .3), (174, .26)]
    ring = shape + [(-a, r) for a, r in reversed(shape[1:])]
    bm = k.bm(color, FELT)
    at = V(at)
    loops = []
    for lift in (thick, 0):
        loops.append([bm.verts.new(at + (tip * math.cos(math.radians(a)) + side * math.sin(math.radians(a))) * r * size + out * (lift + size * (.1 - .22 * r * r))) for a, r in ring])
    top, low = bm.verts.new(at + out * (thick + size * .06)), bm.verts.new(at + out * size * .04)
    n = len(ring)
    for i in range(n):
        j = (i + 1) % n
        for f in ((top, loops[0][i], loops[0][j]), (low, loops[1][j], loops[1][i]), (loops[0][i], loops[1][i], loops[1][j], loops[0][j])):
            bm.faces.new(f).smooth = True


def leafy_arch(k, path, count, spread):
    """Broad leaves heaped along a beam."""
    path = [V(p) for p in path]
    for i in range(count):
        t = (i + .5) / count * (len(path) - 1)
        j = min(int(t), len(path) - 2)
        p = path[j].lerp(path[j + 1], t - j) + V((k.jig(spread), k.jig(spread * .4) + .04, k.jig(spread)))
        k.leaf(p, V((k.jig(1), k.rng.uniform(-.5, .7), k.rng.uniform(.1, 1))), k.rng.uniform(.2, .32), k.pick(FERN), UP, .5)


def wisteria(k, at, long, colors):
    """Hanging cone of blossom."""
    at = V(at)
    long *= 1.25
    n = int(long * 52)
    for i in range(n):
        t = (i + .5) / n
        r = .15 * (1 - t) ** .55 + .012
        a = i * 2.4
        k.ball(at + V((math.cos(a) * r, -t * long, math.sin(a) * r)), .088 * (1 - .45 * t), colors[min(2, int(t * 2.2 + k.rng.random() * .9))], FELT, (1, .85, 1), 6)


def spike(k, foot, high, lean, colors):
    """Lavender stem with whorls of buds."""
    foot = V(foot)
    top = foot + V((lean, high, k.jig(.06)))
    k.tube([foot, top], .014, FERN[1], PLAIN, 5)
    for i in range(26):
        t = i / 25
        r = .095 * math.sin(math.pi * (.2 + .78 * t)) + .012
        a = i * 2.4
        k.ball(foot.lerp(top, .45 + .58 * t) + V((math.cos(a) * r, 0, math.sin(a) * r)), .066 * (1.1 - .4 * t), k.pick(colors), FELT, (1, 1.15, 1), 6)


def rabbit_home():
    k = Kit("RabbitHome", 61)
    half, eave, front, back = 2.45, 1.95, 2.0, -2.0
    roof = Ogee(2.86, eave - .1, 4.1, ((0, 1), (.2, .965), (.42, .85), (.62, .65), (.8, .41), (.93, .17), (1, .0)))
    walls(k, roof, half, eave, front, back, CREAM)
    # Large felt leaves cover the dome and hang over the front arch.
    fall = tile_roof(k, roof, back - .3, front + .16, 4, 4, LEAVES, .16, "a3b27a", .22, .58, 1.5, False)
    overhang(k, roof, front + .2, 8, LEAVES, .16, 1.1, .74, "a3b27a", fall, out=.1, lap=1.32)
    # A second, staggered row above it hides the tops of the front leaves.
    overhang(k, roof, front - .42, 7, LEAVES[::-1], .16, 1.05, .34, "a3b27a", fall, out=.27, lap=1.3)
    for i in range(5):
        z = back + (front - back) * (i + .3) / 5

        def cap(u, v, z=z, i=i):
            q = z - .1 + v * 1.2
            p = roof.at(u * .62 + .05 * (-1) ** i)
            return V((p.x, p.y + fall(max(back - .3, min(q, front + .16))) + .16 + .2 * max(0, min(1, q + .6)), q))
        cap.out = UP
        k.shingle(cap, .12, .07, LEAVES[i % 4], FELT, "a3b27a", .12)
    # Thick timber arch in three lengths, resting on corner posts.
    arch = [roof.at(-roof.length + .22 + (roof.length - .22) * 2 * i / 42) for i in range(43)]
    for i, tone in ((0, FRAME[1]), (1, FRAME[0]), (2, FRAME[1])):
        band(k, (0, fall(front), 0), arch[i * 14:i * 14 + 15], -.6, -.12, front - .06, front + .2, tone, WOOD, .12, None, (0, 0), .002)
    for s in (-1, 1):
        k.box((s * (half + .02), .92, front - .02), (.28, 1.84, .32), FRAME[2], UPRIGHT, .06, None, 0, .02)
        k.box((s * (half + .08), 1.8, front + .08), (.52, .24, .36), FRAME[1], WOOD, .06, None, 0, .01)
        for z, tone in ((-1.3, None), (.2, VIOLET)):
            k.bush((s * (half + .2), 0, z), .32, 5, FERN, tone, .12)
        lit_window(k, V((s * (half + .0), .95, -.4)), .32, .36, facing(s * math.pi / 2))
    # Door on the right, round window on the left, lantern between.
    at = V((.98, .1, front + .0))
    plank_door(k, at, Matrix.Identity(3), .66, .98, ["7d8a58", "727f50", "88945f"], False)
    k.arch_frame(at + V((0, 0, .06)), .66, .98, .27, .34, FRAME, 5, 2)
    emblem(k, at + V((0, 1.05, .09)), .3, "f4e3a6")
    for s in (-1, 1):
        k.lathe(at + V((s * .46, .68, .07)), [(0, 0), (.09, 0), (.1, .03), (.06, .05), (.085, .09), (.05, .14), (0, .145)], GOLD, METAL, 14, spin(V((1, 0, 0)), math.pi / 2))
    oval_window(k, (-1.32, 1.22, front + .02), .52, .5, None, .22)
    lush_box(k, (-1.3, .56, front + .24), 1.5)
    oval_window(k, (.62, 2.68, front + .02), .37, .38, None, .16)
    lush_box(k, (.62, 2.1, front + .24), 1.3, count=4)
    big_lantern(k, (-.2, 1.62, front), .92)
    maple_leaf(k, (2.06, 1.62, front + .02), (0, 0, 1), (.3, 1, 0), .19, "b07a40")
    tower(k, (-.72, 3.6, .25), 1.3)
    # Stone steps, carrot bed, fence and letterbox.
    flagstones(k, .2, 1.76, front + .02, front + .52, .1, PALE)
    flagstones(k, .34, 1.62, front + .5, front + .86, .05, PALE)
    k.bush((2.4, 0, front + .4), .34, 6, FERN, None, .13)
    k.bush((-2.62, 0, front + .2), .4, 0, FERN)
    return k


def tower(k, at, high):
    """Short chimney of large pale blocks."""
    at = V(at)
    rows = max(3, round(high / .36))
    for row in range(rows):
        y = at.y + (row + .5) * high / rows
        for face in range(4):
            turn = facing(math.pi / 2 * face)
            split = .58 if (row + face) % 2 else .4
            for lo, hi in ((0, split), (split, 1)):
                w = (hi - lo) * .92
                k.box(V((at.x, y, at.z)) + turn @ V((-.46 + (lo + hi) * .46, 0, .36)), (w - .012, high / rows - .014, .26), k.pick(PALE), CARVED, .075, turn, 0, .012)
    top = at.y + high
    k.box((at.x, top, at.z), (.6, .1, .6), "5b5048", STONE, .03)
    for face in range(4):
        turn = facing(math.pi / 2 * face)
        for s in (-1, 1):
            k.box(V((at.x, top + .15, at.z)) + turn @ V((s * .29, 0, .44)), (.58, .34, .3), k.pick(PALE), CARVED, .09, turn, 0, .014)


def lavender_home():
    k = Kit("LavenderHome", 72)
    front, back, end = 1.9, -1.9, 2.4
    eave = 2.05
    # The ridge runs along the lane, so the body is built turned and grafted in.
    body = Kit("Body", 73)
    roof = Ogee(front + .42, eave - .2, 4.5, ((0, 1), (.12, .92), (.35, .665), (.6, .385), (.82, .16), (.94, .045), (1, .0)))
    walls(body, roof, front, eave, end, -end, CREAM)
    tile_roof(body, roof, -end - .3, end + .3, 5, 6, VIOLETS, .13, None, 0, .52, 1.36)
    n = 11
    reach = roof.length + .06
    for z0, z1 in ((end + .1, end + .46), (-end - .46, -end - .1)):
        for i in range(n):
            a, b = -reach + reach * 2 * i / n, -reach + reach * 2 * (i + 1.02) / n
            pts = [roof.at(a + (b - a) * j / 5) for j in range(6)]
            slope = (.04, .04) if i == n // 2 else ((.05, 0) if i < n // 2 else (0, .05))
            band(body, (0, 0, body.jig(.012)), pts, -.08, .18 + body.jig(.012), z0, z1, body.pick(VIOLETS), FELT, .09, None, slope, .008)
        inside = [roof.at(-roof.length + .1 + (roof.length - .1) * 2 * i / 40) for i in range(41)]
        z = end if z0 > 0 else -end
        band(body, (0, 0, 0), inside, -.3, -.07, z - .05 if z > 0 else z - .17, z + .17 if z > 0 else z + .05, FRAME[1], WOOD, .05)
    graft(k, body, facing(math.pi / 2))
    # Half-timbered gable ends with a tall lit window.
    for s in (-1, 1):
        turn = facing(s * math.pi / 2)
        o = V((s * end, 0, 0))
        k.box(o + V((s * .05, 3.72, 0)), (.16, .95, .14), FRAME[0], UPRIGHT, .03, turn)
        k.box(o + V((s * .05, 3.3, 0)), (1.5, .17, .15), FRAME[0], WOOD, .03, turn, 0, .008)
        lit_window(k, o + V((0, 2.3, 0)), .34, .38, turn, .15)
        k.box(o + V((s * .05, 2.0, 0)), (3.8, .2, .16), FRAME[1], WOOD, .04, turn, 0, .01)
        lit_window(k, o + V((0, .8, 0)), .34, .42, turn)
        k.bush((s * (end + .24), 0, -.9), .34, 6, FERN, VIOLET if s > 0 else None, .13)
        k.bush((s * (end + .24), 0, .6), .3, 5, FERN, None if s > 0 else VIOLET, .13)
    for x in (-end, -.42, end):
        k.box((x, eave / 2, front + .01), (.24, eave, .24), FRAME[0 if x else 1], UPRIGHT, .045, None, 0, .014)
    k.box((0, eave - .04, front + .04), (end * 2 + .2, .2, .2), FRAME[1], WOOD, .04, None, 0, .01)
    for x0, x1 in ((-end, end),):
        course(k, V((x0, 0, front + .02)), V((x1, 0, front + .02)), .3, PALE)
    # Dormer in the front slope.
    small = Kit("Dormer", 74)
    hood = Ogee(.86, .62, 1.42, ((0, 1), (.2, .84), (.5, .5), (.8, .16), (1, 0)))
    walls(small, hood, .62, .7, .0, -1.5, CREAM)
    tile_roof(small, hood, -1.5, .14, 2, 3, VIOLETS, .075, None, 0, .54, 1.35)
    for i in range(7):
        r2 = hood.length + .04
        a, b = -r2 + r2 * 2 * i / 7, -r2 + r2 * 2 * (i + 1.02) / 7
        band(small, (0, 0, 0), [hood.at(a + (b - a) * j / 5) for j in range(6)], -.06, .19, .04, .28, small.pick(VIOLETS), FELT, .07, None, (0, 0), .006)
    band(small, (0, 0, 0), [hood.at(-hood.length + .05 + (hood.length - .05) * 2 * i / 30) for i in range(31)], -.2, -.05, -.04, .12, FRAME[1], WOOD, .035)
    lit_window(small, V((0, .16, 0)), .25, .34, None, .12)
    lush_box(small, V((0, .02, .2)), .95, "c9a5ec", "f2ab22", 3)
    graft(k, small, Matrix.Diagonal(V((1.4, 1.42, 1.35))), (1.0, 2.5, 1.72))
    # Lit arched window, lantern and planters.
    lit_window(k, (1.2, .72, front + .02), .43, .5, None, .24)
    lush_box(k, (1.2, .54, front + .26), 1.35, count=3)
    big_lantern(k, (.12, 1.2, front), .72)
    # Wisteria porch over the front door.
    plank_door(k, V((-1.42, .06, front)), Matrix.Identity(3), .52, .98, ["8a5a38", "7d4f30", "966642"], False)
    for x in (-2.28, -.56):
        k.box((x, 1.0, front + .92), (.19, 2.0, .19), FRAME[0], UPRIGHT, .045, None, 0, .016)
        k.beam((x, 2.08, front - .05), (x, 2.0, front + 1.12), .15, .15, FRAME[1], out=V((1, 0, 0)))
        k.beam((x, 1.55, front + .92), (x + (.34 if x < -1 else -.34), 1.95, front + .92), .1, .1, FRAME[2])
    for z in (.92, .45):
        k.beam((-2.62, 2.12, front + z), (-.22, 2.12, front + z), .15, .15, FRAME[1])
    leafy_arch(k, [(-2.36, 2.2, front + .95), (-1.4, 2.28, front + .8), (-.1, 2.2, front + .85)], 90, .2)
    leafy_arch(k, [(-.5, 2.2, front + .3), (.35, 2.0, front + .16)], 26, .13)
    for i, (x, l) in enumerate(((-2.5, .5), (-2.12, .34), (-1.78, .5), (-1.42, .26), (-1.06, .4), (-.7, .56), (-.3, .44))):
        wisteria(k, (x, 2.1, front + .98 + k.jig(.08)), l, ["9076c6", "a98bdc", "caa6ea"] if i % 3 else ["a688d4", "bf9ee4", "e0bce8"])
    vine(k, V((-2.3, 0, front + 1.03)), 1.9, .22)
    flagstones(k, -2.0, -.84, front + .02, front + .52, .06, PALE)
    rail_fence(k, [(.98, 0, front + .95), (1.6, 0, front + .95), (2.3, 0, front + .95)], .6)
    k.bush((1.55, 0, front + .5), .3, 5, FERN, None, .12)
    tower(k, (-1.35, 3.6, .1), 1.5)
    k.box((-1.35, 5.47, .1), (.62, .1, .62), "cf8a5c", CARVED, .04)
    return k


def chair(k, at, turn):
    """Bent-back chair with a leaf cushion."""
    at = V(at)
    q = facing(turn)
    wood = lambda: k.pick([HONEY[1], HONEY[2], SOFT[0]])
    k.lathe(at + UP * .36, [(0, 0), (.21, 0), (.235, .025), (.22, .055), (0, .06)], HONEY[1], WOOD, 18)
    for x in (-1, 1):
        for z in (-1, 1):
            k.tube([at + q @ V((x * .14, .37, z * .14)), at + q @ V((x * .18, .0, z * .18))], .032, wood(), UPRIGHT, 8)
    arch = [V((-.2 * math.cos(math.pi * i / 12), .1 + .42 * math.sin(math.pi * i / 12) ** .8, 0)) for i in range(13)]
    k.tube([at + q @ (V((p.x, .38 + p.y, -.18 - p.y * .16))) for p in arch], .034, HONEY[1], WOOD, 8)
    for x in (-.1, 0, .1):
        k.tube([at + q @ V((x, .4, -.18)), at + q @ V((x * 1.1, .84 - abs(x) * .5, -.26))], .02, wood(), UPRIGHT, 6)
    lean = q @ spin(V((1, 0, 0)), -.25)
    rows = []
    for i in range(9):
        v = i / 8 * 2 - 1
        rows.append([at + UP * .58 + q @ V((0, 0, -.1)) + lean @ V((u * .16 * (1 + .1 * v * v), v * .16 * (1 + .1 * u * u), .06 * (1 - u ** 4) * (1 - v ** 4))) for u in [j / 4 - 1 for j in range(9)]])
    k.slab(rows, [[lean @ V((0, 0, 1))] * 9] * 9, .07, "f7e6cf", WOOL)
    k.sprig(at + UP * .57 + q @ V((0, 0, -.1)) + lean @ V((0, 0, .065)), .13, "e58a55", FELT, lean)


def tea_table(k, at):
    at = V(at)
    k.lathe(at + UP * .46, [(0, 0), (.46, 0), (.49, .03), (.475, .07), (0, .075)], HONEY[2], WOOD, 26)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        k.box(at + V((math.cos(a) * .3, .23, math.sin(a) * .3)), (.1, .46, .1), HONEY[0], UPRIGHT, .025, facing(-a), 0, .005)
    top = at + UP * .54
    # Runner hangs to a point at the front.
    rows = []
    for i in range(12):
        t = i / 11
        flat = min(1, t / .55)
        hang = max(0, (t - .55) / .45)
        wide = .13 * (1 if hang < .6 else max(.04, 1 - (hang - .6) / .4))
        rows.append([top + V((u * wide, .012 - hang * .3, -.42 + flat * .92)) for u in (-1, -.33, .33, 1)])
    k.slab(rows, [[V((0, 1, .4)).normalized()] * 4] * 12, .014, "f7e6cf", WOOL)
    k.sprig(top + V((0, -.16, .52)), .1, "e08a50", FELT)
    pot = top + V((0, .015, 0))
    k.lathe(pot, [(0, 0), (.09, 0), (.13, .05), (.145, .11), (.12, .18), (.075, .215), (0, .22)], "fbf3e6", METAL, 20)
    k.lathe(pot + UP * .215, [(0, 0), (.08, 0), (.06, .035), (.02, .05), (.03, .08), (0, .095)], "fbf3e6", METAL, 16)
    k.tube([pot + V(p) for p in ((-.12, .08, 0), (-.2, .1, 0), (-.22, .17, 0), (-.27, .19, 0))], lambda t: .032 - .014 * t, "fbf3e6", METAL, 8)
    k.tube([pot + V((.12 + .1 * math.sin(math.pi * i / 8), .05 + .12 * i / 8, 0)) for i in range(9)], .016, "fbf3e6", METAL, 7)
    k.sprig(pot + V((0, .1, .145)), .07, "d9a23c", FELT)
    for x, z, c in ((-.3, .14, "f0913a"), (.3, .12, "fbf3e6")):
        p = top + V((x, .01, z))
        k.lathe(p, [(0, 0), (.09, .004), (.105, .02), (0, .018)], "fbf3e6", METAL, 16)
        k.lathe(p + UP * .018, [(0, 0), (.04, 0), (.065, .06), (.055, .06), (0, .04)], c, METAL, 14)
        k.hoop(p + V((.07, .05, 0)), .022, .008, c, METAL, spin(V((1, 0, 0)), math.pi / 2), 5, 10)


def pip_home():
    k = Kit("PipHome", 83)
    lift = .3
    half, eave, front, back = 2.35, 2.25, 1.45, -1.45
    roof = Ogee(2.75, eave - .3, 4.85, ((0, 1), (.1, .945), (.3, .74), (.55, .455), (.8, .19), (.94, .045), (1, -.01)))
    walls(k, roof, half, eave, front, back, CREAM)
    tile_roof(k, roof, back - .3, front + .34, 4, 4, RUSTS, .2, "eba878", 0, .56, 1.42)
    overhang(k, roof, front + .3, 8, RUSTS, .17, .95, .24, "e39a66", out=.12, lap=1.3)
    # Heavy rafters under the front tiles, with a king post and collar.
    for s in (-1, 1):
        run = [roof.at(s * (.0 + roof.length * 1.0 * i / 20)) for i in range(21)]
        if s < 0:
            run.reverse()
        band(k, (0, 0, 0), run, -.42, -.11, front - .04, front + .27, FRAME[1 if s < 0 else 0], WOOD, .06, None, (0, 0), .01)
    k.box((0, 4.08, front + .05), (.24, .78, .2), FRAME[0], UPRIGHT, .04, None, 0, .012)
    k.box((0, 3.66, front + .07), (2.0, .22, .2), FRAME[1], WOOD, .04, None, 0, .014)
    lit_window(k, (.0, 2.62, front + .02), .33, .42, None, .19)
    for s in (-1, 1):
        shutter(k, V((s * .76, 2.58, front + .06)), .36, .8)
    lush_box(k, (0, 2.47, front + .24), 1.1, count=0)
    k.box((0, 2.3, front + .06), (half * 2, .2, .2), FRAME[1], WOOD, .04, None, 0, .012)
    for x in (-half + .06, 1.36, half - .06):
        k.box((x, 1.12, front + .02), (.24, 2.2, .2), FRAME[2], UPRIGHT, .04, None, 0, .014)
    # Door with a gold maple leaf. Window and lantern on either side.
    at = V((.72, lift, front))
    plank_door(k, at, Matrix.Identity(3), .5, .95, ["8f5a36", "84502f", "9b6640"], False)
    k.arch_frame(at + V((0, 0, .06)), .5, .95, .2, .32, FRAME, 5, 2)
    maple_leaf(k, at + V((0, .92, .1)), (0, 0, 1), (0, 1, 0), .27, "f0a83a", .03)
    lit_window(k, (-.72, .82, front + .02), .36, .42, None, .19)
    shutter(k, V((-1.46, .8, front + .06)), .34, .76)
    lush_box(k, (-.72, .7, front + .24), 1.1, count=0)
    big_lantern(k, (1.8, 1.12, front), .78)
    # Porch: two posts, a log beam, rafters and a plank floor.
    deep = 1.55
    for x in (-2.3, 2.3):
        k.box((x, 1.02, front + deep), (.25, 2.04, .25), FRAME[0], UPRIGHT, .055, None, 0, .02)
        k.beam((x, 1.55, front + deep), (x - math.copysign(.42, x), 1.98, front + deep), .13, .13, FRAME[1])
        k.beam((x, 2.22, front), (x, 2.12, front + deep + .22), .19, .19, FRAME[1], out=V((1, 0, 0)))
    k.tube([V((-2.68, 2.13, front + deep)), V((-.9, 2.16, front + deep)), V((.9, 2.15, front + deep)), V((2.62, 2.13, front + deep))], .135, FRAME[1], WOOD, 12)
    for x in (-2.685, 2.625):
        k.ball((x, 2.13, front + deep), .11, "c99665", WOOD, (.12, 1, 1), 12)
    for x in (-1.4, -.4, .6, 1.5):
        k.beam((x, 2.3, front), (x, 2.27, front + deep + .16), .12, .12, k.pick(FRAME), out=V((1, 0, 0)))
    n = 9
    for i in range(n):
        z = front + .08 + (deep + .15) * (i + .5) / n
        x = -2.45
        while x < 2.4:
            w = k.rng.uniform(1.1, 1.8)
            e = 2.45 if 2.45 - x - w < .5 else x + w
            k.box(((x + e) / 2, lift - .03, z), (e - x - .015, .07, (deep + .15) / n - .012), k.pick(["b9835a", "ad774f", "c49068"]), WOOD, .015, None, 0, .002)
            x = e
    k.box((0, (lift - .06) / 2, front + deep * .5), (4.8, lift - .06, deep + .1), FRAME[2], WOOD, .02)
    # Bulbs on a cord.
    hang = [V((-2.2, 2.0, front + deep + .14)), V((-1.35, 1.92, front + deep + .16)), V((-.45, 1.95, front + deep + .16)), V((.5, 1.98, front + deep + .16)), V((1.4, 1.93, front + deep + .16)), V((2.2, 2.0, front + deep + .14))]
    for a, b in zip(hang, hang[1:]):
        k.tube([a.lerp(b, i / 8) - UP * .12 * math.sin(math.pi * i / 8) for i in range(9)], .018, "e8b85a", FELT, 6)
    for p in hang[1:-1]:
        k.lathe(p, [(0, .04), (.03, .04), (.035, -.03), (.075, -.05), (.08, -.1), (0, -.1)], IRON, METAL, 12)
        k.lathe(p - UP * .23, [(0, .15), (.08, .145), (.15, .06), (.165, -.02), (.13, -.12), (.05, -.165), (0, -.17)], "ffd76a", GLOW, 14)
    # Red leaves blown onto the porch beam.
    for i in range(30):
        x = -2.6 + 1.9 * k.rng.random() ** 1.2 if i % 3 else k.rng.uniform(-.6, 2.4)
        maple_leaf(k, (x, 2.3 + k.jig(.05), front + deep + k.jig(.24)), (k.jig(.5), .9, .55), (k.jig(1), -.2, 1), k.rng.uniform(.28, .42), k.pick(MAPLES))
    for x, z in ((-1.9, 2.05), (1.95, 2.2), (1.4, 2.12), (-.5, 2.0)):
        maple_leaf(k, (x, .035, front + z + .1), (k.jig(.15), 1, .1), (k.jig(1), 0, 1), .2, k.pick(MAPLES))
    for make, spot, turn in ((tea_table, (-1.02, lift, front + 1.0), 0), (chair, (-1.88, lift, front + .84), .85), (chair, (-.2, lift, front + .78), -.85)):
        piece = Kit("Tea", 84)
        make(piece, (0, 0, 0)) if make is tea_table else make(piece, (0, 0, 0), turn)
        graft(k, piece, Matrix.Diagonal(V((1.24, 1.2, 1.24))), spot)
    barrel(k, (-1.98, lift, front + .3), .27, .62)
    bouquet(k, (-1.98, lift + .62, front + .3), .33, MARIGOLD, "d97f1c", 9, .18)
    barrel(k, (1.92, lift, front + .95), .34, .5)
    bouquet(k, (1.92, lift + .48, front + .95), .38, ["ee6a48", "f07e58", "e55a3c"], "f7c445", 10, .2)
    rope_fence(k, [(-2.5, 0, front + 1.95), (-1.75, 0, front + 2.02), (-.95, 0, front + 2.02), (-.2, 0, front + 1.98)], .56)
    rope_fence(k, [(1.55, 0, front + 1.98), (2.3, 0, front + 1.98)], .56)
    flagstones(k, .1, 1.35, front + deep + .14, front + deep + .42, .225, PALE)
    flagstones(k, .05, 1.4, front + deep + .4, front + deep + .68, .145, PALE)
    flagstones(k, 0, 1.45, front + deep + .66, front + deep + .94, .065, PALE)
    tower(k, (1.5, 3.15, .1), 2.2)
    for s in (-1, 1):
        lit_window(k, V((s * half, 1.0, -.2)), .32, .4, facing(s * math.pi / 2))
        k.bush((s * (half + .22), 0, -.9), .32, 6, FERN, MARIGOLD if s < 0 else PINK, .12)
        k.bush((s * (half + .22), 0, .7), .3, 5, FERN, None, .12)
    return k


def shutter(k, at, wide, high):
    at = V(at)
    for i in range(3):
        k.box(at + V(((i - 1) * wide / 3, high / 2, 0)), (wide / 3 - .01, high, .06), FRAME[i], UPRIGHT, .016, None, 0, .004)
    for y in (.18, .8):
        k.box(at + V((0, high * y, .045)), (wide * .96, .085, .05), FRAME[2], WOOD, .015)


def maple():
    """Red maple beside Pip's porch."""
    k = Kit("Maple", 94)
    bark = "6b4634"
    trunk = [V((0, -.05, 0)), V((.12, .5, .05)), V((.08, 1.0, .1)), V((-.1, 1.5, .1)), V((-.14, 2.2, .02))]
    k.tube(trunk, lambda t: .3 - .15 * t + .16 * max(0, .25 - t), bark, UPRIGHT, 12)
    for i in range(5):
        a = math.tau * i / 5 + .4
        k.tube([V((math.cos(a) * .12, .3, math.sin(a) * .12)), V((math.cos(a) * .32, .08, math.sin(a) * .32)), V((math.cos(a) * .52, -.03, math.sin(a) * .52))], lambda t: .13 - .08 * t, bark, UPRIGHT, 8)
    crowns = [(V((-.1, 3.75, -.1)), 1.0), (V((-1.35, 3.0, .7)), .8), (V((1.25, 3.05, .1)), .85), (V((.2, 2.75, 1.15)), .72), (V((.1, 2.8, -.95)), .8)]
    for c, r in crowns:
        k.tube([trunk[2], trunk[2].lerp(c, .5) - UP * .1, c - UP * r * .3], lambda t: .15 - .07 * t, bark, UPRIGHT, 8)
        k.ball(c, r * .6, "9c2834", FELT, (1, .8, 1), 14)
        n = int(30 * r * r)
        for i in range(n):
            y = 1 - 1.75 * (i + .5) / n
            q, a = math.sqrt(max(0, 1 - y * y)), i * 2.4
            d = V((math.cos(a) * q, y, math.sin(a) * q))
            maple_leaf(k, c + V((d.x, d.y * .82, d.z)) * r * k.rng.uniform(.82, 1.0), d + UP * .35, d * .3 - UP * .9 + V((k.jig(.5), 0, k.jig(.5))), k.rng.uniform(.78, 1.05), MAPLES[min(4, int(k.rng.random() * 3.2) if y > -.2 else 4 if k.rng.random() < .6 else 1)])
    for i in range(12):
        a, r = i * 2.4, k.rng.uniform(.5, 1.5)
        maple_leaf(k, (math.cos(a) * r, .02, math.sin(a) * r), (k.jig(.2), 1, k.jig(.2)), (k.jig(1), 0, k.jig(1)), .2, k.pick(MAPLES))
    return k


def tall_sunflower(k, at, high):
    at = V(at)
    top = at + V((k.jig(.08), high, k.jig(.04)))
    k.tube([at, at.lerp(top, .5) + V((k.jig(.03), 0, 0)), top], .024, FERN[1], PLAIN, 6)
    for i in range(5):
        p = at.lerp(top, .2 + .14 * i)
        k.leaf(p, V(((-1) ** i, .25, .5)), .24, k.pick(FERN), UP, .62)
    sunflower(k, top, .24, V((k.jig(.3), .25, 1)))


def hilltop_home():
    k = Kit("HilltopHome", 95)
    half, eave, front, back = 2.4, 2.0, 1.9, -1.9
    roof = Ogee(2.86, eave - .18, 4.2, ((0, 1), (.18, .955), (.38, .78), (.57, .5), (.74, .29), (.89, .13), (.97, .02), (1, -.03)))
    walls(k, roof, half, eave, front, back, "f7e9da")
    tile_roof(k, roof, back - .3, front + .32, 4, 5, CORALS, .11, None, 0, .55, 1.45)
    n = 11
    reach = roof.length + .06
    for i in range(n):
        a, b = -reach + reach * 2 * i / n, -reach + reach * 2 * (i + 1.02) / n
        band(k, (0, 0, k.jig(.012)), [roof.at(a + (b - a) * j / 5) for j in range(6)], -.08, .26 + (.05 if i == n // 2 else k.jig(.012)), front + .1, front + .48, k.pick(CORALS), FELT, .09, None, (0, 0) if i == n // 2 else ((.05, 0) if i < n // 2 else (0, .05)), .008)
    for a, b in ((V((-half, 0, front + .02)), V((-.1, 0, front + .02))), (V((1.75, 0, front + .02)), V((half, 0, front + .02)))):
        course(k, a, b, .4, PALE)
    for s in (-1, 1):
        course(k, V((s * (half + .02), 0, back)), V((s * (half + .02), 0, front)), .4, PALE)
        lit_window(k, V((s * half, .95, -.2)), .34, .4, facing(s * math.pi / 2))
        k.bush((s * (half + .22), 0, -.9), .32, 6, FERN, PINK if s < 0 else VIOLET, .12)
    oval_window(k, (0, 2.85, front + .02), .4, .4, None, .19)
    at = V((.82, .06, front))
    plank_door(k, at, Matrix.Identity(3), .56, 1.0, ["a06a3e", "935d34", "ad784a"], False)
    k.arch_frame(at + V((0, 0, .06)), .56, 1.0, .22, .32, FRAME, 5, 2)
    emblem(k, at + V((0, 1.05, .09)), .26, "f4d68a")
    k.ball(at + V((-.36, .68, .12)), .07, GOLD, METAL)
    lit_window(k, (-1.05, .78, front + .02), .46, .46, None, .2)
    lush_box(k, (-1.05, .62, front + .25), 1.4, "f3a6b4", "f7c445", 4)
    big_lantern(k, (-.1, 1.22, front), .7)
    flagstones(k, .2, 1.44, front + .02, front + .5, .06, PALE)
    for x, z, h in ((-2.1, .42, 1.25), (-1.72, .55, 1.0), (-1.3, .46, .82), (1.9, .42, 1.2), (2.25, .5, .98)):
        tall_sunflower(k, (x, 0, front + z), h)
    k.bush((-1.6, 0, front + .5), .34, 6, FERN, None, .12)
    k.bush((2.05, 0, front + .5), .3, 5, FERN, PINK, .12)
    rail_fence(k, [(-2.45, 0, front + .72), (-1.85, 0, front + .78), (-1.2, 0, front + .78)], .56)
    rail_fence(k, [(1.75, 0, front + .95), (2.45, 0, front + .82)], .56)
    for x, z, tone in ((-2.5, .3, PINK), (2.55, .25, VIOLET), (2.62, -.3, None)):
        k.bush((x, 0, front + z), .28, 7, FERN, tone, .13)
    # Broad, squat chimney.
    stack = Kit("Stack", 96)
    tower(stack, (0, 0, 0), 1.45)
    graft(k, stack, Matrix.Diagonal(V((1.28, 1.08, 1.28))), (1.3, 2.95, .5))
    return k


def carrot_bed():
    """Fenced vegetable patch with a watering can."""
    k = Kit("CarrotBed", 101)
    bed = V((0, 0, -.08))
    k.lathe(bed, [(0, 0), (1, 0), (.97, .07), (.6, .11), (0, .12)], "5b3826", FELT, 26, Matrix.Diagonal(V((1.0, 1, .44))))
    for i in range(22):
        a, q = i * 2.4, math.sqrt(i / 22) * .9
        k.ball(bed + V((math.cos(a) * q, .1, math.sin(a) * q * .42)), k.rng.uniform(.05, .09), k.pick(["6b442f", "4d2e1f"]), FELT, (1, .6, 1), 6)
    for x, z, s in ((-.72, .02, .95), (-.3, .16, 1.05), (.05, -.05, 1.15), (.42, .14, .95), (-.5, -.22, .85)):
        carrot(k, bed + V((x, .2, z)), s * .92)
    watering_can(k, bed + V((.86, .04, .18)), .95)
    rail_fence(k, [(-1.1, 0, -.5), (-1.08, 0, .32), (-.36, 0, .48), (.4, 0, .48), (1.14, 0, .3), (1.24, 0, -.42)], .42, (.14, .3))
    bouquet(k, (-.74, .1, -.42), .2, MARIGOLD, "d97f1c", 6, .14)
    return k


def mailbox():
    k = Kit("Mailbox", 102)
    bunny_mailbox(k, (0, 0, 0))
    return k


def lavender_planter():
    k = Kit("LavenderPlanter", 103)
    trough = V((0, 0, 0))
    for i in range(6):
        k.box(trough + V((-.45 + i * .18, .17, .19)), (.17, .34, .06), SOFT[i % 3], UPRIGHT, .02, spin(V((1, 0, 0)), .12), 0, .004)
        k.box(trough + V((-.45 + i * .18, .17, -.19)), (.17, .34, .06), SOFT[i % 3], UPRIGHT, .02, spin(V((1, 0, 0)), -.12), 0, .004)
    for s in (-1, 1):
        k.box(trough + V((s * .54, .17, 0)), (.06, .34, .44), SOFT[1], UPRIGHT, .02)
    k.box(trough + V((0, .33, 0)), (1.18, .07, .5), SOFT[0], WOOD, .025)
    for i in range(26):
        k.leaf(trough + V((k.jig(.5), .34, k.jig(.18))), V((k.jig(.9), k.rng.uniform(.2, 1), k.jig(.9))), k.rng.uniform(.18, .3), k.pick(FERN), UP, .4)
    for i, (x, h) in enumerate(((-.48, .56), (-.24, .8), (.02, .98), (.27, .84), (.5, .6), (-.36, .5), (.14, .62))):
        spike(k, trough + V((x, .34, .1 if i > 4 else k.jig(.08))), h, x * .35, ["7a5fd0", "8f74e0", "6a50bd"])
    return k


def washing_line():
    k = Kit("WashingLine", 104)
    a, b = V((-.8, 0, 0)), V((.8, 0, 0))
    for p in (a, b):
        k.box(p + UP * .95, (.15, 1.9, .15), FRAME[0], UPRIGHT, .035, None, 0, .01)
        k.box(p + UP * 1.68, (.3, .08, .09), HONEY[1], WOOD, .02)
    line = lambda t: a.lerp(b, t) + UP * (1.68 - .2 * math.sin(math.pi * t))
    k.tube([line(i / 14) for i in range(15)], .018, ROPE, FELT, 6)
    for t, tone in ((.2, "f6e8d2"), (.5, "b79be0"), (.8, "f6e8d2")):
        c, rows = line(t), []
        for i in range(9):
            v = i / 8
            rows.append([c + V(((j / 8 - .5) * (.4 + .04 * v), -.42 * v - .02 * math.sin(math.pi * j / 8) * (1 - v), .025 * math.sin(j * 1.6 + t * 9) * v + .02)) for j in range(9)])
        k.slab(rows, [[V((0, 0, 1))] * 9] * 9, .022, tone, WOOL)
        for s in (-1, 1):
            k.box(line(t + s * .1) + V((0, .02, .03)), (.03, .12, .05), HONEY[1], UPRIGHT, .008)
    rail_fence(k, [(-.95, 0, .32), (-.32, 0, .32), (.32, 0, .32), (.95, 0, .32)], .5)
    return k


def tea_set():
    """Table for two, with cushioned chairs."""
    k = Kit("TeaSet", 105)
    for make, spot, turn in ((tea_table, (0, 0, .06), 0), (chair, (-.8, 0, -.12), .85), (chair, (.74, 0, -.16), -.85)):
        piece = Kit("Tea", 84)
        make(piece, (0, 0, 0)) if make is tea_table else make(piece, (0, 0, 0), turn)
        graft(k, piece, Matrix.Diagonal(V((1.24, 1.2, 1.24))), spot)
    return k


def flower_barrel():
    k = Kit("FlowerBarrel", 106)
    barrel(k, (0, 0, 0), .34, .5)
    bouquet(k, (0, .48, 0), .38, ["ee6a48", "f07e58", "e55a3c"], "f7c445", 10, .2)
    return k
