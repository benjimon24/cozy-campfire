extends SceneTree

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../references/gameplay/characters/"))
	run.call_deferred()

func run() -> void:
	var world := preload("res://island.tscn").instantiate()
	root.add_child(world)
	var camera = world.get_node("Camera")
	var player = world.get_node("Player")
	var pip = world.get_node("Panda")
	var settings = world.get_node("WorldSettings")
	settings.choose("time",0)
	settings.choose("weather",0)
	settings.toggle_button.hide()
	world.get_node("Controls").hide()
	camera.set_process(false)
	camera.attributes = null
	pip.set_physics_process(false)
	pip.position = Vector3(11,0,1)
	player.position = Vector3(12.5,0,1)
	pip.get_node("Pip").rotation.y = 2.65
	player.get_node("Model").rotation.y = -2.9
	camera.position = Vector3(11.65,1.62,4.65)
	camera.look_at(Vector3(11.65,1.16,1))
	camera.fov = 46
	for i in 85:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../references/gameplay/characters/Characters.png"))
	pip.get_node("Pip").rotation.y=1.15
	camera.position=Vector3(10.2,1.69,4.1)
	camera.look_at(Vector3(11,.95,1))
	camera.fov=40
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../references/gameplay/characters/PipTail.png"))
	settings.toggle_button.show()
	settings.toggle()
	camera.position=Vector3(3,10,17)
	camera.look_at(Vector3(4,0,0))
	camera.fov=48
	settings.choose("time",settings.TIMES.size())
	settings.choose("weather",6)
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../references/gameplay/characters/AutoWorld.png"))
	quit()


