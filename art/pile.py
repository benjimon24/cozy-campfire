"""Loose curved fibres for the figurines, baked into each exported part.

The sprite sheet shows long felt fibres that lie over the surface and break the
outline. character_export.py calls add_pile() on every part. The fibres become
one extra surface named PREFIX.pile, drawn by game/objects/pile.gdshader.
"""
import math, random
from mathutils import Vector

# fibres per square metre, length, width, lift off the surface
KINDS = {
    'mantle': (1500, .062, .0044, .30), 'trim': (1500, .045, .0040, .34), 'fur': (1300, .040, .0040, .32),
    'fleece': (620, .036, .0038, .40), 'knit': (900, .034, .0036, .36), 'weave': (640, .036, .0036, .34),
}
# Parts that need their own nap: longer on the tail, shorter near the face.
ROLES = {'Tail': (1.35, 1.35, 1.15, .6), 'EarL': (1., .8, .9, .9), 'EarR': (1., .8, .9, .9), 'Hand': (.8, .7, .9, .8), 'Scarf': (1.1, 1., 1., 1.)}
SKIP = {'Mouth', 'Eyes', 'BrowL', 'BrowR', 'Shirt', 'Pack', 'Shoes', 'Feet'}


def add_pile(role, coords, faces, corners, kinds, indices, sample, seed, clear=None):
    """Return points, faces, colours and normals for one part's fibres."""
    if role in SKIP:
        return None
    rng = random.Random(seed)
    points, strips, dyes, normals = [], [], [], []
    # Smooth normals keep neighbouring fibres in the same light as the cloth below.
    smooth = [Vector() for _ in coords]
    for face in faces:
        n = (coords[face[1]] - coords[face[0]]).cross(coords[face[2]] - coords[face[0]])
        for i in face:
            smooth[i] += n
    start = 0
    for number, face in enumerate(faces):
        first, start = start, start + len(face)
        kind = kinds[indices[number]]
        if kind not in KINDS:
            continue
        boost = ROLES.get(role, (1., 1., 1., 1.)) if kind != 'fleece' else (1., 1., 1., 1.)
        thick, long, wide, lift = (a * b for a, b in zip(KINDS[kind], boost))
        for q in range(1, len(face) - 1):
            ids = (0, q, q + 1)
            a, b, c = (coords[face[i]] for i in ids)
            area = (b - a).cross(c - a).length / 2
            want = area * thick
            for _ in range(int(want + rng.random())):
                u, v = rng.random(), rng.random()
                if u + v > 1:
                    u, v = 1 - u, 1 - v
                w = 1 - u - v
                p = a * w + b * u + c * v
                n = smooth[face[0]] * w + smooth[face[q]] * u + smooth[face[q + 1]] * v
                if n.length < 1e-9 or (clear and clear(p)):
                    continue
                n.normalize()
                # Fibres wander: mostly down and outward, with loose curls across.
                flow = Vector((p.x * .9, -.25, -.62)) + Vector([rng.gauss(0, .34 if role == 'Tail' else .62) for _ in range(3)])
                flow -= n * flow.dot(n)
                if flow.length < 1e-4:
                    continue
                flow.normalize()
                side = n.cross(flow)
                size = long * rng.uniform(.6, 1.35)
                bend = rng.uniform(-.85, .85)
                rise = lift * rng.uniform(.35, 1.25)
                shade = sample(number, first, ids, (w, u, v))
                tone = rng.uniform(.95, 1.5) if kind == 'weave' else rng.uniform(.86, 1.26)
                base = len(points)
                for t, fat in ((0, .75), (.36, 1.), (.72, .8), (1., .0)):
                    # A curl: heading turns along the length, and the tip settles back.
                    turn = bend * t
                    along = flow * math.cos(turn * .7) + side * math.sin(turn * .7)
                    mid = p - n * .003 + along * size * t + n * size * rise * math.sin(min(1., t * 1.15) * 2.3)
                    half = side * wide * .5 * fat
                    light = tone * (.90 + .16 * t)
                    for e in ((-1, 1) if fat else (0,)):
                        points.append(mid + half * e)
                        normals.append((n + side * .35 * e).normalized())
                        dyes.append((*(min(1., s * light) for s in shade[:3]), 1.))
                for i in range(2):
                    k = base + i * 2
                    strips.append((k, k + 1, k + 3, k + 2))
                strips.append((base + 4, base + 5, base + 6))
    return (points, strips, dyes, normals) if strips else None
