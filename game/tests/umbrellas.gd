extends SceneTree
## Umbrellas go up in the rain, stay in the paw, and fold away afterwards.
## Render to capture.
var failed:=false
var world
var camera
var drawn:=DisplayServer.get_name()!="headless"

func _initialize():run.call_deferred()

func check(ok:bool,note:String):
	if ok:return
	failed=true
	print("PROBLEM ",note)

func frames(n):
	for i in n:await physics_frame

func photo(id):
	if not drawn:return
	for i in 3:await process_frame
	await RenderingServer.frame_post_draw
	var dir=ProjectSettings.globalize_path("res://../references/gameplay/umbrellas/")
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_texture().get_image().save_png(dir+id+".png")

func view(from:Vector3,to:Vector3,fov:float):
	camera.set_process(false)
	camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	camera.h_offset=0.
	camera.v_offset=0.
	camera.fov=fov
	camera.position=from
	camera.look_at(to)

func run():
	root.set_disable_input(true)
	world=preload("res://riverbend/riverbend.tscn").instantiate()
	root.add_child(world)
	camera=world.get_node("Camera")
	var settings=world.get_node("WorldSettings")
	settings.choose("time",0)
	settings.choose("weather",0)
	settings.toggle_button.hide()
	world.get_node("Controls").hide()
	var player=world.get_node("Player")
	player.position=Vector3(106.5,.05,5.2)
	await frames(20)
	var cast:=get_nodes_in_group("villagers").filter(func(n):return n.umbrella!=null)
	check(cast.size()==11,"Pip and ten villagers own umbrellas, found %d"%cast.size())
	for npc in cast:check(npc.umbrella.open==0. and not npc.umbrella.visible,npc.name+" keeps it away while dry")
	# A line-up in front of the town hall.
	var spot:=0
	for npc in cast:
		npc.position=Vector3(95.4+2.35*(spot%5)+(1.17 if spot>=5 and spot<10 else 0.),.04,-1.6+2.3*(spot/5))
		if spot==10:npc.position=Vector3(93.6,.04,1.6)
		npc.path.clear()
		npc.destination=npc.position
		npc.pause=60.
		npc.hello=0.
		if "strum" in npc:npc.strum=0.
		npc.interest=null
		npc.message.text=""
		if "social_cooldown" in npc and "regard" in npc:
			npc.social_cooldown=999.
			npc.regard=npc.position+Vector3(0,0,6)
			npc.look=npc.position+Vector3(0,0,6)
		else:npc.face(Vector3.BACK,1.)
		spot+=1
	await frames(5)
	settings.choose("weather",2)
	await frames(45)
	view(Vector3(100.2,3.2,8.6),Vector3(100.2,1.3,0),46.)
	await photo("Opening")
	await frames(150)
	for npc in cast:
		var held=npc.umbrella
		check(held.open>=1. and held.visible,npc.name+" puts it up")
		var rig=npc.rig
		var palm:Vector3=rig.PALM.get(rig.species,Vector3(.168,-.30,-.12))
		var paw:Vector3=rig.drivers.PawR.global_transform*palm
		var gap:float=paw.distance_to(held.global_position)
		check(gap<.12,"%s holds the pole, gap %.2f"%[npc.name,gap])
	await photo("Rain")
	# Expressions keep the umbrella up.
	cast[1].rig.react("Cheer")
	cast[2].rig.react("Clap")
	cast[3].rig.react("Love")
	await frames(50)
	check(cast[1].umbrella.open>=1. and cast[1].rig.carry>=1.,"cheering keeps hold of it")
	await photo("Cheer")
	cast[8].message.text="Lovely puddles today!"
	for i in [["Close",5],["Speech",8]]:
		var npc=cast[i[1]]
		view(npc.position+Vector3(1.4,2.1,4.6),npc.position+Vector3(.1,1.35,0),36.)
		await frames(8)
		await photo(i[0])
	camera.set_process(true)
	player.position=Vector3(101.2,.05,4.2)
	await frames(40)
	await photo("Play")
	# Rabbit has one too, and puts it away to use both paws.
	var mine=player.get_node("Model").umbrella
	var figure=player.get_node("Model").rig
	check(mine.open>=1. and mine.visible,"Rabbit puts it up")
	check((figure.drivers.ArmR.global_transform*figure.PALM.rabbit).distance_to(mine.global_position)<.12,"Rabbit holds the pole")
	var spin:float=player.get_node("Model").rotation.y
	for i in [["Rabbit",Vector3(1.5,2.,4.8),PI],["RabbitBack",Vector3(1.2,3.,4.8),0.]]:
		player.get_node("Model").rotation.y=i[2]
		view(player.position+i[1],player.position+Vector3(.1,1.35,0),36.)
		await frames(4)
		await photo(i[0])
	view(player.position+Vector3(1.5,2.,4.8),player.position+Vector3(.1,1.35,0),36.)
	player.react("Wave")
	await frames(40)
	view(player.position+Vector3(1.5,2.,4.8),player.position+Vector3(.1,1.35,0),36.)
	await photo("RabbitWave")
	await frames(120)
	Input.action_press("east")
	Input.action_press("run")
	await frames(26)
	view(player.position+Vector3(1.,1.8,5.2),player.position+Vector3(0,1.35,0),36.)
	await photo("RabbitRun")
	Input.action_release("run")
	Input.action_release("east")
	await frames(20)
	player.get_node("Model").gesture("guitar")
	await frames(24)
	check(mine.open==0.,"Rabbit folds it to play")
	await frames(140)
	check(mine.open>=1.,"Rabbit puts it up again")
	player.get_node("Model").rotation.y=spin
	camera.set_process(true)
	# No guitar in the wet.
	var rowan=world.get_node("Rowan")
	for i in rowan.profile.stops.size():
		if rowan.profile.stops[i].act!="guitar":continue
		rowan.stop=i
		rowan.position=rowan.profile.stops[i].at
		rowan.destination=rowan.position
		rowan.activity="Rounds"
		rowan.arrived()
		check(rowan.strum<=0.,"Rowan does not play in the rain")
		break
	settings.choose("weather",0)
	await frames(190)
	check(mine.open==0. and figure.carry==0.,"Rabbit folds it away")
	for npc in cast:check(npc.umbrella.open==0. and not npc.umbrella.visible and npc.rig.carry==0.,npc.name+" folds it away")
	# The older villagers on the main island have a simpler body.
	world.queue_free()
	await frames(3)
	world=load("res://island.tscn").instantiate()
	world.extra_villagers=true
	root.add_child(world)
	await frames(20)
	world.get_node("WorldSettings").choose("weather",2)
	await frames(190)
	var older:=get_nodes_in_group("villagers").filter(func(n):return n.umbrella!=null)
	check(older.size()==5,"Pip and four older villagers own umbrellas, found %d"%older.size())
	for npc in older:check(npc.umbrella.open>=1.,npc.name+" puts it up on the main island")
	print("FAILED umbrellas" if failed else "PASS umbrellas")
	quit(int(failed))
