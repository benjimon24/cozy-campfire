extends SceneTree
## Every village object must spawn from the menu and survive editing and saves.
const Layout=preload("res://riverbend/district.gd")
var world
var ui
var problems:=[]

func _initialize():
	run.call_deferred()

func check(ok:bool,message:String):
	if not ok:
		problems.append(message)
		print("PROBLEM ",message)

func frames(n:=3):
	for i in n:await physics_frame

func starters(kind:String)->Array:
	return world.get_node("Objects").get_children().filter(func(o):return o.get_meta("kind")==kind and o.has_meta("starter") and not o.is_queued_for_deletion())

func run():
	if DisplayServer.get_name()=="headless":root.size=Vector2i(1280,720)
	world=preload("res://riverbend/riverbend.tscn").instantiate()
	root.add_child(world)
	# People move. These checks measure the ground and the pieces on it.
	for person in preload("res://riverbend/townsfolk.gd").PEOPLE:world.get_node(person.name).free()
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
			check(world.allowed(spot,o.get_meta("kind"),o.rotation.y,{},o),"%s does not fit where it starts at %s"%[o.get_meta("kind"),spot])
			before[o.get_meta("starter")]=o.transform
	check(before.size()==17+Layout.ROCKS.size()+Layout.STREET.size()+Layout.KITCHEN.size(),"Riverbend starts with %d village objects"%before.size())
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
	var pool:=Vector3(82.6,0,-6.)
	for id in items:
		var spot:=pool if items[id].get("afloat",false) else at
		ui.select(id)
		check(ui.key==id and ui.tiles[id].visible,"Menu does not open the shelf with "+id)
		for turn in 4:
			var yaw:=turn*PI*.5
			var ok:bool=world.try_place(spot,id,yaw)
			check(ok,"Cannot place %s at %d degrees"%[id,turn*90])
			await frames()
			if not ok:continue
			check(not world.allowed(spot,id,yaw),id+" allows a second copy inside it")
			world.undo()
			await frames()
	# Rocks may stand in water. Buildings may not, and pads stay off the lawn.
	for id in ["boulder","tall_boulder"]:
		check(world.try_place(pool,id),"Cannot place %s in water"%id)
		await frames()
		check(not world.allowed(pool,"lily_pads",0.),"Lily pads overlap "+id)
		world.undo()
		await frames()
	check(not world.allowed(pool,"bakery",0.),"A bakery floats")
	check(not world.allowed(at,"lily_pads",0.),"Lily pads grow on the lawn")
	check(not world.allowed(Vector3(81.,0,0),"boulder",0.),"A boulder fits inside the bridge")
	check(world.try_place(pool,"lily_pads",.5),"Cannot place lily pads")
	await frames()
	# A copy, a move and a turn survive a save.
	check(world.try_place(at,"rabbit_home",PI*.5),"Cannot place the leaf cottage")
	await frames()
	var home=world.placed[1]
	check(world.move_prop(home,at+Vector3(1,0,0),PI),"Cannot move the copy")
	await frames()
	var save=preload("res://town_save.gd").new()
	save.directory="user://village-props/"+str(Time.get_ticks_usec())
	var slot:String=save.save(world)
	check(world.remove_prop(home),"Cannot delete the copy")
	check(save.restore(world,slot),"Save did not load")
	await frames()
	check(world.placed.size()==2 and world.placed[0].get_meta("kind")=="lily_pads" and world.placed[0].position.is_equal_approx(pool) and world.placed[1].get_meta("kind")=="rabbit_home" and world.placed[1].position.is_equal_approx(at+Vector3(1,0,0)),"The copy moved during a reload")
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
	# A save from the version before the street pieces gains them, keeps its own
	# deletions, and keeps anything the player built where a new piece would go.
	var recent:Dictionary=save.read(slot)
	recent.village=1
	for id in recent.starter_layout.keys():
		if world.VILLAGE.ITEMS.get(world.starters[id][0],{}).get("since",1)>1:recent.starter_layout.erase(id)
	var lamp:Vector3=world.starters.village_lamp_post_5[1]
	recent.placed_objects=[{"instance_id":"mine","base_id":"bench","origin":[lamp.x,lamp.y,lamp.z],"angle":0.,"phrase":""}]
	file=FileAccess.open(save.directory.path_join("island_recent.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(recent))
	file.close()
	check(save.restore(world,"island_recent.json"),"The previous version's save did not load")
	await frames()
	var there:=func(id):return world.get_node("Objects").get_children().any(func(o):return o.get_meta("starter","")==id)
	check(there.call("village_lamp_post_4") and there.call("village_handcart_1"),"An older save did not gain the street pieces")
	check(not there.call("village_lamp_post_5"),"A new lamp landed on the player's bench")
	check(world.placed.size()==1 and world.placed[0].position.is_equal_approx(lamp),"The player's bench moved")
	check(starters("bakery").is_empty(),"An update brought back a deleted bakery")
	for name in save.files():DirAccess.remove_absolute(save.directory.path_join(name))
	DirAccess.remove_absolute(save.directory)
	# Pictures of the menu shelves.
	if DisplayServer.get_name()!="headless":
		var dir=ProjectSettings.globalize_path("res://../references/gameplay/riverbend-art/")
		for row in [[1,"MenuBuildings","bakery"],[2,"MenuVillage","mailbox"],[3,"MenuGarden","hydrangea_bed"]]:
			ui.center=Vector3(119.,0,-3.)
			ui.zoom_goal=19.
			ui.set_group(row[0])
			ui.select(row[2])
			ui.pointer_override=Vector2(820,470)
			await frames(60)
			for i in 3:RenderingServer.force_draw(false)
			root.get_texture().get_image().save_png(dir+row[1]+".png")
	if problems.is_empty():print("PASS village props")
	else:push_error("Village props failed")
	quit(int(not problems.is_empty()))
