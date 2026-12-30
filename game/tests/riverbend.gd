extends SceneTree
## Layout checks for the Riverbend prototype. Render to capture the four views.
const Layout=preload("res://riverbend/district.gd")
const LOOP:=[Vector3(79,1.0785,0),Vector3(81,1.25,0),Vector3(90,0,0),Vector3(101,0,-3),Vector3(112,0,0),Vector3(119,0,0),Vector3(112,0,-1),Vector3(112,1.5,-14.5),Vector3(112,1.5,-19),Vector3(104,1.5,-19),Vector3(89,1.5,-19),Vector3(89,1.5,-13),Vector3(89,0,-7),Vector3(89,0,0)]
# Cart and two passing walkers need 2.6 m. The stairs are for walkers only.
const CART:=[Vector3(79,0,0),Vector3(90,0,0),Vector3(101,0,-3),Vector3(112,0,0),Vector3(119,0,0),Vector3(127,0,0)]
const CART_UP:=[Vector3(112,0,0),Vector3(112,1.5,-14.5),Vector3(112,1.5,-19),Vector3(89,1.5,-19)]
var world
var works
var player
var pip
var camera
var problems:=[]

func _initialize():
	run.call_deferred()

func check(ok:bool,message:String):
	if not ok:problems.append(message)

func prop(kind:String):
	for obj in world.get_node("Objects").get_children():
		if obj.get_meta("kind")==kind:return obj

func frames(n):
	for i in n:await physics_frame

func walk(goal:Vector3,limit:=420)->bool:
	for i in limit:
		var to:Vector3=(goal-player.position).slide(Vector3.UP)
		for key in ["north","south","east","west"]:Input.action_release(key)
		if to.length()<.16:return absf(player.position.y-goal.y)<.12
		var d:=to.normalized()
		Input.action_press("east" if d.x>0. else "west",absf(d.x))
		Input.action_press("south" if d.z>0. else "north",absf(d.z))
		await physics_frame
	for key in ["north","south","east","west"]:Input.action_release(key)
	return false

func route(from:Vector3,goal:Vector3)->bool:
	pip.position=from
	pip.destination=goal
	pip.beach_trip=false
	pip.refresh_route()
	if pip.path.is_empty() or (pip.path[-1]-goal).slide(Vector3.UP).length()>.4:return false
	for i in range(1,pip.path.size()):
		if absf(pip.path[i].y-pip.path[i-1].y)>.3:return false
	return true

# Widest box that clears solid objects along a street, in 0.2 m steps.
func clear_width(points:Array)->float:
	var space=world.get_world_3d().direct_space_state
	var least:=6.
	for i in points.size()-1:
		var a:Vector3=points[i]
		var b:Vector3=points[i+1]
		var along:=(b-a).slide(Vector3.UP).normalized()
		var side:=along.cross(Vector3.UP)
		for step in ceili(a.distance_to(b)*2.):
			var p:Vector3=a.lerp(b,step/ceilf(a.distance_to(b)*2.))
			p.y=works.height(p)
			var width:=0.
			for reach in 2:
				var s:=side*(1. if reach else -1.)
				var free:=0.
				while free<3.:
					var q:Vector3=p+s*(free+.1)
					var hit:=PhysicsRayQueryParameters3D.create(Vector3(q.x,p.y+.55,q.z),Vector3(q.x,p.y+.75,q.z))
					hit.hit_from_inside=true
					hit.exclude=[player.get_rid(),pip.get_rid()]
					if not space.intersect_ray(hit).is_empty() or absf(works.height(q)-p.y)>.4:break
					free+=.1
				width+=free
			least=minf(least,width)
	return least

func photo(id):
	for i in 3:RenderingServer.force_draw(false)
	var dir=ProjectSettings.globalize_path("res://../references/gameplay/riverbend/")
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_texture().get_image().save_png(dir+id+".png")

func run():
	# Steps press actions themselves. A real key must not make Rabbit jump.
	for action in InputMap.get_actions():InputMap.action_erase_events(action)
	var began:=Time.get_ticks_msec()
	world=preload("res://riverbend/riverbend.tscn").instantiate()
	if DisplayServer.get_name()=="headless":root.size=Vector2i(1152,648)
	root.add_child(world)
	# People move. These checks measure the ground and the pieces on it.
	for person in preload("res://riverbend/townsfolk.gd").PEOPLE:world.get_node(person.name).free()
	print("LOAD ",Time.get_ticks_msec()-began," ms")
	works=world.get_node("River").works
	player=world.get_node("Player")
	pip=world.get_node("Panda")
	camera=world.get_node("Camera")
	var settings=world.get_node("WorldSettings")
	settings.choose("time",0)
	settings.choose("weather",0)
	settings.toggle_button.hide()
	world.get_node("Controls").hide()
	pip.set_physics_process(false)
	await frames(8)
	check(not works.decode(works.snapshot()).is_empty(),"Terrain layout is not a valid save")

	# Waypoints on the bridge sit on its arched deck.
	for i in LOOP.size():if LOOP[i].x<86.:check(absf(works.height(LOOP[i])-LOOP[i].y)<.02,"The bridge waypoint is off the deck")
	for points in [LOOP]:
		player.position=Vector3(74.6,.05,0)
		await frames(4)
		for goal in points:
			if not await walk(goal):
				check(false,"Rabbit stuck at %s before %s"%[player.position,goal])
				player.position=goal+Vector3.UP*.05
				await frames(4)
	for key in ["north","south","east","west"]:Input.action_release(key)
	player.position=Vector3(74.6,.05,0)
	await frames(4)

	# The arch leaves room to swim from one side to the other.
	player.position=Vector3(81.5,-1.3,4.2)
	await frames(20)
	Input.action_press("north")
	for i in 420:
		await physics_frame
		if player.position.z< -3.5:break
	Input.action_release("north")
	check(player.position.z< -3.4 and player.position.y<0.,"Rabbit cannot swim under the bridge, stopped at %s"%player.position)
	player.swimming=false
	player.position=Vector3(74.6,.05,0)
	await frames(4)

	var street:=clear_width(CART)
	var hill:=clear_width(CART_UP)
	print("WIDTH streets %.1f m, ramps and lane %.1f m"%[street,hill])
	check(street>=2.6 and hill>=2.6,"Cart route is too narrow")

	var gate:=Vector3(88.5,0,0)
	var doors:=0
	for row in Layout.BUILDINGS:
		var step:Vector3=row[1]+row[3]+Vector3(0,0,.7)
		if route(gate,step):doors+=1
		else:check(false,"No route to %s, path ends %s"%[row[0],pip.path[-1] if pip.path.size() else null])
	check(route(gate,Layout.SIDE_DOOR+Vector3(.8,0,0)),"No route to the bakery side door")
	for row in Layout.STALLS:check(route(gate,row[1]+Vector3(0,0,1.3)),"No route to "+row[0])
	check(route(gate,Layout.BOARD+Vector3(0,0,1.4)),"No route to the notice board")
	# The hall steps must carry Rabbit to the door and back to the square.
	var foot:Vector3=Layout.BUILDINGS[0][1]+Vector3(0,.05,6.)
	player.position=foot
	await frames(4)
	check(await walk(foot+Vector3(0,.67,-2.4)),"Rabbit cannot climb the hall steps, stuck at %s"%player.position)
	check(await walk(foot),"Rabbit cannot leave the hall steps, stuck at %s"%player.position)
	# Up the steps onto Pip's porch, to his door, and down again.
	var porch:Vector3=Layout.BUILDINGS[5][1]+Vector3(.72,.05,4.6)
	player.position=porch
	await frames(4)
	check(await walk(porch+Vector3(0,.25,-2.5)),"Rabbit cannot reach the porch door, stuck at %s"%player.position)
	check(await walk(porch),"Rabbit cannot leave the porch, stuck at %s"%player.position)
	for key in ["north","south","east","west"]:Input.action_release(key)
	# The rock wall is dressing. Rabbit must still climb out onto the lawn.
	for row in [[Vector3(108.,-1.2,13.6),"north"],[Vector3(82.8,-1.2,-6.),"east"]]:
		player.position=row[0]
		player.velocity=Vector3.ZERO
		await frames(10)
		Input.action_press(row[1])
		await frames(240)
		Input.action_release(row[1])
		check(not player.swimming and absf(player.position.y)<.1,"Rabbit cannot climb out from %s, at %s"%[row[0],player.position])
	print("DOORS ",doors," of ",Layout.BUILDINGS.size())

	var space=world.get_world_3d().direct_space_state
	var open:=PhysicsShapeQueryParameters3D.new()
	var drum:=CylinderShape3D.new()
	drum.radius=Layout.FESTIVAL_RADIUS
	drum.height=1.5
	open.shape=drum
	open.transform.origin=Layout.FESTIVAL+Vector3.UP*.9
	open.exclude=[pip.get_rid()]
	check(space.intersect_shape(open).is_empty(),"Festival space is blocked")

	# Bend the clock like the shaders do, then ask whether it is on screen.
	for spot in [Vector3(85.6,.05,0),Vector3(98.6,.05,2.4)]:
		player.position=spot
		await frames(30)
		var bend:=maxf(player.position.z-Layout.CLOCK.z-2.,0.)
		var arc:=minf(bend,21.)
		var level:=1.-smoothstep(.48,1.12,camera.orbit.pitch)
		var clock:Vector3=Layout.CLOCK-Vector3.UP*arc*(2.*bend-arc)*.026*level
		var view:Vector2=camera.unproject_position(clock)
		var screen:Vector2=root.get_visible_rect().size
		check(Rect2(Vector2.ZERO,screen).grow(-12.).has_point(view),"Clock is off screen from %s, at %s of %s"%[spot,view,screen])

	# The hall stands between the lens and the lane behind it.
	var hall=world.VILLAGE.seen(prop("townhall"))[0]
	for x in [89.,93.,97.,101.]:
		for pitch in [.285,.7]:
			player.position=Vector3(x,1.55,-19)
			camera.orbit.pitch=pitch
			await frames(60)
			check(hall.transparency>.9,"Town hall hides the lane at %s, pitch %s"%[x,pitch])
	camera.orbit.pitch=.285
	player.position=Vector3(98.6,.05,-3.2)
	await frames(60)
	check(hall.transparency==0.,"Town hall fades from the square")

	# Every painted cell of the square carries stone, and erasing lifts it.
	var plaza=works.plaza
	var stones:=0
	for key in plaza.stones:stones+=plaza.stones[key].size()
	check(stones>400 and stones<1400,"Square has %s stones"%stones)
	for key in plaza.stones:
		var painted:=false
		for i in 4:painted=painted or works.sector(int(works.finishes.get(key,0)),i)==4
		check(painted,"Paver without paint at %s"%key)
	var spot:=Vector2i(200,-8)
	var kept:int=works.finishes[spot]
	var before_faces:int=works.turf.pieces[Vector2i(100,-4)][Mesh.ARRAY_VERTEX].size()
	works.finishes.erase(spot)
	works.mark(Vector2i(100,-4))
	works.flush()
	var after=works.turf.pieces.get(Vector2i(100,-4))
	check(after==null or after[Mesh.ARRAY_VERTEX].size()<before_faces,"Erased paving left its stones")
	works.finishes[spot]=kept
	works.mark(Vector2i(100,-4))
	works.flush()

	# The village must stay a loop when either hill route is removed.
	var lane:=Vector3(100,1.5,-19)
	var full:Dictionary=works.snapshot()
	world.get_node("Builder").toggle()
	var before:Dictionary=works.copy_state()
	check(works.remove_link(Vector2i(88,-9)),"West stairs: "+works.reason)
	works.flush()
	await frames(2)
	check(route(gate,lane),"Lane is cut off without the west stairs")
	world.history.append({"op":"land","before":before,"cells":works.footprint(Vector2i(88,-9),0)})
	world.undo()
	check(works.snapshot()==full,"Undo changed the layout")
	for a in [Vector2i(110,-10),Vector2i(112,-10)]:check(works.remove_link(a),"Ramp: "+works.reason)
	works.flush()
	await frames(2)
	check(route(gate,lane),"Lane is cut off without the ramps")
	check(works.remove_link(Vector2i(88,-9)),"West stairs: "+works.reason)
	works.flush()
	await frames(2)
	check(not route(gate,lane),"Route found with every link removed")
	works.restore(works.decode(full))
	world.get_node("Builder").toggle()
	await frames(2)

	var save=preload("res://town_save.gd").new()
	save.directory="user://riverbend-test/"+str(Time.get_ticks_usec())
	player.position=Vector3(100,1.55,-19)
	await frames(4)
	var slot:String=save.save(world)
	works.restore({"levels":{},"links":{},"finishes":{}})
	check(save.restore(world,slot),"Village save did not load")
	check(works.snapshot()==full,"Reload changed the layout")
	await frames(4)
	check(absf(player.position.y-1.5)<.1,"Rabbit reloaded at %s"%player.position)

	# Pip meets Rabbit in the village under his own steam.
	pip.position=Vector3(74.,.05,0)
	pip.set_physics_process(true)
	pip.pause=.1
	pip.stroll=0
	var climbed:=false
	var came_down:=false
	for i in 7200:
		await physics_frame
		if pip.position.y>1.4:climbed=true
		if climbed and pip.position.y<.1:
			came_down=true
			break
	check(climbed and came_down,"Pip did not finish the loop, at %s"%pip.position)

	if DisplayServer.get_name()!="headless":
		player.velocity=Vector3.ZERO
		pip.set_physics_process(false)
		pip.bubble.hide()
		for row in [["Approach",Vector3(85.6,.05,.3),0,.285,1.],["ApproachHigh",Vector3(85.6,.05,.3),0,.7,1.45],["Square",Vector3(98.6,.05,2.4),0,.285,1.],["SquareHigh",Vector3(98.6,.05,2.4),0,.7,1.45],["Market",Vector3(118.6,.05,1.2),0,.285,1.],["MarketHigh",Vector3(118.6,.05,1.2),0,.7,1.45],["LaneEdge",Vector3(90,1.55,-18.6),1,.285,1.],["Lane",Vector3(100,1.55,-18.6),1,.285,1.],["LaneHigh",Vector3(100,1.55,-18.6),1,.7,1.45]]:
			player.position=row[1]
			player.face(Vector3.FORWARD)
			pip.position=row[1]+Vector3(1.5,0,-.3)
			camera.orbit.pitch=row[3]
			camera.orbit.distance=row[4]
			settings.choose("time",row[2])
			await frames(110)
			photo(row[0])
		settings.choose("time",0)
		await frames(110)
		camera.set_process(false)
		camera.attributes=null
		RenderingServer.global_shader_parameter_set("horizon",Vector4.ZERO)
		camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		camera.size=43.
		camera.position=Vector3(107,60,30)
		camera.look_at(Vector3(107,0,-8))
		await frames(3)
		photo("Overview")
	for line in problems:print("PROBLEM ",line)
	assert(problems.is_empty())
	print("PASS riverbend layout")
	quit()
