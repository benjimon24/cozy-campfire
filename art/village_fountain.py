# Loaded by village.py. Squirrel fountain from the town hall square study, front at +Z.
from mathutils import noise
RIMSTONE = ["c2aa9e", "b79f97", "cbb2a1", "b8a5a6"]
GREYSTONE = ["7d7684", "8d8590", "736c7c", "958a8c"]
MOSS = ["6d7f1f", "5f711a", "7d8f2a"]
TURF = ["7fa03a", "8fae45", "6c8f30"]
BRONZE = "b06e22"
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
    """Clump of short velvet tufts draped over an edge."""
    side = UP.cross(out).normalized()
    for i in range(330):
        u, v = k.rng.uniform(-1, 1), k.rng.random()
        u *= 1 - .45 * v
        # Over the lip, then down the face.
        p = V(at) + side * u * wide + UP * (.035 * (1 - v)) + (out * (-.13 + .16 * min(1, v * 3))) - UP * high * max(0, v - .25)
        k.ball(p, k.rng.uniform(.012, .023), k.pick(MOSS), FELT, (1, 1, 1), 6)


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
    for i, a in enumerate((-1.5, -1.0, -.42, .58, 1.2, 1.85, 2.6, 3.4, 4.1)):
        c = V((math.sin(a), 0, math.cos(a))) * 1.92 + UP * .1
        k.bush(c, .24, 0, FERN, None, .1)
        for j in range(12):
            t = a + k.jig(.24)
            foot = V((math.sin(t), 0, math.cos(t)))
            k.leaf(foot * 1.93 + UP * .09, foot * .5 + V((k.jig(.6), k.rng.uniform(.5, 1.3), k.jig(.3))), k.rng.uniform(.22, .33), k.pick(FERN), foot + UP * .6, .3)
        for j in range(3):
            t = a + (j - 1) * .125 + k.jig(.02)
            p = V((math.sin(t), 0, math.cos(t))) * k.rng.uniform(1.86, 2.03) + UP * k.rng.uniform(.3, .46)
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
            t = .87 + .13 * depth[loop.vertex_index] / reach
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

    curl = [V(p) for p in ((-.08, .24, 0), (-.2, .33, 0), (-.27, .5, 0), (-.33, .69, 0), (-.46, .8, 0), (-.61, .77, 0), (-.70, .63, 0), (-.68, .47, 0), (-.57, .39, 0), (-.48, .45, 0))]
    path = []
    for i in range(len(curl) - 1):
        a, b, c, d = curl[max(i - 1, 0)], curl[i], curl[i + 1], curl[min(i + 2, len(curl) - 1)]
        for j in range(5):
            t = j / 5
            path.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    path.append(curl[-1])
    girth = lambda t: .09 + .16 * math.sin(math.pi * min(1, t * 1.12 + .02)) ** .7 if t < .87 else max(.05, .13 - .5 * (t - .87))

    def hair(p):
        i = min(range(len(path)), key=lambda n: (path[n] - p).length_squared)
        along = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        d = p - path[i]
        turn = math.atan2(d.z, d.dot(V((-along.y, along.x, 0))))
        return .0062 * math.sin(turn * 17 + i * .3 + 2.2 * noise.noise(p * 7)) * max(0, min(1, (len(path) - 8 - i) / 8))

    melt(k, at, [limb(path, girth)], BRONZE, .016, hair)

    def fur(p):
        # Short engraved strokes that follow the spine.
        along, across = p.x * .55 + p.y * .83, p.x * .83 - p.y * .55
        return .003 * noise.noise(V((along * 9, across * 48, p.z * 48)))

    body = [
        egg((.05, .34, 0), (.225, .245, .2), .5), egg((.19, .48, 0), (.19, .235, .17), -.75), egg((.3, .62, 0), (.14, .17, .14), -.4),
        egg((.36, .85, 0), (.225, .18, .19), .06), egg((.51, .835, 0), (.1, .078, .088)),
        egg((.44, .775, .06), (.09, .07, .07)), egg((.44, .775, -.06), (.09, .07, .07)),
    ]
    for s in (-1, 1):
        body += [
            egg((.06, .27, s * .12), (.14, .17, .085), .35),
            limb([(.1, .2, s * .13), (.05, .11, s * .13), (.0, .05, s * .13)], lambda t: .062 - .014 * t),
            egg((.045, .032, s * .13), (.105, .036, .055)),
            limb([(.33, .6, s * .1), (.43, .53, s * .14), (.53, .55, s * .12), (.62, .59, s * .07)], lambda t: .055 - .018 * t),
            egg((.64, .6, s * .06), (.045, .034, .034)),
        ]
    melt(k, at, body, BRONZE, .015, fur)
    for s, tip, wide in ((1, V((-.07, 1.27, .17)), .12), (-1, V((.40, 1.25, -.16)), .1)):
        root = V((.25 + .12 * (s < 0), .95, s * .09))
        way = tip - root
        side = way.normalized().cross(V((0, 0, 1))).normalized()
        rows, inner = [], []
        for i in range(10):
            t = i / 9
            w = wide * math.sin(math.pi * (.12 + .87 * t) ** .85) + .004
            c = at + root + way * t + V((0, .04 * math.sin(math.pi * t), 0))
            rows.append([c + side * w * math.cos(a) + V((0, 0, 1)) * (.034 * math.sin(a) * (1 if math.sin(a) * s < 0 else .15)) for a in [math.tau * j / 14 for j in range(14)]])
            if 1 <= i <= 8:
                inner.append([c + side * w * .62 * u + V((0, 0, s * .012)) for u in (-1, 0, 1)])
        k.grid(rows, BRONZE, BRASS, True, True, lambda co: (.9, .9, .9, 1))
        k.slab(inner, [[V((0, 0, s))] * 3 for _ in inner], .008, "7a4817", BRASS)
        # Happy closed eye.
        eye = at + V((.395, .865, s * .183))
        k.tube([eye + V((.07 * math.cos(a), .046 * math.sin(a), -s * .012 * abs(math.cos(a)))) for a in [math.pi * (.08 + .84 * i / 8) for i in range(9)]], .0135, SHADE, BRASS, 6)
    k.ball(at + V((.6, .862, 0)), .03, SHADE, BRASS, (1, .8, 1.1), 10)
    k.tube([at + V((.585 - .06 * abs(u), .8 + .022 * u * u, .052 * u)) for u in (-1.2, -.6, 0, .6, 1.2)], .006, SHADE, BRASS, 5)
