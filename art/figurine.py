"""Shared sculpting shapes for the townsfolk. Run by townsfolk.py inside Blender.

These follow Pip's proportions and pivots, so every villager uses Pip's rig,
mouth targets and gestures. Models face +Y with Z up.
"""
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


def sat(x):return min(1,max(0,x))
def face_parts(front,muzzle='ivory'):
    """Padded muzzle with a real mouth opening, tongue and nose."""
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
    surface('Muzzle | rolled smile aperture',[smile_loop(i) for i in range(11)],lambda i,j:'mouth' if i<2 or (i==2 and j<32) else muzzle,caps=False,level=2)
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
