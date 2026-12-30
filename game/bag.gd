extends CanvasLayer

const INFO=[
	"Coral ridges fan out like the rays of a tiny sunset.",
	"A pale shell with a soft, pearly sheen.",
	"A violet fan with little pink tips along its rim.",
	"A rosy little fish from the shallows.",
	"A sleek blue swimmer with silvery sides.",
	"A golden catch as bright as the morning sun."
]
var beach
## Set in Riverbend. Adds the Food and Dishes tabs.
var food
var eat_button
var share_button
var card=Panel.new()
var detail=TextureRect.new()
var title=Label.new()
var description=Label.new()
var total=Label.new()
var owned=Label.new()
var tabs=[]
var slots=[]
var icons=[]
var shells=[null,null,null,null,null,null]
var current=0
var category=0

static func paper(color,radius=20,border="e6c99f"):
	var style=StyleBoxFlat.new()
	style.bg_color=Color(color)
	style.set_corner_radius_all(radius)
	style.set_border_width_all(2)
	style.border_color=Color(border)
	return style

static func place(parent,node,rect,font=17):
	parent.add_child(node)
	node.position=rect.position
	node.size=rect.size
	node.add_theme_font_size_override("font_size",font)
	node.add_theme_color_override("font_color",Color("593925"))
	if node is Label:node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return node

static func button(parent,caption,rect,fn):
	var b=Button.new()
	b.text=caption
	b.add_theme_stylebox_override("normal",paper("fff5de"))
	b.add_theme_stylebox_override("hover",paper("e4f1df",18,"327969"))
	b.add_theme_stylebox_override("pressed",paper("d1ecdf",18,"327969"))
	b.add_theme_color_override("font_hover_color",Color("275e54"))
	b.add_theme_color_override("font_pressed_color",Color("275e54"))
	b.focus_mode=Control.FOCUS_NONE
	b.pressed.connect(fn)
	return place(parent,b,rect,16)

func _ready():
	hide()
	layer=60
	process_mode=Node.PROCESS_MODE_ALWAYS
	var shade=ColorRect.new()
	shade.color=Color("241a1a88")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	place(shade,card,Rect2(0,0,714,426))
	var style=paper("fff2d9",34,"f1cf98")
	style.shadow_size=12
	style.shadow_color=Color("381c1844")
	card.add_theme_stylebox_override("panel",style)
	var label=place(card,Label.new(),Rect2(30,17,192,46),32)
	label.text="My bag"
	place(card,total,Rect2(216,31,386,32))
	button(card,"×",Rect2(643,19,44,42),close)
	for i in 3:
		tabs.append(button(card,(["Beach","Food","Dishes"] if food else ["All","Shells","Fish"])[i],Rect2(27+i*128,81,119,40),filter_items.bind(i)))
	var panel=place(card,Panel.new(),Rect2(425,81,262,307))
	panel.add_theme_stylebox_override("panel",paper("f8e5c1"))
	detail.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	detail.mouse_filter=Control.MOUSE_FILTER_IGNORE
	place(panel,detail,Rect2(55,1,152,139))
	place(panel,title,Rect2(12,136,238,34),23)
	place(panel,description,Rect2(19,179,224,74),16)
	description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	place(panel,owned,Rect2(12,257,238,35),18)
	eat_button=button(panel,"Eat",Rect2(80,263,102,36),eat)
	share_button=button(panel,"Put on table",Rect2(120,263,130,36),bring)
	eat_button.hide()
	share_button.hide()
	for line in [title,description,owned]:line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var help=place(card,Label.new(),Rect2(30,389,645,30),14)
	help.text="Arrow keys to browse     •     Tab to filter     •     B or Esc to close"
	for i in 6:
		var slot=button(card,"",Rect2(0,0,119,117),select_item.bind(i))
		slots.append(slot)
		var pic=TextureRect.new()
		pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		pic.mouse_filter=Control.MOUSE_FILTER_IGNORE
		place(slot,pic,Rect2(8,2,100,93))
		icons.append(pic)
		var count=place(slot,Label.new(),Rect2(6,87,102,25),16)
		count.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		count.name="Count"

func icon(i):
	var view=SubViewport.new()
	view.own_world_3d=true
	view.transparent_bg=true
	view.size=Vector2i(232,216)
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	view.msaa_3d=Viewport.MSAA_4X
	add_child(view)
	var obj=MeshInstance3D.new()
	obj.mesh=beach.river.beach_models[(beach.SHELLS+beach.FISH)[i]]
	view.add_child(obj)
	var camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=.77
	view.add_child(camera)
	var center=obj.get_aabb().get_center()
	camera.position=center+(Vector3(0,2,.55) if i<3 else Vector3(0,.45,2))
	camera.look_at(center)
	var sun=DirectionalLight3D.new()
	view.add_child(sun)
	sun.rotation_degrees=Vector3(-52,-24,0)
	sun.light_energy=.92
	camera.environment=Environment.new()
	camera.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color=Color.WHITE
	camera.environment.ambient_light_energy=.41
	return view.get_texture()

# In Riverbend the tabs are Beach, Food and Dishes, six things each.
func pantry()->Array:
	return [] if food==null or category==0 else (food.INGREDIENTS.keys() if category==1 else food.DISHES.keys())

func amount_of(i:int)->int:
	var ids:=pantry()
	if ids.is_empty():return beach.stock[i]
	return food.stock[ids[i]] if category==1 else food.count(ids[i])

func fill():
	var ids:=pantry()
	for i in 6:
		if ids.is_empty():
			if not shells[i]:shells[i]=icon(i)
			icons[i].texture=shells[i]
		else:icons[i].texture=food.picture(ids[i])
		var n:=amount_of(i)
		slots[i].get_node("Count").text="× "+str(n)
		icons[i].modulate.a=1. if n else .39

func filter_items(index):
	category=index
	if food:
		for i in 3:highlight(tabs[i],i==index)
		fill()
		for i in 6:
			slots[i].visible=true
			slots[i].position=Vector2(27+128*(i%3),137+(126 if i>=3 else 0))
		select_item(0)
		return
	for i in 3:highlight(tabs[i],i==index)
	for i in 6:
		slots[i].visible=index==0 or (i<3)==(index==1)
		slots[i].position=Vector2(27+128*(i%3),137+(126 if index==0 and i>=3 else 0))
	select_item(3 if index==2 else 0)

func highlight(b,on):
	b.add_theme_stylebox_override("normal",paper("d4eee0",18,"218672") if on else paper("fffaea"))

func select_item(i):
	current=i
	for j in 6:highlight(slots[j],i==j)
	title.text=(beach.NAMES+beach.FISH)[i]
	description.text=INFO[i]
	owned.text="In bag   × "+str(amount_of(i))
	detail.texture=icons[i].texture
	if food==null:return
	eat_button.visible=category==2 and amount_of(i)>0
	share_button.visible=eat_button.visible and food.can_share()
	eat_button.position.x=80. if not share_button.visible else 12.
	owned.position.y=257 if not eat_button.visible else 236
	description.position.y=172
	var ids:=pantry()
	if ids.is_empty():return
	title.text=food.title(ids[i])
	description.text=food.INGREDIENTS[ids[i]].info if category==1 else food.DISHES[ids[i]].info
	if category==2:
		if not food.known.has(ids[i]) and amount_of(i)==0:
			title.text="?"
			description.text="Not cooked yet."
		elif amount_of(i)>0:
			var tally:Array=food.dishes[ids[i]]
			owned.text="   ".join(range(3).filter(func(q):return tally[q]>0).map(func(q):return "%s × %d"%["★".repeat(q+1),tally[q]]))

func eat():
	var id:String=pantry()[current]
	if food.take(id)<0:return
	close()
	food.hold_dish(id)

func bring():
	if food.share(pantry()[current]):close()

func open():
	var world=get_parent().get_parent()
	if get_tree().paused or world.get_node("Builder").opened or world.get("entering") or world.get("leaving") or world.get("talking") or beach.world.get_node("WorldSettings").opened:return
	get_parent().reactions.hide()
	var found=0
	var amount=0
	for i in 6:
		found+=int(beach.stock[i]>0)
		amount+=beach.stock[i]
	if food:
		for id in food.INGREDIENTS:
			found+=int(food.stock[id]>0)
			amount+=food.stock[id]
		for id in food.DISHES:
			found+=int(food.known.has(id) or food.count(id)>0)
			amount+=food.count(id)
	category=0
	fill()
	total.text="%d items     •     %d of %d discovered"%[amount,found,18 if food else 6]
	filter_items(category)
	show()
	get_tree().paused=true
	_process(0.)

func close():
	if visible:
		hide()
		get_tree().paused=false

func _process(_dt):
	if not visible:return
	var size=get_viewport().get_visible_rect().size
	card.scale=Vector2.ONE*minf(1.,minf((size.x-22.)/714.,(size.y-22.)/426.))
	card.position=(size-card.size*card.scale)*.5

func _input(event):
	if not event is InputEventKey or not event.pressed or event.echo:return
	if event.keycode==KEY_B:
		if visible:close()
		else:open()
	elif visible:
		match event.keycode:
			KEY_ESCAPE:close()
			KEY_TAB:filter_items((category+1)%3)
			KEY_LEFT,KEY_RIGHT,KEY_DOWN,KEY_UP:
				var offset={KEY_LEFT:-1,KEY_RIGHT:1,KEY_UP:-3,KEY_DOWN:3}[event.keycode]
				select_item(posmod(current+offset,6 if category==0 or food else 3)+(3 if category==2 and food==null else 0))
	else:return
	if visible:get_viewport().set_input_as_handled()
