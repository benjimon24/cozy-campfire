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
			var center=player.position+Vector3(0,1.19,0)
			camera.position=center+Vector3(0.,.93,5.1)
			camera.look_at(center)
			if index%2==0:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../references/gameplay/pace/%04d.png"%(index/2)))
		index+=1

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../references/gameplay/pace"))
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
	player.position=Vector3(53.65,.04,0)
	player.face(Vector3.RIGHT)
	await frames(15)
	Input.action_press("east")
	await frames(108)
	assert(is_equal_approx(player.velocity.x,5.2))
	Input.action_release("east")
	await frames(9)
	Input.action_press("west")
	await frames(14)
	Input.action_press("run")
	await frames(40)
	assert(is_equal_approx(player.velocity.x,-10.5))
	Input.action_release("run")
	await frames(10)
	assert(is_equal_approx(player.velocity.x,-5.2))
	Input.action_release("west")
	await frames(16)
	assert(absf(player.position.x-54.)<.6)
	print("PASS walk, run, walk")
	quit()


