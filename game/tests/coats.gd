extends SceneTree
## The coat a model carries and the copy Godot reads must be the same picture.
func _initialize():
	var count:=0
	for path: String in ["rabbit","kit/panda","folk/squirrel","folk/sheep","folk/dog","folk/fox","folk/raccoon","folk/cat","folk/bear","folk/bird","folk/penguin","folk/owl"]:
		var file:="res://models/"+path+".glb"
		var bytes:=FileAccess.get_file_as_bytes(file)
		var size:=bytes.decode_u32(12)
		var info: Dictionary=JSON.parse_string(bytes.slice(20,20+size).get_string_from_utf8())
		for image in info.images:
			var view: Dictionary=info.bufferViews[image.bufferView]
			var start:=28+size+int(view.get("byteOffset",0))
			var copy:=FileAccess.get_file_as_bytes(file.get_basename()+"_"+image.name+".png")
			if bytes.slice(start,start+int(view.byteLength))!=copy:
				print("FAILED old coat beside ",file)
				quit(1)
				return
			count+=1
	assert(count==12)
	print("PASS coats match their models")
	quit()
