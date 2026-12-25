import bpy, bmesh, random, json
from pathlib import Path
from math import sin, cos, pi, atan2, hypot
from mathutils import Vector, Euler
from collections import defaultdict

root = Path(__file__).resolve().parents[1]
models = root / 'game/models'
models.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
random.seed(31)
r = random.uniform
pick = random.choice
scene = bpy.context.scene
scene.unit_settings.system = 'METRIC'
mats = {}
batches = defaultdict(bmesh.new)
layout = dict(banks=[], obstacles=[], props={})

def prop(name,kind,x,y,size,yaw=0.):
    # Keep authored geometry in place in Blender. Godot restores each local pivot.
    name=name.replace('.','p').replace('-','m')
    layout['props'][name]=dict(kind=kind, origin=[x,0,-y], size=size, yaw=yaw)
    return name
def paint(hexcode):
    if hexcode not in mats:
        m = bpy.data.materials.new('Glaze '+hexcode)
        m.diffuse_color = [((int(hexcode[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4)]+[1]
        m.roughness = .83
        mats[hexcode]=m
    return list(mats).index(hexcode)

# Cache primitive topology so building a leaf never scans the entire canopy.
templates={}
def shape(p, size, color, rot=(0,0,0), box=False, detail=2):
    bm=batches[group+(' Trim' if box else '')]
    key=(box,detail)
    if key not in templates:
        tmp=bmesh.new()
        if box:
            bmesh.ops.create_cube(tmp,size=1)
        else:
            bmesh.ops.create_icosphere(tmp,subdivisions=detail,radius=.5)
        tmp.verts.index_update()
        templates[key]=([v.co.copy() for v in tmp.verts],[[v.index for v in f.verts] for f in tmp.faces])
        tmp.free()
    coords,faces=templates[key]
    mat=paint(color)
    mx=Euler(rot).to_matrix()
    origin=Vector(p)
    vs=[bm.verts.new(mx @ Vector((a*size[0],b*size[1],c*size[2]))+origin) for a,b,c in coords]
    for face in faces:
        f=bm.faces.new([vs[i] for i in face])
        f.material_index=mat
        f.smooth=not box

def block(p,s,c,rot=(0,0,0)):
    shape(p,s,c,rot,True)

wood='98522e'
oak='ce8347'
dark='683622'
cream='ffdf9f'
grass='93bd4f'
def beam(a,b,w,c):
    v=Vector(b)-Vector(a)
    block((Vector(b)+Vector(a))/2,(w,w,v.length+w*.4),c,v.to_track_quat('Z','Y').to_euler())

def bank(x,y,w,d,h,name,play=False):
    global group
    group=name
    bm=batches[group]
    pts=[]
    for i in range(96):
        t=2*pi*i/96
        k=1+.036*sin(5*t+x)+.028*cos(8*t+y)+.012*sin(13*t)
        pts.append((w*cos(t)*k,d*sin(t)*k))
    if play:
        layout['banks'].append([(x+a,y+b) for a,b in pts])
    last=None
    for z,k,c in [(-1.6,.94,'947359'),(h-.52,1,'be9068'),(h-.24,.994,'dbad76'),(h-.21,1,'75963b'),(h-.09,1.002,'89ad40'),(h,.986,grass)]:
        ring=[bm.verts.new((x+a*k,y+b*k,z)) for a,b in pts]
        if last:
            for i in range(96):
                f=bm.faces.new((last[i-1],last[i],ring[i],ring[i-1]))
                f.material_index=paint(c)
                f.smooth=True
        last=ring
    f=bm.faces.new(last)
    f.material_index=paint(grass)
    for i,(a,b) in enumerate(pts):
        if i%2==0:
            in_falls = name == "Falls" and 2.1 < x+a < 5.7 and b < 0
            shape((x+a*.985,y+b*.985+(.88 if in_falls else 0),h-.63),(r(.75,1.6),r(.8,1.45),r(.8,1.22)),pick(['a88c7e','b8a18b','948278','d1b799']),(r(-.4,.4),r(-.3,.3),i),detail=1)
bank(-4,0,6.6,7.3,0,'Orchard',True)
bank(13.2,0,7.9,7.4,0,'Meadow',True)
bank(3,12,12,4.1,1.65,'Falls')
bank(-11,8,5,5,1,'Hills')
bank(15,12,6,4,2.4,'Ridge')
group='Footbridge'
for i in range(17):
    x=1.38+i*.31
    block((x,0,-.056),(.302,2.14,.18),pick([oak,'cd894e','e2a563']))
for side in [-1,1]:
    for i in range(5):
        x=1.55+1.15*i
        block((x,side,.42),(.21,.24,1.05),wood)
        block((x,side,.96),(.28,.28,.14),oak)
        for j in range(3):
            block((x,side,.55+.064*j),(.24,.27,.058),'efd097')
    for z in [.35,.81]:
        block((3.85,side,z),(4.85,.15,.15),oak)
group='Honey Cottage'
layout['obstacles'].append([-4,3,4.8,3.9])
block((-4,3,1.36),(4.8,3.9,2.72),cream)
block((-4,3,.18),(4.98,4.04,.36),'b77e56')
for s in [-1,1]:
    block((-4+2.28*s,1.03,1.4),(.24,.24,2.8),wood)
    for j in range(7):
        x=.21+.408*j
        z=4.6-x*.78
        block((-4+s*x,3,z),(.63,4.9,.26),wood,(0,s*.66,0))
        for i in range(11):
            shape((-4+s*x,.68+i*.464,z+.13),(.87,.62,.29),pick(['e56238','cf4931','f07947','de5336']),(0,s*.66,0))
    beam((-4,.49,4.68),(-4+s*2.91,.49,2.39),.23,oak)
    x=-4+1.56*s
    for depth,rad,c in [(.99,1.14,wood),(.91,.95,'ffe89a')]:
        shape((x,depth,1.49),(rad,.24,rad),c,detail=3)
    block((x,.76,1.49),(.077,.08,.94),wood)
    block((x,.76,1.49),(.94,.08,.077),wood)
    block((x,.71,.92),(1.34,.46,.25),oak)
    for i in range(8):
        shape((x+r(-.55,.55),.59,r(1,1.18)),(.23,.25,.21),pick(['719739','fa7961','ffcf42']))
for j in range(17):
    block((-4,3,2.69+j*.1),(4.73-j*.275,3.88,.14),cream)
for y,rad,c in [(.98,1.02,wood),(.9,.79,'ffc65b')]:
    shape((-4,y,3.37),(rad,.2,rad),c)
block((-4,.77,3.37),(.78,.08,.08),wood)
block((-4,.77,3.37),(.08,.08,.78),wood)
for y,w,c in [(.87,1.88,wood),(.77,1.52,'418581')]:
    if y==.77:
        block((-4,.756,.72),(1.55,.05,1.46),'301c27')
        shape((-4,.755,1.43),(1.56,.104,1.56),'301c27',detail=3)
        group='CottageDoor'
    block((-4,y,.72),(w,.2,1.46),c)
    shape((-4,y,1.43),(w,.24,w),c,detail=3)
for j in range(-3,4):
    block((-4+j*.2,.654,.9),(.018,.025,1.69),'356867')
shape((-3.51,.59,1),(.17,.15,.17),'ffba32')
group='Honey Cottage'
block((-5.65,3.85,4),(.67,.74,2.24),'b65a40')
block((-5.65,3.85,5.1),(.91,.96,.25),'ffc282')

def timber(a,b,r1,r2,c,segments=14):
    start,end=Vector(a),Vector(b)
    axis=(end-start).normalized()
    side=axis.orthogonal().normalized()
    up=axis.cross(side)
    bm=batches[group]
    circles=[]
    for center,radius in [(start,r1),(end,r2)]:
        circles.append([bm.verts.new(center+radius*(cos(t*2*pi/segments)*side+sin(t*2*pi/segments)*up)) for t in range(segments)])
    lo,hi=circles
    for j in range(segments):
        f=bm.faces.new((lo[j-1],lo[j],hi[j],hi[j-1]))
        f.material_index=paint(c)
        f.smooth=True
    for ring in (lo[::-1],hi):
        bm.faces.new(ring).material_index=paint(c)


# Leaf rows wrap each branch crown. UV.x runs from edge to edge and
# UV.y runs from stem to tip, so the painted midrib bends with the blade.
leaves=batches['LeafBlades']
leaf_uv=leaves.loops.layers.uv.new('LeafUV')
foliage=random.Random(845)
def blade(origin,forward,across,length,width,color,curve):
    normal=forward.cross(across).normalized()
    material=paint(color)
    coords={}
    previous=None
    for t,spread in [(0,.09),(.17,.66),(.38,.96),(.6,1),(.79,.8),(.924,.47),(1,.025)]:
        ridge=origin+forward*(length*(t-.5))+normal*(length*(.096-curve*(t-.48)**2))
        row=[]
        for s in [-1,0,1]:
            pos=ridge+across*(s*spread*width*.5)-normal*(abs(s)*spread*width*.156)
            v=leaves.verts.new(pos)
            coords[v]=(.5+.5*s,1-t)
            row.append(v)
        if previous:
            for j in [0,1]:
                f=leaves.faces.new((previous[j],row[j],row[j+1],previous[j+1]))
                f.material_index=material
                f.smooth=True
                for loop in f.loops:
                    loop[leaf_uv].uv=coords[loop.vert]
        previous=row

def canopy(center,size,colors,blossom):
    jitter=foliage.uniform
    phase=jitter(0,6.28)
    shape(center,(1.84*size,1.84*size,1.62*size),colors[0],detail=2)
    for tier,(v,count) in enumerate([(-.71,11),(-.22,14),(.26,14),(.73,11),(1.18,6)]):
        for j in range(count):
            a=phase+(j+jitter(-.105,.105)+.47*(tier%2))*2*pi/count
            angle=v+jitter(-.093,.093)
            n=Vector((cos(a)*cos(angle),sin(a)*cos(angle),sin(angle)))
            tangent=Vector((-sin(a),cos(a),0))
            down=n.cross(tangent)*-1
            tilt=jitter(-.3,.3)
            fwd=down*cos(tilt)+tangent*sin(tilt)
            side=tangent*cos(tilt)-down*sin(tilt)
            reach=size*(1.032+.028*tier+jitter(-.038,.038))
            p=center+Vector((n.x,n.y,.87*n.z))*reach
            color=colors[foliage.choice([[0,1,1],[1,1,2],[1,2,2],[2,2,3],[2,3,3]][tier])]
            # A slight outward curl keeps the tips visible above the row beneath.
            fwd=(fwd+n*.2).normalized()
            blade(p,fwd,side,size*jitter(.74,.91),size*jitter(.535,.67),color,jitter(.44,.64))
            if blossom and tier in (1,2,3) and j%4==1:
                base=p+n*.119+down*.116
                for k in range(5):
                    axis=side*cos(k*1.257)+down*sin(k*1.257)
                    shape(base+axis*.081,(.137,.134,.124),'ffcccb',detail=1)
                shape(base+n*.046,(.084,.086,.086),'ffb64e',detail=1)
            if not blossom and tier==1 and j==2 and foliage.random()<.61:
                fruit=p+n*.148+down*.32
                shape(fruit,(.351,.35,.364),'f78c34',detail=2)
                blade(fruit+Vector((0,0,.181)),tangent,down,.264,.148,'57842a',.53)


tree_number=0
def tree(x,y,z,blossom=False,separate=False):
    global group,leaves,leaf_uv,tree_number
    suffix=''
    if separate:
        tree_number+=1
        suffix=' Tree%02d'%tree_number
    leaves=batches['LeafBlades'+suffix]
    leaf_uv=leaves.loops.layers.uv.get('LeafUV') or leaves.loops.layers.uv.new('LeafUV')
    if z==0:
        layout['obstacles'].append([x,y,.72,.72])
    lean=r(-.32,.32)
    height=r(.88,1.16)
    group='Bark'+suffix
    elbow=(x+lean,y,1.38+z)
    timber((x,y,z-.05),elbow,.365,.244,'734026')
    timber(elbow,(x+lean*.5,y,z+2.7),.256,.137,'80452b')
    for j in range(7):
        t=j*.898
        timber((x+.63*cos(t),y+.63*sin(t),z-.053),(x+lean*.39,y,z+.55),.088,.181,'814627')
    for j in range(13):
        t=j*.483
        timber((x+.35*cos(t),y+.35*sin(t),z),(x+lean+.23*cos(t+.18),y+.23*sin(t+.18),z+1.42),.036,.023,'955637' if j%3 else '603323',8)

    colors=pick([['406c32','689632','93b638','bdd94e'],['2f683b','528639','77ab44','aed25c']])
    if blossom:
        colors=['c04e77','e67890','ffabb0','ffd8c3']
    phase=r(0,6.28)
    for i in range(8):
        t=i*1.047+phase
        rad=r(.79,1.32) if i<6 else .46
        a,b=cos(t)*rad+lean,sin(t)*rad
        h=height*(r(2.45,3.06) if i<6 else r(3.55,4.19))
        group='Bark'+suffix
        fork=Vector((x+lean+a*.56,y+b*.55,z+1.58+(h-1.6)*.29))
        timber(elbow,fork,.168,.114,'75402a')
        timber(fork,(x+a,y+b,z+h),.118,.047,'824726')
        group=('Cherry' if blossom else 'Orchard trees')+suffix
        size=r(.86,1.13)
        center=Vector((x+a,y+b,z+h))
        canopy(center,size,colors,blossom)
        # Keep existing island scatter and later branch placements reproducible.
        for _ in range(24*(3+3*6)):
            random.random()

for pos in [(-8,1,0),(-1,4,0),(-8.83,-3.24,0,True),(8,3,0,True),(12.3,4.5,0),(19.1,2.81,0),(-5,11,1.65),(-2,10,1.65),(1,11,1.65),(7,11,1.65),(10,12,1.65),(-10,8,1),(15,9,2.4)]:
    tree(*pos,separate=pos[2]==0)
group='Garden'
for cx,cy in [(-6,-1),(-2,-.6),(-7.4,-2),(-7.3,-4.4),(-3,-5.41),(1,2),(1,-3),(7,2),(8,-3),(12,3),(13,-3),(10,-4)]:
    group=prop(f"Flowers_{cx}_{cy}","flowers",cx,cy,[1.76,.42,1.48])
    for i in range(9):
        x,y=cx+r(-.84,.84),cy+r(-.65,.65)
        shape((x,y,.09),(.48,.42,.43),pick(['6ca53d','84b837','4e8e42']),detail=1)
        c=pick(['fff7de','ff955c','ffce38'])
        for j in range(5):
            shape((x+.098*cos(j*1.257),y+.098*sin(j*1.257),.31),(.15,.15,.095),c,detail=1)
        shape((x,y,.35),(.116,.116,.11),'ff9d19',detail=1)
group='Garden'
for x,y in [(-4,.25),(-4,-.5),(-3.8,-1.24),(-3.3,-1.9),(-2.5,-2.41),(-1.6,-2.75),(-.65,-2.98),(0,-2.25),(.52,-1.53),(1,-.81),(1.22,-.11)]:
    shape((x,y,.001),(1.28,.93,.073),pick(['efd09c','f7dcaa','e9bb86']),(0,0,r(-.45,.45)))
group='Wild grass'
for cx,rx,ry in [(-4,6.6,7.3),(13.2,7.9,7.4),(3,12,4.1)]:
    for i in range(620):
        t=r(0,6.28)
        k=r(.14,.93)**.6
        x,y=cx+cos(t)*rx*k,sin(t)*ry*k
        z=0
        if cx==3:
            z=1.65
            y+=12
        if cx==-4 and -5<x<1.4 and -3.6<y<2:
            continue
        if 5<x<10 and abs(y)<1:
            continue
        if i%3:
            shape((x,y,z+.006),(r(.08,.28),.09,.015),pick(['c7d861','97bb4a','acc954']),detail=1)
        else:
            for j in range(-1,2):
                shape((x+j*.054,y,z+.067),(.063,.058,r(.13,.24)),pick(['74a432','a2c437','c8d94d']),(0,j*.51,0),detail=1)
group='Paddock'
for x,y,n in [(-6.5,0,4),(10,2,6),(8,-4,4)]:
    group=prop(f"Fence_{x}_{y}",'fence',x,y,[n*.56,.85,.22])
    for i in range(n):
        a=x+(i-(n-1)*.5)*.56
        block((a,y,.37),(.32,.16,.76),oak)
        shape((a,y,.74),(.33,.17,.18),oak)
    for z in [.21,.53]:
        block((x,y+.11,z),(n*.56,.14,.12),wood)
group='Upland'
for x in range(-18,24,3):
    shape((x,18,r(-.7,.3)),(8,7,r(7,13)),pick(['70a975','779c69','689673']))
for x in [-7,-4,-1,1,6,8,11]:
    for i in range(6):
        shape((x+r(-1.2,1.2),9.6+r(-.6,.6),1.86),(1.38,1.28,r(.85,1.63)),pick(['519145','689d37','84b449']))
group='Cascade'
bm=batches[group]
last=None
for y,z in [(11,1.7),(9,1.7),(8,1.7),(7.74,1.68),(7.48,1.60),(7.30,1.47),(7.17,1.27),(7.06,.96),(6.97,.58),(6.87,.1),(6.75,-.48),(6.65,-.85)]:
    row=[bm.verts.new((2.16+j*.086,y+.044*sin(j*1.4),z+.027*cos(j*2.2))) for j in range(41)]
    if last:
        for j in range(40):
            f=bm.faces.new((last[j],row[j],row[j+1],last[j+1]))
            f.material_index=paint('4ccccd')
            f.smooth=True
    last=row
group='Spindrift'
for j in range(62):
    shape((r(2.08,5.68),r(6.06,6.86),r(-.63,-.45)),(r(.2,.61),r(.32,.73),r(.18,.57)),'defefa')
for x in [1.79,5.95]:
    for i in range(11):
        shape((x+r(-.45,.45),r(7.29,8.2),r(-.47,1.16)),(1.23,1.36,1.13),pick(['948278','b8a18b','a88c7e']),detail=1)
    for i in range(8):
        shape((x+r(-.49,.49),r(7.34,8.2),1.51),(.74,.83,.71),pick(['528639','77ab44']))
group='Reeds'
for x,y in [(1.91,-3.9),(5.93,-3.72),(-1,-6.92),(8.15,-5.87),(2.04,4),(6.17,3.97)]:
    for i in range(19):
        a,b=x+r(-.34,.34),y+r(-.27,.27)
        shape((a,b,-.28),(.093,.082,r(.75,1.71)),pick(['749e3d','a9c736','46814b']),(r(-.47,.47),r(-.49,.49),0),detail=1)
    for i in range(3):
        a,b=x+r(-.61,.61),y-r(.4,1.2)
        shape((a,b,-.574),(.62,.53,.062),'68ab50')
        if i==0:
            for j in range(7):
                shape((a+.081*cos(j*.898),b+.081*sin(j*.898),-.49),(.116,.123,.19),'ffabb0',detail=1)
group='Understory'
for cx,cy in [(-7.2,-.8),(-7,-3.6),(-2.2,.34),(-1.8,2.9),(7,3.2),(13,1),(12,-3.4),(8.6,-4.65)]:
    group=prop(f"Shrubs_{cx}_{cy}","flowers",cx,cy,[1.94,.41,1.24])
    for i in range(13):
        x,y=cx+r(-.92,.92),cy+r(-.51,.51)
        for j in range(6):
            t=j*1.047
            shape((x+.14*cos(t),y+.14*sin(t),.17),(.47,.16,.085),pick(['458338','769d34','a8be40']),(0,-r(.33,1.2),t),detail=1)
        if i%2:
            shape((x,y,.32),(.18,.19,.21),pick(['fff4c0','fcab3b','ff8465']))

group='Hearth'
# Individually cut voussoirs and timber uprights frame the round door.
for i in range(13):
    t=(i+.5)*pi/13
    block((-4+.902*cos(t),.565,1.43+.902*sin(t)),(.29,.264,.213),pick(['b76e40','c28154','a25b37']),(0,-t,0))
for s in [-1,1]:
    block((-4+s*.921,.574,.707),(.266,.283,1.45),wood)
    for j in range(3):
        block((-4+s*.942,.53,.144+j*.242),(.34,.42,.231),'ba916e')
    for i in range(6):
        t=.3+i*.433
        shape((-4+s*(t+.074),.424,4.66-.777*t),(.082,.073,.081),dark)
    x=-4+s*1.56
    for side in [-1,1]:
        block((x+side*.604,.795,1.55),(.23,.134,.859),'418581')
        for i in range(4):
            block((x+side*.604,.7,1.29+i*.158),(.204,.093,.096),'6ca28a')
    for j in range(6):
        a=x+(j-2.5)*.21
        block((a,.465,.947),(.199,.128,.293),wood)
        for k in range(3):
            shape((a+r(-.09,.09),.386,1.112+r(-.081,.112)),(.12,.13,.284),pick(['527737','769d34']),(0,r(-.78,.78),0))
        for k in range(5):
            shape((a+.071*cos(1.257*k),.326,1.19+.071*sin(1.257*k)),(.101,.083,.105),['fff5ce','f1644b','ffac37'][j%3])
        shape((a,.286,1.19),(.073,.06,.068),'ffb537')
    for z in [.88,1.051]:
        block((x,.36,z),(1.33,.102,.093),oak)
group='CottageDoor'
# Brass rim and four panes in the door.
for y,d,c in [(.579,.598,dark),(.512,.494,'ffd572')]:
    shape((-4,y,1.635),(d,.119,d),c,detail=3)
for sz in [(.49,.093,.066),(.067,.093,.49)]:
    block((-4,.451,1.63),sz,wood)
for z in [.36,1.21]:
    block((-4.564,.58,z),(.395,.112,.102),dark)
group='Hearth'
for j in range(3):
    block((-4,.235-j*.213,.069-j*.024),(1.92+j*.191,.326,.106),'bd9271')
# Wall lanterns with crossed bronze muntins.
for x in [-5.01,-2.99]:
    beam((x,.78,2.19),(x,.082,2.19),.115,dark)
    block((x,.11,1.995),(.098,.098,.388),dark)
    block((x,.11,1.786),(.262,.261,.352),'ffd572')
    for z in [1.59,1.996]:
        block((x,.11,z),(.408,.412,.102),dark)
    for s in [-1,1]:
        block((x+s*.142,.11,1.793),(.059,.329,.386),dark)
        beam((x+s*.144,-.042,1.624),(x-s*.144,-.042,1.954),.036,dark)
    shape((x,.11,2.048),(.362,.365,.206),wood)
# A glazed ridge cap and moss spilling over the eaves.
for i in range(12):
    shape((-4,.514+i*.425,4.768),(.531,.693,.314),'db603a')
for s in [-1,1]:
    for i in range(46):
        t=r(1.49,2.88)
        shape((-4+s*t,r(.225,.7),4.847-.78*t+r(-.081,.126)),(.303,.364,.235),pick(['739334','599036','a3bc44']))
    for a in [1.77,2.41,2.61]:
        for i in range(6):
            shape((-4+s*a+.062*cos(i*3),.208,4.84-.78*a-i*.117),(.149,.134,.21),pick(['8da531','628b37']),(0,.45*cos(i*3),0))
for j in range(5):
    block((-5.65,3.85,4.112+j*.185),(.724,.794,.105),wood)

group=prop("Firepit","campfire",-3.85,-3.13,[2.02,1.1,2.02])
# Local X points to the bridge and local Y points to the cottage.
def at(x,y,z):
    return Vector((-3.85+x,-3.13+y,z))

def fire_ring(width=4.42,depth=3.24):
    global group
    shape(at(0,0,.008),(width,depth,.082),'d9ab72',detail=3)
    shape(at(0,0,.057),(1.83,1.83,.11),'644038',detail=3)
    for j in range(16):
        t=j*pi/8
        shape(at(.897*cos(t),.897*sin(t),.171),(r(.342,.471),r(.409,.51),r(.279,.446)),pick(['948278','b8a18b','a88c7e','d1b799']),(r(-.29,.29),r(-.34,.34),t))
    for j in range(9):
        t=j*2*pi/9
        p=at(.638*cos(t),.638*sin(t),.15)
        q=at(.156*cos(t+.72),.156*sin(t+.72),.62+(j%3)*.076)
        timber(p,q,.128,.095,'502718')
        timber(p,p+(p-q)*.021,.099,.098,'a8602f')
        timber(q,q+(q-p)*.023,.083,.081,'ec4817')
    for j in range(37):
        t=j*2.4
        radius=r(.21,.72)
        shape(at(radius*cos(t),radius*sin(t),.141),(.13,.117,.119),pick(['ff6621','ce3314','46241e']),detail=1)
fire_ring()
group='Camp logs'
def log_mesh(center,axis):
    start,end=center-axis*1.03,center+axis*1.03
    timber(start,end,.315,.297,'71371f',24)
    for i in range(19):
        t=i*2*pi/19
        normal=Vector((axis.y*cos(t),-axis.x*cos(t),sin(t)))
        timber(start+.302*normal,end+.286*normal,.038,.039,pick(['924a25','894020','a25a32']),8)
    for j in [-1,1]:
        for i in range(8):
            a=center+j*axis*(1.031+i*.003)
            rad=.268-i*.034
            timber(a,a+j*axis*.004,rad,rad,'dea059' if i%2==0 else 'bf7940',24)
    for i in [-1,1]:
        a=center+axis*i*.713
        timber(a-Vector((0,0,.313)),a,.178,.173,wood)
for s in [-1,1]:
    group=prop("CampLogWest" if s<0 else "CampLogEast","log",-3.85+s*1.96,-2.70,[2.08,.62,.64],atan2(.925,-s*.38))
    log_mesh(at(s*1.96,.43,.318),Vector((-s*.38,.925,0)))
# A cut stump with a brass camping lantern, and a stack of split wood.
group='Camp kit'
def lantern(p):
    global group

    up=Vector((0,0,1))
    timber(p,p+up*.63,.427,.389,'874729')
    timber(p+up*.63,p+up*.657,.367,.367,'d79653')
    for h in [.691,1.156]:
        timber(p+up*h,p+up*(h+.078),.226,.219,dark)
    timber(p+up*.755,p+up*1.16,.159,.149,'ffd572')
    timber(p+up*1.228,p+up*1.389,.24,.078,dark)
    for i in range(6):
        a=p+Vector((.164*cos(i*pi/3),.164*sin(i*pi/3),0))
        timber(a+up*.731,a+up*1.17,.017,.017,dark,6)
group=prop("CampLamp","lantern",-6.53,-4.02,[.82,1.39,.82])
lantern(at(-2.68,-.89,.012))
group=prop("Firewood","crate",-.985,-1.585,[1.04,.74,1.04])
up=Vector((0,0,1))
for j in range(3):
    for i in range(3-j):
        a=at(2.79+.258*(i-1+j*.5),1.15,.14+j*.218)
        b=a+Vector((.15,.79,0))
        timber(a,b,.139,.127,'874729')
        timber(a,a+Vector((0,-.016,0)),.107,.105,'e7a564')
for cx,cy in [(-2.91,-1.51),(1.99,-1.39),(-3.31,.81)]:
    group=prop(f"Toadstools_{cx}","mushrooms",-3.85+cx,-3.13+cy,[1.,.5,.91])
    for i in range(5):
        a=at(cx+r(-.4,.4),cy+r(-.31,.31),0)
        h=r(.167,.381)
        timber(a,a+up*h,.069,.046,'ffdfaf')
        shape(a+up*h,(h*1.38,h*1.38,h*.81),'d4512b')
        for j in range(5):
            shape(a+up*h*1.305+Vector((cos(j*1.257)*h*.32,sin(j*1.257)*h*.32,0)),(.069,.066,.048),'fff1d5')

# Additional playable commons and its crossing.
bank(29.4,0,8.6,7.6,0,'Village commons',True)
group='Footbridge'
for i in range(18):
    x=19.92+i*.31
    block((x,0,-.056),(.302,2.14,.18),pick([oak,'cd894e','e2a563']))
for side in [-1,1]:
    for i in range(6):
        x=20.05+1.05*i
        block((x,side,.42),(.21,.24,1.05),wood)
        block((x,side,.96),(.28,.28,.14),oak)
        for j in range(3):
            block((x,side,.55+.064*j),(.24,.27,.058),'efd097')
    for z in [.35,.81]:
        block((22.55,side,z),(5.43,.15,.15),oak)
group='Commons path'
for i in range(16):
    x=22.5+i*.8
    y=.35*sin(i*.8)
    shape((x,y,.002),(1.12,1.12,.046),'efd09c',detail=3)
group='Garden'
for cx,cy in [(24,4.6),(28,5.2),(34,4.2),(35,-2.8),(29,-5.7),(25,-3.8),(31,3.7)]:
    group=prop(f"Flowers_{cx}_{cy}","flowers",cx,cy,[1.8,.39,1.6])
    for i in range(13):
        x,y=cx+r(-.8,.8),cy+r(-.75,.75)
        shape((x,y,.01),(.18,.24,.043),pick(['86ac43','b3d168']),detail=1)
        shape((x,y,.135),(.19,.22,.21),'74a42f',detail=1)
        for j in range(5):
            t=j*2*pi/5
            shape((x+.085*cos(t),y+.085*sin(t),.26),(.14,.127,.089),pick(['fff7dc','ffa848','fa866e']),detail=1)
        shape((x,y,.284),(.08,.08,.078),'e3a43a',detail=1)
for pos in [(24.8,4.6,0),(34.9,3.7,0,True),(35.9,-1.7,0),(31.5,-5.6,0,True),(26.3,-5.2,0)]:
    tree(*pos,separate=pos[2]==0)
for pos in [(18.37,4.42,0),(18.72,-3.41,0,True),(15.5,6.,0),(15.4,-6.15,0)]:
    tree(*pos,separate=pos[2]==0)
beach=root/'art/beach.py'
exec(compile(beach.read_text(),str(beach),'exec'))
for name,bm in batches.items():
    mesh=bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    for m in mats.values():
        mesh.materials.append(m)
    obj=bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(obj)
    if name.endswith('Trim'):
        mod=obj.modifiers.new('Soft edges','BEVEL')
        mod.width=.014 if name.startswith('Hearth') else .042
        mod.segments=3
        mod.use_clamp_overlap=False
        mod.harden_normals=True
        obj.modifiers.new('Painted faces','WEIGHTED_NORMAL')
scene.render.engine='CYCLES'
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(root/'art/River.blend'),compress=True)
(models/'layout.json').write_text(json.dumps(layout,indent=1))
bpy.ops.export_scene.gltf(filepath=str(models/'river.glb'),export_format='GLB',export_apply=True,export_yup=True)











# Export the same modelling primitives as standalone assets.
import sys
if '--landscape-only' not in sys.argv:
    kit = root / 'art/catalog.py'
    exec(compile(kit.read_text(),str(kit),'exec'))


