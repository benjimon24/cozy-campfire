"""The arched timber bridge into Riverbend. Runs inside village.py.

Reference: references/drafts/village/01-riverbend-village.png and
references/concepts/world/river-island-village.png. The deck follows the same
curve as deck() in game/riverbend/district.gd, so change both together.
"""
SPAN, CREST = 5.4, 1.25
PLANK = 25
TIMBER = ["8a6044", "7d553c", "95694b"]
BOARDS = ["a87a5c", "996b50", "b58868", "a07256"]


def deck_line(x):
    return CREST * max(0., 1 - (x / SPAN) ** 2)


def sweep(k, path, high, deep, color, edge=.05):
    """Curved squared beam. The path runs along x and stays in one z plane."""
    rows = []
    for i, p in enumerate(path):
        along = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
        up = V((-along.y, along.x, 0))
        h, d = high / 2, deep / 2
        ring = [(-d, -h + edge), (-d, h - edge), (-d + edge, h), (d - edge, h), (d, h - edge), (d, -h + edge), (d - edge, -h), (-d + edge, -h)]
        bow = 1 + k.jig(.02)
        rows.append([p + V((0, 0, z)) + up * y * bow for z, y in ring])
    k.grid(rows, color, WOOD, True, True)


def bridge():
    k = Kit("Bridge", 401)
    n = 27
    step = 2 * SPAN / n
    # A dark bed under the planks keeps water from showing between them.
    sweep(k, [V((x, deck_line(x) - .17, 0)) for x in (-5.38 + 10.76 * i / 24 for i in range(25))], .1, 3.1, "4e3222", .02)
    for i in range(n):
        x = -SPAN + step * (i + .5)
        slope = math.atan(-2 * CREST * x / SPAN ** 2)
        k.box((x, deck_line(x) - .06 + k.jig(.008), k.jig(.03)), (step / math.cos(slope) - .03, .13, 3.24), k.pick(BOARDS), PLANK, .028, spin(V((0, 0, 1)), slope) @ facing(k.jig(.008)), 0, .006)
    # Dark boards line the vault between the two lower arches.
    for i in range(24):
        x = -4.6 + 9.2 * (i + .5) / 24
        low = CREST - .40 - 2.05 * (abs(x) / 4.75) ** 2.3
        slope = math.atan(-2.05 * 2.3 / 4.75 * (abs(x) / 4.75) ** 1.3 * (1 if x > 0 else -1))
        k.box((x, low, 0), (9.2 / 24 / math.cos(slope) + .01, .07, 3.0), k.pick(["553722", "61402a", "4b301e"]), PLANK, .012, spin(V((0, 0, 1)), slope))
    # Mossy footings take the arches on both banks.
    for x in (-4.45, 4.45):
        for s in (-1, 1):
            rock(k, (x, 0, s * 1.62), (.44, -.34, .42), GRANITE[(x > 0) * 2 + (s > 0)], 7, False, False)
    for s in (-1, 1):
        z = s * 1.6
        # Upper beam in four scarfed lengths, then a deeper arch that springs from the banks.
        for j in range(4):
            a, b = -5.5 + 11 * j / 4, -5.5 + 11 * (j + 1) / 4
            sweep(k, [V((x, CREST * (1 - (x / SPAN) ** 2) - .16, z)) for x in (a + (b - a) * i / 7 for i in range(8))], .34, .3, TIMBER[j % 3])
        lower = lambda x: CREST - .47 - 2.05 * (abs(x) / 4.75) ** 2.3
        for j in range(6):
            a, b = -4.75 + 9.5 * j / 6, -4.75 + 9.5 * (j + 1) / 6
            sweep(k, [V((x, lower(x), z)) for x in (a + (b - a) * i / 6 for i in range(7))], .36, .38, TIMBER[(j + 1) % 3])
        # Pegged lap plates cover each scarf in the upper beam.
        for x in (-2.75, 2.75):
            slope = math.atan(-2 * CREST * x / SPAN ** 2)
            at = V((x, CREST * (1 - (x / SPAN) ** 2) - .16, z + s * .16))
            k.box(at, (.42, .27, .06), TIMBER[2], WOOD, .025, spin(V((0, 0, 1)), slope))
            for q in (-.11, .11):
                k.ball(at + spin(V((0, 0, 1)), slope) @ V((q, 0, s * .03)), .032, "5a3a26", WOOD)
        # Dark boards fill the haunches between the two curves.
        for i in range(34):
            x = -5.2 + 10.4 * (i + .5) / 34
            top = deck_line(x) - .2
            low = max(-1.3, lower(min(4.75, max(-4.75, x))))
            if top - low > .16:
                k.box((x, (top + low) / 2, z - s * .05), (.295, top - low, .1), k.pick(["5d3a24", "68432a"]), UPRIGHT, .015, None, 0, .004)
        # Posts: roped stout ones at each end, slimmer ones between.
        for i, x in enumerate((-5.25, -3.2, -1.15, 1.15, 3.2, 5.25)):
            end = i in (0, 5)
            w = z + s * .1
            r, y = (.295 if end else .215), deck_line(x)
            high = 1.24 if end else .98
            foot = -.9 if end else y - .42
            k.lathe((x, foot, w), [(0, 0), (r * 1.05, 0), (r, (y - foot) * .8), (r * .97, y + high - foot - .07), (r * .84, y + high - foot), (0, y + high - foot)], k.pick(TIMBER), UPRIGHT, 16)
            k.lathe((x, y + high - .015, w), [(0, 0), (r * .82, 0), (r * .78, .035), (r * .4, .045), (0, .046)], "efc78c", FELT, 16)
            k.hoop((x, y + high + .026, w), r * .5, .008, "a9743f", WOOD, None, 5, 16)
            if end:
                for h in (.26, .35, .44, .53):
                    k.hoop((x, y + h, w), r + .014, .05, ROPE, FELT, None, 7, 20)
                k.tube([V((x - r * .9, y + .28, w + s * r * .5)), V((x, y + .42, w + s * (r + .055))), V((x + r * .9, y + .54, w + s * r * .5))], .04, ROPE, FELT, 7)
        # One heavy handrail bowed with the deck.
        w = z + s * .09
        for lift, thick in ((.7, .15),):
            k.tube([V((x, deck_line(x) + lift + .012 * math.sin(x * 3), w)) for x in (-5.25 + 10.5 * i / 40 for i in range(41))], thick, TIMBER[2], WOOD, 12)
        # Leaf medallion at the crown.
        turn = spin(V((1, 0, 0)), s * math.pi / 2)
        c = V((0, CREST - .2, z + s * .15))
        k.lathe(c, [(0, 0), (.50, 0), (.54, .03), (.54, .10), (.50, .135), (.45, .14), (.43, .11), (0, .11)], "b98a50", WOOD, 32, turn)
        k.lathe(c, [(0, .10), (.43, .10), (.42, .12), (0, .123)], "ecc88e", WOOD, 32, turn)
        sub = Kit("Medal", 7)
        emblem(sub, V((0, -.1, 0)), .37, "a8772f")
        graft(k, sub, facing(0 if s > 0 else math.pi), c + V((0, 0, s * .133)))
    return k
