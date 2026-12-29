extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var world=preload("res://island.tscn").instantiate()
	root.add_child(world)
	var pip=world.get_node("Panda")
	world.get_node("WorldSettings").choose("time",0)
	world.get_node("Player").position=Vector3(30,.03,-12.3)
	pip.pause=.12
	for i in 3000:
		if pip.position.z< -19.3 and pip.position.y>1.48:break
		await physics_frame
	assert(pip.position.y>1.48 and pip.position.z< -19.3)
	print("PASS meadow to upper garden")
	quit()