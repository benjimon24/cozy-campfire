extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var world := preload("res://island.tscn").instantiate()
	root.add_child(world)
	var p = world.get_node("Player")
	for i in 16:
		await physics_frame
	p.position=Vector3(-4,0,1.55)
	Input.action_press("north")
	for i in 45:
		await physics_frame
	Input.action_release("north")
	assert(p.position.z>-.65)
	p.position=Vector3(3.85,-1.38,3.35)
	p.swimming=true
	Input.action_press("jump")
	for i in 25:
		await physics_frame
	Input.action_release("jump")
	assert(not p.swimming and p.position.y>-.36)
	for i in 75:
		await physics_frame
	assert(p.swimming)
	p.swimming=false
	p.position=Vector3(-5.33,.02,4.06)
	for i in 15:
		await physics_frame
	var camp = world.get_node("Campfire")
	var seat = camp.logs[0]
	var slots = seat.get_node("AffordanceComponent")
	assert(slots.claim(&"pip"))
	p.sit(seat,camp.global_position)
	assert(p.seated and slots.slot(&"pip")!=slots.slot(&"player"))
	assert(not slots.claim(&"other"))
	p.stand()
	for i in 50:
		await physics_frame
	assert(slots.users==[&"pip"])
	slots.release(&"pip")
	var tree = world.get_node("River/Landscape/LeafBlades")
	world.get_node("Builder").toggle()
	assert(tree.scale.is_equal_approx(Vector3.ONE) and tree.transparency==0.)
	world.get_node("Builder").toggle()
	assert(tree.transparency==0.)
	world.get_node("Panda").greet()
	for i in 8:
		await physics_frame
	assert(world.get_node("Panda").bubble.visible)
	print("PASS cottage, water hop, shared log and speech bubble")
	quit()

