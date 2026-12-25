extends RefCounted

# Temporary geometry shared by the blockout scenes. Sizes are full extents.
var materials := {}

func part(parent: Node3D, pos: Vector3, size: Vector3, color: String, rounded := true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	if rounded:
		var sphere := SphereMesh.new()
		sphere.radial_segments = 16
		sphere.rings = 8
		node.mesh = sphere
		node.scale = size
	else:
		var box := BoxMesh.new()
		box.size = size
		node.mesh = box
	if not materials.has(color):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(color)
		paint.roughness = 0.88
		materials[color] = paint
	node.material_override = materials[color]
	node.position = pos
	parent.add_child(node)
	return node

