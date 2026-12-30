extends Node3D
## Dresses the Riverbend shore: a wall of rounded slabs and a thick turf lip.
## Part of the terrain, like the cliffs. Loose boulders are ordinary props.
const KIT:=preload("res://riverbend/kit.gd")
const UP:=Vector3.UP
# Half width of each slab in art/village_shore.py.
const SLABS:={"bank_a":.70,"bank_b":.50,"bank_c":.84,"bank_d":.46}
const SPAN:=1.
var rng:=RandomNumberGenerator.new()
var meadow:=preload("res://terrain/meadow.gd").new()

func build(ring:Array[Vector3],surface:Material,rocks:Array):
	rng.seed=4107
	var length:=0.
	for i in ring.size():length+=ring[i].distance_to(ring[i-1])
	# Split the ring so the side out of view is not drawn.
	var stones:={}
	var names:=SLABS.keys()
	var cursor:=0.
	var last:=""
	while cursor<length-.3:
		var id:String=names[rng.randi()%names.size()]
		if id==last:continue
		last=id
		var size:=rng.randf_range(.92,1.12)
		var half:float=SLABS[id]*size
		var spot:=along(ring,cursor+half*.80)
		cursor+=half*1.68
		var basis:=Basis(UP.cross(spot[1]),UP,spot[1]).rotated(UP,rng.randf_range(-.16,.16)).scaled(Vector3(size,1.,size))
		var at:Vector3=spot[0]+spot[1]*rng.randf_range(.12,.30)
		# Upright stones stand in front of the turf. Low ones tuck beneath it.
		if id in ["bank_a","bank_d"]:at+=spot[1]*.20
		add(stones,[id,quarter(spot[1])],Transform3D(basis,at))
		# Now and then a small stone steps down into the water.
		if rng.randf()<.34:
			var step:=along(ring,maxf(0.,cursor-half*rng.randf_range(.2,1.4)))
			var small:=rng.randf_range(.62,.82)
			add(stones,["bank_b",quarter(step[1])],Transform3D(basis.rotated(UP,rng.randf_range(-.7,.7)).scaled(Vector3(small,1.,small)),step[0]+step[1]*rng.randf_range(.66,.86)-UP*rng.randf_range(.02,.14)))
	for key in stones:
		var scene:Node3D=load("res://models/riverbend/%s.glb"%key[0]).instantiate()
		for part in scene.find_children("*","MeshInstance3D",true,false):
			var code:PackedStringArray=part.mesh.surface_get_material(0).resource_name.split("_")
			# Each stone ships with one thinned copy that casts for all its parts.
			if code[0]=="shadow":scatter(part.mesh,KIT.paint("ffffff"),stones[key],GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
			else:scatter(part.mesh,KIT.paint(code[0],int(code[1])),stones[key],GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		scene.free()
	var turf:={}
	var count:=roundi(length/SPAN)
	for i in count:
		var spot:=along(ring,(i+.5)*length/count)
		if absf(spot[0].z)<1.8 and spot[1].x<-.5:continue
		var basis:=Basis(UP.cross(spot[1]),UP,spot[1]).scaled(Vector3(1.04*length/count,1.,1.))
		add(turf,[rng.randi()%3,quarter(spot[1])],Transform3D(basis,Vector3(spot[0].x,.03,spot[0].z)))
	var fringes:=[]
	# A second copy with a fifth of the blades, each wider, casts the shade.
	var shades:=[]
	for i in 3:
		fringes.append(fringe(70+i))
		shades.append(fringe(70+i,136,1.9))
	# Daisy clumps sit just inside the lip, a few metres apart.
	var clumps:=[]
	for i in 4:clumps.append(clump(90+i))
	var beds:={}
	cursor=1.2
	while cursor<length-1.:
		var spot:=along(ring,cursor)
		cursor+=rng.randf_range(.8,2.6)
		if absf(spot[0].z)<3.2 and spot[1].x<-.5:continue
		if rocks.any(func(r):return Vector2(r[1]-spot[0].x,r[2]-spot[0].z).length()<1.5):continue
		var size:=rng.randf_range(1.8,2.5)
		add(beds,[rng.randi()%4,quarter(spot[1])],Transform3D(Basis(UP,rng.randf_range(-.6,.6)).scaled(Vector3.ONE*size),spot[0]-spot[1]*rng.randf_range(-.02,.26)+UP*.05))
	for key in beds:scatter(clumps[key[0]],surface,beds[key],GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	for key in turf:
		scatter(fringes[key[0]],surface,turf[key],GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		scatter(shades[key[0]],surface,turf[key],GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)

func add(table:Dictionary,key:Array,where:Transform3D):
	if not table.has(key):table[key]=[]
	table[key].append(where)

func quarter(out:Vector3)->int:
	return posmod(roundi(atan2(out.x,out.z)/(PI*.5)),4)

# Point on the ring and the direction out to sea.
func along(ring:Array[Vector3],distance:float)->Array:
	for i in ring.size():
		var a:=ring[i-1]
		var b:=ring[i]
		var span:=a.distance_to(b)
		if distance<=span:return [a.lerp(b,distance/span),UP.cross(b-a).normalized()]
		distance-=span
	return along(ring,distance)

func scatter(mesh:Mesh,material:Material,spots:Array,shadow:GeometryInstance3D.ShadowCastingSetting):
	var many:=MultiMesh.new()
	many.transform_format=MultiMesh.TRANSFORM_3D
	many.mesh=mesh
	many.instance_count=spots.size()
	for i in spots.size():many.set_instance_transform(i,spots[i])
	var node:=MultiMeshInstance3D.new()
	node.multimesh=many
	node.material_override=material
	node.extra_cull_margin=4.
	node.cast_shadow=shadow
	add_child(node)

# One metre of turf that rolls over the edge, under a pile of short fat blades.
# The hanging edge repeats every metre, so any two pieces meet.
func hang(x:float,phase:float)->float:
	return .17+.08*sin(TAU*x)+.05*sin(TAU*2.*x+1.3)+.04*phase*sin(PI*(x+.5))

func fringe(seed:int,blades:=680,broad:=1.)->ArrayMesh:
	meadow.rng.seed=seed
	var phase:=meadow.rng.randf_range(-1.,1.)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	meadow.begin(st)
	var columns:=16
	for i in columns:
		for row in 6:
			var quad:=[]
			for corner in [[0,0],[1,0],[1,1],[0,1]]:quad.append(roll((i+corner[0])/float(columns)-.5,(row+corner[1])/6.,phase))
			for j in [0,1,2,0,2,3]:
				st.set_uv(Vector2(17,.12))
				st.set_uv2(Vector2(.1,0))
				st.set_normal(quad[j][1])
				st.add_vertex(quad[j][0])
	for i in blades:
		var x:=meadow.rng.randf_range(-.5,.5)
		var t:=lerpf(-.06,1.,meadow.rng.randf())
		var root:=roll(x,t,phase)
		var n:Vector3=root[1]
		# Each blade follows the slope and lifts off it, so the pile overlaps downhill.
		var slope:Vector3=(roll(x,t+.03,phase)[0]-root[0]).normalized()
		var down:=(slope+n*meadow.rng.randf_range(.35,.75)+Vector3.RIGHT*meadow.rng.randf_range(-.6,.6)).normalized()
		var size:=meadow.rng.randf_range(.07,.13)
		# The pile darkens as it turns under the lip.
		meadow.shade=lerpf(.95,.05,smoothstep(.35,.95,t))
		meadow.leaf(root[0]-n*.012,down*size,(n+Vector3.UP*.3).normalized(),size*.21*broad,17)
	meadow.shade=1.
	meadow.st=null
	return st.commit()

func clump(seed:int)->ArrayMesh:
	meadow.rng.seed=seed
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	meadow.begin(st)
	for spot in [Vector3.ZERO,Vector3(.17,0,.05),Vector3(-.15,0,.07)].slice(0,2+seed%2):
		meadow.bouquet(spot)
	meadow.st=null
	return st.commit()

# Section through the lip, from the lawn at t = 0 to the ragged hem at t = 1.
func roll(x:float,t:float,phase:float)->Array:
	var low:=hang(x,phase)
	var bulge:=.30+.05*sin(TAU*x+.6)
	var point:Vector3
	var normal:Vector3
	if t<.4:
		var k:=t/.4
		point=Vector3(x,.0+.11*sin(k*PI*.5),lerpf(-.30,.06,k))
		normal=Vector3(0,1,.25*k).normalized()
	else:
		var k:=(t-.4)/.6
		var turn:=k*PI*.62
		point=Vector3(x,.11-low*(1.-cos(turn))/(1.-cos(PI*.62)),.06+bulge*sin(turn))
		normal=Vector3(0,cos(turn),sin(turn))
	return [point,normal]
