extends RefCounted
## Village objects for the spawn menu. Models come from art/Village.blend.
## Every value is in the model's own space, with the front at +Z.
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
	"maple":{"name":"Red maple","size":Vector3(1.3,4.4,1.3),"at":Vector3.ZERO,"group":2,"words":["plant","red maple","maple tree","maple"],
		"solids":[[Vector3(0,1.,0),Vector3(.72,2.,.72)]]},
	"carrot_bed":{"name":"Carrot bed","size":Vector3(2.5,.8,1.2),"at":Vector3.ZERO,"group":2,"words":["plant","carrot bed","carrots","carrot patch"],
		"solids":[[Vector3(0,.3,0),Vector3(2.4,.6,1.1)]]},
	"mailbox":{"name":"Mailbox","size":Vector3(.6,1.6,.6),"at":Vector3.ZERO,"group":2,"words":["decor","bunny mailbox","mailbox","letterbox"],
		"solids":[[Vector3(0,.6,0),Vector3(.44,1.2,.5)]]},
	"washing_line":{"name":"Washing","size":Vector3(2.1,1.95,.8),"at":Vector3.ZERO,"group":2,"words":["decor","washing line","clothesline","laundry"],
		"solids":[[Vector3(0,.6,0),Vector3(2.,1.2,.6)]]},
	"lavender_planter":{"name":"Planter","size":Vector3(1.2,1.4,.6),"at":Vector3.ZERO,"group":2,"words":["plant","lavender planter","lavender","planter"],
		"solids":[[Vector3(0,.35,0),Vector3(1.2,.7,.5)]]},
	"tea_set":{"name":"Tea table","size":Vector3(2.3,1.1,1.25),"at":Vector3.ZERO,"group":2,"words":["decor","tea table","tea set"],
		"solids":[[Vector3(0,.4,0),Vector3(2.2,.8,1.1)]]},
	"flower_barrel":{"name":"Barrel","size":Vector3(.9,1.25,.9),"at":Vector3.ZERO,"group":2,"words":["plant","flower barrel","barrel"],
		"solids":[[Vector3(0,.45,0),Vector3(.72,.9,.72)]]},
}
static var library:={}

static func paint(color:String,finish:=0,shelter:=Vector3.ZERO)->ShaderMaterial:
	var id:="%s_%d_%s"%[color,finish,shelter]
	if library.has(id):return library[id]
	var mat:=ShaderMaterial.new()
	if finish in [13,14]:
		mat.shader=preload("res://models/fountain.gdshader")
		mat.set_shader_parameter("jet",finish==14)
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
		node.set_surface_override_material(0,paint(code[0],int(code[1]),ITEMS[key].get("shelter",Vector3.ZERO)))
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# The editor hides leaves by name and leaves bark in view.
		if key=="maple" and int(code[1])==20:node.name="Bark"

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
