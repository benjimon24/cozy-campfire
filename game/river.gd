extends Node3D

# build.py numbers the ground-level trees in obstacle order. Keep each
# unique mesh and local transform when making one editable prop per tree.
var forms := {}
func extract_props(data: Dictionary) -> void:
	for id in data:
		var row: Dictionary=data[id]
		var pos: Array=row.origin
		var pivot := Transform3D(Basis(Vector3.UP,row.yaw),Vector3(pos[0],0,pos[2]))
		var pieces := {}
		for label in [id,id+" Trim"]:
			var mesh=$Landscape.get_node_or_null(label)
			if mesh:
				pieces[label]=[mesh.mesh,pivot.affine_inverse()*$Landscape.transform*mesh.transform]
				$Landscape.remove_child(mesh)
				mesh.queue_free()
		assert(not pieces.is_empty(),id)
		tree_shapes[id]=pieces
		forms[id]=row

var tree_shapes := {}
var tree_roots := {}

func extract_tree(id: String, root: Vector3) -> bool:
	var parts := []
	for mesh in $Landscape.get_children():
		if String(mesh.name).ends_with(" "+id):parts.append(mesh)
	if parts.size()!=3:return false
	var pieces := {}
	for mesh in parts:
		var local: Transform3D=$Landscape.transform*mesh.transform
		local.origin-=root
		pieces[mesh.name]=[mesh.mesh,local]
		$Landscape.remove_child(mesh)
		mesh.queue_free()
	tree_shapes[id]=pieces
	tree_roots[id]=root
	return true

func tree_visual(id: String) -> Node3D:
	var art := Node3D.new()
	for label in tree_shapes[id]:
		var mesh := MeshInstance3D.new()
		mesh.name=label
		mesh.mesh=tree_shapes[id][label][0]
		mesh.transform=tree_shapes[id][label][1]
		art.add_child(mesh)
	if id=="Cottage":
		var hinge:=Node3D.new()
		hinge.name="Hinge"
		hinge.position=Vector3(-.76,0,1.6)
		art.add_child(hinge)
		for label in ["CottageDoor","CottageDoor Trim"]:
			var panel=art.get_node(label)
			panel.reparent(hinge,false)
			panel.position-=hinge.position
	return art

var banks: Array[PackedVector2Array] = []

# Imported bank caps are wide n-gons. Split their long spans so the
# curved shader follows the shoreline without folding the meadow into it.
func refine_banks():
	for node in $Landscape.get_children():
		if not node is MeshInstance3D:continue
		var src=node.mesh
		if src.get_aabb().size.x<7:continue
		for i in src.get_surface_count():
			var mat=src.surface_get_material(i)
			if mat.resource_name.right(6).to_lower()!="93bd4f":continue
			var data=src.surface_get_arrays(i)
			var v=data[Mesh.ARRAY_VERTEX]
			var idx=data[Mesh.ARRAY_INDEX]
			if idx==null:continue
			var st=SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var rim:=preload("res://terrain/bank_roll.gd").new()
			var rounded:=rim.prepare(v)
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2.ZERO)
			for j in range(0,idx.size(),3):
				if rounded and minf(v[idx[j]].y,minf(v[idx[j+1]].y,v[idx[j+2]].y))<rim.high-.01:continue
				split_grass(st,v[idx[j]],v[idx[j+1]],v[idx[j+2]])
			if rounded:
				rim.emit(st)
				works.register_rim(rim.inner,$Landscape.transform*node.transform)
			st.index()
			st.set_material(mat)
			var fresh=ArrayMesh.new()
			for j in src.get_surface_count():
				if j==i:st.commit(fresh)
				else:
					fresh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,src.surface_get_arrays(j))
					fresh.surface_set_material(j,src.surface_get_material(j))
			node.mesh=fresh
			break

func split_grass(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3):
	var ab=a.distance_squared_to(b)
	var bc=b.distance_squared_to(c)
	var ca=c.distance_squared_to(a)
	if maxf(ab,maxf(bc,ca))<1.25:
		st.add_vertex(a)
		st.add_vertex(b)
		st.add_vertex(c)
		return
	if bc>ab and bc>=ca:return split_grass(st,b,c,a)
	if ca>ab:return split_grass(st,c,a,b)
	var mid=(a+b)*.5
	split_grass(st,a,mid,c)
	split_grass(st,mid,b,c)

var beach_models={}
var works:=preload("res://terrain/earthworks.gd").new()
var garden := preload("res://terrain/garden.gd").new()
var district

func ground(p:Vector3)->Vector3:
	p.y=works.height(p)
	return p

func _ready() -> void:
	add_child(garden)
	add_child(works)
	works.authored_slopes()
	$Landscape/Upland.position.x-=4.
	refine_banks()
	if get_parent().get("riverbend"):
		district=preload("res://riverbend/district.gd").new()
		add_child(district)
		district.shore(self)
	works.plant_banks()
	paint_landscape()
	var sand=ShaderMaterial.new()
	sand.shader=preload("res://models/sand.gdshader")
	$Landscape/CoveSand.material_override=sand
	$Landscape/CoveSand.lod_bias=128.
	for label in ["ShellBasket","Scallop","PearlShell","VioletShell","SandFort","SandFort Trim","Bream","Sunfish","Mackerel"]:
		var part=$Landscape.get_node(label)
		beach_models[label]=part.mesh
		$Landscape.remove_child(part)
		part.queue_free()
	tree_shapes.SandFort={"SandFort":[beach_models.SandFort,Transform3D.IDENTITY],"SandFort Trim":[beach_models["SandFort Trim"],Transform3D.IDENTITY]}
	forms.SandFort={"kind":"crate","origin":[60.,0.,-5.],"size":[1.32,1.03,1.08],"yaw":0.}
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://models/layout.json"))
	extract_props(data.props)
	for points in data.banks:
		var poly := PackedVector2Array()
		for p in points:
			poly.append(Vector2(p[0],p[1]))
		banks.append(poly)
		var floor_body := StaticBody3D.new()
		add_child(floor_body)
		var floor_shape := CollisionPolygon3D.new()
		floor_shape.polygon = poly
		floor_shape.depth = 4.0
		floor_shape.rotation.x = -PI/2
		floor_shape.position.y = -2.0
		floor_body.add_child(floor_shape)
		floor_body.add_to_group("shore")
	var tree_number := 0
	for o in data.obstacles:
		if is_equal_approx(o[2],.72) and is_equal_approx(o[3],.72):
			tree_number+=1
			if extract_tree("Tree%02d"%tree_number,Vector3(o[0],0,-o[1])):continue
		var cottage: bool = o[2] > 4. and o[3] > 3.
		if cottage:
			var root_pos := Vector3(o[0],0,-o[1]+.63)
			var pieces := {}
			for label in ["Honey Cottage","Honey Cottage Trim","Hearth","Hearth Trim","CottageDoor","CottageDoor Trim"]:
				var piece=$Landscape.get_node(label)
				var local: Transform3D=piece.transform
				local.origin-=root_pos
				pieces[label]=[piece.mesh,local]
				$Landscape.remove_child(piece)
				piece.queue_free()
			tree_shapes.Cottage=pieces
			forms.Cottage={"kind":"crate","origin":[root_pos.x,0,root_pos.z],"size":[5.15,5.,5.16],"yaw":0.}
		else:
			barrier(Vector3(o[0],1,-o[1]),Vector3(o[2],2,o[3]))
	barrier(Vector3(3.85,-1.5,0),Vector3(5.25,3.,2.12))
	for side in [-1,1]:
		barrier(Vector3(3.85,2.,side),Vector3(5,4.,.24))

	# Outer swimming limits and submerged collision for the backdrop.
	barrier(Vector3(13,0,11),Vector3(62,8,1))
	barrier(Vector3(62,0,12),Vector3(38,8,1))
	barrier(Vector3(-14,0,0),Vector3(1,8,24))
	barrier(Vector3(22.55,-1.5,0),Vector3(5.55,3.,2.12))
	for side in [-1,1]:
		barrier(Vector3(22.55,2.,side),Vector3(5.5,4.,.24))
	if not district:barrier(Vector3(81,0,0),Vector3(1,8,26))
	barrier(Vector3(62,0,-12),Vector3(38,8,1))
	barrier(Vector3(40.22,-1.5,0),Vector3(7.6,3.,2.12))
	for side in [-1,1]:
		barrier(Vector3(40.22,2.,side),Vector3(7.35,4.,.24))
	# Leave the commons crossing open and contain swimmers around the north shore.
	barrier(Vector3(2,-2,-9),Vector3(40,3.8,2.4))
	barrier(Vector3(43,-2,-9),Vector3(2,3.8,2.4))
	barrier(Vector3(32,-2,-30),Vector3(28,4,1))
	for x in [19.,43.]:barrier(Vector3(x,-2,-19),Vector3(1,4,21))
	for bank in [Vector4(-11,8,5,5),Vector4(3,12,12,4.1),Vector4(15,12,6,4)]:
		var body := StaticBody3D.new()
		add_child(body)
		var shape := CollisionPolygon3D.new()
		var points := PackedVector2Array()
		for i in 96:
			var t := TAU*i/96
			var k := 1.0+.036*sin(5*t+bank.x)+.028*cos(8*t+bank.y)+.012*sin(13*t)
			points.append(Vector2(bank.x+(bank.z+.45)*k*cos(t),bank.y+(bank.w+.45)*k*sin(t)))
		shape.polygon = points
		shape.depth = 7.0
		shape.rotation.x = -PI/2
		shape.position.y = -.5
		body.add_child(shape)
	barrier(Vector3(3.85,-2,-7.4),Vector3(4.7,3.8,2.4))
	if district:district.terrain()

func can_land(goal: Vector3, player: CharacterBody3D) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var capsule: CollisionShape3D = player.get_node("Collision")
	query.shape = capsule.shape
	query.transform.origin = goal+capsule.position
	query.exclude = [player.get_rid()]
	query.collision_mask=3
	if garden.inside(goal):
		return garden.height(goal)==0. and garden.walk(goal,.32) and get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()
	for poly in banks:
		if Geometry2D.is_point_in_polygon(Vector2(goal.x,-goal.z),poly):
			return get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()
	return false

func barrier(pos: Vector3, size: Vector3, angle := 0.0) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = angle
	var shape := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = size
	shape.shape = bounds
	body.add_child(shape)
	add_child(body)

func fits(pos: Vector3, extent := Vector2(1,.45), yaw := 0.) -> bool:
	return bank_fits(pos,extent,yaw) and works.support(pos,extent,yaw)

# The engine test can miss an inside point whose ray grazes a corner. Ask again
# two millimetres away before calling it water.
static func ashore(p:Vector2,bank:PackedVector2Array)->bool:
	return Geometry2D.is_point_in_polygon(p,bank) or Geometry2D.is_point_in_polygon(p+Vector2(.0013,.0017),bank)

func bank_fits(pos:Vector3,extent:Vector2,yaw:=0.)->bool:
	if garden.inside(pos):return garden.fits(pos,extent,yaw)
	var reach:=extent.length()
	for i in banks.size():
		var bank:=banks[i]
		if not bank_bounds(i).grow(reach).has_point(Vector2(pos.x,-pos.z)):continue
		var valid := true
		for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1),Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			if not ashore(Vector2(pos.x,-pos.z)+(corner*extent).rotated(yaw),bank):
				valid = false
				break
		if valid:
			return true
	return false


var library := {}

func paint_landscape() -> void:
	paint_object($Landscape)

func paint_object(root: Node) -> void:
	for mesh in root.find_children("*", "MeshInstance3D", true, false):
		var part := str(mesh.name).get_slice(" Tree",0)
		for i in mesh.mesh.get_surface_count():
			var original = mesh.mesh.surface_get_material(i)
			var code: String = original.resource_name.right(6).to_lower()
			if code in ["defefa","4ccccd"]:
				var flow := ShaderMaterial.new()
				flow.shader = preload("res://models/falls.gdshader")
				flow.set_shader_parameter("foam",code == "defefa")
				mesh.set_surface_override_material(i,flow)
				continue
			var finish := 0
			if code in ["874729","894020","924a25","a25a32","71371f","98522e","ce8347","683622","cd894e","e2a563","418581","b77e56"]:
				finish = 1
			elif code == "93bd4f":
				finish = 2
			elif code in ["a88c7e","b8a18b","948278","d1b799","efd09c","f7dcaa","e9bb86"]:
				finish = 3
			elif (part.begins_with("Palm") and original.albedo_color.g>original.albedo_color.r) or part.begins_with("Flowers_") or part.begins_with("Shrubs_") or part in ["Orchard trees","Cherry","Understory","Wild grass","Reeds","Garden"]:
				finish = 4
			if code in ["ff6621","ce3314","ec4817","ffd572","ffe89a","ffc65b"]:
				finish = 5
			if part.begins_with("SandFort") and code in ["d69956","f6c479","fbd289","e5ac68","efbb6f"]:finish=6
			var is_leaf := part == "LeafBlades"
			var foliage: bool = finish==2 or (finish==4 and (original.albedo_color.g>original.albedo_color.r or part in ["Orchard trees","Cherry"]))
			var key := code + ("leaf" if is_leaf else str(finish)) + str(foliage)
			if not library.has(key):
				var paint := ShaderMaterial.new()
				paint.shader = preload("res://models/leaves.gdshader") if is_leaf else preload("res://models/paint.gdshader")
				paint.set_shader_parameter("pigment",original.albedo_color)
				if not is_leaf:
					paint.set_shader_parameter("finish",finish)
					paint.set_shader_parameter("foliage",foliage)
				library[key] = paint
			mesh.set_surface_override_material(i,library[key])








var bounds_cache:Array[Rect2]=[]
func bank_bounds(i:int)->Rect2:
	while bounds_cache.size()<banks.size():
		var bank:=banks[bounds_cache.size()]
		var box:=Rect2(bank[0],Vector2.ZERO)
		for p in bank:box=box.expand(p)
		bounds_cache.append(box)
	return bounds_cache[i]

func walkable(pos: Vector3, extent: Vector2) -> bool:
	return works.support(pos,extent,0.,true) and open_ground(pos,extent)

# Open water a rock or lily pad may occupy. The swim limits are solid, so they
# keep pieces inside the saved area without a test here.
func open_water(p: Vector3) -> bool:
	if garden.inside(p) or (p.z< -10. and p.x<82.):return false
	for i in banks.size():
		if bank_bounds(i).has_point(Vector2(p.x,-p.z)) and Geometry2D.is_point_in_polygon(Vector2(p.x,-p.z),banks[i]):return false
	return works.height(p)==0.

# Shores, bridges and the garden never move. Navigation caches this answer
# and only repeats the support test when the player reshapes the land.
func open_ground(pos: Vector3, extent: Vector2) -> bool:
	if pos.z< -7. and garden.walk(pos,maxf(extent.x,extent.y)):return true
	if garden.inside(pos):return false
	if absf(pos.z)+extent.y < .89 and pos.x>=36. and pos.x<=44.4:return true
	if absf(pos.z)+extent.y < .89 and pos.x>=19.15 and pos.x<=26.:
		return true
	if district and district.on_bridge(pos,extent.y):return true
	return bank_fits(pos,extent)
