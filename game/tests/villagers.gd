extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var world := preload("res://island.tscn").instantiate()
	world.extra_villagers=true
	root.add_child(world)
	var player = world.get_node("Player")
	var settings = world.get_node("WorldSettings")
	for i in 30:
		await physics_frame
	assert(get_nodes_in_group("villagers").size()==5)
	assert(world.get_node("River").banks.size()==4)
	player.position=Vector3(19.35,.025,0)
	Input.action_press("east")
	for tick in 104:
		await physics_frame
	Input.action_release("east")
	assert(player.position.x>25.5 and player.is_on_floor())
	assert(world.try_place(Vector3(35.5,0,-1.65),"lantern"))
	world.undo()
	var rowan = world.get_node("Rowan")
	var clover = world.get_node("Clover")
	var bram = world.get_node("Bram")
	var hazel = world.get_node("Hazel")
	settings.choose("time",0)
	rowan.pause=0.
	rowan.choose()
	bram.choose()
	clover.choose()
	hazel.choose()
	assert(rowan.activity=="Playing music")
	assert(bram.activity=="Resting")
	assert(clover.activity=="Gardening")
	assert(hazel.activity=="Exploring")
	settings.choose("time",2)
	for v in [rowan,clover,bram,hazel]:
		v.choose()
	assert(rowan.activity=="Resting" and hazel.activity=="Reading")
	settings.choose("time",0)
	var previous: Vector3 = rowan.position
	for tick in 330:
		await physics_frame
	assert(rowan.position.distance_to(previous)>.5 or rowan.seat!=null)
	rowan.chat(clover)
	assert(rowan.affinity[clover.actor_id]>0 and clover.affinity[rowan.actor_id]>0)
	assert(rowan.message.text!="" and clover.message.text!="")
	player.position=hazel.position+Vector3(0,0,1.)
	for tick in 10:
		await physics_frame
	hazel.greet()
	assert(hazel.affinity["player"]==3 and hazel.hello>0.)
	for v in [rowan,clover,bram,hazel]:
		assert(v.position.x>21. and v.position.y>-.2)
	settings.choose("time",1)
	var pip = world.get_node("Panda")
	pip.position = Vector3(18.2,.03,0)
	pip.pause=0.
	pip.choose()
	for tick in 780:
		await physics_frame
	assert(pip.position.x>23.)
	print("PASS expanded bridge, placement, five villagers, routines, social memory")
	quit()




