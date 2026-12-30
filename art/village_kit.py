"""Shared shapes for Riverbend assets. Coordinates follow Godot: X right, Y up, +Z toward the viewer.

Materials are named HEX_FINISH. Game code reads that name and applies paint.gdshader.
"""
import bpy, bmesh, math, random
from mathutils import Vector, Matrix, Quaternion

PLAIN, STONE, GLOW, FELT, FRUIT, METAL, PANE, LIME, WOOL, BRASS, CARVED, CORKBOARD, WOOD, UPRIGHT, BREAD, LAMPLIT = 0, 3, 5, 7, 8, 10, 11, 12, 15, 16, 17, 18, 19, 20, 21, 22
V = Vector
UP = V((0, 1, 0))


def spin(axis, angle):
    return Quaternion(axis, angle).to_matrix()


def facing(angle):
    return spin(UP, angle)


class Kit:
    def __init__(self, name, seed):
        self.name, self.rng, self.parts = name, random.Random(seed), {}

    def bm(self, color, finish):
        return self.parts.setdefault(f"{color}_{finish}", bmesh.new())

    def pick(self, colors):
        return self.rng.choice(colors)

    def jig(self, amount):
        return self.rng.uniform(-amount, amount)

    # Closed sheet or tube from rows of points.
    def grid(self, rows, color, finish=PLAIN, ring=False, caps=False, tint=None):
        bm = self.bm(color, finish)
        layer = bm.loops.layers.color.get("Col") or bm.loops.layers.color.new("Col") if tint else None
        made = [[bm.verts.new(p) for p in row] for row in rows]
        n = len(rows[0])
        faces = []
        for i in range(len(rows) - 1):
            for k in range(n if ring else n - 1):
                m = (k + 1) % n
                faces.append(bm.faces.new((made[i][k], made[i][m], made[i + 1][m], made[i + 1][k])))
        if caps:
            for row in (made[0], made[-1]):
                faces.append(bm.faces.new(row))
        for f in faces:
            f.smooth = True
            if layer:
                for loop in f.loops:
                    loop[layer] = tint(loop.vert.co)
        return faces

    # Slab with thickness from a top sheet, offset along the given normals.
    def slab(self, rows, normals, thick, color, finish=PLAIN):
        nr, nc = len(rows), len(rows[0])
        loops = []
        rim = [(0, k) for k in range(nc)] + [(i, nc - 1) for i in range(1, nr)] + \
              [(nr - 1, k) for k in range(nc - 2, -1, -1)] + [(i, 0) for i in range(nr - 2, 0, -1)]
        bm = self.bm(color, finish)
        top = [[bm.verts.new(p) for p in row] for row in rows]
        low = [[bm.verts.new(p - n * thick) for p, n in zip(r, m)] for r, m in zip(rows, normals)]
        for i in range(nr - 1):
            for k in range(nc - 1):
                bm.faces.new((top[i][k], top[i][k + 1], top[i + 1][k + 1], top[i + 1][k])).smooth = True
                bm.faces.new((low[i][k], low[i + 1][k], low[i + 1][k + 1], low[i][k + 1])).smooth = True
        for j, a in enumerate(rim):
            b = rim[(j + 1) % len(rim)]
            bm.faces.new((top[a[0]][a[1]], top[b[0]][b[1]], low[b[0]][b[1]], low[a[0]][a[1]])).smooth = True

    # Loose curled fibres lying on a sheet, with some breaking its outline.
    def fuzz(self, rows, normals, count, color, finish, length=.075, thick=.0032):
        nr, nc = len(rows), len(rows[0])
        spans = [(rows[i + 1][nc // 2] - rows[i][nc // 2]).length for i in range(nr - 1)]
        for _ in range(count):
            i = self.rng.choices(range(nr - 1), spans)[0]
            u, v = self.rng.random() * (nc - 1), self.rng.random()
            j = min(int(u), nc - 2)
            f = u - j
            p = rows[i][j].lerp(rows[i][j + 1], f).lerp(rows[i + 1][j].lerp(rows[i + 1][j + 1], f), v)
            n = normals[i][j]
            x = n.cross(V((self.jig(1), self.jig(1), self.jig(1)))).normalized()
            y = n.cross(x)
            size = length * self.rng.uniform(.6, 1.3)
            bend = self.jig(1.5)
            path = []
            for s in range(5):
                t = s / 4
                path.append(p + x * size * (t - .5) + y * size * .3 * bend * math.sin(math.pi * t) + n * (.002 + .008 * math.sin(math.pi * t)))
            self.tube(path, thick, color, finish, 3, False)

    # Rounded block. Bow lifts the middle, rough moves corners for a carved look.
    def box(self, at, size, color, finish=WOOD, edge=.03, turn=None, bow=0., rough=0., taper=0.):
        temp = bmesh.new()
        bmesh.ops.create_cube(temp, size=1)
        size = V(size)
        axis = max(range(3), key=lambda i: size[i])
        cuts = min(8, int(size[axis] / .5)) if bow or rough else 0
        if cuts:
            along = [e for e in temp.edges if abs((e.verts[0].co - e.verts[1].co)[axis]) > .5]
            bmesh.ops.subdivide_edges(temp, edges=along, cuts=cuts, use_grid_fill=True)
        for v in temp.verts:
            t = v.co[axis] * 2
            shrink = 1 - taper * (v.co[1] + .5)
            v.co = V([c * s for c, s in zip(v.co, size)])
            v.co.x *= shrink
            v.co.z *= shrink
            if bow:
                v.co.y += bow * (1 - t * t)
            if rough:
                v.co += V((self.jig(rough), self.jig(rough), self.jig(rough)))
        edge = min(edge, min(size) * .45)
        sharp = [e for e in temp.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > .7]
        bmesh.ops.bevel(temp, geom=sharp, offset=edge, segments=2 if edge < .06 else 3, profile=.5, affect='EDGES', clamp_overlap=True)
        self.place(temp, at, turn, color, finish)

    def place(self, temp, at, turn, color, finish):
        for v in temp.verts:
            v.co = V(at) + (turn @ v.co if turn else v.co)
        for f in temp.faces:
            f.smooth = True
        mesh = bpy.data.meshes.new("fragment")
        temp.to_mesh(mesh)
        temp.free()
        self.bm(color, finish).from_mesh(mesh)
        bpy.data.meshes.remove(mesh)

    # Beam between two points, with its grain along the length.
    def beam(self, a, b, wide, deep, color, finish=WOOD, edge=.035, rough=.012, out=V((0, 0, 1))):
        a, b = V(a), V(b)
        x = (b - a).normalized()
        z = (out - x * out.dot(x)).normalized()
        y = z.cross(x)
        turn = Matrix((x, y, z)).transposed()
        self.box((a + b) * .5, ((b - a).length, wide, deep), color, finish, edge, turn, 0, rough)

    def tube(self, path, radius, color, finish=PLAIN, sides=10, caps=True):
        path = [V(p) for p in path]
        rows, side = [], None
        for i, p in enumerate(path):
            along = (path[min(i + 1, len(path) - 1)] - path[max(i - 1, 0)]).normalized()
            if side is None:
                side = along.cross(UP if abs(along.y) < .9 else V((1, 0, 0)))
            side = (side - along * side.dot(along)).normalized()
            other = along.cross(side)
            r = radius(i / (len(path) - 1)) if callable(radius) else radius
            rows.append([p + (side * math.cos(math.tau * k / sides) + other * math.sin(math.tau * k / sides)) * r for k in range(sides)])
        self.grid(rows, color, finish, True, caps)

    def line(self, a, b, count=4):
        return [V(a).lerp(V(b), i / count) for i in range(count + 1)]

    def hoop(self, at, radius, thick, color, finish=PLAIN, turn=None, sides=8, count=20):
        rows = []
        for i in range(count + 1):
            t = math.tau * (i % count) / count
            out = V((math.cos(t), 0, math.sin(t)))
            ring = [out * (radius + thick * math.cos(math.tau * k / sides)) + UP * thick * math.sin(math.tau * k / sides) for k in range(sides)]
            rows.append([V(at) + (turn @ p if turn else p) for p in ring])
        bm = self.bm(color, finish)
        made = [[bm.verts.new(p) for p in row] for row in rows[:-1]]
        for i in range(count):
            for k in range(sides):
                bm.faces.new((made[i][k], made[i][(k + 1) % sides], made[(i + 1) % count][(k + 1) % sides], made[(i + 1) % count][k])).smooth = True

    # Surface of revolution from [radius, height] pairs. Ends close at small rings.
    def lathe(self, at, profile, color, finish=PLAIN, sides=16, turn=None, tint=None):
        rows = []
        for r, h in profile:
            ring = [V((math.cos(math.tau * k / sides) * max(r, .001), h, math.sin(math.tau * k / sides) * max(r, .001))) for k in range(sides)]
            rows.append([V(at) + (turn @ p if turn else p) for p in ring])
        self.grid(rows, color, finish, True, True, tint)

    def ball(self, at, radius, color, finish=PLAIN, squash=(1, 1, 1), sides=10, turn=None):
        shape = Matrix.Diagonal(V(squash))
        rows = max(4, sides // 2)
        profile = [(math.cos(math.pi * i / rows - math.pi / 2) * radius, math.sin(math.pi * i / rows - math.pi / 2) * radius) for i in range(rows + 1)]
        self.lathe(at, profile, color, finish, sides, turn @ shape if turn else shape)

    def leaf(self, at, toward, length, color, up=UP, wide=.32):
        along = V(toward).normalized()
        side = along.cross(up)
        side = side.normalized() if side.length > .01 else V((1, 0, 0))
        out = side.cross(along).normalized()
        if out.dot(up) < 0:
            out = -out
        rows, normals = [], []
        for i in range(6):
            t = i / 5
            mid = V(at) + along * length * t + out * length * .2 * math.sin(math.pi * t)
            w = length * wide * math.sin(math.pi * (.04 + .94 * t) ** .8)
            rows.append([mid - side * w + out * w * .22, mid - out * length * .025, mid + side * w + out * w * .22])
            normals.append([out] * 3)
        self.slab(rows, normals, length * .035, color, PLAIN)

    def daisy(self, at, size, out=V((0, .55, 1)), petal="fff3df", heart="f2ab22"):
        q = UP.rotation_difference(V(out).normalized()).to_matrix() @ facing(self.rng.random() * 6)
        for i in range(5):
            turn = q @ facing(math.tau * i / 5 + self.jig(.08))
            self.ball(V(at) + turn @ V((size * .56, 0, 0)), size * .43, petal, PLAIN, (1, .3, .82), 8, turn)
        self.ball(V(at) + q @ V((0, size * .1, 0)), size * .29, heart, PLAIN, (1, .7, 1), 8, q)

    # Loose cluster of leaves with daisies or violet heads on top.
    def bush(self, at, spread, blooms, greens, bloom=None, size=.12, out=V((0, .55, 1))):
        at = V(at)
        for i in range(int(18 + spread * 45)):
            a = self.rng.random() * math.tau
            way = V((math.cos(a), self.rng.uniform(.2, 1.4), math.sin(a)))
            self.leaf(at + V((way.x, 0, way.z)) * spread * .35 * self.rng.random(), way, spread * self.rng.uniform(.6, .95), self.pick(greens))
        for i in range(blooms):
            a = i * 2.4
            reach = spread * math.sqrt((i + .5) / blooms) * .92
            p = at + V((math.cos(a) * reach, spread * 1.1 - reach * .45 + self.jig(.03), math.sin(a) * reach))
            if bloom:
                self.head(p, size, bloom)
            else:
                self.daisy(p, size, V((math.cos(a) * .4, .8, .7 + math.sin(a) * .3)))

    # Round hydrangea head made of small florets.
    def head(self, at, size, colors):
        for i in range(16):
            y = 1 - i * 1.45 / 15
            a = i * 2.4
            r = math.sqrt(max(0, 1 - y * y))
            self.ball(V(at) + V((math.cos(a) * r, y * .85, math.sin(a) * r)) * size, size * .42, self.pick(colors), PLAIN, (1, 1, 1), 6)

    # Flat three-leaf emblem facing the viewer.
    def sprig(self, at, size, color, finish=PLAIN, turn=None):
        turn = turn or Matrix.Identity(3)
        for angle, length in ((0, 1), (.95, .8), (-.95, .8)):
            q = turn @ spin(V((0, 0, 1)), angle)
            self.ball(V(at) + q @ V((0, size * length * .55, 0)), size * length * .5, color, finish, (.58, 1, .14), 10, q)
        self.box(V(at) + turn @ V((0, -size * .2, 0)), (size * .13, size * .5, size * .14), color, finish, size * .04, turn)

    # Shingle laid over a curved surface. place(u, v) gives a point for u in -1..1 across, v in 0..1 down.
    def shingle(self, place, thick, lift, color, finish=FELT, vein=None, tip=.3):
        steps = (0, .25, .5, .64, .76, .86, .93, .975, 1) if tip == .3 else (0, .2, .36, .5, .6, .7, .79, .87, .93, .97, .992, 1)
        rows, normals = [], []
        for v in steps:
            half = 1 if v < .5 else max(.0, 1 - ((v - .5) / .5) ** 2.7) ** .43
            half = max(half, tip)
            row, norm = [], []
            for j in range(7):
                u = (j / 3 - 1) * half
                e = .01
                p = place(u, v)
                n = (place(u + e, v) - place(u - e, v)).cross(place(u, v + e) - place(u, v - e)).normalized()
                if n.dot(place.out) < 0:
                    n = -n
                dome = thick * (1 - .28 * abs(u) ** 3 - .3 * max(0, (v - .75) / .25) ** 3)
                row.append(p + n * (lift * (.15 + v) + dome))
                norm.append(n)
            rows.append(row)
            normals.append(norm)
        self.slab(rows, normals, thick * .85, color, finish)
        if vein and tip == .12:
            # Leaf veins ride just above the domed surface and run to the edge.
            def on(u, v):
                i = min(range(len(steps)), key=lambda k: abs(steps[k] - v))
                n = normals[i][3]
                dome = thick * (1 - .28 * abs(u) ** 3 - .3 * max(0, (v - .75) / .25) ** 3)
                return place(u, v) + n * (lift * (.15 + v) + dome + .006)
            self.tube([on(0, .04 + .9 * i / 12) for i in range(13)], .012, vein, FELT, 4)
            for v in (.22, .36, .5, .63):
                for s in (-1, 1):
                    self.tube([on(s * .78 * i / 5, v + .2 * i / 5) for i in range(6)], .008, vein, FELT, 3)
        elif vein:
            def on(u, v):
                i = max(range(len(steps)), key=lambda k: -abs(steps[k] - v))
                n = normals[i][3]
                return place(u, v) + n * (lift * (.15 + v) + thick * (1.02 - .5 * u * u))
            self.tube([on(0, v) for v in (.1, .4, .65, .88)], .013, vein, FELT, 4)
            for v in (.3, .5, .68):
                for s in (-1, 1):
                    self.tube([on(0, v), on(s * .34, v + .1), on(s * .62, v + .17)], .009, vein, FELT, 3)

    # Arch outline, from the left foot over the top to the right foot.
    def arch(self, half, spring, count=12):
        curve = [V((-half * math.cos(math.pi * i / count), spring + half * math.sin(math.pi * i / count), 0)) for i in range(count + 1)]
        return [V((-half, 0, 0))] + curve + [V((half, 0, 0))]

    # Solid arch, used for glass, dormers and dark door recesses.
    def arch_solid(self, at, half, spring, deep, color, finish, turn=None, count=12):
        ring = self.arch(half, spring, count)
        rows = [[V(at) + (turn @ (p + V((0, 0, z))) if turn else p + V((0, 0, z))) for p in ring] for z in (0, -deep * .5, -deep)]
        self.grid(rows, color, finish, True, True)

    # Arched frame from separate blocks, with an optional keystone.
    def arch_frame(self, at, half, spring, wide, deep, colors, blocks=7, jambs=2, keystone=None, turn=None):
        turn = turn or Matrix.Identity(3)
        mid = half + wide * .5
        for s in (-1, 1):
            for i in range(jambs):
                h = spring / jambs
                self.box(V(at) + turn @ V((s * mid, h * (i + .5), 0)), (wide, h - .012, deep), self.pick(colors), UPRIGHT, .03, turn, 0, .006)
        for i in range(blocks):
            rows = []
            a, b = math.pi * (i + .02) / blocks, math.pi * (i + .98) / blocks
            for k in range(5):
                t = a + (b - a) * k / 4
                d = V((-math.cos(t), math.sin(t), 0))
                c = V((0, spring, 0))
                e = min(.03, wide * .25)
                shape = ((half, -deep * .5 + e), (half + e, -deep * .5), (half + wide - e, -deep * .5), (half + wide, -deep * .5 + e),
                         (half + wide, deep * .5 - e), (half + wide - e, deep * .5), (half + e, deep * .5), (half, deep * .5 - e))
                rows.append([V(at) + turn @ (c + d * r + V((0, 0, z))) for r, z in shape])
            self.grid(rows, self.pick(colors), WOOD, True, True)
        if keystone:
            self.box(V(at) + turn @ V((0, spring + mid, deep * .12)), (wide * .8, wide * 1.45, deep * 1.15), keystone, WOOD, .04, turn, 0, .008, -.18)

    def finish(self, collection):
        for key, bm in self.parts.items():
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            for v in bm.verts:
                v.co = (v.co.x, -v.co.z, v.co.y)
            mesh = bpy.data.meshes.new(f"{self.name}_{key}")
            bm.to_mesh(mesh)
            bm.free()
            mesh.set_sharp_from_angle(angle=math.radians(48))
            color = key.split("_")[0]
            mat = bpy.data.materials.get(key) or bpy.data.materials.new(key)
            mat.diffuse_color = [(int(color[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4)] + [1]
            mesh.materials.append(mat)
            if mesh.color_attributes:
                mesh.color_attributes.active_color_index = 0
                mesh.color_attributes.render_color_index = 0
            obj = bpy.data.objects.new(mesh.name, mesh)
            collection.objects.link(obj)
        return sum(len(o.data.polygons) for o in collection.objects)
