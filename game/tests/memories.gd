extends SceneTree
## Friendships and moods survive a restart, damaged files do no harm, and every
## expression has a sound. Render to capture the settings card.
const Memories:=preload("res://riverbend/memories.gd")
const Voice:=preload("res://characters/voice.gd")
const E:=preload("res://characters/expressions.gd")
const FILE:="user://memories_test.json"
var failed:=false

func _initialize():run.call_deferred()

func check(ok:bool,note:String):
	if ok:return
	failed=true
	print("PROBLEM ",note)

func village():
	var world=preload("res://riverbend/riverbend.tscn").instantiate()
	root.add_child(world)
	for i in 10:await physics_frame
	return world

func write(text:String):
	var file:=FileAccess.open(FILE,FileAccess.WRITE)
	file.store_string(text)
	file.close()

func run():
	root.set_disable_input(true)
	for leftover in [FILE,FILE+".unreadable"]:
		if FileAccess.file_exists(leftover):DirAccess.remove_absolute(ProjectSettings.globalize_path(leftover))
	var world=await village()
	var notes=world.get_node("Memories")
	check(not notes.automatic,"a test village should not write by itself")
	notes.path=FILE
	check(notes.folk().size()==10,"ten villagers are remembered")
	check(not notes.recall(),"nothing to recall yet")
	var tilly=world.get_node("Tilly")
	var rowan=world.get_node("Rowan")
	for i in 5:tilly.greet()
	tilly.chat(rowan)
	rowan.mood.spirits=.21
	var known:int=tilly.affinity.player
	var pair:int=tilly.affinity[rowan.actor_id]
	var met:int=tilly.conversations
	check(known==15 and pair==4,"greetings and chats add up")
	check(notes.keep(),"saved")
	world.queue_free()
	await process_frame
	# A new game starts from the file.
	world=await village()
	notes=world.get_node("Memories")
	notes.path=FILE
	tilly=world.get_node("Tilly")
	rowan=world.get_node("Rowan")
	check(tilly.affinity.is_empty(),"a fresh village knows nobody")
	check(notes.recall(),"recalled")
	check(tilly.affinity.get("player",0)==known and tilly.affinity.get(rowan.actor_id,0)==pair,"friendships return")
	check(tilly.conversations==met,"nobody introduces themselves twice")
	check(absf(rowan.mood.spirits-.21)<.02,"moods return")
	tilly.mood.greeted=0.
	check(tilly.mood.hello()=="Happy","a friend gets the warmer greeting")
	# Loading an island leaves friendships alone.
	var snaps=world.get_node("Builder").snapshots
	snaps.directory="user://memories_test_islands"
	var name:String=snaps.save(world)
	tilly.affinity["player"]=60
	check(snaps.restore(world,name) and tilly.affinity.player==60,"an older island keeps friendships")
	# Damaged and hostile files are refused and kept aside.
	for bad in ["{","[]","{\"version\":1}","{\"version\":9,\"people\":{}}","{\"version\":1,\"people\":{\"squirrel\":{\"spirits\":7,\"met\":1,\"known\":{}}}}","{\"version\":1,\"people\":{\"squirrel\":{\"spirits\":0.5,\"met\":1,\"known\":{\"player\":\"x\"}}}}"]:
		write(bad)
		check(not notes.recall() and tilly.affinity.player==60,"refused "+bad)
		check(FileAccess.get_file_as_string(FILE+".unreadable")==bad,"kept a copy of "+bad)
	# A villager missing from the file, or no longer in the village, is no problem.
	write("{\"version\":1,\"people\":{\"mole\":{\"spirits\":0.5,\"met\":1,\"known\":{}}}}")
	check(notes.recall() and tilly.affinity.player==60,"unknown villagers are skipped")
	# Sounds.
	for kind in E.FACE:
		var sound=Voice.recording(kind)
		check(sound!=null and sound.get_length()>.3 and sound.get_length()<E.SPAN[kind]+.5,"sound for "+kind)
	Voice.music_until=0
	Voice.on=true
	check(tilly.rig.voice.perform("Bop","squirrel"),"the first dancer brings the tune")
	check(not rowan.rig.voice.perform("Sway","fox"),"nobody starts a second tune")
	check(rowan.rig.voice.perform("Giggle","fox"),"voices still sound over music")
	tilly.rig.voice.settle()
	check(rowan.rig.voice.perform("Sway","fox"),"the next tune can start once the first stops")
	var settings=world.get_node("WorldSettings")
	settings.choose("sound",1)
	check(not tilly.rig.voice.perform("Happy","squirrel"),"sounds can be switched off")
	settings.choose("sound",0)
	check(tilly.rig.voice.perform("Happy","squirrel"),"and on again")
	if DisplayServer.get_name()!="headless":
		settings.toggle()
		for i in 12:await process_frame
		RenderingServer.force_draw(false)
		var dir=ProjectSettings.globalize_path("res://../references/gameplay/expressions/")
		DirAccess.make_dir_recursive_absolute(dir)
		root.get_texture().get_image().save_png(dir+"Settings.png")
	print("FAILED memories" if failed else "PASS memories")
	quit(int(failed))
