extends SceneTree

var ui
var cam
var world
func _initialize() -> void:
	run.call_deferred()

func wait_frames(n:=3) -> void:
	for i in n:await physics_frame

func point(p: Vector3) -> Vector2:
	return cam.unproject_position(p)

func mouse(at: Vector2, down: bool, button:=MOUSE_BUTTON_LEFT) -> void:
	var event := InputEventMouseButton.new()
	event.position=at
	event.button_index=button
	event.pressed=down
	ui.pointer_override=at
	root.push_input(event,true)

func keypress(code: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=true
	root.push_input(e,true)
	e=e.duplicate()
	e.pressed=false
	root.push_input(e,true)

func shot(name: String) -> void:
	if DisplayServer.get_name()=="headless":return
	await wait_frames()
	await RenderingServer.frame_post_draw
	var directory := ProjectSettings.globalize_path("res://../references/gameplay/edit-props/")
	DirAccess.make_dir_recursive_absolute(directory)
	root.get_texture().get_image().save_png(directory+name+".png")

func run() -> void:
	if DisplayServer.get_name()=="headless":root.size=Vector2i(1280,720)
	world=preload("res://island.tscn").instantiate()
	root.add_child(world)
	cam=world.get_node("Camera")
	ui=world.get_node("Builder")
	var settings=world.get_node("WorldSettings")
	await wait_frames(12)
	assert(get_nodes_in_group("villagers").size()==1 and not world.has_node("Rowan"))
	assert(not world.get_node("Controls").visible)
	settings.toggle()
	settings.show_controls()
	await shot("Controls")
	settings.toggle()
	ui.toggle()
	await wait_frames(10)
	ui.edit_mode()
	var west=world.get_node("Objects/CampLogWest")
	var initial: Vector3=west.position
	var press:=point(initial+Vector3.UP*.28)
	var target:=point(ui.ground(press)+Vector3(-3.,0,5.5)-initial)
	mouse(press,true)
	ui.pointer_override=Vector2.INF
	mouse(target,false)
	ui.pointer_override=Vector2.INF
	await wait_frames()
	assert(ui.selected==west)
	assert(west.position.is_equal_approx(Vector3(-3.,0,5.5)))
	await shot("MovedLog")
	world.undo()
	await wait_frames()
	assert(west.position.is_equal_approx(initial))
	ui.center=Vector3(-6,0,2.7)
	await wait_frames()
	for id in ["Firepit","CampLamp","Firewood","CampLogEast"]:
		var item=world.get_node("Objects/"+id)
		var at:=point(item.position+Vector3.UP*.3)
		mouse(at,true)
		mouse(at,false)
		ui.pointer_override=Vector2.INF
		await wait_frames()
		assert(ui.selected==item,id)
		if id=="Firepit":await shot("CampEdit")
	ui.delete_selected()
	await wait_frames()
	assert(world.get_node("Campfire").logs.size()==1)
	world.undo()
	await wait_frames()
	assert(world.get_node("Campfire").logs.size()==2)
	ui.show_crowns(true)
	ui.center=Vector3(12.,0,1.)
	await wait_frames(10)
	var p := Vector3(15.,0,4.)
	assert(world.try_place(p,"log"))
	await wait_frames()
	var log_seat=world.placed[0]
	var grab := point(p+Vector3.UP*.28)
	mouse(grab,true)
	await wait_frames()
	assert(ui.selected==log_seat)
	var dest := Vector3(12.,0,1.5)
	var to := point(ui.ground(grab)+dest-p)
	ui.pointer_override=to
	await wait_frames()
	assert(ui.dragging and not log_seat.visible)
	await shot("Dragging")
	mouse(to,false)
	await wait_frames()
	assert(log_seat.visible and log_seat.position.is_equal_approx(dest))
	keypress(KEY_E)
	await wait_frames()
	assert(is_equal_approx(log_seat.rotation.y,-PI/4.))
	assert(log_seat.get_meta("focus").is_equal_approx(dest+log_seat.basis.z))
	await shot("Selected")
	keypress(KEY_Q)
	await wait_frames()
	assert(is_zero_approx(log_seat.rotation.y))
	mouse(point(dest+Vector3.UP*.28),true)
	mouse(point(Vector3(14.3,0,2.25)),false)
	await wait_frames()
	assert(log_seat.visible and log_seat.position.is_equal_approx(dest))
	var seats=log_seat.get_node("AffordanceComponent")
	assert(seats.claim(&"pip"))
	ui.delete_selected()
	assert(world.placed.size()==1)
	seats.release(&"pip")
	mouse(point(dest+Vector3.UP*.28),true)
	mouse(point(dest+Vector3.UP*.28),false)
	await wait_frames()
	assert(ui.selected==log_seat)
	keypress(KEY_DELETE)
	await wait_frames()
	assert(world.placed.is_empty())
	world.undo()
	await wait_frames()
	assert(world.placed.size()==1 and world.placed[0].position.is_equal_approx(dest))
	world.undo()
	await wait_frames()
	assert(is_equal_approx(world.placed[0].rotation.y,-PI/4.))
	world.undo()
	await wait_frames()
	world.undo()
	await wait_frames()
	assert(world.placed[0].position.is_equal_approx(p))
	var lamp
	var crate
	for obj in world.get_node("Objects").get_children():
		if obj.get_meta("kind")=="lantern" and obj.position.x>15. and obj.position.x<17.:lamp=obj
		if obj.get_meta("kind")=="crate" and obj.position.x<20.:crate=obj
	lamp.get_meta("effect").visible=false
	var id=lamp.get_meta("starter")
	var removed=crate.get_meta("starter")
	assert(world.move_prop(lamp,Vector3(13.,0,-1.5),.3))
	assert(world.remove_prop(crate))
	var snapshots=preload("res://town_save.gd").new()
	snapshots.directory="user://editing_tests/"+str(Time.get_ticks_usec())
	var file=snapshots.save(world)
	assert(file!="")
	world.undo()
	await wait_frames()
	assert(world.get_node("Objects").get_children().any(func(obj):return obj.get_meta("starter","")==removed))
	assert(snapshots.restore(world,file))
	await wait_frames()
	var found:=false
	for prop in world.get_node("Objects").get_children():
		assert(prop.get_meta("starter","")!=removed)
		if prop.get_meta("starter","")==id:
			found=true
			assert(prop.position.is_equal_approx(Vector3(13.,0,-1.5)) and not prop.get_meta("effect").visible)
	assert(found and world.placed.size()==1)
	for name in snapshots.files():DirAccess.remove_absolute(snapshots.directory.path_join(name))
	DirAccess.remove_absolute(snapshots.directory)
	ui.show_crowns(false)
	ui.center=Vector3(-6.,0,0)
	ui.edit_mode()
	var tree=world.get_node("Objects/Tree03/Visual/LeafBlades Tree03")
	for i in 6:
		mouse(Vector2(820,420),true,MOUSE_BUTTON_WHEEL_UP)
		await wait_frames(3)
		assert(is_zero_approx(tree.transparency))
	assert(ui.distance<13.)
	await shot("Trees")
	ui.toggle_crowns()
	assert(not tree.visible)
	ui.toggle_crowns()
	assert(tree.visible)
	ui.center=Vector3(-10.4,0,2.8)
	await wait_frames(20)
	var trunk=world.get_node("Objects/Tree03")
	var crown=point(trunk.position+Vector3.UP*3.3)
	assert(ui.pick(crown)==trunk)
	var start: Vector3=trunk.position
	mouse(crown,true)
	mouse(crown,false)
	await wait_frames()
	assert(ui.selected==trunk)
	ui.clone_selected()
	assert(ui.key=="cherry" and not ui.edit_only)
	ui.edit_mode()
	assert(world.move_prop(trunk,Vector3(12,0,1.5),0.))
	await wait_frames()
	world.undo()
	await wait_frames()
	assert(trunk.position.is_equal_approx(start))
	ui.toggle()
	print("PASS edit props, Q/E, blocked drops, seat lock, undo, starter snapshot, tree zoom, two characters")
	quit()

