extends SceneTree

func _initialize():
	run.call_deferred()

var player
var camera
var world
var index=0
func frames(n):
	for i in n:
		await physics_frame
		if DisplayServer.get_name()!="headless":
			var center=player.position+Vector3(0,1.,0)
			camera.position=center+Vector3(0.,.96,4.4)
			camera.look_at(center)
			if index%2==0:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../references/gameplay/movement/%04d.png"%(index/2)))
		index+=1

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../references/gameplay/movement"))
	world=preload("res://island.tscn").instantiate()
	root.add_child(world)
	player=world.get_node("Player")
	camera=world.get_node("Camera")
	camera.set_process(false)
	RenderingServer.global_shader_parameter_set("horizon",Vector4.ZERO)
	camera.fov=36.
	camera.attributes=null
	world.get_node("WorldSettings").choose("time",0)
	world.get_node("WorldSettings").hide()
	player.position=Vector3(54.28,.04,-7.5)
	player.face(Vector3.RIGHT)
	await frames(15)
	Input.action_press("east")
	await frames(roundi(60.*2.93/player.walk_speed))
	Input.action_release("east")
	await frames(8)
	assert(not world.get_node("Prompt").visible)
	Input.action_press("interact")
	await frames(2)
	Input.action_release("interact")
	var actor=player.get_node("Model")
	assert(actor.busy())
	for j in 56:
		if actor.busy():assert(actor.held.global_position.y<1.25)
		await frames(1)
	assert(not actor.busy())
	await frames(10)
	player.position=Vector3(50.18,.04,3.02)
	player.face(Vector3.FORWARD)
	await frames(20)
	assert(not world.get_node("Prompt").visible)
	for action in 2:
		Input.action_press("interact")
		await frames(2)
		Input.action_release("interact")
		await frames(30)
		assert(not world.get_node("Prompt").visible)
		if action==0:
			assert(player.sit_pose==1.)
			await frames(35)
		else:assert(not player.seated)
	for key in ["apple","guitar"]:
		player.position=Vector3(57.62,.04,-1.04)
		player.face(Vector3.BACK)
		await frames(10)
		assert(world.try_place(Vector3(58,0,0),key))
		await frames(6)
		Input.action_press("interact")
		await frames(2)
		Input.action_release("interact")
		assert(actor.busy())
		await frames(56 if key=="apple" else 110)
		assert(not actor.busy())
	print("PASS movement")
	quit()

