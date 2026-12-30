extends CharacterBody3D

# Keep coastal trips on the same collision-aware grid as the commons.
var coast_step=0
var beach_trip=false
# Riverbend loop. Only used when the layout prototype is on.
var stroll:=0
var sidestep:=0.
const STROLL=[Vector3(88.5,0,0),Vector3(104.8,0,-6),Vector3(118,0,1.2),Vector3(112,1.5,-14.5),Vector3(107.4,1.5,-19.6),Vector3(89,1.5,-18.5),Vector3(89,0,-6)]
const COVE=[Vector3(47,0,0),Vector3(57,0,-6.1),Vector3(60,0,-3.6),Vector3(63,0,-7.4)]
const STOPS := [Vector3(11,0,.17),Vector3(14,0,.46),Vector3(16,0,-.54),Vector3(13,0,2.39),Vector3(10,0,1.39),Vector3(7.38,0,.18)]
const Motion = preload("res://characters/motion.gd")
const Rig = preload("res://characters/chibi_rig.gd")
var rig: Rig
var umbrella: Node3D
var villager_name := "Pip"
# Figure built on the shared rig. Empty keeps the older rigid model.
var pattern := ""
# Limits an actor to one district grid. Empty picks one from the trip.
var territory := ""
var routine := "Morning exercise"
var actor_id: StringName = &"pip"
var route := 0
var destination := STOPS[0]
var pause := 2.8
var hello := 0.
var social_stop := 0.
var clock := 0.
var stride := 0.
var patience := 0.
var message := Label3D.new()
var bubble := preload("res://speech_bubble.gd").new()
var seat: Node3D
var seat_timer := 0.
var seat_amount := 0.
var seat_target := Vector3.ZERO
var interest: Node3D
var path := PackedVector3Array()
# Set dirty when anything might have moved. Use touch for a known area.
var dirty := true
var replan := false
var nav := AStarGrid2D.new()
# One grid per district, so crossing between them does not discard a scan.
var fields := {}
var rng := RandomNumberGenerator.new()
@onready var player := $"../Player"
@onready var model := $Pip

func _ready() -> void:
	rng.seed = 328
	set_meta("kind","panda")
	add_to_group("smart_objects")
	add_to_group("villagers")
	set_meta("villager_name",villager_name)
	var shape := CapsuleShape3D.new()
	shape.height = 1.5
	shape.radius = .32
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = .75
	add_child(collision)
	message.position.y = 2.07
	message.font_size = 49
	message.pixel_size = .005
	message.outline_size = 13
	message.outline_modulate = Color("482636")
	message.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(message)
	message.hide()
	bubble.position.y = 1.86
	bubble.listener = player
	bubble.hide()
	add_child(bubble)
	if handles_pip_props():
		open_field("north")
		open_field("coast")
		if get_parent().get("riverbend"):open_field("bend")
	open_field("home" if territory=="" else territory)
	model.rotation.y = PI
	if actor_id==&"pip":pattern="pip"
	if pattern!="":
		rig=Rig.new()
		rig.install(model,pattern)
		rig.friend=player
		raise_umbrella()
		return
	for part in model.get_children():
		for index in part.mesh.get_surface_count():
			var base: StandardMaterial3D = part.mesh.surface_get_material(index)
			var code := base.resource_name.right(6)
			if code=="ff896d" or code=="ffffff":
				var accent := base.duplicate() as StandardMaterial3D
				accent.emission_enabled=true
				accent.emission=base.albedo_color
				accent.emission_energy_multiplier=.43
				part.set_surface_override_material(index,accent)
				continue
			if code in ["281821","843026"]:
				continue
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://player/felt.gdshader")
			mat.set_shader_parameter("dye",base.albedo_color)
			mat.set_shader_parameter("painted_coat",code=="fffefd")
			mat.set_shader_parameter("fur",code not in ["e99c29","438781","388681","ffc04a"])
			part.set_surface_override_material(index,mat)
	raise_umbrella()

func raise_umbrella() -> void:
	umbrella=preload("res://characters/umbrella.gd").new()
	umbrella.setup(self,rig,pattern if pattern!="" else String(actor_id))

func configure_navigation() -> void:
	nav.region = Rect2i(0,0,82,25)
	nav.cell_size = Vector2(.4,.4)
	nav.offset = Vector2(6.,-4.8)

func open_field(district: String) -> void:
	if not fields.has(district):
		nav=AStarGrid2D.new()
		configure_navigation()
		if district=="coast":
			nav.region=Rect2i(0,0,356,89)
			nav.cell_size=Vector2(.2,.2)
			nav.offset=Vector2(6.,-8.8)
		elif district=="north":
			nav.region=Rect2i(0,0,181,161)
			nav.cell_size=Vector2(.2,.2)
			nav.offset=Vector2(6.,-27.2)
		elif district=="bend":
			nav.region=Rect2i(0,0,260,164)
			nav.cell_size=Vector2(.25,.25)
			nav.offset=Vector2(70.,-28.)
		nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		nav.update()
		fields[district]={"nav":nav,"fine":district!="home","stale":rows(nav.region),"land":PackedByteArray()}
	nav=fields[district].nav

func rows(region: Rect2i) -> Array:
	var list:=[]
	for y in region.size.y:list.append(Rect2i(0,y,region.size.x,1))
	return list

# World XZ bounds of a change. Cells within reach of it are scanned again.
func touch(area: Rect2) -> void:
	replan=true
	for field in fields.values():
		var grid: AStarGrid2D=field.nav
		var near:=area.grow(.6)
		var from:=Vector2i(((near.position-grid.offset)/grid.cell_size).floor())
		var to:=Vector2i(((near.end-grid.offset)/grid.cell_size).ceil())
		var cells:=Rect2i(from,to-from+Vector2i.ONE).intersection(grid.region)
		if cells.has_area():field.stale.append(cells)

# Balls roll without telling anyone. Check where each one was and is now.
var balls := {}
func track_balls() -> void:
	var seen:={}
	for ball in get_tree().get_nodes_in_group("kickable"):
		var spot:=Vector2(ball.position.x,ball.position.z)
		var id:=ball.get_instance_id()
		seen[id]=spot
		if balls.has(id) and balls[id].distance_to(spot)<.1:continue
		if balls.has(id):touch(Rect2(balls[id],Vector2.ZERO).grow(.7))
		touch(Rect2(spot,Vector2.ZERO).grow(.7))
	for id in balls:
		if not seen.has(id):touch(Rect2(balls[id],Vector2.ZERO).grow(.7))
	balls=seen

# Prepare other districts a few rows at a time, before Pip sets out.
const WARM_MS=1.5
func warm() -> void:
	for field in fields.values():
		if not field.stale.is_empty():
			scan(field,WARM_MS)
			return

func scan(field: Dictionary, budget := INF) -> void:
	var stop:=Time.get_ticks_usec()+budget*1000.
	var river = $"../River"
	var grid: AStarGrid2D=field.nav
	var width:=grid.region.size.x
	# Shores never move. Remember 1 for open ground and 2 for everything else.
	if field.land.is_empty():field.land.resize(grid.region.get_area())
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := SphereShape3D.new()
	shape.radius = .325 if field.fine else .38
	query.shape = shape
	# The property returns a copy, so fill the list before assigning it.
	var moving: Array[RID]=[get_rid(),player.get_rid()]
	for other in get_tree().get_nodes_in_group("villagers"):
		moving.append(other.get_rid())
	query.exclude=moving
	var space := get_world_3d().direct_space_state
	var coast: bool=grid==fields.get("coast",{}).get("nav") or grid==fields.get("bend",{}).get("nav")
	var bend: bool=grid==fields.get("bend",{}).get("nav")
	while not field.stale.is_empty():
		var area: Rect2i=field.stale.pop_back()
		for y in range(area.position.y,area.end.y):
			for x in range(area.position.x,area.end.x):
				var id := Vector2i(x,y)
				var pos := grid.get_point_position(id)
				if field.land[y*width+x]==0:
					field.land[y*width+x]=1 if river.open_ground(Vector3(pos.x,0,pos.y),Vector2(.39,.39)) else 2
				if field.land[y*width+x]==2:
					grid.set_point_solid(id,true)
					continue
				var at: Vector3=river.ground(Vector3(pos.x,0,pos.y))+Vector3.UP*(.53 if coast or pos.y< -7. else .42)
				query.transform.origin = at
				grid.set_point_solid(id,not space.intersect_shape(query,1).is_empty() or not river.works.support(at,Vector2(.39,.39),0.,true) or (bend and lip(river,pos,at.y-.53)))
		if Time.get_ticks_usec()>stop:return

# The side of a ramp is a small step that nobody can walk onto.
func lip(river, pos: Vector2, high: float) -> bool:
	if high<.12:return false
	for way in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
		if absf(river.ground(Vector3(pos.x,0,pos.y)+way*.3).y-high)>.2:return true
	return false

func greet() -> void:
	# Nobody leaves supper to say hello.
	if is_instance_valid(seat) and seat_timer<900.:
		seat_timer = 0.
	hello = 2.6
	if rig:rig.play_action("wave",hello)
	pause = 2.85
	if position.x>82.:
		message.text=["The square will be here!","Race you up the hill!","I can see the clock!"][rng.randi_range(0,2)]
		return
	if position.x>41. and position.z> -10.:
		message.text=["The shells come back with the tide.","Wait for the float to dip!","Let's build a sandcastle!"][rng.randi_range(0,2)]
		return
	message.text = ["Hi! I'm Pip.","Race you to the bridge!","Picnic later?"][rng.randi_range(0,2)]

func listen(item: Node3D) -> void:
	if position.distance_to(item.position)<8.:
		message.text = "I know that tune!"
		pause = 3.
		interest = item

func choose() -> void:
	if is_instance_valid(seat):
		return
	patience = 0.
	message.text = ""
	route = (route+1)%STOPS.size()
	destination = STOPS[route]
	interest = null
	if route%2==1:
		var nearest := 6.
		for prop in get_tree().get_nodes_in_group("props"):
			var d := global_position.distance_to(prop.global_position)
			if prop.get_meta("kind") in ["flowers","campfire","picnic","log"] and d>2. and d<nearest and prop.position.x>7.:
				var approach: Vector3 = prop.position.direction_to(position)
				var candidate: Vector3 = prop.position+approach*1.46
				if candidate.x<6.9 or candidate.x>18. or absf(candidate.z)>4.:
					continue
				interest = prop
				destination = candidate
				nearest = d

	var settings = get_parent().get_node("WorldSettings")
	var hour: float = settings.hour if settings.time_auto else [13.,18.6,0.,6.][settings.time]
	routine = "Morning exercise" if hour>=6. and hour<11. else ("Meadow games" if hour>=11. and hour<17. else ("Commons campfire" if hour>=17. and hour<22. else "Evening rest"))
	beach_trip=(player.position.x>41. and player.position.x<82. and hour>=5. and hour<19.) or (hour>=10. and hour<11.5 and get_tree().get_nodes_in_group("kickable").is_empty())
	if get_parent().riverbend and (player.position.x>82. or position.x>78.):
		beach_trip=false
		interest=null
		routine="Village stroll"
		if player.position.x<=82.:destination=Vector3(73.8,0,0)
		elif position.x<72.:destination=Vector3(74.4,0,0)
		elif get_node_or_null("../Food") and $"../Food".invite(self):routine="Supper"
		else:
			destination=STROLL[stroll]
			stroll=(stroll+1)%STROLL.size()
		refresh_route()
		return
	var at_garden:bool=player.position.z< -10. and player.position.x<43.
	var leaving_garden:=position.z< -10. and not at_garden
	if at_garden and position.x>41. and position.z> -10.:
		beach_trip=false
		routine="Terrace walk"
		interest=null
		destination=Vector3(29,0,-2.2)
		refresh_route()
		return
	if at_garden or leaving_garden:
		beach_trip=false
		routine="Terrace walk"
		interest=null
		destination=Vector3(32,1.5,-20.65) if position.z> -19. else Vector3(30,0,-13)
		if leaving_garden:destination=Vector3(29,0,-2.2)
		if at_garden and player.position.z< -19. and (position.z< -19. or player.seated):
			for obj in get_tree().get_nodes_in_group("props"):
				if obj.get_meta("kind","")=="log" and obj.position.z< -20. and (not player.seated or obj==player.log_seat):
					interest=obj
					destination=obj.position+obj.basis.z*1.18+obj.basis.x*(.56 if player.seated else -.56)
					break
		refresh_route()
		return
	if beach_trip:
		interest=null
		routine=["Beach walk","Shell hunting","Sand sculpting","Watching waves"][coast_step]
		destination=COVE[coast_step]
		refresh_route()
		return
	if routine in ["Commons campfire","Evening rest"]:
		interest = null
		destination = Vector3(27.2,0,1.1) if routine=="Commons campfire" else Vector3(27.4,0,2.1)
		for prop in get_tree().get_nodes_in_group("props"):
			if prop.position.x>24. and prop.get_meta("kind","")==("campfire" if routine=="Commons campfire" else "log"):
				interest = prop
				destination = prop.position+Vector3(0,0,-1.25)
				break
		refresh_route()
		return
	var game = get_parent().games
	for ball in get_tree().get_nodes_in_group("kickable"):
		if ball.position.x<7. or absf(ball.position.z)>4. or ball.linear_velocity.length()>.4 or game.clock-ball.get_meta("last_kick",-20.)<6.:
			continue
		for goal in get_tree().get_nodes_in_group("goals"):
			if goal.position.distance_to(ball.position)>7.:
				continue
			interest = ball
			destination = ball.position + goal.position.direction_to(ball.position).slide(Vector3.UP).normalized()*.96
			message.text = "My turn!"
			break
	refresh_route()

func refresh_route() -> void:
	var river = $"../River"
	var bend: bool=get_parent().riverbend and position.x>71. and destination.x>71.
	var coast=not bend and (beach_trip or destination.x>41. or (position.x>37. and position.z> -10.))
	var north:=position.z< -5. or destination.z< -5.
	var district:="home"
	if handles_pip_props():district="bend" if bend else "coast" if coast else ("north" if north else "home")
	if territory!="":district=territory
	open_field(district)
	if dirty:
		for each in fields.values():each.stale=rows(each.nav.region)
		dirty=false
	track_balls()
	replan=false
	var field: Dictionary=fields[district]
	if not field.stale.is_empty():scan(field)
	path.clear()
	var start := Vector2i(((Vector2(position.x,position.z)-nav.offset)/nav.cell_size).round())
	var end := Vector2i(((Vector2(destination.x,destination.z)-nav.offset)/nav.cell_size).round())
	if not nav.is_in_boundsv(start) or not nav.is_in_boundsv(end):
		return
	# Route around Rabbit's stationary collider while sharing the landing.
	var occupied:Array[Vector2i]=[]
	if (north and player.seated) or bend:
		var bodies:=[player]
		if bend:
			for other in get_tree().get_nodes_in_group("villagers"):
				if other!=self and other.position.distance_to(position)<3. and other.position.distance_to(destination)>1.2:bodies.append(other)
		for body in bodies:
			var at:=Vector2(body.position.x,body.position.z)
			# Standing close already must still leave a way out.
			var gap:=minf(.87,at.distance_to(Vector2(position.x,position.z))-.12)
			var cell:=Vector2i(((at-nav.offset)/nav.cell_size).round())
			for y in range(-5,6):
				for x in range(-5,6):
					var id:=cell+Vector2i(x,y)
					if not nav.is_in_boundsv(id) or nav.is_point_solid(id):continue
					if nav.get_point_position(id).distance_to(at)<gap:
						nav.set_point_solid(id,true)
						occupied.append(id)
	var blocked := nav.is_point_solid(start)
	nav.set_point_solid(start,false)
	for p in nav.get_point_path(start,end,true):
		path.append(river.ground(Vector3(p.x,0,p.y)))
	if bend and path.size()<2 and start!=end:step_out(river,start,end)
	nav.set_point_solid(start,blocked)
	for id in occupied:nav.set_point_solid(id,false)

# A nudge can leave someone where every neighbouring cell is closed. Begin from
# the nearest open cell that leads somewhere, or they would stand there for good.
func step_out(river, start: Vector2i, end: Vector2i) -> void:
	var ways:=[]
	for y in range(-6,7):
		for x in range(-6,7):
			var id:=start+Vector2i(x,y)
			if id==start or not nav.is_in_boundsv(id) or nav.is_point_solid(id):continue
			var at:=nav.get_point_position(id)
			var far:=at.distance_to(Vector2(position.x,position.z))
			if far<1.3 and absf(river.ground(Vector3(at.x,0,at.y)).y-position.y)<.2:ways.append([far,id])
	ways.sort_custom(func(a,b):return a[0]<b[0])
	for way in ways.slice(0,10):
		var route:=nav.get_point_path(way[1],end,true)
		if route.size()<2:continue
		path.clear()
		for p in route:path.append(river.ground(Vector3(p.x,0,p.y)))
		return

func arrived() -> void:
	if routine=="Supper":
		$"../Food".arrive(self)
		return
	if not beach_trip:return
	if position.distance_to(destination)<.75:
		pause=5.
		match coast_step:
			0:
				message.text="I can smell the sea!"
				rig.react("Stretch")
			1:
				message.text="A little pearl shell!"
				rig.habits.cue="pearl"
				rig.play_action("read",1.35)
				var shell=get_parent().beach.model("PearlShell",position+Vector3.FORWARD*.52)
				var tween=shell.create_tween()
				tween.tween_interval(.18)
				tween.tween_property(shell,"position:y",.79,.38).set_trans(Tween.TRANS_SINE)
				tween.tween_interval(.42)
				tween.tween_property(shell,"scale",Vector3.ONE*.01,.32)
				tween.tween_callback(shell.queue_free)
			2:
				rig.habits.cue="castle"
				rig.play_action("reach",1.65)
				message.text="Pat, pat, pat!"
				var fort=get_parent().beach.model("SandFort",position+Vector3.FORWARD*.8)
				fort.scale=Vector3(.56,.01,.56)
				var tween=fort.create_tween()
				tween.tween_property(fort,"scale:y",.56,1.6)
				tween.tween_interval(2.)
				tween.tween_property(fort,"scale:y",.01,.72)
				tween.tween_callback(fort.queue_free)
			3:
				message.text="One wave… two waves…"
				rig.react("Doze")
	coast_step=(coast_step+1)%COVE.size()

func handles_pip_props() -> bool:
	return true

# Where an actor's place on a seat is, from the seat's own origin.
static func seat_place(on: Node3D, slot: int) -> Vector3:
	var slots = on.get_node("AffordanceComponent")
	if not slots.places.is_empty():return on.basis*slots.places[slot]
	return on.get_meta("seat_axis",Vector3.ZERO)*(1. if slot==1 else -1.)

## Sit down for a while. A nap takes the whole seat.
func take_seat(on: Node3D, seconds: float, whole := false, wanted := -1) -> bool:
	var slots = on.get_node_or_null("AffordanceComponent")
	if slots and wanted<0:wanted=slots.closest(on.to_local(position))
	if slots==null or is_instance_valid(seat) or (whole and not slots.users.is_empty()) or not slots.claim(actor_id,wanted):return false
	if whole:
		while slots.users.size()<slots.capacity:slots.claim(StringName("%s+%d"%[actor_id,slots.users.size()]))
	seat=on
	seat_timer=seconds
	var offset:=seat_place(on,slots.slot(actor_id))
	seat_target=to_local(on.global_position+offset+Vector3.UP*float(on.get_meta("height",.4)))
	face(-offset if not slots.places.is_empty() else on.basis.z,1.)
	return true

func leave_seat() -> void:
	if is_instance_valid(seat):
		var slots=seat.get_node("AffordanceComponent")
		for user in slots.users.duplicate():
			if user==actor_id or String(user).begins_with(String(actor_id)+"+"):slots.release(user)
	seat=null

## Off the seat at once, for loading an island.
func rise() -> void:
	leave_seat()
	seat_amount=0.
	model.position=Vector3.ZERO

func face(v: Vector3,delta: float) -> void:
	if v.length_squared()>.001:
		model.rotation.y = lerp_angle(model.rotation.y,atan2(-v.x,-v.z),minf(delta*8.,1.))

func _physics_process(delta: float) -> void:
	clock += delta
	warm()
	hello = maxf(0,hello-delta)
	var step := Vector3.ZERO
	bubble.text = message.text
	bubble.visible = message.text != ""
	bubble.position.y=1.86+seat_amount*(.7 if routine=="Terrace walk" else .0)+(.74*umbrella.open if umbrella else 0.)
	if is_instance_valid(seat):
		seat_timer -= delta
		seat_amount = move_toward(seat_amount,1. if seat_timer>0. else 0.,delta*2.22)
		if seat_timer<=0. and seat_amount==0.:
			leave_seat()
			model.position = Vector3.ZERO
			choose()
		else:
			var t := smoothstep(0.,1.,seat_amount)
			model.position = seat_target*t+Vector3.UP*.155*sin(t*PI)
			if rig:
				Motion.pose_character(rig,delta,clock,stride,0.,t,{"hop":sin(t*PI)})
			else:
				for side in ["L","R"]:
					model.get_node("Boot"+side).rotation.x=1.3*t
					model.get_node("Paw"+side).rotation.x=.7*t
			return
	if social_stop>0.:
		social_stop=maxf(0.,social_stop-delta)
		face(player.position-position,delta*.48)
	elif pause>0.:
		pause -= delta
		if hello>0. or player.position.distance_to(position)<2.:
			face(player.position-position,delta)
		elif beach_trip:
			face(Vector3.FORWARD,delta)
		elif is_instance_valid(interest):
			face(interest.position-position,delta)
		if pause<=0.:
			choose()
	else:
		if routine=="Terrace walk" and player.seated and player.log_seat!=interest and player.log_seat.position.z< -20. and player.log_seat.get_meta("kind","")=="log":
			choose()
		if dirty or replan:
			refresh_route()
		while not path.is_empty() and (position-path[0]).slide(Vector3.UP).length()<.105:
			path.remove_at(0)
		var to := Vector3.ZERO if path.is_empty() else (path[0]-position).slide(Vector3.UP)
		patience += delta
		if path.is_empty():
			pause = 2.3
			arrived()
			if is_instance_valid(interest) and handles_pip_props():
				if interest.get_meta("kind","")=="log" and position.distance_to(interest.position)<2.:
					var slots = interest.get_node("AffordanceComponent")
					if slots.claim(actor_id):
						seat=interest
						if routine=="Terrace walk":face(seat.basis.z,1.)
						seat_timer=7.
						var offset: Vector3 = seat.get_meta("seat_axis",Vector3.ZERO)*(1. if slots.slot(actor_id)==1 else -1.)
						seat_target=to_local(seat.global_position+offset+Vector3.UP*.4)
						message.text="" if routine=="Terrace walk" and player.seated else "Time for a rest."
				if interest.is_in_group("kickable") and position.distance_to(interest.position)<1.75:
					for goal in get_tree().get_nodes_in_group("goals"):
						if goal.position.distance_to(interest.position)<7.:
							get_parent().games.kick(interest,goal.position-interest.position,"Pip")
							break
				message.text = {"flowers":"Smells lovely!","campfire":"Toasty!","picnic":"Snack time?","log":"Time for a rest."}.get(interest.get_meta("kind"),"")
		elif patience>(65. if routine=="Terrace walk" or beach_trip or position.x>38 else 13.):
			choose()
		else:
			step = to.normalized()
			if not $"../River".walkable(position+step*minf(.25,to.length()),Vector2(.39,.39)):
				choose()
				step = Vector3.ZERO
			face(step,delta)
	velocity = step*1.35+Vector3.DOWN
	move_and_slide()
	# Village streets are narrow. Walk around Rabbit instead of waiting.
	sidestep=maxf(0.,sidestep-delta)
	if (routine in ["Village stroll","Supper"] or territory!="") and sidestep==0. and step!=Vector3.ZERO:
		for i in get_slide_collision_count():
			var met=get_slide_collision(i).get_collider()
			if met==player or (territory!="" and met.is_in_group("villagers")):
				sidestep=.8
				refresh_route()
				break
	var walking := step.length()
	stride += delta*walking*7.8
	var swing := walking*sin(stride)
	model.position.y = .017*sin(clock*3.)+.037*walking*pow(cos(stride),2.)
	if rig:
		Motion.pose_character(rig,delta,clock,stride,walking,0.,{"idle":(pause>0. or social_stop>0.) and hello<=0.})
		return
	model.get_node("Head").rotation.z = .062*sin(clock*2.6)
	model.get_node("Tail").rotation.y = .31*sin(clock*2.5)
	for s in [-1,1]:
		var suffix := "L" if s<0 else "R"
		model.get_node("Boot"+suffix).rotation.x = swing*.59*s
		var paw := model.get_node("Paw"+suffix)
		paw.rotation.x = -swing*.55*s
		paw.rotation.z = 2.11+.35*sin(clock*15.) if hello>0. and s==1 else 0.