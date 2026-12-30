extends SceneTree
## The cast on a plain stage in game light, turned like the sprite sheet.
## Run with names after -- to limit the set. Render to capture.
const Rig:=preload("res://characters/chibi_rig.gd")
const HIGH:=Vector3(100,60,-8)
var world
var camera

func _initialize():run.call_deferred()

func frames(n):
	for i in n:await process_frame

func photo(id):
	for i in 3:RenderingServer.force_draw(false)
	var dir=ProjectSettings.globalize_path("res://../references/gameplay/cast/")
	DirAccess.make_dir_recursive_absolute(dir)
	root.get_texture().get_image().save_png(dir+id+".png")

func stand(id:String)->Node3D:
	var holder:=Node3D.new()
	world.add_child(holder)
	var model:Node3D
	if Rig.SOURCE.has(id) or id in Rig.FOLK:
		model=(Rig.SOURCE[id] if Rig.SOURCE.has(id) else load("res://models/folk/%s.glb"%id)).instantiate()
		holder.add_child(model)
		var rig:=Rig.new()
		rig.install(model,id)
		rig.set_expression("happy")
		for i in 40:preload("res://characters/motion.gd").pose_character(rig,.016,0.,0.,0.)
	else:
		model=load("res://models/kit/%s.glb"%id).instantiate()
		holder.add_child(model)
	return holder

func run():
	world=preload("res://riverbend/riverbend.tscn").instantiate()
	root.add_child(world)
	root.set_disable_input(true)
	camera=world.get_node("Camera")
	var settings=world.get_node("WorldSettings")
	settings.choose("time",0)
	settings.choose("weather",0)
	settings.toggle_button.hide()
	world.get_node("Controls").hide()
	await frames(30)
	camera.set_process(false)
	camera.attributes=null
	RenderingServer.global_shader_parameter_set("horizon",Vector4.ZERO)
	var floor_mesh:=MeshInstance3D.new()
	floor_mesh.mesh=PlaneMesh.new()
	floor_mesh.mesh.size=Vector2(60,60)
	var paper:=StandardMaterial3D.new()
	paper.albedo_color=Color("f3ead9")
	floor_mesh.material_override=paper
	world.add_child(floor_mesh)
	floor_mesh.position=HIGH
	var ids:=OS.get_cmdline_user_args()
	if ids.is_empty():ids=PackedStringArray(Rig.SOURCE.keys()+Rig.FOLK)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.near=.1
	for id in ids:
		var one:=stand(id)
		one.position=HIGH
		for view in [["",PI+.62],["Front",PI],["Side",PI-1.5],["Back",.5]]:
			one.rotation.y=view[1]
			camera.position=HIGH+Vector3(0,1.5,8)
			camera.look_at(HIGH+Vector3(0,1.02,0))
			camera.size=2.62
			await frames(4)
			photo(id.capitalize()+view[0])
		one.rotation.y=PI+.62
		camera.position=HIGH+Vector3(0,1.7,8)
		camera.look_at(HIGH+Vector3(.04,1.42,0))
		camera.size=1.15
		await frames(4)
		photo(id.capitalize()+"Face")
		one.queue_free()
	print("PASS cast capture")
	quit()
