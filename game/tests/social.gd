extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func picture(filename: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://../references/gameplay/social/")
	DirAccess.make_dir_recursive_absolute(folder)
	root.get_texture().get_image().save_png(folder+filename+".png")

func run() -> void:
	var world := preload("res://island.tscn").instantiate()
	root.add_child(world)
	var camera = world.get_node("Camera")
	var player = world.get_node("Player")
	var pip = world.get_node("Panda")
	var actor = player.get_node("Model")
	var model: Node3D=actor.get_node("Rabbit")
	var settings = world.get_node("WorldSettings")
	var a=actor.rig
	var b=pip.rig
	assert(a.get_bone_count()==b.get_bone_count())
	for i in a.get_bone_count():
		assert(a.get_bone_name(i)==b.get_bone_name(i))
		assert(a.get_bone_parent(i)==b.get_bone_parent(i))
	settings.choose("time",0)
	settings.choose("weather",0)
	settings.toggle_button.hide()
	world.get_node("Controls").hide()
	world.get_node("Prompt").modulate.a=0.
	player.position=Vector3(10.03,.01,.12)
	pip.position=Vector3(11.66,.01,.12)
	pip.pause=50.
	a.habits.cooldown=30.
	b.habits.cooldown=30.
	for i in 60:await physics_frame
	
	actor.rotation.y=PI+.98
	pip.get_node("Pip").rotation.y=PI-.98
	
	camera.set_process(false)
	camera.attributes=null
	camera.position=Vector3(10.85,1.52,3.78)
	camera.look_at(Vector3(10.85,1.165,.12))
	camera.fov=42
	a.habits.cooldown=30.
	b.habits.cooldown=30.
	player.react("Cheer")
	for i in 8:await physics_frame
	assert(not b.habits.replying)
	while not b.habits.replying and b.time<2.:await physics_frame
	for i in 39:await physics_frame
	print("Pip: ",b.habits.act)
	assert(b.habits.act=="applause")
	await picture("Applause")
	for i in 14:await physics_frame
	await picture("Open")
	for i in 105:await physics_frame
	assert(not a.habits.replying and not b.habits.replying)
	world.social.quiet=0.
	b.react("Stretch")
	for i in 69:await physics_frame
	print("Rabbit: ",a.habits.act)
	assert(a.habits.act=="copy_stretch")
	await picture("Stretch")
	world.conversation.begin(pip)
	for i in 3:await physics_frame
	assert(not a.habits.replying)
	world.conversation.finish()
	pip.pause=50.
	for i in 165:await physics_frame
	world.social.quiet=0.
	var wall=StaticBody3D.new()
	var collider=CollisionShape3D.new()
	collider.shape=BoxShape3D.new()
	collider.shape.size=Vector3(.08,3.,2.)
	wall.add_child(collider)
	world.add_child(wall)
	wall.position=(pip.position+player.position)*.5+Vector3.UP
	for i in 3:await physics_frame
	assert(not world.social.sees(pip,player,b))
	a.habits.cue="fish"
	for i in 40:await physics_frame
	assert(not b.habits.replying)
	wall.queue_free()
	for i in 3:await physics_frame
	var fish=Node3D.new()
	world.add_child(fish)
	fish.position=player.position+Vector3.UP
	actor.collect(fish,"fish")
	for i in 40:await physics_frame
	assert(b.habits.act=="applause")
	for i in 122:await physics_frame
	world.social.quiet=0.
	a.habits.cooldown=30.
	b.habits.cooldown=0.
	b.habits.last="groom"
	b.habits.still=1.
	for i in 54:await physics_frame
	print("Unprompted: ",b.habits.act," -> ",a.habits.act)
	assert(b.habits.act=="sway" and a.habits.act=="dance_along")
	await picture("Sway")
	Input.action_press("west")
	for i in 8:await physics_frame
	Input.action_release("west")
	assert(not a.habits.replying)
	print("PASS social")
	quit()



