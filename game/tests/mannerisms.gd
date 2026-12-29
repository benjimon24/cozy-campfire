extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func picture(filename: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://../references/gameplay/mannerisms/")
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder+filename+".png")

func run() -> void:
	var world := preload("res://island.tscn").instantiate()
	root.add_child(world)
	# Exercise the weather layer in isolation. social.gd separately tests interruptions.
	world.social.quiet=30.
	var camera = world.get_node("Camera")
	var player = world.get_node("Player")
	var pip = world.get_node("Panda")
	var actor = player.get_node("Model")
	var model: Node3D=actor.get_node("Rabbit")
	var settings = world.get_node("WorldSettings")
	var a=actor.rig
	var b=pip.rig
	assert(a.get_bone_count()==b.get_bone_count())
	for i in a.get_bone_count():
		assert(a.get_bone_name(i)==b.get_bone_name(i))
		assert(a.get_bone_parent(i)==b.get_bone_parent(i))
	settings.choose("time",0)
	settings.choose("weather",0)
	settings.toggle_button.hide()
	world.get_node("Controls").hide()
	world.get_node("Prompt").modulate.a=0.
	player.position=Vector3(10.03,.01,.12)
	pip.position=Vector3(11.66,.01,.12)
	pip.pause=50.
	for i in 60:await physics_frame
	settings.choose("weather",4)
	for rig in [a,b]:
		rig.habits.cooldown=0.
		rig.habits.still=0.
		rig.habits.act=""
		rig.habits.last=""
		rig.habits.weather_seen=-1
	for i in 109:await physics_frame
	print("Live: ",a.habits.act," / ",b.habits.act)
	assert(a.habits.act=="flake" and b.habits.act=="catch")
	await picture("Live")
	player.set_physics_process(false)
	actor.rotation.y=PI+.2
	pip.get_node("Pip").rotation.y=PI-.2
	pip.set_physics_process(false)
	camera.set_process(false)
	camera.attributes=null
	camera.position=Vector3(10.85,1.52,3.78)
	camera.look_at(Vector3(10.85,1.165,.12))
	camera.fov=42
	actor.set_process(false)
	var motion=preload("res://characters/motion.gd")
	for weather in [4,2,3]:
		settings.snow.restart()
		settings.rain.restart()
		settings.choose("weather",weather)
		for rig in [a,b]:
			rig.habits.cooldown=0.
			rig.habits.last=""
			rig.habits.weather_seen=-1
			rig.habits.still=2.
			rig.habits.act=""
		for i in 60:await physics_frame
		for i in 42:
			for rig in [a,b]:
				motion.pose_character(rig,1./60.,1.+i/60.,0.,0.,0.,{"idle":true})
		print(a.habits.act," / ",b.habits.act)
		if weather==4:assert(a.habits.act=="flake" and b.habits.act=="catch")
		if weather==3:assert(a.habits.act=="listen" and b.habits.act=="brace")
		if weather==2:assert(a.habits.act=="drops" and b.habits.act=="huddle")
		await picture("Weather"+str(weather))
		for rig in [a,b]:
			motion.pose_character(rig,.016,2.,0.,1.)
			assert(rig.habits.amount==0.)
	settings.choose("weather",0)
	var flowers=Node3D.new()
	world.add_child(flowers)
	flowers.add_to_group("props")
	flowers.set_meta("kind","flowers")
	flowers.global_position=model.global_position-model.global_basis.z
	a.habits.cooldown=0.
	a.habits.still=2.
	a.habits.tick(a,.1,true)
	assert(a.habits.act=="sniff")
	a.react("Cheer")
	a.habits.tick(a,.1,true)
	assert(a.habits.amount==0.)
	var fire=preload("res://objects/campfire.gd").new()
	flowers.set_meta("kind","campfire")
	flowers.set_meta("effect",fire)
	flowers.global_position=pip.model.global_position-pip.model.global_basis.z*.9
	b.habits.cooldown=0.
	b.habits.still=2.
	b.habits.tick(b,.4,true)
	assert(b.habits.act=="warm")
	fire.lit=false
	b.habits.tick(b,.4,true)
	b.habits.tick(b,.4,true)
	assert(b.habits.act=="")
	b.habits.last=""
	b.habits.choose(b)
	assert(b.habits.act!="warm")
	flowers.free()
	fire.free()
	print("PASS mannerisms")
	quit()