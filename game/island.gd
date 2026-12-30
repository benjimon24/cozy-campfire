extends Node3D

const BOOK := preload("res://notebook.gd")
var games := preload("res://objects/playset.gd").new()
const FIRE := preload("res://objects/campfire.gd")
const SLOTS := preload("res://objects/affordance.gd")
# Display name and local footprint (x, height, z), in metres.
const VILLAGE := preload("res://riverbend/kit.gd")
const FOOD := preload("res://riverbend/food.gd")
static var KIT := with_village({
	"orchard":["Orchard",Vector3(1.35,3.8,1.35)],
	"cherry":["Cherry",Vector3(1.35,3.8,1.35)],
	"flowers":["Flowers",Vector3(.87,.38,.83)],
	"log":["Log seat",Vector3(2.12,.64,.67)],
	"campfire":["Campfire",Vector3(2.23,1.21,2.23)],
	"lantern":["Lantern",Vector3(.84,1.39,.84)],
	"bench":["Bench",Vector3(2,1,.85)],
	"stool":["Stool",Vector3(.78,.54,.78)],
	"picnic":["Picnic",Vector3(2.15,.45,1.52)],
	"crate":["Crate",Vector3(.93,.83,.93)],
	"fence":["Fence",Vector3(1.94,.94,.31)],
	"mushrooms":["Mushrooms",Vector3(.85,.48,.85)],
	"ball":["Ball",Vector3(.67,.67,.67)],
	"goal":["Goal",Vector3(3.06,1.97,1.1)],
	"guitar":["Guitar",Vector3(.72,1.76,.35)],
	"apple":["Apple",Vector3(.45,.54,.45)]})
const SEATS := ["bench","stool","log","supper_table"]
const TREES := ["orchard","cherry","maple","little_pine"]

static func with_village(base: Dictionary) -> Dictionary:
	for key in VILLAGE.ITEMS:base[key]=[VILLAGE.ITEMS[key].name,VILLAGE.ITEMS[key].size]
	return base
@export var extra_villagers := false
var placed: Array[PhysicsBody3D] = []
var models := {}
var cottage: StaticBody3D
var home := {}
var entering := false

func door_position() -> Vector3:
	return cottage.to_global(Vector3(0,0,3.31))

# Keep the rabbit outside the leaf's swing radius until it has cleared the latch.
const LATCH=Vector3(.42,.05,3.52)
const SILL=Vector3(.06,.12,2.36)
const OPEN_ANGLE=-1.69

func curtain():
	var layer=CanvasLayer.new()
	get_parent().add_child(layer)
	layer.layer=100
	var fade=ColorRect.new()
	layer.add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.color=Color("27192700")
	return fade

func reveal(fade):
	var layer=fade.get_parent()
	var t=layer.create_tween()
	t.tween_property(fade,"color:a",0.,.31)
	t.tween_callback(layer.queue_free)

func open_door():
	entering=true
	$Prompt.hide()
	var p=$Player
	p.reactions.hide()
	var hinge=cottage.get_node("Visual/Hinge")
	p.set_physics_process(false)
	p.velocity=Vector3.ZERO
	p.door_walk=true
	var fade=curtain()
	var t=create_tween()
	t.tween_property(p,"position",cottage.to_global(LATCH),.31)
	t.parallel().tween_property(p.get_node("Model"),"rotation:y",p.get_node("Model").rotation.y+angle_difference(p.get_node("Model").rotation.y,cottage.rotation.y),.25)
	t.tween_callback(func():p.door_walk=false;p.get_node("Model").rig.play_action("reach",.57))
	t.tween_interval(.12)
	t.tween_property(hinge,"rotation:y",OPEN_ANGLE,.44).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func():p.door_walk=true)
	t.tween_property(p,"position",cottage.to_global(SILL),.49)
	t.parallel().tween_property(p,"duck",1.,.34)
	t.parallel().tween_property(fade,"color:a",1.,.34).set_delay(.15)
	await t.finished
	p.door_walk=false
	p.duck=0.
	p.position=door_position()
	p.set_physics_process(true)
	hinge.rotation.y=0.
	enter_home()
	reveal(fade)

func emerge(fade):
	var p=$Player
	var hinge=cottage.get_node("Visual/Hinge")
	hinge.rotation.y=OPEN_ANGLE
	p.position=cottage.to_global(SILL)
	p.face(cottage.basis.z)
	p.duck=1.
	p.door_walk=true
	reveal(fade)
	var t=create_tween()
	t.tween_property(p,"position",cottage.to_global(LATCH),.54)
	t.parallel().tween_property(p,"duck",0.,.45)
	t.tween_property(p.get_node("Model"),"rotation:y",PI,.21).as_relative().set_trans(Tween.TRANS_SINE)
	t.tween_callback(func():p.door_walk=false;p.get_node("Model").rig.play_action("reach",.44))
	t.tween_property(hinge,"rotation:y",0.,.44).set_trans(Tween.TRANS_SINE)
	t.tween_property(p,"position",door_position(),.19)
	t.parallel().tween_property(p.get_node("Model"),"rotation:y",PI,.19).as_relative()
	await t.finished
	p.face(cottage.basis.z)
	p.set_physics_process(true)
	entering=false

func enter_home() -> void:
	var scene=preload("res://interior.gd").new()
	get_parent().add_child(scene)
	scene.enter(self)

var beach=preload("res://beach.gd").new()
var talking=false
var conversation=preload("res://conversation.gd").new()
var nearby: Node3D

# Turns on the Riverbend layout prototype. Set only in riverbend.tscn.
@export var riverbend := false

func _ready() -> void:
	add_child(games)
	add_child(conversation)
	$Camera.register_landscape($River/Landscape)
	for key in KIT:
		if not VILLAGE.ITEMS.has(key):models[key] = load("res://models/kit/"+key+".glb")
	for id in $River.forms:
		var row: Dictionary=$River.forms[id]
		var p := Vector3(row.origin[0],0,row.origin[2])
		var options := {"tree_form":id}
		starters[id]=[row.kind,p,row.yaw,options]
		register_fixture(spawn(row.kind,p,row.yaw,options),id)
	for id in $River.tree_roots:
		var kind := "cherry" if $River.tree_shapes[id].has("Cherry "+id) else "orchard"
		var at: Vector3=$River.tree_roots[id]
		starters[id]=[kind,at,0.,{"tree_form":id}]
		spawn(kind,at,0.,starters[id][3]).set_meta("starter",id)
	for data in [["picnic",15.8,1.7,-.25],["stool",14.3,2.25,.4],["lantern",16.1,.38,0],["crate",17.42,1.18,.35],["fence",16.6,-2.02,.11],["fence",18.53,-1.8,.11],["flowers",15.7,-1.42,0],["flowers",18.18,-1.05,.6],["flowers",12.12,4.23,.15],["mushrooms",18.55,2.47,0],["log",12.34,3.68,.12],["flowers",10.36,3.87,.23],["lantern",7.3,1.6,0]]:
		starter(data)
	$Builder.setup(self)
	populate_commons()
	for fixture in [["log",32,-22.,0.],["orchard",35,-23.6,0.],["lantern",30.1,-22.,0.],["flowers",33.7,-21.8,0.],["flowers",30,-18.3,0.],["flowers",34,-18.3,0.],["cherry",23.8,-21.9,0.],["orchard",40,-23.,0.]]:
		starter(fixture)
	if riverbend:
		$River.district.furnish(self)
		var food:=FOOD.new()
		food.name="Food"
		add_child(food)
		preload("res://riverbend/townsfolk.gd").populate(self)
		# A preview layout cannot load on the ordinary island. Keep saves apart.
		$Builder.snapshots.directory="user://riverbend_snapshots"
	add_child(beach)
	var bag=preload("res://bag.gd").new()
	bag.name="Bag"
	bag.beach=beach
	bag.food=get_node_or_null("Food")
	$Player.add_child(bag)

func register_fixture(obj: PhysicsBody3D,id: String) -> void:
	obj.set_meta("starter",id)
	if id=="Cottage":
		cottage=obj
		for label in ["PorchLeft","PorchRight"]:
			var source=get_node(label)
			var light=source.duplicate()
			source.hide()
			obj.add_child(light)
			light.position=source.position-Vector3(-4,0,-2.37)
			light.visible=true
	if id=="Firepit":
		$Campfire.position=obj.position
		$Campfire.glow=obj.get_meta("effect").glow
	if id.begins_with("CampLog"):
		$Campfire.logs.append(obj)
		$Campfire.logs.sort_custom(func(a,b):return a.get_meta("starter")>b.get_meta("starter"))
	update_clearing()

func update_clearing() -> void:
	for seat in $Campfire.logs:
		var original: Array=starters[seat.get_meta("starter")]
		var near_fire: bool=seat.position.is_equal_approx(original[1]) and seat.position.distance_to($Campfire.position)<2.6 and is_equal_approx(seat.rotation.y,original[2]) and is_instance_valid($Campfire.glow) and $Campfire.glow.is_inside_tree()
		seat.set_meta("clearing",near_fire)
		seat.set_meta("focus",$Campfire.position if near_fire else seat.position+seat.basis.z)

func footprint(key: String,spec: Dictionary) -> Vector3:
	var form: String=spec.get("tree_form","")
	if $River.forms.has(form):
		var dims: Array=$River.forms[form].size
		return Vector3(dims[0],dims[1],dims[2])
	return KIT[key][1]*float(spec.get("size",1.))

# Middle of the footprint. Yards and porches reach further forward than back.
func middle(p: Vector3,key: String,yaw: float,spec := {}) -> Vector3:
	if not VILLAGE.ITEMS.has(key):return p
	return p+Basis(Vector3.UP,yaw)*VILLAGE.ITEMS[key].at*float(spec.get("size",1.))

func visual(key: String,spec := {}) -> Node3D:
	# Village models are large. Load each one when it is first needed.
	if not models.has(key):models[key]=load("res://models/riverbend/"+key+".glb")
	var model: Node3D = $River.tree_visual(spec.tree_form) if spec.has("tree_form") else models[key].instantiate()
	if VILLAGE.ITEMS.has(key):VILLAGE.dress(model,key)
	else:$River.paint_object(model)
	model.scale *= float(spec.get("size",1.))
	BOOK.decorate(model,spec)
	return model

# A shore rock may stand in water or straddle the bank, but not a terrace edge.
func wades(core: Vector3,size: Vector3,yaw: float) -> bool:
	var wet:=false
	for corner in [Vector3.ZERO,Vector3(-.5,0,-.5),Vector3(.5,0,-.5),Vector3(.5,0,.5),Vector3(-.5,0,.5)]:
		var spot: Vector3=core+Basis(Vector3.UP,yaw)*(corner*size)
		if $River.works.height(spot)!=0.:return false
		wet=wet or $River.open_water(spot)
	return wet

func allowed(p: Vector3,key: String,yaw: float,spec := {}, ignore: PhysicsBody3D=null, restoring := "") -> bool:
	var size: Vector3 = footprint(key,spec)
	# Authored clusters may already overlap padded placement boxes. Undo can
	# restore that exact layout while still protecting players and new props.
	var original: bool=starters.has(restoring) and p.is_equal_approx(starters[restoring][1]) and is_equal_approx(yaw,starters[restoring][2])
	var core := middle(p,key,yaw,spec)
	var afloat: bool=VILLAGE.ITEMS.has(key) and VILLAGE.ITEMS[key].get("water",false) and wades(core,size,yaw)
	if VILLAGE.ITEMS.has(key) and VILLAGE.ITEMS[key].get("afloat",false) and not (afloat and $River.open_water(core)):return false
	if not original and not afloat and not $River.fits(core,Vector2(size.x,size.z)*.5+Vector2.ONE*.04,yaw):
		return false
	var door := p+Basis(Vector3.UP,yaw)*Vector3(0,0,3.31)
	var house: bool=spec.get("tree_form","")=="Cottage"
	if house and not original and not $River.fits(door,Vector2(.5,.5),yaw):return false
	if house and not is_equal_approx($River.works.height(door),p.y):return false
	if not house and is_instance_valid(cottage) and not original:
		var diff := Basis(Vector3.UP,-yaw)*(door_position()-core)
		if absf(diff.x)<size.x*.5+.43 and absf(diff.z)<size.z*.5+.43:return false
	var query := PhysicsShapeQueryParameters3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = size+Vector3(.04,0,.04)
	query.shape = bounds
	query.transform = Transform3D(Basis(Vector3.UP,yaw),p+Vector3.UP*(size.y*.5+.03))
	query.collision_mask = 19 if VILLAGE.ITEMS.has(key) and VILLAGE.ITEMS[key].get("soft",false) else 3
	if ignore: query.exclude=[ignore.get_rid()]
	if house and not original:
		var front:=PhysicsShapeQueryParameters3D.new()
		front.shape=BoxShape3D.new()
		front.transform=Transform3D(Basis(Vector3.UP,yaw),door+Vector3.UP*.65)
		front.exclude=query.exclude
		front.collision_mask=3
		if not get_world_3d().direct_space_state.intersect_shape(front,1).is_empty():return false
	var hits: Array[Dictionary] = []
	if VILLAGE.ITEMS.has(key):
		# Test the real walls and posts, so a bench can stand beside the steps.
		for part in VILLAGE.solids(key,float(spec.get("size",1.))):
			query.shape=part[0]
			var local: Transform3D=part[1]
			# On land the foot of a boulder is buried, so only its top can bump into things.
			if not afloat and local.origin.y<0.:continue
			if local.basis!=Basis.IDENTITY:
				# A ramp runs into the ground on purpose. Test the space just above it.
				local=Transform3D(Basis.IDENTITY,Vector3(local.origin.x,local.origin.y+.3,local.origin.z))
			query.transform=Transform3D(Basis(Vector3.UP,yaw),p+Vector3.UP*.03)*local
			hits.append_array(get_world_3d().direct_space_state.intersect_shape(query,32 if original else 1))
	else:hits=get_world_3d().direct_space_state.intersect_shape(query,32 if original or house else 1)
	for hit in hits:
		# Shore rocks may lean against the bank they stand beside.
		if afloat and hit.collider.is_in_group("shore"):continue
		# The low starter fence already sits under the cottage eaves.
		if house and hit.collider.get_meta("starter","")=="Fence_m6p5_0":
			var fence=hit.collider
			if fence.position.is_equal_approx(starters.Fence_m6p5_0[1]) and is_equal_approx(fence.rotation.y,starters.Fence_m6p5_0[2]) and p.x>=-4.01 and p.z<=-2.36:continue
		if original:
			var other: Node3D=hit.collider
			if other is StaticBody3D and other.get_parent()!=$Objects:continue
			var id: String=other.get_meta("starter","")
			if starters.has(id) and other.position.is_equal_approx(starters[id][1]) and is_equal_approx(other.rotation.y,starters[id][2]):continue
		return false
	return true

func try_place(p: Vector3,key := "bench",yaw := 0.,spec := {}) -> bool:
	p=$River.ground(p)
	if not allowed(p,key,yaw,spec):
		return false
	var prop := spawn(key,p,yaw,spec)
	prop.set_meta("id","prop_%s_%s"%[Time.get_ticks_usec(),prop.get_instance_id()])
	placed.append(prop)
	remember(prop,"create")
	return true

func spawn(key: String,p: Vector3,yaw: float,spec := {}) -> PhysicsBody3D:
	var factor := float(spec.get("size",1.))
	var prop: PhysicsBody3D = games.ball(p,factor,spec.get("mass",1.),spec.get("bounce",1.)) if key=="ball" else StaticBody3D.new()
	var form: String=spec.get("tree_form","")
	if form!="":prop.name=form
	prop.set_meta("spec",spec)
	prop.set_meta("archetype",BOOK.NOUNS[key][0])
	prop.set_meta("kind",key)
	if key!="ball":
		prop.position = p
	prop.rotation.y = yaw
	var size: Vector3 = footprint(key,spec)
	var box := BoxShape3D.new()
	box.size = Vector3(.72,2,.72) if form.begins_with("Tree") else size
	var collision := CollisionShape3D.new()
	collision.shape = box
	collision.position.y = box.size.y*.5
	if key=="goal":
		games.goal(prop,factor)
		collision.free()
	elif VILLAGE.ITEMS.has(key):
		collision.free()
		VILLAGE.furnish(prop,key,factor)
	elif key!="ball":
		if form in ["Firepit","CampLamp","Firewood"]:
			var drum := CylinderShape3D.new()
			drum.radius=size.x*.5
			drum.height=size.y
			collision.shape=drum
		prop.add_child(collision)
	else:
		collision.free()
	if key in ["flowers","mushrooms","picnic"]:
		prop.collision_layer = 2
	if VILLAGE.ITEMS.has(key) and VILLAGE.ITEMS[key].get("soft",false):prop.collision_layer=16
	if form.begins_with("Flowers") or form.begins_with("Shrubs") or form.begins_with("Toadstools"):
		prop.collision_layer=16
	var art := visual(key,spec)
	art.name = "Visual"
	prop.add_child(art)
	if key in SEATS:
		var slots := SLOTS.new()
		slots.name = "AffordanceComponent"
		slots.capacity = 2 if key in ["bench","log"] else 1
		prop.set_meta("seat_axis",Vector3.ZERO if key=="stool" else Vector3.RIGHT.rotated(Vector3.UP,yaw)*.49*factor)
		prop.add_child(slots)
		prop.set_meta("height",(.64 if key=="log" else .54)*factor-.24)
		if VILLAGE.ITEMS.has(key) and VILLAGE.ITEMS[key].has("places"):
			var table: Dictionary=VILLAGE.ITEMS[key]
			slots.capacity=table.places
			for i in table.places:slots.places.append(Vector3(cos(TAU*(i+.5)/table.places),0,sin(TAU*(i+.5)/table.places))*table.ring*factor)
			prop.set_meta("height",table.height*factor-.24)
			prop.set_meta("table",true)
		prop.set_meta("focus",p+prop.basis.z)
	if key in ["campfire","lantern"]:
		var bulb: OmniLight3D
		if form in ["Firepit","CampLamp"]:
			bulb=($Campfire/Light if key=="campfire" else $Campfire/Lantern).duplicate()
			bulb.visible=true
			if key=="lantern":bulb.position=Vector3.UP*1.05
		else:
			bulb=OmniLight3D.new()
		bulb.name = "Light"
		if form=="":
			bulb.position.y = 1.03
			bulb.omni_range = 4.8 if key=="campfire" else 2.45
			bulb.light_color = Color(1,.52,.19)
			bulb.light_energy = 1.75
		if key=="campfire":
			var fire := FIRE.new()
			fire.portable = true
			fire.scale *= factor
			fire.add_child(bulb)
			prop.add_child(fire)
			prop.set_meta("effect",fire)
		else:
			prop.add_child(bulb)
			prop.set_meta("effect",bulb)
	if key in SEATS or key in ["campfire","lantern","ball","guitar","apple"]:
		prop.set_meta("range",maxf(1.84,.8+maxf(size.x,size.z)*.5))
		prop.add_to_group("smart_objects")
	if riverbend and (FOOD.uses(key) or prop.has_meta("table")):
		var reach:=.9+maxf(size.x,size.z)*.5
		prop.set_meta("range",maxf(1.84,reach))
		# Measured from its edge, so a wide stall is as easy to reach as a stool.
		prop.set_meta("edge",maxf(0.,reach-1.84))
		prop.add_to_group("smart_objects")
	prop.add_to_group("props")
	BOOK.effects(prop,spec)
	$Objects.add_child(prop)
	if key != "ball":
		$Camera.register_obstacle(art,VILLAGE.seen(art),key in TREES)
		if VILLAGE.ITEMS.has(key) and VILLAGE.ITEMS[key].group==1:$Camera.fade_early(art)
	if $Builder.hide_leaves and key in TREES:$Builder.show_crowns(true)
	rescan(prop)
	return prop

# Routes only need another look at the ground this prop covers.
func rescan(prop: PhysicsBody3D) -> void:
	var size: Vector3=footprint(prop.get_meta("kind"),prop.get_meta("spec",{}))
	var reach:=Vector2(size.x,size.z).length()*.5+.4
	var core:=middle(prop.position,prop.get_meta("kind"),prop.rotation.y,prop.get_meta("spec",{}))
	var area:=Rect2(core.x-reach,core.z-reach,reach*2.,reach*2.)
	for villager in get_tree().get_nodes_in_group("villagers"):villager.touch(area)

# Keep the actual body for transforms so effects, seats and goal signals travel with it.
var history: Array[Dictionary] = []
var starters := {}

# Saves look starters up by id. A fixed id lets a later layout move its spot.
func starter(data: Array,id := "") -> void:
	var pos:Vector3=$River.ground(Vector3(data[1],0,data[2]))
	if id=="":id="%s@%.3f,%.3f"%[data[0],pos.x,pos.z]
	starters[id]=[data[0],pos,data[3]]
	spawn(data[0],pos,data[3]).set_meta("starter",id)

func editable(prop: PhysicsBody3D) -> bool:
	if not is_instance_valid(prop) or prop.is_queued_for_deletion() or prop.get_parent()!=$Objects:
		return false
	var seat=prop.get_node_or_null("AffordanceComponent")
	return prop!=$Player.log_seat and (not seat or seat.users.is_empty())

func ground_point(prop: PhysicsBody3D) -> Vector3:
	return $River.ground(prop.position)

func remember(prop: PhysicsBody3D, op: String) -> void:
	var state := {"token":prop.get_instance_id(),"op":op,"object":prop,"pos":ground_point(prop),"angle":prop.rotation.y}
	if op=="delete":
		state.kind=prop.get_meta("kind")
		state.spec=prop.get_meta("spec",{})
		state.index=placed.find(prop)
		state.id=prop.get_meta("id","")
		state.starter=prop.get_meta("starter","")
		if state.kind=="lantern":state.lit=prop.get_meta("effect").visible
		if state.kind=="campfire":state.lit=prop.get_meta("effect").lit
	history.append(state)
	if history.size()>128:history.pop_front()

func changed(prop: PhysicsBody3D) -> void:
	rescan(prop)
	for villager in get_tree().get_nodes_in_group("villagers"):
		if villager.interest==prop: villager.interest=null
		if villager.get("brain"):villager.brain.forget(prop)
	if nearby==prop:nearby=null

func move_prop(prop: PhysicsBody3D, p: Vector3, angle: float, record := true) -> bool:
	if not editable(prop):return false
	var kind: String=prop.get_meta("kind")
	var options: Dictionary=prop.get_meta("spec",{})
	p=$River.ground(p)
	if not allowed(p,kind,angle,options,prop,"" if record else prop.get_meta("starter","")):return false
	if record:remember(prop,"move")
	var factor := float(options.get("size",1.))
	if prop is RigidBody3D:
		p.y+=.33*factor+.035
		prop.linear_velocity=Vector3.ZERO
		prop.angular_velocity=Vector3.ZERO
		prop.set_meta("home",p)
		if prop.has_meta("reset_at"):prop.remove_meta("reset_at")
		prop.set_meta("cooldown",games.clock+.65)
	rescan(prop)
	prop.transform=Transform3D(Basis(Vector3.UP,angle),p)
	if kind in SEATS:
		prop.set_meta("seat_axis",Vector3.ZERO if prop.get_meta("kind")=="stool" else prop.basis.x*.49*factor)
		prop.set_meta("focus",p+prop.basis.z)
	if prop.get_meta("starter","")=="Firepit":$Campfire.position=p
	update_clearing()
	changed(prop)
	return true

func remove_prop(prop: PhysicsBody3D, record := true) -> bool:
	if not editable(prop) or (prop==cottage and record):return false
	if record:remember(prop,"delete")
	changed(prop)
	placed.erase(prop)
	if prop is StaticBody3D:$Campfire.logs.erase(prop)
	$Objects.remove_child(prop)
	update_clearing()
	prop.queue_free()
	return true

func undo() -> void:
	if not $Builder.stroke.is_empty() or $Builder.land_start!=null:
		$Builder.finish_stroke(true)
		$Builder.cancel_edit()
		return
	$Builder.cancel_edit()
	while not history.is_empty():
		var cmd := history.back() as Dictionary
		if cmd.op=="land":
			if not $Builder.undo_land(cmd):return
			history.pop_back()
			return
		if cmd.op=="paint":
			for id in cmd.before:$River.works.paint(id,cmd.before[id])
			$River.works.flush(false,true)
			history.pop_back()
			return
		if cmd.op=="delete":
			if not allowed(cmd.pos,cmd.kind,cmd.angle,cmd.spec,null,cmd.starter):
				$Builder.notice("Clear the old spot to undo")
				return
			var restored := spawn(cmd.kind,cmd.pos,cmd.angle,cmd.spec)
			if cmd.index>=0:placed.insert(mini(cmd.index,placed.size()),restored)
			if cmd.id!="":restored.set_meta("id",cmd.id)
			if cmd.starter!="":register_fixture(restored,cmd.starter)
			if cmd.kind=="lantern":restored.get_meta("effect").visible=cmd.lit
			if cmd.kind=="campfire" and restored.get_meta("effect").lit!=cmd.lit:
				restored.get_meta("effect").toggle()
			for previous in history:
				if previous.get("token",-1)==cmd.token:
					previous.object=restored
					previous.token=restored.get_instance_id()
		elif not is_instance_valid(cmd.object) or cmd.object.is_queued_for_deletion():
			history.pop_back()
			continue
		elif cmd.op=="move":
			if not move_prop(cmd.object,cmd.pos,cmd.angle,false):
				$Builder.notice("Clear the old spot to undo")
				return
		elif not remove_prop(cmd.object,false):
			$Builder.notice("Seat in use")
			return
		history.pop_back()
		return
	if not placed.is_empty():remove_prop(placed.back(),false)

var social := preload("res://characters/social.gd").new()

func _physics_process(_delta: float) -> void:
	social.tick(self,_delta)
	if talking:return
	$Prompt.visible = false
	if $Player.get_node("Model").busy():return
	if not $Builder.typing() and Input.is_action_just_pressed("undo"):
		undo()
	if $Builder.opened or entering:
		beach.cancel()
		return
	if beach.fishing:
		beach.reel(_delta)
		return
	if not $Player.seated and $Player.is_on_floor() and $Player.position.distance_to(door_position())<1.28:
		if Input.is_action_just_pressed("interact"):
			open_door()
		return
	nearby = null
	var best := INF
	if $Player.is_on_floor() and not $Player.seated:
		for obj in get_tree().get_nodes_in_group("smart_objects"):
			if obj.is_queued_for_deletion() or not obj.has_meta("kind"):
				continue
			var distance: float = $Player.global_position.distance_to(obj.global_position)
			var direction: Vector3 = $Player.position.direction_to(obj.global_position)
			var rank: float = distance-.39*direction.dot($Player.facing)-float(obj.get_meta("edge",0.))
			if rank<best and distance<float(obj.get_meta("range",1.84)):
				nearby = obj
				best = rank
	if not $Player.seated and $Player.is_on_floor() and (not nearby or nearby.get_meta("kind") not in ["panda","villager"]) and beach.explore(nearby==null):
		return
	if not $Player.seated and nearby==null:
		return
	var key: String = nearby.get_meta("kind") if nearby else ""
	if not Input.is_action_just_pressed("interact"):
		return
	if nearby and not $Player.seated and key not in SEATS:
		$Player.face((nearby.position-$Player.position).slide(Vector3.UP))
	if $Player.seated:
		$Player.stand()
	elif key=="ball":
		var direction: Vector3 = nearby.position-$Player.position
		for goal in get_tree().get_nodes_in_group("goals"):
			var to: Vector3 = goal.position-nearby.position
			if to.length()<9. and direction.slide(Vector3.UP).normalized().dot(to.slide(Vector3.UP).normalized())>.78:
				direction = to
				break
		games.kick(nearby,direction,"You")
		$Player.get_node("Model").shoot = 1.
	elif key=="guitar":
		$Player.get_node("Model").handle(nearby.get_node("Visual"),"guitar")
		games.tune([293.66,369.99,440.,587.33,440.,493.88])
		for villager in get_tree().get_nodes_in_group("villagers"):
			villager.listen(nearby)
	elif key=="apple":
		var fruit=nearby.get_node("Visual").duplicate()
		add_child(fruit)
		fruit.global_transform=nearby.get_node("Visual").global_transform
		$Player.get_node("Model").collect(fruit,"apple")
		games.tune([523.,659.])
		placed.erase(nearby)
		nearby.queue_free()
	elif key in SEATS:
		$Player.sit(nearby,nearby.get_meta("focus"))
	elif key in ["panda","villager"]:
		conversation.begin(nearby)
	elif riverbend and FOOD.uses(key):
		$Food.use(nearby)
	elif key=="campfire":
		$Player.get_node("Model").gesture("reach")
		nearby.get_meta("effect").toggle()
	elif key=="lantern":
		var lamp: OmniLight3D = nearby.get_meta("effect")
		$Player.get_node("Model").gesture("reach")
		lamp.visible = not lamp.visible


















func populate_commons() -> void:
	var props := [
		["campfire",29.6,3.2,0.],["log",27.3,3.3,PI*.5],["log",31.9,3.15,PI*.5],
		["guitar",28.1,4.58,0.],["bench",33.5,-2.9,0.],["picnic",34.1,1.8,0.],
		["flowers",25.1,-2.45,0.],["flowers",26.3,-2.5,0.],["flowers",25.7,-3.3,0.],
		["lantern",27.5,1.8,0.],["lantern",32.,1.85,0.],["crate",33.4,-3.9,0.],
		["bench",31.5,-3.9,0.],["apple",34.5,1.18,0.],["stool",28.2,5.1,0.],
		["flowers",33.1,3.9,0.],["flowers",35.2,-.3,0.],["mushrooms",24.9,3.6,0.]]
	for data in props:
		starter(data)
	if not extra_villagers:return
	var profiles := [
		{"id":"fox","name":"Rowan","start":Vector3(27.1,.04,2.5),
			"schedule":[["Exploring"],["Playing music"],["Campfire"],["Resting"]],
			"points":[Vector3(29,0,-.7),Vector3(28.1,0,3.4),Vector3(28,0,2.4),Vector3(27.3,0,4.)],
			"greetings":["Morning! I'm Rowan. I've been writing a song.","Want to play a tune together?","I love a crowd by the fire."],
			"chat":"Have you heard my new tune?","reply":"Let's make music!",
			"lines":{"Playing music":"A little tune for the village!","Campfire":"The fire gives me ideas.","Resting":"Even musicians need rest."}},
		{"id":"bear","name":"Bram","start":Vector3(32.7,.04,2.6),
			"schedule":[["Snack"],["Resting"],["Campfire"],["Resting"]],
			"points":[Vector3(33.7,0,1.),Vector3(32.4,0,2.6),Vector3(31.9,0,2.3),Vector3(32,0,4.)],
			"greetings":["I'm Bram. Lovely day for a picnic.","Slow down and enjoy the sunshine.","We could share a seat."],
			"chat":"How about a picnic?","reply":"That sounds peaceful.",
			"lines":{"Snack":"Time for a little snack.","Resting":"Just taking it easy.","Campfire":"A perfect spot to relax."}},
		{"id":"cat","name":"Clover","start":Vector3(25.7,.04,-1.1),
			"schedule":[["Gardening"],["Gardening"],["Chatting"],["Resting"]],
			"points":[Vector3(25.7,0,-1.5),Vector3(26.7,0,-1.6),Vector3(28,0,0),Vector3(31,0,-2.8)],
			"greetings":["Hi! I'm Clover. Look at these blossoms!","Can you plant some flowers with me?","Every garden needs a little care."],
			"chat":"Your garden looks lovely!","reply":"Oh, thank you!",
			"lines":{"Gardening":"These blooms are growing nicely.","Resting":"The garden can wait until morning."}},
		{"id":"owl","name":"Hazel","start":Vector3(32,.04,-2.35),
			"schedule":[["Reading"],["Exploring"],["Chatting"],["Reading"]],
			"points":[Vector3(32,0,-2.7),Vector3(30,0,0),Vector3(29.4,0,1.5),Vector3(33,0,-2.3)],
			"greetings":["I'm Hazel. Welcome to the island!","Have you tried creating a tiny lantern?","The village is full of little discoveries."],
			"chat":"What did you discover today?","reply":"How interesting!",
			"lines":{"Reading":"A quiet moment to think.","Exploring":"There is always more to discover."}}]
	for profile in profiles:
		var villager := CharacterBody3D.new()
		villager.name=profile.name
		villager.position=profile.start
		villager.set_script(preload("res://objects/villager.gd"))
		villager.profile=profile
		var model: Node3D = load("res://models/kit/"+profile.id+".glb").instantiate()
		model.name="Pip"
		villager.add_child(model)
		add_child(villager)