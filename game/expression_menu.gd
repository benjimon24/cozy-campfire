extends CanvasLayer
## Rabbit's expressions, by mood. Opened with R. Tab turns the page and the
## number keys pick. Pictures come from tests/expression_icons.gd.
signal chosen(kind:String)
const UI:=preload("res://bag.gd")
const Expressions:=preload("res://characters/expressions.gd")
const BUBBLE:=preload("res://speech_bubble.gd")
const PICTURES:=preload("res://ui/expressions.png")
const CELL:=160
# Laid out for a 720 pixel tall window.
const CARD:=Vector2(884,216)
var card:=Panel.new()
var page:=0
var tabs:=[]
var tiles:=[]
var resized:=-1.

func _ready():
	layer=40
	hide()
	add_child(card)
	card.add_theme_stylebox_override("panel",UI.paper("fff5df",30,"ecce9d"))
	for i in Expressions.ORDER.size():
		tabs.append(UI.button(card,Expressions.ORDER[i],Rect2(0,0,10,10),turn.bind(i)))
	for i in 8:
		var tile:Button=UI.button(card,"",Rect2(0,0,10,10),pick.bind(i))
		var art:=TextureRect.new()
		art.texture=AtlasTexture.new()
		art.texture.atlas=PICTURES
		art.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.mouse_filter=Control.MOUSE_FILTER_IGNORE
		tile.add_child(art)
		var label:=Label.new()
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		tile.add_child(label)
		var number:=Label.new()
		number.text=str(i+1)
		number.mouse_filter=Control.MOUSE_FILTER_IGNORE
		tile.add_child(number)
		tiles.append({"tile":tile,"art":art,"label":label,"number":number})
		label.add_theme_color_override("font_color",BUBBLE.INK)
		number.add_theme_color_override("font_color",Color("b08a5e"))
		for words in [label,number]:words.add_theme_font_override("font",BUBBLE.lettering())
	for tab in tabs:tab.add_theme_font_override("font",BUBBLE.lettering())
	turn(0)
	visibility_changed.connect(func():if visible:arrange())
	get_viewport().size_changed.connect(arrange)

func kinds()->Array:return Expressions.GROUPS[Expressions.ORDER[page]]

func turn(index:int):
	page=posmod(index,tabs.size())
	for i in tabs.size():
		tabs[i].add_theme_stylebox_override("normal",UI.paper("d1ecdf" if i==page else "fff5de",18,"327969" if i==page else "e6c99f"))
	var row:=kinds()
	var order:=Expressions.FACE.keys()
	for i in tiles.size():
		tiles[i].tile.visible=i<row.size()
		if i>=row.size():continue
		tiles[i].label.text=row[i]
		var cell:=order.find(row[i])
		tiles[i].art.texture.region=Rect2(cell%8*CELL,cell/8*CELL,CELL,CELL)
	arrange()

func pick(index:int):
	if index<kinds().size():chosen.emit(kinds()[index])

func press(key:Key)->bool:
	if key==KEY_TAB:
		turn(page+(-1 if Input.is_key_pressed(KEY_SHIFT) else 1))
		return true
	if key>=KEY_1 and key<=KEY_8:
		pick(key-KEY_1)
		return true
	return false

# Every size follows the window, so the lettering stays sharp.
func arrange():
	if not is_inside_tree():return
	var size:=get_viewport().get_visible_rect().size
	var u:=minf((size.x-24.)/CARD.x,size.y/720.)
	card.size=CARD*u
	card.position=Vector2((size.x-card.size.x)*.5,size.y-card.size.y-16.*u)
	var wide:=(CARD.x-40.-8.*(tabs.size()-1))/tabs.size()
	for i in tabs.size():
		tabs[i].add_theme_font_size_override("font_size",roundi(18*u))
		tabs[i].position=Vector2(20.+i*(wide+8.),14.)*u
		tabs[i].size=Vector2(wide,38)*u
	var row:=kinds().size()
	var left:=(CARD.x-(row*98.+(row-1)*8.))*.5
	for i in row:
		var part:Dictionary=tiles[i]
		part.tile.position=Vector2(left+i*106.,64.)*u
		part.tile.size=Vector2(98,136)*u
		part.art.position=Vector2(3,8)*u
		part.art.size=Vector2(92,92)*u
		part.label.add_theme_font_size_override("font_size",roundi(17*u))
		part.label.position=Vector2(0,102)*u
		part.label.size=Vector2(98,26)*u
		part.number.add_theme_font_size_override("font_size",roundi(13*u))
		part.number.position=Vector2(9,4)*u
