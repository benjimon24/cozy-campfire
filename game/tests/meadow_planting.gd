extends SceneTree

func _initialize():
	run.call_deferred()

func planting(w)->Array:
	var result:=[]
	for chunk in w.chunks.values():
		for child in chunk.get_children():
			if not child is MeshInstance3D:continue
			var data=child.mesh.surface_get_arrays(0)
			var uv=data[Mesh.ARRAY_TEX_UV]
			var v=data[Mesh.ARRAY_VERTEX]
			for i in uv.size():
				if uv[i].x>=17.:result.append(v[i])
	return result

func run():
	var world=preload("res://island.tscn").instantiate()
	root.add_child(world)
	await physics_frame
	var w=world.get_node("River").works
	assert(not w.foliage.is_empty())
	var k:=Vector2i(52,-3)
	assert(w.change(k,1))
	w.flush()
	var plants:=planting(w)
	assert(not plants.is_empty())
	var before=w.copy_state()
	for x in 2:
		for z in 2:
			var id=w.ink(Vector3(52.25+x*.5,1.5,-2.75+z*.5))
			assert(id!="")
			w.paint(id,4)
	w.flush(false)
	assert(planting(w).is_empty())
	w.restore(before)
	assert(planting(w)==plants)
	assert(w.change(k,0))
	w.flush()
	assert(planting(w).is_empty())
	print("PASS meadow planting, paving, restoration and lowering")
	quit()