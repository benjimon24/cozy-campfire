"""Procedural, combed red panda coat material. Run as part of pip.py in Blender."""
import numpy as np

def make_coat(ob):
    mesh=ob.data
    uv=mesh.uv_layers.new(name='CoatMap')
    for poly in mesh.polygons:
        if len(poly.vertices)>4:
            v=.998 if mesh.vertices[poly.vertices[0]].co.z>.45 else .002
            for id in poly.loop_indices: uv.data[id].uv=(.5,v)
            continue
        coords=[]
        for i in poly.vertices:
            p=mesh.vertices[i].co+ob.location
            coords.append((.5+atan2(p.x,p.y)/TAU,.5+math.asin(max(-1,min(1,(p.z-1.437)/.407)))/pi))
        seam=max(x for x,y in coords)-min(x for x,y in coords)>.5
        for id,(u,v) in zip(poly.loop_indices,coords):
            uv.data[id].uv=(u+float(seam and u<.5),v)
    width,height=2048,1024
    rng=np.random.default_rng(23)
    seed=rng.standard_normal((1024,1024),dtype=np.float32)
    def noise(a,b):
        i=np.floor(a).astype(np.int32)
        j=np.floor(b).astype(np.int32)
        f=a-i.astype(np.float32)
        g=b-j.astype(np.float32)
        f=f*f*(3-2*f)
        g=g*g*(3-2*g)
        row=seed[j%1024,i%1024]*(1-f)+seed[j%1024,(i+1)%1024]*f
        nxt=seed[(j+1)%1024,i%1024]*(1-f)+seed[(j+1)%1024,(i+1)%1024]*f
        return row*(1-g)+nxt*g
    def smooth(x):
        x=np.clip(x,0,1)
        return x*x*(3-2*x)
    def gauss(x):return np.exp(-x*x)
    def mix(a,b,t):return a+(b-a)*t[...,None]
    canvas=np.ones((height,width,4),dtype=np.float32)
    for top in range(0,height,128):
        v=(np.arange(top,top+128,dtype=np.float32)[:,None]+.5)/height
        u=(np.arange(width,dtype=np.float32)[None,:]+.5)/width
        lon=(u-.5)*TAU
        lat=(v-.5)*pi
        z=1.437+.407*np.sin(lat)
        angle=np.abs(lon)
        fold=np.sqrt(lon*lon+.011)
        # Sweep down from the crown and part around the bridge of the nose.
        # Each scale has a distinct wavelength so there is no repeating comb.
        x=.524*fold
        y=.457*lat
        warp=noise(x*11+19,y*12+4)
        clump=noise(lon*28+11,lat*22+123)
        wave=.009*warp+.0031*clump+.0018*noise(lon*46,lat*52)+.0008*noise(lon*94,lat*91)
        stream=y+.14*np.log1p(5*x)+.047*np.sin(6*x+3*y)+wave
        along=x-y*.39+.006*clump
        strand=noise(along*94,stream*536+81)
        curl=noise(along*55+19,stream*277)
        lock=noise(along*28,stream*128+18)
        stipple=noise(lon*271,lat*247)
        fine=noise(lon*139+527,lat*157)
        wool=noise(lon*62+warp*1.7,lat*71+clump)
        pile=.063*strand+.05*curl+.028*lock+.07*stipple+.069*fine+.027*clump+.055*wool
        # A second angular chart crosses the nape without a seam.
        nape=np.arctan2(np.sin(lon),-np.cos(lon))
        under=noise(nape*32,lat*25+33)
        guard=noise(nape*159+under,lat*101)+noise(nape*245,lat*284)
        back=.06*guard+.069*noise(nape*58+5,lat*69)+.072*noise(nape*125,lat*53+under)+.03*under
        blend=smooth((angle-2.33)/.63)
        pile=pile*np.sqrt(1.-blend)+back*np.sqrt(blend)
        fade=smooth((1.57-np.abs(lat))*5)
        # Undercoat, shaded sockets and rust tear tracks beneath the eyes.
        rose=smooth((z-1.107)/.568)
        dye=mix(np.array([171,64,40],np.float32),np.array([232,95,43],np.float32),rose)
        track=gauss((angle-.468-.10*(1.34-z))/.219)*gauss((z-1.263)/.16)
        dye=mix(dye,np.array([174,53,35],np.float32),track*.93)
        shade=gauss((angle-.382)/.16)*gauss((z-1.428)/.096)
        dye*=1.-(.18*shade)[...,None]
        # Crescent edges break into fine curved tips in the same flow as the nap.
        h=(z-1.258)/.177
        center=.758+.122*gauss((h+.11)/.87)-.061*h
        dist=((angle-center)/.195)**2+np.abs(h)**2.45
        fray=.079*curl+.07*strand+.064*lock+.025*stipple
        mask=smooth((1.088-dist+fray)/.30)
        cream=mix(np.array([231,193,160],np.float32),np.array([255,238,213],np.float32),smooth((z-1.066)/.292))
        dye=mix(dye,cream,mask)
        value=np.clip(pile,-.38,.41)*fade
        dye+=value[...,None]*np.array([111,105,87],np.float32)
        canvas[top:top+128,:,:3]=np.clip(dye/255,0,1)
    tex=bpy.data.images.new('Pip_Coat',width,height,alpha=False,float_buffer=False)
    tex.colorspace_settings.name='sRGB'
    tex.pixels.foreach_set(canvas.ravel())
    tex.update()
    tex.pack()
    m=mesh.materials[0]
    m.name='Pip.fur.mantle'
    tree=m.node_tree
    bs=tree.nodes.get('Principled BSDF')
    sampler=tree.nodes.new('ShaderNodeTexImage')
    sampler.name='CoatMap'
    sampler.image=tex
    sampler.location=(-960,400)
    tree.links.new(sampler.outputs[0],bs.inputs['Base Color'])
    # The baked surface and studio hair must use the same edge, down to the roots.
    data=mesh.color_attributes['Coat'].data
    for i,vert in enumerate(mesh.vertices):
        p=vert.co+ob.location
        a=.5+atan2(p.x,p.y)/TAU
        v=.5+math.asin(max(-1,min(1,(p.z-1.437)/.407)))/pi
        col=canvas[int(v*(height-1)),int(a*(width-1)),:3]
        data[i].color=(*(((col+.055)/1.055)**2.4),1.)
make_coat(face)

