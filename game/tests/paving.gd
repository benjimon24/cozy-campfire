extends SceneTree

func _initialize():
	run.call_deferred()

func stones(w)->PackedVector3Array:
	var points:=PackedVector3Array()
	for chunk in w.chunks.values():
		for child in chunk.get_children():
			if not child is MeshInstance3D:continue
			var data=child.mesh.surface_get_arrays(0)
			var uv=data[Mesh.ARRAY_TEX_UV]
			var positions=data[Mesh.ARRAY_VERTEX]
			for i in uv.size():
				if roundi(uv[i].x)==26:points.append(positions[i])
	return points

func run():
	var world=preload("res://island.tscn").instantiate()
	root.add_child(world)
	await physics_frame
	var w=world.get_node("River").works
	var a:=Vector2i(54,0)
	var id=w.ink(Vector3(54.25,0,.25))
	assert(id!="")
	w.paint(id,3)
	w.flush()
	var original:=stones(w)
	assert(original.size()>20)
	var heights:=AABB(original[0],Vector3.ZERO)
	for v in original:heights=heights.expand(v)
	assert(heights.size.y>.025 and heights.size.y<.06)
	for x in [54,55]:assert(w.change(Vector2i(x,-3),1))
	assert(w.connect_hill(a,0,true))
	w.flush()
	assert(stones(w).is_empty() and w.tile(id)==3)
	assert(w.remove_link(a))
	w.flush()
	assert(stones(w)==original)
	w.paint(id,w.combine(0,3,3))
	w.flush()
	assert(not stones(w).is_empty())
	for v in stones(w):assert(v.z<=v.x-54.+.001)
	w.paint(id,0)
	w.flush()
	assert(stones(w).is_empty())
	var garden=w.ink(Vector3(29.25,0,-12.75))
	assert(garden!="" and not w.path_nodes.is_empty())
	w.paint(garden,3)
	w.flush()
	assert(not stones(w).is_empty())
	w.restore(w.copy_state())
	assert(not stones(w).is_empty())
	print("PASS paving depth, stairs, restoration, diagonal shapes and garden")
	quit()
