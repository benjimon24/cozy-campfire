import bpy, bmesh

# Awning cloth lets sunlight through to the goods, as in the study. 13 and 14 are fountain water, 24 is foam.
CLEAR = {"ffe4c2", "ea6d58", "8fa06e", "fff0da", "f2a33e"}
WATER = {"13", "14", "24"}
# Colours that let light through on the food models only: the stove's awning, and ripe tomatoes, which would speckle each other.
FOOD_CLEAR = {"stove": {"fbeed6", "93ab7c"}, "tomato_bed": {"dc3f2e", "e24c35", "d13527"}}
# Small round food needs a closer shadow shape, or its own shadow speckles it.
CLOSE = ("food_", "dish_", "supper_", "tomato_")


def shadow_caster(group):
    """One merged, thinned copy of a model. The game draws it into shadow maps only."""
    clear = CLEAR | FOOD_CLEAR.get(group.name, set())
    bm = bmesh.new()
    for obj in group.all_objects:
        color, finish = obj.data.materials[0].name.split("_")
        if color not in clear and finish not in WATER:
            bm.from_mesh(obj.data)
    # Specks such as salt and stitches are smaller than a shadow texel.
    seen, specks = set(), []
    for start in bm.verts:
        if start in seen:
            continue
        seen.add(start)
        island, queue = [], [start]
        while queue:
            v = queue.pop()
            island.append(v)
            for e in v.link_edges:
                other = e.other_vert(v)
                if other not in seen:
                    seen.add(other)
                    queue.append(other)
        size = [max(v.co[i] for v in island) - min(v.co[i] for v in island) for i in range(3)]
        if sorted(size)[1] < .05:
            specks += island
    bmesh.ops.delete(bm, geom=specks, context='VERTS')
    for layer in list(bm.loops.layers.color.values()):
        bm.loops.layers.color.remove(layer)
    mesh = bpy.data.meshes.new(group.name + "_shadow")
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(bpy.data.materials.get("shadow_0") or bpy.data.materials.new("shadow_0"))
    obj = bpy.data.objects.new(mesh.name, mesh)
    group.objects.link(obj)
    thin = obj.modifiers.new("Thin", 'DECIMATE')
    close = group.name.startswith(CLOSE)
    thin.ratio = .55 if close else .22
    # Thinning moves the surface. Pull it in so it cannot speckle the detail it stands for.
    inset = obj.modifiers.new("Inset", 'DISPLACE')
    inset.strength, inset.mid_level = -.022 if close else -.014, 0
    return obj


def export_village(folder):
    """Write one GLB per top-level collection."""
    folder.mkdir(parents=True, exist_ok=True)
    for group in bpy.context.scene.collection.children:
        caster = shadow_caster(group)
        bpy.ops.object.select_all(action='DESELECT')
        for obj in group.all_objects:
            obj.select_set(True)
        bpy.ops.export_scene.gltf(filepath=str(folder / (group.name + ".glb")), export_format='GLB', use_selection=True,
                                  export_apply=True, export_yup=True, export_texcoords=False, export_vertex_color='ACTIVE', export_all_vertex_colors=False)
        bpy.data.objects.remove(caster)
