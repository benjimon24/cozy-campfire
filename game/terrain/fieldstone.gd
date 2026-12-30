extends RefCounted
## Decorative relief is emitted into the existing chunk. No individual bodies
## or saved instances. UV.x selects the material, UV.y carries dye variation.
var rng:=RandomNumberGenerator.new()
var mesh:SurfaceTool
var right:Vector3
var front:Vector3
const UP=Vector3.UP

# Each face starts in flat coordinates. On convex returns the two
# adjoining edges share a quarter-circle and stagger the joint by course.
var origin:Vector3
var wrap_start:=false
var wrap_end:=false
var incline:=Vector3.ZERO
var run:=0.
var clearance:=0.
var upper_course:=false

# Both chunks evaluate the same joint from its world position. Only
# bridge a cell boundary when both sides have a matching exposed face.
func joint_offset(bank,point:Vector3,axis:Vector3,high:float,low:float)->float:
	var out:=axis.cross(Vector3.DOWN)
	for side in [-.5,.5]:
		var mid:Vector3=point+axis*side
		var inside:Vector2i=bank.cell(mid-out*.5)
		var outside:Vector2i=bank.cell(mid+out*.5)
		if bank.spans.has(inside) or bank.spans.has(outside):return 0.
		if bank.base(inside)!=high or bank.base(outside)!=low:return 0.
	return .125+.047*sin(point.x*7.1+point.z*4.3)

func build(st:SurfaceTool,bank,start:Vector3,end:Vector3,low:float,high:float):
	mesh=st
	var axis:=end-start
	origin=start
	wrap_start=not bank.rounded(start).is_equal_approx(start)
	wrap_end=not bank.rounded(end).is_equal_approx(end)
	var first_shift:=.198 if wrap_start else joint_offset(bank,start,axis,high,low)
	var last_shift:=.198 if wrap_end else joint_offset(bank,end,axis,high,low)
	for tier in range(roundi(low/1.5),roundi(high/1.5)):
		var floor_y:=1.5*tier
		rng.seed=hash(Vector3i(roundi((start.x+end.x)*2),tier,roundi((start.z+end.z)*2)))
		var split:=rng.randf_range(.56,.805)
		var cut:=rng.randf_range(.37,.63)
		for row in 2:
			var bottom:=0. if row==0 else split
			var top:=split if row==0 else minf(1.421,high-floor_y-.104)
			var joint:=cut if row==0 else clampf(cut+(.19 if cut<.5 else -.19),.32,.68)
			var stagger:=1. if (tier+row)%2 else -1.
			var left:=stagger*first_shift
			var last:=1.+stagger*last_shift
			var bounds:=[left,clampf(joint,left+.36,last-.36),last]
			if (rng.randf()<.21 and last-left<1.1) or last-left<.73:bounds=[left,last]
			for i in bounds.size()-1:
				var a:Vector3=start+axis*bounds[i]
				var b:Vector3=start+axis*bounds[i+1]
				right=axis
				front=right.cross(Vector3.DOWN)
				var center:Vector3=(a+b)*.5
				center.y=floor_y+(bottom+top)*.5
				relief(center-front*.028,a.distance_to(b)*.551+.024,(top-bottom)*.546,rng.randf_range(.117,.19),10,rng.randf(),rng.randf_range(-.12,.12))
		right=axis
		front=axis.cross(Vector3.DOWN)
		var nest:Vector3=start+axis*cut
		nest.y=floor_y+split+.067*sin(start.x*3.+start.z)
		if rng.randf()<.68:
			for n in rng.randi_range(3,7):
				var at:=nest+right*rng.randf_range(-.19,.19)+UP*rng.randf_range(-.1,.09)
				relief(at+front*.067,rng.randf_range(.06,.145),rng.randf_range(.055,.11),.066,11,rng.randf(),0.)
			if rng.randf()<.69:rosette(nest+front*.14)

	wrap_start=false
	wrap_end=false

# Fit two courses into the wedge. A single low stone at the toe
# gives way to a second row as soon as there is space under the slope.
func support(st:SurfaceTool,at:Vector3,dz:Vector3,out:Vector3,stairs:bool):
	mesh=st
	origin=at
	run=dz.length()
	incline=dz/run
	front=out
	right=Vector3.DOWN.cross(front)
	clearance=.145 if stairs else .089
	rng.seed=hash(Vector3i(roundi(at.x*2),roundi(at.y*2),roundi(at.z*2)))
	for row in 2:
		upper_course=row==1
		var cursor:=.12 if row==0 else run*.39
		while cursor<run-.001:
			var next:=cursor+rng.randf_range(.43,.72)
			if run-next<.32:next=run
			var mid:=(cursor+next)*.5
			var lower:=-.08 if row==0 else .596
			var upper:=.642 if row==0 else 1.5
			var center:=at+incline*mid+UP*(upper+lower)*.5
			relief(center-front*.024,(next-cursor)*.56+.02,(upper-lower)*.554,rng.randf_range(.132,.18),10,rng.randf(),rng.randf_range(-.072,.072))
			cursor=next
	incline=Vector3.ZERO
	var nest:=at+dz*rng.randf_range(.72,.82)+UP*.61
	for i in 5:
		var root:=nest+right*rng.randf_range(-.18,.18)+UP*rng.randf_range(-.04,.04)
		relief(root+front*.078,rng.randf_range(.07,.14),.079,.065,11,rng.randf(),0.)
	if rng.randf()<.32:rosette(nest+front*.144)

func rosette(at:Vector3):
	for i in 6:
		var angle:=TAU*i/6.+rng.randf_range(-.23,.23)
		var ray:=right*cos(angle)+UP*sin(angle)
		relief(at+ray*.118,.154,.066,.062,12,rng.randf(),angle)
	var gold:=rng.randf()<.4
	for i in rng.randi_range(2,3):
		var center:=at+front*.054+right*(i-.8)*.15+UP*rng.randf_range(-.035,.114)
		for j in 5:
			var angle:=TAU*j/5.+i
			var ray:=right*cos(angle)+UP*sin(angle)
			relief(center+ray*.056,.05,.035,.021,14 if gold else 13,.5,angle)
		relief(center+front*.014,.031,.031,.021,14,.3,0.)

# Unequal lobes and softened corners make a shallow, irregular stone dome.
func relief(center:Vector3,w:float,h:float,depth:float,id:int,dye:float,angle:float):
	var x:=right*cos(angle)+UP*sin(angle)
	var y:=UP*cos(angle)-right*sin(angle)
	var stone:=id==10
	var steps:=16 if stone else 6
	var power:=rng.randf_range(.51,.73) if stone else 1.
	var phase:=dye*TAU
	var previous:=PackedVector3Array()
	var normals:=PackedVector3Array()
	mesh.set_uv(Vector2(id,dye))
	mesh.set_uv2(Vector2.ZERO)
	for ring in ([Vector2(1.,-.18),Vector2(.95,.46),Vector2(.76,.83),Vector2(.43,.97)] if stone else [Vector2(1.,-.25),Vector2(.76,.76)]):
		var points:=PackedVector3Array()
		var ns:=PackedVector3Array()
		for i in steps:
			var t:=TAU*i/steps
			var u:=cos(t)
			var v:=sin(t)
			var warp:=1.+.072*sin(3.*t+phase)+.045*cos(5.*t-phase)
			var lateral:=x*w*signf(u)*pow(absf(u),power)+y*h*signf(v)*pow(absf(v),power)
			points.append(center+lateral*ring.x*warp+front*depth*ring.y)
			ns.append(((x*u*depth/w+y*v*depth/h)*ring.x+front*maxf(.04,ring.y)).normalized())
		if not previous.is_empty():
			for i in steps:
				var j:=(i+1)%steps
				vertex(previous[i],normals[i])
				vertex(previous[j],normals[j])
				vertex(points[i],ns[i])
				vertex(points[i],ns[i])
				vertex(previous[j],normals[j])
				vertex(points[j],ns[j])
		previous=points
		normals=ns
	for i in steps:
		vertex(previous[i-1],normals[i-1])
		vertex(previous[i],normals[i])
		vertex(center+front*depth,front)

func vertex(point:Vector3,normal:Vector3):
	if wrap_start or wrap_end:
		var t:=(point-origin).dot(right)
		var sign_x:=-1. if t<.5 else 1.
		var inset:=t if t<.5 else 1.-t
		if inset<.41 and (wrap_start if t<.5 else wrap_end):
			var theta:=sign_x*(.41-inset)*PI/.41*.25
			var radial:=front*cos(theta)+right*sin(theta)
			var pivot:=origin+right*(.41 if t<.5 else .59)-front*.41
			var mapped:=pivot+radial*(.41+(point-origin).dot(front))
			mapped.y=point.y
			point=mapped
			normal=normal.rotated(UP,-theta)
	elif incline!=Vector3.ZERO:
		var t:=(point-origin).dot(incline)
		var roof:=clampf(t/run,0.,1.)*1.5-clearance
		var y:=point.y-origin.y
		# Ease the joint down toward the toe so thin wedge stones
		# retain rounded shoulders instead of clipping against a plane.
		var joint:=minf(.62,.19+.34*roof)
		var top:=minf(roof,joint+.028)
		if upper_course:
			var bottom:=minf(roof-.008,joint-.028)
			point.y=origin.y+lerpf(bottom,roof,clampf((y-.596)/.904,-.046,1.))
		else:
			point.y=origin.y+lerpf(-.075,top,clampf((y+.08)/.722,0.,1.))
	mesh.set_normal(normal)
	mesh.add_vertex(point)
