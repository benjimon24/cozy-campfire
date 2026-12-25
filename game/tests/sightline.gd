extends SceneTree

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../references/gameplay/sightline/"))
	run.call_deferred()

func capture(name: String) -> void:
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../references/gameplay/sightline/"+name+".png"))

func frames(n: int) -> void:
	for i in n:
		await process_frame

func run() -> void:
	var world := preload("res://island.tscn").instantiate()
	root.add_child(world)
	var cam=world.get_node("Camera")
	var p=world.get_node("Player")
	var river=world.get_node("River/Landscape")
	world.get_node("WorldSettings").choose("time",0)
	world.get_node("WorldSettings").choose("weather",0)
	world.get_node("WorldSettings").toggle_button.hide()
	world.get_node("Controls").hide()
	await frames(65)
	var leaves=world.get_node("Objects/Tree03/Visual/LeafBlades Tree03")
	var trunk=world.get_node("Objects/Tree03/Visual/Bark Tree03")
	var distant=world.get_node("Objects/Tree04/Visual/LeafBlades Tree04")
	p.position=Vector3(-8.83,.04,1.95)
	await frames(32)
	assert(leaves.transparency==0. and trunk.transparency==0.)
	p.position=Vector3(-8.83,.04,-1.65)
	await frames(2)
	await capture("TreeBefore")
	await frames(10)
	assert(leaves.transparency>.1 and leaves.transparency<.95)
	assert(trunk.transparency==leaves.transparency and distant.transparency==0.)
	await capture("TreeDuring")
	await frames(25)
	assert(leaves.transparency>.96)
	await capture("TreeAfter")
	world.get_node("Builder").toggle()
	assert(leaves.transparency==0. and trunk.transparency==0.)
	world.get_node("Builder").toggle()
	await frames(32)
	assert(leaves.transparency>.96)
	p.position=Vector3(-4,.04,-5.9)
	await frames(16)
	assert(leaves.transparency>.1 and leaves.transparency<.95)
	await frames(34)
	assert(leaves.transparency==0.)
	assert(world.cottage.get_node("Visual/Honey Cottage").transparency==0.)
	assert(world.cottage.get_node("Visual/Hearth").transparency==0.)
	p.position=Vector3(11,.04,-2.)
	var tree=world.spawn("orchard",Vector3(11,0,2.86),.33)
	var crate=world.spawn("crate",Vector3(11,0,-.46),.42,{"size":2.5})
	var crate_mesh=crate.get_node("Visual").get_child(0)
	await frames(35)
	assert(tree.get_node("Visual/LeafBlades").transparency>.96)
	assert(crate_mesh.transparency==0.)
	await capture("ForegroundOnly")
	cam.aerial=true
	await frames(62)
	assert(tree.get_node("Visual/LeafBlades").transparency==0.)
	assert(crate_mesh.transparency==0.)
	await capture("AerialVisibility")
	var count=cam.obstacles.size()
	tree.queue_free()
	await frames(3)
	assert(cam.obstacles.size()==count-1)
	cam.aerial=false
	await frames(45)
	assert(crate_mesh.transparency==0.)
	p.position=Vector3(11,.02,1.5)
	await frames(48)
	assert(crate.get_node("Visual").get_child(0).transparency==0.)
	print("PASS foreground fade, nearby trees, cottage and crate stay solid, builder, aerial, removal")
	quit()




