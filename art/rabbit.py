"""Bunny | Blender 4.5. Run separately from the river builder. Model faces +Y."""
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
dest=Path.cwd()/'work/bunny' if block or study else root/'Bunny'
dest.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.unit_settings.system='METRIC'
pivots={'Coat':(0,0,.46),'Head':(0,0,1.03),'Eyes':(0,0,1.355),'Satchel':(0,-.2,.77)}
for s,side in [(-1,'L'),(1,'R')]:
    pivots['Ear'+side]=(s*.186,0,1.59)
    pivots['Arm'+side]=(s*.317,0,.858)
    pivots['Boot'+side]=(s*.183,0,.42)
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
 'ivory':('f4d1ad','fur'),'ear':('f58f83','fur'),'paw':('f4d0ac','fur'),
 'vest':('7d8050','weave'),'edge':('aea060','weave'),'shadow':('605730','weave'),'thread':('ffda86','thread'),
 'scarf':('f88327','weave'),'fold':('cf5513','weave'),'wool':('f3d4b0','knit'),'rib':('d9ac7c','knit'),
 'twill':('7f8450','weave'),'hem':('f5d8b2','knit'),'welt':('452b20','leather'),'hide':('694835','leather'),
 'oak':('765542','leather'),'gold':('ffb857','metal'),'seed':('ffe79c','thread'),'stalk':('bc8049','thread'),
 'nose':('e57557','satin'),'licorice':('291811','eye'),'iris':('58301d','eye'),'light':('fffdf4','glint'),
 'mouth':('46180e','velvet'),'lip':('39170f','velvet'),'tongue':('ff8267','satin'),'blush':('f6a48f','fur'),'whisker':('1c120d','leather'),
 'roll':('eeb577','weave'),'ground':('fff6ef','floor')}
mats={}
def mat(k):
    if k in mats:return mats[k]
    code,kind=palette[k]
    col=(*rgb(code),1)
    m=bpy.data.materials.new('Bunny.'+kind+'.'+k)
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
    h=(z-1.485)/.402
    u=max(.00001,1.-abs(h)**(2.46 if h<0 else 2.06))
    k=u**(.43 if h<0 else .505)
    return .502*k*(1-.13*h+.048*bell((h+.39)/.33)),.456*k*(1-.07*h),.012-.025*h
def skull(a,z):
    w,d,y=section(z)
    x=w*sin(a)
    v=cos(a)
    y+=d*v
    if v>0:
        y+=v*(.041*bell((abs(x)-.29)/.157)*bell((z-1.365)/.147)+.027*bell(x/.19)*bell((z-1.4)/.144))
    return V((x,y,z))
def front(x,z,lift=0):
    a=math.asin(max(-1,min(1,x/section(z)[0])))
    p=skull(a,z)
    p.y+=lift
    return p
def head():
    rows=[]
    for i in range(61):
        z=1.485+.402*sin((i/60-.5)*3.128)
        # More loops on the thin leading edge of each cheek crescent.
        bend=.093*bell(((z-1.255)/.174-.03)/.69)
        row=[]
        for j in range(152):
            k=min(j,152-j)
            a=mix([(0,0),(11,.45),(52,1.21),(76,pi)],k)
            a+=bend*exp(-((a-.82)/.45)**4)
            row.append(skull(a*(-1 if j<76 else 1),z))
        rows.append(row)
    return surface('01 | Pear shaped cheek mantle',rows,'ivory')
face=head()

for s,side in [(-1,'L'),(1,'R')]:
    part='Ear'+side
    def cup(r,d,a):
        u=r*.180*cos(a)*(1+.16*sin(a))
        h=r*.374*sin(a)
        return (s*(.258+u+.262*h),d-.059-.18*h-.18*u,1.961+h-.14*u)
    rings=[(.12,-.122),(.65,-.097),(.96,-.047),(1.02,.023),(.94,.101),(.78,.14),(.65,.138),(.61,.106),(.52,.064),(.29,.039),(.07,.025)]
    surface('Ear | rolled shell',[[cup(r,d,j*TAU/44) for j in range(44)] for r,d in rings],lambda i,j:'ivory' if i<6 else ('blush' if i==6 else 'ear'),rev=s==1,level=2)
# Leg and paw forms respect original walking and seated rotation centres.
for s,side in [(-1,'L'),(1,'R')]:
    part='Boot'+side
    leg=[(.176,.131,.14),(.212,.163,.166),(.248,.164,.181),(.264,.169,.188),(.285,.159,.18),(.30,.161,.185),(.334,.183,.22),(.382,.193,.245),(.461,.195,.248),(.533,.181,.228),(.615,.143,.178)]
    loft('Trouser leg '+side,[(z,w,d,s*(.183+.036*(.5-z)),.012) for z,w,d in leg],'twill',shape=.84,warp=lambda p,a,i:p+V((0,.007*bell((i-4)/1.5)*sin(a*4),.014*bell((i-4)/1.65)*sin(2*a+.5*s))))
    loft('Soft foot '+side,[(z,w,d,s*.202,y) for z,w,d,y in [(0,.129,.145,.062),(.009,.149,.162,.07),(.041,.157,.172,.077),(.107,.155,.167,.067),(.16,.135,.147,.023),(.181,.121,.118,.007),(.249,.107,.097,-.006)]],'hide',shape=.84)
    part='Arm'+side
    def arm(t):return V((s*(.29+.244*t+.039*sin(pi*t)),.006+.117*t*t,.945-.396*t))
    tube('Cream sleeve '+side,lambda t:arm(t*.626),lambda t:mix([(0,.086),(.15,.151),(.38,.152),(.51,.134),(.62,.116),(1,.032)],t*.626),'wool',14,24)
    tube('Mitten '+side,lambda t:arm(.442+.598*t),lambda t:.116*max(.01,1.-t**3.4)**.5,'paw',17,24)

part='Coat'
# Continuous bib, scooped armholes and trouser seat.
def bib_top(a):
    u=max(0,min(1,(abs(sin(a))-.607)/.292))
    return .84-.223*u*u*(3-2*u)
def overall(a,z):
    h=max(0,z-.51)
    w=.393-.53*h*h
    d=.297-.36*h*h
    x=w*sin(a)
    y=cos(a)*(d-.036*bell(x/.039)*bell((z-.36)/.105))
    return V((x,y,z))
rows=[]
for v in [-3,-2,-1,0,.08,.2,.34,.48,.62,.76,.9,.975,1]:
    row=[]
    for j in range(96):
        a=-TAU*j/96
        z=.418+(.0 if v<0 else v*(bib_top(a)-.418))
        p=overall(a,z)
        if v<0:
            p.x*=.78 if v==-2 else .955
            p.y*=.49 if v==-2 else .84
            p.z=.321 if v==-2 else .371
            if v==-3:p=V((.01*sin(a),.01*cos(a),.32))
        row.append(p)
    rows.append(row)
surface('Overalls | continuous bib and seat',rows,'twill',caps=False)
tube('Overalls | bound top edge',lambda t:overall(TAU*t,bib_top(TAU*t)),.009,'vest',96,8,normal=(0,0,1),loop=True)
oval('Pullover',(0,0,.864),(.326,.234,.262),'wool')
part='Satchel'
oval('Pack | gusset',(0,-.389,.685),(.368,.183,.24),'hide',power=.48,n=32)
tube('Pack | rolled blanket',lambda t:(.886*t-.443,-.443,.963),lambda t:.148+.012*sin(pi*t),'roll',24,36,normal=(0,0,1))
part='Coat'
# Wrapped scarf with two twisted courses, gathered knot and tapered folded ends.
def scarf(t,k):
    a=TAU*t
    return V((.309*sin(a),.246*cos(a)+.018,1.049+.031*k-.026*cos(a)+.022*sin(2*a+k)))
for k in [-1,1]:
    tube('Neckerchief | folded wrap',lambda t:scarf(t,k),lambda t:(.053+.008*sin(TAU*t*4+k),.063+.012*cos(3*TAU*t)), 'scarf' if k==-1 else 'fold',52,13,(0,0,1),loop=True)
tube('Neckerchief | draped ridge',lambda t:(.336*sin(t*TAU),.277*cos(t*TAU)+.016,1.047-.027*cos(t*TAU)+.034*sin(t*TAU*3+.45)),.033,'scarf',60,9,(0,0,1),loop=True)

if not block:
    part='Head'
    def painted(ob,fn):
        mesh=ob.data
        coat=mesh.color_attributes.new(name='Coat',type='FLOAT_COLOR',domain='POINT')
        for v in mesh.vertices:
            coat.data[v.index].color=(*fn(v.co+ob.location),1.)
        m=mesh.materials[0].copy()
        m.name='Bunny.fur.painted'
        m.diffuse_color=(1,1,1,1)
        nt=m.node_tree
        v=nt.nodes.new('ShaderNodeVertexColor')
        v.layer_name='Coat';v.location=(-430,240)
        nt.links.new(v.outputs[0],nt.nodes.get('Principled BSDF').inputs['Base Color'])
        mesh.materials[0]=m
    def sat(x):return min(1,max(0,x))
    painted(face,lambda p:rgb('f4d1ad'))
    coat_script=root/'art/rabbit_coat.py'
    exec(compile(coat_script.read_text(),str(coat_script),'exec'))
    
    for s in [-1,1]:
        part='Eyes'
        eye=front(s*.202,1.515,-.005)
        # Beaded chocolate eye with a warm lower rim. Axis follows temple normal.
        oval('Eye | socket',eye,(.062,.026,.082),'iris',(0,- .046*s,-.32*s),24)
        oval('Eye | polished bead',eye+V((s*.003,.008,0)),(.059,.039,.077),'licorice',(0,-.046*s,-.32*s),28)
        oval('Eye | pin light',eye+V((.009+.013*s,.043,.031)),(.008,.005,.009),'light',n=12)
    
        part='Head'
        tube('Brow | curved felt',lambda t:front(s*(.172+.107*t),1.704+.024*sin(pi*t)-.038*t,.009),lambda t:.004+.009*rr(t),'iris',16,8)
        for i in (-1,0,1):
            p=front(s*(.378+.011*i),1.393+i*.047,.01)
            path=bez([p,p+V((s*.115,.070,.030*i)),p+V((s*.235,.040,.058*i-.012))])
            tube('Whisker | tapered',path,lambda t:.0115-.005*t**3,'whisker',12,7)
    # Mouth is a genuine opening in a padded muzzle. Rings roll in to form the lip
    # before curving back to a dark inset, keeping even the profile dimensional.
    def mouth(a):
        u=cos(a)
        z=1.316-.021*sin(pi*abs(u))+.015*u*u if sin(a)>=0 else 1.331-.161*abs(sin(a))**1.45
        return V((.111*u,.569-.041*u*u-.048*sat((1.26-z)/.09),z+.087))
    def pad(a):
        u=cos(a)
        z=1.365+.181*sin(a)
        return front(.197*u*(1-.12*sin(a)),z,-.016)
    def lip(a,t):
        p=mouth(a).lerp(pad(a),t)
        p.y+=.036*sin(t*pi)**.8+.012*bell((t-.21)/.18)*max(0,sin(a))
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
    oval('Tongue | coral',(.002,.505,1.3),(.069,.019,.044),'tongue',(.16,0,0),n=28)
    tube('Smile | upper piping',lambda t:mouth(pi*t)+V((0,.007,-.002)),lambda t:.007+.002*cos(t*TAU),'lip',32,8)
    for s in (-1,1):
        oval('Smile | dimple',(s*.109,.528,1.419),(.009,.009,.012),'lip',n=12)
    loft('Nose | rounded triangle',[(1.443,.011,.014,0,.583),(1.46,.034,.025,0,.575),(1.48,.049,.036,0,.561),(1.496,.035,.029,0,.55),(1.5,.013,.013,0,.538)],'nose',n=24,level=2)
    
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
    
    part='Coat'
    def bib(x,z,lift=0):
        return overall(math.asin(x/(.393-.53*max(0,z-.51)**2)),z)+V((0,lift,0))
    def patch(name,w,low,high,dye,lift):
        def pt(u,v):
            return bib(w*u*(1-.083*(1-v)**6),low+(high-low)*v+.027*u**6*(1-v),lift+.009*(1-u*u)*sin(pi*v))
        thick(surface(name,[[pt(j/10-1,i/10) for j in range(21)] for i in range(11)],dye,False,False,rev=True),.018)
        for k in (-1,1):
            stitches(name+' | edges',lambda t:pt(.91*k,.06+.88*t)+V((0,.003,0)),8,.0033)
        for v in (.063,.94):
            stitches(name+' | hem',lambda t:pt(.91*(2*t-1),v)+V((0,.003,0)),10,.0032)
    stitches('Overalls | topstitch',lambda t:bib((2*t-1)*.202,.821,.004),15,.0034)
    tube('Overalls | fly seam',bez([(0,.16,.347),(0,.289,.429),(.012,.301,.553)]),.006,'shadow',16,7)
    patch('Patch pocket',.132,.537,.765,'vest',.015)
    tube('Sprout | stem',lambda t:bib(.014*sin(pi*t),.59+.119*t,.031),.007,'seed',12,6)
    for d in [-1,0,1]:
        def leaf(t):
            return bib(.012+d*(.006+.089*t),.631+.06*t+(.052 if not d else 0)+.019*t*t,.032)
        tube('Sprout | embroidered leaf',leaf,lambda t:(.008,.002+.024*rr(t)**1.6),'seed',14,9)
        tube('Sprout | vein',lambda t:leaf(.81*t)+V((0,.008,0)),.0027,'stalk',9,6)
    for s in [-1,1]:
        # Separate backpack leather from the buttoned olive suspenders.
        def strap(t):
            return bez([(s*.177,.245,.779),(s*.194,.249,1.112),(s*.238,-.19,1.125),(s*.169,-.263,.773)])(t)
        tube('Overalls | shoulder strap',strap,(.016,.052),'vest',36,12)
        for k in (-1,1):
            stitches('Overalls | strap stitching',lambda t:strap(t)+V((k*.035,.013*cos(t*pi),.014*sin(t*pi))),30,.0026,'thread')
        tube('Pack | shoulder leather',bez([(s*.251,.202,.714),(s*.294,.21,1.19),(s*.314,-.22,1.087),(s*.249,-.326,.81)]),(.018,.039),'hide',32,10)
        oval('Overalls | tab',strap(.015),(.045,.019,.067),'vest')
        oval('Overalls | button rim',(s*.18,.27,.779),(.035,.014,.035),'welt')
        oval('Overalls | brass button',(s*.18,.282,.779),(.029,.012,.029),'gold')
        def buckle(t):
            return (s*.187+.047*spow(cos(TAU*t),.39),.263,.863+.026*spow(sin(TAU*t),.39))
        tube('Overalls | slider',buckle,.008,'gold',28,7,loop=True)
        def slash(t):
            a=.54+.76*t
            return overall(s*a,.542+.077*t**1.75)
        tube('Hip pocket | bias',slash,.012,'vest',18,8)
        stitches('Hip pocket | seam',lambda t:slash(t)+V((s*.004,.004,-.021)),10,.004)
    for sign in (-1,1):
        path=bez([(.015,.345,.998),(.026+sign*.069,.363,.95),(.03+sign*.116,.344,.833 if sign>0 else .879),(.04+sign*.112,.318,.79 if sign>0 else .842)])
        tube('Kerchief | folded tail',path,lambda t:(.007+.021*rr(t),.002+.076*rr(t)),'scarf',18,12)
        tube('Kerchief | crease',lambda t:path(t*.804)+V((sign*.009,.014+.013*rr(t),.003)),lambda t:.002+.007*rr(t),'fold',15,7)
    for i in (-1,1):
        tube('Kerchief | knot',lambda t:(.013+i*.022-.022*cos(pi*t),.338+.023*sin(pi*t), .949+.121*t),lambda t:(.03+.023*rr(t),.025+.02*rr(t)),'scarf',12,10)
    # Knit ribs run around the cuff and up each sleeve.
    for s,side in [(-1,'L'),(1,'R')]:
        part='Arm'+side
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
        x=s*.199
        loft('Trousers | turned hem',[(z,w,d,x,y) for z,w,d,y in [(.174,.131,.141,.012),(.181,.184,.192,.012),(.205,.19,.197,.012),(.299,.188,.199,.011),(.31,.17,.179,.011)]],'hem',shape=.82)
        def sideline(t,theta):
            # Match the changing width of the leg through its gathered knee.
            z=.302+.211*t
            w=mix([(h,r) for h,r,d in leg],z)
            d=mix([(h,d) for h,r,d in leg],z)
            return (s*(.183+.036*(.5-z)+(w-.002)*spow(cos(theta),.84)),.012+d*spow(sin(theta),.84),z)
        tube('Trouser | outside seam',lambda t:sideline(t,.145),.006,'welt',20,7)
        stitches('Trouser | lockstitch',lambda t:sideline(t,.192),6,.004,'gold')
    
        for j in range(24):
            a=j*TAU/24
            tube('Sock | purl',lambda t:(x+.19*spow(sin(a),.82),.012+.199*spow(cos(a),.82),.199+.083*t),.004,'rib',6,5,level=0)
        loft('Boot | welt',[(z,w,d,x,.073) for z,w,d in [(0,.139,.161),(.008,.159,.179),(.032,.164,.181),(.046,.158,.176)]],'welt',shape=.84)
        stitches('Boot | waxed thread',lambda t:(x+.164*spow(sin(TAU*t),.84),.073+.18*spow(cos(TAU*t),.84),.031),34,.003,'roll')
        tube('Boot | toe cap',lambda t:(x+.15*cos(pi*t),.147+.024*sin(pi*t),.036+.114*sin(pi*t)),.005,'oak',20,7)
    
    
    part='Satchel'
    oval('Pack | storm flap',(0,-.536,.745),(.339,.061,.114),'oak',power=.49,n=32)
    stitches('Pack | flap binding',lambda t:(.31*(2*t-1),-.591+.021*(2*t-1)**6,.655+.02*(2*t-1)**6),25,.004,'roll')
    for s in (-1,1):
        def spiral(t):
            r=.008+.127*t
            return (s*.442,-.443+r*cos(15*t),.963+r*sin(15*t))
        tube('Bedroll | spiral',spiral,.007,'hide',80,8,normal=(1,0,0))
        tube('Bedroll | turned edge',lambda t:(s*.44,-.443+.14*cos(TAU*t),.963+.14*sin(TAU*t)),.012,'roll',44,9,normal=(1,0,0),loop=True)
        tube('Pack | cinch',lambda t:(s*.204,-.443+.161*cos(TAU*t),.963+.161*sin(TAU*t)),(.036,.012),'welt',44,10,normal=(1,0,0),loop=True)
        tube('Pack | tongue',lambda t:(s*.204,-.575-.03*sin(t*pi),.518+.39*t),(.014,.037),'hide',22,10)
        tube('Pack | clasp',lambda t:(s*.204+.045*spow(cos(TAU*t),.38),-.611,.662+.035*spow(sin(TAU*t),.38)),.008,'gold',24,8,loop=True)
        for z in (.563,.59,.669):
            oval('Pack | rivet',(s*.204,-.588-.03*sin(pi*(z-.518)/.39),z),(.009,.007,.009),'gold' if z>.6 else 'welt',n=12)
        tube('Charm | thong',bez([(s*.309,-.424,.836),(s*.417,-.44,.763),(s*.392,-.441,.688)]),.009,'gold',14,8)
        oval('Acorn | nut',(s*.394,-.442,.608),(.082,.088,.107),'roll')
        oval('Acorn | cap',(s*.394,-.442,.674),(.092,.095,.053),'twill')
    part='Coat'
    oval('Tail | cotton puff',(0,-.314,.391),(.126,.134,.119),'ivory')
    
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
    noise.inputs['Scale'].default_value={'weave':165,'knit':128,'fur':119,'leather':96}.get(kind,169)
    noise.inputs['Detail'].default_value=2.7
    noise.inputs['Roughness'].default_value=.7
    link(scale.outputs[0],noise.inputs[0])
    fine=node('ShaderNodeBump',-320,-230)
    fine.inputs['Strength'].default_value=.57 if kind!='leather' else .21
    fine.inputs['Distance'].default_value=.009
    link(noise.outputs['Fac'],fine.inputs['Height']);link(fine.outputs[0],bs.inputs['Normal'])
    bs.inputs['Sheen Weight'].default_value={'fur':.23,'weave':.13,'knit':.18}.get(kind,.02)
    dye=node('ShaderNodeMixRGB',-320,216);dye.blend_type='MULTIPLY'
    dye.inputs[0].default_value=.86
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
                    tag='ivory'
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
                    if group==groups['Head'] and p.y>.39 and abs(p.x)<.137 and p.z<1.49:continue
                    if o.name.startswith('Muzzle'):
                        if abs(p.x-.022)<.134 and 1.2<p.z<1.48:continue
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
lamp('Silk | overhead left',(3.4,3.45,5.6),418,2.45,(1,.956,.919))
lamp('Bounce | front',(-2.9,3.7,2.7),115,3.4,(1,.986,.96))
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
for name,ang,offset in [('Hero',34,-.034),('Front',0,0),('Side',90,-.1),('Rear',180,0)]:
    a=math.radians(ang)
    data=bpy.data.cameras.new(name)
    data.type='ORTHO'
    data.ortho_scale=2.54 if name=='Hero' else 2.65
    data.shift_x=offset/data.ortho_scale
    ob=bpy.data.objects.new(name,data);studio.objects.link(ob)
    ob.location=(8*sin(a),8*cos(a),1.62)
    track(ob,(0,0,1.16));cams[name]=ob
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
sc.render.filepath='//Bunny.png'
if not block and not study:
    for area in bpy.context.screen.areas:
        if area.type=='VIEW_3D':
            space=area.spaces.active
            space.overlay.show_overlays=False
            space.region_3d.view_perspective='CAMERA'
            space.shading.color_type='MATERIAL'
            space.shading.light='STUDIO'
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(root/'art/Rabbit.blend'),compress=True)
    exec(compile((root/'art/rabbit_export.py').read_text(),'rabbit_export.py','exec'))
    export_rabbit(root/'game/models/rabbit.glb')
if 'render' in argv:
    try:
        prefs=bpy.context.preferences.addons['cycles'].preferences
        prefs.compute_device_type='OPTIX';prefs.refresh_devices()
        for d in prefs.devices:d.use=d.type=='OPTIX'
        if any(d.use for d in prefs.devices):sc.cycles.device='GPU'
    except Exception as err:print(err)
    sc.render.resolution_x=sc.render.resolution_y=600 if block else (800 if study else 1280)
    sc.cycles.samples=6 if block else (10 if study else 18)
    for name in cams if 'all' in argv else ['Hero']:
        sc.camera=cams[name]
        sc.render.filepath=str(dest/(name+'.png'))
        bpy.ops.render.render(write_still=True)



