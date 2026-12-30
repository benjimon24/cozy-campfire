extends Skeleton3D
## Rigid figurines. Legacy driver nodes carry gameplay input, never geometry.
## All rendered parts live on the same bone hierarchy for both characters.
const SOURCE = {"rabbit":preload("res://models/rabbit.glb"),"pip":preload("res://models/kit/panda.glb")}
# Riverbend villagers use Pip's pivots. Their clothes belong to the figure, so
# they skip the wardrobe that Rabbit and Pip share.
const FOLK = ["squirrel","sheep","dog","fox","raccoon","cat","bear","bird","penguin","owl"]
# The bird is built at the shared size, then shrunk whole.
const STATURE = {"bird":.82}
const Expressions = preload("res://characters/expressions.gd")
# Palm from the shoulder with the arm at rest, for paws that reach a target.
const PALM = {"rabbit":Vector3(.194,-.267,-.098),"bird":Vector3(.10,-.30,.0),"penguin":Vector3(.195,-.44,-.03),"owl":Vector3(.165,-.52,-.04)}
# These faces have no brows at rest. Felt ones appear for strong feelings.
const BROWLESS = ["raccoon","cat","bird","penguin","owl"]
const EYE_SIZE = {"bird":1.18,"owl":1.12,"penguin":1.04}
# Top of the head, where symbols gather.
const CROWN = {"rabbit":1.84,"penguin":2.02,"sheep":1.96,"dog":1.98,"bear":1.98}
const FINISH = {"fur":0,"fleece":0,"weave":1,"thread":1,"knit":2,"leather":3,"eye":4,"satin":5,"glint":6,"metal":7,"velvet":8}
# How strongly the wool strokes show on each cloth. Riverbend villagers only.
const CURLED = {"mantle":.85,"trim":.85,"fur":.95,"fleece":.7,"weave":.7,"knit":.8,"velvet":.22,"leather":.30}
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
## Everything the current expression asks of the body, filled in by motion.gd.
var act := {}
var acting := 0.
var stage := Transform3D.IDENTITY
var head_pose := Transform3D.IDENTITY
var marks := preload("res://characters/felt_marks.gd").new()
var voice := preload("res://characters/voice.gd").new()
var habits := preload("res://characters/mannerisms.gd").new()
var time := 0.
var friend: Node3D
var glance := 0.
var interest := 0.
var tilt := 0.
var nearby := false
var in_chat := false
var line_age := 10.
var speech := 0.

func hear_line():
	in_chat=true
	line_age=0.

func attention(dt: float, walking: float) -> Basis:
	var bunny := species=="rabbit"
	var clock := time+(.0 if bunny else 1.71)
	line_age+=dt
	var direction := 0.
	var facing := false
	if is_instance_valid(friend) and friend.is_visible_in_tree():
		var local := to_local(friend.global_position)
		var distance := Vector2(local.x,local.z).length()
		if distance>4.:nearby=false
		facing=local.z<.22*distance and distance<3.65 and absf(local.y)<1.4
		if facing and not nearby:
			nearby=true
			glance=1.6 if bunny else 2.2
		direction=clampf(atan2(-local.x,-local.z),-.56,.56)
	glance=maxf(0.,glance-dt)
	var focus := 1. if in_chat or habits.replying else (1.-walking*.75 if facing and glance>0. else 0.)
	interest=lerpf(interest,focus,1.-exp(-6.*dt))
	# Open the two-shot slightly so the speaking mouth clears the muzzle in profile.
	if in_chat or habits.replying:
		var view := global_basis.inverse()*Vector3.BACK
		direction+=(.68 if in_chat else .48)*clampf(-view.x,-1.,1.)
	var idle := .13*sin(clock*1.42)*smoothstep(.15,.85,sin(clock*1.09))*(1.-walking)
	tilt=lerpf(tilt,lerpf(idle,direction*.72,focus),1.-exp(-7.*dt))
	var beat := line_age-(.64 if bunny else .1)
	var nod := sin(PI*clampf(beat/.42,0.,1.)) if in_chat else 0.
	var chatter := smoothstep(0.,.1,line_age)*(1.-smoothstep(1.3,1.85,line_age))
	speech=chatter*(.54+.32*sin(line_age*22.)+.14*sin(line_age*11.)) if in_chat and not bunny else 0.
	var cock := (.13 if bunny else -.115)*interest*(.72+.28*sin(clock*2.))
	return Basis(Vector3.UP,tilt)*Basis(Vector3.BACK,cock)*Basis(Vector3.RIGHT,.042*interest-.13*nod)

func eyelids(elapsed: float) -> float:
	var bunny := species=="rabbit"
	var t := fmod(elapsed,13.7 if bunny else 14.6)
	var closed := 1.
	for center in ([2.8,6.94,7.23,11.85] if bunny else [3.22,8.1,11.25,11.56]):
		var d: float=t-center
		closed=minf(closed,smoothstep(0.,.065 if d<0. else .122,absf(d)))
	return maxf(.055,closed)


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
	model.scale=Vector3.ONE*STATURE.get(kind,1.)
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
	if species in FOLK:
		for mesh in original:
			if String(mesh.name).ends_with("SlotEyes"):eye_center.y=(mesh.position+mesh.get_aabb().get_center()).y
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
	marks.setup(self)
	sockets.Head.add_child(voice)
	if species in FOLK:
		apply_pose(0.)
		return
	# Cache the other pattern once. Mesh resources stay shared across instances.
	var donor := "pip" if bunny else "rabbit"
	var patterns: Node3D=SOURCE[donor].instantiate()
	for mesh in patterns.get_children():
		if SLOTS.has(String(mesh.name).get_slice("Slot",1)):
			bind_piece(mesh,donor)
	patterns.free()
	dress(species)
	apply_pose(0.)

# Fibres are thinner than a pixel beyond this distance. As their own mesh they
# cost nothing there, and nothing in the shadow pass.
const NAP_RANGE := 10.5
static var naps := {}

func comb(mesh: MeshInstance3D) -> void:
	var whole: ArrayMesh=mesh.mesh
	if not naps.has(whole):
		var found := -1
		for i in whole.get_surface_count():
			if whole.surface_get_material(i).resource_name.get_slice(".",1)=="pile":found=i
		if found<0:return
		var nap := ArrayMesh.new()
		nap.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,whole.surface_get_arrays(found))
		var cloth := ShaderMaterial.new()
		cloth.shader=preload("res://objects/pile.gdshader")
		nap.surface_set_material(0,cloth)
		var bare: ArrayMesh=whole.duplicate()
		bare.surface_remove(found)
		naps[whole]=[bare,nap]
	var fluff := MeshInstance3D.new()
	fluff.name="Nap"
	fluff.mesh=naps[whole][1]
	fluff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fluff.visibility_range_end=NAP_RANGE
	mesh.mesh=naps[whole][0]
	mesh.add_child(fluff)

func finish(mesh: MeshInstance3D) -> void:
	comb(mesh)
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
		if species in FOLK and kind in CURLED:
			cloth.set_shader_parameter("felt",CURLED[kind])
			cloth.set_shader_parameter("curls",preload("res://models/folk/felt_curls.png"))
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

const REACTIONS=Expressions.FACE

func react(kind:String):
	if not REACTIONS.has(kind):return
	habits.cue=kind
	action=kind
	action_time=Expressions.SPAN[kind]
	duration=action_time
	set_expression(REACTIONS[kind],duration)
	voice.perform(kind,species)

# Walking away ends an expression early instead of sliding along in the pose.
func settle_down():
	if action_time<=.25 or not REACTIONS.has(action):return
	action_time=.25
	remaining=minf(remaining,.25)
	voice.settle()

func reaction_weight()->float:
	if action_time<=0. or not REACTIONS.has(action):return 0.
	var quick:=.13 if action in ["Gasp","Idea","Sneeze"] else .30
	return smoothstep(0.,quick,duration-action_time)*smoothstep(0.,.35,action_time)

# Eye height, brow lift, brow slope, closed mouth, frown, round mouth.
const FACES = {
	"loving":[1.,.02,-.12,0.,0.,0.],"proud":[1.,.03,.10,.55,0.,0.],"delighted":[1.24,.045,-.08,0.,0.,0.],"singing":[1.,.03,-.12,0.,0.,.5],
	"crying":[1.,.012,-.62,0.,.95,.40],"gloomy":[.42,-.03,-.42,0.,1.,0.],"sorry":[1.,.0,-.42,1.,.0,0.],"thinking":[.92,.022,.10,.75,.3,.0],
	"dizzy":[1.,.01,-.3,0.,.0,.7],"flustered":[1.,.03,-.35,0.,.35,.55],"scared":[1.22,.035,-.48,0.,.75,.45],"furious":[.72,-.045,.82,0.,1.,0.],
	"sly":[.46,-.028,.34,.55,0.,0.],"stern":[.80,-.03,.35,.2,.9,0.],"asleep":[1.,-.03,.0,.80,0.,.25],"yawning":[1.,.035,-.1,0.,0.,1.],"sneezing":[1.,.03,-.3,0.,.0,.9],
	"curious":[1.12,.026,-.17,.2,0.,.52],"content":[1.,-.004,-.1,.62,0.,0.],
	"determined":[.87,-.018,.32,1.,0.,0.],"worried":[.96,.014,-.45,0.,.48,.43],
	"happy":[1.,0.,0.,0.,0.,0.], "neutral":[1.,-.015,0.,1.,0.,0.],
	"surprised":[1.19,.038,0.,0.,0.,1.], "sleepy":[.23,-.035,.1,1.,0.,0.],
	"sad":[.8,-.018,-.36,0.,1.,0.], "angry":[.69,-.036,.48,0.,1.,0.],
	"excited":[1.1,.029,.06,0.,0.,0.], "laughing":[1.,.020,-.10,0.,0.,0.],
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

## How firmly the right paw holds an umbrella, from 0 to 1.
var carry := 0.

# Where that paw holds it, in the figure's rest pose: forward and well out from the cheek.
func grip() -> Vector3:
	return Vector3(joints.ArmR)+Vector3(.74,-.04,-.67).normalized()*Vector3(PALM.get(species,Vector3(.168,-.30,-.12))).length()*1.05

func hold_up(arm: Node3D, shoulder: Vector3) -> void:
	if carry<=0.:return
	var chest: Basis=delta_from("Coat" if species=="rabbit" else "Body").basis
	var rest: Vector3=PALM.get(species,Vector3(.168,-.30,-.12))
	var line: Vector3=chest*(grip()-Vector3(joints.ArmR))
	arm.position=arm.position.lerp(shoulder,carry)
	arm.basis=arm.basis.orthonormalized().slerp(Basis(Quaternion(rest.normalized(),line.normalized())),carry)
	arm.set_meta("stretch",lerpf(float(arm.get_meta("stretch",1.)),1.05,carry))

func gesture(arm: Node3D, right: bool) -> void:
	if action_time<=0.:return
	var amount := sin(PI*clampf(action_time/duration,0.,1.))
	if acting>0.:
		# With the right paw on an umbrella, the left one waves and points.
		var side:="r" if right or carry>.5 else "l"
		var sign_x:=1. if right else -1.
		var turn:Vector3=act["arm_"+side]
		var free:=Basis.from_euler(Vector3(turn.x,turn.y*sign_x,turn.z*sign_x))
		var goal:Vector3=act.get("reach_"+side,Vector3.INF)
		var stretch:float=act.get("long",1.)
		if goal!=Vector3.INF:
			# Point the palm at its target, with the shoulder eased forward.
			goal.x*=sign_x
			if species=="rabbit":goal.y+=.055
			var chest:Transform3D=delta_from("Coat" if species=="rabbit" else "Body")
			var rest:Vector3=PALM.get(species,Vector3(.168,-.30,-.12))
			rest.x*=sign_x
			var closing:float=act.get("closing",1.)
			var shift:=Vector3(-.05*sign_x,0,-.10)*closing
			var to:=chest*goal
			var limit:=1.30
			if act.has("wipe"):
				# Short arms: lift the shoulder under the bowed head, then stretch.
				var eye:Vector3=marks.layout()["eye%d"%int(sign_x)].origin+Vector3(joints.Head)
				var rub:Vector3=act.wipe
				to=delta_from("Head")*(eye+Vector3(rub.x*sign_x,rub.y,rub.z))
				shift=Vector3(-.04*sign_x,.13,-.17)
				# Bird wings are long already.
				limit=1.62 if species!="bird" else .95
			var line:Vector3=to-(arm.position+chest.basis*shift)
			var aimed:=Basis(Quaternion(rest.normalized(),line.normalized()))
			stretch=lerpf(1.,clampf(line.length()/rest.length(),.82,limit),closing)
			arm.position+=chest.basis*shift*acting
			free=(chest.basis*free).orthonormalized().slerp(aimed,closing) if closing<1. else aimed
		arm.basis=arm.basis.orthonormalized().slerp(free,acting)
		arm.set_meta("stretch",lerpf(1.,stretch,acting))
	elif action=="angle" and right:
		arm.rotation.x=1.43+.72*(1.-smoothstep(0.,.55,duration-action_time))+.05*sin(time*5.)
	elif action=="wave" and right!=(carry>.5):
		var sign_x:=1. if right else -1.
		if species!="rabbit":
			var lift := smoothstep(0.,.2,minf(action_time,duration-action_time))
			arm.rotation.z=sign_x*lift*(1.41+.24*sin(time*15.))
		else:
			arm.rotation.z=sign_x*(2.01+.24*sin(time*19.))*amount
	elif action=="guitar":
		# Villagers play whole songs, so their paws settle at once.
		if species in FOLK:amount=smoothstep(0.,.35,minf(action_time,duration-action_time))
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
		face[i]=lerpf(face[i],habits.facial(i,FACES[expression][i]),1.-exp(-17.*dt))
	# A feeling shown while talking keeps its own mouth.
	if in_chat and acting<.2:
		face[3]=1.-speech
		face[4]=0.
		face[5]=speech*.22
	elif expression=="singing":
		face[3]=.55*pow(maxf(0.,sin(time*7.)),2.)
		face[5]=.35+.35*sin(time*4.3)
	for i in 3:
		mouth.set_blend_shape_value(mouth.find_blend_shape_by_name(["Closed","Frown","Round"][i]),face[i+3])
	var bunny := species=="rabbit"
	var torso := delta_from("Coat" if bunny else "Body")
	var head := delta_from("Head")
	var blink: float=drivers.Eyes.scale.y if bunny else eyelids(time)
	# Wide eyes stay open, so a fright never lands on a blink.
	blink=lerpf(blink,1.,smoothstep(1.03,1.1,face[0]))
	var offset := {"Root":Transform3D.IDENTITY,"Hips":torso,"Chest":torso,"Spine":torso,"Head":head,
		"Back":delta_from("Satchel") if bunny else torso,"Tail":torso if bunny else delta_from("Tail")}
	for side in ["L","R"]:
		offset["Arm"+side]=delta_from(("Arm" if bunny else "Paw")+side)
		offset["Leg"+side]=delta_from("Boot"+side)
		offset["Ear"+side]=delta_from("Ear"+side) if bunny else head
	# Hops, spins and squash move the whole figure about its feet.
	for id in offset:offset[id]=stage*offset[id]
	head_pose=offset.Head
	marks.tick(dt)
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
		if id=="Eyes":
			pose.origin.x+=tilt*(.026 if in_chat else -.022)
			var lids:float=smoothstep(.2,.7,marks.lids)
			pose.basis=Basis.from_scale(Vector3(1.085,lerpf(blink*face[0]*(1.09-.12*interest),.03,lids),lerpf(1.,.25,lids)))
		if id.begins_with("Brow"):
			pose.origin.y+=face[1]+interest*(.034 if id=="BrowL" else .012)+speech*.01
			pose.origin.z+=face[1]*.58
			pose.basis=Basis(Vector3.BACK,face[2]*(-1. if id=="BrowL" else 1.))
		if id.begins_with("Ear"):
			pose.basis=pose.basis*Basis(Vector3.BACK,(acting*float(act.get("ears",0.))*-1.+face[1]*5.+interest*(.15 if id=="EarL" else -.05)+.12*pow(maxf(0.,sin(time*3.1+(1.2 if bunny else .0))),16.))*(-1. if id=="EarL" else 1.))
		set_bone_pose(i,pose)







