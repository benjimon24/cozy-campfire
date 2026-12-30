extends SceneTree
## Every village object must spawn from the menu and survive editing and saves.
const Layout=preload("res://riverbend/district.gd")
var world
var ui
var problems:=[]

func _initialize():
	run.call_deferred()

func check(ok:bool,message:String):
	if not ok:problems.append(message)

func frames(n:=3):
	for i in n:await physics_frame

func starters(kind:String)->Array:
	return world.get_node("Objects").get_children().filter(func(o):return o.get_meta("kind")==kind and o.has_meta("starter") and not o.is_queued_for_deletion())

func run():
	if DisplayServer.get_name()=="headless":root.size=Vector2i(1280,720)
	world=preload("res://riverbend/riverbend.tscn").instantiate()
	root.add_child(world)
	root.set_disable_input(true)
	world.get_node("Panda").set_physics_process(false)
	ui=world.get_node("Builder")
	await frames(12)
	var items:Dictionary=world.VILLAGE.ITEMS
	ui.toggle()
	for id in items:
		check(ui.tiles.has(id),id+" is missing from the spawn menu")
		for word in items[id].words.slice(1):
			check(world.BOOK.parse(word).get("key","")==id,"Typing %s does not find %s"%[word,id])
	# Clear the village to make room, then undo every deletion.
	var before:={}
	for o in world.get_node("Objects").get_children():
		if o.has_meta("starter") and items.has(o.get_meta("kind")):
			var spot:Vector3=o.position
			check(world.allowed(spot,o.get_meta("kind"),0.,{},o),"%s does not fit where it starts"%o.get_meta("kind"))
			before[o.get_meta("starter")]=o.transform
	check(before.size()==17,"Riverbend starts with %d village objects"%before.size())
	for kind in ["bakery","tailor","fountain","townhall","pip_home","mailbox"]:
		var item=starters(kind)[0]
		var from:Transform3D=item.transform
		var step:=Vector3(0,0,-.3) if kind=="townhall" else Vector3(.5,0,0) # A bench stands beside the hall.
		check(world.move_prop(item,item.position+step,0.),"Cannot nudge "+kind)
		check(item.position.is_equal_approx(from.origin+step),kind+" did not move")
		await frames()
		world.undo()
		check(item.transform.is_equal_approx(from),"Undo left %s in the wrong place"%kind)
		await frames()
	for id in before:
		for o in world.get_node("Objects").get_children():
			if o.get_meta("starter","")==id:check(world.remove_prop(o),"Cannot delete "+id)
	await frames()
	check(get_nodes_in_group("vistas").is_empty(),"A deleted hall still lifts the camera")
	# Each one goes down from the menu at every quarter turn and blocks its own spot.
	var at:=Vector3(118.,0,1.5)
	for id in items:
		ui.select(id)
		check(ui.key==id and ui.tiles[id].visible,"Menu does not open the shelf with "+id)
		for turn in 4:
			var yaw:=turn*PI*.5
			var ok:bool=world.try_place(at,id,yaw)
			check(ok,"Cannot place %s at %d degrees"%[id,turn*90])
			await frames()
			if not ok:continue
			check(not world.allowed(at,id,yaw),id+" allows a second copy inside it")
			world.undo()
			await frames()
	# A copy, a move and a turn survive a save.
	check(world.try_place(at,"rabbit_home",PI*.5),"Cannot place the leaf cottage")
	await frames()
	var home=world.placed[0]
	check(world.move_prop(home,at+Vector3(1,0,0),PI),"Cannot move the copy")
	await frames()
	var save=preload("res://town_save.gd").new()
	save.directory="user://village-props/"+str(Time.get_ticks_usec())
	var slot:String=save.save(world)
	check(world.remove_prop(home),"Cannot delete the copy")
	check(save.restore(world,slot),"Save did not load")
	await frames()
	check(world.placed.size()==1 and world.placed[0].get_meta("kind")=="rabbit_home" and world.placed[0].position.is_equal_approx(at+Vector3(1,0,0)),"The copy moved during a reload")
	check(starters("bakery").is_empty(),"A deleted bakery came back after a reload")
	# Saves from before this change have no village records and must keep the village.
	var old:Dictionary=save.read(slot)
	old.erase("village")
	for id in old.starter_layout.keys():
		if id.begins_with("village_"):old.starter_layout.erase(id)
	check(old.starter_layout.has("bench@100.800,-8.000"),"The hall bench lost the id older saves use")
	old.placed_objects=[]
	var file:=FileAccess.open(save.directory.path_join("island_old.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	check(save.restore(world,"island_old.json"),"Old save did not load")
	await frames()
	for id in before:
		var found:Array=world.get_node("Objects").get_children().filter(func(o):return o.get_meta("starter","")==id)
		check(found.size()==1 and found[0].transform.is_equal_approx(before[id]),"Old save lost "+id)
	for name in save.files():DirAccess.remove_absolute(save.directory.path_join(name))
	DirAccess.remove_absolute(save.directory)
	# Pictures of the menu shelves.
	if DisplayServer.get_name()!="headless":
		var dir=ProjectSettings.globalize_path("res://../references/gameplay/riverbend-art/")
		for row in [[1,"MenuBuildings","bakery"],[2,"MenuVillage","mailbox"]]:
			ui.center=Vector3(119.,0,-3.)
			ui.zoom_goal=19.
			ui.set_group(row[0])
			ui.select(row[2])
			ui.pointer_override=Vector2(820,470)
			await frames(60)
			for i in 3:RenderingServer.force_draw(false)
			root.get_texture().get_image().save_png(dir+row[1]+".png")
	for line in problems:print("PROBLEM ",line)
	if problems.is_empty():print("PASS village props")
	else:push_error("Village props failed")
	quit(int(not problems.is_empty()))
