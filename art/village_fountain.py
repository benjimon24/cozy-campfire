# Loaded by village.py. Squirrel fountain from the town hall square study, front at +Z.
from mathutils import noise
RIMSTONE = ["c2aa9e", "b79f97", "cbb2a1", "b8a5a6"]
GREYSTONE = ["968d99", "a89da5", "8a8291", "aa9c9b"]
MOSS = ["8a9c26", "788c20", "9dad34", "6b7d1c"]
TURF = ["7fa03a", "8fae45", "6c8f30"]
BRONZE = "a8722c"
SHADE = "5a3516"
WATER, JET = 13, 14
# Turned so no jet hides behind another from the front.
JETS = [math.radians(20) + math.pi / 2 * i for i in range(4)]


def arc_block(k, r0, r1, y0, y1, a0, a1, color, edge=.05, rough=.008, flare=0.):
    """One rounded stone of a ring, with softened ends."""
    rows = []
    mid_r, mid_y = (r0 + r1) / 2, (y0 + y1) / 2
    gap = .012 / r1
    soft = edge / r1
    a0, a1 = a0 + gap, a1 - gap
    jig = [(k.jig(rough), k.jig(rough)) for _ in range(12)]
    n = max(3, round((a1 - a0) * r1 / .14))
    angles = [(a0, .62), (a0 + soft * .35, .88), (a0 + soft, 1)] + [(a0 + soft + (a1 - a0 - soft * 2) * i / n, 1) for i in range(1, n)] + [(a1 - soft, 1), (a1 - soft * .35, .88), (a1, .62)]
    e = edge
    for j, (a, full) in enumerate(angles):
        d = V((math.sin(a), 0, math.cos(a)))
        # Blend the end rows toward the middle so the stone reads as a pillow.
        shape = ((r0, y0 + e), (r0 + e * .3, y0 + e * .3), (r0 + e, y0), (r1 - e, y0), (r1 - e * .3, y0 + e * .3), (r1, y0 + e),
                 (r1, y1 - e), (r1 - e * .3, y1 - e * .3), (r1 - e, y1), (r0 + e, y1), (r0 + e * .3, y1 - e * .3), (r0, y1 - e))
        row = []
        for (r, y), (jr, jy) in zip(shape, jig):
            shrink = (1 - full) * edge
            r += math.copysign(shrink, mid_r - r) + jr * full
            y += math.copysign(shrink, mid_y - y) + jy * full
            r += flare * (1 - (y - y0) / (y1 - y0))
            row.append(d * r + UP * y)
        rows.append(row)
    k.grid(rows, color, CARVED, True, True)


def stone_ring(k, r0, r1, y0, y1, count, colors, edge=.05, flare=0., start=0.):
    cuts, total = [0], 0
    for _ in range(count):
        total += k.rng.uniform(.75, 1.25)
        cuts.append(total)
    last = None
    for a, b in zip(cuts, cuts[1:]):
        color = k.pick([c for c in colors if c != last])
        last = color
        lift = k.jig(.012)
        arc_block(k, r0, r1 + k.jig(.012), y0, y1 + lift, start + a / total * math.tau, start + b / total * math.tau, color, edge, .008, flare)


def moss(k, at, wide, high, out):
    """Velvet cushion draped over an edge, covered in short tapered tufts."""
    side = UP.cross(out).normalized()
    at, seed = V(at), k.rng.random() * 9

    def lie(u, v):
        # Over the lip, then down the face. The hem hangs in uneven lobes.
        drop = high * (1 - .55 * u * u + .16 * math.sin(u * 6 + seed))
        reach = wide * (math.sqrt(1 - ((v - .38) / .78) ** 2) + .06 * math.sin(v * 9 + seed))
        turn = min(1, v / .42)
        fall = max(0, (v - .3) / .7)
        n = (UP * (1 - turn) + out * turn).normalized()
        swell = .05 * math.sqrt(max(0, 1 - u * u)) * math.sqrt(max(0, math.sin(math.pi * min(1, .12 + .85 * v))))
        return at + side * u * reach + out * (-.17 * (1 - turn) + .005) + UP * (.03 - drop * fall - .02 * turn) + n * swell, n
    rows = [[lie(-1 + i / 7, j / 9)[0] for i in range(15)] for j in range(10)]
    k.grid(rows, "66741a", FELT)
    for i in range(int(8200 * wide * (high + .2))):
        u, v = k.rng.uniform(-1, 1), k.rng.random()
        p, n = lie(u, v)
        way = (n + UP * (.25 - .9 * v) + side * (u * .5 + k.jig(.6)) + out * k.jig(.4)).normalized()
        long = k.rng.uniform(.018, .034)
        k.tube([p - n * .008, p + way * long * .55, p + way * long - UP * long * .2], lambda t: .0078 * (1 - .8 * t), k.pick(MOSS), FELT, 3, False)


def grass(k, at, spread, count, tall=.13):
    for _ in range(count):
        a = k.rng.random() * math.tau
        r = spread * math.sqrt(k.rng.random())
        p = V(at) + V((math.cos(a) * r, 0, math.sin(a) * r))
        k.leaf(p, V((k.jig(.6), 1, k.jig(.6))), tall * k.rng.uniform(.7, 1.3), k.pick(TURF), V((k.jig(1), .1, 1)), .15)


def fountain():
    k = Kit("Fountain", 33)
    # Low curb around a planted bed.
    stone_ring(k, 2.06, 2.36, -.05, .2, 27, RIMSTONE, .045)
    k.lathe(V((0, 0, 0)), [(1.5, .0), (2.12, .0), (2.12, .12), (1.95, .135), (1.5, .145)], TURF[0], FELT, 48)
    # Two courses of basin stones. The upper course is wider and paler.
    stone_ring(k, 1.40, 1.70, .06, .425, 15, GREYSTONE, .06, .02)
    stone_ring(k, 1.44, 1.78, .41, .72, 15, RIMSTONE, .075, 0, .13)
    k.lathe(V((0, .1, 0)), [(1.48, 0), (1.5, .44)], "6f6468", LIME, 40)
    k.lathe(V((0, .585, 0)), [(0, -.03), (1.49, -.03), (1.49, 0), (1.0, 0), (.5, 0), (0, 0)], "3aa6bd", WATER, 48)
    # Tapered pedestal.
    stone_ring(k, .2, .57, .5, 1.0, 8, GREYSTONE, .07, .06)
    stone_ring(k, .2, .64, .99, 1.25, 8, RIMSTONE, .065, 0, .3)
    k.lathe(V((0, 1.2, 0)), [(0, 0), (.36, 0), (.42, .02), (.42, .07), (.39, .085), (0, .09)], "a9783f", BRASS, 32)
    for a in JETS:
        out = V((math.sin(a), 0, math.cos(a)))
        path = []
        for i in range(21):
            t = i / 20
            if t < .4:
                a2 = math.pi * (1 - t / .8)
                r, y = .82 + .38 * math.cos(a2), 1.21 + .33 * math.sin(a2)
            else:
                a2 = math.pi / 2 * (1 - (t - .4) / .6)
                r, y = .82 + .38 * math.cos(a2), .56 + .98 * math.sin(a2)
            path.append(out * r + UP * y)
        k.tube(path, lambda t: .044 + .008 * math.sin(t * 9) * (1 - t) + .014 * t, "a8dcf0", JET, 10)
    for a, w, h in ((-.62, .27, .34), (.5, .25, .3), (2.4, .2, .3), (4.0, .18, .25)):
        out = V((math.sin(a), 0, math.cos(a)))
        moss(k, out * 1.78 + UP * .7, w, h, out)
    out = V((math.sin(.35), 0, math.cos(.35)))
    moss(k, out * .62 + UP * 1.24, .17, .16, out)
    # Daisies gather in clusters with open turf between.
    for i, a in enumerate((-1.65, -1.12, -.6, .02, .62, 1.15, 1.7, 2.4, 3.1, 3.9)):
        c = V((math.sin(a), 0, math.cos(a))) * 1.92 + UP * .1
        k.bush(c, .24, 0, FERN, None, .1)
        for j in range(12):
            t = a + k.jig(.24)
            foot = V((math.sin(t), 0, math.cos(t)))
            k.leaf(foot * 1.93 + UP * .09, foot * .5 + V((k.jig(.6), k.rng.uniform(.5, 1.3), k.jig(.3))), k.rng.uniform(.22, .33), k.pick(FERN), foot + UP * .6, .3)
        for j in range(3):
            t = a + (j - 1) * .13 + k.jig(.02)
            p = V((math.sin(t), 0, math.cos(t))) * k.rng.uniform(1.86, 2.03) + UP * k.rng.uniform(.34, .52)
            k.tube([V((p.x, .1, p.z)), p], .011, FERN[1], PLAIN, 5)
            k.daisy(p, .145, V((math.sin(t) * .8, .5, math.cos(t) * .8 + .35)))
    for i in range(64):
        a = math.tau * i / 64
        grass(k, V((math.sin(a), 0, math.cos(a))) * 1.93 + UP * .09, .13, 9, .15)
    squirrel(k, V((.02, 1.285, .02)))
    return k


def melt(k, at, pieces, color, voxel=.017, carve=None):
    """Fuse overlapping shapes into one cast surface, then carve it."""
    temp = Kit("Melt", 5)
    for piece in pieces:
        piece(temp)
    bm = temp.parts["x_0"]
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new("melt")
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new("melt", mesh)
    bpy.context.scene.collection.objects.link(obj)
    remesh = obj.modifiers.new("Fuse", "REMESH")
    remesh.mode, remesh.voxel_size = "VOXEL", voxel
    smooth = obj.modifiers.new("Soften", "SMOOTH")
    smooth.factor, smooth.iterations = .5, 5
    cast = bpy.data.meshes.new_from_object(obj.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    if carve:
        normals = [v.normal.copy() for v in cast.vertices]
        tone = cast.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
        depth = [carve(v.co) for v in cast.vertices]
        reach = max(abs(d) for d in depth) or 1
        # Dark metal settles in the grooves.
        for loop in cast.loops:
            t = .8 + .2 * depth[loop.vertex_index] / reach
            tone.data[loop.index].color_srgb = (t, t, t, 1)
        for v, n, d in zip(cast.vertices, normals, depth):
            v.co += n * d
    for v in cast.vertices:
        v.co = V(at) + v.co
    for p in cast.polygons:
        p.use_smooth = True
    k.bm(color, BRASS).from_mesh(cast)
    bpy.data.objects.remove(obj)


def squirrel(k, at):
    """Leaping bronze squirrel in side view, nose toward +X."""
    def egg(p, size, tilt=0.):
        return lambda t: t.ball(V(p), 1, "x", PLAIN, size, 22, spin(V((0, 0, 1)), tilt))

    def limb(path, r):
        return lambda t: t.tube(path, r, "x", PLAIN, 12)

    curl = [V(p) for p in ((-.06, .2, 0), (-.15, .29, 0), (-.215, .43, 0), (-.215, .59, 0), (-.275, .745, 0), (-.40, .815, 0), (-.545, .77, 0), (-.625, .63, 0), (-.585, .485, 0), (-.475, .455, 0), (-.415, .535, 0), (-.455, .61, 0))]
    path = []
    for i in range(len(curl) - 1):
        a, b, c, d = curl[max(i - 1, 0)], curl[i], curl[i + 1], curl[min(i + 2, len(curl) - 1)]
        for j in range(5):
            t = j / 5
            path.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    path.append(curl[-1])
    # Fullest over the top, then tucked into its own curl.
    size = (.08, .135, .165, .172, .185, .192, .18, .158, .13, .1, .072, .045)

    def girth(t):
        f = t * (len(size) - 1)
        i = min(int(f), len(size) - 2)
        return size[i] + (size[i + 1] - size[i]) * (f - i)

    def hair(p):
        i = min(range(len(path)), key=lambda n: (path[n] - p).length_squared)
        along = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        d = p - path[i]
        turn = math.atan2(d.z, d.dot(V((-along.y, along.x, 0))))
        # Long uneven locks: noise stretched along the tail, never a regular rib.
        turn += .35 * noise.noise(p * 4)
        coil = V((math.cos(turn), math.sin(turn), 0))
        lock = noise.noise(coil * 3.1 + V((0, 0, i * .085))) + .6 * noise.noise(coil * 7.5 + V((4, 0, i * .15)))
        return .017 * max(-1, min(1, lock * 1.5)) * max(.15, min(1, (len(path) - 4 - i) / 14))

    melt(k, at, [limb(path, girth)], BRONZE, .016, hair)

    def fur(p):
        # Short engraved strokes that follow the spine.
        along, across = p.x * .55 + p.y * .83, p.x * .83 - p.y * .55
        return .0045 * noise.noise(V((along * 9, across * 48, p.z * 48)))

    body = [
        egg((.09, .35, 0), (.2, .215, .205), .4), egg((.24, .46, 0), (.285, .235, .215), .7), egg((.38, .61, 0), (.185, .19, .185), .5),
        egg((.42, .76, 0), (.12, .1, .12)),
        egg((.44, .94, 0), (.275, .195, .23), .1), egg((.62, .965, 0), (.13, .095, .115), .2),
        egg((.52, .885, .07), (.13, .09, .1)), egg((.52, .885, -.07), (.13, .09, .1)),
    ]
    for s, plant in ((1, True), (-1, False)):
        body.append(egg((.09, .33, s * .125), (.135, .175, .1), .25))
        if plant:
            body += [limb([(.06, .25, s * .15), (-.03, .15, s * .145), (-.01, .06, s * .14)], lambda t: .075 - .022 * t), egg((.05, .034, s * .14), (.105, .038, .058), -.04)]
        else:
            body += [limb([(.1, .24, s * .15), (.14, .16, s * .145), (.2, .13, s * .14)], lambda t: .07 - .02 * t), egg((.25, .125, s * .14), (.095, .038, .052), .3)]
        body += [
            limb([(.42, .59, s * .12), (.53, .55, s * .16), (.64, .575, s * .14), (.72, .61, s * .1)], lambda t: .062 - .018 * t),
            egg((.745, .605, s * .095), (.052, .036, .04), -.3),
        ]
    melt(k, at, body, BRONZE, .015, fur)
    for s, root, tip, wide in ((1, V((.27, .98, .13)), V((-.09, 1.26, .2)), .115), (-1, V((.40, 1.05, -.12)), V((.27, 1.33, -.19)), .085)):
        way = tip - root
        side = way.normalized().cross(V((0, 0, 1))).normalized()
        rows, inner = [], []
        for i in range(12):
            t = i / 11
            w = wide * math.sin(math.pi * (.1 + .88 * t) ** .9) ** .85 + .005
            c = at + root + way * t + V((-.05 * max(0, t - .8) * 5, .07 * math.sin(math.pi * t) - .06 * max(0, t - .85) * 6, 0))
            rows.append([c + side * w * math.cos(a) + V((0, 0, 1)) * (.05 * math.sin(a) * (1 if math.sin(a) * s < 0 else .5)) for a in [math.tau * j / 16 for j in range(16)]])
            if 1 <= i <= 9:
                inner.append([c + side * w * .62 * u + V((0, 0, s * (.03 - .012 * (1 - u * u)))) for u in (-1, -.5, 0, .5, 1)])
        k.grid(rows, BRONZE, BRASS, True, True, lambda co: (.95, .95, .95, 1))
        k.slab(inner, [[V((0, 0, s))] * 5 for _ in inner], .01, "8f5a24", BRASS)
        # Happy closed eye, brow high and wide.
        lid = []
        for i in range(11):
            a = math.pi * (.06 + .88 * i / 10)
            x, y = .53 + .072 * math.cos(a), .955 + .058 * math.sin(a)
            lid.append(at + V((x, y, s * skin(x, y))))
        k.tube(lid, .0135, SHADE, BRASS, 6)
        grin = []
        for i in range(8):
            x = .60 + .125 * i / 7
            y = .915 - .022 * math.sin(math.pi * min(1, i / 6)) + .012 * (i / 7)
            grin.append(at + V((x, y, s * skin(x, y))))
        k.tube(grin, .0075, SHADE, BRASS, 5)
    k.ball(at + V((.745, 1.0, 0)), .036, SHADE, BRASS, (1, .85, 1.1), 10)


def skin(x, y):
    """Half width of the head at this side-view point."""
    best = 0
    for cx, cy, cz, a, b, c, tilt in ((.44, .94, 0, .275, .195, .23, .1), (.62, .965, 0, .13, .095, .115, .2), (.52, .885, .07, .13, .09, .1, 0)):
        dx, dy = x - cx, y - cy
        u, v = (dx * math.cos(tilt) + dy * math.sin(tilt)) / a, (dy * math.cos(tilt) - dx * math.sin(tilt)) / b
        if u * u + v * v < 1:
            best = max(best, cz + c * math.sqrt(1 - u * u - v * v))
    return max(.02, best - .002)
