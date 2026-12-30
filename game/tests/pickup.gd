extends SceneTree
## Shell pickup: bag count, lock duration, paw contact, plus side, three-quarter
## and gameplay-camera frames for review against the motion study.

func _initialize():
	run.call_deferred()

var player
var camera
var actor
var gameplay:Transform3D
var gameplay_fov:float

func shot(name:String):
	# Draw now: macOS skips frames for a covered window, which would stall the clip.
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../references/gameplay/pickup/%s.png"%name))

func frames(n):
	for i in n:await physics_frame

func view(offset:Vector3,focus:Vector3):
	camera.fov=30.
	camera.position=focus+offset
	camera.look_at(focus)

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://../references/gameplay/pickup"))
	var world=preload("res://island.tscn").instantiate()
	root.add_child(world)
	player=world.get_node("Player")
	camera=world.get_node("Camera")
	actor=player.get_node("Model")
	await frames(12)
	world.get_node("WorldSettings").choose("time",0)
	world.get_node("WorldSettings").hide()
	var beach=world.beach
	# Review the clear spot with the coral scallop the motion study shows.
	beach.shells[7].mesh=beach.shells[9].mesh
	var rendering:=DisplayServer.get_name()!="headless"
	# Shell index, distance from the rabbit, view name.
	var runs:=[[7,.8,"side"],[7,.8,"quarter"],[7,.8,"game"],[5,1.3,"far"],[9,.35,"near"]]
	for entry in runs:
		var id:int=entry[0]
		var shell:Node3D=beach.shells[id]
		var label:String=entry[2]
		beach.delays[id]=0.
		shell.show()
		player.position=Vector3(shell.position.x-entry[1],.04,shell.position.z)
		player.face(Vector3.RIGHT)
		if label=="game":
			camera.set_process(true)
		else:
			camera.set_process(false)
			RenderingServer.global_shader_parameter_set("horizon",Vector4.ZERO)
			camera.attributes=null
		await frames(90 if label=="game" else 20)
		var focus:Vector3=player.position+Vector3(.4,.75,0)
		if label!="game":view(Vector3(1.9,2.2,5.2) if label=="quarter" else Vector3(0,.7,5.8),focus)
		var stock:int=beach.stock[id%3]
		if rendering:
			await frames(2)
			shot(label+"_00")
		Input.action_press("interact")
		await physics_frame
		await physics_frame
		Input.action_release("interact")
		assert(actor.busy() and beach.stock[id%3]==stock+1)
		if id==7:actor.held.mesh=beach.shells[9].mesh
		var count:=0
		var closest:=9.
		while actor.busy():
			await process_frame
			count+=1
			assert(count<80)
			if actor.busy():
				assert(actor.held.global_position.y<1.25)
				if actor.pickup_time>.24 and actor.pickup_time<.38:
					var rig=actor.rig
					var hand:Vector3=rig.drivers.ArmR.transform*Vector3(.194,-.267,-.098)
					closest=minf(closest,actor.to_global(hand).distance_to(actor.held.global_position))
			if rendering:shot(label+"_%02d"%count)
		print(label," frames ",count," paw to shell ",closest)
		assert(count>=48 and count<=56)
		assert(closest<.34)
		assert(actor.position.is_zero_approx())
		await frames(20)
		if rendering:shot(label+"_end")
	print("PASS shell pickup")
	quit()
