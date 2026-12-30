"""Export the editable character through the shared modular pipeline."""
from pathlib import Path

def export_pip(path):
    import bpy,json
    # Winged villagers save their own hinges in the scene.
    saved=bpy.context.scene.get('pivots')
    pivots=json.loads(saved) if saved else {'Head':(0,0,.96),'Body':(0,0,0),'Tail':(0,-.17,.419),
            'PawL':(-.322,0,.793),'PawR':(.322,0,.793),
            'BootL':(-.173,0,.37),'BootR':(.173,0,.37)}
    helper=Path(__file__).resolve().parent/'character_export.py'
    api={'FOLDER':helper.parent}
    exec(compile(helper.read_text(),str(helper),'exec'),api)
    api['export_character'](path,pivots,False)
