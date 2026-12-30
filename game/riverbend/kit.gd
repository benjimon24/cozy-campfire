extends RefCounted
## Village objects for the spawn menu. Models come from art/Village.blend.
## Every value is in the model's own space, with the front at +Z.
## "since" is the save version that introduced a piece. Older saves gain its starters.
## Fields: name, footprint, footprint centre, solids, lights, smoke, group, menu words.
## A solid is [centre, size] or [centre, size, tilt]. ROUND gives a drum's radius.
const ITEMS:={
	"townhall":{"name":"Town hall","size":Vector3(11.4,6.8,8.1),"at":Vector3(0,0,1.1),"group":1,"words":["building","town hall","townhall","hall"],"vista":true,
		"solids":[[Vector3(0,1.6,0),Vector3(11,3.2,5.5)],[Vector3(0,1.6,2.75),Vector3(4.6,3.2,.9)],
			# A ramp under the front steps, with a cheek wall and urn on each side.
			[Vector3(0,.66,3.42),Vector3(3.3,.12,.56)],[Vector3(0,.29,4.38),Vector3(3.3,.12,1.54),.4866],
			[Vector3(-2.,.42,4.2),Vector3(.52,.84,1.86)],[Vector3(2.,.42,4.2),Vector3(.52,.84,1.86)],
			[Vector3(-2.78,.6,3.86),Vector3(.8,1.2,.8)],[Vector3(2.78,.6,3.86),Vector3(.8,1.2,.8)]],
		"lights":[Vector3(-2.02,2.42,3.54),Vector3(2.02,2.42,3.54)],"glow":[1.1,3.4]},
	"bakery":{"name":"Bakery","size":Vector3(5.4,5.6,5.9),"at":Vector3(0,0,.4),"group":1,"words":["building","bakery","bread shop"],"shelter":Vector3(2.5,2.85,2.48),
		"solids":[[Vector3(0,1.55,0),Vector3(5.3,3.1,5)],[Vector3(-2.,.5,3.02),Vector3(.76,1.,.76)],[Vector3(-1.2,.3,3.12),Vector3(.6,.6,.6)],[Vector3(1.62,.3,3.05),Vector3(.66,.6,.66)]],
		"lights":[Vector3(.38,2.1,2.),Vector3(-2.64,2.4,3.),Vector3(2.36,2.4,3.)],"smoke":Vector3(1.4,6.,-.9)},
	"tailor":{"name":"Tailor","size":Vector3(5.4,5.8,5.9),"at":Vector3(0,0,.4),"group":1,"words":["building","tailor","cloth shop"],"shelter":Vector3(2.5,2.85,2.48),
		"solids":[[Vector3(0,1.55,0),Vector3(5.3,3.1,5)],[Vector3(-1.55,.8,3.02),Vector3(1.94,1.6,.86)],[Vector3(2.38,.6,3.),Vector3(.7,1.2,.7)]],
		"lights":[Vector3(.85,2.,1.9)],"smoke":Vector3(1.35,6.15,-1.1)},
	"rabbit_home":{"name":"Leaf cottage","size":Vector3(5.2,5.,4.9),"at":Vector3(0,0,.2),"group":1,"words":["building","leaf cottage","rabbit home","leaf house"],
		"solids":[[Vector3(0,1.25,0),Vector3(4.9,2.5,4)]],
		"lights":[Vector3(-.2,1.7,2.6),Vector3(1.,2.35,3.4)],"smoke":Vector3(-.72,5.3,.25)},
	"lavender_home":{"name":"Lavender","size":Vector3(5.2,5.3,5.1),"at":Vector3(0,0,.4),"group":1,"words":["building","lavender cottage","lavender home","lavender house"],
		"solids":[[Vector3(0,1.25,0),Vector3(4.8,2.5,3.8)],[Vector3(-2.28,1.,2.82),Vector3(.3,2.,.3)],[Vector3(-.56,1.,2.82),Vector3(.3,2.,.3)],[Vector3(1.64,.3,2.85),Vector3(1.5,.6,.2)]],
		"lights":[Vector3(.12,1.3,2.4),Vector3(-1.4,1.7,2.6)],"smoke":Vector3(-1.35,5.6,.1)},
	"pip_home":{"name":"Porch house","size":Vector3(5.2,5.6,5.7),"at":Vector3(0,0,1.15),"shelter":Vector3(2.4,2.05,2.95),"group":1,"words":["building","porch house","pip home","porch cottage"],
		# The porch is three low steps up. A ramp under its stones carries walkers.
		"solids":[[Vector3(0,1.25,0),Vector3(4.7,2.5,2.9)],[Vector3(0,.15,2.3),Vector3(4.9,.3,1.7)],[Vector3(.72,.12,3.55),Vector3(1.4,.06,.92),.339],
			[Vector3(-1.15,.5,2.4),Vector3(1.8,1.,.95)],[Vector3(-2.1,.6,2.),Vector3(.5,1.2,.6)],[Vector3(-2.3,1.,3.),Vector3(.3,2.,.3)],[Vector3(2.3,1.,3.),Vector3(.3,2.,.3)],
			[Vector3(1.92,.5,2.4),Vector3(.7,1.,.7)],[Vector3(-1.35,.3,3.45),Vector3(2.5,.6,.2)],[Vector3(1.92,.3,3.43),Vector3(.95,.6,.2)]],
		"lights":[Vector3(-1.3,1.7,2.9),Vector3(.6,1.75,2.9),Vector3(1.8,1.2,1.95)],"smoke":Vector3(1.5,5.75,.1)},
	"hilltop_home":{"name":"Coral house","size":Vector3(5.2,5.3,5.),"at":Vector3(0,0,.35),"group":1,"words":["building","coral cottage","coral house","hilltop home"],
		"solids":[[Vector3(0,1.25,0),Vector3(4.8,2.5,3.8)],[Vector3(-1.7,.5,2.4),Vector3(1.6,1.,.9)],[Vector3(2.1,.5,2.4),Vector3(.8,1.,.9)]],
		"lights":[Vector3(-.1,1.3,2.4)],"smoke":Vector3(1.3,5.1,.5)},
	"peach_stall":{"name":"Peach stall","size":Vector3(3.5,3.,2.4),"at":Vector3(0,0,.3),"group":2,"words":["market","peach stall","fruit stall","fruit cart"],
		"solids":[[Vector3(0,.5,0),Vector3(3.4,1.,1.7)],[Vector3(-1.4,.3,1.),Vector3(1.4,.6,.7)],[Vector3(1.72,.3,.82),Vector3(.6,.6,.6)]]},
	"flower_cart":{"name":"Flower cart","size":Vector3(2.9,2.9,2.),"at":Vector3(0,0,.2),"group":2,"words":["market","flower cart","flower stall"],
		"solids":[[Vector3(0,.5,0),Vector3(2.8,1.,1.5)],[Vector3(-.82,.3,.98),Vector3(.72,.6,.48)]]},
	"fountain":{"name":"Fountain","size":Vector3(4.7,2.4,4.7),"at":Vector3.ZERO,"group":2,"words":["landmark","squirrel fountain","fountain"],
		# The planted curb is the edge. Nobody walks through the daisies.
		"solids":[[Vector3(0,.7,0),Vector3(0,1.4,0)]],"round":2.34},
	"notice_board":{"name":"Notices","size":Vector3(2.8,2.1,1.2),"at":Vector3(0,0,.2),"group":2,"words":["landmark","notice board","bulletin board","noticeboard"],
		"solids":[[Vector3(0,1.,0),Vector3(2.6,2.,.4)],[Vector3(-.38,.22,.55),Vector3(1.64,.44,.44)]]},
	"maple":{"name":"Red maple","size":Vector3(1.3,4.4,1.3),"at":Vector3.ZERO,"group":3,"words":["plant","red maple","maple tree","maple"],
		"solids":[[Vector3(0,1.,0),Vector3(.72,2.,.72)]]},
	"carrot_bed":{"name":"Carrot bed","size":Vector3(2.5,.8,1.2),"at":Vector3.ZERO,"group":3,"words":["plant","carrot bed","carrots","carrot patch"],
		"solids":[[Vector3(0,.3,0),Vector3(2.4,.6,1.1)]]},
	"mailbox":{"name":"Mailbox","size":Vector3(.6,1.6,.6),"at":Vector3.ZERO,"group":2,"words":["decor","bunny mailbox","mailbox","letterbox"],
		"solids":[[Vector3(0,.6,0),Vector3(.44,1.2,.5)]]},
	"washing_line":{"name":"Washing","size":Vector3(2.1,1.95,.8),"at":Vector3.ZERO,"group":2,"words":["decor","washing line","clothesline","laundry"],
		"solids":[[Vector3(0,.6,0),Vector3(2.,1.2,.6)]]},
	"lavender_planter":{"name":"Planter","size":Vector3(1.2,1.4,.6),"at":Vector3.ZERO,"group":3,"words":["plant","lavender planter","lavender","planter"],
		"solids":[[Vector3(0,.35,0),Vector3(1.2,.7,.5)]]},
	"tea_set":{"name":"Tea table","size":Vector3(2.3,1.1,1.25),"at":Vector3.ZERO,"group":2,"words":["decor","tea table","tea set"],
		"solids":[[Vector3(0,.4,0),Vector3(2.2,.8,1.1)]]},
	"flower_barrel":{"name":"Barrel","size":Vector3(.9,1.25,.9),"at":Vector3.ZERO,"group":3,"words":["plant","flower barrel","barrel"],
		"solids":[[Vector3(0,.45,0),Vector3(.72,.9,.72)]]},
	# Shore pieces may stand in water. Their feet reach the sea bed, so on land they sit buried.
	"boulder":{"since":2,"name":"Boulder","size":Vector3(2.4,.25,1.5),"at":Vector3(.14,0,.05),"group":3,"water":true,"words":["decor","boulder","big rock"],
		"solids":[[Vector3(-.12,.08,0),Vector3(1.5,.16,1.16)],[Vector3(-.12,-.55,0),Vector3(1.74,1.08,1.36)],[Vector3(.88,-.68,.3),Vector3(.76,.86,.66)]]},
	"tall_boulder":{"since":2,"name":"Tall rock","size":Vector3(1.6,.4,1.3),"at":Vector3.ZERO,"group":3,"water":true,"words":["decor","tall boulder","standing stone","tall rock"],
		"solids":[[Vector3(0,.15,0),Vector3(1.34,.3,1.06)],[Vector3(0,-.55,0),Vector3(1.54,1.08,1.24)]]},
	"river_rocks":{"since":2,"name":"Low rocks","size":Vector3(1.55,.1,1.3),"at":Vector3(0,0,-.1),"group":3,"water":true,"afloat":true,"words":["decor","river rocks","low rocks","water rocks"],
		"solids":[[Vector3(-.4,-.72,.02),Vector3(.74,.9,.6)],[Vector3(.36,-.8,.16),Vector3(.54,.88,.46)],[Vector3(.2,-.8,-.42),Vector3(.42,.8,.38)]]},
	# Swimmers brush past the pads.
	"lily_pads":{"since":2,"name":"Lily pads","size":Vector3(1.4,.1,1.2),"at":Vector3(-.05,0,-.03),"group":3,"water":true,"afloat":true,"soft":true,"words":["plant","lily pads","lilies","water lily"],
		"solids":[[Vector3(-.05,-.57,-.03),Vector3(1.3,.1,1.1)]]},
	# Fence pieces join end to end every 2.4 m.
	"lamp_post":{"since":2,"name":"Lamp post","size":Vector3(.5,2.8,.5),"at":Vector3.ZERO,"group":2,"words":["light","lamp post","street lamp","streetlight"],
		"solids":[[Vector3(0,1.2,0),Vector3(.3,2.4,.3)]],"lights":[Vector3(0,2.15,.1)],"glow":[1.5,3.7]},
	"signpost":{"since":2,"name":"Signpost","size":Vector3(1.1,2.4,.5),"at":Vector3(0,0,.05),"group":2,"words":["landmark","signpost","street sign","road sign"],
		"solids":[[Vector3(0,1.1,0),Vector3(.3,2.2,.3)]]},
	"lane_sign":{"since":2,"name":"Lane sign","size":Vector3(1.65,2.2,.5),"at":Vector3(.12,0,.03),"group":2,"words":["landmark","lane sign","hanging sign","lantern lane sign"],
		"solids":[[Vector3(-.48,1.,.02),Vector3(.36,2.,.34)]],"lights":[Vector3(.79,1.5,.16)],"glow":[.8,2.6]},
	"handcart":{"since":2,"name":"Handcart","size":Vector3(2.25,1.35,1.2),"at":Vector3(.45,0,0),"group":2,"words":["market","handcart","produce cart","barrow"],
		"solids":[[Vector3(0,.55,0),Vector3(1.32,1.1,1.1)],[Vector3(1.08,.5,0),Vector3(.9,.2,.7)]]},
	"harvest_wagon":{"since":2,"name":"Wagon","size":Vector3(3.3,1.6,1.5),"at":Vector3(.43,0,0),"group":2,"words":["market","harvest wagon","wagon","pumpkin wagon"],
		"solids":[[Vector3(0,.6,0),Vector3(2.3,1.2,1.42)],[Vector3(1.6,.25,0),Vector3(.9,.5,.5)]]},
	"bunting":{"since":2,"name":"Bunting","size":Vector3(3.9,3.05,.6),"at":Vector3.ZERO,"group":2,"words":["decor","bunting","flags","party flags"],
		"solids":[[Vector3(-1.7,1.5,.04),Vector3(.34,3.,.38)],[Vector3(1.7,1.5,.04),Vector3(.34,3.,.38)]]},
	"umbrella":{"since":2,"name":"Umbrella","size":Vector3(2.1,1.7,1.7),"at":Vector3(0,0,.05),"group":2,"words":["decor","umbrella","rain umbrella","brolly"],
		"solids":[[Vector3(0,.6,.2),Vector3(1.5,1.2,.9)]]},
	"rope_rail":{"since":2,"name":"Rope fence","size":Vector3(2.4,.9,.32),"at":Vector3.ZERO,"group":3,"words":["fence","rope fence","rope rail"],
		"solids":[[Vector3(0,.45,0),Vector3(2.36,.9,.26)]]},
	"post_rail":{"since":2,"name":"Rail fence","size":Vector3(2.4,.65,.32),"at":Vector3.ZERO,"group":3,"words":["fence","rail fence","garden fence"],
		"solids":[[Vector3(0,.35,0),Vector3(2.36,.7,.22)]]},
	"hydrangea_bed":{"since":2,"name":"Hydrangea","size":Vector3(2.4,.95,1.35),"at":Vector3.ZERO,"group":3,"words":["plant","hydrangea bed","hydrangeas","flower bed"],
		"solids":[[Vector3(0,.4,0),Vector3(2.2,.8,1.14)]]},
	"daisy_bed":{"since":2,"name":"Daisy bed","size":Vector3(1.95,.65,1.2),"at":Vector3.ZERO,"group":3,"words":["plant","daisy bed","bed of daisies"],
		"solids":[[Vector3(0,.3,0),Vector3(1.8,.6,1.02)]]},
	"daisy_tub":{"since":2,"name":"Daisy tub","size":Vector3(.95,1.,.95),"at":Vector3.ZERO,"group":3,"words":["plant","daisy tub","tub of daisies"],
		"solids":[[Vector3(0,.4,0),Vector3(.68,.8,.68)]]},
	"flower_pots":{"since":2,"name":"Pots","size":Vector3(1.2,.75,.9),"at":Vector3(0,0,.05),"group":3,"words":["plant","flower pots","clay pots"],
		"solids":[[Vector3(0,.3,.05),Vector3(1.05,.6,.74)]]},
	"round_bush":{"since":2,"name":"Bush","size":Vector3(1.6,1.05,1.2),"at":Vector3(0,0,.05),"group":3,"words":["plant","round bush","bush","shrub"],
		"solids":[[Vector3(0,.45,.04),Vector3(1.24,.9,.86)]]},
	"little_pine":{"since":2,"name":"Little pine","size":Vector3(1.4,2.8,1.4),"at":Vector3.ZERO,"group":3,"words":["plant","little pine","pine tree","spruce"],
		"solids":[[Vector3(0,1.,0),Vector3(.6,2.,.6)]]},
	# Outdoor kitchen. Places are where stools stand, so a table seats six.
	"stove":{"since":3,"name":"Stove","size":Vector3(3.3,2.75,1.7),"at":Vector3(.06,0,.02),"group":4,"words":["cooking","cooking stove","stove","outdoor kitchen"],
		"solids":[[Vector3(.02,.5,0),Vector3(2.75,1.,.86)],[Vector3(1.46,.2,.3),Vector3(.5,.4,.5)],[Vector3(-1.42,1.2,-.5),Vector3(.2,2.4,.2)],[Vector3(1.42,1.2,-.5),Vector3(.2,2.4,.2)]]},
	"supper_table":{"since":3,"name":"Supper table","size":Vector3(3.6,1.35,3.6),"at":Vector3.ZERO,"group":4,"words":["seating","supper table","dining table","picnic table"],
		"solids":[[Vector3(0,.4,0),Vector3(0,.8,0)]],"round":1.76,"places":6,"ring":1.44,"height":.5},
	"supper_bowls":{"since":3,"name":"Six bowls","size":Vector3(1.7,1.,1.7),"at":Vector3.ZERO,"group":4,"words":["decor","supper bowls","table setting"],
		"solids":[[Vector3(0,.45,0),Vector3(1.6,.9,1.6)]]},
	"tomato_bed":{"since":3,"name":"Tomato bed","size":Vector3(2.4,1.3,1.1),"at":Vector3.ZERO,"group":4,"words":["plant","tomato bed","tomatoes","tomato patch"],
		"solids":[[Vector3(0,.55,0),Vector3(2.3,1.1,1.02)]]},
	"food_peach":{"since":3,"name":"Peach","size":Vector3(0.4,0.4,0.4),"at":Vector3.ZERO,"group":4,"words":["food","ripe peach","peach"],"solids":[[Vector3(0,0.200,0),Vector3(0.32,0.4,0.32)]]},
	"food_berries":{"since":3,"name":"Berries","size":Vector3(0.42,0.3,0.42),"at":Vector3.ZERO,"group":4,"words":["food","berry punnet","berries","punnet"],"solids":[[Vector3(0,0.150,0),Vector3(0.33999999999999997,0.3,0.33999999999999997)]]},
	"food_carrot":{"since":3,"name":"Carrot","size":Vector3(0.35,0.55,0.35),"at":Vector3.ZERO,"group":4,"words":["food","single carrot","carrot"],"solids":[[Vector3(0,0.275,0),Vector3(0.26999999999999996,0.55,0.26999999999999996)]]},
	"food_tomato":{"since":3,"name":"Tomato","size":Vector3(0.4,0.35,0.4),"at":Vector3.ZERO,"group":4,"words":["food","ripe tomato","tomato"],"solids":[[Vector3(0,0.175,0),Vector3(0.32,0.35,0.32)]]},
	"food_flour":{"since":3,"name":"Flour","size":Vector3(0.36,0.4,0.36),"at":Vector3.ZERO,"group":4,"words":["food","sack of flour","flour","flour sack"],"solids":[[Vector3(0,0.200,0),Vector3(0.27999999999999997,0.4,0.27999999999999997)]]},
	"food_mushroom":{"since":3,"name":"Mushroom","size":Vector3(0.45,0.32,0.45),"at":Vector3.ZERO,"group":4,"words":["food","brown mushroom","meadow mushroom"],"solids":[[Vector3(0,0.160,0),Vector3(0.37,0.32,0.37)]]},
	"dish_peach_pie":{"since":3,"name":"Peach pie","size":Vector3(.5,.3,.5),"at":Vector3.ZERO,"group":4,"words":["food","peach pie","pie"],"solids":[[Vector3(0,.12,0),Vector3(.42,.24,.42)]]},
	"dish_berry_tart":{"since":3,"name":"Berry tart","size":Vector3(.5,.3,.5),"at":Vector3.ZERO,"group":4,"words":["food","berry tart","tart"],"solids":[[Vector3(0,.12,0),Vector3(.42,.24,.42)]]},
	"dish_carrot_soup":{"since":3,"name":"Carrot soup","size":Vector3(.5,.3,.5),"at":Vector3.ZERO,"group":4,"words":["food","carrot soup","soup"],"solids":[[Vector3(0,.12,0),Vector3(.42,.24,.42)]]},
	"dish_tomato_stew":{"since":3,"name":"Tomato stew","size":Vector3(.5,.3,.5),"at":Vector3.ZERO,"group":4,"words":["food","tomato stew","stew"],"solids":[[Vector3(0,.12,0),Vector3(.42,.24,.42)]]},
	"dish_mushroom_toast":{"since":3,"name":"Toast","size":Vector3(.5,.3,.5),"at":Vector3.ZERO,"group":4,"words":["food","mushroom toast","toast"],"solids":[[Vector3(0,.12,0),Vector3(.42,.24,.42)]]},
	"dish_fruit_bowl":{"since":3,"name":"Fruit bowl","size":Vector3(.5,.3,.5),"at":Vector3.ZERO,"group":4,"words":["food","fruit bowl","bowl of fruit"],"solids":[[Vector3(0,.12,0),Vector3(.42,.24,.42)]]},
}
static var library:={}

static func paint(color:String,finish:=0,shelter:=Vector3.ZERO)->ShaderMaterial:
	var id:="%s_%d_%s"%[color,finish,shelter]
	if library.has(id):return library[id]
	var mat:=ShaderMaterial.new()
	if finish in [13,14]:
		mat.shader=preload("res://models/fountain.gdshader")
		mat.set_shader_parameter("jet",finish==14)
	elif finish==24:mat.shader=preload("res://models/foam.gdshader")
	else:
		mat.shader=preload("res://models/paint.gdshader")
		mat.set_shader_parameter("pigment",Color(color))
		mat.set_shader_parameter("finish",finish)
		mat.set_shader_parameter("foliage",false)
		mat.set_shader_parameter("shelter",shelter)
	library[id]=mat
	return mat

# Material names read HEX_FINISH. A merged, thinned copy named shadow_0 casts
# every shadow, so the detail is drawn once.
static func dress(scene:Node3D,key:String)->void:
	for node in scene.find_children("*","MeshInstance3D",true,false):
		var code:PackedStringArray=node.mesh.surface_get_material(0).resource_name.split("_")
		if code[0]=="shadow":
			node.set_surface_override_material(0,paint("ffffff"))
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			continue
		node.set_surface_override_material(0,paint(code[0],int(code[1]),ITEMS.get(key,{}).get("shelter",Vector3.ZERO)))
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# The horizon pulls distant roofs down into view. Culling only knows where they stood.
		if ITEMS.has(key) and ITEMS[key].size.y>4.:node.extra_cull_margin=5.
		# The editor hides leaves by name and leaves bark in view.
		if key in ["maple","little_pine"] and int(code[1])==20:node.name="Bark"

static func seen(root:Node)->Array:
	return root.find_children("*","MeshInstance3D",true,false).filter(func(m):return m.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)

# Shapes in local space, as [shape, transform].
static func solids(key:String,factor:=1.)->Array:
	var out:=[]
	for row in ITEMS[key].solids:
		var shape:Shape3D
		if ITEMS[key].has("round"):
			shape=CylinderShape3D.new()
			shape.radius=ITEMS[key].round*factor
			shape.height=row[1].y*factor
		else:
			shape=BoxShape3D.new()
			shape.size=row[1]*factor
		out.append([shape,Transform3D(Basis(Vector3.RIGHT,row[2] if row.size()>2 else 0.),row[0]*factor)])
	return out

static func furnish(body:Node3D,key:String,factor:=1.)->void:
	for part in solids(key,factor):
		var node:=CollisionShape3D.new()
		node.shape=part[0]
		node.transform=part[1]
		body.add_child(node)
	var glow:Array=ITEMS[key].get("glow",[.9,2.6])
	for spot in ITEMS[key].get("lights",[]):
		var lamp:=OmniLight3D.new()
		lamp.position=spot*factor
		lamp.light_color=Color("ffb45c")
		lamp.light_energy=glow[0]
		lamp.omni_range=glow[1]*factor
		# Lamps far down a street stop costing anything.
		lamp.distance_fade_enabled=true
		lamp.distance_fade_begin=17.
		lamp.distance_fade_length=6.
		# Street lamps only cast light once it can be seen. The glass glows all day.
		if key in ["lamp_post","lane_sign"]:
			lamp.set_meta("energy",glow[0])
			lamp.add_to_group("street_lamps")
			lamp.visible=false
		body.add_child(lamp)
	if ITEMS[key].has("smoke"):body.add_child(smoke(ITEMS[key].smoke*factor,factor))
	if ITEMS[key].get("vista",false):body.add_to_group("vistas")

# Slow cotton puffs, like the study.
static func smoke(at:Vector3,factor:=1.)->CPUParticles3D:
	var puffs:=CPUParticles3D.new()
	puffs.position=at
	puffs.amount=10
	puffs.lifetime=6.5
	puffs.preprocess=6.5
	puffs.direction=Vector3(.35,1,0)
	puffs.spread=9.
	puffs.gravity=Vector3.ZERO
	puffs.initial_velocity_min=.2*factor
	puffs.initial_velocity_max=.27*factor
	puffs.scale_amount_min=.8*factor
	puffs.scale_amount_max=1.2*factor
	puffs.scale_amount_curve=Curve.new()
	for p in [Vector2(0,.25),Vector2(.35,.85),Vector2(.75,1.),Vector2(1,0)]:puffs.scale_amount_curve.add_point(p)
	var ball:=SphereMesh.new()
	ball.radius=.27
	ball.height=.5
	ball.radial_segments=20
	ball.rings=10
	puffs.mesh=ball
	puffs.material_override=paint("fff3e6",7)
	puffs.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return puffs
