"""Export the open Blender source, preserving the authored scene."""
import bpy
from pathlib import Path

source = Path(bpy.data.filepath)
if not source.is_file():
    raise RuntimeError("Save the source in the art directory first.")
key = source.stem.lower()
output = source.parents[1] / "game/models" / (key + ".glb")
if key in ["panda","fox","bear","cat","owl"]:
    output = output.parent / "kit" / (key + ".glb")
if source.parent.name == "folk":
    output = source.parents[2] / "game/models/folk" / (key + ".glb")
if not output.parent.is_dir():
    raise RuntimeError("Expected game/models beside art.")
if key == "panda" or source.parent.name == "folk":
    helper = (source.parents[1] if source.parent.name == "folk" else source.parent) / "pip_export.py"
    exec(compile(helper.read_text(),str(helper),"exec"))
    export_pip(output)
elif key == "village":
    helper = source.parent / "village_export.py"
    exec(compile(helper.read_text(),str(helper),"exec"))
    export_village(output.parent / "riverbend")
elif key == "rabbit":
    helper = source.parent / "rabbit_export.py"
    exec(compile(helper.read_text(),str(helper),"exec"))
    export_rabbit(output)
else:
    bpy.ops.export_scene.gltf(filepath=str(output),export_format='GLB',
                              export_apply=True,export_yup=True)

