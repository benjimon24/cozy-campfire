extends Node3D
## Patch coordinates are centred on the lip. Positive Z runs downhill.
const ORIGIN=Vector3(32,0,-19)
const RISE=1.5
const FINISH=["Original","Grass","Earth","Cobble","Brick","Timber","Sand"]
const SHADER=preload("res://terrain/garden.gdshader")
var image:=Image.create(40,32,false,Image.FORMAT_R8)
var paint:=ImageTexture.create_from_image(image)
var tiles:Dictionary={}

func inside(p:Vector3, margin:=0.) -> bool:
	var q:=p-ORIGIN
	return absf(q.x)<=10.-margin and absf(q.z)<=8.-margin

func connector(q:Vector3,margin:=0.) -> bool:
	return absf(absf(q.x)-5.)<1.5+margin and q.z>=-margin and q.z<=4.+margin

func height(p:Vector3)->float:
	if not inside(p):return 0.
	var q:=p-ORIGIN
	if connector(q):return RISE*(1.-q.z/4.)
	return RISE if q.z<=0. else 0.

func walk(p:Vector3,m:float)->bool:
	var q:=p-ORIGIN
	if absf(q.x+2.)<1.-m and q.z>=7. and q.z<=12.3:return true
	if not inside(p,m+.15):return false
	if connector(q,m+.14):return absf(absf(q.x)-5.)<1.36-m
	return absf(q.z)>m+.13

func fits(p:Vector3,e:Vector2,angle:float)->bool:
	var x:=absf(cos(angle))*e.x+absf(sin(angle))*e.y
	var z:=absf(sin(angle))*e.x+absf(cos(angle))*e.y
	var q:=p-ORIGIN
	if absf(q.x)+x>9.6 or absf(q.z)+z>7.6 or absf(q.z)<=z+.32:return false
	if absf(q.x+2.)<x+1.3 and q.z+z>6.:return false
	return absf(absf(q.x)-5.)>x+1.7 or q.z+z< -1. or q.z-z>5.

func cell(p:Vector3)->String:
	var q:=p-ORIGIN
	if not inside(p,.001) or connector(q):return ""
	return str(floori((q.z+8.)*2.)*40+floori((q.x+10.)*2.))

func set_tile(id:String,index:int):
	if index==0:tiles.erase(id)
	else:tiles[id]=index
	image.set_pixel(id.to_int()%40,id.to_int()/40,Color(index/255.,0,0))
	paint.update(image)

func valid(data:Variant)->bool:
	if not data is Dictionary or data.size()>1280:return false
	for id in data:
		if not id is String or str(id.to_int())!=id or id.to_int()<0 or id.to_int()>=1280:return false
		var q:=Vector3((id.to_int()%40)*.5-9.75,0,floori(id.to_int()/40.)*.5-7.75)
		if connector(q):return false
		var value=data[id]
		if not (value is float or value is int) or not is_finite(value) or value!=floor(value) or value<1 or value>=FINISH.size():return false
	return true

func restore(data:Dictionary):
	image.fill(Color.BLACK)
	tiles=data.duplicate()
	for id in tiles:image.set_pixel(id.to_int()%40,id.to_int()/40,Color(tiles[id]/255.,0,0))
	paint.update(image)

func material(mode:int,tint:=Color.WHITE)->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=SHADER
	m.set_shader_parameter("mode",mode)
	m.set_shader_parameter("tint",Vector3(pow(tint.r,2.2),pow(tint.g,2.2),pow(tint.b,2.2)))
	m.set_shader_parameter("paint",paint)
	return m

func solid(at:Vector3,size:Vector3,shore:=false):
	var body:=StaticBody3D.new()
	add_child(body)
	body.position=at
	if shore:body.add_to_group("shore")
	var hit:=CollisionShape3D.new()
	hit.shape=BoxShape3D.new()
	hit.shape.size=size
	body.add_child(hit)
	return body

func lawn(at:Vector3,size:Vector2,angle:=0.):
	var surface:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=size
	plane.subdivide_depth=32
	plane.material=material(0)
	surface.mesh=plane
	surface.position=at
	surface.rotation.x=angle
	add_child(surface)

func _ready():
	position=ORIGIN
	var trim=preload("res://terrain/trim.glb").instantiate()
	add_child(trim)
	for part in trim.get_children():
		if not part is MeshInstance3D:continue
		for i in part.mesh.get_surface_count():
			var mat=part.mesh.surface_get_material(i)
			part.set_surface_override_material(i,material(2 if part.name=="Timber" else 1,mat.albedo_color))
	solid(Vector3(0,-.5,-4),Vector3(20,4,8))
	solid(Vector3(0,-1.5,4),Vector3(20,3,8),true)
	solid(Vector3(-2,-1.5,9.8),Vector3(2.48,3,3.6))
	for s in [-1,1]:solid(Vector3(-2+1.19*s,.48,9.8),Vector3(.19,1.2,3.6))
	lawn(Vector3(0,RISE,-4),Vector2(20,8))
	lawn(Vector3(0,0,4),Vector2(20,8))
	var angle:=atan(RISE/4.)
	for x in [-5.,5.]:
		var length:=Vector2(4.,RISE).length()
		var mid:=Vector3(x,RISE*.5,2)
		var down:=Vector3.DOWN.rotated(Vector3.RIGHT,angle)
		var wedge=solid(mid+down*.11,Vector3(3,.22,length))
		wedge.rotation.x=angle
		if x>0:lawn(mid,Vector2(3,length),angle)
		for s in [-1,1]:
			var edge=solid(mid+Vector3(1.48*s,.12,0),Vector3(.18,1.6,length))
			edge.rotation.x=angle