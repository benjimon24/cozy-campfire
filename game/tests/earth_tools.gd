extends SceneTree
func _initialize():
	run.call_deferred()

func frames(n):
	for i in n:await physics_frame

func photo(id):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var dir=ProjectSettings.globalize_path("res://../references/gameplay/world-editor/")
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_texture().get_image().save_png(dir+id+".png")

func run():
	var world=preload("res://island.tscn").instantiate()
	root.add_child(world)
	var r=world.get_node("River")
	var w=r.works
	var b=world.get_node("Builder")
	var p=world.get_node("Player")
	var camera=world.get_node("Camera")
	world.get_node("WorldSettings").choose("time",0)
	world.get_node("WorldSettings").choose("weather",0)
	world.get_node("Controls").hide()
	world.get_node("WorldSettings").toggle_button.hide()
	await frames(8)
	b.toggle()
	b.center=Vector3(52.,0,-1.)
	b.zoom_goal=14.
	b.set_page(1)
	await frames(40)
	var k=Vector2i(54,-3)
	var mouse=camera.unproject_position(w.center(k))
	b.pending=true
	b.holding=true
	b.terrain_input(mouse,false)
	assert(w.levels.get(k)==1)
	b.holding=false
	b.released=true
	b.terrain_input(mouse,false)
	assert(w.levels.size()==1)
	await frames(4)
	b.set_tool(2)
	b.holding=true
	b.terrain_input(camera.unproject_position(w.center(k)+Vector3.UP*1.5),false)
	b.holding=false
	b.released=true
	b.terrain_input(camera.unproject_position(w.center(k+Vector2i.RIGHT)+Vector3.UP*1.5),false)
	assert(w.levels.size()==2)
	await frames(3)
	b.set_tool(1)
	b.released=true
	b.terrain_input(camera.unproject_position(w.center(k)+Vector3.UP*1.5),false)
	assert(w.levels.size()==1)
	world.undo()
	assert(w.levels.size()==2)
	b.set_tool(3)
	b.turn(1)
	assert(b.turn_index==1)
	b.turn(-1)
	var low=Vector2i(54,0)
	b.released=true
	b.terrain_input(camera.unproject_position(w.center(low)),false)
	assert(w.links.has(low))
	await frames(4)
	b.set_tool(5)
	b.released=true
	b.terrain_input(camera.unproject_position(Vector3(55.,.75,-.5)),false)
	assert(w.links.is_empty())
	world.undo()
	assert(w.links.size()==1)
	var snap=w.snapshot()
	snap.links[0][2]=999
	assert(w.decode(snap).is_empty())
	assert(not w.change(w.cell(p.position),1))
	assert(not w.change(k,0))
	assert(w.ink(Vector3(39,0,0))=="")
	print("PASS terrain mouse, flatten, rotate, placement, removal, undo and validation")
	quit()