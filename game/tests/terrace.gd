extends SceneTree
func _initialize():
	run.call_deferred()

func frames(n):
	for i in n:await physics_frame

func photo(id):
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../references/gameplay/terrace/"+id+".png"))

func run():
	var world=preload("res://island.tscn").instantiate()
	root.add_child(world)
	var p=world.get_node("Player")
	var pip=world.get_node("Panda")
	var r=world.get_node("River")
	var settings=world.get_node("WorldSettings")
	settings.choose("time",0)
	settings.choose("weather",0)
	settings.toggle_button.hide()
	world.get_node("Controls").hide()
	p.position=Vector3(30,.03,-12.3)
	pip.position=Vector3(29,.03,-2.2)
	pip.pause=.5
	pip.dirty=true
	await frames(55)
	print("Path ",pip.path.size()," ",pip.destination," ",pip.position)
	await photo("Approach")
	var camera=world.get_node("Camera")
	camera.aerial=true
	await frames(33)
	await photo("High")
	camera.aerial=false
	p.position=Vector3(27,.01,-14)
	await frames(22)
	Input.action_press("north")
	await frames(79)
	Input.action_release("north")
	await frames(12)
	print("Climb ",p.position," Pip ",pip.position)
	assert(p.position.y>1.49 and p.position.z< -19.)
	await photo("Landing")
	p.position=Vector3(37,1.52,-20)
	await frames(8)
	Input.action_press("south")
	await frames(85)
	Input.action_release("south")
	await frames(15)
	print("Ramp ",p.position," Pip ",pip.position," ",pip.path.size())
	assert(p.position.y<.02 and p.position.z> -15.)
	var builder=world.get_node("Builder")
	var patch=r.garden
	assert(not r.fits(Vector3(27,0,-17)))
	assert(not r.fits(Vector3(32,0,-19)))
	assert(world.try_place(Vector3(32,0,-24.5),"bench"))
	var bench=world.placed.back()
	assert(is_equal_approx(bench.position.y,1.5))
	assert(world.move_prop(bench,Vector3(33,0,-13),0.))
	assert(is_zero_approx(bench.position.y))
	world.undo()
	assert(is_equal_approx(bench.position.y,1.5))
	builder.toggle()
	builder.center=Vector3(29,1,-18)
	builder.zoom_goal=19.
	await frames(25)
	builder.ground_menu.select(5)
	builder.ground_tool(5)
	var point=Vector3(34.25,1.5,-20.75)
	var screen=world.get_node("Camera").unproject_position(point)
	assert(builder.ground(screen).distance_to(point)<.01)
	builder.pointer_override=screen
	builder.pending=true
	builder.clicked=screen
	builder.holding=true
	await frames(3)
	builder.pointer_override=world.get_node("Camera").unproject_position(point+Vector3.RIGHT*1.5)
	await frames(4)
	builder.holding=false
	builder.released=true
	await frames(3)
	print("Stroke ",patch.tiles)
	assert(patch.tiles.size()==4)
	await photo("Paving")
	world.undo()
	assert(patch.tiles.is_empty())
	builder.paint_at(point)
	builder.finish_stroke()
	builder.toggle()
	var save=preload("res://town_save.gd").new()
	save.directory="user://terrace-test-"+str(Time.get_ticks_usec())
	var file=save.save(world)
	var data=save.read(file)
	assert(save.valid(world,data))
	var invalid=data.duplicate(true)
	invalid.garden.tiles["9999"]=3
	assert(not save.valid(world,invalid))
	patch.restore({})
	assert(save.restore(world,file))
	assert(patch.tiles.size()==1 and world.placed.back().position.y==1.5)
	var old=data.duplicate(true)
	old.version=1
	old.erase("garden")
	assert(save.valid(world,old))
	await frames(4)
	p.position=Vector3(30,.01,-6.6)
	await frames(7)
	Input.action_press("north")
	await frames(76)
	Input.action_release("north")
	await frames(10)
	print("Crossing ",p.position)
	assert(p.position.z< -11. and not p.swimming)
	p.position=Vector3(31.45,1.52,-20.72)
	await frames(25)
	var seat
	for obj in get_nodes_in_group("props"):
		if obj.get_meta("kind","")=="log" and obj.position.z< -20.:seat=obj
	assert(seat!=null)
	p.sit(seat,seat.position+Vector3.BACK)
	for i in 1250:
		if pip.seat==seat and pip.seat_amount>.99:break
		await physics_frame
	print("Pip destination ",pip.position," ",pip.path.size()," ",pip.routine)
	print("Seated ",pip.seat==seat," route ",pip.destination)
	assert(pip.seat==seat and p.seated)
	assert(seat.get_node("AffordanceComponent").users.size()==2)
	await photo("SharedSeat")
	p.stand()
	await frames(45)
	p.position=Vector3(29,.02,-2.)
	pip.seat_timer=0.
	for i in 1580:
		if pip.position.z> -7. and pip.position.y<.02:break
		await physics_frame
	print("Return ",pip.position, pip.path.slice(0,4), pip.patience, pip.pause, pip.destination)
	assert(pip.position.z> -7. and absf(pip.position.y)<.02)
	var legacy=FileAccess.open(save.directory.path_join("island_legacy.json"),FileAccess.WRITE)
	legacy.store_string(JSON.stringify(old))
	legacy.close()
	assert(save.restore(world,"island_legacy.json"))
	assert(patch.tiles.is_empty())
	print("PASS terrace")
	quit()