extends Node3D
## Riverbend layout prototype. Plain massing marks footprints, doors and
## heights before any building is modelled. Terraces and paths are ordinary
## earthworks, so the editor, saves and routes treat them like player edits.
## Only riverbend.tscn turns this district on.
const EAST:=135.
const CENTER:=Vector2(110,-8)
const HALF:=Vector2(25,19.5)
const BRIDGE:=Vector2(75.6,86.4)
const SQUARE:=Vector3(98.5,0,-1.5)
const FESTIVAL:=Vector3(101.2,0,-.6)
const FESTIVAL_RADIUS:=4.6
# name, position, footprint, wall height, roof height, wall, roof, door offset
const BUILDINGS:=[
	["Town hall",Vector3(97,0,-12.6),Vector2(11,5.5),3.2,2.4,"efe0c2","7f9d63",Vector3(0,0,4.1)],
	["Bakery",Vector3(118.2,0,-6.6),Vector2(5.3,5),3.1,2.3,"f0cf8b","c9775a",Vector3(0,0,2.5)],
	["Tailor",Vector3(125.7,0,-6.6),Vector2(5.3,5),3.1,2.5,"9fc0bb","6d9474",Vector3(0,0,2.5)],
	["Rabbit's home",Vector3(90.6,1.5,-22.7),Vector2(5,4.4),2.5,2.1,"efe3cc","7d9b6a",Vector3(0,0,2.2)],
	["Lavender home",Vector3(98.8,1.5,-22.9),Vector2(5,4),2.5,2.4,"efe3cc","a08cc0",Vector3(0,0,2.)],
	["Pip's home",Vector3(107.4,1.5,-22.9),Vector2(5,4),2.5,2.3,"ecd6b0","c46f48",Vector3(0,0,2.)],
	["Hilltop home",Vector3(125,3.,-23.4),Vector2(5,3.8),2.5,2.2,"efe3cc","c9775a",Vector3(0,0,1.9)],
]
const SIDE_DOOR:=Vector3(120.85,0,-6.6)
const STALLS:=[["Fruit cart",Vector3(104.8,0,-8.2),"dd8d78"],["Flower cart",Vector3(108.3,0,-8.2),"8fae6a"]]
const STAIRS:=[[Vector2i(88,-9),4],[Vector2i(116,-22),5]]
const RAMPS:=[[Vector2i(110,-10),0],[Vector2i(112,-10),0]]
var river

static func levels()->Dictionary:
	var tiers:={}
	for x in range(87,132):
		for z in range(-27,-11):
			if z<=-17 or x<=90 or (x>=110 and z<=-13):tiers[Vector2i(x,z)]=1
			if x>=119 and x<=129 and z>=-26 and z<=-20:tiers[Vector2i(x,z)]=2
	return tiers

func outline()->PackedVector2Array:
	var ring:=PackedVector2Array()
	for i in 128:
		var t:=TAU*i/128.
		var u:=Vector2(cos(t),sin(t))
		var r:=pow(pow(absf(u.x/HALF.x),6.)+pow(absf(u.y/HALF.y),6.),-1./6.)
		r*=1.+.011*sin(7.*t+.4)+.008*cos(11.*t)
		ring.append(CENTER+u*r)
	return ring

# Runs before planting so the new shore joins the shared margins.
func shore(owner_river):
	river=owner_river
	var ring:=outline()
	var bank:=PackedVector2Array()
	for p in ring:bank.append(Vector2(p.x,-p.y))
	river.banks.append(bank)
	var body:=StaticBody3D.new()
	body.add_to_group("shore")
	add_child(body)
	var shape:=CollisionPolygon3D.new()
	shape.polygon=bank
	shape.depth=4.
	shape.rotation.x=-PI*.5
	shape.position.y=-2.
	body.add_child(shape)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lip:Array[Vector3]=[]
	for p in ring:lip.append(Vector3(p.x,.03,p.y))
	var order:=Geometry2D.triangulate_polygon(ring)
	st.set_normal(Vector3.UP)
	st.set_uv(Vector2(1,0))
	for i in range(0,order.size(),3):
		var a:=lip[order[i]]
		var b:=lip[order[i+1]]
		var c:=lip[order[i+2]]
		if (b-a).cross(c-a).y>0.:
			var swap:=b
			b=c
			c=swap
		river.split_grass(st,a,b,c)
	for i in lip.size():
		var a:=lip[i-1]
		var b:=lip[i]
		var out:=Vector3.UP.cross(b-a).normalized()
		for band in [[0.,.0,-.2,.1,9],[-.2,.1,-1.6,.0,7]]:
			var quad:=[a+Vector3.UP*band[0]+out*band[1],b+Vector3.UP*band[0]+out*band[1],b+Vector3.UP*band[2]+out*band[3],a+Vector3.UP*band[2]+out*band[3]]
			st.set_normal(out)
			st.set_uv(Vector2(band[4],0))
			for j in [0,1,2,0,2,3]:st.add_vertex(quad[j])
	var ground:=MeshInstance3D.new()
	ground.mesh=st.commit()
	ground.material_override=river.works.surface
	add_child(ground)
	river.works.register_rim(lip,Transform3D.IDENTITY)
	var span:=BRIDGE.y-BRIDGE.x
	var mid:=(BRIDGE.x+BRIDGE.y)*.5
	river.barrier(Vector3(mid,-1.5,0),Vector3(span,3.,3.1))
	for side in [-1,1]:river.barrier(Vector3(mid,2.,side*1.62),Vector3(span-1.,4.,.24))
	# Contain swimmers around the new shore, open to the cove at the crossing.
	river.barrier(Vector3(81,0,-21),Vector3(1,8,18))
	river.barrier(Vector3(109,0,-31),Vector3(57,8,1))
	river.barrier(Vector3(109,0,14.5),Vector3(57,8,1))
	river.barrier(Vector3(138,0,-8),Vector3(1,8,46))

func on_bridge(p:Vector3,reach:float)->bool:
	return absf(p.z)+reach<1.46 and p.x>=BRIDGE.x-.6 and p.x<=BRIDGE.y+.6

# Terraces and paths go straight into the editable layers.
func terrain():
	var works=river.works
	works.plaza=preload("res://terrain/plaza.gd").new(Vector2(SQUARE.x,SQUARE.z))
	var tiers:=levels()
	for k in tiers:
		if river.bank_fits(works.center(k),Vector2.ONE*.8):works.levels[k]=tiers[k]
	for row in STAIRS+RAMPS:works.links[row[0]]=row[1]
	works.index_links()
	for x in range(172,264):
		for z in range(-54,22):
			var k:=Vector2i(x,z)
			var p:Vector3=works.center(k)*.5
			if works.spans.has(works.cell(p)) or not works.land(p,.249):continue
			var finish:=paving(p)
			# Quarter each cell along the rim so the square stays round.
			var mask:=0
			for i in 4:
				var part:Vector2=Vector2(p.x,p.z)+works.EDGES[i]*.5
				if part.distance_to(Vector2(SQUARE.x,SQUARE.z))<8.25:mask|=1<<i
			finish=works.combine(finish,mask,4)
			if finish>0:works.finishes[k]=finish
	for k in works.levels:works.mark(k)
	for a in works.links:
		for k in works.footprint(a,works.links[a]%4,true):works.mark(k)
	for k in works.finishes:works.mark(Vector2i(k.x>>1,k.y>>1))
	works.flush()

func paving(p:Vector3)->int:
	var flat:=Vector2(p.x,p.z)
	# Square, then the streets that leave it.
	if absf(p.z)<1.5 and p.x<92.:return 3
	if absf(p.z)<2.6 and p.x>105. and p.x<130.:return 3
	if p.x>110. and p.x<114. and p.z> -10. and p.z<0.:return 3
	if p.x>88. and p.x<90. and p.z> -9. and p.z<0.:return 3
	if p.x>121. and p.x<123. and p.z> -8. and p.z<0.:return 3
	# Paving runs up to both shop fronts.
	if p.x>115. and p.x<130. and p.z> -4.4 and p.z<0.:return 3
	# Lantern Lane
	if p.z< -17.8 and p.z> -20. and p.x>88. and p.x<116.:return 3
	if p.x>88. and p.x<90. and p.z< -11. and p.z> -20.:return 3
	if p.x>110. and p.x<114. and p.z< -13. and p.z> -20.:return 3
	if p.x>114. and p.x<116. and p.z< -18. and p.z> -22.:return 3
	if p.x>119. and p.x<126. and p.z> -22. and p.z< -20.:return 3
	return 0

func paint(color:String,finish:=0)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://models/paint.gdshader")
	mat.set_shader_parameter("pigment",Color(color))
	mat.set_shader_parameter("finish",finish)
	mat.set_shader_parameter("foliage",false)
	return mat

func piece(parent:Node3D,mesh:Mesh,at:Vector3,color:String,finish:=0)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.position=at
	node.material_override=paint(color,finish)
	parent.add_child(node)
	return node

# Split boxes and gables into short spans so the curved view bends them evenly.
func block(size:Vector3)->BoxMesh:
	var mesh:=BoxMesh.new()
	mesh.size=size
	mesh.subdivide_width=int(size.x)
	mesh.subdivide_depth=int(size.z)
	mesh.subdivide_height=int(size.y)
	return mesh

func solid(title:String,at:Vector3,size:Vector3)->StaticBody3D:
	var body:=StaticBody3D.new()
	body.name=title.validate_node_name()
	body.position=at
	add_child(body)
	var shape:=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=size
	shape.position.y=size.y*.5
	body.add_child(shape)
	return body

# Finished art from art/Village.blend. Material names read HEX_FINISH. A merged,
# thinned copy named shadow_0 casts every shadow, so the detail is drawn once.
func model(parent:Node3D,title:String)->Array:
	var scene:Node3D=load("res://models/riverbend/%s.glb"%title).instantiate()
	parent.add_child(scene)
	var meshes:=[]
	for node in scene.find_children("*","MeshInstance3D",true,false):
		var code:PackedStringArray=node.mesh.surface_get_material(0).resource_name.split("_")
		if code[0]=="shadow":
			node.material_override=paint("ffffff")
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			continue
		meshes.append(node)
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if int(code[1]) in [13,14]:
			node.material_override=ShaderMaterial.new()
			node.material_override.shader=preload("res://models/fountain.gdshader")
			node.material_override.set_shader_parameter("jet",int(code[1])==14)
			continue
		node.material_override=paint(code[0],int(code[1]))
	return meshes

func barrier(body:StaticBody3D,at:Vector3,size:Vector3,tilt:=0.):
	var shape:=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=size
	shape.position=at
	shape.rotation.x=tilt
	body.add_child(shape)

func town_hall(row:Array,camera):
	var body:=solid(row[0],row[1],Vector3(row[2].x,row[3],row[2].y))
	barrier(body,Vector3(0,1.6,2.75),Vector3(4.6,3.2,.9))
	# A ramp under the front steps, with a cheek wall and urn on each side.
	barrier(body,Vector3(0,.66,3.42),Vector3(3.3,.12,.56))
	barrier(body,Vector3(0,.29,4.38),Vector3(3.3,.12,1.54),atan2(.72,1.36))
	for s in [-1,1]:
		barrier(body,Vector3(s*2.,.42,4.2),Vector3(.52,.84,1.86))
		barrier(body,Vector3(s*2.78,.6,3.86),Vector3(.8,1.2,.8))
		var glow:=OmniLight3D.new()
		glow.position=Vector3(s*2.02,2.42,3.54)
		glow.light_color=Color("ffb45c")
		glow.light_energy=1.1
		glow.omni_range=3.4
		body.add_child(glow)
	camera.register_obstacle(body,model(body,"townhall"),false)
	fade_early(camera)
	camera.vistas.append(row[1]+Vector3(0,0,5.5))

# Model, then solid street furniture as centre and size, warm lights and the chimney top.
const SHOPS:={
	"Bakery":["bakery",[[Vector3(-2.,.5,3.02),Vector3(.76,1.,.76)],[Vector3(-1.2,.3,3.12),Vector3(.6,.6,.6)],[Vector3(1.62,.3,3.05),Vector3(.66,.6,.66)]],[Vector3(.38,2.1,2.),Vector3(-2.64,2.4,3.),Vector3(2.36,2.4,3.)],Vector3(1.4,6.,-.9)],
	"Tailor":["tailor",[[Vector3(-1.55,.8,3.02),Vector3(1.94,1.6,.86)],[Vector3(2.38,.6,3.),Vector3(.7,1.2,.7)]],[Vector3(.85,2.,1.9)],Vector3(1.35,6.15,-1.1)],
}

func shop(row:Array,camera):
	var plan:Array=SHOPS[row[0]]
	var body:=solid(row[0],row[1],Vector3(row[2].x,row[3],row[2].y))
	for item in plan[1]:barrier(body,item[0],item[1])
	for spot in plan[2]:
		var glow:=OmniLight3D.new()
		glow.position=spot
		glow.light_color=Color("ffb45c")
		glow.light_energy=.9
		glow.omni_range=2.6
		body.add_child(glow)
	var meshes:=model(body,plan[0])
	for node in meshes:node.material_override.set_shader_parameter("shelter",Vector3(2.5,2.85,2.48))
	camera.register_obstacle(body,meshes,false)
	fade_early(camera)
	body.add_child(smoke(plan[3]))

# Slow cotton puffs, like the study.
func smoke(at:Vector3)->CPUParticles3D:
	var puffs:=CPUParticles3D.new()
	puffs.position=at
	puffs.amount=5
	puffs.lifetime=6.5
	puffs.preprocess=6.5
	puffs.direction=Vector3(.35,1,0)
	puffs.spread=9.
	puffs.gravity=Vector3.ZERO
	puffs.initial_velocity_min=.2
	puffs.initial_velocity_max=.27
	puffs.scale_amount_min=.8
	puffs.scale_amount_max=1.2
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

func house(row:Array,camera):
	if row[0]=="Town hall":
		town_hall(row,camera)
		return
	if row[0] in SHOPS:
		shop(row,camera)
		return
	var foot:Vector2=row[2]
	var body:=solid(row[0],row[1],Vector3(foot.x,row[3],foot.y))
	piece(body,block(Vector3(foot.x,row[3],foot.y)),Vector3.UP*row[3]*.5,row[5])
	var roof:=PrismMesh.new()
	roof.size=Vector3(foot.y+.9,row[4],foot.x+.8)
	roof.subdivide_depth=int(foot.x)
	roof.subdivide_width=4
	roof.subdivide_height=3
	piece(body,roof,Vector3.UP*(row[3]+row[4]*.5),row[6]).rotation.y=PI*.5
	piece(body,block(Vector3(1.5,2.1,.14)),row[7]+Vector3.UP*1.05,"d1705e")
	camera.register_obstacle(body,body.find_children("*","MeshInstance3D",true,false),false)
	fade_early(camera)

# Fade a roof beside the lane too, before it fills half the view.
func fade_early(camera):
	var item=camera.obstacles.back()
	item.close=true
	item.bounds=AABB(item.bounds.position-Vector3(4,0,0),item.bounds.size+Vector3(8,0,0))

const CLOCK:=Vector3(97,4.42,-9.2)
const BOARD:=Vector3(92,0,-6.2)
const FOUNTAIN:=Vector3(94,0,3.4)

func fountain(camera):
	var body:=StaticBody3D.new()
	body.name="Fountain"
	body.position=FOUNTAIN
	add_child(body)
	# The planted curb is the edge. Nobody walks through the daisies.
	var round_edge:=CollisionShape3D.new()
	round_edge.shape=CylinderShape3D.new()
	round_edge.shape.radius=2.34
	round_edge.shape.height=1.4
	round_edge.position.y=.7
	body.add_child(round_edge)
	camera.register_obstacle(body,model(body,"fountain"),false)


# Lighting is paid per pixel. Large windows draw the village at about 1280 x 720
# and sharpen it up to size. Menus and speech keep the full resolution.
const PIXELS:=1280.*720.
func fit_window():
	var view:=get_viewport()
	var size:=Vector2(get_window().size)
	view.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR
	view.fsr_sharpness=.7
	view.scaling_3d_scale=clampf(sqrt(PIXELS/maxf(size.x*size.y,1.)),.5,1.)

# The village studies show crisp midday air. Keep this grade off the main island.
func clear_air(world):
	world.get_node("WorldSettings").haze=.25
	var air:Environment=world.get_node("Day").environment
	air.glow_bloom=0.
	air.adjustment_enabled=true
	air.adjustment_contrast=1.08
	air.adjustment_saturation=1.03
	air.adjustment_brightness=1.03

func furnish(world):
	var camera=world.get_node("Camera")
	for row in BUILDINGS:house(row,camera)
	var peach:=solid(STALLS[0][0],STALLS[0][1],Vector3(3.4,1.,1.7))
	barrier(peach,Vector3(-1.4,.3,1.),Vector3(1.4,.6,.7))
	barrier(peach,Vector3(1.72,.3,.82),Vector3(.6,.6,.6))
	camera.register_obstacle(peach,model(peach,"peach_stall"),false)
	var blooms:=solid(STALLS[1][0],STALLS[1][1],Vector3(2.8,1.,1.5))
	barrier(blooms,Vector3(-.82,.3,.98),Vector3(.72,.6,.48))
	camera.register_obstacle(blooms,model(blooms,"flower_cart"),false)
	fountain(camera)
	var board:=solid("Notice board",BOARD,Vector3(2.6,2.,.4))
	barrier(board,Vector3(-.38,.22,.55),Vector3(1.64,.44,.44))
	camera.register_obstacle(board,model(board,"notice_board"),false)
	clear_air(world)
	# Nothing past the far shore needs a shadow. A shorter range also sharpens near ones.
	world.get_node("Sun").directional_shadow_max_distance=60.
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
	fit_window()
	get_viewport().size_changed.connect(fit_window)
	var deck:=Node3D.new()
	add_child(deck)
	for i in 27:
		piece(deck,block(Vector3(.37,.14,3.1)),Vector3(BRIDGE.x+.2+i*.4,-.03,0),"b77e56" if i%2 else "c08a60",1)
	for side in [-1,1]:
		for i in 6:piece(deck,block(Vector3(.24,1.1,.24)),Vector3(BRIDGE.x+.6+i*1.92,.5,side*1.62),"98522e",1)
		piece(deck,block(Vector3(BRIDGE.y-BRIDGE.x-.9,.12,.12)),Vector3((BRIDGE.x+BRIDGE.y)*.5,.88,side*1.62),"b77e56",1)
	for row in [["lantern",90.8,-3.2],["lantern",90.4,6.],["lantern",107.4,3.6],["bench",100.8,-8.],["lantern",91.,-16.4],["lantern",115.8,-16.6],["flowers",93.2,-9.],["flowers",102.2,-9.4],["flowers",87.6,3.4],["cherry",106.4,-13.6],["orchard",131.4,-3.]]:
		world.starter([row[0],row[1],row[2],0.])
