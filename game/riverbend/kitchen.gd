extends CanvasLayer
## Cooking at a stove: pick two ingredients, stir three times, take the dish.
## A slow or early stir never spoils the food. It only changes how good it is.
const UI:=preload("res://bag.gd")
const BUBBLE:=preload("res://speech_bubble.gd")
# Laid out for a 720 pixel tall window.
const CARD:=Vector2(880,232)
const TURNS:=3
const GLOW:=.55
var food
var stove:Node3D
var card:=Panel.new()
var heading:=Label.new()
var hint:=Label.new()
var tiles:=[]
var chosen:=[]
var plate:=Panel.new()
var result:=TextureRect.new()
var name_label:=Label.new()
var go:Button
var leave:Button
var dial:=Dial.new()
## pick, stir or done.
var stage:="pick"
var turn:=0
var angle:=0.
var target:=0.
var speed:=0.
var points:=0
var pause:=0.
var made:=""
var quality:=0
var spots:=[]

class Dial extends Control:
	var angle:=0.
	var target:=0.
	var glow:=.55
	var flash:=0.
	var good:=0
	var hits:=[]
	# A pot from above. The spoon goes round and the warm patch is where to stir.
	func _draw()->void:
		var c:=size*.5
		var r:=size.y*.48
		draw_circle(c,r,Color("8f4d25"))
		draw_circle(c,r*.93,Color("d07a43"))
		draw_circle(c,r*.82,Color("e9923c"))
		for i in 7:
			var p:=c+Vector2.from_angle(i*2.4+angle*.12)*r*(.12+.055*i)
			draw_circle(p,r*.065,Color("f8c06a") if i%2 else Color("86a653"))
		draw_arc(c,r*.68,0.,TAU,64,Color("cf7a2c"),r*.21,true)
		draw_arc(c,r*.68,target-glow,target+glow,28,Color("fff3c4"),r*.21,true)
		draw_arc(c,r*.68,target-glow*.42,target+glow*.42,20,Color("7fbf8a") if flash>0. and good>0 else Color("ffd35c"),r*.21,true)
		var tip:=c+Vector2.from_angle(angle)*r*.68
		draw_line(c+Vector2.from_angle(angle)*r*.05,tip,Color("7a4a26"),r*.13,true)
		draw_circle(tip,r*.17,Color("7a4a26"))
		draw_circle(tip,r*.12,Color("b98350"))
		for i in 3:
			var at:=Vector2(c.x+r*1.28,c.y+(i-1)*r*.5)
			draw_circle(at,r*.13,Color("e3cba2"))
			if i<hits.size():draw_circle(at,r*.10,[Color("c9b18a"),Color("f0b64a"),Color("6fae7c")][hits[i]])

func _ready()->void:
	layer=46
	hide()
	add_child(card)
	card.add_theme_stylebox_override("panel",UI.paper("fff5df",32,"ecce9d"))
	put(heading,Rect2(28,12,520,34),24)
	heading.add_theme_color_override("font_color",Color("226957"))
	put(hint,Rect2(28,192,560,30),17)
	var i:=0
	for id in food.INGREDIENTS:
		var tile:Button=UI.button(card,"",Rect2(),toggle.bind(id))
		spots.append([tile,Rect2(26+i*94,54,88,128),0])
		var art:=TextureRect.new()
		art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.mouse_filter=Control.MOUSE_FILTER_IGNORE
		tile.add_child(art)
		spots.append([art,Rect2(5,6,78,70),0])
		var label:=Label.new()
		tile.add_child(label)
		label.text=food.INGREDIENTS[id].name
		spots.append([label,Rect2(0,76,88,24),15])
		var many:=Label.new()
		tile.add_child(many)
		spots.append([many,Rect2(0,98,88,24),15])
		for words in [label,many]:words.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		tiles.append({"id":id,"tile":tile,"art":art,"many":many,"label":label})
		i+=1
	card.add_child(plate)
	plate.add_theme_stylebox_override("panel",UI.paper("f8e5c1",24))
	spots.append([plate,Rect2(604,18,250,196),0])
	plate.add_child(result)
	result.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	result.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	spots.append([result,Rect2(65,8,120,96),0])
	plate.add_child(name_label)
	name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	spots.append([name_label,Rect2(4,104,242,32),21])
	go=UI.button(plate,"E   Cook",Rect2(),press)
	spots.append([go,Rect2(124,142,112,42),18])
	leave=UI.button(plate,"Esc   Back",Rect2(),close)
	spots.append([leave,Rect2(12,142,108,42),18])
	card.add_child(dial)
	spots.append([dial,Rect2(300,10,300,212),0])
	for row in spots:
		if row[2]>0:
			row[0].add_theme_font_override("font",BUBBLE.lettering())
			row[0].add_theme_color_override("font_color",BUBBLE.INK)
	get_viewport().size_changed.connect(arrange)

func put(label:Label,at:Rect2,letters:int)->void:
	card.add_child(label)
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	spots.append([label,at,letters])

# Every size follows the window, so the lettering stays sharp.
func arrange()->void:
	if not is_inside_tree():return
	var size:=get_viewport().get_visible_rect().size
	var u:=minf((size.x-24.)/CARD.x,size.y/720.)
	card.size=CARD*u
	card.position=Vector2((size.x-card.size.x)*.5,size.y-card.size.y-17.*u)
	for row in spots:
		if row[2]>0:row[0].add_theme_font_size_override("font_size",roundi(row[2]*u))
		row[0].position=row[1].position*u
		row[0].size=row[1].size*u

func open(at:Node3D)->void:
	stove=at
	var player=food.player
	player.velocity=Vector3.ZERO
	player.set_physics_process(false)
	food.world.talking=true
	food.world.get_node("WorldSettings").hide()
	food.world.get_node("Prompt").hide()
	player.reactions.hide()
	player.face((at.to_global(Vector3(-.9,0,0))-player.position).slide(Vector3.UP))
	for part in tiles:part.art.texture=food.picture(part.id)
	chosen.clear()
	stage="pick"
	arrange()
	refresh()
	pause=.2
	show()

func close()->void:
	if not visible:return
	hide()
	food.world.talking=false
	food.world.get_node("WorldSettings").show()
	food.player.set_physics_process(true)

func toggle(id:String)->void:
	if stage!="pick":return
	if id in chosen:chosen.erase(id)
	elif food.stock[id]>0:
		if chosen.size()==2:chosen.pop_front()
		chosen.append(id)
	refresh()

func dish()->String:
	return food.recipe(chosen[0],chosen[1]) if chosen.size()==2 else ""

func refresh()->void:
	var picking:=stage=="pick"
	dial.visible=stage=="stir"
	for part in tiles:
		part.tile.visible=not dial.visible
		var n:int=food.stock[part.id]
		part.many.text="× %d"%n
		part.art.modulate.a=1. if n>0 else .32
		part.tile.add_theme_stylebox_override("normal",UI.paper("d1ecdf" if part.id in chosen else "fff5de",18,"327969" if part.id in chosen else "e6c99f"))
	var id:=dish() if picking else made
	go.visible=not picking or id!=""
	go.text="E   Cook" if picking else ("E   Stir" if stage=="stir" else "E   Keep it")
	leave.visible=picking
	if picking:
		heading.text="What shall we cook?"
		if chosen.size()<2:hint.text="Pick two things that go together."
		elif id=="":hint.text="Those two don't go together. Try another pair."
		else:hint.text="That could work!"
		result.texture=food.picture(id) if id!="" and food.known.has(id) else null
		name_label.text="" if id=="" else (food.DISHES[id].name if food.known.has(id) else "Something new…")
	elif stage=="stir":
		heading.text="Stir in the glow!"
		hint.text="Three good stirs make a splendid dish."
		result.texture=null
		name_label.text="Stir %d of %d"%[mini(turn+1,TURNS),TURNS]
	else:
		heading.text=food.DISHES[made].name+"!"
		hint.text=food.DISHES[made].info
		result.texture=food.picture(made)
		name_label.text="★".repeat(quality+1)+"☆".repeat(2-quality)+"  "+food.QUALITY[quality]

func press()->void:
	if pause>0.:return
	match stage:
		"pick":
			if dish()=="":return
			stage="stir"
			turn=0
			points=0
			dial.hits=[]
			angle=-PI*.5
			next_turn()
			food.steam(stove,30.)
			refresh()
		"stir":stir()
		"done":
			if food.has_dishes():food.world.games.tune([523.25,659.25,783.99])
			chosen.clear()
			stage="pick"
			refresh()
			close()

func next_turn()->void:
	speed=2.5+.55*turn
	target=wrapf(angle+2.7+.7*turn,-PI,PI)
	dial.target=target
	dial.flash=0.

# 2 for the bright middle, 1 for the glow, 0 for anywhere else.
func score()->int:
	var gap:=absf(angle_difference(angle,target))
	return 2 if gap<=GLOW*.46 else (1 if gap<=GLOW*1.05 else 0)

func stir()->void:
	var got:=score()
	points+=got
	dial.hits.append(got)
	dial.good=got
	dial.flash=.3
	turn+=1
	pause=.32
	food.player.get_node("Model").rig.play_action("reach",.6)
	food.world.games.tune([[262.],[349.23],[440.]][got])
	refresh()

func finish()->void:
	quality=2 if points>=5 else (1 if points>=3 else 0)
	made=food.cook(chosen[0],chosen[1],quality)
	stage="done"
	food.steam(stove,2.)
	food.player.get_node("Model").rig.react(["Happy","Delight","Proud"][quality])
	pause=.35
	refresh()

func _physics_process(dt:float)->void:
	if not visible:return
	var waiting:=pause>0.
	pause=maxf(0.,pause-dt)
	if stage=="stir":
		dial.flash=maxf(0.,dial.flash-dt)
		if waiting and pause<=0.:
			if turn>=TURNS:finish()
			elif turn>0:next_turn()
		elif not waiting:angle=wrapf(angle+speed*dt,-PI,PI)
		dial.angle=angle
		dial.queue_redraw()

func _input(event:InputEvent)->void:
	if not visible or not event is InputEventKey:return
	get_viewport().set_input_as_handled()
	if not event.pressed or event.echo:return
	if event.keycode in [KEY_E,KEY_SPACE,KEY_ENTER]:press()
	elif event.keycode==KEY_ESCAPE:
		if stage=="done":press()
		elif stage=="pick":close()
	elif event.keycode>=KEY_1 and event.keycode<=KEY_6:toggle(tiles[event.keycode-KEY_1].id)
