extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var world := preload("res://island.tscn").instantiate()
	root.add_child(world)
	for i in range(15):
		await physics_frame
	var player = world.get_node("Player")
	assert(player.is_on_floor())
	assert(InputMap.action_has_event("north", InputMap.action_get_events("north")[0]))
	Input.action_press("north")
	for i in range(12):
		await physics_frame
	Input.action_release("north")
	assert(player.position.z < 2.5)
	assert(world.try_place(Vector3.ZERO))
	await physics_frame
	assert(not world.try_place(Vector3.ZERO))
	assert(not world.try_place(Vector3(4,0,3)))
	var seats = world.placed[0].get_node("AffordanceComponent")
	assert(seats.claim(&"a") and not seats.claim(&"a"))
	assert(seats.claim(&"b") and not seats.claim(&"c"))
	seats.release(&"a")
	assert(seats.claim(&"c"))
	seats.release(&"b")
	seats.release(&"c")
	Input.action_press("undo")
	await physics_frame
	await physics_frame
	Input.action_release("undo")
	assert(world.placed.is_empty())
	Input.action_press("view")
	await process_frame
	await process_frame
	Input.action_release("view")
	assert(world.get_node("Camera").aerial)
	player.position = Vector3(0,0.05,0)
	Input.action_press("east")
	for i in 124:
		await physics_frame
	Input.action_release("east")
	assert(player.position.x > 7.5 and player.is_on_floor())
	assert(not world.try_place(world.get_node("Panda").position))
	assert(world.try_place(Vector3(15,0,4.3)))
	player.position = Vector3(0,0.05,3)
	Input.action_press("east")
	for i in 65:
		await physics_frame
	Input.action_release("east")
	assert(player.swimming and player.position.y < -.61)
	var start_x: float = player.position.x
	for i in 14:
		await physics_frame
	assert(player.swimming and absf(player.position.x-start_x)<.4)
	Input.action_press("east")
	for i in 100:
		await physics_frame
	Input.action_release("east")
	assert(not player.swimming and not player.climbing and player.is_on_floor() and player.position.x>6.)
	var fire = world.get_node("Campfire")
	assert(not world.try_place(fire.position))
	var before: float = fire.glow.light_energy
	for seat in fire.logs:
		player.position = seat.global_position + Vector3(signf(seat.position.x-fire.position.x)*1.08,.36,0)
		for i in 22:
			await physics_frame
		Input.action_press("interact")
		await physics_frame
		await physics_frame
		Input.action_release("interact")
		assert(player.seated and player.log_seat == seat)
		await physics_frame
		assert(player.seat_phase>0. and player.seat_phase<.2)
		assert(player.get_node("Model").position.length() < .12)
		assert(seat.get_node("AffordanceComponent").claim(&"other"))
		assert(not seat.get_node("AffordanceComponent").claim(&"third"))
		seat.get_node("AffordanceComponent").release(&"other")
		for i in 50:
			await physics_frame
		assert(player.sit_pose==1. and player.get_node("Model").position.y>.3)
		for i in 22:
			await physics_frame
		Input.action_press("interact")
		await physics_frame
		await physics_frame
		Input.action_release("interact")
		assert(player.seated and player.leaving)
		assert(seat.get_node("AffordanceComponent").claim(&"other"))
		assert(not seat.get_node("AffordanceComponent").claim(&"third"))
		seat.get_node("AffordanceComponent").release(&"other")
		for i in 42:
			await physics_frame
		assert(not player.seated)
		assert(player.get_node("Model").position.is_zero_approx())
		assert(seat.get_node("AffordanceComponent").users.is_empty())
	assert(fire.glow.light_energy != before)
	world.get_node("WorldSettings").choose("time",2)
	await process_frame
	await process_frame
	
	assert(fire.dusk)
	player.position = Vector3(9,0.02,2)
	for i in 10:
		await physics_frame
	var shift := InputEventKey.new()
	shift.physical_keycode = KEY_SHIFT
	shift.keycode = KEY_SHIFT
	shift.pressed = true
	shift.shift_pressed = true
	Input.parse_input_event(shift)
	Input.action_press("east")
	await physics_frame
	await physics_frame
	assert(is_equal_approx(player.velocity.x,10.5))
	shift.pressed = false
	shift.shift_pressed = false
	Input.parse_input_event(shift)
	await physics_frame
	await physics_frame
	assert(is_equal_approx(player.velocity.x,5.2))
	Input.action_release("east")
	var space := InputEventKey.new()
	space.physical_keycode = KEY_SPACE
	space.keycode = KEY_SPACE
	space.pressed = true
	Input.parse_input_event(space)
	for i in 20:
		await physics_frame
	assert(player.position.y > 1.0 and not player.is_on_floor())
	space.pressed = false
	Input.parse_input_event(space)
	await physics_frame
	space.pressed = true
	Input.parse_input_event(space)
	for i in 36:
		await physics_frame
	assert(player.is_on_floor())
	space.pressed = false
	Input.parse_input_event(space)
	await physics_frame
	player.position = Vector3(0,0.01,3)
	for i in 5:
		await physics_frame
	Input.action_press("east")
	Input.action_press("run")
	Input.action_press("jump")
	for i in 22:
		await physics_frame
	assert(player.position.y > 1.0 and player.position.x > 2.7)
	for i in 34:
		await physics_frame
	assert(player.position.x > 6. and player.is_on_floor())
	Input.action_release("east")
	Input.action_release("run")
	Input.action_release("jump")
	player.position = Vector3(0,0.01,3)
	for i in 6:
		await physics_frame
	Input.action_press("east")
	Input.action_press("jump")
	for i in 65:
		await physics_frame
	Input.action_release("east")
	Input.action_release("jump")
	assert(player.swimming)
	Input.action_press("west")
	for i in 128:
		await physics_frame
	Input.action_release("west")
	assert(player.is_on_floor() and not player.swimming and not player.climbing)
	# Approach the bridge from the water. The deck is too low to pass under.
	player.position = Vector3(3.85,-1.37,3.6)
	player.swimming = true
	player.velocity = Vector3.ZERO
	Input.action_press("north")
	for i in 65:
		await physics_frame
	Input.action_release("north")
	assert(player.swimming and player.position.z > 1.25)
	Input.action_press("south")
	Input.action_press("run")
	for i in 175:
		await physics_frame
	Input.action_release("south")
	Input.action_release("run")
	assert(player.swimming and player.position.z < 10.6 and player.position.z > 9.)
	Input.action_press("north")
	for i in 140:
		await physics_frame
	Input.action_release("north")
	Input.action_press("east")
	for i in 132:
		await physics_frame
	Input.action_release("east")
	assert(player.is_on_floor() and player.position.x>6.)
	# Reverse a sit in midair and return to the original footprint.
	var seat = fire.logs[0]
	player.position = Vector3(-5.33,.01,4.06)
	for i in 10:
		await physics_frame
	player.sit(seat,fire.global_position)
	for i in 14:
		await physics_frame
	var partial: Vector3 = player.get_node("Model").position
	assert(partial.y>.26 and partial.y<.54 and player.seat_phase<.6)
	player.stand()
	await physics_frame
	assert(player.get_node("Model").position.distance_to(partial)<.19)
	for i in 30:
		await physics_frame
	assert(not player.seated and player.get_node("Model").position.is_zero_approx())
	assert(seat.get_node("AffordanceComponent").users.is_empty())
	print("PASS island smoke")
	quit()

























