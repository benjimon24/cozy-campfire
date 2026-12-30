extends SceneTree
## Pictures of the riverside kitchen, supper, the cooking card, the bag and a gift.
## Add names after -- to take only some.
const Folk:=preload("res://riverbend/townsfolk.gd")
var world
var player
var camera
var food
var only:=OS.get_cmdline_user_args()

func _initialize():run.call_deferred()

func frames(n):
	for i in n:await physics_frame

func want(id:String)->bool:return only.is_empty() or id in only

func photo(id:String):
	await RenderingServer.frame_post_draw
	var dir=ProjectSettings.globalize_path("res://../references/gameplay/food/")
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_texture().get_image().save_png(dir+id+".png")

func look(id:String,from:Vector3,to:Vector3,fov:=34.):
	if not want(id):return
	camera.set_process(false)
	RenderingServer.global_shader_parameter_set("horizon",Vector4.ZERO)
	camera.h_offset=0.
	camera.v_offset=0.
	camera.fov=fov
	camera.position=from
	camera.look_at(to)
	await frames(20)
	await photo(id)
	camera.set_process(true)

func run():
	if DisplayServer.get_name()=="headless":
		print("SKIPPED food shots need a window")
		quit()
		return
	world=preload("res://riverbend/riverbend.tscn").instantiate()
	root.add_child(world)
	root.set_disable_input(true)
	player=world.get_node("Player")
	camera=world.get_node("Camera")
	food=world.get_node("Food")
	var settings=world.get_node("WorldSettings")
	settings.choose("time",0)
	settings.choose("weather",0)
	settings.toggle_button.hide()
	world.get_node("Controls").hide()
	player.position=Vector3(112.9,.05,10.6)
	await frames(60)
	await look("Stove",Vector3(118.6,2.3,11.6),Vector3(118.6,1.15,6.))
	await look("StoveNear",Vector3(117.5,1.75,8.9),Vector3(118.35,1.0,6.2),40.)
	await look("Table",Vector3(110.6,2.5,11.8),Vector3(110.6,.5,7.2),32.)
	await look("TableNear",Vector3(110.75,1.55,8.9),Vector3(110.75,.86,7.25),36.)
	await look("TomatoBed",Vector3(122.8,1.7,10.4),Vector3(123.2,.6,7.2))
	if want("Dishes"):
		var row:=Node3D.new()
		world.add_child(row)
		var ids:Array=food.INGREDIENTS.keys()+food.DISHES.keys()
		for i in ids.size():
			var item=food.model(food.model_name(ids[i]))
			row.add_child(item)
			item.position=Vector3(109.+(i%6)*.55,.05+(.0 if i>=6 else .45),9.0+(.55 if i>=6 else 0.))
		await look("Dishes",Vector3(110.4,2.0,11.5),Vector3(110.4,.28,9.3),36.)
		row.queue_free()
	for shot in [["KitchenPlay",.285,1.],["KitchenHigh",.7,1.45]]:
		if not want(shot[0]):continue
		player.position=Vector3(114.6,.05,10.7)
		camera.orbit.pitch=shot[1]
		camera.orbit.distance=shot[2]
		await frames(90)
		await photo(shot[0])
	camera.orbit.pitch=.285
	camera.orbit.distance=1.
	if want("Cook") or want("Stir") or want("Result"):
		for id in food.stock:food.stock[id]=3
		food.stock.mushroom=0
		player.position=Vector3(117.9,.05,7.75)
		await frames(40)
		var kitchen=world.get_node("Kitchen")
		kitchen.open(world.get_node("Food").range_stove()[0])
		kitchen.toggle("peach")
		kitchen.toggle("flour")
		await frames(40)
		await photo("Cook")
		kitchen.press()
		await frames(60)
		await photo("Stir")
		for i in 3:
			for f in 300:
				await physics_frame
				if kitchen.pause<=0. and kitchen.turn==i and kitchen.score()==2:break
			kitchen.press()
		await frames(75)
		await photo("Result")
		kitchen.press()
	if want("Gift") or want("GiftList"):
		food.dishes.peach_pie=[0,0,2]
		food.dishes.fruit_bowl=[0,1,0]
		food.dishes.tomato_stew=[1,0,0]
		var rowan=world.get_node("Rowan")
		rowan.position=Vector3(108.1,.04,10.2)
		player.position=Vector3(109.5,.05,10.2)
		world.conversation.begin(rowan)
		await frames(90)
		world.conversation.offer_dish()
		await frames(5)
		await photo("GiftList")
		world.conversation.pick_dish(0)
		await frames(44)
		await photo("Gift")
		await frames(100)
		world.conversation.finish()
	if want("Bag"):
		food.dishes.berry_tart=[0,2,1]
		food.known.berry_tart=true
		player.get_node("Bag").open()
		player.get_node("Bag").filter_items(2)
		player.get_node("Bag").select_item(1)
		for i in 6:await process_frame
		await photo("Bag")
		player.get_node("Bag").close()
	if want("Supper") or want("SupperNear") or want("SupperPlay") or want("Rain"):
		settings.choose("time",4)
		settings.choose("weather",0)
		settings.hour=17.45
		food.menu="tomato_stew"
		var spots:=[Vector3(108.4,.04,9.6),Vector3(113.,.04,6.),Vector3(108.,.04,7.4),Vector3(112.8,.04,9.4),Vector3(110.6,.04,10.),Vector3(110.6,.04,4.8),Vector3(117.6,.04,9.6),Vector3(114.9,.04,11.),Vector3(117.6,.04,8.2),Vector3(113.,.04,8.4)]
		for i in 10:
			var npc=world.get_node(Folk.PEOPLE[i].name)
			npc.position=spots[i]
			npc.pause=.1+.1*i
			npc.path.clear()
		player.position=Vector3(112.9,.05,10.8)
		await frames(60*22)
		settings.weather=0
		await look("Supper",Vector3(112.9,3.1,16.4),Vector3(112.9,.7,7.6),38.)
		await look("SupperNear",Vector3(106.9,3.5,10.9),Vector3(110.7,.75,7.2),44.)
		if want("SupperPlay"):
			var table=food.tables()[1]
			player.position=table.position+Vector3(0,.05,2.4)
			await frames(5)
			player.sit(table,table.position)
			await frames(150)
			await photo("SupperPlay")
		if want("Rain"):
			settings.choose("weather",2)
			await frames(200)
			await look("Rain",Vector3(112.9,3.1,16.4),Vector3(112.9,.7,7.6),38.)
	print("PASS food shots")
	quit()
