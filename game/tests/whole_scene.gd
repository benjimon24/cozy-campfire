extends SceneTree
## Whole-scene check for terrain art pass 5. Headless runs the route, brush
## budget, save and undo checks. With a renderer it also captures the same
## site from three heights in four conditions and prints frame costs.
const SITE:=Vector3(55.4,0.,4.7)
const LOOKS:=[["Day",0,0,1],["Dawn",3,0,1],["Rain",0,2,1],["Winter",0,4,3]]
var world
var works
var builder
var player
var camera
var pip

func _initialize():
	run.call_deferred()

func frames(n):
	for i in n:await physics_frame

func rendered()->bool:
	return DisplayServer.get_name()!="headless"

func photo(id):
	# Draw explicitly. A covered window otherwise never finishes a frame.
	for i in 3:RenderingServer.force_draw(false)
	var dir=ProjectSettings.globalize_path("res://../references/gameplay/whole-scene/")
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_texture().get_image().save_png(dir+id+".png")

func look(kind:String):
	if (kind=="Editor")!=builder.opened:builder.toggle()
	if kind=="Editor":
		builder.set_page(1)
		builder.center=Vector3(53.,0,-1.)
		builder.zoom_goal=15.
		builder.distance=15.
		builder.pointer_override=Vector2(5,5)
		return
	camera.orbit.pitch=.095 if kind=="Rabbit" else camera.orbit.rest.y
	camera.orbit.distance=.6 if kind=="Rabbit" else 1.

func middle(values:Array,share:=.5)->float:
	values.sort()
	return values[mini(values.size()-1,int(values.size()*share))]

func cost(label:String):
	if not rendered():return
	var view:=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view,true)
	for i in 20:
		await process_frame
		RenderingServer.force_draw(false)
	var gpu:=[]
	var cpu:=[]
	for i in 60:
		await process_frame
		RenderingServer.force_draw(false)
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(view))
	print("COST %s | gpu %.2f ms | render cpu %.2f ms | draws %d | triangles %d | video %.0f MB"%[label,middle(gpu),middle(cpu),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1e6])

# Steer with real input. Stop early when the goal is reached.
func walk(goal:Vector3,limit:=240)->bool:
	for i in limit:
		var to:Vector3=(goal-player.position).slide(Vector3.UP)
		for key in ["north","south","east","west"]:Input.action_release(key)
		if to.length()<.16:return true
		var d:=to.normalized()
		if d.x>0.:Input.action_press("east",d.x)
		else:Input.action_press("west",-d.x)
		if d.z>0.:Input.action_press("south",d.z)
		else:Input.action_press("north",-d.z)
		await physics_frame
	for key in ["north","south","east","west"]:Input.action_release(key)
	return false

func layout()->Dictionary:
	var tiers:={}
	for x in range(48,59):
		for z in range(-5,0):
			if x<51 and z< -4 or x==48 and z< -3:continue
			tiers[Vector2i(x,z)]=1
	for k in [Vector2i(48,-3),Vector2i(49,-3),Vector2i(50,-3),Vector2i(49,-4),Vector2i(50,-4),Vector2i(55,-5),Vector2i(56,-5)]:tiers[k]=2
	for k in [Vector2i(57,-5),Vector2i(58,-5)]:tiers[k]=3
	return tiers

# One cell per input step, as a drag would send them.
func brush()->void:
	var tiers:=layout()
	var steps:=[]
	var visuals:=[]
	works.set_process(false)
	for tier in [1,2,3]:
		for k in tiers:
			if tiers[k]<tier:continue
			assert(works.change(k,tier),works.reason)
			var t:=Time.get_ticks_usec()
			works.flush(true,true)
			steps.append((Time.get_ticks_usec()-t)/1000.)
			assert(is_equal_approx(works.height(works.center(k)),tier*works.RISE))
			while not works.dirty.is_empty() or not works.changed_margins.is_empty():
				t=Time.get_ticks_usec()
				works.settle(works.BUDGET_MS)
				visuals.append((Time.get_ticks_usec()-t)/1000.)
			await physics_frame
	works.set_process(true)
	print("BRUSH %d steps | input p95 %.2f ms | visuals per frame median %.2f p95 %.2f ms"%[steps.size(),middle(steps,.95),middle(visuals),middle(visuals,.95)])
	# Generous limits catch a return to whole-chunk rebuilds on slow machines.
	assert(middle(steps,.95)<12. and middle(visuals,.95)<40.)

func check_path(goal:Vector3)->bool:
	if pip.path.is_empty() or (pip.path[-1]-goal).slide(Vector3.UP).length()>.35:return false
	for i in range(1,pip.path.size()):
		if absf(pip.path[i].y-pip.path[i-1].y)>.25:return false
	return true

func send_pip(goal:Vector3)->bool:
	pip.beach_trip=true
	pip.interest=null
	pip.message.text=""
	pip.pause=0.
	pip.patience=0.
	pip.destination=goal
	pip.refresh_route()
	if not check_path(goal):return false
	for i in 1500:
		await physics_frame
		if (pip.position-goal).slide(Vector3.UP).length()<.35:return absf(pip.position.y-goal.y)<.12
	return false

func run():
	world=preload("res://island.tscn").instantiate()
	root.add_child(world)
	works=world.get_node("River").works
	builder=world.get_node("Builder")
	player=world.get_node("Player")
	camera=world.get_node("Camera")
	pip=world.get_node("Panda")
	var settings=world.get_node("WorldSettings")
	settings.choose("time",0)
	settings.choose("weather",0)
	settings.toggle_button.hide()
	world.get_node("Controls").hide()
	if rendered():DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	player.position=SITE+Vector3.UP*.05
	pip.position=Vector3(58,.05,4.5)
	pip.pause=9999.
	# Two palms screen the stairs from the follow camera. Clear the view.
	for prop in world.get_node("Objects").get_children():
		if String(prop.name).begins_with("Palm") and prop.position.distance_to(SITE)<5.:world.remove_prop(prop,false)
	await frames(40)
	for kind in ["Rabbit","Play","Editor"]:
		look(kind)
		await cost("before "+kind)
	look("Play")
	await frames(4)
	var untouched:Dictionary=works.snapshot()
	await brush()
	assert(works.connect_hill(Vector2i(53,2),0,true),works.reason)
	assert(works.connect_hill(Vector2i(57,2),0,false),works.reason)
	assert(works.connect_hill(Vector2i(53,-3),3,true),works.reason)
	for x in range(50,57):
		var id:String=works.ink(Vector3(x+.25,0,4.25))
		if id!="":works.paint(id,3)
	works.flush()
	await frames(4)

	# Up two flights, back along the terrace and down the grass ramp.
	for step in [[Vector3(54,0,3.4),0.],[Vector3(54,0,-1.5),1.5],[Vector3(54.6,0,-3),1.5],[Vector3(50.1,0,-3),3.],[Vector3(54.6,0,-3),1.5],[Vector3(58,0,-1.4),1.5],[Vector3(58,0,3.4),0.]]:
		assert(await walk(step[0]),"Rabbit stopped at %s before %s"%[player.position,step[0]])
		await frames(6)
		assert(absf(player.position.y-step[1])<.12,"Height %s at %s"%[player.position.y,step[0]])
	player.position=Vector3(48,.05,3.5)
	pip.position=Vector3(56,.05,4.3)
	await frames(3)
	assert(await send_pip(Vector3(55.6,1.5,-1.7)),"Pip did not climb, at %s"%pip.position)
	assert(await send_pip(Vector3(56,0,4.3)),"Pip did not return, at %s"%pip.position)
	pip.pause=9999.
	pip.beach_trip=false

	# Saved terrain, then the same terrain after it has been cleared.
	var built:Dictionary=works.snapshot()
	var save=preload("res://town_save.gd").new()
	save.directory="user://whole-scene/"+str(Time.get_ticks_usec())
	var slot:String=save.save(world)
	works.restore(works.decode(untouched))
	assert(works.levels.is_empty() and works.links.is_empty())
	assert(save.restore(world,slot))
	assert(works.snapshot()==built)
	pip.pause=9999.

	# One stroke, one undo. The queue must settle without another edit.
	builder.toggle()
	builder.set_page(1)
	builder.land_start=works.copy_state()
	for x in range(59,61):
		if works.change(Vector2i(x,2),1):builder.visited[Vector2i(x,2)]=true
	assert(not builder.visited.is_empty())
	works.flush(true,true)
	builder.finish_stroke()
	assert(works.snapshot()!=built)
	world.undo()
	assert(works.snapshot()==built)
	await frames(60)
	assert(works.dirty.is_empty() and works.changed_margins.is_empty())
	builder.toggle()

	# A raised bank stops a swimmer. The open shore beside it still lets one out.
	var wall:=[]
	for x in range(55,58):
		if works.change(Vector2i(x,8),1):wall.append(x)
	assert(wall.size()==3,works.reason)
	works.flush()
	player.position=Vector3(56.5,-.8,10.1)
	player.swimming=true
	Input.action_press("north")
	for i in 100:
		await physics_frame
		assert(player.position.y<1.4)
	Input.action_release("north")
	assert(player.swimming,"Climbed through a raised bank at %s"%player.position)
	player.position=Vector3(60.5,-.8,10.4)
	Input.action_press("north")
	for i in 160:
		await physics_frame
		if not player.swimming and not player.climbing:break
	Input.action_release("north")
	assert(not player.swimming and player.is_on_floor() or player.position.y>-.05,"No exit beside it at %s"%player.position)
	for x in wall:assert(works.change(Vector2i(x,8),0))
	works.flush()

	if rendered():
		player.swimming=false
		player.velocity=Vector3.ZERO
		player.position=SITE+Vector3.UP*.05
		player.face(Vector3.FORWARD)
		pip.position=Vector3(56.8,.05,4.5)
		pip.hello=0.
		for row in LOOKS:
			settings.choose("time",row[1])
			settings.choose("weather",row[2])
			settings.choose("season",row[3])
			look("Play")
			await frames(150)
			for kind in ["Rabbit","Play","Editor"]:
				look(kind)
				await frames(30)
				photo(row[0]+kind)
				if row[0] in ["Day","Rain"]:await cost("after "+row[0]+" "+kind)
	print("PASS whole scene")
	quit()
