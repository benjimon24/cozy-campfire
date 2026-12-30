extends CanvasLayer

const UI=preload("res://bag.gd")
@onready var world=get_parent()
@onready var player=world.get_node("Player")
var npc
var card=Panel.new()
var title=Label.new()
var words=Label.new()
var forward
var page=0
var lines=[]
var wait=0.

func _ready():
	layer=45
	hide()
	var shield=Control.new()
	add_child(shield)
	shield.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UI.place(shield,card,Rect2(0,0,654,155))
	card.add_theme_stylebox_override("panel",UI.paper("fff5df",32,"ecce9d"))
	UI.place(card,title,Rect2(26,11,600,30),21)
	title.add_theme_color_override("font_color",Color("226957"))
	UI.place(card,words,Rect2(26,45,604,54),19)
	words.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	UI.button(card,"Esc   Goodbye",Rect2(310,104,150,38),finish)
	forward=UI.button(card,"E   Next",Rect2(470,104,155,38),advance)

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
	animate_line()
	wait=.26
	words.text=lines[0]
	forward.text="E   Next"
	show()

func animate_line():
	if npc.rig:npc.rig.hear_line()
	player.get_node("Model").rig.hear_line()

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
	if wait>0:return
	page+=1
	if page>=lines.size():
		finish()
		return
	wait=.16
	words.text=lines[page]
	if page==lines.size()-1:forward.text="E   Goodbye"
	animate_line()

func _input(event):
	if visible and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE:finish()
		get_viewport().set_input_as_handled()

func _physics_process(dt):
	if not visible:return
	if not is_instance_valid(npc):
		finish()
		return
	var size=get_viewport().get_visible_rect().size
	card.scale=Vector2.ONE*minf(1.,minf((size.x-28.)/654.,size.y/580.))
	card.position=Vector2((size.x-654.*card.scale.x)*.5,size.y-155.*card.scale.y-17.)
	npc.clock+=dt
	if npc.rig:npc.Motion.pose_character(npc.rig,dt,npc.clock,npc.stride,0.,npc.seat_amount)
	wait=maxf(0.,wait-dt)
	if Input.is_action_just_pressed("interact"):advance()


