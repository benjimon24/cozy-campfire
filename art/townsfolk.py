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
pivots={'Head':(0,0,.96),'Body':(0,0,0),'Tail':(0,-.17,.419)}
for s,side in [(-1,'L'),(1,'R')]:
    pivots['Paw'+side]=(s*.322,0,.793)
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
WIDE,JOWL,DEEP={'squirrel':(.545,.08,.46),'sheep':(.470,.05,.43),'dog':(.50,.07,.455),'fox':(.545,.13,.455)}[who]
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
    else:
        rust,orange,cream=tones('b9572b','d97038','f5d5b0')
        dye=blend(np.broadcast_to(rust,(*z.shape,3)).copy(),orange,lit)
        edge=1.295+.075*smooth((angle-.30)/.5)-.36*smooth((angle-1.15)/.5)
        dye=blend(dye,cream,smooth((edge-z+.035*fray)/.05))
    return dye
make_coat(face,paint,{'squirrel':5,'sheep':6,'dog':7,'fox':8}[who])
face_parts(front,'muzzle')
for s in (-1,1):
    eye=front(s*.183,1.424,-.005)
    oval('Eye | socket',eye,(.062,.026,.082),'iris',(0,-.046*s,-.32*s),16)
    oval('Eye | polished bead',eye+V((s*.003,.008,0)),(.059,.039,.077),'licorice',(0,-.046*s,-.32*s),20)
    oval('Eye | pin light',eye+V((.008,.044,.03)),(.008,.005,.009),'light',n=8)
    tube('Brow | curved felt',lambda t:front(s*(.15+.10*t),1.60+.024*sin(pi*t)-.03*t,.009),lambda t:.004+.009*rr(t),'brow',12,7)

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
            high=.31 if who=='fox' else .255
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
def button(at,r=.036,color='gold'):
    oval('Button | rim',at,(r,.014,r),'oak',n=14)
    oval('Button | face',V(at)+V((0,.011,0)),(r*.78,.010,r*.78),color,n=12)
def cross_strap(s,wide=.034,color='hide',pts=None):
    """Leather belt from one hip over the other shoulder."""
    pts=pts or [(.35,.20,.52),(.25,.34,.63),(.02,.355,.79),(-.20,.265,.955),(-.27,.02,1.04),(-.17,-.235,.93),(.10,-.305,.72),(.36,-.17,.54)]
    path=curve([(s*x,y,z) for x,y,z in pts],True)
    tube('Belt | leather',path,(wide,.013),color,56,8,(0,0,1),loop=True)
    return path

if who=='squirrel':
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
(root/'art/folk').mkdir(exist_ok=True)
(root/'game/models/folk').mkdir(parents=True,exist_ok=True)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(root/'art/folk'/(who.capitalize()+'.blend')),compress=True)
exec(compile((root/'art/pip_export.py').read_text(),'pip_export.py','exec'))
export_pip(root/'game/models/folk'/(who+'.glb'))
