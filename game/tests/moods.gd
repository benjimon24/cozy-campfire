extends SceneTree
## Villagers answer Rabbit, the weather, music and each other, then carry on.
## Also covers the expression menu. Render to capture.
const Moods:=preload("res://riverbend/moods.gd")
const Folk:=preload("res://riverbend/townsfolk.gd")
const E:=preload("res://characters/expressions.gd")
var world
var player
var camera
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
	await process_frame
	RenderingServer.force_draw(false)
	var dir=ProjectSettings.globalize_path("res://../references/gameplay/expressions/")
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_texture().get_image().save_png(dir+id+".png")

func ready(npc,at:Vector3):
	npc.position=at+Vector3.UP*.04
	npc.path.clear()
	npc.destination=npc.position
	npc.pause=60.
	npc.hello=0.
	npc.strum=0.
	npc.activity="Rounds"
	npc.social_cooldown=999.
	npc.interest=null
	npc.regard=Vector3.INF
	npc.message.text=""
	npc.mood.pending=""
	npc.mood.quiet=0.
	npc.rig.action_time=0.
	npc.rig.remaining=0.

func run():
	world=preload("res://riverbend/riverbend.tscn").instantiate()
	root.add_child(world)
	root.set_disable_input(true)
	player=world.get_node("Player")
	camera=world.get_node("Camera")
	var settings=world.get_node("WorldSettings")
	settings.choose("time",0)
	settings.choose("weather",0)
	settings.toggle_button.hide()
	world.get_node("Controls").hide()
	await frames(20)
	var cast:=[]
	for person in Folk.PEOPLE:cast.append(world.get_node(person.name))
	check(cast.size()==10,"ten townsfolk")
	for id in Moods.TEMPER:
		for key in Moods.TEMPER[id]:
			for kind in (Moods.TEMPER[id][key] if key in ["bright","calm","low"] else [Moods.TEMPER[id][key]]):check(E.FACE.has(kind),"%s %s %s"%[id,key,kind])
		check(E.dances(Moods.TEMPER[id].dance),id+" needs a dance")
	for kind in E.FACE:check(Moods.ANSWER.has(kind),"nobody answers "+kind)
	for person in Folk.PEOPLE:
		for line in person.talk:check(line.begins_with("[") and E.FACE.has(line.get_slice("]",0).substr(1)),"feeling in "+line)
	# Everyone gathers in the open square. Pip stays out of it.
	world.get_node("Panda").set_physics_process(false)
	world.get_node("Panda").position=Vector3(92,.04,6)
	player.position=Vector3(101.2,.05,-1.)
	await frames(10)
	for i in cast.size():
		# An arc behind Rabbit, so the camera sees every face.
		var a:=lerpf(-1.25,1.25,minf(i,4.)/4.)
		ready(cast[i],Vector3(101.2+sin(a)*3.3,0,-1.4-cos(a)*2.1))
	for i in range(5,10):ready(cast[i],Vector3(112.+i,0,-1.4))
	# A sad Rabbit brings comfort. The nearest villager speaks.
	var before:float=cast[0].mood.spirits
	player.react("Cry")
	await frames(30)
	var eye:Vector3=(camera.global_position-player.global_position).slide(Vector3.UP).normalized()
	check((-player.get_node("Model").global_basis.z).dot(eye)>.75,"Rabbit should turn to the camera")
	await frames(100)
	var hugs:=0
	var words:=0
	for i in 5:
		hugs+=int(cast[i].rig.action=="Hug")
		words+=int(cast[i].message.text in Moods.WORDS.Cry)
	check(hugs==3,"three should comfort Rabbit, %d did"%hugs)
	check(words==1,"one should speak, %d did"%words)
	for i in range(5,10):check(cast[i].rig.action!="Hug","%s is too far away to notice"%cast[i].name)
	await frames(200)
	# Dancing spreads.
	for i in 5:ready(cast[i],cast[i].position*Vector3(1,0,1))
	player.react("Bop")
	await frames(150)
	var dancers:=0
	for i in 5:dancers+=int(E.dances(cast[i].rig.action) and cast[i].rig.action_time>0.)
	check(dancers>=4,"dancing should spread, %d joined"%dancers)
	check(cast[0].mood.spirits>before-.05,"dancing lifts spirits")
	if drawn:
		camera.orbit.pitch=.30
		await frames(40)
		await photo("Dance")
	# Rabbit walks off and stops dancing.
	player.react("Sway")
	await frames(20)
	root.set_disable_input(false)
	Input.action_press("west")
	await frames(40)
	Input.action_release("west")
	check(player.get_node("Model").rig.action_time==0.,"walking should end the dance")
	root.set_disable_input(true)
	await frames(280)
	# Rain reaches everyone, each in their own way.
	for npc in cast:ready(npc,npc.position*Vector3(1,0,1))
	settings.choose("weather",2)
	var seen:={}
	for i in 220:
		await physics_frame
		for npc in cast:
			if npc.rig.action==npc.mood.temper.rain and npc.rig.action_time>0.:seen[npc.name]=npc.rig.action
	check(seen.size()==cast.size(),"rain seen by %s"%seen)
	settings.choose("weather",0)
	await frames(10)
	# Rowan's tune gathers dancers.
	for npc in cast:ready(npc,npc.position*Vector3(1,0,1))
	var rowan=world.get_node("Rowan")
	rowan.strum=8.
	rowan.rig.play_action("guitar",8.)
	await frames(170)
	dancers=0
	for i in 5:
		if cast[i]!=rowan and cast[i].rig.action_time>0. and cast[i].rig.action==cast[i].mood.temper.dance:dancers+=1
	check(dancers>=3,"music should start dancing, %d joined"%dancers)
	check(rowan.rig.action=="guitar","Rowan keeps playing")
	# Conversation shows the feeling in the line, without the tag.
	var atlas=world.get_node("Atlas")
	ready(atlas,Vector3(101.2,0,-2.6))
	player.position=Vector3(101.2,.05,-1.2)
	world.conversation.begin(atlas)
	check(atlas.rig.action=="Wave","a first hello is a wave, not "+atlas.rig.action)
	world.conversation.wait=0.
	world.conversation.advance()
	check(atlas.rig.action=="Think" and not world.conversation.words.text.contains("["),"feeling in the talk")
	await frames(50)
	await photo("Talk")
	world.conversation.finish()
	# Being greeted again and again gets a laugh.
	for i in 3:atlas.mood.hello()
	check(atlas.mood.hello() in ["Giggle","Fluster"],"repeated hellos")
	# Left alone, they return to the round.
	for npc in cast:
		ready(npc,npc.position*Vector3(1,0,1))
		npc.pause=.1
	await frames(240)
	var walking:=0
	for npc in cast:walking+=int(npc.pause<=0.)
	check(walking>=5,"villagers should walk on, %d do"%walking)
	# Menu.
	var menu=player.reactions
	menu.show()
	menu.turn(2)
	check(menu.kinds()==E.GROUPS.Dance,"menu page")
	menu.press(KEY_TAB)
	check(menu.kinds()==E.GROUPS.Thinking,"tab turns the page")
	menu.turn(0)
	await frames(4)
	await photo("Menu")
	check(menu.press(KEY_4) and player.get_node("Model").rig.action=="Love" and not menu.visible,"number keys pick")
	print("FAILED moods" if failed else "PASS moods")
	quit(int(failed))
