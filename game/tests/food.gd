extends SceneTree
## Gathering, cooking, gifts, the bag, supper for everyone and saving.
const Folk:=preload("res://riverbend/townsfolk.gd")
const Food:=preload("res://riverbend/food.gd")
var world
var player
var food
var failed:=false

func _initialize():run.call_deferred()

func frames(n):
	for i in n:await physics_frame

func check(ok:bool,note:String):
	if ok:return
	failed=true
	print("PROBLEM ",note)

func key(code:Key):
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	return event

func prop(kind:String):
	for p in get_nodes_in_group("props"):
		if p.get_meta("kind")==kind and p.position.x>83.:return p
	return null

func run():
	world=preload("res://riverbend/riverbend.tscn").instantiate()
	root.add_child(world)
	root.set_disable_input(true)
	player=world.get_node("Player")
	food=world.get_node("Food")
	var settings=world.get_node("WorldSettings")
	settings.choose("time",0)
	settings.choose("weather",0)
	player.position=Vector3(110,.05,9.8)
	await frames(30)
	world.get_node("Panda").scan(world.get_node("Panda").fields.bend)
	var cast:=[]
	for person in Folk.PEOPLE:cast.append(world.get_node(person.name))
	# The tables of names all agree.
	for row in food.RECIPES:check(food.INGREDIENTS.has(row[0]) and food.INGREDIENTS.has(row[1]) and food.DISHES.has(row[2]),"recipe %s"%[row])
	for id in food.DISHES:check(food.RECIPES.any(func(r):return r[2]==id) and world.KIT.has("dish_"+id),"dish "+id)
	for id in food.INGREDIENTS:check(food.RECIPES.any(func(r):return id in r) and food.SOURCES.values().any(func(s):return id in s) and world.KIT.has("food_"+id),"ingredient "+id)
	for npc in cast+[world.get_node("Panda")]:check(food.DISHES.has(food.FAVOURITE.get(npc.pattern,"")),npc.villager_name+" has a favourite")
	# Gather each kind once. It needs time to grow back.
	for kind in ["peach_stall","carrot_bed","tomato_bed","handcart","mushrooms"]:
		var at=prop(kind)
		check(at!=null and at.is_in_group("smart_objects"),"can use "+kind)
		for id in food.SOURCES[kind]:
			check(food.gather(at)==id and food.stock[id]==1,"gathers "+id)
			player.get_node("Model").put_away()
		check(food.gather(at)=="","%s needs to grow back"%kind)
		food.clock+=food.REGROW+1.
		check(food.gather(at)!="",kind+" grows back")
		player.get_node("Model").put_away()
	# Cook through the card, stirring well.
	var kitchen=world.get_node("Kitchen")
	var stove=prop("stove")
	player.position=stove.to_global(Vector3(-.7,.05,1.5))
	kitchen.open(stove)
	check(kitchen.visible and world.talking and not player.is_physics_processing(),"kitchen opens")
	await frames(20)
	kitchen.toggle("peach")
	check(not kitchen.go.visible,"one ingredient is not enough")
	kitchen.toggle("carrot")
	check(not kitchen.go.visible,"peach and carrot do not go together")
	kitchen.toggle("carrot")
	kitchen.toggle("flour")
	check(kitchen.go.visible and kitchen.name_label.text.begins_with("Something"),"a new dish is a surprise")
	var flour:int=food.stock.flour
	kitchen.press()
	check(kitchen.stage=="stir","stirring")
	for i in 3:
		for f in 400:
			await physics_frame
			if kitchen.pause<=0. and kitchen.stage=="stir" and kitchen.turn==i and kitchen.score()==2:break
		kitchen.press()
	await frames(75)
	check(kitchen.stage=="done" and kitchen.quality==2 and food.dishes.peach_pie==[0,0,1] and food.stock.flour==flour-1,"a splendid pie: %s %s"%[kitchen.stage,food.dishes.peach_pie])
	kitchen.press()
	await frames(2)
	check(not kitchen.visible and not world.talking and player.is_physics_processing(),"kitchen closes")
	# Missing every stir still makes food, and backing out costs nothing.
	check(food.cook("peach","berries",0)=="fruit_bowl" and food.count("fruit_bowl")==1,"a homely bowl")
	check(food.cook("peach","peach",2)=="" and food.cook("tomato","peach",2)=="","no recipe, no dish")
	var held:Dictionary=food.stock.duplicate()
	kitchen.open(stove)
	await frames(15)
	kitchen._input(key(KEY_ESCAPE))
	check(not kitchen.visible and food.stock==held,"backing out keeps everything")
	# A gift through a conversation.
	var rowan=world.get_node("Rowan")
	rowan.position=Vector3(108.,.04,9.8)
	player.position=Vector3(109.4,.05,9.8)
	rowan.affinity.clear()
	rowan.needs.hunger=40.
	world.conversation.begin(rowan)
	await frames(30)
	check(world.conversation.gift.visible,"a dish can be given")
	world.conversation._input(key(KEY_G))
	check(world.conversation.choosing and world.conversation.choices[0].text.contains("Peach pie"),"dishes are listed")
	world.conversation._input(key(KEY_1))
	check(food.count("peach_pie")==0 and rowan.affinity.player>=14 and rowan.needs.hunger>70. and world.conversation.words.text.contains("favourite"),"a favourite is loved: "+world.conversation.words.text)
	food.dishes.peach_pie=[1,0,0]
	check(food.give(rowan,"peach_pie").contains("full") and food.count("peach_pie")==1,"a full friend keeps it for later")
	await frames(60)
	world.conversation.finish()
	food.gifted.clear()
	check(food.give(world.get_node("Panda"),"peach_pie").contains("favourite"),"Pip can have one too")
	# The bag.
	var bag=player.get_node("Bag")
	food.dishes.berry_tart=[0,2,1]
	bag.open()
	check(bag.visible,"bag opens")
	bag.filter_items(1)
	check(bag.title.text=="Peach" and bag.amount_of(4)==food.stock.flour and not bag.eat_button.visible,"food tab")
	bag.filter_items(2)
	bag.select_item(1)
	check(bag.title.text=="Berry tart" and bag.eat_button.visible and not bag.share_button.visible,"dishes tab")
	bag.eat()
	check(food.dishes.berry_tart==[0,2,0] and not bag.visible,"Rabbit eats the best one")
	bag.open()
	check(bag.title.text=="Coral scallop","shells come first")
	bag.close()
	# Bruno cooks, then everyone comes to supper. One hour is a minute.
	var pip=world.get_node("Panda")
	pip.position=Vector3(105.,.04,3.)
	pip.choose()
	settings.choose("time",4)
	settings.choose("weather",0)
	settings.hour=15.6
	for npc in cast:npc.needs.hunger=55.
	player.position=Vector3(112.9,.05,11.)
	var cooked:=-1.
	var most:=0
	var early:=0
	for i in 60*60*5:
		await physics_frame
		if settings.weather!=0:settings.choose("weather",0)
		if food.menu!="" and cooked<0.:cooked=settings.hour
		most=maxi(most,food.diners.size())
		if food.hour()<food.SUPPER.x:early=maxi(early,food.diners.size())
		if settings.hour>19.9:break
	print("COOKED at ",cooked," MOST at supper ",most," of 11, ",food.menu)
	check(cooked>0. and cooked<17.1,"Bruno cooked in time")
	check(early==0,"nobody starts early")
	check(most>=9,"only %d came to supper"%most)
	for npc in cast:check(food.fed.has(npc.actor_id) and npc.needs.hunger>85.,"%s missed supper: %s %s %s"%[npc.villager_name,npc.activity,npc.position,npc.needs.hunger])
	check(food.diners.is_empty() and prop("supper_table").get_node("AffordanceComponent").users.is_empty() and prop("supper_table").get_node_or_null("Supper")==null,"supper is cleared away")
	# Rabbit brings a dish and joins in.
	settings.hour=17.6
	food.fed.clear()
	food.menu=""
	await frames(5)
	var table=prop("supper_table")
	player.position=table.position+Vector3(0,.05,2.4)
	check(food.can_share() and food.share("berry_tart") and food.guest=="berry_tart" and table.get_node("Supper").get_child_count()==3,"Rabbit's tart is on the table")
	player.sit(table,table.position)
	await frames(60)
	check(player.seated and absf(player.get_node("Model").global_position.distance_to(table.position)-1.44)<.4,"Rabbit has a stool")
	await frames(60*15)
	check(food.fed.has(&"player"),"Rabbit ate")
	player.stand()
	await frames(40)
	check(not player.seated,"Rabbit can leave")
	# Saves keep the bag. Damaged ones are refused.
	food.stock.tomato=7
	food.dishes.tomato_stew=[1,0,4]
	var snaps=world.get_node("Builder").snapshots
	snaps.directory="user://food_test"
	var name:String=snaps.save(world)
	food.clear_bag()
	check(snaps.restore(world,name) and food.stock.tomato==7 and food.dishes.tomato_stew==[1,0,4],"the bag returns")
	var data:Dictionary=snaps.read(name)
	data.erase("food")
	check(snaps.valid(world,data),"older saves still load")
	for bad in [{"stock":{"gold":1},"dishes":{},"known":[]},{"stock":{},"dishes":{"peach_pie":[1,2]},"known":[]},{"stock":{"peach":-3},"dishes":{},"known":[]},{"stock":{"peach":1.5},"dishes":{},"known":[]},[]]:
		check(not Food.valid(bad),"refused %s"%[bad])
	print("FAILED food" if failed else "PASS food")
	quit(int(failed))
