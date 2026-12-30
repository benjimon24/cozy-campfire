"""Pip | Blender 4.5. Run separately from the river builder. Model faces +Y."""
import bpy, math, random, sys
from math import sin,cos,pi,sqrt,exp,atan2
from mathutils import Vector, Euler
from pathlib import Path
V=Vector
TAU=2*pi
argv=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
block='block' in argv
study='study' in argv
root=Path(__file__).resolve().parents[1]
dest=Path.cwd()/'work/pip' if block or study else root/'Pip'
dest.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.unit_settings.system='METRIC'
pivots={'Body':(0,0,0),'Head':(0,0,.96),'Tail':(0,-.17,.419)}
for s,side in [(-1,'L'),(1,'R')]:
    pivots['Paw'+side]=(s*.322,0,.793)
    pivots['Boot'+side]=(s*.173,0,.37)
def collection(name):
    co=bpy.data.collections.new(name)
    sc.collection.children.link(co)
    return co
groups={k:collection(k+' | pattern pieces') for k in pivots}
studio=collection('Studio | excluded from game')
fibres=collection('Pile | studio microfibres')
def rgb(code):
    return tuple(((int(code[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4))
palette={
 'ginger':('d45526','fur'),'cinnamon':('bc4424','fur'),'ivory':('fbe5cb','fur'),'ear':('71361e','fur'),
 'paw':('5a4034','fur'),'chestnut':('9c4430','fur'),'honey':('e3a270','fur'),'russet':('954a3a','fur'),
 'vest':('d08a26','weave'),'edge':('dc9a34','weave'),'shadow':('b56a0e','weave'),'thread':('ffe09a','thread'),
 'scarf':('4f7a80','weave'),'fold':('3d636b','weave'),'wool':('f0d2ac','knit'),'rib':('e4b98a','knit'),
 'twill':('6a5d54','weave'),'hem':('75675c','weave'),'welt':('4f3025','leather'),'hide':('644434','leather'),
 'oak':('85502c','leather'),'gold':('e9a74e','metal'),'seed':('73864d','weave'),'stalk':('8e701f','thread'),
 'nose':('45261e','satin'),'licorice':('241512','eye'),'iris':('543020','eye'),'light':('fffdf4','glint'),
 'mouth':('46180e','velvet'),'lip':('39170f','velvet'),'tongue':('ff8267','satin'),'blush':('ffe1cb','fur'),
 'ground':('fff6ef','floor')}
mats={}
def mat(k):
    if k in mats:return mats[k]
    code,kind=palette[k]
    col=(*rgb(code),1)
    m=bpy.data.materials.new('Pip.'+kind+'.'+k)
    m.diffuse_color=col
    m.roughness={'eye':.24,'satin':.36,'leather':.57,'metal':.36}.get(kind,.86)
    m.use_nodes=True
    nt=m.node_tree
    bs=nt.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value=col
    bs.inputs['Roughness'].default_value=m.roughness
    bs.inputs['Specular IOR Level'].default_value=.33 if kind in ('eye','satin','metal') else .18
    if kind=='metal': bs.inputs['Metallic'].default_value=.35
    if kind=='glint':
        bs.inputs['Emission Color'].default_value=col
        bs.inputs['Emission Strength'].default_value=.48
    mats[k]=m
    return m
def obj(name,verts,faces,dye,level=1,group=None):
    group=group or part
    me=bpy.data.meshes.new(name)
    origin=V(pivots.get(group,(0,0,0)))
    me.from_pydata([V(p)-origin for p in verts],[],faces)
    me.update()
    ob=bpy.data.objects.new(name,me)
    ob.location=origin
    if group in groups:
        groups[group].objects.link(ob)
        ob['pivot']=group
    else: studio.objects.link(ob)
    ids={}
    for f in me.polygons:
        k=dye[f.index] if isinstance(dye,list) else dye
        if k not in ids:
            ids[k]=len(ids)
            me.materials.append(mat(k))
        f.material_index=ids[k]
        f.use_smooth=True
    if level:
        mod=ob.modifiers.new('Cloth smoothing','SUBSURF')
        mod.levels=1
        mod.render_levels=level
    return ob

def surface(name,rows,dye,closed=True,caps=True,rev=False,level=1):
    n=len(rows[0])
    verts=[v for row in rows for v in row]
    F=[];C=[]
    def face(indices,i,j):
        F.append(indices[::-1] if rev else indices)
        C.append(dye(i,j) if callable(dye) else dye)
    for i in range(len(rows)-1):
        for j in range(n if closed else n-1):
            a=i*n+j
            b=i*n+(j+1)%n
            face([a,b,b+n,a+n],i,j)
    if closed and caps:
        face(list(reversed(range(n))),0,0)
        face(list(range(len(verts)-n,len(verts))),len(rows)-2,0)
    return obj(name,verts,F,C,level)

def spow(x,a):
    return abs(x)**a*(1 if x>0 else -1)
def loft(name,profile,c,n=32,shape=1,warp=None,level=1):
    rows=[]
    for i,(z,w,d,*rest) in enumerate(profile):
        x,y=rest or (0,0)
        row=[]
        for j in range(n):
            a=TAU*j/n
            p=V((x+w*spow(cos(a),shape),y+d*spow(sin(a),shape),z))
            row.append(warp(p,a,i) if warp else p)
        rows.append(row)
    return surface(name,rows,c,level=level)
def oval(name,center,r,c,rot=(0,0,0),n=20,power=1,level=1):
    mx=Euler(rot).to_matrix()
    rows=[]
    for i in range(1,n//2):
        a=pi*(i*2/n-.5)
        rows.append([V(center)+mx@V((r[0]*cos(j*TAU/n)*cos(a)**power,r[1]*sin(j*TAU/n)*cos(a)**power,r[2]*spow(sin(a),power))) for j in range(n)])
    return surface(name,rows,c,level=level)
def tube(name,fn,r,c,count=20,n=10,normal=(0,1,0),level=1,loop=False,twist=0.):
    rows=[]
    axis=V(normal)
    for i in range(count+1):
        t=i/count
        fwd=(V(fn(t+.0001 if loop else min(1,t+.0001)))-V(fn(t-.0001 if loop else max(0,t-.0001)))).normalized()
        across=fwd.cross(axis).normalized()
        axis=across.cross(fwd).normalized()
        rad=r(t) if callable(r) else r
        w,h=rad if isinstance(rad,tuple) else (rad,rad)
        p=V(fn(t))
        rows.append([p+w*axis*cos(TAU*j/n+twist*t)+h*across*sin(TAU*j/n+twist*t) for j in range(n)])
    return surface(name,rows,c,caps=not loop,level=level)
def bez(pts):
    pts=[V(p) for p in pts]
    def at(t):
        seq=pts[:]
        while len(seq)>1:seq=[a.lerp(b,t) for a,b in zip(seq,seq[1:])]
        return seq[0]
    return at
def mix(points,t):
    for i in range(1,len(points)):
        a,b=points[i-1],points[i]
        if t<=b[0]:
            k=max(0,(t-a[0])/(b[0]-a[0]))
            return a[1]*(1-k)+b[1]*k
    return points[-1][1]
def rr(t):return sqrt(max(0.,sin(pi*t)))
def bell(x):return exp(-x*x)

part='Head'
# Width at the jowls, narrower high temples, shallow flat base at the scarf.
def section(z):
    h=(z-1.437)/.407
    u=max(.00001,1.-abs(h)**(2.46 if h<0 else 2.06))
    k=u**(.43 if h<0 else .505)
    return .538*k*(1-.13*h+.12*bell((h+.39)/.33)),.456*k*(1-.07*h),.012-.025*h
def skull(a,z):
    w,d,y=section(z)
    x=w*sin(a)
    v=cos(a)
    y+=d*v
    if v>0:
        y+=v*(.041*bell((abs(x)-.29)/.157)*bell((z-1.293)/.147)+.027*bell(x/.19)*bell((z-1.327)/.144))
    return V((x,y,z))
def front(x,z,lift=0):
    a=math.asin(max(-1,min(1,x/section(z)[0])))
    p=skull(a,z)
    p.y+=lift
    return p
def head():
    rows=[]
    for i in range(61):
        z=1.437+.407*sin((i/60-.5)*3.128)
        # More loops on the thin leading edge of each cheek crescent.
        bend=.093*bell(((z-1.255)/.174-.03)/.69)
        row=[]
        for j in range(152):
            k=min(j,152-j)
            a=mix([(0,0),(11,.45),(52,1.21),(76,pi)],k)
            a+=bend*exp(-((a-.82)/.45)**4)
            row.append(skull(a*(-1 if j<76 else 1),z))
        rows.append(row)
    return surface('01 | Pear shaped cheek mantle',rows,'ginger')
face=head()
# Deeply cupped ears, built from rounded triangular loops, rolled through the rim.
for s in (-1,1):
    rows=[]
    for size,depth in [(.04,-.131),(.54,-.116),(.92,-.069),(1.,.004),(.99,.072),(.89,.132),(.73,.151),(.60,.124),(.53,.095),(.44,.066),(.25,.048),(.03,.038)]:
        row=[]
        for j in range(36):
            a=j*TAU/36
            x=cos(a)*(1-.30*sin(a))
            z=sin(a)-.085*cos(2*a)
            row.append((s*(.386+size*(.226*x+.054*z)+depth*.29),-.009+depth-.114*x,1.720+size*(.247*z-.021*x)))
        rows.append(row)
    surface('02 | Rolled ear '+str(s),rows,lambda i,j:'ivory' if i<7 else 'ear',rev=s==1,level=2)
# Leg and paw forms respect original walking and seated rotation centres.
for s,side in [(-1,'L'),(1,'R')]:
    part='Boot'+side
    leg=[(.176,.131,.14),(.212,.163,.166),(.248,.164,.181),(.264,.169,.188),(.285,.159,.18),(.30,.161,.185),(.334,.17,.194),(.38,.179,.192),(.474,.171,.179),(.514,.109,.133)]
    loft('Trouser leg '+side,[(z,w,d,s*(.171+.021*(.5-z)),.012) for z,w,d in leg],'twill',shape=.84,warp=lambda p,a,i:p+V((0,.007*bell((i-4)/1.5)*sin(a*4),.014*bell((i-4)/1.65)*sin(2*a+.5*s))))
    loft('Soft foot '+side,[(z,w,d,s*.182,y) for z,w,d,y in [(0,.129,.145,.062),(.009,.149,.162,.07),(.041,.157,.172,.077),(.107,.155,.167,.067),(.16,.135,.147,.023),(.181,.121,.118,.007),(.249,.107,.097,-.006)]],'paw',shape=.84)
    part='Paw'+side
    def arm(t):return V((s*(.28+.21*t+.039*sin(pi*t)),.006+.117*t*t,.889-.396*t))
    tube('Cream sleeve '+side,lambda t:arm(t*.626),lambda t:mix([(0,.086),(.15,.151),(.38,.152),(.51,.134),(.62,.116),(1,.032)],t*.626),'wool',14,24)
    tube('Mitten '+side,lambda t:arm(.442+.598*t),lambda t:.116*max(.01,1.-t**3.4)**.5,'paw',17,24)
part='Body'
loft('Trouser seat',[(.308,.158,.111),(.328,.271,.175),(.395,.338,.219),(.488,.327,.219),(.585,.244,.173)],'twill',shape=.89)
def torso(a,t):
    return V((sin(a)*(.37+.021*sin(pi*t)-.086*t),cos(a)*(.297+.01*sin(pi*t)-.091*t)+.025,.444+.52*t))
if block:
    surface('Vest toile',[[torso(-j*TAU/40,i/12) for j in range(40)] for i in range(13)],'vest')
    tube('Wrap toile',lambda t:(.311*sin(t*TAU),.239*cos(t*TAU),.944-.021*cos(TAU*t)),.089,'scarf',40,12,(0,0,1),loop=True)
part='Tail'
tailpath=bez([(0,-.17,.419),(.089,-.51,.305),(.267,-.781,.532),(.465,-.843,.81),(.444,-.951,1.006)])
def tailrad(t):
    return (.153+.163*sin(pi*t*.83)**.85)*sqrt(max(.0001,1-t**10))
tail=tube('Brush | round tipped plume',tailpath,tailrad,'russet',72,40,normal=(1,0,0))

part='Head'
# A continuous fitted band wraps each cheek. Vertex colors follow the sculpt.
def painted(ob,fn):
    mesh=ob.data
    coat=mesh.color_attributes.new(name='Coat',type='FLOAT_COLOR',domain='POINT')
    for v in mesh.vertices:
        coat.data[v.index].color=(*fn(v.co+ob.location),1.)
    m=mesh.materials[0].copy()
    m.name='Pip.fur.painted'
    m.diffuse_color=(1,1,1,1)
    nt=m.node_tree
    v=nt.nodes.new('ShaderNodeVertexColor')
    v.layer_name='Coat';v.location=(-430,240)
    nt.links.new(v.outputs[0],nt.nodes.get('Principled BSDF').inputs['Base Color'])
    mesh.materials[0]=m
def sat(x):return min(1,max(0,x))
painted(face,lambda p:rgb('dc602c'))
coat_script=root/'art/pip_coat.py'
exec(compile(coat_script.read_text(),str(coat_script),'exec'))
painted(tail,lambda p:rgb('a34a32'))
for v in tail.data.vertices:
    i,j=divmod(v.index,40)
    t=i+.19*sin(j*TAU/40*5)+.25*sin(j*TAU/40*3)
    c=V(rgb('a34a32'))
    for b,target in [(19,'honey'),(32,'chestnut'),(45,'honey'),(58,'chestnut')]:
        c=c.lerp(V(rgb(palette[target][0])),sat((t-b)*.72+.5))
    tail.data.color_attributes['Coat'].data[v.index].color=(*c,1.)
for s in [-1,1]:
    # Outward swept feathering on the ear bases.
    for i in range(3):
        path=bez([(s*.346,.124,1.571),(s*.494,.126,1.49+i*.012),(s*(.604+.011*i),.055,1.526+i*.034)])
        tube('Ruff | ear curl',path,lambda t:(.006+.067*rr(t),.004+.057*rr(t)),'ivory',12,10)
        path=bez([(s*.228,.148,1.683-i*.037),(s*.333,.169,1.738-i*.035),(s*(.407+.014*i),.128,1.747-i*.038)])
        tube('Ear | inner tuft',path,lambda t:.001+.039*rr(t)*(1.-t)**.43,'ivory',9,8)
    for i in range(3):
        path=bez([(s*.428,.122,1.334-.029*i),(s*.531,.018,1.314-i*.044),(s*(.624-.006*i),-.032,1.357-i*.038)])
        tube('Ruff | cheek flick',path,lambda t:.002+.06*rr(t),'ginger' if i==0 else 'cinnamon',9,9)
    eye=front(s*.183,1.424,-.005)
    # Beaded chocolate eye with a warm lower rim. Axis follows temple normal.
    oval('Eye | socket',eye,(.062,.026,.082),'ear',(0,- .046*s,-.32*s),24)
    oval('Eye | polished bead',eye+V((s*.003,.008,0)),(.059,.039,.077),'licorice',(0,-.046*s,-.32*s),28)
    oval('Eye | pin light',eye+V((.008,.044,.03)),(.008,.005,.009),'light',n=12)
    brow=front(.192*s,1.604,.012)
    oval('Brow | cream felt',brow,(.086,.032,.054),'ivory',(.367,-.31*s,-.37*s),n=22,power=.86,level=2)
# Mouth is a genuine opening in a padded muzzle. Rings roll in to form the lip
# before curving back to a dark inset, keeping even the profile dimensional.
def mouth(a):
    u=cos(a)
    z=1.316-.021*sin(pi*abs(u))+.015*u*u if sin(a)>=0 else 1.331-.161*abs(sin(a))**1.45
    return V((.111*u,.593-.041*u*u-.048*sat((1.26-z)/.09),z))
def pad(a):
    u=cos(a)
    z=1.278+.181*sin(a)
    return front(.197*u*(1-.12*sin(a)),z,-.016)
def lip(a,t):
    p=mouth(a).lerp(pad(a),t)
    p.y+=.047*sin(t*pi)**.8+.012*bell((t-.21)/.18)*max(0,sin(a))
    return p
def smile_loop(i):
    row=[]
    for j in range(64):
        a=j*TAU/64
        if i<3:
            p=mouth(a)
            p.y-= (.070,.032,.01)[i]
            p.x*= (.92,.975,.997)[i]
        else: p=lip(a, [0,.047,.16,.32,.53,.73,.89,1][i-3])
        row.append(p)
    return row
surface('Muzzle | rolled smile aperture',[smile_loop(i) for i in range(11)],lambda i,j:'mouth' if i<2 or (i==2 and j<32) else 'ivory',caps=False,level=2)
def cavity(u,t):
    a=math.acos(max(-1.,min(u,1.)))
    p=mouth(a).lerp(mouth(-a),t)
    p.y-=.033+.017*(1-u*u)*sin(t*pi)
    return p
surface('Smile | inset velvet',[[cavity(j/16-1,t/10) for j in range(33)] for t in range(11)],'mouth',False,False,level=1)
oval('Tongue | coral',(.002,.531,1.216),(.069,.019,.048),'tongue',(.16,0,0),n=28)
tube('Smile | upper piping',lambda t:mouth(pi*t)+V((0,.007,-.002)),lambda t:.007+.002*cos(t*TAU),'lip',32,8)
for s in (-1,1):
    oval('Smile | dimple',(s*.109,.552,1.332),(.009,.009,.012),'lip',n=12)
loft('Nose | rounded triangle',[(1.351,.013,.012,0,.617),(1.369,.039,.029,0,.608),(1.393,.068,.043,0,.593),(1.412,.046,.037,0,.573),(1.421,.019,.014,0,.565)],'nose',n=24,level=2)
# Small upward tilt of the muzzle and gentle head turn in the reference.
for ob in groups['Head'].objects:
    mx=Euler((.049,0,-.049)).to_matrix()
    c=V((0,0,.477))
    for v in ob.data.vertices:v.co=c+mx@(v.co-c)
# Bias binding, saddle stitches and topstitching are all geometry.
def stitches(name,fn,n,r=.0027,dye='thread',pct=.59):
    verts=[];faces=[]
    for j in range(n):
        a=V(fn((j+.5-.5*pct)/n));b=V(fn((j+.5+.5*pct)/n))
        d=(b-a).normalized()
        u=d.orthogonal().normalized()*r
        v=d.cross(u)
        for k,w in enumerate((.24,1.,1.,.24)):
            base=len(verts)
            p=a.lerp(b,[0,.14,.86,1][k])
            verts.extend(p+w*(u*cos(i*TAU/5)+v*sin(i*TAU/5)) for i in range(5))
            if k:
                for i in range(5):
                    x=base+i;y=base+(i+1)%5
                    faces.append([x-5,y-5,y,x])
    obj(name,verts,faces,dye,0)
def thick(ob,d):
    mod=ob.modifiers.new('Folded fabric | thickness','SOLIDIFY')
    mod.thickness=d;mod.offset=-1
    return ob
part='Body'
loft('Undershirt | espresso bib',[(.42,.258,.193),(.49,.325,.212),(.711,.295,.196),(.857,.262,.172),(.96,.201,.145)],'welt')
def panel(a,t,s,lift=0):
    # Round the corners, roll the fabric away from the lowest button.
    opening=.202*max(0,1-t*3.5)**2+.065*max(0,t*4-3)**2
    theta=a+opening*exp(-a*6)
    overlap=.057*exp(-a*4)
    theta-=s*overlap
    t0=1.-t
    dr=lift+.003*cos(9*a+t*4)+.005*sin(13*a+t*2)*t0+.012*bell((a-.82)/.142)*bell((t-.24)/.31)
    dr+=s*.011*exp(-a*4)
    p=torso(theta,t)
    p.x=s*(p.x+dr*sin(theta))
    p.y+=dr*cos(theta)
    p.z+=.049*exp(-a*7-t*12)+.014*sin(a*2+.7)*t0+.003*sin(5*a+t)*t0
    p.z-=.285*bell((a-1.492)/.57)*t**2
    return p
for s in (-1,1):
    def shell(a,t,lift=0):return panel(a,t,s,lift)
    rows=[[shell(j*pi/44,i/16) for j in range(45)] for i in range(17)]
    thick(surface('Waistcoat | left front and back' if s>0 else 'Waistcoat | right front and back',rows,'vest',False,False,s==1,2),.019)
    tube('Hem | piping',lambda t:shell(pi*t,0),.011,'edge',56,8,(0,0,1))
    stitches('Hem | running stitch',lambda t:shell(.035+3.05*t,.037,.003),55)
    tube('Waistcoat | placket binding',lambda t:shell(0,t),.012,'edge',23,8)
    tube('Curved hem corner',lambda t:shell(.12*(1-t)**2,.086*t*t,.002),.011,'edge',14,7)
    stitches('Placket seam',lambda t:shell(.041,.039+t*.87,.004),23,.0022)
    tube('Sleeve opening | binding',lambda t:shell(.65+1.82*t,.991),.014,'edge',34,9,(0,0,1))
    # Pocket corners and flap are independently rounded and topstitched.
    def pocket(u,v,lift=.0,flap=False):
        a=.611+u*.279*(1-.16*max(0,1-5*v)**2)
        t=.142+.34*v+.046*u**6*(1-v)**6
        if flap:
            t=.37+.106*v+.036*abs(u)**1.4
        return shell(a,t,.016+.009*(1-u*u)*sin(pi*v)+lift+(.019 if flap else 0.))
    for flap in (False,True):
        rows=[[pocket(j/9-1,i/9,0,flap) for j in range(19)] for i in range(10)]
        thick(surface('Patch flap' if flap else 'Patch pocket',rows,'edge' if flap else 'vest',False,False,s==1),.013)
        tube('Pocket | lower welt',lambda t:pocket(t*2-1,0,.002,flap),.006,'edge',14,6)
        stitches('Pocket | backstitch',lambda t:pocket(t*1.78-.89,.104,.005,flap),10,.0021)
        if not flap:
            for sign in (-1,1):
                stitches('Pocket | edge',lambda t:pocket(sign*.924,.095+.747*t,.006),6,.002)
    oval('Press stud',pocket(0,.49,.011,True),(.012,.009,.012),'gold',n=12)
    if s==1:
        tube('Sprout | stalk',lambda t:pocket(0,.136+.37*t,.005),.0036,'stalk',7,6)
        for sign in (-1,1):
            tube('Sprout | leaves',lambda t:pocket(sign*.266*t,.335+t*.23,.006),lambda t:.001+.008*rr(t),'seed',8,6)
    # Bridle leather at the shoulder, just visible below the wrap.
    def tab(u,v):return shell(.697+.166*u,.759+.235*v+.052*abs(u)*(1-v),.009)
    thick(surface('Yoke | leather tab',[[tab(j/5-1,i/6) for j in range(11)] for i in range(7)],'hide',False,False,s==1),.012)
    stitches('Yoke seam',lambda t:tab(1.78*t-.89,.06),6,.0025)
for t in [.268,.505,.71]:
    pt=panel(.112,t,1,.017)
    oval('Vest button | carved rim',pt,(.034,.018,.034),'oak',n=16)
    oval('Vest button | inner disc',pt+V((0,.012,0)),(.025,.009,.025),'hide',n=14)
    for sign in (-1,1):
        oval('Button | tied thread',pt+V((.007*sign,.021,0)),(.003,.003,.005),'gold',n=10)
loft('Inner cowl',[(.844,.223,.189),(.962,.333,.239),(1.046,.316,.225),(1.117,.22,.181)],'fold')
# Wrapped scarf with two twisted courses, gathered knot and tapered folded ends.
def scarf(t,k):
    a=TAU*t
    return V((.309*sin(a),.246*cos(a)+.018,.969+.031*k-.026*cos(a)+.022*sin(2*a+k)))
for k in [-1,1]:
    tube('Neckerchief | folded wrap',lambda t:scarf(t,k),lambda t:(.053+.008*sin(TAU*t*4+k),.063+.012*cos(3*TAU*t)), 'scarf' if k==-1 else 'fold',52,13,(0,0,1),loop=True)
tube('Neckerchief | draped ridge',lambda t:(.336*sin(t*TAU),.277*cos(t*TAU)+.016,.967-.027*cos(t*TAU)+.034*sin(t*TAU*3+.45)),.033,'scarf',60,9,(0,0,1),loop=True)
for sign in (-1,1):
    path=bez([(.015,.313,.918),(.026+sign*.069,.363,.87),(.03+sign*.157,.344,.753 if sign>0 else .799),(.04+sign*.175,.318,.71 if sign>0 else .762)])
    tube('Kerchief | folded tail',path,lambda t:(.007+.021*rr(t),.002+.076*rr(t)),'scarf',18,12)
    tube('Kerchief | crease',lambda t:path(t*.804)+V((sign*.009,.014+.013*rr(t),.003)),lambda t:.002+.007*rr(t),'fold',15,7)
for i in (-1,1):
    tube('Kerchief | knot',lambda t:(.013+i*.022-.022*cos(pi*t),.323+.023*sin(pi*t),.869+.121*t),lambda t:(.03+.023*rr(t),.025+.02*rr(t)),'scarf',12,10)
# Knit ribs run around the cuff and up each sleeve.
for s,side in [(-1,'L'),(1,'R')]:
    part='Paw'+side
    def circle(t,a,r):
        ax=(arm(t+.001)-arm(t-.001)).normalized()
        b=ax.cross(V((0,1,0))).normalized()
        u=b.cross(ax)
        return arm(t)+r*(u*cos(a)+b*sin(a))
    for j in range(15):
        tube('Sleeve | knit channel',lambda u:circle(.165+.35*u,j*TAU/15,.148-.014*u+.006*sin(u*pi)),.004,'rib',8,5,level=0)
    # Knit columns follow the sleeve curvature, with alternating loop direction.
    for j in range(30):
        tube('Sleeve | stockinette',lambda u:circle(.14+.371*u,j*TAU/30+.028*sin(TAU*7*u),.152-.015*u+.005*sin(u*pi)),.0026,'wool',32,4,level=0)
    def cuff(i,a):
        return circle([.452,.471,.504,.627,.671,.674,.649,.513][i],a,[.127,.151,.158,.154,.146,.114,.105,.111][i]+.002*cos(21*a))
    surface('Sleeve | turned rib cuff',[[cuff(i,TAU*j/84) for j in range(84)] for i in range(8)],'wool',caps=False)
    for j in range(21):
        tube('Cuff | purl',lambda t:circle(.494+.16*t,j*TAU/21,.157-.006*t),.0035,'rib',6,5,level=0)
    oval('Paw | thumb',arm(.812)+V((-.061*s,.059,-.013)),(.047,.046,.063),'paw',(.32,-s*.32,0),16)
    part='Boot'+side
    x=s*.18
    loft('Trousers | turned hem',[(z,w,d,x,y) for z,w,d,y in [(.187,.131,.141,.012),(.189,.169,.177,.012),(.205,.175,.18,.012),(.244,.174,.184,.011),(.251,.158,.175,.011)]],'hem',shape=.82)
    def sideline(t,theta):
        # Match the changing width of the leg through its gathered knee.
        z=.223+.215*t
        w=mix([(h,r) for h,r,d in leg],z)
        d=mix([(h,d) for h,r,d in leg],z)
        return (s*(.171+.021*(.5-z)+(w-.002)*spow(cos(theta),.84)),.012+d*spow(sin(theta),.84),z)
    tube('Trouser | outside seam',lambda t:sideline(t,.145),.006,'welt',20,7)
    stitches('Trouser | lockstitch',lambda t:sideline(t,.192),6,.004,'gold')
    for j in (-1,0,1):
        oval('Foot | rounded toe',(x+.077*j,.178-abs(j)*.024,.082),(.068,.082,.067),'paw',n=16,power=.79)
    loft('Foot | soft leather sole',[(z,w,d,x,.083) for z,w,d in [(.001,.141,.173),(.008,.155,.184),(.023,.156,.185),(.036,.149,.174)]],'welt',shape=.83)
# Procedural bump, fleck and soft grazing sheen. The GLB exporter substitutes
# portable PBR factors so that the procedural networks remain editable here.
def finish(mat):
    kind=mat.name.split('.')[1]
    if kind not in ('fur','weave','thread','knit','leather','velvet'):return
    tree=mat.node_tree
    bs=tree.nodes.get('Principled BSDF')
    def node(t,x,y):
        a=tree.nodes.new(t);a.location=(x,y);return a
    def link(out,inlet):tree.links.new(out,inlet)
    tc=node('ShaderNodeTexCoord',-1360,110)
    scale=node('ShaderNodeVectorMath',-1130,60);scale.operation='MULTIPLY'
    scale.inputs[1].default_value={'fur':(1,1,.62),'knit':(.57,.57,1.3),'weave':(1.23,1.23,.87)}.get(kind,(1,1,1))
    link(tc.outputs['Object'],scale.inputs[0])
    noise=node('ShaderNodeTexNoise',-908,45)
    noise.inputs['Scale'].default_value={'weave':240,'knit':151,'fur':144,'leather':96}.get(kind,169)
    noise.inputs['Detail'].default_value=2.7
    noise.inputs['Roughness'].default_value=.7
    link(scale.outputs[0],noise.inputs[0])
    fine=node('ShaderNodeBump',-320,-230)
    fine.inputs['Strength'].default_value=.38 if kind!='leather' else .21
    fine.inputs['Distance'].default_value=.009
    link(noise.outputs['Fac'],fine.inputs['Height']);link(fine.outputs[0],bs.inputs['Normal'])
    bs.inputs['Sheen Weight'].default_value={'fur':.23,'weave':.13,'knit':.18}.get(kind,.02)
    dye=node('ShaderNodeMixRGB',-320,216);dye.blend_type='MULTIPLY'
    dye.inputs[0].default_value=.53
    bc=bs.inputs['Base Color']
    if bc.links:
        src=bc.links[0].from_socket;src.node.location=(-840,466);link(src,dye.inputs[1])
    else:dye.inputs[1].default_value=mat.diffuse_color
    amp=node('ShaderNodeMath',-570,36);amp.operation='MULTIPLY_ADD'
    amp.inputs[1].default_value=1.75; amp.inputs[2].default_value=.028
    link(noise.outputs['Fac'],amp.inputs[0]);link(amp.outputs[0],dye.inputs[2])
    link(dye.outputs[0],bc)
for m in list(bpy.data.materials):finish(m)

# Fine tapered fibres on the evaluated surfaces. No particles, add-ons or
# external textures are needed. They are deliberately excluded from export.
def nap():
    from array import array
    rng=random.Random(871)
    piles={}
    for group in groups.values():
        for o in group.objects:
            if not any(m.name.split('.')[1] in ('fur','knit','weave') for m in o.data.materials):continue
            if len(o.data.polygons)<80:continue
            ev=o.evaluated_get(bpy.context.evaluated_depsgraph_get())
            mesh=ev.data
            mesh.calc_loop_triangles()
            origin=o.location
            ca=mesh.color_attributes.get('Coat')
            for tri in mesh.loop_triangles:
                material=mesh.materials[tri.material_index]
                tag=material.name.split('.')[2]
                kind=material.name.split('.')[1]
                if kind not in ('fur','knit','weave') or o.name.startswith('Eye'):continue
                density={'fur':29000,'knit':14000,'weave':5400}[kind]
                count=int(density*tri.area+rng.random())
                if not count:continue
                a,b,c=tri.vertices
                pts=[mesh.vertices[j] for j in (a,b,c)]
                pa,pb,pc=[v.co for v in pts]
                na,nb,nc=[v.normal for v in pts]
                if tag in ('painted','mantle'):
                    color=ca.data[a].color
                    if group==groups['Tail']:
                        tag='honey' if color[1]>.21 else 'chestnut'
                    else:
                        tag='ivory' if color[1]>.36 else ('ginger' if color[0]>.58 else 'cinnamon')
                coords,radii=piles.setdefault(tag,(array('f'),array('f')))
                for i in range(count):
                    u,v=rng.random(),rng.random()
                    if u+v>1:u,v=1-u,1-v
                    p=origin+pa*(1-u-v)+pb*u+pc*v
                    n=(na*(1-u-v)+nb*u+nc*v).normalized()
                    r=V((rng.uniform(-1,1),rng.uniform(-1,1),rng.uniform(-1,1)))
                    flow=V((p.x*.84,-.6,-.66)) if o['pivot']=='Head' else V((.18,-.41,-.57))
                    if group==groups['Head']:
                        flow=V((p.x*1.76,-.62,-.50+.12*sin(p.x*23.+p.z*35.)))
                        d=(flow+.39*r).normalized()
                    else:
                        d=(flow+.81*r).normalized()
                    d=(d-n*d.dot(n)).normalized()
                    length=rng.uniform(.009,.023) if kind=='fur' else rng.uniform(.003,.009)
                    if o.name.startswith('Muzzle'):
                        if abs(p.x-.022)<.134 and 1.145<p.z<1.38:continue
                        length*=.37
                    if group==groups['Head'] and p.y>.37 and abs(abs(p.x)-.185)<.08 and abs(p.z-1.45)<.094: continue
                    if group==groups['Head'] and o.name.startswith(('02 |','Brow')): length*=.72
                    if kind=='fur' and rng.random()<.043:length*=1.72
                    width=rng.uniform(.00039,.00077)
                    bend=n.cross(d)*rng.uniform(-.37,.37)
                    coords.extend(p-n*.001)
                    coords.extend(p+length*(n*.36+d*.45+bend))
                    coords.extend(p+length*(n*.43+d*.99+bend*.51))
                    radii.extend([width,width*.84,.00007])
    for tag,(coords,radii) in piles.items():
        if not radii:continue
        curves=bpy.data.hair_curves.new('Nap | '+tag)
        curves.add_curves([3]*(len(radii)//3))
        curves.attributes['position'].data.foreach_set('vector',coords)
        curves.attributes.new('radius','FLOAT','POINT').data.foreach_set('value',radii)
        ob=bpy.data.objects.new('Nap | '+tag,curves)
        fibres.objects.link(ob)
        m=bpy.data.materials.new('Nap.'+tag)
        m.use_nodes=True
        bs=m.node_tree.nodes.get('Principled BSDF')
        bs.inputs['Base Color'].default_value=(*rgb(palette[tag][0]),1)
        bs.inputs['Roughness'].default_value=.85
        bs.inputs['Sheen Weight'].default_value=.14
        curves.materials.append(m)
        ob.hide_set(True)
if not block: nap()

# Soft warm tabletop and four fixed model-sheet cameras.
def track(o,at):
    o.rotation_euler=(V(at)-o.location).to_track_quat('-Z','Y').to_euler()
def lamp(name,p,power,size,color):
    data=bpy.data.lights.new(name,'AREA')
    data.energy=power;data.shape='DISK';data.size=size;data.color=color
    ob=bpy.data.objects.new(name,data);studio.objects.link(ob);ob.location=p;track(ob,(0,0,1))
lamp('Silk | overhead left',(3.4,3.45,5.6),456,3.1,(1,.956,.919))
lamp('Bounce | front',(-2.9,3.7,2.7),163,3.4,(1,.986,.96))
lamp('Edge | high back',(-1.5,-2.3,4.4),462,3,(1,.91,.79))
obj('Warm paper',[(-120,-120,-.006),(120,-120,-.006),(120,120,-.006),(-120,120,-.006)],[(0,1,2,3)],'ground',0,'studio')
world=bpy.data.worlds.new('Warm light');world.use_nodes=True
world.node_tree.nodes['Background'].inputs[0].default_value=(1.,.96,.92,1)
world.node_tree.nodes['Background'].inputs[1].default_value=.38
sc.world=world
# A seamless high-key sweep retains the real floor's contact shadow.
nt=mat('ground').node_tree
bs=nt.nodes.get('Principled BSDF')
bs.inputs['Emission Color'].default_value=(1,.965,.927,1)
bs.inputs['Emission Strength'].default_value=.16
geo=nt.nodes.new('ShaderNodeNewGeometry')
distance=nt.nodes.new('ShaderNodeVectorMath');distance.operation='LENGTH'
mapping=nt.nodes.new('ShaderNodeMapRange')
mapping.inputs[1].default_value=.33; mapping.inputs[2].default_value=3.8
mapping.inputs[3].default_value=.048;mapping.inputs[4].default_value=2.9
nt.links.new(geo.outputs[0],distance.inputs[0]);nt.links.new(distance.outputs['Value'],mapping.inputs[0])
bs.inputs['Base Color'].default_value=(.82,.78,.74,1)
paths=nt.nodes.new('ShaderNodeLightPath')
mul=nt.nodes.new('ShaderNodeMath');mul.operation='MULTIPLY'
nt.links.new(paths.outputs[0],mul.inputs[0]);nt.links.new(mapping.outputs[0],mul.inputs[1])
nt.links.new(mul.outputs[0],bs.inputs['Emission Strength'])
sc.view_settings.exposure=.05
cams={}
for name,ang,offset in [('Hero',28,-.197),('Front',0,-.074),('Side',90,-.302),('Rear',180,.074)]:
    a=math.radians(ang)
    data=bpy.data.cameras.new(name)
    data.type='ORTHO'
    data.ortho_scale=2.25 if name=='Hero' else 2.45
    data.shift_x=offset/data.ortho_scale
    ob=bpy.data.objects.new(name,data);studio.objects.link(ob)
    ob.location=(8*sin(a),8*cos(a),1.61)
    track(ob,(0,0,1.044));cams[name]=ob
sc.camera=cams['Hero']
sc.render.engine='CYCLES'
sc.cycles.samples=30
sc.cycles.use_denoising=True
sc.cycles.max_bounces=5
sc.render.resolution_x=sc.render.resolution_y=1440
sc.render.resolution_percentage=100
sc.view_settings.view_transform='Khronos PBR Neutral'
sc.view_settings.look='None'
sc.render.image_settings.file_format='PNG'
sc.render.image_settings.color_mode='RGB'
sc.render.filepath='//Pip.png'
if not block and not study:
    for area in bpy.context.screen.areas:
        if area.type=='VIEW_3D':
            space=area.spaces.active
            space.overlay.show_overlays=False
            space.region_3d.view_perspective='CAMERA'
            space.shading.color_type='MATERIAL'
            space.shading.light='STUDIO'
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(root/'art/Panda.blend'),compress=True)
    exec(compile((root/'art/pip_export.py').read_text(),'pip_export.py','exec'))
    export_pip(root/'game/models/kit/panda.glb')
if 'render' in argv:
    try:
        prefs=bpy.context.preferences.addons['cycles'].preferences
        prefs.compute_device_type='OPTIX';prefs.refresh_devices()
        for d in prefs.devices:d.use=d.type=='OPTIX'
        if any(d.use for d in prefs.devices):sc.cycles.device='GPU'
    except Exception as err:print(err)
    sc.render.resolution_x=sc.render.resolution_y=600 if block else (800 if study else 1440)
    sc.cycles.samples=6 if block else (10 if study else 30)
    for name in cams if 'all' in argv else ['Hero']:
        sc.camera=cams[name]
        sc.render.filepath=str(dest/(name+'.png'))
        bpy.ops.render.render(write_still=True)

