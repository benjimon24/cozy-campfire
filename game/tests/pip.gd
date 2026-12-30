extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func picture(filename: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://../references/gameplay/pip/")
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder+filename+".png")

func run() -> void:
	var world := preload("res://island.tscn").instantiate()
	root.add_child(world)
	var camera = world.get_node("Camera")
	var player = world.get_node("Player")
	var pip = world.get_node("Panda")
	var model: Node3D=pip.get_node("Pip")
	var settings = world.get_node("WorldSettings")
	var transforms := {"Body":Vector3.ZERO,"Head":Vector3(0,.96,0),"PawL":Vector3(-.322,.793,0),"PawR":Vector3(.322,.793,0),"BootL":Vector3(-.173,.37,0),"BootR":Vector3(.173,.37,0),"Tail":Vector3(0,.419,.17)}
	assert(model.get_child_count()==transforms.size()+1)
	var skeleton := model.get_node("ChibiBaseRig") as Skeleton3D
	assert(skeleton.get_bone_count()>=20)
	var painted := false
	var fibres := 0
	for key in transforms:
		assert(model.get_node(key).position.is_equal_approx(transforms[key]))
	for item in skeleton.get("parts"):
		assert(item.get_parent() is BoneAttachment3D)
		var key: String=item.get_meta("pivot")
		for i in item.mesh.get_surface_count():
			assert(item.mesh.surface_get_format(i)&Mesh.ARRAY_FORMAT_COLOR)
			var mat = item.get_active_material(i)
			if mat.shader==preload("res://objects/pip_coat.gdshader"):
				assert(key=="Head")
				if mat.get_shader_parameter("mantle"):
					assert(item.mesh.surface_get_format(i)&Mesh.ARRAY_FORMAT_TEX_UV)
					assert(mat.get_shader_parameter("coat_map").get_width()==2048)
					painted=true
			else:
				assert(mat.shader==preload("res://objects/pip.gdshader"))
		if item.has_node("Nap"):
			assert(item.get_node("Nap").material_override==null and item.get_node("Nap").visibility_range_end>0.)
			fibres+=1
	assert(painted)
	assert(fibres>=6)
	settings.choose("time",0)
	settings.choose("weather",0)
	settings.toggle_button.hide()
	world.get_node("Controls").hide()
	pip.position=Vector3(10.9,.01,.12)
	player.position=Vector3(12.33,.01,1.14)
	pip.pause=10.
	for i in 82:
		await physics_frame
	await picture("Gameplay")
	pip.greet()
	for i in 12:
		await physics_frame
	assert(model.get_node("PawR").rotation.z>1.05)
	await picture("Wave")
	pip.hello=0.
	pip.message.text=""
	await physics_frame
	await physics_frame
	pip.set_physics_process(false)
	world.get_node("Prompt").modulate.a=0.
	camera.set_process(false)
	camera.attributes=null
	model.rotation.y=PI+.48
	player.position=Vector3(14,.05,1)
	camera.position=Vector3(10.7,1.51,3.39)
	camera.look_at(Vector3(10.7,1.03,.12))
	camera.fov=41
	await picture("GamePortrait")
	camera.position=Vector3(10.83,1.49,2.24)
	camera.look_at(Vector3(10.83,1.46,.12))
	camera.fov=34
	await picture("Head")
	model.rotation.y=PI
	await picture("HeadFront")
	model.rotation.y=.23
	await picture("HeadBack")
	model.rotation.y=PI+.48
	pip.set_physics_process(true)
	player.position=Vector3(14,.05,1)
	pip.pause=0.
	pip.choose()
	var start: Vector3=pip.position
	var swung := false
	for i in 104:
		await physics_frame
		if absf(model.get_node("BootR").rotation.x)>.26:
			swung=true
	assert(swung and start.distance_to(pip.position)>.25)
	var log_seat=world.spawn("log",Vector3(10.9,0,.12),0.)
	pip.position=Vector3(10.9,.01,-.91)
	model.rotation.y=PI
	pip.seat=log_seat
	assert(log_seat.get_node("AffordanceComponent").claim(pip.actor_id))
	pip.seat_timer=2.
	pip.seat_target=pip.to_local(log_seat.global_position+Vector3.UP*.4)
	for i in 52:
		await physics_frame
	assert(model.get_node("BootR").rotation.x>1.2)
	camera.position=Vector3(10.7,1.78,3.95)
	camera.look_at(Vector3(10.7,1.18,.12))
	await picture("Seated")
	print("PASS Pip materials, pivots, greeting, walk and seat")
	quit()


