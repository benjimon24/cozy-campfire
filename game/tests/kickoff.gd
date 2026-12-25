extends SceneTree
const BOOK := preload("res://notebook.gd")
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var world := preload("res://island.tscn").instantiate()
	root.add_child(world)
	var ui = world.get_node("Builder")
	var panda = world.get_node("Panda")
	var games = world.games
	var player = world.get_node("Player")
	var types := {}
	for id in BOOK.NOUNS:
		types[BOOK.NOUNS[id][0]]=true
		for noun in BOOK.NOUNS[id].slice(1):
			assert(BOOK.parse(noun).key==id)
	assert(types.size()>=10 and BOOK.WORDS.size()>=10)
	assert(BOOK.parse("Huge pink football").size==2.5)
	assert(BOOK.parse("giant pink heavy football").has("error"))
	assert(BOOK.parse("green football").has("error"))
	assert(BOOK.parse("hot frozen tree").mods[0]=="steam")
	for i in 12:
		await physics_frame
	ui.toggle()
	ui.write("giant pink ball")
	assert(ui.key=="ball" and ui.spec.size==2.5)
	assert(world.try_place(Vector3(11.9,0,1.5),ui.key,ui.yaw,ui.spec))
	assert(is_equal_approx(world.placed.back().mass,1.8))
	world.undo()
	ui.toggle()
	for i in 3:
		await physics_frame
	assert(world.try_place(Vector3(13.45,0,-1.85),"goal"))
	assert(world.try_place(Vector3(13.45,0,1.19),"ball"))
	var b = world.placed.back()
	player.position = Vector3(13.11,.01,2.04)
	for i in 12:
		await physics_frame
	Input.action_press("interact")
	for i in 3:
		await physics_frame
	Input.action_release("interact")
	assert(b.get_meta("kicker")=="You")
	for i in 118:
		await physics_frame
	assert(games.score==1 and games.last_scorer=="You")
	assert(b.position.distance_to(b.get_meta("home"))<.2)
	games.cross(player,world.placed.front())
	assert(games.score==1)
	player.position = Vector3(0,.01,3)
	panda.position = Vector3(11.5,.02,2.1)
	for i in 280:
		await physics_frame
	panda.pause = 0
	panda.choose()
	for i in 340:
		await physics_frame
	assert(games.score>=2 and games.last_scorer=="Pip")
	world.undo()
	world.undo()
	for i in 4:
		await physics_frame
	print("PASS notebook, player goal, recovery and Pip goal")
	quit()



