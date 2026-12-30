extends SceneTree
## Riverbend villagers: every stop is reachable, rounds are walked, neighbours
## talk, and conversations hand control back. Render to capture.
const Folk:=preload("res://riverbend/townsfolk.gd")
var world
var player
var camera
var pip
var drawn:=DisplayServer.get_name()!="headless"
var failed:=false

func _initialize():run.call_deferred()

func frames(n):
	for i in n:await physics_frame

func check(ok:bool,note:String):
	if ok:return
	failed=true
	print("PROBLEM ",note)

func photo(id):
	if not drawn:return
	for i in 3:RenderingServer.force_draw(false)
	var dir=ProjectSettings.globalize_path("res://../references/gameplay/townsfolk/")
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_texture().get_image().save_png(dir+id+".png")

func hold(npc,at:Vector3,toward:Vector3):
	npc.set_physics_process(false)
	npc.bubble.hide()
	npc.position=at
	npc.face(toward-at,1.)
	npc.model.rotation.y=atan2(at.x-toward.x,at.z-toward.z)

func pose(npc,seconds:float):
	for i in int(seconds*60):npc.Motion.pose_character(npc.rig,1./60.,npc.clock+i/60.,0.,0.)

func look(id,from:Vector3,to:Vector3,fov:=36.):
	if not drawn:return
	camera.set_process(false)
	camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	camera.h_offset=0.
	camera.v_offset=0.
	RenderingServer.global_shader_parameter_set("horizon",Vector4.ZERO)
	camera.fov=fov
	camera.position=from
	camera.look_at(to)
	await frames(24)
	photo(id)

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
	await frames(20)
	var cast:=[]
	for person in Folk.PEOPLE:cast.append(world.get_node(person.name))
	check(get_nodes_in_group("villagers").size()==Folk.PEOPLE.size()+1,"villager count")
	# A spot where the shore test once failed and froze a villager for good.
	check(world.get_node("River").walkable(Vector3(95.10299,0,-6.639381),Vector2(.39,.39)),"shore test misses an inside point")
	var at_rest: Vector3=cast[0].position
	player.position=Vector3(20,.05,0)
	await frames(30)
	check(cast[0].position==at_rest,"villagers should wait while nobody is near")
	# Walk every leg of every round.
	player.position=Vector3(110,.05,9.)
	pip.scan(pip.fields.bend)
	for npc in cast:
		var stops: Array=npc.profile.stops
		npc.set_physics_process(false)
		for i in stops.size():
			npc.position=world.get_node("River").ground(stops[i-1].at)
			npc.destination=stops[i].at
			npc.refresh_route()
			var end: Vector3=npc.path[-1] if not npc.path.is_empty() else Vector3.INF
			check(Vector2(end.x-stops[i].at.x,end.z-stops[i].at.z).length()<.3,"%s stop %d ends at %s"%[npc.name,i,end])
			check(absf(world.get_node("River").ground(stops[i].at).y-stops[i].at.y)<.1,"%s stop %d height"%[npc.name,i])
		npc.position=world.get_node("River").ground(stops[0].at)+Vector3.UP*.04
		npc.path.clear()
		npc.set_physics_process(true)
	# Let the village run and count what happens.
	var visits:={}
	var chats:={}
	Engine.time_scale=1.
	# Content villagers keep to their rounds. tests/village_day.gd covers free choice.
	for i in 7200:
		await physics_frame
		if i%60==0:
			for npc in cast:
				for need in npc.needs:npc.needs[need]=100.
		for npc in cast:
			if npc.stop>=0 and npc.pause>1. and npc.message.text==npc.profile.stops[npc.stop].line:
				if not visits.has(npc.name):visits[npc.name]={}
				visits[npc.name][npc.stop]=true
			if npc.social_cooldown>13.9:chats[npc.name]=true
			if npc.position.y<-.3 or npc.position.y>3.4:check(false,"%s left the ground at %s"%[npc.name,npc.position])
	for npc in cast:check(visits.get(npc.name,{}).size()>=3,"%s visited %s"%[npc.name,visits.get(npc.name,{}).keys()])
	print("VISITS ",visits," CHATS ",chats.keys())
	check(chats.size()>=2,"nobody talked")
	# Conversation.
	for npc in cast:
		player.position=npc.position+Vector3(0,.05,1.2)
		world.conversation.begin(npc)
		await frames(30)
		check(world.conversation.title.text==npc.profile.name,"conversation name")
		check(world.conversation.lines.size()==3,"conversation lines")
		if npc.name=="Tilly":photo("Conversation")
		world.conversation.finish()
		check(npc.is_physics_processing() and not world.talking,"conversation release")
	# Night keeps everyone in one place.
	settings.choose("time",2)
	player.position=Vector3(110,.05,9.)
	for npc in cast:
		npc.pause=.01
		npc.hello=0.
	await frames(3000)
	for npc in cast:check(npc.activity=="Resting" and npc.position.distance_to(npc.profile.stops[0].at)<.9,"%s should rest, is at %s"%[npc.name,npc.position])
	settings.choose("time",0)
	await frames(60)
	if drawn:await portraits(cast)
	print("FAILED riverbend folk" if failed else "PASS riverbend folk")
	quit(int(failed))

func portraits(cast:Array):
	var hud=world.get_node_or_null("Prompt")
	if hud:hud.hide()
	var tilly=cast[0]
	var goldie=cast[1]
	var barley=cast[2]
	var rowan=cast[3]
	hold(pip,Vector3(95.6,0,-.4),Vector3(97.6,0,1.2))
	player.position=Vector3(104.9,.05,-4.4)
	player.set_physics_process(false)
	hold(tilly,Vector3(103.1,0,-6.9),Vector3(103.6,0,-2.))
	hold(barley,Vector3(106.5,0,-5.9),Vector3(104.4,0,-3.5))
	hold(goldie,Vector3(109.6,0,-6.5),Vector3(108.2,0,-2.))
	hold(rowan,Vector3(101.4,0,-5.),Vector3(103.4,0,-1.))
	hold(world.get_node("Bruno"),Vector3(117.9,0,-2.3),Vector3(117.6,0,2.))
	hold(world.get_node("Juniper"),Vector3(119.35,0,-1.9),Vector3(118.4,0,2.))
	hold(world.get_node("Fennel"),Vector3(116.4,0,-1.8),Vector3(117.4,0,2.))
	for npc in cast:
		# End last night's doze, or its symbol lingers.
		npc.rig.action_time=0.
		npc.rig.set_expression("happy")
		pose(npc,1.)
	await look("Market",Vector3(105.4,2.3,1.8),Vector3(105.4,.95,-7.),40.)
	await look("Bakery",Vector3(118.5,1.7,2.7),Vector3(117.9,1.0,-3.),46.)
	hold(rowan,Vector3(97.6,0,1.2),Vector3(98.6,0,6.))
	rowan.rig.play_action("guitar",60.)
	rowan.strum=59.
	rowan.guitar.transform=rowan.playing_pose()
	pose(rowan,1.6)
	await look("Playing",Vector3(98.5,1.5,6.),Vector3(97.6,1.,1.2),32.)
	player.position=Vector3(110,.05,9.)
	for npc in cast:
		npc.rig.action_time=0.
		npc.set_physics_process(true)
	player.set_physics_process(true)
	pip.set_physics_process(true)
	camera.set_process(true)
	for shot in [["TownPlay",Vector3(104.6,.05,-3.6),.285,1.],["TownHigh",Vector3(104.6,.05,-2.6),.7,1.45]]:
		player.position=shot[1]
		camera.orbit.pitch=shot[2]
		camera.orbit.distance=shot[3]
		await frames(200)
		photo(shot[0])
