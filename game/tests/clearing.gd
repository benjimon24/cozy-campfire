extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var world := preload("res://island.tscn").instantiate()
	root.add_child(world)
	world.get_node("Controls").hide()
	var cam := world.get_node("Camera") as Camera3D
	cam.set_process(false)
	cam.fov = 39
	var camp = world.get_node("Campfire")
	var player = world.get_node("Player")
	player.position = Vector3(-5.35,0,5.18)
	player.sit(camp.logs[0],camp.global_position)
	for frame in 240:
		var t := smoothstep(0,239,frame)
		cam.position = Vector3(-4.81,2.44,10.74).lerp(Vector3(-3.04,1.92,9.52),t)
		cam.look_at(Vector3(-3.74,1.29,2.43))
		if frame == 50:
			camp.dusk = true
		await process_frame
	quit()
