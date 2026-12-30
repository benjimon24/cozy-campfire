extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func tap(action: String) -> void:
	Input.action_press(action)
	for i in 3:
		await physics_frame
	Input.action_release(action)
	await physics_frame

func run() -> void:
	var world := preload("res://island.tscn").instantiate()
	root.add_child(world)
	var player = world.get_node("Player")
	var ui = world.get_node("Builder")
	var panda = world.get_node("Panda")
	for i in 12:
		await physics_frame
	var first: Vector3 = panda.position
	assert(InputMap.action_has_event("interact",InputMap.action_get_events("interact")[0]))
	assert(InputMap.action_get_events("interact")[0].physical_keycode==KEY_E)
	await tap("catalog")
	assert(ui.opened)
	ui.turn(1)
	assert(is_equal_approx(ui.yaw,TAU-PI/4))
	ui.cycle_step()
	assert(ui.step==1.)
	ui.flip_grid()
	assert(not ui.snap)
	ui.flip_grid()
	ui.select("flowers")
	ui.pointer_override = world.get_node("Camera").unproject_position(Vector3(-.17,0,1.08))
	ui.pending = true
	await physics_frame
	await physics_frame
	assert(world.placed.size()==1 and world.placed[0].position.is_equal_approx(Vector3(0,0,1)))
	await tap("undo")
	await tap("catalog")
	assert(not ui.opened)
	for key in world.KIT:
		if world.VILLAGE.ITEMS.has(key):continue # village_props.gd places these
		assert(world.try_place(Vector3(15,0,4.15),key,PI/4))
		await physics_frame
		assert(not world.try_place(Vector3(15,0,4.15),key))
		world.undo()
		await physics_frame
		await physics_frame
	player.position = Vector3(15,0.05,4.5)
	for i in 12:
		await physics_frame
	assert(world.try_place(Vector3(15,0,3.33),"log"))
	await tap("interact")
	assert(player.seated)
	world.undo()
	assert(world.placed.size()==1)
	await tap("interact")
	for i in 50:
		await physics_frame
	assert(not player.seated)
	world.undo()
	await physics_frame
	await physics_frame
	player.position = Vector3(11,0.05,1.65)
	for i in 12:
		await physics_frame
	assert(world.try_place(Vector3(11,0,0),"campfire"))
	var fire = world.placed[0].get_meta("effect")
	await tap("interact")
	assert(not fire.lit)
	await tap("interact")
	assert(fire.lit)
	player.position = Vector3(7.1,.01,.46)
	for i in 610:
		await physics_frame

	assert(panda.position.distance_to(first)>1.)
	player.position = panda.position+Vector3(-1.,.01,0)
	for i in 10:
		await physics_frame
	await tap("interact")
	assert(panda.hello>0.)
	print("PASS builder, seats, flames and panda")
	quit()





