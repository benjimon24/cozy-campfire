extends RefCounted

const CharacterRig = preload("res://characters/chibi_rig.gd")

const DIRECTORY := "user://island_snapshots"
const BOOK := preload("res://notebook.gd")
const VERSION := 3
var directory := DIRECTORY

func files() -> Array[String]:
	var names: Array[String] = []
	var folder := DirAccess.open(directory)
	if not folder:
		return names
	for name in folder.get_files():
		if name.begins_with("island_") and name.ends_with(".json"):
			names.append(name)
	names.sort()
	names.reverse()
	return names

func coords(v: Vector3) -> Array:
	return [v.x,v.y,v.z]

func position_of(v: Array) -> Vector3:
	return Vector3(v[0],v[1],v[2])

# Riverbend extends the map past the cove. valid() sets this per world.
var east := 81.

func valid_position(value: Variant) -> bool:
	if not value is Array or value.size()!=3:
		return false
	for n in value:
		if not n is float and not n is int:
			return false
		if not is_finite(n) or absf(n)>east+1.:
			return false
	if value[2]< -12. and (value[0]<19. or value[0]>43.) and value[0]<82.:return false
	return value[0]>=-14 and value[0]<=east and value[1]>=-3 and value[1]<=20 and value[2]>=-30 and value[2]<=(12 if value[0]<82. else 14)

func capture(world) -> Dictionary:
	var player = world.get_node("Player")
	var panda = world.get_node("Panda")
	var camp = world.get_node("Campfire")
	var records := []
	for obj in world.placed:
		if not is_instance_valid(obj) or obj.is_queued_for_deletion():
			continue
		var key: String = obj.get_meta("kind")
		var spec: Dictionary = obj.get_meta("spec",{})
		var anchor: Vector3 = obj.get_meta("home",obj.position)
		anchor.y = world.get_node("River").works.height(anchor)
		var item := {"instance_id":obj.get_meta("id"),"base_id":key,"adjectives":spec.get("mods",[]),
			"phrase":spec.get("phrase",""),"origin":coords(anchor),"angle":obj.rotation.y}
		if spec.has("tree_form"):item.tree_form=spec.tree_form
		if key=="campfire":
			item["lit"]=obj.get_meta("effect").lit
		if key=="lantern":
			item["lit"]=obj.get_meta("effect").visible
		if key=="ball" and obj.position.y>.04 and not obj.has_meta("reset_at"):
			item["position"]=coords(obj.position)
		records.append(item)
	var fixtures := []
	var layout := {}
	for obj in world.get_node("Objects").get_children():
		if obj.has_meta("starter") and not obj.is_queued_for_deletion():
			var state := {"origin":coords(obj.position),"angle":obj.rotation.y}
			if obj.get_meta("kind")=="lantern":state.lit=obj.get_meta("effect").visible
			if obj.get_meta("kind")=="campfire":state.lit=obj.get_meta("effect").lit
			layout[obj.get_meta("starter")]=state
		if not obj.has_meta("id") and obj.get_meta("kind","")=="lantern":
			fixtures.append(obj.get_meta("effect").visible)
	var safe: Vector3 = player.climb_to if player.climbing else player.position
	return {"version":VERSION,"earthworks":world.get_node("River").works.snapshot(),"garden":{"layout":"terrace-1","tiles":world.get_node("River").garden.tiles.duplicate()},"terrain_seed":84920481,"placed_objects":records,
		"rabbit_outfit":player.get_node("Model").rig.worn.duplicate(),"pip_outfit":panda.rig.worn.duplicate(),
		"player":coords(safe),"swimming":player.swimming,"yaw":player.get_node("Model").rotation.y,
		"score":world.games.score,"dusk":camp.dusk,"fire":camp.lit,"lamp":camp.get_node("Lantern").visible,
		"home":world.home.duplicate(true),"seaside":world.beach.snapshot(),"food":world.get_node("Food").snapshot() if world.has_node("Food") else {},"shell_cove":true,"village":3,"editable_clearing":true,"starter_layout":layout,"fixtures":fixtures,"pip":coords(panda.position),"route":panda.route,
		"recent":world.get_node("Builder").recent.duplicate()}

func save(world,backup := false) -> String:
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))!=OK:
		return ""
	var now := Time.get_datetime_string_from_system().replace(":","-").replace("T","_")
	var stem := "island_"+now+("_backup" if backup else "")
	var name := stem+".json"
	var suffix := 1
	while FileAccess.file_exists(directory.path_join(name)):
		name = stem+"_%03d.json"%suffix
		suffix+=1
	var path := directory.path_join(name)
	var file := FileAccess.open(path+".pending",FileAccess.WRITE)
	if not file:
		return ""
	file.store_string(JSON.stringify(capture(world),"  "))
	file.flush()
	var result := file.get_error()
	file.close()
	if result!=OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".pending"),ProjectSettings.globalize_path(path))!=OK:
		return ""
	return name

func read(name: String) -> Dictionary:
	if name not in files():
		return {}
	var file := FileAccess.open(directory.path_join(name),FileAccess.READ)
	if not file or file.get_length()>8000000:
		return {}
	var raw = JSON.parse_string(file.get_as_text())
	if raw is Dictionary:
		return raw
	return {}

func valid_anchor(world,value:Variant,terrain:Dictionary)->bool:
	if not valid_position(value):return false
	var p:=position_of(value)
	var river=world.get_node("River")
	if p.z< -10. and p.x<82. and river.garden.cell(p)=="":return false
	var expected:float=river.garden.height(p)+river.works.RISE*terrain.get(river.works.cell(p),0)
	return is_equal_approx(p.y,expected)

func valid(world,data: Dictionary) -> bool:
	east=137. if world.riverbend else 81.
	if not world.beach.valid(data.get("seaside",{})):return false
	if not world.FOOD.valid(data.get("food",{})):return false
	if (data.get("version")!=1 and data.get("version")!=2 and data.get("version")!=VERSION) or data.get("terrain_seed")!=84920481:
		return false
	var terrain:Dictionary={}
	if data.version==VERSION:
		var decoded:Dictionary=world.get_node("River").works.decode(data.get("earthworks"))
		if decoded.is_empty():return false
		terrain=decoded.levels
	if data.version>=2:
		var patch=data.get("garden")
		if not patch is Dictionary or patch.get("layout")!="terrace-1" or not world.get_node("River").garden.valid(patch.get("tiles")):return false
	for key in ["rabbit_outfit","pip_outfit"]:
		if data.has(key) and not CharacterRig.valid_outfit(data[key]):return false
	if not valid_position(data.get("player")) or not valid_position(data.get("pip")):
		return false
	for field in ["yaw","score","route"]:
		if not data.get(field) is float and not data.get(field) is int:
			return false
		if not is_finite(data[field]):
			return false
	for field in ["swimming","dusk","fire","lamp"]:
		if not data.get(field) is bool:
			return false
	if not data.get("fixtures") is Array or not data.get("recent") is Array:
		return false
	for light in data.fixtures:
		if not light is bool:
			return false
	for phrase in data.recent:
		if not phrase is String or phrase.length()>50:
			return false
	if not data.get("placed_objects") is Array or data.placed_objects.size()>4096:
		return false
	if not preload("res://interior.gd").valid(data.get("home",{})):return false
	if data.has("starter_layout"):
		if not data.starter_layout is Dictionary:return false
		for id in data.starter_layout:
			var state=data.starter_layout[id]
			if not world.starters.has(id) or not state is Dictionary or not valid_anchor(world,state.get("origin"),terrain):return false
			if not state.get("angle") is float and not state.get("angle") is int:return false
			if not is_finite(state.angle) or not state.get("lit",true) is bool:return false
	var ids := {}
	for row in data.placed_objects:
		if not row is Dictionary or not row.get("base_id") is String or not world.KIT.has(row.base_id):
			return false
		if not row.get("instance_id") is String or ids.has(row.instance_id):
			return false
		ids[row.instance_id]=true
		if not valid_anchor(world,row.get("origin"),terrain) or not row.get("phrase") is String:
			return false
		if not row.get("angle") is float and not row.get("angle") is int:
			return false
		if not is_finite(row.angle) or not row.get("lit",true) is bool:
			return false
		if row.has("position") and not valid_position(row.position):
			return false
		if row.has("tree_form"):
			if row.tree_form=="Cottage":return false
			if not row.tree_form is String or not world.get_node("River").tree_shapes.has(row.tree_form):return false
			if row.phrase!="" or not world.starters.has(row.tree_form) or world.starters[row.tree_form][0]!=row.base_id:return false
		if row.phrase!="":
			var parsed := BOOK.parse(row.phrase)
			if parsed.get("key")!=row.base_id:
				return false
	return true

# Outline of an object on the ground, for spotting overlaps.
func plot(world,p:Vector3,key:String,yaw:float,spec:={})->PackedVector2Array:
	var size:Vector3=world.footprint(key,spec)*.5
	var core:Vector3=world.middle(p,key,yaw,spec)
	var out:=PackedVector2Array()
	for corner in [Vector3(-size.x,0,-size.z),Vector3(size.x,0,-size.z),Vector3(size.x,0,size.z),Vector3(-size.x,0,size.z)]:
		var q:Vector3=core+Basis(Vector3.UP,yaw)*corner
		out.append(Vector2(q.x,q.z))
	return out

# Pieces added in an update give way to whatever the player already built there.
func make_room(world,arrivals:Array,data:Dictionary)->void:
	var taken:Array[PackedVector2Array]=[]
	for obj in world.placed:taken.append(plot(world,obj.position,obj.get_meta("kind"),obj.rotation.y,obj.get_meta("spec",{})))
	for obj in world.get_node("Objects").get_children():
		var id:String=obj.get_meta("starter","")
		if id=="" or obj in arrivals or obj.position.is_equal_approx(world.starters[id][1]):continue
		taken.append(plot(world,obj.position,obj.get_meta("kind"),obj.rotation.y,obj.get_meta("spec",{})))
	for who in [data.player,data.pip]:
		var p:=position_of(who)
		taken.append(PackedVector2Array([Vector2(p.x-.4,p.z-.4),Vector2(p.x+.4,p.z-.4),Vector2(p.x+.4,p.z+.4),Vector2(p.x-.4,p.z+.4)]))
	for obj in arrivals:
		var own:=plot(world,obj.position,obj.get_meta("kind"),obj.rotation.y)
		var clear:=is_equal_approx(world.get_node("River").works.height(obj.position),obj.position.y)
		for other in taken:
			if not Geometry2D.intersect_polygons(own,other).is_empty():clear=false
		if not clear:world.remove_prop(obj,false)

func restore(world,name: String) -> bool:
	var data := read(name)
	if not valid(world,data):
		return false
	if save(world,true)=="":
		return false
	var player = world.get_node("Player")
	var panda = world.get_node("Panda")
	var camp = world.get_node("Campfire")
	if player.seated:
		player.stand()
		player.update_seat(2.)
	world.get_node("Builder").cancel_edit()
	world.history.clear()
	world.get_node("River").garden.restore(data.garden.tiles if data.version>=2 else {})
	var works=world.get_node("River").works
	works.restore(works.decode(data.earthworks) if data.version==VERSION else {"levels":{},"links":{},"finishes":{}})
	world.beach.restore(data.get("seaside",{}))
	if world.has_node("Food"):world.get_node("Food").restore(data.get("food",{}))
	world.home=data.get("home",{}).duplicate(true)
	# A seat in use cannot be replaced, so everyone stands first.
	for villager in world.get_tree().get_nodes_in_group("villagers"):villager.rise()
	for obj in world.get_node("Objects").get_children():
		if obj.has_meta("starter"):world.remove_prop(obj,false)
	var arrivals:=[]
	for id in world.starters:
		var new_beach_item:bool=not data.get("shell_cove",false) and world.starters[id][1].x>41.
		if id=="SandFort" and not data.has("seaside"):new_beach_item=true
		var new_garden_item:bool=data.version==1 and world.starters[id][1].z< -10.
		# Village pieces added since this file was saved. Buildings were once fixed scenery.
		var kind:String=world.starters[id][0]
		var new_village_item:bool=world.VILLAGE.ITEMS.has(kind) and int(data.get("village",0))<int(world.VILLAGE.ITEMS[kind].get("since",1))
		if not new_garden_item and not new_beach_item and not new_village_item and id!="Cottage" and data.has("starter_layout") and not data.starter_layout.has(id) and (data.get("editable_clearing")==true or not world.get_node("River").forms.has(id)):continue
		var default_prop: Array=world.starters[id]
		var saved: Dictionary=data.get("starter_layout",{}).get(id,{})
		var pos: Vector3=position_of(saved.origin) if saved.has("origin") else default_prop[1]
		var obj=world.spawn(default_prop[0],pos,saved.get("angle",default_prop[2]),default_prop[3] if default_prop.size()>3 else {})
		world.register_fixture(obj,id)
		if new_village_item and world.VILLAGE.ITEMS[kind].get("since",1)>1:arrivals.append(obj)
		if id=="Firepit" and not saved.has("lit"):saved.lit=data.fire
		if id=="CampLamp" and not saved.has("lit"):saved.lit=data.lamp
		if default_prop[0]=="lantern":obj.get_meta("effect").visible=saved.get("lit",true)
		if default_prop[0]=="campfire" and obj.get_meta("effect").lit!=saved.get("lit",true):
			obj.get_meta("effect").toggle()
	for obj in world.placed:
		world.get_node("Objects").remove_child(obj)
		obj.queue_free()
	world.placed.clear()
	for row in data.placed_objects:
		var spec := {} if row.phrase=="" else BOOK.parse(row.phrase)
		if row.has("tree_form"):spec.tree_form=row.tree_form
		var obj = world.spawn(row.base_id,position_of(row.origin),row.angle,spec)
		obj.set_meta("id",row.instance_id)
		world.placed.append(obj)
		if row.base_id=="campfire" and not row.get("lit",true):
			obj.get_meta("effect").toggle()
		if row.base_id=="lantern":
			obj.get_meta("effect").visible=row.get("lit",true)
		if row.base_id=="ball" and row.has("position"):
			obj.position=position_of(row.position)
			obj.set_meta("cooldown",world.games.clock+1.)
	make_room(world,arrivals,data)
	for rig in [player.get_node("Model").rig,panda.rig]:
		rig.worn=data.get(rig.species+"_outfit",CharacterRig.outfit(rig.species)).duplicate()
		rig.refresh()
	player.position=position_of(data.player)
	player.velocity=Vector3.ZERO
	player.pending_jump=false
	player.climbing=false
	player.swimming=data.swimming
	player.get_node("Model").rotation.y=data.yaw
	player.facing=Vector3.FORWARD.rotated(Vector3.UP,data.yaw)
	panda.position=position_of(data.pip)
	panda.route=posmod(int(data.route),panda.STOPS.size())
	panda.pause=1.4
	panda.hello=0.
	panda.dirty=true
	panda.interest=null
	panda.message.text=""
	world.games.score=int(data.score)
	world.games.last_goal_time=-100.
	camp.dusk=data.dusk
	camp.amount=float(data.dusk)
	camp.set_sky(camp.amount)
	world.update_clearing()
	var idx := 0
	for obj in world.get_node("Objects").get_children():
		if obj.get_meta("starter","")!="CampLamp" and not data.has("starter_layout") and not obj.has_meta("id") and obj.get_meta("kind","")=="lantern" and idx<data.fixtures.size():
			obj.get_meta("effect").visible=data.fixtures[idx]
			idx+=1
	world.get_node("Builder").recent.assign(data.recent)
	return true