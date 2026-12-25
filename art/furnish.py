import math
"""Cottage furnishings. Run Blender -b -P art/furnish.py"""
import bpy,bmesh,random
from mathutils import Vector, Euler
from math import sin,cos,pi
from pathlib import Path
bpy.ops.wm.read_factory_settings(use_empty=True)
root=Path(__file__).resolve().parents[1]
finish_id=1.
V=Vector
tau=2*pi
wood='a95b35';oak='df9454';dark='633527';milk='ffebbe';leaf='519568';jade='338477';red='cf5340';sun='ffbd41';pink='f49379';blue='466383';ink='382531'
def start(name):
 global bm,key,col
 key=name;bm=bmesh.new();col=bm.verts.layers.float_color.new('Dye')
def finish():
 # Keep the sill datum and attachment surface identical for saved rooms.
 # Compress the window above the apron to clear the lowest rafter.
 if key=="Window":
  for v in bm.verts:
   if v.co.z>-1.14:v.co.z=-1.14+(v.co.z+1.14)*.76
 if key=="Teacup":
  for v in bm.verts:v.co+=V((0,.22,-.86))
 mesh=bpy.data.meshes.new(key)
 bm.to_mesh(mesh);bm.free()
 mesh.color_attributes.active_color_index=0
 ob=bpy.data.objects.new(key,mesh);bpy.context.scene.collection.objects.link(ob)
def shape(p,size,c,ball=False,rot=(0,0,0),r=.035):
 temp=bmesh.new()
 soft=not ball and r>=.1 and key in ['Armchair','Sofa','Bench']
 flame=key=='Stove' and finish_id<.1 and p[2]<2
 stone=key=='Stove' and ball and size[0]>.69 and p[2]<2.5
 if stone:
  bmesh.ops.create_uvsphere(temp,u_segments=18,v_segments=12,radius=1.)
  for v in temp.verts:
   x,y,z=v.co
   s=.49+.033*sin(x*5+p[0]*14+y*3)*cos(y*3+z*6+p[2]*9)
   v.co=V([s*math.copysign(abs(t)**.69,t) for t in v.co])
 elif soft:
  bmesh.ops.create_uvsphere(temp,u_segments=32,v_segments=22,radius=1.)
  for v in temp.verts:
   v.co=V([.5*math.copysign(abs(t)**.48,t) if abs(t)>.00001 else 0 for t in v.co])
 elif ball:bmesh.ops.create_uvsphere(temp,u_segments=16,v_segments=10,radius=.5)
 else:bmesh.ops.create_cube(temp,size=1)
 for v in temp.verts:v.co=V(tuple(a*b for a,b in zip(v.co,size)))
 if flame:
  for v in temp.verts:
   h=v.co.z/size[2]+.5
   v.co.x=v.co.x*(1.68-1.5*h)+.14*h*h*sin(p[0]*4.+h*4.)
 if not ball and not soft and r:bmesh.ops.bevel(temp,geom=list(temp.edges),offset=min(r,min(size)*.42),segments=3,affect='EDGES')
 m=Euler(rot).to_matrix()
 color=[(int(c[i:i+2],16)/255)**2.2 for i in [0,2,4]]+[finish_id]
 verts={}
 for v in temp.verts:
  a=bm.verts.new(m@v.co+V(p));a[col]=color if not stone else color[:3]+[.936];verts[v]=a
 for f in temp.faces:
  face=bm.faces.new([verts[v] for v in f.verts]);face.smooth=ball or soft
 temp.free()
def box(x,y,h,w,d,z,c,r=.04,a=0):shape((x,y,h),(w,d,z),c,False,(0,0,a),r)
def egg(x,y,h,w,d,z,c,a=0):shape((x,y,h),(w,d,z),c,True,(0,0,a))
def rod(p,q,r,c):
 v=V(q)-V(p);shape((V(p)+V(q))/2,(r,r,v.length+r*.35),c,False,v.to_track_quat('Z','Y').to_euler(),r*.4)
def legs(x,y,h):
 for i in [-1,1]:
  for j in [-1,1]:rod((i*x,j*y,h),(i*(x+.05),j*(y+.05),.05),.145,dark)
def flower(x,y,h):
 egg(x,y,h+.23,.52,.52,.51,red)
 egg(x,y,h+.405,.56,.56,.13,oak)
 for i in range(8):
  a=i*tau/8
  rod((x,y,h+.41),(x+.32*cos(a),y+.32*sin(a),h+.86+.15*cos(3*a)),.045,leaf)
  egg(x+.24*cos(a),y+.24*sin(a),h+.68,.46,.16,.17,leaf if i%2 else '88b347',a)
  if i%2:egg(x+.32*cos(a),y+.32*sin(a),h+.86+.15*cos(3*a),.19,.19,.21,sun)
def shelf(y,h):
 for i in range(10):
  x=(i-4.5)*.163;z=.42+.15*sin(i*4)**2
  c=['a96240','516746','c9914c','538888','963a2d','916133','754730'][i%7]
  box(x,y,h+z/2,.152,.36,z,c,.014)
  box(x,y-.184,h+.11,.13,.018,.029,oak)
  box(x,y-.184,h+z-.067,.13,.018,.027,oak)
for name,w,c in [('Armchair',1.52,red)]:
 start(name);legs(w*.39,.43,.27)
 box(0,0,.4,w,1.31,.44,c,.17)
 box(0,.49,.94,w,.39,1.25,c,.19)
 for s in [-1,1]:
  box(s*(w/2-.15),-.04,.8,.34,1.31,.68,c,.16)
  box(s*(w-.61)*.25,-.14,.68,(w-.65)*.50,.88,.29,'82b699' if c==jade else pink,.12)
  for i in range(2):egg(s*w*(.11+.18*i),.29,1.24,.085,.06,.085,milk)
  if w>2:shape((s*.72,.02,1.06),(.61,.26,.59),sun if s==1 else milk,False,(-.22,s*.21,0),.13)
 finish()


start('Bed');legs(1.,1.3,.46)
box(0,0,.51,2.52,3.25,.26,wood)
box(0,1.53,1.,2.52,.22,1.74,oak,.1)
box(0,0,.81,2.46,3.14,.43,milk,.18)
for s in [-1,1]:box(s*.59,1.,1.15,1.06,.74,.33,milk,.16)
box(0,-.52,1.,2.52,2.26,.34,jade,.16)
for j in range(4):
 for i in range(5):box(.46*(i-2),-1.32+j*.5,1.17,.45,.49,.04,[red,milk,oak,jade][(i+3*j)%4])
box(0,.45,1.19,2.52,.33,.19,milk,.09);finish()
start('Cupboard');legs(.82,.34,.4)
box(0,0,.8,2.12,.93,1.26,jade)
box(0,0,1.48,2.27,1.08,.15,oak)
for s in [-1,1]:
 box(s*.505,-.48,.8,.96,.08,1.09,'75ab8f')
 egg(s*.21,-.57,.9,.126,.126,.126,sun)
flower(-.58,0,1.55)
for j in range(4):egg(.53,0,1.59+j*.073,.65,.65,.09,milk)
finish()
start('Dining');legs(.93,.5,1.)
for i in range(5):box(0,(i-2)*.318,1.,2.51,.312,.18,oak)
for i in [-1,1]:
 egg(.78*i,0,1.11,.72,.72,.07,milk)
 for j in range(3):egg(.78*i+.14*cos(j*2),.14*sin(j*2),1.24,.28,.28,.28,[red,sun,leaf][j])
flower(0,0,1.085);finish()
for name,c in [('FernRug',jade)]:
 start(name)
 for i,color in enumerate([dark,c,milk,c,oak,c]):egg(0,0,.014+i*.007,4.85-i*.30,3.74-i*.30,.036,color)
 for i in range(24):
  a=i*tau/24;egg(1.96*cos(a),1.406*sin(a),.067,.18,.079,.018,milk,a)
 for i in range(8):
  a=i*tau/8;egg(.44*cos(a),.44*sin(a),.08,.72,.27,.013,milk,a)
 egg(0,0,.09,.44,.44,.03,sun);finish()
start('Painting')
box(0,0,0,1.91,.16,1.38,dark)
for s in [-1,1]:
 box(0,-.13,s*.621,1.984,.224,.139,wood,.062)
 box(.907*s,-.138,0,.171,.213,1.326,wood,.072)
 for j in range(5):egg(s*(.3+j*.103),-.143,.336+.04*sin(j),.175,.079,.095,milk)
for j in range(20):
 x=(j-9.5)*.079
 egg(x,-.251,-.167+.092*sin(j*.69),.167,.08,.171,'6c8e42' if j%2 else '92a848')
box(0,-.09,0,1.66,.04,1.12,'88caca')
egg(.54,-.13,.28,.29,.05,.29,sun)
for j in range(19):
 x=.08*(j-9)
 egg(x,-.283,-.384+.044*sin(j),.082,.033,.066,'f4c153' if j%2 else milk)
for i in range(3):egg((i-1)*.39,-.16-.033*i,-.276,.85,.08,.52+.19*(i%2),[leaf,jade,'86af48'][i])
shape((-.141,-.346,-.026),(.29,.059,.566),'f7e1b5',False,(0,-.06,0),.025)
egg(-.124,-.38,.232,.34,.06,.215,'a44926')
for j in range(4):
 a=j*pi/2+.58
 rod((-.124,-.43,.19),(-.124+.391*cos(a),-.43,.19+.391*sin(a)),.059,'7c4b31')
egg(-.124,-.477,.19,.106,.05,.106,sun)
finish()
start('WallShelf');box(0,-.19,-.36,2,.46,.14,oak);shelf(-.21,-.28);finish()
start('Clock')
for r,y,c in [(1.13,0,wood),(.95,-.085,milk)]:egg(0,y,0,r,.16,r,c)
for i in range(12):egg(.38*cos(tau*i/12),-.17,.38*sin(tau*i/12),.062,.05,.062,dark)
for x,z in [(.18,.21),(-.23,.08)]:rod((0,-.2,0),(x,-.2,z),.044,dark)
finish()
start('Pendant')
rod((0,0,0),(0,0,-.63),.066,dark)
finish_id=.12
egg(0,0,-.81,.632,.632,.493,'ffcc72')
finish_id=1.
for j in range(10):
 a=j*tau/10
 shape((.312*cos(a),.312*sin(a),-.69),(.55,.316,.113),'dda45b' if j%2 else 'eab669',True,(0,.818,a))
 egg(.493*cos(a),.493*sin(a),-.878,.122,.122,.106,'874620')
egg(0,0,-.48,.36,.36,.23,wood);finish()

# Hearth lounge collection. Dye alpha selects a finish.
random.seed(27)
def timber(c):
 global finish_id
 finish_id=c
def tube(points,r,c,n=8):
 last=None
 rgb=[(int(c[i:i+2],16)/255)**2.2 for i in [0,2,4]]+[finish_id]
 for j,p in enumerate(points):
  v=(V(points[min(j+1,len(points)-1)])-V(points[max(j-1,0)])).normalized()
  u=v.cross(V((0,0,1)) if abs(v.z)<.93 else V((0,1,0))).normalized()
  w=v.cross(u)
  ring=[]
  for i in range(n):
   a=i*tau/n
   q=bm.verts.new(V(p)+r*(u*cos(a)+w*sin(a)));q[col]=rgb;ring.append(q)
  if last:
   for i in range(n):bm.faces.new((last[i-1],last[i],ring[i],ring[i-1])).smooth=True
  last=ring
def arch(x,y,h,r,d,c,begin=0,end=pi):
 # Sweep a rounded rectangle continuously around the arch.
 last=None
 dye=[(int(c[i:i+2],16)/255)**2.2 for i in [0,2,4]]+[1.]
 def edge(t):return math.copysign(abs(t)**.425,t) if abs(t)>1e-6 else 0.
 for j in range(49):
  a=begin+(end-begin)*j/48
  row=[]
  for k in range(20):
   q=tau*k/20
   radius=r+.5*d*edge(cos(q))+.006*sin(a*7.)
   v=bm.verts.new((x+radius*cos(a),y+.5*d*edge(sin(q)),h+radius*sin(a)))
   v[col]=dye
   row.append(v)
  if last:
   for k in range(20):bm.faces.new((last[k-1],last[k],row[k],row[k-1])).smooth=True
  last=row
 for k in [-1,0,1]:
  path=[]
  for j in range(61):
   a=begin+(end-begin)*j/60
   radius=r+d*(.207*k+.046*sin(a*7.+k))
   path.append((x+radius*cos(a),y-d*.488,h+radius*sin(a)))
  tube(path,d*.015,'8d4f2a',5)
def daisy(x,y,h,r):
 for i in range(9):
  a=i*tau/9
  shape((x+r*.6*cos(a),y,h+r*.6*sin(a)),(r,.46*r,.45*r),milk,True,(0,-a,0))
 egg(x,y-r*.23,h,r*.78,r*.42,r*.78,sun)
def vase(x,y,h,k=1):
 timber(.65)
 egg(x,y,h+.21*k,.48*k,.46*k,.49*k,'ffedce')
 egg(x,y,h+.44*k,.33*k,.33*k,.095*k,oak)
 for j in range(5):
  a=j*2.41
  end=V((x+.42*k*cos(a),y+.27*k*sin(a),h+k*(1.234+.135*cos(j*4))))
  rod((x,y,h+.4*k),end,.022*k,'48623e')
  for i in range(7):
   point=end+V((.045*k*sin(i*2),.039*k*cos(i*2),-.044*k*i))
   egg(*point,.109*k,.094*k,.113*k,['9261b8','bb8acc','694da2'][i%3])
 for s in [-1,1]:shape((x+.077*k*s,y-.22*k,h+.224*k),(.083*k,.044*k,.153*k),'64833c',True,(0,s*.64,0))
 for i in range(7):
  a=i*tau/7; X=x+.28*k*sin(a);Y=y+.19*k*cos(a);H=h+k*(.99+.16*cos(a*3))
  rod((x,y,h+.4*k),(X,Y,H),.024*k,'668042')
  egg(X,Y,H-.17*k,.31*k,.13*k,.14*k,'80a746',a)
  daisy(X,Y,H,.132*k)
 timber(1.)
def shoot(base,tip,width,c):
 # Folded, pointed leaf blades with a raised midrib.
 root=V(base);delta=V(tip)-root
 across=V((delta.z,0,-delta.x)).normalized()
 dye=[(int(c[i:i+2],16)/255)**2.2 for i in [0,2,4]]+[.57]
 last=None;mid=[]
 for j in range(9):
  t=j/8;row=[]
  center=root+t*delta+V((.017*sin(t*pi),-.086*sin(t*pi),.036*sin(t*pi)))
  mid.append(center-V((0,.009,0)))
  for k in range(-2,3):
   frac=k*.5
   pos=center+across*frac*width*(.008+sin(t*pi)**.72)*(1.26-.56*t)+V((0,frac**2*.065*sin(t*pi),0))
   q=bm.verts.new(pos);q[col]=dye;row.append(q)
  if last:
   for i in range(4):
    face=bm.faces.new([last[i],last[i+1],row[i+1],row[i]])
    if face.normal.y>0:face.normal_flip()
    face.smooth=True
  last=row
 tube(mid[:-1],.006,'a6b758',5)
def trail(x,y,z,length,phase):
 p=[]
 for i in range(19):
  t=i/18
  p.append((x+.115*sin(t*6+phase),y-.19*t+.041*cos(t*7+phase),z-length*t))
 tube(p,.018,'617239')
 for j in range(1,18,2):
  s=(-1)**(j//2);a=V(p[j])
  f=1.-.019*j
  shoot(a,a+V((s*(.21+.115*sin(j*3+phase)),-.115,-.33+.13*cos(j+phase)))*f,.164*f,['829544','607535','a4b443','697d36','a1aa43'][j%5])
start('Planter')
egg(0,0,.326,.694,.694,.684,'a65736')
egg(0,0,.539,.747,.747,.152,'cf8251')
egg(0,0,.599,.616,.616,.059,dark)
for j in range(12):
 a=j*tau/12
 x=.424*cos(a);y=.406*sin(a);z=.824+.135*cos(a*3)
 shoot((0,0,.61),(x,y,z),.138,['718737','90ab45','506b36'][j%3])
 if j%2:
  rod((0,0,.569),(.75*x,.75*y,z+.279),.024,'769645')
  daisy(.75*x,.75*y,z+.279,.137)
finish()
start('Vines')
for j in range(3):
 a=j*tau/3
 tube([(0,0,0),(.34*cos(a),.34*sin(a),-.57),(0,0,-.98)],.025,'ca9557')
egg(0,0,-.724,.734,.734,.59,'bd714c')
egg(0,0,-.56,.797,.797,.144,'e2a769')
for i in range(12):
 a=i*tau/12
 shoot((0,0,-.54),(.62*cos(a),.45*sin(a),-.42+.28*sin(5*a)),.193,['75843a','8d9d36','adbc48'][i%3])
for i in range(4):trail(-.355+i*.237,-.27,-.515,[.86,1.58,1.01,1.28][i],i*2.)
finish()
start('Bookcase')
box(0,.26,1.22,2,.13,2.41,'6e4028')
for s in [-1,1]:box(.951*s,0,1.24,.14,.63,2.48,'915334')
for i in range(4):
 box(0,0,.18+i*.74,2.12,.7,.13,'b27342',.058)
 if i==1:shelf(0,.25+i*.74)
for j in range(2):
 x=.423*(-1 if j else 1)
 box(x,0,.522,.798,.566,.513,'aa683a',.075)
 for t in range(5):box(x,-.29,.341+.09*t,.784,.082,.05,'d89248',.025)
 for t in range(8):box(x-.356+t*.101,-.32,.52,.032,.039,.428,'c88042',.012)
 box(x,-.353,.567,.24,.031,.082,dark,.016)
for j in range(5):
 box(.142+j*.16,-.02,1.981,.149,.373,.48+.096*cos(j*3),[dark,'9f5d39','626a3d','a87044','5b493d'][j])
 box(.142+j*.16,-.218,1.864,.13,.041,.031,oak)
for j in range(3):
 box(-.44,-.01,1.803+j*.135,.732,.422,.128,[wood,'586842','b4783c'][j],.021,j*.057)
trail(.769,-.368,2.468,.63,1.)
finish()
start('ReadingLamp')
for h in [.062,.686]:box(0,0,h,.522,.48,.117,'633c29',.052)
timber(.12)
box(0,0,.364,.402,.38,.52,'ffd178',.075)
timber(1.)
for s in [-1,1]:
 for t in [-1,1]:rod((s*.221,t*.189,.1),(s*.204,t*.181,.69),.042,ink)
 rod((s*.193,-.216,.129),(-s*.193,-.216,.637),.041,'74482c')
egg(0,0,.766,.486,.416,.163,wood)
tube([(.144*cos(i*pi/16),0,.842+.157*sin(i*pi/16)) for i in range(17)],.026,dark)
finish()
start('Sofa')
for s in [-1,1]:
 for t in [-1,1]:egg(1.28*s,.54*t,.15,.34,.31,.29,wood)
timber(.35)
moss='76753c'
box(0,0,.43,3.28,1.63,.61,moss,.26)
for s in [-1,1]:
 shape((s*.74,.53,1.16),(1.57,.68,1.64),moss,False,(-.16,0,0),.32)
 box(s*.648,-.21,.81,1.32,1.22,.48,'888345',.218)
 box(s*1.51,-.055,.936,.54,1.64,.98,moss,.265)
 egg(s*1.51,-.15,1.26,.57,1.54,.48,'817a37')
 shape((s*.705,-.163,1.409),(.93,.48,.866),'fff1cf' if s>0 else 'df8761',False,(-.31,s*.24,s*.13),.19)
daisy(.705,-.419,1.486,.311)
tube([(.705,-.429,1.34),(.707,-.443,1.21),(.692,-.451,1.115)],.015,'527235')
for s in [-1,1]:shape((.706+s*.079,-.444,1.197),(.176,.034,.083),'648243',True,(0,-s*.424,0))
for s in [-1,1]:
 for j in range(4):
  a=(j-1.5)*.183
  rod((s*.705+a-.033,-.364,1.098),(s*.705+a+.033,-.364,1.098),.012,'cf965e')
# Raised piping, running stitches and soft button dimples.
for s in [-1,1]:
 for j in range(18):
  x=.648*s+(j-8.5)*.061
  rod((x-.018,-.809,.828),(x+.018,-.809,.828),.014,'e1ca80')
 for h in [.69,.919]:
  tube([(s*.648+.612*math.copysign(abs(cos(t))**.53,cos(t)),-.21+.578*math.copysign(abs(sin(t))**.53,sin(t)),h) for t in [i*tau/64 for i in range(65)]],.015,'a7ac60')
 for j in [-1,1]:
  egg(.74*s+j*.29,.148,1.66,.093,.093,.093,'575f30')
# Cabled wool wraps over the arm and drops into individually twisted fringe.
for j in range(9):
 y0=-.74+j*.136
 for k in range(2):
  strand=[]
  for i in range(65):
   u=i/64
   a=13*pi*u+k*pi+.48*j
   t=min(1,u/.51)
   x=-.89-1.04*sin(1.56*t)-.068*sin(1.23*j)*u+.059*sin(u*8.+j*.5)
   h=1.184+.438*sin(t*pi*.92)-max(u-.51,0.)*1.62
   y=y0-.203*sin(u*2.41)*max(0.,1.-j*.18)+.019*sin(u*10+j*.6)+.041*cos(a)
   strand.append((x-.031*t*sin(a),y,h+.033*sin(a)+.03*cos(j*1.3)))
  tube(strand,.056,'ffc24d' if k else 'e69828',9)
 for k in range(4):
  tube([(strand[-1][0]-.014*i+.008*sin(i+k),strand[-1][1]+.021*(k-1.5),strand[-1][2]-i*.046) for i in range(7)],.014,'ffbf44',5)
# Contrasting stitch marks around the rolled arm
for i in range(26):
 a=i*tau/26
 x=-1.51+.244*cos(a);z=1.02+.319*sin(a)
 rod((x,-.872,z),(x-.031*sin(a),-.872,z+.038*cos(a)),.014,'c2b76a')
finish()
timber(1.)
start('TeaTable')
for i in range(4):
 a=tau*(i+.5)/4
 rod((.71*cos(a),.49*sin(a),.7),(.89*cos(a),.61*sin(a),.08),.27,wood)
# Continuous softly carved edge on one oval slab.
last=None
for radius,height in [(.02,.627),(.95,.627),(.998,.676),(1.,.792),(.977,.854),(.931,.882),(.64,.886),(.29,.886),(.005,.886)]:
 row=[]
 for i in range(72):
  a=i*tau/72
  r=radius*(1.+.011*sin(5*a)+.007*cos(9*a))
  v=bm.verts.new((1.26*r*cos(a),.896*r*sin(a),height+.007*r*cos(4*a)))
  v[col]=[.52,.206,.082,1.]
  row.append(v)
 if last:
  for j in range(72):bm.faces.new((last[j-1],last[j],row[j],row[j-1])).smooth=True
 last=row
bm.faces.new(row)
for i in range(4):
 a=tau*(i+.5)/4
 for h in [.27,.325]:tube([(.83*cos(a)+.176*cos(t),.566*sin(a)+.176*sin(t),h) for t in [j*tau/24 for j in range(25)]],.022,'74412c')
finish()
start('Teacup')
for x in [0]:
 timber(.35);egg(x,-.22,.904,.56,.56,.066,'945033')
 for j in range(3):tube([((.271-j*.031)*cos(t),-.22+(.271-j*.031)*sin(t),.922+.009*cos(27*t)) for t in [i*tau/81 for i in range(82)]],.016,'cd935f',6)
 # Turn a hollow cup with a rolled lip and a recessed pool of tea.
 timber(.65)
 last=None
 for r,h in [(.012,.938),(.123,.938),(.142,.949),(.148,.98),(.186,1.013),(.204,1.09),(.21,1.256),(.207,1.269),(.194,1.276),(.18,1.268),(.173,1.231),(.163,1.085),(.109,1.012),(.01,1.006)]:
  ring=[]
  for i in range(36):
   t=i*tau/36
   v=bm.verts.new((r*cos(t),-.22+r*sin(t),h+.002*cos(3*t)))
   v[col]=[.971,.824,.633,.65]
   ring.append(v)
  if last:
   for i in range(36):bm.faces.new((last[i-1],last[i],ring[i],ring[i-1])).smooth=True
  last=ring
 egg(0,-.22,1.221,.351,.351,.019,'672f15')
 tube([(-.185-.129*sin(i*pi/24),-.22,1.115+.105*cos(i*pi/24)) for i in range(25)],.032,milk)
 for j in [-1,0,1]:
  shape((.063*j,-.425,1.107+.047*(j==0)),(.057,.016,.104),'627739',True,(0,j*.91,0))
finish()
timber(1.)
start('Daisies')
vase(0,0,0,.84)
finish()
start('Journal')
box(0,0,.079,.542,.379,.095,'dbc58d',.016,-.25)
for h in [.021,.137]:box(0,0,h,.571,.414,.037,'415d43',.016,-.25)
box(-.259,.066,.078,.068,.419,.144,'38533a',.024,-.25)
timber(.76)
for j in [-1,0,1]:shape((j*.062,0,.159),(.056,.106,.013),oak,True,(0,0,-.25-j*.73))
timber(1.)
finish()
start('SunRug')
timber(.35)
egg(0,0,.034,5.48,4.21,.099,'ae583a')
for j in range(14):
 r=2.639-j*.189
 count=max(6,round(17*r))
 for k in range(3):
  yarn=[]
  for i in range(count*10+1):
   a=tau*i/(count*10);twist=count*a+k*tau/3
   R=r+.056*cos(twist)
   yarn.append((R*cos(a),R*.777*sin(a),.089+.034*sin(twist*2)))
  tube(yarn,.049,['984a34','b46148','ce7556','f2d4b0','f6d9b8','e8b58f','b75e45','b76245','bc674a','cc7955','a75335','b56b4e','c47552','b56347'][j],7)
finish()
timber(1.)
start('Stove')
box(0,.19,1.18,3.22,.84,2.34,'654335',.13)
box(0,-.24,.995,1.98,.12,1.66,'301d1a',.06)
for row in range(5):
 for j in range(5):
  box((j-2)*.519+.19*(row%2),-.31,.48+.279*row,.507,.09,.265,['784334','573022','6b3827'][(row+j)%3],.032)
for s in [-1,1]:
 for i in range(4):
  egg(s*(1.297+.055*sin(i*6)),0,.325+.516*i,.89,1.14,.723,['88716a','947967','786762','ad9484'][i],i)
for j in range(9):
 a=(j+.5)*pi/9
 shape((1.23*cos(a),-.29,1.128+.956*sin(a)),(.74,.932,.559),['af8880','886e62','938178'][j%3],True,(0,-a,0))
for i in range(6):box((i-2.5)*.61,-.28,.161,.609,1.39,.309,'af8d75',.116)
for j in range(3):rod((-.77,-.67,.39+.089*j),(.73,-.81,.51-.061*j),.171,'553125')
for s in [-1,1]:
 rod((s*.76,-.86,.36),(s*.76,-.86,.76),.081,ink)
 egg(s*.76,-.86,.79,.138,.138,.138,dark)
rod((-.76,-.86,.51),(.76,-.86,.51),.081,ink)
timber(.045)
for j in range(9):
 x=(j-4)*.115
 egg(x,-.595,.92+.103*cos(j*2),.247,.194,.37+(.962-.135*abs(j-4))*cos(j*4.6)**2,'ed410a' if j%2 else 'ff810d')
for j in range(5):
 egg((j-2)*.131,-.749,.828,.163,.119,.279+.294*cos(j*5)**2,'ffdb63')
timber(1.)
# End-grain and charred faces on the split logs.
for j in range(4):
 a=(j-1.5)*.32
 x=.68*cos(a);y=.233*sin(a);side=(-1)**j
 P=(-x,-.824+y,.526+.079*j)
 Q=(x,-.824-y,.528+.079*j+.155*side)
 rod(P,Q,.195,'492822' if j%2 else '71382a')
 for point in [P,Q]:
  egg(*point,.167,.208,.185,'9e5331')
  egg(point[0],point[1]-.083,point[2],.115,.061,.117,'dc8851')
for s in [-1,1]:
 rod((s*.786,-1.04,.35),(s*.786,-1.04,.897),.086,ink)
 egg(s*.786,-1.04,.906,.152,.152,.152,dark)
rod((-.786,-1.04,.492),(.786,-1.04,.492),.085,ink)
trail(1.46,-.755,2.72,1.28,1.)
trail(1.73,-.74,2.73,.57,2.)
box(0,-.06,2.512,3.88,1.31,.42,'9b5a36',.115)
for i in range(6):
 tube([(-1.81+.12*j,-.718,2.385+i*.048+.017*sin(j*.89+i)+.021*sin(.43*j)) for j in range(31)],.005,'753c27',5)
for s in [-1,1]:
 for r in [.042,.084]:
  tube([(s*1.194+r*1.96*cos(t),-.72,2.54+r*.83*sin(t)) for t in [i*tau/24 for i in range(25)]],.01,'763920',6)
egg(0,-.717,2.53,.62,.15,.62,wood)
tube([(.278*cos(j*tau/48),-.759,2.53+.278*sin(j*tau/48)) for j in range(49)],.027,oak,7)
for j in [-1,0,1]:shape((j*.11,-.804,2.53+.073*(j==0)),(.128,.066,.23),milk,True,(0,j*.87,0))
finish()
start('Candles')
for i in range(2):
 x=-.207+i*.414
 timber(.76)
 egg(x,0,.04,.36,.36,.081,oak)
 rod((x,0,.04),(x,0,.40-i*.162),.092,'b48041')
 egg(x,0,.12,.189,.189,.16,'bf8637')
 egg(x,0,.371-i*.162,.29,.29,.102,'dfa14b')
 timber(1.)
 box(x,0,.55-i*.162,.177,.177,.42,milk,.081)
 timber(.12);egg(x,0,.85-i*.162,.111,.107,.21,sun);timber(1.)
finish()
start('Window');timber(.82)
box(0,.03,-.28,2.69,.13,1.95,'a7dced')
egg(0,.03,.68,2.69,.14,2.66,'bce9ff')
egg(.61,-.065,1.32,.64,.034,.64,'ffdf86')
for j in range(4):
 egg(-.91+j*.56,-.068-j*.011,-.57,.914,.06,1.13+.785*sin(j*2)**2,['8bb788','a7cd74','77a05b','bac960'][j])
timber(1.)
for s in [-1,1]:
 box(s*1.34,-.135,-.29,.26,.44,2.025,wood,.091)
arch(0,-.135,.679,1.34,.296,wood)
box(0,-.19,.37,.158,.23,3.29,wood)
box(0,-.19,.47,2.74,.23,.163,wood)
for s in [-1,1]:
 box(s*1.459,-.114,-.311,.153,.344,1.951,oak,.049)
 box(s*1.347,-.142,.67,.419,.517,.158,'9b5d31',.041)
arch(0,-.104,.68,1.507,.139,oak)
box(0,-.24,-1.26,3.264,.746,.235,'c0824c',.09)
finish()
start('Frame')
for s in [-1,1]:
 box(s*2.905,0,2.42,.367,.487,4.84,'95582e',.086)
 arch(s*1.59,0,3.34,1.25,.371,'a76635',0 if s>0 else pi/2,pi/2 if s>0 else pi)
 egg(s*2.825,-.195,4.582,.518,.24,.512,oak)
 egg(s*2.825,-.306,4.582,.31,.06,.31,wood)
for s in [-1,1]:
 for r in [.07,.123,.174]:
  tube([(s*2.825+r*cos(t),-.333,4.582+r*.93*sin(t)) for t in [i*tau/30 for i in range(31)]],.009,dark,5)
 for j in range(4):
  tube([(s*2.905+(j-1.5)*.068+.015*sin(i*.66+j),-.248,1.04+i*.103) for i in range(33)],.006,'774020',5)
box(0,0,4.619,6,.474,.364,'935129',.103)
for j in range(4):box(0,0,.138+j*.217,6,.33,.207,['a86841','b57446'][j%2])
box(0,0,.98,6,.404,.135,oak)
finish()
start('Bench')
box(0,0,.476,3.4,1.16,.941,wood,.119)
for s in [-1,1]:
 box(.814*s,-.567,.473,1.51,.154,.608,oak,.063)
 timber(.76)
 egg(.814*s,-.668,.48,.32,.133,.162,'5e381e')
 egg(.814*s,-.71,.51,.289,.161,.127,'d69b4b')
 timber(1.)
 for j in [-1,1]:
  box(.814*s,-.65,.48+j*.234,1.35,.044,.047,wood,.019)
  box(.814*s+j*.66,-.65,.48,.045,.044,.482,wood,.018)
timber(.35)
box(0,0,1.032,3.45,1.28,.352,milk,.163)
for j in [-1,1]:shape((j*.979,.155,1.526),(.874,.49,.816),['cb674d','c36a4b'][j],False,(-.29,j*.23,0),.205)
egg(.043,.05,1.561,.925,.498,.829,'788046')
for j in range(12):
 a=tau*j/12
 tube([(.043+.431*sin(t)*cos(a),.05-.25*cos(t),1.561+.394*sin(t)*sin(a)) for t in [i*pi/28 for i in range(15)]],.009,'606630',5)
egg(.043,-.212,1.561,.126,.058,.126,'525a31')
finish()
timber(1.)
start('LogBasket')
timber(1.)
egg(0,0,.365,1.12,.942,.748,'77402b')
for j in range(20):
 a=tau*j/20
 rod((.466*cos(a),.39*sin(a),.09),(.603*cos(a),.507*sin(a),.737),.052,'ce8b4f')
for j in range(11):
 r=.49+j*.012
 tube([((r+.024*sin(10*t+j*pi))*cos(t),(r+.024*sin(10*t+j*pi))*.84*sin(t),.087+j*.064) for t in [i*tau/100 for i in range(101)]],.038,['b76a32','de9b57','cb8141'][j%3],6)
for s in [-1,1]:
 tube([(s*.584,.197*cos(t),.717+.203*sin(t)) for t in [i*pi/20 for i in range(21)]],.054,oak)
for i in range(8):
 a=tau*i/8
 p=V((.139*cos(a),.109*sin(a),.46));q=V((.414*cos(a),.301*sin(a),1.154+.149*cos(a*3)))
 rod(p,q,.231,['804127','a05432','71402a'][i%3])
 rod(q,q+(q-p).normalized()*.015,.207,'f1b573')
finish()
start('FireTools');timber(.76)
egg(0,0,.076,.752,.53,.151,ink)
rod((0,0,.12),(0,0,1.488),.068,dark)
rod((-.35,0,1.289),(.35,0,1.289),.067,oak)
for i in range(3):
 x=(i-1)*.246
 tube([(x+.094*cos(t),-.068,1.346+.131*sin(t)) for t in [j*tau/24 for j in range(25)]],.031,oak)
 rod((x,-.072,.37),(x,-.072,1.22),.057,ink)
 rod((x,-.072,1.016),(x,-.072,1.22),.073,oak)
box(-.246,-.085,.322,.216,.086,.367,dark,.036)
box(-.246,-.158,.156,.226,.207,.067,ink)
for j in range(7):rod((.246,-.082,.48),(.246+(j-3)*.035,-.082,.161),.043,wood)
finish()
start('CottageDoor');timber(1.)
# Arched oak door, boards individually cut to the radius.
box(0,.08,1.07,2.23,.24,2.14,dark)
egg(0,.08,2.12,2.24,.26,2.24,dark)
for j in range(9):
 x=(j-4)*.212
 h=2.05+math.sqrt(.98**2-x*x)
 box(x,-.085,h*.5,.207,.18,h,['9b5630','b56b39','a56034'][j%3],.025)
for s in [-1,1]:
 box(s*1.061,-.087,1.06,.265,.39,2.12,'754126',.055)
 box(s*1.061,-.08,.18,.35,.45,.36,oak)
arch(0,-.086,2.096,1.061,.28,'824729')
for h in [.49,1.84]:
 box(-.68,-.223,h,.83,.088,.138,ink,.036)
 for x in [-.91,-.64,-.41]:egg(x,-.278,h,.058,.04,.061,oak)
egg(.671,-.215,1.133,.24,.116,.431,dark)
egg(.671,-.339,1.154,.248,.248,.248,'e7a43e')
egg(0,-.19,2.38,.89,.129,.89,dark)
egg(0,-.251,2.38,.762,.066,.762,'94b6a2')
for j in [-1,0,1]:shape((j*.147,-.31,2.385+.103*(j==0)),(.181,.065,.31),milk,True,(0,j*.939,0))
timber(.35)
for j in range(8):box(0,-.42-.105*j,.051,1.97,.124,.092,['8b482f','e3bd83','b5754e','b5754e'][j%4],.041)
finish()
bpy.ops.export_scene.gltf(filepath=str(root/'game/models/furnishings.glb'),export_format='GLB',export_vertex_color='ACTIVE')



