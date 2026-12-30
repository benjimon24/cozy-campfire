extends Node3D

@onready var rabbit := $Rabbit
var elapsed := 0.0
var weight := 0.0
var stride := 0.0
const Motion = preload("res://characters/motion.gd")
const Rig = preload("res://characters/chibi_rig.gd")
const ShellPickup = preload("res://characters/shell_pickup.gd")
var rig := Rig.new()
var umbrella: Node3D

func _ready() -> void:
	rig.install(rabbit,"rabbit")
	rig.friend=get_node_or_null("../../Panda")
	umbrella=preload("res://characters/umbrella.gd").new()
	umbrella.setup(get_parent(),rig,"rabbit")

var run_mix := 0.0
var air_mix := 0.0
var shoot := 0.
func gesture(kind: String) -> void:
	rig.play_action(kind,1.4 if kind=="guitar" else .85)

var landing := 0.0
var was_airborne := false
var paddle_mix := 0.0

func _process(delta: float) -> void:
	elapsed += delta
	shoot = move_toward(shoot,0.,delta*2.7)
	var body := get_parent() as CharacterBody3D
	var seated: bool = body.get("seated")
	var wet: bool = body.get("swimming")
	var climbing: bool = body.get("climbing")
	var pose: float = body.get("sit_pose")
	var phase: float = body.get("seat_phase")
	var hop := sin(phase*PI)
	var stroke: float = body.get("swim_phase")
	paddle_mix = move_toward(paddle_mix,float(wet),delta*6.)
	var airborne := not body.is_on_floor() and not seated and not wet and not climbing
	var motion := body.get_real_velocity()
	var speed := 0.0 if seated or wet or climbing else Vector2(motion.x,motion.z).length()
	if busy():speed=0.
	if not body.is_physics_processing():speed=2.6 if body.get("door_walk") else 0.
	var walk: float = body.get("walk_speed")
	var run: float = body.get("run_speed")
	if speed>.5 or airborne or wet or climbing:rig.settle_down()
	weight = move_toward(weight,clampf(speed/walk,0,1),delta*10.)
	run_mix = move_toward(run_mix,smoothstep(walk,run,speed),delta*6.)
	air_mix = move_toward(air_mix,float(airborne),delta*10.)
	if was_airborne and body.is_on_floor():
		landing = 1.0
	was_airborne = airborne
	landing = move_toward(landing,0.,delta*5.5)
	var sprint := smoothstep(0.,1.,run_mix)
	var ground := 1.-air_mix
	stride += delta * speed * lerpf(2.36,1.84,sprint) * ground
	var bend:=0.
	var grip:=0.
	var target:=Vector3.ZERO
	var acting:={}
	if is_instance_valid(held) and kind=="shell":
		pickup_time+=delta
		var t=clampf(pickup_time/.86,0.,1.)
		acting=ShellPickup.pose(t)
		bend=acting.bend
		# Stop short enough that the deep reach lands the paws on the shell.
		var distance=clampf(pickup_start.z+.56,-1.,.41)
		var move=ShellPickup.travel(t,distance)
		position=basis*Vector3(0,move.y,distance*move.x)
		target=ShellPickup.shell(t,pickup_start)-basis.inverse()*position
		held.position=target
		held.scale=initial_scale*lerpf(1.,.78,smoothstep(.39,.63,t))*(1.-.99*smoothstep(.87,.99,t))
		held.rotation.x=-1.12*smoothstep(.39,.63,t)
		if t>=.99:put_away()
	elif is_instance_valid(held):
		pickup_time+=delta
		var t=clampf(pickup_time/.86,0.,1.)
		var lift=smoothstep(.31,.62,t)
		var store_item=smoothstep(.74,.98,t)
		var caught=kind=="fish"
		bend=(smoothstep(0.,.29,t)-lift)*(.24 if caught else 1.)
		grip=smoothstep(.04,.3,t)*(1.-smoothstep(.85,1.,t))
		var scoop=pickup_start
		scoop.y=.24 if kind=="apple" else .105
		if caught:
			scoop=Vector3(0,.63,-.62)
		else:
			position=basis*Vector3(0,0,clampf(pickup_start.z+.56,-1.,.41)*bend)
		target=scoop.lerp(Vector3(0,.84,-.52),lift)
		target=target.lerp(Vector3(0,1.13,-.565) if kind=="apple" else Vector3(.45,.71,.16),store_item)
		if caught:
			target=pickup_start.lerp(target,smoothstep(0.,.34,t))
		target-=basis.inverse()*position
		held.position=target-Vector3.UP*(.19 if kind=="apple" else 0.)
		held.scale=initial_scale*(1.-.99*smoothstep(.88 if kind=="apple" else .79,.99,t))
		if kind=="fish":held.rotation.z=.22*sin(t*24.)
		if t>=.99:put_away()
	var state:={
		"idle":body.is_physics_processing() and not busy() and not (seated or airborne or wet or climbing) and body.get("duck")<.01 and shoot<=0.,
		"bend":bend,"grip":grip,"target":target,"duck":body.get("duck"),"hop":hop,"air":air_mix,"sprint":sprint,"swim":paddle_mix,"stroke":stroke,
		"landing":landing,"vertical":body.velocity.y,"shoot":shoot}
	state.merge(acting,true)
	Motion.pose_character(rig,delta,elapsed,stride,weight,pose,state)

func put_away()->void:
	held.queue_free()
	held=null
	position=Vector3.ZERO
	rig.set_expression("content",.48)


var pickup_time:=0.
var handling:=false
var held:Node3D
var pickup_start:Vector3
var initial_scale:Vector3
var kind:String

func busy()->bool:
	return handling or is_instance_valid(held)

func collect(item:Node3D,what:String):
	pickup_time=0.
	held=item
	kind=what
	rig.habits.cue=what
	held.reparent(self,true)
	pickup_start=held.position
	initial_scale=held.scale
	rig.play_action("collect",.86)
	rig.set_expression("curious",.57)

# Props return to their exact authored transforms, even after a rotated placement.
func handle(item:Node3D,action:String):
	handling=true
	var original=item.global_transform
	var music=action=="guitar"
	var tea=action=="sip"
	var span=1.72 if music else 1.34
	rig.play_action(action,span)
	rig.set_expression("content" if music or tea else "curious",span)
	var origin=Vector3(.56,.61,-.394) if music else Vector3(0,.84,-.54)
	var angle=Basis(Vector3.BACK,1.25)*Basis(Vector3.UP,PI) if music else Basis(Vector3.RIGHT,.06 if tea else .93)
	var target=global_transform*Transform3D(angle.scaled(Vector3.ONE*.73) if music else angle,origin)
	var t=create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_interval(.11)
	t.tween_property(item,"global_transform",target,.31)
	if tea:
		var sip=global_transform*Transform3D(Basis(Vector3.RIGHT,.48),Vector3(0,1.08,-.56))
		t.tween_property(item,"global_transform",sip,.21)
		t.tween_interval(.17)
		t.tween_property(item,"global_transform",target,.18)
	else:
		t.tween_interval(span-.78)
	t.tween_property(item,"global_transform",original,.36)
	await t.finished
	handling=false




