"""Villager portraits. Coordinates are metres, +Y faces the viewer, Z is up."""
from math import exp, sqrt

def saturate(x):
    return max(0.,min(1.,x))

def linear(rgb):
    return Vector([((int(rgb[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4)])

def skin_material(mesh):
    # Only the continuous coat uses the painted attribute. Other surfaces have solid dyes.
    if 'fffefd' not in mats or 'Coat' not in mesh.color_attributes:
        return
    mat=mats['fffefd']
    mat.use_nodes=True
    tree=mat.node_tree
    node=tree.nodes.new('ShaderNodeVertexColor')
    node.layer_name='Coat'
    node.location=(-480,310)
    tree.links.new(node.outputs[0],tree.nodes.get("Principled BSDF").inputs['Base Color'])

def ring_surface(rows,colors,coat=None):
    bm=batches[group]
    last=None
    for i,row in enumerate(rows):
        ring=[bm.verts.new(p) for p in row]
        if last:
            for j in range(len(row)):
                face=[last[j-1],last[j],ring[j],ring[j-1]]
                f=bm.faces.new(face)
                if coat is None:
                    f.material_index=paint(colors(i,j) if callable(colors) else colors)
                else:
                    f.material_index=paint('fffefd')
                    for loop,(di,dj) in zip(f.loops,[(-1,-1),(-1,0),(0,0),(0,-1)]):
                        loop[coat]=(*colors(i+di,j+dj),1.)
                f.smooth=True
        last=ring

def stroke(path,radius,color,n=16,sides=9):
    # Parallel rings give embroidered curves round edges at either end.
    pts=[Vector(path(i/n)) for i in range(n+1)]
    rows=[]
    normal=Vector((0,1,0))
    for i,p in enumerate(pts):
        axis=(pts[min(i+1,n)]-pts[max(i-1,0)]).normalized()
        across=axis.cross(normal).normalized()
        normal=across.cross(axis).normalized()
        r=radius(i/n) if callable(radius) else radius
        rows.append([p+r*(normal*cos(j*2*pi/sides)+across*sin(j*2*pi/sides)) for j in range(sides)])
    ring_surface(rows,color)
    for t in [0,1]:
        r=radius(t) if callable(radius) else radius
        if r>.001:
            shape(pts[t*n],(2*r,)*3,color)

def make_face(key,fur,light):
    bm=batches[group]
    panda,fox,bear,cat,owl=[key==v for v in ('panda','fox','bear','cat','owl')]
    base=linear(fur)
    ivory=linear(light)
    stripe=linear('417e79')
    blush=linear('ff9985')
    cocoa=linear('a23220')
    bronze=linear('bc7844')
    ink='29191a'
    # Broad jaw, short chin, rounded temples and a raised central muzzle.
    width,height,depth,cheek,bridge={
        'panda':(.604,.44,.451,.155,.093),
        'fox':(.548,.433,.437,.184,.123),
        'bear':(.584,.45,.461,.116,.070),
        'cat':(.56,.42,.441,.084,.04),
        'owl':(.587,.446,.415,.076,.022)}[key]
    mid=1.323
    def profile(z):
        v=(z-mid)/height
        k=max(.00002,1-abs(v)**2.28)**.46
        return width*k*(1-cheek*v+.049*exp(-((v+.38)/.34)**2)),depth*k
    def raised(x,z):
        return bridge*exp(-((z-1.251)/.157)**2-(x/.196)**2)+.028*exp(-((z-1.203)/.14)**2-((abs(x)-.268)/.171)**2)
    def surface(x,z,lift=0.):
        w,d=profile(z)
        return Vector((x,d*sqrt(max(.0,1-(x/w)**2))+raised(x,z)+lift,z))
    def dye(x,y,z):
        x=abs(x)
        edge=.009*sin(96*x+25*z)+.004*sin(163*x-52*z)
        c=base.copy()
        if y<-.11:
            return c
        front=saturate((y+.11)*8.)
        if fox:
            line=1.342-.057*exp(-((x-.194)/.114)**2)+.067*exp(-((x-.414)/.13)**2)
            c=c.lerp(ivory,front*saturate(.5+(line-z+edge)/.019))
        elif bear:
            mask=(x/.201)**2+((z-1.225)/.175)**2
            c=c.lerp(ivory,front*saturate((1.08-mask+edge)/.18))
        elif panda:
            mask=(x/.211)**2+((z-1.182)/.215)**2
            bib=((x-.424+.044*sin((z-1.12)*13))/.13)**2+((z-1.159)/.179)**2
            c=c.lerp(cocoa,front*.85*saturate(1.15-((x-.228)/.163)**2-((z-1.22)/.21)**2))
            c=c.lerp(ivory,front*saturate((1.08-min(mask,bib)+edge*6.)/.15))
        elif cat:
            c=c.lerp(linear('d5e9ce'),.56*front*saturate((1.38-z)*6))
            # Three forehead stripes run back over the crown, two on each cheek.
            crown=0.
            for offset,tip in [(0,1.568),(.183,1.598)]:
                crown=max(crown,saturate((1.-((x-offset)/.057)**2-(max(0.,tip+.097-z)/.098)**2)*5))
            side=max(saturate((1.-((z-zz-.42*(x-.451))/.038)**2-(max(.0,.489-x)/.073)**2)*4) for zz in (1.205,1.338))
            c=c.lerp(stripe,front*max(crown,side))
        else:
            # Paired facial discs joined in a heart above the beak.
            v=(z-1.307)/.293
            mask=((x-.218-.056*v)/.278)**2+v*v
            tip=saturate((1.37-z)*4.)*saturate((.243-x)*6.)*saturate((z-1.019-x*.39)*42.)
            c=c.lerp(bronze,front*saturate((1.49-mask+edge*5.)/.16))
            c=c.lerp(ivory,front*max(tip,saturate((1.08-mask+edge*4.)/.15)))
        if cat or bear or owl:
            xc,zc=(.323,1.231) if not owl else (.338,1.238)
            flush=((x-xc)/.11)**2+((z-zc)/.071)**2
            c=c.lerp(blush,front*.78*saturate((1.21-flush)*1.32))
        return c
    # Denser samples on the face, coarser over the unmarked back of the head.
    coat=bm.loops.layers.float_color.new('Coat')
    idx=paint('fffefd')
    angles=[-pi*.5+pi*i/104 for i in range(104)]+[pi*.5+pi*i/36 for i in range(36)]
    last=None
    colors={}
    for i in range(77):
        z=mid+height*(i/38-1.)
        w,d=profile(z)
        ring=[]
        for a in angles:
            x,y=w*sin(a),d*cos(a)
            if y>0: y+=raised(x,z)*saturate(y/.11)
            v=bm.verts.new((x,y,z))
            ring.append(v)
            colors[v]=(*dye(x,y,z),1.)
        if last:
            for j in range(len(ring)):
                f=bm.faces.new((ring[j-1],ring[j],last[j],last[j-1]))
                f.smooth=True
                f.material_index=idx
                for loop in f.loops: loop[coat]=colors[loop.vert]
        else:
            bottom=ring
        last=ring
    for ring in (bottom,last[::-1]):
        f=bm.faces.new(ring)
        f.material_index=idx
        for loop in f.loops: loop[coat]=colors[loop.vert]

    for s in [-1,1]:
        if bear:
            puff((s*.484,.002,1.606),(.358,.235,.365),fur)
            puff((s*.492,.099,1.613),(.205,.07,.214),'ffb18a')
        elif owl:
            for i in range(2):
                stroke(lambda t:(s*(.358+.32*t-.044*i),.038+.03*t,1.514+.098*i+.112*t*t),lambda t:.008+(.092-.014*i)*(1-t*t)**.76,'663a2a',17,14)
            for i in range(3):
                stroke(lambda t:(s*(.426+.17*t-.022*i),.05+.074*(1-t),1.445-.107*i+.076*t*t),lambda t:.003+.085*(1-t*t)**.72,'995532',14,12)
        else:
            # Plump ear shell with a recessed contrasting lining and rounded tip.
            rows=[]
            h=.459 if fox else (.365 if panda else .427)
            for i in range(25):
                t=i/24
                w=.229*(1.-t**1.23)**(.57 if panda else .7)+.006
                d=.141*(1.-t**1.4)**.60+.005
                cx=s*(.315+(.167 if panda else .124)*t)
                row=[]
                for j in range(40):
                    a=j*2*pi/40
                    inner=max(0,sin(a))**4*max(0,1-((t-.475)/.414)**2)
                    row.append((cx+w*cos(a),.017+d*sin(a)-.061*inner,1.533+h*t-.034*s*cos(a)*(1-t)))
                rows.append(row)
            def ear_color(i,j):
                t=i/24
                a=j*2*pi/40
                wall=linear(light if panda else fur)
                if fox:
                    wall=wall.lerp(linear('542e25'),saturate(.5+(t-.53-.093*s*cos(a)-.022*sin(j*3))*18))
                lining=linear('ff927f' if cat else ('67332a' if panda else 'ffe3be'))
                mask=(cos(a)/.73)**2+((t-.478)/.373)**2
                return wall.lerp(lining,saturate((1.1-mask)*4.) if sin(a)>0 else 0.)
            ring_surface(rows,ear_color,coat)
            if panda or fox:
                for k in range(3):
                    stroke(lambda t:(s*(.327+.107*t-.017*k),.161-.049*t,1.576+k*.044+.066*t),lambda t:.003+.029*(1-t),light,9)
        if fox or panda:
            for k in range(3):
                stroke(lambda t:(s*(.363+(.308-.039*k)*t),.042+.022*(1-t),1.203-k*.046+.114*t*t),lambda t:.004+(.082-.01*k)*(1-t*t)**.9,fur if panda else light,14,12)
        if cat:
            for k in range(3):
                stroke(lambda t:surface(s*.419,1.289-.058*k,.007)+Vector((s*.246*t,-.023*t,.067*(1-k)*t-.031*t*t)),lambda t:.0095-.004*t,'402621')
        if panda:
            puff(surface(s*.183,1.377,.003),(.127,.089,.168),'281821',(0,-s*.045,-s*.27))
            puff(surface(s*.184,1.373,.003)+Vector((-.008,.046,.033)),(.033,.023,.033),'ffffff')
            puff(surface(s*.185,1.532,.014),(.171,.068,.101),light,(0,s*.27,-s*.35))
        else:
            xc,zc,span,lift={'fox':(.215,1.356,.096,.059),'bear':(.214,1.351,.089,.06),'cat':(.212,1.356,.106,.055),'owl':(.222,1.334,.112,.078)}[key]
            def eyelid(t):
                x=s*(xc+span*(2*t-1))
                z=zc+lift*4*t*(1-t)-.011*t
                if cat: z+=.022*saturate((t-.85)*6)**2
                return surface(x,z,.009)
            stroke(eyelid,lambda t:.011+.01*sin(pi*t)**.6,ink)
            if fox or bear:
                stroke(lambda t:surface(s*(.152+.112*t),1.54+.025*sin(pi*t)-.022*t,.009),lambda t:.005+.009*sin(pi*t)**.5,'502a20')
    if bear:
        puff((0,-.013,1.769),(.831,.713,.29),'8f5937')
        puff((0,.248,1.714),(.721,.408,.095),'7a4527')
        puff((0,-.013,1.911),(.104,.091,.065),'b47942')
        for j in range(8):
            a=j*.7854+.27
            stroke(lambda t:(.416*cos(a)*sin(1.9*t),-.013+.357*sin(a)*sin(1.9*t),1.769+.146*cos(1.9*t)),.007,'cd8d54')
        for s in [-1,1]:
            puff((-.12+s*.092,.087,1.977),(.118,.059,.263),'94a638' if s==1 else '748732',(0,.83*s,0))
            stroke(lambda t:(-.12+s*.178*t,.118,1.886+.161*t),.006,'c7c359')

    # A scooped open smile follows the cheek curvature, with a raised velvet tongue.
    w=.098 if owl else (.106 if cat else .121)
    top=1.255 if owl else 1.245
    mouth_height=.129 if owl else .153
    def mouth(u,v):
        z0=top-.019*sin(pi*abs(u))+.009*abs(u)
        z1=top+.009-mouth_height*(1-u*u)**.67
        return surface(u*w,z0+(z1-z0)*v,.008+.008*sin(pi*v))
    def patch(fn,c,n=32,m=10):
        last=None
        for i in range(m+1):
            row=[bm.verts.new(fn(j/n*2-1,i/m)) for j in range(n+1)]
            if last:
                for j in range(1,n+1):
                    f=bm.faces.new([last[j-1],last[j],row[j],row[j-1]])
                    f.smooth=True
                    f.material_index=paint(c)
            last=row
    patch(mouth,'571e1d')
    patch(lambda u,v:mouth(.584*u,.887-.41*sqrt(1-u*u)+v*.473*sqrt(1-u*u))+Vector((0,.007,0)),'ff896d',18,6)
    stroke(lambda t:mouth(t*2-1,0),.007,ink if not owl else 'd07316',32)
    if owl:
        stroke(lambda t:mouth(t*2-1,1),.018,'fba326',28)
        rows=[]
        for i in range(19):
            t=i/18
            r=(1-t*t)**.57
            rows.append([(.10*r*cos(a*pi/14),.448+.093*r*sin(a*pi/14),1.263+.093*t-.012*max(0,sin(a*pi/14))**2*(1-t)) for a in range(28)])
        ring_surface(rows,'ffad17')
        bm.faces.new([bm.verts.new(p) for p in rows[0][::-1]]).material_index=paint('c15b12')
    else:
        stroke(lambda t:surface(0,top+.048*t,.012),.006,ink,6)
        scale=.72 if cat else 1.
        nose=surface(0,top+.065,.031)
        rows=[]
        for i in range(17):
            a=pi*(i/16-.5)
            rows.append([nose+scale*Vector((.072*cos(a)*(1+.35*sin(a))*cos(t*pi/12),.046*cos(a)*sin(t*pi/12),.046*sin(a))) for t in range(24)])
        ring_surface(rows,'c55546' if cat else '3c211e')

def outfit(key,shirt,scarf,dark):
    # Tailored layers stay on the body pivot while the sleeves move with the paws.
    gold='f9c261'
    linen='ffe2b1'
    def garment(profile,c):
        ring_surface([[(w*cos(j*pi/24),d*sin(j*pi/24),z) for j in range(48)] for z,w,d in profile],c)
    def band(z,w,d,r,c):
        stroke(lambda t:(w*cos(t*2*pi),d*sin(t*2*pi),z),r,c,48)
    puff((0,0,.47),(.646,.533,.612),dark)
    garment([(.373,.26,.23),(.407,.344,.273),(.53,.351,.281),(.70,.327,.258),(.83,.277,.23),(.904,.205,.177)],shirt)
    band(.432,.345,.274,.013,linen if key=='cat' else gold)
    if key=='cat':
        for a in (-1,1):
            stroke(lambda t:(a*(.209-.051*t),.191+.049*t,.827-.186*t),.034,shirt)
            puff((a*.163,.272,.697),(.082,.046,.087),gold)
        stroke(lambda t:(0,.29,.487+.165*t),.008,linen)
        for a in (-1,1):
            for h in (.527,.588):
                puff((a*.044,.282,h),(.04,.023,.084),linen,(0,a*.84,0))
        puff((0,.285,.65),(.039,.024,.069),linen)
    if key in ('panda','bear'):
        for z,d in [(.51,.28),(.617,.272),(.72,.256)]:
            puff((0,d,z),(.056,.036,.057),'814924')
            puff((0,d+.018,z),(.025,.012,.026),gold)
        if key=='panda':
            for a in (-1,1):
                puff((a*.188,.245,.537),(.163,.049,.138),'f5b336',(0,0,-a*.42))
                stroke(lambda t:(a*(.118+.143*t),.291-.066*t,.565-.018*sin(pi*t)),.009,linen)
                puff((a*.189,.275,.543),(.03,.025,.03),gold)
            stroke(lambda t:(-.048,.285-.036*t*t,.446+.31*t),.009,gold)
        else:
            band(.451,.341,.265,.039,'704027')
            for a in (-1,1):
                stroke(lambda t:(.077*a,.312,.409+.08*t),.011,gold)
                stroke(lambda t:(.151*(t-.5),.312,.45+.041*a),.011,gold)
    if key in ('fox','owl','bear'):
        cape={'fox':'b2462b','owl':'657738','bear':'789047'}[key]
        def fold(t,v):
            a=.64*v+(pi-.64*v)*t
            return Vector(((.408+.214*v**.65)*sin(a),(.313+.093*v)*cos(a),.875-v*(.206+.047*sin(a))))
        for sign in [-1,1]:
            def panel(u,v):
                p=fold(u,v)
                p.x*=sign
                return p
            last=None
            for i in range(13):
                row=[batches[group].verts.new(panel(j/32,i/12)) for j in range(33)]
                if last:
                    for j in range(1,len(row)):
                        face=[last[j-1],last[j],row[j],row[j-1]]
                        f=batches[group].faces.new(face if sign==1 else face[::-1])
                        f.smooth=True
                        f.material_index=paint(cape)
                last=row
            stroke(lambda t:panel(t,1),.014,gold,36)
            stroke(lambda t:panel(0,t),.014,gold,24)
            for j in range(7):
                stroke(lambda t:panel(.046+j*.056+.038*t,.88-.126*sin(pi*t)),.008,linen,10)
        if key=='owl':
            puff((0,.32,.756),(.211,.071,.211),'bd712e')
            puff((0,.346,.758),(.169,.05,.169),'ffe3a1')
            for j in range(4):
                a=j*pi/2
                stroke(lambda t:(.074*t*cos(a),.373,.758+.074*t*sin(a)),lambda t:.021*(1-t)+.002,'cf7a32',8)
            puff((.173,.248,.48),(.246,.121,.203),'ad6031',(0,0,-.34))
            puff((.165,.311,.495),(.043,.023,.049),gold)
        if key=='fox':
            stroke(lambda t:(-.255+.537*t,.314-.088*(2*t-1)**2,.83-.441*t),.038,'633527',28)
            puff((-.041,.361,.65),(.119,.038,.118),gold)
            puff((-.041,.376,.65),(.076,.028,.075),'723e2c')
    band(.883,.326,.249,.073,scarf)
    band(.851,.313,.249,.042,scarf)
    if key in ('panda','cat'):
        puff((-.089,.299,.846),(.169,.109,.131),scarf)
        puff((-.163,.286,.754),(.103,.086,.232),scarf,(0,.49,0))

def brush_tail(key,fur,light):
    rows=[]
    fox=key=='fox'
    def curve(t):
        if fox:
            return Vector(( .094+.732*t,-.205-.558*sin(t*1.79),.433+.562*t**2.75))
        return Vector((.088+.584*t,-.188-.337*sin(t*1.98),.422+.55*t-.074*sin(2*pi*t)))
    for i in range(49):
        t=i/48
        p=curve(t)
        axis=(curve(min(1.,t+.001))-curve(max(0.,t-.001))).normalized()
        u=axis.cross(Vector((0,0,1))).normalized()
        v=axis.cross(u)
        radius=(.068*(1-t)+.284*sin(pi*t)**.79) if fox else .108*min(1.,sqrt(1.-t**17))
        rows.append([p+max(radius,.001)*(u*cos(j*pi/12)+v*sin(j*pi/12)) for j in range(24)])
    def tint(i,j):
        if fox:
            return light if i/48>.724+.034*sin(j*2.62) else fur
        return '508d85' if (i//7)%2 else fur
    ring_surface(rows,tint)
