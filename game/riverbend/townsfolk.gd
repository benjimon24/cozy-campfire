extends "res://objects/villager.gd"
## Riverbend villagers. Each walks a round of stops in the village, greets
## neighbours on the way and sleeps on their feet by a favourite spot at night.
## They share Pip's walking grid, so the village is scanned once.
const Moods:=preload("res://riverbend/moods.gd")
const Brain:=preload("res://riverbend/brain.gd")
const HOMEWARD:=22.
const PEOPLE:=[
	{"id":"squirrel","name":"Tilly","start":Vector3(102.9,0,-6.6),
		"stops":[
			{"at":Vector3(102.9,0,-6.6),"look":Vector3(104.8,0,-8.2),"act":"reach","line":"Ripest ones at the front!"},
			{"at":Vector3(106.6,0,-6.3),"look":Vector3(104.8,0,-8.2),"act":"sniff","line":"Mmm. Peaches."},
			{"at":Vector3(109.2,0,-6.2),"look":Vector3(108.3,0,-8.2),"act":"sniff","line":"What a lovely bunch!"},
			{"at":Vector3(96.6,0,4.4),"look":Vector3(94,0,3.4),"act":"","line":"A quick rest by the water."}],
		"greetings":["Hello! I'm Tilly. The peaches came in this morning!","Back again? Take your pick!"],
		"talk":["[Giggle]I pack the round ones at the bottom so they don't roll away. It never works.","[Agree]Smell one before you choose. A good peach tells you it's ready."],
		"chat":"Saved you a peach!","reply":"Ooh, thank you!","lines":{}},
	{"id":"sheep","name":"Marigold","start":Vector3(124.2,0,-2.6),
		"stops":[
			{"at":Vector3(124.2,0,-2.6),"look":Vector3(125.7,0,-6.6),"act":"reach","line":"A little to the left…"},
			{"at":Vector3(119.4,0,-2.7),"look":Vector3(118.2,0,-6.6),"act":"sniff","line":"Fresh bread!"},
			{"at":Vector3(107.3,0,-6.1),"look":Vector3(108.3,0,-8.2),"act":"","line":"That yellow would suit a scarf."},
			{"at":Vector3(121.6,0,1.2),"look":Vector3(121.6,0,6.),"act":"Stretch","line":"Such a good breeze."}],
		"greetings":["Hello, dear! I'm Marigold. I sew at the tailor's.","Is that a loose thread? Hold still."],
		"talk":["[Proud]I dyed this dress with flowers from the garden beds. Three tries to get the yellow right!","[Love]Bring me anything with a hole in it. I like a patch with a story."],
		"chat":"That colour suits you!","reply":"You're too kind!","lines":{}},
	{"id":"dog","name":"Barley","start":Vector3(117.9,0,1.),
		"stops":[
			{"at":Vector3(117.9,0,1.),"look":Vector3(119.8,0,1.7),"act":"reach","line":"All loaded up!"},
			{"at":Vector3(117.2,0,-3.),"look":Vector3(118.2,0,-6.6),"act":"Wave","line":"Flour delivery!"},
			{"at":Vector3(103.6,0,-5.9),"look":Vector3(104.8,0,-8.2),"act":"reach","line":"One crate of peaches!"},
			{"at":Vector3(98.4,0,-6.6),"look":Vector3(97,0,-12.6),"act":"Wave","line":"Letters for the town hall!"},
			{"at":Vector3(94.,1.5,-19.),"look":Vector3(94.82,1.5,-20.72),"act":"reach","line":"You've got mail!"}],
		"greetings":["Hi hi! I'm Barley! I deliver everything!","Can't stop! Well, maybe for a minute."],
		"talk":["[Dizzy]Bread first, then letters, then peaches. If I do peaches first I get sticky letters.","[Cheer]Lantern Lane is the best part of my round. Everyone's always home."],
		"chat":"Delivery for you!","reply":"Right on time!","lines":{}},
	{"id":"fox","name":"Rowan","start":Vector3(97.6,0,1.2),
		"stops":[
			{"at":Vector3(97.6,0,1.2),"look":Vector3(101.2,0,3.),"act":"guitar","line":"This one's for the river."},
			{"at":Vector3(93.4,0,-3.9),"look":Vector3(92,0,-6.2),"act":"read","line":"Any songs wanted?"},
			{"at":Vector3(100.6,0,-5.9),"look":Vector3(101.2,0,-2.),"act":"guitar","line":"Here's a new one!"},
			{"at":Vector3(112.6,0,1.6),"look":Vector3(112.6,0,6.),"act":"guitar","line":"A tune for the road."}],
		"greetings":["Hey there! I'm Rowan. I've been writing a song.","Got a favourite tune?"],
		"talk":["[Clap]The square has a good echo by the fountain. Try clapping once.","[Think]I'm short one verse. It needs a word that rhymes with campfire."],
		"chat":"Heard my new tune?","reply":"Play it again later!","lines":{}},
	{"id":"raccoon","name":"Fennel","start":Vector3(89.3,0,-5.4),
		"stops":[
			{"at":Vector3(89.3,0,-5.4),"look":Vector3(87.3,0,-6.4),"act":"reach","line":"This lamp needs a new wick."},
			{"at":Vector3(97.,0,-4.9),"look":Vector3(97.,0,-12.6),"act":"read","line":"Two minutes slow. Hmm."},
			{"at":Vector3(115.6,0,1.6),"look":Vector3(119.8,0,1.7),"act":"sniff","line":"That wheel wants grease."},
			{"at":Vector3(97.2,0,4.6),"look":Vector3(94,0,3.4),"act":"reach","line":"Pump's running nicely!"}],
		"greetings":["Oh, hello! I'm Fennel. If it squeaks, I fix it.","Mind the toolbox! Well, the pouch."],
		"talk":["[Sigh]I wind the town hall clock every morning. It still runs two minutes slow.","[Idea]I keep every spare screw. One day they'll add up to something."],
		"chat":"Anything need fixing?","reply":"I'll take a look!","lines":{}},
	{"id":"cat","name":"Juniper","start":Vector3(108.2,0,-5.5),
		"stops":[
			{"at":Vector3(108.2,0,-5.5),"look":Vector3(108.3,0,-8.2),"act":"reach","line":"There. Perfect!"},
			{"at":Vector3(99.44,1.5,-19.2),"look":Vector3(99.44,1.5,-20.98),"act":"sniff","line":"Drink up, lavender."},
			{"at":Vector3(97.3,0,2.8),"look":Vector3(94,0,3.4),"act":"sniff","line":"These daisies planted themselves."},
			{"at":Vector3(110.6,0,-1.6),"look":Vector3(110.6,0,4.),"act":"Stretch","line":"A nap in the sun, maybe."}],
		"greetings":["Hello! I'm Juniper. Come and smell the sunflowers.","Back for more flowers?"],
		"talk":["[Cozy]Sunflowers turn to follow the light. So do I, mostly.","[Mischief]I leave a flower on every doorstep in Lantern Lane. Nobody knows it's me."],
		"chat":"A daisy for you!","reply":"You smell like flour!","lines":{}},
	{"id":"bear","name":"Bruno","start":Vector3(118.4,0,-3.9),
		"stops":[
			{"at":Vector3(118.4,0,-3.9),"look":Vector3(118.2,0,-6.6),"act":"reach","line":"Fresh loaves! Still warm!"},
			{"at":Vector3(104.4,0,-5.4),"look":Vector3(104.8,0,-8.2),"act":"sniff","line":"These would make a fine pie."},
			{"at":Vector3(119.4,0,-.4),"look":Vector3(119.8,0,1.7),"act":"reach","line":"More flour, just in time."},
			{"at":Vector3(103.4,0,1.6),"look":Vector3(103.4,0,6.),"act":"Stretch","line":"Up since four. Worth it."}],
		"greetings":["Good morning! I'm Bruno. The bakery's mine.","You're just in time. The buns are out!"],
		"talk":["[Refuse]The secret is to leave the dough alone. That's the hardest part.","[Proud]I grew this sprig myself. It lives in my hat now."],
		"chat":"I saved you a bun!","reply":"Come by for tea!","lines":{}},
	{"id":"bird","name":"Wren","start":Vector3(101.6,0,-3.6),
		"stops":[
			{"at":Vector3(101.6,0,-3.6),"look":Vector3(101.2,0,0.),"act":"Sing","line":"Good morning, Riverbend!"},
			{"at":Vector3(91.,0,-4.2),"look":Vector3(92,0,-6.2),"act":"read","line":"News! There's fresh news!"},
			{"at":Vector3(112.2,0,-3.4),"look":Vector3(112.2,0,2.),"act":"Twirl","line":"What a day for it!"},
			{"at":Vector3(96.4,0,1.2),"look":Vector3(94,0,3.4),"act":"Delight","line":"Bath time soon!"}],
		"greetings":["Oh! Hello! I'm Wren. I sing the morning in.","You're up! I'm so glad you're up!"],
		"talk":["[Sing]I know a song for every kind of weather. The rain one is mostly splashing.","[Delight]I read the notice board out loud, in case anyone's in a hurry."],
		"chat":"Did you hear the news?","reply":"No! Really?","lines":{}},
	{"id":"penguin","name":"Pebble","start":Vector3(107.2,0,1.4),
		"stops":[
			{"at":Vector3(107.2,0,1.4),"look":Vector3(107.2,0,6.),"act":"Happy","line":"River's nice and cold today."},
			{"at":Vector3(110.4,0,-5.6),"look":Vector3(108.3,0,-8.2),"act":"sniff","line":"Do these like shade?"},
			{"at":Vector3(103.2,0,-6.),"look":Vector3(104.8,0,-8.2),"act":"reach","line":"I grew those!"},
			{"at":Vector3(90.6,0,1.),"look":Vector3(94,0,3.4),"act":"Cozy","line":"A cool spot. Lovely."},
			{"at":Vector3(123.2,0,8.5),"look":Vector3(123.2,0,7.2),"act":"reach","line":"Nearly red. Tomorrow, I think."}],
		"greetings":["Oh, um, hello. I'm Pebble. I look after the garden beds.","Hello again. Mind the seedlings."],
		"talk":["[Blush]The hat keeps the sun off. The daisy is just because I like it.","[Proud]Everything on the peach stall started as a pip in my pocket."],
		"chat":"Try this radish!","reply":"Oh! Thank you.","lines":{}},
	{"id":"owl","name":"Atlas","start":Vector3(99.6,0,-7.4),
		"stops":[
			{"at":Vector3(99.6,0,-7.4),"look":Vector3(97,0,-12.6),"act":"read","line":"Built facing south. Good."},
			{"at":Vector3(104.6,0,1.8),"look":Vector3(104.6,0,6.),"act":"Think","line":"The river bends twice here."},
			{"at":Vector3(106.2,1.5,-19.4),"look":Vector3(106.9,1.5,-24.2),"act":"read","line":"Forty steps to Pip's door."},
			{"at":Vector3(92.2,0,-2.),"look":Vector3(86.,0,0.),"act":"Idea","line":"The bridge! That's the middle of the map!"}],
		"greetings":["Good day. I'm Atlas. I'm drawing a map of everything.","Ah! Which way did you come from?"],
		"talk":["[Think]My compass points north, unless Fennel has been fixing it.","[Idea]I leave one corner of every map blank. That's where you go next."],
		"chat":"Which way is the bakery?","reply":"I'll mark it down.","lines":{}},
]
var stop := -1
var visited := false
var look := Vector3.ZERO
var guide: Node3D
var guitar: MeshInstance3D
var slung: Transform3D
var strum := 0.
var encore := 0.
var mood
var brain
var food
## A place to face while acting. INF when there is none.
var regard := Vector3.INF

static func populate(world) -> void:
	for person in PEOPLE:
		var villager := CharacterBody3D.new()
		villager.name=person.name
		villager.position=person.start+Vector3.UP*.04
		villager.set_script(load("res://riverbend/townsfolk.gd"))
		villager.profile=person
		var figure: Node3D=load("res://models/folk/%s.glb"%person.id).instantiate()
		figure.name="Pip"
		villager.add_child(figure)
		world.add_child(villager)
	var memories:=preload("res://riverbend/memories.gd").new()
	memories.name="Memories"
	world.add_child(memories)
	if OS.is_debug_build():
		var card:=preload("res://riverbend/inspect_card.gd").new()
		card.name="InspectCard"
		world.add_child(card)

func _ready() -> void:
	pattern=profile.id
	territory="bend"
	mood=Moods.new(self)
	food=get_node_or_null("../Food")
	brain=Brain.new(self)
	guide=get_node_or_null("../Panda")
	# Use the grid Pip already keeps up to date.
	if guide and guide.fields.has("bend"):fields.bend=guide.fields.bend
	super._ready()
	dirty=false
	rng.seed=hash(profile.id)
	rig.habits.rng.seed=rng.seed
	rig.time=rng.randf()*12.
	pause=rng.randf_range(.8,4.)
	look=profile.stops[0].look
	for piece in rig.parts:
		if piece.get_meta("role")=="Guitar":
			guitar=piece
			slung=piece.transform

func small_talk() -> Array:
	return profile.talk

func warm() -> void:
	if guide==null or not guide.is_physics_processing():super.warm()

func touch(area: Rect2) -> void:
	if guide==null:super.touch(area)
	replan=true

func hour() -> float:
	var settings=get_parent().get_node("WorldSettings")
	return settings.hour if settings.time_auto else [13.,18.6,0.,6.][settings.time]

func choose() -> void:
	message.text=""
	regard=Vector3.INF
	interest=null
	patience=0.
	activity="Resting" if hour()>=HOMEWARD or hour()<5.5 else "Rounds"
	if activity=="Resting":
		brain.let_go()
		stop=0
		destination=profile.stops[0].at
		look=profile.stops[0].look
	elif food and food.invite(self):
		brain.settle("supper")
		activity="Supper"
	elif food and food.cooks(self):
		brain.settle("cook supper")
		activity="Cooking"
		destination=food.cook_spot()
		look=food.range_stove()[0].to_global(Vector3(-.75,0,0))
	else:brain.decide()
	refresh_route()

# The daily round picks up wherever it was left.
func next_stop() -> void:
	if stop<0 or visited:stop=(stop+1)%profile.stops.size()
	visited=false
	destination=profile.stops[stop].at
	look=profile.stops[stop].look

func refresh_route() -> void:
	# Let the shared scan finish in its own time slice.
	if not fields.bend.stale.is_empty() and guide and guide.is_physics_processing():
		path.clear()
		return
	super.refresh_route()

func arrived() -> void:
	pause=1.
	# A partial route or an unfinished scan is not an arrival.
	if position.distance_to(destination)>.85:return
	if activity=="Resting":
		pause=12.
		rig.react("Doze")
		return
	if activity=="Supper":
		if not food.arrive(self):pause=.6
		return
	if activity=="Cooking":
		cook()
		return
	if activity=="Choice":
		if not brain.begin():
			brain.let_go()
			pause=.6
		return
	visited=true
	if food and profile.stops[stop].act=="reach":food.chore(profile.id)
	var here: Dictionary=profile.stops[stop]
	pause=rng.randf_range(5.,8.)
	message.text=here.line
	var act: String=here.act
	if act=="guitar" and get_parent().get_node("WorldSettings").weather==2:
		act="Wonder"
		message.text="The guitar stays dry today."
	if act=="guitar":
		strum=pause+3.
		pause=strum
		rig.play_action("guitar",strum)
		# Dancers follow the guitar instead of bringing their own tune.
		rig.voice.hold_music(strum)
		rig.set_expression("happy",strum)
		if player.position.distance_to(position)<11.:get_parent().games.tune([293.66,369.99,440.,493.88,440.,369.99])
	elif rig.REACTIONS.has(act):rig.react(act)
	elif act!="":rig.play_action(act,1.7)
	# Often a feeling follows the errand.
	if act!="guitar" and mood.rng.randf()<.62:mood.plan(mood.idle(),2.6)

# Stir, taste, stir, and supper is ready.
func cook() -> void:
	pause=11.
	message.text="Supper won't cook itself!"
	food.steam(food.range_stove()[0],13.)
	for step in [[0.,"reach"],[2.4,"reach"],[5.,"sip"],[7.4,"reach"]]:
		get_tree().create_timer(step[0],false,true).timeout.connect(func():if activity=="Cooking" and pause>0. and hello<=0.:rig.play_action(step[1],1.7))
	get_tree().create_timer(9.6,false,true).timeout.connect(func():
		if food.menu!="":return
		food.serve()
		message.text="%s tonight!"%food.DISHES[food.menu].name
		rig.react("Proud"))

func approach_friend(other: Node3D) -> void:
	chat(other)
	rig.react(mood.temper.chat)
	mood.feel(.08)
	if other.get("mood"):
		other.mood.plan(other.mood.temper.reply,.7,position)
		other.mood.feel(.08)
	elif other.rig:other.rig.react("Giggle")

# A passing word is worth less than a proper visit. The brain adds those.
func chat(other: Node3D) -> void:
	super.chat(other)
	needs.social-=minf(needs.social,15.)

func receive_chat(other: Node3D) -> void:
	super.receive_chat(other)
	needs.social-=minf(needs.social,9.)

# Needs run on the village clock instead. See brain.gd.
func wear(_key: String) -> float:
	return 0.

func greet() -> void:
	# Someone sitting down stays seated to talk.
	var resting:=seat_timer
	super.greet()
	seat_timer=maxf(resting,3.) if is_instance_valid(seat) else 0.
	strum=0.
	mood.pending=""
	regard=Vector3.INF
	rig.react(mood.hello())

func listen(item: Node3D) -> void:
	if position.distance_to(item.position)<8.:
		interest=item
		pause=3.
		message.text="Lovely music!"

func meet() -> void:
	if social_cooldown>0. or activity in ["Resting","Supper"] or get_parent().talking:return
	for other in get_tree().get_nodes_in_group("villagers"):
		if other==self or other==last_partner or other.hello>0. or other.position.distance_to(position)>1.75:continue
		if other.has_method("receive_chat") and other.strum>0.:continue
		if is_instance_valid(other.seat):continue
		approach_friend(other)
		return

func _physics_process(delta: float) -> void:
	# Nobody is watching from the other islands.
	if player.position.x<58.:
		bubble.hide()
		return
	strum=maxf(0.,strum-delta)
	mood.tick(delta)
	brain.tick(delta)
	# A tune gathers dancers for as long as it lasts.
	encore=maxf(0.,encore-delta)
	if strum>2. and encore<=0.:
		encore=3.4
		Moods.share(get_parent(),"music",self)
	if pause<=0.:meet()
	var from:=position
	super._physics_process(delta)
	unblock(from,delta)
	if pause>0. and hello<=0. and regard!=Vector3.INF:face(regard-position,delta)
	elif pause>0. and hello<=0. and not is_instance_valid(interest) and player.position.distance_to(position)>=2.:
		face(look-position,delta*.6)
	if guitar:
		var held:=smoothstep(0.,.4,minf(strum,rig.duration-rig.action_time) if rig.action=="guitar" and rig.action_time>0. else 0.)
		guitar.transform=slung.interpolate_with(playing_pose(),held)

# Two villagers can meet head-on in a narrow gap. Look for a way round, then
# slip past each other, and in the end do something else.
var blocked := 0.
var slipping := []
var slip := 0.
func unblock(from: Vector3, delta: float) -> void:
	slip=maxf(0.,slip-delta)
	if slip<=0. and not slipping.is_empty():
		for other in slipping:
			if is_instance_valid(other):remove_collision_exception_with(other)
		slipping.clear()
	if pause>0. or is_instance_valid(seat) or social_stop>0. or path.is_empty() or (position-from).slide(Vector3.UP).length()>delta*.5:
		blocked=maxf(0.,blocked-delta*2.)
		return
	var before:=blocked
	blocked+=delta
	if before<.3 and blocked>=.3:refresh_route()
	elif before<.9 and blocked>=.9:
		slip=1.8
		for other in get_tree().get_nodes_in_group("villagers"):
			if other!=self and other.position.distance_to(position)<1.3:
				slipping.append(other)
				add_collision_exception_with(other)
	elif blocked>=3.:
		blocked=0.
		visited=true
		choose()

# Bring the guitar round from the back so the paws meet the strings.
func playing_pose() -> Transform3D:
	var socket:=Vector3(rig.joints.Chest)

	# These match the sling in art/townsfolk.py, with Blender's axes turned to Godot's.
	var sling:=Transform3D(turned(Vector3(.06,.40,-.55)),Vector3(.43,.66,.29))
	var hold:=Transform3D(turned(Vector3(.05,-1.12,.12)),Vector3(.10,.60,-.45)).scaled_local(Vector3.ONE*.9)
	var back:=hold*sling.affine_inverse()
	return Transform3D(Basis.IDENTITY,-socket)*back*Transform3D(Basis.IDENTITY,socket)*slung

static func turned(euler: Vector3) -> Basis:
	var blender:=Basis(Vector3.BACK,euler.z)*Basis(Vector3.UP,euler.y)*Basis(Vector3.RIGHT,euler.x)
	var axes:=Basis(Vector3.RIGHT,-PI*.5)
	return axes*blender*axes.inverse()
