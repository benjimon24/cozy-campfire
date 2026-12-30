extends Node3D
## Riverbend layout. Terraces and paths are ordinary earthworks and buildings
## are ordinary props, so the editor, saves and routes treat them like player edits.
## Only riverbend.tscn turns this district on.
const EAST:=135.
const CENTER:=Vector2(110,-8)
const HALF:=Vector2(25,19.5)
const BRIDGE:=Vector2(75.6,86.4)
const SQUARE:=Vector3(98.5,0,-1.5)
const FESTIVAL:=Vector3(101.2,0,-.6)
const FESTIVAL_RADIUS:=4.6
# name, position, spawn menu key, offset to the door or the foot of its steps
const BUILDINGS:=[
	["Town hall",Vector3(97,0,-12.6),"townhall",Vector3(0,0,4.1)],
	["Bakery",Vector3(118.2,0,-6.6),"bakery",Vector3(0,0,2.5)],
	["Tailor",Vector3(125.7,0,-6.6),"tailor",Vector3(0,0,2.5)],
	["Rabbit's home",Vector3(92.7,1.5,-23.6),"rabbit_home",Vector3(.98,0,2.)],
	["Lavender home",Vector3(99.2,1.5,-23.5),"lavender_home",Vector3(-1.42,0,1.9)],
	["Pip's home",Vector3(106.9,1.5,-24.2),"pip_home",Vector3(.72,0,3.5)],
	["Hilltop home",Vector3(125,3.,-23.7),"hilltop_home",Vector3(.82,0,1.9)],
]
const SIDE_DOOR:=Vector3(120.85,0,-6.6)
const STALLS:=[["Fruit cart",Vector3(104.8,0,-8.2),"peach_stall"],["Flower cart",Vector3(108.3,0,-8.2),"flower_cart"]]
const KIT:=preload("res://riverbend/kit.gd")
const STAIRS:=[[Vector2i(88,-9),4],[Vector2i(116,-22),5]]
const RAMPS:=[[Vector2i(110,-10),0],[Vector2i(112,-10),0]]
var river
var wildlife:=preload("res://riverbend/wildlife.gd").new()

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
	var dressing:=preload("res://riverbend/bank.gd").new()
	add_child(dressing)
	dressing.build(lip,river.works.surface,ROCKS)
	river.get_node("Water").get_active_material(0).set_shader_parameter("village",Vector4(CENTER.x,CENTER.y,HALF.x,HALF.y))
	arch()
	# Contain swimmers around the new shore, open to the cove at the crossing.
	river.barrier(Vector3(81,0,-21),Vector3(1,8,18))
	river.barrier(Vector3(109,0,-31),Vector3(57,8,1))
	river.barrier(Vector3(109,0,14.5),Vector3(57,8,1))
	river.barrier(Vector3(138,0,-8),Vector3(1,8,46))

# Height of the arched deck. art/village_bridge.py follows the same curve.
const CREST:=1.25
func deck(x:float)->float:
	var t:=(x-(BRIDGE.x+BRIDGE.y)*.5)/((BRIDGE.y-BRIDGE.x)*.5)
	return CREST*maxf(0.,1.-t*t)

# Walkable planks and tall invisible rails, cut into short spans along the curve.
# The water underneath stays open.
func arch():
	var body:=StaticBody3D.new()
	add_child(body)
	var count:=20
	for i in count:
		var a:=lerpf(BRIDGE.x-.05,BRIDGE.y+.05,i/float(count))
		var b:=lerpf(BRIDGE.x-.05,BRIDGE.y+.05,(i+1.)/count)
		for part in [[-1.6,1.6,-.3,0.],[-1.74,-1.5,-.3,3.6],[1.5,1.74,-.3,3.6]]:
			if part[3]>0. and (i==0 or i==count-1):continue
			var shape:=ConvexPolygonShape3D.new()
			var corners:=PackedVector3Array()
			for x in [a,b]:
				for z in [part[0],part[1]]:
					for y in [part[2],part[3]]:corners.append(Vector3(x,deck(x)+y,z))
			shape.points=corners
			var node:=CollisionShape3D.new()
			node.shape=shape
			body.add_child(node)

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
	if p.x>119. and p.x<126.5 and p.z> -22. and p.z< -20. and (p.z> -21. or p.x<121. or p.x>125.):return 3
	return 0

# name, x, z, turn. Kept clear of the bridge and of open bank where Rabbit climbs out.
const ROCKS:=[["boulder",85.3,2.7,.3],["tall_boulder",84.7,-2.6,1.1],["river_rocks",84.,4.6,.2],["boulder",86.2,7.,-.5],["lily_pads",83.4,6.6,.6],["tall_boulder",88.6,9.7,2.],["river_rocks",90.6,11.6,1.],["boulder",93.6,11.7,.1],["lily_pads",92.2,12.9,2.2],["tall_boulder",97.6,12.2,.4],["boulder",102.4,12.4,-.2],["river_rocks",105.2,12.9,.4],["lily_pads",99.8,12.9,4.],["boulder",112.6,12.3,.5],["tall_boulder",119.4,12.1,1.7],["river_rocks",116.,12.9,2.6],["boulder",127.2,11.2,-.7],["tall_boulder",84.6,-9.4,.8],["boulder",84.4,-14.,1.4]]

# name, x, z, turn. Streets keep 2.6 m clear and the festival circle stays open.
const STREET:=[
	# Bridge and west street
	["rope_rail",88.9,2.05,0.],["signpost",91.,2.75,.25],["lamp_post",87.2,-2.2,0.],["round_bush",89.2,4.7,.4],["lamp_post",87.3,-6.4,0.],["round_bush",87.1,-8.4,1.6],
	# South rim of the square: two fence arcs with a lit gap between them
	["rope_rail",104.59,5.26,.733],["rope_rail",102.56,6.64,.463],["rope_rail",96.92,7.46,-.175],["rope_rail",94.58,6.71,-.445],
	["lamp_post",101.05,7.35,0.],["lamp_post",98.55,7.75,0.],["hydrangea_bed",104.45,6.95,.6],["post_rail",105.05,7.85,.6],["hydrangea_bed",95.2,8.1,-.35],["post_rail",94.85,9.05,-.35],["daisy_bed",106.6,5.9,.5],
	# Market street
	["harvest_wagon",107.6,-4.6,.12],["lamp_post",110.3,3.1,0.],["post_rail",112.2,3.1,0.],["post_rail",114.6,3.1,0.],["hydrangea_bed",113.4,4.1,0.],["lamp_post",117.6,3.1,0.],
	["handcart",119.8,1.7,.22],["post_rail",121.2,3.1,0.],["post_rail",123.6,3.1,0.],["daisy_bed",122.4,4.2,0.],["round_bush",125.8,3.8,0.],["lamp_post",128.4,3.1,0.],
	["lamp_post",114.6,-3.5,0.],["round_bush",114.9,-8.4,1.57],["daisy_tub",129.3,-3.9,0.],["bunting",112.,-7.6,0.],["round_bush",115.7,4.3,.2],["daisy_tub",118.6,3.7,0.],["round_bush",120.2,4.3,3.],["flower_pots",129.5,-5.4,1.2],
	["round_bush",107.6,8.2,.3],["little_pine",127.6,7.4,0.],["little_pine",129.4,5.2,1.],["little_pine",104.2,-11.7,0.],
	# Lantern Lane, with a rope along the drop
	["rope_rail",93.2,-17.28,0.],["rope_rail",95.6,-17.28,0.],["rope_rail",98.,-17.28,0.],["rope_rail",100.4,-17.28,0.],["rope_rail",102.8,-17.28,0.],["rope_rail",105.2,-17.28,0.],
	["lamp_post",107.2,-17.35,0.],["lamp_post",96.1,-20.6,0.],["lane_sign",110.6,-20.7,0.],["round_bush",89.2,-21.8,.5],["hydrangea_bed",112.9,-21.2,0.],["daisy_tub",111.2,-21.9,0.],
	# Upper garden: one rail along the drop, planted behind, and a border under the terrace
	["post_rail",116.4,-13.45,0.],["post_rail",118.8,-13.45,0.],["post_rail",121.2,-13.45,0.],["post_rail",123.6,-13.45,0.],["post_rail",126.,-13.45,0.],
	["hydrangea_bed",118.2,-14.5,0.],["round_bush",120.4,-14.5,.2],["daisy_bed",122.4,-14.5,0.],["hydrangea_bed",125.,-14.5,3.1],["little_pine",128.6,-16.4,.5],
	["round_bush",121.4,-18.3,0.],["daisy_bed",123.4,-18.2,0.],["round_bush",125.5,-18.25,0.],
	["rope_rail",122.4,-19.32,0.],["rope_rail",124.8,-19.32,0.],["little_pine",120.6,-24.6,0.],
]

const KITCHEN:=[["stove",118.6,6.1,0.],["supper_table",110.6,7.3,0.],["supper_table",115.2,8.4,.4],["tomato_bed",123.2,7.2,0.]]

const CLOCK:=Vector3(97,4.35,-9.2)
const BOARD:=Vector3(92,0,-6.2)
const FOUNTAIN:=Vector3(94,0,3.4)

# Lighting is paid per pixel. Large windows draw the village at about 1200 x 675
# and sharpen it up to size. Menus and speech keep the full resolution.
const PIXELS:=1200.*675.
func fit_window():
	var view:=get_viewport()
	var size:=Vector2(get_window().size)
	view.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR
	view.fsr_sharpness=.7
	view.scaling_3d_scale=clampf(sqrt(PIXELS/maxf(size.x*size.y,1.)),.5,1.)

# Loose grass and flowers on open lawn, clear of paving and buildings.
func plant():
	var clear:=[]
	for row in BUILDINGS+STALLS:clear.append([row[1]+KIT.ITEMS[row[2]].at,Vector2(KIT.ITEMS[row[2]].size.x,KIT.ITEMS[row[2]].size.z)*.5+Vector2.ONE*.1])
	clear.append([FOUNTAIN,Vector2(3.,3.)])
	for row in STREET:clear.append([Vector3(row[1],0,row[2]),Vector2(.7,.5)])
	for row in KITCHEN:clear.append([Vector3(row[1],0,row[2]),Vector2(KIT.ITEMS[row[0]].size.x,KIT.ITEMS[row[0]].size.z)*.5+Vector2.ONE*.1])
	wildlife.lawn(river,clear)

# Reshaped or repaved ground gets fresh tufts once the player pauses.
var due:=-1.
func replant():
	if is_instance_valid(wildlife.beds):due=.6

func _process(dt:float):
	# The raised camera sees the most and the farthest, so distant shapes simplify sooner.
	var camera=river.get_parent().get_node_or_null("Camera")
	if camera and camera.get("orbit"):get_viewport().mesh_lod_threshold=lerpf(1.,2.6,smoothstep(.35,.65,camera.orbit.pitch))
	if due<0.:return
	due-=dt
	if due<0.:plant()

# The village studies show crisp midday air. Keep this grade off the main island.
func clear_air(world):
	world.get_node("WorldSettings").haze=.25
	var air:Environment=world.get_node("Day").environment
	air.glow_bloom=0.
	air.adjustment_enabled=true
	air.adjustment_contrast=1.08
	air.adjustment_saturation=1.03
	air.adjustment_brightness=1.03

# Every building and prop is an ordinary starter, so the editor can move, turn,
# copy or delete it, and saves keep the result.
func furnish(world):
	for row in BUILDINGS+STALLS:world.starter([row[2],row[1].x,row[1].z,0.],"village_"+row[2])
	for row in [["fountain",FOUNTAIN.x,FOUNTAIN.z],["notice_board",BOARD.x,BOARD.z],["maple",110.4,-23.2],["carrot_bed",91.44,-20.72],["mailbox",94.82,-20.72],["lavender_planter",99.44,-20.98],["washing_line",102.95,-21.2],["flower_barrel",128.2,-21.3]]:
		world.starter([row[0],row[1],row[2],0.],"village_"+row[0])
	# Riverside kitchen: a stove, two tables and a tomato bed on the lawn below Market Street.
	for row in KITCHEN:world.starter(row,"village_kitchen_%s_%d"%[row[0],int(row[1])])
	# Loose rocks and pads along the banks the player sees most.
	for i in ROCKS.size():world.starter(ROCKS[i],"village_shore_%d"%i)
	# Street pieces keep a numbered name per kind, so spots can move between versions.
	var tally:={}
	for row in STREET:
		tally[row[0]]=tally.get(row[0],0)+1
		world.starter(row,"village_%s_%d"%[row[0],tally[row[0]]])
	clear_air(world)
	# Nothing past the far shore needs a shadow. A shorter range also sharpens near ones.
	world.get_node("Sun").directional_shadow_max_distance=60.
	# The flat water has nothing beneath it worth shading.
	river.get_node("Water").cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
	fit_window()
	get_viewport().size_changed.connect(fit_window)
	var planks:=Node3D.new()
	add_child(planks)
	planks.add_child(preload("res://models/riverbend/bridge.glb").instantiate())
	KIT.dress(planks,"bridge")
	planks.position=Vector3((BRIDGE.x+BRIDGE.y)*.5,0,0)
	add_child(wildlife)
	wildlife.shoals()
	plant()
	# Named for its first spot, which saves already use.
	world.starter(["bench",101.2,-8.,0.],"bench@100.800,-8.000")
	for row in [["lantern",90.8,-3.2],["lantern",90.4,6.],["lantern",107.4,3.6],["lantern",91.,-16.4],["lantern",115.8,-16.6],["flowers",93.2,-9.],["flowers",102.2,-9.4],["flowers",87.6,3.4],["cherry",106.4,-13.6],["orchard",131.4,-3.],["mushrooms",126.4,8.6],["mushrooms",105.4,-13.],["mushrooms",129.9,-8.7]]:
		world.starter([row[0],row[1],row[2],0.])
