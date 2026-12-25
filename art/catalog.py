portraits=root/'art/portraits.py'
exec(compile(portraits.read_text(),str(portraits),'exec'))
"""Run from build.py, using the island's geometry helpers and palette."""
out=models/'kit'
out.mkdir(exist_ok=True)
def begin(name):
    global batches,group,leaves,leaf_uv
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mats.clear()
    batches=defaultdict(bmesh.new)
    group=name
    leaves=batches['LeafBlades']
    leaf_uv=leaves.loops.layers.uv.new('LeafUV')

def save(key,pivots={}):
    for name,bm in batches.items():
        if not bm.verts:
            bm.free()
            continue
        pivot=Vector(pivots.get(name,(0,0,0)))
        for v in bm.verts:
            v.co-=pivot
        mesh=bpy.data.meshes.new(name)
        bm.to_mesh(mesh)
        if name=='Head': skin_material(mesh)
        bm.free()
        for m in mats.values():
            mesh.materials.append(m)
        obj=bpy.data.objects.new(name,mesh)
        obj.location=pivot
        bpy.context.scene.collection.objects.link(obj)
        if name.endswith('Trim'):
            bevel=obj.modifiers.new('Roundover','BEVEL')
            bevel.width=.018
            bevel.segments=3
    if key in ['fox','bear','cat','owl']:
        bpy.context.preferences.filepaths.save_version=0
        bpy.ops.wm.save_as_mainfile(filepath=str(root/'art'/(key.capitalize()+'.blend')),compress=True)
    bpy.ops.export_scene.gltf(filepath=str(out/(key+'.glb')),export_apply=True,export_yup=True)

def at(x,y,z):
    return Vector((x,y,z))
for key in ['orchard','cherry']:
    begin('Bark')
    tree(0,0,0,key=='cherry')
    save(key)
begin('Hearth')
fire_ring(2.38,2.38)
save('campfire')
begin('Wood')
log_mesh(at(0,0,.326),Vector((1,0,0)))
save('log')
begin('Lantern')
lantern(at(0,0,0))
save('lantern')
begin('Garden')
for i in range(8):
    p=at(.34*cos(i*2.4)*i/7,.34*sin(i*2.4)*i/7,0)
    h=r(.235,.427)
    timber(p,p+up*h,.027,.021,'518638',6)
    for j in range(4):
        t=j*pi*.5+i
        shape(p+at(.086*cos(t),.086*sin(t),.11),(.29,.129,.09),'83aa37',(0,-.56,t))
    for j in range(6):
        t=j*pi/3
        shape(p+at(.083*cos(t),.083*sin(t),h),(.174,.096,.082),['ffbf22','fff8d6','ff8563'][i%3],(0,-.28,t))
    shape(p+up*(h+.028),(.112,.112,.092),'f89818')
save('flowers')
begin('Caps')
for i in range(5):
    p=at(.31*cos(i*2.4)*i/4,.31*sin(i*2.4)*i/4,0)
    h=.41-i*.049
    timber(p,p+up*h,.08,.061,'ffe5aa')
    shape(p+up*h,(h*1.31,h*1.31,h*.84),'dd4a2a')
    for j in range(6):
        shape(p+at(h*.37*cos(j*1.05),h*.37*sin(j*1.05),h*.31),(.077,.077,.065),'fff3d4')
save('mushrooms')
begin('Timber')
for x in [-.79,.79]:
    block((x,0,.24),(.21,.65,.48),wood)
    block((x,.31,.72),(.163,.15,.72),wood)
for y in [-.28,0,.28]:
    block((0,y,.458),(2,.266,.123),oak)
for z in [.75,.97]:
    block((0,.32,z),(2,.156,.204),oak)
save('bench')
begin('Picket')
for i in range(4):
    x=(i-1.5)*.47
    block((x,0,.43),(.32,.15,.86),oak)
    shape((x,0,.854),(.33,.16,.19),oak)
for h in [.21,.59]:
    block((0,.115,h),(1.93,.12,.14),wood)
save('fence')
begin('Stool')
for j in range(3):
    t=j*2*pi/3
    timber(at(.294*cos(t),.294*sin(t),0),at(.17*cos(t),.17*sin(t),.462),.073,.059,wood)
timber(at(0,0,.416),at(0,0,.54),.396,.39,oak,24)
save('stool')
begin('Crate')
block((0,0,.411),(.82,.818,.82),wood)
for s in [-1,1]:
    for z in [.066,.747]:
        block((0,s*.421,z),(.9,.082,.111),oak)
        block((s*.421,0,z),(.08,.84,.111),oak)
    block((0,s*.421,.411),(.95,.083,.102),oak,(0,-.691,0))
    for j in [-1,1]:
        block((s*.391,j*.416,.41),(.099,.098,.69),oak)
save('crate')
begin('Picnic')
for i in range(10):
    for j in range(7):
        block(((i-4.5)*.214,(j-3)*.214,.03),(.215,.215,.052),['fff4d9','f49979','c84634'][i%2+j%2])
block((-.52,.23,.24),(.6,.45,.36),oak)
for j in range(10):
    t=pi*j/9
    shape((-.52+.28*cos(t),.23,.425+.206*sin(t)),(.116,.086,.103),wood)
for i in range(3):
    shape((.22+i*.18,.13*sin(i*3.8),.155),(.2,.2,.22),['ce4523','ffb821','9db541'][i])
save('picnic')

# Pip is authored and exported separately. Ordinary island rebuilds must
# preserve both Panda.blend and kit/panda.glb, including manual edits.
def puff(p,s,c,rot=(0,0,0)):
    shape(p,s,c,rot,detail=3)


# Playset, fruit and instrument for the first notebook dictionary.
begin('Ball')
puff((0,0,0),(.64,.64,.64),'fff7d8')
# Curved pentagon panels on a stitched cream ball.
for i in range(12):
    v=(i+.5)/12
    n=Vector((cos(i*2.4)*(4*v*(1-v))**.5,sin(i*2.4)*(4*v*(1-v))**.5,2*v-1))
    u=n.orthogonal().normalized()
    w=n.cross(u)
    bm=batches[group]
    center=bm.verts.new(n*.326)
    ring=[bm.verts.new((n+u*.374*cos(t*1.257)+w*.374*sin(t*1.257)).normalized()*.329) for t in range(5)]
    for j in range(5):
        f=bm.faces.new([center,ring[j-1],ring[j]])
        f.material_index=paint('ba3526')
        f.smooth=True
save('ball')
begin('Posts')
for s in [-1,1]:
    x=1.43*s
    timber(at(x,-.45,0),at(x,-.45,1.94),.086,.087,oak)
    timber(at(x,.46,.051),at(x,-.45,1.86),.065,.062,wood)
    timber(at(x,-.45,.06),at(x,.46,.06),.065,.067,wood)
    for z in [.13,1.71]:
        for j in range(3):
            timber(at(x,-.45,z+.048*j),at(x,-.45,z+.048*j+.043),.098,.098,'fff2ce')
    for j in range(1,8):
        z=j*.22
        timber(at(x,-.45,z),at(x,.46-z*.5,z),.016,.016,'ffdda0',6)
timber(at(-1.54,-.45,1.85),at(1.54,-.45,1.85),.082,.082,oak)
for j in range(14):
    x=-1.43+j*.22
    timber(at(x,.46,.04),at(x,-.45,1.85),.017,.017,'fff0c4',6)
for j in range(9):
    z=.045+j*.22
    timber(at(-1.43,.46-z*.5,z),at(1.43,.46-z*.5,z),.016,.016,'fff0c4',6)
save('goal')
begin('Apple')
puff((0,0,.205),(.423,.426,.396),'e3311b')
timber(at(0,0,.32),at(.058,0,.522),.026,.022,wood)
puff((-.058,0,.448),(.23,.121,.057),'86ae31',(0,.46,0))
save('apple')
begin('Guitar')
puff((0,0,.337),(.702,.237,.692),wood)
puff((0,0,.681),(.543,.225,.532),wood)
puff((0,-.046,.337),(.647,.213,.661),'f4ad4d')
puff((0,-.049,.681),(.51,.2,.495),'f4ad4d')
puff((0,-.147,.551),(.233,.045,.232),dark)
block((0,-.078,1.121),(.142,.106,.766),dark)
block((0,-.074,1.58),(.194,.119,.272),wood)
block((0,-.155,.261),(.29,.078,.068),dark)
for i in range(4):
    x=(i-1.5)*.026
    timber(at(x,-.182,.27),at(x,-.146,1.616),.006,.006,'fff6cd',5)
for j in range(3):
    timber(at(-.164,-.074,1.51+j*.073),at(.164,-.074,1.51+j*.073),.021,.021,'ffd261',8)
save('guitar')





# Villager kit based on Character-Sprite-Drafts.png. All share the animated pivots.
def villager(key, fur, light, dark, shirt, scarf):
    global group
    begin('Body')
    pivots={'Head':(0,0,.97),'Tail':(0,-.18,.43)}
    outfit(key,shirt,scarf,dark)
    group='Head'
    make_face(key,fur,light)
    for s,side in [(-1,'L'),(1,'R')]:
        group='Paw'+side
        pivots[group]=(s*.32,0,.82)
        sleeve=.245 if key=='cat' else .19
        puff((s*.353,0,.723),(sleeve,.249,.236),'ffe1b9' if key!='owl' else fur)
        if key!='owl': puff((s*.403,.029,.638),(.249,.284,.101),'ffe8c5',(.23,-s*.31,0))
        puff((s*.42,.045,.58),(.22,.24,.304),fur if key!='fox' else dark)
        group='Boot'+side
        pivots[group]=(s*.174,0,.37)
        puff((s*.174,0,.281),(.28,.35,.36),dark)
        if key!='owl': puff((s*.174,.011,.234),(.302,.376,.086),dark)
        puff((s*.174,.06,.12),(.31,.43,.24),fur if key=='cat' else ('72412a' if key!='owl' else 'db9b35'))
    group='Tail'
    if key in ('fox','cat'):
        brush_tail(key,fur,light)
    elif key=='bear':
        puff((0,-.27,.44),(.24,.22,.24),fur)
    else:
        for i in [-1,0,1]:
            puff((i*.13,-.26,.46),(.17,.30,.39),fur,(.38,0,0))
    save(key,pivots)

villager('fox','ee772d','fff0ce','674336','ffdc9c','986638')
villager('bear','80819c','ffe1b3','885337','e6a55b','79984a')
villager('cat','aad5bd','fff2d5','956290','824b7a','9a3659')
villager('owl','8a5136','ffe3bd','a9704a','ffdfac','5a6931')
