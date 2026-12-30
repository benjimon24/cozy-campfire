extends CanvasLayer

const UI=preload("res://bag.gd")
const BUBBLE=preload("res://speech_bubble.gd")
# Laid out for a 720 pixel tall window, with the lettering size of each part.
const CARD=Vector2(720,204)
const PARTS={"title":[Rect2(32,14,656,36),27],"words":[Rect2(32,54,656,82),27],"leave":[Rect2(352,146,160,44),20],"forward":[Rect2(524,146,164,44),20],"gift":[Rect2(32,146,196,44),20]}
# A dish to give, three to a row.
const CHOICE:=Rect2(32,50,212,42)
@onready var world=get_parent()
@onready var player=world.get_node("Player")
var npc
var card=Panel.new()
var title=Label.new()
var words=Label.new()
var forward
var leave
var gift
var choices=[]
var choosing=false
var resized=-1.
var page=0
var lines=[]
var wait=0.

func _ready():
	layer=45
	hide()
	var shield=Control.new()
	add_child(shield)
	shield.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UI.place(shield,card,Rect2(Vector2.ZERO,CARD))
	card.add_theme_stylebox_override("panel",UI.paper("fff5df",32,"ecce9d"))
	UI.place(card,title,PARTS.title[0])
	title.add_theme_color_override("font_color",Color("226957"))
	UI.place(card,words,PARTS.words[0])
	words.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	leave=UI.button(card,"Esc   Goodbye",PARTS.leave[0],back)
	forward=UI.button(card,"E   Next",PARTS.forward[0],advance)
	gift=UI.button(card,"G   Give a dish",PARTS.gift[0],offer_dish)
	for i in 6:
		choices.append(UI.button(card,"",CHOICE,pick_dish.bind(i)))
		choices[i].add_theme_font_override("font",BUBBLE.lettering())
		choices[i].hide()
	for part in [title,words,leave,forward,gift]:part.add_theme_font_override("font",BUBBLE.lettering())
	words.add_theme_color_override("font_color",BUBBLE.INK)
	words.add_theme_constant_override("line_spacing",0)

func begin(other):
	npc=other
	npc.greet()
	npc.bubble.hide()
	world.talking=true
	world.get_node("WorldSettings").hide()
	world.get_node("Prompt").hide()
	world.get_node("Camera").speaker=npc
	player.reactions.hide()
	for actor in [player,npc]:
		actor.velocity=Vector3.ZERO
		actor.set_physics_process(false)
	player.face((npc.position-player.position).slide(Vector3.UP))
	npc.face(player.position-npc.position,1.)
	player.get_node("Model").gesture("wave")
	title.text=npc.get_meta("villager_name","Pip")
	lines=[npc.message.text]
	if npc.has_method("small_talk"):
		lines.append_array(npc.small_talk())
	elif npc.position.x>41.:
		lines.append("I found a violet shell this morning. Have you seen how it catches the light?")
		lines.append("If you cast a line, wait for the float to dip. That's your moment!")
	elif npc.routine=="Evening rest":
		lines.append("I like to sit here and listen to the river before bed.")
	else:
		lines.append("I'm thinking of taking a walk to Shell Cove. Follow the bridges east if you want to join me.")
	page=0
	wait=.26
	say(lines[0])
	forward.text="E   Next"
	choose_dish(false)
	show()

# Sizes every part for the window. Scaling the finished card would blur its lettering.
func fit(unit:float):
	if is_equal_approx(resized,unit):return
	resized=unit
	card.size=CARD*unit
	for part in PARTS:
		var node=get(part)
		node.add_theme_font_size_override("font_size",roundi(PARTS[part][1]*unit))
		node.position=PARTS[part][0].position*unit
		node.size=PARTS[part][0].size*unit
	for i in 6:
		choices[i].add_theme_font_size_override("font_size",roundi(18*unit))
		choices[i].position=(CHOICE.position+Vector2(i%3*222,i/3*47))*unit
		choices[i].size=CHOICE.size*unit

# Giving one of the dishes in the bag.
func on_hand()->Array:
	var food=world.get_node_or_null("Food")
	return food.DISHES.keys().filter(func(id):return food.count(id)>0) if food else []

func choose_dish(on:bool):
	choosing=on
	var ids=on_hand()
	words.visible=not on
	forward.visible=not on
	gift.visible=not on and not ids.is_empty()
	leave.text="Esc   Back" if on else "Esc   Goodbye"
	for i in 6:
		choices[i].visible=on and i<ids.size()
		if i<ids.size():choices[i].text="%d   %s × %d"%[i+1,world.get_node("Food").DISHES[ids[i]].name,world.get_node("Food").count(ids[i])]

func offer_dish():
	if visible and not choosing and not on_hand().is_empty():choose_dish(true)

func pick_dish(i:int):
	var ids=on_hand()
	if not choosing or i>=ids.size():return
	var line:String=world.get_node("Food").give(npc,ids[i])
	choose_dish(false)
	wait=.5
	# Their thanks take the place of whatever they were about to say.
	page=lines.size()-1
	forward.text="E   Goodbye"
	say(line)

# A line may open with the feeling behind it, as in "[Idea]Listen to this!"
func say(line:String):
	var feeling:=""
	if line.begins_with("["):
		feeling=line.get_slice("]",0).substr(1)
		line=line.substr(feeling.length()+2)
	words.text=line
	animate_line()
	if feeling!="" and npc.rig:npc.rig.react(feeling)

func animate_line():
	if npc.rig:npc.rig.hear_line()
	player.get_node("Model").rig.hear_line()

func back():
	if choosing:choose_dish(false)
	else:finish()

func finish():
	if not visible:return
	hide()
	world.talking=false
	player.get_node("Model").rig.in_chat=false
	if is_instance_valid(npc) and npc.rig:npc.rig.in_chat=false
	world.get_node("WorldSettings").show()
	player.set_physics_process(true)
	if is_instance_valid(npc):
		npc.message.text=""
		npc.pause=1.
		npc.hello=0.
		npc.set_physics_process(true)

func advance():
	if wait>0 or choosing:return
	page+=1
	if page>=lines.size():
		finish()
		return
	wait=.16
	say(lines[page])
	if page==lines.size()-1:forward.text="E   Goodbye"

func _input(event):
	if visible and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE:back()
		elif event.keycode==KEY_G:offer_dish()
		elif choosing and event.keycode>=KEY_1 and event.keycode<=KEY_6:pick_dish(event.keycode-KEY_1)
		get_viewport().set_input_as_handled()

func _physics_process(dt):
	if not visible:return
	if not is_instance_valid(npc):
		finish()
		return
	var size=get_viewport().get_visible_rect().size
	fit(minf((size.x-28.)/CARD.x,size.y/720.))
	card.position=Vector2((size.x-card.size.x)*.5,size.y-card.size.y-17.*resized)
	npc.clock+=dt
	if npc.rig:npc.Motion.pose_character(npc.rig,dt,npc.clock,npc.stride,0.,npc.seat_amount)
	wait=maxf(0.,wait-dt)
	if Input.is_action_just_pressed("interact"):advance()


