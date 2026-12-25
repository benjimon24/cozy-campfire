extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var world := preload("res://island.tscn").instantiate()
	root.add_child(world)
	world.get_node("Controls").hide()
	var cam := world.get_node("Camera") as Camera3D
	cam.set_process(false)
	cam.fov = 38
	var player := world.get_node("Player") as CharacterBody3D
	player.position = Vector3(-.8,.025,0)
	for frame in 217:
		match frame:
			5: Input.action_press("east")
			23: Input.action_press("run")
			45,139: Input.action_press("jump")
			48,142: Input.action_release("jump")
			91:
				Input.action_release("east")
				Input.action_release("run")
			111:
				Input.action_press("west")
				Input.action_press("run")
			179: Input.action_release("run")
			203: Input.action_release("west")
		var anchor := player.position
		anchor.y = 0
		var angle := 1.25*cos(frame*.035)
		cam.position = anchor+Vector3(angle,3.24,5.88)
		cam.look_at(anchor+Vector3(0,1.63,0))
		await process_frame
	quit()

