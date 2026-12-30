"""Export the editable character through the shared modular pipeline."""
from pathlib import Path

def export_rabbit(path):
    pivots={'Coat':(0,0,.46),'Head':(0,0,1.03),'Eyes':(0,0,1.355),'Satchel':(0,-.2,.77)}
    for s,side in [(-1,'L'),(1,'R')]:
        pivots['Ear'+side]=(s*.186,0,1.59)
        pivots['Arm'+side]=(s*.317,0,.858)
        pivots['Boot'+side]=(s*.183,0,.42)
    helper=Path(__file__).resolve().parent/'character_export.py'
    api={'FOLDER':helper.parent}
    exec(compile(helper.read_text(),str(helper),'exec'),api)
    api['export_character'](path,pivots,True)
