# Loaded by village.py. Outdoor kitchen, supper table, tomato bed, ingredients and dishes.
# Reference: references/concepts/interiors/kitchen.png, with fruit from 03-market-and-shops.png.
FOOD_CREAM, GLAZE, SAGE = "ecd2a4", "f7e6c8", ["7d9468", "87a071", "728a5e"]
COPPER, BRASSY = "c8601c", "dba540"
# Polished copper has a finish of its own. Bronze goes dull on upright pans.
POLISHED = 26
LEAFY = ["5f9438", "72a644", "4f8230"]
TABLE_TOP, TABLE_R, STOOL_R = .80, .94, 1.44
PLACES = [math.tau * (i + .5) / 6 for i in range(6)]


def checks(k, place, half, count, colors=("d0505a", "e9a29c", "fbeedd"), thick=.014):
    """Gingham. Every check is its own quad, so the colours stay crisp round a fold."""
    bm = k.bm("ffffff", FRUIT)
    layer = bm.loops.layers.color.get("Col") or bm.loops.layers.color.new("Col")
    fine = count * 2
    at = lambda i, j: place((i / fine * 2 - 1) * half, (j / fine * 2 - 1) * half)
    top = [[bm.verts.new(at(i, j)) for j in range(fine + 1)] for i in range(fine + 1)]
    low = [[bm.verts.new(at(i, j) - UP * thick) for j in range(fine + 1)] for i in range(fine + 1)]
    for i in range(fine):
        for j in range(fine):
            tone = colors[2 - (i // 2 % 2) - (j // 2 % 2)]
            rgb = [int(tone[c:c + 2], 16) / 255 for c in (0, 2, 4)] + [1]
            for sheet, order in ((top, ((0, 0), (0, 1), (1, 1), (1, 0))), (low, ((0, 0), (1, 0), (1, 1), (0, 1)))):
                f = bm.faces.new([sheet[i + a][j + b] for a, b in order])
                f.smooth = True
                for loop in f.loops:
                    loop[layer] = rgb
    rim = [at(i, 0) for i in range(fine)] + [at(fine, j) for j in range(fine)] + [at(i, fine) for i in range(fine, 0, -1)] + [at(0, j) for j in range(fine, -1, -1)]
    k.tube([p - UP * thick * .5 for p in rim], .012, "f7e6d2", WOOL, 6, False)


def drape_cloth(top, radius, turn):
    def place(u, v):
        p = facing(turn) @ V((u, 0, v))
        r = p.length
        if r <= radius:
            return V((p.x, top + .012, p.z))
        over, d, a = r - radius, p / r, math.atan2(p.z, p.x)
        bend = min(1, over / .07)
        out = radius + .045 * math.sin(bend * math.pi / 2) + over * .10 + .018 * math.sin(a * 9) * min(1, over * 5)
        return V((d.x * out, top + .012 - .045 * (1 - math.cos(bend * math.pi / 2)) - max(0, over - .05) * .97, d.z * out))
    return place


def stool(k, at, high=.5, r=.30):
    at = V(at)
    seat = k.pick(HONEY)
    k.lathe(at, [(0, high - .15), (r * .84, high - .15), (r, high - .12), (r * 1.04, high - .06), (r, high - .015), (r * .9, high), (0, high + .004)], seat, WOOD, 22)
    k.hoop(at + UP * (high + .001), .035, .0035, "a06a38", PLAIN, None, 4, 12)
    for i in range(9):
        a = math.tau * i / 9 + .2 + k.jig(.15)
        k.tube([at + V((math.cos(a) * r * q, high + .002, math.sin(a) * r * q)) for q in (.14, .5, k.rng.uniform(.7, .9))], .0035, "a06a38", PLAIN, 4)
    feet = []
    for i in range(4):
        a = math.tau * (i + .5) / 4
        d = V((math.cos(a), 0, math.sin(a)))
        k.tube([at + d * r * .62 + UP * (high - .12), at + d * r * .78 + UP * .2, at + d * r * .92], lambda t: .058 + .012 * t, k.pick(HONEY), UPRIGHT, 9)
        feet.append(at + d * r * .79 + UP * .17)
    for i in range(4):
        k.tube([feet[i], feet[(i + 1) % 4]], .03, HONEY[2], WOOD, 7)


def sliced_loaf(k, at, r):
    """Round loaf with a wedge cut away toward the viewer, crumb showing."""
    at = V(at)
    A, B = 2.05, 2.05 + math.tau - 1.25
    dome = lambda a, b, m=1.: at + V((math.cos(a) * math.cos(b) ** .75 * r * m, math.sin(b) ** .9 * r * .80 * m + .012, math.sin(a) * math.cos(b) ** .75 * r * m))
    rise = [math.pi / 2 * t / 8 * .985 for t in range(9)]
    for color, finish, m, wide in (("cf8038", BREAD, 1., 0.), ("fbe6bd", FELT, .955, .035)):
        # Closed wedge shapes: the crumb is a little smaller and shows at both cuts.
        rows = []
        for b in rise:
            arc = [dome(A - wide + (B - A + wide * 2) * j / 24, b, m) for j in range(25)]
            rows.append(arc + [V((at.x, arc[0].y, at.z))])
        k.grid(rows, color, finish, True, True)
    for a in (2.75, 3.75, 4.71, 5.6, 6.6):
        k.tube([dome(a, b) + UP * .006 for b in (.45, .75, 1.05, 1.35)], lambda t: r * .075 * math.sin(math.pi * (.12 + .8 * t)), "f3cf94", FELT, 6)


def jam_jar(k, at, s=1.):
    at = V(at)
    k.lathe(at, [(0, 0), (.075 * s, 0), (.088 * s, .02 * s), (.088 * s, .12 * s), (.07 * s, .145 * s), (0, .15 * s)], "a31d2c", METAL, 16)
    lid = at + UP * .15 * s

    def frill(u, v):
        # Square cloth pulled round, tied under the rim.
        long = max(abs(u), abs(v), 1e-6)
        q, a = long / half * 1.55, math.atan2(v, u)
        d = V((math.cos(a), 0, math.sin(a)))
        if q <= 1:
            return lid + d * q * .074 * s + UP * (.028 - .010 * q * q) * s
        over = (q - 1) / .55
        return lid + d * (.076 + .026 * over + .006 * over * math.cos(a * 9)) * s + UP * (.018 - .040 * over) * s
    half = .115 * s
    checks(k, frill, half, 7, thick=.005)
    k.hoop(at + UP * .146 * s, .083 * s, .006 * s, "f3dcae", FELT, None, 5, 18)


def sprig_jug(k, at, s=1.):
    at = V(at)
    k.lathe(at, [(q * s, h * s) for q, h in ((0, 0), (.09, 0), (.125, .05), (.13, .11), (.10, .18), (.075, .22), (.09, .26), (.075, .255), (0, .2))], GLAZE, METAL, 20)
    for x in (-1, 1):
        k.tube([at + V((x * (.115 + .05 * math.sin(math.pi * i / 8)), .09 + .12 * i / 8, 0)) * s for i in range(9)], .014 * s, GLAZE, METAL, 7)
    k.sprig(at + V((0, .08 * s, .132 * s)), .08 * s, "6f9160", FELT)
    for i in range(10):
        a, q = i * 2.4, .03 + .11 * math.sqrt(i / 10)
        head = at + V((math.cos(a) * q, .36 + .06 * (1 - q * 6) + k.jig(.02), math.sin(a) * q)) * s
        k.tube([at + UP * .2 * s, head], .006 * s, "5f8f33", PLAIN, 4)
        k.daisy(head, .075 * s, V((math.cos(a) * q * 5, .9, math.sin(a) * q * 5 + .35)))
        k.leaf(at + UP * .24 * s, V((math.cos(a + 1), .9, math.sin(a + 1))), .15 * s, k.pick(LEAFY), UP, .3)


def bowl(k, at, r, high, sprig=True, color=GLAZE):
    at = V(at)
    k.lathe(at, [(0, 0), (r * .5, 0), (r * .54, high * .1), (r * .86, high * .5), (r, high * .94), (r * 1.02, high), (r * .95, high * 1.01), (r * .82, high * .6), (0, high * .4)], color, METAL, 24)
    k.hoop(at + UP * high, r * .985, r * .035, color, METAL, None, 6, 24)
    if sprig:
        k.sprig(at + V((0, high * .3, r * .84)), r * .42, "6f9160", FELT)


def supper_table():
    """Round pedestal table with six stools, laid with gingham, daisies, bread and jam."""
    k = Kit("SupperTable", 401)
    k.lathe((0, 0, 0), [(0, TABLE_TOP - .15), (TABLE_R * .9, TABLE_TOP - .15), (TABLE_R * .985, TABLE_TOP - .12), (TABLE_R * 1.0, TABLE_TOP - .06), (TABLE_R * .97, TABLE_TOP - .012), (0, TABLE_TOP)], HONEY[0], WOOD, 40)
    k.lathe((0, 0, 0), [(0, .08), (.30, .08), (.32, .16), (.25, .34), (.235, .5), (.30, TABLE_TOP - .14), (0, TABLE_TOP - .14)], HONEY[1], UPRIGHT, 18)
    k.sprig(V((0, .3, .262)), .17, "f0cf94", FELT)
    for i in range(4):
        a = math.tau * (i + .5) / 4
        d = V((math.cos(a), 0, math.sin(a)))
        k.tube([d * .2 + UP * .2, d * .36 + UP * .17, d * .5 + UP * .1, d * .58 + UP * .07], lambda t: .10 - .025 * t, HONEY[2], WOOD, 10)
    checks(k, drape_cloth(TABLE_TOP, TABLE_R, math.pi / 4), .93, 19)
    for a in PLACES:
        stool(k, (math.cos(a) * STOOL_R, 0, math.sin(a) * STOOL_R))
    top = TABLE_TOP + .012
    sprig_jug(k, (-.02, top, -.12), 1.25)
    k.lathe((.37, top, .04), [(0, 0), (.235, 0), (.247, .014), (.235, .03), (0, .032)], HONEY[2], WOOD, 24)
    sliced_loaf(k, (.37, top + .032, .01), .195)
    k.lathe((.42, top + .054, .205), [(0, -.02), (.085, -.02), (.095, 0), (.085, .02), (0, .02)], "fbe6bd", FELT, 18, facing(.4) @ spin(V((1, 0, 0)), .18))
    k.hoop((.42, top + .054, .205), .093, .012, "c67a34", BREAD, facing(.4) @ spin(V((1, 0, 0)), .18), 6, 18)
    jam_jar(k, (-.01, top, .27), 1.3)
    return k


def supper_bowls():
    """Six places, set while supper is out."""
    k = Kit("SupperBowls", 402)
    top = TABLE_TOP + .012
    for i, a in enumerate(PLACES):
        d = V((math.cos(a), 0, math.sin(a)))
        side = V((-d.z, 0, d.x))
        p = d * .71 + UP * top
        bowl(k, p, .115, .075, False)
        k.lathe(p + UP * .03, [(0, 0), (.095, 0), (.09, .022), (0, .03)], ["d9762c", "c74a32"][i % 2], FELT, 16)
        k.leaf(p + UP * .056, side, .05, LEAFY[1], UP, .4)
        a, b = p + side * .16 - d * .07, p + side * .16 + d * .07
        k.tube([b + UP * .012, a + UP * .012], .009, HONEY[1], WOOD, 6)
        k.ball(a - d * .02 + UP * .012, .026, HONEY[1], WOOD, (1, .4, 1.3), 8)
    return k


def pan(k, at, r, deep=.05):
    """Copper pan hanging flat against the back rail."""
    at = V(at)
    turn = spin(V((1, 0, 0)), math.pi / 2)
    k.lathe(at, [(0, -deep), (r * .86, -deep), (r, -deep * .7), (r * 1.03, 0), (r * .95, .004), (r * .84, -deep * .55), (0, -deep * .6)], COPPER, POLISHED, 22, turn)
    k.hoop(at, r, r * .055, "e07c30", POLISHED, turn, 6, 22)
    k.tube([at + UP * r * .95, at + UP * (r + .13), at + UP * (r + .24)], lambda t: .017 - .004 * t, "9c5227", METAL, 7)
    k.hoop(at + UP * (r + .262), .022, .008, BRASSY, METAL, turn, 5, 12)


def herbs(k, at, colors, flower=None):
    at = V(at)
    for i in range(16):
        a = i * 2.4
        d = V((math.cos(a) * .5, -1.1, math.sin(a) * .5))
        tip = at + d.normalized() * k.rng.uniform(.16, .28)
        k.tube([at, tip], .005, "6d8a45", PLAIN, 4)
        if flower:
            for b in range(4):
                k.ball(tip - d.normalized() * .025 * b, .016, k.pick(flower), PLAIN, (1, 1, 1), 5)
        else:
            k.leaf(tip - d.normalized() * .05, d, .10, k.pick(colors), V((0, 0, 1)), .36)
    k.hoop(at - UP * .02, .026, .010, "d9b77a", FELT, None, 5, 10)
    k.tube([at, at + UP * .10], .007, "d9b77a", FELT, 5)


def towel(k, at, wide, long):
    at = V(at)
    rows = [[at + V((u * wide / 2, .02 * math.cos(min(1, t * 6) * math.pi / 2) - t * long, .022 + .012 * math.sin(u * 5 + t * 2))) for u in (-1, -.6, -.2, .2, .6, 1)] for t in [i / 9 for i in range(10)]]
    k.slab(rows, [[V((0, 0, 1))] * 6] * 10, .014, "fbf1e0", WOOL)
    for t in (.80, .86):
        k.tube([at + V((u * wide / 2, -t * long, .032 + .012 * math.sin(u * 5 + t * 2))) for u in (-1, -.5, 0, .5, 1)], .007, "7f9f6c", WOOL, 5)
    for s in (-.72, .72):
        k.tube([at + V((s * wide / 2, -t * long, .034 + .012 * math.sin(s * 5 + t * 2))) for t in (.02, .3, .6, .97)], .006, "7f9f6c", WOOL, 5)
    k.sprig(at + V((0, -long * .55, .036)), wide * .42, "6f9160", FELT)


def kettle(k, at, s=1.):
    at = V(at)
    k.lathe(at, [(q * s, h * s) for q, h in ((0, 0), (.13, 0), (.165, .03), (.16, .10), (.12, .17), (.07, .2), (0, .205))], COPPER, POLISHED, 24)
    k.lathe(at + UP * .2 * s, [(0, 0), (.065 * s, 0), (.05 * s, .025 * s), (.012 * s, .035 * s), (.024 * s, .06 * s), (0, .072 * s)], "e07c30", POLISHED, 14)
    k.tube([at + V(p) * s for p in ((-.13, .06, 0), (-.2, .09, 0), (-.235, .17, 0))], lambda t: (.036 - .016 * t) * s, COPPER, POLISHED, 9)
    k.tube([at + V((math.cos(math.pi * i / 10) * .125, .16 + math.sin(math.pi * i / 10) * .17, 0)) * s for i in range(11)], .015 * s, "7a4526", WOOD, 8)


def stove():
    """Outdoor kitchen: cream range, sage counter and a rail of copper under an awning."""
    k = Kit("Stove", 403)
    # Range.
    x0, w, high, deep = -.62, 1.36, .90, .80
    k.box((x0, .50, 0), (w, .78, deep), FOOD_CREAM, METAL, .07)
    for sx in (-1, 1):
        for z in (-.3, .3):
            k.lathe((x0 + sx * (w / 2 - .12), 0, z), [(0, 0), (.07, 0), (.06, .04), (.045, .13), (0, .13)], FOOD_CREAM, METAL, 10)
    k.box((x0, high, .01), (w + .05, .07, deep + .04), "38302f", METAL, .025)
    front = deep / 2
    k.box((x0, .775, front + .012), (w - .08, .15, .04), GLAZE, METAL, .018)
    for i in range(5):
        c = V((x0 - .48 + i * .24, .775, front + .03))
        k.lathe(c, [(0, 0), (.045, 0), (.045, .012), (.034, .02), (.032, .05), (0, .055)], BRASSY, BRASS, 14, spin(V((1, 0, 0)), math.pi / 2))
    k.box((x0, .40, front + .014), (w - .14, .50, .05), GLAZE, METAL, .03)
    k.box((x0, .37, front + .036), (w - .34, .34, .02), FOOD_CREAM, METAL, .012)
    k.sprig(V((x0, .30, front + .05)), .17, "d8bd8c", FELT)
    for s in (-1, 1):
        k.ball((x0 + s * .54, .615, front + .075), .03, BRASSY, BRASS, (1, 1, 1), 10)
    k.tube([V((x0 - .56, .615, front + .10)), V((x0 + .56, .615, front + .10))], .02, BRASSY, BRASS, 10)
    towel(k, (x0 + .33, .635, front + .105), .24, .36)
    # Cast grates over both pairs of burners.
    iron = "2b2628"
    for bx in (-.34, .34):
        for bz in (-.17, .2):
            k.lathe((x0 + bx, high + .035, bz), [(0, 0), (.075, 0), (.07, .018), (.04, .024), (0, .024)], iron, METAL, 14)
        for i in range(5):
            k.box((x0 + bx - .26 + i * .13, high + .062, .015), (.026, .026, .66), iron, METAL, .008)
        for z in (-.30, .015, .33):
            k.box((x0 + bx, high + .062, z), (.56, .026, .026), iron, METAL, .008)
    kettle(k, (x0 + .36, high + .075, -.12), .92)
    # Stock pot, open so the stew shows.
    pot = V((x0 - .34, high + .075, .10))
    k.lathe(pot, [(0, 0), (.19, 0), (.21, .02), (.215, .2), (.225, .215), (.205, .22), (.195, .17), (0, .165)], COPPER, POLISHED, 26)
    k.lathe(pot + UP * .15, [(0, 0), (.195, 0), (.19, .018), (0, .026)], "d9762c", FELT, 20)
    for i in range(7):
        a = i * 2.4
        k.ball(pot + V((math.cos(a) * .13 * (.4 + i % 2 * .6), .178, math.sin(a) * .13 * (.4 + i % 2 * .6))), .026, ["f0a04a", "7ba54a", "c74a32"][i % 3], FELT, (1, .5, 1), 7)
    for s in (-1, 1):
        k.tube([pot + V((s * (.21 + .06 * math.sin(math.pi * i / 6)), .13, (i / 6 - .5) * .13)) for i in range(7)], .013, "9c5227", METAL, 7)
    k.tube([pot + V((.06, .16, .02)), pot + V((.2, .42, .08))], .013, HONEY[1], WOOD, 7)
    # Counter.
    cx, cw = .72, 1.12
    k.box((cx, .43, 0), (cw, .78, .74), SAGE[0], WOOD, .03)
    k.box((cx, .06, 0), (cw - .08, .12, .66), "5f7350", WOOD, .02)
    k.box((cx, .86, .0), (cw + .14, .11, .86), HONEY[0], WOOD, .035, None, 0, .006)
    for s in (-1, 1):
        k.box((cx + s * .265, .42, .375), (.49, .60, .045), k.pick(SAGE), UPRIGHT, .02)
        k.box((cx + s * .265, .40, .40), (.33, .40, .02), k.pick(SAGE), UPRIGHT, .012)
        k.ball((cx + s * .09, .60, .425), .034, BRASSY, BRASS, (1, 1, .8), 10)
    top = .915
    # Crock of spoons, a bowl of tomatoes, flour and a board.
    k.lathe((cx + .38, top, -.12), [(0, 0), (.09, 0), (.11, .04), (.105, .16), (.09, .2), (.1, .215), (.085, .21), (0, .16)], GLAZE, METAL, 18)
    k.sprig(V((cx + .38, top + .05, -.008)), .10, "6f9160", FELT)
    for i in range(5):
        a = i * 2.4
        d = V((math.cos(a) * .16, .42, math.sin(a) * .12))
        root = V((cx + .38, top + .1, -.12))
        k.tube([root, root + d * .72], .011, k.pick(HONEY), WOOD, 6)
        k.ball(root + d * .82, .042, k.pick(HONEY), WOOD, (1, 1.35, .45), 9)
    bowl(k, (cx - .27, top, -.10), .17, .12)
    for i in range(7):
        a = i * math.tau / 6
        tomato(k, V((cx - .27, top + (.12 if i < 6 else .19), -.10)) + V((math.cos(a), 0, math.sin(a))) * (.095 if i < 6 else 0), .062)
    k.box((cx + .06, top + .016, .20), (.44, .03, .26), OAK[1], WOOD, .012)
    carrot(k, (cx - .02, top + .09, .20), .42)
    mushroom_at(k, V((cx + .17, top + .03, .22)), .55)
    # Posts, brass rail and awning.
    for x in (-1.42, 1.42):
        k.box((x, 1.22, -.50), (.17, 2.44, .17), k.pick(OAK), UPRIGHT, .04, None, 0, .008)
        k.beam((x, 1.72, -.44), (x, 2.36, .22), .12, .11, OAK[1], out=V((1, 0, 0)))
        lash(k, (x, 1.75, -.5), .094, 3)
    k.box((0, 2.34, -.50), (3.06, .17, .16), OAK[0], WOOD, .04, None, .02, .01)
    k.box((0, 2.33, .24), (3.02, .12, .12), OAK[2], WOOD, .03, None, 0, .01)
    k.tube([V((-1.34, 1.92, -.44)), V((1.34, 1.92, -.44))], .024, BRASSY, BRASS, 10)
    for x, r in ((-1.02, .15), (-.62, .125), (-.24, .165)):
        pan(k, (x, 1.92 - r - .28, -.40), r)
    herbs(k, (.36, 1.80, -.42), LEAFY)
    herbs(k, (.68, 1.80, -.42), LEAFY, VIOLET)
    herbs(k, (1.0, 1.80, -.42), ["7f9a5a", "93ab6c", "6d8a4b"])
    awning(k, [(-.80, 2.34), (-.56, 2.52), (-.24, 2.66), (.06, 2.60), (.34, 2.46), (.52, 2.36), (.58, 2.30)], 7, 1.56, ("fbeed6", "93ab7c"), .24)
    # Basket and planting hide the feet.
    basket(k, V((1.46, 0, .30)), .22, .26, 4)
    for i in range(5):
        peach(k, V((1.46 + math.cos(i * 2.4) * .11 * (i > 0), .27 + .07 * (i == 0), .30 + math.sin(i * 2.4) * .11 * (i > 0))), .085, i % 2 == 0)
    for i in range(7):
        k.leaf(V((-1.42 + k.jig(.12), .0, -.34 + k.jig(.1))), V((k.jig(.7), 1, .4 + k.jig(.4))), .24, k.pick(LEAFY), UP, .3)
    for i in range(3):
        k.daisy(V((-1.44 + i * .09, .2 + .04 * (i % 2), -.28)), .07)
    return k


def tomato(k, at, r):
    at = V(at)
    rows = []
    for i in range(9):
        t = math.pi * (i + .02) / 8.04 - math.pi / 2
        rows.append([at + V((math.cos(t) * math.cos(a), math.sin(t) * .86 * (1 - .12 * max(0, math.sin(t)) ** 8), math.cos(t) * math.sin(a))) * r * (1 + .035 * math.cos(a * 5) * max(0, math.sin(t))) for a in [math.tau * j / 16 for j in range(16)]])
    k.grid(rows, k.pick(["dc3f2e", "e24c35", "d13527"]), METAL, True, True)
    crown = at + UP * r * .74
    for i in range(5):
        a = math.tau * i / 5
        k.leaf(crown, V((math.cos(a), .25, math.sin(a))), r * .75, LEAFY[i % 3], UP, .22)
    k.tube([crown, crown + V((.01, r * .35, 0))], r * .07, "56813a", PLAIN, 5)


def mushroom_at(k, at, s):
    at = V(at)
    k.lathe(at, [(q * s, h * s) for q, h in ((0, 0), (.055, 0), (.065, .03), (.05, .1), (.055, .16), (0, .17))], "fbeed8", FELT, 14)
    k.lathe(at + UP * .13 * s, [(q * s, h * s) for q, h in ((0, .0), (.10, -.012), (.142, .0), (.148, .025), (.12, .078), (.07, .108), (0, .118))], "c98d58", FELT, 20)
    k.lathe(at + UP * .13 * s, [(0, -.004 * s), (.128 * s, -.012 * s), (.13 * s, -.002 * s), (0, .004 * s)], "f0d9b8", FELT, 18)
    for i in range(5):
        a = i * 2.4
        q = .03 + .015 * i
        k.ball(at + V((math.cos(a) * q, .243 - q * .42, math.sin(a) * q)) * s, .014 * s, "f6dfbd", FELT, (1, .5, 1), 6)


def tomato_bed():
    """Staked tomatoes in a boarded bed."""
    k = Kit("TomatoBed", 404)
    for z in (-.46, .46):
        k.box((0, .15, z), (2.2, .24, .09), k.pick(HONEY), WOOD, .03, None, 0, .008)
    for x in (-1.08, 1.08):
        k.beam((x, .15, -.44), (x, .15, .44), .24, .09, k.pick(HONEY), WOOD, .03, .006, V((1, 0, 0)))
        for z in (-.46, .46):
            k.box((x, .19, z), (.14, .36, .14), HONEY[2], UPRIGHT, .035, None, 0, .005)
    k.box((0, .17, 0), (2.08, .10, .84), "5b3826", FELT, .03)
    for i in range(34):
        k.ball((k.jig(.96), .22, k.jig(.36)), k.rng.uniform(.04, .075), k.pick(["6b442f", "4d2e1f"]), FELT, (1, .6, 1), 6)
    for x in (-.68, 0, .68):
        z = k.jig(.05)
        k.tube([V((x, .1, z)), V((x + k.jig(.03), 1.22, z))], .026, HONEY[1], UPRIGHT, 8)
        stem = [V((x + .06 * math.sin(i * 1.7), .2 + i * .17, z + .06 * math.cos(i * 1.7))) for i in range(6)]
        k.tube(stem, lambda t: .017 - .006 * t, "56813a", PLAIN, 6)
        for i in range(17):
            a, h = i * 2.4, .3 + i * .052
            d = V((math.cos(a), .15, math.sin(a)))
            root = V((x, h, z))
            for b in (-.55, 0, .55):
                k.leaf(root + d * .07, facing(b) @ d + UP * k.jig(.25), k.rng.uniform(.17, .25), k.pick(LEAFY), UP, .34)
        for i in range(7):
            a, h = i * 2.0 + .5, .36 + i * .105
            tomato(k, V((x + math.cos(a) * .19, h, z + math.sin(a) * .17 + .05)), k.rng.uniform(.066, .088))
        k.hoop((x, .72, z), .04, .009, "e7cd98", FELT, None, 5, 10)
    return k


def food_peach():
    k = Kit("FoodPeach", 411)
    peach(k, V((0, .17, 0)), .17, True)
    return k


def food_berries():
    k = Kit("FoodBerries", 412)
    punnet(k, V((0, 0, 0)), .36, .28, .13)
    berries(k, V((-.08, .15, 0)), .18, .26, .043, "blue")
    berries(k, V((.09, .15, 0)), .18, .26, .045, "red")
    return k


def food_carrot():
    k = Kit("FoodCarrot", 413)
    piece = Kit("One", 413)
    k.lathe((0, .22, 0), [(0, -.22), (.025, -.2), (.06, -.08), (.088, .04), (.082, .1), (.04, .125), (0, .13)], "f0801f", FELT, 16)
    for y in (.1, .19, .27):
        k.hoop((0, y, 0), .028 + (y - .02) * .22, .005, "cf6414", FELT, None, 4, 14)
    for i in range(6):
        a = math.tau * i / 6
        lean = V((math.cos(a) * .4, 1, math.sin(a) * .4)).normalized()
        tip = V((0, .34, 0)) + lean * .15
        k.tube([V((0, .33, 0)), tip], .009, "5f8f33", PLAIN, 5)
        for b in range(3):
            k.leaf(tip - lean * .035 * b, V((math.cos(b * 2.1 + a) * .6, .7, math.sin(b * 2.1 + a) * .6)), .09, k.pick(LEAFY), UP, .6)
    return k


def food_tomato():
    k = Kit("FoodTomato", 414)
    tomato(k, V((0, .15, 0)), .17)
    return k


def food_flour():
    k = Kit("FoodFlour", 415)
    k.lathe((0, 0, 0), [(0, 0), (.13, 0), (.165, .07), (.155, .18), (.09, .26), (.045, .285), (.055, .31), (.095, .36), (.075, .365), (0, .33)], "f0dfbd", FELT, 22)
    k.hoop((0, .287, 0), .05, .013, "b98350", FELT, None, 6, 16)
    bow(k, (0, .285, .055), .075, "b98350")
    k.sprig(V((0, .07, .158)), .12, "c79a52", FELT)
    return k


def food_mushroom():
    k = Kit("FoodMushroom", 416)
    mushroom_at(k, V((-.05, 0, 0)), 1.25)
    mushroom_at(k, V((.13, 0, .07)), .8)
    return k


def pie_shell(k, r=.21):
    k.lathe((0, 0, 0), [(0, 0), (r * .8, 0), (r * 1.02, .065), (r * 1.06, .072), (r, .078), (0, .05)], GLAZE, METAL, 28)
    k.lathe((0, .01, 0), [(0, 0), (r * .8, 0), (r * .97, .07), (0, .07)], "d9964a", BREAD, 24)
    # Crimped rim.
    for i in range(22):
        a = math.tau * i / 22
        k.ball(V((math.cos(a) * r * .95, .083, math.sin(a) * r * .95)), .028, k.pick(CRUST), BREAD, (1, .75, 1), 7)


def dish_peach_pie():
    k = Kit("PeachPie", 421)
    pie_shell(k)
    k.lathe((0, .07, 0), [(0, 0), (.185, 0), (.17, .018), (0, .026)], "f2933a", METAL, 22)
    for u in (-.115, -.04, .04, .115):
        half = math.sqrt(.19 ** 2 - u * u)
        for flip in (0, 1):
            pts = [V((u, .102 + .008 * math.cos(t * 9 + flip * 3 + u * 40), half * t)) for t in [i / 6 - 1 for i in range(13)]]
            k.tube([V((p.z, p.y, p.x)) if flip else p for p in pts], .017, CRUST[flip], BREAD, 7)
    return k


def dish_berry_tart():
    k = Kit("BerryTart", 422)
    pie_shell(k)
    k.lathe((0, .07, 0), [(0, 0), (.185, 0), (.175, .016), (0, .02)], "fbe9c4", FELT, 22)
    for i in range(30):
        a, q = i * 2.4, .165 * math.sqrt((i + .5) / 30)
        p = V((math.cos(a) * q, .108 + .022 * (1 - q / .165), math.sin(a) * q))
        berries(k, p, .04, .04, .024, "blue" if i % 3 else "red") if i % 3 == 0 else k.ball(p, .026, k.pick(["3d57a6", "4a67b8", "334a93"]), PLAIN, (1, .94, 1), 9)
    for i in range(3):
        k.leaf(V((0, .14, 0)), V((math.cos(i * 2.1), .35, math.sin(i * 2.1))), .075, LEAFY[i], UP, .36)
    return k


def dish_carrot_soup():
    k = Kit("CarrotSoup", 423)
    bowl(k, (0, 0, 0), .21, .14)
    k.lathe((0, .095, 0), [(0, 0), (.185, 0), (.183, .012), (0, .016)], "ef8c2d", METAL, 24)
    k.tube([V((math.cos(t) * (.03 + .013 * t), .113, math.sin(t) * (.03 + .013 * t))) for t in [i * .5 for i in range(17)]], .008, "fff0d6", FELT, 6)
    for i in range(3):
        k.leaf(V((.02, .115, .01)), V((math.cos(i * 2.1 + .4), .25, math.sin(i * 2.1 + .4))), .06, LEAFY[i], UP, .4)
    return k


def dish_tomato_stew():
    k = Kit("TomatoStew", 424)
    k.lathe((0, 0, 0), [(0, 0), (.18, 0), (.205, .025), (.21, .13), (.222, .145), (.2, .15), (.192, .11), (0, .105)], COPPER, POLISHED, 26)
    k.lathe((0, .10, 0), [(0, 0), (.192, 0), (.188, .012), (0, .02)], "c93a28", METAL, 22)
    for i in range(13):
        a, q = i * 2.4, .16 * math.sqrt((i + .5) / 13)
        p = V((math.cos(a) * q, .122, math.sin(a) * q))
        if i % 3 == 0:
            k.lathe(p, [(0, -.01), (.032, -.01), (.034, .008), (.026, .014), (0, .014)], "f08a2c", FELT, 12, spin(V((1, 0, 0)), k.jig(.5)))
        elif i % 3 == 1:
            k.ball(p, .03, "e35a3c", METAL, (1, .7, 1), 9)
        else:
            k.leaf(p + UP * .008, V((k.jig(1), .2, k.jig(1))), .06, k.pick(LEAFY), UP, .4)
    for s in (-1, 1):
        k.tube([V((s * (.205 + .055 * math.sin(math.pi * i / 6)), .10, (i / 6 - .5) * .13)) for i in range(7)], .013, "9c5227", METAL, 7)
    return k


def dish_mushroom_toast():
    k = Kit("MushroomToast", 425)
    k.lathe((0, 0, 0), [(0, 0), (.14, 0), (.225, .025), (.232, .034), (.2, .032), (0, .014)], GLAZE, METAL, 28)
    for x, z, turn in ((-.075, -.02, .25), (.085, .035, -.3)):
        q = facing(turn)
        outline = [(-.075, -.085), (.075, -.085), (.08, .02), (.1, .06), (.06, .105), (0, .115), (-.06, .105), (-.1, .06), (-.08, .02)]
        for grow, y0, y1, color, finish in ((1, .025, .06, "c67a34", BREAD), (.86, .03, .066, "f8dfae", FELT)):
            rows = [[V((x, y, z)) + q @ V((px * grow, 0, pz * grow)) for px, pz in outline] for y in (y0, (y0 + y1) / 2, y1)]
            k.grid(rows, color, finish, True, True)
        for i in range(5):
            a, r = i * 2.4, .018 + .042 * (i > 0)
            p = V((x + math.cos(a) * r, .066, z + math.sin(a) * r))
            k.lathe(p, [(0, 0), (.034, .004), (.04, .014), (.026, .03), (0, .036)], k.pick(["b87a48", "c98d58", "a86c3d"]), FELT, 12, spin(V((1, 0, 0)), k.jig(.4)))
        k.leaf(V((x, .095, z)), V((k.jig(1), .3, k.jig(1))), .055, LEAFY[1], UP, .4)
    return k


def dish_fruit_bowl():
    k = Kit("FruitBowl", 426)
    bowl(k, (0, 0, 0), .21, .14)
    for i in range(5):
        a = math.tau * i / 5
        peach(k, V((math.cos(a) * .115, .155, math.sin(a) * .115)), .075, i % 2 == 0)
    peach(k, V((0, .215, 0)), .078, True)
    for i in range(12):
        a = math.tau * (i + .5) / 12
        k.ball(V((math.cos(a) * .165, .165 + .01 * (i % 2), math.sin(a) * .165)), .027, k.pick(["3d57a6", "4a67b8", "d92b45"]), PLAIN, (1, 1, 1), 9)
    return k


PANTRY = [(name, globals()[name]) for name in ("stove", "supper_table", "supper_bowls", "tomato_bed", "food_peach", "food_berries", "food_carrot", "food_tomato", "food_flour", "food_mushroom", "dish_peach_pie", "dish_berry_tart", "dish_carrot_soup", "dish_tomato_stew", "dish_mushroom_toast", "dish_fruit_bowl")]
