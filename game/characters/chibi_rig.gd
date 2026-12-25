extends Skeleton3D
## Rigid figurines. Legacy driver nodes carry gameplay input, never geometry.
## All rendered parts live on the same bone hierarchy for both characters.
const SOURCE = {"rabbit":preload("res://models/rabbit.glb"),"pip":preload("res://models/kit/panda.glb")}
const FINISH = {"fur":0,"weave":1,"thread":1,"knit":2,"leather":3,"eye":4,"satin":5,"glint":6,"metal":7,"velvet":8}
const SLOTS = {"Shirt":"shirt","Sleeve":"shirt","Overalls":"suit","Trousers":"bottom","Vest":"vest","Shoes":"shoes","Pack":"back","Scarf":"neck"}
const ITEMS = {"shirt":["rabbit","pip"],"bottom":["pip"],"vest":["pip",""],"suit":["rabbit",""],"shoes":["rabbit",""],"back":["rabbit",""],"neck":["rabbit","pip",""]}
var species: String
var drivers := {}
var origins := {}
var joints := {}
var sockets := {}
var parts: Array[MeshInstance3D] = []
var wardrobe := {}
var mouth: MeshInstance3D
var worn := {}
var eye_center: Vector3
var expression := "neutral"
var remaining := -1.
var face := PackedFloat32Array([1.,-.015,0.,1.,0.,0.])
var action := ""
var action_time := 0.
var duration := 0.
var time := 0.

func joint(id: String, parent: String, pos: Vector3) -> void:
	var i := add_bone(id)
	joints[id]=pos
	if parent!="":
		set_bone_parent(i,find_bone(parent))
		pos-=Vector3(joints[parent])
	set_bone_rest(i,Transform3D(Basis.IDENTITY,pos))
	reset_bone_pose(i)
	var socket := BoneAttachment3D.new()
	socket.name=id
	add_child(socket)
	socket.bone_idx=i
	sockets[id]=socket

func install(model: Node3D, kind: String) -> void:
	species=kind
	var original := model.get_children()
	name="ChibiBaseRig"
	model.add_child(self)
	for mesh in original:
		var key := String(mesh.name).get_slice("Slot",0)
		if not drivers.has(key):
			var node := Node3D.new()
			node.name=key
			node.position=mesh.position
			model.add_child(node)
			drivers[key]=node
			origins[key]=node.position
	var bunny := species=="rabbit"
	var h := 1.03 if bunny else .96
	eye_center=Vector3(0,1.515,-.44) if bunny else Vector3(.02,1.445,-.44)
	joint("Root","",Vector3.ZERO)
	joint("Hips","Root",Vector3.UP*(.43 if bunny else .37))
	joint("Spine","Hips",Vector3.UP*h*.6)
	joint("Chest","Spine",Vector3.UP*h*.8)
	joint("Head","Chest",origins.Head)
	joint("Hat","Head",Vector3.UP*(1.87 if bunny else 1.83))
	joint("Eyes","Head",eye_center)
	joint("Face","Head",eye_center+Vector3(0,-.02,-.09))
	joint("Back","Chest",Vector3(0,h*.75,.2))
	joint("Tail","Hips",Vector3(0,.391,.314) if bunny else origins.Tail)
	for side in ["L","R"]:
		var s := -1. if side=="L" else 1.
		joint("Arm"+side,"Chest",origins[("Arm" if bunny else "Paw")+side])
		joint("Hand"+side,"Arm"+side,Vector3(s*(.524 if bunny else .479),h*.52,-.1))
		joint("Leg"+side,"Hips",origins["Boot"+side])
		joint("Foot"+side,"Leg"+side,Vector3(s*.19,.105,-.04))
		joint("Ear"+side,"Head",origins["Ear"+side] if bunny else Vector3(.38*s,1.59,0))
		joint("Brow"+side,"Head",Vector3(.216*s,1.7,-.38) if bunny else Vector3(.192*s+.02,1.623,-.37))
	for mesh in original:
		bind_piece(mesh,species)
	# Cache the other pattern once. Mesh resources stay shared across instances.
	var donor := "pip" if bunny else "rabbit"
	var patterns: Node3D=SOURCE[donor].instantiate()
	for mesh in patterns.get_children():
		if SLOTS.has(String(mesh.name).get_slice("Slot",1)):
			bind_piece(mesh,donor)
	patterns.free()
	dress(species)
	apply_pose(0.)

func finish(mesh: MeshInstance3D) -> void:
	for i in mesh.mesh.get_surface_count():
		var src: StandardMaterial3D=mesh.mesh.surface_get_material(i)
		var kind := src.resource_name.get_slice(".",1)
		var cloth := ShaderMaterial.new()
		if kind in ["mantle","trim"]:
			cloth.shader=preload("res://objects/pip_coat.gdshader")
			if kind=="mantle":
				cloth.set_shader_parameter("mantle",true)
				cloth.set_shader_parameter("coat_map",src.albedo_texture)
		else:
			cloth.shader=preload("res://objects/pip.gdshader")
			cloth.set_shader_parameter("finish",FINISH.get(kind,1))
		mesh.set_surface_override_material(i,cloth)

func bind_piece(mesh: MeshInstance3D, source: String) -> void:
	var key := String(mesh.name).get_slice("Slot",0)
	var role := String(mesh.name).get_slice("Slot",1)
	var bone := "Chest"
	if role in ["Head","Eyes","EarL","EarR","BrowL","BrowR","Tail"]:
		bone=role
	elif role=="Mouth":
		mouth=mesh
		bone="Head"
	elif key=="Satchel":
		bone="Back"
	elif key.begins_with("Boot"):
		bone=("Foot" if role in ["Shoes","Feet"] else "Leg")+key.right(1)
	elif key.begins_with("Arm") or key.begins_with("Paw"):
		bone=("Hand" if role=="Hand" else "Arm")+key.right(1)
	var slot: String=SLOTS.get(role,"")
	var origin := mesh.position
	if source!=species:
		var factor := 1.03/.96 if species=="rabbit" else .96/1.03
		mesh.scale.y=factor
		origin.y*=factor
		if role=="Sleeve" or key.begins_with("Boot"):
			origin=joints[bone] if role=="Sleeve" else joints["Leg"+key.right(1)]
			if key.begins_with("Boot"):
				mesh.scale.y=origin.y/mesh.position.y
		if role=="Pack" and key=="Satchel":
			origin.z+=.036
	mesh.owner=null
	if role=="Shirt" and source=="pip" and species=="rabbit":mesh.scale.z=.91
	mesh.reparent(sockets[bone],false)
	mesh.position=origin-Vector3(joints[bone])
	mesh.set_meta("pivot",key)
	mesh.set_meta("role",role)
	mesh.set_meta("source",source)
	if slot!="":
		if not wardrobe.has(slot):wardrobe[slot]=[]
		wardrobe[slot].append(mesh)
	parts.append(mesh)
	finish(mesh)

static func outfit(pattern: String) -> Dictionary:
	var rabbit := pattern=="rabbit"
	return {"shirt":pattern,"suit":"rabbit" if rabbit else "","bottom":"pip","vest":"" if rabbit else "pip","shoes":"rabbit" if rabbit else "","neck":pattern,"back":"rabbit" if rabbit else ""}

static func valid_outfit(data: Variant) -> bool:
	if not data is Dictionary or data.size()!=ITEMS.size():return false
	for slot in ITEMS:
		if not data.get(slot) is String or not data[slot] in ITEMS[slot]:return false
	return data.suit=="" or data.vest==""

func dress(pattern: String) -> bool:
	if not SOURCE.has(pattern):return false
	worn=outfit(pattern)
	refresh()
	return true

func equip(slot: String, pattern: String) -> bool:
	if not ITEMS.has(slot) or not pattern in ITEMS[slot]:return false
	if slot=="suit" and pattern!="":worn.vest=""
	if slot=="bottom" or (slot=="vest" and pattern!=""):worn.suit=""
	worn[slot]=pattern
	refresh()
	return true

func refresh() -> void:
	for slot in wardrobe:
		for item in wardrobe[slot]:
			item.visible=item.get_meta("source")==worn[slot] and (slot!="bottom" or worn.suit=="")
	for shirt in wardrobe.shirt:
		if shirt.get_meta("role")!="Shirt":continue
		shirt.set_blend_shape_value(shirt.find_blend_shape_by_name("Collar"),float(worn.neck==""))
		if shirt.get_meta("source")=="rabbit":
			shirt.set_blend_shape_value(shirt.find_blend_shape_by_name("Tuck"),float(worn.suit=="" and worn.vest==""))
	for item in parts:
		if item.get_meta("role")=="Feet":item.visible=worn.shoes==""

# Eye height, brow lift, brow slope, closed mouth, frown, round mouth.
const REACTIONS={
	"Cheer":"excited","Giggle":"laughing","Wonder":"curious","Gasp":"surprised",
	"Blush":"embarrassed","Sigh":"sad","Doze":"content","Pout":"angry",
	"Resolve":"determined","Worry":"worried","Wave":"happy","Stretch":"sleepy"
}

func react(kind:String):
	if not REACTIONS.has(kind):return
	action=kind
	action_time=1.8
	duration=action_time
	set_expression(REACTIONS[kind],duration)

func reaction_weight()->float:
	if action_time<=0. or not REACTIONS.has(action):return 0.
	return smoothstep(0.,.35,minf(duration-action_time,action_time))

const FACES = {
	"curious":[1.12,.026,-.17,.2,0.,.52],"content":[.08,-.01,-.1,.36,0.,0.],
	"determined":[.87,-.018,.32,1.,0.,0.],"worried":[.96,.014,-.45,0.,.48,.43],
	"happy":[1.,0.,0.,0.,0.,0.], "neutral":[1.,-.015,0.,1.,0.,0.],
	"surprised":[1.19,.038,0.,0.,0.,1.], "sleepy":[.23,-.035,.1,1.,0.,0.],
	"sad":[.8,-.018,-.36,0.,1.,0.], "angry":[.69,-.036,.48,0.,1.,0.],
	"excited":[1.1,.029,.06,0.,0.,0.], "laughing":[.08,.013,-.15,0.,0.,0.],
	"embarrassed":[.59,-.018,-.2,.65,0.,0.]
}

func set_expression(value: String, seconds := -1.) -> bool:
	if not FACES.has(value):return false
	expression=value
	remaining=seconds
	return true

func play_action(value: String, seconds := .85) -> bool:
	if value not in ["wave","eat","reach","guitar","angle","collect","read","sip","sniff"] or seconds<=0.:return false
	action=value
	action_time=seconds
	duration=seconds
	if value=="wave":set_expression("excited",seconds)
	if value=="eat":set_expression("surprised",seconds*.6)
	return true

func gesture(arm: Node3D, right: bool) -> void:
	if action_time<=0.:return
	var amount := sin(PI*clampf(action_time/duration,0.,1.))
	var mix_weight=reaction_weight()
	if mix_weight>0.:
		var side=1. if right else -1.
		var target=Vector3.ZERO
		match action:
			"Cheer","Stretch":target.z=side*(2.36+.21*sin(time*12.) if action=="Cheer" else 2.84)
			"Wave":target.z=2.+.36*sin(time*14.) if right else 0.
			"Giggle","Blush","Gasp","Worry":target.x=2.12+.16*sin(time*14.)
			"Wonder":target.x=1.97 if right else .32
			"Pout","Resolve":target.z=side*.79
			"Doze","Sigh":target.x=.49
		arm.rotation=arm.rotation.lerp(target,mix_weight)
	elif action=="angle" and right:
		arm.rotation.x=1.43+.72*(1.-smoothstep(0.,.55,duration-action_time))+.05*sin(time*5.)
	elif action=="wave" and right:
		if species=="pip":
			var lift := smoothstep(0.,.2,minf(action_time,duration-action_time))
			arm.rotation.z=lift*(1.41+.24*sin(time*15.))
		else:
			arm.rotation.z=(2.01+.24*sin(time*19.))*amount
	elif action=="guitar":
		arm.rotation.x=lerpf(arm.rotation.x,1.23+(.34*sin((duration-action_time)*19.) if right else .31),amount)
		arm.rotation.y=(.58 if right else -.42)*amount
	elif action in ["sip","read","eat"] or (right and action=="reach"):
		var t=1.-action_time/duration
		var hold=smoothstep(0.,.34,t)*(1.-smoothstep(.67,1.,t))
		var angle=1.38 if action=="read" else (1.47 if action=="reach" else 1.85)
		arm.rotation.x=lerpf(arm.rotation.x,angle,hold)
		arm.rotation.y=(.76 if right else -.76)*hold

func delta_from(key: String) -> Transform3D:
	return drivers[key].transform*Transform3D(Basis.IDENTITY,-Vector3(origins[key]))

func apply_pose(dt: float) -> void:
	time+=dt
	action_time=maxf(0.,action_time-dt)
	if remaining>=0.:
		remaining-=dt
		if remaining<=0.:set_expression("neutral")
	for i in face.size():
		face[i]=lerpf(face[i],FACES[expression][i],1.-exp(-17.*dt))
	for i in 3:
		mouth.set_blend_shape_value(mouth.find_blend_shape_by_name(["Closed","Frown","Round"][i]),face[i+3])
	var bunny := species=="rabbit"
	var torso := delta_from("Coat" if bunny else "Body")
	var head := delta_from("Head")
	var blink: float=drivers.Eyes.scale.y if bunny else maxf(.055,smoothstep(0.,.085,absf(fmod(time,4.13)-3.22)))
	var offset := {"Root":Transform3D.IDENTITY,"Hips":torso,"Chest":torso,"Spine":torso,"Head":head,
		"Back":delta_from("Satchel") if bunny else torso,"Tail":torso if bunny else delta_from("Tail")}
	for side in ["L","R"]:
		offset["Arm"+side]=delta_from(("Arm" if bunny else "Paw")+side)
		offset["Leg"+side]=delta_from("Boot"+side)
		offset["Ear"+side]=delta_from("Ear"+side) if bunny else head
	# Convert the driver transforms to local bone poses, cancelling inherited motion once.
	for i in get_bone_count():
		var id := String(get_bone_name(i))
		var parent := get_bone_parent(i)
		var inherited: Transform3D=Transform3D.IDENTITY if parent<0 else offset[String(get_bone_name(parent))]
		var world: Transform3D=offset.get(id,inherited)
		offset[id]=world
		var pose := get_bone_rest(i)
		if world!=inherited:
			var parent_origin := Vector3.ZERO if parent<0 else Vector3(joints[String(get_bone_name(parent))])
			pose=Transform3D(Basis.IDENTITY,-parent_origin)*inherited.affine_inverse()*world*Transform3D(Basis.IDENTITY,joints[id])
		if id=="Eyes":pose.basis=Basis.from_scale(Vector3(1.,blink*face[0],1.))
		if id.begins_with("Brow"):
			pose.origin.y+=face[1]
			pose.origin.z+=face[1]*.58
			pose.basis=Basis(Vector3.BACK,face[2]*(-1. if id=="BrowL" else 1.))
		if id.begins_with("Ear"):
			pose.basis=pose.basis*Basis(Vector3.BACK,face[1]*5.*(-1. if id=="EarL" else 1.))
		set_bone_pose(i,pose)

