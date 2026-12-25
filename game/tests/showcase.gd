extends SceneTree

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../references/gameplay/showcase/"))
	run.call_deferred()

func run() -> void:
	var world := preload("res://island.tscn").instantiate()
	root.add_child(world)
	var cam = world.get_node("Camera")
	var rabbit = world.get_node("Player")
	var book = world.get_node("Builder")
	var pip = world.get_node("Panda")
	cam.set_process(false)
	cam.attributes = null
	world.get_node("Controls").hide()
	rabbit.position = Vector3(10.02,.05,-.26)
	for i in 330:
		if i<70:
			cam.position = Vector3(9.72,1.95,5.53)
			cam.look_at(Vector3(9.33,1.14,-.48))
			cam.fov=29
			rabbit.get_node("Model").rotation.y=1.27
		match i:
			13,260: Input.action_press("interact")
			16,263: Input.action_release("interact")
			70:
				book.toggle()
				book.center=Vector3(10.45,0,.0)
				book.select("goal")
			79,117,141,166:
				book.pointer_override=cam.unproject_position(Vector3(13.5,0,-2) if i<117 else Vector3(13.5,0,1))
			99,158: book.pending=true
			113: book.write("bouncy football")
			172:
				book.toggle()
				world.get_node("Controls").hide()
				rabbit.position=Vector3(10.75,.01,2.16)
				cam.position=Vector3(9.64,2.62,8.58)
				cam.look_at(Vector3(11.82,1.78,1.77))
				cam.fov=41
			180:
				rabbit.get_node("Model").rotation.y = -2.58
				Input.action_press("jump")
			183: Input.action_release("jump")
			205: Input.action_press("east")
			224: Input.action_release("east")
			225: Input.action_press("north")
			228: Input.action_release("north")
			235:
				rabbit.get_node("Model").rotation.y=0
				cam.position=Vector3(10.64,3.2,6.43)
				cam.look_at(Vector3(13.36,.72,-.1))
				cam.fov=42
		if i in [45,143,191,279]:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../references/gameplay/showcase/shot"+str(i)+".png"))
		await process_frame
	print("Placed ",world.placed.size()," score ",world.games.score)
	quit()






