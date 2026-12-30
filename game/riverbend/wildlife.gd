extends Node3D
## Shoals under the surface and loose planting across the open lawn.
## Part of the terrain, like the bank dressing. Nothing here blocks a path.
const SEA:=-.588
# Centre, number of fish, loop size.
const SHOALS:=[[Vector2(83.2,9.2),5,1.7],[Vector2(96.4,13.4),4,1.1],[Vector2(108.6,13.3),5,1.4],[Vector2(80.2,-6.),4,1.6],[Vector2(123.,13.2),3,1.],[Vector2(79.,4.6),3,1.3]]
var rng:=RandomNumberGenerator.new()
var beds:Node3D

func outline()->PackedVector2Array:
	var half:=[Vector2(.50,0),Vector2(.46,.07),Vector2(.34,.135),Vector2(.14,.17),Vector2(-.08,.155),Vector2(-.28,.09),Vector2(-.42,.04),Vector2(-.56,.11),Vector2(-.62,.12),Vector2(-.56,0)]
	var ring:=PackedVector2Array(half)
	for i in range(half.size()-2,0,-1):ring.append(Vector2(half[i].x,-half[i].y))
	return ring

func shoals():
	var ring:=outline()
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parts:=[ring,PackedVector2Array([Vector2(.18,.15),Vector2(.0,.245),Vector2(-.04,.15)]),PackedVector2Array([Vector2(.18,-.15),Vector2(.0,-.245),Vector2(-.04,-.15)])]
	for part in parts:
		for i in Geometry2D.triangulate_polygon(part):st.add_vertex(Vector3(part[i].x,0,part[i].y))
	var fish:=st.commit()
	var skin:=ShaderMaterial.new()
	skin.shader=preload("res://riverbend/fish.gdshader")
	for row in SHOALS:
		var many:=MultiMesh.new()
		many.transform_format=MultiMesh.TRANSFORM_3D
		many.use_custom_data=true
		many.mesh=fish
		many.instance_count=row[1]
		var way:=1. if rng.randf()<.5 else -1.
		for i in row[1]:
			many.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(rng.randf_range(-.3,.3),.004*i,rng.randf_range(-.3,.3))))
			many.set_instance_custom_data(i,Color(row[2]*(.45+.62*fposmod(i*.618,1.)),TAU*i/row[1]+rng.randf_range(-.35,.35),way*rng.randf_range(.24,.3),rng.randf_range(.5,.72)))
		var node:=MultiMeshInstance3D.new()
		node.multimesh=many
		node.material_override=skin
		node.position=Vector3(row[0].x,SEA,row[0].y)
		node.custom_aabb=AABB(Vector3(-3,-1,-3),Vector3(6,2,6))
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)

# Grass tufts, daisies and violets drift across the lawn in loose groups.
func lawn(river,keep_clear:Array):
	# Leave the foot of the bridge open.
	keep_clear.append([Vector3(86.,0,0),Vector2(2.4,3.2)])
	rng.seed=5521
	if is_instance_valid(beds):beds.free()
	beds=preload("res://riverbend/bank.gd").new()
	add_child(beds)
	var kinds:=[]
	for i in 5:kinds.append(patch(200+i,i))
	var spots:={}
	for group in 120:
		var c:=Vector2(rng.randf_range(86.5,133.),rng.randf_range(-26.,10.6))
		for i in rng.randi_range(2,5):
			var q:=c+Vector2(rng.randfn(0.,.55),rng.randfn(0.,.45))
			var p:Vector3=river.ground(Vector3(q.x,0,q.y))
			if not river.fits(p,Vector2(.3,.3)):continue
			if paved(river,p) or keep_clear.any(func(r):return absf(r[0].x-p.x)<r[1].x and absf(r[0].z-p.z)<r[1].y):continue
			var kind:=rng.randi_range(0,1) if rng.randf()<.55 else rng.randi_range(2,4)
			var key:=[kind,int(p.x>110.)*2+int(p.z>-10.)]
			beds.add(spots,key,Transform3D(Basis(Vector3.UP,rng.randf_range(-.8,.8)).scaled(Vector3.ONE*rng.randf_range(1.,1.45)),p+Vector3.UP*.02))
	for key in spots:beds.scatter(kinds[key[0]],river.works.surface,spots[key],false)

func paved(river,p:Vector3)->bool:
	var works=river.works
	for d in [Vector3.ZERO,Vector3(.3,0,0),Vector3(-.3,0,0),Vector3(0,0,.3),Vector3(0,0,-.3)]:
		if works.finishes.has(works.cell((p+d)*2.)):return true
	return works.plaza and Vector2(p.x-98.5,p.z+1.5).length()<8.2

func patch(seed:int,kind:int)->ArrayMesh:
	var meadow:=preload("res://terrain/meadow.gd").new()
	meadow.rng.seed=seed
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	meadow.begin(st)
	for i in 4:meadow.tuft(Vector3(meadow.rng.randf_range(-.2,.2),0,meadow.rng.randf_range(-.16,.16)),meadow.rng.randf_range(.17,.28))
	if kind>=2:
		# Blooms stand in a rosette of broad leaves, as in the study.
		for i in kind-1:meadow.bouquet(Vector3(.2*i,0,.09*(i%2)))
	meadow.st=null
	return st.commit()
