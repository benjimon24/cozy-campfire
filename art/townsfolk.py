"""Riverbend villagers | Blender 4.5. Rebuilds one figure per run.

    blender -b --factory-startup --python-exit-code 1 -P art/townsfolk.py -- squirrel

Reference: references/concepts/characters/character-sprite-drafts.png.
Each figure keeps Pip's pivots and part names, so chibi_rig.gd and motion.gd
drive it without changes. Writes art/folk/NAME.blend and game/models/folk/NAME.glb.
"""
import bpy,math,random,sys
from math import sin,cos,pi,sqrt,exp,atan2
from mathutils import Vector,Euler
from pathlib import Path
V=Vector
TAU=2*pi
who=sys.argv[sys.argv.index('--')+1]
root=Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
FEATHERED=who in ('bird','penguin','owl')
pivots={'Head':(0,0,.96),'Body':(0,0,0),'Tail':(0,-.17,.419)}
for s,side in [(-1,'L'),(1,'R')]:
    # Wings hinge at the side of the body, which is wider than a furred one.
    pivots['Paw'+side]=(s*{'bird':.50,'penguin':.36,'owl':.42}.get(who,.322),0,.86 if FEATHERED else .793)
    pivots['Boot'+side]=(s*.173,0,.37)
groups={}
for k in pivots:
    groups[k]=bpy.data.collections.new(k+' | pattern pieces')
    sc.collection.children.link(groups[k])
studio=sc.collection
def rgb(code):return tuple(((int(code[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4))
palette={
 'ivory':('fbe5cb','fur'),'wool':('eccfa6','knit'),'rib':('cfa474','knit'),'thread':('f2c678','thread'),
 'welt':('452b20','leather'),'hide':('7d5238','leather'),'boot':('6a4533','leather'),'tan':('b07a4a','leather'),'oak':('96623c','leather'),'gold':('dfa04a','metal'),
 'nose':('45261e','satin'),'licorice':('241512','eye'),'iris':('543020','eye'),'light':('fffdf4','glint'),
 'mouth':('46180e','velvet'),'lip':('39170f','velvet'),'tongue':('ff8267','satin'),'brow':('4a2a1c','velvet'),'whisker':('1c120d','velvet'),
}
palette.update({
 'squirrel':{'fur':('6a4b41','fur'),'light':('fffdf4','glint'),'pale':('b08262','fur'),'muzzle':('f9dcbd','fur'),'ear':('f39a8b','fur'),'paw':('b58a6b','fur'),
  'top':('5a6e42','knit'),'fold':('475a35','knit'),'trim':('eccfa6','knit'),'twill':('7d7355','weave'),'hem':('8b8064','weave'),'leaf':('88a53a','weave'),'petal':('fdf0dc','weave'),'nose':('6b3a2a','satin')},
 'sheep':{'fur':('d3a68e','fur'),'muzzle':('cb9c84','fur'),'fleece':('f0d6b6','fleece'),'ear':('5d4439','fur'),'paw':('5a4037','fur'),
  'top':('dd9a34','weave'),'fold':('bd7d28','weave'),'apron':('f6e0b4','weave'),'band':('d08a4a','weave'),'scarf':('c9493c','weave'),'crease':('a93a32','weave'),
  'twill':('d8b795','knit'),'hem':('e9cba6','knit'),'leaf':('7c8f52','weave'),'petal':('f0a02c','weave'),'nose':('a5614c','satin')},
 'dog':{'tail':('d3a070','fur'),'clip':('6f8f4a','weave'),'fur':('f1cb9b','fur'),'muzzle':('fae3c6','fur'),'ear':('70503f','fur'),'pale':('fbe8cd','fur'),'paw':('6a4637','fur'),
  'top':('52688c','weave'),'fold':('435676','weave'),'scarf':('c9493c','weave'),'crease':('a93a32','weave'),'twill':('756d4c','weave'),'hem':('857c59','weave'),'leaf':('f3dcae','weave')},
 'fox':{'fur':('d2642d','fur'),'muzzle':('fbe6cd','fur'),'ear':('fbe6cd','fur'),'tip':('4a3029','fur'),'pale':('fbe9d4','fur'),'paw':('5f4034','fur'),
  'top':('a9463a','weave'),'fold':('8f3a30','weave'),'trim':('e3bd72','weave'),'fringe':('8a9553','knit'),'twill':('6f6358','weave'),'hem':('94653f','weave'),'spruce':('b87431','leather'),'neck':('482a1e','leather'),'strap':('5e3a28','leather')},
 'raccoon':{'fur':('958e97','fur'),'dark':('524c56','fur'),'pale':('ecd3c0','fur'),'muzzle':('f3dcc8','fur'),'ear':('e6bd94','fur'),'paw':('524c54','fur'),
  'top':('7b5239','leather'),'fold':('5f3d2b','leather'),'pouch':('b97f49','leather'),'strap':('6b432c','leather'),'brass':('cf8a33','satin'),'glass':('8fa3b4','eye'),'shine':('eef4f6','glint'),
  'scarf':('4a6c9c','weave'),'crease':('3d5a86','weave'),'twill':('7c7a80','weave'),'hem':('8a878c','weave'),'leaf':('f5dfb6','weave'),'nose':('352623','satin')},
 'cat':{'fur':('a9c9b4','fur'),'stripe':('4b8a87','fur'),'whisker':('1c120d','leather'),'muzzle':('b2cdba','fur'),'ear':('f59a92','fur'),'paw':('a9c9b4','fur'),
  'twill':('77527c','weave'),'hem':('bd98a4','weave'),'fold':('54385c','weave'),'button':('e9ab50','satin'),
  'scarf':('7f4274','weave'),'crease':('6b3664','weave'),'leaf':('f0c566','weave'),'nose':('d9705f','satin')},
 'bear':{'fur':('6b7089','fur'),'muzzle':('f6dcb8','fur'),'ear':('f3a987','fur'),'paw':('666b84','fur'),
  'cap':('7a4a30','weave'),'check':('b98254','weave'),'fold':('66402a','weave'),'leaf':('8aa83c','weave'),'vein':('a9c25c','weave'),
  'top':('c98a3e','weave'),'strap':('3f2821','leather'),'brow':('2c1c19','velvet'),'brass':('d49038','satin'),'twill':('80573d','weave'),'hem':('9a6b4b','weave'),
  'scarf':('7c8b46','knit'),'crease':('69783c','knit'),'cloth':('6a7a40','weave'),'gold':('e0a840','weave')},
 'bird':{'fur':('6b86ae','fur'),'wing':('88a2c4','fur'),'tip':('f1e0d0','fur'),'beak':('f2ad30','velvet'),'tongue':('e8786a','satin'),'leg':('7a4c38','leather'),
  'scarf':('c9472f','weave'),'crease':('9c3425','weave'),'petal':('fdf0dc','weave'),'heart':('ee7a2a','weave')},
 'penguin':{'fur':('4d5479','fur'),'pale':('f5e4d6','fur'),'beak':('f2ad30','velvet'),'tongue':('e8786a','satin'),'foot':('f2a51f','fur'),
  'straw':('dcb477','weave'),'reed':('c99a58','weave'),'cane':('a5743c','weave'),'band':('43597f','weave'),'leaf':('f3dcae','weave'),'petal':('fbf1e6','weave'),'heart':('f2a51f','weave'),
  'twill':('59667f','weave'),'fold':('465169','weave'),'shirt':('f3dcba','knit'),'gold':('dc9c37','satin'),'button':('eab255','satin'),'scarf':('e0705c','knit'),'crease':('cc5c4a','knit')},
 'owl':{'fur':('6e5246','fur'),'amber':('a87850','fur'),'tawny':('b98658','fur'),'down':('fbeedd','fur'),'beak':('f2ad30','velvet'),'tongue':('e8786a','satin'),'foot':('eea423','leather'),'claw':('4b352c','satin'),
  'cape':('4c6a42','weave'),'fold':('435c38','weave'),'gold':('e2a63c','weave'),'brass':('d8952f','satin'),'dial':('f8e6c4','weave'),'point':('a8692f','leather'),'bag':('9a6a49','leather'),'flap':('a87452','leather'),'hide':('6b4532','leather')},
}[who])
mats={}
def mat(k):
    if k in mats:return mats[k]
    code,kind=palette[k]
    m=bpy.data.materials.new('Pip.'+kind+'.'+k)
    m.diffuse_color=(*rgb(code),1)
    m.roughness={'eye':.24,'satin':.36,'leather':.57,'metal':.36}.get(kind,.86)
    m.use_nodes=True
    bs=m.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value=m.diffuse_color
    bs.inputs['Roughness'].default_value=m.roughness
    mats[k]=m
    return m
part='Head'
for script in ['figurine.py','felt_coat.py']:
    exec(compile((root/'art'/script).read_text(),script,'exec'))

def curve(points,loop=False):
    """Smooth path through every point."""
    pts=[V(p) for p in points]
    n=len(pts)
    def at(t):
        u=t*(n if loop else n-1)
        i=min(int(u),n-1 if loop else n-2)
        k=u-i
        q=[pts[(i+j)%n] if loop else pts[max(0,min(n-1,i+j))] for j in (-1,0,1,2)]
        return .5*(2*q[1]+(q[2]-q[0])*k+(2*q[0]-5*q[1]+4*q[2]-q[3])*k*k+(3*q[1]-q[0]-3*q[2]+q[3])*k**3)
    return at
def torso(a,t,lift=0.):
    w,d=.37+.021*sin(pi*min(1,max(0,t)))-.086*t+lift,.297+.01*sin(pi*min(1,max(0,t)))-.091*t+lift
    return V((sin(a)*w,cos(a)*d+.025*(1-.6*(cos(a)<0)),.444+.52*t))

# Head masses. Width, cheek fullness and depth set each species apart.
WIDE,JOWL,DEEP={'squirrel':(.545,.08,.46),'sheep':(.470,.05,.43),'dog':(.50,.07,.455),'fox':(.545,.13,.455),'raccoon':(.555,.12,.455),'cat':(.545,.08,.455),'bear':(.530,.08,.460),
 'bird':(.605,.07,.510),'penguin':(.545,.05,.475),'owl':(.595,.06,.480)}[who]
def section(z):
    h=(z-1.437)/.407
    u=max(.00001,1.-abs(h)**(2.46 if h<0 else 2.06))
    k=u**(.43 if h<0 else .505)
    return WIDE*k*(1-.13*h+JOWL*bell((h+.39)/.33)),DEEP*k*(1-.07*h),.012-.025*h
def skull(a,z):
    w,d,y=section(z)
    x=w*sin(a);v=cos(a)
    y+=d*v
    if v>0:y+=v*(.041*bell((abs(x)-.29)/.157)*bell((z-1.293)/.147)+.027*bell(x/.19)*bell((z-1.327)/.144))
    return V((x,y,z))
def front(x,z,lift=0):
    p=skull(math.asin(max(-1,min(1,x/section(z)[0]))),z)
    p.y+=lift
    return p
face=surface('01 | Cheek mantle',[[skull(TAU*(-j/96),1.437+.407*sin((i/40-.5)*3.128)) for j in range(96)] for i in range(41)],'fur')

def tones(*codes):return [np.array([int(c[i:i+2],16) for i in (0,2,4)],np.float32) for c in codes]
def blush(dye,lon,z,at=(.70,1.315),color='f28f80',wide=.17,high=.066):
    d=((np.abs(lon)-at[0])/wide)**2+((z-at[1])/high)**2
    return blend(dye,tones(color)[0],smooth((1.35-d)/1.2)*.8)
def ground(shape,low,high):
    a,b=tones(low,high)
    return blend(np.broadcast_to(a,(*shape,3)).copy(),b,np.zeros(shape,np.float32))
def paint(lon,z,fray):
    angle=np.abs(lon)
    lit=smooth((z-1.06)/.42)
    if who=='squirrel':
        brown,cream,pale,deep=tones('6c4c41','f3d2ae','d09a72','4e352d')
        dye=blend(np.broadcast_to(brown,(*z.shape,3)).copy(),deep,gauss(lon/.16)*smooth((z-1.45)/.2)*.7)
        # Two pale bands run back over the crown.
        dye=blend(dye,pale,gauss((angle-.36)/.085)*smooth((z-1.63)/.05)*.95)
        # Cream mask: round each eye and cheek, parted by a brown blaze.
        gate=smooth((angle-(.05+.62*np.clip(z-1.43,0,1))+.018*fray)/.05)
        top=1.665-.42*np.clip(angle-.52,0,2)**2
        mask=gate*smooth((top-z+.018*fray)/.04)*smooth((1.12-angle+.03*fray)/.08)
        low=smooth((1.33-z+.03*fray)/.06)*smooth((1.35-angle+.05*fray)/.12)
        dye=blend(dye,cream,np.maximum(mask,low))
        dye=blush(dye,lon,z)
    elif who=='sheep':
        dye=blend(np.broadcast_to(tones('bd8d76')[0],(*z.shape,3)).copy(),tones('dcb097')[0],lit)
        dye=blush(dye,lon,z,(.66,1.31),'ec8c7c')
    elif who=='dog':
        tan,cream,ginger,brown=tones('dcaa7c','f3d3ae','c48a5c','7e5238')
        dye=blend(np.broadcast_to(tan,(*z.shape,3)).copy(),ginger,gauss((angle-.62)/.42)*gauss((z-1.54)/.24)*.95)
        dye=blend(dye,brown,gauss((angle-.33)/.065)*smooth((z-1.50)/.06)*.85)
        dye=blend(dye,cream,smooth((.27-angle+.05*fray)/.09)*smooth((z-1.36)/.1))
        dye=blend(dye,cream,smooth((1.38-z+.06*fray+.04*np.cos(angle*3)  )/.15)*smooth((1.55-angle)/.3))
    elif who=='raccoon':
        grey,light,dark,cream=tones('7d7883','99929c','4d4852','f1dccb')
        dye=blend(np.broadcast_to(grey,(*z.shape,3)).copy(),light,gauss((z-1.40)/.16))
        dye=blend(dye,dark,gauss(lon/.17)*smooth((z-1.46)/.12)*.8)
        # The mask slants down past each eye, inside a cream band.
        mid=1.440-.27*(angle-.36)
        ring=((angle-.60)/.49)**2+((z-mid)/.134)**2
        over=smooth((2.45-ring+.22*fray)/.35)*smooth((angle-(.09+.35*np.clip(z-1.50,0,1))+.012*fray)/.05)
        low=smooth((1.345-.10*angle-z+.03*fray)/.05)*smooth((1.45-angle+.05*fray)/.15)
        dye=blend(dye,cream,np.maximum(over,low))
        dye=blend(dye,dark,smooth((1.05-ring+.12*fray)/.20))
    elif who=='cat':
        mint,pale,teal=tones('a2bfae','c1d6c8','4c8182')
        dye=blend(np.broadcast_to(mint,(*z.shape,3)).copy(),pale,lit*.8)
        h=np.clip((z-1.437)/.407,-1,1)
        across=.545*np.sqrt(1-h*h)*np.sin(lon)
        near=np.cos(lon)>0
        for x,low in ((0.,1.680),(.165,1.665)):
            start=np.where(near,low,1.60)
            wide=.052*smooth((z-start)/.05)**.5
            dye=blend(dye,teal,smooth((wide-np.abs(np.abs(across)-x)+.004*fray)/.010)*smooth((z-start)/.012))
        for z0,a0,w in ((1.455,1.24,.25),(1.345,1.19,.23)):
            d=((angle-a0)/w)**2+((z-z0-.05*(angle-a0))/.036)**2
            dye=blend(dye,teal,smooth((1.05-d+.12*fray)/.25))
        dye=blush(dye,lon,z,(.68,1.325),'f59a94',.19,.075)
    elif who=='bear':
        slate,light=tones('656a84','7f849c')
        dye=blend(np.broadcast_to(slate,(*z.shape,3)).copy(),light,lit)
        dye=blush(dye,lon,z,(.70,1.320),'f58d84',.19,.075)
    else:
        rust,orange,cream=tones('b9572b','d97038','f5d5b0')
        dye=blend(np.broadcast_to(rust,(*z.shape,3)).copy(),orange,lit)
        edge=1.295+.075*smooth((angle-.30)/.5)-.36*smooth((angle-1.15)/.5)
        dye=blend(dye,cream,smooth((edge-z+.035*fray)/.05))
    return dye
def front_at(a,z,lift=0.):
    p=skull(a,z);p.y+=lift
    return p
if FEATHERED:exec(compile((root/'art/feathered.py').read_text().split('\nif who==')[0],'feathered.py','exec'))
make_coat(face,feathered_coat if FEATHERED else paint,{'squirrel':5,'sheep':6,'dog':7,'fox':8,'raccoon':9,'cat':10,'bear':11,'bird':12,'penguin':13,'owl':14}[who])
if not FEATHERED:face_parts(front,'muzzle')
APART,BEAD={'bird':(.235,1.20),'penguin':(.225,1.),'owl':(.240,1.12)}.get(who,(.183,1.))
for s in (-1,1):
    eye=front(s*APART,1.424,-.005)
    oval('Eye | socket',eye,(.062*BEAD,.026,.082*BEAD),'iris',(0,-.046*s,-.32*s),16)
    oval('Eye | polished bead',eye+V((s*.003,.008,0)),(.059*BEAD,.039,.077*BEAD),'licorice',(0,-.046*s,-.32*s),20)
    oval('Eye | pin light',eye+V((.008,.044,.03)),(.008,.005,.009),'light',n=8)
    if who in ('raccoon','cat') or FEATHERED:continue
    if who=='bear':tube('Brow | curved felt',lambda t:front(s*(.135+.125*t),1.565+.026*sin(pi*t)-.03*t,.016),lambda t:.005+.012*rr(t),'brow',12,8)
    else:tube('Brow | curved felt',lambda t:front(s*(.15+.10*t),1.60+.024*sin(pi*t)-.03*t,.009),lambda t:.004+.009*rr(t),'brow',12,7)

def cup_ear(s,at,wide,high,turn,rim,inner,tip=None,point=.0,thick=1.):
    """Cupped ear with a rolled rim. point sharpens the top."""
    rows=[]
    n=32
    for size,depth in [(.04,-.110),(.54,-.098),(.92,-.060),(1.,.0),(.98,.056),(.88,.096),(.72,.100),(.58,.072),(.40,.045),(.05,.030)]:
        row=[]
        for j in range(n):
            a=j*TAU/n
            up=max(0,sin(a))
            x=cos(a)*(1-(.25+.40*point)*up**1.2)*wide*size
            z=(sin(a)*(1+.18*point*up**3)-.05*cos(2*a))*high*size
            x,z=x*cos(turn)+z*sin(turn),z*cos(turn)-x*sin(turn)
            row.append((s*(at[0]+x),at[1]+depth*thick-.05*x,at[2]+z))
        rows.append(row)
    def dye(i,j):
        if i>=6:return inner
        return tip if tip and sin((j+.5)*TAU/n)>.12 else rim
    surface('02 | Rolled ear '+str(s),rows,dye,rev=s==1,level=1)
def flop_ear(s,points,wide,thick,color):
    path=curve(points)
    tube('02 | Soft ear '+str(s),path,lambda t:(thick*(.35+.65*rr(min(1,t*.86+.12))),wide*(.42+.58*sin(pi*min(1,.12+t*.47)))*sqrt(max(.02,1-t**7))),color,18,18,normal=(1,0,0))
def lap(name,path,size,at,back,color,count,wide):
    """Pointed locks laid over a colour change on a tail, so it never ends in steps."""
    for j in range(count):
        a=TAU*j/count
        reach=back*(.7+.6*((j*7)%5)/4)
        def lock(t):
            u=at-reach*t
            ax=(path(u+.01)-path(u-.01)).normalized()
            x=ax.cross(V((0,0,1))).normalized();y=x.cross(ax)
            return path(u)+(x*cos(a+.10*t)+y*sin(a+.10*t))*(size(u)-.010*t)
        tube(name,lock,lambda t:(.002+.012*sqrt(max(0,1-t)),.002+wide*max(0,1-t)**.7),color,8,7)
def tuft(name,path,wide,color,flat=.6):
    tube(name,curve(path),lambda t:(.003+wide*flat*rr(t)*(1-.35*t),.003+wide*rr(t)*(1-.35*t)),color,9,9)

# Limbs shared by the whole cast.
def legs(cuff=True,bare=False):
    global part
    for s,side in [(-1,'L'),(1,'R')]:
        part='Boot'+side
        leg=[(.176,.131,.14),(.212,.158,.164),(.264,.166,.182),(.30,.163,.184),(.334,.17,.194),(.38,.179,.192),(.474,.171,.179),(.514,.109,.133)]
        loft('Trouser leg '+side,[(z,w,d,s*(.171+.021*(.5-z)),.012) for z,w,d in leg],'twill',shape=.84,n=24)
        x=s*.18
        if cuff:
            high={'fox':.31,'bear':.300}.get(who,.255)
            loft('Trousers | turned hem',[(z,w,d,x,.012) for z,w,d in [(.187,.131,.141),(.189,.174,.182),(.206,.182,.188),(high-.012,.182,.192),(high,.160,.176)]],'hem',shape=.82,n=24)
        loft('Boot | upper',[(z,w,d,s*.182,y) for z,w,d,y in [(0,.129,.145,.062),(.009,.149,.162,.07),(.041,.157,.172,.077),(.107,.155,.167,.067),(.16,.135,.147,.023),(.181,.121,.118,.007),(.249,.107,.097,-.006)]],'boot',shape=.84,n=24)
        loft('Boot | welt',[(z,w,d,x,.073) for z,w,d in [(0,.139,.161),(.008,.159,.179),(.028,.162,.181),(.040,.156,.174)]],'welt',shape=.84,n=24)
def arm(s,t):return V((s*(.28+.21*t+.039*sin(pi*t)),.006+.117*t*t,.889-.396*t))
def arms(sleeve='wool',cuffs='wool',puff=1.):
    global part
    for s,side in [(-1,'L'),(1,'R')]:
        part='Paw'+side
        tube('Sleeve '+side,lambda t:arm(s,t*.626),lambda t:mix([(0,.086*puff),(.15,.150*puff),(.38,.153*puff),(.51,.136*min(1,puff+.16)),(.62,.118),(1,.032)],t*.626),sleeve,14,20)
        tube('Mitten '+side,lambda t:arm(s,.442+.598*t),lambda t:.116*max(.01,1.-t**3.4)**.5,'paw',14,18)
        def circle(t,a,r):
            ax=(arm(s,t+.001)-arm(s,t-.001)).normalized()
            b=ax.cross(V((0,1,0))).normalized()
            return arm(s,t)+r*(b.cross(ax)*cos(a)+b*sin(a))
        def cuff(i,a):return circle([.452,.471,.504,.627,.671,.674,.649,.513][i],a,[.127,.153,.162,.158,.149,.114,.105,.111][i]+.003*cos(14*a))
        surface('Sleeve | turned rib cuff',[[cuff(i,TAU*j/56) for j in range(56)] for i in range(8)],cuffs,caps=False)
        for j in range(12):
            tube('Sleeve | knit channel',lambda u:circle(.17+.28*u,j*TAU/12,.150*puff-.010*u),.0045,'rib' if sleeve=='wool' else 'fold',7,4,level=0)
        oval('Paw | thumb',arm(s,.812)+V((-.061*s,.059,-.013)),(.047,.046,.063),'paw',(.32,-s*.32,0),12)
def seat():
    loft('Trouser seat',[(.308,.158,.111),(.328,.271,.175),(.395,.338,.219),(.488,.327,.219),(.585,.244,.173)],'twill',shape=.89,n=28)
def jacket(name,color,low,high,lift,wave=0.,close=True):
    rows=[]
    for i in range(13):
        t=low+(high-low)*i/12
        puff=lift*(1-.55*max(0,(i-8)/4))
        rows.append([torso(-j*TAU/48,t,puff+wave*cos(8*j*TAU/48)*(1-i/12)) for j in range(48)])
    return surface(name,rows,color,caps=False)
def ring(name,t,lift,r,color,count=48):
    tube(name,lambda u:torso(TAU*u,t,lift),r,color,count,7,(0,0,1),loop=True)
def kerchief(main='scarf',fold='crease',knot=True):
    def wrap(t,k):
        a=TAU*t
        return V((.309*sin(a),.246*cos(a)+.018,.969+.031*k-.026*cos(a)+.022*sin(2*a+k)))
    for k in (-1,1):
        tube('Neckerchief | folded wrap',lambda t:wrap(t,k),lambda t:(.053+.008*sin(TAU*t*4+k),.063+.012*cos(3*TAU*t)),main if k==1 else fold,40,11,(0,0,1),loop=True)
    tube('Neckerchief | draped ridge',lambda t:(.336*sin(t*TAU),.277*cos(t*TAU)+.016,.967-.027*cos(t*TAU)+.034*sin(t*TAU*3+.45)),.033,main,44,8,(0,0,1),loop=True)
    if not knot:return
    for sign in (-1,1):
        path=bez([(.015,.313,.918),(.026+sign*.069,.363,.87),(.03+sign*.14,.348,.76 if sign>0 else .79),(.04+sign*.15,.325,.70 if sign>0 else .745)])
        tube('Kerchief | folded tail',path,lambda t:(.007+.024*rr(t),.002+.064*rr(t)),main,14,11)
        tube('Kerchief | crease',lambda t:path(t*.804)+V((sign*.009,.017+.013*rr(t),.003)),lambda t:.002+.007*rr(t),fold,11,6)
    for i in (-1,1):
        tube('Kerchief | knot',lambda t:(.013+i*.022-.022*cos(pi*t),.323+.023*sin(pi*t),.869+.121*t),lambda t:(.03+.023*rr(t),.025+.02*rr(t)),main,10,9)
def sprig(at,size,color='leaf',petals=3):
    """Embroidered leaves standing on a cloth surface. at(u,v) maps cloth space."""
    tube('Sprig | stem',lambda t:at(0,-size*(1-t)),.006,color,8,5)
    for d in ([0,-1,1] if petals==3 else [0,-1,1,-2,2]):
        turn=d*.95 if abs(d)<2 else d*.8
        base=0 if abs(d)<2 else -size*.45
        long=size*(1.15 if d==0 else .95)
        tube('Sprig | leaf',lambda t:at(sin(turn)*long*t,base+cos(turn)*long*t),lambda t:(.007,.002+size*.25*rr(t)**1.5),color,9,8)
def leafy(at,size,color,pairs=1):
    """Slim embroidered sprig: one top leaf and pairs of side leaves."""
    tube('Sprig | stem',lambda t:at(0,-size*((.85 if pairs==1 else 1.05)*(1-t))),.0065,color,9,5)
    for turn,base,long in [(0,0,1.)]+[(k*(.72+.12*i),-size*(.30+.42*i),.88-.10*i) for i in range(pairs) for k in (-1,1)]:
        tube('Sprig | leaf',lambda t:at(sin(turn)*size*long*(.10+t),base+cos(turn)*size*long*(.10+t)),lambda t:(.007,.002+size*.250*rr(t)**1.3),color,10,8)
def button(at,r=.036,color='gold'):
    oval('Button | rim',at,(r,.014,r),'oak',n=14)
    oval('Button | face',V(at)+V((0,.011,0)),(r*.78,.010,r*.78),color,n=12)
def cross_strap(s,wide=.034,color='hide',pts=None):
    """Leather belt from one hip over the other shoulder."""
    pts=pts or [(.35,.20,.52),(.25,.34,.63),(.02,.355,.79),(-.20,.265,.955),(-.27,.02,1.04),(-.17,-.235,.93),(.10,-.305,.72),(.36,-.17,.54)]
    path=curve([(s*x,y,z) for x,y,z in pts],True)
    tube('Belt | leather',path,(wide,.013),color,56,8,(0,0,1),loop=True)
    return path

if FEATHERED:
    exec(compile('if who=='+(root/'art/feathered.py').read_text().split('\nif who==',1)[1],'feathered.py','exec'))
elif who=='squirrel':
    part='Head'
    for s in (-1,1):
        cup_ear(s,(.335,-.02,1.815),.158,.205,.34,'fur','ear',point=.18)
    # Leaf sprig tucked beside the right ear.
    for tip,wide in (((.60,.05,2.10),.085),((.72,.10,1.86),.062)):
        a=V((.44,.10,1.80));b=V(tip)
        tube('Leaf | clip',lambda t:a.lerp(b,t)+V((0,.02*sin(pi*t),0)),lambda t:(.008+.004*rr(t),.004+wide*rr(t)**1.3),'leaf',14,10)
        tube('Leaf | rib',lambda t:a.lerp(b,.05+.85*t)+V((0,.034*sin(pi*t),0)),.005,'fold',9,5)
    oval('Leaf | bead',(.44,.12,1.80),(.03,.026,.03),'gold',n=10)
    legs();arms('top','trim')
    part='Body'
    seat()
    jacket('Sweater | body','top',.06,1.0,.028,.003)
    # Gathered waist with a pleated frill below it.
    def frill(a,t):
        return torso(a,.10-.17*t,.026+.052*t+.013*t*cos(18*a))
    thick(surface('Sweater | frill',[[frill(-j*TAU/108,i/5) for j in range(108)] for i in range(5,-1,-1)],'top',caps=False),.014)
    ring('Sweater | waist',.10,.030,.014,'fold')
    for k in (-1,1):tube('Sweater | placket',lambda t:torso(k*.075-.04,.12+.80*t,.034),(.007,.012),'fold',14,6)
    stitches('Sweater | placket seam',lambda t:torso(.075,.12+.78*t,.036),13,.0034)
    loft('Sweater | rolled collar',[(.915,.255,.20,0,.02),(.945,.30,.235,0,.02),(.99,.315,.245,0,.02),(1.03,.29,.225,0,.02),(1.05,.22,.18,0,.02)],'top',n=32)
    for z in (.62,.78):
        p=torso(-.05,(z-.444)/.52,.036);oval('Sweater | heart button',p,(.034,.014,.038),'gold',n=18)
    path=cross_strap(1,.032)
    oval('Satchel | bag',(.335,.255,.435),(.180,.085,.145),'oak',(0,0,-.55),power=.42,n=20)
    oval('Satchel | flap',(.352,.290,.500),(.188,.074,.086),'tan',(0,0,-.55),power=.5,n=20)
    c=V((.392,.356,.468));r=Euler((0,0,-.55)).to_matrix()
    tube('Satchel | ring',lambda t:V((.215,.335,.605))+V((.034*cos(TAU*t),.008,.034*sin(TAU*t))),.009,'gold',16,6,loop=True)
    stitches('Satchel | seam',lambda t:c+r@V((.115*(2*t-1),-.008-.016*(2*t-1)**2,-.046)),12,.0036)
    for i in range(6):
        a=TAU*i/6
        oval('Satchel | petal',c+r@V((.046*cos(a),0,.046*sin(a))),(.030,.011,.030),'petal',(0,0,-.55),n=14)
    oval('Satchel | heart',c+r@V((0,.008,0)),(.021,.012,.021),'gold',n=8)
    part='Tail'
    path=curve([(.02,-.17,.42),(.08,-.46,.34),(.15,-.70,.50),(.18,-.76,.86),(.18,-.74,1.20),(.22,-.92,1.52),(.27,-1.24,1.54),(.29,-1.40,1.27),(.27,-1.24,1.03),(.25,-1.04,1.13)])
    def dye(i,j):
        side=abs(cos(j*TAU/30))
        return 'pale' if side>.80 or i>60 else 'fur'
    tube('Brush | curled plume',path,lambda t:(.10+.180*sin(pi*min(1,.12+t*.76))**.8)*sqrt(max(.02,1-t**9)),dye,70,30,normal=(1,0,0))
elif who=='sheep':
    part='Head'
    rng=random.Random(12)
    for i in range(66):
        y=1-2*(i+.5)/66
        a=i*2.399963
        d=V((sqrt(1-y*y)*sin(a),sqrt(1-y*y)*cos(a),y))
        around=abs(atan2(d.x,d.y))
        # Leave the face open, and stop above the scarf.
        if d.z<(-.80 if around>2. else -.55) or (d.z<.40 and around<1.02+.25*max(0,-d.z)):continue
        size=rng.uniform(.145,.215)
        p=V((d.x*.56,d.y*.49-.01,1.465+d.z*.45))+V([rng.uniform(-.03,.03) for _ in range(3)])
        oval('Wool | curl',p,(size,size*.96,size*.94),'fleece',(rng.uniform(0,3),0,rng.uniform(0,3)),n=10)
    for s in (-1,1):
        flop_ear(s,[(s*.50,.14,1.58),(s*.66,.17,1.52),(s*.76,.19,1.37),(s*.79,.20,1.17)],.150,.085,'ear')
    c=V((.42,.40,1.76));q=V((.62,.62,.42)).normalized()
    side=q.cross(V((0,0,1))).normalized();up=side.cross(q)
    for i in range(5):
        a=TAU*i/5+.3
        w=side*cos(a)+up*sin(a)
        oval('Flower | petal',c+w*.108+q*.05,(.080,.046,.080),'petal',n=12)
    oval('Flower | heart',c+q*.085,(.040,.036,.040),'fleece',n=10)
    legs(False);arms('wool','wool')
    part='Body'
    seat()
    loft('Pullover',[(.60,.33,.255,0,.02),(.74,.325,.25,0,.02),(.88,.285,.215,0,.02),(.98,.215,.17,0,.02)],'wool',n=28)
    def skirt(a,t,lift=0.):
        # t runs from the bodice at 1 to the hem at 0.
        z=.262+.553*t
        flare=(1-t)**1.25
        fold=.024*cos(9*a)*(1-t)
        w=.335+.215*flare+fold+lift;d=.268+.225*flare+fold+lift
        return V((sin(a)*w,cos(a)*d+.012,z))
    surface('Dress | flared skirt',[[skirt(-j*TAU/72,i/14) for j in range(72)] for i in range(15)],lambda i,j:'band' if i<4 else 'top',caps=False)
    surface('Dress | lining',[[skirt(-j*TAU/36,i/6*.8,-.022) for j in range(36)] for i in range(7)],'fold',caps=False,rev=True)
    tube('Dress | hem roll',lambda t:skirt(TAU*t,0),.016,'fold',72,7,(0,0,1),loop=True)
    for t in (.045,.275):tube('Dress | ribbon',lambda u:skirt(TAU*u,t,.006),.010,'apron',72,6,(0,0,1),loop=True)
    for j in range(30):
        a=TAU*j/30
        oval('Dress | diamond',skirt(a,.16,.008),(.032,.012,.040),'leaf' if j%2 else 'apron',(0,0,-a),n=6,level=0)
    for s in (-1,1):
        tube('Dress | shoulder strap',curve([(s*.19,.290,.79),(s*.20,.270,.88),(s*.235,.02,.95),(s*.19,-.245,.87),(s*.17,-.250,.74)]),(.014,.052),'top',24,9)
        button((s*.20,.318,.785),.030)
    def patch(u,v):
        # Patch apron pocket sits on the front of the skirt.
        return skirt(.02+u/.36,.46+v/.50,.020+.008*(1-(u/.21)**2))
    thick(surface('Apron | pocket',[[patch(-.205+.41*j/14,-.105+.29*i/8) for j in range(15)] for i in range(9)],'apron',False,False,rev=True),.014)
    stitches('Apron | seam',lambda t:patch(-.185+.37*t,.165)+V((0,.004,0)),12,.0036,'band')
    for k in (-1,1):stitches('Apron | seam',lambda t:patch(.187*k,-.085+.25*t)+V((0,.004,0)),8,.0036,'band')
    sprig(lambda u,v:patch(u,v+.035)+V((0,.010,0)),.115)
    kerchief()
    part='Tail'
    rng=random.Random(4)
    for i in range(26):
        y=1-2*(i+.5)/26;a=i*2.399963
        d=V((sqrt(1-y*y)*sin(a),sqrt(1-y*y)*cos(a),y))
        oval('Tail | fleece',V((.17,-.56,.56))+d*.165,(.115,.115,.110),'fleece',n=10)
elif who=='dog':
    part='Head'
    for s in (-1,1):
        flop_ear(s,[(s*.40,.02,1.70),(s*.555,.05,1.62),(s*.655,.08,1.40),(s*.655,.10,1.12)],.270,.105,'ear')
    # Eight-panel cap, tipped back and to one side.
    tip=Euler((.23,.16,0)).to_matrix();c=V((.02,-.075,1.725))
    def crown(a,t):
        r=mix([(0,.42),(.12,.53),(.34,.585),(.60,.52),(.82,.32),(1,.02)],t)
        z=mix([(0,0),(.12,.03),(.34,.145),(.60,.265),(.82,.315),(1,.318)],t)
        r*=1+.038*cos(8*a)*sin(pi*min(1,t*1.1))
        return c+tip@V((sin(a)*r,cos(a)*r*.93,z))
    surface('Cap | crown',[[crown(-j*TAU/64,i/14) for j in range(64)] for i in range(15)],'top')
    for j in range(8):
        stitches('Cap | panel seam',lambda t:crown(TAU*(j+.5)/8,.10+.80*t)+tip@V((0,0,.004)),12,.0036)
    tube('Cap | band',lambda t:crown(TAU*t,0),(.030,.022),'fold',56,8,(0,0,1),loop=True)
    def peak(u,v):
        a=u*1.0
        r=.41+.225*v*max(0,cos(u*pi/2))**.62
        return c+tip@V((sin(a)*r,cos(a)*r*.95,-.012-.075*v*v-.11*v*u*u))
    thick(surface('Cap | peak',[[peak(j/12-1,i/6) for j in range(25)] for i in range(7)],'top',False,False,rev=True),.036)
    stitches('Cap | peak seam',lambda t:peak(1.6*t-.8,.86)+V((0,0,.004)),20,.0034)
    oval('Cap | crown button',c+tip@V((0,0,.31)),(.034,.034,.018),'fold',n=10)
    p=crown(.62,.12);q=V((.58,.80,.05))
    oval('Cap | badge rim',p+q*.018,(.056,.022,.056),'oak',(0,0,-.62),n=16)
    oval('Cap | badge',p+q*.034,(.042,.016,.042),'gold',(0,0,-.62),n=14)
    legs();arms()
    part='Body'
    seat()
    jacket('Shirt | body','wool',.0,1.02,.004)
    for t in (.74,.86):oval('Shirt | button',torso(0,t,.012),(.014,.009,.014),'gold',n=8)
    def bib(u,v,lift=0.):
        # Apron cloth: u across, v up from the hem. It hangs clear of the legs.
        a=u/.37
        t=-.21+v/.52
        return torso(a,max(-.02,t),.034+lift+.05*max(0,-t)*(1-.4*u*u))+V((0,0,min(0,t+.02)*.52))
    def half(v):return mix([(0,.315),(.30,.31),(.38,.255),(.50,.225)],v)
    rows=[[bib((j/12-1)*half(.47*i/14),.47*i/14) for j in range(25)] for i in range(15)]
    thick(surface('Apron | denim',rows,'top',False,False,rev=True),.020)
    for k in (-1,1):stitches('Apron | side seam',lambda t:bib(k*(half(.45*t+.01)-.018),.45*t+.01,.005),22,.0042)
    stitches('Apron | hem',lambda t:bib(.295*(2*t-1),.022,.005),22,.0042)
    stitches('Apron | top seam',lambda t:bib(.20*(2*t-1),.452,.005),14,.0042)
    tube('Apron | pocket lip',lambda t:bib(.18*(2*t-1),.335-.012*sin(pi*t),.010),.008,'fold',16,6)
    sprig(lambda u,v:bib(u,.205+v,.014),.125)
    ring('Belt | leather',.12,.024,(.030,.012),'hide')
    for s in (-1,1):
        tube('Apron | shoulder strap',curve([(s*.185,.315,.735),(s*.20,.285,.87),(s*.25,.02,.95),(s*.18,-.262,.85),(s*.12,-.312,.68),(s*.08,-.312,.50)]),(.014,.046),'top',26,9)
        button((s*.188,.352,.735),.062,'tan')
        for a in range(4):oval('Button | hole',(s*.188+.016*cos(pi*(a+.5)/2),.374,.735+.016*sin(pi*(a+.5)/2)),(.007,.006,.007),'welt',n=6,level=0)
    oval('Pouch | leather',(.300,.265,.415),(.140,.080,.130),'oak',(0,0,-.50),power=.5,n=18)
    oval('Pouch | flap',(.312,.288,.480),(.146,.078,.056),'tan',(0,0,-.50),power=.5,n=18)
    button((.350,.362,.450),.022)
    oval('Pouch | tool',(.255,.315,.545),(.018,.018,.060),'top',(.1,.2,0),n=8)
    oval('Pouch | clip',(.345,.325,.530),(.024,.014,.030),'clip',(0,0,-.50),n=8)
    kerchief()
    part='Tail'
    path=curve([(0,-.17,.42),(.13,-.46,.36),(.30,-.68,.46),(.42,-.80,.68),(.46,-.86,.93)])
    tube('Brush | feathered plume',path,lambda t:(.080+.110*sin(pi*min(1,.10+t*.82)))*sqrt(max(.004,1-t**4)),lambda i,j:'tail' if i<25 else 'pale',34,20,normal=(1,0,0))
    lap('Brush | lock',path,lambda t:(.080+.110*sin(pi*min(1,.10+t*.82)))*sqrt(max(.004,1-t**4)),.79,.11,'pale',22,.036)
elif who=='raccoon':
    part='Head'
    for s in (-1,1):
        cup_ear(s,(.380,-.05,1.80),.182,.205,.42,'dark','ear',point=.04)
        # Cheek ruffs flick out in two layers, grey over cream.
        for i in range(4):
            path=curve([(s*.40,.10-.035*(i%2),1.40-.042*i),(s*(.575-.012*i),.055-.05*(i%2),1.335-.044*i),(s*(.760-.052*i),-.02*(i%2),1.322-.056*i)])
            tube('Ruff | cheek flick',path,lambda t:(.004+.062*(1-t)**.8,.004+.105*(1-t)**.8),'fur' if i<2 else 'pale',12,10)
    # Goggles pushed up on a leather band that runs down behind the ears.
    # Every point rides the skull, so the band lies flat all the way round.
    def band(a,k,h):
        z=1.505+.195*cos(a)
        p=skull(a,z+.052*k)
        n=(skull(a+.02,z)-skull(a-.02,z)).cross(skull(a,z+.02)-skull(a,z-.02)).normalized()
        return p+(n if n.dot(V((p.x,p.y,0)))>0 else -n)*h
    surface('Goggles | leather band',[[band(-TAU*j/80,k,h) for j in range(80)] for k,h in ((-1,-.012),(-1,.010),(-.86,.021),(0,.024),(.86,.021),(1,.010),(1,-.012))],'strap',caps=False)
    for s in (-1,1):
        n=V((s*.20,.66,.74)).normalized()
        c=front(s*.215,1.690)+n*.066
        x=n.cross(V((0,0,1))).normalized();y=x.cross(n)
        def at(r,a,h):return c+(x*cos(a)+y*sin(a))*r+n*h
        # Brass housing: a stepped cup, a rounded rim, then dark glass.
        surface('Goggles | brass cup',[[at(r,-TAU*j/36,h) for j in range(36)] for r,h in [(.120,-.075),(.150,-.070),(.152,-.010),(.166,.0),(.170,.035),(.160,.056),(.136,.060),(.118,.050),(.112,.022)]],'brass',caps=False)
        surface('Goggles | glass',[[at(r,-TAU*j/28,h) for j in range(28)] for r,h in [(.116,.024),(.080,.034),(.004,.040)]],'glass',caps=False)
        tube('Goggles | glint',lambda t:at(.080,pi*(.35+.32*t),.040),lambda t:(.003,.003+.010*rr(t)),'shine',10,6)
        tube('Goggles | leather tab',lambda t:at(.150+.105*t,pi if s<0 else 0,-.012-.055*t),(.016,.046),'tan',6,10)
    tube('Goggles | bridge',lambda t:front(-.07+.14*t,1.735)+V((0,.060+.018*sin(pi*t),.030)),(.030,.018),'strap',10,8)
    legs();arms()
    part='Body'
    seat()
    jacket('Shirt | body','wool',.0,1.02,.006)
    for k in (-3,-2,2,3):tube('Shirt | seam',lambda t:torso(k*.30,.25+.62*t,.010),.0045,'rib',10,5,level=0)
    def bib(u,v,lift=0.):
        # Leather apron, wide enough to wrap the hips. v runs up from the hem.
        a=u/.37
        t=-.27+v/.52
        return torso(a,max(-.02,t),.038+lift+.13*max(0,-t)*(1-.5*min(1,u*u*5)))+V((0,0,min(0,t+.02)*.52))
    def half(v):return mix([(0,.56),(.17,.55),(.30,.52),(.345,.49)],v)
    thick(surface('Apron | leather',[[bib((j/14-1)*half(.345*i/12),.345*i/12) for j in range(29)] for i in range(13)],'top',False,False,rev=True),.026)
    stitches('Apron | hem',lambda t:bib(.53*(2*t-1),.024,.005),34,.0046)
    stitches('Apron | top seam',lambda t:bib(.465*(2*t-1),.322,.005),30,.0046)
    for k in (-1,1):stitches('Apron | side seam',lambda t:bib(k*(half(.31*t+.02)-.024),.31*t+.02,.005),14,.0046)
    ring('Apron | waist tie',.13,.022,(.024,.010),'top')
    # Round-bottomed front pocket carries the leaf.
    def edge(t):return bib(-.02+.155*cos(pi+pi*t),.235-.165*sin(pi*t)**.7,.010)
    tube('Apron | pocket edge',edge,.0085,'fold',28,6)
    tube('Apron | pocket lip',lambda t:bib(-.175+.31*t,.240-.012*sin(pi*t),.012),.010,'fold',16,6)
    leafy(lambda u,v:bib(-.02+u,.165+v,.012),.125,'leaf')
    for s in (-1,1):
        tube('Apron | shoulder strap',curve([(s*.205,.318,.665),(s*.212,.312,.76),(s*.215,.275,.87),(s*.25,.02,.95),(s*.18,-.262,.85),(s*.12,-.318,.68),(s*.08,-.33,.50)]),(.013,.044),'tan',28,9)
        p=V((s*.208,.334,.715))
        tube('Apron | buckle',lambda t:p+V((.064*spow(cos(TAU*t),.42),.010,.066*spow(sin(TAU*t),.42))),.014,'brass',24,7,loop=True)
        oval('Apron | buckled strap',p+V((0,-.004,0)),(.056,.012,.060),'pouch',power=.4,n=14)
        tube('Apron | buckle pin',lambda t:p+V((0,.018,.055-.11*t)),.007,'brass',5,6)
        oval('Apron | strap end',(s*.206,.338,.640),(.048,.014,.040),'tan',power=.6,n=12)
    r=Euler((.05,0,-.52)).to_matrix();c=V((.285,.325,.455))
    oval('Pouch | leather',c,(.125,.075,.112),'tan',(.05,0,-.52),power=.36,n=20)
    oval('Pouch | flap',c+r@V((0,.018,.050)),(.134,.072,.066),'pouch',(.05,0,-.52),power=.42,n=20)
    tube('Pouch | flap edge',lambda t:c+r@V((-.118+.236*t,.092,.030-.038*sin(pi*t))),.007,'fold',14,6)
    oval('Pouch | stud',c+r@V((0,.098,-.004)),(.020,.014,.020),'brass',n=10)
    kerchief(knot=False)
    def drape(u,v):
        # A folded square, its corner hanging a little to one side.
        w=1-v**1.15
        x=u*.265*w+.035*v
        return V((x,.292-.30*x*x+.062*sin(pi*min(1,v*.75+.12))+.012*cos(u*5)*w,.955-.315*v-.030*(1-u*u)*w))
    thick(surface('Neckerchief | corner',[[drape(j/8-1,i/10*.985) for j in range(17)] for i in range(11)],'scarf',False,False),.020)
    for k in (-1,1):stitches('Neckerchief | stitched edge',lambda t:drape(k*.80,.06+.80*t)+V((0,.006,0)),11,.0034)
    stitches('Neckerchief | stitched fold',lambda t:drape(-.50+1.0*t,.34+.22*(1-abs(2*t-1)))+V((0,.006,0)),11,.0034)
    part='Tail'
    path=curve([(.02,-.17,.42),(.16,-.42,.30),(.40,-.62,.38),(.60,-.70,.60),(.66,-.70,.86),(.60,-.68,1.02)])
    size=lambda t:(.100+.160*sin(pi*min(1,.06+t*.60))**.8)*sqrt(max(.004,1-t**9))
    rings=[.17,.31,.45,.60,.75]
    def dye(i,j):
        t=(i+.5)/60
        return 'dark' if sum(t>r for r in rings)%2 else 'fur'
    tube('Brush | ringed plume',path,size,dye,60,28,normal=(1,0,0))
elif who=='cat':
    part='Head'
    for s in (-1,1):
        cup_ear(s,(.340,-.03,1.872),.232,.318,.25,'fur','ear',point=.66)
        for i in range(3):tuft('Ear | inner tuft',[(s*(.215+.04*i),.085,1.70),(s*(.235+.045*i),.12,1.755+.012*i),(s*(.27+.05*i),.115,1.82-.018*i)],.034,'ear')
        for i in range(3):
            a=front(s*.395,1.395-.052*i,.004)
            b=a+V((s*.27,.03,.045-.075*i))
            tube('Whisker | felt',lambda t:a.lerp(b,t)+V((0,.012*sin(pi*t),.012*sin(pi*t))),lambda t:.0120-.005*t**3,'whisker',9,7)
    # Rolled shorts over bare paws.
    for s,side in [(-1,'L'),(1,'R')]:
        part='Boot'+side
        loft('Shorts leg '+side,[(z,w,d,s*x,.012) for z,w,d,x in [(.225,.170,.190,.215),(.235,.214,.262,.215),(.29,.216,.272,.210),(.37,.210,.270,.205),(.43,.195,.255,.200),(.46,.172,.186,.172),(.514,.109,.133,.170)]],'twill',shape=.88,n=26)
        def hem(p,a,i):
            k=1+.022*cos(12*a)
            return V((s*.216+(p.x-s*.216)*k,.012+(p.y-.012)*k,p.z))
        loft('Shorts | rolled hem',[(z,w,d,s*.216,.012) for z,w,d in [(.188,.160,.205),(.182,.208,.268),(.202,.230,.292),(.258,.234,.298),(.298,.226,.288),(.306,.190,.240)]],'hem',shape=.88,n=40,warp=hem)
        loft('Paw | ankle',[(z,w,d,s*.182,.005) for z,w,d in [(.04,.105,.105),(.12,.112,.112),(.24,.108,.108)]],'paw',n=20)
        loft('Paw | foot',[(z,w,d,s*.184,y) for z,w,d,y in [(0,.112,.125,.055),(.012,.140,.158,.062),(.055,.150,.170,.068),(.105,.140,.155,.055),(.150,.112,.115,.020),(.170,.060,.060,.005)]],'paw',shape=.92,n=24)
        for k in (-1,0,1):oval('Paw | toe',(s*.184+.078*k,.196-.022*abs(k),.052),(.050,.050,.052),'paw',n=14)
    arms()
    part='Body'
    seat()
    jacket('Shirt | body','wool',.0,1.02,.006)
    for k in (-3,-2,2,3):tube('Shirt | seam',lambda t:torso(k*.30,.25+.62*t,.010),.0045,'rib',10,5,level=0)
    # One garment: it runs down the outside of each leg and arches between them.
    def low(a):return .292+.140*bell(sin(a)/.42)
    # Waist wraps all the way round. The bib rises at the front only.
    def cloth(a,z,lift=0.):return torso(a,max(-.02,(z-.444)/.52),.034+.13*max(0,.44-z)+lift)+V((0,0,min(0,(z-.4336))))
    def top(a):return .615+.078*smooth(np.float64((.78-abs(a))/.16))
    def wrap(j,i):
        a=atan2(sin(TAU*j/72),cos(TAU*j/72))
        return cloth(a,low(a)+(top(a)-low(a))*i/12)
    thick(surface('Overalls | bib and waist',[[wrap(-j,i) for j in range(72)] for i in range(13)],'twill',caps=False),.018)
    stitches('Overalls | bib seam',lambda t:cloth(.60*(1-2*t),.668,.006),15,.0046)
    for k in (-1,1):stitches('Overalls | pocket seam',lambda t:cloth(k*(.62+.50*t),.575-.115*sin(pi*.5*t)**1.4,.006),11,.0046)
    for k in (-1,1):stitches('Overalls | outer seam',lambda t:cloth(k*1.45,.31+.28*t,.006),12,.0046)
    leafy(lambda u,v:cloth(u/.37,.575+v,.010),.130,'leaf',2)
    for s in (-1,1):
        tube('Overalls | shoulder strap',curve([(s*.200,.325,.655),(s*.212,.318,.76),(s*.225,.275,.87),(s*.25,.02,.95),(s*.18,-.262,.85),(s*.12,-.318,.68),(s*.08,-.33,.54)]),(.014,.046),'twill',28,9)
        p=V((s*.208,.352,.705))
        oval('Button | rim',p,(.066,.020,.066),'gold',n=20)
        oval('Button | well',p+V((0,.013,0)),(.046,.012,.046),'button',n=18)
        tube('Button | raised edge',lambda t:p+V((.054*cos(TAU*t),.014,.054*sin(TAU*t))),.010,'gold',24,7,loop=True)
        for a in range(4):oval('Button | hole',p+V((.017*cos(pi*(a+.5)/2),.025,.017*sin(pi*(a+.5)/2))),(.008,.006,.008),'oak',n=6,level=0)
    kerchief(knot=False)
    # Soft cowl fold resting on the bib.
    for k,(low,w) in enumerate(((.835,.215),(.880,.255))):
        tube('Neckerchief | cowl',lambda t:V((w*(2*t-1),.225+.140*sin(pi*t)**.7,.955-(.955-low)*sin(pi*t))),lambda t:(.030+.022*rr(t),.030+.028*rr(t)),'crease' if k else 'scarf',22,10)
    part='Tail'
    path=curve([(.02,-.10,.44),(.16,-.36,.27),(.38,-.48,.32),(.50,-.52,.56),(.56,-.54,.84),(.70,-.56,1.03),(.90,-.58,1.05)])
    size=lambda t:(.085+.062*min(1,t*1.5))*sqrt(max(.004,1-t**9))
    rings=[.20,.29,.41,.50,.61,.70,.80,.88]
    def dye(i,j):
        t=(i+.5)/80
        return 'stripe' if sum(t>r for r in rings)%2 else 'fur'
    tube('Tail | striped',path,size,dye,80,22,normal=(1,0,0))
elif who=='bear':
    part='Head'
    for s in (-1,1):
        cup_ear(s,(.470,-.06,1.735),.190,.200,.55,'fur','ear')
    # Checked newsboy cap, tipped to one side, with a sprig on top.
    tip=Euler((-.13,-.12,0)).to_matrix();c=V((-.02,.045,1.722))
    def crown(a,t,lift=0.):
        r=mix([(0,.300),(.12,.365),(.34,.395),(.60,.345),(.82,.21),(1,.015)],t)+lift
        z=mix([(0,0),(.12,.018),(.34,.115),(.60,.215),(.82,.256),(1,.260)],t)+lift
        r*=1+.026*cos(8*a)*sin(pi*min(1,t*1.1))
        return c+tip@V((sin(a)*r,cos(a)*r*.95+.03*t,z))
    surface('Cap | crown',[[crown(-j*TAU/64,i/14) for j in range(64)] for i in range(15)],'cap')
    for j in range(12):tube('Cap | check',lambda t:crown(TAU*(j+.5)/12,.06+.86*t,.002),.0055,'check',12,5,level=0)
    for t in (.20,.42,.62,.80):tube('Cap | check',lambda u:crown(TAU*u,t,.002),.0055,'check',64,5,(0,0,1),level=0,loop=True)
    tube('Cap | band',lambda t:crown(TAU*t,0),(.024,.020),'fold',48,8,(0,0,1),loop=True)
    def peak(u,v,lift=0.):
        a=u*1.42
        r=.255+.205*v*max(0,cos(u*pi/2))**.8
        return c+tip@V((sin(a)*r,cos(a)*r*.98+.02,.040+lift-.050*v-.045*v*v-.085*u*u))
    thick(surface('Cap | peak',[[peak(j/12-1,i/6) for j in range(25)] for i in range(7)],'cap',False,False),.034)
    for k in range(-2,3):tube('Cap | peak check',lambda t:peak(k*.24,.12+.86*t*cos(k*.35),.005),.0055,'check',8,5,level=0)
    tube('Cap | peak check',lambda t:peak(1.6*t-.8,.62,.005),.0055,'check',20,5,level=0)
    stitches('Cap | peak seam',lambda t:peak(1.5*t-.75,.88,.005),16,.0038)
    top=c+tip@V((0,.03,.260))
    oval('Cap | crown button',top,(.036,.036,.020),'fold',n=12)
    for end,wide in ((V((.17,.05,.235)),.070),(V((-.20,.07,.165)),.074)):
        b=top+end
        tube('Leaf | blade',lambda t:top.lerp(b,t)+V((0,.03*sin(pi*t),.02*sin(pi*t))),lambda t:(.007+.004*rr(t),.004+wide*rr(t)**1.25),'leaf',14,10)
        tube('Leaf | rib',lambda t:top.lerp(b,.04+.86*t)+V((0,.044*sin(pi*t),.02*sin(pi*t))),.005,'vein',9,5)
    legs();arms()
    part='Body'
    seat()
    jacket('Shirt | body','wool',.0,1.02,.006)
    tube('Shirt | placket',lambda t:torso(0,.10+.82*t,.012),(.008,.040),'wool',14,8)
    for t in (.34,.55,.76):button(torso(0,t,.022),.034,'oak')
    # Open waistcoat: two fronts joined behind.
    def vest(a,t,lift=0.):return torso(a,t,.034+lift)
    def panel(j,i):
        k=i/12
        a=.42+.12*max(0,k-.62)/.38+(TAU-.84-.24*max(0,k-.62)/.38)*j/60
        return vest(a,.15+.09*bell((min(a,TAU-a)-.42)/.13)+(.75-.09*bell((min(a,TAU-a)-.42)/.13))*k)
    thick(surface('Waistcoat | wool',[[panel(60-j,i) for j in range(61)] for i in range(13)],'top',False,False),.022)
    for k in (-1,1):
        stitches('Waistcoat | front seam',lambda t:vest(k*.50,.26+.42*t,.006),10,.0042)
        stitches('Waistcoat | hem',lambda t:vest(k*(.66+.62*t),.190,.006),9,.0042)
        for t,r in ((.64,.044),(.44,.020),(.31,.020)):button(vest(k*.60,t,.012),r,'boot')
    ring('Belt | leather',.03,.040,(.040,.014),'strap')
    p=torso(-.10,.03,.056)
    tube('Belt | buckle',lambda t:p+V((.066*spow(cos(TAU*t),.42),.006,.060*spow(sin(TAU*t),.42))),.014,'brass',24,7,loop=True)
    tube('Belt | pin',lambda t:p+V((.05-.10*t,.016,0)),.007,'brass',5,6)
    for a in (-1.15,-.55,.42,1.05):
        q=torso(a,.03,.056);oval('Belt | loop',q,(.026,.018,.062),'tan',(0,0,-a),power=.55,n=12)
    # Plaited scarf with a side knot. The long end sweeps out behind.
    for k in range(3):
        tube('Scarf | plait',lambda t:V(((.325+.028*cos(TAU*(4*t+k/3)))*sin(TAU*t),(.262+.028*cos(TAU*(4*t+k/3)))*cos(TAU*t)+.018,.950+.034*sin(TAU*(4*t+k/3))-.022*cos(TAU*t))),(.050,.050),'scarf' if k else 'crease',84,9,(0,0,1),loop=True)
    oval('Scarf | knot',(-.135,.355,.910),(.095,.066,.100),'scarf',(.1,.25,.1),n=16)
    tube('Scarf | knot fold',lambda t:V((-.185+.095*t,.405+.022*sin(pi*t),.985-.13*t)),lambda t:.012+.012*rr(t),'crease',9,7)
    def trail(u,t,lift=0.):
        # u crosses the cloth, t runs from the neck to the fringe.
        a=V((.20,-.12,.985)).lerp(V((.80,-.42,.545)),t);b=V((.08,-.26,.90)).lerp(V((.27,-.50,.190)),t)
        return a.lerp(b,u)+V((.03*sin(pi*t),.030*sin(9*u+2*t)*t+lift*3.2,.050*sin(pi*t)))
    thick(surface('Scarf | long end',[[trail(j/18,i/14) for j in range(19)] for i in range(15)],'cloth',False,False),.024)
    for t in (.80,.86):tube('Scarf | woven band',lambda u:trail(.02+.96*u,t,.011),.0085,'gold',22,6)
    for j in range(13):
        q=trail((j+.5)/13,.99);d=(trail((j+.5)/13,1)-trail((j+.5)/13,.92)).normalized()
        tube('Scarf | fringe',lambda t:q+d*.085*t,lambda t:.020-.004*t,'cloth' if j%2 else 'crease',4,7)
    leafy(lambda u,v:trail(.34+u/.70,.58-v/.72,.013),.140,'gold',2)
    part='Tail'
    oval('Tail | bob',(0,-.345,.47),(.115,.105,.110),'fur',n=18)
else:
    part='Head'
    for s in (-1,1):
        cup_ear(s,(.335,-.02,1.88),.225,.315,.26,'fur','ear','tip',.72,.95)
        for i in range(3):
            tuft('Ear | inner tuft',[(s*(.25+.035*i),.07,1.70),(s*(.27+.055*i),.125,1.82+.02*i),(s*(.30+.06*i),.10,1.98-.04*i)],.046,'ear')
        for i in range(3):
            tuft('Ruff | cheek flick',[(s*.46,.10-.01*i,1.40-.055*i),(s*.60,.05,1.335-.055*i),(s*(.755-.05*i),.0,1.355-.070*i)],.092,'fur' if i<3 else 'pale')
    legs();arms(puff=.66)
    part='Body'
    seat()
    jacket('Pullover knit | body','wool',-.03,1.02,.018,.003)
    ring('Pullover knit | hem',-.03,.022,.022,'wool')
    for j in range(16):
        a=TAU*(j+.5)/16
        tube('Pullover knit | rib',lambda t:torso(a,-.02+.55*t,.020),.0045,'rib',5,4,level=0)
    loft('Pullover knit | collar',[(.93,.235,.185,0,.02),(.97,.262,.205,0,.02),(1.02,.25,.20,0,.02),(1.045,.20,.16,0,.02)],'wool',n=28)
    def cape(a,t,lift=0.):
        # Shoulder wrap, dipping to a soft point at the front and back.
        k=t**.72
        dip=.105*abs(cos(a))**2.2
        w=.245+.350*k+lift;d=.185+.235*k+lift
        return V((sin(a)*w,cos(a)*d+.030,1.005-.045*t-(.245+dip)*t**1.55+.008*cos(7*a)*t))
    thick(surface('Poncho | cloth',[[cape(j*TAU/64,i/12) for j in range(64)] for i in range(13)],'top',caps=False),.016)
    for t,color in ((.50,'trim'),(.93,'trim')):tube('Poncho | braid',lambda u:cape(TAU*u,t,.010),.009,color,64,6,(0,0,1),loop=True)
    def zig(u):
        k=(u*22)%1.
        return cape(TAU*u,.715+.13*(abs(2*k-1)-.5),.012)
    tube('Poncho | zigzag',zig,.0095,'fringe',176,5,(0,0,1),loop=True)
    for j in range(44):
        a=TAU*(j+.5)/44
        p=cape(a,1.0)
        tube('Poncho | fringe',lambda t:p+V((sin(a)*.012*t,cos(a)*.012*t,-.10*t)),lambda t:.012+.005*sin(pi*t),'fringe',3,5,level=0)
    path=cross_strap(1,.046,'strap',[(.34,.27,.53),(.25,.445,.66),(.02,.455,.79),(-.21,.325,.92),(-.29,.03,1.025),(-.19,-.275,.91),(.10,-.385,.74),(.32,-.29,.58)])
    p=path(.235)+V((0,.022,0))
    tube('Belt | buckle',lambda t:p+V((.072*spow(cos(TAU*t),.4),.004,.062*spow(sin(TAU*t),.4))),.013,'gold',22,7,loop=True)
    # Guitar slung across the back, neck over the right shoulder.
    slant=Euler((.06,.40,-.55)).to_matrix();c=V((.43,-.29,.66))
    def place(x,y,z):return c+slant@V((x,-y,z))
    def outline(a):
        # Upper bout, waist and wider lower bout.
        z=.255*cos(a)
        w=mix([(-.255,0),(-.235,.095),(-.17,.178),(-.09,.190),(.01,.132),(.05,.124),(.12,.150),(.19,.138),(.24,.075),(.255,0)],z)
        return w*(1 if sin(a)>0 else -1),z
    for name,rows,color in (('side',((-.055,1.),(-.058,1.015),(.058,1.015),(.055,1.)),'oak'),('back',((-.062,.02),(-.062,.98),(-.050,1.01)),'spruce'),('front',((.050,1.01),(.062,.98),(.062,.02)),'spruce')):
        surface('Guitar | '+name,[[place(outline(-TAU*j/40)[0]*k,y,outline(-TAU*j/40)[1]*k) for j in range(40)] for y,k in rows],color)
    for y in (-.066,):
        tube('Guitar | rose',lambda t:place(.052*cos(TAU*t),y,.03+.052*sin(TAU*t)),.008,'neck',22,6,loop=True)
        surface('Guitar | sound hole',[[place(.048*k*cos(TAU*j/20),y,.03+.048*k*sin(TAU*j/20)) for j in range(20)] for k in (.05,1.)],'welt',caps=False)
        tube('Guitar | bridge',lambda t:place(-.06+.12*t,y-.004,-.13),.013,'neck',6,6)
    tube('Guitar | neck',lambda t:place(0,-.066,.18+.54*t),(.026,.046),'neck',12,8)
    tube('Guitar | head',lambda t:place(0,-.060+.03*t,.71+.17*t),lambda t:(.028,.066+.014*t),'oak',5,8)
    for s in (-1,1):
        for z in (.755,.835):
            oval('Guitar | peg',place(s*.088,-.048,z),(.040,.020,.026),'gold',n=8)
    for i in range(4):
        x=-.021+.014*i
        tube('Guitar | string',lambda t:place(x,-.088,-.13+.92*t),.0028,'thread',4,4,level=0)
    # Its own piece, so Rowan can swing it round to play.
    for ob in groups['Body'].objects:
        if ob.name.startswith('Guitar'):ob['rig_part']='Guitar'
    part='Tail'
    path=curve([(0,-.17,.42),(.14,-.48,.30),(.36,-.74,.34),(.56,-.88,.56),(.64,-.92,.86)])
    tube('Brush | fox plume',path,lambda t:(.090+.185*sin(pi*min(1,.06+t*.86))**.9)*sqrt(max(.005,1-t**7)),lambda i,j:'pale' if i>30 else 'fur',46,26,normal=(1,0,0))
    lap('Brush | lock',path,lambda t:(.090+.185*sin(pi*min(1,.06+t*.86))**.9)*sqrt(max(.005,1-t**7)),.72,.14,'pale',26,.050)

# Pip's small upward tilt of the muzzle. The mouth targets expect it.
tilt=Euler((.049,0,-.049)).to_matrix()
for ob in groups['Head'].objects:
    c=V((0,0,.477))
    for v in ob.data.vertices:v.co=c+tilt@(v.co-c)
if FEATHERED:
    import json
    sc['pivots']=json.dumps(pivots)
    sc['bare_face']=.40
(root/'art/folk').mkdir(exist_ok=True)
(root/'game/models/folk').mkdir(parents=True,exist_ok=True)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(root/'art/folk'/(who.capitalize()+'.blend')),compress=True)
exec(compile((root/'art/pip_export.py').read_text(),'pip_export.py','exec'))
export_pip(root/'game/models/folk'/(who+'.glb'))
