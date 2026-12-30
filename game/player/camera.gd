extends Camera3D

@onready var target: CharacterBody3D = $"../Player"
var conversation_mix:=0.
var speaker:Node3D
var aerial := false
var blend := 0.0
var sitting := 0.0
var floor_height := 0.0
var lens := CameraAttributesPractical.new()
# Spots in front of tall landmarks. Step back and look up a little near them.

var orbit=preload("res://player/orbit.gd").new()

func _unhandled_input(event):
	if get_parent().talking or $"../Builder".opened or $"../WorldSettings".opened:return
	orbit.handle(event,false)
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT and event.relative.y!=0.:aerial=false

func _ready() -> void:
	orbit.pitch=.285
	attributes = lens
	lens.dof_blur_far_distance = 14
	lens.dof_blur_far_transition = 10
	lens.dof_blur_amount = 0.028
	_process(0)

func _process(delta: float) -> void:
	if $"../Builder".opened:
		RenderingServer.global_shader_parameter_set("horizon",Vector4.ZERO)
		return
	if not get_parent().talking and Input.is_action_just_pressed("view"):
		aerial = !aerial
	blend = move_toward(blend, float(aerial), delta * 2.4)
	var t := smoothstep(0, 1, blend)
	# Outdoor comfort constraint: fixed heading keeps lateral travel level.
	var center=target.global_position
	RenderingServer.global_shader_parameter_set("horizon",Vector4(center.x,center.z,(1.-t)*(1.-smoothstep(.48,1.12,orbit.pitch)),0))
	var focus := target.global_position + Vector3(0, 0.85, -2.6*cos(orbit.pitch))
	if target.is_on_floor() or target.get("swimming") or target.get("climbing"):
		floor_height = lerpf(floor_height,target.global_position.y,1.-exp(-10.*delta))
	focus.y = .85+lerpf(floor_height,target.global_position.y,.3)
	var tall:=0.
	for hall in get_tree().get_nodes_in_group("vistas"):
		var spot: Vector3=hall.to_global(Vector3(0,0,5.5))
		tall=maxf(tall,1.-smoothstep(3.,8.5,(center-spot).slide(Vector3.UP).length()))
	tall*=1.-smoothstep(.42,.7,orbit.pitch)
	focus.y+=1.35*tall
	global_position = focus + (Vector3(0,sin(orbit.pitch)-.05*tall,cos(orbit.pitch))*11.78*orbit.distance*(1.+.2*tall)).lerp(Vector3(0,14,17),t)
	sitting = target.get("seat_phase")
	if target.get("log_seat") and not target.get("log_seat").get_meta("clearing",false):
		sitting = 0.
	var zoom := smoothstep(0,1,sitting)*(1.-t)
	var fire: Vector3 = $"../Campfire".global_position
	global_position = global_position.lerp(fire+Vector3(0,1.14,0)+Vector3(0,sin(orbit.pitch*.68),cos(orbit.pitch*.68))*6.92*orbit.distance,zoom)
	focus = focus.lerp(fire+Vector3(0,1.14,-.26),zoom)
	conversation_mix=move_toward(conversation_mix,float(get_parent().talking),delta*2.45)
	if conversation_mix>0. and is_instance_valid(speaker):
		var amt=smoothstep(0.,1.,conversation_mix)
		var other=speaker.global_position
		var mid=(target.global_position+other)*.5+Vector3.UP*.58
		# Keep the exterior heading fixed. Lift the lens for a north/south pair.
		var stacked=1.-smoothstep(.25,1.2,absf(other.x-center.x))
		var offset=Vector3(0,1.72+stacked*3.4,5.42-stacked*2.45)
		global_position=global_position.lerp(mid+offset,amt)
		focus=focus.lerp(mid,amt)
	look_at(focus)
	fov = lerpf(44, 46, t)
	lens.dof_blur_far_enabled = blend < 0.1
	update_sightline(delta)

# One fade per visual object, including the bark, fruit and leaves of each tree.
# Test visual bounds instead of physics shapes, which only cover tree trunks.
class Obstacle:
	var anchor: Node3D
	var parts: Array[MeshInstance3D] = []
	var bounds: AABB
	var tree := false
	# Tall buildings beside a lane can hold the camera itself. Fade them sooner.
	var close := false
	var fade := 0.

	func foreground_depth(base: Vector3, towards_camera: Vector3) -> float:
		# Measure along the ground. A canopy reaching over the player should
		# not promote its entire tree into the foreground.
		var frame := anchor.global_transform
		var center := frame * bounds.get_center()
		var depth := (center-base).dot(towards_camera)
		if tree:
			return depth
		# Test the near edge of a building or rotated prop on the player's side.
		var half := bounds.size*.5
		return depth - absf(frame.basis.x.dot(towards_camera))*half.x - absf(frame.basis.z.dot(towards_camera))*half.z

	func blocks(from: Vector3, to: Vector3) -> bool:
		var inverse := anchor.global_transform.affine_inverse()
		var start := inverse * from
		var end := inverse * to
		if not tree:
			return bounds.intersects_segment(start,end) != null
		var center := bounds.get_center()
		var extent := bounds.size
		# Two overlapping volumes leave the gap under a canopy visible.
		var crown := center + Vector3.UP * extent.y * .11
		var radii := extent * Vector3(.48,.36,.48)
		var point := Geometry3D.get_closest_point_to_segment(Vector3.ZERO,(start-crown)/radii,(end-crown)/radii)
		if point.length_squared() < 1.:
			return true
		var trunk := Vector3(extent.x*.29+.36,extent.y*.46,extent.z*.29+.36)
		return AABB(Vector3(center.x,bounds.position.y,center.z)-Vector3(trunk.x*.5,0,trunk.z*.5),trunk).intersects_segment(start,end) != null

	func apply(value: float) -> void:
		if value == fade:
			return
		fade = value
		for mesh in parts:
			mesh.transparency = smoothstep(0.,1.,fade)*.97
			# A faded building still lights every hidden layer. Skip drawing it
			# once clear. Its separate shadow mesh stays.
			if close:mesh.visible = fade < 1.

var obstacles: Array[Obstacle] = []

func register_landscape(land: Node3D) -> void:
	var groups := {}
	for mesh in land.get_children():
		var label := str(mesh.name)
		if label.contains(" Tree"):
			var id := label.get_slice(" Tree",1)
			if not groups.has(id):
				groups[id]=[]
			groups[id].append(mesh)
		elif label.begins_with("Honey Cottage") or label.begins_with("Hearth"):
			if not groups.has("cottage"):
				groups["cottage"]=[]
			groups["cottage"].append(mesh)
	for id in groups:
		register_obstacle(land,groups[id],id!="cottage")

func register_obstacle(anchor: Node3D, meshes: Array, tree: bool) -> void:
	var item := Obstacle.new()
	item.anchor=anchor
	item.tree=tree
	for mesh in meshes:
		var box: AABB = anchor.global_transform.affine_inverse()*mesh.global_transform*mesh.get_aabb()
		item.bounds=box if item.parts.is_empty() else item.bounds.merge(box)
		item.parts.append(mesh)
	if anchor.name == &"Landscape" and not tree:
		# Exclude the porch steps and overhanging eaves at rabbit height.
		item.bounds = AABB(Vector3(-6.6,0,-5.34),Vector3(5.2,5.24,4.98))
	if item.parts.is_empty() or item.bounds.size.y*anchor.global_basis.y.length()<.88:
		return
	obstacles.append(item)
	anchor.tree_exiting.connect(func(): obstacles.erase(item),CONNECT_ONE_SHOT)

# Fade a roof beside the lane too, before it fills half the view.
func fade_early(anchor: Node3D) -> void:
	for item in obstacles:
		if item.anchor!=anchor:continue
		item.close=true
		item.bounds=AABB(item.bounds.position-Vector3(4,0,0),item.bounds.size+Vector3(8,0,0))

func clear_fades() -> void:
	for item in obstacles:
		item.apply(0.)

func update_sightline(delta: float) -> void:
	var base: Vector3 = target.get_node("Model").global_position
	var offset := (global_position-base).slide(Vector3.UP)
	var towards_camera := offset.normalized()
	var start := maxf(2.6,offset.length()*.38)
	var full := maxf(start+.8,offset.length()*.47)
	var chest := base+Vector3.UP*.86
	var head := base+Vector3.UP*1.5
	for item in obstacles:
		var depth := item.foreground_depth(base,towards_camera)
		var amount := 0.
		# Foreground is on the flat side of the horizon.
		var near := 1.2 if item.close else start
		if depth>near and (item.blocks(chest,global_position) or item.blocks(head,global_position)):
			amount=smoothstep(near,2. if item.close else full,depth)
		item.apply(move_toward(item.fade,amount,delta/(.36 if amount>item.fade else .43)))



