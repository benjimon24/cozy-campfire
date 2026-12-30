"""Street furniture for Riverbend: lamps, fences, beds, carts, signs and bunting.

Runs inside village.py. Lamps, fences, beds, the handcart, tubs and bunting follow the
village studies in references/drafts/village. No study shows a street sign, so the
signpost and lane sign are proposals built from the same carved oak and leaf emblem.
"""
BRONZED = "4a3a36"
CLOTHS = ["f0ae4a", "9fcfd2", "ec8f86", "7fa9d6", "f3dfba"]
SPRUCE = ["3f7a55", "35694a", "4b8a60"]


def letters(k, text, at, size, color, turn=None):
    """Raised painted words, centred on a board."""
    curve = bpy.data.curves.new("words", 'FONT')
    curve.body, curve.size = text, size
    curve.align_x, curve.align_y = 'CENTER', 'CENTER'
    curve.extrude, curve.resolution_u = .008, 3
    obj = bpy.data.objects.new("words", curve)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.update()
    mesh = bpy.data.meshes.new_from_object(obj.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    temp = bmesh.new()
    temp.from_mesh(mesh)
    # Crisp edges keep the flat faces of each letter evenly lit.
    bmesh.ops.split_edges(temp, edges=[e for e in temp.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > .8])
    k.place(temp, at, turn, color, PLAIN)
    bpy.data.objects.remove(obj)
    bpy.data.curves.remove(curve)
    bpy.data.meshes.remove(mesh)


def plaque(k, at, outline, deep, color, turn=None, edge=.03):
    """Thick board cut to an outline, with rounded edges."""
    temp = bmesh.new()
    front = [temp.verts.new((x, y, deep / 2)) for x, y in outline]
    back = [temp.verts.new((x, y, -deep / 2)) for x, y in outline]
    temp.faces.new(front)
    temp.faces.new(back[::-1])
    for i in range(len(outline)):
        j = (i + 1) % len(outline)
        temp.faces.new((front[j], front[i], back[i], back[j]))
    bmesh.ops.bevel(temp, geom=list(temp.edges), offset=edge, segments=2, profile=.5, affect='EDGES', clamp_overlap=True)
    k.place(temp, at, turn, color, WOOD)


def lamp_post():
    """Tall iron lamp with a hooded lantern, about twice Rabbit's height."""
    k = Kit("LampPost", 301)
    k.lathe((0, 0, 0), [(0, 0), (.2, 0), (.21, .05), (.2, .12), (.155, .16), (.15, .34), (.17, .38), (.165, .43), (.105, .48), (.08, .62), (.068, 1.2), (.062, 1.72), (.085, 1.76), (.085, 1.81), (.06, 1.85), (.075, 1.9), (.16, 1.96), (.17, 2.0), (0, 2.0)], BRONZED, METAL, 16)
    k.lathe((0, 2.0, 0), [(0, 0), (.125, 0), (.19, .40), (0, .41)], "ffd060", GLOW, 6)
    for i in range(6):
        d = V((math.cos(math.tau * i / 6), 0, math.sin(math.tau * i / 6)))
        k.tube([UP * 1.99 + d * .135, UP * 2.41 + d * .205], .017, BRONZED, METAL, 6)
    k.lathe((0, 2.40, 0), [(0, 0), (.25, 0), (.265, .03), (.25, .07), (.13, .19), (.085, .22), (.09, .25), (.05, .29), (.055, .33), (0, .37)], BRONZED, METAL, 12)
    return k


def fence_posts(k, high, r, dark=False):
    # Posts sit .8 apart with half a gap at each end, so pieces join evenly.
    for x in (-.8, 0, .8):
        tall, z = high * k.rng.uniform(.96, 1.05), k.jig(.015)
        if dark:
            k.lathe((x, 0, z), [(0, 0), (r * 1.06, 0), (r, tall * .5), (r * .98, tall - .05), (r * .86, tall), (0, tall)], k.pick(["80512f", "8a5934", "764a2c"]), UPRIGHT, 14)
            k.lathe((x, tall - .012, z), [(0, 0), (r * .84, 0), (r * .8, .03), (0, .036)], "dba66c", WOOD, 14)
        else:
            post(k, (x, 0, z), tall, r)
        for i in range(5):
            k.leaf(V((x + k.jig(.13), 0, .08 + k.jig(.05))), V((k.jig(.6), 1, k.rng.uniform(.1, .8))), k.rng.uniform(.12, .2), k.pick(["7fa03a", "93b348", "6c8f30"]), UP, .2)


def rope_rail():
    k = Kit("RopeRail", 302)
    fence_posts(k, .86, .13, True)
    drop = lambda t: .64 - .27 * math.sin(math.pi * t)
    for a, t0, t1 in ((-1.6, .5, 1), (-.8, 0, 1), (0, 0, 1), (.8, 0, .5)):
        n = 10
        twist(k, [V((a + .8 * t, drop(t), 0)) for t in (t0 + (t1 - t0) * i / n for i in range(n + 1))], .042)
    for x in (-.8, 0, .8):
        for h in (.60, .665):
            k.hoop((x, h, 0), .134, .034, ROPE, FELT, None, 6, 14)
    return k


def post_rail():
    k = Kit("PostRail", 303)
    fence_posts(k, .58, .105)
    for a, b in ((-1.2, -.8), (-.8, 0), (0, .8), (.8, 1.2)):
        k.tube([V((a + (b - a) * t, .36 + (0 if abs(a + (b - a) * t) == 1.2 else k.jig(.012)), 0)) for t in (0, .5, 1)], .055, POSTS[1], WOOD, 9)
    for x in (-.8, 0, .8):
        k.ball((x + .01, .37, .104), .022, "5a3520", WOOD, (.8, 1.2, .5), 8)
    return k


def curb(k, wide, deep, count):
    """Low oval of rounded stones around raised soil."""
    for i in range(count):
        a, b = math.tau * i / count, math.tau * (i + 1) / count
        p, q = V((math.cos(a) * wide, 0, math.sin(a) * deep)), V((math.cos(b) * wide, 0, math.sin(b) * deep))
        k.box((p + q) * .5 + UP * .07, ((q - p).length * .95, .18 * k.rng.uniform(.85, 1.15), .2), k.pick(RIMSTONE), CARVED, .06, facing(-math.atan2(q.z - p.z, q.x - p.x)), 0, .012)
    k.lathe((0, 0, 0), [(0, .0), (.96, .0), (.9, .12), (.5, .2), (0, .22)], "6f8f34", FELT, 24, Matrix.Diagonal(V((wide, 1, deep))))


def blades(k, at, spread, count, tall):
    """Upright strap leaves."""
    for i in range(count):
        a = i * 2.4
        d = V((math.cos(a), 0, math.sin(a)))
        k.leaf(V(at) + d * spread * k.rng.random(), d * .45 + UP, tall * k.rng.uniform(.7, 1.1), k.pick(["4f8a36", "5f9a3e", "447a30"]), d + UP * .2, .16)


def mophead(k, at, size, out, colors):
    """Hydrangea head: a dome covered in four-petalled florets."""
    at, out = V(at), V(out).normalized()
    k.ball(at, size * .84, shade_of(colors[1], .8), PLAIN, (1, .92, 1), 12)
    n = 17
    for i in range(n):
        y = 1 - 1.5 * (i + .5) / n
        q, a = math.sqrt(1 - y * y), i * 2.4 + 1
        d = V((math.cos(a) * q, y, math.sin(a) * q))
        turn = UP.rotation_difference(d).to_matrix() @ facing(i * 1.3)
        color = k.pick(colors)
        for j in range(4):
            k.ball(at + d * size * .86 + turn @ (facing(math.pi / 2 * j) @ V((size * .22, 0, 0))), size * .245, color, PLAIN, (1, .38, .86), 6, turn @ facing(math.pi / 2 * j))
        if y > -.1:
            k.ball(at + d * size * .92, size * .06, "f7e3c0", PLAIN, (1, 1, 1), 5)


def shade_of(color, f):
    return "".join("%02x" % int(int(color[i:i + 2], 16) * f) for i in (0, 2, 4))


def hydrangea(k, at, spread, heads, colors):
    at = V(at)
    for i in range(int(110 * spread)):
        a = i * 2.4
        d = V((math.cos(a), 0, math.sin(a)))
        small_leaf(k, at + d * spread * .5 * k.rng.random() + UP * .08, d + UP * k.rng.uniform(.1, 1.1), spread * k.rng.uniform(.55, .8), k.pick(["3f7a34", "4c8a3c", "376b2f", "5b9845"]), UP, .5)
    for i in range(heads):
        a, q = i * 2.4 + .6, math.sqrt((i + .3) / heads) * .8
        p = at + V((math.cos(a) * q * spread, spread * (.98 - .5 * q * q), math.sin(a) * q * spread))
        mophead(k, p, .165 * k.rng.uniform(.9, 1.12), (0, 1, 0), colors)


def hydrangea_bed():
    k = Kit("HydrangeaBed", 304)
    hydrangea(k, (-.18, 0, -.02), .7, 10, MUM)
    for x, z, n, tall in ((.6, -.16, 13, .6), (.86, .1, 9, .42), (-.86, -.04, 9, .44)):
        blades(k, (x, 0, z), .16, n, tall)
    bouquet(k, (.72, -.02, .16), .3, ["fff3df"], "f2ab22", 7, .15)
    for x, z in ((.3, .46), (.02, .56), (-.72, .4), (-.46, .5), (-.96, .16)):
        k.leaf((x, .02, z), (k.jig(1), .4, 1), .2, k.pick(FERN), UP, .4)
        k.daisy((x, .2 + k.jig(.03), z), .15, (k.jig(.4), .8, .6))
    return k


def daisy_bed():
    k = Kit("DaisyBed", 305)
    curb(k, .86, .48, 15)
    blades(k, (0, .16, -.16), .4, 16, .36)
    bouquet(k, (-.32, .1, .02), .36, ["fff3df"], "f2ab22", 9, .16)
    bouquet(k, (.36, .1, .04), .33, PINK, "f7c445", 7, .15)
    return k


def daisy_tub():
    k = Kit("DaisyTub", 306)
    barrel(k, (0, 0, 0), .33, .42)
    bouquet(k, (0, .4, 0), .4, ["fff3df"], "f2ab22", 12, .17)
    return k


def flower_pots():
    """Three clay pots, as outside the shops in the study."""
    k = Kit("FlowerPots", 307)
    for x, z, r, petals, heart in ((-.34, .04, .21, ["fff3df"], "f2ab22"), (.2, -.12, .24, PINK, "f7c445"), (.36, .28, .16, MARIGOLD, "b8641c")):
        k.lathe((x, 0, z), [(0, 0), (r * .72, 0), (r * .98, r * 1.4), (r * 1.12, r * 1.42), (r * 1.12, r * 1.7), (r * .95, r * 1.72), (0, r * 1.6)], k.pick(["c9764e", "bf6b46", "d38660"]), FELT, 18)
        bouquet(k, (x, r * 1.5, z), r * 1.15, petals, heart, 6, r * .62)
    return k


def small_leaf(k, at, toward, length, color, up, wide, shape=((0, .3), (.4, 1), (.75, .72), (1, .06))):
    """Leaf with a third of the faces of Kit.leaf, for plants built from hundreds."""
    along = V(toward).normalized()
    side = along.cross(up)
    side = side.normalized() if side.length > .01 else V((1, 0, 0))
    out = side.cross(along).normalized()
    if out.dot(up) < 0:
        out = -out
    rows, normals = [], []
    for t, w in shape:
        w *= length * wide
        mid = V(at) + along * length * t + out * length * .2 * math.sin(math.pi * t)
        rows.append([mid - side * w + out * w * .22, mid - out * length * .025, mid + side * w + out * w * .22])
        normals.append([out] * 3)
    k.slab(rows, normals, length * .035, color, PLAIN)


def leafy_ball(k, c, r, count, greens, length):
    """Round puff of small leaves that overlap like scales."""
    c = V(c)
    k.ball(c, r * .93, shade_of(greens[0], .74), FELT, (1, .94, 1), 14)
    for i in range(count):
        y = 1 - 1.75 * (i + .5) / count
        q, a = math.sqrt(max(0, 1 - y * y)), i * 2.4 + k.jig(.25)
        d = V((math.cos(a) * q, y, math.sin(a) * q))
        fall = (UP - d * d.y)
        small_leaf(k, c + V((d.x, d.y * .94, d.z)) * r * .93 + fall * length * .4, d * k.rng.uniform(.25, .55) - fall + V((k.jig(.35), k.jig(.2), k.jig(.35))), length * k.rng.uniform(.85, 1.15), shade_of(greens[0], .82) if y < -.1 else k.pick(greens), d, .56, ((0, .5), (.35, 1), (.75, .88), (1, .3)))


def round_bush():
    """Cloud of leafy puffs with a flowering skirt."""
    k = Kit("RoundBush", 308)
    greens = ["7fa534", "8fb43e", "9dc04b", "86ab39"]
    for c, r, n in (((-.04, .4, .02), .36, 60), ((-.06, .66, -.12), .33, 84), ((-.46, .42, -.06), .28, 64), ((.38, .5, -.1), .29, 68), ((.58, .22, .08), .22, 44), ((-.3, .24, .27), .25, 54), ((.14, .28, .3), .26, 56), ((-.62, .18, .14), .18, 34)):
        leafy_ball(k, c, r, int(n * 1.7), greens, .1)
    for x, z in ((-.54, .32), (-.3, .52), (.12, .55), (.46, .36)):
        k.leaf((x, .02, z), (k.jig(.6), .5, 1), .2, k.pick(FERN), UP, .4)
        k.daisy((x, .17 + k.jig(.03), z + .06), .12, (k.jig(.4), .6, 1))
    return k


def little_pine():
    """Spruce with five plump tiers of felt boughs."""
    k = Kit("LittlePine", 309)
    k.tube([V((0, -.05, 0)), V((.02, .5, 0)), V((0, 1., 0))], lambda t: .15 - .05 * t, "6b4634", UPRIGHT, 10)
    tiers = [(.42, .84, .72), (.86, .7, .66), (1.27, .56, .6), (1.64, .42, .54), (1.96, .28, .5)]
    for i, (y, r, high) in enumerate(tiers):
        k.lathe((0, y, 0), [(0, .06), (r * .7, .02), (r * .93, .05), (r * .86, .16), (r * .5, high * .62), (r * .1, high), (0, high)], shade_of(SPRUCE[1], .8), FELT, 18)
        for row, (h, q) in enumerate(((.08, .92), (.24, .7), (.42, .44))):
            n = max(6, int(21 * r * q + 4))
            for j in range(n):
                a = math.tau * (j + .5 * (row % 2) + .3 * i) / n + k.jig(.05)
                d = V((math.cos(a), 0, math.sin(a)))
                size = (.24 + .16 * r) * k.rng.uniform(.92, 1.08)
                out = (d + UP * .75).normalized()
                small_leaf(k, d * r * q * .82 + UP * (y + h * high / .6 + .13), d * .62 - UP * .7, size, shade_of(k.pick(SPRUCE), (.92, 1., 1.08)[row]), out, .66)
    k.lathe((0, 2.38, 0), [(0, 0), (.075, .02), (.05, .14), (0, .22)], SPRUCE[2], FELT, 10)
    return k


def bow(k, at, size, color):
    at = V(at)
    for s in (-1, 1):
        k.ball(at + V((s * size * .8, size * .25, 0)), size * .75, color, FELT, (1.1, .62, .5), 10, spin(V((0, 0, 1)), s * .45))
        k.tube([at, at + V((s * size * .5, -size * .5, size * .3)), at + V((s * size * .9, -size * 1.3, size * .35))], size * .2, color, FELT, 6)
    k.ball(at, size * .36, color, FELT, (1, 1, .8), 8)


def handcart():
    """Two-wheeled delivery cart from the market study."""
    k = Kit("Handcart", 310)
    dark = ["86644a", "795a43", "8f6d50"]
    k.box((0, .46, 0), (1.12, .06, .7), dark[1], WOOD, .015)
    for z in (-1, 1):
        for y, high in ((.54, .2), (.76, .2)):
            k.box((0, y, z * .36), (1.2, high, .075), k.pick(dark), WOOD, .03, None, 0, .007)
        k.tube([V((.2, .47, z * .27)), V((.9, .5, z * .27)), V((1.5, .56, z * .27))], lambda t: .058 + .008 * t, "b98350", WOOD, 11)
    for s in (-1, 1):
        for y in (.54, .76):
            k.beam((s * .58, y, -.35), (s * .58, y, .35), .2, .075, k.pick(dark), WOOD, .03, .006, V((1, 0, 0)))
        for z in (-1, 1):
            k.box((s * .58, .7, z * .37), (.13, .5, .13), dark[1], UPRIGHT, .035, None, 0, .006)
    k.tube([V((1.4, .55, -.3)), V((1.4, .55, .3))], .04, "a87244", WOOD, 9)
    k.beam((.78, .46, 0), (.84, .02, 0), .1, .1, dark[1], out=V((1, 0, 0)))
    k.beam((.8, .46, -.3), (.8, .46, .3), .08, .08, dark[1], out=V((1, 0, 0)))
    k.tube([V((-.1, .41, -.5)), V((-.1, .41, .5))], .05, dark[1], WOOD, 10)
    for z in (-.49, .49):
        wheel(k, V((-.1, .41, z)), 1 if z > 0 else -1, .41)
    # A potted plant, a tied sack, a wrapped parcel and carrots.
    k.lathe((-.36, .68, .12), [(0, 0), (.12, 0), (.16, .2), (.185, .21), (.185, .28), (.15, .29), (0, .27)], "a8533c", FELT, 16)
    for i in range(15):
        a = i * 2.4
        d = V((math.cos(a), 0, math.sin(a)))
        k.leaf(V((-.36, .92, .12)) + d * .05, d * k.rng.uniform(.4, .9) + UP * k.rng.uniform(.6, 1.2), k.rng.uniform(.26, .36), k.pick(FERN), UP, .42)
    cloth = "dcb884"
    k.lathe((.02, .66, .1), [(0, 0), (.2, .0), (.26, .12), (.235, .28), (.12, .4), (.06, .44), (.075, .48), (.13, .56), (.1, .57), (0, .5)], cloth, FELT, 20)
    bow(k, (.02, 1.12, .17), .115, "efd6a8")
    k.box((.36, .92, -.04), (.3, .5, .26), "e2c08c", FELT, .03, facing(-.12))
    k.box((.36, .92, -.04), (.308, .508, .045), "f2ddb4", FELT, .008, facing(-.12))
    bow(k, (.36, 1.21, -.04), .105, "f2ddb4")
    emblem(k, V((.41, .93, .1)), .1, "7d8a4a")
    for x, z in ((-.42, -.18), (-.2, -.2), (.06, -.2)):
        carrot(k, (x, .82, z), .75)
    return k


def pumpkin(k, at, r, color):
    at = V(at)
    for i in range(9):
        a = math.tau * i / 9
        k.ball(at + V((math.cos(a) * r * .5, r * .68, math.sin(a) * r * .5)), r * .58, color, FELT, (1, 1.12, .82), 10, facing(-a))
    k.tube([at + UP * r * 1.18, at + V((.02, r * 1.42, .01)), at + V((r * .22, r * 1.6, 0))], lambda t: r * (.13 - .04 * t), "7d8a3e", UPRIGHT, 7)
    k.leaf(at + UP * r * 1.25, (-1, .3, .6), r * .8, FERN[1], UP, .5)


def harvest_wagon():
    """Four-wheeled wagon heaped with the autumn harvest."""
    k = Kit("HarvestWagon", 311)
    for z in (-.42, .42):
        k.beam((-1.1, .56, z), (1.1, .56, z), .12, .12, OAKS[1])
    n = 7
    for i in range(n):
        k.box((-1.08 + 2.16 * (i + .5) / n, .64, 0), (2.16 / n - .015, .06, 1.12), k.pick(SOFT), WOOD, .015, None, 0, .003)
    for s in (-1, 1):
        for y in (.78, .98):
            k.beam((-1.14, y, s * .56), (1.14, y, s * .56), .15, .06, k.pick(SOFT), WOOD, .025)
        for x in (-1.0, 0, 1.0):
            k.box((x, .84, s * .61), (.1, .56, .07), OAKS[1], UPRIGHT, .025, None, 0, .004)
        for y in (.78, .98):
            k.beam((s * 1.12, y, -.54), (s * 1.12, y, .54), .15, .06, k.pick(SOFT), WOOD, .025, .012, V((1, 0, 0)))
        k.tube([V((s * .7, .4, -.66)), V((s * .7, .4, .66))], .05, OAKS[2], WOOD, 10)
        for z in (-.66, .66):
            wheel(k, V((s * .7, .4, z)), 1 if z > 0 else -1, .4)
    # Drawbar resting on the ground.
    k.beam((1.1, .48, 0), (2.0, .12, 0), .1, .1, OAKS[0])
    k.tube([V((1.98, .13, -.24)), V((1.98, .13, .24))], .045, SOFT[1], WOOD, 9)
    # Hay under and around the load.
    k.ball((0, .74, 0), .5, "d9b45a", FELT, (2.0, .5, .98), 16)
    for i in range(150):
        x, z = k.jig(1.02), k.jig(.5)
        a = V((x, .84 + k.jig(.08) + .1 * (1 - abs(x)), z))
        way = V((k.jig(1), k.jig(.35) + .15, k.jig(1))).normalized()
        k.tube([a, a + way * k.rng.uniform(.14, .26)], .009, k.pick(["e6c46c", "cfa648", "f0d485"]), FELT, 3)
    for x, z, r, color in ((-.68, .2, .27, "e58334"), (-.18, .28, .22, "ee9440"), (-.4, -.2, .25, "d97428"), (.14, -.12, .29, "e88a38"), (-.32, .06, .2, "f0a14c")):
        pumpkin(k, (x, .94 if (x, z) != (-.32, .06) else 1.26, z), r, color)
    basket(k, V((.68, .92, .22)), .24, .24, 4)
    for i in range(7):
        a = i * 2.4
        peach(k, V((.68 + math.cos(a) * .12 * (i > 0), 1.2 + .08 * (i == 0), .22 + math.sin(a) * .12 * (i > 0))), .095, i % 3 == 0)
    sack(k, V((.72, .92, -.24)), .3)
    return k


ARROW = [(-.46, -.13), (.36, -.14), (.56, .0), (.36, .14), (-.46, .13), (-.40, .0)]


def signpost():
    """Three carved arrows on an oak post. Proposed design."""
    k = Kit("Signpost", 312)
    k.lathe((0, 0, 0), [(0, 0), (.115, 0), (.105, .5), (.1, 1.6), (.098, 2.2), (.07, 2.25), (0, 2.26)], FRAME[0], UPRIGHT, 14)
    k.lathe((0, 2.22, 0), [(0, 0), (.16, 0), (.17, .05), (.05, .2), (0, .22)], "819c70", FELT, 12)
    for y, words, side, color, yaw in ((1.92, "Square", 1, "c98f58", .1), (1.56, "Market", 1, "d19a62", -.12), (1.2, "Lantern Lane", -1, "bd834e", .06)):
        turn = facing(yaw)
        at = V((side * .16, y, .14))
        outline = [(x * side * 1.12, h) for x, h in ARROW]
        plaque(k, at, outline if side > 0 else outline[::-1], .085, color, turn)
        letters(k, words, at + turn @ V((side * .02 - side * .02, -.005, .05)), .21 if len(words) < 9 else .155, "fff0d2", turn)
        for x in (-.02, .02):
            k.ball(at + turn @ V((-side * .16 + x * 0, .112 if x > 0 else -.112, .05)), .016, IRON, METAL, (1, 1, .6), 7)
    for h in (.98, 1.04):
        k.hoop((0, h, 0), .115, .03, ROPE, FELT, None, 6, 14)
    k.bush((-.02, 0, .12), .26, 6, FERN, None, .12)
    k.bush((.2, 0, -.05), .2, 0, FERN)
    return k


def lane_sign():
    """Hanging board with a lantern, for the head of a street. Proposed design."""
    k = Kit("LaneSign", 313)
    k.box((-.5, 1.05, 0), (.17, 2.1, .17), FRAME[0], UPRIGHT, .045, None, 0, .014)
    k.lathe((-.5, 2.08, 0), [(0, 0), (.15, 0), (.15, .05), (.04, .15), (0, .16)], FRAME[2], WOOD, 12)
    k.beam((-.66, 1.86, 0), (.86, 1.86, 0), .13, .13, FRAME[1])
    k.beam((-.46, 1.46, 0), (-.1, 1.82, 0), .1, .1, FRAME[2])
    for x in (-.2, .4):
        k.tube([V((x, 1.82, 0)), V((x, 1.62, 0))], .016, IRON, METAL, 6)
    oval = [(math.cos(math.tau * i / 28) * .47, math.sin(math.tau * i / 28) * .285) for i in range(28)]
    plaque(k, (.1, 1.36, 0), oval, .075, FRAME[2], None, .025)
    plaque(k, (.1, 1.36, .022), [(x * .87, y * .84) for x, y in oval], .06, "e6c894", None, .015)
    letters(k, "LANTERN", (.1, 1.45, .055), .15, "6b4328")
    letters(k, "LANE", (.1, 1.30, .055), .15, "6b4328")
    emblem(k, V((.1, 1.13, .055)), .11, "819c70")
    k.tube([V((.79, 1.8, 0)), V((.79, 1.72, 0))], .014, IRON, METAL, 6)
    k.lathe((.79, 1.44, 0), [(0, .28), (.05, .26), (.13, .2), (.13, .18), (0, .18)], IRON, METAL, 12)
    k.lathe((.79, 1.44, 0), [(0, .18), (.1, .18), (.085, 0), (0, 0)], "ffd060", GLOW, 10)
    k.lathe((.79, 1.44, 0), [(0, .01), (.105, .01), (.1, -.03), (0, -.04)], IRON, METAL, 12)
    k.bush((-.5, 0, .14), .28, 6, FERN, VIOLET, .11)
    k.bush((-.3, 0, .02), .2, 3, FERN, None, .1)
    return k


def bunting():
    """Cloth flags between two stout roped poles."""
    k = Kit("Bunting", 314)
    for s in (-1, 1):
        k.lathe((s * 1.7, 0, 0), [(0, 0), (.155, 0), (.145, 1.5), (.14, 2.94), (.12, 3.0), (0, 3.0)], ["86552f", "8f5e38"][s > 0], UPRIGHT, 16)
        k.lathe((s * 1.7, 2.985, 0), [(0, 0), (.118, 0), (.11, .03), (0, .035)], "dba66c", WOOD, 14)
        for h in (2.56, 2.63, 2.70):
            k.hoop((s * 1.7, h, 0), .148, .038, ROPE, FELT, None, 7, 16)
        k.tube([V((s * 1.7 - .14, 2.52, .1)), V((s * 1.7, 2.64, .19)), V((s * 1.7 + .14, 2.74, .1))], .04, ROPE, FELT, 7)
        k.bush((s * 1.7, 0, .14), .26, 4, FERN, None, .11)
    line = lambda t: V((-1.56 + 3.12 * t, 2.63 - .36 * math.sin(math.pi * t), .1))
    k.tube([line(i / 24) for i in range(25)], .03, ROPE, FELT, 7)
    n = 7
    for i in range(n):
        t = .07 + .86 * (i + .5) / n
        c = line(t) - UP * .01
        x = (line(t + .02) - line(t - .02)).normalized()
        rows, normals = [], []
        for r in range(6):
            v = r / 5
            row = []
            for j in range(5):
                u = j / 2 - 1
                w = .19 * (1 - v ** 1.25) + .022
                row.append(c + x * u * w - UP * .42 * v + V((0, 0, .04 * math.sin(v * 3 + i) + .012 * math.sin(u * 3 + i))))
            rows.append(row)
            normals.append([V((0, 0, 1))] * 5)
        k.slab(rows, normals, .024, CLOTHS[i % 5], FELT)
    return k


def umbrella():
    """Felt umbrella left open to dry. Villagers carry the same model upright.

    The canopy follows the beach parasol in references/concepts/world/bag-and-shade.png.
    game/characters/umbrella.gd undoes LEAN and FOOT to stand it up.
    """
    k = Kit("Umbrella", 340)
    LEAN, FOOT = math.radians(53.5), V((0, .05, -.68))
    turn = spin(V((1, 0, 0)), LEAN)
    put = lambda p: FOOT + turn @ V(p)
    PANELS, TOP = 8, 1.74

    def cloth(a, t, lift=0.):
        # Cloth dips between ribs and ends in one round scallop per panel.
        between = abs(math.sin(a * PANELS / 2))
        wide = 1.04 * t * (1 - .035 * between * t)
        low = .44 * t ** 1.75 + .05 * between * t * (1 - t) * 2 + .10 * math.sqrt(between) * max(0, (t - .82) / .18) ** 1.4
        return V((math.sin(a) * wide, TOP - low + lift, math.cos(a) * wide))

    for i in range(PANELS):
        a0, a1 = math.tau * i / PANELS, math.tau * (i + 1) / PANELS
        color = "d4665a" if i % 2 == 0 else "f6e6c6"
        rows = [[put(cloth(a0 + (a1 - a0) * j / 10, .02 + .98 * r / 12, lift)) for j in range(11)] for r in range(13) for lift in (0.,)]
        under = [[put(cloth(a0 + (a1 - a0) * j / 10, .02 + .98 * r / 12, -.026)) for j in range(11)] for r in range(12, -1, -1)]
        k.grid(rows + under, color, FELT)
        # Raised running stitch above the scallop, then a rolled hem.
        for j in range(6):
            b0 = a0 + (a1 - a0) * (j + .22) / 6
            b1 = a0 + (a1 - a0) * (j + .74) / 6
            k.tube([put(cloth(b0 + (b1 - b0) * q / 2, .885, .008)) for q in range(3)], .0085, "e9b96a", FELT, 6)
        k.tube([put(cloth(a0, .06 + .94 * q / 9, -.036)) for q in range(10)], .012, "9c6a42", PLAIN, 6)
        k.tube([put(cloth(a0, .50, -.036)), put((0, 1.22, 0))], .010, "9c6a42", PLAIN, 6)
        k.ball(put(cloth(a0, 1.0, -.012)), .026, "9c6a42", PLAIN, (1, 1, 1), 8)
    k.tube([put(cloth(math.tau * i / 96, 1., -.013)) for i in range(97)], .020, "e9b96a", FELT, 7)
    # Pole, crook handle and an acorn on top, like the bell tower's.
    k.tube([put((0, y, 0)) for y in (.10, .5, .9, 1.3, 1.70)], .027, OAK[0], UPRIGHT, 10)
    k.tube([put((0, .30, 0)), put((0, .14, 0))] + [put((0, .10 - .085 * math.sin(math.pi * q / 8), .085 - .085 * math.cos(math.pi * q / 8))) for q in range(9)], .036, HONEY[1], WOOD, 10)
    k.lathe(put((0, 1.20, 0)), [(0, -.03), (.045, -.03), (.045, .03), (0, .03)], HONEY[0], WOOD, 12, turn)
    k.lathe(put((0, TOP - .01, 0)), [(0, .0), (.075, .0), (.06, .035), (0, .04)], HONEY[2], WOOD, 14, turn)
    k.lathe(put((0, TOP + .02, 0)), [(0, 0), (.046, .01), (.052, .035), (.040, .07), (.012, .098), (.008, .12), (0, .122)], HONEY[1], PLAIN, 12, turn)
    return k
