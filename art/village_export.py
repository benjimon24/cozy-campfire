import bpy


def export_village(folder):
    """Write one GLB per top-level collection."""
    folder.mkdir(parents=True, exist_ok=True)
    for group in bpy.context.scene.collection.children:
        bpy.ops.object.select_all(action='DESELECT')
        for obj in group.all_objects:
            obj.select_set(True)
        bpy.ops.export_scene.gltf(filepath=str(folder / (group.name + ".glb")), export_format='GLB', use_selection=True,
                                  export_apply=True, export_yup=True, export_texcoords=False, export_vertex_color='ACTIVE', export_all_vertex_colors=False)
