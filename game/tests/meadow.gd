extends SceneTree

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../references/gameplay/meadow/"))
	run.call_deferred()

func shot(name: String) -> void:
	for i in 5:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../references/gameplay/meadow/"+name+".png"))

func run() -> void:
	var world := preload("res://island.tscn").instantiate()
	root.add_child(world)
	var builder = world.get_node("Builder")
	var panda = world.get_node("Panda")
	var player = world.get_node("Player")
	var cam = world.get_node("Camera")
	await shot("play")
	var ctrl := InputEventKey.new()
	ctrl.keycode = KEY_CTRL
	ctrl.physical_keycode = KEY_CTRL
	ctrl.pressed = true
	ctrl.ctrl_pressed = true
	Input.parse_input_event(ctrl)
	for i in 4:
		await process_frame
	assert(builder.opened)
	ctrl.pressed = false
	ctrl.ctrl_pressed = false
	Input.parse_input_event(ctrl)
	builder.center = Vector3(10.8,0,1.)
	builder.select("flowers")
	builder.pointer_override = Vector2(678,372)
	await shot("menu")
	builder.toggle()
	world.get_node("Controls").hide()
	cam.set_process(false)
	cam.position = Vector3(10,1.57,3.53)
	cam.look_at(panda.position+Vector3.UP*.88)
	cam.fov = 34
	await shot("pip")
	cam.position = Vector3(13,10,12)
	cam.look_at(Vector3(12,0,0))
	cam.fov = 52
	await shot("meadow")
	quit()



