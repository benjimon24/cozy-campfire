"""Combed felt coat painted onto a villager's head. paint() returns sRGB dyes 0-255."""
import numpy as np

def smooth(x):
    x=np.clip(x,0,1)
    return x*x*(3-2*x)
def gauss(x):return np.exp(-x*x)
def blend(a,b,t):return a+(np.asarray(b,np.float32)-a)*t[...,None]

def make_coat(ob,paint,seed):
    mesh=ob.data
    uv=mesh.uv_layers.new(name='CoatMap')
    for poly in mesh.polygons:
        if len(poly.vertices)>4:
            v=.998 if mesh.vertices[poly.vertices[0]].co.z>.45 else .002
            for i in poly.loop_indices:uv.data[i].uv=(.5,v)
            continue
        spots=[]
        for i in poly.vertices:
            p=mesh.vertices[i].co+ob.location
            spots.append((.5+atan2(p.x,p.y)/TAU,.5+math.asin(max(-1,min(1,(p.z-1.437)/.407)))/pi))
        seam=max(x for x,y in spots)-min(x for x,y in spots)>.5
        for i,(u,v) in zip(poly.loop_indices,spots):uv.data[i].uv=(u+float(seam and u<.5),v)
    wide,high=1024,512
    grid=np.random.default_rng(seed).standard_normal((512,512),dtype=np.float32)
    def noise(a,b):
        i=np.floor(a).astype(np.int32);j=np.floor(b).astype(np.int32)
        f=a-i;g=b-j
        f=f*f*(3-2*f);g=g*g*(3-2*g)
        r=grid[j%512,i%512]*(1-f)+grid[j%512,(i+1)%512]*f
        q=grid[(j+1)%512,i%512]*(1-f)+grid[(j+1)%512,(i+1)%512]*f
        return r*(1-g)+q*g
    v,u=np.meshgrid((np.arange(high,dtype=np.float32)+.5)/high,(np.arange(wide,dtype=np.float32)+.5)/wide,indexing='ij')
    lon=(u-.5)*TAU
    lat=(v-.5)*pi
    z=1.437+.407*np.sin(lat)
    # Wrap the noise around the head so the nape has no seam.
    x,y=np.sin(lon)*np.cos(lat),np.cos(lon)*np.cos(lat)
    fibre=noise(x*61+y*37+lat*9,lat*88+y*21)*.5+noise(x*120-y*83,lat*150)*.35+noise(x*24+y*31,lat*33)*.35
    fray=.5*noise(x*52+y*30,lat*24)+.35*noise(x*95-y*60,lat*70)
    dye=paint(lon,z,fray)
    dye=dye*(1+np.clip(fibre,-1.6,1.6)*.075)[...,None]
    canvas=np.ones((high,wide,4),dtype=np.float32)
    canvas[...,:3]=np.clip(dye/255,0,1)
    tex=bpy.data.images.new(ob.name.split(' ')[0]+'_Coat',wide,high,alpha=False,float_buffer=False)
    tex.colorspace_settings.name='sRGB'
    tex.pixels.foreach_set(canvas.ravel());tex.update();tex.pack()
    m=mesh.materials[0].copy()
    m.name='Pip.fur.mantle'
    mesh.materials[0]=m
    sampler=m.node_tree.nodes.new('ShaderNodeTexImage')
    sampler.name='CoatMap';sampler.image=tex
    m.node_tree.links.new(sampler.outputs[0],m.node_tree.nodes.get('Principled BSDF').inputs['Base Color'])
