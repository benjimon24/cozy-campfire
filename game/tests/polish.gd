extends SceneTree

func _initialize():
	run.call_deferred()

func frames(n):
	for i in n:await physics_frame

func capture(label):
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../references/gameplay/polish/"))
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../references/gameplay/polish/"+label+".png"))

func interact():
	Input.action_press("interact")
	await frames(2)
	Input.action_release("interact")

func run():
	var w=preload("res://island.tscn").instantiate()
	root.add_child(w)
	await frames(20)
	var p=w.get_node("Player")
	var pip=w.get_node("Panda")
	var bag=p.get_node("Bag")
	for rig in [p.get_node("Model").rig,pip.rig]:
		assert(rig.expression=="neutral")
		rig.react("Giggle")
	# The smile must close again soon after the giggle ends.
	await frames(int(preload("res://characters/expressions.gd").SPAN.Giggle*60.)+29)
	for rig in [p.get_node("Model").rig,pip.rig]:assert(rig.face[3]>.96)
	p.position=Vector3(10,.03,0)
	pip.position=Vector3(11.53,.03,0)
	pip.pause=5.
	await frames(10)
	await interact()
	assert(w.talking)
	var pos=p.position
	Input.action_press("south")
	await frames(190)
	Input.action_release("south")
	assert(w.talking and pos==p.position)
	await capture("Chat")
	await interact()
	await frames(16)
	await interact()
	await frames(34)
	w.conversation.begin(pip)
	var escape=InputEventKey.new()
	escape.pressed=true
	escape.keycode=KEY_ESCAPE
	Input.parse_input_event(escape)
	await frames(33)
	assert(not w.talking and p.is_physics_processing() and w.get_node("Camera").conversation_mix==0.)
	p.position=Vector3(50.18,.03,3.02)
	await frames(35)
	await interact()
	await frames(51)
	print("Seat ",p.seated)
	assert(p.seated)
	await capture("Shade")
	p.stand()
	await frames(50)
	p.position=Vector3(58,.04,-8.4)
	p.face(Vector3.FORWARD)
	await frames(45)
	await capture("Water")
	w.beach.stock=[4,2,0,3,0,1]
	var key=InputEventKey.new()
	key.pressed=true
	key.keycode=KEY_B
	Input.parse_input_event(key)
	for i in 8:await process_frame
	assert(paused and bag.visible)
	await capture("Bag")
	bag.filter_items(2)
	assert(bag.current==3 and not bag.slots[1].visible)
	bag.close()
	assert(not paused)
	print("PASS polish")
	quit()
