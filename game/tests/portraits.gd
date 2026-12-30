extends SceneTree

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../references/gameplay/portraits/"))
	run.call_deferred()

func capture(filename: String) -> void:
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../references/gameplay/portraits/"+filename+".png"))

func run() -> void:
	var world := preload("res://island.tscn").instantiate()
	world.extra_villagers=true
	root.add_child(world)
	var cam = world.get_node("Camera")
	var settings = world.get_node("WorldSettings")
	settings.choose("time",0)
	settings.choose("weather",0)
	settings.toggle_button.hide()
	world.get_node("Controls").hide()
	cam.set_process(false)
	cam.attributes=null
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	world.get_node("Objects").hide()
	var names := ["Panda","Rowan","Bram","Clover","Hazel"]
	for i in names.size():
		var npc=world.get_node(names[i])
		npc.set_physics_process(false)
		npc.position=Vector3(26.9+i*1.55,0,-1.47)
		npc.model.position=Vector3.ZERO
		npc.model.rotation.y=PI
		npc.bubble.hide()
		var head=npc.model.get_node("Head")
		# Rigged characters keep their face under a pivot instead of a mesh.
		if not head is MeshInstance3D:continue
		for j in head.mesh.get_surface_count():
			var mat=head.mesh.surface_get_material(j)
			if mat.resource_name.ends_with("fffefd"):
				assert(head.mesh.surface_get_format(j)&Mesh.ARRAY_FORMAT_COLOR)
	for i in 76:
		await process_frame
	cam.position=Vector3(30,1.8,3.6)
	cam.look_at(Vector3(30,1.09,-1.47))
	cam.size=5.09
	await capture("FaceLineup")
	for i in names.size():
		world.get_node(names[i]).model.rotation.y=PI+.47
	cam.size=2.87
	cam.position.x=28.39
	cam.position.y=2.06
	await capture("FaceDetail")
	cam.position.x=32.32
	cam.size=1.84
	await capture("FaceDetail2")
	for i in names.size():
		world.get_node(names[i]).model.rotation.y=PI+.52
	cam.position.x=29.72
	cam.position.y=1.8
	cam.size=5.09
	await capture("FaceTurn")
	world.get_node("Objects").show()
	world.get_node("Player").position=Vector3(30,.02,.38)
	cam.projection=Camera3D.PROJECTION_PERSPECTIVE
	cam.set_process(true)
	for i in 42:
		await process_frame
	await capture("VillageFollow")
	quit()


