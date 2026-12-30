extends RefCounted
## Rebuild the sloped strip between the two grass rings from art/build.py.
## Keep the cap, the lower attachment points and the collision polygon.
var high:float
var inner:Array[Vector3]=[]
var outer:Array[Vector3]=[]
var center:=Vector3.ZERO

func prepare(vertices:PackedVector3Array)->bool:
	high=vertices[0].y
	for v in vertices:high=maxf(high,v.y)
	for v in vertices:
		var ring:=inner if high-v.y<.01 else outer
		if not ring.has(v):ring.append(v)
	if inner.size()!=96 or outer.size()!=96:return false
	for v in inner:center+=v
	center/=inner.size()
	for ring in [inner,outer]:ring.sort_custom(by_angle)
	# Match the first pair across the angular wrap.
	var best:=0
	for i in outer.size():
		if inner[0].distance_squared_to(outer[i])<inner[0].distance_squared_to(outer[best]):best=i
	for i in best:outer.push_back(outer.pop_front())
	return true

func by_angle(a:Vector3,b:Vector3)->bool:
	return atan2(a.z-center.z,a.x-center.x)<atan2(b.z-center.z,b.x-center.x)

func emit(st:SurfaceTool):
	var length:=0.
	for i in inner.size():length+=inner[i].distance_to(inner[i-1])
	var scale:=roundf(length*5.)/(length*5.)
	var run:=0.
	for i in inner.size():
		var j:=(i+1)%inner.size()
		var next:=run+inner[i].distance_to(inner[j])*scale
		for row in 6:
			for corner in [0,2,1,2,3,1]:
				var right:bool=corner%2==1
				var k:=j if right else i
				var u:=next if right else run
				var r:int=row+(corner>>1)
				var tangent:=(inner[(k+1)%inner.size()]-inner[k-1]).normalized()
				var out:=Vector3(tangent.z,0,-tangent.x)
				var lip:=inner[k]
				var foot:=outer[k]
				var wave:=.012*sin(u*3.)+.005*cos(u*8.)
				var point:Vector3=[lip-out*.19-Vector3.UP*.008,lip-out*.125+Vector3.UP*.008,lip-out*.044+Vector3.UP*.021,lip+Vector3.UP*.022,lip.lerp(foot,.55)+Vector3.UP*.049,foot+out*.013+Vector3.UP*.034,foot][r]
				var angle:float=[0.,0.,.02,.14,.47,1.1,1.49][r]
				point.y+=wave*sin(PI*r/6.)
				st.set_normal(Vector3.UP*cos(angle)+out*sin(angle))
				st.set_uv(Vector2(u,1.+[.25,.185,.104,.06,.015,-.036,-.08][r]))
				st.add_vertex(point)