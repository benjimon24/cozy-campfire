extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var world := preload("res://island.tscn").instantiate()
	root.add_child(world)
	world.get_node("Controls").hide()
	var camera := world.get_node("Camera") as Camera3D
	var player := world.get_node("Player") as CharacterBody3D
	camera.set_process(false)
	camera.attributes = null
	camera.fov = 37
	player.position = Vector3(.15,.025,3.15)
	for frame in 296:
		match frame:
			5: Input.action_press("east")
			33: Input.action_release("east")
			45: Input.action_press("south")
			78: Input.action_release("south")
			89: Input.action_press("east")
			158: Input.action_release("east")
			170:
				player.position = Vector3(-5.33,.01,4.06)
				player.get_node("Model").rotation.y = -.55
				var camp = world.get_node("Campfire")
				camp.dusk = true
				camp.amount = 1.
				camp.set_sky(1.)
			184,256: Input.action_press("interact")
			187,259: Input.action_release("interact")
		if frame<170:
			var anchor := Vector3(player.position.x,0,player.position.z)
			var zoom := smoothstep(18,42,frame)*(1.-smoothstep(120,150,frame))
			camera.position = anchor+Vector3(1.21,3.32,6.55).lerp(Vector3(.39,1.51,4.46),zoom)
			camera.look_at(anchor+Vector3(0,lerpf(.83,-.36,zoom),0))
		else:
			camera.position = Vector3(-3.51,2.44,9.38)
			camera.look_at(Vector3(-4.65,1.16,3.1))

		await process_frame
	quit()


