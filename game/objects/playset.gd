extends Node

signal scored(body: Node3D, goal: Node3D)
var score := 0
var last_scorer := ""
var last_goal_time := -100.
var clock := 0.
var banner := Label.new()
var audio := AudioStreamPlayer.new()
var tunes := {}

func _ready() -> void:
	add_child(banner)
	banner.position = Vector2(0,68)
	banner.size.x = get_viewport().get_visible_rect().size.x
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_font_size_override("font_size",32)
	banner.add_theme_color_override("font_outline_color",Color("713716"))
	banner.add_theme_constant_override("outline_size",9)
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(audio)
	audio.volume_db = -12.
	scored.connect(celebrate)

func tune(notes: Array) -> void:
	if DisplayServer.get_name()=="headless":
		return
	var key := str(notes)
	if not tunes.has(key):
		var data := PackedByteArray()
		var frames := 3200*(notes.size()+3)
		data.resize(frames*2)
		for i in frames:
			var level := 0.
			for j in notes.size():
				var t := (i-3200*j)/22050.
				if t<0. or t>.56:
					continue
				var phase: float = TAU*t*notes[j]
				level += (sin(phase)+.3*sin(phase*2.01)+.18*sin(phase*3.))*minf(t*120.,1.)*exp(-9.*t)
			data.encode_s16(i*2,clampi(roundi(level*12800.),-32767,32767))
		var stream := AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate = 22050
		stream.data = data
		tunes[key]=stream
	audio.stream = tunes[key]
	audio.play()

func ball(p: Vector3,scale_factor: float,mass: float,bounce: float) -> RigidBody3D:
	var b := RigidBody3D.new()
	b.mass = .45*mass
	b.position = p+Vector3.UP*(.33*scale_factor+.035)
	b.linear_damp = .71
	b.angular_damp = .91
	b.continuous_cd = true
	b.physics_material_override = PhysicsMaterial.new()
	b.physics_material_override.bounce = clampf(.63*bounce,0.,1.)
	b.physics_material_override.friction = .62
	b.add_to_group("kickable")
	b.set_meta("home",b.position)
	b.set_meta("kicker","")
	b.set_meta("cooldown",0.)
	var collision := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = .329*scale_factor
	collision.shape = sphere
	b.add_child(collision)
	return b

func box(parent: Node3D,p: Vector3,size: Vector3) -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	col.position = p
	parent.add_child(col)

func goal(frame: StaticBody3D,s: float) -> void:
	frame.add_to_group("goals")
	for side in [-1.,1.]:
		box(frame,Vector3(1.43*side,.94,.0)*s,Vector3(.16,1.88,1.)*s)
	box(frame,Vector3(0.,1.85,.45)*s,Vector3(2.99,.17,.17)*s)
	box(frame,Vector3(0.,.89,-.46)*s,Vector3(2.88,1.78,.09)*s)
	var net := Area3D.new()
	net.collision_layer = 0
	net.monitorable = false
	box(net,Vector3(0,.872,.046)*s,Vector3(2.6,1.73,.22)*s)
	frame.add_child(net)
	net.body_entered.connect(cross.bind(frame))

func cross(body: Node3D,frame: Node3D) -> void:
	if not (body.is_in_group("kickable") or body.is_in_group("throwable")):
		return
	if body.get_meta("cooldown",0.)>clock:
		return
	body.set_meta("cooldown",clock+1.35)
	scored.emit(body,frame)

func kick(b: RigidBody3D,dir: Vector3,who: String) -> void:
	if b.get_meta("reset_at",0.)>clock:
		return
	b.sleeping = false
	b.set_meta("kicker",who)
	b.set_meta("last_kick",clock)
	b.linear_velocity = (dir.slide(Vector3.UP).normalized()*8.3+Vector3.UP*2.3)/sqrt(b.mass/.45)
	b.angular_velocity = Vector3.UP.cross(dir)*11.
	tune([155.,237.])

func celebrate(body: Node3D,frame: Node3D) -> void:
	score += 1
	last_scorer = body.get_meta("kicker","")
	last_goal_time = clock
	banner.text = ("Goal!" if last_scorer=="" else last_scorer+" scored!")+"    "+str(score)
	tune([392.,493.88,587.33,783.99])
	if body.has_meta("home"):
		body.set_meta("reset_at",clock+1.19)
	for j in range(4):
		var burst := CPUParticles3D.new()
		burst.amount = 22
		burst.explosiveness = .97
		burst.lifetime = 1.33
		burst.one_shot = true
		burst.spread = 68
		burst.initial_velocity_min = 2.7
		burst.initial_velocity_max = 5.6
		burst.gravity = Vector3(0,-6,0)
		burst.angular_velocity_min = -450
		burst.angular_velocity_max = 450
		burst.direction = Vector3.UP
		var paper := BoxMesh.new()
		paper.size = Vector3(.085,.155,.022)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(["ff6262","ffc035","67ddae","ffe7ba"][j])
		paper.material = mat
		burst.mesh = paper
		add_child(burst)
		burst.global_position = frame.global_position+Vector3.UP*1.25
		burst.finished.connect(burst.queue_free)
		burst.restart()

func _physics_process(delta: float) -> void:
	clock += delta
	banner.visible = clock-last_goal_time<2.35
	for b in get_tree().get_nodes_in_group("kickable"):
		if not b.has_meta("home"):
			continue
		var reset: float = b.get_meta("reset_at",INF)
		if b.position.y < -.96 or clock>=reset:
			b.position = b.get_meta("home")
			b.linear_velocity = Vector3.ZERO
			b.angular_velocity = Vector3.ZERO
			b.remove_meta("reset_at")
			b.set_meta("cooldown",clock+.65)
			b.set_meta("kicker","")




