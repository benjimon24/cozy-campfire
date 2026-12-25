extends SceneTree

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../references/gameplay/postcard/"))
	run.call_deferred()

func run() -> void:
	var world := preload("res://island.tscn").instantiate()
	root.add_child(world)
	world.get_node("Controls").hide()
	var camera := world.get_node("Camera") as Camera3D
	for shot in ["follow","river","portrait","campfire","dusk","trees"]:
		if shot == "river":
			camera.set_process(false)
			camera.global_position = Vector3(3,12,19)
			camera.look_at(Vector3(2,0,-1))
			camera.attributes = null
			camera.fov = 43
		if shot == "portrait":
			world.get_node("Player/Model").rotation.y = 2.7
			camera.global_position = Vector3(0,1.72,6.65)
			camera.look_at(Vector3(0,1.17,3))
			camera.fov = 41
			var lens := CameraAttributesPractical.new()
			lens.dof_blur_far_enabled = true
			lens.dof_blur_far_distance = 4.4
			lens.dof_blur_far_transition = 4.0
			lens.dof_blur_amount = .07
			camera.attributes = lens
		if shot == "campfire":
			world.get_node("Player/Model").rotation.y = -.32
			world.get_node("Player").position = Vector3(-5.35,0,5.18)
			camera.global_position = Vector3(-4.78,2.26,10.25)
			camera.look_at(Vector3(-3.42,1.29,2.43))
			camera.fov = 38
			camera.attributes = null
		if shot == "dusk":
			var camp = world.get_node("Campfire")
			camp.dusk = true
			camp.amount = 1.0
			camp.set_sky(1.0)
			world.get_node("Player").sit(camp.logs[0],camp.global_position)
			for step in 54:
				await physics_frame
		if shot == "trees":
			world.get_node("Campfire").set_sky(0.)
			camera.global_position = Vector3(6.6,2.08,7.1)
			camera.look_at(Vector3(10.3,2.21,-2))
			camera.fov = 44
		for i in 12:
			await RenderingServer.frame_post_draw
		var path := ProjectSettings.globalize_path("res://../references/gameplay/postcard/"+shot+".png")
		print("Capture ",path," ",root.get_texture().get_image().save_png(path))
	quit()





