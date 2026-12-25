extends SceneTree

func _initialize():
	run.call_deferred()

func frames(n):
	for i in n:await physics_frame

func capture(label):
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../references/gameplay/shell-cove/"))
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../references/gameplay/shell-cove/"+label+".png"))

func interact():
	Input.action_press("interact")
	await frames(2)
	Input.action_release("interact")

func run():
	var w=preload("res://island.tscn").instantiate()
	root.add_child(w)
	await frames(12)
	var p=w.get_node("Player")
	var pip=w.get_node("Panda")
	var beach=w.beach
	w.get_node("WorldSettings").choose("time",0)
	p.position=Vector3(58,.04,-7.1)
	await frames(25)
	pip.choose()
	print("Trip ",pip.routine," path ",pip.path.size()," end ",pip.path[-1] if pip.path.size() else Vector3.ZERO)
	assert(pip.path[-1].distance_to(pip.destination)<.4)
	await capture("Shore")
	await interact()
	assert(beach.stock[1]==1)
	print("Collected")
	await frames(98)
	p.position=Vector3(58,.04,-8.42)
	await frames(16)
	print("Cast")
	await interact()
	print(w.get_node("Prompt").text)
	assert(beach.fishing)
	await frames(57)
	await capture("Fishing")
	while beach.elapsed<beach.bite+.05:await frames(1)
	await interact()
	assert(beach.stock[3]+beach.stock[4]+beach.stock[5]==1)
	p.position=Vector3(62,.04,.05)
	p.face(Vector3.LEFT)
	await frames(106)
	var count=w.placed.size()
	await interact()
	assert(w.placed.size()==count)
	var builder=w.get_node("Builder")
	builder.toggle()
	builder.tiles.SandFort.pressed.emit()
	assert(builder.spec.tree_form=="SandFort")
	assert(w.try_place(Vector3(60.52,0,.05),builder.key,0.,builder.spec))
	builder.toggle()
	assert(w.placed.size()==count+1)
	await frames(75)
	await capture("Fort")
	var save=preload("res://town_save.gd").new()
	assert(save.valid(w,save.capture(w)))
	assert(beach.valid(JSON.parse_string(JSON.stringify(beach.snapshot()))))
	pip.position=Vector3(57,.04,-6.1)
	pip.coast_step=1
	pip.pause=0.
	pip.choose()
	p.position=Vector3(56,.04,-5)
	await frames(45)
	await capture("ShellHunt")
	assert(pip.coast_step==2)
	if DisplayServer.get_name()=="headless":
		save.directory="user://shore_tests/"+str(Time.get_ticks_usec())
		var slot=save.save(w)
		var before=beach.stock.duplicate()
		beach.restore({})
		assert(save.restore(w,slot))
		await frames(5)
		assert(beach.stock==before and not beach.shells[7].visible)
		assert(w.placed.back().get_meta("spec").tree_form=="SandFort")
		for filename in save.files():DirAccess.remove_absolute(save.directory.path_join(filename))
		DirAccess.remove_absolute(save.directory)
		pip.position=Vector3(8.7,.04,-.85)
		pip.coast_step=0
		pip.pause=0.
		pip.choose()
		await frames(2280)
		print("Pip crossed ",pip.position)
		assert(pip.position.x>43)
	print("PASS beach activities")
	quit()
