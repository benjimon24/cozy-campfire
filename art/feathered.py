"""Bird, penguin and owl for townsfolk.py. Run inside its namespace.

They share the skull, eyes and rig of the furred villagers. These parts are
their own: a hinged beak with mouth targets, wings, feathers, bodies and feet.
"""
def paint_mask(lon,z,at,wide,top,low,fray,edge=.05):
    """Two round lobes over the eyes that join across the lower face."""
    a=np.abs(lon)+.020*fray
    lobe=((a-at)/wide)**2+((z-1.42)/(top-1.42))**2
    upper=smooth((1-lobe)/.12)*(z>=1.42)
    side=(at+wide)*np.sqrt(np.clip(1-((1.42-z)/low)**2,0,1))
    under=smooth((side-a)/edge)*(z<1.42)
    return np.maximum(upper,under)

def feathered_coat(lon,z,fray):
    angle=np.abs(lon)
    if who=='bird':
        blue,pale,white,straw,gold=tones('6b86ae','8fa6c6','f8ebdf','f6dda2','f9b535')
        dye=blend(ground(z.shape,'6b86ae','6b86ae'),pale,gauss((z-1.62)/.13)*.45)
        mask=paint_mask(lon,z,.56,.52,1.700,.50,fray)
        dye=blend(dye,white,mask)
        dye=blend(dye,straw,mask*smooth((1.385-z+.02*fray)/.11))
        cheek=((angle-.80)/.54)**2+((z-1.185)/.175)**2
        dye=blend(dye,gold,smooth((1.05-cheek+.24*fray)/.26))
    elif who=='penguin':
        navy,pale,white=tones('4d5479','6d7597','f8e9dd')
        dye=blend(ground(z.shape,'4d5479','4d5479'),pale,gauss((z-1.60)/.14)*.35)
        dye=blend(dye,white,paint_mask(lon,z,.63,.55,1.730,.47,fray)*np.maximum(smooth((angle-.55*np.clip(z-1.45,0,1))/.03),(z<1.45)))
        dye=blush(dye,lon,z,(.80,1.275),'f79a93',.19,.082)
    else:
        brown,dark,tawny,cream=tones('6e5246','5b3f32','b98658','f7dfc2')
        dye=blend(ground(z.shape,'6e5246','6e5246'),dark,gauss(lon/.22)*smooth((z-1.55)/.15)*.6)
        ring=((angle-.64)/.74)**2+((z-1.42)/.350)**2
        dye=blend(dye,tawny,smooth((1-ring+.06*fray)/.10)*smooth((angle-.10-.42*np.clip(z-1.50,0,1)+.01*fray)/.05))
        lobe=paint_mask(lon,z,.56,.49,1.672,.60,fray)
        floor=1.045+.135*np.clip(angle/.62,0,1)**.8
        dye=blend(dye,cream,lobe*smooth((z-floor+.012*fray)/.03))
        dye=blush(dye,lon,z,(.72,1.275),'f69c92',.15,.066)
    return dye

def tint(ob,paint_at,seed=3):
    """Vertex dyes on a dense body, so the colour changes follow its curves."""
    rng=random.Random(seed)
    layer=ob.data.color_attributes.new('Coat','FLOAT_COLOR','POINT')
    for v in ob.data.vertices:
        layer.data[v.index].color=(*rgb(paint_at(v.co+ob.location,rng)),1)
    return ob
def egg(name,rows,color='fur',power=1.,n=128,lean=0.):
    """Smooth body of revolution through (z, half width, half depth, y)."""
    path=curve([(w,d,z) for z,w,d,y in rows]);mid=curve([(0,y,z) for z,w,d,y in rows])
    count=64;out=[]
    for i in range(count+1):
        p=path(i/count);y=mid(i/count).y
        out.append([V((p.x*spow(sin(-TAU*j/n),power),y+p.y*spow(cos(TAU*j/n),power),p.z)) for j in range(n)])
    return surface(name,out,color,level=0)
def on_egg(rows):
    """Point on that body for an angle from the front and a height."""
    def at(a,z,lift=0.):
        for (z0,w0,d0,y0),(z1,w1,d1,y1) in zip(rows,rows[1:]):
            if z<=z1 or z1==rows[-1][0]:
                k=min(1,max(0,(z-z0)/(z1-z0)))
                k=k*k*(3-2*k)*.35+k*.65
                return V((sin(a)*(w0+(w1-w0)*k+lift),y0+(y1-y0)*k+cos(a)*(d0+(d1-d0)*k+lift),z))
    return at
def feather(name,points,wide,flat,color,normal=(1,0,0),tip=None,n=14):
    """One soft rounded feather."""
    size=lambda t:(max(.004,flat*(.55+.45*sin(pi*min(1,.15+t*.75)))*sqrt(max(0,1-t**6))),max(.004,wide*(.42+.58*sin(pi*min(1,.10+t*.62)))*sqrt(max(0,1-t**5))))
    tube(name,curve(points),size,(lambda i,j:tip if i>=11 else color) if tip else color,18,n,normal)

def beak(zc,w=.128,up=.105,reach=.170,gape=.72):
    """Upper and lower bill on one hinge. Shape targets close, turn down or round it."""
    root_y=front(0,zc).y-.004
    turn=Euler((.049,0,-.049)).to_matrix()
    n=36
    def pose(kind,which,s,a,grow=1.):
        gap,thin,long,sag=dict(open=(gape,1.,1.,0.),Closed=(.035,1.,1.,0.),Frown=(.035,.96,.94,1.),Round=(gape*.62,.70,.92,0.))[kind]
        c,q=cos(a),sin(a);k=max(0,s)
        # An open bill also tips its upper half, as on the sheet.
        tip=.20 if kind=='open' else (.10 if kind=='Round' else 0.)
        if which=='upper':
            W=w*max(0,1-k**2.4)**.6
            x=W*c;y=reach*s;z=(up*max(0,1-k*k)**.55*q if q>0 else .020*q*(1-s))-.052*k*k
            if q<-.12:x*=.86
            z+=tip*max(0,y)
        else:
            W=.90*w*max(0,1-k**2.6)**.58;H=.098*max(0,1-k**2)**.5
            x=W*c;y=reach*.86*s;z=H*q if q<=0 else -.082*q*max(0,1-k**3)
            if q>.10:x*=.78;y*=.86
            y,z=y*cos(gap)+z*sin(gap),z*cos(gap)-y*sin(gap)
            y-=.004
        if which=='back':
            # A dark lining that hugs the face, hidden once the bill shuts.
            deep=.86*reach*sin(gap)*.88
            x=.80*w*s*c*thin;z=deep*(s*q-.86)*.54
            if gap<.1:return V((x*.6,root_y-.05,zc+z*.2))
            return front(x,zc+z,.016)
        x*=thin;y*=long
        y-=.060*(x/w)**2*(1-min(1,s))
        z+=sag*(.020-.050*(x/w)**2)
        return V((x,root_y+y,zc+z))
    def piece(name,which,rows,dye):
        ob=surface(name,[[pose('open',which,s,TAU*j/n) for j in range(n)] for s in rows],dye,rev=True)
        ob['rig_part']='Mouth'
        for kind in ('Closed','Frown','Round'):
            field=ob.data.attributes.new('rig_'+kind,'FLOAT_VECTOR','POINT')
            for i,s in enumerate(rows):
                for j in range(n):
                    a=TAU*j/n
                    field.data[i*n+j].vector=turn@(pose(kind,which,s,a)-pose('open',which,s,a))
    steps=[-.25,0,.12,.26,.42,.58,.72,.84,.93,.98,1.]
    piece('Beak | upper','upper',steps,lambda i,j:'mouth' if j>n*.55 and j<n*.95 and i<8 else 'beak')
    piece('Beak | lower','lower',steps,lambda i,j:'mouth' if 2<j<n*.5-3 and i<8 else 'beak')
    piece('Beak | throat','back',[.05,.4,.8,1.],'mouth')
    # The tongue lies in the lower bill and swings with it.
    def lay(kind,p):
        gap,thin,long=dict(open=(gape,1.,1.),Closed=(.035,1.,1.),Frown=(.035,.96,.94),Round=(gape*.62,.70,.92))[kind]
        x,y,z=p
        y,z=y*cos(gap)+z*sin(gap),z*cos(gap)-y*sin(gap)
        return V((x*thin,root_y+y*long,zc+z))
    base=[]
    for i in range(1,8):
        b=pi*(i/8-.5)
        base.append([(.525*w*cos(b)*cos(TAU*j/18),(.080+.066*cos(b)*sin(TAU*j/18))*reach/.195,-.031*w/.16+.030*w/.16*sin(b)) for j in range(18)])
    ob=surface('Tongue | coral',[[lay('open',p) for p in row] for row in base],'tongue')
    for kind in ('Closed','Frown','Round'):
        field=ob.data.attributes.new('rig_'+kind,'FLOAT_VECTOR','POINT')
        k=0
        for row in base:
            for p in row:
                field.data[k].vector=turn@(lay(kind,p)-lay('open',p));k+=1

def toes(s,x,color,claw=None,leg=.045,long=.150,wide=.046,high=.24,spread=.42):
    """Bare bird foot: a leg, three toes forward and one behind."""
    tube('Shank',curve([(x,0,.44),(x,.0,.22),(x,.005,.07)]),lambda t:leg*(1.35-.35*min(1,t*1.6)),color,10,14,(0,1,0))
    for k in (-1,0,1):
        a=k*spread+.10*s
        path=curve([(x,.0,.085),(x+sin(a)*long*.50,.02+cos(a)*long*.50,.066),(x+sin(a)*long,.02+cos(a)*long,.044)])
        tube('Foot | toe',path,lambda t:wide*(.82+.28*t)*sqrt(max(.01,1-t**7)),color,12,12,(0,0,1))
        if claw:
            p=path(.90)
            tube('Foot | claw',curve([p+V((0,0,.006)),p+V((sin(a)*.045,cos(a)*.045,.0)),p+V((sin(a)*.074,cos(a)*.074,-.034))]),lambda t:.027*sqrt(max(.01,1-t**3)),claw,8,9,(0,0,1))
    tube('Foot | heel',curve([(x,.0,.075),(x,-.05,.05),(x,-.085,.034)]),lambda t:wide*.85*sqrt(max(.01,1-t**6)),color,8,10,(0,0,1))

if who=='bird':
    part='Head'
    beak(1.415,.162,.108,.200,1.20)
    feather('Crest | tall lobe',[(.02,-.10,1.79),(.06,-.17,1.93),(.12,-.30,2.02)],.082,.068,'fur')
    feather('Crest | low lobe',[(.05,-.16,1.77),(.12,-.31,1.86),(.20,-.47,1.89)],.076,.064,'fur')
    for s,side in ((-1,'L'),(1,'R')):
        part='Boot'+side
        toes(s,s*.175,'leg',None,.056,.170,.056)
    part='Body'
    rows=[(.195,.02,.02,.02),(.215,.22,.20,.02),(.29,.405,.375,.025),(.42,.535,.485,.03),(.57,.578,.515,.03),(.72,.560,.495,.02),(.86,.515,.450,.01),(.98,.455,.400,.0),(1.10,.37,.32,.0)]
    skin=on_egg(rows)
    def coat(p,rng):
        a=abs(atan2(p.x/.578,(p.y-.03)/.51));z=p.z
        fray=rng.gauss(0,.028)
        mid=.74+2.05*max(0,.98-z)
        if z<.262+.02*sin(a*3)+fray*.5:return 'f8dcba'
        if a<mid-.20+fray:return 'f9e0c2'
        if a<mid+.27+fray:return 'f6b133'
        return '6b86ae'
    tint(egg('Belly | felt',rows),coat)
    # Bandana: a rolled band, and one square folded to a point at the front.
    for k in (-1,1):tube('Neckerchief | rolled band',lambda t:skin(TAU*t,1.040-.030*cos(TAU*t)+.026*k,.024+.008*k),(.044,.026),'scarf' if k>0 else 'crease',56,9,(0,0,1),loop=True)
    def drape(u,v,lift=0.):
        w=(1-v)**.92
        a=u*1.12*w+.10*v
        return skin(a,1.035-.460*v-.050*(1-u*u)*(1-v)+.02*u*u,.050+.016*sin(pi*v)+lift)
    thick(surface('Neckerchief | corner',[[drape(j/12-1,i/12*.985) for j in range(25)] for i in range(13)],'scarf',False,False),.022)
    for k in (-1,1):stitches('Neckerchief | stitched edge',lambda t:drape(k*.86,.05+.80*t,.006),13,.0044,'crease')
    for k in (-1,1):stitches('Neckerchief | light stitch',lambda t:drape(k*(.80-.42*t),.10+.05*t,.006),4,.0065,'petal')
    c=drape(.02,.40,.012)
    out=(skin(.05,.75,.1)-skin(.05,.75)).normalized();ax=out.cross(V((0,0,1))).normalized();up=ax.cross(out)
    for i in range(5):
        a=TAU*i/5+pi/2
        d=ax*cos(a)+up*sin(a)
        tube('Neckerchief | petal',lambda t:c+d*(.016+.128*t)+out*.012,lambda t:(.016,.010+.050*rr(t)),'petal',10,10,out)
    oval('Neckerchief | flower heart',c+out*.020,(.034,.024,.034),'heart',n=12)
    for s,side in ((-1,'L'),(1,'R')):
        part='Paw'+side
        # A folded wing: rounded shoulder, three soft tips swept back.
        oval('Wing | shoulder',(s*.575,.040,.745),(.118,.250,.215),'wing',(0,0,s*-.10),n=26)
        for z0,z1,y1,wide,color in ((.800,.850,-.520,.118,'wing'),(.720,.690,-.440,.116,'tip'),(.640,.560,-.310,.104,'tip')):
            feather('Wing | tip feather',[(s*.570,.05,z0),(s*.625,-.17,(z0+z1)/2-.01),(s*.600,y1,z1)],wide,.066,color)
        for z0,z1,y1 in ((.790,.810,-.330),(.690,.660,-.240)):
            feather('Wing | cover',[(s*.560,.10,z0),(s*.665,-.06,(z0+z1)/2),(s*.655,y1,z1)],.098,.042,'wing')
    part='Tail'
    for x,y,z,b in ((.30,-1.04,1.22,.52),(.42,-1.14,.82,.45),(.30,-.92,.46,.38)):
        feather('Tail | feather',[(.02,-.30,b),(.09,-.60,b+(z-b)*.36),(x,y,z)],.172,.088,'fur')
elif who=='penguin':
    part='Head'
    beak(1.425,.152,.100,.190,1.02)
    # Straw hat, pushed to the back of the head.
    tip=Euler((.40,.24,.0)).to_matrix();c=V((.035,-.115,1.635))
    def straw(a,r,z):return c+tip@V((sin(a)*r,cos(a)*r*.96,z))
    crown=[(0,.440),(.05,.445),(.12,.438),(.19,.425),(.25,.402),(.285,.350),(.300,.25),(.305,.12),(.306,.01)]
    def plait(i,j):return .006*(1 if (j//3+i)%2 else -1)
    surface('Hat | crown',[[straw(-TAU*j/96,r+plait(i,j)*(r>.3),z) for j in range(96)] for i,(z,r) in enumerate(crown)],'straw')
    for z,r in ((.115,.445),(.180,.434),(.243,.412)):tube('Hat | coil',lambda t:straw(TAU*t,r,z),.010,'reed',64,6,(0,0,1),loop=True)
    for r in (.30,.18):tube('Hat | top coil',lambda t:straw(TAU*t,r,.299 if r>.2 else .309),.009,'reed',48,6,(0,0,1),loop=True)
    for j in range(9):
        a=TAU*(j+.3)/9
        tube('Hat | plait seam',lambda t:straw(a+.03*t,mix([(0,.445),(.12,.443),(.19,.430),(.25,.408),(.285,.356)],.11+.16*t)+.003,.11+.16*t),.006,'cane',7,5,level=0)
    def brim(a,k,h=0.):
        r=.425+(.250+.045*sin(a))*k
        return straw(a,r,.012-(.075+.055*max(0,sin(a)))*k*k+.016*sin(3*a+.6)*k+h)
    surface('Hat | brim',[[brim(-TAU*j/96,k,h+plait(i,j)*.7) for j in range(96)] for i,(k,h) in enumerate(((0,-.022),(.35,-.026),(.70,-.026),(.93,-.030),(1.03,-.004),(.93,.026),(.70,.024),(.35,.022),(0,.020)))],'straw',caps=False)
    tube('Hat | rolled edge',lambda t:brim(TAU*t,.99,-.002),lambda t:(.062+.006*sin(TAU*t*22),.056),'straw',132,10,(0,0,1),loop=True)
    for j in range(22):
        a=TAU*j/22
        tube('Hat | brim tie',lambda t:brim(a+.03*t,.62+.44*t,.032-.030*max(0,t-.6)/.4),.0065,'cane',6,5,level=0)
    tube('Hat | ribbon',lambda t:straw(TAU*t,.452,.055),(.034,.016),'band',64,9,(0,0,1),loop=True)
    a0=1.02
    q=(straw(a0,.52,.07)-straw(a0,.42,.07)).normalized();side=q.cross(V((0,0,1))).normalized();up=side.cross(q)
    c0=straw(a0,.470,.075)
    for d,l in ((-.6,.19),(-2.5,.17)):
        tube('Hat | leaf',lambda t:c0+(side*cos(d)+up*sin(d))*l*t+q*(.012+.02*sin(pi*t)),lambda t:(.008,.004+.052*rr(t)),'leaf',10,9,q)
    for i in range(5):
        a=TAU*i/5+.35
        d=side*cos(a)+up*sin(a)
        tube('Hat | petal',lambda t:c0+d*(.015+.115*t)+q*(.040+.010*t),lambda t:(.018,.008+.050*rr(t)**.8),'petal',10,11,q)
    oval('Hat | flower heart',c0+q*.058,(.036,.036,.036),'heart',n=14)
    # Balloon shorts over webbed feet.
    for s,side in ((-1,'L'),(1,'R')):
        part='Boot'+side
        loft('Shorts leg '+side,[(z,w,d,s*x,.02) for z,w,d,x in [(.140,.120,.135,.200),(.146,.165,.190,.205),(.190,.212,.250,.212),(.29,.222,.285,.210),(.38,.212,.280,.200),(.46,.180,.215,.180),(.52,.110,.133,.170)]],'twill',shape=.90,n=30)
        tube('Shorts | hem roll',lambda t:V((s*.205+.166*cos(TAU*t),.02+.192*sin(TAU*t),.150)),.014,'fold',40,8,(0,0,1),loop=True)
        stitches('Shorts | hem',lambda t:V((s*.213+.219*cos(TAU*t),.02+.262*sin(TAU*t),.205)),30,.0036,'cane')
        x=s*.195
        loft('Foot | pad',[(z,w,d,x,y) for z,w,d,y in [(0,.112,.135,.075),(.012,.142,.172,.085),(.055,.150,.182,.085),(.100,.132,.152,.065),(.150,.095,.100,.030),(.20,.085,.085,.010)]],'foot',shape=.92,n=26)
        for k in (-1,0,1):oval('Foot | toe',(x+.088*k,.232-.028*abs(k),.054),(.058,.070,.055),'foot',(0,0,-.22*k),n=16)
    part='Body'
    rows=[(.215,.06,.05,.02),(.235,.26,.21,.02),(.30,.375,.315,.03),(.42,.470,.400,.035),(.54,.478,.402,.035),(.66,.440,.362,.025),(.78,.385,.312,.015),(.90,.330,.265,.01),(1.02,.26,.21,.0)]
    skin=on_egg(rows)
    egg('Shirt | felt',rows,lambda i,j:'twill' if i<40 else 'shirt',n=72)
    def bib(a):return .735+.020*cos(a)
    def cloth(a,z,lift=0.):return skin(a,z,.022+lift)
    thick(surface('Overalls | denim',[[cloth(-TAU*j/80,.225+(bib(TAU*j/80)-.225)*i/16) for j in range(80)] for i in range(17)],'twill',caps=False),.018)
    tube('Overalls | top edge',lambda t:cloth(TAU*t,bib(TAU*t),.004),.013,'fold',72,7,(0,0,1),loop=True)
    stitches('Overalls | top seam',lambda t:cloth(TAU*t,bib(TAU*t)-.030,.006),44,.0050)
    for k in (-1,1):
        stitches('Overalls | side seam',lambda t:cloth(k*1.42,.30+.38*t,.006),14,.0048)
        tube('Overalls | pocket',lambda t:cloth(k*(.72+.62*t),.700-.150*sin(pi*.5*t)**1.3,.004),.007,'fold',18,6)
        stitches('Overalls | pocket seam',lambda t:cloth(k*(.70+.66*t),.682-.158*sin(pi*.5*t)**1.3,.006),13,.0044)
    tube('Overalls | front pocket',lambda t:cloth(-.36+.72*t,.560-.165*sin(pi*t)**.45,.004),.007,'fold',34,6)
    tube('Overalls | front fold',lambda t:cloth(.02,.395-.13*t,.004),.008,'fold',8,6)
    leafy(lambda u,v:cloth(u/.42,.570+v,.012),.195,'leaf')
    for s in (-1,1):
        tube('Overalls | shoulder strap',curve([(s*.190,.385,.72),(s*.205,.350,.83),(s*.235,.240,.95),(s*.24,.0,1.0),(s*.19,-.235,.93),(s*.15,-.335,.78),(s*.13,-.365,.70)]),(.016,.052),'twill',30,9)
        p=cloth(s*.47,.715,.056);r=Euler((0,0,-s*.40)).to_matrix()
        oval('Button | rim',p,(.068,.022,.068),'gold',(0,0,-s*.40),n=20)
        tube('Button | raised edge',lambda t:p+r@V((.052*cos(TAU*t),.016,.052*sin(TAU*t))),.012,'button',26,7,loop=True)
        for a in range(4):oval('Button | hole',p+r@V((.019*cos(pi*(a+.5)/2),.024,.019*sin(pi*(a+.5)/2))),(.010,.007,.010),'oak',n=6,level=0)
    tube('Shirt | placket',lambda t:skin(.0,.76+.14*t,.012),(.008,.036),'shirt',8,8)
    button(skin(0,.815,.022),.024)
    # Thick twisted scarf, knotted at the front with its tail behind.
    for k in range(3):
        tube('Scarf | twist',lambda t:V(((.355+.044*cos(TAU*(3*t+k/3)))*sin(TAU*t),(.290+.044*cos(TAU*(3*t+k/3)))*cos(TAU*t)+.015,.955+.050*sin(TAU*(3*t+k/3))-.030*cos(TAU*t))),(.050,.050),'scarf' if k else 'crease',132,10,(0,0,1),loop=True)
    oval('Scarf | knot',(-.055,.372,.905),(.092,.074,.104),'scarf',(.1,.15,.15),n=18)
    for x in (-.092,-.050):tube('Scarf | knot fold',lambda t:V((x+.05*t,.415+.026*sin(pi*t),.990-.15*t)),lambda t:.008+.012*rr(t),'crease',9,7)
    for k,(dx,dz) in enumerate(((0,0),(.075,.05))):
        tube('Scarf | tail',curve([(.20,-.20,.97),(.31+dx*.7,-.30,.90+dz),(.37+dx*.7,-.37,.77+dz),(.39+dx*.7,-.40,.60+dz*1.4)]),lambda t:(.034+.012*t,.052+.034*sin(pi*min(1,t*.85+.1)))if t<.985 else (.02,.05),'scarf' if k==0 else 'crease',20,11,(1,0,0))
    for s,side in ((-1,'L'),(1,'R')):
        part='Paw'+side
        path=curve([(s*.300,.0,.905),(s*.455,.012,.785),(s*.585,.028,.62),(s*.655,.040,.44)])
        def dye(i,j):
            a=(j+.5)*TAU/26
            return 'pale' if -s*cos(a)*.55-sin(a)*.84>.30 and i>2 else 'fur'
        tube('Flipper | felt',path,lambda t:(.092*(.80+.20*sin(pi*t))*sqrt(max(.01,1-t**6)),(.105+.066*sin(pi*min(1,.10+t*.80)))*sqrt(max(.01,1-t**5))),dye,26,26,(1,0,0))
    part='Tail'
    for x in (-.09,0,.09):feather('Tail | feather',[(x*.6,-.30,.44),(x,-.50,.37),(x*1.3,-.64,.30)],.074,.054,'fur',(0,0,1))
else:
    part='Head'
    beak(1.420,.130,.118,.170,1.22)
    # Three-fingered tufts sweep out from the brow.
    for s in (-1,1):
        for x,y,z,w in ((.60,-.08,1.985,.070),(.735,-.11,1.905,.074),(.780,-.12,1.800,.070),(.66,-.13,1.715,.058)):
            feather('Ear | tuft',[(s*.34,-.02,1.735),(s*.52,-.04,1.785),(s*x,y,z)],w,.064,'fur',(0,1,0))
    # Scalloped tawny feathers frame the mask.
    for s in (-1,1):
        for i in range(13):
            k=i/12
            t=2.42-3.18*k
            a=.60+.60*cos(t);z=1.43+.285*sin(t)
            if a>1.45:continue
            p=front_at(s*a,z);q=front_at(s*(a+.31*cos(t)+.05),z+.150*sin(t)-.02)
            n=(skull(s*a+.02,z)-skull(s*a-.02,z)).cross(skull(s*a,z+.02)-skull(s*a,z-.02)).normalized()
            if n.y<0 and abs(a)<1.3:n=-n
            if n.dot(V((p.x,p.y,0)))<0:n=-n
            tube('Mask | feather',lambda u:p.lerp(q,u)+n*(.010+.022*sin(pi*u*.8)+(.028 if z<1.62 else .012)*u*u),lambda u:(.020*(1-u)**.5+.003,.004+.078*sin(pi*min(1,.30+u*.70))**.8),'tawny' if i%2 else 'amber',14,12,n)
    for s,side in ((-1,'L'),(1,'R')):
        part='Boot'+side
        toes(s,s*.185,'foot','claw',.072,.165,.064,spread=.46)
    part='Body'
    rows=[(.165,.02,.02,.0),(.18,.20,.17,.0),(.235,.345,.290,.01),(.34,.440,.375,.025),(.48,.480,.410,.03),(.62,.465,.395,.025),(.76,.420,.350,.015),(.90,.365,.300,.005),(1.04,.31,.25,.0)]
    skin=on_egg(rows)
    def coat(p,rng):
        a=abs(atan2(p.x/.48,(p.y-.02)/.41));fray=rng.gauss(0,.03)
        edge=.80*sqrt(max(0,1-((p.z-.50)/.42)**2))+.045*sin(p.z*46)
        if a<edge+fray:return 'f6dab6' if rng.random()>.2 else 'ecc79d'
        return '6e5246'
    tint(egg('Belly | felt',rows,power=1.),coat)
    # Breast feathers: scalloped rows that lift off the cream.
    for r,(z,count,wide) in enumerate(((.655,4,.17),(.565,5,.165),(.475,4,.17))):
        for j in range(count):
            a=(j-(count-1)/2)*.235
            if abs(a)>.68:continue
            tube('Belly | scallop',lambda t:skin(a+wide*.80*cos(pi+pi*t),z-.056*sin(pi*t),.004),lambda t:(.004+.007*rr(t),.004+.020*rr(t)),'down',11,7)
    # Short cape, open at the front, with a rolled collar.
    def cape(u,t,lift=0.):
        a=.50+.20*t*t+(TAU-1.0-.40*t*t)*u
        k=t**.70
        round_=abs(cos((a-pi)/2))
        w=.330+.420*k+lift;d=.262+.315*k+lift
        end=min(u,1-u)
        drop=.56*t**1.25-.10*t*bell(end/.10)
        return V((sin(a)*w,cos(a)*d+.000,1.005-.03*t-drop+.012*cos(9*a)*t))
    thick(surface('Cape | cloth',[[cape(j/72,i/14) for j in range(73)] for i in range(15)],'cape',False,False),.022)
    tube('Cape | hem roll',lambda u:cape(u,1.,.0),.016,'fold',90,7,(0,0,1))
    count=30
    for j in range(count):
        a,b=(j+.06)/count,(j+.90)/count
        tube('Cape | gold dash',lambda t:cape(a+(b-a)*t,.875,.010),(.036,.004),'gold',4,7,(0,0,1),level=0)
    for s in (0,1):
        for j in range(6):
            t0=.18+.115*j
            tube('Cape | front dash',lambda t:cape(abs(s-.018),t0+.098*t,.010),(.005,.028),'gold',3,7,level=0)
    leafy(lambda u,v:cape(.175+u*.34-v*.10,.50-v*1.40,.016),.250,'gold',2)
    leafy(lambda u,v:cape(.825+u*.34+v*.10,.50-v*1.40,.016),.250,'gold',2)
    path=curve([(.045,.335,.905),(.20,.330,.955),(.36,.17,1.005),(.385,-.06,1.02),(.24,-.29,1.02),(0,-.355,1.02),(-.24,-.29,1.02),(-.385,-.06,1.02),(-.36,.17,1.005),(-.20,.330,.955),(-.045,.335,.905)])
    tube('Cape | rolled collar',path,lambda t:(.034+.066*rr(t)**.6,.028+.052*rr(t)**.6),'cape',70,12,(0,0,1))
    tube('Cape | collar fold',lambda t:path(.08+.84*t)+V((0,0,-.040)),lambda t:.012+.022*rr(t),'fold',60,8,(0,0,1))
    # Compass hangs where the cape closes.
    q=V((0,.985,.17)).normalized();x=V((1,0,0));y=q.cross(x)*-1
    if y.z<0:y=-y
    c=V((-.02,.480,.775))
    def dial(r,a,h):return c+(x*cos(-a)+y*sin(-a))*r*1.12+q*h
    surface('Compass | case',[[dial(r,TAU*j/40,h) for j in range(40)] for r,h in ((.02,-.040),(.105,-.040),(.128,-.022),(.134,.004),(.126,.028),(.106,.034),(.094,.020),(.092,.006))],'brass',caps=False)
    surface('Compass | face',[[dial(r,TAU*j/32,h) for j in range(32)] for r,h in ((.094,.010),(.05,.012),(.003,.012))],'dial',caps=False)
    for j in range(8):
        a=TAU*j/8;long=.090 if j%2==0 else .062
        tube('Compass | star',lambda t:dial(long*t,a+pi/2,.018),lambda t:(.005,.0205*(1-t)+.001),'point',5,6,q,level=0)
    oval('Compass | pin',dial(0,0,.022),(.012,.010,.012),'brass',n=8)
    tube('Compass | ring',lambda t:c+y*.188+x*.044*cos(TAU*t)+y*.044*sin(TAU*t),.016,'brass',24,8,loop=True)
    oval('Compass | stem',c+y*.150,(.026,.022,.024),'brass',n=10)
    # Satchel on a strap across the breast.
    tube('Satchel | strap',curve([(-.24,.225,.90),(-.10,.385,.735),(.10,.445,.60),(.29,.385,.50)]),(.012,.034),'hide',24,8,(0,1,0))
    turn=Euler((.05,0,-.50)).to_matrix();c1=V((.345,.385,.405))
    oval('Satchel | bag',c1,(.205,.112,.165),'bag',(.05,0,-.50),power=.34,n=24)
    oval('Satchel | flap',c1+turn@V((0,.020,.058)),(.220,.112,.100),'flap',(.05,0,-.50),power=.40,n=24)
    stitches('Satchel | flap seam',lambda t:c1+turn@V((.155*(2*t-1),.126-.014*(2*t-1)**2,.012+.028*(2*t-1)**2)),16,.0042)
    stitches('Satchel | base seam',lambda t:c1+turn@V((.145*(2*t-1),.102,-.105)),14,.0040)
    button(c1+turn@V((0,.142,.000)),.050)
    tube('Satchel | side ring',lambda t:c1+turn@V((-.185+.030*cos(TAU*t),.030,.075+.036*sin(TAU*t))),.011,'brass',18,7,loop=True)
    for s,side in ((-1,'L'),(1,'R')):
        part='Paw'+side
        tube('Wing | arm',curve([(s*.33,.0,.90),(s*.455,.0,.74),(s*.525,.0,.53)]),lambda t:(.070+.012*t,.120+.045*sin(pi*t)),'fur',16,16,(1,0,0))
        for y0,y1,z1,w in ((.105,.150,.330,.066),(.035,.060,.265,.070),(-.040,-.040,.270,.070),(-.110,-.140,.330,.064)):
            feather('Wing | finger',[(s*.480,y0*.6,.66),(s*.560,y0,.48),(s*.585,y1,z1)],w,.050,'fur')
    part='Tail'
    for x,z in ((-.13,.20),(.13,.20),(0,.17),(.05,.27)):feather('Tail | feather',[(x*.4,-.24,.42),(x,-.44,.31),(x*1.5,-.63,z)],.088,.048,'fur',(0,0,1))
