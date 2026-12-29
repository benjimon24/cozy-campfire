"""Run blender -b -t 4 -P art/terrace.py from the project root. Local origin is the upper lip."""
import bpy, bmesh, math, random
from pathlib import Path
from mathutils import Vector
root=Path(__file__).resolve().parent.parent
rng=random.Random(45)
bpy.ops.wm.read_factory_settings(use_empty=True)
parts={}
colors={'Stone':['987865','b09983','ad8870','907b72','c7a181'],'Sod':['89ae44','9bbb4c','acc64d','739c39'],'Timber':['a66437','bc7a45','d19152','985c32'],'Twine':['edc68a'],'Petals':['fff6db','ffbd30','f2aebb']}
def part(name,p,size,edge=.04,tilt=0,index=None,axis=None):
    bm=bmesh.new()
    if name in ('Sod','Petals','Stone'):
        verts=bmesh.ops.create_icosphere(bm,subdivisions=2,radius=.5)['verts']
    else:
        verts=bmesh.ops.create_cube(bm,size=1)['verts']
    for v in verts:
        if name=="Stone":
            v.co=Vector([math.copysign(.5*abs(a*2)**.68,a)*b*rng.uniform(.95,1.05) for a,b in zip(v.co,size)])
        else:v.co=Vector([a*b for a,b in zip(v.co,size)])
    if axis:
        q=Vector((0,0,1)).rotation_difference(axis)
        for v in verts:v.co=q@v.co
    edges=list({e for v in verts for e in v.link_edges})
    if name not in ('Sod','Petals','Stone'):
        bmesh.ops.bevel(bm,geom=edges,offset=edge,segments=2,affect='EDGES')
    idx=rng.randrange(len(colors[name])) if index is None else index
    for v in bm.verts:
        x,y,z=v.co
        v.co=(p[0]+x*math.cos(tilt)-y*math.sin(tilt),-p[1]+x*math.sin(tilt)+y*math.cos(tilt),p[2]+z)
        for f in v.link_faces:
            f.material_index=idx
            f.smooth=name in ('Sod','Petals','Stone')
    temp=bpy.data.meshes.new("fragment")
    bm.to_mesh(temp)
    parts.setdefault(name,bmesh.new()).from_mesh(temp)
    bpy.data.meshes.remove(temp)
    bm.free()
def wall(x,z,dx,dz,n,top,bottom):
    for row in range(round((top-bottom)/.48)):
        h=top-.25-row*.48+rng.uniform(-.028,.028)
        a=0
        while a<n:
            b=min(n,a+rng.uniform(.74,1.38))
            if n-b<.55:b=n
            t=(a+b)*.5
            part('Stone',(x+t*dx,z+t*dz,h),(b-a+.12,.66,.63),.14,math.atan2(dz,dx)+rng.uniform(-.04,.04))
            a=b
    for i in range(round(n*3)):
        t=(i+.5)/3
        part('Sod',(x+dx*t,z+dz*t,top-.028),(.63,.76,rng.uniform(.25,.49)))
        for leaf in range(3):
            part('Sod',(x+dx*t+rng.uniform(-.18,.18),z+dz*t+.27,top-.16),(.14,.21,rng.uniform(.22,.44)),rng.uniform(-.4,.4))
        if rng.random()<.32:
            for j in range(5):
                part('Petals',(x+dx*t+.085*math.cos(j*1.257),z+dz*t+.085*math.sin(j*1.257),top+.136),(.126,.129,.082),index=0)
            part('Petals',(x+dx*t,z+dz*t,top+.17),(.108,.108,.078),index=1)
for a,b in [(-10,-6.5),(-3.5,3.5),(6.5,10)]:
    wall(a,-.11,1,0,b-a,1.5,0)
for s in [-1,1]:
    wall(s*9.93,-8,0,1,8,1.5,-1.)
    wall(s*9.93,0,0,1,8,0,-1.)
    wall(-10 if s<0 else -.9,7.92,1,0,6.9 if s<0 else 10.9,0,-1.)
wall(-10,-7.94,1,0,20,1.5,-1.)
# Flower clusters trail from the cap and gather at the foot of the bank.
for x in [-8.2,-3.,-2.35,1.42,2.15,2.77,7.7,8.6]:
    for j in range(12):
        sx=x+rng.uniform(-.45,.45)
        z=.31+rng.random()*.47
        h=rng.uniform(.16,.42)
        part('Sod',(sx,z,h*.43),(.49,.45,h+.16))
        col=rng.choice([0,0,2])
        for k in range(5):
            part('Petals',(sx+.078*math.cos(k*1.257),z+.078*math.sin(k*1.257),h+.065),(.114,.123,.093),index=col)
        part('Petals',(sx,z,h+.102),(.1,.1,.082),index=1)
def rail(x,start,step,count,base,rise):
    for i in range(count):
        z=start+i*step
        h=base+i*rise
        part('Timber',(x,z,h+.34),(.22,.23,.92),.052)
        part('Timber',(x,z,h+.8),(.26,.26,.067),.026,index=2)
        for j in range(2):part('Twine',(x,z,h+.58+.045*j),(.266,.266,.052),.018)
        if i==count-1:break
        for j in range(5):
            t=(j+.5)/5
            axis=Vector((0,-step,rise-.42*(1-2*t)))
            part('Twine',(x,z+t*step,h+.6+t*rise-.42*t*(1-t)),(.061,.061,axis.length/5+.035),.012,axis=axis)
for i in range(10):
    part('Timber',(-5,.2+.4*i,1.5-.15*i-.153),(3.12,.422,.18),.035,index=i%3)
    for x in [-6.22,-3.78]:part('Stone',(x,.2+.4*i,1.5-.15*i-.062),(.056,.056,.016),.006)
for i in range(12):part('Timber',(-2,8.16+i*.32,-.075),(2.55,.319,.185),.023)
for s in [-1,1]:
    rail(-2+s*1.19,8,.875,5,0,0)
    for c in [-5,5]:
        rail(c+s*1.48,0,1,5,1.5,-.375)
for name,bm in parts.items():
    mesh=bpy.data.meshes.new(name)
    for col in colors[name]:
        mat=bpy.data.materials.new(name+col)
        mat.diffuse_color=[(int(col[i:i+2],16)/255)**2.2 for i in (0,2,4)]+[1.]
        mesh.materials.append(mat)
    bm.normal_update()
    bm.to_mesh(mesh)
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
bpy.ops.wm.save_as_mainfile(filepath=str(root/'art/Terrace.blend'))
bpy.ops.export_scene.gltf(filepath=str(root/'game/terrain/trim.glb'),export_format='GLB')