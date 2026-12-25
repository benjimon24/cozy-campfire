extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func picture(filename: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://../references/gameplay/soul/")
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
	await picture("Portrait")
	camera.set_process(true)
	world.conversation.begin(pip)
	for i in 44:await physics_frame
	assert(b.speech>0. and a.interest>.9)
	await picture("Conversation")
	for i in 94:await physics_frame
	assert(b.speech==0. and b.face[3]>.96)
	world.conversation.finish()
	assert(not a.in_chat and not b.in_chat)
	print("PASS attention")
	quit()
