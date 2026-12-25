extends SceneTree

func _initialize():
	run.call_deferred()

func frames(n):
	for i in n:await physics_frame

func capture(label):
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../references/gameplay/beach/"))
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../references/gameplay/beach/"+label+".png"))

func interact():
	Input.action_press("interact")
	await frames(2)
	Input.action_release("interact")

func run():
	var world=preload("res://island.tscn").instantiate()
	root.add_child(world)
	await frames(15)
	var p=world.get_node("Player")
	var pip=world.get_node("Panda")
	for kind in p.get_node("Model").rig.REACTIONS:
		p.react(kind)
		pip.rig.react(kind)
		await frames(2)
		assert(pip.rig.action==kind)
	p.position=Vector3(36,.04,0)
	await frames(8)
	Input.action_press("east")
	await frames(180)
	Input.action_release("east")
	print("Crossing ",p.position)
	assert(p.position.x>46 and not p.swimming)
	await capture("CoveBridge")
	p.position=Vector3(63,.04,1)
	p.face(Vector3.BACK)
	await frames(40)
	p.react("Cheer")
	await frames(19)
	await capture("ShellCove")
	var save=preload("res://town_save.gd").new()
	assert(save.valid_position(save.capture(world).player))
	assert(world.get_node("River").fits(Vector3(59,0,0)))
	p.position=Vector3(57,.04,-6)
	await frames(40)
	await capture("Tide")
	p.position=Vector3(59,.04,8)
	Input.action_press("south")
	await frames(56)
	Input.action_release("south")
	assert(p.swimming)
	p.position=Vector3(59,.04,6)
	p.swimming=false
	await frames(12)
	p.position=world.door_position()+Vector3.UP*.04
	await frames(36)
	await interact()
	await frames(46)
	assert(world.cottage.get_node("Visual/Hinge").rotation.y<-.8)
	await capture("Opening")
	await frames(64)
	var room=root.get_node("CottageInterior")
	p.position=Vector3(2.35,.04,.58)
	await frames(32)
	print(room.hint.text)
	await interact()
	await frames(50)
	assert(p.seated)
	await capture("Armchair")
	room.toggle()
	assert(not p.seated)
	room.toggle()
	p.position=Vector3(-.5,.04,1.1)
	await frames(36)
	await interact()
	print(room.thought)
	assert(room.thought=="Still warm!")
	await frames(95)
	print("PASS Shell Cove")
	quit()
