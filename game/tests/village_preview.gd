extends SceneTree

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../references/gameplay/village-preview/"))
	run.call_deferred()

func capture(name: String) -> void:
	for i in 7:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../references/gameplay/village-preview/"+name+".png"))

func run() -> void:
	var world := preload("res://island.tscn").instantiate()
	world.extra_villagers=true
	root.add_child(world)
	var cam = world.get_node("Camera")
	var player = world.get_node("Player")
	var settings = world.get_node("WorldSettings")
	settings.choose("time",0)
	settings.choose("weather",0)
	settings.toggle_button.hide()
	world.get_node("Controls").hide()
	cam.set_process(false)
	cam.attributes=null
	cam.position=Vector3(14.5,19,29)
	cam.look_at(Vector3(13.8,0,-.2))
	cam.fov=54
	for i in 85:
		await process_frame
	await capture("ExpandedIsland")
	cam.position=Vector3(29.1,14.4,12.9)
	cam.look_at(Vector3(29.5,0,.7))
	cam.fov=48
	await capture("Commons")
	var names := ["Rowan","Bram","Clover","Hazel"]
	for i in names.size():
		var villager=world.get_node(names[i])
		villager.set_physics_process(false)
		villager.position=Vector3(26.6+i*1.7,0,-2.2)
		villager.get_node("Pip").position=Vector3.ZERO
		villager.get_node("Pip").rotation.y=PI+(.11 if i%2==0 else -.13)
		villager.bubble.hide()
	world.get_node("Panda").set_physics_process(false)
	world.get_node("Panda").position=Vector3(33.4,0,-2.2)
	world.get_node("Panda/Pip").rotation.y=PI
	world.get_node("Panda").bubble.hide()
	player.position=Vector3(0,0,3)
	cam.position=Vector3(30,2.05,2.4)
	cam.look_at(Vector3(30,1.04,-2.2))
	cam.fov=78
	await capture("Villagers")
	var fox=world.get_node("Rowan")
	var cat=world.get_node("Clover")
	fox.position=Vector3(28.1,0,-1.6)
	cat.position=Vector3(29.7,0,-1.6)
	fox.model.rotation.y=-PI/2.
	cat.model.rotation.y=PI/2.
	fox.chat(cat)
	for v in [fox,cat]:
		v.bubble_label.text=v.message.text
		v.bubble.show()
	cam.position=Vector3(28.9,1.9,2.2)
	cam.look_at(Vector3(28.9,1.33,-1.6))
	cam.fov=43
	await capture("VillageChat")
	quit()




