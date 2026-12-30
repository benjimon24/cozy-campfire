extends Node3D
## An umbrella a villager puts up when it rains and folds away afterwards.
## Same model as the spawn menu's umbrella, stood upright in the right paw.
const RAIN:=2
const MODEL:=preload("res://models/riverbend/umbrella.glb")
const CLOTH:=preload("res://objects/pip.gdshader")
const CURLS:=preload("res://models/folk/felt_curls.png")
# These match umbrella() in art/village_street.py.
const LEAN:=deg_to_rad(53.5)
const FOOT:=Vector3(0,.05,-.68)
const TOP:=1.74
## Carried on a longer pole than the one drying on the ground, to clear tall ears.
const REACH:=1.15
const MAIN:="d4665a"
const CANOPY:=["d4665a","f6e6c6","e9b96a","9c6a42"]
const DYES:={"pip":"2f8f88","squirrel":"e08a3c","sheep":"d9584a","dog":"4a78b0","fox":"3f7f5a","raccoon":"7b6bb0","cat":"c76a9a","bear":"8a6a3a","bird":"e3b23c","penguin":"e0705c","owl":"5a7a44"}
var body
var rig
var canopy:=Node3D.new()
var open:=0.
var wait:=0.
var wanted:=false

func setup(villager)->void:
	body=villager
	rig=villager.rig
	name="Umbrella"
	hide()
	var frame:=Node3D.new()
	add_child(frame)
	frame.add_child(canopy)
	canopy.position.y=TOP*REACH
	var upright:=Transform3D(Basis(Vector3.RIGHT,LEAN),FOOT).affine_inverse()
	var figure:Node3D=MODEL.instantiate()
	for part in figure.find_children("*","MeshInstance3D",true,false):
		var code:PackedStringArray=part.mesh.surface_get_material(0).resource_name.split("_")
		if code[0]=="shadow":continue
		var mesh:=MeshInstance3D.new()
		mesh.mesh=part.mesh
		mesh.transform=upright*part.transform
		var dye:=Color(code[0])
		if code[0]==MAIN:dye=Color(DYES.get(String(villager.actor_id),DYES.get(String(villager.pattern),MAIN)))
		var cloth:=ShaderMaterial.new()
		cloth.shader=CLOTH
		cloth.set_shader_parameter("finish",1)
		cloth.set_shader_parameter("redye",Color(dye,1.))
		if code[0] in CANOPY:
			cloth.set_shader_parameter("felt",.7)
			cloth.set_shader_parameter("curls",CURLS)
		mesh.set_surface_override_material(0,cloth)
		# Overcast light is soft. A hard shadow would only blacken the face below.
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if code[0] in CANOPY:
			mesh.position.y-=TOP
			canopy.add_child(mesh)
		else:
			mesh.transform=Transform3D(Basis.from_scale(Vector3(1,REACH,1)),Vector3.ZERO)*mesh.transform
			frame.add_child(mesh)
	figure.free()
	if rig:
		rig.sockets.Chest.add_child(self)
		position=rig.grip()-Vector3(rig.joints.Chest)
	else:
		body.model.add_child(self)
		# The older villagers pose their paws elsewhere. Holding on comes last.
		process_priority=100
	# The paw holds the pole a little above the crook.
	frame.position.y=-.24
	# Lean back over the head, so the rim stays above the eyes.
	rotation=Vector3(.16,0,.21)

func needed()->bool:
	var settings=body.get_parent().get_node_or_null("WorldSettings")
	if settings==null or settings.weather!=RAIN or body.get_parent().get("entering"):return false
	# A guitar needs both paws.
	return rig==null or not (rig.action=="guitar" and rig.action_time>0.)

func _process(delta:float)->void:
	var want:=needed()
	if want!=wanted:
		wanted=want
		# Nobody reacts to the first drops at the same moment.
		wait=randf_range(.2,1.7)
	wait-=delta
	if wait<=0.:open=move_toward(open,float(wanted),delta/.85)
	visible=open>.02
	var spread:=smoothstep(.38,.86,open)
	# The cloth springs a little past open.
	var spring:=1.+.10*sin(PI*clampf((open-.72)/.28,0.,1.))
	canopy.scale=Vector3(lerpf(.10,1.,spread)*spring,lerpf(1.75,1.,spread),lerpf(.10,1.,spread)*spring)
	scale=Vector3.ONE*smoothstep(0.,.3,open)*.999+Vector3.ONE*.001
	if rig:rig.carry=smoothstep(0.,.36,open)
	elif visible:
		var paw:Node3D=body.model.get_node("PawR")
		paw.rotation=paw.rotation.lerp(Vector3(1.2,0,.5),smoothstep(0.,.36,open))
		position=paw.transform*Vector3(.12,-.34,-.08)
