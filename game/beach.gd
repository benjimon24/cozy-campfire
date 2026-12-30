extends Node3D

const SHELLS=["Scallop","PearlShell","VioletShell"]
const FISH=["Bream","Mackerel","Sunfish"]
const NAMES=["Coral scallop","Pearl shell","Violet fan"]
const SPOTS=[Vector2(45,1),Vector2(47,-4),Vector2(49,5),Vector2(51,-5.7),Vector2(53,6),Vector2(54,-6.9),Vector2(57,7),Vector2(58,-7.5),Vector2(61,7),Vector2(63,-6.8),Vector2(65,6),Vector2(67,-5.6),Vector2(70,5),Vector2(72,-3.5),Vector2(73,1)]
@onready var world=get_parent()
@onready var player=world.get_node("Player")
@onready var river=world.get_node("River")
@onready var prompt=world.get_node("Prompt")
var shells=[]
var stock=[0,0,0,0,0,0]
var delays=[]
var fishing=false
var elapsed=0.
var bite=0.
var tip=""
var remaining=0.
var basket:Node3D
var rod:Node3D
var line:MeshInstance3D
var bob:Node3D
var aim:Vector3
var here:Vector3

var painted={}
func model(key,at):
	var m=MeshInstance3D.new()
	if not painted.has(key):
		var mesh=river.beach_models[key].duplicate()
		for i in mesh.get_surface_count():
			var mat=ShaderMaterial.new()
			mat.shader=preload("res://models/paint.gdshader")
			mat.set_shader_parameter("pigment",mesh.surface_get_material(i).albedo_color)
			mesh.surface_set_material(i,mat)
		painted[key]=mesh
	m.mesh=painted[key]
	m.position=at
	add_child(m)
	return m

func _ready():
	breakers()
	for i in SPOTS.size():
		var q=SPOTS[i]
		var m=model(SHELLS[i%3],Vector3(q.x,.024,q.y))
		m.rotation.y=i*2.41
		m.scale=Vector3.ONE*1.35
		shells.append(m)
		delays.append(0.)

func snapshot():
	return {"counts":stock.duplicate(),"timers":delays.duplicate()}

func valid(data):
	if not data is Dictionary:return false
	if data.is_empty():return true
	for k in ["counts","timers"]:
		if not data.get(k) is Array or data[k].size()!=(6 if k=="counts" else SPOTS.size()):return false
		for n in data[k]:
			if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(n) or n<0 or n>1000000:return false
			if k=="counts" and n!=floor(n):return false
	return true

func restore(data):
	cancel()
	remaining=0.
	stock=data.get("counts",[0,0,0,0,0,0]).map(func(n):return int(n))
	for i in shells.size():
		delays[i]=data.timers[i] if data.has("timers") else 0.
		shells[i].visible=delays[i]<=0.

func _physics_process(dt):
	remaining=maxf(0.,remaining-dt)
	for i in delays.size():
		if delays[i]>0:
			delays[i]=maxf(0.,delays[i]-dt)
			shells[i].visible=delays[i]<=0.

func say(s):
	prompt.text=s
	prompt.show()

func note(s):
	tip=s
	remaining=1.55
	say(s)

func explore(free):
	var p=player.position
	if p.x<42 or player.swimming or player.climbing:return false
	if remaining>0:say(tip)
	var pressed=Input.is_action_just_pressed("interact")
	var best=1.34
	var id=-1
	for i in shells.size():
		var d=p.distance_to(shells[i].position)
		if delays[i]<=0 and d<best:
			id=i
			best=d
	if id>=0:
		if pressed:
			delays[id]=145.
			stock[id%3]+=1
			var at=shells[id].position
			shells[id].hide()
			player.face((at-p).slide(Vector3.UP))
			var item=model(SHELLS[id%3],at)
			item.transform=shells[id].transform
			player.get_node("Model").collect(item,"shell")

		return true
	if not free:return false
	var out=Vector3((p.x-59.)*.31,0,p.z).normalized()
	if not river.fits(p+out*1.65,Vector2(.12,.12)) and (abs(p.z)>1.7 or p.x>45):
		if pressed:cast(out)
		return true
	return false

func pole(parent,r,h,color,y):
	var m=MeshInstance3D.new()
	var tube=CylinderMesh.new()
	tube.top_radius=r
	tube.bottom_radius=r
	tube.height=h
	tube.material=ShaderMaterial.new()
	tube.material.shader=preload("res://models/paint.gdshader")
	tube.material.set_shader_parameter("pigment",Color(color))
	m.mesh=tube
	m.position.y=y
	parent.add_child(m)
	return m

func cast(dir):
	fishing=true
	elapsed=0.
	bite=randf_range(2.1,4.3)
	aim=dir.rotated(Vector3.UP,-.44*signf(-dir.z))
	here=player.position
	player.face(dir)
	player.get_node("Model").rig.play_action("angle",6.)
	basket=model("ShellBasket",here-dir.cross(Vector3.UP)*1.03-dir*.18)
	basket.scale=Vector3.ONE*.05
	basket.create_tween().tween_property(basket,"scale",Vector3.ONE,.33)
	rod=Node3D.new()
	add_child(rod)
	rod.position=here+Vector3.UP*.89+dir*.18+dir.cross(Vector3.UP)*.49
	pole(rod,.045,1.98,"dba34c",.86)
	for i in 6:pole(rod,.055,.052,"965528",i*.35)
	line=pole(self,.014,1.,"fff6d7",0)
	bob=Node3D.new()
	add_child(bob)
	pole(bob,.128,.16,"f63b27",.09)
	pole(bob,.127,.082,"fff1ce",-.02)
	pole(bob,.028,.18,"e84626",.21)
	reel(0.)

func cancel():
	if not fishing:return
	fishing=false
	if player.get_node("Model").rig.action=="angle":player.get_node("Model").gesture("reach")
	for item in [rod,line,bob,basket]:item.queue_free()

func reel(dt):
	elapsed+=dt
	if player.position.distance_to(here)>.25 or not player.is_on_floor():
		cancel()
		return
	var arc=smoothstep(0.,.59,elapsed)
	var hit=elapsed>=bite
	rod.basis=Basis(aim.cross(Vector3.UP),.48-arc*1.22+.035*sin(elapsed*5.))
	var end=rod.to_global(Vector3.UP*1.85)
	bob.position=end.lerp(here+aim*3.96+Vector3.UP*(-.61+.064*sin(elapsed*5.)-(.17 if hit else 0.)),arc)+Vector3.UP*sin(arc*PI)*.88
	var diff=bob.position-end
	line.position=(bob.position+end)*.5
	line.basis=Basis(Quaternion(Vector3.UP,diff.normalized())) if diff.length()>.001 else Basis.IDENTITY
	line.scale.y=maxf(.001,diff.length())
	if hit:say("Bite!")
	if elapsed>bite+1.36:
		cancel()
		note("It slipped away!")
	elif elapsed>.18 and Input.is_action_just_pressed("interact"):
		if hit:
			var i=randi()%3
			stock[3+i]+=1
			player.get_node("Model").collect(model(FISH[i],bob.position),"fish")
			note("Caught a "+FISH[i]+"!")
		else:
			note("Too soon! Wait for the dip.")
		cancel()

func breakers():
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer in 2:
		for x in 1024:
			for y in 5:
				for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
					var uv=(Vector2(x,y)+corner)/Vector2(1024,5)
					surface.set_uv(uv)
					surface.set_normal(Vector3.UP)
					surface.add_vertex(Vector3(uv.x,layer*.5,uv.y))
	surface.index()
	var waves=MeshInstance3D.new()
	var finish=ShaderMaterial.new()
	finish.shader=preload("res://models/roller.gdshader")
	# Rollers fade before the sheltered channel under the Riverbend bridge.
	if get_parent().get("riverbend"):finish.set_shader_parameter("lee",76.)
	surface.set_material(finish)
	waves.mesh=surface.commit()
	waves.custom_aabb=AABB(Vector3(35,-24,-17),Vector3(49,26,34))
	waves.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(waves)
