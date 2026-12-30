extends CharacterBody3D

@export var walk_speed := 5.2
@export var run_speed := 10.5
@export var jump_speed := 6.6
@export var gravity := 18.0
@export var swim_speed := 2.7

var duck:=0.
var door_walk := false
var facing := Vector3.FORWARD
var seated := false
var log_seat: StaticBody3D
var seat_phase := 0.0
var sit_pose := 0.0
var leaving := false
var pending_jump := false
var start_angle := 0.0
var seat_offset := Vector3.ZERO
var swimming := false
var climbing := false
var swim_phase := 0.0
var climb_phase := 0.0
var climb_from := Vector3.ZERO
var climb_to := Vector3.ZERO
var splash := 0.
@onready var river = $"../River"
@onready var water_y: float = river.get_node("Water").global_position.y
@onready var surface: ShaderMaterial = river.get_node("Water").mesh.material

func sit(seat: StaticBody3D, fire: Vector3) -> void:
	if $Model.busy() or seated or swimming or climbing or not seat.get_node("AffordanceComponent").claim(&"player",seat.get_node("AffordanceComponent").closest(seat.to_local(global_position))):
		return
	log_seat = seat
	seated = true
	leaving = false
	velocity = Vector3.ZERO
	start_angle = $Model.rotation.y
	facing = (fire-seat.global_position).slide(Vector3.UP).normalized()
	var slots = seat.get_node("AffordanceComponent")
	var offset: Vector3 = preload("res://objects/panda.gd").seat_place(seat,slots.slot(&"player"))
	if not slots.places.is_empty():facing = -offset.normalized()
	seat_offset = to_local(seat.global_position+offset+Vector3.UP*float(seat.get_meta("height",.105))+facing*.126)

func stand() -> void:
	if seated:
		leaving = true

func update_seat(delta: float) -> void:
	# A short turn, weight over the cushion, then a soft compression.
	seat_phase = move_toward(seat_phase,0. if leaving else 1.,delta/(.35 if leaving else .46))
	var travel := smoothstep(.07,.83,seat_phase)
	var lift := smoothstep(.09,.57,seat_phase)
	var land := smoothstep(.54,.88,seat_phase)
	var relax := smoothstep(.88,1.,seat_phase)
	var height := seat_offset.y*lift+.105*(lift-land)-.034*(land-relax)
	if leaving:height-=.039*sin(PI*seat_phase)
	$Model.position=seat_offset.slide(Vector3.UP)*travel+Vector3.UP*height
	$Model.rotation.y=lerp_angle(start_angle,atan2(-facing.x,-facing.z),smoothstep(.0,.55,seat_phase))
	sit_pose=smoothstep(.32,.91,seat_phase)
	if leaving and seat_phase <= 0.:
		log_seat.get_node("AffordanceComponent").release(&"player")
		log_seat = null
		seated = false
		leaving = false
		facing = Vector3.FORWARD.rotated(Vector3.UP,start_angle)

func face(direction: Vector3) -> void:
	if direction.length_squared() > .01:
		facing = direction.normalized()
		$Model.rotation.y = atan2(-direction.x,-direction.z)

func update_water(delta: float, direction: Vector3) -> void:
	var speed := swim_speed*(1.55 if Input.is_action_pressed("run") else 1.)
	swim_phase += delta*(3.4+direction.length()*speed*1.82)
	var float_y := water_y-.77+.043*sin(swim_phase)
	velocity = velocity.move_toward(direction*speed,delta*18.)
	velocity.y = clampf((float_y-position.y)*9.,-4.8,3.)
	face(direction)
	move_and_slide()
	# A swimmer pressing into an island pulls up onto an unobstructed ledge.
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		if not hit.get_collider().is_in_group("shore") or direction.dot(hit.get_normal()) > -.46:
			continue
		var inward := -hit.get_normal().slide(Vector3.UP).normalized()
		var goal := position+inward*1.14
		goal.y = .025
		if not river.can_land(goal,self):
			continue
		climb_from = position
		climb_to = goal
		climb_phase = 0.
		climbing = true
		swimming = false
		velocity = Vector3.ZERO
		face(inward)
		break

func update_climb(delta: float) -> void:
	climb_phase = minf(1.,climb_phase+delta/.53)
	position = climb_from.lerp(climb_to,smoothstep(.27,1.,climb_phase))
	position.y = lerpf(climb_from.y,climb_to.y,smoothstep(0.,.63,climb_phase))+.21*sin(PI*climb_phase)
	if climb_phase >= 1.:
		climbing = false

func _physics_process(delta: float) -> void:
	if $Model.busy():
		velocity=Vector3.ZERO
		return
	var axis := Vector2.ZERO if $"../Builder".opened else Input.get_vector("west","east","north","south")
	var jump: bool = not $"../Builder".opened and Input.is_action_just_pressed("jump")
	var view=get_viewport().get_camera_3d()
	if view:axis=axis.rotated(-view.rotation.y)
	splash = maxf(0.,splash-delta*1.62)
	surface.set_shader_parameter("swimmer",Vector4(position.x,position.z,float(swimming),splash))
	surface.set_shader_parameter("paddle",Vector2(velocity.x,velocity.z))
	if seated:
		if not axis.is_zero_approx() or jump:
			pending_jump = pending_jump or jump
			stand()
		update_seat(delta)
		return
	if climbing:
		update_climb(delta)
		return
	if swimming and jump:
		swimming = false
		velocity.y = 7.8
		splash = 1.
		return
	if swimming:
		update_water(delta,Vector3(axis.x,0,axis.y))
		return
	jump = jump or pending_jump
	pending_jump = false
	var speed := run_speed if Input.is_action_pressed("run") else walk_speed
	var horizontal := axis*speed
	if is_on_floor():
		velocity.y = jump_speed if jump else 0.
	else:
		velocity.y -= gravity*delta
		horizontal = Vector2(velocity.x,velocity.z).move_toward(horizontal,delta*11.0)
	velocity.x = horizontal.x
	velocity.z = horizontal.y
	if horizontal.length_squared()>.01:
		facing=Vector3(horizontal.x,0,horizontal.y).normalized()
		$Model.rotation.y=lerp_angle($Model.rotation.y,atan2(-facing.x,-facing.z),1.-exp(-27.*delta))
	move_and_slide()
	if position.y < water_y and velocity.y <= 0. and not is_on_floor():
		swimming = true
		splash = 1.
		velocity *= .38










var reactions:CanvasLayer
func _ready():
	reactions=preload("res://expression_menu.gd").new()
	reactions.name="Reactions"
	add_child(reactions)
	reactions.chosen.connect(react)

func react(kind:String):
	reactions.hide()
	show_face()
	$Model.rig.react(kind)
	# Neighbours in Riverbend see it and answer in their own way.
	if is_inside_tree():preload("res://riverbend/moods.gd").share(get_parent(),kind,self)

# Turn to the camera, leaning toward the nearest neighbour, so both can see.
func show_face():
	var eye:=get_viewport().get_camera_3d()
	if seated or swimming or climbing or eye==null:return
	var to:Vector3=(eye.global_position-global_position).slide(Vector3.UP)
	if to.length()<.1:return
	var yaw:=atan2(-to.x,-to.z)
	var near:=3.2
	for other in get_tree().get_nodes_in_group("villagers"):
		var gap:Vector3=(other.global_position-global_position).slide(Vector3.UP)
		if gap.length()<near and other.is_visible_in_tree():
			near=gap.length()
			yaw=atan2(-to.x,-to.z)+clampf(angle_difference(atan2(-to.x,-to.z),atan2(-gap.x,-gap.z)),-.62,.62)
	facing=Vector3(-sin(yaw),0,-cos(yaw))
	var body:Node3D=$Model
	var turn:=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	turn.tween_property(body,"rotation:y",body.rotation.y+angle_difference(body.rotation.y,yaw),.2)

func _unhandled_key_input(event):
	if event.pressed and not event.echo:
		if event.keycode==KEY_R and not $Model.busy() and not $"../Builder".opened and not get_parent().get("entering"):
			reactions.visible=not reactions.visible
		elif event.keycode in [KEY_ESCAPE,KEY_CTRL,KEY_E]:reactions.hide()
		elif reactions.visible and reactions.press(event.keycode):get_viewport().set_input_as_handled()
