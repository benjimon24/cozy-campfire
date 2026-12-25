extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var world := preload("res://island.tscn").instantiate()
	root.add_child(world)
	var settings = world.get_node("WorldSettings")
	settings.choose("time",0)
	settings.choose("weather",0)
	settings.toggle_button.hide()
	world.get_node("Controls").hide()
	var player = world.get_node("Player")
	player.position=Vector3(22.65,.035,0.)
	for frame in 225:
		match frame:
			25: Input.action_press("east")
			197: Input.action_release("east")
		await process_frame
	print("Reached ",player.position)
	quit()
