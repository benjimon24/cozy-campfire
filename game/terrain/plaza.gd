extends RefCounted
## Ring-laid pavers for a round square, from references/drafts/village/02-town-hall-square.png.
## Each stone belongs to one half-metre finish cell, so painting or erasing a
## cell in the editor adds or lifts whole stones and the rim stays round.
const RADIUS:=8.5
const RIM:=8.08
const DISC:=1.
const EMBLEM:=1.74
const BASE:=.05
const UP:=Vector3.UP
# Dye above 1 picks a fixed colour: cream, terracotta, olive.
const CREAM:=1.1
const CLAY:=1.2
const SPRIG:=1.3
const MORTAR:=1.4
var center:=Vector2.ZERO
var stones:={}
var rng:=RandomNumberGenerator.new()

func _init(at:Vector2):
	center=at
	rng.seed=41
	ring(0,DISC,1.36,19,CLAY,.004)
	ring(1,1.36,EMBLEM,19,CREAM,.004)
	var courses:=13
	for i in courses:
		var inner:=lerpf(EMBLEM,RIM,i/float(courses))
		var outer:=lerpf(EMBLEM,RIM,(i+1)/float(courses))
		ring(i+2,inner,outer,maxi(9,roundi(TAU*(inner+outer)*.5/.72)),-1.,.02)
	ring(20,RIM,RADIUS,64,-2.,.0,.03)
	add(center,{"disc":true})

func covers(p:Vector3)->bool:
	return Vector2(p.x,p.z).distance_to(center)<RADIUS+.2

func add(at:Vector2,stone:Dictionary):
	var key:=Vector2i(floori(at.x*2.),floori(at.y*2.))
	if not stones.has(key):stones[key]=[]
	stones[key].append(stone)

# Hand-laid courses wander a little, except beside the emblem and the border.
func wander(r:float,a:float)->float:
	var free:=smoothstep(EMBLEM,EMBLEM+.9,r)*(1.-smoothstep(RIM-.6,RIM,r))
	return r+free*(.10*sin(3.*a+r*3.1)+.065*sin(8.*a-r*5.3)+.035*sin(17.*a+r*9.))

func ring(index:int,inner:float,outer:float,count:int,dye:float,wobble:float,lift:=0.):
	var joints:=[]
	var a:=rng.randf()*TAU
	var sizes:=[]
	var total:=0.
	for i in count:
		var s:=1. if dye>=0. or dye==-2. else rng.randf_range(.5,1.5)
		sizes.append(s)
		total+=s
	for s in sizes:
		joints.append([a+rng.randf_range(-wobble,wobble)*3./inner,a+rng.randf_range(-wobble,wobble)*3./outer])
		a+=TAU*s/total
	for i in count:
		var next:Array=joints[(i+1)%count].duplicate()
		if i==count-1:next=[next[0]+TAU,next[1]+TAU]
		var tone:=dye
		if dye==-1.:tone=rng.randf()*.99
		if dye==-2.:tone=rng.randf_range(.45,.99)
		var stone:={"r":[inner,outer],"a":joints[i],"b":next,"dye":tone,"high":rng.randf_range(.036,.056)+lift,"turn":rng.randf()}
		var mid:float=(joints[i][0]+joints[i][1]+next[0]+next[1])*.25
		# The border answers to the painted cell just inside it.
		var reach:=(inner+outer)*.5-(.2 if dye==-2. else 0.)
		add(center+Vector2(cos(mid),sin(mid))*reach,stone)

# u runs along the course and v outward, both 0 to 1.
func spot(stone:Dictionary,u:float,v:float)->Vector3:
	var a:float=lerpf(lerpf(stone.a[0],stone.b[0],u),lerpf(stone.a[1],stone.b[1],u),v)
	var r:float=lerpf(wander(stone.r[0],a),wander(stone.r[1],a),v)
	return Vector3(center.x+cos(a)*r,0,center.y+sin(a)*r)

func draw(tool:SurfaceTool,key:Vector2i,height:float):
	for stone in stones.get(key,[]):
		if stone.has("disc"):disc(tool,height)
		else:paver(tool,stone,height)

func paver(tool:SurfaceTool,stone:Dictionary,height:float):
	var depth:float=stone.r[1]-stone.r[0]
	var length:float=(stone.b[0]-stone.a[0])*(stone.r[0]+stone.r[1])*.5
	var base:=UP*(height+BASE)
	# A joint of mortar under the full footprint keeps the paving watertight.
	tool.set_uv(Vector2(28,MORTAR))
	var last:=[spot(stone,0,0)+base,spot(stone,0,1)+base]
	for i in 3:
		var u:=(i+1)/3.
		var edge:=[spot(stone,u,0)+base,spot(stone,u,1)+base]
		face(tool,last[0],last[1],edge[1],UP,UP,UP)
		face(tool,last[0],edge[1],edge[0],UP,UP,UP)
		last=edge
	tool.set_uv(Vector2(28,stone.dye))
	var bands:=[]
	var corner:=minf(.1,minf(depth,length)*.3)*lerpf(.75,1.1,stone.turn)
	for band in [Vector2(.013,-.004),Vector2(.016,.5*stone.high),Vector2(.036,.84*stone.high),Vector2(.095,stone.high)]:
		var points:=[]
		for q in outline(length,depth,band.x,corner):
			points.append(spot(stone,q.x/length,q.y/depth)+base+UP*band.y)
		bands.append(points)
	var middle:Vector3=spot(stone,.5,.5)+base+UP*(stone.high+.003)
	var n:int=bands[0].size()
	var slopes:=[.1,.4,1.1,5.]
	for i in n:
		var j:=(i+1)%n
		var out_i:Vector3=(bands[0][i]-middle).slide(UP).normalized()
		var out_j:Vector3=(bands[0][j]-middle).slide(UP).normalized()
		for b in 3:
			var ni:Vector3=(out_i+UP*slopes[b]).normalized()
			var nj:Vector3=(out_j+UP*slopes[b]).normalized()
			var mi:Vector3=(out_i+UP*slopes[b+1]).normalized()
			var mj:Vector3=(out_j+UP*slopes[b+1]).normalized()
			face(tool,bands[b][i],bands[b][j],bands[b+1][j],ni,nj,mj)
			face(tool,bands[b][i],bands[b+1][j],bands[b+1][i],ni,mj,mi)
		face(tool,bands[3][i],bands[3][j],middle,(out_i+UP*7.).normalized(),(out_j+UP*7.).normalized(),UP)

# Rounded rectangle inset from the shared joint.
func outline(length:float,depth:float,inset:float,corner:float)->Array:
	var points:=[]
	var r:=maxf(corner-inset*.4,.01)
	for row in [[length-inset-r,depth-inset-r,0.],[inset+r,depth-inset-r,1.],[inset+r,inset+r,2.],[length-inset-r,inset+r,3.]]:
		for i in 4:
			var a:float=PI*.5*(row[2]+i/3.)
			points.append(Vector2(row[0]+cos(a)*r,row[1]+sin(a)*r))
	return points

func disc(tool:SurfaceTool,height:float):
	var at:=Vector3(center.x,height+BASE,center.y)
	var n:=48
	tool.set_uv(Vector2(28,CREAM))
	for i in n:
		var a:=Vector3(cos(TAU*i/n),0,sin(TAU*i/n))
		var b:=Vector3(cos(TAU*(i+1)/n),0,sin(TAU*(i+1)/n))
		var rows:=[Vector3(DISC,0,.2),Vector3(DISC-.012,.02,.6),Vector3(DISC-.04,.032,6.)]
		for r in 2:
			var p:Vector3=rows[r]
			var q:Vector3=rows[r+1]
			face(tool,at+a*p.x+UP*p.y,at+b*p.x+UP*p.y,at+b*q.x+UP*q.y,(a+UP*p.z).normalized(),(b+UP*p.z).normalized(),(b+UP*q.z).normalized())
			face(tool,at+a*p.x+UP*p.y,at+b*q.x+UP*q.y,at+a*q.x+UP*q.y,(a+UP*p.z).normalized(),(b+UP*q.z).normalized(),(a+UP*q.z).normalized())
		face(tool,at+a*(DISC-.04)+UP*.032,at+b*(DISC-.04)+UP*.032,at+UP*.034,UP,UP,UP)
	# Oak sprig inlaid with its stem toward the viewer.
	tool.set_uv(Vector2(28,SPRIG))
	var top:=at+UP*.0375
	var fork:=Vector3(0,0,.38)
	leaf(tool,top+fork,Vector3(.02,0,-1.),1.12,.27)
	leaf(tool,top+fork,Vector3(-1.,0,-.62),.8,.16)
	leaf(tool,top+fork,Vector3(1.,0,-.66),.8,.16)
	leaf(tool,top+Vector3(.02,0,.66),Vector3(-.05,0,-1.),.34,.03)

func leaf(tool:SurfaceTool,root:Vector3,way:Vector3,length:float,wide:float):
	var along:=way.normalized()
	var side:=along.cross(UP)
	if wide>.05:
		tool.set_uv(Vector2(28,CREAM))
		for v in [.3,.46,.62]:
			for s in [-1.,1.]:
				var from:Vector3=root+along*length*v+UP*.0025
				vein(tool,from,from+(along*.10+side*s*wide*.62))
		vein(tool,root+along*length*.14+UP*.0025,root+along*length*.86+UP*.0025)
		tool.set_uv(Vector2(28,SPRIG))
	var last:=[root,root]
	for i in range(1,29):
		var t:=i/28.
		var lobes:=(.87+.15*cos(t*TAU*3.+.3)) if wide>.05 else 1.
		var w:=wide*pow(maxf(0.,sin(PI*pow(t,.8))),.62)*lobes
		if wide>.05 and t<.13:w=minf(w,.028)
		var mid:=root+along*length*t
		var edge:=[mid-side*w,mid+side*w]
		face(tool,last[0],last[1],edge[1],UP,UP,UP)
		face(tool,last[0],edge[1],edge[0],UP,UP,UP)
		last=edge

func vein(tool:SurfaceTool,a:Vector3,b:Vector3):
	var side:=(b-a).cross(UP).normalized()*.009
	face(tool,a-side,a+side,b+side*.4,UP,UP,UP)
	face(tool,a-side,b+side*.4,b-side*.4,UP,UP,UP)

func face(tool:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,na:Vector3,nb:Vector3,nc:Vector3):
	if (b-a).cross(c-a).dot(na+nb+nc)<0.:
		var swap:=b
		b=c
		c=swap
		swap=nb
		nb=nc
		nc=swap
	tool.set_uv2(Vector2.ZERO)
	for row in [[a,na],[c,nc],[b,nb]]:
		tool.set_normal(row[1])
		tool.add_vertex(row[0])
