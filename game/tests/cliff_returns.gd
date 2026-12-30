extends SceneTree

func _initialize():
	run.call_deferred()

func run():
	var world=preload("res://island.tscn").instantiate()
	root.add_child(world)
	await physics_frame
	var w=world.get_node("River").works
	var a:=Vector2i(55,0)
	for turn in 4:
		var dir:Vector2i=w.DIR[turn]
		var side:Vector2i=w.DIR[(turn+1)%4]
		var f:=Vector3(dir.x,0,dir.y)
		var r:=Vector3(side.x,0,side.y)
		for stairs in [true,false]:
			var levels:={}
			for k in w.footprint(a,turn,true):levels[k]=1
			for j in range(-1,3):levels[a+dir*3+side*j]=2
			w.restore({"levels":levels,"links":{a:turn+(4 if stairs else 0)},"finishes":{}})
			var bottom:Vector3=w.center(a)-f*.5+r*.5
			assert(is_equal_approx(w.height(bottom+f*1.5),2.25))
			var stone:=[0,0]
			var skirt:=0
			var caps:=0
			var trim:=[0,0]
			var plinth:=[0,0]
			for chunk in w.chunks.values():
				for child in chunk.get_children():
					if not child is MeshInstance3D:continue
					var arrays=child.mesh.surface_get_arrays(0)
					var positions=arrays[Mesh.ARRAY_VERTEX]
					var ids=arrays[Mesh.ARRAY_TEX_UV]
					for i in positions.size():
						var v:Vector3=positions[i]-bottom
						assert(v.is_finite())
						var distance:=v.dot(f)
						var across:=v.dot(r)
						var material_id:=roundi(ids[i].x)
						if stairs and material_id==24:caps+=1
						if stairs and distance>.4 and distance<2.55 and absf(across)<=1.001:
							assert(material_id!=10 and material_id!=26)
							if material_id==27:skirt+=1
						if distance<.4 or distance>2.55 or absf(across)<1.003:continue
						var index:=int(across>0.)
						var id:=roundi(ids[i].x)
						if id==(22 if stairs else 16):trim[index]+=1
						if id!=10:continue
						if v.y<1.4:plinth[index]+=1
						if v.y>1.52:
							assert(v.y<=1.5+distance*.5+.003)
							stone[index]+=1
			for i in 2:
				assert(trim[i]>10)
				if stairs:assert(stone[i]==0 and plinth[i]==0 and skirt>0 and caps>=72)
				else:assert(stone[i]>20 and plinth[i]>20)
			await physics_frame
	var left:=Vector2i(55,-1)
	var right:=left+Vector2i.RIGHT
	w.restore({"levels":{left:1,right:1},"links":{},"finishes":{}})
	assert(w.chunks.size()==2)
	var at:=Vector3(56,0,-1)
	assert(w.fieldstone.joint_offset(w,at,Vector3.RIGHT,1.5,0.)>0.)
	w.levels.erase(right)
	w.mark(right)
	w.flush()
	assert(w.chunks.size()==1)
	assert(w.fieldstone.joint_offset(w,at,Vector3.RIGHT,1.5,0.)==0.)
	print("PASS staggered corners, raised plinths and both sides of eight connectors")
	quit()
