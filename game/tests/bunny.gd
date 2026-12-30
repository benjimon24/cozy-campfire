extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func picture(filename: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://../references/gameplay/bunny/")
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder+filename+".png")

func run() -> void:
	var world := preload("res://island.tscn").instantiate()
	root.add_child(world)
	var camera = world.get_node("Camera")
	var player = world.get_node("Player")
	var pip = world.get_node("Panda")
	var actor = player.get_node("Model")
	var model: Node3D=actor.get_node("Rabbit")
	var settings = world.get_node("WorldSettings")
	var transforms := {"Coat":Vector3(0,.46,0),"Head":Vector3(0,1.03,0),"Eyes":Vector3(0,1.355,0),"Satchel":Vector3(0,.77,.2),"EarL":Vector3(-.186,1.59,0),"EarR":Vector3(.186,1.59,0),"ArmL":Vector3(-.317,.858,0),"ArmR":Vector3(.317,.858,0),"BootL":Vector3(-.183,.42,0),"BootR":Vector3(.183,.42,0)}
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
	pip.position=Vector3(14,.05,1)
	player.position=Vector3(10.9,.01,.12)
	for i in 80:
		await physics_frame
	player.set_physics_process(false)
	actor.rotation.y=PI+.48
	await picture("Gameplay")
	camera.set_process(false)
	camera.attributes=null
	camera.position=Vector3(10.9,1.57,3.84)
	camera.look_at(Vector3(10.9,1.17,.12))
	camera.fov=41
	await picture("GamePortrait")
	actor.rotation.y=.34
	await picture("Backpack")
	actor.set_process(false)
	actor.elapsed=2.8
	actor._process(0.)
	var eyes: Node3D=model.get_node("Eyes")
	assert(eyes.scale.y<.06)
	var skull: Node3D=model.get_node("Head")
	var closed := skull.transform.affine_inverse()*eyes.transform*Vector3(0,.16,0)
	actor.elapsed=3.1
	actor._process(0.)
	assert(eyes.scale.y>.99)
	assert(closed.distance_to(skull.transform.affine_inverse()*eyes.transform*Vector3(0,.16,0))<.001)
	print("Bunny OK | ten pivots, coat map, finishes and blink")
	quit()



