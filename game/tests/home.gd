extends SceneTree

func _initialize():
	run.call_deferred()

func frames(n):
	for i in n:await physics_frame

func capture(label):
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../references/gameplay/home/"))
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../references/gameplay/home/"+label+".png"))

func check_openings(r):
	for j in r.room.pieces.size():
		var a=r.room.pieces[j]
		if a[0]!="Window":continue
		var m=r.meshes[j]
		var crown=m.position.y+m.get_aabb().end.y
		assert(crown<=4.08)
		assert(r.fits(a,j))
		assert(not r.fits(["Window",a[1],3.,a[3]],j))

func run():
	if DisplayServer.get_name()=="headless":root.size=Vector2i(1280,720)
	var world=preload("res://island.tscn").instantiate()
	root.add_child(world)
	await frames(14)
	var c=world.cottage
	var light=c.get_node("PorchLeft")
	var prev=light.global_position
	var ui=world.get_node("Builder")
	ui.toggle()
	await frames(8)
	ui.begin_edit(c)
	ui.turn(1)
	await frames(5)
	assert(absf(c.rotation.y)>1.5)
	ui.cancel_edit()
	ui.toggle()
	await frames(6)
	var moved=false
	for x in range(-16,70):
		for z in range(-10,11):
			if world.move_prop(c,Vector3(x,0,z)*.5,PI/2):
				moved=true
				break
		if moved:break
	print("Moved ",moved," ",c.position)
	var p=world.get_node("Player")
	p.position=world.door_position()+Vector3.UP*.04
	await frames(12)
	Input.action_press("interact")
	await frames(2)
	Input.action_release("interact")
	await frames(100)
	var r=root.get_node("CottageInterior")
	check_openings(r)
	r.theme_helper.choose("weather",0)
	for i in [0,3,1,2]:
		r.theme_helper.choose("time",i)
		r.illuminate(2.)
		await frames(3)
		await capture(["Lounge","DuskRoom","NightRoom","DawnRoom"][i])
	r.theme_helper.choose("time",0)
	r.illuminate(2.)
	var original=p.position
	p.position=Vector3(2.03,.04,2.49)
	r.orbit.distance=.89
	r.orbit.pitch=.225
	r.orbit.yaw=.29
	await frames(10)
	await capture("HearthDetail")
	p.position=original
	r.orbit.distance=1.
	r.orbit.yaw=.38
	r.orbit.pitch=.55
	await frames(6)
	await capture("Projected")
	for l in r.lamps:
		if l[0] is SpotLight3D:l[0].visible=false
	await frames(5)
	await capture("Unlit")
	for l in r.lamps:
		if l[0] is SpotLight3D:l[0].visible=true
	r.orbit.yaw=1.29
	await frames(5)
	await capture("Door")
	r.orbit.pitch=.94
	r.orbit.yaw=-1.47
	await frames(4)
	await capture("Over")
	r.orbit.yaw=0.
	await capture("LoungeHigh")
	r.toggle()
	assert(r.portals.size()==1)
	await frames(5)
	assert(r.stage.has_node("PlacementGrid") and r.stage.has_node("ExitDoor"))
	var from=r.camera.unproject_position(r.meshes[13].global_position+Vector3.UP*.49)
	var to=from+r.camera.unproject_position(r.to_global(Vector3(2,0,2)))-r.camera.unproject_position(r.meshes[13].global_position)
	r.pointer_down(from)
	assert(r.selected==13)
	r.preview(to)
	assert(r.dragging and r.proposed!=null)
	await frames(3)
	await capture("Dragging")
	r.release_item(to)
	assert(r.room.pieces[13][1]==2. and r.room.pieces[13][2]==2.)
	r.undo()
	r.set_layer("Ceiling")
	await frames(3)
	var pendant=r.meshes[14]
	r.pointer_down(r.camera.unproject_position(pendant.to_global(pendant.get_aabb().get_center())))
	assert(r.selected==14)
	await capture("Ceiling")
	r.set_layer("Wall")
	await frames(3)
	assert(r.selected==-1)
	var window=r.meshes[0]
	var at=r.camera.unproject_position(window.global_position)
	r.pointer_down(at)
	assert(r.selected==0)
	r.illuminate(.01)
	var lamp=r.lamps[0][0]
	var before=lamp.position
	var dest=r.camera.unproject_position(r.meshes[0].global_position+Vector3.RIGHT*.5)
	r.preview(dest)
	r.illuminate(.01)
	assert(lamp.position.distance_to(before)>.4)
	r.release_item(dest)
	assert(r.room.pieces[0][1]==-2.5)
	r.undo()
	r.set_layer("Floor")
	var cup=r.meshes[19].position
	r.selected=8
	r.choice="TeaTable"
	r.turn(1)
	assert(not r.meshes[19].position.is_equal_approx(cup))
	r.undo()
	r.selected=19
	r.choice="Teacup"
	r.recolor()
	assert(r.room.pieces[19][4]==1)
	r.erase()
	assert(r.room.pieces.size()==30)
	r.undo()
	r.undo()
	r.change("shape",2)
	r.change("w",2)
	await frames(6)
	check_openings(r)
	await capture("Layout")
	r.choose("Planter")
	var count=r.room.pieces.size()
	r.click(r.camera.unproject_position(r.to_global(Vector3(-7.5,0,-2))))
	assert(r.room.pieces.size()==count+1)
	r.undo()
	assert(r.room.pieces.size()==count)
	r.toggle()
	assert(r.width==14 and r.room.shape==2)
	p.position=r.portals[0][0]+Vector3.UP*.04
	await frames(30)
	Input.action_press("interact")
	await frames(3)
	Input.action_release("interact")
	await frames(75)
	assert(world.entering)
	await capture("Emerging")
	await frames(84)
	assert(not world.entering and p.is_physics_processing())
	assert(p.get_parent()==world and p.position.distance_to(world.door_position())<.4)
	var save=preload("res://town_save.gd").new()
	assert(save.valid(world,JSON.parse_string(JSON.stringify(save.capture(world)))))
	assert(moved and light.global_position!=prev)
	save.directory="user://home_tests/"+str(Time.get_ticks_usec())
	var file=save.save(world)
	var location=c.transform
	world.home={}
	assert(save.restore(world,file))
	await frames(6)
	assert(world.cottage.transform.is_equal_approx(location))
	assert(world.home.areas["lounge"].shape==2)
	assert(world.cottage.get_node("PorchRight").visible)
	for f in save.files():DirAccess.remove_absolute(save.directory.path_join(f))
	DirAccess.remove_absolute(save.directory)
	print("PASS cottage")
	quit()


