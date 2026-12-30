extends RefCounted
## Keep finished geometry per cell so an edit only rebuilds its neighbours.
## Joining cached arrays is far cheaper than emitting a whole batch again.
var pieces:={}

# Most neighbours of an edit are bare ground and emit nothing.
func store(key:Variant,tool:SurfaceTool,empty:bool):
	if empty:
		pieces.erase(key)
		return
	tool.index()
	pieces[key]=tool.commit_to_arrays()

func join(keys:Array)->ArrayMesh:
	var points:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var uv2:=PackedVector2Array()
	var order:=PackedInt32Array()
	for key in keys:
		if not pieces.has(key):continue
		var data:Array=pieces[key]
		var first:=points.size()
		# Packed arrays are shared by reference. Shift a copy, not the cache.
		var part:PackedInt32Array=data[Mesh.ARRAY_INDEX].duplicate()
		points.append_array(data[Mesh.ARRAY_VERTEX])
		normals.append_array(data[Mesh.ARRAY_NORMAL])
		uv.append_array(data[Mesh.ARRAY_TEX_UV])
		uv2.append_array(data[Mesh.ARRAY_TEX_UV2])
		if first>0:
			for i in part.size():part[i]+=first
		order.append_array(part)
	if points.is_empty():return null
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_TEX_UV2]=uv2
	arrays[Mesh.ARRAY_INDEX]=order
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
