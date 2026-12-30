extends SceneTree
## Fixed review cameras that match the village studies. Render to capture.
const Layout=preload("res://riverbend/district.gd")
var world
var camera

func _initialize():
	run.call_deferred()

func prop(kind:String):
	for obj in world.get_node("Objects").get_children():
		if obj.get_meta("kind")==kind:return obj

func frames(n):
	for i in n:await physics_frame

func photo(id):
	for i in 3:RenderingServer.force_draw(false)
	var dir=ProjectSettings.globalize_path("res://../references/gameplay/riverbend-art/")
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_texture().get_image().save_png(dir+id+".png")

func look(from:Vector3,to:Vector3,fov:float):
	camera.position=from
	camera.look_at(to)
	camera.fov=fov

func run():
	world=preload("res://riverbend/riverbend.tscn").instantiate()
	root.add_child(world)
	# Keys typed while this window has focus must not reach the game.
	root.set_disable_input(true)
	var player=world.get_node("Player")
	var pip=world.get_node("Panda")
	var settings=world.get_node("WorldSettings")
	camera=world.get_node("Camera")
	settings.choose("time",0)
	settings.choose("weather",0)
	settings.toggle_button.hide()
	world.get_node("Controls").hide()
	pip.set_physics_process(false)
	pip.bubble.hide()
	var stall:Vector3=Layout.STALLS[0][1]
	for row in [["Play",Vector3(98.6,.05,-3.2),.285,1.],["PlayHigh",Vector3(98.6,.05,-3.2),.7,1.45],["StallPlay",stall+Vector3(.2,.05,3.),.285,1.],["StallHigh",stall+Vector3(.2,.05,3.),.7,1.45]]:
		player.position=row[1]
		player.face(Vector3.FORWARD)
		pip.position=row[1]+Vector3(1.6,0,-.3)
		camera.orbit.pitch=row[2]
		camera.orbit.distance=row[3]
		await frames(110)
		photo(row[0])
	camera.set_process(false)
	camera.attributes=null
	RenderingServer.global_shader_parameter_set("horizon",Vector4.ZERO)
	for mesh in world.find_children("*","MeshInstance3D",true,false):mesh.transparency=0.
	player.position=Vector3(95.6,.05,-7.2)
	player.face(Vector3.BACK)
	pip.position=Vector3(60,0,8)
	var hall:Vector3=Layout.BUILDINGS[0][1]
	look(hall+Vector3(0,5.2,20.),hall+Vector3(0,3.7,0),32.)
	await frames(30)
	photo("Hall")
	look(hall+Vector3(-9.,3.4,13.),hall+Vector3(0,3.,0),34.)
	await frames(8)
	photo("HallSide")
	player.position=Vector3(60,.05,4)
	look(stall+Vector3(-4.6,3.5,6.4),stall+Vector3(-.1,1.5,0),29.)
	await frames(8)
	photo("Stall")
	var blooms:Vector3=Layout.STALLS[1][1]
	look(blooms+Vector3(-3.,3.,6.2),blooms+Vector3(0,1.45,0),29.)
	await frames(8)
	photo("Flowers")
	var board:Vector3=Layout.BOARD
	look(board+Vector3(1.9,1.9,5.4),board+Vector3(0,1.08,0),27.)
	await frames(8)
	photo("Board")
	for row in [["Bakery",1,Vector3(1.6,2.5,10.6),Vector3(0,2.65,0)],["Tailor",2,Vector3(1.8,2.3,10.6),Vector3(0,2.75,0)],["Shops",1,Vector3(4.4,6.6,16.5),Vector3(3.8,2.3,0)]]:
		var shop:Vector3=Layout.BUILDINGS[row[1]][1]
		look(shop+row[2],shop+row[3],36.)
		await frames(8)
		photo(row[0])
	var basin:Vector3=Layout.FOUNTAIN
	look(basin+Vector3(.6,3.5,9.2),basin+Vector3(.1,1.02,0),25.)
	await frames(8)
	photo("Fountain")
	player.position=Vector3(101.2,.05,-1.4)
	player.face(Vector3.BACK)
	look(Layout.SQUARE+Vector3(0,4.6,10.6),Layout.SQUARE+Vector3(0,.2,-.6),32.)
	await frames(30)
	photo("Paving")
	player.position=Vector3(60,.05,4)
	look(Layout.SQUARE+Vector3(0,21,13),Layout.SQUARE+Vector3(0,0,.5),50.)
	await frames(8)
	photo("SquareAbove")
	if not OS.get_cmdline_user_args().has("quick"):
		for row in [["Dusk",1,0,1],["Snow",0,4,3]]:
			settings.choose("time",row[1])
			settings.choose("weather",row[2])
			settings.choose("season",row[3])
			look(hall+Vector3(3,5.2,20.),hall+Vector3(2,3.2,0),36.)
			await frames(200)
			photo(row[0])
			var shop:Vector3=Layout.BUILDINGS[1][1]
			look(shop+Vector3(4.4,4.2,15.5),shop+Vector3(3.8,2.3,0),36.)
			await frames(8)
			photo("Shops"+row[0])
	# Lantern Lane at dusk, from the angles in the study.
	settings.choose("time",1)
	settings.choose("weather",0)
	settings.choose("season",1)
	await frames(200)
	# The hall, cherry and garden trees stand between these cameras and the homes.
	var front:=[prop("townhall"),prop("peach_stall")]
	for item in camera.obstacles:
		if item.tree and item.anchor.global_position.z> -19. and item.anchor.global_position.x>80.:front.append(item.anchor)
	for item in front:if item:item.hide()
	# The lamp at the foot of the lane stands right in front of the lens.
	for lamp in world.get_node("Objects").get_children():
		if lamp.get_meta("kind","")=="lantern" and lamp.position.x<92. and lamp.position.z< -16.:lamp.hide()
	var lane:=[["RabbitHome",3,Vector3(-3.6,2.7,12.),Vector3(-.1,2.35,.6),31.],["LavenderHome",4,Vector3(-5.,3.9,11.4),Vector3(.9,2.3,.4),33.],["PipHome",5,Vector3(-3.4,2.6,12.6),Vector3(.7,2.4,.8),33.],["HilltopHome",6,Vector3(6.6,4.2,11.6),Vector3(0,2.2,.4),31.]]
	for row in lane:
		var home:Vector3=Layout.BUILDINGS[row[1]][1]
		look(home+row[2],home+row[3],row[4])
		await frames(8)
		photo(row[0])
	look(Vector3(98.4,5.6,-9.),Vector3(99.4,3.1,-23.),58.)
	await frames(8)
	photo("LaneStreet")
	settings.choose("time",0)
	await frames(200)
	photo("LaneDay")
	settings.choose("season",3)
	settings.choose("weather",4)
	await frames(200)
	photo("LaneSnow")
	print("PASS riverbend art capture")
	quit()
