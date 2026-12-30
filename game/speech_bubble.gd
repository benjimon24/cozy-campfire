extends Node3D
## Speech over a villager's head. It is drawn on the screen, not in the world,
## so the lettering stays sharp and the same size however far the camera sits.

const FACE:=preload("res://fonts/fredoka.ttf")
const PAPER:=Color("fff5d9")
const EDGE:=Color("9b6a45")
const INK:=Color("5a3320")
# Sizes for a 720 pixel tall window. Everything scales with the window.
const LETTER:=23.
const WIDEST:=330.
# Room around the words, in letter heights.
const PAD:=Vector2(.95,.5)
# Talk fades out this far from the player, in metres.
const HEARD:=Vector2(9.,12.)

static var open:=[]
static var rounded:FontVariation

var text:="":
	set(value):
		if text==value:return
		text=value
		fitted=0
		if is_inside_tree():pop()
var listener:Node3D
var screen:=CanvasLayer.new()
var card:=Control.new()
var style:=StyleBoxFlat.new()
var fitted:=0
var rows:=PackedStringArray()
var lift:=0.
var tip:=0.
var grow:=1.
var tween:Tween

# The same soft lettering for any panel where someone speaks.
static func lettering()->FontVariation:
	if rounded==null:
		rounded=FontVariation.new()
		rounded.base_font=FACE
		rounded.variation_opentype={TextServerManager.get_primary_interface().name_to_tag("wght"):540}
	return rounded

func _ready():
	add_child(screen)
	screen.layer=1
	screen.add_child(card)
	card.mouse_filter=Control.MOUSE_FILTER_IGNORE
	card.draw.connect(paint)
	style.bg_color=PAPER
	style.border_color=EDGE
	style.shadow_color=Color(.25,.13,.06,.2)
	visibility_changed.connect(shown)
	shown()

func _exit_tree():
	open.erase(self)

func shown():
	var on:=is_visible_in_tree()
	screen.visible=on
	set_process(on)
	open.erase(self)
	if on:
		open.append(self)
		lift=0.
		pop()
		_process(0.)

# A small springy arrival each time someone says something new.
func pop():
	if tween:tween.kill()
	grow=.55
	tween=create_tween()
	tween.tween_property(self,"grow",1.,.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# Wraps to the fewest lines, then narrows until the lines are even.
func fit(size:int):
	fitted=size
	var limit:=WIDEST*size/LETTER
	rows=break_up(limit,size)
	var low:=0.
	var high:=limit
	for i in 9:
		var half:=(low+high)*.5
		var trial:=break_up(half,size)
		if trial.size()>rows.size() or widest(trial,size)>half:low=half
		else:high=half
	rows=break_up(high,size)
	var words:=Vector2(ceilf(widest(rows,size)),lettering().get_height(size)*rows.size())
	card.size=words+PAD*size*2.
	style.set_border_width_all(maxi(2,roundi(size*.12)))
	style.set_corner_radius_all(roundi(minf(card.size.y*.5,size*1.25)))
	style.shadow_size=roundi(size*.2)
	style.shadow_offset=Vector2(0,size*.12)

func break_up(width:float,size:int)->PackedStringArray:
	var out:=PackedStringArray()
	for paragraph in text.split("\n"):
		var row:=""
		for word in paragraph.split(" ",false):
			var longer:=word if row=="" else row+" "+word
			if row!="" and wide(longer,size)>width:
				out.append(row)
				row=word
			else:row=longer
		out.append(row)
	return out

func wide(row:String,size:int)->float:
	return lettering().get_string_size(row,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x

func widest(list:PackedStringArray,size:int)->float:
	var most:=0.
	for row in list:most=maxf(most,wide(row,size))
	return most

func stem()->float:
	return fitted*.72

func rect()->Rect2:
	return Rect2(card.position,card.size)

func _process(dt:float):
	var camera:=get_viewport().get_camera_3d()
	# Everyone else goes quiet while the player is in a conversation.
	var busy:bool=is_instance_valid(listener) and listener.get_parent().get("talking")==true
	if camera==null or text=="" or busy or camera.is_position_behind(global_position):
		card.hide()
		return
	var view:=get_viewport().get_visible_rect().size
	var near:=1.
	if is_instance_valid(listener):near=1.-smoothstep(HEARD.x,HEARD.y,listener.global_position.distance_to(global_position))
	var at:=camera.unproject_position(global_position)
	card.visible=near>.01 and Rect2(Vector2.ZERO,view).grow(view.y*.04).has_point(at)
	if not card.visible:return
	card.modulate.a=near
	var unit:=clampf(view.y/720.,.8,3.)
	var size:=roundi(LETTER*unit)
	if fitted!=size:fit(size)
	var margin:=12.*unit
	var spot:=Vector2(at.x-card.size.x*.5,at.y-stem()-card.size.y)
	spot.x=clampf(spot.x,margin,maxf(margin,view.x-card.size.x-margin))
	# Two people talking close together stack their bubbles.
	var raise:=0.
	for other in open:
		if other==self:break
		if other.card.visible and other.rect().grow(margin*.5).intersects(Rect2(spot-Vector2(0,raise),card.size)):
			raise=maxf(raise,spot.y+card.size.y-other.card.position.y+margin*.5)
	lift=raise if dt==0. else lerpf(lift,raise,1.-exp(-14.*dt))
	spot.y=maxf(margin,spot.y-lift)
	card.position=spot
	tip=clampf(at.x-spot.x,fitted*1.6,card.size.x-fitted*1.6)
	card.pivot_offset=Vector2(tip,card.size.y+stem())
	card.scale=Vector2.ONE*grow
	card.queue_redraw()

func paint():
	var bottom:=card.size.y
	card.draw_style_box(style,Rect2(Vector2.ZERO,card.size))
	var line:=float(style.border_width_bottom)
	var wide:=fitted*.52
	var inside:=bottom-line-1.
	# A soft drop that leans a little, like the corner of a folded note.
	var curve:=PackedVector2Array()
	for i in 13:
		var t:=i/12.
		var a:=Vector2(tip-wide,inside).lerp(Vector2(tip-wide*.2,bottom+stem()*.62),t)
		var b:=Vector2(tip-wide*.2,bottom+stem()*.62).lerp(Vector2(tip-wide*.12,bottom+stem()),t)
		curve.append(a.lerp(b,t))
	for i in 13:
		var t:=i/12.
		var a:=Vector2(tip-wide*.12,bottom+stem()).lerp(Vector2(tip+wide*.55,bottom+stem()*.62),t)
		var b:=Vector2(tip+wide*.55,bottom+stem()*.62).lerp(Vector2(tip+wide,inside),t)
		if i>0:curve.append(a.lerp(b,t))
	card.draw_colored_polygon(curve,PAPER)
	card.draw_polyline(curve,EDGE,line,true)
	var face:=lettering()
	for i in rows.size():
		var at:=Vector2((card.size.x-wide(rows[i],fitted))*.5,PAD.y*fitted+i*face.get_height(fitted)+face.get_ascent(fitted))
		card.draw_string(face,at.round(),rows[i],HORIZONTAL_ALIGNMENT_LEFT,-1,fitted,INK)
