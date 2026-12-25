extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func picture(filename: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://../references/gameplay/rig/")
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
	for rig in [a,b]:
		assert(rig.mouth.get_blend_shape_count()==3)
		for item in rig.wardrobe.shirt:
			if item.get_meta("role")=="Shirt":
				assert(item.find_blend_shape_by_name("Collar")>=0)
				for i in item.mesh.get_surface_count():
					assert(item.mesh.surface_get_format(i)&Mesh.ARRAY_FORMAT_TEX_UV)
		assert(not rig.equip("vest","missing"))
		assert(not rig.set_expression("missing"))
		rig.apply_pose(.2)
	await picture("Original")
	for mood in ["neutral","sad","surprised","angry","sleepy","embarrassed","laughing","excited","happy"]:
		for rig in [a,b]:
			assert(rig.set_expression(mood))
			rig.apply_pose(.45)
			assert(rig.expression==mood)
			assert(rig.mouth.get_parent()==rig.sockets.Head)
		await picture(mood.capitalize()+"Face")
	assert(a.dress("pip") and b.dress("rabbit"))
	for rig in [a,b]:
		assert(rig.worn.suit==("" if rig==a else "rabbit"))
		for slot in rig.wardrobe:
			for mesh in rig.wardrobe[slot]:
				assert(mesh.visible==(mesh.get_meta("source")==rig.worn[slot] and (slot!="bottom" or rig.worn.suit=="")))
	await picture("Swapped")
	actor.rotation.y=.25
	pip.get_node("Pip").rotation.y=-.25
	await picture("Back")
	actor.rotation.y=PI+.2
	pip.get_node("Pip").rotation.y=PI-.2
	for rig in [a,b]:
		rig.dress(rig.species)
		for action in ["guitar","reach","eat","wave"]:
			assert(rig.play_action(action))
			rig.apply_pose(.42)
			var arm=rig.drivers["ArmR" if rig==a else "PawR"]
			arm.rotation=Vector3.ZERO
			rig.gesture(arm,true)
			rig.apply_pose(0.)
			assert(arm.rotation.length()>.4)
			assert(rig.get_bone_pose_rotation(rig.find_bone("ArmR")).angle_to(Quaternion.IDENTITY)>.35)
	await picture("Wave")
	var motion=preload("res://characters/motion.gd")
	for state in ["Walk","Run","Swim","Jump","Sit"]:
		for rig in [a,b]:
			rig.action_time=0.
			rig.set_expression("happy")
			motion.pose_character(rig,.33,1.,1.1,1. if state in ["Walk","Run"] else 0.,1. if state=="Sit" else 0.,{
				"sprint":float(state=="Run"),"swim":float(state=="Swim"),"stroke":.7,"air":float(state=="Jump")})
			assert(absf(rig.drivers.BootR.rotation.x)>.3)
		await picture(state)
	for rig in [a,b]:
		motion.pose_character(rig,.1,0.,0.,0.)
		rig.equip("neck","")
		rig.equip("back","")
		rig.equip("vest","")
		rig.equip("suit","")
	await picture("Layers")
	a.equip("shirt","pip")
	b.equip("shirt","rabbit")
	await picture("Shirts")
	for rig in [a,b]:rig.dress(rig.species)
	settings.toggle()
	settings.switch_page()
	var closet=settings.wardrobe
	assert(closet.target==a)
	closet.pick("Look",1)
	closet.pick("Scarf",0)
	assert(a.worn.vest=="pip" and a.worn.neck=="rabbit")
	closet.cycle_face()
	closet.cycle_action()
	for i in 14:await process_frame
	await picture("Wardrobe")
	closet.pick("Fit",1)
	assert(closet.target==b)
	closet.pick("Legs",0)
	assert(b.worn.suit=="rabbit" and b.worn.vest=="")
	closet.pick("Fit",2)
	var snapshots=preload("res://town_save.gd").new()
	var data=snapshots.capture(world)
	assert(snapshots.valid(world,data))
	assert(data.rabbit_outfit==a.worn and data.pip_outfit==b.worn)
	data.pip_outfit.suit="bad"
	assert(not snapshots.valid(world,data))
	data.erase("pip_outfit")
	data.erase("rabbit_outfit")
	assert(snapshots.valid(world,data))
	settings.toggle()
	# Exercise the production loader with isolated test snapshots.
	snapshots.directory="user://rig_tests/"+str(Time.get_ticks_usec())
	var fresh=snapshots.save(world)
	assert(fresh!="")
	a.dress("rabbit")
	assert(snapshots.restore(world,fresh))
	assert(a.worn.vest=="pip" and b.worn.suit=="rabbit")
	var old=FileAccess.open(snapshots.directory.path_join("island_legacy.json"),FileAccess.WRITE)
	old.store_string(JSON.stringify(data))
	old.close()
	assert(snapshots.restore(world,"island_legacy.json"))
	assert(a.worn.suit=="rabbit" and b.worn.vest=="pip")
	for filename in snapshots.files():
		DirAccess.remove_absolute(snapshots.directory.path_join(filename))
	DirAccess.remove_absolute(snapshots.directory)
	print("PASS shared bones, garment visibility, expressions, gesture poses")
	quit()

