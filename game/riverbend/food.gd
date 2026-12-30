extends Node
## Ingredients, dishes and the shared supper.
## Pebble's beds, Tilly's stall and Barley's flour fill the larder. Bruno cooks
## from it in the afternoon and everyone eats together once a day. Rabbit can
## gather, cook on the same stove, bring a dish to supper or give one away.
const KIT:=preload("res://riverbend/kit.gd")
const INGREDIENTS:={
	"peach":{"name":"Peach","info":"Soft, sweet and a little fuzzy. From Tilly's stall."},
	"berries":{"name":"Berries","info":"A punnet of reds and blues from Tilly's stall."},
	"carrot":{"name":"Carrot","info":"Pulled fresh from the carrot bed."},
	"tomato":{"name":"Tomato","info":"Warm from the sun in the tomato bed."},
	"flour":{"name":"Flour","info":"Barley brings it by the cart. Bruno always has more."},
	"mushroom":{"name":"Mushroom","info":"Grows in the shade under the trees."},
}
const DISHES:={
	"peach_pie":{"name":"Peach pie","info":"Golden lattice over warm peaches."},
	"berry_tart":{"name":"Berry tart","info":"A crisp shell heaped with berries."},
	"carrot_soup":{"name":"Carrot soup","info":"Smooth and bright, with a swirl of cream."},
	"tomato_stew":{"name":"Tomato stew","info":"Slow and bubbly, straight from the copper pot."},
	"mushroom_toast":{"name":"Mushroom toast","info":"Buttery mushrooms on thick toast."},
	"fruit_bowl":{"name":"Fruit bowl","info":"The best of the stall in one bowl."},
}
## Two ingredients make a dish.
const RECIPES:=[
	["peach","flour","peach_pie"],["berries","flour","berry_tart"],["peach","berries","fruit_bowl"],
	["carrot","mushroom","carrot_soup"],["carrot","flour","carrot_soup"],
	["tomato","carrot","tomato_stew"],["tomato","mushroom","tomato_stew"],["mushroom","flour","mushroom_toast"],
]
const QUALITY:=["Homely","Tasty","Splendid"]
const SOURCES:={"peach_stall":["peach","berries"],"carrot_bed":["carrot"],"tomato_bed":["tomato"],"handcart":["flour"],"bakery":["flour"],"mushrooms":["mushroom"]}
## Four hours of village time.
const REGROW:=240.
const FAVOURITE:={"squirrel":"fruit_bowl","sheep":"berry_tart","dog":"tomato_stew","fox":"peach_pie","raccoon":"mushroom_toast","cat":"berry_tart","bear":"carrot_soup","bird":"fruit_bowl","penguin":"carrot_soup","owl":"mushroom_toast","pip":"peach_pie"}
const CHORES:={"penguin":["carrot","tomato"],"squirrel":["peach","berries"],"dog":["flour"],"raccoon":["mushroom"]}
const COOK:=Vector2(15.4,17.1)
const SUPPER:=Vector2(17.4,19.3)
const CHEF:="bear"
## Between two dishes from Rabbit, a villager needs some time.
const FULL:=480.
const MOST:=99
const TALK:=["Pass the bread?","This is the best part of the day.","Who wants seconds?","Room for one more!","Careful, it's hot!","Same again tomorrow?","I could eat this every night.","Tell the one about the wagon!"]
@onready var world=get_parent()
@onready var player=world.get_node("Player")
var kitchen:=preload("res://riverbend/kitchen.gd").new()
var stock:={}
## Dish -> how many of each quality.
var dishes:={}
var known:={}
var larder:={}
var clock:=0.
var ripe:={}
var gifted:={}
var menu:=""
var last:=""
var fed:={}
var booked:={}
var diners:={}
var guest:=""
var chatter:=3.
var bites:=0
var bite:=0.
var steaming:={}
var pictures:={}
var rng:=RandomNumberGenerator.new()

func _ready()->void:
	rng.seed=83
	clear_bag()
	for id in INGREDIENTS:larder[id]=2
	kitchen.food=self
	kitchen.name="Kitchen"
	world.add_child.call_deferred(kitchen)

func clear_bag()->void:
	for id in INGREDIENTS:stock[id]=0
	for id in DISHES:dishes[id]=[0,0,0]
	known.clear()

func hour()->float:
	var settings=world.get_node("WorldSettings")
	return settings.hour if settings.time_auto else [13.,18.6,0.,6.][settings.time]

static func model(key:String)->Node3D:
	var art:Node3D=load("res://models/riverbend/%s.glb"%key).instantiate()
	KIT.dress(art,key)
	return art

static func model_name(id:String)->String:
	return ("food_" if INGREDIENTS.has(id) else "dish_")+id

static func title(id:String)->String:
	return INGREDIENTS[id].name if INGREDIENTS.has(id) else DISHES[id].name

# ---- Gathering

static func uses(kind:String)->bool:
	return SOURCES.has(kind) or kind=="stove"

func use(prop:Node3D)->void:
	if prop.get_meta("kind")=="stove":kitchen.open(prop)
	else:gather(prop)

func gather(prop:Node3D)->String:
	for id in SOURCES[prop.get_meta("kind")]:
		var key:="%d:%s"%[prop.get_instance_id(),id]
		if ripe.get(key,-1.)>clock or stock[id]>=MOST:continue
		ripe[key]=clock+REGROW
		stock[id]+=1
		var item:=model("food_"+id)
		world.add_child(item)
		item.global_position=player.global_position+player.facing.normalized()*.72+Vector3.UP*.35
		player.get_node("Model").collect(item,"apple")
		world.games.tune([523.,659.])
		world.beach.note(INGREDIENTS[id].name+"!")
		return id
	player.get_node("Model").gesture("reach")
	world.beach.note("Nothing ripe yet.")
	return ""

# ---- Cooking

static func recipe(a:String,b:String)->String:
	for row in RECIPES:
		if (row[0]==a and row[1]==b) or (row[0]==b and row[1]==a):return row[2]
	return ""

func cook(a:String,b:String,quality:int)->String:
	var dish:=recipe(a,b)
	if dish=="" or a==b or stock[a]<1 or stock[b]<1:return ""
	stock[a]-=1
	stock[b]-=1
	dishes[dish][clampi(quality,0,2)]=mini(MOST,dishes[dish][clampi(quality,0,2)]+1)
	known[dish]=true
	return dish

func count(dish:String)->int:
	return dishes[dish][0]+dishes[dish][1]+dishes[dish][2]

func has_dishes()->bool:
	return DISHES.keys().any(func(id):return count(id)>0)

# The best one goes first. -1 when there is none.
func take(dish:String)->int:
	for quality in [2,1,0]:
		if dishes[dish][quality]>0:
			dishes[dish][quality]-=1
			return quality
	return -1

func steam(prop:Node3D,seconds:float)->void:
	if not is_instance_valid(prop):return
	var puffs=prop.get_node_or_null("Steam")
	if puffs==null:
		puffs=KIT.smoke(Vector3(-.96,1.25,.14),.42)
		puffs.name="Steam"
		puffs.preprocess=0.
		puffs.lifetime=2.6
		puffs.amount=7
		puffs.emitting=false
		prop.add_child(puffs)
	puffs.emitting=true
	steaming[prop]=clock+seconds

# ---- Gifts

func full(npc)->bool:
	return gifted.has(npc.actor_id) and clock-gifted[npc.actor_id]<FULL

## Hands a dish over. Returns what they say, with the feeling in brackets.
func give(npc,dish:String)->String:
	if full(npc):return "[Bow]I'm still full from the last one! Save it for supper."
	var quality:=take(dish)
	if quality<0:return ""
	gifted[npc.actor_id]=clock
	var kind:String=FAVOURITE.get(npc.pattern,"")
	var loved:=kind==dish
	var points:=4+quality*2+(6 if loved else 0)
	if npc.get("affinity")!=null:npc.affinity["player"]=mini(100,npc.affinity.get("player",0)+points)
	if npc.get("needs")!=null:npc.needs.hunger=minf(100.,npc.needs.hunger+35.)
	if npc.get("mood"):npc.mood.feel(.22 if loved else .12)
	hand_over(npc,dish)
	var name:String=DISHES[dish].name.to_lower()
	if loved:return "[Love]%s! My very favourite! How did you know?"%DISHES[dish].name
	return [ "[Happy]A %s? For me? That's so kind."%name,"[Delight]Ooh, %s! It smells wonderful."%name,"[Clap]This %s is splendid! You made this?"%name][quality]

func hand_over(npc,dish:String)->void:
	var item:=model("dish_"+dish)
	world.add_child(item)
	var toward:Vector3=(npc.global_position-player.global_position).slide(Vector3.UP).normalized()
	item.global_position=player.global_position+toward*.58+Vector3.UP*.80
	item.scale=Vector3.ONE*.2
	player.get_node("Model").rig.play_action("read",1.1)
	var end:Vector3=npc.global_position-toward*.62+Vector3.UP*.80
	var t:=item.create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(item,"scale",Vector3.ONE*.95,.25)
	t.tween_interval(.3)
	t.tween_property(item,"global_position",end,.6)
	t.tween_interval(1.5)
	t.tween_property(item,"scale",Vector3.ONE*.02,.3)
	t.tween_callback(item.queue_free)

## Rabbit eats a dish from the bag.
func hold_dish(dish:String)->void:
	var rabbit=player.get_node("Model")
	var item:=model("dish_"+dish)
	rabbit.add_child(item)
	item.position=Vector3(0,.70,-.56)
	item.scale=Vector3.ONE*.05
	rabbit.rig.play_action("eat",1.7)
	var t:=item.create_tween().set_trans(Tween.TRANS_SINE)
	t.tween_property(item,"scale",Vector3.ONE*.72,.25)
	t.tween_interval(1.1)
	t.tween_property(item,"scale",Vector3.ONE*.02,.25)
	t.tween_callback(func():rabbit.rig.react("Cozy"))
	t.tween_callback(item.queue_free)

# ---- Supper

func tables()->Array:
	return get_tree().get_nodes_in_group("props").filter(func(p):return p.get_meta("kind","")=="supper_table" and p.position.x>83. and not p.is_queued_for_deletion())

func supper()->bool:
	return hour()>=SUPPER.x and hour()<SUPPER.y

func place_at(table:Node3D,slot:int)->Vector3:
	return table.position+table.basis*table.get_node("AffordanceComponent").places[slot]

## Finds a free place for someone who has not eaten yet and sends them there.
func invite(body)->bool:
	booked.erase(body)
	if not supper() or fed.has(body.actor_id):return false
	var best:={}
	var least:=INF
	for table in tables():
		var seats=table.get_node("AffordanceComponent")
		for slot in seats.capacity:
			if seats.positions.values().has(slot) or booked.values().any(func(b):return b.table==table and b.slot==slot):continue
			var seat:=place_at(table,slot)
			var stand:Vector3=seat+(seat-table.position).slide(Vector3.UP).normalized()*.80
			if not body.get_parent().get_node("River").walkable(stand,Vector2(.39,.39)):continue
			# A table with company is worth a few more steps.
			var cost:float=body.position.distance_to(stand)-.8*(seats.users.size()+booked.values().filter(func(b):return b.table==table).size())
			# Far stools fill first, so faces show and the near one is left for Rabbit.
			cost+=1.6*maxf(0.,seat.z-table.position.z)
			if cost<least:
				least=cost
				best={"table":table,"slot":slot,"stand":stand}
	if best.is_empty():return false
	booked[body]=best
	body.destination=world.get_node("River").ground(best.stand)
	return true

func arrive(body)->bool:
	var place:Dictionary=booked.get(body,{})
	booked.erase(body)
	if place.is_empty() or not is_instance_valid(place.table) or body.position.distance_to(place.stand)>1.3:return false
	if not body.take_seat(place.table,999.,false,place.slot):return false
	diners[body]={"table":place.table,"time":0.,"next":rng.randf_range(1.6,3.4),"done":0.}
	body.pause=0.
	return true

func dining(body)->bool:
	return diners.has(body)

func cooks(body)->bool:
	return menu=="" and body.pattern==CHEF and hour()>=COOK.x and hour()<COOK.y and not range_stove().is_empty()

func range_stove()->Array:
	return get_tree().get_nodes_in_group("props").filter(func(p):return p.get_meta("kind","")=="stove" and p.position.x>83.)

func cook_spot()->Vector3:
	var stove:Node3D=range_stove()[0]
	return world.get_node("River").ground(stove.to_global(Vector3(-.75,0,1.35)))

func chore(id:String)->void:
	for item in CHORES.get(id,[]):larder[item]=mini(6,larder[item]+1)

# Whatever the larder can manage, and not the same as yesterday.
func serve()->String:
	var able:=RECIPES.filter(func(r):return larder[r[0]]>0 and larder[r[1]]>0)
	var fresh:=able.filter(func(r):return r[2]!=last)
	if not fresh.is_empty():able=fresh
	if able.is_empty():menu="carrot_soup"
	else:
		var row:Array=able[rng.randi_range(0,able.size()-1)]
		larder[row[0]]-=1
		larder[row[1]]-=1
		menu=row[2]
	last=menu
	return menu

func near_table()->Node3D:
	for table in tables():
		if table.position.distance_to(player.position)<4.2:return table
	return null

func can_share()->bool:
	return supper() and guest=="" and near_table()!=null

## Rabbit's own dish joins the table.
func share(dish:String)->bool:
	if not can_share():return false
	var quality:=take(dish)
	if quality<0:return false
	guest=dish
	lay()
	player.get_node("Model").gesture("reach")
	var spoke:=false
	for body in diners:
		if body.get("affinity")!=null:body.affinity["player"]=mini(100,body.affinity.get("player",0)+2+quality)
		if body.get("mood"):body.mood.feel(.12)
		body.rig.react("Love" if FAVOURITE.get(body.pattern,"")==dish else "Clap")
		if not spoke:
			spoke=true
			body.message.text="Rabbit made %s!"%DISHES[dish].name.to_lower()
			diners[body].quiet=3.
	return true

# Bowls and dishes appear on every table while supper is out.
func lay()->void:
	for table in tables():
		var spread=table.get_node_or_null("Supper")
		if spread:
			table.remove_child(spread)
			spread.queue_free()
		if menu=="" :continue
		spread=Node3D.new()
		spread.name="Supper"
		table.add_child(spread)
		spread.add_child(model("supper_bowls"))
		for row in [[menu,Vector3(-.34,.812,.10)],[guest,Vector3(.02,.812,-.40)]]:
			if row[0]=="":continue
			var dish:=model("dish_"+row[0])
			dish.position=row[1]
			spread.add_child(dish)

func clear_away()->void:
	for table in tables():
		var spread=table.get_node_or_null("Supper")
		if spread:
			table.remove_child(spread)
			spread.queue_free()

var laid:=false
func _physics_process(dt:float)->void:
	clock+=dt
	for prop in steaming.keys():
		if clock<steaming[prop]:continue
		if is_instance_valid(prop):prop.get_node("Steam").emitting=false
		steaming.erase(prop)
	if player.position.x<58. and diners.is_empty():return
	var now:=hour()
	if now<COOK.x or now>21.:
		fed.clear()
		if diners.is_empty() and menu!="":
			menu=""
			guest=""
	# Supper never fails. If nobody cooked, someone brought a pot from home.
	if supper() and menu=="":serve()
	var out:=menu!="" and now>=COOK.y and now<20.2 and (supper() or not diners.is_empty())
	if out and world.get_node("WorldSettings").time_auto==false and diners.is_empty() and fed.size()>=get_tree().get_nodes_in_group("villagers").filter(func(n):return n.position.x>83.).size():out=false
	if out!=laid:
		laid=out
		if out:lay()
		else:clear_away()
	# Close enough is there. The last step can be blocked by a neighbour, and
	# someone waiting between the tables keeps everyone else from getting past.
	for body in booked.keys():
		if not is_instance_valid(body):booked.erase(body)
		elif body.pause<=0. and not is_instance_valid(body.seat) and "Supper" in [body.get("activity"),body.get("routine")] and body.position.distance_to(booked[body].stand)<.75:
			body.path.clear()
			if not arrive(body):body.pause=.6
	for body in diners.keys():dine(body,dt)
	chatter-=dt
	if chatter<=0. and not diners.is_empty():
		chatter=rng.randf_range(4.,7.)
		talk()
	rabbit_eats(dt)

func dine(body,dt:float)->void:
	if not is_instance_valid(body) or not is_instance_valid(body.seat):
		diners.erase(body)
		return
	var d:Dictionary=diners[body]
	if body.hello<=0.:body.face((d.table.position-place_at(d.table,d.table.get_node("AffordanceComponent").slot(body.actor_id))).slide(Vector3.UP),dt*.8)
	if world.talking and not body.is_physics_processing():return
	d.time+=dt
	if d.has("quiet"):
		d.quiet-=dt
		if d.quiet<=0.:
			d.erase("quiet")
			body.message.text=""
	if d.done>0.:
		d.done-=dt
		if d.done<=0.:
			body.message.text=""
			body.seat_timer=0.
			diners.erase(body)
		return
	d.next-=dt
	if d.next<=0. and body.rig.action_time<=0.:
		d.next=rng.randf_range(2.6,4.6)
		body.rig.play_action("eat",1.5)
		if body.get("brain"):
			body.brain.add("hunger",16.)
			body.brain.add("social",5.)
			body.brain.add("comfort",4.)
	var auto:bool=world.get_node("WorldSettings").time_auto
	if d.time>24. and (hour()>=SUPPER.y-.35 or hour()<SUPPER.x or (not auto and d.time>48.)):finish(body,d)

func finish(body,d:Dictionary)->void:
	fed[body.actor_id]=true
	d.done=2.6
	var loved:bool=FAVOURITE.get(body.pattern,"") in [menu,guest]
	body.rig.react("Love" if loved else ["Cozy","Happy","Stretch"][rng.randi_range(0,2)])
	body.message.text="%s is my favourite!"%DISHES[FAVOURITE[body.pattern]].name if loved else ["That was lovely.","Full to the ears!","Thank you, Bruno!" if body.pattern!=CHEF else "Glad you liked it!"][rng.randi_range(0,2)]
	if body.get("brain"):
		body.needs.hunger=maxf(body.needs.hunger,94.)
		body.mood.feel(.16 if loved else .1)
		# Eating together is how friends are made.
		for other in diners:
			if other!=body and diners[other].table==d.table:body.affinity[other.actor_id]=mini(100,body.affinity.get(other.actor_id,0)+1)
		if player.seated and player.log_seat==d.table:body.affinity["player"]=mini(100,body.affinity.get("player",0)+2)

# One person talks at a time and a neighbour answers.
func talk()->void:
	var free:=diners.keys().filter(func(b):return diners[b].done<=0. and b.rig.action_time<=0. and b.hello<=0.)
	if free.is_empty():return
	var speaker=free[rng.randi_range(0,free.size()-1)]
	speaker.message.text="Mmm, %s!"%DISHES[menu].name.to_lower() if rng.randf()<.3 and menu!="" else TALK[rng.randi_range(0,TALK.size()-1)]
	diners[speaker].quiet=2.8
	speaker.rig.hear_line()
	for other in free:
		if other!=speaker and diners[other].table==diners[speaker].table:
			other.rig.react(["Giggle","Agree","Happy"][rng.randi_range(0,2)])
			break

# Sit with everyone and Rabbit tucks in too.
func rabbit_eats(dt:float)->void:
	if not player.seated or player.sit_pose<.95 or not laid or fed.has(&"player") or player.log_seat.get_meta("kind","")!="supper_table":
		bites=0
		bite=1.2
		return
	bite-=dt
	if bite>0.:return
	bite=2.9
	bites+=1
	player.get_node("Model").rig.play_action("eat",1.5)
	if bites>=5:
		fed[&"player"]=true
		player.get_node("Model").rig.react("Cozy")

# ---- Pictures for menus, drawn once each

func picture(id:String)->Texture2D:
	if pictures.has(id):return pictures[id]
	var view:=SubViewport.new()
	view.own_world_3d=true
	view.transparent_bg=true
	view.size=Vector2i(240,216)
	view.msaa_3d=Viewport.MSAA_4X
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(view)
	var art:=model(model_name(id))
	view.add_child(art)
	# The horizon bends everything away from Rabbit, pictures included. Pose there.
	var here:Vector3=player.global_position
	art.position=here
	var bounds:=AABB()
	for m in KIT.seen(art):bounds=bounds.merge(m.transform*m.get_aabb())
	var lens:=Camera3D.new()
	lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	lens.size=maxf(bounds.size.y+bounds.size.z*.5,bounds.size.x*.95)*1.12
	view.add_child(lens)
	lens.position=here+bounds.get_center()+Vector3(0,2.6,4.)
	lens.look_at(here+bounds.get_center())
	lens.environment=Environment.new()
	lens.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	lens.environment.ambient_light_color=Color("fff0dc")
	lens.environment.ambient_light_energy=.5
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-48,-30,0)
	sun.light_energy=1.05
	view.add_child(sun)
	pictures[id]=view.get_texture()
	return pictures[id]

# ---- Saving. The bag belongs to an island. The larder belongs to the village.

func snapshot()->Dictionary:
	return {"stock":stock.duplicate(),"dishes":dishes.duplicate(true),"known":known.keys()}

static func whole(value:Variant)->bool:
	return (value is float or value is int) and is_finite(value) and value==floor(value) and value>=0 and value<=MOST

static func valid(data:Variant)->bool:
	if not data is Dictionary:return false
	if data.is_empty():return true
	if not data.get("stock") is Dictionary or not data.get("dishes") is Dictionary or not data.get("known") is Array:return false
	for id in data.stock:
		if not INGREDIENTS.has(id) or not whole(data.stock[id]):return false
	for id in data.dishes:
		if not DISHES.has(id) or not data.dishes[id] is Array or data.dishes[id].size()!=3 or not data.dishes[id].all(whole):return false
	for id in data.known:
		if not id is String or not DISHES.has(id):return false
	return true

func restore(data:Dictionary)->void:
	clear_bag()
	for id in data.get("stock",{}):stock[id]=int(data.stock[id])
	for id in data.get("dishes",{}):dishes[id]=data.dishes[id].map(func(n):return int(n))
	for id in data.get("known",[]):known[id]=true
	# Everyone stood up for the load. Supper starts over.
	diners.clear()
	booked.clear()
	ripe.clear()
	steaming.clear()
	laid=false
