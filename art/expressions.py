"""Felt face pieces and floating symbols for the expression system | Blender 4.5.

    blender -b --factory-startup --python-exit-code 1 -P art/expressions.py

Closed eyes follow the arcs on references/concepts/characters/character-sprite-drafts.png.
The symbols are proposals. Writes art/Expressions.blend and game/models/expressions.glb.
Every piece is centred on its own origin and faces +Y, like the characters.
"""
import bpy,math
from math import sin,cos,pi,sqrt,exp,atan2
from mathutils import Vector,Euler
from pathlib import Path
V=Vector;TAU=2*pi
root=Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
studio=sc.collection
pivots={};groups={};part='none'
def rgb(code):return tuple(((int(code[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4))
palette={'ink':('241512','velvet'),'brow':('4a2a1c','velvet'),'rose':('f58d84','weave'),'heart':('e8505b','weave'),'seam':('f9b4ae','thread'),
 'water':('8fcbe8','satin'),'drop':('b9e2f4','glint'),'gold':('f4b93c','weave'),'butter':('fbd978','weave'),'glow':('fff0b8','glint'),'cap':('8c7a6a','leather'),
 'plum':('8a5f9e','weave'),'sky':('5d8fb8','weave'),'smoke':('f3ece2','fleece'),'storm':('8b93a8','fleece'),'coral':('e8643c','weave'),'mint':('5aa684','weave')}
mats={}
def mat(k):
    if k in mats:return mats[k]
    code,kind=palette[k]
    m=bpy.data.materials.new('Pip.'+kind+'.'+k)
    m.diffuse_color=(*rgb(code),1);m.use_nodes=True
    m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=m.diffuse_color
    mats[k]=m
    return m
exec(compile((root/'art/figurine.py').read_text(),'figurine.py','exec'))
def curve(points,loop=False):
    pts=[V(p) for p in points];n=len(pts)
    def at(t):
        u=t*(n if loop else n-1);i=min(int(u),n-1 if loop else n-2);k=u-i
        q=[pts[(i+j)%n] if loop else pts[max(0,min(n-1,i+j))] for j in (-1,0,1,2)]
        return .5*(2*q[1]+(q[2]-q[0])*k+(2*q[0]-5*q[1]+4*q[2]-q[3])*k*k+(3*q[1]-q[0]-3*q[2]+q[3])*k**3)
    return at
def round_end(r,t):return r*sqrt(max(.03,1-(2*t-1)**14))
def cushion(name,outline,deep,color,rings=7,n=64,at=0.):
    """Stuffed felt shape: a flat outline that swells toward the middle."""
    rows=[]
    for i in range(2*rings+1):
        a=pi*(i/(2*rings)-.5)
        k=cos(a)**.55 if abs(a)<pi/2-.001 else .01
        rows.append([V((outline(j/n)[0]*k,at+deep*sin(a),outline(j/n)[1]*k)) for j in range(n)])
    return surface(name,rows,color,rev=True)
def start():
    global before
    before=set(bpy.data.objects)
def done(name,mirror=False):
    """Join the pieces into one mesh that carries its dyes. Letters are drawn as
    seen from behind, so they are mirrored to read from the front."""
    pieces=[o for o in bpy.data.objects if o not in before]
    deps=bpy.context.evaluated_depsgraph_get()
    coords=[];faces=[];dyes=[];kinds=[];slots=[]
    for o in pieces:
        me=o.evaluated_get(deps).data;base=len(coords)
        coords.extend(o.matrix_world@v.co for v in me.vertices)
        for f in me.polygons:
            m=me.materials[f.material_index];kind=m.name.split('.')[1]
            if kind not in kinds:kinds.append(kind)
            slots.append(kinds.index(kind));faces.append([base+i for i in f.vertices]);dyes.extend([tuple(m.diffuse_color)]*len(f.vertices))
    for o in pieces:bpy.data.objects.remove(o,do_unlink=True)
    if mirror:
        coords=[V((-p.x,p.y,p.z)) for p in coords];faces=[f[::-1] for f in faces]
    me=bpy.data.meshes.new(name);me.from_pydata(coords,[],faces)
    for k in kinds:
        m=bpy.data.materials.get('Pip.'+k) or bpy.data.materials.new('Pip.'+k)
        m.use_nodes=True;m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(1,1,1,1)
        me.materials.append(m)
    me.polygons.foreach_set('material_index',slots);me.polygons.foreach_set('use_smooth',[True]*len(faces))
    layer=me.color_attributes.new(name='Dye',domain='CORNER',type='FLOAT_COLOR')
    layer.data.foreach_set('color',[v for c in dyes for v in c])
    ob=bpy.data.objects.new(name,me);studio.objects.link(ob)
    return ob

# --- On the face -----------------------------------------------------------
W=.084
start();tube('arc',lambda t:V((W*cos(pi*(1-t)),0,.066*sin(pi*t)-.030)),lambda t:round_end(.0145,t),'ink',24,10);done('EyeSmile')
start();tube('arc',lambda t:V((W*(2*t-1),0,-.040*sin(pi*t)+.012)),lambda t:round_end(.0135,t),'ink',20,10);done('EyeRest')
start()
for k in (-1,1):tube('lash',lambda t:V((-.062+.118*t,0,k*.050*(1-t))),lambda t:round_end(.0145,t),'ink',12,10)
done('EyeTight')
start();tube('coil',lambda t:V((.074*(1-t*.94)*cos(TAU*2.1*t),.004,.074*(1-t*.94)*sin(TAU*2.1*t))),lambda t:round_end(.0100,t),'ink',56,8);done('EyeSwirl')
start();tube('brow',lambda t:V((.062*(2*t-1),0,.016*sin(pi*t))),lambda t:.004+.011*rr(t),'brow',12,8);done('Brow')
start();oval('blush',(0,0,0),(.092,.012,.058),'rose',n=22);done('Cheek')
def dropform(size,color,shine):
    oval('bead',(0,0,-size*.30),(size*.62,size*.50,size*.62),color,n=18)
    tube('point',lambda t:V((0,0,-size*.12+size*1.05*t)),lambda t:size*.585*(1-t)**.80+.001,color,12,16,(0,1,0))
    oval('shine',(-size*.22,size*.42,-size*.18),(size*.10,size*.05,size*.17),shine,n=10)
start();dropform(.050,'water','drop');done('Tear')
# --- Beside the head -------------------------------------------------------
start();dropform(.110,'water','drop');done('Sweat')
def heart(t):
    a=TAU*t
    return .0098*16*sin(a)**3,.0098*(13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a))+.018
start();cushion('heart',heart,.058,'heart')
stitches('seam',lambda t:V((heart(t)[0]*.76,.047,heart(t)[1]*.76)),26,.0050,'seam');done('Heart')
start()
for x in (-.085,.095):
    oval('head',(x,0,-.105),(.062,.038,.047),'plum',(0,.35,0),n=18)
    tube('stem',lambda t:V((x+.050,0,-.09+.225*t+(.02 if x>0 else 0)*t)),.0145,'plum',6,9)
tube('beam',lambda t:V((-.036+.182*t,0,.128+.020*t)),(.030,.020),'plum',8,10,(0,0,1));done('Note',True)
start();tube('bar',lambda t:V((0,0,-.030+.190*t)),lambda t:.024+.026*t if t<.97 else .034,'coral',14,16,(0,1,0));oval('dot',(0,0,-.115),(.036,.036,.036),'coral',n=16);done('Bang')
start();tube('hook',curve([(-.078,0,.075),(-.050,0,.140),(.015,0,.158),(.074,0,.112),(.058,0,.046),(.004,0,.004),(0,0,-.052)]),lambda t:round_end(.029,t),'sky',34,12);oval('dot',(0,0,-.122),(.034,.034,.034),'sky',n=16);done('Query',True)
start()
oval('glass',(0,0,.040),(.098,.098,.102),'butter',n=26)
loft('neck',[(-.075,.050,.050),(-.050,.058,.058),(-.020,.074,.074)],'butter',n=22)
for z in (-.082,-.106):tube('screw',lambda t:V((.050*cos(TAU*t),.050*sin(TAU*t),z)),.015,'cap',22,8,(0,0,1),loop=True)
oval('tip',(0,0,-.128),(.030,.030,.020),'cap',n=12)
for i in range(5):
    a=pi*(i/4)
    tube('ray',lambda t:V(((.150+.055*t)*cos(a),0,.050+(.150+.055*t)*sin(a))),lambda t:round_end(.0145,t),'gold',6,9)
done('Bulb')
def blob(points,color):
    for x,y,z,r in points:oval('puff',(x,y,z),(r,r*.86,r*.90),color,n=18)
start();blob([(-.055,0,-.012,.062),(.058,.0,-.020,.056),(.002,.012,.030,.072)],'smoke');done('Puff')
start();blob([(-.200,0,-.010,.105),(-.080,.02,.055,.140),(.080,-.01,.070,.150),(.205,.0,.000,.110),(.02,.04,-.030,.125)],'storm');done('Cloud')
start()
tube('zed',curve([(-.070,0,.075),(-.02,0,.080),(.070,0,.075)]),lambda t:round_end(.021,t),'sky',10,10)
tube('zed',lambda t:V((.066-.132*t,0,.070-.140*t)),lambda t:round_end(.021,t),'sky',12,10)
tube('zed',curve([(-.070,0,-.075),(.02,0,-.080),(.074,0,-.075)]),lambda t:round_end(.021,t),'sky',10,10);done('Zed',True)
def spark(points,inner,outer):
    def at(t):
        a=TAU*t;k=abs(cos(a*points/2))**2.6
        r=inner+(outer-inner)*k
        return r*sin(a),r*cos(a)
    return at
start();cushion('spark',spark(4,.034,.150),.030,'butter',n=80);done('Sparkle')
start();cushion('star',spark(5,.052,.110),.034,'gold',n=80);done('Star')
start()
for i in range(3):oval('dot',(-.095+.095*i,0,0),(.031,.028,.031),'cap',n=16)
done('Dots')
lick=curve([(0,0,-.125),(-.078,0,-.095),(-.104,0,-.020),(-.074,0,.045),(-.060,0,.090),(-.026,0,.066),(-.012,0,.180),(.052,0,.110),(.088,0,.040),(.104,0,-.025),(.076,0,-.096)],True)
start();cushion('flame',lambda t:(lick(t).x,lick(t).z),.050,'coral')
cushion('core',lambda t:(lick(t).x*.52,lick(t).z*.50-.050),.030,'butter',at=.036);done('Flame')

bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(root/'art/Expressions.blend'),compress=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=str(root/'game/models/expressions.glb'),export_format='GLB',use_selection=True,export_vertex_color='ACTIVE',export_yup=True,export_apply=False)
