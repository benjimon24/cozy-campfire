extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var world=preload("res://island.tscn").instantiate()
	root.add_child(world)
	await physics_frame
	var banks:=[]
	for node in world.get_node("River/Landscape").get_children():
		if not node is MeshInstance3D:continue
		for i in node.mesh.get_surface_count():
			var mat=node.mesh.surface_get_material(i)
			if mat==null or mat.resource_name.right(6).to_lower()!="93bd4f":continue
			var uv=node.mesh.surface_get_arrays(i)[Mesh.ARRAY_TEX_UV]
			if uv==null:continue
			for point in uv:
				if point.y>.9:
					banks.append(node.name)
					break
	print("Stitched banks ",banks)
	assert(banks.size()==6)
	print("PASS bank stitching")
	quit()
