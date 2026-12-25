# Shell Cove. Keep the tide contour in sync with river.gdshader.
group='CoveSand'
bm=batches[group]
center=bm.verts.new((59,0,0))
for i in range(1,27):
    ring=[]
    for j in range(128):
        a=j*pi/64
        t=i/24*(1+.036*sin(5*a+59)+.028*cos(8*a)+.012*sin(13*a))
        ring.append(bm.verts.new((59+17*t*cos(a),9.35*t*sin(a),min(0,24-i)*.41)))
    for j in range(128):
        f=bm.faces.new((prev[j-1],ring[j-1],ring[j],prev[j]) if i>1 else (center,ring[j-1],ring[j]))
        f.material_index=paint('ffda98' if i<=22 else 'efbd80' if i<=24 else 'd69d67')
    if i==24: layout['banks'].append([(v.co.x,v.co.y) for v in ring])
    prev=ring
group='Shell Cove'
for j in range(26):
    block((36.6+j*.29,0,.014),(.278,2.36,.16),[oak,'da995b','bf7642'][j%3])
for side in [-1.1,1.1]:
    for j in range(6):
        x=36.6+j*1.45
        timber((x,side,-.82),(x,side,.86),.121,.105,wood)
        timber((x,side,.64),(x,side,.76),.128,.128,cream)
        if j:
            for k in range(6):
                def rope(n):return (x-1.45*n/6,side,.69-.16*sin(n*pi/6))
                timber(rope(k),rope(k+1),.037,.037,cream)
for i,(x,y) in enumerate([(46,3),(47,-3),(50,5),(54,-5),(56,-6),(59,6),(64,5),(68,-4),(71,2)]):
    group=prop(f'Palm{i}','orchard',x,y,[.92,4,.92])
    h=r(2.55,3.9)
    for j in range(11):
        def trunk(t):return Vector((x+.52*sin(t*2+i)-.52*sin(i),y,h*t))
        timber(trunk(j/11),trunk((j+1)/11),.226-.007*j,.185-.007*j,['b47a4c','d0955e'][j%2])
    top=trunk(1)
    for j in range(12):
        a=j*.524+i+.093*sin(j*11)
        u=Vector((cos(a),sin(a),0))
        v=Vector((-sin(a),cos(a),0))
        c=['328563','589c4a','89b949','39855a'][j%4]
        def frond(t):return top+u*t*(2.45-.71*(j%3)/2)+Vector((0,0,.68*sin(pi*t)+(.57*(j%3)-.93)*t))
        for k in range(9):
            p,q=frond(k/9),frond((k+1)/9)
            timber(p,q,.045,.036,'94b949',6)
            for side in [-1,1]:
                # Folded leaflets with a raised midrib and pointed, drooping tips
                bm=batches[group]
                width=(.14+.48*sin(pi*(k+.5)/9))*(1-.16*(k%3==1))
                tip=q+v*side*width+u*.23-Vector((0,0,.17+.14*k/9))
                mid=(p+tip)*.5+Vector((0,0,.047))
                verts=[bm.verts.new(z) for z in [p,q,q.lerp(tip,.72)+u*.114,tip,p.lerp(tip,.69)-u*.088,mid]]
                for n in range(5):
                    tri=[verts[n],verts[(n+1)%5],verts[5]]
                    f=bm.faces.new(tri if side==1 else tri[::-1])
                    f.material_index=paint(c if n<3 else ['449963','74b54a','a2c953','488e49'][j%4])
                    f=bm.faces.new([bm.verts.new(z.co-Vector((0,0,.008))) for z in (tri[::-1] if side==1 else tri)])
                    f.material_index=paint(c)
        if j%3==0:shape(top+u*.21-Vector((0,0,.14)),(.36,.36,.46),wood)
for i,(x,y) in enumerate([(51,-1),(61,3),(65,-2)]):
    group=prop(f'Parasol{i}','crate',x,y,[.42,4.05,.42])
    timber((x,y,0),(x,y,4.11),.068,.052,oak)
    for j in range(12):
        a=j*pi/6
        shape((x+.72*cos(a),y+.72*sin(a),3.67),(1.89,.8,.23),cream if j%2 else ['e86648','309996','ef9531'][i],(0,.33,a))
    shape((x,y,4.04),(.25,.25,.26),wood)
    for j in range(12):
        a=j*pi/6
        shape((x+1.44*cos(a),y+1.44*sin(a),3.356),(.23,.78,.38),cream if j%2 else ['e86648','309996','ef9531'][i],(0,.1,a))
    for j in [-1,1]:
        X,Y=x+j*.82,y-.86
        group=prop(f'Deck{i}_{j}','stool',X,Y,[1.35,.65,1.])
        block((X,Y,.28),(1.28,.94,.2),oak)
        for k in [-.49,.49]:
            block((X+k,Y,.14),(.15,.76,.28),wood)
        shape((X,Y,.47),(1.51,1.12,.38),'ed8654' if j==1 else '52a8aa')
        shape((X,Y+.42,.76),(1.42,.36,.98),cream,(-.18,0,0))
group=prop('Beacon','crate',70,4,[2.55,6,2.55])
for j in range(5):
    timber((70,4,j),(70,4,j+1),1.32-j*.102,1.218-j*.102,cream if j%2==0 else 'cf5037',32)
timber((70,4,5),(70,4,5.25),1.28,1.28,'305062',32)
timber((70,4,5.25),(70,4,6.25),.72,.72,'ffca58',16)
for j in range(8):
    x,y=70+.72*cos(j*pi/4),4+.72*sin(j*pi/4)
    timber((x,y,5.25),(x,y,6.25),.06,.06,dark)
timber((70,4,6.25),(70,4,7),1.1,.08,'c74832',24)
for k in range(20):
    a=k*pi/10
    x,y=70+1.18*cos(a),4+1.18*sin(a)
    timber((x,y,5.21),(x,y,5.66),.032,.032,dark)
    for h in [5.42,5.66]:
        timber((x,y,h),(70+1.18*cos(a+pi/10),4+1.18*sin(a+pi/10),h),.038,.038,dark)
for h in [2.62,3.91]:
    y=4-(1.32-.105*h)
    block((70,y,h),(.55,.165,.74),wood)
    block((70,y-.077,h),(.365,.082,.58),'ffe69e')
    block((70,y-.09,h-.38),(.72,.26,.106),cream)
shape((70,4,7),(.27,.27,.35),oak)
block((70,2.78,.85),(.96,.22,1.7),'315c65')
group='Shell Cove'
for j in range(230):
    a,t=r(0,2*pi),r(.46,.925)
    x,y=59+17*t*cos(a),9.35*t*sin(a)
    if j%13==0:
        for k in range(5):
            b=k*2*pi/5
            shape((x+.094*cos(b),y+.094*sin(b),.043),(.31,.11,.095),'ed7951',(0,0,b))
    else:shape((x,y,.018),(r(.09,.28),.106,.065),['ffe4ae','e8b174','fff1d5'][j%3],(0,0,a),detail=1)

# Windblown clumps, drift stones and beach daisies along the high tide line.
for i,(x,y) in enumerate([(45,-2),(48,4),(50,-5),(55,6),(59,-7),(62,6),(66,-5),(68,4),(72,-2),(73,2)]):
    group=prop(f'Dunes{i}','flowers',x,y,[1.48,.63,.91])
    for k in range(6):
        s=r(.28,.92)
        shape((x+r(-.77,.77),y+r(-.37,.37),.14*s),(1.12*s,.88*s,s),pick(['b58765','ba9273','ddad80','947e74']),(0,r(-.3,.3),r(0,pi)))
    for j in range(3):
        X,Y=x+r(-.84,.84),y+r(-.5,.5)
        for k in range(14):
            a=r(0,2*pi)
            shape((X+.17*cos(a),Y+.17*sin(a),r(.19,.39)),(.113,.08,r(.48,.91)),pick(['9eaa49','6c983d','bdbe4b']),(0,r(.27,.87),a))
        for k in range(5):
            a=k*2*pi/5
            shape((X+.09*cos(a),Y+.09*sin(a),.54),(.22,.12,.089),'fff5d0',(0,0,a))
        shape((X,Y,.57),(.15,.15,.132),'ffa41a')
    for j in range(3):
        X,Y=x+.74*cos(j*2.1),y+.46*sin(j*2.1)
        for k in range(7):
            a=k*2*pi/7+j
            shape((X+.17*cos(a),Y+.17*sin(a),.23),(.5,.195,.102),'608e41',(0,-.58,a))
        for k in range(5):
            a=k*2*pi/5
            shape((X+.115*cos(a),Y+.115*sin(a),.447),(.32,.205,.107),'f46848' if j%2 else 'ff9672',(0,-.37,a))
        shape((X,Y,.486),(.127,.127,.134),'ffcd4d')

# Reusable local-space models extracted by river.gd.
for group,c,edge in [('Scallop','eb725b','ffbf98'),('PearlShell','ffdbb9','fff9df'),('VioletShell','aa7cba','ffd1e5')]:
    for j in range(-5,6):
        a=j*.206
        length=.44-.003*j*j
        shape((sin(a)*length*.46,.16-cos(a)*length*.46,.061+.028*cos(a)),(.101,length,.135-.008*abs(j)),edge if j%2 else c,(.12,0,a))
        shape((sin(a)*length*.91,.16-cos(a)*length*.91,.055),(.096,.093,.078),edge)
    shape((0,.148,.076),(.24,.12,.145),c)
group='SandFort'
for j in range(-4,5):
    a=j*.224
    shape((.067*sin(a),-.215,.741+.065*cos(a)),(.035,.055,.186),cream if j%2 else 'fff6df',(0,a,0))
for x,y,h,rad in [(0,.14,.98,.32),(-.4,-.21,.52,.19),(.4,-.21,.52,.19)]:
    timber((x,y,0),(x,y,h),rad*1.23,rad,'d69956',28)
    timber((x,y,h-.11),(x,y,h),rad,rad*1.15,'f6c479',28)
    for k in range(8):
        a=k*pi/4
        block((x+rad*cos(a),y+rad*sin(a),h+.035),(.116,.113,.126),'fbd289',(0,0,a))
    shape((x,y-rad*1.07,h*.68),(.102,.078,.18),'965638')
block((0,-.24,.17),(.83,.26,.34),'e5ac68')
shape((0,-.38,.084),(.27,.09,.333),'875640')
timber((0,.14,.98),(0,.14,1.58),.021,.021,wood)
for j in range(9):
    block((.025+j*.042,.14+.032*sin(j*.67),1.446),(.072,.065,.275-.024*j),'eb503d')
for j in range(42):
    a=j*pi/21
    shape((.6*cos(a),.45*sin(a),.024),(.18,.16,.128),'efbb6f')
for group,c in [('Bream','e97862'),('Mackerel','4986a1'),('Sunfish','ffac36')]:
    shape((0,0,0),(.57,.19,.3),c)
    shape((0,-.016,-.054),(.48,.175,.18),cream)
    for side in [-1,1]:
        shape((.169,.088*side,.027),(.061,.03,.063),'271e28')
        shape((-.272,0,.057*side),(.212,.073,.104),c,(0,side*.62,0))
        shape((-.05,.092*side,0),(.166,.036,.092),c,(0,-.4,0))

group='ShellBasket'
for j in range(7):
    rad=.28+j*.014
    timber((0,0,j*.064),(0,0,j*.064+.069),rad,rad+.009,['b16935','e09345'][j%2],32)
    for k in range(28):
        a=k*pi/14+j*.11
        shape((rad*cos(a),rad*sin(a),j*.064+.036),(.066,.126,.076),['ffbd62','d58b46','efaa53'][k%3],(.14,0,a),detail=1)
for j in range(18):
    def loop(t):return (.36*cos(t*pi/18),0,.43+.41*sin(t*pi/18))
    timber(loop(j),loop(j+1),.033,.033,'aa6236')
for j in range(3):
    for k in range(-4,5):
        a=k*.21
        shape((.16*(j-1)+sin(a)*.082,.089*cos(j*4),.5+cos(a)*.083),(.055,.106,.24),'fff1d2' if k%2 else ['ff9069','ffd296','d497a4'][j],(0,a,0))
for k in range(6):
    x=.077*k-.17
    shape((x,-.25,.477),(.109,.375,.099),cream if k%2 else 'ef8464',(-.17,0,0))
    shape((x,-.407,.359),(.102,.083,.299),cream if k%2 else 'ef8464',(-.066,0,0))
