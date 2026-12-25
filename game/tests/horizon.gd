extends SceneTree

func _initialize():
	run.call_deferred()

func frames(n):
	for i in n:await physics_frame

func capture(label):
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../references/gameplay/horizon/"))
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../references/gameplay/horizon/"+label+".png"))

func run():
	var world=preload("res://island.tscn").instantiate()
	root.add_child(world)
	await frames(14)
	var cam=world.get_node("Camera")
	var settings=world.get_node("WorldSettings")
	var motion=InputEventMouseMotion.new()
	motion.button_mask=MOUSE_BUTTON_MASK_RIGHT
	motion.relative=Vector2(110,80)
	cam._unhandled_input(motion)
	await frames(3)
	assert(cam.orbit.pitch>.6 and is_zero_approx(cam.orbit.yaw) and is_zero_approx(cam.rotation.y))
	var p=world.get_node("Player")
	var origin=p.position
	Input.action_press("north")
	await frames(6)
	Input.action_release("north")
	assert((p.position-origin).normalized().dot(-cam.basis.z.slide(Vector3.UP).normalized())>.9)
	p.position=origin
	p.velocity=Vector3.ZERO
	settings.choose("weather",0)
	for i in [0,3]:
		settings.choose("time",i)
		settings.update_light(2.)
		cam.orbit.pitch=.24
		await frames(40)
		if i==3:
			var sun=world.get_node("Sun")
			assert(sun.basis.z.normalized().dot(Vector3(.36,.16,-1.).normalized())>.99)
		await capture("Morning" if i==3 else "DayView")
	cam.orbit.pitch=.12
	await frames(42)
	await capture("Sky")
	settings.hide()
	cam.set_process(false)
	cam.clear_fades()
	RenderingServer.global_shader_parameter_set("horizon",Vector4.ZERO)
	settings.choose("time",0)
	settings.update_light(2.)
	cam.position=Vector3(3.5,2.65,1.8)
	cam.look_at(Vector3(4.,2.3,-9.))
	cam.fov=31
	await frames(6)
	await capture("FallsView")
	print("PASS camera")
	quit()

