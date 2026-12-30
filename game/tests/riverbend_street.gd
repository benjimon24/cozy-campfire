extends SceneTree
## Fixed cameras for the shore and the street pieces. Render to capture.
var world
var camera
var player
var pip

func _initialize():
	run.call_deferred()

func frames(n):
	for i in n:await physics_frame

func photo(id):
	for i in 3:RenderingServer.force_draw(false)
	var dir=ProjectSettings.globalize_path("res://../references/gameplay/riverbend-street/")
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_texture().get_image().save_png(dir+id+".png")

func play(id,at:Vector3,pitch:float,distance:float):
	player.position=at
	player.face(Vector3.FORWARD)
	pip.position=at+Vector3(1.5,0,-.3)
	camera.orbit.pitch=pitch
	camera.orbit.distance=distance
	await frames(90)
	photo(id)

func piece(id):
	for o in world.get_node("Objects").get_children():
		if o.get_meta("starter","")==id:return o

func look(id,from:Vector3,to:Vector3,fov:float):
	camera.position=from
	camera.look_at(to)
	camera.fov=fov
	await frames(8)
	photo(id)

func near(id,starter:String,from:Vector3,to:Vector3,fov:float):
	var o=piece(starter)
	await look(id,o.position+from,o.position+to,fov)

func run():
	world=preload("res://riverbend/riverbend.tscn").instantiate()
	root.add_child(world)
	root.set_disable_input(true)
	player=world.get_node("Player")
	pip=world.get_node("Panda")
	camera=world.get_node("Camera")
	var settings=world.get_node("WorldSettings")
	settings.choose("time",0)
	settings.choose("weather",0)
	settings.toggle_button.hide()
	world.get_node("Controls").hide()
	pip.set_physics_process(false)
	pip.bubble.hide()
	await play("ShorePlay",Vector3(89.6,.05,7.6),.285,1.)
	await play("ShoreHigh",Vector3(92.,.05,8.4),.7,1.45)
	await play("BridgePlay",Vector3(80.,1.3,.4),.285,1.)
	await play("BridgeHigh",Vector3(82.,1.2,.4),.7,1.45)
	await play("StreetPlay",Vector3(115.6,.05,1.),.285,1.)
	await play("StreetHigh",Vector3(116.6,.05,0.),.7,1.45)
	await play("GardenHigh",Vector3(123.6,1.55,-17.2),.7,1.45)
	settings.choose("time",1)
	await frames(200)
	await play("SquareDusk",Vector3(99.6,.05,2.6),.5,1.2)
	await play("StreetDusk",Vector3(115.6,.05,1.),.285,1.)
	settings.choose("time",0)
	settings.choose("weather",4)
	settings.choose("season",3)
	await frames(200)
	await play("ShoreSnow",Vector3(92.,.05,8.4),.7,1.45)
	await play("StreetSnow",Vector3(116.6,.05,0.),.7,1.45)
	settings.choose("weather",0)
	settings.choose("season",0)
	await frames(200)
	camera.set_process(false)
	camera.attributes=null
	RenderingServer.global_shader_parameter_set("horizon",Vector4.ZERO)
	player.position=Vector3(60,.05,4)
	pip.position=Vector3(60,0,8)
	await look("ShoreWest",Vector3(87.6,5.6,22.),Vector3(91.2,.1,8.),30.)
	await look("Bridge",Vector3(86.6,4.6,12.6),Vector3(81.9,.35,0),36.)
	await look("ShoreNear",Vector3(97.,2.6,17.5),Vector3(98.6,-.2,10.6),34.)
	await near("RopeBed","village_hydrangea_bed_1",Vector3(1.4,3.,7.6),Vector3(-.2,.4,-.6),30.)
	await near("Lamp","village_lamp_post_5",Vector3(-1.4,1.9,8.),Vector3(0,1.25,0),24.)
	for n in 8:piece("village_post_rail_%d"%(n+1)).hide()
	await near("Cart","village_handcart_1",Vector3(1.2,1.7,5.6),Vector3(.4,.5,0),24.)
	await near("Wagon","village_harvest_wagon_1",Vector3(1.6,2.,6.4),Vector3(.4,.6,0),27.)
	await near("Bunting","village_bunting_1",Vector3(-1.,2.,8.2),Vector3(0,1.6,0),30.)
	await near("Signpost","village_signpost_1",Vector3(.8,1.7,5.4),Vector3(0,1.2,0),30.)
	await near("LaneSign","village_lane_sign_1",Vector3(.6,1.7,5.),Vector3(.1,1.1,0),30.)
	await near("Pots","village_flower_pots_1",Vector3(1.4,1.5,4.2),Vector3(0,.4,.7),30.)
	await near("Bush","village_round_bush_1",Vector3(.4,1.6,5.),Vector3(0,.4,0),26.)
	await near("Pine","village_little_pine_1",Vector3(1.,2.4,8.),Vector3(0,1.35,0),26.)
	print("PASS riverbend street capture")
	quit()
